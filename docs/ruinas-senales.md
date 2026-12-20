# Ruinas de señales

**Decidido (15 dic 2026, Jorge en el chat, «lo veo perfecto»):** ruinas 1 y 2, con todas sus apuestas. Las ruinas 3 y 4 son **apuestas**: Jorge no contestó sus preguntas y el coordinador las dio por cerradas al construirlas.

- Resumen original: [The Old Company: decisiones de las ruinas de señales](https://claude.ai/artifact/7kkkxSSXMMH2ohu5mArTTL)
- Boceto (pestañas Ruina 1–4): [The Old Company: boceto de las ruinas de señales](https://claude.ai/artifact/FZmL3sB2Yh1LZEe4TfFFhg) (preguntas `sen-*`, `sen2-*`, `sen3-*`, `sen4-*`, `sen34-*`)

## Reglas comunes (decididas)

| Tema | Decisión |
| --- | --- |
| Límite de señales | Lo marcan las palancas de la caseta de señales: cada señal ocupa una |
| Trenes de prueba | Trenes fantasma de la Compañía con su propio horario; no hace falta tener trenes |
| Bloques de vía | Se ven como en Factorio, al llevar una señal en la mano |
| Fallar | Los fantasmas se paran, parpadean y se desvanecen; sin daños; se repite cuando quieras |
| Cambiar una señal de tipo | Se desmonta la vieja y se pone la que fabrica el jugador |
| Nota de diseño | Una señal en cadena mira hasta el bloque detrás de la siguiente señal normal, como en Factorio |

Descartado: señales sin límite (con o sin medalla), probar con los trenes del jugador, bloques siempre o nunca visibles, rampa caída y estación terminal como ruinas de esta tanda.

## Ruina 1: Hollow Cross Junction (acto II)

Forma del Hitchin Flyover: un ramal sube por un puente elevado sobre la vía del otro sentido y la vuelta se une a ella a nivel.

| Tema | Decisión |
| --- | --- |
| Idea | El puente no necesita señales. La Compañía puso 2 señales oxidadas en él y dejó la unión sin proteger. Un vagón volcado junto a la unión es la pista |
| Palancas | 3. Solución: desmontar las 2 viejas, una señal en cada entrada de la unión y otra de salida |
| Despierta | 12 trenes en ~3 min de juego, sin choques y sin que ninguno espere más de 1 min |
| Recompensa | Tecnología de vías elevadas (llave, [arbol.md](arbol.md)), tramo de vía al norte y radio (m19, m20). Sin Space Age, sin llave: [trazado a nivel](#sin-space-age-trazado-a-nivel-v0149) |
| Cuándo aparece | Al investigar las señales de tren |

En la ruina 1, poner señales en cadena en las entradas de la unión atasca el horario.

| <img src="../art/screens/act2-guide/hollow-cross.png" width="440" alt="Hollow Cross de lejos"> | <img src="../art/screens/valle-nauvis/hollowcross.png" width="440" alt="Hollow Cross de cerca"> |
|---|---|
| _Hollow Cross Junction desde arriba, entre el bosque y la costa (v0.9.7)_ | _El ramal que sube y se une a la vía del otro sentido, más de cerca (v0.8.0, recién movida a Nauvis)_ |

### Sin Space Age: trazado a nivel (v0.14.9)

**Apuesta (20 dic 2026, Claude; Jorge delegó).** Las vías elevadas y sus rampas son del mod `elevated-rails`, que trae Space Age. Sin él no hay prototipo `rail-ramp` y el puente no se podía poner (`could not place rail-ramp` en el registro; lo encontró `e2e_perf` el 19 dic, [rendimiento.md](rendimiento.md#pendiente)). El mod sigue funcionando sin Space Age: Hollow Cross elige su trazado al construirse, según exista `rail-ramp` (`has_elevated()` en `hollow_cross_layout.lua`; si no se pudiera leer `prototypes`, mira `script.active_mods["elevated-rails"]`). Con Space Age no cambia nada.

| | Con vías elevadas (Space Age) | A nivel (sin Space Age) |
| --- | --- | --- |
| Ramal de ida | Sale de la principal hacia el sur en y = −61, sube por la rampa y cruza por encima de las dos vías hacia el este | Sale igual y sigue al sur por su propia vía (x = −7), 4 casillas al oeste de la principal hacia el sur, hasta el extremo sur |
| Señales de la Compañía (2, inútiles) | En el puente: (−8,5; −12,5) y (12,5; 2,5), sobre la capa elevada | En el ramal: (−8,5; −12,5) y (−8,5; 2,5) |
| Tren fantasma `sb_branch` | Va a (135, 1), al este | Va a (−7, 135), al sur por el ramal; se rotula «southbound, for the branch» / «hacia el sur, para el ramal» |
| Empalme, palancas, horario, solución | Iguales: la vuelta desde el este se une a nivel a la principal hacia el norte; 3 palancas; 12 trenes; quitar las 2 viejas y poner las 3 del empalme ((2,5; −13,5), (19,5; −16,5), (2,5; −45,5)) | Iguales |
| Sitios que nombra la caseta | El empalme, el puente, la rampa, el desvío, los extremos, el este | El empalme, el ramal, las vías principales, el desvío, los extremos, el este |
| Pista de los 20 min | m19 («the bridge was the safest bit of track») | m19g («the branch, where nothing ever crossed you…»; fuera del guion) |
| Recompensa | Llave Elevated rail y radio m20 | Radio m20 (la llave no existe: se da por devuelta sin decir nada, [arbol.md](arbol.md)) |

La meta del acto II, la placa del Ledger (`circuit-1`, en el sitio `hollow-cross`), la caseta, el vagón volcado, el letrero y la marca del mapa son los mismos. La ruina guarda su trazado en `R.layout` («elevated» o «ground»). Descartado: un cruce a nivel del ramal sobre la principal hacia el norte (otro peligro y otra solución, con más palancas) y llevar el ramal al oeste (pisa la vía vieja del sur, en x ≈ 1000, y sale de la caja que el terreno despeja).

**Partidas de otra versión o con otros mods (revisión de v0.14.9, 20 dic 2026, Claude; apuesta).** Una ruina conserva el trazado con el que se construyó: al cargar la partida (`on_load` y `on_configuration_changed`), `engine.adopt` le da a la ruina el código de su `R.layout` (`spec.use` en `geo.hollow_cross_spec`; `hollow_cross_layout.make(elevated)` hace los dos trazados). Así:

- Una partida **sin Space Age guardada con una versión anterior** (v0.14.7 o antes) tenía un Hollow Cross a medias (el ramal hasta y = −31, sin rampa ni puente, las dos señales de la Compañía sin vía y un tramo hacia el este en y = 1 al que no llegaba nada): el tren del ramal no tenía camino y la ruina no podía despertar. Al cargarla con v0.14.9, si la ruina duerme, `spec.migrate` pone el ramal a nivel hasta el extremo sur y las dos señales en él, quita las señales que no están sobre ninguna vía y el tramo del este. Lo mismo con una partida con Space Age cargada sin él (el juego quita las vías elevadas). Una ruina ya despierta se queda como está.
- Una partida **empezada sin Space Age y cargada con él** conserva su Hollow Cross a nivel (con el código del trazado elevado, el tren del ramal habría buscado el puente, que no existe).

Prueba: el paso 5 de `e2e_vanilla` (una partida de v0.14.7 sin Space Age cargada con esta versión, y una a nivel cargada con Space Age: las dos fallan y despiertan).

**Los sitios que nombra la caseta, a nivel.** El ramal está a 4 casillas de la principal hacia el sur y a 8 de la principal hacia el norte, y la caseta nombra el sitio más cercano de su lista. Con un punto cada 10 casillas solo en el ramal (primera versión de la rama), un tren parado en la principal hacia el norte al norte del empalme, o la señal de salida de la solución en (2,5; −45,5), salían «en el ramal». Ahora cada vía tiene sus puntos cada 4 casillas, sobre la vía: el ramal (x = −7), las principales al sur del empalme (x = −3 y x = 1), y al norte del empalme las dos principales y el último tramo de la vuelta son del empalme.

<img src="../art/screens/hollowcross/hollowcross-ground.jpg" width="720" alt="Hollow Cross a nivel, sin Space Age">

_Hollow Cross a nivel, sin Space Age, en reposo antes de la primera prueba: el ramal a la izquierda con las dos señales de la Compañía, las dos principales y, a la derecha, la vuelta desde el este que se une a la principal hacia el norte en el empalme; arriba, la caseta con su letrero y el vagón volcado (cliente sin sonido, 1920 × 1080, Alt; v0.14.9)._

## Ruina 2: Tallyman's Crossing (acto II)

Enseña que en un cruce se espera antes, no encima («chain in, rail out»). Forma del cruce a nivel de Newark.

| Tema | Decisión |
| --- | --- |
| La ruina | Cruce a nivel entre la línea de paso (norte–sur) y la línea de la báscula (oeste–este), con una báscula de carbón después del cruce |
| Idea | Las 3 señales viejas están bien colocadas pero son normales; las 3 palancas ya están en uso: se cambia el tipo, no se añade |
| Solución | La señal de antes del cruce en la línea de la báscula pasa a ser en cadena |
| Atasco | Los trenes de carbón llegan de dos en dos y paran ~25 s a pesarse; el segundo se queda con la cola dentro del cruce |
| Pista | Un tren fantasma congelado en mitad del cruce |
| Despierta | Sin choques y sin que la línea de paso espere más de 15 s |
| Recompensa | Tramo de vía al sur, radio, y la báscula vuelve a pesar y cuenta el carbón para los récords |

| <img src="../art/screens/tallymans/tallymans-dormant-test.png" width="300" alt="Prueba en Tallyman's Crossing"> | <img src="../art/screens/tallymans/tallymans-awake-south.png" width="300" alt="Tramo al sur"> | <img src="../art/screens/tallymans/tallymans-awake-coast.png" width="300" alt="Línea de la báscula hasta la costa"> |
|---|---|---|
| _Tallyman's Crossing dormida: los trenes fantasma en la prueba, con la caseta y la báscula (v0.9.10)_ | _Despierta: el tramo al sur devuelto, «Track restored» (v0.9.10)_ | _Despierta: la línea de la báscula hasta la costa, «To the coast» (v0.9.10)_ |

## Ruina 3: Longwall Crossing (apuesta)

Cruce más cargadero con trenes de 8 vagones. La Compañía siguió «chain in, rail out», pero el bloque de salida solo cabe 3 vagones (pista: un tren viejo en una vía muerta). 4 palancas. Solución: quitar la señal de antes del cargadero (mejor, moverla después).

## Ruina 4: Halfway Loop (apuesta)

Vía única con apartadero. La Compañía partió la vía única con señales en mitad y los trenes se bloquean frente a frente. 4 palancas. Solución: mover las 2 señales del medio a la entrada del apartadero. Si se detecta el bloqueo, los fantasmas se desvanecen. Referencias: bastón (token) y el accidente de Abermule (1921).

- **Apuesta (19 dic 2026, Claude, tras la novena ronda, v0.11.3):** la prueba de Halfway Loop solo pasa si los trenes se cruzan de verdad: al menos 3 parejas este-oeste se adelantan donde la vía es doble (entre el desvío del apartadero y su salida, `must_pass` en `geo.halfway_loop_spec`). Un veterano quitó las tres señales del medio y la prueba pasó sin poner una: las señales fijas de los extremos hacían de bastón y corría un tren cada vez. Si no se cruzan, la caseta dice «Last test: no two trains passed each other in the loop» y su relato, que cada tren tuvo la línea para él solo. Además, cada señal que ocupa una palanca lleva su número en el suelo mientras la ruina duerme («Lever 2») y la caseta dice dónde está cada una; las señales fijas de la Compañía no cuentan nunca (antes contaban si caían fuera del pasillo). Al despertar, las dos señales fijas de los extremos llevan al lado otra para el sentido contrario: eran de un solo sentido y el viaducto quedaba de ida ([acto3.md](acto3.md#tras-la-novena-ronda-v0113)).

## En el código

- Motor sin mapa en `scripts/signals/engine.lua`: `engine.place(surface, spec, origin)` con **origen par**. Especificaciones en `ruins.lua`, `geo.lua` y `hollow_cross_layout.lua`, cada una con su `solution` para las pruebas.
- Trenes fantasma `toc-ghost-locomotive` / `wagon` (energía void, 3 MW). Las señales fijas de llegada y de extremos no ocupan palanca. Las señales sobre raíl elevado necesitan `rail_layer` elevated.
- En la partida están Hollow Cross (acto II, origen (1070, 500) tras el traslado a Nauvis) y, desde v0.9.10, Tallyman's Crossing (Emsbach, origen (1520, 900); ver abajo). Longwall y Halfway se pueden ver en el escenario de pruebas `act-1-debug` (`/toc-goto longwall|halfway`; `/toc-goto tallymans` lleva a Emsbach; órdenes `/toc-sig-*`) y las cuatro en el escenario `signal-ruins` del mod de pruebas.
- **Tallyman's Crossing en Emsbach (apuesta, 18 dic 2026, Claude, v0.9.10; plan en [records-impl.md](records-impl.md#tallymans-crossing-en-emsbach)):** especificación `M.tallymans_valley` en `ruins.lua`, la misma en el Valle y en el patio de pruebas. Se pone al cargar como acto II versión 5 (`scripts/act2/init.lua`, `place_tallymans`); en una partida vieja, solo si no hay nada del jugador en sus pasillos (si lo hay, no se pone y se apunta en el registro). Medido en el juego: bajo la línea de paso la tierra va de y ≈ 846 a ≈ 1033, con mar profundo al norte de y ≈ 813–818; la línea de paso empieza por eso en −79 (y = 821) y no en −99, con un terraplén sobre la ensenada, y los trenes de paso salen en −55. La línea de la báscula (y = 901, x 1391–1621) va de canal a canal con terraplenes cortos en sus orillas y no cierra ninguno.
  - **Pasillos `dry`** (motor): `{{-3, -81}, {5, 123}}` (línea de paso y tramo de recompensa) y `{{-131, -3}, {103, 5}}` (línea de la báscula). El motor solo seca agua y despeja entidades dentro de ellos (y en 3 casillas alrededor de la caseta, que queda fuera, en (1500, 878)), y solo cuenta como palanca una señal dentro de ellos: Marrow Bank (acto III) y las señales del jugador junto a la vía no gastan palancas. Sin `dry`, todo sigue igual (Hollow Cross).
  - **La caseta** dice además «Admits: Rail signal, Rail chain signal.» y, mientras no se puedan fabricar, «Rail signal comes with Automated rail transportation (research).» Nunca dice cuál cambiar.
  - **Pistas** xT1 (10 min) y xT2 (20 min) desde que el jugador la encuentra (a menos de 60 casillas) o, si no la ha encontrado, desde que despierta Hollow Cross, y solo con Automated rail transportation investigada (sin señales no se puede resolver: investigar no es estar atascado, regla de [acto3.md](acto3.md)). **Apuesta (18 dic 2026, Claude, v0.9.10):** 10 y 20 min, como todas las pistas desde v0.9.6, y no 20 y 40 como decía el plan; xT1 la marca en el mapa, y las dos se quitan de la cola si despierta antes. m18 (al entrar en Emsbach) y xB (puente rehecho) también la marcan.
  - **Recompensa:** el tramo al sur (y 1003–1019) con un tope de muro de piedra, «Track restored», «To the coast» en el extremo este de la báscula, xS2, y las dos líneas pasan a ser vía del jugador (raíles y señales fijas se pueden desmontar). La báscula que cuenta el carbón para los récords llega con los récords (placas `coal-2` y `rail-1`, [records-impl.md](records-impl.md)).
  - **Meta del acto II** entre el puente y el pozo Maestro ([prototipo.md](prototipo.md)).
- Radio: m19/m20 del guion; xS2–xS4 son mensajes propuestos por Claude (**apuesta**).
- **Lo que dice la caseta (apuesta, 17 dic 2026, Claude, v0.9.8, tras la cuarta ronda de partidas a ciegas):** al pasar el ratón por la caseta de señales, qué pasa ahora (sin prueba aún, prueba en marcha con los trenes que han pasado, o despierta), la última prueba fallida con las palabras del jugador y las palancas en uso: «Last failed test (run 3): Company train 2 (in from the east) and Company train 1 (northbound main) met at the junction where the line from the east joins the northbound main, by the overturned wagon. Levers in use: 2 of 3.» Los trenes se nombran como los rotula la ruina (cada tren fantasma lleva «Company train N · su ruta»); el sitio es el lugar con nombre más cercano de la ruina (`places` en cada especificación: la unión, el puente, la rampa, el desvío, los extremos…). Para esperas: «waited more than 60 s …» o «… to come in …: the track ahead stayed taken»; para bloqueos: «the line locked solid, with … stuck …». Nunca dice qué señal poner. En la partida, un veterano resolvió Hollow Cross quitando las dos señales del puente sin saber por qué; la caseta solo decía que cada señal ocupa una palanca.
- **Fallar no es un error (v0.9.8):** cada prueba fallida se escribía en el registro del juego, y el arnés de juego a ciegas lo enseñaba como «Game errors» en todos los turnos. El motor ya solo lo escribe con `engine.debug` (escenarios de depuración y prueba de señales) o `storage.sig.debug`. Las pruebas corren solo con un jugador a menos de 140 casillas del centro de la ruina; una prueba en marcha se para sin más si nadie queda a menos de 180, y vuelve a empezar al acercarse.
- **Letreros (apuesta, 19 dic 2026, Claude, v0.14.5):** el nombre de cada caseta va en un letrero de la Compañía, y sale en el mapa. Cada señal de la Compañía lleva al lado una chapa con su número (cuarta pasada; antes, con Alt, el icono del número suelto encima; antes aún, «Lever 1…4» en letras); una señal de más parpadea con el icono de aviso (antes «✕»). Junto a la caseta, el marco de palancas (`toc-prop-leverframe-N`, con una palanca roja echada por cada señal que sostiene, atrás las libres) y una lámpara de hierro (`toc-prop-lamp`), objetos de Blender desde la cuarta pasada (antes rayas y un círculo dibujados), con su cristal: gris sin prueba, ámbar con una prueba en marcha, roja si la última falló, verde despierta (tercera pasada, 19 dic 2026: antes un letrero con la lectura «Levers in use: 3 of 4 · Waiting for the Company timetable»; las palabras siguen al pasar el ratón por la caseta). El tren parado de una historia es opaco y oxidado (antes transparente como los fantasmas). Las pistas de Tallyman's son placas de bronce de dos postes: su título con Alt, la pista al pasar el ratón. «Track restored», «To the coast», la báscula, el cargadero y las pistas de Tallyman's son letreros. Ver [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145).
- Geometría de vías medida en el juego: [rail-geometry-2.1.md](rail-geometry-2.1.md).
- Pruebas: `python3 -m tools.factorio.e2e_signals` ([herramientas.md](herramientas.md)); desde v0.14.9 comprueba el trazado de Hollow Cross (elevado con Space Age; `--vanilla`, sin él, a nivel) y que en el registro no hay ninguna pieza sin poner; `e2e_vanilla` construye el Valle sin Space Age, comprueba Hollow Cross a nivel (sin errores, sin agua, señales en la vía), la hace fallar y la despierta con la solución, despierta las ruinas de los actos I a IV y busca «could not place» en el registro; desde v0.9.8 comprueba también que cada caseta cuenta su prueba fallida (trenes, sitio y palancas); desde v0.9.10, que Tallyman's dice qué señales admite y que una señal fuera de sus pasillos no gasta palanca. `e2e_act2` comprueba Tallyman's en Emsbach: los 207 raíles, ninguno sobre agua, nada sobre el puente, los apeaderos ni las menas de Emsbach, las pistas, que falla, que la solución la despierta y la recompensa.

## Pendiente

- Hecho en v0.9.10: Tallyman's Crossing en Emsbach (arriba, «En el código»).
- **Apuesta (17 dic 2026, Claude, integración):** Halfway Loop es la vía única de la costa de Saltmouth, acortada, origen (1894, 852) ([acto3.md](acto3.md#ruina-3-halfway-loop-ruina-de-señales-4)); Longwall Crossing sale del arco y pasa a la reserva de cruces sin señalizar.
- **Apuesta (18 dic 2026, Claude, v0.11.0):** Halfway Loop acortada en `geo.halfway_loop_spec`, en el patio y en la costa: línea de −199 a 199, `W_JOIN = −161`, `E_SWITCH = 141`, señales fijas en ±165, señales de la Compañía en −89 (los dos sentidos), trenes fantasma desde ±181, `area` ±170 × ±40, `footprint` y `dry` −205..205 × −9..7. Falla como la dejó la Compañía y despierta con la solución de siempre (`e2e_signals` 7/7). En la costa se construye dormida (campo `held`) hasta que se abre el acto III ([acto3.md](acto3.md#la-entrada-en-el-juego-v0110)).

- Nombres definitivos (todos provisionales).
- ~~Que Jorge confirme las ruinas 3 y 4, y dónde van en el mapa.~~ Se quedan como están en el mod: **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).
- 2 cruces sin señalizar como misión secundaria (acto II).
- En 2.1 las señales vienen con `automated-rail-transportation`; `rail-signals` ya no existe y el patio de pruebas la pide en vano.
