# Prototipo jugable: estado

Estado a 17 dic 2026: **v0.9.8** en la rama `act2-trains` (sobre v0.9.7, PR 41) (`mod/the-old-company/`, `factorio_version` 2.1). Cubre el acto I entero y un primer trozo del acto II (Cwm Doran). Actualiza esta página con cada PR que cambie lo que hay en el juego.

## Cómo se juega

- **Decidido (15 dic 2026, Jorge):** se juega como **escenario**; las partidas normales no se tocan. `control.lua` no hace nada si `script.level.mod_name` no es el del mod (o el del mod de pruebas). El escenario corre freeplay por debajo; el planeta del Valle está oculto y las recetas y tecnologías propias están apagadas en data y las enciende el escenario. `test/gate_freeplay_test.lua` lo comprueba.
- **Decidido (16 dic 2026, Jorge, «cada vez más escenarios»):** en Jugar > Escenarios solo aparecen:
  - `the-old-company`: «Actos I y II (prototipo)».
  - `act-1-debug`: pruebas, con kit inicial, radio con 1 min de pausa, `/toc-wake <ruina|all>` y el patio de señales.
  - Los escenarios de pruebas automáticas (`player-test`, `signal-ruins`) viven en el mod aparte `tools/factorio/test-mod/the-old-company-tests/`. **No añadir escenarios de pruebas al mod**: van ahí.
- Factorio 2.1 **no carga** mods con `factorio_version` 2.0. El código lee `mods.base` y usa `recipe.categories` / `item.fuel_categories` de 2.1.
- En el Mac de Jorge el mod está enlazado desde la carpeta de mods al repo: carga lo que haya en la rama sacada. Tras cada merge hay que dejar su checkout en `main` con `git pull`.
- **Apuesta (16 dic 2026, Claude, a partir de «quiero que al principio te lleve un poco de la mano», Jorge tras jugar v0.9.4):** guía de inicio. Una ventana pequeña a la derecha de la radio da un paso cada vez, con su número («1 de 11»; eran 8 hasta v0.9.5), una flecha amarilla junto al jugador hacia el sitio (si está a más de 40 casillas; desde v0.9.6, hasta que el jugador llega, ver abajo) y una marca en el mapa. Los pasos: ir al lavadero, mirar la ruina, fundir hierro, fabricar y poner la pieza que falta, dejar que despierte, montar el vapor en el estanque, investigar Automatización e ir a la casa de bombas y las caleras (que se marcan en el mapa al llegar a ese paso). Un paso ya hecho se salta. Al terminar dice que desde ahí guían la radio y el plano, y se cierra al minuto. Va aparte de la radio porque Morwen nunca explica mecánicas ([radio.md](radio.md)), y nunca nombra la pieza que falta en una ruina ([ruinas.md](ruinas.md); en la casa de bombas nombra la investigación, ver abajo). Se quita en Ajustes > Ajustes de mods («Guía de inicio», por jugador). Código: `scripts/guide.lua`; textos: `locale/*/guide.cfg`. Capturas en el PR 37.
- **Apuesta (17 dic 2026, Claude, a partir de dos partidas a ciegas de v0.9.5, una de un veterano y otra de un novato):** los dos se perdieron unos 12 min después de que la guía acabara en «ver la casa de bombas y las caleras»: la casa de bombas pide una pieza que sale de investigar mucho más tarde y nada lo decía, las caleras no tienen recuadro marcado y un horno dormido no decía nada al pasar el ratón. La guía sigue ahora por todo el acto I, **11 pasos**: tras ver las dos ruinas, las caleras (pasa el ratón por los hornos y mantén los tres encendidos), la casa de bombas (su pieza sale de la investigación, después de la ciencia logística, sin nombrarla; guarda carbón lavado para su caldera, que no quema otra cosa) y el plano inclinado (se marca en el mapa al llegar a ese paso; no explica el acertijo). Cada uno con flecha y marca a su ruina, y se da por hecho cuando la ruina despierta (si ya lo está, se salta). Al final dice que desde ahí guían la radio y el plano. Otros cambios del mismo día:
  - El paso «mirar la ruina» ya no promete lo que no pasaba: dice que cada máquina dice qué entra o qué sale y que el paso sigue solo tras unos segundos allí (antes parecía que pasar el ratón lo hacía avanzar).
  - «Fundir hierro» pide unas **cincuenta** placas (antes veinte) y se da por hecho a las 50: a las 50 llega Energía de vapor y con ella los tubos, que pide la receta del lavadero. Dice que las rocas enormes dan piedra y carbón.
  - La flecha y la marca del paso del vapor señalan la orilla del estanque más cercana al jugador, no su centro (que es agua y no se podía andar hasta él).
  - Las patentes de ruina que se ven en gris (Coal washing, Company brickwork) dicen que vuelven solas cuando su ruina funciona de nuevo y que no bloquean nada más: un jugador leyó «Coal washing» bloqueada como «aún no puedo hacer el lavadero».
  - Lo que dicen las máquinas dormidas al pasar el ratón: ver [ruinas.md](ruinas.md). Pistas de atasco a los 10 y 20 min: ver [radio.md](radio.md).
  - Partidas guardadas con v0.9.5 que ya habían terminado la guía: vuelve a abrirse en el primer paso nuevo que falte (las caleras, si no han despertado); si el acto I ya está hecho, se salta en silencio y no vuelve a salir.
