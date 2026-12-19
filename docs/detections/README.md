# Detecciones e integración de L4D2 Guard

Con `l4d2_guard_cheat_warning 1`, los administradores ven el recuento y el
umbral efectivo de Aimbot y Aimlock (por ejemplo, `2/5`). El mínimo es 5.
Con bans desactivados, en modo de solo registro o para Bhop se muestra
solo el recuento. Alcanzar el umbral no confirma la aplicación del ban.


L4D2 Guard es un anticheat para Left 4 Dead 2 que funciona sobre SourceMod.

## Detecciones actuales

- Limpieza de chat.
  - Detecta cuando cheats manipulan o limpian el chat.
- Detector básico de ConVars inválidas.
  - Comprueba valores como `sv_cheats` y otras variables anómalas.
- BunnyHop (`Bhop`).
- Aimbot básico a partir de muertes de jugadores.
- Aimlock básico.
- Saltos de línea en nombres de jugador.

## Tickrate de lanzamiento

Al cargar, Guard lee el parámetro de SRCDS `-tickrate` para configurar macros y
Bhop. Si falta o su valor entero es cero o negativo, usa 30. Por ejemplo, con
`-tickrate 100` la ventana de macros es de 100 comandos. Con el valor
predeterminado de 30, el detector de macros queda inactivo. Las ventanas de
puntería y la compensación de backtrack usan el intervalo efectivo del motor
para convertir segundos en ticks.

## Funcionalidades adicionales

- Parche de trampas de ángulo.
- Expulsión por interpolación superior al límite de `l4d2_guard_max_lerp`.
  - Desactivada por defecto.
- Parche contra backtrack.
  - Desactivado por defecto.
- Detección de macros.
- Detección de nombres inválidos.
- Filtro de caracteres inválidos en chat.
  - Incluye correcciones para abusos relacionados con limpieza de chat.

## Integración con proveedores de sanciones

La integración opcional de solicitudes envía al proveedor el jugador, el
tipo de detección, la duración y el motivo. El proveedor valida los permisos
y la inmunidad, y aplica la sanción después de guardarla. La admisión de una
solicitud solo confirma que el proveedor la recibió. Si el proveedor
seleccionado está indisponible o es incompatible, la solicitud falla sin
recurrir a otro proveedor ni programar una expulsión diferida. Con esa
integración deshabilitada, L4D2 Guard conserva la selección de los demás proveedores.

Guard traduce el motivo del ban con el idioma del jugador sancionado antes de enviarlo al proveedor.

### L4D2 Guard API v2

Las integraciones nuevas usan el include [`l4d2_guard.inc`](../../addons/sourcemod/scripting/include/l4d2_guard.inc)
y la biblioteca `l4d2_guard`. El include identifica la versión de compilación
mediante `L4D2_GUARD_API_VERSION`.
La API expone Aimbot y Aimlock. Cada notificación y fila del snapshot lleva
`accountId` de Steam validado y `client`, el slot actual o `0` si está
desconectado. Un consumidor que difiera una acción valida de nuevo la cuenta
del slot. Las señales previas a la validación de Steam se mantienen en el
detector y pueden contribuir al seguimiento cuando la cuenta se valide.

- `L4D2Guard_OnDetection` anuncia una observación normalizada con `client`,
  `accountId`, tipo e ID de detección.
- `L4D2Guard_GetDetectionDetails(detectionId, result)` recupera el tick del
  servidor, el texto diagnóstico y el `trackingId`, que vale `0` si todavía
  no hay un seguimiento activo o por abrirse. El detalle está disponible
  durante el aviso y dentro de los últimos 256 IDs de detección y solicitud
  de ban de esa carga. Si el ID es inválido, corresponde a un ban o caducó,
  devuelve `false` y conserva el destino. La señal que abre el seguimiento
  se entrega antes de `Tracking_Started`.
- `L4D2Guard_GetDetectionEvidence(detectionId, result, length)` está disponible
  desde 1.8.8. Copia un JSON de hasta `L4D2_GUARD_EVIDENCE_LENGTH - 1` bytes
  con la misma vigencia que el detalle. Incluye `target` y la clase conocida
  `infected_class`. Aimbot añade `headshot` y, si hay impactos, `hit_count`
  y `hitgroups`. Aimlock añade `first_target` y la clase conocida de la primera
  muestra en `first_infected_class`. El consumidor comprueba el native opcional.
  Si falta el ID o el búfer es insuficiente, devuelve `false` sin escribir.
