# 05 · Arquitectura, entorno y despliegue

Decisión adoptada: una web responsiva, sin app nativa ni servidor Express separado. Arquitectura en capas: presentación, coordinación/reglas y persistencia. La infraestructura de la demo es distinta de un piloto productivo.

| Capa o herramienta | Decisión |
|---|---|
| Cliente | React, TypeScript, Vite, Material UI, React Router y @supabase/supabase-js. Separar vistas/componentes de validación, acceso y llamadas. Un tema único para todos los tamaños de pantalla. |
| Reglas de dominio | PostgreSQL en Supabase para escrituras críticas: saldos, movimientos y autorización. Los mensajes de la UI explican la regla, no sustituyen restricciones ni controles del servidor. |
| Datos y usuarios | Supabase PostgreSQL, Supabase Auth y políticas RLS. Configurar por ambiente y documentar roles y ámbito autorizado. |
| Entorno | Node.js dentro de Docker. Definir una versión soportada en el Dockerfile al implementar y fijar dependencias con lockfile. VS Code, Git y GitHub para trabajo/versionado. |
| Publicación | Firebase Hosting para archivos estáticos de dist. Firebase no aloja el contenedor ni provee la base o el inicio de sesión de este proyecto. |

## Flujo y configuración

1. Usar un contenedor frontend para desarrollo y para un build reproducible; documentar el modo de construir y obtener dist. No exigir Docker Compose ni un contenedor de base de datos mientras se use Supabase gestionado.
2. Compilar con Vite las variables públicas correspondientes al ambiente. Incluir .env.example con nombres como VITE_SUPABASE_URL y VITE_SUPABASE_PUBLISHABLE_KEY, sin valores privados y sin versionar .env.local. Cualquier variable usada por el bundle se considera pública.
3. Configurar Firebase Hosting para publicar dist y resolver rutas de cliente al documento de entrada cuando corresponda. Mantener activos estáticos disponibles; probar abrir y recargar una ruta interna como /lotes/:id.
4. En Supabase Auth, configurar los orígenes o destinos de redirección que correspondan al método de inicio de sesión que se adopte. Autorizar el sitio real y el entorno de prueba; no ampliar listas de acceso innecesariamente.
5. El despliegue público y cualquier cambio remoto se ejecutan solo con proyecto y permisos confirmados. Probar en demo antes de promover. No asumir que ya existen un dominio, un proyecto Supabase, un proyecto Firebase ni un despliegue funcionando.

## Entregables técnicos al implementar

README de arranque y demo, lockfile, Dockerfile y .dockerignore, .env.example, firebase.json, migraciones y semilla de prueba, y registro de QA. No requiere Firebase Auth, Firestore, Cloud Run ni una app nativa para el alcance inicial.

Referencias oficiales: [Vite y salida estática](https://vite.dev/guide/static-deploy), [Firebase Hosting](https://firebase.google.com/docs/hosting/full-config?hl=es), [Supabase Auth](https://supabase.com/docs/guides/auth), [claves](https://supabase.com/docs/guides/getting-started/api-keys) y [funciones PostgreSQL](https://supabase.com/docs/guides/database/functions).
