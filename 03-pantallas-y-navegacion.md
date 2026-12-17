# 03 · Pantallas, navegación y referencia visual

Extraer el ZIP de capturas en la misma raíz que SPEC.md. Las imágenes muestran el layout móvil; no contienen datos oficiales ni deben incrustarse como interfaz. Construir componentes y controles reales con MUI y estilo Lagos Andinos. Las rutas son propuestas de implementación, no URLs ya publicadas.

| Pantalla y mockup | Ruta sugerida | Funciones principales |
|---|---|---|
| 01 · [Listado de lotes](docs/prototipos/01-listado.png) | /lotes | Buscar por código, filtrar por especie y estanque, limpiar filtros, comparar saldos, abrir detalle o crear lote. Diferenciar catálogo vacío de filtro sin resultados. |
| 02 · [Nuevo lote](docs/prototipos/02-nuevo-lote.png) | /lotes/nuevo | Código, especie, procedencia, estanque, fecha de siembra, cantidad inicial; Guardar y Cancelar. Error por código duplicado o campo inválido; el formulario no se reinicia por un rechazo. |
| 03 · [Detalle del lote](docs/prototipos/03-detalle.png) | /lotes/:id | Saldo, datos del lote, estado, vínculo con origen si aplica y sublotes. Acciones Trasladar, Dividir y, desde I2, panel de Mortalidad. Refrescar saldo al confirmar. No incluye H09. |
| 04 · [Trasladar](docs/prototipos/04a-trasladar.png) / [Dividir](docs/prototipos/04b-dividir.png) | /lotes/:id/movimiento | Misma pantalla, dos modos. Origen, saldo, fecha y destino; división añade renglones con código, estanque y cantidad. Previsualizar saldo, guardar, cancelar y mostrar conflictos. Los dos ejemplos de los PNG parten de 1.000 por separado. |
| 05 · [Seguimiento por estanque](docs/prototipos/05-seguimiento.png) | /estanques/:id/seguimiento | Elegir estanque y período. Pestañas Agua, Tratamientos y Alimentación. Agua lista fecha/hora y estado y permite ver las seis lecturas en un panel; tratamientos y alimentación se registran en paneles cortos. |
| 06 · [Nueva medición de agua](docs/prototipos/06-medicion.png) | /estanques/:id/mediciones/nueva | Estanque, fecha, hora, responsable, temperatura, pH, oxígeno disuelto, amonio, nitritos y turbidez. Mostrar unidades definidas, error de campo y nota de alerta no evaluada. Guardar y volver a Agua. |
| 07 · [Operación de hoy](docs/prototipos/07-dashboard-propuesta.png) | /operacion | Dashboard de consulta aprobado: saldo, lotes y estanques activos, mortalidad, mediciones y movimientos recientes; no configura ni modifica datos. |

Flujo de acceso sin maqueta comprometida: inicio de sesión sencillo y salida. Tras iniciar, mostrar la vista de lotes o estanques que el rol tenga permiso de usar. Incluir accesos básicos entre ambos módulos; el administrador inicia en el dashboard, el funcionario en lotes.

## Paneles auxiliares

- **Mortalidad:** desde detalle del lote, fecha, causa, cantidad, responsable y saldo previo.
- **Tratamiento:** desde pestaña Tratamientos, tipo de destinatario y selector contextual; fecha, producto, cantidad, unidad cuando aplique y responsable.
- **Alimentación:** desde su pestaña, alimento, cantidad, unidad, fecha y responsable.
- **Ver medición:** mostrar los seis parámetros, metadatos y estado de evaluación. No convertirlo en nueva pantalla obligatoria.

## Adaptación y estados

- Móvil: formularios en una columna salvo campos cortos que quepan; listas compactas; acción primaria visible sin ocultar elementos detrás de la barra inferior.
- Escritorio: tabla para lotes, columnas para lecturas y navegación clara; usar el ancho libre sin cambiar el flujo. Comprobar que laptop y móvil no tengan desbordamientos.
- MUI con tema marfil, azul noche y acentos azules, [logo aprobado](docs/prototipos/00-logo-lagos-andinos.png) y campos outlined con etiqueta flotante. Mantener etiquetas incluso con valor ingresado. No comunicar estados solo por color.
- En cada consulta y formulario manejar carga, vacío, error, sin permisos, en guardado, confirmado y conflicto de datos. Al entrar en una ruta o recargar, restaurar el contexto por ID y volver a verificar permisos.
