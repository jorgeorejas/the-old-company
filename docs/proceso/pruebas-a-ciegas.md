# Pruebas a ciegas con jugadores IA

Cómo se prueba la guía de inicio y el acto I sin un jugador humano delante: un agente de IA juega la partida real, un turno cada vez, viendo solo lo que vería un jugador. Esta página cuenta el método, por qué se hace así, qué puede y qué no puede ver el jugador, qué se mide, lo que salió en las dos primeras rondas (17 dic 2026) y qué cambió por ello. Acaba con los límites del método.

Lo técnico (las acciones, la observación, el conductor) va en [herramientas.md](../herramientas.md) («Partida a ciegas, por turnos») y en [`tools/factorio/README.md`](../../tools/factorio/README.md). A 17 dic el arnés (`tools/factorio/play.py`) y esas secciones están en una rama aparte, aún no en `main`. Los cambios al juego que salieron de estas rondas están en [prototipo.md](../prototipo.md), [ruinas.md](../ruinas.md) y [radio.md](../radio.md), como **apuestas**: los propuso Claude y Jorge no los ha confirmado.

## De dónde viene

- 16 dic: Jorge juega v0.9.4 y pide que «al principio te lleve un poco de la mano». Sale la guía de inicio de v0.9.5 (PR 37): una ventana con un paso cada vez, flecha y marca en el mapa.
- 17 dic, ronda 1: dos partidas a ciegas de v0.9.5, un novato y un veterano. Los dos se pierden al acabar la guía.
- 17 dic, ronda 2: dos partidas más con la guía de 11 pasos. Los dos despiertan 2 de las 3 ruinas del acto I y se paran en la casa de bombas por un hueco del arnés.

![La guía de inicio de v0.9.5 en el lavadero, la versión que probó la ronda 1](../../art/screens/guia-inicio/guide-washery.png)

_Guía de inicio, paso 4 de 8, en el lavadero, con la radio de Morwen al lado (v0.9.5, la que probó la ronda 1)._

## Por qué así

Antes de la primera ronda se leyó lo publicado sobre tutoriales y pruebas con jugadores. Las notas son de esta sesión: **[leído]** es que se leyó la página o el PDF; **[fragmento]**, que solo se vio el texto del buscador.

- **Un mod solo tiene que enseñar lo suyo.** En 45.000 jugadores, los tutoriales subieron hasta un 29 % el tiempo de juego y un 75 % el progreso en el juego complejo y raro (Foldit), y no tuvieron efecto claro en los juegos sencillos que se parecían a su género. Explicar justo cuando hace falta, y no en un manual al principio, dio +16 % de tiempo y +40 % de progreso. Andersen et al., CHI 2012 [leído]: https://grail.cs.washington.edu/projects/game-abtesting/chi2012/chi2012.pdf . Que un jugador de Factorio ya sabe lo de vainilla es una inferencia nuestra, no del artículo.
- **Lo imprescindible no va solo en la historia.** En el tutorial de Factorio 0.18 cada canal tiene un trabajo (consola para la historia, objetivo en tercera persona) y quien se salta toda la historia tiene que poder acabar. FFF #342 [leído]: https://factorio.com/blog/post/fff-342 . Por eso la guía va aparte de la radio de Morwen.
- **Ni demasiada mano ni ninguna.** Con unas 22 ventanas antes del juego libre, los jugadores seguían los pasos sin pensar; sin ninguna, el que se perdía algo básico se quedaba atascado mucho rato. FFF #261 [leído]: https://factorio.com/blog/post/fff-261 . Con tareas sin propósito, el jugador aprende «just how to solve the tutorial». FFF #241 [leído]: https://factorio.com/blog/post/fff-241
- **Probar con jugadores es la herramienta principal, y el observador calla.** En Valve una prueba es un experimento para validar hipótesis; quien observa no habla y no hace caso de las sugerencias del jugador, sino de lo que le pasa. GMTK sobre Valve [leído]: https://gmtk.substack.com/p/valves-secret-weapon
- **Qué medir.** Las transparencias de Cornell proponen pensar en voz alta (separa los fallos del jugador de su frustración) y medir el tiempo hasta usar cada verbo del juego, el tiempo de cada tarea, qué se usa y qué no, y dónde están los errores [leído]: https://www.cs.cornell.edu/courses/cs3152/2026sp/lectures/lecture24/slides-24.pdf
- **Cuidado con enseñar lo que no se quería** y con los atascos sin salida. Comentarios de los desarrolladores de Half-Life 2 [leído]: https://combineoverwiki.net/wiki/Developer_commentary/Half-Life_2