- `L4D2Guard_GetDetectionContext(detectionId, result)` copia un
  `L4D2GuardDetectionContext` con tipo, AccountID, SteamID64, mapa, arma,
  categoría de objetivo y posiciones del jugador y del objetivo. Aimbot añade
  headshot, máscara de señales, delta y delta total. Aimlock añade la categoría
  y ambas posiciones de la primera muestra. Los campos específicos se interpretan
  según `result.detection`. La consulta comparte la retención y los errores de
  `GetDetectionDetails` y funciona con cualquier formato de log, incluso apagado.
  Los consumidores opcionales que también admiten proveedores v1 comprueban
  `GetFeatureStatus(FeatureType_Native, "L4D2Guard_GetDetectionContext")`
  antes de invocarlo.
- `L4D2Guard_OnTrackingChanged` entrega `Started` y un único cierre para el
  mismo `trackingId`. El ID se conserva al pasar de capítulo mientras
  permanezca activo el seguimiento. Los motivos de cierre son `Expired`,
  `Disconnected`, `BanRequested` y `PluginUnload`.
- `L4D2Guard_OnBanRequested` entrega la intención de sancionar con el seguimiento
  todavía activo si existe. La admisión y el resultado corresponden al
  proveedor. BanSystem conserva la relación con la demo y confirma la sanción.
- `L4D2Guard_GetTrackingSnapshot` llena un `ArrayList` del consumidor con filas
  `L4D2GuardTracking`. Devuelve el total de filas o `-1` si el snapshot no está
  listo o el destino no tiene el tamaño de fila requerido. El snapshot permite
  recuperar el estado al cargar tarde.

Los IDs de detección, seguimiento y solicitud tienen alcance de una carga del
plugin. Los consumidores reconstruyen su estado al detectar una recarga de
`l4d2_guard`. El tick del servidor y el tick de grabación pertenecen a relojes
distintos. Los forwards son observacionales. El seguimiento comienza con dos señales normalizadas dentro de sus ventanas
de diez minutos. Aimlock normaliza dos señales crudas cercanas. El cambio de
capítulo conserva el seguimiento durante una gracia de 120 segundos para
que vuelva la misma cuenta. Si no vuelve, se cierra como `Disconnected`.

### Satélite SQL

`l4d2_guard_sql.smx` consume el forward de auditoría `L4D2Guard_OnAudit`
del core incluido en el mismo paquete. Recibe también macros, Bhop, expulsiones
y resultados de solicitudes de ban. Los forwards de detección y seguimiento
de Aimbot/Aimlock siguen disponibles para BanSystem.

Conserva `l4d2_guard_database` en el CFG habitual de Guard. Su valor vacío
desactiva SQL; para habilitarlo, indica el nombre de una entrada de `databases.cfg`.
El satélite consulta el driver de la conexión: usa `utf8mb4` para `mysql`,
`UTF8` para `pgsql` y la codificación propia de SQLite para `sqlite`. El satélite aplica el valor al completar la configuración
del mapa o tras recargarse. Al habilitarlo por primera vez a mitad de un mapa,
asegúrate de que la ConVar tenga el valor deseado. Las escrituras comienzan al
terminar la inicialización de la tabla. El satélite escribe la versión del core en `guard_version`
y el identificador de Steam en `steamid` (SteamID2).

Desde la versión 1.1.0, el satélite registra `server_tick` y `demo_tick` al recibir la auditoría.
El segundo contiene el tick del grabador SourceTV activo, incluido el 0. Queda
en SQL `NULL` cuando el grabador no facilita un tick. Las filas anteriores
conservan ambos campos en `NULL`. Al conectar, el satélite comprueba las
columnas y añade las que falten antes de escribir. En PostgreSQL el propietario
también puede preparar una tabla existente con
`pgsql/03_add_guard_detection_ticks.sql` antes de actualizar el plugin.

### Impactos por zona

Desde Guard 1.8.6, los registros de Aimbot incluyen `hit_count` y un bloque
`hitgroups` en KeyValues. En texto se ven como
`HitCount=8 Hitgroups={"head":2,"chest":5,"left_arm":1}`. Guard observa
`SDKHook_TraceAttackPost` de SDKHooks y cuenta las trazas de la víctima
evaluada desde el último `weapon_fire` del atacante en ese comando hasta la baja.
El recuento puede incluir varios perdigones. Describe las trazas observadas,
sin garantizar daño efectivo por traza. El campo `headshot` conserva el valor
del evento del juego. Las zonas posibles son `generic`, `head`, `chest`,
`stomach`, `left_arm`, `right_arm`, `left_leg`, `right_leg`, `gear` y `other`.

