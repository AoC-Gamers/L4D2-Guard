# Changelog

## [Unreleased]

### Desarrollo

- Se retiró la copia local del catálogo de eventos de L4D2.

- En Linux local, `make deps-smx` reutiliza paquetes de SourceMod de la caché compartida si el servidor confirma el ETag y el SHA-256 local coincide. Cada proyecto conserva su propia copia de los compiladores y los includes.

## 1.8.8

- El native opcional `L4D2Guard_GetDetectionEvidence` entrega la categoría, las clases y los impactos disponibles por ID de detección, incluso antes de abrir el seguimiento.

## 1.8.7

- Los registros de Aimbot y Aimlock incluyen la clase del infectado especial observado. Aimlock conserva por separado las clases de la primera y la segunda muestra. Se mantienen las reglas de detección y sanción.
- Guard SQL 1.3.0 añade las columnas opcionales `infected_class` y `first_infected_class` a `guard_detections` y consulta el nuevo native `L4D2Guard_GetAuditInfectedClass` durante la auditoría.

## 1.8.6

- Guard registra los impactos por zona de la víctima evaluada en los logs de Aimbot y de observaciones de comunes. Varios perdigones mantienen una sola evaluación por disparo. Se conservan los criterios de detección y sanción.
- Guard SQL 1.2.0 agrega `hit_count` y `hitgroups` opcionales a `guard_detections`. La migración conserva las filas históricas y el nuevo native `L4D2Guard_GetAuditHits` mantiene la firma de `L4D2Guard_OnAudit`.

## 1.8.5

- Los registros de Guard incluyen el tick de la demo cuando SourceTV está grabando. Los bloques KeyValues guardan los detalles de cada evento en campos propios y omiten el campo duplicado `message`.
- Guard SQL 1.1.0 guarda `server_tick` y `demo_tick` en `guard_detections`. Las filas históricas conservan ambos valores en `NULL` y las auditorías sin grabación conservan `demo_tick` en `NULL`.

## 1.8.4

- La ayuda de `l4d2_guard_common_infected_flags` aclara qué observaciones se guardan. Se mantienen los valores `0` (desactivado), `1` (Aimbot), `2` (Aimlock) y `3` (ambos, predeterminado).
- Autoshoot excluye las bajas de infectados comunes. Estos disparos tampoco incrementan ni reinician la racha de Autoshoot frente a otros blancos.
- Aimbot y Aimlock registran giros bruscos entre dos comunes distintos abatidos con disparos separados. Cada disparo aporta como máximo una baja, aunque alcance a varios infectados en fila. Aimlock exige además que la mira permanezca alineada con el segundo blanco antes del disparo.
- El evento `common_aim_observation` reúne las señales de ambos detectores e identifica el mapa, el arma, los dos blancos, los ticks de disparo, el ángulo del giro, el intervalo entre disparos y el tiempo de alineación. Las observaciones de comunes sólo alimentan el log y el resumen del mapa. Quedan fuera del contador de sospechas, los avisos a administradores, el seguimiento y los bans automáticos.

## 1.8.3

### Detecciones y registros

- Bhop emite un solo aviso de umbral por racha y registra un resumen al cerrarla. El aviso y el resumen comparten un ID. Ambos muestran los saltos encadenados, los comandos con salto activo, los comandos extra y las pulsaciones nuevas en el aire.
- El resumen de Bhop indica si Macro Auto-Jump detectó el patrón, evaluó toda la racha sin alerta o tuvo cobertura incompleta. Los informes de Macro Auto-Jump y Auto-Shoot detallan las pulsaciones observadas, el tamaño de la ventana en comandos y el umbral.
- Los avisos de Aimbot incluyen mapa, arma, tipo de víctima, headshot y posiciones del jugador y del objetivo al producirse la baja. Aimlock registra el objetivo y ambas posiciones de cada una de sus dos muestras, junto con el arma activa en la segunda.
- Los informes de Aimbot, Aimlock y macros incluyen el tick del servidor al detectar la señal. Al finalizar el mapa o descargar Guard, el log resume por tipo de objetivo las bajas evaluadas y marcadas por Aimbot y las comprobaciones evaluadas y marcadas por Aimlock.
- El log identifica al jugador con AccountID y SteamID64. `l4d2_guard_log_format` permite elegir texto plano (`0`, predeterminado) o Valve KeyValues (`1`), cada uno en su propio archivo.

