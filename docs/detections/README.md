# Detecciones e integración de L4D2 Guard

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

## Funcionalidades adicionales

- Parche de trampas de ángulo.
- Expulsión por interpolación superior al límite de `l4d2_guard_max_lerp`.
- Expulsión por ping excesivo.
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

### L4D2 Guard API v1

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

## Compatibilidad

El plugin solo carga en Left 4 Dead 2. El instalador reemplaza los binarios de Lilac y AoC Guard por `l4d2_guard.smx`. Demo consume la API v1 y Access recibe las solicitudes de ban. Al migrar a `l4d2_guard.cfg`, el instalador conserva los valores de las opciones vigentes, retira las obsoletas y quita el encabezado de KiD's Convar Class. SourceMod ejecuta el archivo existente y genera uno con los valores por defecto si hace falta.

Guard selecciona automáticamente el proveedor de sanciones cuando está
cargado exactamente uno de estos plugins: BanSystem Access, Material Admin,
SourceBans++ o SourceBans clásico. Con cero o varios proveedores, las
detecciones siguen funcionando y Guard suspende las sanciones automáticas
del anticheat. BanSystem Access requiere el native de sanciones de Guard.
`sm_guard status` muestra las bibliotecas detectadas y el motivo del bloqueo.

La máscara `l4d2_guard_common_infected_flags` selecciona los detectores que evalúan comunes para supervivientes. Los valores son `0` desactivado, `1` Aimbot, `2` Aimlock y `3` ambos (predeterminado). Aimbot analiza bajas por disparo y Aimlock muestrea el común en la mira.

## Eventos del juego

Los hooks de L4D2 Guard se contrastan con las declaraciones de Left 4 Dead 2
recogidas en el [catálogo de eventos](../l4d2_game_events.json).

| Evento | Campos que lee L4D2 Guard | Uso |
| --- | --- | --- |
| `map_transition` | Ninguno | Conserva el seguimiento de Aimbot y Aimlock al cambiar de capítulo. |
| `weapon_fire` | `userid`, `weaponid` | Asocia el arma disparada al comando actual. |
| `player_death` | `attacker`, `userid`, `entityid`, `type`, `weapon` | Evalúa bajas de jugadores y, con el bit 1, bajas de comunes por disparos. |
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

### ¿Cómo trata L4D2 Guard el ping alto?

No exactamente como castigo permanente.

El módulo opcional de ping alto aplica una expulsión temporal corta, para evitar que un jugador con latencia extrema vuelva a entrar de inmediato tras un simple kick. Está pensado más como una medida operativa que como una detección de cheat.

## Mensajes de inicio

`l4d2_guard_startup_print` controla el banner de carga y el informe automático de
proveedores/bans: `0` los silencia (predeterminado), `1` imprime. Se evalúa después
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
| 256 | Red | Acciones ante ping o interpolación sobre el límite. |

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
