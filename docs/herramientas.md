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
| `python3 -m tools.factorio.e2e_act2` | Terreno al este del estrecho, Grindle Row, tablón, consumo, Confianza, etapa 2, Hollow Cross; Samar y Emsbach, Low Kessick, patentes de panadería y conservera, etapa 3, frescura del pan, puente de Emsbach con Confianza; desde v0.9.9, que la pizarra sola cableada a la máquina del Maestro no la hace tirar, el consumo de la etapa 3 en el tablón, que un vagón aparcado en el apeadero (o movido a lo largo de él) no se descarga, un tren llegado de lejos parado en el apeadero de Grindle Row descargado en el almacén con su frase de radio y la Confianza ×1,5 de lo que llega en tren (24 filas) |
| `python3 -m tools.factorio.e2e_signals` | Cada ruina de señales: falla con las señales de la Compañía, la caseta cuenta la prueba fallida (trenes, sitio, palancas), la solución cabe en las palancas y despierta |
| `python3 -m tools.factorio.e2e_player` | Un personaje suelto anda (velocidad, camino de piedra, muros, mar) |
| `python3 -m tools.factorio.e2e_progress` | Escenario real, sin kit: cada meta se puede fabricar con lo que el jugador desbloquea en ese momento (llaves respetadas), se llega andando a cada mena, ruina y pueblo desde la cápsula (pathfinder del juego), y cada ruina da sus dos pistas de atasco |
| `python3 -m tools.factorio.e2e_playthrough` | La partida real (sin kit ni órdenes de depuración) jugada entera, actos I y II, por un jugador sin ventana (`--test-scenario`, escenario `playthrough` del mod de pruebas): solo anda, construye desde el cursor, mete cosas a mano en lo que se abre y está a su alcance, conecta un cable y pulsa el botón del tablón; espera a que la radio le señale cada ruina. Solo se le da la mena, la piedra y el carbón como picados a mano (y se cuentan); funde en sus hornos, fabrica a mano, monta una máquina de vapor en el estanque, investiga en 8 laboratorios y saca el motor de la bomba de una máquina de ensamblaje. 117 comprobaciones (también que las ruinas dormidas dicen qué entra y qué sale al pasar el ratón, que la guía de inicio aparece, que el vapor solo cuenta cuando da corriente, que lleva primero a las caleras con una segunda marca en la casa de bombas, que dice lo que devolvió el lavadero, que Morwen tiene lista su frase de Steel processing, que nombra las investigaciones con el nombre del juego, que el contador dice qué paso se hizo antes, que avanza por sus 11 pasos hasta el plano inclinado y se cierra; desde v0.9.7, que las vagonetas del plano dicen su regla, que las metas del acto II toman el relevo con flecha y marca y avanzan de Grindle Row al carbón, los ladrillos y Low Kessick, que el almacén y el tablón dicen qué quiere el pueblo, que la pregunta 1 de Morwen enseña sus botones y los conserva 90 s con el pueblo gastando carbón, y que contestar trae la reacción; desde v0.9.8, que las metas se abren en cuanto despierta el plano inclinado con su noticia y las marcas de vía de la vieja explanación, que los pasos de la electricidad y del laboratorio marcan el cobre y la meta del carbón las menas de Cwm Doran, que el almacén dice lo que le falta en el mismo momento de llenarlo, que la caseta de Hollow Cross cuenta la prueba fallida con trenes, sitio y palancas y que la prueba se para al alejarse, y que el tablón de obras se marca en el mapa con la Confianza del puente y se desmarca al rehacerlo; desde v0.9.9, que las patentes de ruina no se ven hasta que se dan y la llave Railway sí, que la pizarra sola cableada al Maestro no lo hace tirar, que con la jaula en rojo y la pizarra en verde despierta y la máquina dice que está despierta, que el Maestro no acaba el acto II con metas abiertas y que las metas cuentan «4 de 9»), unas 3 h de juego en 70 s. No llega a la meta del tren |
| `python3 -m tools.factorio.e2e_soak` | 1 h del escenario real, 30 min con los actos I y II despiertos, guardar y cargar (el estado sobrevive) y velocidad mínima de 120 UPS |
| `python3 -m tools.factorio.e2e_epilogue_spike` | Riesgos del epílogo con Space Age (`--test-scenario`, escenario `epilogue-spike` y mod de datos `the-old-company-spike`, solo para esta prueba): planeta del Valle y ruta a Nauvis, Upcast Station, cohete con el jugador, cápsula a un punto exacto, llave de planetas, victoria, calidad fija, `get_flow_count`, cables en postes bloqueados. Resultados en [epilogo-spike.md](epilogo-spike.md) |
| `python3 -m tools.factorio.e2e_gui` | `--test-scenario` con jugador: aparece junto a la cápsula, kit, botón de radio, historial, `/toc-goto`, primer mensaje; desde v0.10.0, el botón «Ledger» abre y cierra el libro de cuentas, `/toc-ledger` existe, un clic en una placa abre el libro (no la ventana del combinador) y Esc lo cierra |
| `python3 -m tools.factorio.e2e_records` | Récords (v0.10.0): el muro de Ermita Halt con sus dos placas tapadas; al despertar el lavadero, `coal-1`, `iron-1` y `copper-1` cuentan a menos de 6 casillas de su sitio y en tierra; calibración (4 hornos de piedra = 75/min ± 5 %); `iron-1` batida por los hornos (tecnología, +10 % de productividad, m12); `copper-1` batida con producción inyectada (`on_flow`) sin repetir m12; la placa de Emsbach y `rail-1` esperan a Tallyman's Crossing aunque se haya oído m18 y salen al despertarla (desde v0.10.0, con Tallyman's en el Valle), `coal-2` batida con 1.300 de carbón/min (m23, receta del lavadero poco común); sin errores (9 filas) |