Guard SQL 1.2.0 guarda el total en `hit_count` (INTEGER) y la distribución
en `hitgroups` (TEXT con JSON) en la misma auditoría positiva de Aimbot.
En PostgreSQL se puede aplicar antes `pgsql/04_add_guard_detection_hits.sql`.
Los registros históricos, las demás auditorías y las muestras sin trazas
asociadas o con más de 64 trazas por disparo conservan ambos campos en
`NULL`. En los logs se omiten cuando faltan datos. Las observaciones de
comunes incluyen sólo el blanco actual y siguen siendo exclusivas del log.
El recuento se guarda antes del temporizador y queda fuera de las decisiones
de detección y sanción.

### Clase de infectado especial

Desde Guard 1.8.7, `infected_class` identifica la clase de la víctima de
Aimbot al morir o del segundo objetivo de Aimlock. Para la primera muestra
de Aimlock se guarda `first_infected_class`. Cada clase se lee con
`L4D2_GetPlayerZombieClass` durante la muestra correspondiente. Se conserva
la categoría de objetivo original. Los valores posibles son `smoker`,
`boomer`, `hunter`, `spitter`, `jockey`, `charger` y `tank`.

En texto, un par de Aimlock puede verse como
`FirstInfectedClass=smoker InfectedClass=tank`. Los registros KeyValues
usan los mismos nombres de campo que Guard SQL 1.3.0. Cada campo sin clase
aplicable se omite en logs y queda en SQL `NULL`. Esto incluye objetivos
supervivientes y clases desconocidas. Las filas históricas conservan
ambos campos en `NULL`. En PostgreSQL la migración opcional previa es
`pgsql/05_add_guard_detection_classes.sql`.

El satélite consulta `L4D2Guard_GetAuditInfectedClass` durante
`L4D2Guard_OnAudit`. Los nombres acompañan las detecciones positivas ya
registradas, independientemente de los impactos disponibles. La clase
queda fuera de los cálculos, contadores y decisiones de sanción.

### Scripts de inicialización

El ZIP incluye `configs/sql-init-guard/{pgsql,mysql,sqlite}/` bajo SourceMod.
Para inicializar `guard_detections` en una base PostgreSQL nueva, ejecuta
`pgsql/00_create_guard_detections.sql`. Para preparar las tablas auxiliares,
ejecuta `01_create_guard_events.sql` y después `02_create_guard_aim_samples.sql`
con el cliente del motor correspondiente. En SQLite activa
`PRAGMA foreign_keys = ON` en cada conexión que escriba. Ambos scripts se pueden
repetir sobre el mismo esquema. `occurred_at` se expresa en segundos Unix y
`server_tick` pertenece al mapa e instancia indicados en la fila. Cada evento
puede tener una muestra para Aimbot, dos ordenadas para Aimlock o ninguna para
una macro. Las posiciones están en coordenadas del mundo. El satélite actual
continúa escribiendo en `guard_detections`; estos scripts preparan las tablas
para la integración del nuevo escritor.

## Compatibilidad

El plugin solo carga en Left 4 Dead 2. El instalador reemplaza los binarios de Lilac y AoC Guard por `l4d2_guard.smx`. Demo consume la API v1 y Access recibe las solicitudes de ban. Al migrar a `l4d2_guard.cfg`, el instalador conserva los valores de las opciones vigentes, retira las obsoletas y quita el encabezado de KiD's Convar Class. SourceMod ejecuta el archivo existente y genera uno con los valores por defecto si hace falta.

Guard selecciona automáticamente el proveedor de sanciones cuando está
cargado exactamente uno de estos plugins: BanSystem Access, Material Admin,
SourceBans++, SourceBans clásico o BaseBans. Con cero o varios proveedores, las
detecciones siguen funcionando y Guard suspende las sanciones automáticas
del anticheat. BanSystem Access requiere el native de sanciones de Guard.
`sm_guard status` muestra los proveedores detectados y el motivo del bloqueo.
Si una solicitud de ban se omite por falta de proveedor, Guard imprime en la consola del servidor el jugador, su UserID y AccountID, la duración en minutos (0 indica permanente) y el motivo. El aviso funciona con el debug desactivado.
Guard reconoce el plugin estándar `basebans.smx` en ejecución, incluso en un
subdirectorio de plugins. Con BaseBans seleccionado, usa `BanClient` de
SourceMod por SteamID, con la duración y el motivo del detector. SourceMod
gestiona la expulsión. Una solicitud rechazada queda en la auditoría como
solo registro y una detección posterior puede reintentarla.

