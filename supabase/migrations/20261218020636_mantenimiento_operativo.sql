-- Mantenimiento limitado al operador; auditoría conserva imágenes de los registros incluso después de eliminar.
begin;
alter table public.lotes add column anulado_en timestamptz, add column anulado_por uuid references public.perfiles(id), add column motivo_anulacion text;
alter table public.lotes add constraint lote_anulacion_completa check ((anulado_en is null and anulado_por is null and motivo_anulacion is null) or (anulado_en is not null and anulado_por is not null and coalesce(length(trim(motivo_anulacion)),0)>0 and saldo_actual=0));
create table public.historial_mantenimiento(
 id uuid primary key default gen_random_uuid(), entidad text not null check(entidad in ('lote','estanque')), entidad_id uuid not null,
 accion text not null, autor_id uuid not null references public.perfiles(id), responsable text not null,
 motivo text, antes jsonb not null, despues jsonb, creado_en timestamptz not null default now()
);
alter table public.historial_mantenimiento enable row level security;
revoke all on public.historial_mantenimiento from public, anon, authenticated;
grant select on public.historial_mantenimiento to authenticated;
create policy lectura_demo on public.historial_mantenimiento for select to authenticated using (exists(select 1 from public.perfiles where id=(select auth.uid()) and activo));
create index historial_mantenimiento_entidad on public.historial_mantenimiento(entidad,entidad_id,creado_en);
create or replace function lagos_private.operar(p_accion text,p_datos jsonb,p_solicitud uuid) returns uuid
language plpgsql security definer set search_path='' as $$
<<operacion>>
declare
 actor uuid:=auth.uid(); origen public.lotes%rowtype; destino jsonb; cant integer; total bigint:=0;
 estanque uuid; especie uuid; nuevo uuid; resultado uuid; fecha_op date; codigo text;
 mov public.movimientos_lote%rowtype; dd public.destinos_movimiento%rowtype; previo lagos_private.solicitudes%rowtype; antes jsonb; despues jsonb; entidad text; motivo text; con_historial boolean; temp numeric; phv numeric; ox numeric; am numeric; ni numeric; tu numeric;
