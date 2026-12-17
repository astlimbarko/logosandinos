-- Optional academic seed. Requires the migration and both confirmed demo profiles.
-- This script intentionally refuses to seed a nonempty lot catalog.
begin;
select set_config('request.jwt.claim.sub',
  (select id::text from public.perfiles where nombre_visible='Richard' and rol='FUNCIONARIO' and activo limit 1),true);
set local role authenticated;
do $$
declare e1 uuid;e2 uuid;e3 uuid;e4 uuid;e5 uuid;t uuid;r uuid;c uuid;food uuid;lot uuid;
  fecha date:=(now() at time zone 'America/La_Paz')::date-1;
  request uuid:=gen_random_uuid(); payload jsonb; mov uuid;
begin
 if exists(select 1 from public.lotes) then raise exception 'El catálogo de lotes ya tiene datos; no ejecutar la semilla nuevamente.'; end if;
 select id into e1 from public.estanques where codigo='E-01';
 select id into e2 from public.estanques where codigo='E-02';
 select id into e3 from public.estanques where codigo='E-03';
 select id into e4 from public.estanques where codigo='E-04';
 select id into e5 from public.estanques where codigo='E-05';
 select id into t from public.especies where nombre='Tilapia';
 select id into r from public.especies where nombre='Trucha';
 select id into c from public.especies where nombre='Carpa';
 select id into food from public.tipos_alimento where nombre='Alimento demo inicio';
 lot:=public.operar('alta',jsonb_build_object('codigo','DEMO-100','especie_id',t,'estanque_id',e1,'procedencia','Origen ficticio de demostración','fecha',fecha-10,'cantidad','1000'),gen_random_uuid());
 perform public.operar('alta',jsonb_build_object('codigo','DEMO-200','especie_id',r,'estanque_id',e2,'procedencia','Origen ficticio de demostración','fecha',fecha-8,'cantidad','650'),gen_random_uuid());
 perform public.operar('alta',jsonb_build_object('codigo','DEMO-300','especie_id',c,'estanque_id',e3,'procedencia','Origen ficticio de demostración','fecha',fecha-7,'cantidad','420'),gen_random_uuid());
 payload:=jsonb_build_object('lote_id',lot,'fecha',fecha,'destinos',jsonb_build_array(jsonb_build_object('codigo','DEMO-100-T','estanque_id',e4,'cantidad','300')));
 mov:=public.operar('traslado',payload,request);
 if public.operar('traslado',payload,request)<>mov then raise exception 'Idempotencia incumplida'; end if;
 perform public.operar('division',jsonb_build_object('lote_id',lot,'fecha',fecha,'destinos',jsonb_build_array(jsonb_build_object('codigo','DEMO-100-D','estanque_id',e5,'cantidad','200'))),gen_random_uuid());
 perform public.operar('mortalidad',jsonb_build_object('lote_id',lot,'fecha',fecha,'cantidad','12','causa','Evento ficticio'),gen_random_uuid());
 perform public.operar('agua',jsonb_build_object('estanque_id',e1,'medido_en',now()-interval '1 hour','temperatura','20','ph','7.2','oxigeno_disuelto','7','amonio','0.1','nitritos','0.02','turbidez','3'),gen_random_uuid());
 perform public.operar('agua',jsonb_build_object('estanque_id',e2,'medido_en',now()-interval '2 hours','temperatura','22','ph','7.1','oxigeno_disuelto','7','amonio','0.1','nitritos','0.02','turbidez','20'),gen_random_uuid());
 perform public.operar('tratamiento',jsonb_build_object('estanque_id',e1,'lote_id',lot,'fecha',fecha,'producto','Registro simulado, sin aplicación real','cantidad','','unidad',''),gen_random_uuid());
 perform public.operar('alimentacion',jsonb_build_object('estanque_id',e1,'tipo_alimento_id',food,'fecha',fecha,'cantidad','5','unidad','kg'),gen_random_uuid());
 if (select saldo_actual from public.lotes where id=lot)<>488 then raise exception 'Saldo incorrecto'; end if;
 if (select sum(saldo_actual) from public.lotes)<>2058 then raise exception 'Conservación de saldo incumplida'; end if;
end $$;
commit;
select (select count(*) from public.lotes) as lotes,(select sum(saldo_actual) from public.lotes) as peces,(select count(*) from public.mediciones_agua) as mediciones,(select count(*) from public.movimientos_lote) as movimientos;
