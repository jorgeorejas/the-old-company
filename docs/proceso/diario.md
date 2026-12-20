# Diario de creación de The Old Company

Cómo se ha hecho el mod, día a día, desde el primer commit (15 dic 2026) hasta hoy (20 dic 2026): qué se probó, qué se decidió y quién, y qué se tiró.

Fuentes: el historial de git de `main` (96 commits), los 38 PR del repo (35 mergeados, 2 cerrados sin mergear, 1 abierto), [decisiones.md](../decisiones.md) y las páginas de área de `docs/`. Las citas de Jorge son las que ya están apuntadas en esas páginas. Las horas de GitHub van en UTC y las de los commits mezclan zonas, así que el diario va por días y por orden, no por horas.

Las capturas son del juego real (cliente con ventana el 15 dic; dibujadas desde el servidor sin ventana a partir del 16) y están en [`art/screens/`](../../art/screens/). Los gráficos de Factorio no se suben nunca al repo: las capturas sí, porque son nuestras.

## Cómo se trabaja

- **Jorge dirige, Claude construye.** Jorge es el director creativo y el único jugador para el que se diseña ([prd.md](../prd.md)). Decide en el chat del proyecto en claude.ai, en tarjetas de elección dentro de los hilos o contestando dentro de un boceto. Todo lo que propone Claude y Jorge no ha confirmado se marca como **apuesta** ([README.md](../README.md)).
- **Bocetos jugables.** Cada área de diseño se abre con un boceto en claude.ai: una página con un simulador pequeño y preguntas dentro, cada una con la apuesta de Claude ya marcada. Jorge contesta o acepta, y el área se cierra con un resumen de decisiones. Así se cerraron el 15 dic las ruinas, la radio, los pueblos, los récords, el mapa, las ruinas de señales y el epílogo, y el 16 dic el árbol tecnológico. Los enlaces a cada boceto están al principio de la página de su área.
- **Hilos en paralelo.** Cada tema va en su hilo de Claude Code (enlazado como «project thread» en el PR), con su rama y su PR. El 15 dic Jorge decidió que los hilos mergean sus propios PR sin esperar visto bueno ([decisiones.md](../decisiones.md)).
- **El juego se prueba en el Mac de Jorge.** El contenedor de los hilos no tiene Factorio. Las pruebas con el juego las corre una sesión de Claude Code en el Mac (Remote Control), en un worktree aparte, nunca en el checkout de Jorge ([herramientas.md](../herramientas.md)). De ahí salen los commits firmados como «Jorge Orejas»: 20 de los 21 llevan a Claude de coautor. Los 33 firmados como «Jorge» son los merges de GitHub; los 42 de «Claude» vienen de los hilos.
- **Sin ventana y sin sonido.** Desde el 16 dic, Factorio se abre siempre sin sonido y todo lo que se puede se prueba sin ventana: servidor headless, jugador simulado con `--test-scenario`, capturas dibujadas con Pillow (decisiones de Jorge del 16 dic, [herramientas.md](../herramientas.md)).
- **`docs/` manda.** Desde el PR 31 cada PR que cambia el diseño o el juego actualiza `docs/` en el mismo PR ([CLAUDE.md](../../CLAUDE.md)).

## Antes del repo: el PRD y las ocho decisiones (15 dic)

El proyecto empezó como un PRD en claude.ai, «Herencia», un mod de Factorio sobre una colonia industrial que ya fracasó: ruinas que son acertijos sin texto, una radio que cuenta qué pasó y pueblos que piden mercancías por tren ([prd.md](../prd.md)). El 15 dic Jorge tomó las ocho decisiones de partida ([README.md](../README.md)): el nombre pasa a **The Old Company**, en inglés por si se publica; ambientación en cuencas mineras europeas ficticias; radio solo guionizada; unas 36 h de arco; récords sin reinicios; dos finales; planos prohibidos dentro de las ruinas; y empezar directamente en el Valle.

Ese mismo día se cerraron casi todas las áreas de diseño con sus bocetos, la mayoría con todas las apuestas aceptadas («lo veo perfecto»), y se aprobó el guion completo de la radio de Morwen Hale con tres cambios ([radio-guion.md](../radio-guion.md)).

## 15 dic: del primer commit a dos actos jugables

### Tubería de arte: Vertex sí, isométrico por IA no

El primer commit del repo (`f1ca48b`) monta la tubería de arte con Vertex AI: un script generador, notas y pruebas de modelos (`vertex-test/`, fuera del repo desde 0.15.4). Ese día, en el hilo de sprites, Jorge rechazó las imágenes isométricas generadas por IA para los edificios (ElevenLabs: «espantosos») y decidió sprites con piezas propias sobre bases de Factorio, sin piezas del juego base tal cual ([arte.md](../arte.md)).

El flujo que quedó: Claude modela el edificio en Blender con la cámara de Factorio (ortográfica a 45°, estirada ×√2, 64 px por casilla) y una pasada de sombra; Vertex repinta ese render en el Mac de Jorge; y el repintado se recorta con la silueta exacta de Blender para que la forma y la escala no cambien. El primer edificio fue el lavadero (PR 2): tres tomas, Jorge eligió la 2. Luego se cambió el remate redondo de la chimenea por una olla de hierro y se repintó otra vez; entró la toma 4, hecha con la 2 como referencia.

| Blender (maqueta con la olla de hierro) | Vertex (toma 4, recortada; la que lleva el mod) |
| --- | --- |
| ![Lavadero en Blender](../../art/washery/blender-preview.png) | ![Lavadero repintado](../../art/washery/vertex-4-preview.png) |

