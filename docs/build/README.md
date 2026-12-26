# Compilación y distribución

GNU Make y Python 3.10 o posterior ejecutan las mismas fases en local y en
[GitHub Actions](../../.github/workflows/sourcemod-build.yml).

```sh
make deps-smx
make build-smx
make package-smx
make release
make validate-artifact
```

- `deps-smx` descarga `spcomp` y sus includes en `.deps/smx/`. `SOURCEMOD_VERSION` selecciona la rama publicada de SourceMod. El valor predeterminado es `1.12` y el build concreto depende del SDK descargado.
  `SPCOMP` permite seleccionar un compilador ya instalado.
- `build-smx` deja los binarios y recursos en `.build/smx/` y el diagnóstico en
  `.build/build-smx-compile.log`.
- `package-smx` prepara y valida el árbol en `.build/package-smx/`.
- `release` prepara `dist/sourcemod/artifact/`, lo valida y genera el ZIP local
  en `dist/release/`. `RELEASE_BASENAME` permite cambiar el nombre.
- `validate-artifact` compara el árbol final con el mapa y las fuentes actuales.
  `SOURCEMOD_ARTIFACT_DIR` permite seleccionar otro árbol.
- `clean` limpia `.build/` y `dist/`. `clean-all` también limpia `.deps/`.

Desde otro directorio se puede usar `make -f "/ruta/al repositorio/Makefile" <target>`.
Las rutas relativas de las opciones de build y paquete se resuelven desde el
repositorio. Las variables se pueden pasar a Make o heredar del entorno.

## Contenido

El [mapa de paquete](../../scripts/package/package-map.json) declara los
entrypoints, sus destinos y los archivos que acompañan a cada plugin.

- `l4d2_guard.sp` → `addons/sourcemod/plugins/l4d2_guard.smx`
- `l4d2_guard_sql.sp` → `addons/sourcemod/plugins/l4d2_guard_sql.smx` (registro SQL opcional)

Consulta la atribución a Little Anti-Cheat y los términos de licencia en el encabezado de `l4d2_guard.sp` y en `LICENSE`. La revisión asociada al artefacto contiene el árbol de fuentes completo para compilarlo.
El ZIP incluye las fuentes SourcePawn de producto, los recursos seleccionados, el
README y los textos legales disponibles. El mapa, las guías técnicas y el log de
compilación se consultan por separado.

## Dependencias

El build utiliza los includes de SourceMod y los que están versionados en
`addons/sourcemod/scripting/include/`. Consulta [Integraciones de L4D2 Guard](../detections/README.md)
para los proveedores del juego y los requisitos de ejecución.

Los mensajes de chat usan `colors.inc` 1.3.2, de exvel con ediciones de
Popoklopsi, Powerlord y Bara. El include está disponible en el árbol de
fuentes para compilar el plugin.

L4D2 Guard usa los stocks de Left4DHooks para consultar equipos y obtener el arma activa. Los includes de Left4DHooks y sus
avisos están en el árbol de fuentes. En ejecución bastan las APIs de
SourceMod y SDKTools que llaman esos stocks.

### Proveedores opcionales

Los includes se guardan en `addons/sourcemod/scripting/include/` para
compilar L4D2 Guard. En ejecución cada proveedor sigue siendo opcional.

| Include | Fuente |
| --- | --- |
| `sourcebans.inc` | [SourceBans clásico](https://github.com/GameConnect/sourcebansv1/blob/7985b5c80a3860d698cfb69797a02f98aa7cb60a/game_upload/addons/sourcemod/scripting/include/sourcebans.inc) |
| `sourcebanspp.inc` | [SourceBans++ 1.8.4](https://github.com/sbpp/sourcebans-pp/blob/e2a5818528204226f2d9dfd9a1d99badcf62cda5/game/addons/sourcemod/scripting/include/sourcebanspp.inc) |
| `materialadmin.inc` | [SourceBans Material Admin](https://github.com/SB-MaterialAdmin/NewServer/blob/b8312f6819927d477461ded65b96ce404a3262ab/addons/sourcemod/scripting/include/materialadmin.inc) |
| `sourceirc.inc` | [SourceIRC](https://github.com/Azelphur/SourceIRC/blob/f98ed0cb77eb5ca08278d8063651962adf2bb1b7/scripting/include/sourceirc.inc) |
| `sourcetvmanager.inc` | [SourceTV Manager de AoC](https://github.com/AoC-Gamers/SourceTV-Manager/blob/f5a6698744c1521c749dbfdf3e80c90948ff0e9c/addons/sourcemod/scripting/include/sourcetvmanager.inc), lectura opcional del tick de grabación |
| `bansystem_access.inc` | API de Access del checkout de BanSystem SourcePawn |

El include de SourceBans++ omite su declaración duplicada de `SBBanPlayer`
si ya se incluyó SourceBans clásico. La copia de `sourceirc.inc` añade
`IRC_MsgFlaggedChannels` a su registro de natives opcionales.

Las revisiones indicadas de SourceBans, SourceBans++, Material Admin y SourceIRC
publican sus natives junto con la biblioteca que detecta Guard. Para los bans
por BanSystem, Access debe exponer `BSAccess_RequestL4D2GuardBan`. Las versiones
anteriores de Access ya registraban la biblioteca `bansystem_access`.

## Pruebas

Usa `make test-ci` para probar el banner de inicio, la restricción de carga a Left 4 Dead 2, el parche de ángulos y el contrato de eventos y snapshot de L4D2 Guard. `make build-smx` también ejecuta estas pruebas.

## CI

GitHub Actions usa la variable de organización `SOURCEMOD_VERSION` para
seleccionar la rama del SDK. La preparación falla si la variable falta o tiene
un formato distinto de `mayor.menor`.

GitHub Actions ejecuta las fases de Make y conserva un ZIP por SHA. En eventos `push`, `publish-channel` publica el ZIP con el nombre del canal y después avanza su etiqueta. Las pull requests generan artefactos temporales.

El [workflow de releases versionadas](../../.github/workflows/release.yml) conserva el prefijo de tags y los nombres de ZIP del proyecto.

## Caché local de SourceMod en Linux

`make deps-smx` guarda los paquetes por SHA-256 en
`${XDG_CACHE_HOME:-$HOME/.cache}/sourcemod`. Usa `SMX_CACHE_DIR` con una ruta
absoluta externa a los proyectos para cambiar la ubicación. Las preparaciones
que usan la misma caché se serializan. El SDK se prepara en un directorio
temporal antes de reemplazar `.deps/smx/sourcemod-linux`. Esta ruta se reserva para
dependencias generadas. Solo se instalan `spcomp`, `spcomp64` e `include/`
en el subdirectorio habitual `addons/sourcemod/scripting/`.

Guard consulta la URL de la serie solicitada en cada `make deps-smx`. Con un ETag fuerte y el archivo íntegro puede reutilizar los bytes si el servidor responde 304. Sin ese validador vuelve a obtener el paquete. El SHA-256 identifica el contenido local, pero no fija la versión de la rama móvil. `SOURCEMOD_ARCHIVE_URL` permite indicar otro origen, incluido un archivo local mediante `file://`.

`make build-smx` usa la copia privada y puede ejecutarse sin la caché una vez
preparadas las dependencias. No limpies ni reconstruyas el SDK durante el build.
Para volver al SDK completo, ejecuta `make deps-smx SMX_CACHE_DIR=off`.
CI y Windows mantienen la extracción completa. La caché externa persiste hasta
que el usuario la retire. Para probar el adaptador sin red, ejecuta
`python3 tests/local/test_smx_cache.py`.