begin
 if actor is null or not exists(select 1 from public.perfiles where id=actor and rol='FUNCIONARIO' and activo) then
   raise exception 'No estás autorizado a registrar operaciones.' using errcode='42501';
 end if;
 if p_solicitud is null or p_datos is null then raise exception 'Solicitud inválida.'; end if;
 -- Serializar las operaciones de la demo para coordinar altas, reversión y desactivación.
 perform pg_catalog.pg_advisory_xact_lock(17491217);
 -- Idempotencia concurrente: misma clave y datos devuelve el mismo resultado.
 insert into lagos_private.solicitudes(actor,id,accion,datos) values(actor,p_solicitud,p_accion,p_datos)
 on conflict do nothing;
 if not found then
   select * into previo from lagos_private.solicitudes s where s.actor=operacion.actor and s.id=p_solicitud;
   if previo.accion<>p_accion or previo.datos<>p_datos then raise exception 'Solicitud reutilizada con datos diferentes.'; end if;
   return previo.resultado;
 end if;
 fecha_op:=coalesce((p_datos->>'fecha')::date,(now() at time zone 'America/La_Paz')::date);
 if fecha_op>(now() at time zone 'America/La_Paz')::date then raise exception 'La fecha no puede ser futura.'; end if;

 if p_accion in ('editar_estanque','reactivar_estanque','eliminar_estanque','desactivar_estanque') then
   estanque:=(p_datos->>'estanque_id')::uuid;
   select to_jsonb(e) into antes from public.estanques e where e.id=estanque for update;
   if not found then raise exception 'El estanque no existe.'; end if;
   entidad:='estanque';
   if p_accion='editar_estanque' then
     codigo:=upper(trim(p_datos->>'codigo'));
     if coalesce(codigo,'')='' or coalesce(trim(p_datos->>'nombre'),'')='' then raise exception 'Completa el código y nombre del estanque.'; end if;
     if exists(select 1 from public.estanques e where e.codigo=operacion.codigo and e.id<>estanque) then raise exception 'Ese código de estanque ya existe.'; end if;
     cant:=lagos_private.entero_positivo(p_datos->>'capacidad');
     update public.estanques set codigo=operacion.codigo,nombre=trim(p_datos->>'nombre'),capacidad=cant where id=estanque;
   elsif p_accion='reactivar_estanque' then
     if (antes->>'activo')::boolean then raise exception 'El estanque ya está activo.'; end if;
     update public.estanques set activo=true where id=estanque;
   elsif p_accion='desactivar_estanque' then
     if not (antes->>'activo')::boolean then raise exception 'El estanque ya está inactivo.'; end if;
     if exists(select 1 from public.lotes where estanque_id=estanque and saldo_actual>0) then raise exception 'El estanque todavía tiene peces. Trasládalos antes de desactivarlo.'; end if;
     update public.estanques set activo=false where id=estanque;
   else
     motivo:=trim(p_datos->>'motivo');
     if coalesce(motivo,'')='' then raise exception 'Indica el motivo de eliminación.'; end if;
     if exists(select 1 from public.lotes where estanque_id=estanque)
       or exists(select 1 from public.movimientos_lote where estanque_origen_id=estanque)
       or exists(select 1 from public.destinos_movimiento where estanque_destino_id=estanque)
       or exists(select 1 from public.mediciones_agua where estanque_id=estanque)
       or exists(select 1 from public.tratamientos where estanque_id=estanque)
       or exists(select 1 from public.suministros_alimento where estanque_id=estanque)
       or exists(select 1 from public.historial_mantenimiento h where h.entidad='lote' and (h.antes->>'estanque_id'=estanque::text or h.despues->>'estanque_id'=estanque::text)) then
       raise exception 'Este estanque tiene historial. Desactívalo en lugar de eliminarlo.';
     end if;
     delete from public.estanques where id=estanque;
   end if;
   resultado:=estanque;
   select to_jsonb(e) into despues from public.estanques e where e.id=estanque;
 elsif p_accion in ('editar_lote','anular_lote','eliminar_lote') then
   select * into origen from public.lotes where id=(p_datos->>'lote_id')::uuid for update;
   if not found then raise exception 'El lote no existe.'; end if;
   antes:=to_jsonb(origen); entidad:='lote';
   con_historial:=origen.lote_origen_id is not null
     or exists(select 1 from public.lotes where lote_origen_id=origen.id)
     or exists(select 1 from public.movimientos_lote where lote_origen_id=origen.id)
     or exists(select 1 from public.destinos_movimiento where lote_destino_id=origen.id)
     or exists(select 1 from public.mortalidades where lote_id=origen.id)
     or exists(select 1 from public.tratamientos where lote_id=origen.id);
   if p_accion='editar_lote' then
     if origen.anulado_en is not null then raise exception 'No es posible editar un lote anulado.'; end if;
     codigo:=upper(trim(p_datos->>'codigo'));
     if coalesce(codigo,'')='' or coalesce(trim(p_datos->>'procedencia'),'')='' then raise exception 'Completa el código y procedencia del lote.'; end if;
     if exists(select 1 from public.lotes l where l.estanque_id=origen.estanque_id and l.codigo=operacion.codigo and l.id<>origen.id) then raise exception 'Ese código ya existe en el estanque seleccionado; ingresa otro.'; end if;
     if con_historial and trim(p_datos->>'procedencia')<>origen.procedencia then raise exception 'La procedencia no se puede cambiar cuando hay historial asociado.'; end if;
     update public.lotes set codigo=operacion.codigo,procedencia=trim(p_datos->>'procedencia') where id=origen.id;
   elsif p_accion='anular_lote' then
     motivo:=trim(p_datos->>'motivo');
     if coalesce(motivo,'')='' then raise exception 'Indica el motivo de la anulación.'; end if;
     if origen.anulado_en is not null then raise exception 'El lote ya fue anulado.'; end if;
     if con_historial or origen.saldo_actual<>origen.cantidad_inicial then raise exception 'El lote tiene movimientos o registros asociados. Revisa su historial; no se puede anular el alta directamente.'; end if;
     update public.lotes set saldo_actual=0,anulado_en=now(),anulado_por=actor,motivo_anulacion=motivo where id=origen.id;
   else
     motivo:=trim(p_datos->>'motivo');
     if coalesce(motivo,'')='' then raise exception 'Indica el motivo de eliminación.'; end if;
     if con_historial or origen.saldo_actual<>0 or origen.anulado_en is null then raise exception 'Solo se puede eliminar un lote anulado sin peces ni dependencias. El historial se conservará.'; end if;
     delete from public.lotes where id=origen.id;
   end if;
   resultado:=origen.id;
   select to_jsonb(l) into despues from public.lotes l where l.id=resultado;
 elsif p_accion='nuevo_estanque' then
   codigo:=upper(trim(p_datos->>'codigo'));
   if coalesce(codigo,'')='' or coalesce(trim(p_datos->>'nombre'),'')='' then raise exception 'Completa el código y nombre del estanque.'; end if;
   if exists(select 1 from public.estanques where estanques.codigo=operacion.codigo) then raise exception 'Ese código de estanque ya existe.'; end if;
   cant:=lagos_private.entero_positivo(p_datos->>'capacidad');
   if p_datos->>'activo' not in ('true','false') or p_datos->>'activo' is null then raise exception 'Selecciona el estado del estanque.'; end if;
   insert into public.estanques(codigo,nombre,capacidad,activo) values(codigo,trim(p_datos->>'nombre'),cant,(p_datos->>'activo')::boolean) returning id into resultado;
 elsif p_accion='anular_movimiento' then
   if coalesce(trim(p_datos->>'motivo'),'')='' then raise exception 'Indica el motivo de la anulación.'; end if;
   select * into mov from public.movimientos_lote where id=(p_datos->>'movimiento_id')::uuid for update;
   if not found or mov.anulado_en is not null then raise exception 'El movimiento no existe o ya fue anulado.'; end if;
   select * into origen from public.lotes where id=mov.lote_origen_id for update;
   if not exists(select 1 from public.estanques where id=origen.estanque_id and activo) or exists(select 1 from public.lotes where estanque_id=origen.estanque_id and saldo_actual>0 and especie_id<>origen.especie_id) then raise exception 'No se pueden devolver peces al estanque de origen en su estado actual.'; end if;
   for dd in select * from public.destinos_movimiento where movimiento_id=mov.id loop
     if not exists(select 1 from public.lotes where id=dd.lote_destino_id and saldo_actual>=dd.cantidad)
       or exists(select 1 from public.movimientos_lote m where m.lote_origen_id=dd.lote_destino_id and m.creado_en>=mov.creado_en and m.id<>mov.id)
       or exists(select 1 from public.destinos_movimiento d join public.movimientos_lote m on m.id=d.movimiento_id where d.lote_destino_id=dd.lote_destino_id and m.creado_en>=mov.creado_en and m.id<>mov.id)
       or exists(select 1 from public.mortalidades where lote_id=dd.lote_destino_id and creado_en>=mov.creado_en)
       or exists(select 1 from public.tratamientos where lote_id=dd.lote_destino_id and creado_en>=mov.creado_en) then
       raise exception 'No se puede anular: el destino tiene actividad posterior o saldo insuficiente. Conserva el historial y revisa los movimientos relacionados.';
     end if;
     update public.lotes set saldo_actual=saldo_actual-dd.cantidad where id=dd.lote_destino_id;
     total:=total+dd.cantidad;
   end loop;
   update public.lotes set saldo_actual=saldo_actual+total::integer where id=origen.id;
   update public.movimientos_lote set anulado_en=now(),anulado_por=actor,motivo_anulacion=trim(p_datos->>'motivo') where id=mov.id returning id into resultado;
 elsif p_accion='alta' then
   estanque:=(p_datos->>'estanque_id')::uuid; especie:=(p_datos->>'especie_id')::uuid;
   cant:=lagos_private.entero_positivo(p_datos->>'cantidad');
   perform 1 from public.estanques where id=estanque and activo for update;
   if not found or not exists(select 1 from public.especies where id=especie and activo) then raise exception 'Catálogo inválido o inactivo.'; end if;
   if exists(select 1 from public.lotes where estanque_id=estanque and saldo_actual>0 and especie_id<>especie) then raise exception 'La demo no admite mezclar especies.'; end if;
   if exists(select 1 from public.lotes l where l.estanque_id=estanque and l.codigo=upper(trim(p_datos->>'codigo'))) then raise exception 'Ese código ya existe en el estanque seleccionado; ingresa otro.'; end if;
   insert into public.lotes(codigo,especie_id,estanque_id,procedencia,fecha_siembra,cantidad_inicial,saldo_actual,creado_por)
   values(upper(trim(p_datos->>'codigo')),especie,estanque,trim(p_datos->>'procedencia'),fecha_op,cant,cant,actor) returning id into resultado;

 elsif p_accion in ('traslado','division','mortalidad') then
   select * into origen from public.lotes where id=(p_datos->>'lote_id')::uuid for update;
   if not found or origen.saldo_actual<=0 then raise exception 'Lote sin saldo disponible.'; end if;
   if fecha_op<origen.fecha_siembra then raise exception 'Fecha anterior a la siembra.'; end if;
   if not exists(select 1 from public.estanques where id=origen.estanque_id and activo) then raise exception 'Estanque de origen inactivo.'; end if;
   if p_accion='mortalidad' then
     cant:=lagos_private.entero_positivo(p_datos->>'cantidad');
     if cant>origen.saldo_actual then raise exception 'Saldo insuficiente.'; end if;
     insert into public.mortalidades(lote_id,fecha,causa,cantidad,autor_id,solicitud_id)
     values(origen.id,fecha_op,trim(p_datos->>'causa'),cant,actor,p_solicitud) returning id into resultado;
     update public.lotes set saldo_actual=saldo_actual-cant where id=origen.id;
   else
     if jsonb_typeof(p_datos->'destinos') is distinct from 'array' or jsonb_array_length(p_datos->'destinos')<1 then raise exception 'Agregá un destino.'; end if;
     if p_accion='traslado' and jsonb_array_length(p_datos->'destinos')<>1 then raise exception 'Un traslado tiene un único destino.'; end if;
     -- Orden estable de locks de estanques para concurrencia y mezcla de especies.
     perform 1 from public.estanques e where e.id in (select (x->>'estanque_id')::uuid from jsonb_array_elements(p_datos->'destinos') x) order by e.id for update;
     for destino in select * from jsonb_array_elements(p_datos->'destinos') loop
       cant:=lagos_private.entero_positivo(destino->>'cantidad'); total:=total+cant;
       estanque:=(destino->>'estanque_id')::uuid;
       if estanque=origen.estanque_id or not exists(select 1 from public.estanques where id=estanque and activo) then raise exception 'Destino inválido o igual al origen.'; end if;
       if exists(select 1 from public.lotes where estanque_id=estanque and saldo_actual>0 and especie_id<>origen.especie_id) then raise exception 'La demo no admite mezclar especies.'; end if;
     end loop;
     if total>origen.saldo_actual then raise exception 'Saldo insuficiente.'; end if;
     insert into public.movimientos_lote(tipo,lote_origen_id,estanque_origen_id,fecha,autor_id,solicitud_id)
     values(p_accion,origen.id,origen.estanque_id,fecha_op,actor,p_solicitud) returning id into resultado;
     for destino in select * from jsonb_array_elements(p_datos->'destinos') loop
       cant:=lagos_private.entero_positivo(destino->>'cantidad'); estanque:=(destino->>'estanque_id')::uuid;
       codigo:=upper(trim(destino->>'codigo'));
       if nullif(destino->>'lote_destino_id','') is not null then
         if p_accion<>'traslado' then raise exception 'La división requiere crear sublotes nuevos.'; end if;
         nuevo:=(destino->>'lote_destino_id')::uuid;
         if not exists(select 1 from public.lotes where id=nuevo and estanque_id=estanque and especie_id=origen.especie_id and saldo_actual>0 and fecha_siembra<=fecha_op) then raise exception 'El lote de destino debe estar activo, ser de la misma especie y pertenecer al estanque seleccionado.'; end if;
         update public.lotes set saldo_actual=saldo_actual+cant where id=nuevo;
       else
         if coalesce(codigo,'')='' then raise exception 'Ingresa el código del sublote.'; end if;
         if exists(select 1 from public.lotes l where l.estanque_id=estanque and l.codigo=operacion.codigo) then raise exception 'Ese código ya existe en el estanque seleccionado; ingresa otro.'; end if;
         insert into public.lotes(codigo,especie_id,estanque_id,procedencia,fecha_siembra,cantidad_inicial,saldo_actual,lote_origen_id,creado_por)
         values(codigo,origen.especie_id,estanque,origen.procedencia,origen.fecha_siembra,cant,cant,origen.id,actor) returning id into nuevo;
       end if;
       insert into public.destinos_movimiento(movimiento_id,estanque_destino_id,lote_destino_id,cantidad) values(resultado,estanque,nuevo,cant);
     end loop;
     update public.lotes set saldo_actual=saldo_actual-total::integer where id=origen.id;
   end if;
 else
   estanque:=(p_datos->>'estanque_id')::uuid;
   if not exists(select 1 from public.estanques where id=estanque and activo) then raise exception 'Estanque inválido o inactivo.'; end if;
   if p_accion='agua' then
     temp:=(p_datos->>'temperatura')::numeric; phv:=(p_datos->>'ph')::numeric; ox:=(p_datos->>'oxigeno_disuelto')::numeric;
     am:=(p_datos->>'amonio')::numeric; ni:=(p_datos->>'nitritos')::numeric; tu:=(p_datos->>'turbidez')::numeric;
     if (p_datos->>'medido_en')::timestamptz>now() then raise exception 'Medición futura.'; end if;
     insert into public.mediciones_agua(estanque_id,medido_en,responsable_id,autor_id,temperatura,ph,oxigeno_disuelto,amonio,nitritos,turbidez,estado_alerta)
     values(estanque,(p_datos->>'medido_en')::timestamptz,actor,actor,temp,phv,ox,am,ni,tu,
       case when temp between 18 and 30 and phv between 6.5 and 8.5 and ox between 4 and 11 and am between 0 and .5 and ni between 0 and .2 and tu between 0 and 15
       then 'Dentro de rango demo' else 'Fuera de rango demo' end) returning id into resultado;
   elsif p_accion='tratamiento' then
     nuevo:=nullif(p_datos->>'lote_id','')::uuid;
     if nuevo is not null and not exists(select 1 from public.lotes where id=nuevo and estanque_id=estanque and anulado_en is null) then raise exception 'Lote fuera del estanque.'; end if;
     insert into public.tratamientos(estanque_id,lote_id,producto,cantidad,unidad,fecha,responsable_id,autor_id)
     values(estanque,nuevo,trim(p_datos->>'producto'),nullif(p_datos->>'cantidad','')::numeric,nullif(trim(p_datos->>'unidad'),''),fecha_op,actor,actor) returning id into resultado;
   elsif p_accion='alimentacion' then
     nuevo:=(p_datos->>'tipo_alimento_id')::uuid;
     if not exists(select 1 from public.tipos_alimento where id=nuevo and activo) then raise exception 'Alimento inválido.'; end if;
     insert into public.suministros_alimento(estanque_id,tipo_alimento_id,fecha,cantidad,unidad,responsable_id,autor_id)
     values(estanque,nuevo,fecha_op,(p_datos->>'cantidad')::numeric,trim(p_datos->>'unidad'),actor,actor) returning id into resultado;
   else raise exception 'Operación no reconocida.';
   end if;
 end if;
 if entidad is not null then
   insert into public.historial_mantenimiento(entidad,entidad_id,accion,autor_id,responsable,motivo,antes,despues)
   values(entidad,resultado,p_accion,actor,(select nombre_visible from public.perfiles where id=actor),motivo,antes,despues);
 end if;
 update lagos_private.solicitudes s set resultado=operacion.resultado where s.actor=operacion.actor and s.id=p_solicitud;
 return resultado;
end $$;
commit;
