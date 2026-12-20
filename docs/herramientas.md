# Herramientas de prueba

Resumen de cómo se prueba el mod. El manual completo de órdenes está en [`tools/factorio/README.md`](../tools/factorio/README.md).

## Reglas de Jorge

- **Decidido (16 dic 2026):** abrir Factorio **siempre sin sonido**, también para capturas y pruebas. `screens.py` pone todos los volúmenes a 0 en el `config.ini` del cliente.
- **Decidido (16 dic 2026):** probar todo **sin ventana** siempre que se pueda. Lo único que aún pide un cliente con ventana son las capturas de la interfaz (`--client`), y solo si Jorge no está jugando (Steam deja abrir un solo Factorio).
- Las pruebas nunca tocan sus partidas, ajustes ni mods: usan `.factorio-test/` (o `$TOC_FACTORIO_DATA`).

## Dónde corren

El contenedor de los hilos de Claude **no tiene Factorio**. Las pruebas con el juego las corre una sesión en el Mac de Jorge (Remote Control), en un worktree aparte (por ejemplo `~/dev/herencia-arte-<tema>`), nunca en su checkout principal. Tras cada tanda se limpia `.factorio-test` salvo `act-1-debug.zip`.

## Pruebas sin el juego

```sh
npm install
node test/run.js test/data_test.lua      # también control_test2 y gate_freeplay_test
python3 test/locale_check.py             # misma clave en en y es-ES
```

Harness Lua (fengari) con mocks de las etapas data y control.

## Pruebas con el juego (sin ventana)

| Orden | Qué comprueba |
| --- | --- |
| `python3 -m tools.factorio.e2e_act1` | Despierta cada ruina del acto I como un jugador; ruinas menores, radio, tecnologías, sin errores de Lua |
| `python3 -m tools.factorio.e2e_act2` | Terreno al este del estrecho, Grindle Row, tablón, consumo, Confianza, etapa 2, Hollow Cross; Samar y Emsbach, Low Kessick, patentes de panadería y conservera, etapa 3, frescura del pan, puente de Emsbach con Confianza (20 filas) |
| `python3 -m tools.factorio.e2e_signals` | Cada ruina de señales: falla con las señales de la Compañía, la solución cabe en las palancas y despierta |
| `python3 -m tools.factorio.e2e_player` | Un personaje suelto anda (velocidad, camino de piedra, muros, mar) |
| `python3 -m tools.factorio.e2e_progress` | Escenario real, sin kit: cada meta se puede fabricar con lo que el jugador desbloquea en ese momento (llaves respetadas), se llega andando a cada mena, ruina y pueblo desde la cápsula (pathfinder del juego), y cada ruina da sus dos pistas de atasco |
| `python3 -m tools.factorio.e2e_playthrough` | La partida real (sin kit ni órdenes de depuración) jugada entera, actos I y II, por un jugador sin ventana (`--test-scenario`, escenario `playthrough` del mod de pruebas): solo anda, construye desde el cursor, mete cosas a mano en lo que se abre y está a su alcance, conecta un cable y pulsa el botón del tablón; espera a que la radio le señale cada ruina. Solo se le da la mena, la piedra y el carbón como picados a mano (y se cuentan); funde en sus hornos, fabrica a mano, monta una máquina de vapor en el estanque, investiga en 8 laboratorios y saca el motor de la bomba de una máquina de ensamblaje. 92 comprobaciones (también que las ruinas dormidas dicen qué entra y qué sale al pasar el ratón, que la guía de inicio aparece, que el vapor solo cuenta cuando da corriente, que lleva primero a las caleras con una segunda marca en la casa de bombas, que dice lo que devolvió el lavadero, que Morwen tiene lista su frase de Steel processing, que nombra las investigaciones con el nombre del juego, que el contador dice qué paso se hizo antes, que avanza por sus 11 pasos hasta el plano inclinado y se cierra), unas 3 h de juego en 80 s |
| `python3 -m tools.factorio.e2e_soak` | 1 h del escenario real, 30 min con los actos I y II despiertos, guardar y cargar (el estado sobrevive) y velocidad mínima de 120 UPS |
| `python3 -m tools.factorio.e2e_gui` | `--test-scenario` con jugador: aparece junto a la cápsula, kit, botón de radio, historial, `/toc-goto`, primer mensaje |

## Partida a ciegas, por turnos

```sh
python3 -m tools.factorio.play new PARTIDA
python3 -m tools.factorio.play act PARTIDA '[{"do":"walk","to":[-805,-140]}]'
python3 -m tools.factorio.play help        # las acciones, para el jugador
```