- **Apuesta (17 dic 2026, Claude, a partir de una segunda ronda de dos partidas a ciegas de v0.9.6, veterano y novato; las dos despertaron 2 de las 3 ruinas del acto I):** cambios en la guía de inicio, en la misma v0.9.6:
  - **Una ruina cada vez.** Al llegar a «dos ruinas más», la flecha y la marca van a las caleras (se pueden despertar ya) y la casa de bombas lleva una segunda marca, sin flecha. El paso se da por hecho al llegar a las caleras, no al ver las dos: el novato fue a las caleras, anduvo 850 casillas hasta la casa de bombas y la guía lo mandó de vuelta. El paso de las caleras ya no dice «empieza por las caleras» y la casa de bombas mantiene su marca hasta que llega su paso.
  - **La casa de bombas nombra la investigación**: Fluid handling, después de Steel processing, Automation 2 y Engine, y dice que su pieza lleva motores, que solo hace una máquina de ensamblaje. Nombra la investigación y los ingredientes, no la máquina: la regla de no nombrar la pieza ([ruinas.md](ruinas.md)) sigue en pie, y la radio ya la nombra a los 20 min (xP2). Los dos jugadores adivinaron esa ruta de memoria de Factorio vainilla; un jugador nuevo no la sabría. Debajo, una lista de esas investigaciones (más la ciencia logística) con una marca verde en cada una que termina, para que la hora de investigación tenga hitos. Y una frase de Morwen al terminar Steel processing con la casa de bombas ya en el mapa (xPs, [radio-guion.md](radio-guion.md)). Sustituye a «sale de la investigación, después de la ciencia logística, sin nombrarla» (arriba, mismo día).
  - **Carbón lavado**: el paso de la casa de bombas dice que se guarde para su carbonera y no se gaste en las máquinas propias, porque una máquina con carbón lavado no acepta carbón normal encima (el veterano se atascó así). Sin cambiar la mecánica.
  - **El vapor se da por hecho cuando una máquina de vapor del jugador da corriente** (no las de las ruinas), no al ponerla: los dos jugadores vieron avanzar el paso con la caldera aún sin agua. El texto dice que le dé algo que mover (un poste hasta una lámpara o el laboratorio).
  - **«Ya estás» solo cerca de verdad**: a menos de 12 casillas del sitio, o de la mitad del tamaño de la ruina si es mayor; más lejos, la distancia y la flecha (antes «ya estás» salía a 40 casillas, con la orilla del estanque a 33 tras unos acantilados).
  - **Lo que devuelve una ruina se dice**: al despertar cada ruina del acto I, la ventana de la guía lo dice en verde durante 20 s, y queda en el chat («Las caleras han despertado. Te devuelven Ladrillería de la Compañía: tus hornos sacan una décima parte más de ladrillos de la misma piedra»). El veterano no supo qué le habían dado las caleras.
  - **Pasos hechos antes**: si varios pasos se cumplen a la vez, el contador lo dice («11 de 11 · paso 10 ya hecho») en vez de saltar sin explicación (el veterano vio pasar del 8 al 10).