De ahí la lista de comprobación que se usó para leer los diarios: ¿cada paso dice para qué?, ¿se cumple por cualquier camino y se salta si ya está hecho?, ¿enseña solo lo del mod?, ¿qué pasa cuando una acción está bloqueada?, ¿quien no escucha la radio puede seguir?, ¿dónde y cuánto rato se queda parado el jugador?

Un humano sigue siendo mejor jugador de prueba. El jugador IA sirve para lo que un humano no puede dar a menudo: una partida nueva, sin saber nada del diseño, cada vez que cambia la guía.

## El arnés

`tools/factorio/play.py` (escenario `blind-play` del mod de pruebas). Cada turno el jugador manda una lista de acciones en JSON (andar, picar, fabricar, construir, meter, sacar, investigar, pasar el ratón, pulsar un botón del mod, esperar...) y el juego las hace en tiempo de juego real: picar, fabricar y andar tardan lo mismo que para una persona. Luego recibe la pantalla en texto. Factorio corre sin ventana y sin sonido.

Factorio no guarda partidas durante una prueba, así que **cada turno vuelve a jugar todos los anteriores desde el principio** (el juego es determinista) y comprueba que el final de cada turno sale igual que la primera vez. Cada turno queda en `turns/NNNN.json` y en el diario `journal.md` de la partida (`.factorio-test/blind/PARTIDA/`, fuera del repo).

## Personas

Dos por ronda, jugadas a la vez en carpetas separadas:

