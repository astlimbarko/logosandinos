-- Después de crear las DOS cuentas de demostración en Auth > Users.
-- Utilizar únicamente el proyecto aislado de Lagos Andinos.
insert into public.perfiles(id,nombre_visible,rol)
select id,case email when 'richard@example.com' then 'Richard' else 'Gonzalo' end,
       case email when 'richard@example.com' then 'FUNCIONARIO' else 'ADMINISTRADOR' end
from auth.users where email in ('richard@example.com','gonzalo@example.com')
on conflict(id) do update set nombre_visible=excluded.nombre_visible,rol=excluded.rol,activo=true;