- **Apuesta (17 dic 2026, Claude, a partir de una tercera ronda de dos partidas a ciegas de v0.9.6, veterano y novato; Jorge delegó en Claude las decisiones de diseño):** los dos acabaron el acto I y el acto II fue «casi injugable a ciegas»: sin guía tras el plano inclinado, nada decía qué quería Grindle Row (dieron con el carbón probando), cuándo crecería, para qué servía la Confianza ni cuándo quería pan (lo hornearon en la etapa 2 y se les pudrió en el almacén), y la radio calló más de una hora. Es el paso 2 del orden de construcción propuesto en el PR 38 («capítulos de metas con el ajuste "Act goals"»), solo para el acto II. En v0.9.7:
  - **Metas del acto** (`scripts/goals.lua`, textos en `locale/*/goals.cfg`): un minuto después de que acabe la guía de inicio (la vea el jugador o no), una ventana propia en el mismo sitio lleva por el acto II una meta cada vez, con la flecha y la marca en el mapa de la guía y un contador («Acto II · 3 de 8»). Las metas: llegar a Grindle Row (a esa distancia lo suyo es el tren, ya con Railway; las primeras cargas pueden ir a mano), carbón hasta la etapa 2, ladrillos hasta la etapa 3 con la patente de la panadería en lista con marca, Low Kessick hasta su etapa 2 (patente de la conservera), pan y conservas en Grindle Row (el pan en horno, las conservas a mano o en ensambladora; patentes en lista), Hollow Cross, el puente de Emsbach con su precio y el pozo Maestro. Cada meta enseña su progreso en vivo: «Grindle Row · stage 2. Stage 3 after 600 Stone brick used: 247 so far», lo que le falta al almacén, la Confianza («1.200 de 1.500» en el puente), los turnos del Maestro. Una meta ya cumplida se salta; la ventana se cierra un minuto después de la última. Nunca nombra la pieza de una ruina (en Hollow Cross dice que se mire una prueba y la caseta de señales; en el Maestro, que se pase el ratón por la pizarra, la jaula y la máquina). Tiene su propio ajuste por jugador, **«Act goals»** (`toc-goals`), aparte de «Guía de inicio»: quitar el tutorial deja las metas. La guía de inicio termina diciendo que siguen las metas. Las dos ventanas van algo más a la derecha que antes (480 en vez de 440, por la escala de la interfaz) porque con la interfaz pequeña tapaban los botones «Map» y cerrar de la radio. Una partida que ya había terminado el acto II no ve la nota final al cargar.
  - **Almacén y tablón de pedidos** dicen al pasar el ratón qué quiere el pueblo y cuánto falta, la etapa y lo que le queda para la siguiente, la Confianza y qué no quiere aún; notas en el chat al llegar a la etapa 2 y cuando entra en el almacén algo de una etapa posterior. Ver [pueblos.md](pueblos.md).
  - **Pregunta 1 de Morwen sin botones (error):** la reacción llegaba con el siguiente carbón usado, y el pueblo usa carbón cada segundo, así que los botones se iban un segundo después de salir. Ahora llega con el siguiente carbón usado tras contestar, o a los 5 min si se calla ([radio-guion.md](radio-guion.md)). Una ventana de radio reconstruida recupera los botones de una pregunta abierta. La partida completa automática comprueba que los botones están al preguntar, que siguen 90 s después y que contestar trae la reacción. El mensaje que salió dos veces en una partida parece cosa del arnés de juego a ciegas: el mod lo escribe una vez.
  - **Radio en el tramo largo** del acto II: cinco frases nuevas (xG2, xBk, xG3, xK1, xT; [radio-guion.md](radio-guion.md)).
  - **Recetas que solo hace una máquina** lo dicen en su descripción: el pan «solo en un horno, como una placa», el grano solo en el huerto, las conservas a mano o en ensambladora. La patente de la panadería dice que Grindle Row quiere pan desde la etapa 3; la de la conservera, que se hacen a mano o en ensambladora.
  - **Plano inclinado y caleras** dicen un poco más al pasar el ratón ([ruinas.md](ruinas.md)).