## Partida a ciegas, por turnos

```sh
python3 -m tools.factorio.play new PARTIDA
python3 -m tools.factorio.play act PARTIDA '[{"do":"walk","to":[-805,-140]}]'
python3 -m tools.factorio.play help        # las acciones, para el jugador
```

Para que un agente juegue la partida real como un jugador honrado: un turno cada vez, viendo solo lo que hay en pantalla (ventanas del mod, chat de la radio, flecha y chinchetas de la guía, lo que hay alrededor) y actuando solo con el personaje (andar, picar, fabricar, construir desde el cursor, meter y sacar a mano, investigar, pulsar los botones del mod). Escenario `blind-play` del mod de pruebas; el conductor está en ese mod y no lee el `storage` del mod. El mod solo cambia en ese escenario: un `remote` para los clics y para el chat (`lib.print`). Además de lo que hay en pantalla tiene el menú de fabricación (`recipes`, la tecla E: las recetas que sabe hacer a mano, por grupos, con ingredientes y tiempo) y cada turno dice qué recetas nuevas ha aprendido; la orilla del agua sale en la pantalla con dónde cabe una bomba de agua. Puede elegir la receta de una ensambladora (`set-recipe`: solo recetas que conoce y que esa máquina hace; al abrir una sin receta ve cuáles puede hacer). Las tuberías, calderas, motores y bombas enseñan su fluido y sus puntos de conexión (la casilla con la que empalma cada uno y qué hay empalmado, o «NOT CONNECTED»), y en pantalla se marcan las conexiones sueltas y los cabos de tubería; los insertadores dicen de qué lado y casilla cogen y en cuál dejan, y qué hay allí (su `dir` es el lado del que cogen; al construirlo el arnés comprueba que coge de ese lado y, si no, lo gira); las perforadoras, en qué casilla sueltan lo que pican y qué hay allí; los postes, con qué postes ha empalmado su cable (o el más cercano, si ninguno) y en qué red están, y todo lo eléctrico dice su red y si corre corriente. Las recetas que solo hace una máquina dicen en cuáles («made in Stone furnace, Steel furnace»): en las recetas nuevas, en `recipes` y en el fallo de `craft` o `set-recipe`. El mapa del Valle (la imagen de la radio) se cuenta con palabras (`tools/factorio/valley-map-caption.txt`, de `python3 -m tools.factorio.valley_map_caption`: descripción, nombres con su sitio aproximado y un croquis sacado del PNG), porque el jugador a ciegas no puede abrir `mod/`. Al andar rodea bosques y acantilados: si el pathfinder no ve camino, primero se aparta un poco (pegado a un acantilado no hay por dónde empezar), luego ensancha el destino y luego va a un punto intermedio, recto o a un lado, y sigue desde allí; si un paso en diagonal se clava en una esquina, anda recto por un eje y luego por el otro; si se atasca en un bolsillo entre árboles o edificios, vuelve sobre sus pasos hasta un sitio con espacio y traza otra vez, y si se rinde dice qué estorba y sale antes del bolsillo; si no se mueve lo dice, nunca «walked (0 s)». Meter en un hueco lleno mete lo que cabe y lo anota, sacar con el inventario lleno lo dice, `craft` con `wait` espera solo lo que acaba de encargar (la cola va en orden) y `close` cierra también las ventanas del mod (radio, mapa). Una acción que falla para el turno y se dice qué se quedó sin jugar; con `"stop_on_fail": false` el turno sigue. El arnés nunca elige investigación: `research` pone la tecnología al final de la cola, la observación enseña la cola entera, y las tecnologías de disparador (el hacha de acero, al fundir 50 placas de acero) dicen al terminar que se han hecho solas. El chat no repite líneas, la radio no copia otra vez el mensaje que ya salió en el chat, un recuadro de ratón igual al anterior sale una vez y la respuesta del jugador a Morwen sale como «You to relay 7». Con la red de circuitos (cuando se ha investigado) une con cable rojo o verde como un jugador con el cable en la mano: se acerca al primero, luego al segundo, y el cable no pasa de su alcance (si no llega, lo dice y pide un poste en medio); el cable de cobre une postes y gasta un cable de cobre (`wire`, `unwire`; los combinadores de decisión y aritméticos dicen si es su entrada o su salida). Con un cable conectado puede poner la condición que su ventana deja (`set-condition`: insertadores, cintas, bombas, lámparas, paradas, señales, perforadoras y lo del mod que la tenga), las señales de un combinador constante (`set-signals`) y lo que hace un combinador de decisión o aritmético (`set-combinator`); al pasar el ratón ve los cables, con qué empalma cada uno, las señales de cada red y la condición, y en las cintas lo que lleva cada carril. Con trenes tiende vías arrastrando el planificador de un sitio a otro (`rail`: traza rectas, curvas y medias diagonales rodeando agua y acantilados, gasta las vías del inventario, anda a lo largo y pica los árboles que estorban; sin ruta o sin vías bastantes, dice por qué; continúa o une vías por sus extremos libres; apuesta: 17 dic 2026, Claude, aquí, porque en la quinta ronda los veteranos no tendieron vías a mano pieza a pieza) o pieza a pieza (las curvas con `piece`), pone locomotoras y vagones sobre la vía, paradas (con nombre: `rename`) y señales, que siempre van a la derecha del sentido de la marcha: su `dir` en el arnés es el sentido de los trenes a los que sirven, y si no caben dice dónde sí (apuesta: 17 dic 2026, Claude, aquí: el juego gira la señal según el lado de la vía, así que pedirle al jugador el giro del juego confundía). Escribe el horario de la locomotora (`schedule`, con las condiciones de espera de su ventana), la pone en automático o manual, sube y baja (`ride`, `leave`) y conduce en manual (`drive`); la pantalla enseña los trenes a la vista: qué hacen, su horario, carga y combustible. La cola de investigación se reordena como en la pantalla de investigación: `research` mete antes lo que falta de requisitos, con `"front": true` la pone (o la mueve) delante, y `cancel-research` la quita con lo que depende de ella; `cancel-craft` saca encargos de la cola de fabricación y devuelve los ingredientes; la cola sale en cada turno, con cuántos de cada cosa y cuánto falta. En pantalla solo se avisa de una conexión de fluido suelta si ese depósito no tiene nada empalmado o si la receta de la máquina pide ese fluido y no lo tiene. Si una parte de la pantalla no se puede leer (un fallo del arnés), lo dice y enseña el resto. Andar hasta donde ya está es un éxito, nunca corta el turno; abrir algo sin ventana enseña su recuadro de información; «off the screen» usa el mismo rectángulo que «Around you». `research` y `cancel-research` aceptan también el nombre que enseña el juego («Company bakery»), y `research-list` enseña ese turno la lista entera con el nombre de cada una para `tech` (desde v0.9.10: el veterano de la séptima ronda tuvo que adivinar `toc-company-bakery`); una patente o llave de la Compañía que no se investiga en laboratorios dice que la da la historia (antes salía «it completes by itself when you scripted»). Pasar el ratón por un edificio grande lo encuentra en cualquier casilla que ocupe (antes solo cerca de su centro: el almacén de 6 × 2 parecía más pequeño de lo que era). Lo que sigue igual en pantalla turno tras turno (los mensajes antiguos de la radio, la lista de investigaciones) sale una vez y luego se resume, solo si cada línea está igual y en el mismo sitio de la misma ventana, y nunca dentro de la guía de inicio ni de las metas del acto (en la séptima ronda una línea cambiada de las metas se resumió como igual), y los errores del juego que salen son solo los del último turno: antes, como cada turno repite los anteriores, un error de hace una hora salía en todos los turnos. Para comprobar el propio arnés hay `play new PARTIDA --kit harness-check` (empieza con ensambladoras, acero y la central de vapor) `--kit circuits-and-trains` (combinadores, lámparas, postes, vías, paradas, señales y dos locomotoras) y `--kit rail-planner` (1 500 vías, para tender una línea larga); la observación avisa de que no es una partida honrada. Como Factorio no guarda durante una prueba, cada turno repite los anteriores; con un solo hilo de actualización (`update-runner-threads-count=1`) cuesta unos 2 s más 0,05 s por minuto de juego (3 s a los 30 min, 4,5 s a la hora; con los hilos por defecto eran 13 s y 24 s). Detalles en [`tools/factorio/README.md`](../tools/factorio/README.md).

