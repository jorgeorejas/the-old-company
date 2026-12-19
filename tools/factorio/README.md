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

Comprueba el terreno al este del estrecho (el bajío de la vía vieja, el mar, las menas de Doran), que Grindle Row está construido (casas, almacén y tablón de pedidos), que el tablón marca lo que falta, que el pueblo gasta carbón y da Confianza, y que pasa a la etapa 2 con ladrillos tras usar 600 de carbón. Desde v0.9.10, también Tallyman's Crossing en Emsbach: sus 207 raíles en seco, nada suyo sobre el puente, los apeaderos ni las menas de Emsbach, que una señal fuera de sus pasillos `dry` no gasta palanca, las pistas xT1 y xT2, que falla como la dejó la Compañía (y la caseta dice qué admite), que la solución la despierta y la recompensa (tramo al sur, líneas para el jugador).

## Prueba de los récords

```sh
python3 -m tools.factorio.e2e_records     # --keep deja el servidor abierto al acabar
```

Comprueba el muro de placas de Ermita Halt con sus dos placas tapadas, que al despertar el lavadero cuentan `coal-1`, `iron-1` y `copper-1` cerca de su sitio y en tierra, la calibración (4 hornos de piedra = 75/min ± 5 % en `records.rate`), que `iron-1` se bate con su tecnología (+10 % de productividad) y m12, que `copper-1` se bate con producción inyectada sin repetir m12, y que la placa de Emsbach (`coal-2`) aparece al llegar a Emsbach y se bate con m23 y la receta del lavadero poco común.

## Prueba de las ruinas de señales

```sh
python3 -m tools.factorio.e2e_signals     # --keep deja el servidor abierto; o solo unas: hollow-cross halfway-loop
```

Arranca el escenario `signal-ruins` (del mod de pruebas, ver abajo) y, en cada ruina, comprueba que se construye sin errores, que con las señales de la Compañía la prueba falla (choque, espera larga o atasco, y dónde), que la solución cabe en las palancas y que con ella la ruina despierta en menos de cinco minutos de juego. En Tallyman's (la especificación del Valle, con pasillos `dry`), además, que una señal fuera de los pasillos no gasta palanca y que la caseta dice qué señales admite. Como sin ventana no hay jugador cerca, activa `remote.call("toc_signals", "always_run", true)`, que solo existe para las pruebas.

## Prueba del arnés de la partida a ciegas

```sh
python3 -m tools.factorio.e2e_harness
```

Una partida nueva con el kit `rail-geometry` y un turno: paradas y señales en cada lado de una vía E–O y una N–S (también el lado equivocado y sobre la vía), una parada sin `dir`, el planificador desde el medio de una vía y hasta el medio de otra (los dos con desvío), y la ventana de la radio plegada a lo nuevo. Desde v0.11.3 (novena ronda); detalle en [docs/herramientas.md](../../docs/herramientas.md).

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

En Jugar > Escenarios solo aparecen la partida (`the-old-company`) y el escenario de pruebas con órdenes (`act-1-debug`, que también tiene el patio de señales: `/toc-goto tallymans`, `longwall` o `halfway`). Los escenarios que solo usan las pruebas automáticas (`player-test`, `playthrough`, `blind-play`, `signal-ruins` y `valley-bake`, el de la herramienta del mapa) viven en un mod aparte, `test-mod/the-old-company-tests/`, que estas herramientas enlazan y activan solo en su carpeta privada (`.factorio-test/mods`). Nunca va a la carpeta de mods del jugador. El `control.lua` del mod funciona en los escenarios de los dos mods y en ningún otro sitio. El mod de pruebas tiene además su propio `control.lua`, que solo hace algo en `blind-play` (el conductor de la partida a ciegas).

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