### API y almacenamiento

- La API v2 añade `L4D2Guard_GetDetectionContext` para consultar por ID los datos estructurados de Aimbot y Aimlock. Conserva los forwards de la v1, la consulta del tick y del diagnóstico, y la instantánea de seguimientos activos para consumidores que cargan tarde.
- El core emite `L4D2Guard_OnAudit`. El satélite opcional `l4d2_guard_sql.smx` recibe los eventos y escribe en `guard_detections`, con la versión del core en `guard_version`. Usa la conexión de `l4d2_guard_database` y selecciona la codificación según el driver MySQL, PostgreSQL o SQLite. El valor vacío desactiva el registro SQL.
- El paquete incluye dos scripts de inicialización por motor bajo `configs/sql-init-guard/`. Permiten crear manualmente `guard_events` y `guard_aim_samples` para el futuro registro de eventos y muestras.

### Configuración y compatibilidad

- Guard reconoce `basebans.smx` en ejecución como proveedor de bans por SteamID. `sm_guard status` muestra su disponibilidad. Si hay varios proveedores activos, Guard informa el conflicto y suspende los bans automáticos.
- Si falta el proveedor al tramitar un ban, la consola del servidor identifica al jugador por nombre, UserID y AccountID, e indica la duración solicitada y el motivo. El aviso funciona con el debug desactivado.
- `l4d2_guard_filter_name` pasa de `2` a `1` por defecto. Los nombres inválidos, incluidos los que contienen saltos de línea, provocan una expulsión. Los CFG que fijan un valor explícito conservan su comportamiento.
- La tabla de valores de Bhop respeta `l4d2_guard_startup_print`. Con `1` se imprime una vez por carga del plugin, después de aplicar el preset. Con `0` la consulta manual sigue disponible en modo personalizado.
- `l4d2_guard.smx` reemplaza al binario anterior y registra la biblioteca `l4d2_guard`. El plugin carga exclusivamente en Left 4 Dead 2. Se retiraron los detectores inactivos en ese juego y la sanción por ángulos inválidos. El parche de ángulos sigue disponible.
- Se retiró el control de ping alto, incluido el traslado a espectador y el ban temporal, junto con `l4d2_guard_max_ping` y `l4d2_guard_max_ping_spec`. Se retiró la detección de lerp cero o bajo. La expulsión por interpolación alta queda desactivada por defecto con `l4d2_guard_max_lerp "0"`.
- Macros y Bhop toman el tickrate del parámetro de lanzamiento `-tickrate`. Si falta o su valor es cero o negativo, usan 30. A ese valor, el detector de macros queda inactivo.
- Guard traduce el motivo del ban al idioma del jugador sancionado. Se retiró `l4d2_guard_ban_language`.
- Se actualizaron las descripciones de las ConVars. Los comandos, los registros y las traducciones usan el nombre L4D2 Guard. Las traducciones conservan sus colores y el README recoge la atribución original. El instalador migra las opciones vigentes y `sm_guard` reúne los comandos `status`, `banlen`, `bhop` y `datefmt`.

### Desarrollo

- Make y GitHub Actions comparten el empaquetado. Los workflows de ramas y releases validan el contenido del ZIP antes de subirlo, incluidos ambos plugins y los seis scripts SQL.

## 1.8.1