La máscara `l4d2_guard_common_infected_flags` selecciona los detectores que evalúan comunes para supervivientes. Los valores son `0` desactivado, `1` Aimbot, `2` Aimlock y `3` ambos (predeterminado). Cada detector respeta también su propio ConVar. Para comunes, ambos observan únicamente cambios de blanco entre disparos letales. Autoshoot queda fuera: las bajas de comunes tampoco incrementan ni reinician su racha.

En la prueba de Vanilla DEV cada disparo puede aportar una sola baja. La primera baja alineada con la mira sirve de referencia. Para registrar la siguiente, debe corresponder a otro común en otra dirección y llegar en un segundo como máximo. Guard examina los comandos entre ambos disparos. Busca un giro de más de 10° que sale de la dirección anterior y deja la mira a 5° o menos del nuevo blanco, reduciendo el error angular a menos de un quinto. Aimlock requiere además un giro de más de 20°, una reducción a menos de un décimo y más de 0,1 s de alineación hasta el tiro. La dirección de referencia se calcula con la posición del blanco al morir. Estos criterios experimentales pueden omitir cambios reales, especialmente a corta distancia o con blancos en movimiento.

El evento de log `common_aim_observation` identifica los blancos por referencias de entidad con número de serie, los ticks de los dos disparos, el arma, el mapa, el ángulo del giro y el tiempo entre tiros y de alineación. Las dos señales se guardan juntas si coinciden. Las observaciones sólo alimentan el log y el resumen del mapa. Quedan fuera de sospechas, seguimiento, forwards de detección y sanciones.

## Eventos del juego

Los hooks de L4D2 Guard se contrastan con las declaraciones de Left 4 Dead 2
recogidas en el [catálogo de eventos](../l4d2_game_events.json).

| Evento | Campos que lee L4D2 Guard | Uso |
| --- | --- | --- |
| `map_transition` | Ninguno | Conserva el seguimiento de Aimbot y Aimlock al cambiar de capítulo. |
| `weapon_fire` | `userid`, `weaponid` | Asocia el arma disparada al comando actual. |
| `player_death` | `attacker`, `userid`, `entityid`, `type`, `weapon` | Evalúa bajas de jugadores y, según la máscara de comunes, registra cambios de blanco por disparo. |
| `player_spawn` | `userid` (`short`) | Inicia la gracia por aparición. |
| `player_changename` | `userid` (`short`) y `newname` (`string`) | Valida el nuevo nombre del jugador. |

`player_spawn` y `player_changename` vienen del archivo `gameevents.res` que
distribuye L4D2. Las entidades `trigger_teleport` marcan la gracia por teletransporte
mediante su salida `OnEndTouch`.

## Preguntas frecuentes

### ¿Qué es Autoshoot?

Autoshoot es cuando un cheat dispara un tiro perfecto de un solo tick. Es común en ciertos aimbots.

La detección busca disparos perfectos de un tick que terminan en una muerte dos veces seguidas. También puede quedar registrado si al mismo tiempo se detecta otro tipo de aimbot.

Puede existir un falso positivo, pero debería ser raro. Un caso conocido es usar binds como `bind mwheeldown +attack`, porque la rueda del mouse puede generar entradas extremadamente precisas de un tick.

Además, como esta función dispara por el jugador, no es fácil verificarla observando al sospechoso o revisando demos de STV. Autoshoot no se ve claramente en demos ni para espectadores.

### ¿Qué hace el parche de ángulos?

Limita la inclinación vertical de la vista y pone la rotación lateral en cero. Se controla con `l4d2_guard_angles_patch`.

### ¿Las macros cuentan como trampas?

No en el mismo sentido que un cheat interno.

Una macro es, por ejemplo:
- un script externo como AutoHotKey
- un uso de rueda del mouse para spamear inputs

Por eso sus castigos suelen ser más acotados que los de un cheat tradicional. También están desactivadas por defecto en muchos entornos porque no todos los servidores quieren tratarlas como una infracción fuerte.

## Mensajes de inicio

