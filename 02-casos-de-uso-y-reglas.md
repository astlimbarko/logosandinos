# 02 · Casos de uso, alternativas y reglas

Actores y permisos según [requerimientos](01-requerimientos.md). Todo caso operativo solicita sesión válida y autorización de servidor. La previsualización no constituye guardado.

| Caso | Flujo principal | Alternos y excepciones |
|---|---|---|
| Alta de lote (H01) | Listado → Nuevo lote → capturar datos de siembra → guardar → detalle con saldo inicial. | Faltan datos, fecha inválida, cantidad no positiva, especie/estanque inválido o código duplicado en el estanque: conservar formulario y no insertar. Cancelar: no guardar. |
| CU-01 / Trasladar (H02) | Desde detalle → Trasladar → seleccionar destino distinto del origen, fecha y cantidad → revisar saldo previsto → confirmar → actualizar el detalle. | Destino inexistente/inactivo, código en conflicto según D01, cantidad inválida o saldo actualizado insuficiente: rechazar sin modificar registros. El traslado parcial no se publica como resuelto hasta aprobar D01. |
| CU-01 / Dividir (H03) | Desde detalle → Dividir → añadir destinos (código, estanque, cantidad) → revisar suma y saldo → confirmar → mostrar sublotes y saldo final. | Quitar un destino antes de confirmar recalcula; si queda vacío, no guardar. Código duplicado en el destino, un renglón inválido o total superior al saldo: toda la operación falla. |
| Registrar mortalidad (H04) | Desde detalle → indicar fecha, causa y cantidad → guardar → refrescar saldo y conservar el registro. | Cantidad cero, decimal, negativa o superior a saldo: no registrar pérdida. Rechazar si el lote no admite la operación. |
| CU-02 / Registrar y consultar agua (H05) | Seguimiento → Agua → Nueva medición → confirmar fecha, hora, responsable y seis lecturas → guardar → ver el nuevo registro en la lista. | Dato obligatorio ausente, formato o dominio físico inválido: no guardar. Valor válido fuera de umbral aprobado: guardar y mostrar alerta. Si no existe umbral aplicable: guardar y mostrar “Alerta no evaluada”. |
| Registrar tratamiento (H06) | Seguimiento → Tratamientos → indicar destinatario lote o estanque y datos sanitarios → guardar → consultar. | Destino ajeno al ámbito, inválido o no accesible: rechazar. No inferir tratamiento o dosis a partir de mediciones ni crear recomendaciones sanitarias automáticas. |
| Registrar alimentación (H07) | Seguimiento → Alimentación → indicar alimento, cantidad, unidad y fecha → guardar → consultar el suministro. | Catálogo, cantidad o unidad inválidos: no guardar. No se genera programación ni se modifica inventario. |

## Reglas transversales

- R01 · Identidad: cada registro tiene ID interno estable. El código operativo del lote es único por estanque; no usarlo como PK ni deducir que es único globalmente. Los sublotes preservan un vínculo al origen. Normalización de código y políticas de colisión: D01/D04.
- R02 · Cantidades: peces como enteros; la cantidad solicitada debe ser mayor que cero y no superar el saldo vigente. Aceptar hasta el saldo completo cuando la operación y estado lo permitan; saldo cero no elimina el registro ni su historial. El estado final debe definirse, no inferirse.
- R03 · Atomicidad: validar permiso y saldo en PostgreSQL dentro de la misma operación que guarda movimiento, destinos y efecto en el saldo. Controlar concurrencia. Si hay error, no quedan cambios parciales.
- R04 · Resultado incierto: bloquear doble envío en UI. Si falla la conexión tras enviar, consultar el resultado antes de ofrecer reintento; diseñar una clave de solicitud estable para no duplicar movimientos reintentados.
- R05 · Tiempo y autor: distinguir cuándo ocurrió un evento de cuándo se registró. Mostrar fecha/hora de la operación en hora Bolivia. El autor autenticado no es un texto editable. Si se permite otro responsable operativo, debe ser una selección válida y autorizada; mantener ambos campos diferenciados.
- R06 · Lecturas: no confundir dominio físico válido con rango operativo aprobado. No inventar unidades, umbrales, fase ni diagnóstico; usar D03. Con configuración parcial mostrar cuáles parámetros no se evaluaron; marcar alerta solo para parámetros realmente evaluados fuera de su rango.
- R07 · Correcciones: sin edición directa del saldo, borrado duro ni reversión histórica en la demo. El flujo de corrección y sus permisos quedan en D05.

## Ajustes de QA aprobados — 17/12/2026
- H01: comprobar unicidad por estanque antes de guardar, repetir validación en servidor y comunicar error comprensible.
- H02: elegir crear sublote o incrementar lote de destino existente compatible, sin modificar la cantidad inicial original. Mantener H03 como creación de sublotes.
- Soporte transversal mínimo: crear estanque activo/inactivo, código único, nombre y capacidad informativa; desactivar solo sin peces.
- R07 revisada: no se permite borrado duro ni edición del saldo. El funcionario puede anular un movimiento con motivo mediante RPC; se conserva el historial y se rechaza si hay actividad posterior del destino o saldo insuficiente.

## Mantenimiento complementario autorizado
- H01 / datos descriptivos: edición de código único por estanque y procedencia sin dependencias, sin editar especie, ubicación, fecha de siembra, cantidad inicial ni saldo.
- Alta errónea: anulación sólo sin dependencias y saldo intacto; confirmar motivo; saldo cero con cantidad inicial histórica. Eliminar sólo lote anulado y sin dependencias; consultar auditoría.
- Estanque: editar código, nombre y capacidad informativa; reactivar; desactivar vacío; eliminar exclusivamente sin historial operativo, incluso de lotes eliminados. Mantener instantáneas de los cambios.
- Richard ejecuta las operaciones; Gonzalo consulta sin capacidad de escritura UI o RPC.
