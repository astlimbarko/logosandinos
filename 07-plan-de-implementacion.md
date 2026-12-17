# 07 · Plan de implementación y definición de terminado

La lista ordena el trabajo para la IA y el equipo; no asigna horas, personas ni fechas. No tomar una historia como completada antes de ejecutar sus pruebas.

1. **Base común.** Revisar repo y decisiones (D01–D06). Crear o adaptar React/TypeScript/Vite/MUI, navegación base y tema. Preparar Dockerfile, lockfile, archivo de variables públicas de ejemplo y configuración separada de demo. Crear catálogos, autenticación y políticas mínimas de prueba. Nunca sembrar cuentas o datos en producción.
2. **I1 · Alta y consulta.** Completar listado, alta y detalle (H01), validar código por estanque y ejecutar CP-01/02. Preparar movimientos con IDs estables, transacción y control de saldo.
3. **I1 · Movimientos.** Implementar división consistente (H03, CP-04 y atomicidad). Implementar el traslado parcial H02 creando un sublote trazable según D01 aprobado; no sustituirlo por un cambio de estanque sin conciliación. Cerrar I1 con pruebas de concurrencia y autorización, mostrando el saldo observado y el destino trazable.
4. **I2 · Registros operativos.** Añadir mortalidad, medición de agua, tratamiento y alimentación, con sus vistas, paneles y pruebas. Si D03 no aprueba umbrales, registrar mediciones sin evaluarlos; no inventar rangos. No extender el alcance a cosecha. Implementar adicionalmente el dashboard de consulta aprobado.
5. **Empaquetar y verificar.** Construir dist en Docker, revisar rutas y configuración. Si se autoriza publicar, usar Firebase Hosting con el proyecto confirmado. Probar sitio, sesión, recarga y persistencia en escritorio/laptop/móvil. Guardar evidencia de casos ejecutados y listar los que no se demostraron.
6. **Handoff.** Entregar README, migraciones/semilla, Dockerfile, .env.example, configuración de Firebase, pruebas y resultados. Describir qué funciona y qué quedó fuera o pendiente. Incorporar la evidencia al informe solo con resultados observados.

## Definition of Done por incremento

- La función opera desde la interfaz y conserva los datos al recargar.
- Integridad y autorización comprobadas con casos positivos y negativos.
- No hay secretos en el repo, contenedor distribuido ni frontend compilado.
- Las decisiones de negocio que afectan el flujo están registradas y sus criterios de aceptación se ejecutaron.
- Evidencia vinculada a la versión y a los IDs del informe. Lo bloqueado no se declara completado.
