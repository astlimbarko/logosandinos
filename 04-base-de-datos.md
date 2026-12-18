# 04 · Especificación de datos para Supabase / PostgreSQL

Este documento es un diseño relacional de arranque. Los nombres técnicos son convenciones sugeridas; los campos de negocio, invariantes y decisiones pendientes no pueden cambiarse sin revisar los casos de uso. No sustituye las migraciones SQL ni autoriza ejecutarlas en producción.

## Catálogos, identidades y existencias

| Entidad | Campos mínimos | Restricciones o propósito |
|---|---|---|
| especies | id UUID, nombre text, activo boolean | Catálogo inicial; nombre único según regla de normalización acordada. |
| estanques | id UUID, codigo text, nombre text opcional, activo boolean | Código único. No habilitar operaciones en un estanque inactivo. Capacidad y mezcla de especies no inferidas; véase D04. |
| perfiles | id UUID de auth.users, nombre_visible text, activo boolean | Responsable rastreable; el perfil no concede privilegios por sí solo. |
| roles_perfil | perfil_id FK, rol text, ambito opcional | Clave única por asignación efectiva; no permitir que el usuario se otorgue roles. La columna o relación del ámbito se concreta en D02. |
| lotes | id UUID, codigo text, especie_id FK, estanque_id FK, procedencia text, fecha_siembra date, cantidad_inicial integer, saldo_actual integer, estado text, lote_origen_id FK opcional, creado_por FK, creado_en timestamptz | Código único por estanque según D04; inicial > 0, saldo ≥ 0, origen distinto de sí mismo. No duplicar campos de catálogo. El stock por ubicación y el significado de estanque_id tras traslado parcial quedan sujetos a D01. |
| movimientos_lote | id UUID, tipo text (traslado/division), lote_origen_id FK, estanque_origen_id FK, fecha date, autor_id FK, creado_en timestamptz, solicitud_id UUID | Conservar el estanque de origen al momento de operar. Clave única de reintento por actor/operación. La cantidad total se deriva de los destinos. No usar esta entidad para reescribir saldos históricos. |
| destinos_movimiento | id UUID, movimiento_id FK, estanque_destino_id FK, lote_destino_id FK cuando corresponda, cantidad integer | Una fila o más por movimiento; cantidad > 0. En división cada fila enlaza el sublote creado. En traslado parcial la identidad de destino queda bloqueada por D01; no consolidar migración/operación inventando una política. |
| mortalidades | id UUID, lote_id FK, fecha date, causa text, cantidad integer, autor_id FK, creado_en timestamptz, solicitud_id UUID | Cantidad > 0, autorización y descuento en la misma transacción. No borrar para “devolver” saldo. |

## Seguimiento

| Entidad | Campos mínimos | Restricciones o propósito |
|---|---|---|
| mediciones_agua | id UUID, estanque_id FK, medido_en timestamptz, responsable_id FK, autor_id FK, creado_en timestamptz, temperatura numeric, ph numeric, oxigeno_disuelto numeric, amonio numeric, nitritos numeric, turbidez numeric | Los seis valores son obligatorios y están sujetos a D03. Registrar unidades efectivas en la configuración/versión de parámetros o como snapshot si pueden cambiar. No aceptar texto libre como valor numérico. |
| evaluaciones_agua | id UUID, medicion_id FK, parametro text, estado text, umbral_version_id FK opcional, evaluado_en timestamptz | Modelo para evaluación trazable si se implementan umbrales: una evaluación por parámetro y versión aplicable; separar dentro de rango, fuera de rango y no evaluado. No generar una alerta falsa cuando falta la regla. |
| umbrales_agua | id UUID, parametro, unidad, especie_id FK, fase, minimo numeric opcional, maximo numeric opcional, vigencias, aprobado_por FK opcional | Entidad candidata, no requisito bloqueante para guardar mediciones. Aprobar D03 y alcance de la fase antes de migrar este catálogo como política real. Mantener la regla que se aplicó a cada evaluación. |
| tratamientos | id UUID, estanque_id FK opcional, lote_id FK opcional, producto text, cantidad decimal opcional, unidad text opcional, fecha date, responsable_id FK, autor_id FK, creado_en timestamptz | Seleccionar un destinatario operativo: lote o estanque; no los dos como destinatarios independientes. Si se necesita consultar también por estanque de ocurrencia, registrar ese contexto sin reinterpretar el destinatario. D06. |
| tipos_alimento | id UUID, nombre text, activo boolean | Catálogo mínimo para suministro. No incluye stock de alimento. |
| suministros_alimento | id UUID, estanque_id FK, tipo_alimento_id FK, fecha date, cantidad numeric, unidad text, responsable_id FK, autor_id FK, creado_en timestamptz | Cantidad positiva y unidad permitida. No convertir unidades ni descontar existencias no modeladas. |

Usar timestamps con zona para fecha/hora exacta y date para acontecimientos registrados solo por día. Presentar las fechas según America/La_Paz. Para medición, distinguir medido_en de creado_en. Usar tipos decimales para mediciones y cantidades que no sean conteos de peces. Declarar FK y evitar cascadas que eliminen trazabilidad sin autorización.

## Operaciones de escritura, seguridad y consistencia