`l4d2_guard_startup_print` controla el banner de carga, el estado de los proveedores
de bans y la tabla de Bhop. El valor predeterminado `0` silencia esa salida y `1` la muestra. Se evalúa después
de cargar la configuración y una sola vez por instancia del plugin. Guardar
`l4d2_guard_startup_print 0` en el `l4d2_guard.cfg` activo. Se usa
`cfg/l4d2_guard.cfg` si existe y `cfg/sourcemod/l4d2_guard.cfg` en los demás casos.

El comando explícito `sm_guard status` continúa mostrando el informe aunque el
inicio esté silenciado. La opción no cambia detecciones, bans, archivos de log,
la bienvenida `l4d2_guard_welcome` ni avisos operativos/errores. Cambiarla después del
inicio no vuelve a imprimir el banner en cada mapa.

El instalador AoC migra la configuración anterior al nombre
`l4d2_guard.cfg` en la misma ubicación efectiva y convierte los prefijos
de las opciones. En una instalación manual, renombra el CFG existente en su
misma carpeta antes de cargar el binario nuevo. Los registros se escriben en
`logs/l4d2_guard.log`.
La integración opcional de SourceIRC usa el flag de canal `l4d2_guard`.

## Log de diagnóstico

`l4d2_guard_debug_flags` activa categorías en
`addons/sourcemod/logs/l4d2_guard/debug.log`. El valor predeterminado es `0`.
Los cambios desde la consola son inmediatos. Para conservarlos entre mapas y
reinicios, guarda el valor en `l4d2_guard.cfg`.

| Bit | Categoría | Registra |
| --- | --- | --- |
| 1 | Lifecycle | Cambios de máscara y alta o baja de bibliotecas opcionales. |
| 2 | Aimbot | Sospechas, señales y umbral. |
| 4 | Aimlock | Sospechas y umbral. |
| 8 | Bhop | Sospechas, saltos y ticks. |
| 16 | Macro | Sospechas de salto o disparo automático. |
| 32 | Bans | Proveedor elegido y resultado de admisión en BanSystem. |
| 64 | Tracking | Alta y cierre de seguimientos de puntería. |
| 128 | ConVar | Respuestas inválidas y consultas que superan el límite de fallos. |
| 256 | Red | Acciones ante interpolación sobre el límite. |

Suma los bits para combinar categorías. `l4d2_guard_debug_flags 70` habilita
Aimbot, Aimlock y Tracking. `511` habilita todas y `0` cierra el archivo.
El debug funciona de forma independiente del log de sanciones y de SourceIRC.
En el resultado de BanSystem, `accepted=1` indica admisión de la solicitud.

## Comandos de consola

`sm_guard` muestra la ayuda desde la consola del servidor.

| Comando | Acción |
| --- | --- |
| `sm_guard status` | Muestra el proveedor de bans y su disponibilidad. |
| `sm_guard banlen bhop 15` | Fija en 15 minutos el ban por Bhop. |
| `sm_guard bhop min 7` | Ajusta el mínimo de Bhop en el modo personalizado. |
| `sm_guard datefmt` | Lista las opciones del formato de fecha. |

### Formato del log de detecciones

Configura `l4d2_guard_log_format` en el CFG del servidor. El valor se aplica
desde la siguiente escritura. Las rutas son relativas al directorio de SourceMod
de cada instancia.

| Valor | Formato | Archivo |
| --- | --- | --- |
| `0` (predeterminado) | Texto plano | `logs/l4d2_guard.log` |
| `1` | Valve KeyValues | `logs/l4d2_guard.kv.log` |

El archivo KeyValues es una secuencia de bloques independientes con raíz
`"l4d2_guard"`. Cada bloque contiene el evento, la versión, el timestamp Unix
y el tick del servidor. Los nuevos bloques guardan los detalles en campos propios.
Los bloques históricos pueden incluir también `message`. Las detecciones de Aimbot y Aimlock también exponen
el mapa, el arma y las posiciones como claves individuales. Para importar
un bloque en SourceMod, activa `SetEscapeSequences(true)` en el lector.

Con SourceTV Manager cargado y una demo en grabación, Guard añade el tick actual
del grabador (`demo_tick` en KeyValues o `DemoTick` en texto). El tick 0 es válido.
Una vez abierta esa demo, usa `demo_gototick <demo_tick>` en la consola. El valor
corresponde al momento del registro y puede diferir de `server_tick`.
Si el grabador está inactivo o el tick no está disponible, el campo se omite.

El encabezado del log identifica al jugador con `AccountID` y `SteamID64`.
Si no hay una identidad de Steam validada, ambos campos muestran `unknown`.