- Identificación de `Lilac Anti-Cheat` como emisor de consola en las solicitudes de sanción.
- El proveedor seleccionado guarda, correlaciona y aplica las solicitudes. Si está indisponible, la solicitud falla sin pasar a otro proveedor.
- Material-Admin, SourceBans y BaseBans siguen disponibles cuando la integración opcional de solicitudes está desactivada.
- Exposición del inicio, cierre e instantánea de seguimientos Aimbot/Aimlock mediante `lilac.inc`, identificados por AccountID y SteamID64.
- Conservación del seguimiento entre capítulos de L4D2 y cierre por vencimiento, desconexión, solicitud de ban o descarga del plugin, con protección frente a reutilización de slots.
- Aclaración de que `lilac_cheater_banned` y el cierre por solicitud de ban expresan intención, sin confirmar aceptación ni persistencia de la sanción.
- Incorporación de `lilac_startup_print`, con valor predeterminado `0`, para controlar el banner y el informe automático de inicio; `lilac_ban_status` conserva su salida explícita.
- Homologación del canal continuo: `develop` publica `channel/develop` y `main` publica `channel/latest`, manteniendo los artefactos de cada ejecución identificados por el SHA completo.

## 1.8.0

- Reorganización del repositorio al layout estándar:
  - `addons/sourcemod/scripting`
  - `addons/sourcemod/translations`
- Exposición de `addons/sourcemod/scripting/include/lilac.inc` como include público del proyecto.
- Preparación de artefactos de release con:
  - `addons/sourcemod/plugins/lilac.smx`
  - `addons/sourcemod/scripting/lilac.sp`
  - `addons/sourcemod/scripting/lilac/**`
  - `addons/sourcemod/scripting/include/lilac.inc`
  - `addons/sourcemod/translations/**`
- Implementación de CI para compilar el plugin de SourceMod en ramas `main` y `develop`.
- Implementación de workflow de release para publicar artefactos versionados por tag.
- Validación automática del artefacto para asegurar que incluya el binario, el include público y las traducciones necesarias.
- Empaquetado automático de releases en `.zip` con la estructura instalable de SourceMod.
- Corrección del guard de aimbot para evitar comprobaciones duplicadas por tick sobre el atacante.
- Corrección de las consultas `QueryClientConVar` para asociar las respuestas al `userid` correcto y evitar aplicar resultados a un slot reciclado.
- Eliminación completa del soporte a auto update mediante Updater.
- Aclaración de que los cambios de configuración de base de datos requieren recarga del plugin o cambio de mapa para aplicarse.

## 1.7.4

- Se eliminó la necesidad de descargar otros includes de terceros (SB, SB++, MA y Updater).
- Se eliminaron las comprobaciones de ángulos en L4D1 y L4D2 (la corrección llegaría en 1.8).
- Se agregó un define en `lilac.sp` para soporte de TF2Classic.
- Se agregó soporte para la versión antigua de SourceBans.
- Se agregaron advertencias en chat de administradores para jugadores sospechosos (Aimbot, Aimlock y Bhop).
- Se eliminaron advertencias personalizadas al compilar (algunas personas las confundían con errores).
- Se corrigió un bug donde múltiples comprobaciones de aimbot se disparaban al conseguir varias muertes con un mismo disparo.
- Se actualizó el código fuente para compilar en SM 1.11 sin warnings.

## 1.7.3

- Se eliminó una función redundante.
- Se agregó una comprobación de tiempo en el aire a la detección de Bhop (por defecto 0.3 segundos).
- Se corrigió un problema donde los baneos por Bhop no siempre registraban la cantidad de saltos.
- Se actualizaron los presets por defecto de Bhop.
- Se actualizaron las traducciones al checo, gracias a luk27official.

## 1.7.2

- Se agregó soporte experimental para TF2Classic (requiere recompilar manualmente con `TF2C` definido en el código).
- Se agregaron traducciones al finlandés, por Veeti.
- Se eliminaron flags UTF-8 sin uso.
- Se cambiaron las ConVars para usar la versión con methodmaps de kidfearless.
- Se corrigió que el aimbot se comprobara en jugadores muertos (debería arreglar granadas en CS:GO).

## 1.7.1

