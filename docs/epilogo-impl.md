# Epílogo orbital: plan de implementación

Cómo se construye en Factorio 2.1 con Space Age el epílogo que ya está cerrado en [epilogo.md](epilogo.md): la vieja plataforma de lanzamiento, Upcast Station, lo que se hace en órbita, los dos finales, la pantalla de victoria, las postales, la llave de los planetas y qué pasa con los récords y los pueblos después.

**Apuesta (17 dic 2026, Claude, epilogo-impl.md):** todo lo que hay en esta página. Jorge delegó estas decisiones el 17 dic 2026 («I trust your design decisions»). El diseño de [epilogo.md](epilogo.md) (los 7 pasos, los dos finales, Morwen en la estación, asteroides pequeños y medianos, sin créditos) está **decidido** y aquí no se toca: esta página solo dice cómo se hace. Donde hace falta un dato del juego, se ha leído de `data/` de Factorio 2.1.25 (rutas al final).

Lo que aprendimos en las partidas de prueba del 17 dic y se aplica aquí en cada paso:

- Cada ruina se lee al pasar el ratón: qué entra, qué sale, y el hueco dice que falta algo (sin nombrar la pieza).
- Cada paso tiene una meta visible: la línea de metas del epílogo, una marca en el mapa o la radio. Nunca solo la radio ([investigación](#fuentes): el canal de historia no lleva nada imprescindible).
- Si algo depende de una investigación, se dice ahí mismo.
- Las pistas no llegan cuando el jugador ya se ha rendido.

## En el juego (v0.14.4)

**Apuesta (19 dic 2026, Claude, tras la duodécima ronda de partidas a ciegas, [pruebas-a-ciegas.md](proceso/pruebas-a-ciegas.md#ronda-12-un-jugador-típico-desde-el-mando-del-horno-hasta-nauvis-v0143)).** Un jugador típico llegó a Nauvis con «Give it to the villages» en 17 min de juego (diversión 8/10). Lo que cambia en el epílogo:

- **El hueco del combustible y la máquina equivocada.** La receta de la Compañía es la del juego base: en Factorio 2.1 con Space Age, `rocket-fuel` (petróleo ligero + combustible sólido) es de la categoría `crafting-with-fluid` (máquina de ensamblaje 2 y 3) y `organic` (biocámara); nunca de la planta química (`data/base/prototypes/recipe.lua`, `data/space-age/base-data-updates.lua`). El hueco ya acepta lo que un jugador del juego base construiría, así que la receta no se toca. Lo que cambia: una máquina de 3 × 3 puesta en el hueco que no puede hacer el producto (una planta química en el de la plataforma, rondas 10 y 12) se pone en rojo y dice, al pasar el ratón y en un texto flotante, lo mismo que la receta del juego: «This machine can't make [item=rocket-fuel] rocket fuel. Its recipe is made in: assembling machine 2, assembling machine 3, biochamber.» (`lib.gap_wrong`, `toc-hover.gap-wrong`; la lista sale de los prototipos, `lib.machines_for`). Igual en el hueco del oxidante de Upcast. La regla de no nombrar la pieza se mantiene antes de probar: el hueco sigue diciendo solo qué entra y qué sale ([acto4.md](acto4.md#tras-la-duodécima-ronda-v0144)).
- **La ventana del horno** dice en las dos vistas (elegir y confirmar), con Space Age: «Either way, the old launch pad's rocket and Upcast, the station upstairs, stay yours.» El jugador típico dudó si «Give it to the villages» le cortaba el final.
- **La última frase de Morwen depende de las respuestas** (`victory.last_word`): con 4 o más silencios, e9q («You never said much…») solo si no contestó las dos últimas preguntas; si contestó la 5 (en el horno) y la 6 (a bordo), **e9r**: «You didn't say much on the way here. You said it when it counted, at the end. That's how the Valley talks too.» Con menos de 4 silencios, nada. Por qué salía e9q en la ronda 12 aunque la 0.14.3 ya contaba solo preguntas hechas: el capítulo `act4-control` deja la 4 sin contestar (el libro lo abre el guion) y las tres de los actos II y III las hizo la radio del guion sin respuesta; eran cuatro silencios de verdad para el contador, y el jugador acababa de contestar la 5 y la 6.
- **El ratón por un propulsor antes de E5 cuenta** (`epilogue.on_selected` desde la llegada, no desde E5): en la ronda 12 el primer paso del ratón llegó entre E4 y E5 y se perdía, y «Find out why the thrusters are dead» esperaba a un segundo. Se recuerda (`thruster_seen`) y E6 sale en cuanto E5 se ha oído y la pregunta 6 tiene respuesta o su minuto (`e6_due`). E6 ya no puede salir antes de que E5 llegue a sonar.
- **La pantalla de victoria** se comprobó en los dos finales: `set_win_ending_info` y `set_game_state` se llaman y devuelven bien (`storage.epilogue.screen_ok`, en `/toc-status` y en `e2e_epilogue`). Lo que el jugador típico echó de menos era del arnés: no la contaba. Ahora el mod guarda sus textos (`screen_info`) y el arnés los enseña el turno en que sale ([herramientas.md](herramientas.md)).

## En el juego (v0.14.3)

**Apuesta (19 dic 2026, Claude, tras la undécima ronda de partidas a ciegas, [pruebas-a-ciegas.md](proceso/pruebas-a-ciegas.md#ronda-11-un-veterano-desde-el-mando-del-horno-hasta-nauvis-v0141)).** Un veterano llegó a Nauvis con «Finish the work» (14 de 14 metas, diversión 7/10). Lo que cambia en el epílogo:

- **La patente de combustible de cohete en la oficina de dibujo de la plataforma** (roja y verde, 50 × 15 s, sin corriente), que la decisión abre; la meta `ep-fuel` dice dónde está y qué cuesta. Rocket fuel del juego base sigue valiendo. Detalle en [acto4.md](acto4.md#tras-la-undécima-ronda-v0143).
- **Qué llevar arriba** (`ep-packing`, en `ep-rocket` hasta llegar a Upcast): «up there the thrusters are missing a machine of the Company's, a 3 × 3 one that works with fluids; the station has the water, the ore and the power for it. Bring one or two of yours. It is not a one-way trip: …"Drop to a planet" brings you back down by the pad, and the pad keeps rockets ready to go up again.» La regla de no nombrar la máquina del hueco se mantiene: se dice su tamaño y que trabaja con fluidos (una máquina de ensamblaje 2 también lo es, así que no regala la respuesta), y que el viaje tiene vuelta, que era lo que hacía llevar de todo «por si acaso».
- **Cada pregunta tiene al menos un minuto** antes de que su reacción tome el silencio por respuesta (`ask.ready`): la 4 se cerraba al segundo si m37 llegaba con el horno ya encendido. La 6 tampoco se decide al pasar el ratón por un propulsor nada más oír E5: se recuerda y E6 llega cuando la pregunta cumple su minuto.
- **«You never said much» (e9q)** cuenta solo las preguntas que la radio llegó a hacer (`victory.silences`). Con la 4 cerrada al segundo, el veterano tenía cuatro silencios: las tres que el guion del capítulo dejó sin contestar y esa.
- **Un solo reloj.** La placa «First ship to Nauvis», su línea en el chat, el Ledger y la viñeta de la pantalla de victoria usan el tiempo del mapa (`game.tick`), el mismo que el chat y los récords. Hasta ahora usaban `game.ticks_played`, que también cuenta los ticks con el juego parado por un guion o un servidor: en la partida del capítulo decía 3:26 con el reloj en 3:08:45. En una partida normal los dos coinciden.
- **E7 con «Finish the work»** dice «A hundred and seventy tiles to go, and every one on the Company's drawing.» (decía «Eleven hundred tiles», el tamaño de toda la estación, y se leía como el del plano).

## En el juego (v0.14.1)

**Apuesta (19 dic 2026, Claude, tras la décima ronda de partidas a ciegas, [pruebas-a-ciegas.md](proceso/pruebas-a-ciegas.md#ronda-10-un-veterano-en-el-acto-iv-y-el-epílogo-v0140)).** Un veterano eligió «Finish the work», subió con 394 de acero y supo arriba que el plano pedía 170 baldosas (20 de acero y 20 de cable cada una: unos 3.200 de acero). No tenía cómo bajar. Lo que cambia:

- **Cohetes de suministro.** Con «Finish the work», desde que sale el plano (E7) la vieja plataforma manda el cimiento en cohetes de la propia Compañía: 50 baldosas al centro de Upcast cada 2 min, la primera al minuto, hasta que lo puesto y lo que hay en el centro cubren las 170. No hace falta nadie abajo, ni que la línea del horno siga andando: es el acero del horno que va a la estación. Llega al centro directamente (`endings.send_supply`, `storage.epilogue.supply`), con una línea en el chat. Los 12 paneles y las 4 torretas los sube el jugador. La meta `ep-finish` dice cuánto se ha mandado y cuándo llega el siguiente. El plano no se abarata. Una partida de 0.14.0 que ya estaba con el plano oye el plan una vez al cargar (`supply-plan`) y recibe el primer cohete enseguida (probado en la revisión con partidas de 0.14.0 antes y después de la decisión y con el plano a medias).
- **Antes del lanzamiento.** Con «Finish the work», `ep-fuel` y `ep-rocket` dicen qué pide el plano (`ep-drawing-cost`): las 170 baldosas, los 12 paneles y las 4 torretas, y que el cimiento lo sube la Compañía. Al salir el plano, el chat lo repite (`supply-plan`).
- **Bajar y volver.** Bajar al Valle es el «Drop to a planet» del propio juego (vista remota, lista de superficies; `LuaPlayer.land_on_planet`), con Upcast parada en la órbita del Valle, que es como se queda hasta acabar su obra. La meta `ep-finish` lo dice (`ep-way-down`); con el jugador abajo, en el Valle, dice en su lugar cómo volver (`ep-way-up`) y la flecha señala el silo (revisión de v0.14.1). La cápsula del jugador baja junto a la vieja plataforma (`endings.steer_pod`: el juego no avisa de esa cápsula, así que se guía al cambiar de superficie y cada segundo; sin guiar caía a unas 250 casillas, entre árboles). Para volver, un cohete de la vieja plataforma: rellena sus tolvas, su tanque y su depósito tras cada lanzamiento hasta 6 cohetes, con los dos finales ([acto4.md](acto4.md#tras-la-décima-ronda-v0141)). En el arnés, `land`.
- **El hueco del oxidante** dice qué salía: «[fluid=thruster-oxidizer] thruster oxidizer».
- **Pruebas:** `e2e_epilogue` comprueba que llega un cohete de suministro y que la meta lo dice con el camino de bajada; el arnés, `land` sobre el capítulo `epilogue`.

## En el juego (v0.14.0)

**Apuesta (19 dic 2026, Claude, tramo 15 de [prototipo.md](prototipo.md)).** El arco entero se juega en `e2e_playthrough` con los dos finales, del acto I a la victoria. Lo que salió al jugar el final de los pueblos con cinco pueblos con gente:

- **Cápsulas que esperan escotilla.** El centro de mando de Space Age solo suelta tres cápsulas a la vez. Con cinco pueblos, la cuarta y la quinta decían «There is nothing to drop now.», que no era verdad. Ahora la cápsula se acepta igual: si todas las escotillas están ocupadas, guarda sus dos piezas en el centro de mando, la fila dice «Waiting for a hatch» y el chat «All the hub's hatches are busy: the pod to … goes down as soon as one is free.». Baja sola en cuanto llega una de las otras (`launch_queued` en `endings.tick`, la más antigua primero). Los botones cuentan las piezas ya apartadas.

## En el juego (v0.13.1)

**Apuesta (19 dic 2026, Claude, tramo 14 de [prototipo.md](prototipo.md)).** Los pasos 6 a 8 y «Después del final» están en el juego desde v0.13.1 (`scripts/epilogue/endings.lua`, `scripts/epilogue/victory.lua`, `scripts/epilogue/postcards.lua`, más `upcast.lua`, `init.lua`, `data-epilogue.lua` y `layout-epilogue.lua`). Donde no coincide con los pasos de abajo, manda esta sección (y la de v0.13.0 para los pasos 1–5).

- **Upcast completa:** 4 rompe-rocas de la Compañía (`toc-rock-breaker`, una torreta ametralladora con 100 cargadores, en la proa (±4, −17) y la popa (±7, 13)) y 10 armazones de ala (`toc-wing-frame`, 4 × 4) en x = ±13 y ±18 (las posiciones del plano de abajo se pisaban). Las partidas de 0.13.0 los reciben al cargar (`setup` del epílogo versión 2). Sigue sin cinta de la trituradora: el agua y la mena de la Compañía se rellenan hasta Nauvis, no solo hasta despertar.
- **Al despertar** salta **E7** (e7f o e7v; una partida sin final, e1s, va por los pueblos) y empieza la obra.
- **«Finish the work»:** el plano como fantasmas en las puntas de las alas: 170 baldosas (x −26..−21 y 21..26, y −8..9), 12 paneles (columnas ±24,5 y ±21,5, filas −6,5, −0,5 y 5,5) y 4 torretas (±25, ±3). Cada 10 s vuelven los que falten. Los armazones siguen cerrados y los planos propios siguen prohibidos hasta Nauvis (el texto dice «The Company's drawing only»). La meta `ep-finish` cuenta baldosas, paneles y torretas. Las 4 torretas del plano guardan las puntas de las alas, donde no llegan las rompe-rocas: la Compañía las tiene con 50 cargadores hasta Nauvis (sin ellas, y con el triple de rocas medianas, en la prueba con jugador las rocas se llevaron 31 baldosas, 4 paneles y una torreta).
- **«Give it to the villages»:** los armazones se pueden desmontar (marcar para deconstruir: el centro de mando los guarda como `toc-wing-section`). Junto a la ventana del centro de mando sale **«Drop to the villages»**: una fila por pueblo con gente (`V.lived`), en el orden de Morwen (Saint Orrin, Grindle Row, Low Kessick, Marrow Bank, Ebbwater, Thornfell), con su etapa y un botón. Una cápsula lleva 2 piezas y cae justo en el punto del pueblo; al llegar se quita la caja de la cápsula, el pueblo levanta una `toc-wing-hall` y sube una etapa (ya en la última: 500 de Confianza). Hacen falta tantas cápsulas como pueblos con gente, hasta 5. Tras la última, baja sola la cápsula de Morwen a Saint Orrin: el relé 7 queda vacío y la radio dice «LIVE · Saint Orrin harbour». Los planos propios valen en Upcast desde que despierta.
- **No sale** hasta acabar: mientras tanto el script la pausa y, si el horario ya la sacó, la vuelve a poner en la órbita del Valle. La meta dice «Upcast won't leave the Valley until its work is done.»
- **La salida:** con la obra hecha, Upcast se despausa; con un horario a Nauvis sale (`on_space_platform_changed_state`): **E8**. La meta cuenta los km que faltan. La ruta `toc-valley-nauvis` mide 6.000 km, con trozos de roca de Nauvis y rocas medianas a la mitad del camino (la mitad del pico de Nauvis–Vulcano); las rompe-rocas gastan cargadores. En la prueba, unos 2 min y medio de vuelo y el centro de mando entero; el plano llega casi siempre entero, pero una roca aún puede llevarse un panel o una torreta (en la revisión, una prueba de cada cuatro perdió un panel; Space Age como siempre: el centro de mando repone lo que tenga de sobra), y las pruebas lo admiten. A un cuarto del pico hubo vuelos sin una sola roca para las rompe-rocas.
- **La llegada:** al pararse en Nauvis, **E9** y **e9q** si calló en 4 o más de las 6 preguntas; la llave de planetas (Vulcano, Fulgora y Gleba); la placa `toc-plate-first-ship` junto al centro de mando; el centro de mando se puede romper; los armazones se pueden desmontar en los dos finales; la radio solo acepta postales (una pregunta aún abierta se cierra sin reacción ni aviso y cuenta como silencio); la línea del Ledger («First ship to Nauvis: h:mm of play · el final»). **3 s después** (para que E9 se lea antes), la pantalla de victoria con `can_continue`: título, mensaje y cifras de la tabla de abajo, imagen `graphics/gui/ending-finish.png` o `ending-villages.png`.
- **Nauvis tranquilo:** `peaceful_mode`, sin enemigos nuevos y sin los que hubiera, desde `epilogue.start`; cada superficie de planeta nueva nace en `peaceful_mode`.
- **Postales:** P1 al pisar otro planeta, P2 con 1.000 entregas más a los pueblos desde la victoria, P3 10 h después de P2, al menos 2 h entre dos. Cada postal lleva su imagen en la ventana de la radio (`graphics/gui/postcard-<n><f|v>.png`, 380 × 220), compuesta por `tools/factorio/postcards.py` a partir de capturas del juego (Upcast en órbita, el cargadero de Staithe, Cwm Doran, la radio a bordo, la calzada de Thornfell), sin imágenes hechas de la nada.
- **Metas:** tras `ep-oxidiser`, `ep-finish` o `ep-villages` (la del otro final no sale), `ep-schedule` y `ep-flight`; al ganar, la lista acaba en «Free play».
- **Pruebas:** `e2e_epilogue` (los dos finales en órbita, el vuelo, la victoria, las postales, la partida de 0.13.0) y el final «Finish the work» en `e2e_playthrough` (el plano con sus piezas al centro de mando, el horario, Nauvis y la pantalla).

## En el juego (v0.13.0)

**Apuesta (19 dic 2026, Claude, tramo 13 de [prototipo.md](prototipo.md)).** Los pasos 1 a 5, hasta Upcast despierta, están en el juego desde v0.13.0 (`scripts/epilogue/init.lua`, `scripts/epilogue/upcast.lua`, `scripts/act4/pad.lua`, `data-epilogue.lua`, `layout-epilogue.lua`, `locale/*/epilogue.cfg`). La plataforma de lanzamiento está en [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130). Donde no coincide con los pasos de abajo, manda esta sección. Los pasos 6 a 8 (los finales en órbita, el vuelo, la victoria y las postales) están desde v0.13.1 (sección de arriba).

- **Solo con Space Age.** `data-epilogue.lua` va en `data-final-fixes.lua` (después de los cambios de Space Age al silo) y no hace nada sin Space Age. Sin él, el epílogo no empieza (`epilogue.available()`).
- **Datos:** el Valle deja de estar oculto (una plataforma no puede orbitar un planeta oculto; sigue bloqueado fuera del escenario); la plataforma `toc-old-launch-pad` con su receta oculta; los huecos `toc-gap-fuel` y `toc-gap-oxidiser` con su texto; la corriente de la plataforma `toc-pad-power`; `toc-relay-seven` (el puesto de Morwen, un cofre de 3 × 3 cerrado); `toc-upcast-boarding` (oculta, `unlock-travel-to-space-platforms`); y la patente `toc-upcast-propellant` («Recovered from Upcast Station»: thruster fuel, thruster oxidizer e ice melting). La tolva y el insertador de la Compañía valen también en el espacio. La ruta del Valle a Nauvis llega con el vuelo (tramo 14).
- **`epilogue.start(ending)`** (desde la decisión; en una partida sin horno, sin final): guarda `storage.epilogue`; construye la plataforma si faltaba; `set_no_victory`; crea Upcast; remueve la plataforma; encola **e1f**, **e1v** o **e1s** (nueva, para la partida sin horno: «Number One's done with, one way or another. The launch pad's behind the furnace house.»), urgentes, que la marcan en el mapa. Nauvis sin enemigos queda para el tramo 14, cuando se vuela allí.
- **Upcast** se crea en la decisión, en pausa y con el centro de mando indestructible, con 930 baldosas (las puntas de las alas, para el tramo 14) y, dormidos: el puesto de Morwen en (8,5; −1,5), 12 paneles (filas y = −10,5 y −6,5), 6 postes, el tanque de agua (−6,5; −1,5) con 20.000 y su tubo a las dos entradas norte del hueco, la tolva de mena (−9, 4) con 400 y su insertador de la Compañía, el hueco (−5,5; 3,5), el tubo del oxidante desde las dos salidas del hueco a la entrada oeste del propulsor de babor y a la este del de estribor, el tanque de combustible (6,5; 6,5) con 20.000 de thruster fuel y su tubo (el combustible pasa por el propulsor de estribor y sigue al de babor), los propulsores en (−3; 11,5) y (3; 11,5) («No oxidiser since the Company left.»), el recolector (−0,5; −17,5) y la trituradora. El recolector tiene su fila delantera sobre el vacío, como pide Space Age: una fila más adentro dice «no path» y daba una alerta en el suelo antes de subir (arreglado en la revisión). Sin cinta de la trituradora, sin rompe-rocas y sin armazones de ala (tramo 14). Cada pieza dice qué entra y qué sale al pasar el ratón; el hueco dice «Something stood here. In: water (pipe, north), iron ore (inserter, west). Out: to the thrusters (pipe, south).».
- **E2/xE2** a los 10 y 20 min, no a los 20 y 40 (ver [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130)).
- **El lanzamiento:** **E3** salta en `on_rocket_launch_ordered` (cambio del spike) si lo ordena un jugador o la cápsula lleva pasajero. `/toc-board` es la salida si montar con Intro no sube al jugador.
- **Llegada:** `on_player_changed_surface` con el personaje (`physical_surface`, no la vista remota) en Upcast: **E4**, la radio pasa a «RELAY 7 · ● LIVE · Upcast Station» (`lib.set_where`), las patentes `space-platform` y `toc-upcast-propellant` con su nota («Everything here is built by the hub from what is in it.») y la llave de planetas visible. **E5** (pregunta 6, «Tell me.» / «You don't owe me that.») a los 10 s de oír E4. **E6** (`e6a`, `e6b` o `e6c`: la reacción y la pista en un mensaje) la primera vez que el jugador pasa el ratón por un propulsor después de E5, o 3 min después de E5. **xU1/xU2** a los 10 y 20 min de E6 si Upcast sigue dormida.
- **A bordo** el jugador está en el centro de mando (vista remota) y su personaje espera dentro; todo se construye como fantasma que el centro de mando levanta con lo que tiene. La meta `ep-oxidiser` lo dice («On a platform the hub builds everything from what is in the hub: put what you want built into it, then place it.»). A los 5 min de E6 su flecha va al hueco con «The marked spot is what's missing. Hover it.»; la línea del plan para pedir cosas desde el centro de mando no está.
- **Planos prohibidos** en Upcast mientras es ruina: un fantasma puesto con un plano en el cursor se quita y sale «Upcast is still the Company's: one piece at a time, no blueprints, until it wakes.» Las piezas sueltas sí.
- **El hueco:** una planta química (o cualquier máquina de ensamblaje) a menos de 0,6 del centro remueve el agua, el insertador de la mena, los paneles y la tubería; quitarla los duerme otra vez. Despierta tras **60 s seguidos** con al menos **10 ciclos** en los últimos 60 s y agua en el tanque. Al despertar: sirena, color, el recolector y la trituradora encendidos, los propulsores con oxidante, el agua y la mena dejan de rellenarse, y una nota dice que lo que hace la estación después es la próxima versión. Sin E7 todavía.
- **Metas** (capítulo del acto IV, tras `a4-control`): `ep-pad`, `ep-fuel`, `ep-rocket`, `ep-thrusters` (hecha con E6) y `ep-oxidiser` (con «Running: N of 60 s · cycles in the last minute: N (it needs 10)»). La flecha y la marca de las dos últimas van en la superficie de Upcast (`guide.point` con `target.surface`); a bordo no hay flecha, solo marca.
- **Partidas viejas:** el `setup` del epílogo (versión 1) arranca el epílogo en las partidas decididas con 0.12.2.
- **Depuración:** `/toc-epilogue`, `/toc-wake launchpad|upcast`, `/toc-goto launchpad|padgap|upcast`.
- **Pruebas:** `e2e_epilogue` (22 comprobaciones, sin jugador) y `e2e_playthrough` (con jugador: subir, llegar, E4, E5, la pregunta 6 contestada con su botón, E6 al pasar el ratón por un propulsor, el plano rechazado, la planta al centro de mando y puesta en el hueco, Upcast despierta).

## Resumen en una tabla

| Paso | Hora | Dónde | Qué hace el jugador | Qué lo lleva allí | Radio |
| --- | --- | --- | --- | --- | --- |
| 1 | ~30:10 | Horno alto (acto IV) | Decide el final | Página del acto IV | e1f / e1v |
| 2 | 30:10–32:00 | Old Launch Pad ([acto4.md](acto4.md#última-ruina-la-vieja-plataforma-de-lanzamiento)) | Rellena el hueco de la casa del combustible; la plataforma despierta y monta el cohete | E1 revela y marca la plataforma; meta 1 | E2 (20 min), xE2 (40 min) |
| 3 | 32:00 | Old Launch Pad | Sube en el cohete con lo que quiera llevar | Meta 2 | E3 |
| 4 | 33:00 | Upcast, centro de mando | Conoce a Morwen; pregunta 6 | Llegar a bordo | E4, E5 |
| 5 | 33:30 | Upcast, popa | Lee los propulsores muertos y la línea de oxidante; pone la planta que falta | Meta 3, flecha y marca | E6a/b/c, xU1 (10 min), xU2 (20 min) |
| 6 | 34:30 | Upcast, alas | La obra (rellenar el plano) o el reparto (bajar las alas en cápsulas) | Meta 4 con contador | E7f / E7v |
| 7 | 35:30 | Upcast, centro de mando | Programa la salida a Nauvis | Meta 5 | E8f / E8v |
| 8 | 36:00 | Órbita de Nauvis | Victoria, placa, llave de planetas; sigue jugando | Llegada | E9f / E9v (+ coletilla) |
| Después | — | Cualquier planeta | Space Age normal | — | P1–P3 |

## Piezas del juego que se usan

Leído de `space-age/` y `base/` de 2.1.25:

- **Silo:** en Space Age el `rocket-silo` necesita 50 piezas de cohete; cada pieza es 1 procesador + 1 estructura de baja densidad + 1 combustible de cohete. Lanza a plataformas (`launch_to_space_platforms`). El combustible de cohete es `crafting-with-fluid` (10 combustible sólido + 10 petróleo ligero, 15 s).
- **Plataforma:** `LuaForce.create_space_platform{name, planet, starter_pack}` y `LuaSpacePlatform.apply_starter_pack()`. Las baldosas son `space-platform-foundation` (20 kg, 50 por cohete de 1.000 kg).
- **Propulsores:** el `thruster` pide `thruster-fuel` y `thruster-oxidizer` por tuberías y quiere vacío detrás (≈ 88 casillas). `thruster-oxidizer` = 2 mena de hierro + 10 agua → 75, 2 s, planta química, solo con gravedad 0. Las recetas vienen con `space-platform-thruster` (500 de ciencia espacial).
- **Tecnologías con disparador:** `space-platform` se completa al crear una plataforma (`create-space-platform`); `space-science-pack`, al construir un `asteroid-collector`. Los `planet-discovery-*` traen el modificador `unlock-travel-to-space-platforms`.
- **Victoria del juego base:** el modo libre carga `space-finish-script` (gana al llegar a `solar-system-edge`; interfaz remota `space_finish_script.set_no_victory`) y vuelve a poner su propio texto de victoria (`game.set_win_ending_info`) en cada `on_configuration_changed`.
- **Rutas:** `space-connection` con `length` y `asteroid_spawn_definitions` (las del juego base miden 15.000 km).

## Datos nuevos (data stage)

Archivo nuevo `data-epilogue.lua`, cargado desde `data.lua` solo si está `space-age`.

| Prototipo | Qué es |
| --- | --- |
| Planeta `toc-valley` | Deja de ser `hidden` (una plataforma no puede orbitar ni salir de un planeta oculto). Sigue sin aparecer en partidas normales porque ninguna tecnología lo desbloquea; el escenario llama a `force.unlock_space_location("toc-valley")` al empezar. Icono y `starmap_icon` propios |
| `space-connection` `toc-valley-nauvis` | Valle → Nauvis, **6.000 km** (unos 2 min de vuelo con los dos propulsores). Asteroides: trozos de Nauvis en todo el tramo, medianos al 50 % de `nauvis_vulcanus` en el centro, ni grandes ni enormes |
| `toc-rock-breaker` | Copia de `gun-turret` con nombre y descripción propios («Company turret. Breaks rocks on the run, if you feed it.»); se mina como `gun-turret` |
| `toc-gap-<an>x<al>` | Placa de hueco común a todas las ruinas (actos I, III, IV y epílogo; hoy no existe, los huecos del acto I son un rectángulo dibujado): `simple-entity-with-owner` seleccionable, sin colisión (`collision_mask = {layers = {}}`) y con `selection_priority` baja, para que lo que se construya encima se seleccione antes. Una variante por tamaño (`toc-gap-3x3`, `toc-gap-2x1` para la casa de bombas). Su descripción dice qué entra y qué sale; la pone cada ruina |
| `toc-relay-seven` | El puesto de Morwen en Upcast (3×3): mesa con radio, tetera y libros. Variante `toc-relay-seven-empty` cuando baja |
| `toc-wing-frame` | Armazón de ala a medio hacer (4×4); al minarlo da 1 `toc-wing-section` |
| `toc-wing-section` (objeto) | Pieza de ala para bajar a los pueblos; peso 200 kg (5 por cápsula) |
| `toc-wing-hall` | Sala del pueblo hecha con una pieza de ala (6×4), decorativa |
| `toc-pad-bay` | Tolva de la plataforma (2×2, cofre), tres nombres: `-lds`, `-processor`, `-fuel` |
| `toc-pad-bin` / `toc-upcast-ore-bin` | Cofres de la Compañía (combustible sólido en tierra, mena de hierro en órbita) |
| `toc-plate-first-ship` | Placa de bronce «First ship to Nauvis» (2×1) |
| Patente `toc-upcast-propellant` | «Recovered from Upcast Station»: abre `thruster-fuel`, `thruster-oxidizer` e `ice-melting` (no el propulsor) |
| Tecnología oculta `toc-upcast-boarding` | Solo el efecto `unlock-travel-to-space-platforms`; la marca el script al despertar la plataforma de lanzamiento |

`info.json`: `space-age` pasa de opcional a obligatoria cuando entre el epílogo (decisión 8 del PRD: el Valle es un planeta de Space Age).

## Paso 1: la decisión llega del acto IV

La página del acto IV diseña el horno alto y su mando ([acto4.md](acto4.md#el-mando-del-horno-pregunta-5-y-la-decisión)). **En el juego desde v0.12.2** (apuesta, 19 dic 2026, Claude): `scripts/act4/decision.lua` guarda `storage.act4.ending` y hace los efectos del acto IV (pueblos, horno, llave y placas), pero todavía no llama a `epilogue.start`, que llega con el tramo 13. Ese tramo tiene que arrancar el epílogo también al cargar una partida que ya decidió con v0.12.2. El epílogo solo necesita una llamada, que hace `scripts/act4/decision.lua` al confirmar: `epilogue.start(ending)` con `ending = "finish"` o `"villages"`, que:

1. Guarda `storage.epilogue = {ending, start_tick, step = "pad"}`.
2. Encola e1f o e1v (`urgent`), que revela la plataforma (`reveal = {"launchpad"}`).
3. Crea Upcast en órbita del Valle, en pausa (ver paso 4).
4. Pone `space_finish_script.set_no_victory(true)` (la victoria es la nuestra).
5. En Nauvis: `no_enemies_mode = true` en su `map_gen_settings` y `peaceful_mode` (Jorge juega sin combate; el mapa guardado no lleva chunks de Nauvis, así que se genera ya sin enemigos).
6. Enciende la línea de metas del epílogo (ver [Metas](#la-línea-de-metas)).

## Paso 2: la vieja plataforma de lanzamiento (Old Launch Pad)

Ruina de cierre del acto IV y puerta del epílogo. **Cambio de integración (17 dic 2026, Claude):** esta página y [acto4.md](acto4.md) la diseñaron a la vez de dos formas. Queda una sola, descrita entera en [acto4.md](acto4.md#última-ruina-la-vieja-plataforma-de-lanzamiento): el sitio es el del acto IV, (2420,5; 330,5), detrás de la casa del horno (se quita el provisional (242, −640) que había aquí, que caía al otro lado del mapa), y el acertijo es el de esta página: un silo de Space Age a medio hacer (30 de 50 piezas), con las estructuras y los procesadores de la Compañía en sus tolvas y un hueco en la casa del combustible (entra petróleo ligero y combustible sólido, sale combustible de cohete). El código es `scripts/act4/pad.lua`; el id de sitio, `launchpad`.

Lo que añade el epílogo:

- **Al despertar** se marca `toc-upcast-boarding` (permiso para subir) además de devolver la llave Rocket silo.
- **Con «Finish the work»** la Compañía vuelve a llenar las tolvas de estructuras y procesadores tras cada lanzamiento, hasta **6 cohetes** (lo que cuesta el plano de Upcast). El jugador pone el combustible y la carga. Con «Give it to the villages» no hay relleno.
- **Pistas:** E2 a los 20 min (aprobada) y xE2 a los 40 (nueva). El reloj empieza con la decisión y solo corre con Rocket fuel investigado (desde v0.14.3, o la patente de la Compañía):

> **xE2:** The fuel house by the pad had one machine in it, and it went up on the Company's last shuttle. Oil from the tank, solid fuel from the bin, and out the other side the only thing that ever lifted anything off this Valley.

- **Llave visible.** En `key-list.lua`, `rocket-silo` pasa a `ruin = "launchpad"`; en `control.lua`, `keys.finders.launchpad` se cumple al tomar la decisión. La llave aparece con «Wake the Old Launch Pad».

## Paso 3: el lanzamiento

- Con el cohete listo, la meta dice: «Board the rocket at the pad. Whatever you carry and whatever you load into the rocket goes up with you.» Upcast es la única plataforma en órbita, así que el silo la ofrece como destino.
- El jugador sube con el mecanismo del juego base de Space Age (montar en el cohete desde el silo). `toc-upcast-boarding` le da el permiso sin investigar ningún planeta.
- E3 (`urgent`) cuando un cohete sale con el jugador dentro: en `on_cargo_pod_started_ascending`, si la cápsula lleva pasajero.
- No hace falta llevar nada concreto. Si al jugador le falta algo arriba, puede pedirlo desde el centro de mando y el silo lo sube (ver paso 5).

## Paso 4: a bordo de Upcast

### Cómo se crea

En `epilogue.start`: `force.create_space_platform{name = "Upcast Station", planet = "toc-valley", starter_pack = "space-platform-starter-pack"}`, `apply_starter_pack()`, y encima el plano de abajo con `set_tiles` (`space-platform-foundation`) y `create_entity`. Queda `paused = true` y el centro de mando `destructible = false` hasta la victoria (que un asteroide no rompa el final). En la órbita del Valle solo caen trozos (`nauvis`), así que parado no corre peligro.

### Plano de Upcast

Coordenadas de la superficie de la plataforma, centro de mando en (0, 0), proa al norte. Plano de la Compañía: **1.100 baldosas**.

| Zona | Casillas | Baldosas | Al empezar |
| --- | --- | --- | --- |
| Núcleo | x −10..10, y −12..8 | 400 | Puesto |
| Proa | x −5..5, y −18..−12 | 60 | Puesta |
| Popa | x −8..8, y 8..14 | 96 | Puesta (el borde sur es el vacío de los propulsores) |
| Ala de babor | x −26..−10, y −8..9 | 272 | Puestas x −21..−10 (187); faltan x −26..−21 (85) |
| Ala de estribor | x 10..26, y −8..9 | 272 | Puestas x 10..21 (187); faltan x 21..26 (85) |
| **Total** | | **1.100** | **930 puestas, 170 por poner** |

| Pieza | Posición | Estado | Al pasar el ratón |
| --- | --- | --- | --- |
| Centro de mando `space-platform-hub` | (0, 0) | **Funciona** | Juego base |
| Puesto de Morwen `toc-relay-seven` | (8.5, −1.5) | Encendido | «Relay 7. Morwen Hale's post. Valley band, live.» |
| 12 paneles solares | Filas y = −10.5 y −7.5, x = −8.5, −5.5, −2.5, 0.5, 3.5, 6.5 | Dormidos | «Dormant» |
| 4 postes medianos | Uniendo paneles y línea | Dormidos | — |
| Tanque de agua (`storage-tank`) | (−6.5, −1.5), tubería a la entrada norte del hueco | 20.000 de agua; se rellena mientras duerme | Contenido |
| Recolector de asteroides | (0, −16.5), borde de proa | Dormido | «Dormant» |
| Trituradora (`metallic-asteroid-crushing`) + insertadores | (−3, −14) | Dormida | «Dormant» |
| Cinta de la trituradora al cubo de mena | Bajando por x = −9.5 hasta y = 3.5 | Dormida | — |
| `toc-upcast-ore-bin` + insertador al hueco | (−8.5, 3.5) e insertador en (−7.5, 3.5) | 400 mena de hierro; se rellena mientras duerme | Contenido |
| **Hueco: planta de oxidante** `toc-gap-3x3` | Centro (−5.5, 3.5) | Vacío | «Something stood here. In: water (pipe, north), iron ore (inserter, west). Out: to the thrusters' oxidiser (pipe, south).» |
| Tubería de oxidante | De la salida sur del hueco a la entrada de oxidante de los dos propulsores | Vacía | Vacía |
| Tanque de combustible (`storage-tank`) | (7.5, 7.5), tubería a la entrada de combustible de los propulsores | **20.000 de combustible** | Contenido |
| 2 propulsores `thruster` | (−3, 11.5) y (3, 11.5) | Dormidos | Estado propio en rojo: «No oxidiser since the Company left» |
| 4 rompe-rocas `toc-rock-breaker` | Proa (−4, −17), (4, −17); popa (−7, 13), (7, 13) | Dormidos, 100 cargadores cada uno | «Dormant» |
| 10 `toc-wing-frame` | 5 por ala: x = ±17, y = −6, −2.5, 1, 4.5; y x = ±13, y = −1 | Grises | «Wing frame, half built. Company drawing No. 7.» |

Las tuberías se tienden leyendo las conexiones reales de cada prototipo (`fluid_box.pipe_connections` de la planta química y `fuel_fluid_box` / `oxidizer_fluid_box` del propulsor) al construir, no a ojo. `layout-epilogue.lua` guarda las posiciones y una prueba comprueba que nada se pisa.

### Llegada y Morwen

- `on_player_changed_surface` a la superficie de Upcast → E4 (`urgent`) y, 10 s después, E5 (`urgent`, `ask = 6`).
- La ventana de la radio pasa de «LIVE» a «LIVE · Upcast Station».
- Patentes al subir, con su aviso en el chat: `space-platform` (`lib.grant_tech`; su disparador del juego base no salta porque la plataforma no la creó el jugador) y `toc-upcast-propellant`. Con eso la receta del oxidante está abierta: **el acertijo no depende de investigar nada**.
- La llave de planetas se hace visible con «Reach Nauvis with Upcast Station» (`keys.finders.upcast` = el jugador ha estado a bordo).
- Mientras Upcast sea ruina, los planos están prohibidos en ella: en `on_built_entity` / `on_space_platform_built_entity`, un fantasma puesto con un plano en el cursor (`player.is_cursor_blueprint()`) se quita y sale un texto flotante «The Company's drawing only». Lo demás se construye pieza a pieza.

## Paso 5: los propulsores muertos

**Qué ve el jugador.** Combustible lleno, oxidante vacío, propulsores en rojo diciendo por qué, y entre el agua y la mena una placa de hueco que dice qué entra y qué sale. Es la idea nueva que enseña Space Age sin tutorial: una plataforma es una fábrica pequeña que se alimenta del espacio.

**Solución.** Una planta química con `thruster-oxidizer` en el hueco. En una plataforma todo se construye como fantasma y el centro de mando lo levanta con lo que tiene en su inventario, así que la planta tiene que estar arriba: la trajo el jugador o la pide desde el centro de mando y el silo la sube.

**Si no la trajo.** A los 5 min de E6 sin planta en el hueco, la meta añade una línea (mecánica, no de Morwen): «Anything you need can come up by rocket: set a request on the hub, and the pad sends it.» No se puede quedar atascado: la plataforma de lanzamiento sigue funcionando.

**Mensajes.**

- E6 = reacción a la pregunta 6 + la pista del guion, todo en un mensaje: `e6a`, `e6b` o `e6c`. Sale la primera vez que el jugador pasa el ratón por un propulsor (`on_selected_entity_changed`; desde v0.14.4 también si fue antes de E5, desde la llegada) o 3 min después de E5, lo que llegue antes, y nunca antes de que E5 haya sonado ni de que la pregunta 6 tenga respuesta o su minuto.
- Pistas de atasco a los **10 y 20 min** desde E6 (no a los 20 y 40 de la regla común: en órbita no hay nada más que hacer y las pruebas del 17 dic mostraron que una pista tardía llega cuando ya te has rendido). Textos nuevos:

> **xU1:** Tomos liked machines you could see both ends of. This station's one of them, if you look at it long enough. Water on one side, ore on the other, and nothing coming out where the thrusters drink.

> **xU2:** The oxidiser plant stood between the water tank and the ore bin, the same kind of plant they cooked oil in down at Saltmouth. They took it on the last shuttle and left the pipes pointing at nothing.

**Despierta.** Al construir la planta en el hueco (`on_space_platform_built_entity`, a menos de 0,6 del centro) se agitan el cubo, su insertador, el agua, los paneles y la tubería. Despierta tras **60 s seguidos** con al menos 10 ciclos de la planta en los últimos 60 s (750 de oxidante por minuto) y el tanque de agua sin vaciarse. Si quitan la planta, vuelve a dormir sin perder nada.

**Al despertar:** sirena (se oye a bordo), color, el recolector, la trituradora y las rompe-rocas se encienden (ya son la fuente de mena), los propulsores quedan listos, el cubo y el agua dejan de rellenarse. Se encola E7f o E7v. En «Give it to the villages», desde aquí los planos ya se pueden usar en Upcast.

## Paso 6a: «Finish the work»

- Al despertar, el script pone el **plano de la Compañía** como fantasmas: 170 baldosas (`tile-ghost` de `space-platform-foundation` en x −26..−21 y 21..26, y −8..9), 12 paneles solares (6 por ala, columnas x = ±24.5, filas y = −6.5, −0.5, 5.5) y 4 `gun-turret` en las puntas de las alas. Cada 10 s se reponen los que el jugador quite.
- Materiales: 170 baldosas (3.400 acero y 3.400 cable), 12 paneles y 4 torretas, unos 5–6 cohetes. La Compañía repone estructuras y procesadores en la plataforma (paso 2); el jugador pone el combustible y la carga.
- Planos propios prohibidos en Upcast hasta la victoria (el texto flotante dice por qué).
- La meta cuenta: «The Company's drawing: 112/170 tiles, 8/12 panels, 2/4 turrets.»
- **No sale** hasta terminar: mientras falte algo, Upcast sigue en pausa aunque tenga horario; si el jugador la despausa, el script la vuelve a pausar y la meta dice «Upcast won't leave until the Company's drawing is finished».
- Los pueblos quedan congelados: `village.frozen = true` (siguen pidiendo y dando Confianza, ya no suben de etapa; la radio no comenta el abandono).

## Paso 6b: «Give it to the villages»

- Los 10 armazones de ala se pueden minar (o marcar para deconstruir; el centro de mando los desmonta) y dan 10 `toc-wing-section` en el centro de mando.
- **Ventana del reparto** (`toc_upcast_drop`), anclada a la del centro de mando: una fila por pueblo que exista, con su etapa y un botón «Drop to Grindle Row». Pide 2 piezas en el centro de mando.
- Al pulsar: `hub.create_cargo_pod()`, 2 piezas dentro y `cargo_pod_destination = {type = defines.cargo_destination.surface, surface = valle, position = drop, land_at_exact_position = true}`. La cápsula baja y en `on_cargo_pod_finished_descending` el pueblo levanta una `toc-wing-hall` en su punto de caída y **sube una etapa** (si ya está en la 4, la sala queda y suma 500 de Confianza).
- Orden sugerido por Morwen (Saint Orrin primero), no obligatorio. 5 cápsulas: Grindle Row, Low Kessick, Saint Orrin, Marrow Bank, Ebbwater. Thornfell, si se ha repoblado, tiene una sexta opcional.
- Tras la quinta, baja sola la **cápsula de Morwen** a Saint Orrin: `toc-relay-seven` pasa a `toc-relay-seven-empty` y la radio dice «LIVE · Saint Orrin harbour».
- **No sale** hasta que hayan bajado las 5 (misma pausa y mismo aviso). Lo que construya el jugador en el núcleo es libre, con planos.

| Punto de caída (`drop` en el layout de cada pueblo) | Posición |
| --- | --- |
| Grindle Row | (720, −10): entre el almacén y la fila 1 |
| Low Kessick | (1030, 752): al oeste del almacén, lejos de la vía |
| Saint Orrin, Marrow Bank, Ebbwater, Thornfell | En [acto3.md](acto3.md#sitios-y-coordenadas): (2020, 1090), (1560, 840), (1860, 828) y (2240, 1195), al libre más cercano |

Sin pueblos del acto III (como hoy), el reparto funciona con los que haya y pide `#pueblos` cápsulas.

## Paso 7: salida hacia Nauvis

- Meta: «Open the hub and give Upcast a schedule: Nauvis.» El horario es el del juego base, como el de un tren.
- Con la obra o el reparto terminados, Upcast se despausa sola en cuanto tiene horario. E8f o E8v al pasar a `on_the_path` hacia Nauvis (`on_space_platform_changed_state`).
- Vuelo de unos 2 min; las rompe-rocas rompen las rocas medianas. El centro de mando no se puede romper (paso 4); el resto de la estación sí, como en Space Age normal.

## Paso 8: llegada, victoria y llave de planetas

Cuando Upcast queda parada en la órbita de Nauvis (`on_space_platform_changed_state`, `space_location.name == "nauvis"`), en este orden:

1. E9f o E9v (`urgent`), con la coletilla si el jugador calló en 4 o más de las 6 preguntas (`storage.answers[1..6]` vacías o «c»).
2. Llave **planets**: `keys.grant` de `planet-discovery-vulcanus`, `-fulgora` y `-gleba`.
3. Placa `toc-plate-first-ship` junto al centro de mando, con el tiempo de juego y el final en su texto; la misma línea va a The Company Ledger ([records.md](records.md)) y al diario de sesión.
4. El centro de mando vuelve a ser destructible; Upcast deja de ser ruina (planos libres en los dos finales).
5. `game.set_win_ending_info{...}` **justo antes** de `game.set_game_state{game_finished = true, player_won = true, can_continue = true, victorious_force = force}` (el modo libre pisa el texto en cada cambio de mods, así que no vale ponerlo antes).

Solo cuenta Upcast: si otra plataforma del jugador llega antes a Nauvis, no pasa nada.

**La pantalla** (la del juego base, sin créditos):

| Campo | Finish the work | Give it to the villages |
| --- | --- | --- |
| Título | First ship to Nauvis | First ship to Nauvis |
| Imagen | `graphics/gui/ending-finish.png`: Upcast completa sobre el Valle | `graphics/gui/ending-villages.png`: un casco pequeño y salas de pueblo con luz |
| Mensaje | Upcast Station reached Nauvis as the Company drew it. The furnace still burns in the Valley. | You reached Nauvis in a hull of your own. The Company's wings are village halls now. |
| Cifras | Tiempo de juego · ruinas despiertas (N de M) · récords de la Compañía batidos (N de 30) · pueblos y su etapa · Confianza ganada · preguntas contestadas (N de 6) | Igual |
| Mensaje final | You can keep playing. The Valley is your home planet, and Upcast is your first platform. | Igual |

Better Victory Screen ([mods.md](mods.md)) queda para después: si está activo, se le pasan las mismas cifras.

## Después del final

- **Radio:** solo P1–P3. Tras la victoria, `lib.enqueue` descarta cualquier otro id (pistas de atasco, comentarios de récords y de pueblos).
  - P1: la primera vez que el jugador llega a la superficie de Vulcano, Fulgora, Gleba o Aquilo (`on_player_changed_surface`).
  - P2: cuando un pueblo del Valle suma 1.000 entregas desde la victoria.
  - P3: 10 h de juego después de P2.
  - Entre dos postales, al menos 2 h de juego; si coinciden, esperan en cola.
  - Variante f o v según el final.
- **Pueblos:** con «Finish», congelados en su etapa; con «Villages», siguen creciendo normalmente. En los dos piden y dan Confianza, y el tablón de obras sigue abierto.
- **Récords:** siguen activos y solo cuentan lo producido en la superficie del Valle (`get_item_production_statistics(valle)`): las placas son del Valle, no de Nauvis. Los 6 récords ocultos del horno siguen igual ([records.md](records.md)).
- **Upcast:** es una plataforma normal del jugador. Puede volver al Valle (la ruta va en los dos sentidos) y la plataforma de lanzamiento sigue subiendo carga.
- **Planetas:** Space Age normal. En cada planeta nuevo, `peaceful_mode` al crear su superficie (`on_surface_created`). El contenido de los otros planetas no se toca (fuera de alcance en el PRD).

## La línea de metas

Las metas van en la ventana de la guía de inicio (`scripts/guide.lua`), con su flecha y su marca en el mapa (`force.add_chart_tag`, también en la superficie de Upcast). Son textos de objetivo, sin primera persona; Morwen no explica mecánicas. Van con el ajuste común de los capítulos, «Act goals» (`toc-goals`, por jugador, activo por defecto), el mismo de los actos III y IV y aparte del de la guía de inicio, porque quien apagó la guía del acto I también necesita saber adónde ir aquí. Textos en `locale/*/epilogue.cfg`, sección `[toc-epilogue]`.

| Meta | Texto (en) | Flecha y marca | Hecha cuando |
| --- | --- | --- | --- |
| `goal-pad` | Go to the old launch pad behind the furnace house. | Plataforma | Encontrada |
| `goal-pad-gap` | The pad is dormant. Hover its pieces: one is missing. | Hueco | Despierta |
| `goal-rocket` | The rocket is being built: {piezas}/50. Then board it. Whatever you carry goes up with you. | Silo | El jugador sube |
| `goal-thrusters` | Upcast's thrusters are dead. Find out why. | Propulsores | Planta en el hueco |
| `goal-request` | (línea extra a los 5 min) Anything you need can come up by rocket: set a request on the hub. | Centro de mando | Planta en el hueco |
| `goal-oxidiser` | Keep the oxidiser line running for a minute. | Hueco | Despierta |
| `goal-finish` | The Company's drawing: {t}/170 tiles, {p}/12 panels, {g}/4 turrets. | Ala con más faltas | Plano completo |
| `goal-villages` | Strip the wings and drop them to the villages: {n}/{N} pods. | Armazón más cercano | Todas bajadas |
| `goal-schedule` | Open the hub and give Upcast a schedule: Nauvis. | Centro de mando | Sale |
| `goal-flight` | On the way to Nauvis: {km} km left. | — | Llega |
| `goal-end` | Free play. The Valley is home; Upcast is your first platform. | — | Se cierra al minuto |

## Radio: ids y cuándo saltan

Textos de E1–E9 y P1–P3 en [radio-guion.md](radio-guion.md) (aprobados). Van en `locale/*/radio.cfg`, sección `[toc-radio]`, y en `scripts/radio-messages.lua`. Nuevos: xE2, xU1, xU2 (arriba).

| Id | Dispara | Campos |
| --- | --- | --- |
| `e1f`, `e1v` | `epilogue.start` | `urgent`, `reveal = {"launchpad"}` |
| `e2` | 20 min de atasco en la plataforma (desde la decisión, con Rocket fuel investigado) | `drop_if_awake = "launchpad"` |
| `xE2` | 40 min | `drop_if_awake = "launchpad"` |
| `e3` | Sale un cohete con el jugador | `urgent` |
| `e4` | El jugador llega a Upcast | `urgent` |
| `e5` | 10 s después de E4 | `urgent`, `ask = 6` |
| `e6a`, `e6b`, `e6c` | Ratón sobre un propulsor o 3 min tras E5 | `drop_if_awake = "upcast"`; reacción con `ask.reaction(6, "e6")` |
| `xU1`, `xU2` | 10 y 20 min desde E6 | `drop_if_awake = "upcast"` |
| `e7f`, `e7v` | Despierta Upcast | `urgent` |
| `e8f`, `e8v` | Upcast sale hacia Nauvis | `urgent` |
| `e9f`, `e9v` (+ `e9q` o `e9r`) | Llegada a Nauvis | `urgent`; justo después, si calló en ≥ 4, `e9q`, o `e9r` si contestó la 5 y la 6 (v0.14.4) |
| `p1f/p1v`, `p2f/p2v`, `p3f/p3v` | Ver [Después del final](#después-del-final) | Separadas 2 h |

`scripts/act2/ask.lua` necesita las claves de la pregunta 6 (`toc-ui.ask-6-a` «Tell me.», `-b` «You don't owe me that.»).

## Código

| Archivo | Qué lleva |
| --- | --- |
| `data-epilogue.lua` | Los prototipos de arriba |
| `layout-epilogue.lua` | Plataforma de lanzamiento (relativa al horno), plano de Upcast, zona del plano de la Compañía, puntos de caída por pueblo |
| `scripts/epilogue/init.lua` | `start(ending)`, estado, eventos, `status()` para `/toc-status` |
| `scripts/act4/pad.lua` | La ruina de tierra (es del acto IV, [acto4.md](acto4.md#en-el-código)); el epílogo solo le añade el relleno de «Finish» y el permiso de subir |
| `scripts/epilogue/upcast.lua` | Crear la plataforma, el hueco, despertar, rechazo de planos |
| `scripts/epilogue/endings.lua` | Plano de la Compañía, armazones y cápsulas, ventana del reparto, pausa hasta cumplir |
| `scripts/epilogue/victory.lua` | Llegada, llave, placa, pantalla |
| `scripts/epilogue/postcards.lua` | P1–P3 y el filtro de la radio tras la victoria |
| `locale/*/epilogue.cfg` | Metas, placas, descripciones, pantalla final (en y es-ES a la vez; `test/locale_check.py`) |

Eventos nuevos en `control.lua`: `on_space_platform_built_entity`, `on_space_platform_changed_state`, `on_cargo_pod_started_ascending`, `on_cargo_pod_finished_descending`, `on_player_changed_surface`, `on_selected_entity_changed`, `on_surface_created`. Todo con el `return` de siempre si no estamos en el escenario.

Depuración (solo `act-1-debug`): `/toc-epilogue finish|villages` (kit de fin de partida y `start`), `/toc-wake launchpad|upcast`, `/toc-goto launchpad|upcast`.

## Arte

| Sprite | Tamaño | Notas |
| --- | --- | --- |
| Pórtico de la plataforma `toc-pad-gantry` | 4×8 | Hierro oxidado, como el castillete |
| Tolvas `toc-pad-bay` (3) y `toc-pad-bin` | 2×2, 1×1 | Iconos con lo que llevan |
| Placa de hueco `toc-gap-3x3` | 3×3 | Marca en el suelo; común a todas las ruinas |
| Puesto de Morwen `toc-relay-seven` y su versión vacía | 3×3 | Radio, tetera, libros; la vacía sin tetera |
| Armazón de ala `toc-wing-frame` | 4×4 | Costillas grises a medio cerrar |
| Pieza de ala (icono) | 64 | — |
| Sala de pueblo `toc-wing-hall` | 6×4 | Panel de ala hecho tejado, ventanas con luz |
| Placa «First ship to Nauvis» | 2×1 | Mismo estilo que las placas de récords |
| Rompe-rocas (icono y retoque de `gun-turret`) | 2×2 | Pintura de la Compañía |
| Icono y `starmap_icon` del planeta Valle | 64 / 512 | Hoy usa el de Nauvis |
| Icono de la patente `toc-upcast-propellant` | 256 | — |
| Imágenes de la pantalla final (2) | 400 × 600, como `victory-space-age.png` | Una por final. Desde v0.13.1, compuestas de capturas del juego por `tools/factorio/postcards.py` |
| Postales (6) | 380 × 220 | P1–P3, f y v; desde v0.13.1, compuestas de capturas del juego por `tools/factorio/postcards.py` (borde crema y sello con el mástil del relé) |

En v0.13.1 el armazón, la sala, el relé vacío, la placa y la rompe-rocas son copias teñidas de piezas del juego base (cofre de acero, relé, placa de récord, torreta ametralladora); faltan sus sprites.

## Pruebas

Escenario nuevo `epilogue` en el mod de pruebas (`tools/factorio/test-mod/the-old-company-tests/scenarios/epilogue`), que empieza en el horno con un kit de fin de partida y el final como parámetro. Prueba nueva `python3 -m tools.factorio.e2e_epilogue` (los dos finales seguidos):

1. Data: el Valle se puede orbitar, existe `toc-valley-nauvis` (6.000 km, sin asteroides grandes), las patentes y la tecnología oculta están; `gate_freeplay_test` sigue en verde (en una partida normal no aparece nada).
2. `start`: E1 de su final, plataforma revelada y marcada, Upcast creada en pausa con el centro de mando indestructible.
3. Plataforma de lanzamiento: el hueco se lee al pasar el ratón, sale «Not researched yet» sin `rocket-fuel`, despierta a los 60 s con una máquina 2, se devuelve la llave Rocket silo, el silo pasa de 30 a 50 piezas.
4. Lanzamiento con el jugador → E3; a bordo → E4, E5 a los 10 s, patentes, rótulo de la radio.
5. Un plano en Upcast se rechaza con su texto; una pieza suelta, no.
6. E6 al pasar por un propulsor; xU1 y xU2 a los 10 y 20 min si no se hace nada.
7. Planta química en el hueco desde el inventario del centro de mando → despierta tras 60 s a ≥ 750/min; quitarla antes la duerme sin perder nada.
8. «Finish»: 170 + 12 + 4 fantasmas, se reponen si se quitan, no sale hasta completarlo (y lo dice), la plataforma repone tolvas hasta 6 cohetes, pueblos congelados.
9. «Villages»: armazones → 10 piezas, 2 cápsulas que caen en el punto exacto de Grindle Row y Low Kessick, sala levantada, etapa +1, cápsula de Morwen, rótulo «Saint Orrin harbour», no sale hasta repartir.
10. Vuelo con asteroides: el centro de mando sobrevive y las rompe-rocas gastan munición.
11. Llegada: E9 de su final (y la coletilla con 4 silencios), llave de planetas, placa, estado de victoria con `can_continue`, la radio ya no acepta otros mensajes.
12. Postales: llegar a la superficie de Vulcano → P1; 1.000 entregas → P2; +10 h → P3; separadas al menos 2 h.
13. Guardar y cargar en mitad del vuelo y en mitad del reparto: el estado sobrevive.

Sin el juego: `test/epilogue_test.lua` (fengari) para el estado de los pasos, el recuento de silencios, la pausa hasta cumplir y el filtro de la radio; `test/data_test.lua` con los prototipos nuevos en 2.1.

## Riesgos abiertos

1. **Planeta oculto.** Hoy `toc-valley` es `hidden`. Hay que probar primero que, sin ocultar, una plataforma lo orbita y viaja a Nauvis, y que no aparece en partidas normales. Es la primera prueba que hacer; si falla, el epílogo entero cambia.
2. **Subir al jugador.** Falta comprobar en 2.1 que la tecnología oculta con `unlock-travel-to-space-platforms` basta para montar en el cohete sin investigar planetas. Si no, hay que subirlo por script (`launch_rocket` con personaje o algo equivalente).
3. **Cápsulas a un punto exacto.** `create_cargo_pod` desde el centro de mando y `cargo_pod_destination` con `position` y `land_at_exact_position`: hay que comprobar que existen en 2.1. Si no, el reparto se hace solo por script (se quitan las piezas del centro de mando, humo y sonido en el pueblo).
4. **Construir en plataformas.** Los fantasmas los levanta el centro de mando (`on_space_platform_built_entity`). Saber si un fantasma salió de un plano puede fallar desde la vista remota; puede que solo se pueda avisar, no bloquear.
5. **Victoria del juego base.** `set_no_victory` y el texto de victoria que el modo libre vuelve a poner: si un cambio de mods llega entre la llegada y la pantalla, sale el texto del juego base.
6. **Coste de «Finish».** 5–6 cohetes en una hora, aunque la Compañía ponga estructuras y procesadores. Hay que ajustarlo al jugar; el plano se puede encoger.
7. **Solape con otras páginas:** resuelto al integrar (17 dic): la plataforma es una sola y vive en [acto4.md](acto4.md); los puntos de caída del acto III están en [acto3.md](acto3.md); [records-impl.md](records-impl.md) ya mide solo la superficie del Valle.
8. **Asteroides.** Que un mediano rompa los propulsores o la línea en pleno vuelo. Hay que probarlo con la densidad elegida; si pasa, se bajan los medianos de la ruta.
9. **Nauvis del escenario.** El mapa guardado borra los chunks de Nauvis, así que se genera al llegar. Falta comprobar que `no_enemies_mode` puesto en `start` se respeta, y qué hace `peaceful_mode` con los demoledores de Vulcano.
10. **Flecha y marca en órbita.** La flecha de la guía y `add_chart_tag` sobre la superficie de una plataforma, con el jugador dentro del centro de mando: sin probar.
11. **Recetas antes de tiempo.** La patente da las recetas de combustible y oxidante antes de `space-platform-thruster`. Construir propulsores nuevos sigue pidiendo la investigación, pero cambia un poco el ritmo del juego base.
12. **Pistas a 10 y 20 min.** En órbita se aparta de la regla común de 20 y 40 ([ruinas.md](ruinas.md)). Jorge puede preferir la regla.
13. **Space Age obligatorio** en `info.json`: las partidas sin la expansión dejan de cargar el mod.

## Histórico

- **El tiempo de juego de la victoria con `game.ticks_played`** (v0.13.1, para coincidir con el «Time played» de la pantalla del juego): sustituido en v0.14.3 por el reloj del mapa (`game.tick`) en la placa, el chat, el Ledger y la viñeta, el mismo que el resto del juego.
- **E7f «Eleven hundred tiles»** (guion aprobado, [radio-guion.md](radio-guion.md)): sustituido en v0.14.3 por «A hundred and seventy tiles to go», lo que de verdad queda del plano.
- **e9q con 4 silencios de 6, contando las preguntas que no llegaron a hacerse** (v0.13.1): sustituido en v0.14.3 por contar solo las que la radio hizo.
- **e9q con 4 silencios o más, contestara lo que contestara al final** (v0.13.1–v0.14.3): sustituido en v0.14.4 por `victory.last_word`, con e9r si contestó las preguntas 5 y 6.
- **E6 solo con el ratón por un propulsor después de E5** (v0.13.0): sustituido en v0.14.4; cuenta desde la llegada a bordo.

## Fuentes

- Datos del juego (2.1.25): `space-age/base-data-updates.lua` (silo de 50 piezas, `space-science-pack` al construir un recolector), `space-age/prototypes/technology.lua` (`space-platform`, `space-platform-thruster`, `planet-discovery-*`), `space-age/prototypes/recipe.lua` (oxidante, combustible, baldosa), `space-age/prototypes/planet/planet.lua` (rutas de 15.000 km), `space-age/prototypes/entity/entities.lua` (propulsor), `base/script/freeplay/freeplay.lua` y `core/lualib/space-finish-script.lua` (victoria).
- Investigación de guías y tutoriales, y las dos partidas de prueba del 17 dic (veterano y novato): notas del hilo de diseño del 17 dic. Principios usados: cada canal tiene un trabajo y quien se salte la historia puede terminar (FFF #342); decir por qué se bloquea algo, en el sitio (FFF #261); no repetir lo mismo en tres canales (FFF #241).
- [Lua API: LuaSpacePlatform](https://lua-api.factorio.com/latest/classes/LuaSpacePlatform.html) · [LuaForce.create_space_platform](https://lua-api.factorio.com/latest/classes/LuaForce.html) · [LuaGameScript.set_win_ending_info](https://lua-api.factorio.com/latest/classes/LuaGameScript.html)
