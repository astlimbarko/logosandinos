-- Lagos Andinos: academic isolated demo. Apply only to the confirmed demo project.
begin;
create schema if not exists lagos_private;
revoke all on schema lagos_private from public, anon;
grant usage on schema lagos_private to authenticated;

create table public.perfiles (
 id uuid primary key references auth.users(id) on delete restrict,
 nombre_visible text not null, rol text not null check (rol in ('FUNCIONARIO','ADMINISTRADOR')),
 activo boolean not null default true
);
create table public.especies(id uuid primary key default gen_random_uuid(),nombre text unique not null,activo boolean not null default true);
create table public.estanques(id uuid primary key default gen_random_uuid(),codigo text unique not null,nombre text not null,activo boolean not null default true);
create table public.tipos_alimento(id uuid primary key default gen_random_uuid(),nombre text unique not null,activo boolean not null default true);
create table public.lotes(
 id uuid primary key default gen_random_uuid(), codigo text not null check (codigo=upper(trim(codigo)) and length(codigo)>0),
 especie_id uuid not null references especies(id), estanque_id uuid not null references estanques(id),
 procedencia text not null check(length(trim(procedencia))>0), fecha_siembra date not null,
 cantidad_inicial integer not null check(cantidad_inicial>0), saldo_actual integer not null check(saldo_actual>=0 and saldo_actual<=cantidad_inicial),
 estado text generated always as (case when saldo_actual=0 then 'Sin saldo' else 'Activo' end) stored,
 lote_origen_id uuid references lotes(id), creado_por uuid not null references perfiles(id),
 creado_en timestamptz not null default now(), unique(estanque_id,codigo),
 check(lote_origen_id is null or lote_origen_id<>id)
);
create table public.movimientos_lote(
 id uuid primary key default gen_random_uuid(), tipo text not null check(tipo in ('traslado','division')),
 lote_origen_id uuid not null references lotes(id), estanque_origen_id uuid not null references estanques(id),
 fecha date not null, autor_id uuid not null references perfiles(id), creado_en timestamptz default now(), solicitud_id uuid not null unique
);
create table public.destinos_movimiento(
 id uuid primary key default gen_random_uuid(), movimiento_id uuid not null references movimientos_lote(id),
 estanque_destino_id uuid not null references estanques(id), lote_destino_id uuid not null references lotes(id),
 cantidad integer not null check(cantidad>0)
);
create table public.mortalidades(
 id uuid primary key default gen_random_uuid(), lote_id uuid not null references lotes(id), fecha date not null,
 causa text not null check(length(trim(causa))>0), cantidad integer not null check(cantidad>0),
 autor_id uuid not null references perfiles(id), creado_en timestamptz default now(), solicitud_id uuid not null unique
);
create table public.mediciones_agua(
 id uuid primary key default gen_random_uuid(), estanque_id uuid not null references estanques(id),
 medido_en timestamptz not null, responsable_id uuid not null references perfiles(id),
 autor_id uuid not null references perfiles(id), creado_en timestamptz default now(),
 temperatura numeric not null check(temperatura between 0 and 60), ph numeric not null check(ph between 0 and 14),
 oxigeno_disuelto numeric not null check(oxigeno_disuelto>=0), amonio numeric not null check(amonio>=0),
 nitritos numeric not null check(nitritos>=0), turbidez numeric not null check(turbidez>=0),
 estado_alerta text not null check(estado_alerta in ('Dentro de rango demo','Fuera de rango demo')),
 version_umbral text not null default 'DEMO-1'
);
create table public.tratamientos(
 id uuid primary key default gen_random_uuid(), estanque_id uuid not null references estanques(id),
 lote_id uuid references lotes(id), producto text not null check(length(trim(producto))>0),
 cantidad numeric check(cantidad>0), unidad text, fecha date not null, responsable_id uuid not null references perfiles(id),
 autor_id uuid not null references perfiles(id), creado_en timestamptz default now(),
 check ((cantidad is null and unidad is null) or (cantidad is not null and length(trim(unidad))>0))
);
create table public.suministros_alimento(
 id uuid primary key default gen_random_uuid(), estanque_id uuid not null references estanques(id),
 tipo_alimento_id uuid not null references tipos_alimento(id), fecha date not null,
 cantidad numeric not null check(cantidad>0), unidad text not null check(length(trim(unidad))>0),
 responsable_id uuid not null references perfiles(id), autor_id uuid not null references perfiles(id), creado_en timestamptz default now()
);
create table lagos_private.solicitudes(
 actor uuid not null references public.perfiles(id), id uuid not null, accion text not null, datos jsonb not null,
 resultado uuid, primary key(actor,id)
);