- **Novato** (`novice`, `novice2`): juega como alguien que no conoce este mod y va a donde le mandan.
- **Veterano** (`veteran`, `veteran2`): veterano de Factorio vainilla que no conoce el mod. Sus notas comparan con lo que haría en vainilla («Veteran instinct: I'd rather plop the drill on ore first»).

Los dos llevan un diario con lo que piensan mientras juegan (pensar en voz alta), con la hora de juego, y separan lo que es del juego de lo que es del arnés. Las instrucciones exactas que recibió cada persona no se guardaron en el repo; lo de arriba sale de sus diarios.

## Reglas de honradez

Lo que el jugador **puede** ver es lo que hay en pantalla:

- Las ventanas del mod con sus textos y los nombres de sus botones (guía de inicio, radio, historial, mapa del Valle: de esa imagen se le da el PNG para mirarla).
- Lo nuevo en el chat, la flecha de la guía (solo hacia dónde apunta), las chinchetas del mapa y las alertas.
- Una pantalla de 60 × 34 casillas alrededor: menas, árboles, rocas, agua y su orilla, edificios con su estado, letreros del suelo.
- Lo que sale al pasar el ratón o al abrir algo: estado, receta, contenido, fluidos y puntos de conexión.
- Su inventario, la cola de fabricación, la investigación y el menú de fabricación (tecla E).

Lo que **no** puede:

- El estado interno del mod. El conductor vive en el mod de pruebas, en otro estado de Lua, y no puede leer el `storage` del mod. El mod solo le abre dos puertas, y solo en ese escenario: pasar un clic al mismo manejador que un clic de verdad, y leer las líneas de chat que imprime.
- Órdenes de depuración, teletransporte o kit. La partida es la que se publica: empieza con lo que da el accidente de Factorio (taladro, horno, unas placas, madera), con la guía y los huecos reales de la radio.
- Actuar sin el personaje: todo pasa por andar, picar, construir desde el cursor y meter o sacar a mano lo que está al alcance y se abre.

Para probar el propio arnés hay `play new PARTIDA --kit harness-check`, que empieza con ensambladoras, acero e investigaciones hechas; cada observación avisa de que esa partida no es honrada y no cuenta como prueba.

**Juego o arnés.** Cuando algo falla, el jugador lo apunta como fallo del juego o como fallo del arnés («I'm counting this as harness gap, not game»). Los fallos del arnés se arreglan en el arnés y no cambian el diseño.

## Qué se mide

- **Tiempo de juego hasta cada paso de la guía**: la hora del primer turno en que la ventana enseña ese paso. La resolución es un turno.
- **Turnos por paso**: cuántas veces tuvo que mirar y decidir. Muchos turnos en poco tiempo de juego suelen ser una duda, no trabajo.
- **Dónde se atasca**: tiempo y turnos sin saber qué hacer, y qué buscaba.
- **Cuándo despierta cada ruina**, y si el jugador supo qué le devolvía.
- **Malentendidos**: lo que el jugador creyó que no era (enseñar lo que no se quería).

## Ronda 1: guía de 8 pasos (v0.9.5)

Las dos partidas siguieron la guía hasta el final y se pararon a mano cuando llevaban un buen rato sin dirección: el novato en el turno 131 (0:27:20), el veterano en el 133 (0:30:08).

Cada celda: duración del paso en tiempo de juego (turnos).

| Paso | Novato | Veterano | Qué se vio | Qué cambió |
| --- | --- | --- | --- | --- |
| 1. Ir al lavadero | 0:26 (1) | 0:28 (2) | Claro y rápido. | Nada. |
| 2. Mirar la ruina | 0:21 (17) | 0:21 (12) | El paso avanzaba por tiempo, no al pasar el ratón: los dos no sabían qué lo hacía avanzar. La bocamina solo enseñaba su cofre; ninguna máquina decía qué entra y qué sale, como prometía la guía. | El texto dice que el paso sigue solo tras unos segundos allí. Las máquinas dormidas dicen qué entra o sale y el recuadro marcado dice que falta algo y su tamaño ([ruinas.md](../ruinas.md)). |
| 3. Fundir hierro | 2:46 (13) | 2:07 (12) | La guía pedía 20 placas, pero los tubos que pide el lavadero llegan con Energía de vapor, a las 50. No hay campo de piedra; las rocas enormes dan piedra y carbón. | Pide unas 50 placas y dice lo de las rocas enormes. |
| 4. Fabricar la pieza | 0:40 (23) | 2:28 (24) | Los dos dedujeron el lavadero, pero el arnés no tenía menú de fabricación: adivinaron el nombre interno (el veterano, tras unas 13 pruebas). El veterano leyó «Coal washing» bloqueada como «aún no puedo hacer el lavadero». | Arnés: menú de fabricación (`recipes`). Juego: las patentes en gris dicen que vuelven solas y no bloquean nada. |
| 5. Dejar que despierte | 1:20 (2) | 1:35 (7) | Claro. El lavadero se llenó («full output») y el veterano temió que se parara; despertó igual. No supo qué le daba la patente. | La ruina despierta dice lo que devuelve (tras la ronda 2). |
| 6. Vapor en el estanque | 2:36 (14) | 0:45 (23) | La marca estaba en el agua y no se podía andar hasta ella. El veterano tardó unos 10 intentos con la bomba de agua: el arnés no enseñaba la orilla. | Flecha y marca a la orilla más cercana. Arnés: la orilla y dónde cabe una bomba salen en pantalla. |
| 7. Laboratorio y Automatización | 4:44 (12) | 5:03 (12) | Casi todo era ir a por cobre y carbón. La radio, callada. | Nada. |
| 8. Ver las dos ruinas | 2:49 (9) | 3:16 (12) | La guía acaba al llegar a la segunda. La casa de bombas pide una pieza de investigación muy posterior (Fluid handling ni sale en la lista) y nada lo dice; las caleras no tienen recuadro y un horno dormido no decía nada. Los dos se perdieron: el novato 40 turnos y unos 12 min sin dirección, el veterano 29 turnos y unos 14 min. Ninguna pista de la radio en ese rato. | La guía sigue por todo el acto I (11 pasos: caleras, casa de bombas, plano inclinado). Pistas de la radio a los 10 y 20 min de atasco, no a los 20 y 40 ([radio.md](../radio.md)). |

Fallos del arnés de esta ronda, ya arreglados: pasar el ratón no gastaba tiempo; `mine` se quedaba a 2,9 casillas con un alcance de mena de 2,7 y decía «nothing happens»; sacar de algo vacío paraba el turno; líneas de chat repetidas; andar se atascaba en bosques y acantilados.

## Ronda 2: guía de 11 pasos

Mismo método, partidas nuevas. El arnés ya tenía el menú de fabricación, pero no una acción para elegir la receta de una ensambladora. Los dos llegaron al paso 10 (casa de bombas), investigaron Fluid handling a mano (novato a la 1:39:50, veterano a la 1:45:05) y se pararon ahí: la bomba lleva motores, y un motor solo lo hace una ensambladora.

| Paso | Novato | Veterano | Qué se vio | Qué cambió |
| --- | --- | --- | --- | --- |
| 1. Ir al lavadero | 0:28 (1) | 0:25 (1) | Claro. | Nada. |
| 2. Mirar la ruina | 0:15 (2) | 0:16 (2) | Claro: «Hover texts are clear: each machine says what goes in/out». | Nada. |
| 3. Fundir hierro (50) | 3:22 (10) | 6:09 (13) | El mapa lista menas pero no rocas; el veterano anduvo buscándolas. | Nada. |
| 4. Fabricar la pieza | 0:33 (2) | 0:22 (2) | Con el menú de fabricación, el lavadero estaba a la vista: «Puzzle trivial for a vet but satisfying-ish». | Nada. |
| 5. Dejar que despierte | 2:00 (2) | 1:35 (2) | Despertó a la 0:05:54 y a la 0:08:35. | Nada. |
| 6. Vapor en el estanque | 0:38 (3) | 0:45 (4) | El paso avanzó al **poner** la caldera, aún sin agua. «You're there» salía a 33 casillas, tras unos acantilados. | Cuenta cuando una máquina de vapor del jugador da corriente. «Ya estás» solo a menos de 12 casillas. |
| 7. Laboratorio y Automatización | 6:26 (11) | 7:40 (19) | Trabajo de vainilla. El veterano gastó su carbón lavado en sus máquinas y luego no podía echarles carbón normal encima. | El paso de la casa de bombas dice que se guarde el carbón lavado para su tolva. |
| 8. Ver las dos ruinas | 2:52 (7) | 5:23 (11) | Una sola marca a la vista. El novato fue a las caleras, anduvo 850 casillas a la casa de bombas y el paso 9 le dijo «empieza por las caleras»: otras 848 de vuelta. | Una ruina cada vez: flecha y marca a las caleras, la casa de bombas con una segunda marca sin flecha; el paso se da por hecho al llegar a las caleras. |
| 9. Caleras | 7:53 (11) | saltado | Sin recuadro, pero los textos al pasar el ratón bastaron: los dos vieron que era cuestión de caudal y añadieron taladros. Despertaron a la 0:23:47 y a la 0:20:54. El veterano vio pasar la guía del 8 al 10 sin explicación y no supo qué le devolvían las caleras. | El contador dice «paso 10 ya hecho». Al despertar, la guía y el chat dicen lo que devuelve la ruina. |
| 10. Casa de bombas | sin acabar (79+) | sin acabar (85+) | La guía decía que la pieza sale «después de la ciencia logística», sin nombrar la investigación. Los dos adivinaron la ruta (acero, Automation 2, Engine, Fluid handling) de memoria de vainilla; un jugador nuevo no la sabría. Una hora de investigación sin hitos. | Nombra Fluid handling y lo que va antes, con una lista que marca en verde cada una al acabar; dice que la pieza lleva motores, que solo hace una ensambladora, sin nombrar la pieza ([ruinas.md](../ruinas.md)). Frase nueva de Morwen al terminar Steel processing (xPs, [radio-guion.md](../radio-guion.md)). Arnés: `set-recipe`. |
| 11. Plano inclinado | no llegó | no llegó | | |

Fallos del arnés de esta ronda, ya arreglados: no había forma de elegir la receta de una ensambladora (`set-recipe`); tuberías y calderas no enseñaban sus conexiones (el veterano tardó unos 6 turnos en unir bomba, caldera y motor); no se sabía de qué lado coge un insertador; andar se quedaba clavado junto a un acantilado diciendo «walked (0 s)»; meter en un hueco lleno paraba el turno.

Los cambios de las dos rondas van en v0.9.6 como apuestas, en la misma rama que el arnés; cuando se fusione quedarán apuntados en [decisiones.md](../decisiones.md) y [prototipo.md](../prototipo.md).

## Ronda 3: guía de 11 pasos completa (v0.9.6)

Con `set-recipe` y las conexiones de fluidos en el arnés. Los dos acabaron el acto I (veterano 1:08, novato 1:34:53) y se perdieron en el acto II, donde no había guía. El veterano lo dejó a las 2:29 tras 20 min «sin pista»; el novato, a las 3:45, con Grindle Row en la etapa 2.

| Hallazgo | Quién | Qué cambió |
| --- | --- | --- |
| La primera pregunta de Morwen salió sin botones y caducó sola («Fine. Keep your secrets.»). | Los dos | El pueblo usa carbón cada segundo y eso contaba como respuesta en silencio; arreglado (v0.9.7). |
| El tablón de pedidos no decía qué quería el pueblo; nada decía cuándo crecería ni para qué servía la Confianza. | Los dos | El almacén y el tablón dicen qué quiere, cuánto falta y la etapa siguiente; ventana de metas del acto II (v0.9.7). |
| El pan horneado en la etapa 2 no lo quería nadie y se pudría en el almacén. | Novato | El almacén dice qué quiere el pueblo en su etapa; Morwen avisa de que el pan no se pide hasta la calle nueva (xBk) (v0.9.7). |
| Las perforadoras del borde de la mena se agotaron sin aviso; los cofres llevaban 20 min vacíos. | Novato | Avisos de menas agotadas (v0.9.8). |
| «[machine only]» en la receta del pan sin decir qué máquina. | Novato | El arnés dice en qué máquinas se hace. |

La guía de 11 pasos que jugó esta ronda:

| | |
| --- | --- |
| <img src="../../art/screens/playtest/guide-06-washery-woke-news.png" width="400" alt="Paso 6 de 11: el lavadero ha despertado"> | <img src="../../art/screens/playtest/guide-08-next-ruins.png" width="400" alt="Paso 8 de 11: dos ruinas nuevas"> |
| _Paso 6: el lavadero ha despertado y la guía dice lo que devolvió; los pasos 3 a 5 ya estaban hechos (v0.9.6)._ | _Paso 8: dos ruinas nuevas en el mapa, flecha a las caleras y la casa de bombas para luego (v0.9.6)._ |
| <img src="../../art/screens/playtest/guide-09-limekilns.png" width="400" alt="Paso 9 de 11: las caleras"> | <img src="../../art/screens/playtest/guide-10-pumphouse.png" width="400" alt="Paso 10 de 11: la casa de bombas"> |
| _Paso 9: las caleras, tres hornos y la cinta (v0.9.6)._ | _Paso 10: la casa de bombas, con las investigaciones que faltan marcadas en verde al acabar (v0.9.6)._ |

Y lo que entró en v0.9.7 por esta ronda:

| | |
| --- | --- |
| <img src="../../art/screens/act2-guide/grindle-coal-goal-radio.png" width="300" alt="Primera pregunta de Morwen con sus dos botones"> | <img src="../../art/screens/act2-guide/grindle-coal-goal-goals.png" width="260" alt="Ventana de metas: Grindle Row quiere carbón"> |
| _La primera pregunta de Morwen, ya con sus dos botones (v0.9.7)._ | _Ventana de metas del acto II, 2 de 8: qué quiere Grindle Row, cuánto falta y la Confianza (v0.9.7)._ |

## Ronda 4: metas del acto II (v0.9.7)

El veterano acabó el acto I a la 1:20:55 y las metas 1 a 7 del acto II; se paró en el pozo Maestro porque el arnés no sabía unir cables. El novato llegó a la meta 4 de 8 a las 4:07 y apuntó que llevar a pie lo de tres pueblos no se sostenía.

| Hallazgo | Quién | Qué cambió |
| --- | --- | --- |
| Unos 20 min sin nada en pantalla entre el plano inclinado y la ventana de metas. | Los dos | Las metas se abren al despertar el plano inclinado (v0.9.8). |
| Los fallos de prueba de Hollow Cross salían en el registro como errores; la caseta solo decía «cada señal toma una palanca». | Veterano | La caseta dice qué trenes se encontraron y dónde; sin errores (v0.9.8). |
| La Confianza «se gasta en los tablones de la Compañía», pero nadie había visto uno. | Novato | El tablón de obras se marca en el mapa (v0.9.8). |
| Recuadro del almacén de 2 × 2 al pasar el ratón. | Veterano | Visto otra vez en la ronda 7: era el arnés (v0.9.10). |
| Sin acciones de cable, tren ni horario en el arnés. | Los dos | `wire`, `set-condition`, combinadores, `rail`, `schedule`, `drive` (v0.9.8). |

<img src="../../art/screens/act2-trains/act-goals-incline.png" width="560" alt="Las metas del acto II se abren al despertar el plano inclinado">

_Las metas del acto II se abren en cuanto despierta el plano inclinado, con su flecha y su marca en el mapa: acto II, 1 de 8 (v0.9.8)._

## Ronda 5: el acto II se lee (v0.9.8)

El veterano **acabó los actos I y II** en 3:56 de juego, unos 333 turnos, sin poner una vía. El novato se quedó en el paso 5 de la guía por un fallo del arnés a las 0:05:27 (una marca del mapa con icono de objeto), arreglado en el mismo PR.

| Hallazgo | Quién | Qué cambió |
| --- | --- | --- |
| El pozo Maestro despertó con solo la pizarra cableada; la máquina sumaba sus dos cables. | Veterano | Lee aparte la red de la jaula (v0.9.9). |
| Dos finales del acto: el Maestro decía «fin del acto II» y la ventana saltó de 6 de 8 al final sin enseñar la 7 ni la 8. | Veterano | El acto acaba una vez, desde las metas (v0.9.9). |
| Nada del acto II pedía un tren: andar era más rápido en turnos que tender 1.700 casillas. | Veterano | Etapa 3 más golosa, apeaderos que descargan solos, Confianza ×1,5 y meta del tren (v0.9.9). |
| «A mining drill has run out of ore near .», con el sitio vacío. | Veterano | Dice la mena y dónde desde el jugador (v0.9.9). |
| El lavadero con «salida llena» antes de despertar parecía una avería. | Novato | Cuenta como trabajo seguido y lo dice (v0.9.9). |

| | |
| --- | --- |
| <img src="../../art/screens/act2-close/halt-train.png" width="400" alt="Un tren parado en Grindle Row Halt"> | <img src="../../art/screens/act2-close/act2-end-goals.png" width="400" alt="Fin del acto II desde las metas"> |
| _Un tren en el apeadero de Grindle Row, que se descarga solo en el almacén (v0.9.9)._ | _El acto II acaba una sola vez, desde las metas: «all 9 done» (v0.9.9)._ |

## Ronda 6: el tren cuenta (v0.9.9)

Los dos acabaron el acto I (veterano 1:23:33, novato 1:56:01) y **los dos descargaron un tren en Grindle Row** (2:20:32 y 2:54); el veterano lo apuntó como «SURPRISE/DELIGHT moment». Pararon hacia las 2:40 y las 3:26 porque el arnés, con dos partidas a la vez en la misma máquina, tardaba de 15 a 21 min por turno.

| Hallazgo | Quién | Qué cambió (v0.9.10) |
| --- | --- | --- |
| La parada de tren pide Automated rail transportation, y la meta no lo decía: el veterano volvió a pie 1.600 casillas a sus laboratorios. | Veterano | La meta lo nombra y lo pone en su lista de investigaciones. |
| «Villagers unloaded 200 goods» y el vagón volvió vacío: ¿dónde fueron los 800 de carbón? | Veterano | Entraron en el almacén; la nota solo contaba el primer segundo. Ahora dice el total al acabar. |
| «Grindle Row's building a new street with your bricks» antes de entregar un ladrillo. | Novato | m21 con los primeros ladrillos usados. |
| «Run out of Coal» en una perforadora de combustión sobre carbón parecía falta de combustible. | Novato | El aviso dice que es la mena; aviso nuevo de falta de combustible. |
| Las esperas de 600 de carbón y 600 ladrillos a 30 y 20 por minuto, sin saber cuánto faltaba. | Los dos | La meta dice los minutos que faltan y qué hacer mientras. |
| Los dos intentaron fabricar packs de ciencia de automatización antes de tener laboratorio. | Los dos | El paso del laboratorio dice que el primer laboratorio los enseña. |
| No supo si el nombre de la parada importaba. | Novato | El ratón sobre una parada dice si es el apeadero. |

## Ronda 7: un veterano al que le gustan los trenes (v0.9.9)

Una sola partida, para no compartir la máquina. Acabó el acto I a la 1:29:48 y llegó a la meta 6 de 9 del acto II, la del tren, a las 3:31. Tendió un lazo de unas 170 vías junto a Grindle Row, con una parada de carga «Doran pickup» y otra junto al cartel, «Grindle Row Halt», en (681, −49). El tren llegó con 1.200 ladrillos y 30 conservas y **no se descargó nada**, sin aviso: la regla de v0.9.9 pedía haber visto el tren a 100 casillas del cartel. Se paró ahí, hacia el turno 392 (3:44).

| Hallazgo | Qué cambió (v0.9.10) |
| --- | --- |
| Un lazo local nunca contaba como tren que viene de lejos. | Cuenta si ha parado en otra parada desde su última visita al apeadero; `e2e_act2` reproduce el lazo. |
| Ningún aviso de por qué no se descargaba. | Las paradas dicen si son el apeadero; el tren que no se descarga dice por qué; círculo del apeadero en el suelo. |
| «The nearest is at  (pinned)» en la nota de la piedra de Low Kessick. | Distancia, dirección y coordenadas. |
| `research "Company bakery"` fallaba; tuvo que adivinar `toc-company-bakery`. | El arnés acepta el nombre del juego; `research-list`. |
| «It completes by itself when you scripted» en una llave de la Compañía. | Dice que la da la historia. |
| El almacén parecía de 2 × 2 al pasar el ratón; una cinta junto a él no cabía. | Era el arnés (buscaba cerca del centro); arreglado, y la descripción dice 6 × 2. |
| El huerto no se podía poner y solo decía «the game won't let you place it there». | La descripción dice 3 × 3, electricidad, agua y dónde no cabe. |
| ¿Se han perdido las 730 placas de cobre de las vagonetas? | El texto de las vagonetas dice que guardan lo que llevan y que el peso es el número de objetos. |
| Una línea cambiada de la ventana de metas salió resumida como «igual que antes». | El arnés nunca resume la guía ni las metas. |

| | |
| --- | --- |
| <img src="../../art/screens/polish7/halt-ring.png" width="400" alt="El círculo del apeadero en el suelo"> | <img src="../../art/screens/polish7/halt-stops.png" width="400" alt="Una parada fuera del círculo y otra dentro"> |
| _El círculo del apeadero en el suelo, con un tren en un lazo local como el de esta ronda (v0.9.10)._ | _Cada parada dice si es el apeadero: la de arriba, a 41 casillas del cartel, no; la de abajo, dentro del círculo, sí (v0.9.10)._ |

## Una observación de verdad

El mismo horno de las caleras, pasando el ratón, en las dos rondas. Así lo vio el veterano en la ronda 1 (turno 105, la guía ya había acabado):

```
=== Turn 105 · game time 0:16:06 ===

What happened:
  ok    you hover over the toc-lime-kiln at [-468.0, -528.0]

  (toc_guide, screen)
    Start guide
    That's the start done. From here the radio and the Valley map (M) will show you the way. You can turn this guide off in Settings > Mod settings.

Under your mouse: Lime kiln (toc-lime-kiln) at [-468, -528] — Dormant
  crafter input (1 slots): empty
  crafter output (1 slots): empty
```

Y lo que apuntó en su diario:

```
- Limekilns: stone drill (dormant, has 20 coal) -> long belt -> 3 lime kilns -> brick stacks. NO marked gap that I can find. Kiln hover shows nothing (no recipe, no status reason). I have no idea what wakes it.
```

El novato en la ronda 2 (turno 45), con los textos nuevos y la guía en el paso de las caleras:

```
=== Turn 45 · game time 0:22:40 ===

What happened:
  ok    walked to [-473.7, -532.1] (11 s)
  ok    waited 40 s
  ok    you hover over the toc-lime-kiln at [-468.0, -528.0]
  ...

  (toc_guide, screen)
    Start guide
    9 of 11
    Start with the Limekilns: they need nothing you can't make already. Hover over the kilns and the belt to see what goes in and what comes out, then keep all three kilns burning for a minute.
    You're there.

Under your mouse at 0:22:40: Lime kiln (toc-lime-kiln) at [-474, -528] — Stirring. Stone in, stone bricks out; it needs no fuel. All three kilns have to keep burning.
  Stone in, stone bricks out. Fired by the Company's old gas: it needs no fuel.
  recipe: Stone brick (stone-brick), 14% through the current one
    in: 2 Stone (stone)  →  out: 1 Stone brick (stone-brick)  (3.2 s)
  crafter input (1 slots): 1 Stone (stone)
  crafter output (1 slots): empty
```

Las caleras despertaron un minuto después, a la 0:23:47.

## Límites

- **Una IA no es una persona.** El «novato» sabe Factorio: en la ronda 2 los dos adivinaron la ruta hasta Fluid handling de memoria de vainilla, así que la prueba no ve lo que le pasaría a alguien que nunca ha jugado. No se cansa ni se aburre como una persona (aunque lo apunte: «Boredom high»), no se distrae y lee todo el texto. Lo que mide es si la información está y se entiende, no si un humano la leería.
- **Juega en texto, no ve la pantalla.** La flecha es una dirección en grados; las flechas de los insertadores, las conexiones de tuberías o la orilla del agua solo existen para él si el arnés las escribe. Cada cosa que el arnés describe la hace más fácil que en el juego, y lo que no describe la hace más difícil. Esta prueba no dice nada de si los sprites se leen bien.
- **Dos jugadores por ronda.** Sirve para encontrar dónde se pierden, no para medir cuánto. Los tiempos dependen mucho de decisiones sueltas (ir a por cobre, gastar el carbón lavado).
- **Los fallos del arnés se cuelan.** En la ronda 1 el menú de fabricación que faltaba inflaba el paso 4; en la ronda 2 la falta de `set-recipe` paró las dos partidas en la casa de bombas, y el plano inclinado quedó sin probar.
- **Repetir cuesta.** Cada turno vuelve a jugar la partida entera. En la ronda 1, con los hilos por defecto, un turno a la media hora de juego tardaba unos 14 s; en la ronda 2, cerca de las dos horas, unos 9 s. Con un solo hilo de actualización el arnés mide ahora unos 2 s más 0,05 s por minuto de juego (3 s a la media hora, 4,5 s a la hora; antes 13 s y 24 s). Y una partida vieja deja de repetirse igual cuando cambia el mod: la huella lo avisa, y para probar la versión nueva hay que empezar otra desde cero.
- **El jugador no decide.** Lo que sale de una ronda son apuestas de Claude; las decide Jorge.