### Contexto de las bajas evaluadas por Aimbot

El aviso y el detalle del forward de detección incluyen la categoría de la víctima
(`special`, `survivor` u `other`), el arma y el indicador de headshot
del evento de muerte. Al terminar el mapa o descargar el plugin, el log muestra
por categoría las bajas evaluadas (`Evaluated`) y cuántas activaron alguna señal
de aimbot (`Flagged`). Cada baja marcada cuenta una vez, aunque active varias
señales o sea la primera sospecha que Guard omite en el log individual.

### Contexto de las comprobaciones de Aimlock

Para objetivos con slot de jugador, cada detección reúne dos muestras. El aviso y el forward indican la categoría
del objetivo en la primera (`FirstTarget`) y en la segunda (`Target`), junto
con el arma activa en la segunda (`ActiveWeapon`). Las muestras pueden
corresponder a objetivos distintos. Aimlock observa la mira sin requerir un
disparo, por lo que el headshot no aplica.

El resumen de Aimlock agrupa por categoría las comprobaciones de objetivos
(`Evaluated`) y las muestras positivas que pasaron el filtro de proximidad
(`Flagged`). Un mismo objetivo con slot de jugador puede evaluarse varias veces. En la categoría `common`, ambos resúmenes cuentan disparos letales alineados evaluados y cambios registrados por el detector.

Ambos detectores incluyen el mapa y coordenadas mundiales X, Y, Z redondeadas
a la unidad. `PlayerPos` corresponde a los ojos del jugador y `TargetPos`
al punto del objetivo usado por el detector. Para la observación de un común, Guard usa los ojos
o, si no están disponibles, un punto al 75 % de la altura de sus límites.
Aimbot captura estas posiciones al procesar la muerte. Aimlock las captura en
cada muestra y conserva además `FirstPlayerPos` y `FirstTargetPos` para la
primera. Estas coordenadas ubican la escena, pero no identifican el punto de
impacto de una bala.

Los informes individuales de Aimbot y Aimlock incluyen el tick del servidor al
emitir la detección (`ServerTick` en texto y `server_tick` en KeyValues). Es
el mismo valor que entrega `L4D2Guard_GetDetectionDetails`. En Aimbot la
evaluación ocurre después de la baja. En Aimlock corresponde a la segunda muestra.

En Auto-Jump y Auto-Shoot, el informe incluye el tick del servidor en que Guard
detectó el patrón de pulsaciones. El texto usa `ServerTick`, y KeyValues y la
traza de depuración de macros usan `server_tick`.

### Rachas de Bhop y actividad de salto

El log principal escribe un resumen por racha reportable. Al alcanzar el umbral,
Guard emite un aviso inmediato (`bhop_threshold`) y al cerrar la racha escribe
el resumen (`bhop`). Ambos llevan el mismo `streak_id`, único durante la carga
del plugin. `reason` indica si terminó al aterrizar, por intervalo corto o
porque cesó la observación (por ejemplo, desconexión). Los valores de un cierre
interrumpido describen hasta el último comando observado.

| Campo en KeyValues | Significado |
| --- | --- |
| `bhops` | Saltos encadenados que contó Bhop, excluido el salto inicial. |
| `jump_commands` | Comandos con salto activo, con el mismo descuento inicial. |
| `extra_commands` | Diferencia entre los dos contadores anteriores. |
| `air_presses` | Transiciones de salto suelto a pulsado observadas en el aire. Mantenerlo pulsado suma comandos, pero solo la transición cuenta como pulsación. |
| `macro_auto_jump` | `detected` cuando una ventana de Auto-Jump alcanzó el umbral durante la racha. `evaluated_no_alert` requiere cobertura de toda la racha. `not_evaluated` indica cobertura ausente o incompleta. |
| `detections` | Contador de sospechas de Bhop en el momento del informe. |

Por ejemplo, 13 saltos y 32 comandos dan 19 comandos extra. El campo
`air_presses` permite ver cuántas pulsaciones nuevas se observaron en el aire.
Estos campos describen las entradas recibidas por el servidor.

En los informes Macro, `presses` cuenta las pulsaciones observadas,
`window_commands` indica la capacidad de la ventana en comandos y `threshold`
el umbral configurado. La ventana es móvil y se limpia al detectar el patrón.
El estado de Auto-Jump se refiere a ventanas que alcanzaron el umbral durante
la racha, aunque la ventana haya comenzado antes o el módulo aún no emita su
propio aviso.