- **Apuesta (17 dic 2026, Claude, a partir de una cuarta ronda de dos partidas a ciegas de v0.9.7, veterano y novato; Jorge delegó en Claude las decisiones de diseño):** los dos acabaron el acto I y llegaron a la meta 4 y a la 7 de 8 del acto II. En v0.9.8:
  - **Los fallos de Hollow Cross salían como errores (error):** cada prueba fallida del horario de la Compañía se escribía en el registro y el arnés de juego a ciegas la enseñaba como «Game errors» en cada turno. Fallar es la respuesta normal del acertijo: el motor solo lo escribe en los escenarios de depuración y en las pruebas de señales. Las pruebas ya solo empezaban con el jugador a menos de 140 casillas (lo vio al pasar por la vía del sur camino de Low Kessick); ahora además una prueba en marcha se para sin más si se aleja a más de 180. Ver [ruinas-senales.md](ruinas-senales.md).
  - **La caseta de señales cuenta la última prueba fallida** al pasar el ratón, con las palabras del jugador: qué trenes (como los rotula la ruina: «Company train 3 · northbound main») se encontraron y dónde («at the junction where the line from the east joins the northbound main, by the overturned wagon»), o cuál esperó demasiado o se quedó atascado, y las palancas en uso. Dice qué salió mal, nunca qué señal poner ([ruinas-senales.md](ruinas-senales.md)).
  - **Las metas del acto II se abren en cuanto despierta el plano inclinado**, en el sitio de la guía (que se cierra entonces para quien tiene las metas puestas), con lo que devolvió el plano en verde durante 20 s. Antes esperaban al minuto de la nota final de la guía, y el veterano no vio nada en pantalla durante 20 min (ver «Histórico» abajo).
  - **El tren como camino del acto II:** la primera meta dice que los pueblos quedan lejos (unas 1.700 casillas de apeadero a apeadero) y que una línea de tren desde el lado de Ermita hasta los apeaderos de los pueblos es la manera de abastecerlos; la vieja explanación de la Compañía (el camino de piedra de la vía vieja, ya en el mapa) va del apeadero de Ermita a Grindle Row por la calzada, y tres marcas con icono de vía la señalan en el mapa (apeadero de Ermita y las dos puntas de la calzada). Decidido no poner tramos de vía rota: la explanación ya es la pista visual que pide [mapa.md](mapa.md) («la vía vieja vuelve como vía real tramo a tramo»), y unas vías sueltas de la Compañía estorbarían al jugador al tender la suya sobre una línea que no va recta por la rejilla de 2 casillas.
  - **Marcas de menas:** los pasos de la electricidad y del laboratorio marcan en el mapa el cobre más cercano (los postes y el laboratorio lo llevan; el novato lo encontró escaneando el mapa); la meta del carbón marca el carbón, la piedra y el hierro de Cwm Doran, y la de los ladrillos, el carbón y la piedra. Marcas con el icono de la mena.
  - **Avisos** (`scripts/reminders.lua`, ajuste por jugador «Reminders», `toc-reminders`): una nota breve en el chat, con una alerta, cuando unas perforadoras del jugador se quedan sin mineral, cuando el almacén de un pueblo lleva 5 min sin algo que ya recibía, y cuando una investigación lleva 10 min sin avanzar (o los laboratorios 10 min sin nada que investigar con packs en el inventario). Se mira cada 10 s. Los dos se quedaron a oscuras o sin ladrillos por menas de borde agotadas y lo supieron mucho después, y la ciencia se les paró sin aviso.
  - **Tablón de obras en el mapa:** cuando los pueblos tienen la Confianza del puente, una marca lo señala en el mapa hasta que se rehace, y la frase xT dice dónde está con el nombre del juego («Company notice board, at the west end of the bridge over the Kessick channel»; [radio-guion.md](radio-guion.md)).
  - **El almacén dice lo que le falta al momento**: al meter o sacar mercancía (también con Ctrl+clic), al cerrarlo y al pasar el ratón por encima, no al segundo siguiente (los dos vieron «900 short» justo después de llenarlo). La caja de selección y la de colisión del almacén son las dos de 6×2 (comprobado en el juego); lo que vio el novato («2×2 al pasar el ratón») no se ha podido reproducir.
