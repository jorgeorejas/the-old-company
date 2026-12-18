# Factorio de pruebas

Un Factorio sin ventana para probar el mod: arranca en su propia carpeta (`.factorio-test/`, o `$TOC_FACTORIO_DATA`), así que **nunca toca tus partidas, ajustes ni mods** y puede correr mientras juegas. El mod se carga del repo con un enlace. Solo usa la biblioteca estándar de Python (3.9+).

## Línea de órdenes

```sh
python3 -m tools.factorio start            # escenario act-1-debug (o: act1, signals, mod/escenario, --save x.zip)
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

Arranca el escenario `signal-ruins` (del mod de pruebas, ver abajo) y, en cada ruina, comprueba que se construye sin errores, que con las señales de la Compañía la prueba falla (choque, espera larga o atasco, y dónde), que la solución cabe en las palancas y que con ella la ruina despierta en menos de cinco minutos de juego. Como sin ventana no hay jugador cerca, activa `remote.call("toc_signals", "always_run", true)`, que solo existe para las pruebas.

## Prueba del personaje

```sh
python3 -m tools.factorio.e2e_player      # --keep deja el servidor abierto al acabar
```

Sin ventana no hay jugador, pero sí puede haber un personaje suelto (`create_entity{name = "character"}`) al que se hace andar con su `walking_state`, la misma orden que dan las teclas. Comprueba que en un segundo sobre hierba recorre lo que dice su velocidad, que el camino de piedra de las ruinas es más rápido, que un muro de la herrería (minor1) lo para y que el mar también.

## Prueba con jugador (`--test-scenario`)

```sh
python3 -m tools.factorio.e2e_gui
```

Factorio puede cargar un escenario sin ventana **con un jugador** y correrlo hasta que un script llame a `script.finish_test(passed)` (`--test-scenario`). El escenario `player-test` (del mod de pruebas) es `act-1-debug` guiado por `scripts/player_test.lua`: comprueba que el jugador aparece en el Valle junto a la cápsula, el kit de pruebas, el botón de la radio (clic abre y cierra, clic derecho abre el historial, el botón de cerrar), `/toc-goto`, que el jugador anda y que llega el primer mensaje de radio. No necesita servidor ni RCON y usa su propia carpeta (`.factorio-test/gui-test`), así que puede correr junto a un servidor de pruebas.

## Escenarios que solo usan las pruebas

En Jugar > Escenarios solo aparecen la partida (`the-old-company`) y el escenario de pruebas con órdenes (`act-1-debug`, que también tiene el patio de señales: `/toc-goto tallymans`, `longwall` o `halfway`). Los escenarios que solo usan las pruebas automáticas (`player-test`, `signal-ruins` y `valley-bake`, el de la herramienta del mapa) viven en un mod aparte, `test-mod/the-old-company-tests/`, que estas herramientas enlazan y activan solo en su carpeta privada (`.factorio-test/mods`). Nunca va a la carpeta de mods del jugador. El `control.lua` del mod funciona en los escenarios de los dos mods y en ningún otro sitio.

El escenario `epilogue-spike` necesita además prototipos de prueba (el planeta del Valle sin ocultar, la ruta a Nauvis, una copia del silo, recetas de calidad fija): están en un tercer mod, `test-mod/the-old-company-spike/`, que solo carga `e2e_epilogue_spike` en su propia carpeta (`.factorio-test/epilogue-spike/mods`), para que las demás pruebas no lo vean.

## Prueba de riesgos del epílogo

```sh
python3 -m tools.factorio.e2e_epilogue_spike
```

`--test-scenario the-old-company-tests/epilogue-spike` con Space Age, un jugador, sin ventana y sin sonido; unos 22 s. Comprueba una a una las API de las que depende el diseño del epílogo (letras A–H) y escribe PASS/FAIL con la prueba de cada una en `.factorio-test/epilogue-spike/data/script-output/toc-test/epilogue-spike.json`. Resultados y cambios de diseño: [docs/epilogo-spike.md](../../docs/epilogo-spike.md).

## MCP

`.mcp.json` en la raíz registra el servidor `factorio` para Claude Code en este repo, con las herramientas `factorio_start`, `factorio_stop`, `factorio_lua`, `factorio_run_ticks`, `factorio_status`, `factorio_save`, `factorio_log`, `factorio_e2e_act1` y `factorio_screenshots`.

En el servidor sin ventana no hay jugador conectado: lo que depende de `on_player_created` (kit de pruebas, botón de la radio, teletransporte) se prueba con `e2e_gui` (abajo). Para ver el juego están las capturas (sin ventana por defecto).

`FACTORIO_BIN` cambia el ejecutable (por defecto, el de Steam en el Mac).

## Capturas

```sh
python3 -m tools.factorio screens                          # la tanda del acto I y su hoja de contactos
python3 -m tools.factorio screens washery-after            # solo esas
python3 -m tools.factorio screens --at caleras=-910,-850@1.5 --setup "<lua>"
python3 -m tools.factorio screens --map --at valle=0,-600@0.05   # vista de mapa, para zonas grandes
python3 -m tools.factorio screens --client radio           # con un cliente de verdad (interfaz)
```

**Sin ventana** (por defecto, `tools/factorio/render.py`): el servidor sin ventana dice por RCON qué hay en cada vista (casillas, entidades, dirección, variante, si trabajan) y la foto se dibuja aquí con Pillow a partir de los sprites del propio juego. No se abre nada, no suena nada y funciona aunque Jorge esté jugando. La tanda del acto I tarda unos 26 s.

- Las definiciones de los sprites salen de `data.raw`, que el mismo ejecutable vuelca con `--dump-data` (sin ventana, unos 2 s) a `.factorio-test/dump/`; se rehace sola cuando cambia el mod (`python3 -m tools.factorio dump-data` la fuerza). Los PNG se leen de la carpeta `data/` del juego y del mod del repo.
- Se dibujan: casillas, menas, árboles, rocas, acantilados, máquinas, cofres, tuberías, cintas, muros, lámparas (encendidas si tienen energía), el fuego de lo que trabaja y las sombras. No se dibujan: transiciones entre casillas (bordes en escalera), decorativos, humo, luces, el agua animada (va en su color de mapa) ni la interfaz. Lo que no sabe dibujar sale como caja de su color de mapa y aparece en `drawn_as_boxes`; `python3 -m tools.factorio render-why NOMBRE` dice por qué.
- `--map`: un color por casilla y cajas para las entidades, como el mapa del juego. Sirve para ver una isla entera (zoom 0,05 ≈ 1200 × 750 casillas, unos 20 s).
- Es una aproximación fiel para ver la composición y comprobar que las cosas están donde deben; para la imagen exacta del juego, `--client`.

**Con cliente** (`--client`, y siempre para `--gui` y `radio`): un Factorio con ventana entra en el servidor como jugador (multijugador en 127.0.0.1) y el servidor le pide cada foto por RCON con `game.take_screenshot`.

- **La tanda del acto I** (sin argumentos): la cápsula y cada ruina antes de despertar, `/toc-wake all` y un minuto de juego, cada ruina después; con `--client`, también la radio con el historial abierto (`radio` y `radio-panel`). Deja además una hoja de contactos en `art/screens/act1-<fecha>.png`.
- **Fotos sueltas**: `capsule-before`, `<ruina>-before`, `<ruina>-after` (lavadero `washery`, `pumphouse`, `limekilns`, `incline`, `minor1`, `minor2`) y `radio`. Una `-after` despierta las ruinas antes.
- **Un sitio cualquiera**: `--at NOMBRE=X,Y[@ZOOM]` (zoom 1 por defecto; 0,5 ve el doble). `--setup "<lua>"` corre en el mod antes de las fotos, y `--gui` (con cliente) saca la interfaz del jugador, centrada en él.
- El cliente abre siempre **sin sonido** (todos los volúmenes a 0 en su `config.ini`); lo pidió Jorge.
- `--branch B` cambia la carpeta de salida; `--keep` deja abiertos el servidor y el cliente.

Cada foto se saca a 1920 × 1200 y se guarda entera en `.factorio-test/screens/` (no se sube) y a 960 px de ancho, en 256 colores (unos 300 kB), en `art/screens/<rama>/`, para subirla con el PR que enseña.

**En la descripción de un PR** (el repo es privado), la imagen se enlaza con la ruta del archivo en el commit y `?raw=true`:

```md
![lavadero despierto](https://github.com/jorgeorejas/herencia-arte/blob/<sha>/art/screens/<rama>/washery-after.png?raw=true)
```

Con `<sha>` el commit que sube la captura (o el nombre de la rama, mientras no se borre). Ni rutas relativas ni `raw.githubusercontent.com`: en un repo privado salen rotas en la descripción del PR. Es la forma que ya usa el otro repo privado de Jorge.

Cosas del Factorio de Steam en el Mac (para `--client`):

- Abierto desde la terminal, pide a Steam que lo relance, y Steam enseña el aviso de «argumentos personalizados». Con `SteamAppId=427520` en el entorno no lo hace: el cliente se abre directamente, sin aviso.
- El cliente tiene su propia configuración y carpeta de datos (`.factorio-test/client/`) y usa los mods de `.factorio-test/mods`: no toca las partidas, los ajustes ni los mods de Jorge. Steam Cloud le baja el `player-data` y la biblioteca de planos de la cuenta; para que nunca suba nada, el cliente se cierra matándolo (SIGKILL), no saliendo.
- Steam deja abrir un solo Factorio: si Jorge está jugando, `screens --client` no arranca y lo dice (sin ventana sí funciona).
- El cliente abre una ventana (sin pantalla completa) mientras dura la tanda, alrededor de un minuto.

## Mapa guardado en los escenarios

`python3 -m tools.factorio.bake` genera el terreno del Valle sin ruinas (escenario `valley-bake` del mod de pruebas), lo guarda y lo convierte con `--map2scenario`. Después copia el `blueprint.zip` a `the-old-company`, `act-1-debug` y `player-test`. Con `--dry-run` lo deja solo en `.factorio-test`. Hay que rehacerlo tras cambiar el terreno o la colocación, y pasar después los e2e. Detalles en [docs/herramientas.md](../../docs/herramientas.md).

## Semillas del mapa

```sh
python3 -m tools.factorio.seeds                 # semillas 1..30
python3 -m tools.factorio.seeds 1897 42 7       # solo estas
python3 -m tools.factorio.seeds --range 100 160
```

No genera ni un chunk: pide al juego la elevación y los acantilados que usaría el generador (`calculate_tile_properties`) cada 8 casillas, con la semilla de prueba. Comprueba que las ruinas, la cápsula, el pueblo y las menas quedan en tierra, que la vía vieja no pisa agua fuera del estrecho, que Ermita Head y Cwm Doran son islas distintas y el ancho mínimo del estrecho (48 o más). Deja una vista previa por semilla y `seeds.json` en `.factorio-test/seeds/`, y lista las mejores al final. La semilla elegida se fija en `mod/the-old-company/terrain.lua` (`T.SEED`).

## Auditoría de jugabilidad y prueba larga

```sh
python3 -m tools.factorio.e2e_progress    # escenario real: fabricar, llegar andando, pistas de atasco
python3 -m tools.factorio.e2e_soak        # 1 h de juego, todo despierto, guardar y cargar, UPS
```

`e2e_progress` no mete nada en las ruinas: calcula, con las recetas y tecnologías que el jugador puede desbloquear en cada momento (llaves incluidas), si cada meta se puede fabricar a partir de las menas y el agua, y pide al pathfinder del juego un camino a pie (caja de colisión del personaje) desde la cápsula a cada mena, ruina y pueblo, cruzando el bajío antes del plano inclinado. `e2e_soak` corre el escenario real una hora, luego `act-1-debug` con todo despierto, guarda, carga y sigue.

## Partida completa con jugador

```sh
python3 -m tools.factorio.e2e_playthrough
```

Corre el escenario `playthrough` del mod de pruebas con `--test-scenario`: la partida real (sin kit, huecos de radio de 10 min) con un jugador sin ventana al que lleva `mod/the-old-company/scripts/playthrough_test.lua`. Hace solo lo que puede hacer un jugador (fundir, fabricar a mano, montar la electricidad, investigar, construir, meter cosas a mano) y espera a que la radio le señale cada ruina; lo único que se le da es la mena picada a mano; resultados en `<data>/playthrough-test/data/script-output/toc-test/playthrough.json`. Unos 80 s para unas 3 h de juego.
