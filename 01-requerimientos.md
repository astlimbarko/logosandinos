# 01 · Requerimientos e historias de usuario

Fuente: informe final, Partes A, F y G (pp. 20–27 y 44–54). Se conservan los IDs originales, incluso cuando un RF agrupa historias futuras.

## Actores

| Actor funcional | Necesidad |
|---|---|
| Encargado de producción | Registrar lotes, traslados y divisiones. |
| Técnico de producción | Registrar mortalidad y consultar el lote correspondiente. |
| Técnico de calidad del agua | Registrar mediciones y consultar las de un estanque. |
| Responsable sanitario | Registrar y consultar tratamientos autorizados. |
| Encargado de alimentación | Registrar y consultar suministro realizado. |
| Supervisor o jefe de producción | Consultar los registros operativos de su ámbito; el dashboard de consulta se incorpora a la demostración académica. |

Para esta demo, los actores operativos se agrupan en FUNCIONARIO (registro de H01–H07 y consulta). ADMINISTRADOR solo consulta dashboard, lotes y estanques; no administra usuarios ni modifica datos. Sin permisos productivos. El modelo definitivo y las correcciones históricas siguen en D02/D05.

## Funcionales y criterios de aceptación

| ID | Alcance | Criterios verificables |
|---|---|---|
| RF1 / H01 | Alta y consulta básica de lotes | Con catálogo válido, guardar código, especie, procedencia, estanque activo, fecha de siembra y cantidad entera positiva. Mostrar el lote con su saldo inicial. Rechazar código repetido dentro del mismo estanque sin modificar el lote anterior. |
| RF2 / H02 | Trasladar peces | Con lote operativo, cantidad entera positiva y destino válido, conservar fecha, origen, destino, cantidad y responsable; los saldos deben conciliarse. Rechazar saldo insuficiente sin cambios. Identidad resultante del traslado parcial: D01. |
| RF2 / H03 | Dividir en sublotes | Generar uno o más sublotes con vínculo al origen; cada destino válido y cada cantidad entera positiva. Descontar del origen la suma exacta. Si falla un destino, no guardar ninguno. |
| RF5 / H04 | Mortalidad | Registrar lote, fecha, causa, cantidad y responsable. Descontar la cantidad del saldo actual, sin admitir negativos. No sustituir mortalidad por una edición directa de la existencia. |
| RF3 / H05 | Calidad del agua | Guardar seis parámetros, estanque activo, fecha, hora y responsable. Mostrar el registro tras recargar. Un valor fuera de un rango operativo aprobado genera una alerta sin impedir el registro válido. Sin umbral aplicable, guardar e indicar que no se evaluó la alerta. |
| RF3 / H06 | Tratamientos | Guardar fecha, producto o tratamiento, cantidad con unidad cuando aplique, responsable y destinatario (estanque o lote). Consultar el registro desde el destinatario correspondiente. D06 regula el formato de cantidad y la relación exacta. |
| RF4 / H07 | Alimentación realizada | Guardar estanque, fecha, alimento, cantidad, unidad y responsable; se consulta tras recargar. No programar suministros ni descontar inventario de alimento. |

H08 (cosecha, también parte de RF5) y H09/H10 (RF6) se preservan como referencias fuera del alcance, no como requisitos de la demo.

## No funcionales

- **RNF1, integridad y trazabilidad:** saldos enteros no negativos, movimiento completo o ninguno, referencias válidas y autor autenticado registrado por el servidor.
- **RNF2, autorización:** sin acceso anónimo a operación; permisos mínimos por acción y ámbito. Un intento no autorizado debe fallar también al invocar la operación directamente.
- **RNF3, respaldo y restauración:** documentar qué se respalda y cómo se verifica la restauración en un entorno de prueba. No afirmar cobertura operativa hasta ejecutarla.
- **RNF4, rendimiento y usabilidad:** interfaz usable con teclado y tacto, tamaños PC/laptop/móvil, mensajes legibles y formularios que mantengan datos ante error. No inventar un SLA: medir y reportar las condiciones de prueba.
