# Lagos Andinos

Sistema web de gestión acuícola · demostración académica.

**Estado: en desarrollo.** React + TypeScript + Vite + Material UI + Supabase. Firebase Hosting sirve el frontend. No usar datos reales: las contraseñas de demo se muestran como ayuda y no ofrecen privacidad en un sitio público.

## Arranque local

1. Node.js 24, npm.
2. Ejecutar `npm ci`.
3. Copiar `.env.example` a `.env.local` y completar la URL y clave **pública** del proyecto exclusivo de Lagos Andinos. Nunca usar service_role ni claves secretas en Vite.
4. En Supabase, ejecutar la migración de `supabase/migrations/`, solo en un proyecto vacío de demo. Desde Authentication → Users, crear las dos cuentas de prueba con correo ficticio y confirmar el email manualmente. Usar identificadores internos según `supabase/seed_profiles.sql`, con las contraseñas temporales acordadas fuera del repositorio. Ejecutar después `supabase/seed_profiles.sql`.
5. `npm run dev` y abrir la URL indicada. Inicio por nombre de usuario. FUNCIONARIO registra los procesos; ADMINISTRADOR consulta el dashboard e información.
6. `npm test` valida la migración en PostgreSQL local embebido, `npm run build` genera `dist/`.

Los rangos del agua **DEMO-1** son valores ficticios y no constituyen recomendaciones reales. Las cuentas de demo y su contraseña deben retirarse al finalizar la evaluación.

## Docker y Firebase

`docker build --build-arg VITE_SUPABASE_URL=<url-publica> --build-arg VITE_SUPABASE_PUBLISHABLE_KEY=<clave-publica> -t lagosandinos .`

`docker run --rm -p 8080:80 lagosandinos`

Configurar las variables para el build local, autenticar Firebase CLI (`firebase login`), generar `dist` y, con autorización, ejecutar `firebase deploy --only hosting --project lagosandina`. El sitio esperado es https://lagosandina.web.app.

## Especificación

- [SPEC](SPEC.md) · [AGENTS.md](AGENTS.md)
- [Requerimientos](01-requerimientos.md) · [Arquitectura](05-arquitectura-y-despliegue.md) · [Decisiones](08-decisiones-y-pendientes.md)
- [Prototipos](docs/prototipos) · [Pruebas](06-pruebas-y-trazabilidad.md)

## Semilla académica opcional

Después de crear las cuentas y perfiles, `supabase/seed_demo.sql` genera un conjunto ficticio con cinco lotes, dos movimientos, agua, mortalidad, tratamiento y alimentación por la RPC. No ejecutarlo en una base con lotes existentes. Se verificó en el proyecto de demo el 17/12/2026. La base real no se usa.