- Se reorganizó el código fuente en archivos separados.
- El plugin en sí sigue siendo un solo archivo, lo que facilita la instalación.
- Esto también debería hacer el código más fácil de seguir.
- Se eliminó el método "Randomized" del parche de backtrack, ya que "Lock" es mejor.
- Se eliminó el código antiguo de detección de Bhop.
- La detección de Bhop ahora tiene configuraciones predefinidas y un modo personalizado.
- `lilac_bhop 1 & 2` fueron deshabilitados; si tu configuración usa esos modos, cambiará automáticamente a "Medium".
- Se agregó soporte para SourceIRC.
- Se agregó la ConVar `lilac_sourceirc` (por defecto 1), para enviar logs a SourceIRC.
- Se agregó registro en base de datos.
- Se agregó la ConVar `lilac_database` (por defecto ""), para enviar logs a MySQL o SQLite.
- Se agregó el comando `lilac_bhop_set`, disponible solo si `lilac_bhop` está en 3 (modo personalizado).
- Se agregaron advertencias de compilación si fallan los includes de SourceBans++, Material-Admin o Updater.
- Esas advertencias no son errores.
- Se agregó la ConVar `lilac_ban_language` (por defecto 1), que define el idioma usado para las razones de ban.
- `1 = Servidor`
- `2 = Cliente`
- Se agregó Counter-Strike:Source a la lista oficial de juegos soportados.
- Se agregó un nuevo modo de ConVar para macros (`lilac_macro 2`), que permite detectar macros sin registrarlos.
- Se agregó la ConVar `lilac_macro` (por defecto 0), para detectar uso de macros.
- Se agregó la ConVar `lilac_macro_warning` (por defecto 1).
- `0 = Deshabilitado`
- `1 = Advertir al jugador`
- `2 = Advertir a los admins`
- `3 = Advertir a todos`
- Se agregó la ConVar `lilac_macro_method` (por defecto 0).
- `0 = Kick`
- `1 = Ban` (la duración por defecto es 15 minutos, mínimo 15 y máximo 60).
- Se agregó la ConVar `lilac_macro_mode` (por defecto 0), que define qué tipos de macros detectar.
- `0 = Todos`
- `1 = Auto-Jump`
- `2 = Auto-Shoot`
- Se agregó la ConVar `lilac_filter_name` (por defecto 2).
- `0 = Deshabilitado`
- `1 = Solo kick`
- `2 = Banear a cheaters con saltos de línea en el nombre`
- Se agregó la ConVar `lilac_filter_chat` (por defecto 1).
- Filtra caracteres inválidos en el chat y también bloquea el spam de Bismillah.
- Se corrigió que `sm_basepath` no se respetara.
- Se corrigió el spam del mensaje de estado de bans (`lilac_ban_status`).
- Se corrigió el orden general del código para hacerlo más eficiente.
- Se corrigió que el método de detección de Aimlock estuviera inflado y no funcionara correctamente.
- Se corrigió que los teletransportes de mapa causaran problemas en las detecciones de Aimbot/Aimlock y en el parche de Backtrack.
- Se corrigió un falso positivo de NoLerp en servidores que permiten cualquier interp ratio (`sv_client_min_interp_ratio && sv_client_max_interp_ratio`), gracias a RoseTheFox.
- Se actualizó el valor por defecto de `lilac_noisemaker` a `1`.
- Se actualizó toda detección de cheat para permitir un modo "solo log".
- Valores negativos, por ejemplo `lilac_angles -1`, detectarán Angle-Cheats pero solo registrarán el evento.
- Revisa la descripción de las ConVars para más información.
- Se actualizó NoLerp para que sus baneos ya no aparezcan como baneos de ConVars.
- Los baneos por NoLerp ahora tienen su propio mensaje.
- Se actualizó `lilac_ban_status` para incluir la versión de Lilac.
- Se actualizó el estilo de código antiguo.
- Se actualizaron las traducciones al alemán, gracias a freakexeuLow.
- Se actualizaron las traducciones al noruego.
- Se actualizaron las traducciones al español, gracias a 4LEJ4NDRO.

## 1.6.3

- Se corrigió que SourceTV fuera considerado un jugador válido.

## 1.6.2 (Nunca fue lanzada oficialmente en AM)

- Se corrigió un caso raro en TF2 donde los bumper carts usados fuera de las áreas del carrito en mapas oficiales de Halloween podían causar falsos positivos al pararse sobre inclinaciones extrañas.

## 1.6.1

