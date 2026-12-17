# 08 · Registro de decisiones y pendientes

## Confirmado

- Una aplicación web para PC, laptop y móvil. React, TypeScript, Vite y Material UI. Supabase para PostgreSQL, autenticación y permisos. Docker para ejecutar/compilar el frontend. Firebase Hosting sirve dist.
- I1 = H01–H03; I2 = H04–H07. No trasladar tiempos, costos, dotación o velocidad simulada a la planificación de código.
- El código del lote se trata como único por estanque. El saldo no puede quedar negativo. Las operaciones de inventario conservan responsable, origen y destino donde corresponda.
- El registro de agua válido se conserva aunque no haya umbral aprobado. Sin umbral aplicable, indicar que no se evaluó la alerta.
- Las seis pantallas y los dos modos de Movimiento forman el prototipo base. El panel del jefe es adicional.

## Decisiones abiertas

| ID | Pregunta y estado | Qué se puede hacer mientras tanto |
|---|---|---|
| D01 · Identidad tras traslado | ¿Mover una parte crea un lote vinculado con código en destino o mantiene un lote lógico con saldos en varios estanques? ¿Cómo se resuelve una colisión de código y qué ocurre en un traslado total? **Pendiente; bloquea el cierre de H02 parcial y CP-03.** | Avanzar alta, división, trazabilidad y validaciones. Para conservar la interfaz de un estanque actual por lote, la opción a evaluar es crear una unidad de destino trazable, pero no darla por aprobada ni consolidar el esquema dependiente. |
| D02 · Permisos reales | Confirmar quién crea, consulta, corrige o configura y qué ámbito ve cada rol. Confirmar si se permite elegir otro responsable distinto del operador autenticado. **Pendiente para permisos finales.** | Diseñar pruebas en entorno ficticio con permisos mínimos propuestos: operador autorizado para su función y supervisor de consulta dentro del ámbito asignado. Denegar permisos no definidos y no habilitar producción. |
| D03 · Calidad del agua | Confirmar unidades y precisión de los seis parámetros, dominio físico válido y umbrales aprobados por parámetro, especie y fase. Aclarar regla para estanques con más de una especie o fase. **Pendiente de configuración real.** | Usar una ficha ficticia explícita para pruebas, no tomar umbrales de los mockups. Guardar lecturas válidas y mostrar “Alerta no evaluada” cuando no hay regla aprobada aplicable. |
| D04 · Catálogos y estanques | Confirmar normalización de códigos (mayúsculas, espacios), uso de capacidad y si se permite mezclar especies o lotes en un estanque. **Pendiente de política avanzada.** | Usar catálogos ficticios y destinos vacíos/habilitados en demo. No inventar límites de ocupación, mezclar especies ni permitir registros duplicados en pruebas. |
| D05 · Correcciones y saldos | Confirmar quién puede revertir, cómo se audita una corrección y qué estado se asigna cuando el saldo llega a cero. **Fuera de la demo mientras no se defina.** | Mantener registros y saldo cero sin borrar; no exponer edición retroactiva ni reversión. |
| D06 · Tratamiento y unidades | Confirmar cuándo es obligatoria cantidad/unidad, catálogo de tratamientos y si se conserva el estanque de ocurrencia al registrar un tratamiento por lote. **Pendiente de detalle.** | Implementar el registro por estanque y por lote con datos ficticios; no inferir dosis, unidades clínicas o reglas sanitarias. |
| D07 · Publicación y evidencia | Identificar repo y proyectos de demo; confirmar canal de acceso y permiso de publicación. **No hay build verificado en este paquete.** | Compilar y probar localmente/entorno de desarrollo. Registrar resultados reales de QA y preparar la configuración sin desplegar ni enviar a terceros. |

Actualizar esta tabla cada vez que se apruebe una decisión: registrar la decisión, quién la confirmó, fecha y qué requerimientos/pruebas cambia. No borrar una restricción solo para dar una demo por completa.