- Órdenes: `/toc-goto <ruina|gorge>`, `/toc-goto-washery`, `/toc-status`, `/toc-radio`, `/toc-wake`, `/toc-feed`; señales: `/toc-sig-goto`, `/toc-sig-status`, `/toc-sig-wake`.

## Textos

**Decidido (15 dic 2026):** todo el texto en `locale/` (radio.cfg, ui.cfg, act2.cfg, signals.cfg, the-old-company.cfg), en inglés (`en`) y español (`es-ES`) siempre en paralelo. Nunca cadenas en Lua. `python3 test/locale_check.py` falla si falta una clave en algún idioma. Los idiomas principales de Factorio se añaden al final.

## Acto I: Ermita Head (completo)

Mapa: ver [mapa.md](mapa.md). Inicio en la Cápsula (−910, −310), modo pacífico, menas finitas.

| Ruina | Qué hay que hacer | Recompensa |
| --- | --- | --- |
| Lavadero (primera) | Poner el lavadero (hueco 3×3; horno + 5 engranajes + 5 tubos) y darle carbón | Patente Coal washing (+20 %) y radio |
| Casa de bombas | Bomba en el pozo inundado; drena en menos de 1 min | Radio (patente Drained seams: **pendiente**) |
| Caleras | Taladros en la cantera de caliza junto a la cinta; hornos por ritmo (10 s) | Patente Company brickwork (+10 %) |
| Plano inclinado (cierre) | Cargarlo tres veces | Restaura la calzada sobre el estrecho; radio m15 y devuelve la llave Railway (sin trenes antes) |
| 2 ruinas menores | Con caja del archivo | Mensajes extra |

- **Apuesta (16 dic 2026, Claude, hilo «hasta que sea jugable»):** la casa de bombas y las caleras no tenían pistas de atasco (el guion aprobado solo las daba para las ruinas grandes), aunque la regla común de [ruinas.md](ruinas.md) las pide en todas. Ahora la radio da xP1/xP2 y xL1/xL2 a los 20 y 40 min de encontrarlas ([radio-guion.md](radio-guion.md)); desde v0.9.6, a los 10 y 20 min, como todas las pistas ([radio.md](radio.md)).
- **Apuesta (16 dic 2026, Claude, mismo hilo):** tras el lavadero nada llevaba al jugador a las demás ruinas: la casa de bombas, las caleras y el plano inclinado quedan fuera de lo cartografiado al empezar, y sus mensajes con `reveal` salían al despertarlas o a los 20 min de haberlas encontrado. Ahora, si el jugador aún no ha encontrado una ruina, su reloj de atasco empieza cuando despiertan las anteriores (casa de bombas y caleras tras el lavadero; plano inclinado tras las dos), y la primera pista la nombra y la marca en el mapa (xP1, xL1, m13). En la partida completa automática llegan a los 30, 10 y 20 min.
- Lámparas muertas (`toc-dead-lamp`) que pasan a lámparas normales al despertar.
- Sprites propios: lavadero, horno de cal, caldera de la Compañía, pozo inundado, bocamina, vagoneta, escombrera ([arte.md](arte.md)).
- Radio arriba a la izquierda con historial ([radio.md](radio.md)).

