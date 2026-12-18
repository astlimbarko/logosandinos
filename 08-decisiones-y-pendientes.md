# 08 · Registro de decisiones y pendientes

## Confirmado

- Una aplicación web para PC, laptop, tablet y móvil. React, TypeScript, Vite y Material UI. Supabase para PostgreSQL, autenticación y permisos. Docker para ejecutar/compilar el frontend. Firebase Hosting sirve dist.
- I1 = H01–H03; I2 = H04–H07. No trasladar tiempos, costos, dotación o velocidad simulada a la planificación de código.
- El código del lote se trata como único por estanque. El saldo no puede quedar negativo. Las operaciones de inventario conservan responsable, origen y destino donde corresponda.
- El registro de agua válido se conserva aunque no haya umbral aprobado. Sin umbral aplicable, indicar que no se evaluó la alerta.
- Las seis pantallas y los dos modos de Movimiento forman el prototipo base. El dashboard de consulta se incorpora a la demo.

## Decisiones abiertas

| ID | Pregunta y estado | Qué se puede hacer mientras tanto |
|---|---|---|
| D01 · Identidad tras traslado | ¿Mover una parte crea un lote vinculado con código en destino o mantiene un lote lógico con saldos en varios estanques? ¿Cómo se resuelve una colisión de código y qué ocurre en un traslado total? **Aprobado el 17/12/2026: traslado parcial crea un sublote con código propio y vínculo al origen; el saldo se descuenta del origen.** | Para la demo el traslado total también registra una unidad de destino y conserva origen con saldo cero; rechazar colisión de código. |
| D02 · Permisos reales | Confirmar quién crea, consulta, corrige o configura y qué ámbito ve cada rol. Confirmar si se permite elegir otro responsable distinto del operador autenticado. **Demo aprobada: FUNCIONARIO registra y consulta H01–H07; ADMINISTRADOR solo consulta el dashboard y registros.** | Diseñar pruebas en entorno ficticio con permisos mínimos propuestos: operador autorizado para su función y supervisor de consulta dentro del ámbito asignado. Denegar permisos no definidos y no habilitar producción. |
| D03 · Calidad del agua | Confirmar unidades y precisión de los seis parámetros, dominio físico válido y umbrales aprobados por parámetro, especie y fase. Aclarar regla para estanques con más de una especie o fase. **Aprobado el 17/12/2026: usar rangos ficticios claramente identificados para la demo.** Pendiente de configuración productiva. | Evaluar con versión DEMO-1 y conservar el registro; mostrar si el valor está fuera de rango ficticio, sin recomendaciones sanitarias. |
| D04 · Catálogos y estanques | Confirmar normalización de códigos (mayúsculas, espacios), uso de capacidad y si se permite mezclar especies o lotes en un estanque. **Pendiente de política avanzada.** | Usar catálogos ficticios y destinos vacíos/habilitados en demo. No inventar límites de ocupación, mezclar especies ni permitir registros duplicados en pruebas. |
| D05 · Correcciones y saldos | Confirmar quién puede revertir, cómo se audita una corrección y qué estado se asigna cuando el saldo llega a cero. **Fuera de la demo mientras no se defina.** | Mantener registros y saldo cero sin borrar; no exponer edición retroactiva ni reversión. |
| D06 · Tratamiento y unidades | Confirmar cuándo es obligatoria cantidad/unidad, catálogo de tratamientos y si se conserva el estanque de ocurrencia al registrar un tratamiento por lote. **Pendiente de detalle.** | Implementar el registro por estanque y por lote con datos ficticios; no inferir dosis, unidades clínicas o reglas sanitarias. |
| D07 · Publicación y evidencia | Identificar repo y proyectos de demo; confirmar canal de acceso y permiso de publicación. **No hay build verificado en este paquete.** | Compilar y probar localmente/entorno de desarrollo. Registrar resultados reales de QA y preparar la configuración sin desplegar ni enviar a terceros. |

Actualizar esta tabla cada vez que se apruebe una decisión: registrar la decisión, quién la confirmó, fecha y qué requerimientos/pruebas cambia. No borrar una restricción solo para dar una demo por completa.

## Decisiones de demo (17/12/2026)

- Dos usuarios de demostración con identificador interno de correo ficticio, login por nombre y contraseñas temporales visibles únicamente como ayudas. Sin mostrar nombres de usuario. No utilizar cuentas reales ni datos sensibles.
- D04: códigos normalizados a mayúsculas y sin espacios extremos; impedir mezcla de especies. Estas reglas son de demo, no normas de producción.
- D05: saldo cero conserva historial y se presenta como «Sin saldo»; no se habilitan correcciones.
- D06: tratamiento por estanque o lote; se conserva estanque de ocurrencia. Cantidad y unidad opcionales pero juntas.
- Firebase Hosting: proyecto lagosandina y dominios asignados; despliegue pendiente de credenciales del CLI. Supabase de demo: conexión pública verificada, administración pendiente.

## Ampliación mínima aprobada tras QA manual (17/12/2026)
Usuario autorizó expresamente crear/desactivar estanques, traslado a lote existente y anulación trazable. D01: conservar creación de sublote por defecto; alternativa de traslado a lote existente activo, de la misma especie, en otro estanque activo. D04: capacidad informativa opcional en estanques históricos, obligatoria al crear; sin imponer límites ficticios. Desactivar solo si no hay peces, preservar historial incluso si no hay registros. D05: funcionario puede anular traslados o divisiones con motivo, fecha y autor; solo si el destino tiene saldo suficiente y no tiene actividad posterior. No borrar lotes, estanques ni movimientos. Administrador conserva solo lectura. Los códigos de lotes siguen únicos por estanque. No se amplían las historias H08–H10. La actualización afecta pruebas de H01–H03, no reestima los sprints académicos.

## Mantenimiento operativo autorizado (17/12/2026)
D02: Richard (FUNCIONARIO/operador) es el único perfil de escritura. Gonzalo (ADMINISTRADOR) consulta indicadores, lotes, estanques e historiales; no dispone de operaciones de edición ni RPC de escritura.
D04: código, nombre y capacidad del estanque editables; reactivación explícita; desactivación sólo sin peces; eliminación sólo sin lotes ni historial operativo (incluido historial de lotes eliminados). Registro previo/posterior y responsable conservados.
D05: editar código del lote (único por estanque) y procedencia sólo si no tiene dependencias; especie, siembra, estanque, cantidad inicial y saldo protegidos. Alta equivocada independiente: anular con motivo si saldo intacto y no hay movimientos, mortalidades, tratamientos ni sublotes; saldo cero, cantidad inicial y evidencia conservados. Eliminar sólo lote anulado sin peces ni dependencias; historial de mantenimiento conserva instantáneas, motivo y autor. La anulación de traslado/división mantiene la regla de devolución segura anterior. Cambio aprobado para la demo sin ampliar H08–H10.

## Identidad visual aprobada (17/12/2026)
Rediseño exclusivamente UI/UX: administrador azul marino y azul corporativo, operador azul petróleo y celeste; logo institucional original conservado con variante clara sobre fondos oscuros, navegación al inicio por perfil, tarjetas con iconos, formularios y tablas compartidos. No cambia el alcance, los permisos ni la base de datos. Los bocetos no son datos reales; los indicadores se calculan con los registros existentes.