Servidor de pruebas por RCON: `python3 -m tools.factorio start|status|lua|mod-lua|tick|save|log|stop`. `.mcp.json` registra el servidor MCP `factorio` para Claude Code.

## Capturas

```sh
python3 -m tools.factorio screens                         # tanda del acto I, sin ventana
python3 -m tools.factorio screens --map --at valle=0,-600@0.05
python3 -m tools.factorio screens --client radio          # con cliente (interfaz)
```

- Sin ventana (por defecto): el servidor dice por RCON qué hay en cada vista y `render.py` la dibuja con los sprites del juego (`--dump-data`). Aproximación fiel; no dibuja transiciones de casillas, humo, luces ni interfaz.
- Salida en `art/screens/<rama>/` a 960 px. En la descripción de un PR (repo privado), enlazar con `https://github.com/jorgeorejas/herencia-arte/blob/<sha>/art/screens/<rama>/x.png?raw=true`.

| | |
| --- | --- |
| <img src="../art/screens/headless-test/pumphouse-before.png" width="400" alt="Casa de bombas dormida, sin ventana"> | <img src="../art/screens/headless-test/pumphouse-after.png" width="400" alt="Casa de bombas despierta, sin ventana"> |
| _Sin ventana: la casa de bombas dormida (v0.8.0)._ | _La misma, despierta: aparece la veta de carbón profunda al este (v0.8.0)._ |
| <img src="../art/screens/headless-test/valle-mapa.png" width="400" alt="Vista de mapa sin ventana"> | <img src="../art/screens/radio-left/radio.png" width="400" alt="Captura con cliente: la radio junto a la cápsula"> |
| _Con `--map`: vista de mapa de Ermita Head y el mar, sin ventana (v0.8.0)._ | _Con `--client`: la interfaz de verdad, aquí la radio junto a la cápsula (v0.5.10)._ |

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

| | |
| --- | --- |
| <img src="../art/screens/nauvis/valley-8960000.png" width="400" alt="Semilla 8960000, la elegida"> | <img src="../art/screens/nauvis/nauvis-1100000-w1.5-0.7.png" width="400" alt="Semilla 1100000, candidata"> |
| _Semilla 8960000, la del mapa vigente, con el plano de los actos encima: vía vieja, ruinas (rojo), pueblos y cápsula (v0.8.0)._ | _Semilla 1100000, candidata descartada (v0.8.0)._ |
| <img src="../art/screens/nauvis/nauvis-1755000-w1.5-0.7.png" width="400" alt="Semilla 1755000, candidata"> | <img src="../art/screens/nauvis/nauvis-5554000-w2-0.5.png" width="400" alt="Semilla 5554000, candidata"> |
| _Semilla 1755000, candidata descartada (v0.8.0)._ | _Semilla 5554000, candidata descartada (v0.8.0)._ |
