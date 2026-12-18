# 06 · Pruebas, trazabilidad y evidencia

**Estado inicial: especificadas, no ejecutadas.** Usar datos ficticios y ambiente autorizado. Comprobar resultados visibles y registros persistidos. Los CP existentes conservan su ID; QA es una extensión del paquete de implementación.

| Requisito / historia | Pantalla | Prueba y condición de aceptación |
|---|---|---|
| RF1 / H01 | 01, 02, 03 | **CP-01:** con E-01 activo y sin LOT-017, dar de alta tilapia con 1.000 peces y verificar detalle tras recarga. **CP-02:** repetir el código en E-01; rechazar y conservar el original. |
| RF2 / H02 | 03, 04A | **CP-03:** desde 1.000 transferir 300 a un destino habilitado; verificar 700 en origen, 300 atribuibles al destino y registro de ambos. El Word usa E-02; la maqueta E-04. Usar E-04 limpio para esta semilla y registrar el destino utilizado. Identidad del destino pendiente de D01. |
| RF2 / H03 | 03, 04B | **CP-04:** reiniciar baseline a 1.000 y separar 400 a SUB-017-A; verificar 600 en origen, 400 en el sublote y vínculo. Si se ejecuta inmediatamente después de CP-03 sin reiniciar, quedan 300, no 600. |
| RF5 / H04 | 03, panel | **CP-11:** con 100 disponibles, registrar mortalidad de 12 y verificar 88 y registro durable. Pedir luego 89; debe rechazarse sin efecto. |
| RF3 / H05 | 05, 06 | **CP-06:** guardar para E-01 seis lecturas de prueba y fecha/hora/responsable; recargar y comprobar los seis valores. **QA-06A:** sin umbral, guardar y ver «Alerta no evaluada». **QA-06B:** con umbral ficticio aprobado para prueba, un valor válido fuera del rango se guarda con alerta; no implica validar umbrales productivos. |
| RF3 / H06 | 05, panel | **CP-07:** guardar y consultar un tratamiento para el estanque. **QA-07B:** repetir vinculado a un lote y comprobar destinatario correcto; no duplicar registros por consultarlo en la vista del estanque. |
| RF4 / H07 | 05, panel | **CP-09:** registrar 5 kg de alimento ficticio para E-01 con fecha y responsable; recargar y comprobar que figura una sola vez. |
| RF5/RF6 · H08–H10 | Fuera de alcance | Los casos CP-10, CP-05 y CP-08 quedan en el informe como referencia; no cuentan como criterios de cierre de I1/I2. |

## Invariantes y fallos que hay que probar

- **QA-INT-01:** con saldo 1.000 probar 0, negativo, decimal y 1.001: rechazo sin escritura. Con 1 y, cuando la operación lo permita, 1.000, comprobar saldo 999 y 0 respectivamente usando precondiciones independientes.
- **QA-INT-02:** división en dos destinos; si el segundo es inválido o la suma supera el saldo, no se crea el primero y no se descuenta nada. Probar también combinación válida.
- **QA-CON-01:** saldo 100, dos solicitudes simultáneas autorizadas para descontar 70. Solo una se confirma, el saldo final es 30 y no quedan destinos sueltos.
- **QA-REI-01:** reenviar la misma solicitud de movimiento tras simular un resultado incierto; no duplicar el descuento ni el movimiento.
- **QA-PER-01 (RNF2):** iniciar con rol habilitado, realizar una acción permitida. Repetir como solo lectura y luego sin sesión; debe rechazarse por la base, incluso sin usar los botones. Probar escritura directa del saldo y lectura fuera del ámbito si existe una política de ámbito.
- **QA-RES-01 (RNF3):** documentar una restauración de prueba y comprobar registros y relaciones. Si no se ejecutó, dejarlo como pendiente de piloto, no aprobado.
- **QA-UX-01 (RNF4):** probar en anchos de escritorio, laptop y móvil, con teclado y tacto; validar etiquetas, mensajes, filtros, guardado y rutas al recargar. Anotar dispositivo/navegador y condiciones; no prometer tiempos sin medir.

## Registro de demo

Por caso: ID, historia, versión o commit, ambiente, precondiciones, resultado observado, evidencia, fecha y responsable. Estados: aprobado, fallido, bloqueado o no ejecutado. Guardar un enlace o captura del flujo real y, cuando corresponda, prueba de persistencia. Una maqueta no cuenta como evidencia.

## Resultado de validación local — 17/12/2026