1. Movimientos y mortalidad van por funciones de PostgreSQL invocadas desde la aplicación con la identidad de usuario. Resolver los permisos, validar todas las cantidades y destinos y asegurar saldo vigente dentro de la transacción. Bloquear el origen o usar otra garantía equivalente de concurrencia.
2. En la misma transacción escribir cabecera, destinos y débitos/créditos aplicables. Una operación que falla no altera saldo ni inserta filas. En división, la diferencia origen antes–después debe igualar la suma de saldos iniciales de sublotes. En traslado, el aumento en destino debe igualar el descuento en origen; D01 determina dónde se materializa ese aumento.
3. Mantener RLS en tablas expuestas y permisos mínimos en tablas y funciones. No otorgar escritura directa del saldo al rol de navegador. Si una función requiere privilegios elevados, delimitar su alcance, validar explícitamente la identidad y los permisos, y no conceder ejecución pública. El usuario no elige su propio rol ni puede falsificar al autor.
4. Un reintento con la misma solicitud y la misma operación no debe descontar dos veces. Un error tras enviar no prueba que la transacción falló. No habilitar operaciones críticas sin verificar consistencia y acceso con usuarios de prueba.
5. Índices iniciales: unicidad de código por estanque; FK usadas en joins principales y consultas de lotes; mediciones por (estanque, medido_en); tratamientos por destinatario y fecha; alimentación por estanque y fecha; movimientos por lote origen y fecha. Evitar duplicar índices ya proporcionados por PK/UNIQUE. Ajustar índices con consultas reales. No incorporar desnormalizaciones para reportes hipotéticos.

## ER inicial (PlantUML)

El diagrama muestra entidades principales. Roles, perfiles, autoría, configuración de umbrales y evaluaciones se detallan en las tablas anteriores. La relación del lote destino permanece condicional para H02 parcial.

~~~plantuml
@startuml
hide circle
skinparam linetype ortho
entity "Especie" as ES
entity "Estanque" as ET
entity "Lote" as LT {
  id : UUID
  --
  codigo : text
  saldo_actual : integer
}
entity "Movimiento de lote" as MOV
entity "Destino de movimiento" as DEST
entity "Mortalidad" as MOR
entity "Medición de agua" as MED
entity "Tratamiento" as TRAT
entity "Tipo de alimento" as TA
entity "Suministro de alimento" as SA

ES ||--o{ LT : clasifica
ET ||--o{ LT : aloja
LT |o--o{ LT : origen de sublote
LT ||--o{ MOV : lote_origen
ET ||--o{ MOV : estanque_origen_en_evento
MOV ||--|{ DEST : destinos
ET ||--o{ DEST : estanque_destino
LT |o--o{ DEST : lote_destino
LT ||--o{ MOR : registra
ET ||--o{ MED : registra
ET |o--o{ TRAT : destinatario o contexto
LT |o--o{ TRAT : destinatario
ET ||--o{ SA : recibe
TA ||--o{ SA : tipo
@enduml
~~~

## Salidas que generará la implementación

- Migraciones SQL versionadas, ordenadas y revisadas. No incluir en la primera migración irreversible las entidades condicionadas por D01/D03.
- Semilla exclusivamente ficticia: especies, estanques diferenciados, usuarios de prueba según política de demo y datos para los casos. Para CP-01 se inicia sin LOT-017 en E-01; para CP-03/04 se parte de 1.000 peces y se reinicia entre escenarios. No mezclar datos sembrados con registros generados por una prueba.
- Pruebas de invariantes, rollback, permisos y persistencia; registrar los resultados, no solo las consultas usadas.

## Variante aprobada para la demostración académica (17/12/2026)

- El movimiento parcial crea un lote destino vinculado. Los lotes con saldo cero conservan historial. La demo usa una regla de no mezclar especies por estanque.
- Dos perfiles de demo: FUNCIONARIO registra por una RPC transaccional; ADMINISTRADOR consulta. Ninguno administra infraestructura ni puede escribir directamente en las tablas.
- `mediciones_agua` guarda `estado_alerta` y `version_umbral` para los rangos ficticios DEMO-1. No se implementa un catálogo de umbrales productivos.
- La idempotencia se conserva en el esquema no expuesto `lagos_private`. Todas las escrituras operativas validan la identidad y el rol activo.

## Ajuste mínimo posterior a QA — aprobado 17/12/2026
La migración de correcciones agrega `estanques.capacidad` (entero positivo, nullable para históricos; informativa), y `movimientos_lote.anulado_en`, `anulado_por`, `motivo_anulacion`. Se conserva la relación con destinos y el autor. Se elimina únicamente el límite superior de saldo respecto a cantidad inicial: el saldo puede crecer al recibir peces, pero nunca ser negativo. La cantidad inicial nunca se reescribe. Las operaciones se serializan mediante lock transaccional para la demo y conservan RLS e idempotencia. Una anulación devuelve el saldo dentro de la misma transacción solo si no hay actividad posterior en destino y el origen admite los peces. Los lotes sin saldo y los movimientos anulados permanecen consultables.

## Mantenimiento de catálogos operativos autorizado (17/12/2026)
Se agregan las columnas `lotes.anulado_en`, `anulado_por`, `motivo_anulacion` para anulación trazable de alta independiente. La tabla `historial_mantenimiento` conserva entidad, ID, acción, responsable, motivo, instantáneas antes/después y fecha, incluso cuando se elimina un registro vacío sin dependencias; no tiene FK a entidad eliminable. RLS permite consulta a ambos perfiles activos; no concede escritura directa. La RPC existente conserva la validación del funcionario, serialización e idempotencia. Se bloquean nuevos tratamientos sobre lotes anulados.