Todas las tomas, con la primera maqueta: [making-of del arte](arte.md#lavadero).

<img src="../../art/docs/tomas-lavadero.png" width="720" alt="Lavadero: maqueta y tomas 1 a 6">

_El lavadero de la maqueta a la toma 6; en rojo la toma 4, la que lleva el mod (15 dic, v0.5.0)._

Los iconos siguieron el mismo camino: diez de objetos y dos de tecnología con el estilo de los de Factorio, más un estudio de los iconos del juego base de edificios y cofres para elegir los del lavadero (opción a) y la bocamina (opción c).

### El mod entra en el repo (v0.3 → v0.5)

El PR 1 trae el prototipo del acto I (v0.3: Valle, río, lavadero, casa de bombas, caleras, plano inclinado, ruinas menores, radio), un arnés de pruebas Lua sobre fengari y el estudio de Blender. El sprite del lavadero en el mod aún era el de IA rechazado; el de Blender lo sustituyó en el PR 2.

En pocas horas:

- **v0.4.0:** el mod se juega como escenario y las partidas normales no se tocan (decisión de Jorge). Primera versión que carga en el Mac de Jorge. La radio pasa a ser un botón con icono.
- **v0.5.0:** todo el texto sale a `locale/`, en inglés y español a la vez (decisión de Jorge).
- **v0.5.1–v0.5.4:** suelo gastado con bordes irregulares en vez de un rectángulo, historial de la radio, y fuera el rectángulo oscuro sobre las ruinas dormidas, que cortaba el río con bordes rectos.
- **v0.5.5–v0.5.7 (PR 6–8):** la casa de bombas no podía despertar. El pozo inundado y el motor de vapor caían sobre la orilla del arroyo y no se construían. Se vio con comprobaciones en el servidor sin ventana, una detrás de otra, hasta que la cadena entera funcionó.

### Claude aprende a jugar: servidor, e2e y capturas

El PR 9 da a Claude un Factorio propio: servidor headless con su propia carpeta de datos, cliente RCON, CLI, un servidor MCP y la primera prueba de punta a punta del acto I (9/9). La prueba encontró enseguida un fallo de diseño real: las caleras no se podían despertar (PR 10). La perforadora de la Compañía no tenía mena, una sola no da para tres hornos y la cinta empezaba en el borde pobre de la cantera.

El PR 13 añade capturas: un cliente con ventana entra en el servidor y hace fotos cuando se las pide. Desde ahí cada PR lleva sus capturas. La radio se movió arriba a la izquierda porque tapaba el minimapa (PR 14).

![Lavadero de Ermita despierto](../../art/screens/factorio-screens/washery-after.png)

*El lavadero de Ermita despierto, con el cliente en español (`art/screens/factorio-screens/`), sobre el terreno de desierto de antes de Nauvis (v0.5.9). El edificio del lavadero aún no sale en esta captura.*

![Radio arriba a la izquierda](../../art/screens/radio-left/radio.png)

*La radio en su sitio nuevo, v0.5.10 (PR 14).*

<img src="../../art/docs/radio-antes-despues.png" width="480" alt="La radio antes y después del PR 14">

_La radio antes, arriba a la derecha y con todos los mensajes a 0:00 (v0.5.9), y después, arriba a la izquierda y con la hora de cada mensaje (v0.5.10)._

### Sprites propios para todo el acto I

Horno de cal redondo (PR 12; Blender + toma 4 de Vertex, con luz cálida al arder) y, en el PR 17, caldera de la Compañía, pozo inundado, bocamina, vagoneta del plano inclinado y escombrera. Fallo conocido que se quedó: Vertex convierte en rocas el tablón de la escombrera en todas las tomas ([arte.md](../arte.md)).

![Caldera del lavadero de cerca](../../art/screens/act1-ruins/washery-boiler-close.png)

*La caldera de la Compañía en el lavadero (PR 17).*

<img src="../../art/docs/de-maqueta-a-partida.png" width="400" alt="Caldera, pozo, bocamina y vagoneta: maqueta, toma elegida y partida">

_Cuatro sprites del PR 17 de la maqueta de Blender a la partida: maqueta, toma elegida (en rojo) y recorte de una captura del juego (v0.5.11)._

### Acto II y ruinas de señales

Jorge eligió en una tarjeta el primer trozo del acto II: «Cwm Doran completa». El PR 15 (v0.7.0) trae el terreno al este de la garganta, Grindle Row (el primer pueblo, que consume carbón y ladrillos y paga Confianza), mensajes de radio con preguntas de dos botones y el pozo Maestro, la primera ruina de circuitos.

En paralelo, otro hilo midió la geometría de vías de Factorio 2.1 con scripts en el servidor ([rail-geometry-2.1.md](../rail-geometry-2.1.md); su PR 16 se cerró y el documento entró por otra rama) y construyó las cuatro ruinas de señales: trenes fantasma de la Compañía que chocan o se atascan con las señales que dejó la Compañía y pasan limpios con la solución (PR 18–19, 18/18 en el juego real). Hollow Cross se colocó en el Valle (PR 20). Jorge cerró las ruinas 1 y 2; la 3 y la 4 siguen siendo apuestas ([ruinas-senales.md](../ruinas-senales.md)).

### El Valle, primera vuelta: un río dibujado

El primer Valle era un río dibujado a mano con laderas, puentes, vado y garganta ([mapa.md](../mapa.md), Histórico). Jorge lo veía artificial y pidió formas naturales: el PR 22 (v0.7.4) le dio meandros, orillas irregulares y menas con lóbulos.

![Antes y después del río](../../art/screens/claude-project-thread-lj9jyn/valley-before-after.png)

*Antes y después del PR 22, dibujado con el código real del mod.*

No bastó. Ese mismo día, en el hilo «Diseñar el Valle como islas», Jorge decidió otra cosa: un mapa orgánico al estilo del juego, «no forcemos un valle», con mar y acantilados como barreras ([islas.md](../islas.md)).

## 16 dic: el Valle de verdad, pruebas sin ventana y jugable

### Islas, y luego Nauvis tal cual

El PR 23 (v0.8.0) hizo el Valle con el generador de mapas de Factorio: nuestro ruido de elevación con semilla fija, anclas de tierra bajo todo lo construido y un estrecho de mar entre los actos I y II. Una herramienta ordenaba semillas sin generar el mapa. Primero se eligió la 634273 de 120; luego, con más mar y costas más irregulares, la 4701609 de 600 (88 pasaban), con 4879652 y 3888804 como alternativas.

![Semilla 4701609](../../art/screens/seeds/seed-4701609.png)

*Vista previa de la semilla 4701609, la elegida para el Valle por islas (`art/screens/seeds/`).*

Duró unas horas. Jorge pidió «inspirarnos mucho en cómo lo hace Story Missions, que es muy natural» ([islas.md](../islas.md)). El PR 24, que cartografiaba la costa al empezar, se cerró sin mergear. En el PR 25 se dejó de forzar el terreno: Nauvis tal cual, con semilla fija, y el plano de los actos se movió encima de un mapa donde cabía. Jorge eligió la primera de cuatro candidatas: semilla 8960000, agua tamaño 2 y frecuencia 0,5. Ermita Head queda en la tierra grande del oeste y Cwm Doran en una isla al este, separadas por un estrecho natural de unas 130 casillas que la vía vieja cruza por un bajío.

![El Valle sobre Nauvis](../../art/screens/nauvis/valley-8960000.png)

*Semilla 8960000 con el plano de los actos encima (PR 25).*

![El estrecho](../../art/screens/valle-nauvis/estrecho.png)

*El estrecho en el juego, dibujado sin ventana (`art/screens/valle-nauvis/`).*

### Todo sin ventana

Jorge pidió abrir Factorio siempre sin sonido y probar todo sin ventana. En la misma mañana:

- **PR 26:** las capturas ya no abren Factorio. El servidor exporta lo que hay en la vista y la imagen se compone con Pillow a partir de los sprites del juego y del mod. Una tanda del acto I tarda 16–26 s.
- **PR 27:** el personaje y el jugador se prueban sin ventana (`e2e_player`, `e2e_gui`).
- **PR 28:** la lista de escenarios se queda en dos; los de pruebas automáticas pasan a un mod aparte.

![Acto I sin ventana](../../art/screens/act1-2026-12-16.png)

*Las ruinas del acto I antes y después de despertar, dibujadas desde el servidor (PR 26).*

### El mapa de la Compañía, el mar como barrera y el mapa horneado

Con el Valle ya sobre Nauvis, Jorge aprobó en una tarjeta el resto del plan «a lo Story Missions» (PR 30, v0.9.0): un plano de la Compañía que se abre al llegar, sitios que aparecen en el mapa cuando la radio los nombra y el relleno de agua bloqueado hasta que despierta el plano inclinado. El PR 32 lo probó con un jugador sin ventana. El PR 35 guardó el mapa dentro de los escenarios, como hace Story Missions: 7797 chunks horneados, 6,5 MB por escenario, y una partida nueva arranca en un segundo.

### Acto II completo, llaves y mods de fuera

- **PR 33:** Samar, Emsbach, Low Kessick (el segundo pueblo), pan y conservas con caducidad de Space Age, y el tablón de obras: Jorge decidió en una tarjeta que la Confianza se gasta en obras, y la primera es el puente de Emsbach.
- **PR 29:** llaves de la Compañía en el árbol tecnológico. Railway, Elevated rail y Circuit network vuelven cuando despierta su ruina, y cinco más quedan cerradas para ruinas futuras. Jorge cerró el área con «Lo veo bien» ([arbol.md](../arbol.md)).
- **Mods externos:** Jorge eligió «solo el pack ligero» y nada de Alien Biomes ([mods.md](../mods.md)). El PR 34 probó en la partida Abandoned Ruins (botín fuera de época, torretas enemigas) y Cargo Ships (sus vías de agua no caben en nuestro mar) ([mods-prueba.md](../mods-prueba.md)).

![Abandoned Ruins en el Valle](../../art/screens/mods-trial/ruins-turbo-furnaces.png)

*Una ruina de Abandoned Ruins con hornos eléctricos, fuera de época para el acto I (PR 34).*

### Todo el diseño, en `docs/`

El PR 31 copió al repo todo el diseño que vivía en los bocetos de claude.ai: una página por área, el registro de decisiones y la regla de mantenerlo al día. Desde ahí el repo es la referencia, no los bocetos.

### Jugable de verdad

El PR 36 (v0.9.4) es una partida completa de los actos I y II hecha por un jugador sin ventana, sin kit ni órdenes de depuración: solo anda, construye y mete cosas a mano. Salieron un cierre del juego al abrir el tablón de obras y un hueco de guía: después del lavadero nada llevaba a la casa de bombas, las caleras ni el plano inclinado. Claude propuso como apuesta que la radio nombre y marque la ruina siguiente, y un estanque junto a la Cápsula para el primer motor de vapor.

![Tablón de obras del puente de Emsbach](../../art/screens/jugable/works-board.png)

*El tablón del puente de Emsbach, que antes cerraba el juego (PR 36).*

Jorge jugó v0.9.4 y pidió: «quiero que al principio te lleve un poco de la mano». El PR 37 (v0.9.5) añade una guía de inicio como apuesta: una ventana aparte de la radio con un paso cada vez, una flecha y una marca en el mapa, ocho pasos hasta la casa de bombas y las caleras. Va aparte porque Morwen nunca explica mecánicas, y nunca nombra la pieza que falta, para que la ruina siga siendo un acertijo.

![Guía de inicio, paso 1](../../art/screens/guia-inicio/guide-start.png)

*Paso 1 de 8: la flecha apunta al lavadero, a 212 casillas (PR 37).*

## 17 dic: pruebas a ciegas

Para ver si alguien que no conoce el diseño sabe jugar, Claude lanzó partidas a ciegas: agentes con un papel (un veterano de Factorio y un novato) que juegan por turnos la partida real sin ventana, a través de un arnés de texto, sin conocer el diseño, y apuntan un diario. Antes, una lectura de lo publicado sobre tutoriales y pruebas con jugadores (el estudio de Foldit en CHI 2012, los Friday Facts de Wube sobre el tutorial de Factorio, los playtests de Valve, los comentarios de Half-Life 2) dio una lista de comprobación ([pruebas-a-ciegas.md](pruebas-a-ciegas.md#por-qué-así)). Entre otras cosas: enseñar justo cuando se puede hacer, cada canal con un solo trabajo (la radio da el sentido y la guía las instrucciones), y que quien se salte la historia pueda terminar igual.

**Ronda 1 (v0.9.5, guía de 8 pasos).** Los dos despertaron el lavadero (a los 5:34 y 6:45 de juego) y se perdieron al acabar la guía:

- La guía terminaba en «ve a ver la casa de bombas y las caleras». La casa de bombas pide una bomba que sale mucho más tarde en el árbol y nada lo decía. Las caleras no tenían recuadro marcado y un horno dormido no decía nada al pasar el ratón.
- El veterano paró a los 30 min, tras unos 14 sin rumbo; el novato, a los 27, tras 12 sin ninguna indicación. Al veterano la radio le dio 3 mensajes en media hora.
- Malentendidos que enseñaron algo: «Coal washing» en gris se leyó como «aún no puedo hacer el lavadero»; la guía pedía 20 placas y los tubos llegan a las 50; la marca del estanque caía en el agua; el orden de las dos ruinas obligaba a cruzar el mapa dos veces.

**Cambios entre rondas (v0.9.6, en curso, apuestas de Claude):** la guía sigue por todo el acto I en 11 pasos (caleras, casa de bombas y plano inclinado), pide 50 placas, las máquinas dormidas dicen qué entra y qué sale, el recuadro marcado dice que falta algo y de qué tamaño, las pistas de la radio llegan a los 10 y 20 min y las patentes en gris dicen que vuelven solas.

**Ronda 2 (guía de 11 pasos).** Los dos despertaron 2 de las 3 ruinas del acto I. El lavadero a los 5:54 y 8:35, y las caleras a los 20:54 y 23:47; las dos ya se entendían por los textos al pasar el ratón. Los dos llegaron a investigar Fluid handling (a la 1:40 y 1:45) y se pararon ante la casa de bombas por un límite del arnés, no del juego: el arnés no puede elegir la receta de una máquina de ensamblaje y el motor de la bomba solo sale de una. Puntos flojos que quedaron: la guía mandaba de las caleras a la casa de bombas y de vuelta (850 casillas cada vez), daba el vapor por hecho al poner la caldera y no al dar corriente, no nombraba la investigación de la bomba y no decía qué devuelve cada ruina. Esos cambios también entraron en v0.9.6 como apuestas, en la rama de las pruebas, aún sin PR.

**Ronda 3 (v0.9.6 con los cambios de las rondas 1 y 2).** Los dos acabaron el acto I: el veterano a la 1:08 de juego y el novato a la 1:34. El plano inclinado fue el único acertijo que confundió (la guía solo decía «míralo y pasa el ratón»). En el acto II se atascaron los dos: sin guía tras el plano inclinado, el tablón de pedidos no enseñaba qué quería el pueblo (dieron con el carbón probando), nada decía cuándo crecería ni para qué servía la Confianza, la primera pregunta de Morwen salió sin botones y caducó sola («Fine. Keep your secrets.»), y el pan horneado en la etapa 2 se pudrió en el almacén porque el pueblo no lo quería aún. El veterano lo dejó a las 2:29 tras 20 min «sin pista»; el novato, a las 3:45, con Grindle Row en la etapa 2. Jorge pidió que Claude jugara el juego él mismo y comprobara que de verdad guía, y todo eso entró en el PR 40 (v0.9.6) y el 41.

**PR 40 (v0.9.6): la guía cubre el acto I.** Lo que salió de las tres primeras rondas, como apuestas: la guía en 11 pasos hasta el plano inclinado (las caleras primero, la casa de bombas con su lista de investigaciones que se marcan al acabar, sin nombrar la pieza), las piezas dormidas dicen qué entra y qué sale, el recuadro marcado dice que falta algo y de qué tamaño, cada ruina dice lo que devuelve al despertar, el vapor cuenta cuando da corriente y las pistas de la radio llegan a los 10 y 20 min. Con el PR llegó el arnés de partidas a ciegas (`tools/factorio/play.py`, escenario `blind-play` del mod de pruebas), que repite toda la partida en cada turno porque Factorio no guarda durante una prueba. Partida completa automática 92/92.

![Paso 10 de la guía, con su lista de investigaciones](../../art/screens/playtest/guide-10-pumphouse.png)

*La casa de bombas en la guía: la investigación nombrada y marcada al terminar, la pieza no (PR 40).*

**PR 41 (v0.9.7): metas del acto II.** Ronda 4: un veterano ciego acabó el acto I en 1:21 y llegó a la meta 8 de 8 del acto II; se paró en el pozo Maestro porque el arnés aún no sabía unir cables. Jorge delegó en Claude las decisiones de diseño, y Claude añadió una ventana de metas para el acto II con flecha, marca y progreso en directo, y su propio ajuste aparte de la guía; el almacén y el tablón dicen qué quiere el pueblo y cuánto falta, y se arregló el fallo de la pregunta 1: el pueblo usa carbón cada segundo y eso contaba como «respuesta en silencio», así que los botones se iban al segundo. Partida completa 104/104.

![Meta de los ladrillos](../../art/screens/act2-guide/grindle-bricks-goal-goals.png)

*La ventana de metas en Grindle Row, etapa 2 (PR 41).*

**PR 42 (v0.9.8): el acto II se lee hasta el final.** Ronda 5: un veterano ciego **acabó los actos I y II** en 3:56 de juego, unos 330 turnos, sin poner una vía. El novato se quedó en el paso 5 por un fallo del arnés (marcas del mapa con icono de objeto), arreglado en el mismo PR. Cambios: las pruebas fallidas de Hollow Cross ya no salen como errores y la caseta de señales dice qué trenes se encontraron y dónde; las metas se abren en cuanto despierta el plano inclinado (antes había 20 min sin nada en pantalla); la primera meta propone el tren por la vieja explanación, con marcas; marcas de cobre y de las menas de Cwm Doran; avisos de perforadoras sin mena, almacenes vacíos e investigación parada. El arnés aprendió cables, combinadores, vías, paradas y horarios.

<img src="../../art/screens/act2-trains/act-goals-incline.png" width="560" alt="Las metas del acto II se abren al despertar el plano inclinado">

_Las metas se abren en cuanto despierta el plano inclinado: acto II, 1 de 8, con flecha (v0.9.8, PR 42)._

**PR 43 (v0.9.9): el acto II cierra una vez y los trenes pagan.** Lo que dejó la ronda 5: el pozo Maestro despertaba con solo la pizarra cableada (la máquina sumaba sus dos cables; la revisión probó 13 cableados en el juego real), el Maestro decía «fin del acto II» con las metas en 4 de 8, y nadie necesitó un tren. Ahora el acto acaba desde las metas, la etapa 3 gasta casi una mochila cada media hora, y un tren parado en el apeadero de un pueblo se descarga solo en el almacén con la mitad más de Confianza; meta nueva de 500 mercancías en un apeadero. Las patentes de ruina ya no salen en gris hasta que se dan, y Railway dice qué ruina la devuelve. Partida completa 117/117.

![Un tren en el apeadero](../../art/screens/act2-close/halt-train.png)

*El primer tren descargado en el apeadero de Grindle Row (PR 43).*

<img src="../../art/screens/act2-close/act2-end-goals.png" width="560" alt="Fin del acto II desde las metas">

_El acto II acaba desde las metas, «all 9 done», y Morwen habla de la línea de Emsbach (v0.9.9, PR 43)._

**Ronda 6 (v0.9.9).** Los dos tendieron vía y descargaron un tren en Grindle Row. El veterano acabó el acto I a la 1:23 y su primer tren llegó a las 2:20 («SURPRISE/DELIGHT moment», apuntó); el novato acabó el acto I a la 1:56, tendió 300 casillas de vía con el planificador y su tren llegó a las 2:54. Los dos pararon porque el arnés, con dos partidas a la vez y más de tres horas de juego, tardaba 15–20 min por turno. Quedaron pendientes: la meta no decía que el apeadero necesita una parada ni que la parada pide Automated rail transportation; la frase de la calle nueva sonaba sin ladrillos; «run out of Coal» en una perforadora a combustión parecía falta de combustible; un tren de 1.000 de carbón «descargó 200» y volvió vacío; y el arnés escondió los botones de la primera pregunta al resumir la radio.

**PR 44: prueba de riesgos del epílogo.** El epílogo era lo más arriesgado del diseño (PR 38), así que se probó en el juego antes de construir los actos III y IV, sin ventana, con Space Age, en un escenario y un mod solo de pruebas. 38 de 42 comprobaciones pasan: el Valle como planeta al que se llega, la plataforma Upcast en órbita con ruta a Nauvis, lanzar al jugador en un cohete, la cápsula en un punto exacto, la llave de planetas, la pantalla de victoria, calidad fija para los récords y cables en postes bloqueados. Ninguno de los 4 fallos bloquea el epílogo; los cambios al diseño están en [epilogo-spike.md](../epilogo-spike.md) como apuestas.

Las lecciones se aplicaron también al diseño de los actos III y IV que Jorge delegó en Claude ese día (PR 38, abierto, todo como apuesta): cada ruina dice al pasar el ratón qué entra y qué sale, el hueco dice que falta algo y siempre hay una meta siguiente visible.

## 18 dic: un tren que no se descargaba (v0.9.10)

**Ronda 7 (v0.9.9, un veterano al que le gustan los trenes).** Acabó el acto I a la 1:29 y llegó a la meta 6 de 9 del acto II, la del tren. Tendió un lazo de unas 170 vías junto a Grindle Row, una parada de carga «Doran pickup» con una cinta y una parada junto al cartel del apeadero, la renombró «Grindle Row Halt» y la movió hasta que el vagón quedó sobre el cartel. El tren llegó con 1.200 ladrillos y 30 conservas y no se descargó nada: contador 0 de 500, ningún aviso. Era la regla de v0.9.9 contra vagones llenados a mano, que pedía haber visto el tren a 100 casillas del cartel; un lazo local nunca llega. Se quedó ahí.

La prueba del acto II reproduce ahora ese lazo (mismas paradas, la del apeadero en (681, −49)), y la regla es otra: un tren se descarga si ha parado en otra parada desde su última visita al apeadero. Cuenta cualquier línea honrada y sigue sin contar un vagón aparcado y llenado a mano. Las paradas cerca del cartel dicen si son el apeadero, un tren que no se descarga dice por qué, el círculo del apeadero se ve en el suelo, y la nota del primer tren dice el total (el «200» de la sexta ronda era solo el primer segundo; los 1.000 habían entrado en el almacén). Con lo que quedaba de la sexta ronda: la meta del tren nombra Automated rail transportation, la frase de la calle nueva espera a los ladrillos, las metas de carbón y ladrillos dicen cuánto falta y qué hacer mientras, el aviso de mena dice que es la mena y hay otro de perforadoras sin combustible, y el plano inclinado dice que cuenta objetos (se decidió decirlo y no pasar a pesos). En el arnés, `research` acepta el nombre que enseña el juego y `research-list` da la lista entera; el texto roto de las llaves («when you scripted») y el ratón que solo encontraba el almacén cerca de su centro están arreglados. Todo como apuesta ([prototipo.md](../prototipo.md), [pueblos.md](../pueblos.md)). Pruebas: acto II 27/27 (con el lazo), partida completa 120/120, acto I 14/14.

| | |
| --- | --- |
| <img src="../../art/screens/polish7/halt-ring.png" width="400" alt="El círculo del apeadero en el suelo"> | <img src="../../art/screens/polish7/halt-stops.png" width="400" alt="Una parada fuera del círculo y otra dentro"> |
| _El círculo del apeadero en el suelo, con un tren en un lazo local (v0.9.10)._ | _Las paradas dicen si son el apeadero: la de arriba está a 41 casillas del cartel y no lo es (v0.9.10)._ |

La revisión de la misma versión encontró tres cosas. El nombre del almacén en el juego se había cambiado por su descripción entera (la descripción nueva iba en la línea del nombre); vuelve a llamarse «Goods shed» y la descripción va donde toca. Un tren con horario que esperaba ante una señal cerca del apeadero contaba como parado en él, y al llegar luego a la parada ya no se descargaba; ahora un tren con horario solo está en una parada cuando la parada lo retiene, y la búsqueda por cercanía queda para los trenes en manual. Y la primera parada puesta junto a un cartel se rotulaba dos veces. Una partida guardada con v0.9.9 (un tren aparcado con el registro viejo de «visto lejos») carga sin errores y el tren se descarga.

## 18 dic: los récords de la Compañía (v0.10.0)

Líneas 5 y 6 del orden de construcción ([prototipo.md](../prototipo.md)), en la rama `records`, con las decisiones de diseño delegadas en Claude. Un primer intento se cortó a medias por un error de red y dejó tres ficheros sin terminar (la lista de placas, el script y las recetas); se revisaron, se quedó casi todo y se acabó.

- **Qué entró:** las 30 placas en una lista de datos (`record-list.lua`), las de los actos I y II en el mundo (un muro de placas en Ermita Halt, que hasta ahora era solo un nombre en el bosque, y la placa de Emsbach del mejor año del carbón), la medida (media de 10 min de lo producido en el Valle), las recompensas (tecnologías ocultas de +10 % y recetas de calidad fija), el libro de cuentas de la Compañía, m12 y m23, y una línea de placas en la ventana de metas.
- **Lo que decidió la prueba de riesgos del epílogo:** la fórmula de la medida (`count = false` ya da unidades por minuto) y la calidad fija (`quality_min = quality_max`) venían comprobadas de [epilogo-spike.md](../epilogo-spike.md); aquí se calibró con cuatro hornos de piedra: 77,6/min para 75 esperados.
- **Lo que pilló el juego real y no las pruebas sin juego:** el año de la placa iba como número en el nombre de la tecnología y Factorio no cargaba. Apuntado en las lecciones de [prototipo.md](../prototipo.md).
- **Una pieza que faltaba:** Tallyman's Crossing aún no está en el Valle en esta rama, así que la placa de Emsbach espera a que el jugador llegue a Emsbach (m18) en vez de a la ruina (apuesta, [records-impl.md](../records-impl.md#la-placa-de-emsbach-m23)).
- **Pruebas:** prueba nueva `e2e_records` (9/9), el libro en `e2e_gui` (22/22), las placas del acto I en la partida completa automática (118/118), y `e2e_act1` 14/14, `e2e_act2` 24/24, `e2e_progress` 39/39, `e2e_soak` 6/6.
- **Revisión antes del commit** (otro agente, mismo día): una partida real de v0.9.9 (`origin/act2-close`, cinco ruinas despiertas) cargada con el mod nuevo, sin errores, con y sin un cofre del jugador en el sitio del muro. Cambios: el libro abierto ya no se rehacía cada 10 s volviendo arriba la lista (ahora cambia las cifras en su sitio y solo se rehace cuando una placa cambia de estado); `setup()` vuelve a poner una placa que falte en el mundo; la primera captura con un cliente de verdad ([art/screens/records/](../../art/screens/records/)) enseñó que los textos de las dos placas del muro se pisaban, así que ahora son tres líneas cortas y las placas están a 6 casillas; el libro sale delante de la guía de inicio; en español, «Receta de la Compañía» en vez de «Company grade», «tras 1:23:45 de partida» en vez de «a las 1:23:45» (es tiempo de partida, no la hora) y «Tapada hasta que vuelva a funcionar: …».
- **Pendiente de mirar jugando:** m12 dice «There's a bronze plate on that wall», pero suena con la primera placa del acto I batida, que puede ser la del lavadero o la de las caleras, que no están en el muro (resuelto en v0.14.6: m12 ya no nombra la pared). Y si el texto al pasar el ratón y «Ver en el mapa» se ven bien en una partida con ventana.

| | |
| --- | --- |
| <img src="../../art/screens/records/records-halt-wall.png" width="400" alt="El muro de placas de Ermita Halt"> | <img src="../../art/screens/records/records-ledger.png" width="400" alt="The Company Ledger abierto"> |
| _El muro de placas en Ermita Halt: el hierro batido (63/min) y el cobre contando (v0.10.0)._ | _El libro de cuentas de la Compañía: 3 de 30 placas encontradas, 1 batida (v0.10.0)._ |

## 18 dic: Tallyman's Crossing en Emsbach

### La segunda ruina de señales, en su sitio (v0.9.10)

Tallyman's Crossing, la ruina de señales 2 (decidida por Jorge el 15 dic, [ruinas-senales.md](../ruinas-senales.md)), vivía solo en el patio de pruebas. Ahora está en Emsbach, origen (1520, 900), donde acaba la vía vieja, como planeaba [records-impl.md](../records-impl.md#tallymans-crossing-en-emsbach). Jorge había delegado en Claude estas decisiones, así que todo lo nuevo va como apuesta.

- **El mapa mandó.** El plan salió de una vista a 4 casillas por píxel. Medido en el juego, bajo la línea de paso la tierra empieza en y ≈ 846 y al norte de y ≈ 813 hay mar profundo, que no se rellena nunca. La línea de paso empieza 20 casillas más al sur que en el plan, con un terraplén corto sobre la ensenada, y los trenes de paso salen antes. La línea de la báscula va de canal a canal sin cerrar ninguno.
- **Pasillos `dry`.** El motor de señales secaba y vaciaba todo el recuadro de una ruina; en Emsbach eso habría rellenado un trozo de mar y borrado lo que hubiera. Ahora solo toca los pasillos bajo la vía y el sitio de la caseta, y solo cuenta como palanca una señal dentro de ellos: las señales del jugador junto a la vía no gastan palancas, y Marrow Bank (acto III) cabe en el mismo recuadro.
- **La caseta dice qué admite** («Admits: Rail signal, Rail chain signal») y, si aún no se pueden fabricar, qué investigación las da, además de la última prueba fallida (v0.9.8). Pistas de Morwen a los 10 y 20 min de atasco (xT1, xT2), con el reloj parado hasta que las señales están investigadas; el plan decía 20 y 40, de antes de que las partidas a ciegas adelantaran todas las pistas, y m18 la marca en el mapa al entrar en Emsbach. Es una meta del acto II entre el puente y el pozo Maestro.
- **Al despertar**, el tramo al sur hasta la orilla con un tope y las dos líneas pasan a ser del jugador.

Pruebas: `e2e_signals` (la misma especificación en el patio), `e2e_act2` (en Emsbach: las 207 vías en seco, nada sobre el puente, los apeaderos ni las menas, pistas, falla, despierta) y la partida completa automática, que ya la encuentra al llegar a Emsbach.

![Tallyman's Crossing en Emsbach](../../art/screens/tallymans/tallymans-crossing.png)

*Tallyman's Crossing dormida en Emsbach: la línea de paso, la de la báscula y la caseta (v0.9.10).*

![Prueba fallida en Tallyman's Crossing](../../art/screens/tallymans/tallymans-dormant-test.png)

*Una prueba de la Compañía en marcha: los dos trenes de carbón en la línea de la báscula y la caseta arriba a la izquierda (cliente, v0.9.10).*

![El tramo al sur, despierta](../../art/screens/tallymans/tallymans-awake-south.png) ![La línea de la báscula hasta la costa](../../art/screens/tallymans/tallymans-awake-coast.png)

*Despierta: el tramo al sur con su tope de muro y «Track restored», y el extremo este de la báscula con «To the coast» (cliente, v0.9.10).*

En la revisión se cambiaron tres cosas: las pistas xT1 y xT2 a los 10 y 20 min (el plan decía 20 y 40, de antes de que las partidas a ciegas adelantaran todas las pistas) y con el reloj parado hasta investigar las señales; la comprobación de partidas viejas mira también el sitio de la caseta, y el tope de muro pasa al jugador con la vía. Se cargó una partida real de v0.9.9 con el mod nuevo: con Emsbach libre aparece la ruina, dormida y sin errores; con una vía del jugador sobre la línea de paso no se pone y la meta se da por hecha.

## 18 dic: tres ramas en una (v0.10.0)

`polish7` (v0.9.10, descarga en el apeadero), `records` (v0.10.0, los récords) y `tallymans` (v0.9.10, Tallyman's Crossing) se juntan en `polish7` como v0.10.0, con una sola entrada en los dos changelogs. Las tablas de [decisiones.md](../decisiones.md) y de versiones de [prototipo.md](../prototipo.md) llevan las filas de las tres.

Lo único que cambió al juntarlas: `records` daba la placa de Emsbach y `rail-1` al oír m18 porque Tallyman's aún no estaba en el Valle. Ahora está, y esas dos placas esperan a que despierte, como pedía el plan ([records-impl.md](../records-impl.md#la-placa-de-emsbach-m23)); m18 solo las destapa en una partida vieja que no pudo colocar la ruina. `control_test2` y `e2e_records` lo comprueban así.

Pruebas tras juntar: `locale_check` sin problemas, `control_test2`, `data_test` y `keys_test` bien, `e2e_records` 9/9, `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_signals` 23/23, `e2e_progress` 39/39, `e2e_gui` 23/23, `e2e_playthrough` 123/123 (las metas cuentan «4 de 10»), `e2e_soak` 6/6.

## 18 dic: la octava ronda y el inicio por capítulos (v0.10.1)

Un veterano jugó v0.10.0 a ciegas de punta a punta: acto I en 1:13, meta 5 de 10 del acto II a las 3:34 ([pruebas-a-ciegas.md](pruebas-a-ciegas.md#ronda-8-un-veterano-de-punta-a-punta-v0100)). Lo que salió, en la rama `polish8` (todas apuestas de Claude, en [decisiones.md](../decisiones.md)): aviso de corriente; las preguntas de Morwen abren la radio y lo dicen; las líneas «mientras tanto» al día; etapa 3 a 60 de carbón y 40 ladrillos, anunciada antes; media Confianza en la etapa 3 y puente a 4.000; oficina de dibujo en cada pueblo para las patentes; marcas en el mapa de lo que nombra la radio.

Para la Confianza se miraron las cifras antes de decidir: dos pueblos surtidos llegan a la etapa 3 con unos 5.400 (las etapas 1 y 2 no cambian), así que bajar solo la etapa 3 no basta para que el puente cueste algo; por eso también sube a 4.000. Lo que sobre queda para las obras de los actos III y IV, que hay que repreciar. Para los viajes a investigar se descartó pagar paquetes de ciencia con Confianza (Jorge decidió que no se cambia por objetos) y se eligió algo de la historia: la oficina donde la Compañía dibujaba sus patentes.

El arnés aprendió a empezar en un capítulo: `play new PARTIDA --chapter act3` empieza en el acto III con los actos I y II hechos por un guion que actúa como un jugador (`tools/factorio/chapter.py`). Factorio no guarda durante una prueba, así que el capítulo se construye en un servidor sin ventana y se guarda; cada turno lo carga con `--test-save`. Dos cosas que hubo que averiguar: un servidor sin la carpeta `saves` se cae al guardar, y una partida guardada tras `run_ticks` queda en pausa (`tick_paused`), así que al cargarla con `--test-save` los ticks no corrían y el conductor nunca empezaba. Construir el capítulo tarda unos 2,5 min; cada turno desde él, unos 2 s.

Pruebas: `locale_check` sin problemas (544 claves), `control_test2`, `data_test` y `keys_test` bien, `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_signals` 23/23, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 23/23, `e2e_soak` 6/6, `e2e_playthrough` 123/123. Partida de v0.10.0 (Grindle Row y Low Kessick en la etapa 2, 1.500 de Confianza) cargada con v0.10.1: las dos oficinas aparecen, el puente pide 4.000, la patente 50 unidades, sin errores.

![La oficina de dibujo junto al almacén de Grindle Row](../../art/screens/polish8/drawing-office.png) ![Morwen pregunta; la radio sale delante con sus dos respuestas](../../art/screens/polish8/morwen-asks.png)

## 18 dic: el terreno de la costa (v0.10.2)

Tramo 7 del orden de construcción, en la rama `act3`: el suelo de los actos III y IV y un solo horneado del mapa, antes de ninguna ruina. Las páginas de los actos III y IV se habían medido el 17 dic con la elevación de Nauvis; al leer las casillas que genera el juego salieron diferencias que la elevación no ve. La barra de Saltmouth es agua normal, no un bajío que se pise. La orilla oeste del promontorio está 50 casillas más al este de lo apuntado. El apeadero de Marrow Bank, dos pozos de crudo y parte del cargadero y del muelle caían en el agua. Y en un rincón del atraque del cargadero asomaba un banco de arena. Las tres primeras se arreglaron moviendo el sitio, la del cargadero y el muelle con terreno ganado al mar, y la del atraque dragándolo ([acto3.md](../acto3.md#terreno-en-el-juego-v0102)).

El riesgo de la marisma se cumplió: en Factorio 2.1 ni el agua poco profunda ni el barro admiten una bomba de crudo. Se tomó la salida que ya preveía la página, tierra mojada con charcas.

Para cerrar el estuario primero se probó a cambiar su agua por el agua profunda propia del mod. Funcionaba, pero en la captura se veía un borde recto donde terminaba la caja. Se cambió por una copia del agua normal que no admite relleno: no deja borde.

El mapa de Factorio va siempre centrado en (0, 0), y el promontorio de Number One Works quedaba fuera de los 4000 × 2500 de antes. Se ensanchó a 5760 × 2700 y el mod convierte en vacío lo que sobra al oeste y al norte. Las partidas viejas reciben la costa al actualizar. El horneado pasó a 10.224 chunks y 8,6 MB, y hubo que generarlo por columnas porque de una vez se pasaba del tiempo de espera de RCON.

El plano del Valle se redibujó hasta la costa, sin nombres nuevos, a partir de una vista del mapa guardado. Capturas: [`art/screens/act3-terrain/`](../../art/screens/act3-terrain/).

| Viaducto roto y estuario | La costa: marisma, barra, islote y promontorio |
| --- | --- |
| ![Viaducto](../../art/screens/act3-terrain/viaduct.png) | ![Costa](../../art/screens/act3-terrain/coast.png) |

Pruebas: `locale_check` sin problemas, `control_test2` y `data_test` bien, `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_signals` 23/23, `e2e_act3` 14/14 (nuevo, sección del terreno), `e2e_playthrough` 123/123, `e2e_soak` 6/6.

## 18 dic: la entrada del acto III (v0.11.0)

Tramo 8 del orden de construcción, en la rama `act3`. Al despertar el pozo Maestro se rehace el viaducto del estuario y la vía vieja llega hasta un tope antes de Halfway Loop. Halfway Loop, la ruina de señales que ya estaba en el patio, pasa a la costa acortada de 562 a 400 casillas, y se construye dormida hasta que se abre el acto. Para eso el motor de señales ganó un estado nuevo, «dormida», con su texto en la caseta.

Las cifras acortadas de la página no caían en los centros impares de las vías y hubo que moverlas una casilla. Con eso falla como la dejó la Compañía y despierta con la solución de siempre, tanto en el patio como en la costa.

Los dos pueblos de la entrada salen de `village.lua` con dos manías nuevas. La flota de Saint Orrin hace que el pueblo gaste el triple durante 10 min de cada 40. Marrow Bank lleva las cuentas: apunta la Confianza y la paga cada 20 min con un 10 % más. Todos los pueblos tienen ahora una etapa 4 de engranajes y motores.

La radio llega a m30. El primer tren del jugador en Saint Orrin es el giro de Morwen («I'm not a recording»): la cabecera de la radio pasa a «LIVE».

La ventana de metas tiene su primer capítulo aparte: el del acto III es una lista y no una fila de pasos. Sale al acabar el acto II, o antes si el jugador cruza el viaducto con metas del acto II abiertas.

| El viaducto rehecho, con su tope | Saint Orrin, etapa 1 |
| --- | --- |
| ![Viaducto](../../art/screens/act3-entry/viaduct.png) | ![Saint Orrin](../../art/screens/act3-entry/saint-orrin.png) |

Pruebas: `locale_check` sin problemas; `control_test2`, `data_test` y `keys_test` bien; `e2e_signals halfway-loop` 7/7; `e2e_act3` 27/27, con la sección nueva de la entrada (13 comprobaciones); `e2e_playthrough` 127/127, ampliado hasta Halfway Loop en la costa. Capturas: [`art/screens/act3-entry/`](../../art/screens/act3-entry/).

Una revisión a fondo antes de guardar encontró cuatro cosas. Las vías del viaducto se podían desmontar aunque la página decía que no; ahora están bloqueadas, como la calzada del plano inclinado. La caseta de Halfway Loop quedaba dentro de un bosquecillo, sin verse ni poder llegar a ella; ahora tiene un claro y un paso hasta la vía. La meta «Cross to Saltmouth» decía que se podía cruzar en tren, y el tren no pasa del tope; ahora dice que se cruza a pie y por qué. Y `e2e_gui` esperaba dos ruinas en el patio de señales, cuando Halfway Loop ya está en la costa.

También se añadieron pruebas: las variantes a y b de m28 y m30, que la radio sigue LIVE tras guardar y cargar, `/toc-goto halfway` en `e2e_gui` y la entrada del acto III en `e2e_soak`. Dos partidas de v0.10.2 cargaron con v0.11.0 sin errores. En una, con el Maestro despierto, el acto se abre al cargar; en la otra, del escenario real, todo queda dormido. Las capturas con interfaz (la ventana de metas y la radio LIVE) no se pudieron sacar: el cliente no escribía la imagen. Quedan dos capturas sin interfaz en [`art/screens/act3-0.11.0/`](../../art/screens/act3-0.11.0/).

Pruebas tras la revisión: `locale_check` sin problemas; `control_test2`, `data_test` y `keys_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 29/29, `e2e_signals` 23/23, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_playthrough` 127/127, `e2e_gui` 24/24 y `e2e_soak` 6/6, a unos 3.600 UPS con todo despierto.

## 18 dic: el petróleo de la costa (v0.11.1)

Tramo 9: los pozos de Ebbwater, el pueblo Ebbwater, el muelle de Saint Orrin y la llave Fluid wagon ([acto3.md](../acto3.md#el-petróleo-en-el-juego-v0111)).

Lo primero que salió al probar en el servidor: el alambique y la refinería no arrancaban, con el estado «Recipe not researched». En 2.1 una máquina no hace una receta que su fuerza no ha investigado, y las ruinas son de la fuerza del jugador. Ahora hacen copias ocultas de las recetas, solo para ellas. La otra sorpresa fue buena: el alambique y su gasómetro se conectan pegados, sin tubo, y la planta química del muelle echa su gas directamente en la conducción del pueblo.

Las posiciones de los tubos se midieron en el juego antes de escribir el sitio: dónde caen la entrada y las salidas de una refinería mirando al sur y al norte, y adónde da la salida de una bomba de crudo en cada dirección. Por eso el pozo vacío lleva un anillo de tubo: la bomba conecta mire hacia donde mire.

xW2 decía «Put a fourth head back on the empty footing», que nombra la pieza. Ahora dice que la cuarta base está vacía y que lo que vaya encima necesita su propia corriente.

La partida completa sigue ahora hasta los pozos: investiga Oil gathering, funde acero, fabrica la bomba, monta una central de vapor en una charca de la marisma a 30 casillas, tiende postes hasta el pozo vacío y pone la bomba. Los pozos despiertan y Oil processing se investiga sola con el primer crudo, como en cualquier partida.

Pruebas: `locale_check` sin problemas; `control_test2`, `data_test` y `keys_test` bien; `e2e_act3 --oil` 12/12; `e2e_act3 --entry` (la entrada, la recarga y el petróleo) 27/27; `e2e_act3` entero 39/40, con el primer tren de Saint Orrin sin descargar en 90 s una vez (pasó en las otras dos tandas: la prueba depende del horario del tren); `e2e_playthrough` 146/146; `e2e_act2` 33/33. Capturas sin interfaz en [`art/screens/act3-oil/`](../../art/screens/act3-oil/).

Revisión del mismo día, antes del commit. Con una partida real de v0.11.0 (el acto III abierto y un cofre en el muelle) cargada con el mod nuevo salieron dos fallos. Ebbwater no se construía nunca: el código contaba lo del jugador en su patio justo después de construir los pozos, y las farolas de gas de los pozos están en ese patio. Ahora cuenta los tres sitios antes de construir nada. Y un muelle que no se construye dejaba la llave Fluid wagon cerrada para siempre: ahora una ruina que no se construyó cuenta como despierta al abrirse el acto y da lo suyo. Además, los pozos y el muelle ya no despiertan antes de abrirse el acto (la patente y xW llegaban antes que la historia), y la llave no se enseña por pasar por el muelle antes de tiempo. En xW, «la luz de su antorcha» pasa a «la luz de su llama».

Las dos filas que fallaban a veces en `e2e_act3` eran de la prueba, no del juego: la placa del plástico se mira cada 10 s (`records.tick`) y la prueba la buscaba en el mismo segundo en que despertaban los pozos; ahora espera una vuelta. El tren de Saint Orrin tiene ahora 3 min, no 90 s. `e2e_soak` despierta también los pozos y el muelle.

No jugué el petróleo a ciegas con `tools.factorio.play`: llegar al acto III turno a turno son horas de partida. Lo que dice el juego lo leí como jugador: ningún texto nombra la bomba de crudo ni la planta química; el hueco dice qué entra y qué sale, y la meta gris dice qué investigación falta. Queda para la próxima ronda a ciegas.

Pruebas tras la revisión: `locale_check` sin problemas; `control_test2`, `data_test`, `keys_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 40/40, `e2e_signals` 23/23, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_playthrough` 146/146, `e2e_gui` 24/24, `e2e_soak` 6/6 (8.928 UPS en el escenario real, 3.815 con todo despierto, también los pozos y el muelle). Tres capturas con cliente en [`art/screens/act3-0.11.1/`](../../art/screens/act3-0.11.1/): los pozos dormidos, el muelle con el petrolero y los pozos despiertos junto a Ebbwater.

## 18 dic: el cierre del acto III (v0.11.2)

Tramo 10: el cargadero de mineral de Saltmouth con su mareógrafo, la llave Production science pack, Thornfell y su calzada, m31–m35 y xTh, el final del acto III y, adelantada del tramo 11, la tapia de Number One Works con su puerta ([acto3.md](../acto3.md#el-cierre-en-el-juego-v0112)).

El acertijo es el de la página: la volcadora lee el reloj de la Compañía, cuya ventana es más corta que lo que tarda en llenarse un barco, y el mareógrafo de al lado no tiene cable. Al montarlo salió un desfase de un segundo: lo que lee la volcadora es lo que se escribió en los cables el segundo anterior, y si el barco seguía la marea de este segundo, una volcadora bien cableada tiraba ocho de mineral al mar en cada marea y no despertaba nunca. Ahora el barco sigue el mismo valor que ven los cables. La otra decisión fue que el barco lleno no zarpe: espera a que baje la marea y la volcadora no tira nada mientras está atracado, para que tener reserva de sobra no castigue.

El cable del reloj va por los postes del muelle. Si todos estuvieran bloqueados no habría forma clara de cortarlo, así que el último, junto a la volcadora, se puede quitar. Ningún texto dice qué cable cambiar; m34 dice que se mire a qué está cableado el mareógrafo.

m35 dice «The gate's open». En vez de dejar la puerta cerrada y la radio diciendo lo contrario, la tapia, el postigo y la puerta se construyen ya y el cargadero la abre. Dentro no hay nada todavía, y la meta del acto IV lo dice al entrar.

Thornfell se construye con sus cuatro filas a oscuras desde el principio y su calzada es una obra más del tablón, como el puente de Emsbach; para eso cada obra lleva ahora su propia función de terreno. Su manía cuenta segundos con algo de todo en el almacén y vuelve a cero, con aviso, al quedarse sin algo.

Pruebas: `locale_check` sin problemas; `control_test2`, `data_test` y `keys_test` bien; `e2e_act3 --close` 15/15 y `e2e_act3` entero 54/54; `e2e_playthrough` 152/152 (el cargadero despierta a los 15 min de cablear el mareógrafo, con el mineral llevado a mano).

No lo jugué a ciegas: el cargadero llega tras horas de partida. La partida completa sí lo resuelve como un jugador: cablea, quita el poste y lleva el mineral a mano.

Revisión (otro agente, mismo día). Lo que se arregló:

- **Una partida vieja con algo del jugador en el cargadero no abría nunca la puerta de Number One:** el cargadero contaba como despierto y daba la llave, pero la puerta solo se abría al despertar de verdad, así que «Go into Number One Works» no se podía cumplir. Ahora el cargadero que no se construyó también abre la puerta. Probado con dos partidas guardadas con la versión anterior (`git archive` del commit de 0.11.1, la partida de `e2e_act3` con el acto III abierto, cargada en una copia): limpia, se construyen el cargadero (21 postes, 2 tolvas), la tapia (831 piezas, 8 de puerta) y la calzada rota, sin errores; con un cofre del jugador en el cargadero y otro en la línea de la tapia, ninguno de los dos se construye, el cargadero cuenta como despierto y da Production science pack, y no hay errores.
- **Nadie había comprobado que un jugador pueda cablear las piezas bloqueadas de la Compañía:** `e2e_playthrough` unía el mareógrafo y la volcadora con `connect_to` desde el script. Ahora arrastra el cable verde con `drag_wire`, la acción del jugador (en dos ticks y con `update_selected_entity`; sin eso falla también entre combinadores del jugador), y el juego lo deja.
- **La vía de la calzada de Thornfell acababa metida en el bosque del islote**, a 20 casillas del apeadero (se vio en la captura). Al rehacerla se talan los árboles entre su final y el recinto.
- **La línea roja del cable cortado seguía dibujada** junto al mareógrafo después de cablearlo; ahora se quita en cuanto tiene un cable.
- `e2e_playthrough` entra por la puerta abierta y comprueba que se cumple la meta del acto IV y que no hay muro, árbol ni agua en el paso; `e2e_soak` despierta también el cargadero y la calzada (3.219 UPS con todo despierto). `server.py` crea la carpeta `saves` (en una carpeta de pruebas nueva, guardar fallaba).

Pruebas tras la revisión: `locale_check` sin problemas (696 claves); `control_test2`, `data_test`, `keys_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 54/54, `e2e_signals` 23/23, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_playthrough` 154/154, `e2e_gui` 24/24, `e2e_soak` 6/6 (9.121 UPS en el escenario real, 3.808 con todo despierto, también el cargadero y la calzada). Tres capturas con cliente en [`art/screens/act3-0.11.2/`](../../art/screens/act3-0.11.2/): la cabeza del muelle con la volcadora, el mareógrafo y el carbonero; la puerta de Number One abierta; la calzada de Thornfell rehecha hasta el islote despejado.

No lo jugué a ciegas con `tools.factorio.play` por lo mismo que arriba. Leído como jugador: la meta manda pasar el ratón por la volcadora, el mareógrafo y el reloj; la volcadora dice que suma rojo y verde y que vuelca con T ≥ 60; el mareógrafo, que no tiene cable (como pedía el diseño, «Wire: cut»); el reloj, que su cable va por los postes; el último poste es el único que se puede quitar. Ningún texto nombra qué cable cambiar.

## 18 dic: docs con imágenes

Las páginas de `docs/` llevan ahora imágenes de `art/` junto al texto que explican: cada ruina con sus capturas, la evolución de cada sprite en [arte.md](../arte.md), el plano del Valle en [mapa.md](../mapa.md) y en el [README](../README.md), la guía, las metas, la radio, el libro de cuentas y los apeaderos en [prototipo.md](../prototipo.md), y capturas de cada ronda en [pruebas-a-ciegas.md](pruebas-a-ciegas.md). Cada imagen lleva un pie que dice qué enseña y de qué versión es; las galerías van en tablas de miniaturas. El texto de diseño no cambia: solo se añaden bloques entre párrafos.

Las imágenes compuestas (plano del Valle rotulado, el Valle en tres pasos, maqueta y tomas de cada sprite, de la maqueta a la partida, la radio antes y después) salen de `python3 art/docs/make.py`, con Pillow y solo con lo que ya había en `art/`. No se movió ni renombró nada de `art/`, y no hay imágenes nuevas generadas por IA.

Se arreglaron dos pies que engañaban: en [arte.md](arte.md) los pares `act1-ruins/*-before` y `*-after` no eran «sprites vainilla / sprites propios» sino la misma ruina dormida y despierta, y la captura del lavadero de este diario es del terreno de antes de Nauvis y no enseña aún el edificio. Se dejaron fuera las capturas con fallos de dibujo (el cuadrado negro sobre el pozo Maestro, salvo en el guion de la radio, donde se avisa) y la imagen de IA rechazada fuera de su sitio en [arte.md](arte.md).

Al juntar `docs-visual` con los actos III y IV (rama `play-full`), [acto3.md](../acto3.md) recibe las capturas de `art/screens/act3-*` al final de cada tramo en el juego (terreno, entrada, petróleo y cierre), y [acto4.md](../acto4.md) las dos que ya enseñan Number One Works desde el acto III (la barra y la puerta abierta). Del acto IV y del epílogo aún no hay capturas.

## Lo que se tiró

| Qué | Cuándo | Por qué | Dónde queda |
| --- | --- | --- | --- |
| Nombre «Herencia» | 15 dic | Jorge: en inglés, por si se publica | [README.md](../README.md) |
| Sprites isométricos generados por IA | 15 dic | Jorge: «espantosos»; piezas propias sobre bases de Factorio | [arte.md](../arte.md) |
| Primer sprite del lavadero (IA) | 15 dic | Sustituido por Blender + repintado (PR 2) | Historial de git |
| Rectángulo oscuro sobre las ruinas dormidas | 15 dic | Bordes rectos que cortaban el río (PR 5) | Historial de git |
| Valle de río dibujado a mano | 15 dic | Se veía artificial; ni con meandros convenció | [mapa.md](../mapa.md), Histórico |
| Valle por islas con ruido propio | 16 dic | Jorge prefirió el terreno natural, como Story Missions | [islas.md](../islas.md) |
| Cartografiar la costa al empezar (PR 24) | 16 dic | Cerrado al pasar a Nauvis | PR 24 |
| Capturas con cliente con ventana | 16 dic | Sin ventana ni sonido; el cliente solo para la interfaz | [herramientas.md](../herramientas.md) |
| Guía de 8 pasos que acababa en «ve a ver dos ruinas» | 17 dic | Los dos jugadores a ciegas se perdieron justo después | [prototipo.md](../prototipo.md) |
| El pozo Maestro como final del acto II | 17 dic | Decía «fin del acto» con metas abiertas (ronda 5) | [prototipo.md](../prototipo.md), Histórico |
| Patentes de ruina en gris desde el principio | 17 dic | Se leían como un bloqueo en las rondas 1, 2 y 5 | [prototipo.md](../prototipo.md), Histórico |
| Tren «visto a 100 casillas» para descargar en el apeadero | 18 dic | Un lazo junto al pueblo nunca contaba (ronda 7) | [pueblos.md](../pueblos.md), Descartado |
| Línea de paso de Tallyman's desde y = 801 | 18 dic | En el juego, ahí hay mar profundo; empieza en y = 821 | [ruinas-senales.md](../ruinas-senales.md) |

## Cifras

- Del primer commit a v0.9.5: dos días (15 y 16 dic). Versiones del mod de la 0.3 a la 0.9.5 ([prototipo.md](../prototipo.md)). Hasta v0.9.10, cuatro días (15 al 18 dic).
- 96 commits en `main` a 18 dic, y 106 en `integration`. 44 PR: 35 mergeados, 2 cerrados (16 y 24) y 7 abiertos (38 a 44).
- Pruebas con el juego real en v0.9.5 (PR 37): partida completa 80/80, acto I 14/14, acto II 20/20, señales 18/18, interfaz 17/17, progreso 39/39. En v0.9.9 (PR 43): partida completa 117/117 y acto II 24/24.
- Ocho rondas de partidas a ciegas en dos días (17 y 18 dic), 14 partidas. Ver [pruebas-a-ciegas.md](pruebas-a-ciegas.md).

## 18 dic: `polish8` en `act3` (v0.11.2)

Se juntó la rama `polish8` (v0.10.1, la octava ronda) con `act3`, que queda en v0.11.2 con un solo apunte en los changelogs. Lo único que había que decidir: la etapa 4 de `act3` copiaba las cifras viejas de la etapa 3 (90 de carbón y 60 ladrillos, Confianza entera); ahora sigue las nuevas (60 y 40, media Confianza por carbón, ladrillo, pan y conservas; engranajes y motores pagan lo suyo). El inicio por capítulos sirve ya para el acto III de verdad: `play new PARTIDA --chapter act3` empieza con el viaducto rehecho y la meta «Cross to Saltmouth», y al cruzarlo a pie pasa a «Clear Halfway Loop».

Pruebas: `locale_check` sin problemas (714 claves); `control_test2`, `data_test`, `keys_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 54/54, `e2e_signals` 23/23, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_playthrough` 154/154, `e2e_gui` 24/24, `e2e_soak` 6/6.

## 19 dic: la novena ronda (v0.11.3)

Un veterano jugó a ciegas desde el inicio del capítulo del acto III (v0.11.2): 5 de las 10 metas en unos 70 min. Lo que le paró, por orden de peso: el muelle de Saint Orrin pedía Advanced oil processing (ciencia azul) y la base del capítulo no daba ni para la verde; el viaducto quedaba de ida porque las señales fijas de los extremos de Halfway Loop eran de un solo sentido; Halfway Loop pasó la prueba cuando quitó las señales del medio, sin poner ninguna; una meta opcional (Marrow Bank) ocupaba la ventana de metas con «Wake the Ebbwater Wells» abierta; y el arnés le rechazaba paradas de tren bien puestas y le dejaba vías sin empalmar sin decírselo.

Decidido (apuestas de Claude): la patente Marsh wells trae el craqueo de petróleo ligero de la Compañía y el muelle ya no pide ciencia azul (descartadas una oficina de dibujo que abaratara la escalada y una receta barata sin historia: la patente ya existía y es la llave que cuenta la historia de los pozos); las señales de los extremos reciben pareja al despertar la ruina; Halfway Loop pide 3 cruces en la vía doble y numera sus palancas; las metas obligatorias antes que las opcionales, con «Next goal >»; Ebbwater con la regla del carbón desde la etapa 3; la calzada de Thornfell a 6.000 (con 8.100 de Confianza, la de 1.000 no costaba nada); un aviso de laboratorios sin paquetes de ciencia. En el arnés, la base del capítulo pasa a tener ciencia roja y verde automática y mena, porque la ronda probó una base vacía y no el acto; las paradas y señales piden al juego el giro exacto; el planificador sale del medio de una vía con un desvío y avisa si no empalma; la radio abierta enseña solo lo nuevo. `e2e_harness` nuevo; `e2e_signals` prueba que Halfway Loop sin señales en el medio falla («alone»); `e2e_act3` sigue el muelle sin ciencia azul, las señales de pareja y la calzada a 6.000.

Pendiente: otra ronda a ciegas desde el capítulo, ahora con una base que investiga sola, para ver si el acto III se juega en el tiempo que dice [acto3.md](../acto3.md#recorrido-y-horas).

## 19 dic: el recinto y el horno del acto IV (v0.12.0)

Tramo 11, en la rama `act4` desde `act3`: los apartaderos, las tolvas y el tanque, la línea del horno alto con sus cuatro estaciones y su tablero, el hueco de la escoria, las oficinas con el libro y la pregunta 4, la calzada de Number One como obra de Confianza, m36–m41 y xN1, y el capítulo de metas del acto IV hasta el horno despierto ([acto4.md](../acto4.md#el-recinto-y-el-horno-en-el-juego-v0120)). Un intento anterior había dejado trabajo a medias sin commit (los datos, el horno, la calzada, las metas); se revisó, se quedó lo que se sostenía y se terminó.

Lo que cambió al verlo en el juego:

- **La línea no arrancaba en el servidor:** el mando del horno, copia del combinador constante, perdía claves que el juego exige. Arreglado en los datos.
- **Con un solo horno de coque, el horno alto se paraba cada pocos ciclos:** la receta del plan (10 → 8 en 8 s) daba 60 de coque por minuto en tres hornos. En una sola fila cabe uno, así que el coque pasa a 5 → 4 en 8 s: 30 por minuto, lo que come el horno.
- **Las estaciones se apagaban por ir adelantadas:** el horno de coque con la salida llena no terminaba recetas y la cuenta del minuto volvía a cero. Ahora cuenta como trabajando una estación que espera con la salida llena después de haber trabajado. El horno alto, no, porque eso es justo el atasco.
- **El reloj de atasco no arrancaba nunca:** la salida del horno se llena con 6 de escoria y el plan pedía 10. Arranca con 2. m40 y m41 a los 10 y 20 min, como las demás pistas.
- **La calzada a 2.500 se juntaba sin notarlo** con seis pueblos: sube a 6.000: una obra de verdad, como el puente de Emsbach (4.000) en el acto II.
- **En `e2e_playthrough` el jugador no consigue abrir ninguna entidad** (ni el libro ni una tolva de la Compañía), así que el evento de abrir nunca llega. El guion entrega ese evento al mismo manejador del mod, solo para el libro al que llega. El arnés de partidas a ciegas sí abre la ventana; si alguna vez no se abre, hace lo mismo por una puerta de solo prueba (`toc_blind_play.opened`). En una partida a ciegas desde el capítulo `act4`, abrir el libro da la patente y la meta avanza.
- **La parada de los apartaderos:** el nombre de una parada no se traduce. Se llama «Number One», el nombre de la obra, igual en los dos idiomas.

Pruebas: `locale_check` sin problemas (807 claves); `control_test2`, `data_test` y `keys_test` bien (`control_test` ya fallaba antes de este tramo, en la línea 16 de su propio arranque); `e2e_act4` 24/24 (unos 45 s); `e2e_act3` 53/54 con la fila del cierre esperando una sola meta del acto IV, corregida a cinco, y `e2e_act3 --close` 15/15 después; `e2e_playthrough` 167/167: tras entrar por la puerta abre el libro, funde acero y ladrillos, fabrica a mano el molino, saca carbón lavado de su propio lavadero, llena las tolvas a mano, ve encenderse las cuatro estaciones y ahogarse el horno, pone el molino en el hueco y el horno despierta al minuto. El gas del tanque es el segundo atajo declarado, contado: un tren cisterna está fuera del alcance del guion. El capítulo `act4` se construye en unos 3 min y una partida a ciegas desde él empieza fuera de la puerta con «Go into Number One Works».

No lo jugué a ciegas entero: llevar mineral, carbón lavado y gas en tren hasta los apartaderos son horas de partida. Sin hacer en este tramo: la decisión (tramo 12), la plataforma, la activación de las placas tapadas, los sprites, las lámparas muertas y la penumbra, la prohibición de planos en la caja de la ruina, `test/act4_test.lua` y las ampliaciones de `e2e_progress` y `e2e_soak`.

**Revisión del tramo (el mismo día, otra sesión de Claude).** Se leyó el cambio entero buscando fallos y se jugó. Una partida guardada de verdad con v0.11.2 (el acto III entero de `e2e_act3`, con la puerta abierta) carga con v0.12.0 sin errores: el recinto se construye, se remueve y pone los apartaderos con su parada. La misma partida con un cofre del jugador dentro de la tapia no se pisa (`skipped`, con su línea en el log) y el horno cuenta como despierto. En una partida a ciegas desde el capítulo `act4` se entra por la puerta, se abre el libro (patente y meta siguiente) y se pasa el ratón por cada pieza. Lo que salió:

- **Las dos tolvas de los apartaderos eran iguales:** el filtro solo se ve en la ventana de la tolva, y al pasar el ratón decían «Takes one thing only, what it is filtered to.» sin decir cuál. Ahora llevan su objeto dibujado en la tapa y lo dicen al pasar el ratón («Takes [mineral] Iron ore only.»); la tolva del acero también.
- **Un molino solo planeado (un fantasma) en el hueco contaba como algo puesto:** encendía el insertador del hueco y daba por hecha la meta del atasco. Ahora un fantasma, un cadáver o una cinta no cuentan.
- La meta del suministro decía «Nothing grows inside the wall»; ahora «There is nothing to mine inside the wall», que es lo que quiere decir (el español ya lo decía así).
- `e2e_act4` comprueba las dos cosas (26 filas) y `e2e_soak` tiene ahora el horno despierto con sus tolvas y su tanque llenos y la calzada de Number One en la media hora con todo despierto: 3.397 UPS.

Pruebas tras la revisión: `locale_check` sin problemas (808 claves); `control_test2`, `data_test` y `keys_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 54/54, `e2e_act4` 26/26, `e2e_signals` 23/23, `e2e_records` 9/9, `e2e_progress` 39/39, `e2e_gui` 24/24, `e2e_playthrough` 167/167, `e2e_soak` 6/6 (8.007 UPS el escenario real, 3.397 con todo despierto). Capturas con cliente en `art/screens/act4-0.12.0/`: la línea entera, el horno con el tablero encendido y los apartaderos con las tolvas marcadas.

## 19 dic: se juntan la novena ronda y el acto IV (v0.12.1)

Se juntó la rama `polish9` (v0.11.3) con `act4` (v0.12.0). Conflictos: la ventana de metas del acto IV (se queda la de `act4`, con el botón «Next goal >» escondido), los changelogs (una sola entrada 0.12.1 con lo de la novena ronda), la versión, el estado y las filas de [prototipo.md](../prototipo.md) y este diario; lo demás se juntó solo. La regla de orden de la novena ronda vale también en el capítulo del acto IV: la meta obligatoria del acto IV va primero y las opcionales del acto III que queden salen en una línea debajo; sin «Next goal >», porque cada meta del acto IV pide la anterior. La meta de los apartaderos enseña la cadena de investigación que le falta, como la de los pozos (apuesta de Claude, [acto4.md](../acto4.md), [decisiones.md](../decisiones.md)). El capítulo `act4` del arnés parte ahora de la base de la Cápsula de `polish9`, que ya hace sola la ciencia roja y la verde y tiene mena, y solo le añade dos máquinas de ensamblaje de ciencia azul. Se construye en unos 3 min (Halfway Loop despierta con su solución en 170 s, con los 3 cruces que pide ahora), y una partida a ciegas desde él empieza fuera de la puerta con «Go into Number One Works», la línea «Act III: 4 optional goals still open» debajo y sin el botón.

Pruebas: `locale_check` sin problemas (819 claves); `control_test2`, `data_test` y `keys_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 26/26, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 24/24, `e2e_harness` 15/15, `e2e_playthrough` 167/167, `e2e_soak` 6/6 (7.958 UPS el escenario real, 3.584 con todo despierto).

## 19 dic: la decisión del acto IV (v0.12.2)

Tramo 12 del orden de construcción ([prototipo.md](../prototipo.md)): el mando del horno, la pregunta 5, la ventana con los dos finales y sus efectos, la llave Quality module y las placas que esperaban a la decisión. Lo nuevo vive en `scripts/act4/decision.lua`; los pueblos aprenden a congelarse y a subir todos una etapa (`scripts/act2/village.lua`). Detalle en [acto4.md](../acto4.md#la-decisión-en-el-juego-v0122).

- **Cómo se llega:** con el horno despierto, la meta nueva `a4-control` lleva al mando. A 8 casillas suena m42 y se abre la ventana, como la del tablón de obras. Los botones siguen en gris hasta m43, que llega al contestar o a los 90 s.
- **La ventana dice más que el plan:** con «Finish the work», que los pueblos siguen pidiendo y pagando; con «Give it to the villages», los 500 de Confianza del pueblo que ya está en la última etapa y qué máquinas se quedan; en los dos, que la llave vuelve igual. Es una decisión sin vuelta atrás, y el jugador tiene que saber qué gana y qué pierde.
- **E1 se queda para el tramo 13:** E1 dice «The launch pad's behind the furnace house», y la plataforma aún no existe. La partida guarda el final, y el tramo 13 tiene que arrancar el epílogo al cargarla.
- **Solo suben los pueblos con gente:** un Thornfell vacío no tiene a quién darle una etapa.
- **Lo que costó:** nada se rompió al probar. `e2e_act4` pasó entero a la primera; la única prueba que añadí después fue la de los 500 de Confianza, que el primer intento no tocaba.

Pruebas: `locale_check` sin problemas (858 claves); `control_test2`, `data_test` y `keys_test` bien; `e2e_act4` 42/42 (la sección de la decisión en dos copias de la partida con el horno encendido, una por final, y sus recargas); `e2e_act3` 56/56 (el capítulo del acto IV tiene ahora seis metas); `e2e_act2` 33/33; `e2e_records` 9/9; `e2e_playthrough` 173/173: el jugador va al mando, contesta «Everything.» con el botón de la radio, ve abrirse los botones, pulsa «Finish the work.», ve la confirmación y confirma; llegan la llave, las ocho placas a contar y los pueblos congelados, y el horno sigue colando.

No jugado a ciegas: el capítulo `act4` del arnés llega hasta la puerta, y del horno a la decisión hay horas de trenes. Sin hacer: E1, la plataforma y el epílogo (tramo 13), los sprites del mando y de los escombros, una captura de la ventana del mando y el final «Give it to the villages» en `e2e_playthrough` (está en `e2e_act4`: en la partida completa subiría las metas del acto II que cuenta el resumen).

**Revisión de v0.12.2 (19 dic, Claude).** Revisada con otra mirada antes del commit: el código, una partida guardada con 0.12.1 (horno despierto) cargada con el mod nuevo, dos partidas a ciegas desde un capítulo nuevo del arnés (`act4-control`: el horno encendido con el despertar de depuración, el jugador a 85 casillas del mando) y capturas con cliente. Lo que salió:

- **La cuenta atrás de la cuadrilla se quedaba en «0 s»** en la ventana del mando después de desmontar el horno. Ahora la ventana dice «The furnace and its stoves are down.».
- **La línea de la meta mientras Morwen pregunta** decía «the choice opens once she has finished». Jugándolo a ciegas parecía que había que esperar a que acabara de hablar, cuando lo que espera es una respuesta. Ahora dice que hay que contestarle o callar.
- **Con «Finish the work», «Act III: 4 optional goals still open (they tick off here too)»** prometía algo imposible: las metas de Marrow Bank, Ebbwater, Thornfell y las piezas piden que crezca un pueblo, y los pueblos ya no crecen. Esas metas dejan de contar; `e2e_act4` lo comprueba.
- **Una partida vieja sin horno** (el jugador había construido dentro de la tapia) no puede decidir, así que la llave Quality module no volvía nunca. Ahora la recibe al abrirse la puerta, con las placas de la decisión.
- La partida de 0.12.1 carga sin errores: el mando dice «Lit», la meta es `a4-control`, m42, m43c a los 90 s y «Give it to the villages» funcionan.

Pruebas tras la revisión: `locale_check` sin problemas (859 claves); `control_test2`, `data_test` y `keys_test` bien; `e2e_act4` 43/43, `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 24/24, `e2e_playthrough` 173/173 y `e2e_soak` 6/6 (3.375 UPS con todo despierto).

## 19 dic: la plataforma de lanzamiento y el paso a Upcast (v0.13.0)

Tramo 13 del orden de construcción ([prototipo.md](../prototipo.md)): la última ruina del acto IV y los cinco primeros pasos del epílogo. Lo nuevo vive en `scripts/act4/pad.lua` (la plataforma), `scripts/epilogue/` (el arranque, la radio, Upcast), `data-epilogue.lua` y `layout-epilogue.lua`. Detalle en [acto4.md](../acto4.md#la-última-ruina-en-el-juego-v0130) y [epilogo-impl.md](../epilogo-impl.md#en-el-juego-v0130).

- **Lo que cambió del spike:** E3 en `on_rocket_launch_ordered`; `/toc-board` como salida si montar no sube; el silo con una copia oculta de la receta, porque una máquina no hace una receta sin investigar; `launch_rocket` con el personaje.
- **Los tubos, leídos del juego:** las conexiones de la planta química, la máquina de ensamblaje 2, el tanque y el propulsor se sacaron con una sonda antes de escribir el plano. El combustible de los propulsores pasa por uno y sigue al otro.
- **A bordo no hay inventario:** el jugador está en el centro de mando en vista remota y el personaje espera dentro; todo se pone como fantasma y el centro de mando lo levanta con lo que tiene. La meta del oxidante lo dice, y `e2e_playthrough` mete la planta en el centro de mando y la pone como fantasma.
- **La plataforma no despertaba:** la regla pedía combustible en la tolva, y el silo se lo lleva en cuanto llega. Ahora cuenta también una pieza de cohete hecha en los últimos 30 s.
- **La partida completa se quedaba esperando:** la investigación siguiente solo contaba los paquetes en la mano, y los laboratorios guardaban los suyos. Los paquetes que aparecen como hechos llevan un margen para eso.

Pruebas: `locale_check` sin problemas (941 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_epilogue` 22/22; `e2e_act4` 43/43 (la meta tras la decisión es ahora `ep-pad` y el `setup` llega a la versión 3); `e2e_act3` 56/56 (el capítulo del acto IV tiene ahora 11 metas); `e2e_playthrough` 203/203, unas 6 h 10 min de juego en 262 s, con el límite subido a 900 min. No jugado a ciegas, y sin probar con un jugador de verdad el montar con Intro y la ventana del silo (la prueba sube con `/toc-board`).

### Revisión de v0.13.0 (19 dic, Claude)

Revisión adversaria del tramo 13 antes del commit, con una partida a medias a ciegas (`play new --chapter act4-pad`, capítulo nuevo) y dos partidas de verdad hechas con 0.12.2 cargadas con 0.13.0.

- **Mirar Upcast desde el mapa contaba como llegar.** La vista remota cambia la superficie del jugador y dispara `on_player_changed_surface`: E4, las patentes y la llave de planetas sin subir. Ahora cuenta `physical_surface` (y `/toc-board` mira dónde está el personaje).
- **Un cohete vacío dejaba al jugador abajo.** Con «Give it to the villages», pulsar Launch en la ventana del silo sin montar gastaba el cohete y las tolvas no se rellenaban: 50 piezas que hacer a mano para subir. Ahora un cohete que sube sin nadie antes de que nadie haya subido se rellena con los dos finales.
- **El recolector de Upcast daba una alerta en el suelo** («collector path blocked») desde la decisión, antes de subir: su fila delantera estaba sobre baldosa. Movido una fila al borde, como pide Space Age (probado: así dice «working»).
- **Sin Space Age**, las cinco metas del epílogo salían en la lista como hechas y el final decía «Upcast Station is awake». Ya no salen, y el final dice que lo de después necesita Space Age. Una partida vieja con cosas del jugador en la caja de la plataforma tampoco arranca el epílogo (E1 nombraba una plataforma que no estaba).
- **La lista de metas** del capítulo del acto IV pasó de 11 a 21 parámetros en un texto localizado (el límite es 20): cada línea va ahora con su salto en una pieza.
- **La meta de subir** avisa de que se sube con lo que se lleva encima: a ciegas nada decía que arriba solo se construye con lo que entra en el centro de mando.
- **Lo que vio la partida a ciegas** (la plataforma, desde el mando del horno): la flecha lleva a la plataforma, el hover del hueco dice qué entra y qué sale, «Rocket fuel: not researched yet» debajo y la cadena en la meta; con la investigación hecha, una máquina 2 en el hueco con Rocket fuel despierta la plataforma en un minuto, el cohete sale en unos 5, la meta nombra `/toc-board` junto al cohete listo, y subir (Intro y Launch, en el arnés `ride` sobre el silo) lleva a Upcast con E4, la pregunta 6 y E6 al pasar el ratón por un propulsor. Los laboratorios del capítulo se quedaron sin paquetes azules al 66 % de Rocket fuel: se pusieron dos laboratorios junto a la plataforma con los paquetes del bolsillo. Space platform se completa al despertar la plataforma (su disparador de Space Age), no a bordo. A bordo el arnés no sabe mover cosas al centro de mando, así que la planta química la sigue jugando `e2e_playthrough`.
- **Sin arreglar:** las tres lámparas de la plataforma despiertan sin corriente («no power»).
- **Capturas** en `art/screens/act4-0.13.0/`: la plataforma removida (`launchpad.png`), Upcast dormida (`upcast.png`) y la radio «LIVE · Upcast Station» con E4 a bordo (`upcast-radio.png`; la guía de inicio de esa foto es la del escenario de depuración).

Pruebas tras la revisión: `locale_check` sin problemas (944 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_epilogue` 22/22, `e2e_act4` 43/43, `e2e_act3` 56/56, `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 24/24, `e2e_playthrough` 203/203, `e2e_harness` 15/15 (el arnés a ciegas, tocado para subir en el cohete) y `e2e_soak` 6/6 (2.608 UPS con todo despierto, ahora también la decisión, la plataforma y Upcast). Las dos partidas de 0.12.2 cargan sin errores: la de antes de decidir construye la plataforma dormida y, al decidir, arranca el epílogo; la decidida lo arranca al cargar, con e1v.

## 19 dic: los finales en órbita, el vuelo y la victoria (v0.13.1)

Tramo 14 del orden de construcción ([prototipo.md](../prototipo.md)), el último: los pasos 6 a 8 del epílogo y lo que pasa después del final. Lo nuevo vive en `scripts/epilogue/endings.lua` (la obra en órbita, el reparto y la salida), `scripts/epilogue/victory.lua` (la llegada y la pantalla) y `scripts/epilogue/postcards.lua`. Detalle en [epilogo-impl.md](../epilogo-impl.md#en-el-juego-v0131). Jorge dijo en el chat que no hace falta la grabación de la partida, y no se hizo.

- **Los dos finales, probados en el juego antes de escribir las pruebas:** los fantasmas de entidad se ponen sobre fantasmas de baldosa en el vacío; el centro de mando levanta primero las baldosas y luego los paneles y las torretas. `create_cargo_pod` funciona con la plataforma en pausa y la cápsula cae justo en el punto pedido; la caja que deja se quita al llegar.
- **El horario se adelanta a la obra:** un horario puesto antes de acabar saca a Upcast aunque esté en pausa en cuanto se despausa. El script la pausa y la vuelve a poner en la órbita del Valle. Con la obra hecha, sale con el horario que ya tenía.
- **El vuelo:** 6.000 km, unos 2 min y medio; las rompe-rocas gastan unos 120 de sus 400 cargadores y el centro de mando llega entero. La partida con jugador encontró que las puntas de las alas quedaban fuera del alcance de las rompe-rocas: llegaban a Nauvis sin 31 baldosas, 4 paneles y una torreta del plano. Ahora la Compañía tiene las torretas del plano con cargadores hasta Nauvis, y las rocas medianas a mitad de camino bajan a un tercio (la mitad del pico de Nauvis–Vulcano, como decía el comentario; el código ponía vez y media). Las dos pruebas piden que el plano llegue entero (en la revisión, que pierda como mucho un panel o una torreta: ver abajo).
- **Las imágenes:** las postales y las dos pantallas de victoria salen de capturas del juego (Upcast con el plano hecho, el relé 7, una sala del ala en Grindle Row, y capturas viejas de Staithe, Cwm Doran y Thornfell), compuestas por `tools/factorio/postcards.py`. Las torretas salen como recuadros, porque el dibujo sin ventana no sabe pintarlas.
- **Capturas** en `art/screens/epilogue-0.13.1/`.

Pruebas: `locale_check` sin problemas (1.023 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_epilogue` 43/43 (antes 22), `e2e_act4` 43/43, `e2e_playthrough` 212/212 (antes 203). El capítulo `epilogue` se construye y arranca con E7 oída, el plano marcado, la meta `ep-finish` y el cohete listo. De paso, el capítulo `act4-control` (y los que van sobre él) daba el libro de las oficinas por no leído, porque su apertura pide un jugador; ahora lo da por leído.

**Revisión de v0.13.1 (otro agente, mismo día).** Partida vieja de verdad: `git archive` de e75259f, capítulo `act4-pad` construido con 0.13.0 y dos partidas guardadas con ese mod (Upcast dormida y Upcast ya despierta), cargadas en copia con el mod nuevo: sin errores; `setup` del epílogo en versión 2, 4 rompe-rocas y 10 armazones; la despierta empieza su obra al segundo (E7, 160 fantasmas de baldosa y 16 de entidad, meta `ep-finish`, en pausa en la órbita del Valle), la dormida espera; Nauvis tranquilo. Partida a ciegas desde el capítulo `epilogue` (`play`): subir en el cohete, meter las piezas en el centro de mando, poner horario a Nauvis y llegar, solo con lo que enseña el juego. Lo que salió y se arregló:

- **El capítulo `epilogue` no tenía el acto III** (las metas enseñaban el acto III, con media costa dormida) y **Upcast no podía salir**: el despertar de depuración no ponía la planta del oxidante y los propulsores se quedaban secos («not enough thrust»). Ahora el capítulo juega los actos III y IV como `act4-pad` y deja la planta química con oxidante en el hueco.
- **La partida a ciegas en una plataforma:** leía el inventario vacío (el personaje espera dentro del centro de mando), contaba el vacío como agua y no sabía poner el horario de la plataforma. Arreglado en `blind_play.lua` y `play.py`.
- **Tras la victoria, «You didn't answer Morwen…» sin Morwen:** una pregunta abierta (la 6, o la reacción pendiente de la 3) se decidía después de Nauvis, el aviso salía y su reacción no sonaba nunca. Ahora la llegada cierra las preguntas abiertas y una reacción tras la victoria se calla (apuesta en [decisiones.md](../decisiones.md)).
- **La pantalla de victoria decía dos tiempos:** «Play time: 2:04» bajo el «Time played: 02:25:41» del propio juego. El tiempo de la placa, la nota, el Ledger y la pantalla sale ahora de `game.ticks_played`, como el del juego.
- **La ventana «Drop to the villages» se rehacía cada segundo** (un clic podía perderse entre pulsar y soltar): ahora solo cuando cambia algo.
- **`e2e_act3` esperaba 11 metas del acto IV** (ahora son 15).
- **Las rocas:** en una de cuatro pruebas, una roca se llevó un panel del plano por el camino. A un cuarto del pico hubo vuelos sin una roca para las rompe-rocas, así que la ruta se queda a la mitad y las pruebas admiten perder un panel o una torreta.

Capturas con cliente (sin sonido) en `art/screens/act4-0.13.1/`: Upcast con el plano hecho y la meta «Set a course for Nauvis», la pantalla de victoria y la primera postal en la radio (detrás de la ventana de victoria, que no se cierra por script). No se jugó a ciegas el final de los pueblos: el capítulo es de «Finish the work»; lo cubre `e2e_epilogue` sin jugador.

Pruebas tras la revisión: `locale_check` sin problemas (1.023 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 43/43, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_epilogue` 43/43 (dos veces), `e2e_playthrough` 212/212, `e2e_gui` 24/24, `e2e_soak` 6/6 (2.633 UPS con todo despierto).

## 19 dic: el arco entero, del acto I a la victoria (v0.14.0)

Tramo 15 del orden de construcción ([prototipo.md](../prototipo.md)), el último: `e2e_playthrough` y `e2e_soak` del arco entero. Jorge dijo en el chat que al final no hace falta la repetición (la grabación con el sistema de repeticiones de Factorio), y no se hizo.

- **Los dos finales en la partida con jugador.** `e2e_playthrough` ya jugaba del acto I a la victoria con «Finish the work». Ahora juega también «Give it to the villages»: un segundo escenario del mod de pruebas, `playthrough-villages`, con el mismo mapa (un enlace al `blueprint.zip` de `playthrough`), y las dos partidas corren a la vez, cada una en su carpeta. Hasta el mando del horno son la misma partida; los pasos de un solo final van marcados en `playthrough_test.lua`. Una prueba con `--test-scenario` no puede guardar y cargar, así que no se bifurca en la decisión: son dos partidas.
- **Lo que comprueba el final de los pueblos:** cada pueblo con gente una etapa más (Grindle Row, ya en la última, recibe Confianza), los pueblos sin congelar, la cuadrilla que desmonta el horno y las estufas al minuto y deja escombros, e1v; en órbita e7v, ni un fantasma del plano, un plano propio que se queda, el planificador de deconstrucción sobre los diez armazones, las diez piezas en el centro de mando, cinco cápsulas desde la ventana del reparto, sus salas y etapas, la cápsula de Morwen con el relé vacío y la radio en Saint Orrin, e8v, Nauvis con e9v y sin e9f, y la pantalla de victoria.
- **Arreglado: la cuarta cápsula.** El centro de mando de Space Age suelta tres cápsulas a la vez. Con cinco pueblos con gente, la cuarta y la quinta decían «There is nothing to drop now.» y no bajaban (`e2e_epilogue` solo bajaba dos). Ahora esperan escotilla con sus dos piezas apartadas, la fila dice «Waiting for a hatch» y bajan solas en cuanto llega otra (apuesta en [decisiones.md](../decisiones.md)).
- **Arreglado: la calzada de Number One en partidas viejas.** `e2e_migrate`, nuevo, saca de git el mod de 0.10.0 (`origin/polish7`), 0.11.2 (`act3`) y 0.12.1, juega con él dos partidas por versión (el escenario real 20 min; la de depuración con todo lo que sabía despertar) y las carga en copia con el mod nuevo. En la de 0.10.0, rehacer la calzada de Number One paraba el juego: los chunks de allí no se habían hecho nunca y una baldosa de un chunk sin hacer no se puede leer. Ahora se hacen antes. Las seis partidas cargan sin errores, las ruinas guardan su estado y en las de depuración se juega hasta Upcast despierta.
- **Un tropiezo de las pruebas:** en Lua 5.2 dos cierres iguales sin variables propias pueden ser el mismo objeto, y las marcas de «solo este final» se pisaban. Ahora son tablas. Y las dos partidas a la vez escribían el mismo `mod-settings.dat`: cada una tiene su carpeta de mods.
- **`e2e_soak` pide 2.000 UPS** (antes 120): 3.144 con todo el arco despierto y 7.179 en el escenario real.
- **Sin capturas:** lo nuevo es la fila «Waiting for a hatch» de una ventana anclada a la del centro de mando, que el dibujo sin ventana no pinta.

Pruebas: `locale_check` sin problemas (1.025 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 43/43, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_playthrough` 427/427 (212 con «Finish the work» y 215 con «Give it to the villages», 349 s), `e2e_gui` 24/24, `e2e_soak` 6/6 (3.144 UPS con todo despierto), `e2e_epilogue` 43/43, `e2e_harness` 15/15 y `e2e_migrate` 24/24 (las seis partidas viejas).

## 19 dic: tras la décima ronda a ciegas (v0.14.1)

Un veterano jugó el acto IV y el epílogo desde la puerta de Number One (capítulo `act4`, v0.14.0): 11 de 14 metas en unos 205 turnos, hasta las 4:32 de juego. Se quedó a bordo de Upcast con 26 de 170 baldosas del plano y sin forma de bajar. Los hallazgos y lo que cambió están en [pruebas-a-ciegas.md](pruebas-a-ciegas.md#ronda-10-un-veterano-en-el-acto-iv-y-el-epílogo-v0140); las apuestas, en [decisiones.md](../decisiones.md). Rama `polish10`.

- **El plano de «Finish the work».** Ahora el cimiento lo sube la Compañía en sus cohetes, 50 baldosas cada 2 min, y las metas dicen antes de subir qué pide el plano. El jugador sube los paneles y las torretas.
- **Bajar y volver.** «Drop to a planet» funciona desde Upcast parada en la órbita del Valle. El juego dejaba la cápsula a unas 250 casillas de la plataforma, entre árboles, y no avisa de esa cápsula con ningún evento. Por eso se guía al cambiar de superficie y cada segundo, y ahora baja junto a la vieja plataforma. Para volver hay cohete con los dos finales: la plataforma rellena sus tolvas, su tanque y su depósito hasta 6 lanzamientos. Probado a ciegas en el capítulo `epilogue`: `ride`, `land` y aterrizaje en (2420, 342).
- **La muerte.** Probado a ciegas en el mismo capítulo: una locomotora en automático que sale de una parada con 20 s de espera arrolla al jugador a unas 40 casillas. El turno para con «you died at …, hit by a train (a locomotive)», el chat da la causa y el sitio, la chincheta con calavera está en el mapa y «Your corpses» lista el cadáver. Con menos carrerilla (20 casillas) el tren no lo mató. El jugador reaparece en el punto de inicio del Valle, a unas 3.400 casillas del cadáver: así lo hace el juego, y la línea lo dice.
- **La parada «Number One».** Se probó a moverla para que el primer vagón quedara junto a las dos tolvas, y no cabe. Las paradas van de 2 en 2 casillas y los vagones de 7 en 7, así que el primer vagón queda en x impar y una columna de insertadores se queda a 0,1 casillas de su caja. La parada se queda en 2437; las tolvas y la meta dicen que es el segundo vagón.
- **5.999 de 6.000.** La Confianza es un entero. Lo que faltaba estaba en las cuentas de Marrow Bank, que pagan cada pocos minutos. Ahora el tablón las cuenta y las salda al pedir la obra (`e2e_act3` saldaba sin querer en su prueba de 5.999 y ahora salda antes).
- **Halfway Loop**, probado en el capítulo con un tren de dos cabezas: pasa en los dos sentidos.
- **Sin cambiar:** el coste de Rocket fuel (se anuncia antes), Ebbwater y Thornfell. Las líneas dobles de la salida no se reprodujeron. La lentitud en la plataforma no se reprodujo: 2 s por turno cerca del principio del capítulo.

Capturas con cliente (sin sonido, en castellano) en `art/screens/polish10/`: la meta del combustible con lo que pide el plano (`pad-goal-drawing-cost.png`), la meta del plano con el camino de bajada (`upcast-goal-way-down.png`), el jugador recién bajado junto a la vieja plataforma (`drop-lands-by-pad.png`) y el aviso de muerte con la alerta del cadáver (`death-corpse-alert.png`; la línea del chat no sale en la captura y la causa quedó sin tren, porque la locomotora de la escena no cabía allí). No hay captura del ratón sobre las tolvas ni el tablón con las cuentas.

Pruebas: `locale_check` sin problemas (1.039 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 24/24, `e2e_migrate` 24/24, `e2e_playthrough` 427/427, `e2e_soak` 6/6 (7.070 UPS en el escenario real, 3.076 con todo despierto). `e2e_act3` 56/56, `e2e_act4` 44/44 (antes 43), `e2e_epilogue` 44/44 (antes 43) y `e2e_harness` 15/15.

### Revisión de v0.14.1

Una segunda sesión leyó el cambio contra `20576d7`, jugó a ciegas desde el capítulo `epilogue` (subir, `land`, aterrizaje en (2420, 342) junto a la vieja plataforma) y desde `act4-pad` (la meta del combustible ya dice las 170 baldosas, los 12 paneles y las 4 torretas), y cargó con esta versión tres partidas de 0.14.0 hechas con `git archive` de `20576d7`: antes de la decisión (decidida después con los dos finales), después de la decisión, y con el plano a medias. Esta última no tiene al jugador a bordo de verdad: un servidor sin ventana no tiene jugador que suba en el cohete, así que se apuntó el viaje en el estado (`launches`, `ridden`, `arrived`). Todas cargaron sin errores y siguieron; con «Finish the work», los cohetes de suministro llegaron hasta completar el cimiento. Lo que se arregló:

- **Abajo en el Valle,** la meta del plano decía «To fetch something from the Valley: Drop to a planet», justo cuando el jugador ya estaba allí. Ahora dice cómo volver (el cohete de la vieja plataforma) y la flecha señala el silo.
- **La muerte:** una segunda muerte le quitaba la chincheta al primer cadáver, aunque aún guardara lo que se llevaba. Ahora cada cadáver tiene la suya, y se busca el cadáver de ese jugador y de ese tick. Ninguna prueba automática cubría la muerte; ahora `e2e_gui` mata al jugador con una locomotora al lado y comprueba la línea del chat, la causa («hit by a train»), el `[gps]` y la chincheta, que sigue ahí con el cadáver y se va con él.
- **Una partida de 0.14.0** que ya estaba con el plano recibía cohetes de suministro sin que nadie le contara el plan. Ahora lo oye una vez, antes del primero.
- **Las cuentas de Marrow Bank:** `e2e_act3` ya pide la calzada de Thornfell con 5.990 de Confianza y 15,4 apuntados (antes ninguna fila lo comprobaba). La página [pueblos.md](../pueblos.md) no lo contaba y ahora sí. En [prototipo.md](../prototipo.md), la muerte tiene su sección y la fila de 0.14.1 está después de la de 0.14.0.

Sin capturas nuevas: mientras tanto otra sesión tenía un Factorio abierto en el Mac, y el cliente con ventana solo se abre cuando no hay otro. Los cambios son texto de la ventana de metas, que el dibujo sin ventana no pinta.

Pruebas: `locale_check` sin problemas (1.040 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 44/44, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 27/27 (antes 24), `e2e_harness` 15/15, `e2e_epilogue` 44/44, `e2e_playthrough` 427/427 (los dos finales, 487 s), `e2e_migrate` 24/24 y `e2e_soak` 6/6 (4.209 UPS en el escenario real y 2.045 con todo despierto, con el Mac ocupado por otra sesión).

## 19 dic: tras la undécima ronda a ciegas (v0.14.3)

Un veterano jugó desde el mando del horno (capítulo `act4-control`, v0.14.1) hasta Nauvis con «Finish the work»: 14 de 14 metas, unos 90 turnos, 3:08:45 de juego, diversión 7/10. Los hallazgos y lo que cambió están en [pruebas-a-ciegas.md](pruebas-a-ciegas.md#ronda-11-un-veterano-desde-el-mando-del-horno-hasta-nauvis-v0141); las apuestas, en [decisiones.md](../decisiones.md). Rama `polish11` (la 0.14.2 eran los letreros del mapa, en otra rama; llegaron como 0.14.5).

- **El muro de Rocket fuel.** 43 min y tres viajes por el mapa para 300 unidades con ciencia azul. Abaratar Rocket fuel del juego base cambiaría el árbol de todo el que use el mod, así que la Compañía trae su propia patente: la decisión abre la oficina de dibujo de la vieja plataforma, un laboratorio sin corriente como los de los pueblos, con «Company rocket fuel» (50 × 15 s, roja y verde). Las metas lo dicen antes de la decisión y después dónde está.
- **La pregunta que se cerró en un segundo.** No era la 6 sino la 4. m37 (el libro de cuentas) esperó media hora en la cola de la radio, detrás del hueco entre mensajes, y llegó con el horno ya encendido; su reacción espera «al siguiente hito», que ya había pasado, y tomó el silencio al segundo. Lo mismo explica «Number One Works…» oído en el muelle: era m36, también en cola. Ahora ninguna reacción llega antes de un minuto de pregunta abierta (`ask.ready`, las seis), m36 y m37 son urgentes y e9q cuenta solo las preguntas hechas. `e2e_act4` lo reproduce: m37 con el horno despierto, abierta a los 2 s y a los 52, m38c pasado el minuto.
- **Los dos relojes.** La placa decía 3:26 y el chat 3:08:45. La victoria usaba `game.ticks_played`, que cuenta también los ticks con el juego parado mientras el guion del capítulo lo monta. Ahora todo usa `game.tick`.
- **Qué llevar.** `ep-rocket` lo dice sin nombrar la máquina: una de 3 × 3 que trabaja con fluidos, y que el viaje tiene vuelta.
- **La corriente de la plataforma** movía 10 laboratorios del jugador. Se queda: con la patente en una oficina sin corriente ya no compensa.
- **El arnés:** espera a que aterrice la cápsula antes de andar, para el turno cuando Morwen pregunta, y `build` acepta `recipe` y luego gira la máquina. Las cajas dobles en la plataforma no se reprodujeron.

Capturas con cliente (sin sonido, en castellano) en `art/screens/polish11/`: la meta del mando del horno que anuncia la patente de la oficina de dibujo (`control-goal-patent-ahead.png`), la oficina de dibujo junto a la casa del combustible con la meta que dice dónde está la patente y el letrero «not researched» del hueco (`pad-office-patent-goal.png`), y la meta de subir con qué llevar y la línea de las metas del acto III cerradas (`pad-goal-packing.png`).

Pruebas: `locale_check` sin problemas (1.050 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56 (espera el minuto antes de m30), `e2e_act4` 48/48 (antes 44; la pregunta tardía), `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 27/27, `e2e_harness` 19/19 (la receta y el giro), `e2e_epilogue` 46/46 (la oficina y la patente), `e2e_migrate` 33/33 (con una partida de 0.14.1 decidida: recibe la oficina y la patente y sigue hasta Upcast), `e2e_playthrough` 417/417 con los dos finales (antes 427: la cadena de Rocket fuel eran 7 investigaciones y ahora es una patente), `e2e_soak` 6/6 (6.816 UPS en el escenario real, 3.105 con todo despierto).

## 19 dic: revisión de v0.14.3

Revisión del diff de la 0.14.3 contra la 0.14.1 (d63d316), con partidas reales de 0.14.1 cargadas (antes de la decisión, en la plataforma ya removida y a bordo de Upcast) y dos partidas cortas a ciegas desde `act4-pad` y `epilogue`. Detalle en [pruebas-a-ciegas.md](pruebas-a-ciegas.md#revisión-de-v0143-19-dic-claude).

- **El letrero del hueco en partidas viejas.** Una plataforma removida con la 0.14.1 recibía la oficina y la patente, pero el letrero de debajo del hueco seguía diciendo «Rocket fuel: not researched yet», el del juego base, mientras la meta hablaba de la patente. `pad.open_office` lo borra y `mark` lo vuelve a dibujar con la patente; `e2e_migrate` lo comprueba.
- **La oficina nunca encima de nada.** Sin sitio libre cerca, se ponía igual en su sitio (`create_entity` no mira colisiones). Ahora no se pone, y cualquier laboratorio sirve.
- **Andar a bordo.** La espera a la cápsula funciona, pero después `walk` seguía mandando la vista 50 casillas al vacío: a bordo no hay personaje que ande. El arnés ahora mueve la vista derecha al sitio y lo dice.
- Funciona como se quería: la patente en la oficina (unos 4 min con la base), la máquina del hueco con `recipe`, «What to carry», la pregunta 6 que no se cierra al pasar el ratón por un propulsor y toma el silencio justo al minuto, y un solo reloj («at 2:06 of play» con el mapa en 2:06:51).

Captura con cliente (sin sonido, en castellano): `art/screens/polish11/migrated-0141-pad-patent.png`, una partida de 0.14.1 ya decidida cargada con la 0.14.3: la oficina de dibujo y el letrero que nombra la patente.

Pruebas: `locale_check` sin problemas (1.050 claves); `control_test2`, `data_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 48/48, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 27/27, `e2e_harness` 19/19, `e2e_epilogue` 46/46, `e2e_migrate` 33/33 (con el letrero de la partida de 0.14.1), `e2e_playthrough` 417/417 con los dos finales, `e2e_soak` 6/6 (5.232 UPS en el escenario real, 2.772 con todo despierto, con la máquina cargada por otra rama, carga media 7 a 9). Las partidas de 0.14.1 en tres momentos: 16/16.

## 19 dic: tras la duodécima ronda a ciegas (v0.14.4)

Un jugador típico jugó desde el mando del horno (capítulo `act4-control`, v0.14.3) hasta Nauvis con «Give it to the villages», el primero que elige los pueblos: 14 de 14 metas, 25 turnos, unos 17 min de juego, diversión 8/10, sin bloqueos. Los hallazgos y lo que cambió están en [pruebas-a-ciegas.md](pruebas-a-ciegas.md#ronda-12-un-jugador-típico-desde-el-mando-del-horno-hasta-nauvis-v0143); las apuestas, en [decisiones.md](../decisiones.md). Rama `polish12`.

- **La planta química en el hueco del combustible**, por tercera vez. Se miró el juego antes de decidir: en 2.1 con Space Age el combustible de cohete se hace en la máquina de ensamblaje 2 y 3 o en la biocámara, nunca en la planta química, y la receta de la Compañía es la del juego base. Así que el hueco ya acepta lo que construiría quien sepa el juego. La regla de no nombrar la pieza se queda; lo que cambia es el después: la máquina equivocada puesta en el hueco se pone en rojo y dice dónde se hace la receta, como el «Made in» del juego (`lib.gap_wrong`). Lo mismo en el hueco del oxidante de Upcast.
- **«You never said much» después de contestar.** No era un fallo del contador de la 0.14.3: en el capítulo la 4 se queda sin contestar y las tres de los actos II y III las hizo la radio del guion, así que eran cuatro silencios de verdad. Pero sonaba mal justo después de contestar las dos del final. Ahora Morwen tiene otra frase, e9r, para quien calló por el camino y contestó al final.
- **El primer ratón por un propulsor se perdía**: llegó entre E4 y E5, y solo contaba desde E5. Ahora se recuerda desde la llegada; E6 sigue esperando a E5 y al minuto de la pregunta 6.
- **La ventana del horno** dice que con las dos elecciones el cohete y Upcast siguen siendo tuyos.
- **Treinta marcas en Number One.** Una marca y un rótulo por sitio de placas («Company plates: 7 (0 beaten)» en el capítulo), la marca fuera cuando el jugador ya ha estado allí, y la de la meta se vuelve a poner encima. Las partidas viejas se pasan al cargar; `e2e_migrate` lo comprueba con una de 0.14.3.
- **La pantalla de victoria sí salía** en los dos finales; el arnés no la contaba. Ahora la enseña entera. El arnés también lista dónde está cada pieza de un grupo pequeño y no repite la caja del mismo edificio en un turno (era lo de «hover printed twice»).

Capturas en `art/screens/polish12/`: la ventana del horno con la línea nueva, al elegir (`furnace-window-rocket-both.png`, con cliente, sin sonido, en castellano) y al confirmar los pueblos (`furnace-confirm-villages-rocket-both.png`); y el mapa de Number One dibujado sin ventana con una marca y un rótulo para las siete placas destapadas, junto a la marca de la meta (`map-number-one-plates-one-pin.png`), y después de pasar por allí, sin la marca de las placas (`map-number-one-plates-seen.png`).

Pruebas: `locale_check` sin problemas (1.054 claves); `control_test2`, `data_test` y `gate_freeplay_test` bien; `e2e_act1` 14/14, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 48/48, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 10/10 (antes 9; las placas de Number One, una marca), `e2e_gui` 27/27, `e2e_harness` 21/21 (antes 19; los grupos y el ratón dos veces), `e2e_epilogue` 49/49 (antes 46; la máquina equivocada, e9r y la pantalla de victoria en los dos finales), `e2e_migrate` 52/52 (con una partida de 0.14.3, e23b956, y en todas una marca por sitio), `e2e_playthrough` 417/417 con los dos finales (el ratón por un propulsor antes de E5), `e2e_soak` 6/6 (7.436 UPS en el escenario real, 3.139 con todo despierto).

### 19 dic: revisión de v0.14.4

Se leyó el diff contra `e23b956` y se jugó a ciegas desde `act4-pad` y desde `epilogue`. En la plataforma, una planta química en el hueco del combustible se pone en rojo y dice «This machine can't make Rocket fuel. Its recipe is made in: Assembling machine 2, Assembling machine 3, Biochamber»; con una máquina de ensamblaje 2 y la patente, la plataforma despierta. A bordo, el ratón por un propulsor antes de E5 (2:20:05; E5 a las 2:20:09) bastó: E6 salió al contestar, sin otro paso del ratón. Una máquina de ensamblaje 2 en el hueco de Upcast dice que el oxidante se hace en la planta química (no estaba probado). La pantalla de victoria salió en el arnés con su título, sus cifras y «Continue», y e9q después de E9 (solo una pregunta contestada).

Se hizo además una partida real de 0.14.3 (`git archive e23b956`) guardada con la plataforma despertando y otra a bordo de Upcast antes de E5, cargadas con 0.14.4: sin errores, la oficina y la patente siguen, las marcas de placas pasan a una por sitio, y un propulsor mirado antes de E5 hace que E6 salga sin otro paso del ratón.

Arreglos: la marca de un sitio de placas que el jugador borra del mapa volvía cada 10 s; ahora no vuelve (`e2e_records` lo comprueba). En el arnés, el segundo `hover` del mismo edificio en un turno perdía los cambios de su primera línea (el estado, «— working»): ahora salen como «now: …» (`e2e_harness`).

## 19 dic: letreros en vez de letras en el aire (v0.14.5)

Jorge preguntó en el chat: «¿No hay algo tipo carteles?», con el enlace al mod [sign-post](https://mods.factorio.com/mod/sign-post) de Quezler. Hasta aquí los nombres del mundo eran letras sueltas en el aire (`rendering.draw_text`): unas 190 en una partida del acto IV, en seis tamaños y cinco colores, algunas repetidas en el mapa y muchas diciendo el estado de algo («3 of 4 levers», «Waiting for the line», «Lit»).

- **Letreros de la Compañía.** Sin depender de sign-post: el panel de texto de Factorio 2.x (`display-panel`) hace lo mismo. `toc-sign` es una copia de la Compañía (no se mina, no se abre, sin cables ni receta) con una chapa esmaltada dibujada en código con los colores de los bocetos (`art/sprites/draw_sign.py`). Con Alt el nombre sale encima, al pasar el ratón también, y los principales salen en el mapa con su icono.
- **Una regla para cada texto** ([arte.md](../arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)): nombres y avisos fijos en letreros; el estado al pasar el ratón, en las metas o en el Ledger; de lejos, solo iconos y luces (el visto o la cruz de la parada, el número de la palanca, el piloto del mando del horno, la barra del carbonero, el icono gris de Rocket fuel, el objeto de cada placa).
- **El idioma:** el panel solo admite texto plano. El mod pide la traducción al primer jugador conectado y la escribe en todos los letreros.
- **Partidas viejas:** al cargar, se quitan todas las letras del aire y se ponen los letreros donde estaban los nombres. En la partida del acto IV de 0.14.0, con el horno encendido: 191 textos fuera, 52 letreros, y el piloto del mando encendido. `e2e_migrate` lo prueba ahora también con partidas de 0.14.0.
- **Las partidas a ciegas** siguen viendo lo mismo: `look` cuenta los letreros cercanos y lo que dicen, y `map` pone en sus etiquetas los que salen en el mapa.

| Antes | Después |
| --- | --- |
| ![Caseta de Halfway Loop, antes](../../art/screens/maptext/a3-halfway-loop-lever-tags-before.jpg) | ![Caseta de Halfway Loop, después (cuarta pasada)](../../art/screens/maptext/a3-halfway-loop-lever-tags-after.jpg) |
| ![Mando del horno, antes](../../art/screens/maptext/a4-furnace-board-control-before.jpg) | ![Mando del horno, después (cuarta pasada)](../../art/screens/maptext/a4-furnace-board-control-after.jpg) |

*Las parejas eran de la misma partida de 0.14.0 y el mismo encuadre, en `art/screens/maptext-before/` y `art/screens/maptext-after/` (rehechas en la segunda revisión, abajo). En `main` quedan ocho escenas antes y después de la cuarta pasada, reducidas, en `art/screens/maptext/` ([arte.md](../arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)); las tandas enteras, en la historia de `maptext`.*

Pruebas: `locale_check` sin problemas (1.032 claves); `control_test2`, `debug_test`, `data_test`, `keys_test` y `gate_freeplay_test` bien (`control_test` ya fallaba antes, igual); `e2e_act1` 15/15, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 43/43, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_gui` 24/24, `e2e_harness` 15/15, `e2e_epilogue` 43/43, `e2e_migrate` 40/40 (las ocho partidas viejas, también de 0.14.0, sin letras en el aire y con sus letreros), `e2e_playthrough` 427/427 y `e2e_soak` 6/6 (3.225 UPS con todo despierto, 7.683 en el escenario real).

### Segunda revisión, el mismo día

Un juez a ciegas miró las 23 parejas de capturas antes y después. Lo que vio, y lo que cambia ([arte.md](../arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145), [decisiones.md](../decisiones.md)):

- **No se leía ningún letrero.** El rótulo propio del panel con Alt sale de unos 6 píxeles a zoom 1, con cualquier zoom. Ahora el nombre va **pintado encima del letrero** en el estilo de la casa (`lib.world_text`: la letra con contorno del juego, pergamino, solo con Alt, como el nombre de una parada de tren), más grande en los sitios principales; el rótulo del panel, apagado. Es una `LocalisedString`: cada jugador lo lee en su idioma.
- **Faltaba lo que hay que ver de un vistazo.** El letrero lleva también el estado que pintaría la Compañía o la lectura de un instrumento: «Number One gate (shut)», «Thornfell Causeway (broken)», «The estuary viaduct (broken)», «Furnace control: Lit», «T = 9» en el mareógrafo y en el reloj, «Levers in use: 4 of 4 · Waiting for the Company timetable» bajo cada caja, «Rocket fuel: not researched yet». Vuelven como letreros los tanques del muelle, las estaciones del horno, la jaula y el torno del Maestro, arriba y abajo del plano inclinado, el almacén de cada pueblo, «Track restored» y «The line runs on from the viaduct». Las placas de récord pintan su cadena y la cifra de la Compañía.
- **Lo que parecía depuración:** el carbonero era un rectángulo gris sobre el agua (ahora un barco, `lib.ship`, igual que el petrolero); el tablero del horno, cinco puntos verdes en el suelo (ahora un panel con su título); el piloto del mando, un punto naranja (ahora su letrero); las palancas, barras rojas sin nada (ahora una fila de palancas en un marco, con la lectura debajo); el visto de una parada flotaba sobre la locomotora (ahora en la parada, del tamaño de los iconos del juego).
- **Letreros en el agua:** el de una calzada rota caía sobre el agua. Un letrero va siempre a la casilla seca más cercana, y el de una obra, junto a su tablón.
- **Un fallo del primer corte:** al cargar una partida vieja, lo que se pintaba antes de quitar las letras del aire (el letrero del mando del horno, las placas) se habría borrado con ellas. Ahora se quitan antes que nada, y lo que ya está pintado sobre un letrero no se toca.
- **Las capturas**, otra vez y con el mismo encuadre antes y después: las dos con la partida de 0.14.0 (antes, con el mod de 0.14.0; después, la misma partida cargada con este), en `art/screens/maptext-before/` y `art/screens/maptext-after/`. El cliente de capturas lleva el idioma del Steam de Jorge, así que lo pintado sale en español.

Pruebas: `locale_check` sin problemas (1.034 claves); `control_test2`, `debug_test`, `data_test`, `keys_test` y `gate_freeplay_test` bien (`control_test` ya fallaba antes, igual); `e2e_act1` 15/15, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 43/43, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 9/9, `e2e_harness` 15/15, `e2e_epilogue` 43/43, `e2e_gui` 24/24, `e2e_migrate` 40/40 (ocho partidas viejas: ninguna letra fuera del estilo de la casa, cada letrero pintado), `e2e_playthrough` 427/427 y `e2e_soak` 6/6 (3.084 UPS con todo despierto, 7.909 en el escenario real).

### Medidas a escala real, el mismo día

Las capturas de la segunda revisión eran de 960×600 y alejadas: así no se juzga si una letra se lee. Antes de cambiar nada más, medimos con lo que ve un jugador: 1920×1080, zoom 1 y 0,5, con Alt y sin Alt, en inglés, sin suavizado ([arte.md](../arte.md#medidas-a-escala-real-19-dic-2026-claude), [herramientas.md](../herramientas.md#capturas)). Sin cambios en el mod.

- **Referencia del juego base** (`art/screens/maptext-ref/`): el rótulo del panel de texto con Alt tiene letras de 6 px y no crece con el zoom; un panel de 2×1 o 3×1 lo sigue mostrando, igual de pequeño. Factorio 2.1 no pinta el nombre de una parada de tren en el suelo con Alt: lo enseña en el mapa y al pasar el ratón.
- **El estado actual** (`art/screens/maptext-v1/`, los 21 encuadres): lo pintado se lee, pero flota. Los nombres de sitio (a escala 2,2, letras de 25 px) son de 4 a 7 veces más anchos que su chapa de 40×14 px, y sin Alt la chapa es un rectángulo oscuro que no dice nada. Siguen en el aire lecturas y cifras: «Levers in use: 4 of 4 · Waiting for the Company timetable», «Furnace control: Lit», «T = 94», «Token instrument: OUT OF ORDER», «Rocket fuel: not researched yet», las cifras de la Compañía bajo cada placa, y la pista «The 6:40 coal…» sobre la hierba.
- **La herramienta:** `screens` gana `--res`, `--no-alt`, `--locale`, `--full` y `--no-aa`; `lettering_ref.py` hace la referencia. El cliente de capturas espera 10 s tras entrar (si no, no hacía la captura) y se las pide al jugador conectado.

### Tercera pasada, el mismo día

Con las medidas delante, el líder (Claude) fijó cinco reglas ([decisiones.md](../decisiones.md), [arte.md](../arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)): el texto va sobre un letrero que se ve como objeto; un letrero lleva nombres y avisos fijos, nunca cifras ni estados; los letreros son dibujos de verdad (Blender, nada de IA); la letra, la del juego, en la cara del letrero; las pistas, placas.

- **Los dibujos:** `art/blender/sign.py` hace tres maquetas (tablón esmaltado sobre dos postes, chapa más baja, placa de bronce en un poste) con la cámara de `studio.py`; `make_signs.py` las saca en todos los anchos (tablón de 3 a 10 casillas, chapa de 2 a 10) con su sombra. Vista previa: `art/sign/preview.png`.
- **El ancho:** cada letrero es tan ancho como su nombre. `tools/signs/widths.py` mide los textos con la letra del juego, en los dos idiomas; en la partida se usa la traducción del primer jugador. Las letras van en la cara, a escala 1,2 (tablón) o 1 (chapa).
- **Fuera de los letreros:** la lectura de la caja de señales pasa a una lámpara junto al marco de palancas; «T =» del mareógrafo y del reloj, a una esfera con aguja; «Furnace control: Lit», a una lámpara; «(shut)», «(broken)», al pasar el ratón; «Rocket fuel: not researched yet», a un icono tachado con Alt; las cifras de las placas de récord, al pasar el ratón y al Ledger. Fuera también los letreros de la jaula y el torno del Maestro y los de «Crude oil» y «Light oil» (el juego ya enseña el fluido de un tanque). El círculo del apeadero solo sale en el suelo al señalar o al llevar una parada.
- **Dónde:** en tierra, sin vías, edificios ni otros letreros debajo, quitando los árboles que lo taparían.
- **Partidas de `cfd8e87`:** cambian solas al cargar (`world_text` 2). `e2e_migrate` las prueba.
- Capturas: `art/screens/maptext-v2/`, los 21 encuadres de `maptext-v1/` a 1920×1080, zoom 1 y 0,5, con y sin Alt (en la historia de `maptext`).

### Cuarta pasada, el mismo día

El juez a ciegas de las capturas de `31d203b` dio por buenos los letreros, pero vio aún capas de depuración en todo lo demás: el carbonero era un contorno verde con una barra, los huecos cajas blancas, el pozo un rectángulo negro, la caja de señales rayas y un círculo, el tablero del horno cinco puntos. Y dos tamaños de letra que no casaban, iconos perdidos sobre el esmalte, frases largas en letreros, el tren fantasma transparente, chapas de tanque que se echaban de menos.

- **Atrezo en Blender** (`art/blender/props.py`, `make_props.py`): barcos, esfera en su pilar, lámpara, marco de palancas y palancas, tablero de estaciones, boca de pozo, zapatas, rollo de cable, chapa de número. Se dibujan como sprites (`lib.prop`); el carbonero llena sus bodegas de mineral.
- **Letras:** un solo tamaño (1,25) y letreros un poco más anchos; disco crema para el icono; placas de pistas de dos postes y hasta 10 casillas.
- **Avisos:** vuelven «Crude oil» y «Light oil»; el icono de Rocket fuel tachado se ve sin Alt; frases largas, al hover.
- **Partidas de `31d203b`:** cambian solas al cargar (`world_text` 3, `lib.migrate_props`). `e2e_migrate` las prueba.
- Capturas retomadas en `art/screens/maptext-v2/` (algunos encuadres movidos para que se vea lo que se juzga; en la historia de `maptext`).

### Encima de v0.14.4: la rama `signs` (v0.14.5)

`maptext` salió de `act4` (0.14.0) y mientras tanto llegaron `polish10`, `polish11` y `polish12` (0.14.1, 0.14.3, 0.14.4). Se juntó todo en un solo commit sobre `polish12` (`git merge --squash`), para que los 160 MB de capturas de la historia de `maptext` no entren: quedan ocho escenas antes y después, en JPG de menos de 300 KB, en `art/screens/maptext/` ([arte.md](../arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)), y `measurements.json` de la referencia. La vista previa de los letreros (`art/sign/preview.png`) pasa de 1,5 MB a 200 KB con 256 colores.

Lo que chocaba:

- **Las placas en el mapa.** `polish12` puso una marca y un rótulo por sitio («Company plates: 15 (0 beaten)»); `maptext` había quitado el texto del mapa y dejado una marca por placa. Queda lo de `polish12` con el rótulo como nombre, sin cifras («Company plates»), y apartado de los nombres de los letreros del mapa: en Number One, el letrero «Number One Works» está 3 casillas bajo las placas y el rótulo se va encima (`records.label_at`). `e2e_records` comprueba que ningún rótulo pisa otro nombre.
- **Los textos nuevos de 0.14.3 y 0.14.4**, que eran letras en el aire: la oficina de dibujo de la plataforma tiene su chapa («Drawing office», con el icono del laboratorio); «Company rocket fuel: not researched yet» bajo el hueco pasa al ratón sobre el hueco, con el icono tachado de la cuarta pasada encima, y se quita con cualquiera de las dos investigaciones. La máquina equivocada en un hueco se queda como estaba (rojo al pasar el ratón y un texto que sube y se va).
- **Las partidas viejas:** `e2e_migrate` carga también 0.14.3, 0.14.4 y la cuarta pasada de `maptext` (`515b97a`). Las de la rama de los letreros pasan de una marca por placa a una por sitio.
- **Un fallo de `maptext` que salió al probar:** en la partida de `515b97a` el letrero de la puerta de Number One estaba sobre la vía de la calzada, que los pueblos tienden después de ponerlo (un letrero no choca con nada). Ahora se pide al norte de esa vía, y al acabar una obra o al actualizar el mod el letrero que tenga una vía debajo se vuelve a poner al lado (`lib.signs_off_rails`). `e2e_act4` lo comprueba tras la calzada.
- **La prueba de las partidas viejas** contaba solo los letreros del Valle: en una partida decidida también está el de Upcast, en su plataforma.
- Los demás choques eran de texto: las dos ramas añadían secciones al final de las mismas páginas, los changelogs, `info.json` (0.14.5) y una prueba de `e2e_act3`.

| La oficina de dibujo y el hueco del combustible | Las placas de Number One |
| --- | --- |
| ![La vieja plataforma removida: el hueco con el combustible tachado y la chapa de la oficina de dibujo](../../art/screens/signs/signs-pad-office-gap.jpg) | ![Las quince placas de Number One con su letrero y el de Number One Works debajo](../../art/screens/signs/signs-number-one-plates.jpg) |

*1920×1080 con Alt, en inglés, reducidas a 1280. El rótulo del mapa no sale en una captura: `take_screenshot` solo dibuja el mundo.*

Pruebas: `locale_check` sin problemas (1.073 claves); `tools.signs.widths --check` al día; `control_test2`, `data_test`, `keys_test`, `debug_test` y `gate_freeplay_test` bien; `e2e_act1` 15/15, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 48/48, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 12/12, `e2e_gui` 27/27, `e2e_harness` 22/22, `e2e_epilogue` 49/49, `e2e_migrate` 111/111 (nueve versiones), `e2e_playthrough` 417/417 con los dos finales, `e2e_soak` 6/6 (7.951 UPS el escenario real, 3.387 todo despierto).


### Revisión de v0.14.5, el mismo día

Una revisión escéptica del commit de la rama `signs`: el diff contra `a33e7c8`, un `grep` de todo `draw_text` y texto en el mapa del mod, partidas reales de 0.14.4 sacadas de `git archive a33e7c8` y cargadas con esta versión, y unos turnos a ciegas desde `--chapter act3` y `--chapter act4-pad`.

- **Lo que estaba bien:** el único `draw_text` que queda es `lib.world_text` (el estilo de la casa: el título del tablero del horno y las letras de cada letrero) y el rótulo de las placas en el mapa; los textos que suben y se van son de lo que pasa en un momento (sin palanca libre, la máquina equivocada, el plano solo en Upcast, la descarga en el apeadero). Las tres partidas de 0.14.4 (el capítulo del acto III, el de la decisión en el mando del horno y el del epílogo, con Upcast despierta) cargan sin errores de Lua y siguen 10 min limpias: 68, 71 y 73 letreros, los mismos que una partida nueva en ese punto; ninguno en el agua ni sobre una vía; ninguna letra suelta salvo esas dos; unos 250 objetos dibujados en total. A ciegas, `look` y el ratón dan lo que hace falta: el nombre de cada apeadero en su chapa («Marrow Bank Halt»), las palancas en la caja de señales («Levers in use: 4 of 4», con dónde está cada una), la marea en el mareógrafo («The tide now: T = 7»), la meta de cada placa («Company: 20/min (year 21)») y, en la plataforma, el combustible tachado sobre el hueco y la patente al pasar el ratón.
- **Lo que no:** al pasar el ratón, todo letrero se llamaba «Unknown key» (los prototipos generados, `toc-sign-board-6-i` y demás, no tenían nombre): ahora es «Company sign». Las ventanas de las casas de los pueblos seguían siendo un cuadrado naranja plano, la última forma plana del mundo tras la cuarta pasada: ahora brillan con el cristal de las lámparas, también en las partidas de antes (al actualizar). El arnés llamaba al atrezo por su sprite («A sign toc-prop-leverframe-4 drawn»), no decía de qué color estaba cada lámpara y contaba los círculos escondidos de un apeadero: ahora lo dice como lo ve un jugador ([herramientas.md](../herramientas.md)).
- **Lo que no se pudo:** una partida de 0.14.4 con el jugador a bordo de Upcast. Un servidor sin ventana no tiene jugador y una prueba con jugador (`--test-scenario`) no puede guardar; lo de Upcast lo cubre el capítulo del epílogo (su letrero en la plataforma).

| Antes | Después |
| --- | --- |
| ![Grindle Row con un cuadrado naranja en cada casa](../../art/screens/signs-review/village-windows-before.png) | ![Grindle Row con el brillo redondo de las lámparas en cada casa](../../art/screens/signs-review/village-windows-after.png) |

*Cliente, 1920×1080 con Alt, reducidas a 960. Antes: el capítulo del acto III hecho con `c68a1c0`; después: el de 0.14.4 cargado con esta versión.*

Pruebas: `locale_check` sin problemas (1.073 claves); `tools.signs.widths --check` al día; `control_test2`, `data_test`, `keys_test`, `debug_test` y `gate_freeplay_test` bien; `e2e_act1` 15/15, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 48/48, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 12/12, `e2e_gui` 27/27, `e2e_harness` 22/22, `e2e_epilogue` 49/49, `e2e_migrate` 111/111 (la prueba de formas planas cuenta ahora también el cuadrado de una ventana; la primera vuelta falló las dos partidas de `515b97a`, que ya eran de la cuarta pasada, hasta que `lights_again` pasó a correr en cada actualización), `e2e_playthrough` 417/417 con los dos finales, `e2e_soak` 6/6 a solas (6.033 UPS el escenario real, 2.539 todo despierto).


### Rendimiento encima de una base grande, el mismo día (v0.14.5)

Jorge preguntó «a nivel rendimiento qué tal funcionará?». `e2e_soak` medía el mundo del mod solo; la pregunta de verdad es qué añade el mod a la base de un jugador que ya va justa. Así que una base grande hecha por script (un mod de pruebas aparte, `the-old-company-perf`): 24.000 máquinas en cintas exprés con 48.000 insertadores, 50 trenes, 500 robots, 80 laboratorios y 10 calderas, con cofres infinitos en cada punta para que nada se duerma, en la franja vacía al oeste del Valle; la misma en Nauvis para el juego base. Unos 170 UPS sin el mod en esta máquina. Y `factorio --benchmark` sobre el mismo mapa en seis configuraciones ([rendimiento.md](../rendimiento.md)).

- **La respuesta:** los scripts del mod cuestan 0,02–0,03 ms por tick con la base grande, menos del 0,5 % del tick; el tick entero con todo despierto queda dentro del ruido del juego base.
- **Pero había un tirón:** el perfilador del juego alrededor de cada manejador del mod enseñó que los avisos buscaban en toda la superficie cinco veces en el mismo tick, una vez por minuto: 123 ms, siete fotogramas a 60 UPS. Una búsqueda en todo el Valle cuesta unos 20 ms busque lo que busque (15.000 chunks, 200.000 árboles). Ahora es una búsqueda, por franjas, una cada 10 s; el peor tick de scripts baja a 8,6 ms. La guía de inicio hacía otra cada segundo esperando el primer motor de vapor (9 ms); ahora cada 5 s.
- **Lo que salió de paso:** la primera base perdía la mitad en el Valle, porque el constructor pedía los chunks con un radio mal calculado y el mod convertía en vacío los que se generaban después (con todo lo que había encima); la prueba cuenta ahora la base tras el rodaje. Y sin Space Age, Hollow Cross no puede poner su viaducto (no hay vías elevadas sin el DLC): todas las pruebas corrían con Space Age. Queda en Pendiente.
- **El ruido:** el mismo guardado da hasta un 20 % de diferencia de una vuelta a otra (el procesador sube y baja de frecuencia), así que el umbral fino es el tiempo de scripts, que el juego mide aparte; el del tick entero solo caza un error grueso.

Pruebas: `locale_check` sin problemas (1.073 claves); `tools.signs.widths --check` al día; `control_test2`, `data_test`, `keys_test`, `debug_test` y `gate_freeplay_test` bien; `e2e_act1` 15/15, `e2e_act2` 33/33, `e2e_act3` 56/56, `e2e_act4` 48/48, `e2e_signals` 24/24, `e2e_progress` 39/39, `e2e_records` 12/12, `e2e_gui` 27/27, `e2e_harness` 22/22, `e2e_epilogue` 49/49, `e2e_migrate` 111/111, `e2e_playthrough` 417/417 con los dos finales, `e2e_soak` 6/6 a solas (8.501 UPS el escenario real, 5.858 todo despierto: el doble que antes, por la guía y los avisos), `e2e_perf` 27/27.


### Las docs con imágenes, al día, el mismo día

La rama de las docs con imágenes ([18 dic](#18-dic-docs-con-imágenes)) pasa a ir encima de `signs`, con las mismas resoluciones que ya tenía `play-full` y sus tablas de los actos III y IV y del epílogo. Se añaden las capturas de después del acto IV, con el mismo estilo de tabla y un pie con la versión: las de `polish10`, `polish11` y `polish12` en [acto4.md](../acto4.md), [epilogo.md](../epilogo.md) y cada ronda de [pruebas-a-ciegas.md](pruebas-a-ciegas.md); los antes y después de los letreros (`art/screens/maptext/`) en [acto3.md](../acto3.md), [acto4.md](../acto4.md) y [pueblos.md](../pueblos.md); y las de la rama `signs` y las ventanas de los pueblos en [arte.md](../arte.md). No cambia el texto de diseño, el mod ni las herramientas; todas las imágenes enlazadas existen.
## 19 dic: castellano y decisiones abiertas (v0.14.6)

Jorge, en el chat: «Los textos deben ser en castellano no en español latino». Una auditoría de todo el español (el locale es-ES, las líneas en español de [radio-guion.md](../radio-guion.md) y `marketing/es/`) encontró que ya era castellano casi del todo: ni un latinismo grueso (computadora, carro, ustedes, ahorita). Lo que quedaba eran tres cosas, y las tres están arregladas en la rama `castellano`:

- **Términos que no eran los de Factorio en español.** Cada uno se comprobó contra el es-ES de la instalación del juego: petróleo pesado y ligero (no «aceite»), motor de vapor, bomba costera, perforadora a combustión, paquetes de ciencia, torreta ametralladora, vía, barra de acero, Vulcano, centro de mando, los nombres de las tecnologías en español y «Ajustes > Configuración de mods».
- **Pretérito indefinido donde en España se dice perfecto**, sobre todo en Morwen y en las notas del sistema: «la baliza de tu cápsula ha encontrado nuestro viejo relé», «les he dicho», «no le has contestado a Morwen».
- **Calcos y errores sueltos:** «media Valle», «Yo también lo estuve», «Rompe-rocas», «Eso es sincero», «las señales parecen cuidado», «chisme», «en vivo», «vainilla», «overhauls soportados».

Las citas enlazadas siguen iguales (la respuesta 1 y m28a; m1 y el portal de mods). La placa de la pista de Halfway Loop pasa a «Bastón piloto: averiado», más corta, para que quepa en su placa sin encoger la letra; los anchos de los letreros se han vuelto a medir. `marketing/es/` dice ya que se juegan los actos III y IV, los récords y el epílogo. La regla queda en [README.md](../README.md#idioma).

Jorge también dijo «Las decisiones abiertas decídelas tú», así que Claude ha tomado las que esperaban en [decisiones.md](../decisiones.md#sin-confirmar-que-conviene-llevar-a-jorge): m12 ya no dice «en esa pared» (la primera placa batida puede no estar en el muro); se quedan la llave Trenes a la vista, los textos al pasar el ratón (también el «No tiene nada cableado» del mareógrafo, que dice lo que se ve y no la solución), los mensajes de radio fuera del guion y las ruinas de señales 3 y 4. Publicar sigue siendo de Jorge. Y el estilo de los letreros pasa a confirmado: «El board está bien y el rótulo también».

![Radio, metas y letreros en castellano](../../art/screens/castellano/act4-pad-radio-metas.png)

*El capítulo `act4-pad` con el cliente en español: la radio con su historial, las metas («paquetes de ciencia») y el letrero «Mando del horno» (v0.14.6).*

Una segunda lectura de todo el es-ES, como jugador de España, encontró aún unos cuantos calcos: «para dar ejemplo» por *to make a point* (dice lo contrario; ahora «como escarmiento»), «Bobinando» por *Winding* (ahora «Izando»), «Ponlo como un horario» (ahora «Ponle un horario, como a un tren»), «Es de quemador», «una caja de las cuentas» y «a medio parar» en el portal. También «Ese eres tú subiendo», que tenía género (ahora «Ahí vas tú, subiendo»), «el valle» en minúscula en el epílogo, «Hollow Cross Junction» en el letrero de la ruina cuando las metas y el Ledger dicen «Nudo de Hollow Cross», y «__1__ de cimiento enviadas» sin «baldosas».

## 19 dic: los barcos, mejorados en vez de prestados (v0.14.7)

Jorge vio los barcos de v0.14.5 y dijo: «los barcos hay que mejorarlos o usar el mod de barcos que ya existe». La investigación (Cargo Ships y sus gráficos, licencias, tamaños, su fotograma 0 junto al nuestro) dio para una apuesta: **mejorar los nuestros en Blender**. Su barco mide 4,3 × 22 casillas y lleva las bodegas cerradas; el nuestro tiene que llenar un atraque de 40 y enseñar el mineral. Y 83 MB de gráficos que casi nadie tendrá.

- **Casco nuevo** en `props.py`: arrufo, castillo, toldilla, popa redonda, la flotación en z = 0 (ya no asoma el fondo rojo), chapa remachada con óxido, hollín y la franja de la Compañía en la chimenea.
- **Carbonero de 10 × 40** (era 16 × 40), a una casilla del muelle: bodegas abiertas con sus tapas apiladas, dos palos con plumas de carga, botes, ventiladores, molinete. **Petrolero** con pasarela elevada, colector de tuberías, tapas de tanque y el puente en medio.
- **Espuma** alrededor de los dos, sprite aparte debajo del barco. Todo a **64 px por casilla**.
- **Mineral en las bodegas**: un montón que llena la bodega, en la capa de encima del barco. En la primera captura cargada solo salían dos bodegas de cuatro: las de proa quedaban debajo del casco.
- **Partidas viejas**: los barcos y el mineral de antes se quitan y el barco atracado se dibuja de nuevo en su sitio (`storage.ships_art`). `e2e_migrate` carga partidas de `c68a1c0` (0.14.5) guardadas con el petrolero en puerto y, la de depuración, con un carbonero atracado; `e2e_act3` mira el carbonero (espuma, barco en x 2120, una bodega por cuarto) mientras se carga.
- **Cargo Ships instalado**: `water_transport` apagada hasta el acto III (`? cargo-ships`, `data-final-fixes.lua`, `lib.sea_tech`), con su prueba en `data_test`.

Capturas en `art/screens/ships/`; antes y después en [arte.md](arte.md#barcos-v0147-quinta-pasada).

Pruebas: `locale_check` sin problemas (1.073 claves); `data_test` (con y sin Cargo Ships), `control_test2`, `keys_test`, `debug_test` y `gate_freeplay_test` bien; `e2e_act1` 15/15, `e2e_act3` 57/57 (con la fila nueva del carbonero), `e2e_migrate c68a1c0` 15/15.

## 20 dic: un solo mapa del Valle en git (v0.14.8)

El mapa guardado del Valle (`blueprint.zip`, 8,6 MB) estaba en git cinco veces, más un enlace: en el mod, `the-old-company` y `act-1-debug`; en el mod de pruebas, `player-test`, `playthrough` y `blind-play` (y `playthrough-villages`, enlazado a `playthrough`). Ahora solo va el de `the-old-company`.

- **Por qué una copia en `act-1-debug` y no un enlace.** Factorio solo lee el mapa de la carpeta del propio escenario, y el zip del mod para el portal necesita un fichero de verdad. Así que `act-1-debug` sigue teniendo su copia en disco, pero fuera de git: la pone `place_maps` (`tools/factorio/server.py`), que corre en cada preparación de las pruebas y al final de `bake.py`. Los cuatro escenarios del mod de pruebas reciben un enlace simbólico, como ya hacía `playthrough-villages`.
- **`python3 -m tools.factorio maps`** reparte el mapa sin arrancar nada, para un checkout donde aún no ha corrido ninguna prueba.
- **Lo que se ahorra.** Git ya guardaba las cinco copias como un solo objeto (son idénticas), así que el historial no adelgaza. Lo que baja es lo que lleva cada checkout en git: de 42,8 MB de mapas a 8,6 MB (34,3 MB menos), y en disco, de 42,8 a 17,1 MB por worktree (la de `the-old-company` y la copia de `act-1-debug`; los enlaces no ocupan). Y un nuevo horneado ya no puede dejar copias distintas: escribe en un solo sitio.

Pruebas, con las copias y los enlaces borrados antes de cada una y una carpeta de datos nueva (`TOC_FACTORIO_DATA`): `locale_check` sin problemas; `data_test`, `control_test2`, `debug_test`, `keys_test` y `gate_freeplay_test` bien; `e2e_act1` 15/15, `e2e_harness` 22/22, `e2e_playthrough` 417/417 (los dos finales) y la partida a ciegas (`play new` y un `look`); cada una dejó las cinco puestas. `act-1-debug` arranca con los 10.224 chunks del mapa guardado.

## 20 dic: Hollow Cross sin Space Age (v0.14.9)

`e2e_perf` lo había encontrado el 19 dic al medir el juego base sin Space Age: sin el DLC no hay vías elevadas (son del mod `elevated-rails`, que trae Space Age), y Hollow Cross no podía poner su rampa ni su puente. Quedó en «Sin confirmar»: ¿el mod pide Space Age o la ruina tiene otro trazado? Con las decisiones delegadas, Claude eligió que el mod siga funcionando sin Space Age (**apuesta**, [decisiones.md](../decisiones.md#20-dic-2026-apuestas-delegadas-v0149-sin-space-age)).

- **Trazado a nivel.** Sin `rail-ramp`, el ramal de ida no sube al puente: sigue al sur por su propia vía, junto a la principal hacia el sur, y las dos señales oxidadas de la Compañía están en él. El acertijo es el mismo: el ramal no se cruza con nada y el peligro sigue en el empalme a nivel de la vuelta con la principal hacia el norte. Mismas palancas, trenes, horario, solución, meta y placa del Ledger. Se miraron dos más: un cruce a nivel sobre la principal hacia el norte (otro acertijo, con más palancas) y el ramal al oeste (pisa la vía vieja del sur y sale de la caja de la ruina).
- **Las palabras de la caseta y la pista** cambian donde nombraban el puente: «el ramal», «las vías principales», y la pista de los 20 min es m19g, m19 sin puente.
- **Las llaves que no existen** (Elevated rail, Quality module sin Space Age) se dan por devueltas sin decir nada; antes salía en el chat una llave desconocida.
- **Pruebas:** `e2e_signals` comprueba el trazado (elevado con Space Age; con `--vanilla`, a nivel) y que no hay piezas sin poner; `e2e_vanilla`, nueva, construye el Valle sin Space Age, hace fallar y despertar Hollow Cross, despierta las ruinas de los actos I a IV y busca «could not place» en el registro. `e2e_perf` ya no lo deja pasar como fallo conocido.

![Hollow Cross a nivel, sin Space Age](../../art/screens/hollowcross/hollowcross-ground.jpg)

*Hollow Cross a nivel, sin Space Age, en reposo antes de la primera prueba: el ramal a la izquierda con las dos señales de la Compañía, las principales y la vuelta desde el este que entra en el empalme; arriba, la caseta y el vagón volcado (cliente sin sonido, 1920 × 1080, Alt; v0.14.9).*

Pruebas: `locale_check` sin problemas; `keys_test`, `control_test2`, `data_test`, `debug_test` y `gate_freeplay_test` bien (`control_test` ya fallaba antes); `e2e_signals` 26/26 con Space Age y 26/26 con `--vanilla`; `e2e_vanilla` 10/10; `e2e_act2` 33/33; `e2e_perf --only vanilla,toc-act1,toc-awake` (2.000 máquinas) 10/10.

**Revisión de la rama (Claude, el mismo día).** Tres fallos:

- **Las partidas viejas sin Space Age seguían rotas.** Hollow Cross se construye al montar el acto II, así que una partida sin Space Age de antes ya tenía la ruina a medias (sin puente, el tren del ramal sin camino): no podía despertar, y el trazado nuevo solo servía para partidas nuevas. Ahora, al cargarla, la ruina dormida recibe el ramal a nivel y sus señales.
- **Una partida empezada sin Space Age y cargada con él** cogía el código del trazado elevado sobre la vía a nivel, y el tren del ramal buscaba un puente que no existe. Ahora cada ruina conserva su trazado (`R.layout`, `engine.adopt` al cargar).
- **La caseta decía «en el ramal»** de un tren en la principal hacia el norte al norte del empalme, y de la señal de salida de la solución: los puntos del ramal estaban más cerca que el del empalme. Ahora cada vía tiene sus puntos.

`e2e_vanilla` tiene un paso más que carga esas dos partidas: 16/16. `e2e_signals` 26/26 con y sin Space Age, `e2e_act2` 33/33, `e2e_migrate 0.14.5` 15/15; los `*_test.lua` que cargan `control.lua` saben ya de `script.on_load`.

## 20 dic: el pantalán del petrolero (v0.14.10)

El juez a ciegas de las capturas de los barcos vio el petrolero de Saint Orrin flotando a unas 8 casillas del muelle, sin nada que lo uniera a tierra, y la cubierta roja desnuda. Había dos salidas: un pantalán con su tubo o pegar el barco a la orilla. El acertijo del muelle permitía las dos (el petrolero es un fantasma de script que vacía el tanque de pesado), pero un barco pegado a tierra seguía sin tubo. Se hizo el pantalán (apuesta de Claude, [decisiones.md](../decisiones.md#20-dic-2026-apuestas-delegadas-v01410)).

- **Pantalán en Blender** (`props.py`, `kind jetty`): estribo, caballete de madera con barandilla, cabeza de hormigón con defensas, bolardos y caseta, y el tubo con su válvula hasta la columna del brazo. El **brazo de carga** va en dos sprites, recogido y desplegado; `quay.lua` cambia uno por otro cuando llega y se va el petrolero. El barco atraca a una casilla de la cabeza, con el colector en la línea del tubo.
- **Tubo de verdad**: un tubo en la salida sur del tanque de pesado y una tubería subterránea de la Compañía de 41 casillas (`toc-jetty-pipe`) hasta el borde del muelle. En la primera captura solo se veían las dos bocas, y no se leía por dónde iba; se añadió una fila de losas en el suelo encima del tubo (`kind trench`), con una tapa de registro cada 10.
- **Cubierta del petrolero**: ramales y volantes, tapas de limpieza, troncos de expansión, colector contra incendios rojo con hidrantes y chigres de amarre.
- **Un fallo de las capturas**: forzar la llegada del petrolero con uno ya en puerto dejaba dos dibujados, y al irse quedaba uno. `quay.lua` borra ahora el que hubiera antes de dibujar el nuevo.
- **Partidas viejas**: al cargar se ponen el pantalán, el brazo, las losas y el tubo, y el petrolero en puerto pasa al atraque nuevo (`storage.jetty_art`). `e2e_migrate` carga partidas de `d6a2608` (0.14.7), la de depuración guardada con el petrolero en puerto. En las de 0.10.0, de antes de la costa, el tubo no se ponía: el muelle se construye antes que su tierra ganada al mar y `can_place_entity` veía agua. Ahora solo deja fuera una boca si hay algo construido en su casilla, como el resto del muelle.
- **Revisión** (Claude, misma rama): la tubería subterránea de la Compañía tiene su propia categoría de conexión bajo tierra, para que una tubería subterránea del jugador en la línea del tubo no le robe el enlace; y en partidas viejas el tubo del tanque no se pone si tiene al lado un tubo del jugador (se uniría a su red, quizá con otro fluido). `e2e_act3` 58/58 y `e2e_migrate d6a2608` 16/16 otra vez.

Pruebas: `locale_check` sin problemas (1.075 claves); `control_test2`, `data_test`, `debug_test`, `gate_freeplay_test` y `keys_test` bien (`control_test` ya fallaba en `main`); `e2e_act3` 58/58 (con la fila nueva del pantalán); `e2e_migrate` 180 filas con todas las versiones, y 0.10.0 y 0.14.7 otra vez tras el arreglo, 32/32; `e2e_playthrough` 417/417.

Capturas en `art/screens/tanker/`; antes y después en [arte.md](../arte.md#pantalán-del-petrolero-v01410-20-dic-2026-claude).

## 20 dic: el castellano, también en las docs

La regla del idioma ([README.md](../README.md#idioma)) se había aplicado al juego, a la radio y a `marketing/es/`, pero no a las docs. Ahora la prosa en español de `docs/` (también `proceso/`) y de `tools/factorio/README.md` usa los mismos términos: del juego base en vez de «vainilla» (85 veces), centro de mando en vez de «hub», paquetes de ciencia, máquina de ensamblaje, motor de vapor, bomba costera, petróleo ligero y pesado, perforadora a combustión, Energía a vapor, torreta ametralladora, vía en vez de «raíl», perforadora en vez de «taladro», Vulcano, modo libre, en directo, bibliotecas en vez de «librerías» y «paquete de mods» para el *mod pack*. Unos 350 cambios en 25 páginas.

No se han tocado las citas (lo que dijo Jorge, como «solo el pack ligero», y los textos del juego en inglés, como «Open the hub…»), el código, las rutas, las claves ni las páginas en inglés (`rail-geometry-2.1.md` y el `README.md` de la raíz). Los nombres de tecnologías que el mod enseña en inglés (Production science pack, Rocket fuel…) se quedan así en las docs, porque son los que ven las pruebas y las metas citadas: apuesta en [decisiones.md](../decisiones.md#20-dic-2026-castellano-en-las-docs). La entrada de v0.14.6 en decisiones.md ya no dice que no queda nada abierto salvo publicar: también queda lo que se apunta en «Sin confirmar».

Pruebas: la comprobación de enlaces de las docs sin enlaces rotos y `locale_check` sin problemas (el locale no cambia).

En la revisión se arreglaron dos concordancias que dejó el cambio de género («las 207 vías, ninguna sobre agua», «más perforadoras… cuántas») y seis sitios donde «del juego base» nombraba algo que solo trae Space Age (la calidad, el centro de mando, el mecanismo de subir al cohete, el disparador de `space-platform`, el ritmo de los propulsores): ahí dice «de Space Age».

## 20 dic: la primera versión publicable (v0.15.0)

Jorge abrió Nuevo juego y vio dos entradas bajo Escenarios de mods: «The Old Company/Acts I–II (prototype)» y «The Old Company/Testing: Acts I–II and signal ruins», esta con una descripción llena de órdenes (`/toc-wake`, `/toc-goto`). Preguntó: «qué modo tengo que escoger, me gustaría que fuese super claro, déjalo ya como si fuese de producción». La respuesta era la primera, y la primera ni siquiera lo decía: hablaba de un prototipo de dos actos cuando el juego ya tiene cuatro, los récords y el epílogo.

- **Un solo escenario.** `act-1-debug` sale del mod y va al mod de pruebas (`tools/factorio/test-mod/the-old-company-tests/`), como ya pedía CLAUDE.md para los escenarios de pruebas. El que queda se llama «The Old Company», con una descripción corta: la primera línea, en negrita, «la historia completa, empieza aquí»; luego qué es, cuatro actos, sin enemigos, Space Age opcional para el epílogo, y que el mod no hace nada en otras partidas. Su imagen era un recorte del lavadero sobre marrón, igual en los dos escenarios; ahora es el cargadero con un carbonero y el título ([arte](arte.md#imagen-del-escenario-y-cartel-v0150)).
- **Las herramientas.** `server.py` busca `debug` en el mod de pruebas (y en el mod para las versiones viejas de `e2e_migrate`), enlaza allí el mapa del Valle y activa el mod de pruebas cuando una prueba con su propia lista de mods (`e2e_vanilla`, `e2e_perf`) arranca `debug`.
- **Las órdenes.** `/toc-goto`, `/toc-goto-washery` y `/toc-status` se registraban en la partida de verdad: salían en `/help` con «(testing)» y la última escribía una línea sin traducir. Ahora solo existen en los escenarios de pruebas; al jugador le quedan `/toc-map`, `/toc-radio`, `/toc-ledger` y `/toc-board`.
- **El modo libre.** Quien elige el modo libre con el mod activo no veía nada. Ahora cada jugador recibe una línea en el chat, una sola vez, con el camino al escenario (apuesta: matiza «las partidas normales no se tocan»). `gate_freeplay_test` comprueba que no se registra nada más, y nada en otro escenario.
- **Los textos.** Fuera «prototipo» de todo lo que ve el jugador: título y descripción del mod (`info.json` y locale), el final del acto I («Aquí termina el acto I»), los tres finales del acto IV con Space Age (decían que lo que sigue «llega en la próxima versión del prototipo»), el ajuste de metas («muestra el acto II») y el aviso de partida vieja. El camino al escenario va con los nombres del juego: «Un jugador > Nuevo juego > Escenarios de mods» en es-ES, «Single player > New game > Mod scenarios» en inglés. README (con «Cómo jugar» arriba), portal, FAQ, copy, posts y la línea de estado del cartel, al día. `info.json` pide `base >= 2.1.0`.

Lo que verá Jorge: en Escenarios de mods, una sola entrada del mod, «The Old Company/The Old Company» (Factorio pone delante el nombre del mod), con la imagen nueva y la descripción. Si en su carpeta de escenarios de usuario sigue la copia vieja `the-old-company`, saldrá además bajo Escenarios del usuario, desactualizada: la tiene que borrar él.

Pruebas, desde una carpeta de datos nueva y de una en una: `locale_check` sin problemas (1.080 claves); `data_test`, `control_test2`, `debug_test`, `gate_freeplay_test` y `keys_test` bien (`control_test` ya fallaba en `main`); `tools.signs.widths --check` al día; `e2e_act1` 15/15, `e2e_act2` 33/33, `e2e_act3` 58/58, `e2e_act4` 48/48, `e2e_signals` 26/26 con y sin Space Age, `e2e_vanilla` 16/16, `e2e_progress` 39/39, `e2e_records` 12/12, `e2e_gui` 27/27, `e2e_harness` 22/22, `e2e_epilogue` 49/49, `e2e_migrate` 180/180 (las versiones viejas arrancan su `act-1-debug` del mod), `e2e_playthrough` 417/417 con los dos finales, `e2e_soak` 6/6, `e2e_perf` 27/27; `play new` y `look` bien; enlaces de las docs sin rotos. A mano, en el juego sin ventana: en el modo libre el mod solo registra `on_player_created`, ni superficie, ni órdenes, ni errores; en «The Old Company» solo hay `/toc-board`, `/toc-ledger`, `/toc-map` y `/toc-radio`, y en `act-1-debug`, desde el mod de pruebas, todas las de depuración.

No hay captura de la lista de Nuevo juego: Factorio no abre esa pantalla por línea de órdenes, y llegar a ella pide hacer clic en una ventana del juego en el escritorio de Jorge. La imagen que sale junto a la entrada es `mod/the-old-company/scenarios/the-old-company/image.png`.

## 20 dic: la imagen del escenario, nítida (v0.15.0)

Jorge vio la imagen nueva del escenario en Nuevo juego y la vio borrosa. Tenía razón: era de 480 × 270 y el panel la enseña a unos 1.630 px de ancho en su pantalla Retina, más de tres veces su tamaño. Las del juego base miden 2048 × 1152.

Se sacaron capturas nuevas con el cliente, sin sonido y sin interfaz, de las ruinas despiertas del epílogo (el lavadero de noche, la plataforma del cohete, Grindle Row, el horno, el viaducto) y se juntaron con las de los barcos de los días anteriores. Un juez a ciegas eligió, mirando solo las imágenes, el petrolero en el pantalán de Saint Orrin: la única que hace parar la vista, con una forma clara y la tierra y el agua a cada lado. Para la miniatura, la proa del carbonero cargado de carbón, con un rótulo más grande para que el nombre se lea a 144 px. Las dos llevan el rótulo «THE OLD COMPANY» en el estilo de los letreros de la Compañía ([arte](../arte.md#imagen-del-escenario-y-miniatura-del-mod-v0150-20-dic-2026-claude)).

La imagen va a 1920 × 1080, el tamaño de la captura, sin ampliar. Sin pérdida pesaba 3,4 MB; con 256 colores (octree con difuminado) se queda en 0,8 MB y el rojo minio y el agua no cambian; el corte por mediana volvía marrón el borde rojo. Lo hace `marketing/keyart/finalise.py`, y `make_visuals.py` lo llama, así que repetir el kit ya no vuelve a dejar la imagen de 480 × 270. La captura sin pérdida del petrolero (4,2 MB) no va en git: el script usa su copia en JPG del repo si no la encuentra, y lo avisa.

Lo flojo, según el juez: la imagen dice más «compañía industrial» que «ruinas», y el lavadero de noche es más fiel a la premisa pero necesita una toma más cerrada. Queda para otra pasada.

## 20 dic: las letras de los letreros, también sin Alt (v0.15.1)

Jorge, jugando, mandó una captura: «los textos de las señales se ven solo con el alt». El tablón «Ermita Coal Washery» estaba en blanco: las letras de los letreros se pintaban solo con Alt (`only_in_alt_mode`), como las etiquetas del juego, y sin Alt quedaba un tablón esmaltado vacío. Claude decidió (apuesta, [decisiones.md](../decisiones.md#20-dic-2026-apuestas-delegadas-v0151-las-letras-de-los-letreros-siempre)) que lo pintado en un letrero es parte del letrero y se ve siempre; el estilo que aprobó Jorge no cambia. Con la misma regla se miraron los otros tres dibujos con Alt: el visto de una placa de récord batida, los iconos de la pizarra del Maestro y el visto o la cruz de una parada son marcas encima de algo y siguen con Alt ([arte.md](../arte.md#las-letras-siempre-v0151-20-dic-2026-claude)).

- `lib.world_text` pinta sin `only_in_alt_mode`; vale para todos los letreros y para el título del tablero de estaciones del horno.
- **Partidas viejas**: un objeto dibujado guarda su opción, así que al cargar se repinta cada letrero (`lib.signs_refresh`, que ya corría en cada actualización) y `lib.letters_always` pasa a siempre cualquier otro texto del mod en el mundo (`storage.letters_always`).
- **De lejos**: las letras son del tamaño del mundo y menguan con el tablón; a zoom 0,25 son una raya clara sobre el esmalte. `LuaRendering` no tiene límite de zoom para un texto, y no hizo falta.
- **El cuadrado rojo** de la misma captura, junto al jugador en el paso 3 de 11: no lo dibuja el mod. Ningún script dibuja allí un rectángulo ni un sprite rojo (el único dibujo cerca del lavadero es la zapata del hueco y el nombre del letrero), y no salió en las capturas del escenario real en ese mismo paso, con y sin Alt. Lo más probable es algo del propio juego que el cliente pinta junto al personaje (la vista previa en rojo de algo que no se puede poner, o el aviso de una máquina sin combustible), que `take_screenshot` no dibuja. Queda apuntado para que Jorge diga qué tenía en la mano o qué ve al pasar el ratón por encima.

Pruebas: `locale_check` sin problemas; `data_test`, `control_test2`, `debug_test`, `gate_freeplay_test` y `keys_test` bien (`control_test` ya fallaba en `main`); `e2e_act1` 15/15 y `e2e_act3` 58/58, `e2e_harness` 22/22, `e2e_migrate` 180/180. `e2e_act1` y `e2e_migrate` cuentan ahora como letra suelta cualquier texto del mod que siga solo con Alt.

Capturas sin Alt, 1920×1080, en inglés, en [`art/screens/signs-always/`](../../art/screens/signs-always/):

| <img src="../../art/screens/signs-always/washery-sign-noalt_z1.jpg" width="360" alt="El tablón del lavadero sin Alt, a zoom 1"> | <img src="../../art/screens/signs-always/orrin-quay-noalt_z05.jpg" width="360" alt="El muelle de Saint Orrin sin Alt, a zoom 0,5"> |
|---|---|
| _«Ermita Coal Washery» sin Alt, zoom 1, recorte a tamaño real (v0.15.1)_ | _Saint Orrin sin Alt, zoom 0,5: el tablón del muelle y las chapas de los tanques y del gas (v0.15.1)_ |

## 20 dic: el plano del Valle cabe en la pantalla (v0.15.2)

Jorge empezó una partida en su Mac (Retina, en español): «el mapa aparece demasiado grande al empezar una partida como si fueses a jugar normal». El plano se salía por la derecha y por abajo, y el texto de debajo iba en una sola línea.

- **La causa.** El plano ya intentaba caber (resolución entre escala, menos un margen), pero se abría en `on_player_created`, y ahí el juego dice siempre 1920 × 1080 al 100 % (la API de `LuaPlayer.display_resolution` y `display_scale` lo pone así; los de verdad llegan justo después con `on_player_display_*_changed`). Con esos números salía a su tamaño natural, 1720 × 848, y en la ventana de Jorge (1205 × 756 puntos) no cabía. El texto no tenía ancho máximo y ensanchaba la ventana.
- **El arreglo** (apuesta de Claude, [decisiones.md](../decisiones.md#20-dic-2026-apuestas-delegadas-v0152-el-plano-cabe-en-la-pantalla)): al llegar, el plano se apunta en `storage.map_due` y se abre en el primer aviso de la pantalla real o en el siguiente segundo (`valley_map.tick`, al final del `on_nth_tick(60)`). Ocupa como mucho el 85 % del ancho y el 75 % del alto en unidades de la interfaz, nunca más que su tamaño natural; el texto se parte al ancho del plano. Si cambia la ventana o la escala, se ajusta otra vez. Va por encima de la radio y de la guía, que se abren en el mismo segundo (antes la radio le tapaba una esquina).
- **Las otras ventanas.** La decisión del horno y las obras del acto II se ponían a la derecha del centro sin mirar el borde: en la ventana de Jorge se salían. Ahora pasan por `lib.on_screen`, igual que la guía y las metas. Las medidas comunes están en `lib.screen_size` y `lib.fit_size`.
- **Herramientas.** Con `--gui`, `--res` de `screens.py` fija también la ventana del cliente (`--window-size`). En este Mac el juego trabaja en puntos y la ventana no pasa de la pantalla (1512 × 982), así que no hay captura a 1920 × 1080; y la escala de la interfaz no se pudo fijar desde el `config.ini` del cliente.

Pruebas: `locale_check` sin problemas; `control_test2`, `data_test`, `debug_test`, `gate_freeplay_test` y `keys_test` bien (`control_test` ya fallaba en `main`); `e2e_gui` 28/28 (el paso del plano espera a que se abra y comprueba que cabe), `e2e_act1` 15/15, `e2e_harness` 22/22.

Capturas con el cliente, en español, en `art/screens/mapfit/`: `map-1205x756-es.jpg` (la ventana de Jorge, 2410 × 1512 píxeles, escala automática 75 %) y `map-1291x900-es.jpg`.

**El idioma del plano.** En la captura en español (y en la partida de Jorge) el plano salía con el dibujo en inglés («THE VALLEY», «your pod»), aunque existe `valley-map-es.png`. Mismo motivo que la pantalla: `LuaPlayer.locale` vale `en` durante `on_player_created` y el de verdad llega con `on_player_locale_changed`, en las capturas después de abrirse el plano (un segundo tras entrar seguía en `en`). Ahora ese evento cambia el dibujo del plano abierto (`valley_map.on_locale_changed`). Es estado de la partida, igual en todos los ordenadores. Los nombres del dibujo en español salen del locale `es-ES` (`art/map/valley_map.py` lee las claves `toc-place.*`), así que coinciden: Ermita Head, Cwm Doran y Grindle Row se quedan en inglés, como en el texto del juego. En el borde izquierdo, «Herrería de Brookhead» salía cortada («errería»), y en inglés «Brookhead Smithy» pisaba el marco: `art/map/valley_map.py` mete ahora cada nombre dentro del marco, en cualquier idioma, y aparta hacia arriba o abajo un nombre que tocaría otro ya escrito (en español, «Plano inclinado de Ermita» tocaba «Lavadero de carbón de Ermita»). Se redibujaron los dos planos; aparte de esos nombres, no cambia nada. Capturas rehechas: las dos con el dibujo en español y la radio debajo del plano.

## 20 dic: listo para el portal de mods (v0.15.2)

Jorge pidió publicar el mod en el portal de Factorio y dejó en manos de Claude la licencia y la ficha. El mod no estaba en el portal (la API daba 404 para `the-old-company`). No se ha subido nada: queda todo preparado y probado para que lo suba él ([publicar.md](../publicar.md)).

- **El paquete** (`tools/package.py`): solo lo que git sigue en el mod y lee el juego, bajo `the-old-company_0.15.2/`, con el mapa del escenario como fichero de verdad. Sale igual byte a byte cada vez. 20,3 MB y 266 archivos; fuera, los dos guiones de prueba que solo piden los escenarios del mod de pruebas.
- **Instalado en limpio** (`e2e_package`, 23/23): una carpeta de datos nueva con solo el zip, el escenario del jugador con Space Age y sin él, y el modo libre. El modo libre no se dejó probar del todo con el juego: un mod no puede leer el chat de otro y una partida de `--test-scenario` no guarda (`game.auto_save` no hace nada ahí), así que la prueba mira dos cosas: con un jugador, que el mundo no cambia; con un servidor, que el mod no guarda nada y solo escucha al jugador nuevo. Que la línea salga una vez lo sigue probando `gate_freeplay_test`.
- **La subida** (`tools/publish.py`), con las cuatro API de la wiki (publicar, versión nueva, ficha, imágenes) y la clave solo desde `~/.config/factorio/mod-portal-api-key`. Con `--dry-run` enseña qué mandaría.
- **La ficha** (`marketing/portal/`): categoría `scenarios`, porque el portal tiene una para eso y es lo que es el mod; etiqueta `trains`, la única que describe el juego de verdad; MIT.
- **El arte, con exactitud.** El encargo pedía decir que no hay imágenes hechas con IA. Mirando [arte.md](../arte.md) no es así del todo: los siete sprites de edificios del acto I son maquetas de Blender repintadas con Vertex AI. La ficha lo cuenta tal cual, junto con lo demás (letreros, barcos y objetos de Blender sin repintar, iconos y plano dibujados con código, imágenes del escenario y galería sacadas del juego) y que nada se generó desde cero. Queda para que Jorge diga si lo quiere de otra forma.

Pruebas: `e2e_package` 23/23; `locale_check` sin problemas; `gate_freeplay_test` bien.

## 20 dic: Cargo Ships, solo en nuestro escenario (v0.15.3)

La revisión del paquete antes de subirlo encontró un fallo de verdad. Desde v0.14.7, con Cargo Ships instalado, `water_transport` (su barca suelta cruzaría el mar del acto I) se apagaba en `data-final-fixes.lua`. Los datos son los mismos para todas las partidas, así que también quedaba bloqueada en el modo libre y en cualquier otro escenario: Cargo Ships no se podía usar con The Old Company activado. Y la ficha promete que el mod no hace nada en tus otras partidas.

- **El bloqueo, en la partida.** Los datos ya no tocan la tecnología. `lib.sea_tech` la apaga al empezar nuestro escenario (o uno de pruebas) y al cargar una partida suya, y la enciende al abrirse el acto III, como antes.
- **Las partidas que ya estaban rotas.** Factorio guarda en la partida si una tecnología está encendida: al quitar el cambio de los datos, una partida del modo libre jugada con la 0.15.2 seguía sin ella (comprobado quitando el arreglo: la fila falla). Fuera de nuestro escenario, `control.lua` registra ahora `on_configuration_changed` y nada más (en el modo libre, junto con la línea del chat): si el mod viene de una versión de la 0.14.7 a la 0.15.2, el prototipo de Cargo Ships la tiene encendida y nadie la ha investigado, la enciende. Eso es justo lo que apagamos nosotros; si otro mod la apaga en sus datos, no se toca.
- **La prueba.** El Cargo Ships de verdad no está en el repo: `tools/factorio/test-mod/cargo-ships-stub` es un mod de mentira con ese nombre y solo la tecnología. `e2e_cargo_ships`, 12/12: en el modo libre se puede investigar; en nuestro escenario sale bloqueada y no se puede; en `act-1-debug` se enciende al abrirse el acto III; una partida del modo libre de la 0.15.2 la recupera al cargarla, y una de nuestro escenario la sigue teniendo bloqueada.
- **La ficha.** Fuera la línea «Problema conocido: Cargo Ships», en inglés y en castellano; ahora «no hace nada en tus otras partidas» es verdad. De la galería salen las imágenes 4 y 5 (el tren en Grindle Row y la pregunta del horno): capturas viejas de 960 px con un rótulo de depuración en el minimapa. Después, por las normas de la comunidad de Factorio (dic 2026): la página lleva arriba «How this was made», un bloque corto en primera persona de Jorge (no sabe dibujar, tenía claro el aspecto y guió cada paso; los siete sprites del acto I, maquetas de Blender repintadas con Gemini eligiendo él las tomas), y ninguna imagen de la galería ni la miniatura enseña esos siete sprites: salen el key art (la casa de bombas: el pozo inundado y la caldera) y la primera ruina con la guía. Entra una captura nueva, sin interfaz, de un tren parado en Grindle Row Halt (cliente de verdad, sin sonido, desde la partida del capítulo `act3`); también se sacaron el pueblo y el horno de Number One, pero se veían vacíos y no entran. Quedan tres imágenes.

Pruebas: `data_test` (con y sin Cargo Ships), `gate_freeplay_test`, `control_test2`, `debug_test`, `keys_test` y `locale_check` bien; `e2e_cargo_ships` 12/12; `e2e_package` 23/23 con el zip de la 0.15.3 (20,3 MB, 266 archivos).

## 20 dic: el repo, listo para hacerse público (v0.15.4)

Jorge quiere abrir el repo de GitHub. Antes de tocar nada, tres revisiones solo leyendo, sobre las 231 confirmaciones de todas las ramas y sin mandar nada fuera: secretos, datos personales y del trabajo, y contenido y licencias. No apareció ninguna clave: la del portal vive fuera del repo, la contraseña de RCON se genera en cada arranque y el `player-data.json` de las capturas solo lleva un nombre de usuario de mentira. Sí aparecieron cosas que no tenían por qué estar: el nombre de un proyecto de Google Cloud y una cuenta del trabajo en la sección de Vertex de [arte.md](../arte.md), y como valor por defecto en `vertex-gen.sh`; rutas de la carpeta personal en dos JSON de `art/screens/headless-test/`; y `vertex-test/`, cuatro texturas de ladrillo hechas desde cero que no usaba nada y que no casan con «ninguna imagen generada por IA desde cero».

- **La licencia.** MIT, como en el portal, en `LICENSE` en la raíz y dentro del mod, así que va en el zip: `tools/package.py` la mete y la pide, y `e2e_package` tiene una fila más (24/24). Una nota al final dice lo que no cubre: Factorio y lo que se ve en las capturas es de Wube, y siete sprites del acto I están repintados con Vertex AI.
- **Vertex, sin proyecto.** `vertex-gen.sh` ya no trae ninguno: lo lee de `VERTEX_PROJECT` o de `vertex.local.env`, que está en `.gitignore`, y si no hay, para y dice dónde ponerlo. arte.md lo explica con `<tu-proyecto>`.
- **Lo demás.** Rutas relativas en los dos JSON; `.claude/settings.local.json` en `.gitignore`; el README empieza con unas líneas en inglés (qué es, el enlace del portal, que las docs están en castellano, MIT, hecho con Claude Code) y tiene una sección de licencia; fuera las frases viejas de «el repo es privado» y «sin publicar». `publish.py details --source` manda el enlace al código, y sin `--source` no, porque el repo aún no es público.
- **Lo que no se arregla aquí.** El historial: el correo del trabajo en 56 confirmaciones, el usuario de GitHub con el nombre de la empresa en casi todas y en los 63 PR, y el proyecto de Google Cloud en versiones viejas. Eso pide reescribir el historial y, mejor, publicarlo como repo nuevo; la lista está en [publicar.md](../publicar.md#repo-público).

Sin capturas: no cambia nada que se vea en el juego.

Pruebas: `locale_check` sin problemas (1080 claves); `control_test2`, `data_test`, `debug_test`, `gate_freeplay_test` y `keys_test` bien; `e2e_package` 24/24 con el zip de la 0.15.4 (20,3 MB, 267 archivos).

## 20 dic: el repo, abierto como repo nuevo

Con la v0.15.4 ya en el portal, Jorge eligió la opción A: un repo público nuevo con el historial reescrito, y `herencia-arte` privado como archivo. El historial viejo enseñaba la cuenta del trabajo en casi todas las confirmaciones y en los 63 PR, y el proyecto de Google Cloud de la empresa en versiones viejas de las docs; las páginas de los PR no se pueden reescribir, así que un `push --force` no bastaba.

- **La copia.** Solo `main`, reescrita con `git filter-repo`: confirmaciones de Jorge con su cuenta personal, fuera nombres del trabajo, rutas personales y líneas `Claude-Session:`, y `vertex-test/` fuera también del pasado. 208 confirmaciones; el árbol final es idéntico al del archivo.
- **La revisión.** Otro agente, sin fiarse del primero, miró los 4.444 objetos, los mensajes y los mapas: ni restos del trabajo ni claves.
- **El repo:** https://github.com/jorgeorejas/the-old-company. La ficha del portal enlaza el código.

Sin capturas: no cambia nada del juego.

## 20 dic: material para anunciar el mod

Con el mod en el portal y el repo abierto, Jorge pidió preparar el anuncio sin publicar nada: los borradores y las imágenes los sube él, si quiere y cuando quiera. Todo está en [`marketing/launch/`](../../marketing/launch/README.md) y es **apuesta** de Claude (20 dic 2026) hasta que Jorge lo lea.

- **Cuatro textos, en inglés.** El hilo para el foro oficial (Mods, f=190), en BBCode; el post de r/factorio con tres títulos, el primer comentario y respuestas para las preguntas que vendrán (la IA, el multijugador, con o sin Space Age); un mensaje corto para sugerir el mod a quien hace vídeos, con la lista de canales y cómo llegar a ellos, todo sin comprobar; y el plan: qué va primero, a qué hora y qué mirar después.
- **La IA, arriba y sin rodeos.** La investigación ([el hilo del foro sobre IA y divulgación](https://forums.factorio.com/131622)) dice que contarlo de entrada sale mejor que el que te pillen, y que el arte levanta más quejas que el código. El foro y Reddit lo dicen en una línea antes de la lista de lo que trae el mod (Claude Code para el código y la historia; Gemini para siete sprites del acto I) y luego repiten palabra por palabra el «How this was made» del portal.
- **Las imágenes, sacadas del juego.** Cliente de verdad, sin sonido, sin interfaz y sin nombre de jugador. Ninguna enseña los siete sprites repintados del acto I, la misma regla que la galería del portal. El vídeo y el GIF son los dos trenes fantasma de la Compañía chocando de frente en la vía única de Halfway Loop, junto a Ebbwater Halt. Faltan capturas de ventanas (radio, tablón de Confianza, Ledger, decisión del horno): había otro Factorio abierto y no se tocó.
- **La revisión.** Una segunda pasada comparó cada frase con el repo y con las páginas en vivo (todos los enlaces dan 200 menos lemmy.world, que contesta 403 a los scripts). Salió que el carbonero carga mineral de hierro y no carbón; que el arte propio no es solo el del acto I (barcos, letreros y casetas de señales son de Blender); que «llevo tiempo con esto» no era verdad (el primer commit es del 15 dic); que había que avisar de que las notas de diseño están en castellano; y que de cuatro canales de YouTube se decía de memoria que juegan con mods. Todo corregido.

| Imagen principal: el petrolero en el pantalán de Saint Orrin | Halfway Loop: los dos trenes fantasma, atascados |
| --- | --- |
| ![El petrolero en el pantalán de Saint Orrin con el rótulo THE OLD COMPANY](../../marketing/launch/hero.jpg) | ![Dos trenes fantasma de frente en Halfway Loop, junto a Ebbwater Halt](../../marketing/launch/shot-halfway-loop-ghost-trains.jpg) |
| **El carbonero cargado en el cargadero, con el mareógrafo** | **Un tren parado en Grindle Row Halt** |
| ![El carbonero con las bodegas llenas de mineral de hierro y el mareógrafo en el muelle](../../marketing/launch/shot-staithe-collier.jpg) | ![Un tren en Grindle Row Halt](../../marketing/launch/shot-grindle-row-halt.jpg) |

![GIF de 5 s: los trenes fantasma se encuentran de frente en la vía única](../../marketing/launch/launch.gif)

_El GIF (880 × 495, 5 s, 5,3 MB); el mismo plano en MP4 de 1280 × 720 para Reddit está al lado, en `launch.mp4` (2,5 MB)._

Sin cambios en el juego.