## Acto II: las tres cuencas

**Decidido (15 dic 2026, tarjeta):** el primer prototipo del acto II es «Cwm Doran completa»: Grindle Row + Hollow Cross + castillete del pozo Maestro. Código: `layout-act2.lua`, `data-act2.lua`, `scripts/act2/`, `locale/*/act2.cfg`.

**Apuestas sin confirmar:**

- Grindle Row (690, 8): almacén 6×2 abierto y tablón (combinador constante con lo que falta). Carbón 30/min; etapa 2 tras 600 de carbón (ladrillo 20/min, calle nueva). Confianza: 1 por carbón, 2 por ladrillo; todavía no se gasta.
- Preguntas de Morwen como botones bajo el mensaje; la reacción llega en el siguiente hito después de contestar (pregunta 1: el siguiente carbón usado tras contestar, o a los 5 min de silencio; desde v0.9.7). La calle nueva toma el nombre de la respuesta a la pregunta 2.
- Pozo Maestro (860, 390), primer acertijo de circuitos: el cable de la jaula a la máquina está cortado; la máquina tira si las señales de sus cables son exactamente lo que pide la pizarra. 3 turnos (50 carbón, 5 lámparas, 50 carbón). Encontrarlo devuelve la llave Circuit network ([arbol.md](arbol.md)). Cierra el acto II (m26).
- Menas de Doran: hierro 1,2M, carbón 250k, piedra 120k, cobre 150k.
- Hollow Cross en el Valle (origen (1070, 500)); ver [ruinas-senales.md](ruinas-senales.md).

### Samar, Emsbach y Low Kessick (v0.9.0, hilo «Completar el acto II»)

Código: `layout-act2.lua` (`south`, `low_kessick`), `scripts/act2/terrain.lua` (parte sur, con su propia memoria de chunks), `scripts/act2/village.lua` (ya sirve para varios pueblos), `scripts/act2/works.lua` (tablón de obras), `data-act2.lua` (grano, pan, conservas, huerto, patentes), `locale/*/act2-south.cfg`. Versión del acto II en partida: 4 (las partidas viejas reciben el sur al cargar).

**Decidido (16 dic 2026, Jorge en tarjeta):** la Confianza se gasta en un **tablón de obras con botón** junto a cada obra rota de la Compañía. Te acercas, una ventana dice qué es, cuánto cuesta y cuánta Confianza tienen los pueblos; «Ask the villages» la gasta y una cuadrilla la rehace en un minuto. Nunca se cambia por objetos.

**Apuestas sin confirmar:**

