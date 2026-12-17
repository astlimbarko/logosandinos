# Lagos Andinos: especificación para implementar

**Estado:** alcance y tecnologías definidos; políticas marcadas como pendientes no están aprobadas.  
**Producto:** una aplicación web responsiva de operación acuícola, usable en PC, laptop, tablet y celular.  
**Fuente académica:** Informe final de Lagos Andinos, 69 páginas (documento académico de referencia), Partes A, B y E–H y anexos C–D. Los archivos de este paquete son autosuficientes para iniciar; el informe sirve como respaldo, no como requisito para abrir los specs.

## Resultado esperado

Un equipo puede registrar y consultar la operación de sus lotes y estanques sin perder el origen de los peces ni descuadrar el saldo. La entrega funcional se demuestra con una versión ejecutable y dos incrementos. Las cifras de personal, costo, tiempo y velocidad simulada del informe se conservan como contenido académico, no como instrucciones de implementación.

| Incremento | Historias | Demostración |
|---|---|---|
| I1 · Lotes y movimientos | H01, H02, H03 | Alta de lote; traslado y división con saldo y trazabilidad correctos. |
| I2 · Seguimiento de crianza | H04, H05, H06, H07 | Mortalidad, medición de agua, tratamiento y alimentación guardados y recuperables. |

Base transversal de la demo: autenticación, dos roles de demo (FUNCIONARIO y ADMINISTRADOR), autorización por rol, catálogos iniciales de prueba, lectura de lotes/estanque y acceso responsivo. No se pide diseñar un mantenedor completo de catálogos ni un panel de administración.
 
## Límites

- H08 cosecha, H09 historial integral y H10 producción cosechada no forman parte de I1/I2. Los vínculos de origen y registros de movimientos sí son necesarios.
- El dashboard administrativo (panel 07) se incorpora al alcance académico por aprobación del usuario del 17/12/2026. Incluye saldo de peces, lotes y estanques activos, mortalidad, agua y movimientos recientes. No incluye cosecha ni administración de usuarios.
- Fuera del alcance: facturación, ventas, inventario de alimento completo, programación automática de tareas, alertas externas, edición retroactiva y aplicación nativa.
- Las imágenes son referencias visuales; no son pantallas ejecutables, evidencia de pruebas ni fuente de umbrales. Las situaciones “Trasladar” y “Dividir” son modos de una sola pantalla.

## Decisiones de base

React, TypeScript, Vite y Material UI en el navegador. Supabase para PostgreSQL, autenticación y permisos. Docker para el entorno de frontend y para generar dist. Firebase Hosting publica dist; ni el contenedor ni la base de datos se despliegan ahí. Git/GitHub y VS Code para el trabajo del equipo.

## Orden de lectura

1. [AGENTS.md](AGENTS.md): reglas de trabajo para Codex.
2. [Requerimientos](01-requerimientos.md) y [decisiones](08-decisiones-y-pendientes.md).
3. [Casos y reglas](02-casos-de-uso-y-reglas.md), [pantallas](03-pantallas-y-navegacion.md) y [datos](04-base-de-datos.md).
4. [Arquitectura y despliegue](05-arquitectura-y-despliegue.md), [QA](06-pruebas-y-trazabilidad.md) y [plan de implementación](07-plan-de-implementacion.md).

En caso de discrepancia, marcar la diferencia en el registro de decisiones. Las reglas confirmadas prevalecen sobre los datos de ejemplo y las maquetas.