Para que un agente juegue la partida real como un jugador honrado: un turno cada vez, viendo solo lo que hay en pantalla (ventanas del mod, chat de la radio, flecha y chinchetas de la guía, lo que hay alrededor) y actuando solo con el personaje (andar, picar, fabricar, construir desde el cursor, meter y sacar a mano, investigar, pulsar los botones del mod). Escenario `blind-play` del mod de pruebas; el conductor está en ese mod y no lee el `storage` del mod. El mod solo cambia en ese escenario: un `remote` para los clics y para el chat (`lib.print`). Además de lo que hay en pantalla tiene el menú de fabricación (`recipes`, la tecla E: las recetas que sabe hacer a mano, por grupos, con ingredientes y tiempo) y cada turno dice qué recetas nuevas ha aprendido; la orilla del agua sale en la pantalla con dónde cabe una bomba de agua. Puede elegir la receta de una ensambladora (`set-recipe`: solo recetas que conoce y que esa máquina hace; al abrir una sin receta ve cuáles puede hacer). Las tuberías, calderas, motores y bombas enseñan su fluido y sus puntos de conexión (la casilla con la que empalma cada uno y qué hay empalmado, o «NOT CONNECTED»), y en pantalla se marcan las conexiones sueltas y los cabos de tubería; los insertadores dicen de dónde cogen y dónde dejan (su `dir` es el lado del que cogen). Al andar rodea bosques y acantilados: si el pathfinder no ve camino, primero se aparta un poco (pegado a un acantilado no hay por dónde empezar), luego ensancha el destino y luego va a un punto intermedio, recto o a un lado, y sigue desde allí; si no se mueve lo dice, nunca «walked (0 s)». Meter en un hueco lleno mete lo que cabe y lo anota, sacar con el inventario lleno lo dice, `craft` con `wait` espera solo lo que acaba de encargar (la cola va en orden) y `close` cierra también las ventanas del mod (radio, mapa). Para comprobar el propio arnés hay `play new PARTIDA --kit harness-check` (empieza con ensambladoras, acero y la central de vapor; la observación avisa de que no es una partida honrada). Como Factorio no guarda durante una prueba, cada turno repite los anteriores; con un solo hilo de actualización (`update-runner-threads-count=1`) cuesta unos 2 s más 0,05 s por minuto de juego (3 s a los 30 min, 4,5 s a la hora; con los hilos por defecto eran 13 s y 24 s). Detalles en [`tools/factorio/README.md`](../tools/factorio/README.md).

Servidor de pruebas por RCON: `python3 -m tools.factorio start|status|lua|mod-lua|tick|save|log|stop`. `.mcp.json` registra el servidor MCP `factorio` para Claude Code.

## Capturas

```sh
python3 -m tools.factorio screens                         # tanda del acto I, sin ventana
python3 -m tools.factorio screens --map --at valle=0,-600@0.05
python3 -m tools.factorio screens --client radio          # con cliente (interfaz)
```

- Sin ventana (por defecto): el servidor dice por RCON qué hay en cada vista y `render.py` la dibuja con los sprites del juego (`--dump-data`). Aproximación fiel; no dibuja transiciones de casillas, humo, luces ni interfaz.
- Salida en `art/screens/<rama>/` a 960 px. En la descripción de un PR (repo privado), enlazar con `https://github.com/jorgeorejas/herencia-arte/blob/<sha>/art/screens/<rama>/x.png?raw=true`.

## Mapa guardado en los escenarios

```sh
python3 -m tools.factorio.bake             # hornea y copia blueprint.zip a los escenarios
python3 -m tools.factorio.bake --dry-run   # hornea solo en .factorio-test
```

`tools/factorio/bake.py` hace cuatro pasos, todos sin ventana:

1. Carga el escenario `valley-bake` del mod de pruebas. En él el mod crea solo la superficie del Valle: ni ruinas, ni pueblo, ni jugador, y los temporizadores del mod no corren.
2. Genera los chunks alrededor de lo que colocan `layout*.lua`, con 256 casillas de margen, y borra los de las demás superficies.
3. Guarda la partida y la convierte en escenario con `factorio --map2scenario`.
4. Copia el `blueprint.zip` resultante a `the-old-company`, `act-1-debug`, `player-test`, `playthrough` y `blind-play`. El `script.dat` de la conversión no se usa.

Tarda unos 40 s. Después se pasan todos los e2e: se ejecutan sobre el mapa guardado. Ver [mapa.md](mapa.md).

## Semillas del mapa

- `python3 -m tools.factorio.nauvis_seeds`: comprueba sobre el terreno de Nauvis que todo lo construido queda en tierra (la herramienta del mapa vigente).
- `python3 -m tools.factorio.seeds`: la del Valle por islas ([islas.md](islas.md), histórico).

Ambas piden al juego la elevación con `calculate_tile_properties` sin generar chunks y dejan vistas previas en `.factorio-test/`.
