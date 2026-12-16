# Factorio de pruebas

Un Factorio sin ventana para probar el mod: arranca en su propia carpeta (`.factorio-test/`, o `$TOC_FACTORIO_DATA`), así que **nunca toca tus partidas, ajustes ni mods** y puede correr mientras juegas. El mod se carga del repo con un enlace. Solo usa la biblioteca estándar de Python (3.9+).

## Línea de órdenes

```sh
python3 -m tools.factorio start            # escenario act-1-debug (o: act1, mod/escenario, --save x.zip)
python3 -m tools.factorio status           # tick, estado de las ruinas, radio
python3 -m tools.factorio mod-lua "=storage.ruins.washery.state"
python3 -m tools.factorio lua "rcon.print(game.tick)"
python3 -m tools.factorio tick 3600        # avanza un minuto de juego lo más rápido posible y pausa
python3 -m tools.factorio save prueba      # a .factorio-test/data/saves/
python3 -m tools.factorio log 50 error
python3 -m tools.factorio stop
```

`mod-lua` corre dentro del mod (con su `storage`); `lua`, en el escenario. Un código que empieza por `=` imprime el valor.

## Prueba del acto I

```sh
python3 -m tools.factorio.e2e_act1        # --keep deja el servidor abierto al acabar
```

Despierta cada ruina como lo haría un jugador (lavadero puesto y con carbón, bomba en el hueco y carbón lavado en la tolva, caleras con taladros en la cantera junto a la cinta, plano inclinado cargado tres veces) y comprueba que pasa de dormida a despierta. También comprueba las dos ruinas pequeñas, la radio, las tecnologías y que no hay errores de Lua.

## Prueba del acto II (Cwm Doran)

```sh
python3 -m tools.factorio.e2e_act2        # --keep deja el servidor abierto al acabar
```

Comprueba el terreno al este del estrecho (el bajío de la vía vieja, el mar, las menas de Doran), que Grindle Row está construido (casas, almacén y tablón de pedidos), que el tablón marca lo que falta, que el pueblo gasta carbón y da Confianza, y que pasa a la etapa 2 con ladrillos tras usar 600 de carbón.

## Prueba de las ruinas de señales

```sh
python3 -m tools.factorio.e2e_signals     # --keep deja el servidor abierto; o solo unas: hollow-cross halfway-loop
```

Arranca el escenario `signal-ruins` y, en cada ruina, comprueba que se construye sin errores, que con las señales de la Compañía la prueba falla (choque, espera larga o atasco, y dónde), que la solución cabe en las palancas y que con ella la ruina despierta en menos de cinco minutos de juego. Como sin ventana no hay jugador cerca, activa `remote.call("toc_signals", "always_run", true)`, que solo existe para las pruebas.

## MCP

`.mcp.json` en la raíz registra el servidor `factorio` para Claude Code en este repo, con las herramientas `factorio_start`, `factorio_stop`, `factorio_lua`, `factorio_run_ticks`, `factorio_status`, `factorio_save`, `factorio_log`, `factorio_e2e_act1` y `factorio_screenshots`.

Sin ventana no hay jugador conectado: lo que depende de `on_player_created` (kit de pruebas, botón de la radio, teletransporte) no se prueba aquí. Para eso, y para ver el juego, están las capturas.

`FACTORIO_BIN` cambia el ejecutable (por defecto, el de Steam en el Mac).

## Capturas

```sh
python3 -m tools.factorio screens                          # la tanda del acto I y su hoja de contactos
python3 -m tools.factorio screens washery-after radio      # solo esas
python3 -m tools.factorio screens --at caleras=-910,-850@1.5 --setup "game.players[1].teleport({-910,-840})" --gui
```

El servidor sin ventana no pinta, así que un Factorio con ventana entra en él como jugador (multijugador en 127.0.0.1) y el servidor le pide cada foto por RCON con `game.take_screenshot`. Si no hay servidor de pruebas abierto, arranca uno con `act-1-debug` (o `--save x.zip`) y lo cierra al acabar.

- **La tanda del acto I** (sin argumentos): la cápsula y cada ruina antes de despertar, `/toc-wake all` y un minuto de juego, cada ruina después, y la radio con el historial abierto (`radio`, la pantalla entera, y `radio-panel`, el panel a tamaño real). Deja además una hoja de contactos en `art/screens/act1-<fecha>.png`.
- **Fotos sueltas**: `capsule-before`, `<ruina>-before`, `<ruina>-after` (lavadero `washery`, `pumphouse`, `limekilns`, `incline`, `minor1`, `minor2`) y `radio`. Una `-after` despierta las ruinas antes.
- **Un sitio cualquiera**: `--at NOMBRE=X,Y[@ZOOM]` (zoom 1 por defecto; 0,5 ve el doble). `--setup "<lua>"` corre en el mod antes de las fotos (poner algo, abrir una ventana, avanzar), y `--gui` saca la interfaz del jugador, centrada en él.
- El cliente abre siempre **sin sonido** (todos los volúmenes a 0 en su `config.ini`); lo pidió Jorge.
- `--branch B` cambia la carpeta de salida; `--keep` deja abiertos el servidor y el cliente.

Cada foto se saca a 1920 × 1200 y se guarda entera en `.factorio-test/screens/` (no se sube) y a 960 px de ancho, en 256 colores (unos 300 kB), en `art/screens/<rama>/`, para subirla con el PR que enseña.

**En la descripción de un PR** (el repo es privado), la imagen se enlaza con la ruta del archivo en el commit y `?raw=true`:

```md
![lavadero despierto](https://github.com/jorgeorejas/herencia-arte/blob/<sha>/art/screens/<rama>/washery-after.png?raw=true)
```

Con `<sha>` el commit que sube la captura (o el nombre de la rama, mientras no se borre). Ni rutas relativas ni `raw.githubusercontent.com`: en un repo privado salen rotas en la descripción del PR. Es la forma que ya usa el otro repo privado de Jorge.

Cosas del Factorio de Steam en el Mac:

- Abierto desde la terminal, pide a Steam que lo relance, y Steam enseña el aviso de «argumentos personalizados». Con `SteamAppId=427520` en el entorno no lo hace: el cliente se abre directamente, sin aviso.
- El cliente tiene su propia configuración y carpeta de datos (`.factorio-test/client/`) y usa los mods de `.factorio-test/mods`: no toca las partidas, los ajustes ni los mods de Jorge. Steam Cloud le baja el `player-data` y la biblioteca de planos de la cuenta; para que nunca suba nada, el cliente se cierra matándolo (SIGKILL), no saliendo.
- Steam deja abrir un solo Factorio: si Jorge está jugando, `screens` no arranca y lo dice.
- El cliente abre una ventana (sin pantalla completa) mientras dura la tanda, alrededor de un minuto.

## Semillas del mapa

```sh
python3 -m tools.factorio.seeds                 # semillas 1..30
python3 -m tools.factorio.seeds 1897 42 7       # solo estas
python3 -m tools.factorio.seeds --range 100 160
```

No genera ni un chunk: pide al juego la elevación y los acantilados que usaría el generador (`calculate_tile_properties`) cada 8 casillas, con la semilla de prueba. Comprueba que las ruinas, la cápsula, el pueblo y las menas quedan en tierra, que la vía vieja no pisa agua fuera del estrecho, que Ermita Head y Cwm Doran son islas distintas y el ancho mínimo del estrecho (48 o más). Deja una vista previa por semilla y `seeds.json` en `.factorio-test/seeds/`, y lista las mejores al final. La semilla elegida se fija en `mod/the-old-company/terrain.lua` (`T.SEED`).