- **Samar** (cobre, Asturias) es el sur de la misma isla que Cwm Doran; **Emsbach** (carbón y piedra, Ruhr) es la tierra al este, al otro lado del canal de Kessick. Sitios leídos del mapa de la semilla 8960000 (`art/screens/nauvis/valley-8960000.png`).
- **Ramal sur de la vía vieja**: sale de la troncal en (950, −24), baja entre el pozo Maestro y Hollow Cross, pasa por Low Kessick y cruza el canal en recto (y = 840) hasta Emsbach (1500, 880).
- **Puente de Emsbach** (primera obra del tablón): roto, es un bajío que se vadea (x 1296–1424). Cuesta **1.500 de Confianza**; al rehacerlo queda terraplén con vía recta puesta de lado a lado. Ojo: al sur del canal (y ≈ 900–990) hay una franja de playa natural por la que también se puede tender vía; el puente es el atajo de la línea vieja, no una barrera total.
- **Menas**: Samar cobre 1,4M (1170, 930), carbón 200k, piedra 80k; Emsbach carbón 1,2M (1510, 950), piedra 150k.
- **Low Kessick** (1060, 770), con apeadero en la vía: mismo almacén y tablón de pedidos que Grindle Row, 3 filas de casas (8, 6, 5). Manía: deja una luz tenue en todas las ventanas desde el principio («por los que no subieron») y paga **doble Confianza por las conservas**. En la etapa 2 abre la patente «Company cannery».
- **Grindle Row**: las filas 2 y 3 pasan al oeste de la bahía (la fila 2 vieja caía en el agua en el mapa de Nauvis; las partidas que ya la tenían la conservan). Manía: el pan por debajo del **75 %** de frescura paga media Confianza (el resto de pueblos, 50 %). En la etapa 2 abre «Company bakery».
- **Etapas en el prototipo**: 1 carbón (crece tras 600), 2 + ladrillo (crece tras 600 ladrillos), 3 + pan y conservas (fila 3). La 4 (piezas) espera a la costa.
- **Pan y conservas**: el **huerto de la Compañía** (máquina de ensamblaje 2 con receta fija, aún sin sprite propio) da 4 de grano con 20 de agua en 20 s; el pan se hornea en cualquier horno (2 grano → 1 pan); las conservas, en ensambladora (2 grano + 1 placa de hierro → 2). Consumo: pan 10/min (4 de Confianza), conservas 5/min (6). Caducan solo con Space Age (pan 30 min, conservas 3 h; lo podrido se queda en el almacén para que el jugador se lo lleve). Los pueblos gastan primero lo más pasado.
- **Patentes**: «Company bakery» (huerto, grano, pan) y «Company cannery» (conservas; requiere la panadería), 100 × (roja + verde) cada una, ocultas hasta que el pueblo las pide.
- **Radio**: m17 al entrar en Samar, m18 en Emsbach (texto del guion aprobado); xB, nuevo fuera del guion, cuando los pueblos acaban el puente.
- Depuración: `/toc-goto lowkessick|emsbach|bridge`, `/toc-trust [N]`, `/toc-feed` llena los dos pueblos.

## Histórico

- **Metas del acto II un minuto después de la guía (v0.9.7, sustituido en v0.9.8):** la ventana de metas esperaba a que la guía de inicio enseñara su nota final un minuto. Una partida a ciegas de la cuarta ronda no vio nada en pantalla durante unos 20 min tras el plano inclinado; desde v0.9.8 se abren al despertar el plano inclinado.

## Lecciones

- Un elemento de interfaz no puede llamarse como una propiedad de LuaGuiElement (`text`, `caption`…): la ventana del tablón de obras se llamaba `text` y cerraba la partida al acercarse al puente de Emsbach (arreglado en 0.9.3). Solo lo pilló la partida completa con jugador (`e2e_playthrough`).

- `create_entity` falla en silencio sobre agua: probar cada ruina sin ventana tras cualquier cambio de mapa.
- No dar forma a chunks nuevos en `prepare()`: `on_chunk_generated` del acto I borra los recursos después.
- Sin `require` en tiempo de ejecución (rompe `on_init`); en `mod-lua` usar `package.loaded[...]`.
- Cambiar la semilla o el terreno solo se ve en partida nueva.

## Pendiente

- Terreno como barrera, pantalla de inicio con mapa, mapa guardado en el escenario — hilo en curso.
- Acto II: sprite propio del huerto y del tablón de obras; Tallyman's Crossing (ruina de señales 2) y la placa de récord de Emsbach (m23) sin colocar en Emsbach.
- Récords, actos III y IV, epílogo: sin empezar.
- Tubos ocultos de las ruinas. `test/control_test.lua` (viejo) falla de antes; usar `control_test2.lua` (al día desde 0.9.2: anda hasta Grindle Row en su sitio de Nauvis).

## Historial de versiones