- Se corrigió un bug donde los angle-cheats baneaban a todos los jugadores en L4D y L4D2.

## 1.6.0

- Se eliminó código redundante.
- Se agregó una nueva detección de cheat para CS:GO: Anti-Duck-Delay/FastDuck.
- Se agregó una detección BETA (puede no funcionar) para spam infinito de noisemaker en TF2. Al ser BETA, no banea, solo registra.
- Se agregó soporte BETA para auto updater.
- Se agregó la ConVar `lilac_anti_duck_delay` (por defecto 1), para detectar Anti-Duck-Delay/FastDuck en CS:GO.
- Se agregó la ConVar `lilac_noisemaker` (por defecto 1), para detectar noisemaker infinito en TF2.
- Se agregó la ConVar `lilac_auto_update` (por defecto 0), para habilitar auto update (requiere updater plugin).
- Se agregó la ConVar `lilac_max_ping_spec` (por defecto 0), que mueve jugadores con ping alto al equipo espectador y les advierte sobre un posible kick.
- Se agregó una advertencia en ruso si MA no fue incluido al compilar (`lilac_ban_status`).
- Se agregó un nuevo método de parche de backtrack, `Lock`.
- Se agregó un retraso para forwards, para no spamear otros plugins.
- Se corrigió una descripción demasiado larga para `lilac_max_lerp`.
- Se corrigió un typo en la descripción de la ConVar de ping máximo.
- Se corrigió un typo en código y traducciones.
- Se actualizó Bhop para reducir la probabilidad de falsos positivos.
- Se actualizó el kicker de ping para esperar 100 segundos antes de expulsar en vez de 45.
- Se actualizó el kicker de ping para saltarse jugadores que no lleven más de 120 segundos en juego.
- Se actualizó la duración por defecto del ban por Bhop a 1 mes en vez de permanente.
- Se actualizó Aimlock para comprobar jugadores recién conectados.
- Se actualizó `lilac_ban_status` para indicar si los baneos se harán por SourceBans++, Material-Admin o BaseBans.
- Se actualizó `lilac_ban_status` para mostrar si existen funciones nativas de ban disponibles.
- Se actualizó para que el estado de bans se imprima después de que todos los plugins terminen de cargar, junto con el mensaje de inicio.
- Se actualizó el funcionamiento del ban por SourceBans++/MaterialAdmin para comprobar la existencia de la native, y no el nombre del plugin cargado.
- Se actualizó el verificador de ConVars para ser más básico y consumir menos CPU.

## 1.5.1 (Nunca fue lanzada oficialmente en AM)

- Se agregó el comando `lilac_ban_status`, que imprime en consola del servidor el estado de SourceBans++ y Material-Admin.
- Se eliminó la comparación de `mat_fullbright`, a pesar de ya haber sido quitada de las consultas.

## 1.5.0

- Se agregó la ConVar `lilac_aimbot_autoshoot` (por defecto 1), que habilita la detección de autoshoot.
- Se agregó el comando `lilac_set_ban_length`, para sobreescribir la duración del ban para detecciones específicas.
- Se agregaron traducciones al alemán, español, portugués, turco y ucraniano.
- Se corrigieron falsos positivos de Angle-Cheat en L4D.
- Se corrigió un falso positivo de ConVar `mat_fullbright` en algunos mapas comunitarios.
- Se corrigieron algunos errores en las detecciones de Aimlock.

## 1.4.0 (Nunca fue lanzada oficialmente en AM)

- Se agregó soporte para MateralAdmin.
- Se agregó la ConVar `lilac_ban_length` (por defecto 0), que define la duración del ban en minutos (`0 = para siempre`).

## 1.3.0

- Se corrigieron falsos positivos de Angle-Cheat en Left4Dead2.
- Se actualizó la ConVar `lilac_max_lerp` para deshabilitarse si es menor a 105.
- Se actualizó la ubicación de los logs de detección, de `{gamefolder}/lilac.log` a `{gamefolder}/addons/sourcemod/logs/lilac.log`.

## 1.2.0 (Nunca fue lanzada oficialmente en AM)

