import {PGlite} from '@electric-sql/pglite';
import {test} from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs/promises';

test('PostgreSQL: schema, RLS, transactional stock and idempotency',async()=>{
 const db=new PGlite();
 try {
  await db.exec("create role anon; create role authenticated; create schema auth; create table auth.users (id uuid primary key,email text unique); create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$; grant usage on schema auth to authenticated; grant execute on function auth.uid() to authenticated;");
  await db.exec(await fs.readFile('supabase/migrations/20261217194807_lagos_andinos_demo.sql','utf8'));
  await db.exec(await fs.readFile('supabase/migrations/20261218014212_correcciones_qa.sql','utf8'));
  await db.exec(await fs.readFile('supabase/migrations/20261218020636_mantenimiento_operativo.sql','utf8'));
  const u='00000000-0000-4000-8000-000000000001',a='00000000-0000-4000-8000-000000000002';
  await db.query("insert into auth.users values ($1,'richard@example.com'),($2,'gonzalo@example.com')",[u,a]);
  await db.exec(await fs.readFile('supabase/seed_profiles.sql','utf8'));
  const ponds=(await db.query('select id,codigo from estanques order by codigo')).rows;
  const es=(await db.query("select id from especies where nombre='Tilapia'")).rows[0].id;
  const pond=i=>ponds[i].id;
  const actor=async id=>{await db.exec('reset role');await db.query("select set_config('request.jwt.claim.sub',$1,false)",[id]);await db.exec('set role authenticated')};
  await actor(u);
  const op=async (kind,params,request=crypto.randomUUID())=>(await db.query('select public.operar($1,$2::jsonb,$3) id',[kind,JSON.stringify(params),request])).rows[0].id;
  const saldo=async id=>(await db.query('select saldo_actual from lotes where id=$1',[id])).rows[0].saldo_actual;
  const fecha='2026-01-10';
  const alta={codigo:'LOT-017',especie_id:es,estanque_id:pond(0),procedencia:'Demo',fecha,cantidad:'1000'};
  const lot=await op('alta',alta);
  assert.equal(await saldo(lot),1000);
  await assert.rejects(op('alta',alta),/Ese código ya existe/);
  const send={lote_id:lot,fecha,destinos:[{codigo:'SUB-017-A',estanque_id:pond(1),cantidad:'300'}]};
  const key=crypto.randomUUID();
  const mov=await op('traslado',send,key);assert.equal(await saldo(lot),700);
  assert.equal(await op('traslado',send,key),mov);assert.equal(await saldo(lot),700);
  await assert.rejects(op('division',{lote_id:lot,fecha,destinos:[{codigo:'SUB-B',estanque_id:pond(2),cantidad:'400'},{codigo:'SUB-C',estanque_id:pond(3),cantidad:'400'}]}));
  assert.equal(await saldo(lot),700);
  const count=(await db.query('select count(*)::int n from lotes')).rows[0].n;assert.equal(count,2);
  await op('division',{lote_id:lot,fecha,destinos:[{codigo:'SUB-B',estanque_id:pond(2),cantidad:'400'},{codigo:'SUB-C',estanque_id:pond(3),cantidad:'100'}]});
  assert.equal(await saldo(lot),200);
  await op('mortalidad',{lote_id:lot,fecha,cantidad:'12',causa:'Prueba'});
  assert.equal(await saldo(lot),188);
  await assert.rejects(op('mortalidad',{lote_id:lot,fecha,cantidad:'189',causa:'Prueba'}));
  assert.equal(await saldo(lot),188);
  const w=await op('agua',{estanque_id:pond(0),medido_en:'2026-01-10T12:00:00-04:00',temperatura:'20',ph:'7',oxigeno_disuelto:'7',amonio:'0.2',nitritos:'0.1',turbidez:'20'});
  assert.equal((await db.query('select estado_alerta from mediciones_agua where id=$1',[w])).rows[0].estado_alerta,'Fuera de rango demo');
  await op('tratamiento',{estanque_id:pond(0),lote_id:lot,fecha,producto:'Tratamiento ficticio',cantidad:'',unidad:''});
  const food=(await db.query('select id from tipos_alimento limit 1')).rows[0].id;
  await op('alimentacion',{estanque_id:pond(0),tipo_alimento_id:food,fecha,cantidad:'5',unidad:'kg'});
  await assert.rejects(db.query('update lotes set saldo_actual=999 where id=$1',[lot]));
  // Ampliación QA: lote existente, devolución segura y protección de historial.
  const pnew=await op('nuevo_estanque',{codigo:' E-06 ',nombre:'Prueba',capacidad:'1000',activo:'true'});
  await assert.rejects(op('nuevo_estanque',{codigo:'E-06',nombre:'Prueba',capacidad:'1000',activo:'true'}),/ya existe/);
  const existing=await op('alta',{...alta,codigo:'LOT-DEST',estanque_id:pnew,cantidad:'10'});
  const merge={lote_id:lot,fecha,destinos:[{lote_destino_id:existing,estanque_id:pnew,cantidad:'20'}]};
  const mergeid=await op('traslado',merge);
  assert.equal(await saldo(lot),168);assert.equal(await saldo(existing),30);
  assert.equal((await db.query('select cantidad_inicial from lotes where id=$1',[existing])).rows[0].cantidad_inicial,10);
  await assert.rejects(op('desactivar_estanque',{estanque_id:pnew}),/todavía tiene peces/);
  const undoKey=crypto.randomUUID();
  await op('anular_movimiento',{movimiento_id:mergeid,motivo:'Prueba'},undoKey);
  await op('anular_movimiento',{movimiento_id:mergeid,motivo:'Prueba'},undoKey);
  assert.equal(await saldo(lot),188);assert.equal(await saldo(existing),10);
  await assert.rejects(op('anular_movimiento',{movimiento_id:mergeid,motivo:'Prueba'}),/ya fue anulado/);
  const m2=await op('traslado',merge);
  await op('mortalidad',{lote_id:existing,fecha,cantidad:'1',causa:'Prueba'});
  await assert.rejects(op('anular_movimiento',{movimiento_id:m2,motivo:'Prueba'}),/actividad posterior/);
  assert.equal(await saldo(lot),168);assert.equal(await saldo(existing),29);
  const empty=await op('nuevo_estanque',{codigo:'E-07',nombre:'Vacío',capacidad:'500',activo:'true'});
  await op('desactivar_estanque',{estanque_id:empty});
  await assert.rejects(op('alta',{...alta,estanque_id:empty}),/inactivo/);
  // Mantenimiento aprobado: solo funcionario, no cambiar existencias por edición.
  await op('reactivar_estanque',{estanque_id:empty});
  await op('editar_estanque',{estanque_id:empty,codigo:' E-08 ',nombre:'Renombrado',capacidad:'700'});
  assert.equal((await db.query('select codigo from estanques where id=$1',[empty])).rows[0].codigo,'E-08');
  await assert.rejects(op('editar_estanque',{estanque_id:empty,codigo:'E-01',nombre:'Duplicado',capacidad:'1'}),/ya existe/);
  await op('eliminar_estanque',{estanque_id:empty,motivo:'Alta errónea'});
  assert.equal((await db.query('select count(*)::int n from estanques where id=$1',[empty])).rows[0].n,0);
  await assert.rejects(op('eliminar_estanque',{estanque_id:pnew,motivo:'No'}),/historial/);
  const tmp=await op('nuevo_estanque',{codigo:'E-09',nombre:'Prueba',capacidad:'500',activo:'true'});
  const wrong=await op('alta',{...alta,estanque_id:tmp,codigo:'ERROR',cantidad:'12'});
  await op('editar_lote',{lote_id:wrong,codigo:'CORREGIDO',procedencia:'Corregida'});
  assert.equal(await saldo(wrong),12);
  await assert.rejects(op('anular_lote',{lote_id:lot,motivo:'No'}),/historial/);
  await assert.rejects(op('eliminar_lote',{lote_id:wrong,motivo:'No'}),/anulado sin peces/);
  await assert.rejects(op('editar_lote',{lote_id:existing,codigo:'LOT-DEST',procedencia:'No'}),/procedencia/);
  const request=crypto.randomUUID();await op('anular_lote',{lote_id:wrong,motivo:'Alta ficticia errónea'},request);
  await op('anular_lote',{lote_id:wrong,motivo:'Alta ficticia errónea'},request);
  assert.equal(await saldo(wrong),0);
  assert.equal((await db.query('select cantidad_inicial from lotes where id=$1',[wrong])).rows[0].cantidad_inicial,12);
  await assert.rejects(op('tratamiento',{estanque_id:tmp,lote_id:wrong,fecha,producto:'Prueba'}),/fuera del estanque/);
  await op('eliminar_lote',{lote_id:wrong,motivo:'Archivo de prueba'});
  assert.equal((await db.query('select count(*)::int n from lotes where id=$1',[wrong])).rows[0].n,0);
  assert.equal((await db.query("select count(*)::int n from historial_mantenimiento where entidad_id=$1 and accion='anular_lote'",[wrong])).rows[0].n,1);
  await assert.rejects(op('eliminar_estanque',{estanque_id:tmp,motivo:'No'}),/historial/);
  await actor(a);assert.equal(await saldo(lot),168);
  for(const [action,params] of [
    ['editar_estanque',{estanque_id:pnew,codigo:'X',nombre:'X',capacidad:'1'}],
    ['reactivar_estanque',{estanque_id:pnew}],['eliminar_estanque',{estanque_id:pnew,motivo:'No'}],
    ['desactivar_estanque',{estanque_id:pnew}],['editar_lote',{lote_id:lot,codigo:'X',procedencia:'X'}],
    ['anular_lote',{lote_id:lot,motivo:'No'}],['eliminar_lote',{lote_id:lot,motivo:'No'}]
  ]) await assert.rejects(op(action,params),/autorizado/);
  assert.ok((await db.query('select count(*)::int n from historial_mantenimiento')).rows[0].n>=6);
  await assert.rejects(db.query('delete from historial_mantenimiento'));

  await assert.rejects(op('nuevo_estanque',{codigo:'NO',nombre:'No',capacidad:'1',activo:'true'}));
  await assert.rejects(op('anular_movimiento',{movimiento_id:m2,motivo:'No'}));

  await assert.rejects(op('mortalidad',{lote_id:lot,fecha,cantidad:'1',causa:'No permitido'}));
  await db.exec('reset role; set role anon');
  await assert.rejects(db.query('select * from lotes'));
 } finally {await db.close();}
});