-- Solo los perfiles activos de la demostración pueden consultar. Todas las escrituras
-- operativas pasan por la función transaccional; no hay permisos CRUD en tablas.
alter table public.perfiles enable row level security;
revoke all on public.perfiles from anon, authenticated;
grant select on public.perfiles to authenticated;
create policy perfil_propio on public.perfiles for select to authenticated using (id=(select auth.uid()) and activo);
do $$
declare t text;
begin
 foreach t in array array['especies','estanques','tipos_alimento','lotes','movimientos_lote','destinos_movimiento','mortalidades','mediciones_agua','tratamientos','suministros_alimento'] loop
   execute format('alter table public.%I enable row level security',t);
   execute format('revoke all on public.%I from anon, authenticated',t);
   execute format('grant select on public.%I to authenticated',t);
   execute format('create policy lectura_demo on public.%I for select to authenticated using (exists(select 1 from public.perfiles where id=(select auth.uid()) and activo))',t);
 end loop;
end $$;
create index lotes_estanque on lotes(estanque_id);
create index lotes_origen on lotes(lote_origen_id);
create index movimientos_origen on movimientos_lote(lote_origen_id,fecha);
create index destinos_movimiento_fk on destinos_movimiento(movimiento_id);
create index mortalidad_lote on mortalidades(lote_id,fecha);
create index mediciones_estanque on mediciones_agua(estanque_id,medido_en);
create index tratamientos_estanque on tratamientos(estanque_id,fecha);
create index tratamientos_lote on tratamientos(lote_id,fecha);
create index alimento_estanque on suministros_alimento(estanque_id,fecha);

create function lagos_private.entero_positivo(v text) returns integer
language plpgsql immutable set search_path='' as $$
begin
 if v is null or v !~ '^[0-9]+$' or v::numeric>2147483647 or v::numeric<1 then
   raise exception 'La cantidad de peces debe ser un entero positivo.';
 end if;
 return v::integer;
end $$;
revoke all on function lagos_private.entero_positivo(text) from public, anon, authenticated;

create function lagos_private.operar(p_accion text,p_datos jsonb,p_solicitud uuid) returns uuid
language plpgsql security definer set search_path='' as $$
<<operacion>>
declare
 actor uuid:=auth.uid(); origen public.lotes%rowtype; destino jsonb; cant integer; total bigint:=0;
 estanque uuid; especie uuid; nuevo uuid; resultado uuid; fecha_op date; codigo text;
 previo lagos_private.solicitudes%rowtype; temp numeric; phv numeric; ox numeric; am numeric; ni numeric; tu numeric;
begin
 if actor is null or not exists(select 1 from public.perfiles where id=actor and rol='FUNCIONARIO' and activo) then
   raise exception 'No estás autorizado a registrar operaciones.' using errcode='42501';
 end if;
 if p_solicitud is null or p_datos is null then raise exception 'Solicitud inválida.'; end if;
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

 if p_accion='alta' then
   estanque:=(p_datos->>'estanque_id')::uuid; especie:=(p_datos->>'especie_id')::uuid;
   cant:=lagos_private.entero_positivo(p_datos->>'cantidad');
   perform 1 from public.estanques where id=estanque and activo for update;
   if not found or not exists(select 1 from public.especies where id=especie and activo) then raise exception 'Catálogo inválido o inactivo.'; end if;
   if exists(select 1 from public.lotes where estanque_id=estanque and saldo_actual>0 and especie_id<>especie) then raise exception 'La demo no admite mezclar especies.'; end if;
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
       insert into public.lotes(codigo,especie_id,estanque_id,procedencia,fecha_siembra,cantidad_inicial,saldo_actual,lote_origen_id,creado_por)
       values(codigo,origen.especie_id,estanque,origen.procedencia,origen.fecha_siembra,cant,cant,origen.id,actor) returning id into nuevo;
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
     if nuevo is not null and not exists(select 1 from public.lotes where id=nuevo and estanque_id=estanque) then raise exception 'Lote fuera del estanque.'; end if;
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
 update lagos_private.solicitudes s set resultado=operacion.resultado where s.actor=operacion.actor and s.id=p_solicitud;
 return resultado;
end $$;
revoke all on function lagos_private.operar(text,jsonb,uuid) from public, anon;
grant execute on function lagos_private.operar(text,jsonb,uuid) to authenticated;
create function public.operar(p_accion text,p_datos jsonb,p_solicitud uuid) returns uuid
language sql security invoker set search_path='' as $$ select lagos_private.operar(p_accion,p_datos,p_solicitud) $$;
revoke all on function public.operar(text,jsonb,uuid) from public, anon;
grant execute on function public.operar(text,jsonb,uuid) to authenticated;

insert into especies(nombre) values('Tilapia'),('Trucha'),('Carpa');
insert into estanques(codigo,nombre) values('E-01','Estanque 01'),('E-02','Estanque 02'),('E-03','Estanque 03'),('E-04','Estanque 04'),('E-05','Estanque 05');
insert into tipos_alimento(nombre) values('Alimento demo inicio'),('Alimento demo engorde');
commit;