- Se agregó la ConVar `lilac_ban` (por defecto 1), ponerla en 0 deshabilita todos los bans.
- Se actualizó la sintaxis del código para que versiones antiguas de SourceMod puedan compilar y ejecutar Lilac.
- Se actualizó la gestión de ConVars para que fuera más limpia.
- Se actualizó el verificador de ConVars para no expulsar tan rápido a clientes que no responden.
- Se actualizó la ubicación por defecto de la configuración a `cfg/sourcemod`.

## 1.1.0 (Nunca fue lanzada oficialmente en AM)

- Se agregó un nuevo forward para bloquear detecciones de cheat.
- Se corrigieron algunos falsos positivos de Aimlock.
- Se corrigió que el modo lightweight de aimlock probara 6 jugadores y no 5.
- Se actualizó el parche de backtrack para durar 1 segundo en vez de 5.

## 1.0.0

- Se reescribieron grandes partes del anti-cheat.
- Se eliminó la comprobación `OnGameFrame` en TF2 para jugadores en taunt.
- Se agregó soporte de traducciones.
- Se agregó un mensaje de inicio al cargar Little Anti-Cheat.
- Se agregó un forward de TF2 para comprobar cuando los jugadores están haciendo taunt.
- Se agregó la ConVar `lilac_aimlock_light` (por defecto 1).
- Se agregó la ConVar `lilac_welcome` (por defecto 0).
- Se agregó la ConVar `lilac_loss_fix` (por defecto 1).
- Se agregó la ConVar `lilac_log_misc` (por defecto 0).
- Se agregó un nuevo forward cuando los jugadores son baneados (`lilac_cheater_banned(int client, int cheat)`).
- Se corrigió que el plugin no cargara en CS:GO.
- Se corrigió un caso extremadamente raro donde el detector de aimbot miraba a la víctima equivocada.
- Se corrigieron casos donde Lilac miraba demasiado atrás en el historial de ticks.
- Se corrigió que jugadores conectándose heredaran historial de ángulos de jugadores previos.
- Se corrigió puntuación faltante en el mensaje de log de NoLerp.
- Se corrigió un bug donde las detecciones de aimlock no expiraban después de 10 minutos, mientras que las de aimbot sí.
- Se corrigió la compatibilidad con SourceBans++.
- Se corrigió que las pruebas repetidas de aimbot no se hicieran entre jugadores muy cercanos.
- Se actualizó el kicker por exploit de interp para mostrar el valor correcto de la convar.
- Se actualizaron varios comentarios y descripciones de ConVars para que sean más claros.
- Se actualizó el detector de Aimlock para ignorar jugadores demasiado cerca entre sí.
- Se actualizó el detector de Aimlock para considerar pérdida de paquetes.
- Se actualizó el detector de Aimbot para considerar pérdida de paquetes.
- Se actualizó el detector de Aimbot para comprobar casos que antes no cubría bajo ciertas circunstancias.
- Se actualizó el detector de ConVars para consultar cada 5 segundos en vez de cada 2.
- Se actualizó el parche de Backtrack para durar 5 segundos en vez de 10.
- Se actualizó el parche de Backtrack para usar un rango correcto de ticks aleatorios entre -200 ms y +200 ms según el ping.
- Se actualizó `lilac_log_extra` para permitir registrar información extra en cada detección, sospecha y kick.
- Se actualizó parcialmente el estilo del código para hacerlo más fácil de seguir y entender.

## 0.7.1

- Se corrigió un posible falso ban por NoLerp si `sv_maxupdaterate` se actualizaba a mitad de partida y luego se cargaba el plugin.
- Se cambió el tiempo antes de kickear a jugadores con ping alto de 100 segundos a 45 segundos.
- Se cambió la detección de Aimlock para incrementar tras dos snaps en vez de tres.
- Se cambió el comportamiento para que cheaters baneados por Chat-Clear no puedan seguir spameando chat.
- Se eliminó el método "Full" del parche de backtrack, ya que nunca se usó realmente.
- Se cambió el parche de backtrack para modificar `tickcount` a un valor aleatorio en un rango de 400 ms en vez de 200 ms.
