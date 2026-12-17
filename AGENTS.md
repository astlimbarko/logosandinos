# Guía de trabajo para Codex

1. Leer [SPEC.md](SPEC.md) y [08-decisiones-y-pendientes.md](08-decisiones-y-pendientes.md) antes de tocar código. Si ya hay un repositorio, inspeccionar su estructura, sus instrucciones locales y el estado de Git; conservar lo que funciona.
2. Mantener H01–H07 y el dashboard administrativo de consulta aprobado como alcance. Resolver el producto por incrementos verificables y no traducir estimaciones académicas a fechas, asignaciones ni promesas.
3. No convertir propuestas en políticas reales. Si una decisión está bloqueada, indicar qué historia y prueba afecta, avanzar con lo independiente y no cerrar la historia con datos simulados. Un modo de prueba con datos ficticios no reemplaza el comportamiento final.
4. Seguir los IDs de historias, reglas y pruebas en código, tareas y reportes. No copiar las maquetas como imágenes en la interfaz: construir controles accesibles y responsivos. Usar los PNG solo como referencia.
5. Conservar la integridad del saldo en PostgreSQL. No hacer débito y crédito como peticiones separadas desde React. Aplicar permisos por operación en la base; ocultar un botón no concede ni revoca acceso.
6. Usar únicamente datos ficticios y un entorno de desarrollo o demo autorizado. No pedir ni exponer credenciales de servicio. No tocar bases de producción, publicar en Firebase ni enviar entregas sin autorización expresa y destino confirmado.
7. Para un cambio, verificar el flujo desde el navegador y las reglas de datos con las pruebas ya definidas. Registrar resultado real: aprobado, fallido, bloqueado o no ejecutado. No inferir aprobación de una captura.
8. Entregar la aplicación con un README reproducible, un archivo .env.example sin valores secretos, migraciones versionadas, datos semilla de demo, Dockerfile y configuración de Firebase Hosting. Esos son productos de la implementación, no vienen creados en este paquete de specs.