`npm test` ejecutó la migración SQL en PostgreSQL embebido con un esquema Auth y roles de prueba. Resultado: aprobado para el escenario automatizado de alta, duplicado, traslado, reintento idempotente, rechazo de división que excede el saldo, división múltiple válida, mortalidad y rechazo por saldo insuficiente, agua fuera de rango DEMO-1, tratamiento, alimento, rechazo de escritura directa, administrador de lectura y rechazo anónimo. No es evidencia de ejecución en Supabase remoto.

Pendiente: pruebas E2E de navegador con cuentas reales de demo, prueba de solicitudes concurrentes en sesiones independientes, restauración y publicación. La compilación Vite inicial pasó; no se ha desplegado la aplicación.

## Validación en Supabase remoto — 17/12/2026

Destino exclusivo: proyecto Lagos Andinos S.A. (no VisionHub). Migración aplicada, 11 tablas con RLS, 3 especies, 5 estanques y 2 tipos de alimento. Cuentas de prueba creadas en Auth y vinculadas a perfiles; login real mediante SDK confirmado para ambos roles. El funcionario pudo consultar catálogos, y el administrador recibió 42501 ante una escritura RPC prohibida.

La semilla académica `supabase/seed_demo.sql` ejecutó las operaciones por la RPC real de la base, incluido el reintento idempotente. Resultado: 5 lotes, 2.058 peces de saldo, 2 movimientos, 2 mediciones, mortalidad de 12 peces, un tratamiento ficticio y un suministro de prueba. El saldo se verificó en la transacción. El chequeo de seguridad no mostró incidencias RLS; reportó advertencia de protección de contraseñas filtradas desactivada. La configuración es exclusivamente académica y las cuentas deben retirarse al finalizar la demostración.

Pendiente: E2E por navegador en Firebase, concurrencia multi-sesión, recuperación y despliegue.

## Publicación en Firebase Hosting — 17/12/2026

La CLI autenticada confirmó el acceso al proyecto lagosandina. La publicación de Hosting finalizó correctamente y el navegador abrió https://lagosandina.web.app/ mostrando el login de Lagos Andinos con las dos ayudas de contraseña de demostración. Los dos roles y sus permisos ya se validaron mediante el SDK contra Supabase remoto. Quedan pendientes las pruebas E2E de los flujos autenticados en navegador, concurrencia multi-sesión, restauración, ejecución de Docker y validación de interfaces en varios tamaños de pantalla.

## QA manual de Richard y correcciones (17/12/2026)
- INC-01/05: cinco estanques ocupados confirmados por consulta remota; el mantenedor no existía (alcance original). Ampliación aprobada: alta y desactivación sin peces, no borrado.
- INC-02: código anterior siempre creaba sublote; nuevo modo de traslado a lote existente compatible. Prueba local aprobada: suma de 20, cantidad inicial de destino intacta.
- INC-03/06: restricción de unicidad por estanque confirmada. Validación UI y servidor; error de dominio y no modificación parcial. Prueba local aprobada.
- INC-04: DEMO-100-T en E-05 tiene 4 de los 8 peces iniciales; el registro de Richard no fue modificado. Anulación segura con motivo, fecha y autor, rechazo ante actividad posterior. Pruebas locales de devolución, idempotencia y bloqueo aprobadas.
- H03: Richard reportó división correcta; regresión automatizada local aprobada.
- Pruebas locales de migración nueva y anterior, autorización de ambos roles, saldos, reversión y desactivación: npm test aprobado. No implican todos los flujos E2E.
- Docker: sin binario ni socket disponible en este entorno; no se ejecutó imagen.

## Mantenimiento operativo posterior — 17/12/2026
Prueba automatizada PostgreSQL embebida: aprobada para edición de estanque y lote, unicidad, reactivación, eliminación de estanque sin historial, rechazo de eliminación con historial, rechazo de modificación de procedencia con dependencias, anulación de alta independiente con saldo cero y cantidad inicial intacta, idempotencia de anulación, protección de tratamiento sobre lote anulado, eliminación de lote sin dependencias y conservación de auditoría, rechazo de eliminación de estanque con historial de lote eliminado, rechazo de las siete operaciones nuevas/de mantenimiento por ADMINISTRADOR y escritura directa prohibida. Regresión H01–H07 y compilación aprobadas.

Validación remota: migración aplicada al proyecto Lagos Andinos autorizado; prueba de mantenimiento con rollback aprobada, sin modificar los 10 lotes ni los 2.058 peces.