`python3 -m tools.factorio.bake` genera el terreno del Valle sin ruinas (escenario `valley-bake` del mod de pruebas), lo guarda y lo convierte con `--map2scenario`. Después copia el `blueprint.zip` a `the-old-company`, `act-1-debug`, `player-test`, `playthrough` y `blind-play`. Con `--dry-run` lo deja solo en `.factorio-test`. Hay que rehacerlo tras cambiar el terreno o la colocación, y pasar después los e2e. Detalles en [docs/herramientas.md](../../docs/herramientas.md).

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
python3 -m tools.factorio.e2e_soak        # 1 h de juego, todo despierto, guardar y cargar, 2.000 UPS o más
python3 -m tools.factorio.e2e_migrate     # partidas de 0.10.0, 0.11.2 y 0.12.1 cargadas con esta versión
```

`e2e_migrate` (v0.14.0) saca de git el mod y el mod de pruebas de cada versión vieja (`git archive`), juega y guarda dos partidas con ellos y las carga en copia con el mod de ahora; corre en su propia carpeta, `<datos>/migrate`, con los mods viejos en `<datos>/migrate-src`.

`e2e_progress` no mete nada en las ruinas: calcula, con las recetas y tecnologías que el jugador puede desbloquear en cada momento (llaves incluidas), si cada meta se puede fabricar a partir de las menas y el agua, y pide al pathfinder del juego un camino a pie (caja de colisión del personaje) desde la cápsula a cada mena, ruina y pueblo, cruzando el bajío antes del plano inclinado. `e2e_soak` corre el escenario real una hora, luego `act-1-debug` con todo despierto, guarda, carga y sigue.

## Partida completa con jugador

```sh
python3 -m tools.factorio.e2e_playthrough                    # los dos finales, a la vez
python3 -m tools.factorio.e2e_playthrough --ending villages  # uno
```

Desde v0.14.0 son dos partidas, cada una con su carpeta y su carpeta de mods: `playthrough` acaba con «Finish the work» y `playthrough-villages` (el mismo mapa) con «Give it to the villages».

Corre el escenario `playthrough` del mod de pruebas con `--test-scenario`: la partida real (sin kit, huecos de radio de 10 min) con un jugador sin ventana al que lleva `mod/the-old-company/scripts/playthrough_test.lua`. Hace solo lo que puede hacer un jugador (fundir, fabricar a mano, montar la electricidad, investigar, construir, meter cosas a mano) y espera a que la radio le señale cada ruina; lo único que se le da es la mena picada a mano; resultados en `<data>/playthrough-test/data/script-output/toc-test/playthrough.json`. Unos 80 s para unas 3 h de juego.

## Partida a ciegas, por turnos (`play.py`)

```sh
python3 -m tools.factorio.play help                 # las acciones: lo que lee el jugador a ciegas
python3 -m tools.factorio.play new PARTIDA          # partida nueva; imprime lo que ve en pantalla
python3 -m tools.factorio.play act PARTIDA '[{"do":"walk","to":[-805,-140]},{"do":"mine","at":[-805.5,-140.5],"count":10}]'
python3 -m tools.factorio.play look PARTIDA         # la última observación otra vez
python3 -m tools.factorio.play undo PARTIDA         # deshace el último turno
```

Para que un agente (o cualquiera) juegue la partida real **viendo solo lo que vería un jugador**, un turno cada vez. Cada turno es un Factorio sin ventana y sin sonido con un jugador de verdad (`--test-scenario`, escenario `blind-play` del mod de pruebas: el juego tal cual se publica, sin kit ni órdenes de depuración, con la guía de inicio y los huecos reales de la radio).

- **Acciones** (`help` las explica con ejemplos): andar (el pathfinder del juego traza el camino y el personaje lo recorre con `walking_state`, a su velocidad; si se atasca entre árboles vuelve a trazarlo con una caja más ancha, si el destino está entre árboles se queda lo más cerca que puede y lo dice, y si es agua honda va a la tierra más cercana. Si el pathfinder no encuentra camino: primero se aparta andando, lejos del acantilado más cercano si lo hay (el pathfinder ve el acantilado como su caja entera y, pegado a él, no tiene casilla de salida: así se quedaba atascado y cada paseo decía «walked (0 s)»), luego ensancha el radio del destino y luego prueba puntos intermedios, a mitad o a un cuarto del camino, rectos o a 25, 50 y 90 casillas a cada lado, y sigue desde el primero al que llega (hasta 8 saltos). Las teclas solo andan en ocho direcciones: si un paso en diagonal se queda clavado en una esquina (un hueco de una casilla, el giro de un pasillo), anda recto por uno de sus dos ejes unos ticks, y si tampoco avanza, por el otro, como haría una persona. Si aun así se atasca en un bolsillo (la ruta del pathfinder se mete entre árboles o edificios por donde el personaje no cabe), vuelve por donde ha venido (el rastro de sus últimos pasos, que guarda entre paseos) hasta un sitio con sitio alrededor y traza otra vez desde allí con la caja ancha, hasta 4 veces; si se rinde, dice qué estorba («the tree-02 at … is in the way (mine it, or go round)») y antes sale del bolsillo, para que la acción siguiente no empiece encajada. Un paseo hasta donde ya está (a casilla y media o menos) es un éxito; uno que no mueve al personaje y no llega falla diciéndolo, y si falla a medias dice de dónde a dónde ha andado), picar a mano (`mining_state`, con su tiempo; se acerca hasta el alcance de verdad: para la mena, `resource_reach_distance` al centro de la casilla), fabricar a mano (`begin_crafting`; con `wait` espera, contando `on_player_crafted_item`, a que salgan las de esa receta encargadas antes y estas: la cola va en orden, así que lo encargado antes sale primero y lo dice), ver el menú de fabricación (`recipes`, la E: recetas conocidas que se hacen a mano, por grupo y subgrupo, con ingredientes, tiempo y cuántas se pueden hacer ya; `*` = faltan ingredientes; después, las que solo hace una máquina, con las máquinas que las hacen, como las enseña la Factoriopedia: «Bread … made in Stone furnace, Steel furnace»; llenar y vaciar barriles va en una línea), construir desde el cursor (`build_from_cursor`, así salta `on_built_entity`; si el personaje está encima, primero se aparta), girar, meter y sacar cosas a mano de lo que se abre y está al alcance (si el hueco está lleno mete lo que cabe y lo anota; si el inventario está lleno lo dice), elegir la receta de una ensambladora o planta química (`set-recipe`: solo recetas que el bando conoce y cuya categoría hace la máquina, si no falla diciendo por qué; los objetos que suelta `set_recipe` vuelven al inventario; un horno no tiene receta que elegir), investigar (va al final de la cola, con los requisitos que falten delante, o delante del todo con `front`; el arnés nunca añade nada a la cola por su cuenta y la observación la enseña entera), abrir y cerrar un edificio, pasar el ratón por encima (`hover`: dura un tick, para que el juego lo seleccione, y se ven todos los recuadros de información del turno, en orden), mirar el mapa, pulsar un botón del mod, cerrar (la ventana abierta y las ventanas del mod con botón `*_close`, pulsándolo por el mismo `click`) y esperar. Si una acción falla, se dice por qué como lo notaría un jugador («water is in the way», «not enough iron-plate», «doesn't open») y el resto del turno no se juega (lo que viene después suele depender de ella), y se dice qué acciones se quedaron sin jugar; con `"stop_on_fail": false` en la acción, su fallo se cuenta y el turno sigue (un `wait` tras un `build` que puede no caber, por ejemplo). Si `craft` o `set-recipe` piden una receta que no se hace a mano o en esa máquina, dicen en qué máquinas se hace. Lo que no para el turno sale como `note` (sacar de algo vacío, andar hasta la orilla en vez de al agua). Si una bomba de agua no cabe, dice el sitio más cercano donde cabe (donde el juego enseñaría su fantasma). Un turno dura como mucho 10 minutos de juego.
- **Observación** (texto en inglés): hora de juego, posición, inventario y mano, cola de fabricación, investigación (en curso y lo que se puede investigar, con su coste), cada ventana visible del jugador con sus textos y los nombres de los botones (guía de inicio, radio, historial, mapa del Valle: el jugador a ciegas no puede abrir ficheros de `mod/`, así que la imagen se cuenta con palabras desde `tools/factorio/valley-map-caption.txt`: una descripción escrita mirando el dibujo, los nombres que lleva con su sitio aproximado en casillas y un croquis de tierra y agua sacado de los píxeles del propio PNG. Lo genera `python3 -m tools.factorio.valley_map_caption` con la misma escala y los mismos sitios con que `art/map/valley_map.py` dibuja el mapa; hay que rehacerlo, y repasar la descripción, cuando se redibuja el mapa), lo nuevo en el chat (la radio y las notas del mod), la flecha de la guía (solo hacia dónde apunta), las chinchetas del mapa, las alertas, lo que hay en una pantalla de 60 × 34 casillas alrededor (menas, árboles, rocas, agua y su orilla en tramos rectos, con el lado del agua, que es la `dir` de la bomba, y dónde cabe una bomba de agua; edificios con su estado, marcas y letreros del suelo), la ventana abierta y las recetas nuevas desde el turno anterior. La ventana de una máquina enseña su receta (entra, sale, tiempo), cuánto lleva y sus huecos; si es una ensambladora sin receta, las recetas que puede hacer. Lo que lleva fluido (tuberías, calderas, motores, bombas de agua, bombas, también los edificios del mod) enseña, al abrirlo o pasar el ratón, cada depósito con su fluido, cantidad, capacidad y filtro, y cada punto de conexión con su sentido, la casilla con la que empalma y qué hay empalmado o «NOT CONNECTED» (API 2.1: `fluids_count`, `get_fluid`, `get_fluid_box_pipe_connections`; ya no hay `LuaEntity.fluidbox`). En la pantalla, un edificio con una conexión que puede ser un error lo dice con sus casillas: solo si ese depósito no tiene nada empalmado, o si es de una máquina cuya receta pide ese fluido y está vacío (una caldera, un motor o el lavadero empalmados por un lado están bien, y un depósito que la receta no usa no importa); antes salían todos los lados libres y el lavadero parecía mal puesto. Una tubería empalmada por un lado o ninguno es un cabo suelto. Los insertadores dicen de qué lado y de qué casilla cogen y en cuál dejan (`pickup_position`, `drop_position` y lo que hay allí: lo que cubre la casilla con su caja, no solo su centro) al construirlos, en pantalla y al pasar el ratón: su `dir` es el lado del que cogen; al construirlo, el arnés comprueba de qué lado coge de verdad y lo gira hasta que coincide, sea cual sea la idea que el juego tenga de la dirección de un insertador (ha cambiado entre versiones). En las partidas de prueba los insertadores siempre cogían del lado pedido; la confusión venía de leer la y al revés (norte es y − 1), por eso ahora se dice el lado con palabras y no «facing». Las perforadoras dicen al construirlas y al pasar el ratón en qué casilla sueltan lo que pican y qué hay allí (un horno, una cinta o el suelo). Los postes eléctricos dicen al construirlos con qué postes ha empalmado su cable (o, si con ninguno, el más cercano y a qué distancia, y hasta dónde llega el cable) y su red; al pasar el ratón, sus cables, el alcance del cable y del suministro, y todo lo eléctrico dice en qué red está (`electric_network_id`) o que en ninguna, y si corre corriente por ella (lo que da `electric_network_statistics` en los últimos 5 s). Las líneas de chat se cuentan, no se filtran por tick, así que una línea impresa en el tick en que acaba un turno no sale dos veces; una línea igual en el mismo tick sale una vez, y la ventana de la radio, que repite las palabras del último mensaje, lo dice en vez de copiarlas otra vez. Un recuadro de información igual al anterior (pasar dos veces el ratón por lo mismo, o por lo que está abierto) sale una vez. La respuesta del jugador a una pregunta de Morwen sale como «You to relay 7: …» (el jugador de una prueba no tiene nombre). Las investigaciones que terminan solas (las de disparador, como el hacha de acero: fabricar 50 placas de acero) lo dicen al terminar, para que no se confundan con la cola: en una partida de prueba el hacha de acero salió mientras los laboratorios hacían Motor, porque el jugador había fundido 50 placas de acero, no porque el arnés la eligiera. Los textos salen de los `.cfg` del juego y del mod.
- **Circuitos y trenes.** `wire` / `unwire` unen o cortan con cable rojo, verde o de cobre como un jugador con el cable en la mano: se acerca al alcance del primero y luego del segundo (`approach_then` dos veces), y une con `LuaWireConnector.connect_to(otro, true, defines.wire_origin.player)`, que respeta el alcance del cable de cada cosa; si no llega dice la distancia y el alcance. El rojo y el verde no gastan nada pero piden la investigación de la red de circuitos; el de cobre une postes (o interruptores) y gasta un cable de cobre del inventario (cortarlo lo devuelve). En los combinadores de decisión y aritméticos hay que decir el lado (`from_side` / `to_side`: `input` u `output`). `set-condition` pone la condición de circuito de lo que la tenga en su ventana (`get_or_create_control_behavior().circuit_condition`, con `circuit_enable_disable`), solo si ya tiene un cable rojo o verde, como en el juego; `set-signals`, las señales de un combinador constante (su primera sección); `set-combinator`, las condiciones y salidas de uno de decisión o la operación de uno aritmético. Al pasar el ratón: cada cable con lo que hay al otro lado, cada red con sus señales, la condición y si se cumple, lo que manda un combinador o lo que calcula, y en las cintas lo que lleva cada carril. Trenes: `build` con `rail` pone una vía recta (dirección de 8 rumbos) y con `piece` una curva (`curved-rail-a`, `curved-rail-b`, `half-diagonal-rail`, con `create_entity` y su coste en vías del inventario, porque la API no arrastra el planificador); `rail` arrastra el planificador de vías de un sitio a otro, como en el juego: traza la vía con rectas y, donde hace falta, curvas y medias diagonales, rodeando agua, acantilados y edificios, y luego el personaje la recorre andando, pone cada pieza a su alcance (`create_entity` con el jugador y `raise_built`, gastando sus vías del inventario: 1 la recta, 2 la media diagonal, 3 la curva) y pica los árboles y rocas que estorban, todo con su tiempo de verdad. La forma de las piezas sale del propio juego: al primer uso pone cada pieza en cada dirección en una superficie de usar y tirar y lee sus dos extremos (`get_rail_end(...).location`: sitio y hacia dónde apunta); una pieza empalma con un extremo si tiene uno en el mismo sitio apuntando al revés. La ruta es un A* sobre extremos de vía (coste: vías gastadas, un poco por longitud y por árbol; un poco voraz, peso 1,5, para que una ruta de cientos de casillas salga en un par de segundos; ojo, que cada turno repite también la búsqueda de los anteriores) que mira cada pieza con `can_place_entity` (`build_check_type.manual`); con 60 000 extremos probados se rinde. Sin ruta, falla diciendo por qué y lo más cerca que llegó; sin vías bastantes, dice cuántas hacen falta; si el destino no se alcanza (agua) pero se queda a 10 casillas o menos, tiende hasta lo más cerca y lo anota. Un `from` junto al extremo libre de una vía la continúa (sin `from`, la vía que tiene a su alcance o, si no, donde está), un `to` junto al extremo libre de otra las une, y al acabar comprueba que la vía tendida va unida de punta a punta. Si el turno se acaba a medias, dice hasta dónde llegó (la acción tiene `on_cap`). Apuesta (17 dic 2026, Claude, aquí): en la quinta ronda los veteranos no tendieron ni una vía porque 1 700 casillas pieza a pieza eran demasiados turnos; picar los árboles por el camino es lo que haría el jugador antes de tender, no un atajo. Locomotoras y vagones van sobre la vía (`dir`, hacia dónde miran). Las señales y paradas se ponen a la derecha del sentido de la marcha y el juego elige su giro según el lado: en el arnés su `dir` es el sentido de los trenes a los que sirven, el arnés busca el giro que el juego acepta en ese sitio y, si es para el otro sentido o no cabe, dice dónde cabe (y para qué sentido). `rename` cambia el nombre de una parada, `schedule` escribe el horario (`train.schedule`; esperas: tiempo, inactividad, lleno, vacío, cantidad de objeto o fluido, circuito, pasajero) y avisa si una parada no existe, `auto` / `manual` cambian el modo, `ride` / `leave` suben y bajan, `drive` conduce en manual (`riding_state`). Montado no se anda. La pantalla lista los trenes a la vista (estado, horario con la parada actual entre corchetes y sus esperas, velocidad, cada vagón con combustible o carga) y las señales dicen su color y para qué sentido son. Se comprueba con `--kit circuits-and-trains`: un combinador constante cableado a una lámpara y una vía de 28 casillas con dos paradas y dos locomotoras espalda con espalda, que van y vienen con su horario.
- **A prueba de fallos.** Cada parte de la observación se lee por separado (`section` en `observe`, con `pcall`): si una falla, la pantalla dice «(could not read the pins on your map: …)» y enseña el resto, en vez de perder el turno; cada cosa de la pantalla también (sale con su nombre y «could not read it: …»), y si no se puede leer nada se escribe igual una observación con el porqué. En Python, cada parte del texto igual («could not show …»). Vino de la quinta ronda: una chincheta con icono de objeto (en 2.x su `SignalID.type` es `nil`) rompía la observación en cuanto aparecía y los dos jugadores perdieron turnos hasta parchearlo a ciegas; los `SignalID` e iconos se escriben ahora con `sig_path` (tipo `item` si falta) y los ID de disparadores con `id_name`. El kit `harness-check` pone una chincheta así para probarlo.
- **Colas.** `research` mete los requisitos que falten antes de la tecnología (como el botón de la pantalla de investigación) y escribe la cola entera (`force.research_queue`); `"front": true` la pone delante, y si ya está en la cola es una nota, no un fallo. `cancel-research` la quita con lo que depende de ella. `cancel-craft` cancela encargos de mano desde el final (`cancel_crafting`). La cola de fabricación sale en cada observación, en su orden: qué objeto, cuántos (y cuántas fabricaciones, si cada una da más de uno, como las cintas) y los segundos que faltan para cada uno y para todo (tiempo de la receta por cantidad, entre la velocidad de fabricar a mano; los intermedios ocultos cuentan en el tiempo de lo que los pide); vacía, lo dice. Las partidas antiguas que pedían una tecnología sin sus requisitos dejan de repetirse igual (ahora la cola sí los coge): la huella lo avisa.
- **Sin repeticiones.** Los errores del juego que enseña un turno son solo los escritos después de la marca `TOC-BLIND final turn begins` del registro: como cada turno repite todos los anteriores, antes salía en todos los turnos un error de hace horas (el `[toc signals] hollow-cross run … failed` de una prueba de las señales del mod, que el mod escribe con `log`). Y lo que sigue igual en pantalla turno tras turno se resume: una tanda de seis o más líneas de ventana idénticas al turno anterior (los mensajes antiguos de la radio, que crecen toda la partida) se queda en sus dos primeras y «(… and N more lines as on your last screen, unchanged)», y la lista de investigaciones igual a la anterior, en una línea. Para comparar se guarda la pantalla entera de cada turno (`full` en `turns/NNNN.json`). En los textos guardados de esas partidas no hay líneas dobles; las que vieron los jugadores de prueba seguramente venían de leer la salida con filtros de `sed` cuyos rangos se pisan (una línea que cae en dos rangos sale dos veces), además de la radio y los errores que se repetían de verdad.
- **El conductor** vive en el mod de pruebas (`test-mod/the-old-company-tests/control.lua` y `blind_play.lua`), en otro estado de Lua que el mod: no puede leer el `storage` del mod. El mod abre dos puertas solo en ese escenario (`remote` `toc_blind_play`): `click`, que pasa el clic al mismo manejador que un clic de verdad, y `heard_since`, las líneas de chat que el mod imprime (todas pasan por `lib.print`).
- **Sin guardar.** Factorio no guarda partidas mientras corre una prueba (`game.auto_save` y `game.server_save` no hacen nada con `--test-scenario`), y un proceso de prueba no puede esperar órdenes (pausado no corre ningún script; `--enable-lua-udp` necesita un tick para entregar el paquete). Así que cada turno **vuelve a jugar todos los anteriores desde el principio** (el juego es determinista) y solo se informa del último. Al final de cada turno se guarda una huella (tick, posición, objetos); si al repetirlo sale distinta, la observación lo avisa. Coste: unos 2 s al empezar y unos 0,05 s más por minuto de juego (3 s a los 30 min, 4,5 s a la hora), porque cada partida corre con un solo hilo de actualización (`update-runner-threads-count=1` en su `config.ini`): con los hilos por defecto, despertar el grupo de hilos en cada tick costaba más de lo que ahorraba en un mapa tan pequeño (13 s a los 30 min, 24 s a la hora). El juego es determinista con cualquier número de hilos: los 134 turnos de una partida jugada con los hilos por defecto se repiten idénticos con uno. La observación (pantalla, menú, recuadros) solo se calcula en el último turno.
- **Comprobar el arnés.** `play new PARTIDA --kit harness-check` empieza una partida con un kit (`KITS` en `blind_play.lua`: ensambladoras, acero, engranajes, tuberías, bomba de agua, caldera, motor, postes, insertadores, y la investigación de vapor, electrónica, automatización, acero, motor y fluidos), para probar las acciones de fábrica sin jugar una hora (y una chincheta con icono de objeto); `--kit rail-planner` da 1 500 vías para probar `rail` a lo largo. El kit se guarda en `PARTIDA/kit` y cada observación avisa de que no es una partida honrada. Las partidas a ciegas antiguas dejan de repetirse igual cuando cambia el mod (la guía, por ejemplo): la huella lo avisa.
- Cada partida tiene su carpeta, `.factorio-test/blind/PARTIDA/` (su `config.ini`, datos y mods), así que se pueden jugar varias a la vez. `turns/NNNN.json` guarda las acciones, la huella y la observación de cada turno (deshacer es borrar el último) y `journal.md`, el diario de la partida.
- **Empezar en un capítulo** (v0.10.1): `play new PARTIDA --chapter act3` empieza donde empieza el acto III, con los actos I y II hechos por un guion (`chapter.py`) como los haría un jugador: actuando sobre el mundo, como `e2e_act1` y `e2e_act2` (el lavadero puesto y con carbón, la bomba de la casa de bombas y carbón lavado en su carbonera, perforadoras en la caliza, tres viajes cargados del plano inclinado; los dos pueblos surtidos por su almacén hasta la etapa 3, pan y conservas en Grindle Row, el lazo de la séptima ronda junto a Grindle Row con un tren que carga en «Doran pickup» y se descarga en el apeadero, Hollow Cross y Tallyman's resueltas con sus señales, el puente pedido en su tablón con la Confianza de los pueblos, el pozo Maestro cableado y sus tres turnos). Atajos, dichos para que nadie los tome por juego: las ruinas se dan por encontradas (en un servidor sin ventana nadie anda), se da la investigación vainilla que un jugador tiene al llegar al acto III (`RESEARCH`), lo que se lleva a pueblos y ruinas se mete en sus cofres, y se coloca una base modesta junto a la Cápsula (vapor, laboratorios, ensambladoras, hornos). El personaje espera junto al pozo Maestro con un inventario de constructor (`INVENTORY`), y el jugador que entra lo toma (el mod, solo en `blind-play`: `storage.chapter`, `take_chapter` en `control.lua`). El capítulo se construye una vez en un servidor propio (`<datos>/chapters/server`, para no pisar otra prueba; unos 3 min) y se guarda en `<datos>/chapters/act3-<huella>.zip`, con la huella del mod, del mod de pruebas y de `chapter.py`: si cambia alguno, se rehace la próxima vez. La partida copia la partida guardada a su carpeta (`chapter.zip`, `chapter.json` con el tick) y cada turno la carga con `--test-save` y repite solo los turnos jugados desde allí. `python3 -m tools.factorio.chapter act3 [--rebuild]` solo la construye; el registro queda en `<datos>/chapters/act3-build.log`. La primera observación dice que la partida empieza en un capítulo. Desde v0.11.2 el acto III está abierto al empezar (el viaducto rehecho al despertar el Maestro; la meta actual, «Cross to Saltmouth»). Desde v0.12.0, `--chapter act4` empieza a la puerta de Number One Works: sobre lo anterior, el acto III hecho por el guion como en `e2e_act3` (Halfway Loop con la solución de sus señales; una bomba de crudo en el pozo vacío de Ebbwater y el craqueo de ligero en el muelle de Saint Orrin, cada uno con un campo solar del jugador, `SOLAR_LUA`; el mareógrafo cableado y el último poste quitado, con las tolvas llenas hasta que despierta el cargadero, que abre la puerta). Atajos de más: Saltmouth cruzado y el primer tren en Saint Orrin dados por hechos, la investigación de un jugador en el acto IV (`RESEARCH4`, sin el vagón cisterna, que da el muelle), ensambladoras de ciencia azul con sus entradas junto a la Cápsula y paquetes azules en los laboratorios (`SCIENCE_LUA`; desde v0.12.1 la base de la Cápsula, `BASE_LUA`, ya hace la roja y la verde). El personaje espera fuera de la puerta con `INVENTORY4`, y la ventana de metas está en el capítulo del acto IV. Se guarda en `<datos>/chapters/act4-<huella>.zip` (la huella incluye `e2e_act3.py`). Desde v0.12.2, `--chapter act4-control` empieza dentro, a la puerta de las oficinas del horno: sobre `act4`, la entrada (m36) y el libro abierto con el manejador del mod (patente, m37), y el horno encendido con `furnace.force_wake` (el atajo: la línea entera la juegan `e2e_act4` y `e2e_playthrough`); la meta actual es «Decide at the furnace control» (`CONTROL_LUA`, `act4_control`).
- **v0.10.1, tras la octava ronda:** `craft` con `"front": true` pone el encargo delante de la cola (como un jugador: cancela lo encargado, encarga esto y vuelve a encargar lo demás en el mismo orden; lo que ya se estaba fabricando empieza de nuevo y lo que no se puede volver a encargar se dice). El libro de cuentas sale en texto con una línea por placa: nombre, cifra de la Compañía, la tuya y su botón, y nunca se resume como igual. Si al andar no encuentra camino y no hay sitio alrededor, dice qué lo encierra a menos de 3 casillas («you are boxed in at … by the boiler at …, the small-electric-pole at …: mine one of them»). Meter un combustible en una ranura que tiene otro dice que solo admite uno cada vez (antes, «its fuel slot is full»).