| Versión | Fecha | Qué trajo |
| --- | --- | --- |
| 0.4.0 | 15 dic | Primera versión que carga en el Mac de Jorge (radio, `/toc-status`) |
| 0.4.1 | 15 dic | Escenario de pruebas act-1-debug |
| 0.5.0 | 15 dic | Todo el texto en locale, en y es-ES |
| 0.5.2 | 15 dic | Suelo gastado, chimenea, historial de radio |
| 0.5.7–0.5.8 | 15 dic | Casa de bombas y caleras arregladas |
| 0.5.10–0.5.11 | 15 dic | Horno de cal y sprites propios (caldera, pozo, bocamina, vagoneta, escombrera) |
| 0.7.0 | 15 dic | Acto II, fases 1 y 2 (PR 15) |
| 0.7.2 | 15 dic | Ruinas de señales y Hollow Cross en el Valle (PR 19) |
| 0.7.4 | 15 dic | Río y menas con formas naturales (PR 22, histórico) |
| 0.8.0 | 16 dic | Valle por islas (PR 23, histórico) |
| 0.8.1 | 16 dic | Terreno de Nauvis 8960000 (PR 25), capturas y jugador sin ventana (PR 26–27), menos escenarios (PR 28) |
| 0.9.0 | 16 dic | Samar, Emsbach, Low Kessick, pan y conservas, tablón de obras (puente de Emsbach) |
| 0.9.1 | 16 dic | Llaves del árbol tecnológico: railway, elevated-rail y circuit-network vuelven con sus ruinas; cinco más cerradas (PR 29) |
| 0.9.2 | 16 dic | Auditoría de jugabilidad del escenario real (`e2e_progress`, `e2e_soak`); pistas de atasco en la casa de bombas y las caleras |
| 0.9.3 | 16 dic | Partida completa automática de los actos I y II con jugador (`e2e_playthrough`); arreglado el cierre de la partida al abrir el tablón de obras; la radio lleva a cada ruina siguiente |
| 0.9.4 | 16 dic | La partida completa automática fabrica e investiga de verdad (solo la mena se da como picada a mano); estanque junto a la Cápsula para la primera máquina de vapor ([mapa.md](mapa.md)) |
| 0.9.5 | 16 dic | Guía de inicio: un paso cada vez, con flecha y marca en el mapa, hasta llegar a la casa de bombas y las caleras (apuesta) |
| 0.9.6 | 17 dic | Tras dos partidas a ciegas: la guía sigue por todo el acto I (11 pasos: caleras, casa de bombas, plano inclinado); las máquinas dormidas dicen qué entra y qué sale al pasar el ratón y el recuadro marcado dice que falta algo y de qué tamaño; pistas de la radio a los 10 y 20 min; patentes en gris que no parecen un bloqueo; tras una segunda ronda, la guía lleva primero a las caleras, nombra y marca la investigación de la casa de bombas, cuenta el vapor cuando da corriente y dice lo que devuelve cada ruina (apuestas) |
| 0.9.7 | 17 dic | Tras una tercera ronda de partidas a ciegas: metas del acto II en su propia ventana con flecha, marca y progreso en vivo, y su propio ajuste «Act goals»; el almacén y el tablón dicen qué quiere el pueblo; arreglados los botones de la pregunta 1 de Morwen; cinco frases nuevas de radio en el acto II; el plano inclinado y las caleras dicen más al pasar el ratón; las recetas de máquina dicen cuál (apuestas) |
| 0.9.8 | 17 dic | Tras una cuarta ronda de partidas a ciegas: los fallos de prueba de Hollow Cross ya no salen como errores; la caseta de señales cuenta la última prueba fallida; las metas del acto II se abren al despertar el plano inclinado; la primera meta propone el tren por la vieja explanación, marcada en el mapa; marcas de cobre, y de carbón, piedra y hierro de Cwm Doran; avisos de menas agotadas, almacén vacío e investigación parada (ajuste «Reminders»); el tablón de obras se marca en el mapa; el almacén se refresca al momento (apuestas) |
