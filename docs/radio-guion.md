# Guion de la radio (copia)

> Copia del Claude Doc [The Old Company: radio script](https://claude.ai/artifact/9vzQh7JnQFQRevz4WEhbSP), tomada el 16 dic 2026. Aprobado por Jorge el 15 dic 2026 («lo veo perfecto», con los tres cambios de abajo). Los mensajes 1 a 10 están en el [boceto de la radio](https://claude.ai/artifact/Tvg8eb5ZJd5wtX54ySBPo4) y, ya en el juego, en `mod/the-old-company/locale/*/radio.cfg`. Si cambia el texto en el juego, cambia también aquí. Decisiones del área: [radio.md](radio.md).

Guion completo de Morwen Hale: los 33 mensajes que faltan del arco (11 a 43), los 9 del epílogo y 3 postales, en inglés. Aprobado por el director el 15 de diciembre de 2026, con los tres cambios de abajo. Los mensajes 1 a 10 están en el [boceto de la radio](https://claude.ai/artifact/Tvg8eb5ZJd5wtX54ySBPo4).

## Cómo leer el guion

Cada mensaje lleva su número, el momento que lo dispara y el texto. Las pistas salen a los 20 y a los 40 minutos de atasco en las ruinas grandes. **Apuesta (17 dic 2026, Claude):** en el juego salen a los 10 y a los 20 minutos ([radio.md](radio.md)); las tablas de abajo conservan el texto aprobado. Las preguntas tienen dos respuestas y el silencio, y la reacción llega en el siguiente hito.

- **Voz:** seca y cálida, de 2 a 5 frases, habla de gente y nunca explica una mecánica.
- **El doble giro:** en el acto III el canal pasa a LIVE y descubres que te oía en directo. En el epílogo descubres además dónde estaba: el relé 7 es Upcast Station.
- **Silencio:** cada reacción tiene su variante para cuando callas. El mensaje final cambia si callaste en 4 o más de las 6 preguntas.

**Cambios en mensajes ya aprobados, para cuadrar con el mapa y el epílogo:**

- Mensaje 8: las cuencas son Cwm Doran, Samar y Emsbach. Nuevo texto: *"Three valleys. Doran was a surveyor, Samar a saint nobody remembers, Emsbach a banker. Guess which one paid best."*
- Mensajes 9 y 10: el primer pueblo es Grindle Row, en Cwm Doran. Saint Orrin queda en el puerto, en el acto III.
- Epílogo, paso 3: la frase «I'm not a recording. I never was» ya se usa en el acto III. En la estación pasa a *"I told you I wasn't a recording. I never told you where I was."*

## Acto I: Ermita Head

Cierra con el plano inclinado de Ermita, que abre la garganta al tren.

| # | Momento | Mensaje |
| --- | --- | --- |
| 11 | Pista: 40 min en el lavadero | Tomos never wired the washery to the mains. Said a machine that needs the engines to start can't be the thing that starts the engines. He was talking about the Company. He was also talking about the washery. |
| 12 | Primer récord de la Compañía batido | That bronze plate with a number on it: the Company put it there so the men would chase the number. You just did, without anyone telling you to. I'm not sure if that's good news. |
| 13 | Pista: 20 min en el plano inclinado | The incline never had an engine. Full wagons went down, empties came up, and the rope did the rest. My mother called it the only honest machine in the Valley: nothing in, nothing out, just weight. |
| 14 | Pista: 40 min en el plano inclinado | If the empties won't climb, look at what's coming down. The Company ran it heavy at the top and light at the bottom, always. Load the top. |
| 15 | Se despierta el plano inclinado | That's the gorge open. First time anything's gone down that rope in thirty years. The three basins are past it. Mind the weather; it rains down there like it's being paid. |

**Apuesta (16 dic 2026, Claude, fuera del guion aprobado):** pistas de atasco para las dos ruinas del acto I que llegaron después del guion. Texto en `locale/*/radio.cfg`.

| Id | Momento | Texto |
| --- | --- | --- |
| xP1 | Pista: 20 min en la casa de bombas | The Ermita's drainage pump went for scrap the week they flooded the shaft. And the boiler beside it never burned anything but washed coal. Tomos made sure of that, and the Company never argued with Tomos. |
| xP2 | Pista: 40 min en la casa de bombas | There's still a gap by the flooded shaft where the old pump stood. Put a pump back in it, and keep that boiler's bunker full of washed coal from the washery. Nothing else will light it. |
| xL1 | Pista: 20 min en las caleras | The limekilns up by the quarry: three kilns and one drill. The Company always counted the kilns and never the hands digging for them. My grandmother said a kiln that goes cold is a day's work lost. |
| xL2 | Pista: 40 min en las caleras | One drill can't keep three kilns lit. Put more drills on the limestone up the belt, until the last kiln in the row never goes cold. |

<img src="../art/screens/jugable/radio-xP1.png" width="560" alt="La radio con xP1 en español junto a la cápsula">

_xP1 en el juego, en español («La bomba de desagüe del Ermita se vendió como chatarra…»), junto a la cápsula, v0.9.4._

**Apuesta (17 dic 2026, Claude, tras la segunda ronda de partidas a ciegas):** un hito en la hora de investigación que pide la casa de bombas. Sale al terminar Steel processing si la casa de bombas ya está en el mapa y no ha despertado.

| Id | Momento | Texto |
| --- | --- | --- |
| xPs | Steel processing investigado, casa de bombas en el mapa | Steel, then. My father said you could read the Company's mood in its steel: bright when the shares were up. The first thing they made with it here went to the Ermita. And that boiler by the shaft only ever burned washed coal, so don't feed all of yours to your own fires. |
| xPe | Engine investigado, casa de bombas en el mapa y aún dormida (apuesta, 17 dic 2026, Claude, v0.9.9, tras la quinta ronda: el tramo de investigación seguía largo y callado) | Engines. Tomos said an engine is just a boiler that learned to keep its mouth shut. The Pumphouse pump had four of them in it once; the scrap men took the lot in one afternoon. One more patent and you can put one back. |

## Acto II: las tres cuencas

Los mensajes 8 a 10 abren el acto. Desde v0.10.0, m12 (primera placa del acto I batida) y m23 (la placa de Emsbach batida) están en el juego, con el español de [records-impl.md](records-impl.md#6-radio). Cierra con el castillete del pozo Maestro (m26). Desde v0.9.9 el final del acto en el prototipo lo dice la ventana de metas cuando están todas hechas; m26 suena al despertar el Maestro, aunque queden metas.

| # | Momento | Mensaje |
| --- | --- | --- |
| 16 | Llegas a Cwm Doran | Cwm Doran. Iron, slate, and chapels with more seats than people. Grindle Row is the terrace at the bottom; they'll be watching your trains like a sermon. |
| 17 | Llegas a Samar y a Low Kessick | Samar's the copper valley. The men there came from far off and sang underground so they'd know where the others were. Low Kessick still leaves its lamps on at night for the ones who didn't come up. |
| 18 | Llegas a Emsbach | Emsbach did the Company's coal and the Company's books, in that order. Everything there is square, even the slag heaps. Don't let it fool you; the mess is underneath. |
| 19 | Pista: 20 min en Hollow Cross Junction | My uncle drove the night goods through Hollow Cross. He said the bridge was the safest bit of track in the Valley and the Company signalled it anyway, because signals look like care. The crossing underneath, they left to luck. |
| 19g | Pista: 20 min en Hollow Cross Junction, **sin Space Age** (trazado a nivel, sin puente). **Apuesta (20 dic 2026, Claude)**, fuera del guion: m19 con «el ramal» en vez de «el puente» ([ruinas-senales.md](ruinas-senales.md#sin-space-age-trazado-a-nivel-v0149)) | My uncle drove the night goods through Hollow Cross. He said the branch, where nothing ever crossed you, was the safest bit of track in the Valley, and the Company signalled it anyway, because signals look like care. The junction with the main line, they left to luck. / Mi tío llevaba el mercancías de noche por Hollow Cross. Decía que el ramal, donde no se cruzaba nadie, era el tramo de vía más seguro del Valle, y que la Compañía lo señalizó de todos modos, porque las señales dan apariencia de cuidado. El empalme con la principal lo dejaron a la suerte. |
| 20 | Se despierta Hollow Cross Junction | Twelve trains and not a scratch. The Company never managed that in a week. The north line's yours now. |
| 21 | Grindle Row usa sus primeros ladrillos, ya en la etapa 2 (pregunta 2 de 6; hasta v0.9.9, al llegar a la etapa 2: sonaba sin un ladrillo entregado. Apuesta, 18 dic 2026, Claude, tras la sexta ronda de partidas a ciegas) | Grindle Row's building a new street with your bricks. They want to name it, and they asked me who after. I said I'd ask you. Who? |
| 22 | Siguiente hito tras la pregunta 2 | Según tu respuesta: |

**Respuestas a la pregunta 2:**

- *A. "After Tomos. He kept the washery going."*
- *B. "After the Company. They built the Valley."*
- *Silencio.*

**Mensaje 22, variantes:**

- **A:** Tomos Street. His sister cried, then told everyone she hadn't. Thank you.
- **B:** Company Street. They did it, but nobody's painted the sign yet. Give them time; or don't.
- **Silencio:** They called it New Street in the end. Nobody minds. Nobody asked them either, for a long time.

| # | Momento | Mensaje |
| --- | --- | --- |
| 23 | Primer récord batido en el acto II | That plate in Emsbach was the Company's proudest number. Year 19, I think. The men who made it got a ham each and a week's notice. |
| 24 | Pista: 20 min en el pozo Maestro | The Maestro cage brought up coal by day and men by night, same rope, same winder. Whoever ran it had to know what was on the end before they pulled. |
| 25 | Pista: 40 min en el pozo Maestro | The winder at the Maestro reads the cage. Send it something it recognises and it'll pull. Send it anything else and it waits, the way it waited the night of the fall. |
| 26 | Se despierta el pozo Maestro | The Maestro's turning. That wheel's the last thing half this Valley saw of their fathers, and now it's working for you. Make it worth something. The coast is open. |

<img src="../art/screens/act2-close/maestro-awake.png" width="560" alt="Pozo Maestro despierto con m26 en la radio">

_m26 en el juego: el pozo Maestro despierto, con la jaula y la máquina, v0.9.9. El cuadrado negro arriba a la izquierda es un fallo de dibujo, no parte del pozo._

**Apuesta (17 dic 2026, Claude, tras la tercera ronda de partidas a ciegas, v0.9.7):** las dos partidas pasaron más de una hora sin oír nada después de la etapa 2 de Grindle Row. Frases nuevas fuera del guion aprobado, en el tramo largo de los pueblos (`scripts/act2/init.lua`, `M.beats`; texto en `locale/*/act2.cfg` y `act2-south.cfg`):

| Id | Momento | Texto |
| --- | --- | --- |
| xG2 | Grindle Row usa sus primeros ladrillos | Bricks. Grindle Row hasn't laid a new course since the Company left. They'll want the whole street up and lived in before they think about anything else. |
| xBk | Panadería de la Compañía investigada antes de la etapa 3 | The chapel ledger had it all written down: grain from the allotments, bread from any furnace. Hold on to it, though. Grindle Row won't take bread until the new street's lived in, and a loaf left in a shed goes stale before the gossip does. |
| xG3 | Grindle Row llega a la etapa 3 | Grindle Row's third row has its roofs on. Now they want bread on the table and tins in the cupboard, like before the Company left. Low Kessick knows about tins; ask them. |
| xK1 | 10 min después de la etapa 2 de Grindle Row sin haber pisado Low Kessick (lo marca en el mapa) | There's another terrace south of the Maestro, in Samar: Low Kessick. Lamps in every window, every night. They'll have heard about Grindle Row by now, and they'll want the same from you. |
| xT | Los pueblos tienen la Confianza del puente de Emsbach y sigue roto (lo marca en el mapa, y desde v0.9.8 pone una marca en el tablón hasta que se rehace) | The villages have been counting what they owe you. The Emsbach bridge has been down since the winter the piers went; they reckon they could put it back now, if you asked them at the Company notice board, at the west end of the bridge over the Kessick channel. It's marked on your map. |
| xR1 | El primer tren descargado en el apeadero de un pueblo (apuesta, 17 dic 2026, Claude, v0.9.9, [pueblos.md](pueblos.md)) | A train at the halt, and the whole terrace out to unload it. My grandfather used to say you could tell a village was alive by how fast the wagons emptied. That one's alive. |

<img src="../art/screens/act2-close/halt-train.png" width="560" alt="Tren parado en Grindle Row Halt con xR1 en la radio">

_xR1 en el juego: el primer tren parado en Grindle Row Halt, con la ventana de metas al lado, v0.9.9._

Una frase que sigue en la cola cuando ya no toca no suena: xG2 y xBk si Grindle Row ya está en la etapa 3, xK1 si ya se ha pisado Low Kessick, xT si el puente ya está rehecho. Una partida de antes de v0.9.7 que ya pasó esos momentos no las oye tarde.

**Apuesta (18 dic 2026, Claude, v0.9.10, [records-impl.md](records-impl.md#tallymans-crossing-en-emsbach)):** pistas de atasco de Tallyman's Crossing, fuera del guion (en `locale/*/signals.cfg`). Su reloj empieza cuando el jugador la encuentra o, si no la ha encontrado, cuando despierta Hollow Cross, y no corre hasta que Automated rail transportation está investigada; si Tallyman's despierta antes, no suenan. m18 (al entrar en Emsbach) y xB (puente rehecho) la marcan también en el mapa.

| Id | Momento | Texto |
| --- | --- | --- |
| xT1 | 10 min (la marca en el mapa) | Emsbach weighed every ton it sent out, at Tallyman's Crossing, past the channel. Rees kept the weighbridge and the signals both. He said a coal train never minded waiting, as long as it waited in the right place. |
| xT2 | 20 min | Rees never let the second coal train up to the crossing until the first was off the weighbridge. A train held at his signal cost the Company a minute. A train stood across the through line cost it a great deal more. |

**Arreglo (17 dic 2026, Claude, v0.9.7):** la reacción a la pregunta 1 (mensaje 10) llegaba «en la siguiente entrega que usa Grindle Row», y el pueblo usa carbón cada segundo: los botones desaparecían un segundo después de salir y la respuesta quedaba en silencio sin que el jugador pudiera elegir (las dos partidas de la tercera ronda). Ahora llega con el siguiente carbón usado después de contestar, o a los 5 min si el jugador calla.

<img src="../art/screens/act2-guide/grindle-coal-goal-radio.png" width="300" alt="Pregunta 1 de Morwen con dos botones">

_La pregunta 1 en el juego, con sus dos respuestas como botones y «Or say nothing» debajo, v0.9.7 (ya con el arreglo)._

**Apuesta (18 dic 2026, Claude, v0.10.1, tras la octava ronda de partidas a ciegas):** el veterano no vio la pregunta 2 (tenía la radio cerrada) y se decidió por silencio sin que nada lo dijera. Ahora, al preguntar, la ventana de la radio sale delante y una línea en el chat dice que la respuesta son los dos botones bajo sus palabras y que callar también es responder; el botón de la radio queda pulsado mientras la pregunta sigue abierta. Si la radio pasa un minuto cerrada con la pregunta abierta, se abre otra vez (una vez por pregunta) con otra línea. Si la pregunta se decide por silencio, una nota lo dice. Código: `scripts/act2/ask.lua`; textos: `locale/*/act2.cfg` (`ask-where`, `ask-waiting`, `ask-decided-silence`).

## Acto III: la costa de Saltmouth

Aquí llega el primer giro: el canal pasa de RECORDING a LIVE. Cierra con el cargadero de mineral.

| # | Momento | Mensaje |
| --- | --- | --- |
| 27 | Llegas a Saltmouth y a Saint Orrin | Saltmouth. The oil comes up through the marsh on its own if you let it, black on the reeds. Saint Orrin's the harbour; I've owed them a visit for twelve years. |
| 28 | Primer tren a Saint Orrin. El canal pasa a LIVE | Según lo que respondiste en la pregunta 1: |

**Mensaje 28, variantes (el indicador de la radio pasa a LIVE y ya no vuelve atrás):**

- **A:** "No. I crashed here. I'm on my own." That's what you told me, back at Grindle Row. I've been listening the whole time. I'm not a recording. I never was.
- **B:** "Does it matter, if I get the trains running?" You said that to me, months ago. You got the trains running. I've been listening the whole time. I'm not a recording. I never was.
- **Silencio:** I asked if you were with the Company, and you said nothing. I've been listening to that nothing ever since. I'm not a recording. I never was.

| # | Momento | Mensaje |
| --- | --- | --- |
| 29 | Saint Orrin llega a la etapa 2 (pregunta 3 de 6) | The harbourmaster at Saint Orrin wants to know if you'll stay once this is all running. He's not the only one asking. |
| 30 | Siguiente hito tras la pregunta 3 | Según tu respuesta: |

**Respuestas a la pregunta 3:**

- *A. "I'll stay."*
- *B. "I'm only passing through."*
- *Silencio.*

**Mensaje 30, variantes:**

- **A:** People have said that to this Valley before. You're the first one who's fixed a wagon while saying it.
- **B:** Honest. The Company said it was staying, and look. Passing through and leaving it better is more than most managed.
- **Silencio:** Fair enough. I don't know if I'm staying either.

| # | Momento | Mensaje |
| --- | --- | --- |
| 31 | Ves Thornfell desde la costa | Thornfell, up on the hill. Empty since the winter the Company stopped the coal trains to make a point. If you ever feel like proving the Company wrong, that's where I'd start. |
| 32 | Primer récord batido en el acto III | The oil plate. They hit that number the month before the marsh caught fire. Nobody put up a plate for that. |
| 33 | Pista: 20 min en el cargadero de mineral | The ore staithe tipped straight into the ships' holds. The tide set the timetable, not the Company, which drove them mad. |
| 34 | Pista: 40 min en el cargadero de mineral | Nothing loads at the staithe until the water says so. Watch what the tide gauge is wired to. The Company tried to fight the sea with a clock and lost every time. |
| 35 | Se despierta el cargadero de mineral | Ore going out over the water again. You can see Number One Works from the end of the staithe. The gate's open. I'd go carefully; the Company kept its best secrets behind that wall. |

En el juego desde v0.11.2 (m31, m33–m35; m32 desde v0.11.1). **Apuesta (18 dic 2026, Claude, v0.11.2):** m33 y m34 salen a los 10 y 20 min, como las demás pistas, no a los 20 y 40. Español en `locale/es-ES/act3-close.cfg`:

| # | Español |
| --- | --- |
| 31 | Thornfell, allá arriba en la loma. Vacío desde el invierno en que la Compañía cortó los trenes de carbón como escarmiento. Si alguna vez te apetece demostrar que la Compañía se equivocaba, yo empezaría por ahí. |
| 33 | El cargadero de mineral volcaba directamente en las bodegas de los barcos. El horario lo ponía la marea, no la Compañía, y eso los volvía locos. |
| 34 | En el cargadero no se carga nada hasta que lo dice el agua. Fíjate en qué tiene cableado el mareógrafo. La Compañía intentó pelearse con el mar a golpe de reloj y perdió todas las veces. |
| 35 | Mineral saliendo otra vez por encima del agua. Desde el final del cargadero se ve Number One Works. La puerta está abierta. Yo iría con cuidado; la Compañía guardaba sus mejores secretos detrás de esa tapia. |

Fuera del guion: xTh, con la primera familia de vuelta en Thornfell ([acto3.md](acto3.md#mensajes-nuevos-fuera-del-guion)): «Smoke from a Thornfell chimney. I've had a glass on that hill for twelve years, and that's the first. Keep it lit. They're counting the days.» / «Humo en una chimenea de Thornfell. Llevo doce años con un catalejo apuntando a esa loma, y es el primero. Que no se apague. Están contando los días.»

### Pistas de Halfway Loop (apuesta, 18 dic 2026, Claude, v0.11.0)

Fuera del guion aprobado ([acto3.md](acto3.md#mensajes-nuevos-fuera-del-guion)). Salen a los 10 y 20 min junto a Halfway Loop dormida, solo con Automated rail transportation investigada; ninguna tras despertar.

| Id | Inglés | Español |
| --- | --- | --- |
| xH1 | The coast line was single track, with a loop halfway for two trains to pass. The drivers carried a brass token, and whoever held it owned the line. The question was always where you waited for it. | La línea de la costa era de vía única, con un apartadero a medio camino para que se cruzaran dos trenes. Los maquinistas llevaban un bastón piloto de latón, y quien lo tenía era el dueño de la línea. La cuestión era siempre dónde esperabas a que te lo dieran. |
| xH2 | Nobody waited in the middle of the single line at Halfway. You waited at the ends of the loop, where there was room. The Company put its signals where the line was cheapest. | En Halfway nadie esperaba en mitad de la vía única. Se esperaba en los extremos del apartadero, donde había sitio. La Compañía puso sus señales donde la línea salía más barata. |

m27–m30 y la respuesta a la pregunta 3 están en el juego desde v0.11.0, con su español en `locale/es-ES/act3.cfg`.

### Pistas y avisos del petróleo (apuesta, 18 dic 2026, Claude, v0.11.1)

Fuera del guion aprobado ([acto3.md](acto3.md#el-petróleo-en-el-juego-v0111)). xW1/xW2 a los 10 y 20 min junto a los pozos de Ebbwater dormidos, solo con Oil gathering investigada; xQ1/xQ2 igual en el muelle, con Advanced oil processing; ninguna tras despertar. xW y xQ al despertar. m32 sale con la placa del plástico (desde v0.11.1 la placa se destapa al despertar los pozos).

xW2 cambia respecto a [acto3.md](acto3.md#mensajes-nuevos-fuera-del-guion): decía «Put a fourth head back on the empty footing», que nombra la pieza que falta (la regla de las partidas a ciegas: nunca nombrar la pieza). Ahora dice que la cuarta base está vacía y que lo que vaya encima necesita su corriente.

| Id | Inglés | Español |
| --- | --- | --- |
| xW1 | My grandfather kept the Ebbwater wells. Four heads on the marsh, he said, and the still drank from all four or it sulked. The fourth went into the reeds the year of the fire, and nobody dug it out. | Mi abuelo llevaba los pozos de Ebbwater. Cuatro cabezas en la marisma, decía, y el alambique bebía de las cuatro o se enfurruñaba. La cuarta se la tragaron los juncos el año del incendio, y nadie la sacó. |
| xW2 | The still never ran on three wells. The fourth footing in the reeds is still empty, and whatever stands on it needs its own power; the Company's poles out there have been dead for years. | El alambique nunca anduvo con tres pozos. La cuarta base entre los juncos sigue vacía, y lo que se ponga encima necesita su propia corriente; los postes de la Compañía por allí llevan años muertos. |
| xW | That's the still breathing again. Ebbwater used to say you could read by its flare at midnight. Don't let them read by it. Just let them cook. | Eso es el alambique respirando otra vez. En Ebbwater decían que a medianoche se podía leer a la luz de su llama. Que no lean con ella. Que cocinen, y ya está. |
| xQ1 | Saint Orrin's refinery made three things out of every barrel and sold one of them. The harbourmaster said the other two were the Company's problem, until the day they weren't. | La refinería de Saint Orrin sacaba tres cosas de cada barril y vendía una. El capitán del puerto decía que las otras dos eran problema de la Compañía, hasta el día en que dejaron de serlo. |
| xQ2 | The light oil tank on the quay has been full since the Company left, and the refinery won't turn while one of its tanks has nowhere to go. The empty footing beside it is where the Company meant to use it up. | El tanque de petróleo ligero del muelle está lleno desde que se fue la Compañía, y la refinería no gira mientras uno de sus tanques no tenga adónde ir. La base vacía de al lado es donde la Compañía pensaba gastarlo. |
| xQ | Tankers at Saint Orrin again, or near enough. The quay men called the tank wagons "the black train". You've just given it back to them. | Petroleros en Saint Orrin otra vez, o casi. Los del muelle llamaban a los vagones cisterna «el tren negro». Se lo acabas de devolver. |
| 32 | The oil plate. They hit that number the month before the marsh caught fire. Nobody put up a plate for that. | La placa del petróleo. Llegaron a esa cifra el mes antes de que ardiera la marisma. Para eso nadie puso placa. |

## Acto IV: Number One Works

Cierra con la decisión del horno alto. Morwen nunca dice qué elegir.

En el juego desde v0.12.0 (m36–m41 y xN1). **Apuesta (19 dic 2026, Claude, v0.12.0):** m40 y m41 salen a los 10 y 20 min de atasco, como las demás pistas, no a los 20 y 40 de la tabla. m39 se oye al batir la placa `iron-2`. Español en `locale/es-ES/act4.cfg`:

| # | Español |
| --- | --- |
| m36 | Number One Works. En los libros de la Compañía todo lo de aquí dentro es «la obra», como si nunca hubiera habido otra. Casi nada de lo que hay en estas naves se hizo pensando en el Valle. |
| m37 | El libro de cuentas del horno dice que su acero era para «la obra de arriba». Sé lo que quiere decir. ¿Quieres que te lo cuente, o prefieres descubrirlo tú? |
| m38a | Una estación. En órbita, encima del Valle. La Compañía estaba construyendo una salida para la gente que le importaba, y la pagaba con carbón. Para eso era todo esto. |
| m38b | Entonces mira hacia arriba por las noches. No se esconde; es que nunca le hizo falta que la vieran desde aquí abajo. |
| m38c | Lo tomaré como un «todavía no». Ha esperado treinta años. Puede esperarte a ti. |
| m39 | Esa era la cifra del horno. Novecientas placas por minuto, año treinta y uno. La última placa que llegaron a poner. Le has ganado a la Compañía en su propio juego; aún estoy decidiendo qué me parece. |
| m40 | Mi padre decía que el horno se lo comía todo menos su propia escoria, y que era lo único con lo que se atragantaba. Busca adónde va la escoria. |
| m41 | El horno no aguanta el calor mientras sus desechos no tengan adónde ir. La Compañía los tiraba al río. Tendrás que hacerlo mejor, o por lo menos en otro sitio. |
| xN1 | Los pueblos han pagado esa calzada con pan y ladrillos, y quieren que lo sepas. Grindle Row mandó a un hombre a contar las piedras. Dice que están todas. |
| m42 | Estás en el horno. No voy a decirte qué hacer; este Valle no es más mío que tuyo. Pero dime una cosa. ¿Qué le debía la Compañía a esta gente? |
| m43a | Entonces ya sabes lo que pienso. La mano en la palanca es la tuya, no la mía. |
| m43b | Puede ser. Un trabajo también es una promesa, si lo miras de reojo. La mano en la palanca es la tuya, no la mía. |
| m43c | Sin decir nada hasta el final. La mano en la palanca es la tuya, no la mía. |

m42 y m43 están en el juego desde v0.12.2 (**apuesta, 19 dic 2026, Claude, tramo 12**): m42 al llegar al mando con el horno encendido, m43 al contestar o a los 90 s; las dos urgentes. Respuestas de la pregunta 5 en español: «Todo.» y «Nada. Era un trabajo.». El español de m42 y m43 es nuevo y Jorge no lo ha revisado; se queda, pasado a castellano: **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).

| # | Momento | Mensaje |
| --- | --- | --- |
| 36 | Cruzas la tapia de Number One Works | Number One Works. The Company's ledgers call everything in here "the work", as if there was only ever one. Most of what's on these floors was never meant for the Valley. |
| 37 | Encuentras el libro de cuentas del horno (pregunta 4 de 6) | The furnace ledger says its steel was for "the work upstairs". I know what that means. Do you want me to tell you, or would you rather find out yourself? |
| 38 | Siguiente hito tras la pregunta 4 | Según tu respuesta: |

**Respuestas a la pregunta 4:**

- *A. "Tell me."*
- *B. "I'd rather see it for myself."*
- *Silencio.*

**Mensaje 38, variantes:**

- **A:** A station. In orbit, above the Valley. The Company was building a way out for the people who mattered to it, and paying for it in coal. That's what all of this was for.
- **B:** Then keep your eyes up at night. It's not hiding; it just never needed to be seen from down there.
- **Silencio:** I'll take that as "not yet". It's waited thirty years. It can wait for you.

| # | Momento | Mensaje |
| --- | --- | --- |
| 39 | Primer récord batido en el acto IV | That was the furnace's number. Nine hundred plates a minute, year thirty-one. Last plate they ever put up. You've beaten the Company at its own game; I'm still deciding how I feel about that. |
| 40 | Pista: 20 min en el horno alto | My father said the furnace ate everything except its own slag, and that was the only thing it ever choked on. Find where the slag goes. |
| 41 | Pista: 40 min en el horno alto | The furnace won't hold heat while its waste has nowhere to go. The Company tipped it in the river. You'll have to do better than that, or at least somewhere else. |
| 42 | Llegas al mando del horno, antes de decidir (pregunta 5 de 6) | You're at the furnace. I won't tell you what to do; it's not my Valley any more than it's yours. But tell me this. What did the Company owe these people? |
| 43 | Justo después de la pregunta 5, antes de la decisión | Según tu respuesta: |

**Respuestas a la pregunta 5:**

- *A. "Everything."*
- *B. "Nothing. It was a job."*
- *Silencio.*

**Mensaje 43, variantes:**

- **A:** Then you know what I think. Your hand's on the lever, not mine.
- **B:** Maybe. A job's a promise too, if you squint. Your hand's on the lever, not mine.
- **Silencio:** Quiet to the end. Your hand's on the lever, not mine.

## Epílogo: Upcast Station

Nueve mensajes, de la hora 32 a la 36. Donde hay dos textos, el primero es para «Finish the work» y el segundo para «Give it to the villages».

| # | Momento | Finish the work | Give it to the villages |
| --- | --- | --- | --- |
| E1 | 32:00, justo después de decidir en el horno | So it burns. Listen to it; it's never sounded that sure of itself. The launch pad's behind the furnace house. | So it goes to them. Twelve wagons of the Company's best iron, rolling downhill for once. The launch pad's behind the furnace house. |
| E2 | Pista a los 20 min en la plataforma de lanzamiento | The pad's older than I am. The Company used it for one thing: sending iron up to the work, and never bringing anything back down. | (igual) |
| E3 | 32:30, despega el cohete | That's you going up. Don't look down; it's only the Valley, and it'll still be there. | (igual) |
| E4 | 33:00, entras en Upcast. Morwen aparece en el centro de mando | I told you I wasn't a recording. I never told you where I was. Relay seven is this station. Welcome upstairs. | (igual) |
| E5 | 33:10, en el centro de mando (pregunta 6 de 6) | Twelve years up here on my own. Do you want to know why I stayed? | (igual) |

**En el juego desde v0.13.0 (apuesta, 19 dic 2026, Claude):** E2 llega a los **10** min de atasco en la plataforma (no a los 20), con la pista nueva **xE2** a los 20 ([epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130)). Una partida vieja sin horno, que no tiene decisión, oye **e1s** en lugar de E1: «Number One's done with, one way or another. The launch pad's behind the furnace house.» Las pistas xU1 y xU2 llegan a los 10 y 20 min de E6. La versión española de E1–E6 está en `locale/es-ES/epilogue.cfg`.

**Respuestas a la pregunta 6:**

- *A. "Tell me."*
- *B. "You don't owe me that."*
- *Silencio.*

**E6, 33:30, los propulsores muertos. Empieza por la reacción y sigue con la pista:**

- **A:** When the Company left, they took the shuttle and the oxidiser plant's last batch. Someone had to keep the relay up so the Valley could hear a voice now and then. Turned out to be me.
- **B:** No. But you'd have earned it. Another time.
- **Silencio:** Fine. You're good at quiet. So's this place.
- **Pista, igual en los tres:** The thrusters have fuel. What they haven't had in twelve years is something to burn it with. The Company took that with them.

| # | Momento | Finish the work | Give it to the villages |
| --- | --- | --- | --- |
| E7 | 34:30, empiezas la obra o el reparto | A hundred and seventy tiles to go, and every one on the Company's drawing. Build it the way they meant it. Someone should keep the books, and I suppose that's me. | Strip the wings and drop them to the villages. Saint Orrin first; they'll know what to do with steel. I'm going down in the last pod. Tell Saint Orrin to put the kettle on. |
| E8 | 35:30, programas la salida hacia Nauvis | Set it like a timetable. The rock-breakers will keep the path clear. I'll be on the bridge, pretending I'm not nervous. | (Desde Saint Orrin, por radio.) Set it like a timetable. I can see your thrusters from the harbour wall. Half the town's out watching. |
| E9 | 36:00, órbita de Nauvis | Nauvis. Smaller than I thought. We've got a whole station and a ledger full of Company debts. Let's see what they're worth out here. | Nauvis. Saint Orrin says you're the brightest thing in the sky tonight. The kettle's on, if you ever come back down. |

**Cambio (19 dic 2026, Claude, v0.14.3, apuesta):** E7 con «Finish the work» empezaba «Eleven hundred tiles, every one on the Company's drawing», el tamaño de toda la estación; en la undécima ronda se leyó como el del plano, que son 170. Ahora: «A hundred and seventy tiles to go, and every one on the Company's drawing.»

**Coletilla de E9 si callaste en 4 o más preguntas** (desde v0.14.3, de las que la radio llegó a hacer): You never said much. That's all right. Neither did the Valley, and it turned out fine.

**Variante si callaste en 4 o más pero contestaste la 5 y la 6** (e9r, apuesta, 19 dic 2026, Claude, v0.14.4; fuera del guion aprobado): You didn't say much on the way here. You said it when it counted, at the end. That's how the Valley talks too.

## Postales después del final

Tres mensajes cortos cuando ya juegas Space Age normal, separados por varias horas de juego. Son lo único que dice la radio después de la victoria.

| # | Momento | Finish the work | Give it to the villages |
| --- | --- | --- | --- |
| P1 | Primer aterrizaje en otro planeta | Another planet. I've written it in the ledger under "assets". Don't tell anyone. | Saint Orrin heard you landed somewhere new. The harbourmaster says it doesn't count unless you bring back a postcard. |
| P2 | Un pueblo del Valle recibe 1.000 entregas | Grindle Row's still ordering bricks, even frozen as they are. Stubborn lot. I've sent down a crate from the books; don't tell the Company. | Grindle Row's on its fifth street. One's named after you now, whether you like it or not. |
| P3 | 10 horas después de P2 | Relay seven, signing off for the night. The books balance. First time in thirty years. | Relay seven's a teapot stand now. This is Morwen, from the harbour, signing off. Come home when you're tired of the stars. |
