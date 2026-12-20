# Acto IV: Number One Works

**Apuesta (17 dic 2026, Claude, acto4.md):** toda esta página. Jorge delegó en Claude las decisiones de diseño de los actos el 17 dic 2026 («I trust your design decisions»), así que nada de lo que sigue está confirmado. Lo que ya estaba decidido y aquí solo se aplica va enlazado a su página.

El acto IV va de la hora 25 a la 32. El jugador entra en el recinto amurallado de la Compañía y pone en marcha el horno alto: una cadena de cuatro pasos con un subproducto, la escoria, que hay que reciclar. Después decide entre los dos finales en el mando del horno y restaura la vieja plataforma de lanzamiento, que abre el epílogo ([epilogo.md](epilogo.md)).

## Lo que ya estaba decidido

| Tema | Decisión | Página |
| --- | --- | --- |
| Zona | Number One Works; sin menas; barrera de entrada: la puerta del recinto | [mapa.md](mapa.md) |
| Ruinas | Tolvas, estufas, horno alto y vieja plataforma de lanzamiento | [mapa.md](mapa.md) |
| Dificultad | Cadena de cuatro pasos con un subproducto que hay que reciclar | [ruinas.md](ruinas.md), [prd.md](prd.md) |
| Llaves | Quality module en el horno alto («tras la decisión final»); Rocket silo en la plataforma | [arbol.md](arbol.md), `key-list.lua` |
| Radio | Mensajes 36–43 con las preguntas 4 y 5; E1–E2 del epílogo; pistas a los 20 y 40 min | [radio-guion.md](radio-guion.md), [radio.md](radio.md) |
| Final | Se decide en el horno alto, con dos finales y los pasos del epílogo | [epilogo.md](epilogo.md) |
| Récords | Advanced circuit (oficinas del horno), Low density structure (horno alto) y 6 placas ocultas en el horno | [records.md](records.md) |
| Reglas de ruina | Sin texto de ayuda; al pasar el ratón se ve qué entra y qué sale; 60 s al ritmo correcto; fallar no cuesta nada; planos prohibidos dentro | [ruinas.md](ruinas.md) |

## Lecciones de las pruebas que aplica este acto

Salen de las dos partidas de prueba del 17 dic (veterano y novato) y de la investigación sobre tutoriales. Son las mismas reglas que pone [acto3.md](acto3.md), para que los dos actos se comporten igual.

- **Cada máquina de la ruina se lee al pasar el ratón:** dice qué entra y qué sale. El hueco es una placa que se puede señalar (`toc-gap-3x3`, común a todas las ruinas, ver [epilogo-impl.md](epilogo-impl.md#datos-nuevos-data-stage)) y dice qué entra y qué sale por él, sin nombrar la pieza.
- **Siempre hay una meta a la vista:** el capítulo IV de la guía (meta con flecha y marca en el mapa), el tablero de estaciones del horno y la radio. Nada esencial va solo por la radio.
- **Lo que está cerrado dice por qué:** la puerta dice qué la abre y la plataforma dice qué investigaciones piden sus piezas.
- **Las pistas no llegan tarde ni antes de tiempo:** el reloj de atasco del horno empieza cuando el horno se ahoga en escoria, no al encontrarlo. Montar los trenes puede llevar horas, y eso no es estar atascado. A los 8 min de atasco la guía ya señala el hueco.
- **No se copia ningún juego concreto.**

## Dónde está

**Apuesta (17 dic 2026, Claude, acto4.md).** Medido en el terreno real (semilla 8960000, `calculate_tile_properties` sobre `toc-valley` en un servidor sin ventana, cada 8 casillas, 17 dic). Coincide con lo que supone [acto3.md](acto3.md): «la tierra media (x 2280–2560, y 230–620)».

- **El promontorio de Number One:** tierra alta (elevación 20–30) al noreste de Saltmouth, de x 2184 a 2752 e y 136 a 632 (unos 0,12 km²). El acto IV se reserva la caja `x 2140–2760, y 130–620` más la banda de la calzada. Solo toca al acto III en el extremo de la barra (2100, 645), que es donde se pasan el relevo.
- **La barra y el islote** (del acto III): la barra de Saltmouth llega hasta (2100, 645). De ahí al islote, x 2152–2184 e y 512–600, hay bajío (elevación −3 a −1).
- **El estrecho del Horno:** agua de entre −14 y −6 de elevación entre el islote (x ≈ 2186) y el promontorio (x ≈ 2304), a la altura y = 528. Son 118 casillas, como el estrecho de Ermita.
- **La calzada de Number One:** es la vía vieja. Va en dos tramos:
  - De la barra al islote, en diagonal: (2100, 645) → (2130, 605) → (2165, 560) → (2186, 528).
  - Del islote a la puerta, recta por y = 528 de x 2186 a x 2330.
  - Está rota: el mod pone un bajío que se vadea (banda de 12 casillas de agua poco profunda), igual que en Ermita ([mapa.md](mapa.md)).
  - Los pueblos la rehacen con su Confianza ([obra de Confianza](#obra-de-confianza-la-calzada-de-number-one)).
  - El relleno está abierto desde el acto I, así que el jugador también puede tender su propia vía. La calzada es el atajo de la línea vieja, no una barrera total.
- **La tapia:** rectángulo de muro de la Compañía de x 2330 a 2490 e y 290 a 550 (160 × 260), de una casilla de grueso, indestructible y que no se puede minar. Es la barrera real del acto para los trenes: no entra una vía hasta que se abre la puerta.
- **El postigo (cambio de integración, 17 dic 2026, Claude):** [mapa.md](mapa.md) decidió que «a pie se va a todas partes desde el principio». Por eso la tapia oeste tiene un postigo de una casilla, siempre abierto, en (2330, 510). Antes de abrirse la puerta, dentro todo está dormido y gris, las oficinas están cerradas (el libro no se abre: «The offices are shut until the gate is worked.») y m36 no salta: el jugador puede mirar el horno de cerca, pero la historia del acto IV empieza con la puerta.
- **La puerta:** hueco de 8 casillas en la tapia oeste, x = 2330, y 524–531, cerrado con cuatro piezas de 1 × 2 (`toc-works-gate`). Se abre cuando despierta el cargadero de mineral, que cierra el acto III (m35: «The gate's open»). Al abrirse se quitan las piezas y la vía vieja entra recta por y = 528.
- **Se ve desde el principio** (la montaña de The Witness, [mapa.md](mapa.md)):
  - Al crear el mundo se cartografía un cuadro de ±48 casillas alrededor del horno (`reveal` «furnace-landmark») y se escribe en el mapa «Number One Works» (`render_mode = "chart"`). En el mapa (M) se ve un punto lejano al noreste desde el primer minuto.
  - El sprite del horno mide unas 14 casillas de alto, así que se ve desde el islote y desde el final del muelle del cargadero, a unas 400 casillas.

Comprobado en el terreno: todo lo que va dentro de la tapia queda en tierra; la franja de fuera de la tapia oeste (x 2250–2330) también es tierra y baja a la orilla en x ≈ 2245; y la plataforma (y 315–345) y el horno están en lo alto (elevación 25–30).

### Terreno en el juego (v0.10.2)

**Apuesta (18 dic 2026, Claude, tramo 7 de [prototipo.md](prototipo.md)).** Tendido en `layout-act4.lua` y `scripts/act4/terrain.lua`, sin tapia ni ruinas: solo el suelo y los sitios reservados, medidos sobre las casillas generadas.

- **Corrección a lo de arriba:** a la altura de la puerta (y 500–540) la orilla oeste del promontorio está en x ≈ 2290–2300, no en 2245: entre el islote y el promontorio hay agua de x ≈ 2196 a 2290. El vertedero de escoria, en (2300, 440), sí queda en tierra.
- **La calzada de Number One:** hundida, bajío vadeable de 12 casillas de ancho por los dos tramos de arriba, de `works-gate` (2100, 645) al islote y del islote a la puerta (x 2330, y 528). Empalma con la línea de la barra del acto III ([acto3.md](acto3.md#terreno-en-el-juego-v0102)).
- **Sitios reservados**, todos en tierra seca y sin árboles, rocas ni acantilados: el recinto entero dentro de la tapia (x 2331–2490, y 291–550), las oficinas, la ruina del horno, el muro de placas, la plataforma de lanzamiento (centro (2420,5; 330,5), caja x 2400–2445, y 315–345), el vertedero de escoria, el tablón de la calzada en el islote (2172, 560) y el postigo. La tapia entera, también su esquina sureste, cae en tierra.
- Se llega andando desde Saint Orrin, por la barra y la calzada, hasta dentro del recinto. Lo comprueba `e2e_act3` (sección del terreno).

### La tapia, antes del acto (v0.11.2)

**Apuesta (18 dic 2026, Claude, tramo 10 de [prototipo.md](prototipo.md)).** La tapia, el postigo y la puerta se construyen con el cierre del acto III, para que Number One Works se vea desde el final del cargadero (`scripts/act4/wall.lua`; ver [acto3.md](acto3.md#el-cierre-en-el-juego-v0112)): 831 piezas de muro de piedra bloqueadas en el anillo x 2330–2490, y 290–550, el postigo abierto en (2330, 510) y la puerta como 8 piezas de 1 × 1 (`toc-works-gate`, «Worked from the ore staithe.»), no 4 de 1 × 2. El cargadero, al despertar, llama a `act4.open_gate()`: se quitan las piezas y queda `storage.act4.gate_open`. La vía que entra por y = 528, el horno, las oficinas y la plataforma llegan con el tramo 11. La ventana de metas pasa al acto IV un minuto después del final del acto III, con solo `a4-cross` («Go into Number One Works»), que se cumple al entrar en el recinto con la puerta abierta (`storage.act4.entered`) y deja dicho que hasta ahí llega esta versión. Partidas viejas: no se pone donde el jugador tenga algo suyo en la línea de la tapia.

| <img src="../art/screens/act3-terrain/coast.png" width="300" alt="La barra hacia Number One"> | <img src="../art/screens/act3-0.11.2/number-one-gate-open.png" width="300" alt="Puerta de Number One"> |
|---|---|
| _La barra desde la orilla del cargadero hasta `works-gate` y, al noreste, el promontorio de Number One Works (v0.10.2, vista del mapa)_ | _La puerta de Number One abierta en la tapia al cerrar el acto III (v0.11.2)_ |

### El recinto y el horno en el juego (v0.12.0)

**Apuesta (19 dic 2026, Claude, tramo 11 de [prototipo.md](prototipo.md)).** Lo que hay en el juego desde v0.12.0. Donde no coincide con el plan de más abajo, manda esta sección; lo sustituido está en [Histórico](#histórico).

- **Cuándo se construye:** al crear el mundo, dormido (`scripts/act4/init.lua`, `setup` versión 1; el horno en `scripts/act4/furnace.lua`). Al crear el mundo se cartografía `furnace-landmark`. Partidas viejas: se construye al actualizar el mod, salvo que el jugador tenga algo suyo (que se pueda minar) dentro de la tapia. En ese caso no se construye (`storage.act4.skipped`, con una línea en el log) y, al abrirse la puerta, el horno cuenta como despierto para que las metas no se queden colgadas.
- **Plano real.** Con una sola fila de piezas, la línea cabe entre la vía y la casa del horno sin cruzar cintas:

  | Pieza | Dónde | Notas |
  | --- | --- | --- |
  | Vía de los apartaderos | y = 527, x 2331–2441, tope de muro en 2442,5 | Se pone al abrirse la puerta, sobre una explanada de piedra (x 2331–2446, y 522–532). Bloqueada |
  | Parada | (2437, 529) | Se llama «Number One»: el nombre de una parada no se puede traducir, y el nombre de la obra es el mismo en los dos idiomas |
  | Tolvas | mineral (2418, 524), carbón lavado (2422, 524) | Con filtro, abiertas al jugador. Llevan su objeto dibujado en la tapa y lo dicen al pasar el ratón («Takes [mineral] Iron ore only.», `toc-hover.n1-bunker`), igual que la tolva del acero: en una partida a ciegas no se distinguía la de mineral de la de carbón, porque el filtro solo se ve en la ventana de la tolva |
  | Tanque de gas | (2397,5; 522,5) | Con filtro de gas de petróleo, cuatro bocas. Las bombas desde el vagón las pone el jugador |
  | Horno de coque | **uno**, (2421,5; 520,5) | Encima de la tolva de carbón; su coque sube por una cinta en x 2421,5 |
  | Estufas | (2394,5; 515,5) y (2400,5; 515,5) | Gas del tanque por y 517,5; el viento caliente sube por x 2397,5 hasta y 436,5 y entra por la cara oeste del horno |
  | Horno alto | F (2420,5; 440,5) | Mineral y coque por la cara sur; fundente y escoria por la cara oeste; arrabio por la cara este. La Compañía dejó **50** de piedra de fundente |
  | Hueco | (2408,5; 440,5), 3 × 3 | Entra escoria por el este (cinta y 440,5) y sale piedra por el sur, que vuelve por y 443,5 al horno. El insertador que lo alimenta espera a que haya algo en el hueco |
  | Convertidor | **uno**, (2428,5; 440,5) | Su acero va a una tolva abierta en (2433, 441) |
  | Cinta vieja y vertedero | y 440,5 al oeste hasta la tapia, falta una pieza de cada tres; vertedero en (2300, 440) | |
  | Mando y tablero | mando (2433, 451); tablero en (2433, 447,5) | Cinco lámparas: cuatro estaciones y el hueco |
  | Oficinas y libro | muros x 2344–2359, y 494–505, puerta al sur; libro (2352,5; 500,5) | |
  | Muro de placas | x 2402–2437, y 414,5, con su nombre en el suelo | Las placas son las de [records-impl.md](records-impl.md) (y = 416) |

- **Recetas:** las de [Recetas y ritmos](#recetas-y-ritmos), salvo el coque: **5 de carbón lavado → 4 de coque en 8 s** (30 por minuto, lo que come el horno). Con un solo horno de coque y la receta del plan, el horno alto se paraba cada pocos ciclos. El script le pone coque al horno de coque cuando le queda poco: el jugador le trae carbón lavado, nunca combustible.
- **Estados:**
  - Dormida: insertadores parados, máquinas en gris con su nota al pasar el ratón (`toc-hover.n1-*`). Aunque las tolvas estén llenas, no se mueve nada.
  - Removiéndose: desde que se abre la puerta. Se ponen los apartaderos y las máquinas funcionan con lo que les llega.
  - Una estación se enciende tras 10 s trabajando. Cuenta como trabajando la que terminó una receta en los últimos 12 s. El horno de coque, las estufas y el convertidor cuentan también si esperan con la salida llena después de haber trabajado: van por delante del horno, no están parados. El horno alto con la salida llena no cuenta: eso es el atasco.
  - Despierta: 60 s seguidos con las cuatro estaciones y el molino trabajando y 6 recetas del horno en ese minuto. Al despertar, todas las lámparas en verde, «Lit» sobre el mando, y las máquinas pasan a ser del jugador sin poder minarse.
- **Atasco y pistas:** el reloj cuenta los segundos con al menos **2** de escoria en la salida del horno y la salida llena (o el horno sin trabajar). La salida del horno se llena con 6 de escoria, así que con 10, como decía el plan, el reloj no arrancaba nunca. A los 8 min la meta señala el hueco. **m40 a los 10 min y m41 a los 20**, los tiempos de las demás pistas del juego (`lib.HINT1_MINUTES`, `HINT2_MINUTES`), con `drop_if_awake`.
- **El hueco:** solo cuenta un `toc-slag-mill` a menos de 0,6 casillas del centro. Un fantasma (el molino solo planeado), un cadáver o una cinta que lo cruce no cuentan como nada puesto. Con un cofre o con otra máquina, el insertador saca la escoria y el horno deja de ahogarse, pero la lámpara del hueco sigue apagada y el horno no despierta. Si se quita el molino, la cuenta vuelve a 0.
- **Con la puerta cerrada:** se entra a pie por el postigo y se ve todo, pero el libro dice «The offices are shut until the gate is worked.», no hay m36 y el tablón de la calzada dice que espera a la puerta.
- **El libro:** al abrirlo, la patente «Number One drawings» (las tres recetas), m37 con la pregunta 4 y sus botones. m38 (a, b o c) llega con la primera estación encendida, con el horno despierto o a los 20 min.
- **Metas (capítulo del acto IV):** `a4-cross`, `a4-ledger`, `a4-supply` (estaciones N de 4; pide Fluid wagon y Number One drawings; marcas en la parada, en los campos de hierro del acto II y en el pozo de gas de Ebbwater; la línea del tablero), `a4-choke` (el horno; a los 8 min, el hueco y el empujón) y `a4-wake` (la línea entera: segundos seguidos de 60 y recetas de 6). Con todo hecho, en v0.12.0, la ventana decía que el mando llegaba en la versión siguiente; desde v0.12.2 sigue `a4-control` ([La decisión en el juego](#la-decisión-en-el-juego-v0122)). **Apuesta (19 dic 2026, Claude, v0.12.1):** la regla de orden de la novena ronda ([acto3.md](acto3.md#tras-la-novena-ronda-v0113)) vale también aquí: la meta obligatoria del acto IV es siempre la actual y las opcionales del acto III que queden abiertas salen en una línea debajo («Act III: N optional goals still open (they tick off here too).»); no hay botón «Next goal >», porque cada meta del acto IV pide la anterior. `a4-supply` enseña la cadena de investigación que aún le falta (lo que piden Fluid wagon y Number One drawings antes), como la meta de los pozos.
- **Calzada de Number One:** **6.000 de Confianza** ([Obra de Confianza](#obra-de-confianza-la-calzada-de-number-one)), un minuto de obra, terraplén en toda la línea y vía en el tramo recto (y = 527, x 2187–2329, que sigue en los apartaderos). Llega xN1.
- **Radio:** m36–m41 y xN1 con los textos del guion. m36 destapa las placas del acto IV.
- **Llave:** `quality-module` pasa a `ruin = "furnace"` (se muestra al entrar con la puerta abierta) y su texto dice «Decide at the blast furnace». La concesión llega con la decisión (hecho en v0.12.2).
- **Depuración:** `/toc-goto works|sidings|furnace|offices|ledger|gap|control|nocauseway|plates-n1`, `/toc-wake gate|furnace|nocauseway`, `/toc-feed act4` (tolvas y tanque llenos) y `/toc-status`.
- **Pruebas:** `e2e_act4` (26 comprobaciones; ver [Pruebas](#pruebas)), el horno en `e2e_playthrough` y el capítulo `act4` del arnés de partidas a ciegas ([herramientas.md](herramientas.md)).
- **Sin hacer en este tramo:** la decisión y la llave Quality module (hechas en v0.12.2), la plataforma, la activación de las placas tapadas, los sprites (las máquinas usan dibujos del juego base teñidos), las lámparas muertas y la penumbra, la prohibición de planos en la caja de la ruina, `test/act4_test.lua` y la ampliación de `e2e_progress`. `e2e_soak` ya tiene el horno despierto y sus tolvas llenas en la media hora con todo despierto.

| <img src="../art/screens/act4-0.12.0/n1-sidings.png" width="300" alt="Number One Sidings"> | <img src="../art/screens/act4-0.12.0/n1-furnace-board.png" width="300" alt="El horno alto y el tablero de estaciones"> | <img src="../art/screens/act4-0.12.0/n1-line.png" width="300" alt="La línea del horno desde lejos"> |
|---|---|---|
| _Number One Sidings: la vía de descarga con sus tolvas, las estufas y su gas («Gas for the stoves») (v0.12.0)_ | _El horno alto de Number One con el convertidor, las cintas de entrada y el tablero de estaciones con las cinco luces en verde (v0.12.0)_ | _La línea del horno entera: las cintas que bajan a los apartaderos, el horno, el convertidor y, abajo a la izquierda, el muro de placas (v0.12.0)_ |

### La decisión en el juego (v0.12.2)

**Apuesta (19 dic 2026, Claude, tramo 12 de [prototipo.md](prototipo.md)).** Lo que hay en el juego desde v0.12.2 (`scripts/act4/decision.lua`). Donde no coincide con [El mando del horno](#el-mando-del-horno-pregunta-5-y-la-decisión), manda esta sección.

- **El mando al pasar el ratón:** «Cold until the furnace is lit.» con el horno sin despertar; «Lit. Stand at the desk: what the furnace is for is decided here.» con el horno encendido; «Decided: Finish the work.» (o el otro final) después. Partidas viejas: `setup` versión 2 del acto IV se lo pone al cargar.
- **Pregunta 5:** con el horno despierto, el primer jugador a 8 casillas del mando oye **m42** (urgente, `ask = 5`, botones «Everything.» y «Nothing. It was a job.»). **m43a/b/c** (urgentes) llegan justo después de contestar o a los 90 s de m42 sin respuesta; el silencio lo dice una nota, como las demás preguntas.
- **La ventana del mando** se abre sola a 8 casillas del mando con el horno despierto, como la del tablón de obras, y se cierra al alejarse. Título «Number One furnace»; dice «What the furnace is for is decided here, once.» y, debajo de cada botón, lo que hace:
  - **Finish the work.** «The furnace burns at full. Its steel finishes the station upstairs. The villages stay at their stage: they still ask for goods and pay Trust, but they no longer grow.»
  - **Give it to the villages.** «The furnace is put out and taken down. Every village grows by one stage, and one already at its last stage gets 500 Trust. The coke oven, the converter and your slag mill stay.»
  - Una línea más: «Either way, the Company's [Quality module] key comes back.» El jugador no pierde la llave por elegir.
  - Los dos botones están en gris, con «Morwen is still on the line.», hasta que suena m43. La meta lo dice también («Morwen asks you something first, in the radio window. Answer her, or say nothing: the choice opens once she has replied.»; en la revisión de v0.12.2 decía «Morwen is on the radio first: the choice opens once she has finished.», y al jugarlo a ciegas parecía que había que esperar a que acabara de hablar, cuando lo que espera es una respuesta).
  - Al pulsar uno: «This can't be undone.», con «Confirm» y «Back». No se puede decidir dos veces.
- **Lo que hace** (`storage.act4.ending`, `"finish"` o `"villages"`):
  - En los dos: la llave **Quality module** (`lib.grant_tech`) y la marca `furnace-decision` de los récords, que pone a contar `adv-2`, `lds-2` y las 6 placas tapadas del muro de Number One ([Récords](#récords)). La meta `a4-control` queda hecha y la ventana de metas dice lo decidido.
  - **Finish the work:** el horno y las estufas siguen ardiendo; los pueblos quedan congelados (`storage.villages_frozen`): siguen pidiendo y dando Confianza, pero no suben de etapa, y su almacén dice por qué («It stays at stage N: the furnace's steel went to the work upstairs.»).
  - **Give it to the villages:** cada pueblo con gente sube una etapa al momento (el que ya está en la 4 recibe 500 de Confianza; un pueblo vacío, como Thornfell antes de su calzada, se queda como está). Una cuadrilla apaga el horno y las estufas: humo un minuto y luego desaparecen. Quedan escombros (`big-remnants`, `medium-remnants`) y la escoria que tenía el horno, en el suelo. El horno de coque, el convertidor, el molino, las tolvas y las cintas se quedan. En el tablero, las lámparas del horno y las estufas pasan a rojo apagado y el rótulo del mando dice «Out». La ventana cuenta los segundos de la cuadrilla y luego dice «The furnace and its stoves are down.».
  - **Las metas opcionales del acto III que piden que crezca un pueblo** (Marrow Bank, Ebbwater, Thornfell, piezas para los pueblos) dejan de contar en la línea «Act III: N optional goals still open (they tick off here too).» con «Finish the work»: con los pueblos congelados ya no se pueden cumplir, y la línea no puede prometer que se marcarán.
  - **Una partida vieja sin horno** (el jugador había construido dentro de la tapia: `skipped`) no tiene decisión, pero recibe lo que dan los dos finales al abrirse la puerta: la llave Quality module y la marca `furnace-decision` de las placas. Sin esto su árbol se quedaba cerrado para siempre. No se guarda ningún `ending`.
- **Lo que no llegaba aún en v0.12.2:** E1 (e1f/e1v), la plataforma de lanzamiento y el epílogo. Desde v0.13.0 la decisión llama a `epilogue.start(ending)` y la partida decidida con 0.12.2 lo arranca al cargar ([La última ruina en el juego](#la-última-ruina-en-el-juego-v0130)).
- **Depuración:** `/toc-decide finish|villages` (enciende el horno si hace falta y decide sin ventana ni pregunta 5); `/toc-status` añade la decisión.
- **Pruebas:** `e2e_act4` (sección de la decisión, en dos copias de la partida con el horno despierto: una contesta y elige «Finish the work», la otra calla y elige «Give it to the villages»; ver [Pruebas](#pruebas)) y `e2e_playthrough`, donde el jugador va al mando, contesta con el botón de la radio y confirma «Finish the work» en la ventana. A ciegas, con el capítulo `act4-control` ([herramientas.md](herramientas.md)): dos partidas, una contesta «Nothing. It was a job.» y elige «Give it to the villages», la otra calla y elige «Finish the work»; las dos llegan al mando por la flecha de la meta, sin más ayuda. Capturas en `art/screens/act4-0.12.2/` (la pregunta con los botones en gris, la confirmación, el horno desmontado con sus escombros).

| <img src="../art/screens/act4-0.12.2/control-question.png" width="300" alt="Pregunta 5 y la ventana del mando"> | <img src="../art/screens/act4-0.12.2/control-confirm.png" width="300" alt="Confirmar la decisión"> | <img src="../art/screens/act4-0.12.2/furnace-down.png" width="300" alt="El horno desmontado"> |
|---|---|---|
| _En el mando: Morwen pregunta (m42, «Everything.» o «Nothing. It was a job.») y los dos botones de la ventana siguen en gris con «Morwen is still on the line.» (v0.12.2)_ | _Tras m43, «Give it to the villages» pide confirmar: «This can't be undone.» (v0.12.2)_ | _Decidido «Give it to the villages»: el horno y sus estufas en escombros, el tablero en rojo y la llave Quality module de vuelta (v0.12.2)_ |

### La última ruina en el juego (v0.13.0)

**Apuesta (19 dic 2026, Claude, tramo 13 de [prototipo.md](prototipo.md)).** Lo que hay en el juego desde v0.13.0 (`scripts/act4/pad.lua`, `layout-epilogue.lua`, `data-epilogue.lua`). Donde no coincide con [Última ruina](#última-ruina-la-vieja-plataforma-de-lanzamiento), manda esta sección. El paso a Upcast que viene después está en [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130).

- **Solo con Space Age.** El silo, la estación y el viaje son de Space Age. Sin él, `data-epilogue.lua` no hace nada, la plataforma no se construye, las metas del epílogo cuentan como hechas y el acto acaba en la decisión, como en v0.12.2.
- **Dónde y qué** (casillas del Valle; las tuberías y los insertadores, leídos de las conexiones reales de cada prototipo en 2.1):

| Pieza | Sitio | Estado inicial |
| --- | --- | --- |
| `toc-old-launch-pad`, copia del silo de Space Age (50 piezas, sin minar, sin corriente: `void`) con la receta fija `toc-pad-rocket-part`, una copia oculta de `rocket-part` que el escenario activa (en 2.1 una máquina no hace una receta sin investigar, y la llave Rocket silo no tiene que hacer falta para acabar el cohete de la Compañía) | (2420,5; 330,5) | 30 de 50 piezas |
| Tolva de estructuras de baja densidad (`toc-company-bunker`, filtrada) + insertador de la Compañía al silo | (2414, 328), (2415,5; 328,5) | 20 |
| Tolva de unidades de procesamiento + insertador | (2414, 333), (2415,5; 332,5) | 20 |
| Tolva de combustible + insertador al silo | (2427, 331), (2425,5; 330,5) | Vacía |
| Casa del combustible: hueco `toc-gap-fuel` | (2430,5; 330,5) | La máquina que falta |
| Insertador del hueco a la tolva de combustible | (2428,5; 330,5) | Dormido |
| Tolva de combustible sólido + insertador al hueco | (2434, 331), (2432,5; 330,5) | 500; se rellena mientras duerme |
| Tanque de petróleo ligero + 3 tubos al lado norte del hueco | (2430,5; 325,5) | 10.000; se rellena mientras duerme |
| La corriente de la plataforma (`toc-pad-power`, una interfaz eléctrica de 2 MW) + poste mediano sobre la casa del combustible | (2437, 326), (2433,5; 327,5) | Apagada hasta la decisión |
| Tres lámparas muertas y el letrero «Old launch pad» (letras en el aire hasta v0.14.5) | Alrededor | Gris |

- **La corriente propia** es nueva (no estaba en el plan): sin ella el jugador tenía que tender corriente hasta detrás de la casa del horno solo para la máquina del hueco. La Compañía movía la plataforma con su corriente, y vuelve con la decisión. La grúa decorativa y la bodega de carga del plan no están.
- **Al pasar el ratón:** el silo dice «Dormant. Rocket parts 30 of 50.» (y «Stirring.» después de la decisión, con la cuenta al día); cada tolva y tubo dice lo suyo («The fuel bay. Empty. An inserter feeds the silo from it.»); el hueco, «Missing piece (3 × 3)» con «Something stood here. In: light oil (pipe, north), solid fuel (inserter, east). Out: to the fuel bay (inserter, west).». Sin Rocket fuel investigado, el hueco lo dice al pasar el ratón y lleva con Alt el icono tachado.
- **Estados:** dormida hasta la decisión (una máquina en el hueco antes no hace nada). La decisión la remueve: la corriente se enciende y las tolvas, el silo y la casa del combustible trabajan con lo que les llegue.
- **Despierta** tras **60 s seguidos** en los que la máquina del hueco terminó algo en los últimos 30 s y su combustible llegó a la plataforma: combustible de cohete en la tolva o una pieza de cohete hecha en los últimos 30 s (el silo se lleva cada combustible en cuanto llega, así que la tolva casi nunca tiene nada). Con una máquina 2 son unos 90 s desde que se pone.
- **Al despertar:** sirena y color; las tolvas y el tanque dejan de rellenarse; vuelven la llave **Rocket silo** y el permiso oculto `toc-upcast-boarding` (`unlock-travel-to-space-platforms`); una nota lo dice. El silo acaba el cohete con las tolvas y el combustible del jugador: unos 6 min con una máquina 2.
- **Subir:** junto al silo con el cohete listo, Intro y el envío a Upcast Station desde la ventana del silo, como en Space Age (sin probar con un jugador de verdad: un jugador de prueba sin ventana no abre la ventana del silo, y `e2e_playthrough` sube con `/toc-board`). Si eso no sube al jugador, `/toc-board` (en todos los escenarios) lo hace: con la plataforma despierta, el cohete listo y el jugador a 12 casillas del silo con su personaje, `launch_rocket` al centro de Upcast con el personaje dentro. La meta lo dice a los 10 s de estar junto al cohete listo. Lo de después está en [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130).
- **Con «Finish the work»** la Compañía rellena las tolvas de estructuras y procesadores hasta 50 tras cada lanzamiento, hasta 6 cohetes; con «Give it to the villages», no. **Apuesta (19 dic 2026, Claude, revisión de v0.13.0, rama `act4`):** un cohete que sube vacío antes de que nadie haya subido en uno (el botón Launch de la ventana del silo pulsado sin montar) se rellena con los dos finales: el último cohete de la Compañía era para llevar a alguien, y el jugador de «Give it to the villages» no debe quedarse con 50 piezas que hacer para subir.
- **La investigación Space platform** se completa sola al despertar la plataforma, no al llegar a Upcast: es su disparador de Space Age (la plataforma hecha en la decisión), que espera a su prerrequisito Rocket silo. A bordo se da igual (ya está).
- **La meta `ep-rocket`** avisa antes de subir: «You go up with what you carry, and nothing up there is built from anything else.» Es lo nuevo (arriba no hay suelo que picar ni base) y por qué importa, sin decir qué llevar.
- **Pistas:** el reloj de atasco empieza con la decisión y solo corre con Rocket fuel investigado (`lib.watch` con `needs`; desde v0.14.3, Rocket fuel o la patente de la Compañía). La meta señala el hueco a los 8 min, **E2** a los **10** y **xE2** a los **20** (los tiempos del resto del juego desde v0.12.0; el plan decía 20 y 40).
- **Metas:** el capítulo del acto IV sigue tras la decisión: `ep-pad` («Go to the old launch pad», hecha al acercarse a 30 casillas después de la decisión), `ep-fuel` («Fuel the Company's last rocket», con la cadena de Rocket fuel y «Rocket parts: N of 50»), `ep-rocket` («Ride the rocket up»), y en Upcast `ep-thrusters` y `ep-oxidiser` ([epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130)). Ninguna nombra la máquina de un hueco. Al acabar, la ventana dice lo decidido y que Upcast está despierta.
- **Partidas viejas:** `setup` versión 3 del acto IV construye la plataforma (salvo con cosas del jugador que se puedan quitar dentro de su caja: `skipped`), y el `setup` del epílogo (versión 1) arranca el epílogo en una partida ya decidida con 0.12.2, con su final; una partida sin horno (`skipped`) lo arranca sin final (E1 es `e1s`). Probado en la revisión con dos partidas de verdad hechas con 0.12.2 (el capítulo `act4-control` y la misma decidida con «Give it to the villages»), cargadas con 0.13.0: sin errores, la plataforma dormida o removida, e1v, Upcast en órbita, la meta `ep-pad`. **Apuesta (revisión de v0.13.0):** si la caja tenía cosas del jugador, la decisión vuelve a probar a construirla; si sigue sin poder, no hay epílogo (E1 nombraría una plataforma que no está), las metas del epílogo no salen en la lista y la ventana acaba como sin Space Age.
- **Sin Space Age** las cinco metas del epílogo no salen en la lista del capítulo (antes salían como hechas), y al acabar la ventana dice lo decidido y que lo que viene después necesita Space Age (`a4-end-*-ground`).
- **La llegada es la del personaje:** `on_player_changed_surface` mira `physical_surface`, porque mirar Upcast desde el mapa (vista remota) también cambia la superficie del jugador y daba E4 y las patentes sin subir. `/toc-board` mira igual dónde está el personaje.
- **Llaves:** `rocket-silo` pasa a `ruin = "launchpad"` (se muestra al empezar el epílogo, que la nombra) y vuelve al despertar; `planets` pasa a `ruin = "upcast"` (se muestra a bordo; se da en Nauvis, tramo 14).
- **Depuración:** `/toc-epilogue [finish|villages]` (decide si hace falta y arranca el epílogo), `/toc-wake launchpad|upcast`, `/toc-goto launchpad|padgap|upcast`, `/toc-status` con la línea del epílogo.
- **Pruebas:** `e2e_epilogue` (22 comprobaciones) y el epílogo en `e2e_playthrough` ([Pruebas](#pruebas)).
- **Sin hacer en este tramo:** los sprites propios (el silo es el de Space Age teñido), la grúa y la bodega de decorado, la prohibición de planos en la caja de la plataforma (sí la hay en Upcast). Las tres lámparas, al despertar, son lámparas de verdad sin corriente (ninguna está al alcance del poste de la plataforma): se ven «no power».

<img src="../art/screens/act4-0.13.0/launchpad.png" width="460" alt="La vieja plataforma de lanzamiento">

_La vieja plataforma de lanzamiento dormida: el silo de la Compañía con sus dos tolvas, la tolva de combustible y, marcado, el hueco de la casa del combustible entre ella y el combustible sólido; detrás, el tanque de petróleo ligero y la corriente propia (v0.13.0)._

### Tras la décima ronda (v0.14.1)

**Apuesta (19 dic 2026, Claude, acto4.md),** tras la décima ronda de partidas a ciegas ([pruebas-a-ciegas.md](proceso/pruebas-a-ciegas.md#ronda-10-un-veterano-en-el-acto-iv-y-el-epílogo-v0140)):

- **La parada «Number One»** se queda en x = 2437, y la meta `a4-supply` y el ratón sobre cada tolva dicen cómo aparcar: con la cabeza del tren en la parada, el **segundo** vagón (una locomotora y dos vagones) queda junto a las dos tolvas (mineral en 2418, carbón en 2422), así que el mineral y el carbón van en ese. Se probó mover la parada para que fuera el primero y no cabe: las paradas van de 2 en 2 casillas y los vagones de 7 en 7, así que el primer vagón queda centrado en x impar (2419 o 2421) y la columna de insertadores de una de las dos tolvas se queda a 0,1 casillas de su caja; el segundo, en 2420, llega a las dos. `e2e_act4` lo comprueba con una locomotora y dos vagones.
- **La investigación por delante:** desde `a4-wake` (y en `a4-control` y `ep-pad`), sin Rocket fuel investigado, la meta dice que la vieja plataforma lo pedirá y enseña su cadena. El coste sigue siendo el del juego base. *(Sustituido en v0.14.3 por la patente de la Compañía: ver [Tras la undécima ronda](#tras-la-undécima-ronda-v0143) e [Histórico](#histórico).)*
- **Los huecos dicen qué salía:** el de la casa del combustible, «Out: [item=rocket-fuel] rocket fuel, to the fuel bay», y el del oxidante de Upcast, el oxidante. Así se leen como el de la escoria, que dice «stone». La regla sigue siendo no nombrar la pieza, tampoco la máquina; la receta del juego dice dónde se hace. (Desde v0.14.4 una máquina equivocada puesta en el hueco lo dice: [Tras la duodécima ronda](#tras-la-duodécima-ronda-v0144).)
- **Rocket fuel cuesta lo que en el juego base** (300 × 45 s, con roja, verde y azul): no se abarata, se anuncia antes. *(Sustituido en v0.14.3: ver [Histórico](#histórico).)*
- **Antes del lanzamiento**, con «Finish the work», `ep-fuel` y `ep-rocket` dicen qué pide el plano de arriba (170 baldosas, 12 paneles, 4 torretas) y que el cimiento lo sube la Compañía ([epilogo-impl.md](epilogo-impl.md#en-el-juego-v0141)).
- **La plataforma guarda cohetes:** tras cada lanzamiento rellena sus tolvas, y desde ahora su tanque de petróleo ligero y su depósito de combustible sólido, hasta 6 cohetes y con los dos finales. Quien baja de Upcast al Valle siempre tiene un cohete para volver, si la máquina del hueco sigue en su sitio.
- **Halfway Loop** se comprobó en el capítulo del acto IV con un tren de dos cabezas: pasa en los dos sentidos. Los tramos sueltos que vio el veterano son uniones que en una partida de verdad tiende el jugador en el acto III y el guion del capítulo no; el capítulo lo dice al empezar.

<img src="../art/screens/polish10/pad-goal-drawing-cost.png" width="460" alt="La meta del combustible con lo que pide el plano">

_En la vieja plataforma, antes de subir: la meta del combustible ya dice lo que pide el plano de «Finish the work» (170 baldosas, 12 paneles, 4 torretas) y que el cimiento lo sube la Compañía (v0.14.1)._

### Tras la undécima ronda (v0.14.3)

**Apuesta (19 dic 2026, Claude, acto4.md),** tras la undécima ronda de partidas a ciegas ([pruebas-a-ciegas.md](proceso/pruebas-a-ciegas.md#ronda-11-un-veterano-desde-el-mando-del-horno-hasta-nauvis-v0141)):

- **La patente de combustible de cohete de la Compañía.** Rocket fuel (300 unidades con ciencia azul, 45 s cada una) era un muro escondido: junto a la plataforma no hay mineral y el veterano tardó 43 min y tres viajes por el mapa. Ahora la decisión del horno abre, junto a la casa del combustible, **la oficina de dibujo de la plataforma** (`toc-pad-office`, un laboratorio sin corriente como las de los pueblos, en (2433,5; 336,5)) y enseña la patente **«Company rocket fuel»** (`toc-company-rocket-fuel`): 50 unidades de roja y verde, 15 s cada una, como las patentes de los pueblos (unos 12 min y medio en la oficina sola). Desbloquea solo la receta del combustible de cohete. El Rocket fuel del juego base sigue sirviendo igual: cualquiera de las dos vale para la plataforma (`pad.fuel_known`). El petróleo ligero y el combustible sólido ya los pone la Compañía, así que la plataforma no pide petróleo ni ciencia azul.
- **Las metas lo dicen:** antes de la decisión (`a4-wake`, `a4-control`), «Ahead: the Company's old launch pad… will want rocket fuel. Once the furnace is decided, its drawing office has the Company's own patent for it: red and green packs only.» Desde la decisión (`ep-pad`, `ep-fuel`), dónde está la patente y qué cuesta (`ep-fuel-patent`), con la patente en la lista de investigación, hasta que se conoce la receta. Debajo del hueco, «Company rocket fuel: not researched yet». Una línea en el chat al abrirse la oficina. *(Desde v0.14.5 la frase va al pasar el ratón por el hueco, con el icono tachado encima: [Letreros](#letreros-v0145).)*
- **El reloj de atasco** corre con cualquiera de las dos investigaciones hecha (`lib.watch` con `needs = {patente, rocket-fuel}`).
- **Partidas viejas:** una plataforma ya removida antes de 0.14.3 recibe la oficina y la patente al segundo siguiente de cargar (`pad.open_office` desde `pad.tick`). El letrero del hueco que esa partida ya tenía («Rocket fuel: not researched yet») se vuelve a dibujar con el nombre de la patente (revisión de v0.14.3: se quedaba el del juego base). La oficina nunca se pone encima de lo que haya construido el jugador: sin sitio libre a 10 casillas de la casa del combustible no hay oficina, y cualquier laboratorio del jugador sirve. `e2e_migrate` lo comprueba con una partida de 0.14.1 decidida; en la revisión, además, partidas reales de 0.14.1 antes de la decisión, en la plataforma y a bordo de Upcast cargaron sin errores y siguieron hasta Upcast despierta.
- **La corriente propia de la plataforma se acepta como está** (2 MW, conectable): el veterano colgó de ella 10 laboratorios y le pareció un truco. Con la patente en una oficina sin corriente ya no hace falta, y 2 MW de la Compañía para lo que el jugador quiera es un regalo pequeño a esa altura. Descartado: aislar su red (un poste que no admite cables, o cortar los cables al construir), que no cambiaría nada de lo que se aprende.
- **m36 y m37 urgentes:** responden a lo que el jugador acaba de hacer (entrar por la puerta, abrir el libro). Con el hueco entre mensajes de la radio llegaron media hora tarde: m36 sonó en el muelle de Saint Orrin, y m37 con el horno ya encendido, así que su reacción llegó un segundo después ([El libro de cuentas y la pregunta 4](#el-libro-de-cuentas-y-la-pregunta-4)). m36 que aún espera con el horno despierto ya no encaja y se descarta (`drop_if_awake`).
- **Las placas destapadas** dicen cuál de la cadena es («Advanced circuit, year's mark (Furnace offices)»): al destapar el muro de Number One salían dos «Advanced circuit (Number One Works)» seguidas y parecían repetidas.
- **Las metas opcionales del acto III que esperan a que crezca un pueblo** ya no desaparecen sin más con «Finish the work»: la ventana dice «Act III: 4 village goals closed: with "Finish the work" the villages stay at their stage, so they can no longer be done.» (`a4-act3-frozen`) (Que dejen de contar sigue siendo lo decidido en la revisión de v0.12.2.)

| <img src="../art/screens/polish11/control-goal-patent-ahead.png" width="300" alt="La meta del mando anuncia la patente"> | <img src="../art/screens/polish11/pad-office-patent-goal.png" width="300" alt="La oficina de dibujo de la plataforma"> | <img src="../art/screens/polish11/pad-goal-packing.png" width="300" alt="Qué llevar arriba"> |
|---|---|---|
| _Antes de decidir, en el mando del horno: «Más adelante: la vieja plataforma… pedirá combustible de cohete», y que su oficina de dibujo tiene la patente de la Compañía (v0.14.3)_ | _Decidido: la oficina de dibujo junto a la casa del combustible y la meta que dice dónde está la patente, 50 × roja y verde, sin corriente (v0.14.3)_ | _Antes de subir: «Qué llevar» (una máquina de la Compañía de 3 × 3 que trabaja con fluidos) y la línea de las 4 metas de pueblo cerradas (v0.14.3)_ |

### Tras la duodécima ronda (v0.14.4)

**Apuesta (19 dic 2026, Claude, acto4.md),** tras la duodécima ronda de partidas a ciegas ([pruebas-a-ciegas.md](proceso/pruebas-a-ciegas.md#ronda-12-un-jugador-típico-desde-el-mando-del-horno-hasta-nauvis-v0143)), un jugador típico desde el mando del horno hasta Nauvis:

- **El hueco del combustible: qué máquina, y quién lo dice.** Es la tercera vez (rondas 10 y 12; la 11 acertó) que alguien pone una planta química porque «petróleo ligero y combustible sólido» le suena a química. Se miró el juego: en Factorio 2.1 con Space Age la receta `rocket-fuel` es `crafting-with-fluid` (máquina de ensamblaje 2 y 3) y, con Space Age, `organic` (biocámara); la planta química no la hace. La de la Compañía es esa misma receta (la patente solo la desbloquea), así que el hueco ya admite lo que construiría quien conozca el juego base y no se cambia la receta. **La regla de no nombrar la pieza se mantiene antes de probar:** el hueco dice qué entra y qué sale, nada más. **Después de un intento equivocado**, la máquina puesta en el hueco se pone en rojo y dice lo que diría la receta del juego: «This machine can't make [item=rocket-fuel] rocket fuel. Its recipe is made in: assembling machine 2, assembling machine 3, biochamber.» (con un texto flotante al ponerla). No es una pista nueva: es la línea «Made in» de la receta, que en el juego está a dos clics y que el jugador que piensa en química no va a mirar. Igual en el hueco del oxidante de Upcast, donde la buena es la planta química. Descartado: que la planta química también haga el combustible de la Compañía (se aparta del juego base y enseña algo falso del juego) y nombrar la máquina en el hueco desde el principio (rompe la regla de las ruinas).
- **La ventana del horno** añade, con Space Age, en las dos vistas: «Either way, the old launch pad's rocket and Upcast, the station upstairs, stay yours.» Con solo «Finish the work… finishes the station upstairs», el jugador típico temió que dar el horno a los pueblos le cortara el final.
- **Las marcas de las placas en el mapa, una por sitio** ([records-impl.md](records-impl.md#al-destaparse)): las quince placas de Number One hacían treinta marcas y rótulos y tapaban la marca de la meta.

| <img src="../art/screens/polish12/furnace-window-rocket-both.png" width="440" alt="La ventana del horno con la línea nueva"> | <img src="../art/screens/polish12/furnace-confirm-villages-rocket-both.png" width="440" alt="Confirmar «Give it to the villages»"> |
|---|---|
| _La ventana del horno al elegir: «Elijas lo que elijas, el cohete de la vieja plataforma de lanzamiento y Upcast, la estación de arriba, siguen siendo tuyos» (v0.14.4)_ | _La misma línea al confirmar «Give it to the villages» (v0.14.4)_ |

| <img src="../art/screens/polish12/map-number-one-plates-one-pin.png" width="440" alt="Una marca para las placas de Number One"> | <img src="../art/screens/polish12/map-number-one-plates-seen.png" width="440" alt="Number One sin la marca de las placas"> |
|---|---|
| _Mapa de Number One sin ventana: una marca y un rótulo para las siete placas destapadas, junto a la marca de la meta (v0.14.4)_ | _Después de pasar por allí: la marca de las placas se quita (v0.14.4). En v0.14.5 el rótulo queda sin cifras, «Company plates»_ |

### Letreros (v0.14.5)

**Apuesta (19 dic 2026, Claude).** Hechos en la rama `maptext` (numerada allí v0.14.2, sobre v0.14.0) y llevados encima de v0.14.4 como v0.14.5. Los nombres del acto IV van en letreros de la Compañía ([arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)): Number One, la puerta («Number One gate»; «shut» u «open» al pasar el ratón, tercera pasada), los apartaderos, las oficinas, la escombrera, el horno, cada estación (coque, estufas, convertidor), el tanque del gas, el muro de placas y la vieja plataforma. Sin letras en el aire:

- El **mando del horno** tiene una chapa «Furnace control» y una lámpara, ámbar y con luz mientras está encendido; «Lit» u «Out», al pasar el ratón por la chapa (tercera pasada, 19 dic 2026; en la segunda revisión, «Furnace control: Lit» en el letrero (antes «Lit» o «Out» sueltos; en el primer corte, un punto naranja). Lo decidido sigue al pasar el ratón.
- El **tablero de estaciones** es un tablero de esmalte en Blender (`toc-prop-stationboard`, cuarta pasada) con cinco cristales, verdes los encendidos, y el icono de cada estación encima; «Station board» en su franja de arriba con Alt (en la tercera pasada, un panel dibujado con rectángulos; en el primer corte, cinco puntos verdes en el suelo). La lámpara del mando también es un objeto (`toc-prop-lamp`).
- El **hueco de la casa del combustible**, mientras no se conozca la receta del combustible de cohete (ni la patente de la Compañía ni el Rocket fuel del juego base, `pad.fuel_known`), lleva encima el icono de Rocket fuel tachado, con Alt y sin él, como el aviso de sin corriente del juego (cuarta pasada; en la tercera, solo con Alt; antes un letrero «Rocket fuel: not researched yet») y lo dice al pasar el ratón: «Company rocket fuel: not researched yet» en cuanto la plataforma se remueve (su oficina está abierta), «Rocket fuel: …» antes. El icono se quita al conocer la receta. Hasta v0.14.4 era una frase en el aire bajo el hueco.
- La **oficina de dibujo** de la plataforma tiene su nombre en una chapa de la Compañía a su lado («Drawing office», con el icono del laboratorio); la patente, al pasar el ratón por el laboratorio. Hasta v0.14.4 era una frase en el aire encima.
- Una máquina equivocada en el hueco (v0.14.4) sigue diciéndolo en rojo al pasar el ratón, y con un texto que sube y se va al ponerla: es algo que pasa en un momento, como los demás textos flotantes ([arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)).

| Escena | Antes (0.14.0) | Después (v0.14.5) |
| --- | --- | --- |
| Mando del horno y tablero de estaciones | <img src="../art/screens/maptext/a4-furnace-board-control-before.jpg" width="300" alt="Mando del horno y tablero, antes"> | <img src="../art/screens/maptext/a4-furnace-board-control-after.jpg" width="300" alt="Mando del horno y tablero, después"> |
| La vieja plataforma, Rocket fuel sin investigar | <img src="../art/screens/maptext/a4-launchpad-not-researched-before.jpg" width="300" alt="La vieja plataforma, antes"> | <img src="../art/screens/maptext/a4-launchpad-not-researched-after.jpg" width="300" alt="La vieja plataforma, después"> |

| <img src="../art/screens/signs/signs-pad.jpg" width="300" alt="La vieja plataforma con sus letreros"> | <img src="../art/screens/signs/signs-pad-office-gap.jpg" width="300" alt="El hueco tachado y la chapa de la oficina de dibujo"> | <img src="../art/screens/signs/signs-number-one-plates.jpg" width="300" alt="Las placas de Number One y su letrero"> |
|---|---|---|
| _La vieja plataforma removida, a zoom 0,5 con Alt: los tablones «Old launch pad» y «Drawing office» (v0.14.5)_ | _De cerca: el icono de Rocket fuel tachado sobre el hueco de la casa del combustible y la chapa de la oficina de dibujo (v0.14.5)_ | _Las quince placas de Number One con su letrero, y el de «Number One Works» debajo (v0.14.5)_ |

_Antes y después: la partida de 0.14.0 a 960×600, letras en el aire; después, la cuarta pasada a 1920×1080, zoom 1, con Alt. Las tres de abajo, 1920×1080 con Alt, en inglés, reducidas a 1280. Más en [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)._

## El recorrido

**Apuesta (17 dic 2026, Claude, acto4.md).**

| Hora | Qué pasa | Qué lo guía | Radio |
| --- | --- | --- | --- |
| 25:00 | Despierta el cargadero (acto III) y se abre la puerta | Meta 1 de la guía, con marca en la puerta | m35 (acto III) |
| 25:10 | Cruzas la tapia | Meta 2, con marca en las oficinas | m36 |
| 25:20 | Abres el libro de cuentas: pregunta 4 y patente «Number One drawings» | Meta 3 | m37 |
| 25:30–29:00 | Llevas carbón lavado, mineral de hierro y gas de petróleo en tren a los apartaderos; las estaciones se encienden | Meta 3 con «estaciones encendidas: N de 4» y tablero de estaciones | m38 en el siguiente hito; m39 en el primer récord |
| ~29:00 | El horno se ahoga en escoria | Meta 4 con el estado «Output full» del horno; a los 8 min la guía señala el hueco | m40 y m41 si sigue el atasco |
| ~30:00 | Pones el molino de escoria en el hueco, la línea aguanta 60 s y despierta el horno | Metas 4 y 5 | Sirena |
| 30:10 | En el mando del horno: pregunta 5, reacción y decisión | Meta 6 | m42, m43, E1 |
| 30:20–32:00 | Despiertas la vieja plataforma de lanzamiento (falta la máquina del combustible) y se termina el último cohete de la Compañía | Línea de metas del epílogo, con «piezas: N de 50» | E1 al decidir; E2 y xE2 si te atascas |
| 32:00 | Subes en el cohete y empieza la órbita | Línea de metas del epílogo | E3 ([epilogo-impl.md](epilogo-impl.md)) |

Casi todo el tiempo del acto es logística. El recinto no tiene menas, así que todo llega en tren desde los actos I–III: el hierro de Cwm Doran está a unas 1.600 casillas en línea recta. Es lo que el PRD pide del acto IV («cadenas largas con subproductos») y lo que más le gusta a Jorge: los trenes.

## La guía: capítulo del acto IV

**Apuesta (17 dic 2026, Claude, acto4.md).** Usa la misma ventana y el mismo formato de capítulos que [acto3.md](acto3.md), con flecha y marca en el mapa. Las metas se abren al abrirse la puerta, y una meta ya hecha se salta. Nunca nombra la pieza que falta. Los textos van en `locale/*/guide.cfg`, claves `a4-*`, y se quita con el ajuste «Act goals» (`toc-goals`), el mismo de los capítulos del acto III y del epílogo, aparte del de la guía de inicio.

| # | Clave | Texto (en) | Texto (es-ES) | Apunta a | Hecha cuando |
| --- | --- | --- | --- | --- | --- |
| 1 | `a4-cross` | The gate of Number One Works is open. Cross the strait and go in. | La puerta de Number One Works está abierta. Cruza el estrecho y entra. | Puerta (2330, 528) | Entras en el recinto (m36) |
| 2 | `a4-ledger` | The Company kept its books in the furnace offices. Read the ledger. | La Compañía llevaba sus cuentas en las oficinas del horno. Lee el libro. | Libro (2352, 500) | Abres el libro |
| 3 | `a4-supply` | Get the furnace line running. Point at each station to see what it takes; trains unload at Number One Sidings. Stations lit: __1__ of 4. | Pon en marcha la línea del horno. Señala cada estación para ver qué necesita; los trenes descargan en los apartaderos. Estaciones encendidas: __1__ de 4. | Apartaderos (2390, 528) | Las cuatro estaciones encendidas, o el horno ahogado en escoria |
| 4 | `a4-choke` | The furnace has stopped. Point at it to see why, and follow what it can't get rid of. | El horno se ha parado. Señálalo para ver por qué y sigue lo que no consigue sacar. | Horno (2420, 440); a los 8 min, el hueco (2404, 440) | Hay una máquina en el hueco |
| 5 | `a4-wake` | Keep the whole line running for a minute. | Mantén toda la línea en marcha un minuto. | — | El horno despierta |
| 6 | `a4-control` | The furnace is lit. Go to the furnace control. | El horno está encendido. Ve al mando del horno. | Mando (2432, 452) | Decisión tomada |

- La meta 3 puede durar horas. El contador de estaciones es lo que mantiene el objetivo a la vista.
- Cuando el jugador no tiene una investigación que la meta necesita, la meta lo dice: «Needs research: …» con su icono.
- **Cambio de integración (17 dic 2026, Claude):** las metas 7 y 8 de este capítulo (plataforma y consola de lanzamiento) se quitan. Desde la decisión manda la línea de metas del epílogo (`goal-pad`, `goal-pad-gap`, `goal-rocket`, [epilogo-impl.md](epilogo-impl.md#la-línea-de-metas)), en la misma ventana y con el mismo ajuste.
- El empujón de los 8 min de la meta 4 añade «The marked spot is what's missing. Point at it.» y lleva la flecha al hueco (la misma frase que en el acto III).

## Ruina grande: el horno alto

**Apuesta (17 dic 2026, Claude, acto4.md).**

### La idea

Es una línea de cuatro estaciones en fila: **hornos de coque → estufas → horno alto → convertidores**. El horno saca dos cosas: el arrabio, que sigue por la línea, y la escoria, que no tiene adónde ir.

- La Compañía tiraba la escoria al agua por una cinta que hoy está cortada en la tapia oeste.
- El hueco está en el camino de la escoria: entra escoria y sale piedra.
- Una cinta de la Compañía lleva esa piedra a la tolva de fundente del mismo horno.
- El horno se come su propia escoria. El «ah, era eso» es ver que el subproducto es también una entrada.

Cada estación enseña una cosa distinta:

- **Coque:** traer un sólido de lejos en tren.
- **Estufas:** traer un fluido de lejos, con el vagón cisterna del acto III.
- **Horno:** una receta con cuatro entradas y dos salidas.
- **Convertidores:** la cadena no acaba en el horno, sigue después.
- **El hueco:** el subproducto que vuelve a entrar.

### Plano

Coordenadas absolutas. El centro del horno es F = (2420,5; 440,5). La vía llega por el oeste y la plataforma está al norte, «detrás de la casa del horno».

Las cintas, los tubos y los insertadores de unión los traza `layout-act4.lua` con desplazamientos desde cada centro, como hace el lavadero. Si una pieza choca con otra, se mueve 1 o 2 casillas y se apunta aquí.

| Pieza | Entidad | Tamaño | Centro | Notas |
| --- | --- | --- | --- | --- |
| Tapia | Muro de la Compañía (`stone-wall` bloqueado como en las ruinas menores, o `toc-company-wall` con sprite propio) | 1 | x 2330–2490, y 290–550 | Indestructible y sin minar |
| Puerta | `toc-works-gate` ×4 | 1 × 2 | x 2330, y 524–531 | Se quitan al abrir |
| Oficinas del horno | Muros + `toc-furnace-ledger` | 16 × 12 | (2352, 500); libro en (2352,5; 500,5) | Placa de Advanced circuit en (2346,5; 496,5) |
| Vía de los apartaderos | `straight-rail` | — | y = 528, de x 2186 a 2412 | Rejilla de 2 casillas; tope en x 2412 |
| Parada «Number One Sidings» | `train-stop` bloqueada | 2 × 2 | (2406, 531) | Al sur de la vía: a la derecha de un tren que llega hacia el este |
| Tolva de carbón lavado | `toc-company-bunker` con filtro | 2 × 2 | (2372, 524) | Al norte de la vía; abierta al jugador |
| Tolva de mineral | `toc-company-bunker` con filtro | 2 × 2 | (2384, 524) | Al norte de la vía; abierta al jugador |
| Tanque de gas | `storage-tank` bloqueado, con filtro de gas de petróleo | 3 × 3 | (2376,5; 533,5) | Al sur de la vía. Las bombas desde el vagón las pone el jugador |
| Hornos de coque | `toc-coke-oven` ×3 | 3 × 3 | (2370,5; 506,5), (2376,5; 506,5), (2382,5; 506,5) | Cinta de carbón lavado desde su tolva; la cinta de coque va hasta la tolva de coque del horno |
| Estufas | `toc-hot-blast-stove` ×2 | 3 × 3 | (2448,5; 500,5), (2454,5; 500,5) | Tubo de gas desde el tanque (por y 534 al este y luego al norte); tubo de viento caliente hasta la boca del horno |
| Tolvas de carga | `toc-company-bunker` ×3: mineral, coque y fundente | 2 × 2 | Pegadas a la cara sur del horno, x 2416–2424, y 447–449 | Un insertador de la Compañía cada una. La de fundente empieza con 20 de piedra |
| Horno alto | `toc-blast-furnace` | 9 × 9 | F (x 2416–2425, y 436–445) | Boca de viento en la cara sur, extremo este (ajustar a la `fluid_box`) |
| Mando del horno | `toc-furnace-control` | 2 × 2 | (2432, 452) | Con el tablero de estaciones dibujado encima |
| Convertidores | `toc-converter` ×2 | 5 × 5 | (2436,5; 436,5), (2436,5; 444,5) | El arrabio llega por una cinta en x 2429 desde la cara este del horno |
| Almacén de acero | `toc-company-bunker` grande (96 huecos) | 2 × 2 | (2446, 430) | El acero de los convertidores; abierto al jugador |
| Cinta «al trabajo de arriba» | `transport-belt` de decorado | — | De (2446, 428) al norte por x 2446 hasta la plataforma | Cuenta la historia: el acero iba al cohete |
| Cinta de escoria | `transport-belt` | — | De la cara oeste del horno al hueco, unas 8 casillas | Con un insertador de la Compañía en la cara oeste |
| **Hueco** | `toc-gap-3x3` | 3 × 3 | (2404,5; 440,5) | Un insertador de la Compañía mete escoria por el este y otro saca piedra por el sur |
| Cinta de piedra | `transport-belt` | — | Del lado sur del hueco hasta y 450 y al este por y 450 hasta la tolva de fundente, unas 25 casillas | Ya está: la puso la Compañía |
| Cinta vieja al vertedero | `transport-belt` rota (le falta una pieza de cada tres) | — | Del lado oeste del hueco al oeste por y 440 hasta la tapia | |
| Vertedero de escoria | `toc-slag-tip` (decorado con colisión) | 8 × 6 | (2300, 440), fuera de la tapia oeste, bajando a la orilla (x ≈ 2250) | Tapa la brecha de la tapia por donde salía la cinta |
| Casa del horno | Muros bajos | — | x 2408–2433, y 428–456 | |
| Placas | `toc-record-plate` ×7 y `toc-record-plate-covered` ×6 | 1 × 1 | Muro de placas de Number One, en y = 416, de x 2404 a 2436 cada 2 casillas | Al norte de la casa del horno y **fuera** de la caja de la ruina (y ≥ 420), como pide la regla común de [records-impl.md](records-impl.md#2-dónde-están-las-placas). Ver [Récords](#récords) |
| Lámparas muertas | `toc-dead-lamp` | 1 × 1 | 4 por estación | Se encienden cuando se enciende su estación |

La zona de la ruina, donde se pone la penumbra y se prohíben los planos, es la caja x 2362–2460, y 420–512. Los apartaderos quedan fuera: allí el jugador construye libre, también con planos, sus descargas.

### Recetas y ritmos

Todas las máquinas de la Compañía tienen receta fija. Ninguna toca recetas de la base ([prd.md](prd.md)).

| Estación | Máquina | Receta | Tiempo | Por máquina y minuto | Energía |
| --- | --- | --- | --- | --- | --- |
| 1 Coque | Horno de coque | 10 carbón lavado → 8 coque | 8 s | 75 → 60 | Quemador de 90 kW (carbón lavado o coque) |
| 2 Estufas | Estufa | 20 gas de petróleo → 100 viento caliente | 2 s | 600 → 3.000 | Ninguna (`void`) |
| 3 Horno | Horno alto | 16 mineral de hierro + 4 coque + 2 piedra + 100 viento caliente → 12 arrabio + 2 escoria | 8 s | 120 + 30 + 15 + 750 → 90 + 15 | `void` |
| 4 Convertidor | Convertidor | 6 arrabio → 3 placas de acero | 4 s | 90 → 45 | `void` |
| Hueco | Molino de escoria | 1 escoria → 1 piedra | 2 s | Hasta 30 → 30 (aquí trabaja la mitad del tiempo) | Quemador de 90 kW |

- A pleno ritmo, el horno pide por minuto 120 de mineral, 30 de coque y 150 de gas, y da 45 de acero. Los 30 de coque son 37,5 de carbón lavado, unos 54 de carbón bruto en los lavaderos.
- La escoria y el fundente cuadran: 15 de escoria dan 15 de piedra, que son los 15 de fundente que pide el horno. Con las 20 de piedra que dejó la Compañía, el horno arranca solo y el bucle se sostiene.
- El script rellena el combustible de las máquinas de la Compañía, como en las demás ruinas (`lib.refuel`). El molino es del jugador y lo alimenta él, con coque o con otro combustible. Si no, el molino muestra el estado del juego base «Sin combustible».
- Objetos nuevos: coque (`toc-coke`, combustible de 8 MJ), arrabio (`toc-pig-iron`), escoria (`toc-slag`) y viento caliente (fluido `toc-hot-blast`).

### Qué muestra al pasar el ratón

| Pieza | Nombre | Lo que dice |
| --- | --- | --- |
| Puerta cerrada | Number One gate | «Worked from the ore staithe.» Dice qué la abre |
| Tolvas y tanque | Company bunker / tank | Su filtro (del juego base): qué admiten |
| Horno de coque, estufa, horno alto, convertidor | Su nombre | La receta fija, con entradas y salidas en iconos (del juego base). El estado: «Dormant» antes de abrirse la puerta, «Stirring» hasta que se enciende la estación, y luego los estados del juego base («Output full», «Ingredient shortage»…) |
| Hueco | Empty bay | `[item=toc-slag] → [item=stone]`: qué entra y qué sale, sin nombrar la máquina |
| Cinta vieja y vertedero | Slag tip | Nada más. La cinta rota y la montaña gris que baja al agua son la pista |
| Mando del horno | Furnace control | Antes de despertar, «Cold»; después abre la ventana de la decisión |
| Libro | Furnace ledger | Se abre, como la caja del archivo |
| Placa tapada | Covered plate | «Last order» |

`toc-gap-3x3` es una entidad que se puede seleccionar, sin colisión y con prioridad de selección baja: se construye encima y, con una máquina puesta, el ratón señala la máquina. No desaparece, así que si se quita la máquina el hueco sigue diciendo lo suyo. Hoy el hueco del lavadero y el de la casa de bombas son solo un dibujo (`lib.draw`), y los jugadores de las pruebas no pudieron señalarlo. Esta página y [acto3.md](acto3.md) piden la misma entidad para todas las ruinas.

### El tablero de estaciones

Encima del mando del horno se dibujan cinco lámparas: una por estación y otra para el hueco, cada una con el icono de lo que produce.

- Una estación se **enciende** la primera vez que sus máquinas trabajan 10 s seguidos al ritmo, es decir, con al menos una máquina que terminó una receta en los últimos 12 s.
- Al encenderse, se quita la penumbra de su trozo y se encienden sus lámparas muertas.
- Una estación encendida no se vuelve a apagar.

El tablero dice de un vistazo qué falta, y la meta 3 de la guía cuenta las estaciones encendidas.

### Estados y despertar

- **Dormida:** hasta que se abre la puerta. Todo está en gris y las máquinas tienen `disabled_by_script`.
- **Removiéndose:** desde que se abre la puerta. Las máquinas de la Compañía funcionan en cuanto les llega lo que piden, pero la penumbra sigue.
- **Despierta:** cuando se cumple todo esto durante **60 s seguidos**, comprobado cada segundo:
  - En cada una de las cuatro estaciones, al menos una máquina terminó una receta en los últimos **12 s**. Se mira `products_finished`, como en el lavadero.
  - El molino del hueco también: un `toc-slag-mill` en el hueco, a menos de 0,6 casillas del centro.
  - En esos 60 s el horno terminó **al menos 6 recetas**: 72 de arrabio por minuto, el 80 % de su ritmo.

Si algo falla un segundo, la cuenta vuelve a 0. Al despertar vuelve el color, suena la sirena, se encienden todas las lámparas y se abre el mando del horno. La guía pasa a la meta 6.

### Fallar

- **Una máquina equivocada en el hueco** (un horno de coque, una máquina de ensamblaje) no acepta escoria: se queda en «Ingredient shortage» y se quita sin perder nada.
- **Sacar la escoria a cofres propios:** el horno sigue funcionando, pero no despierta mientras el hueco no trabaje. El tablero deja el hueco apagado.
- **Quitar el molino del hueco antes de despertar** vuelve la ruina a «removiéndose».

### Pistas

- El **reloj de atasco** del horno empieza la primera vez que se ahoga en escoria: estado `full_output` con al menos 2 de escoria en su salida (10 en el plan; ver [Histórico](#histórico)). Cuenta los segundos acumulados en ese estado, no el tiempo desde que se encontró el horno.
- A los **8 min** de atasco, la guía señala el hueco (meta 4).
- A los **10 min**, **m40**. A los **20 min**, **m41** (cambiado en v0.12.0; antes 20 y 40, ver [Histórico](#histórico)). Las dos llevan `drop_if_awake = "furnace"`.
- No hay pistas por falta de suministro. Traer las mercancías no es el acertijo, y eso ya lo cubren el tablero y la guía.

### Recompensas

- **Al leer el libro:** la patente **«Number One drawings»** (`toc-number-one-drawings`, «Recovered from the furnace ledger»). Abre tres recetas de máquinas de la Compañía: horno de coque, convertidor y molino de escoria. Así el jugador sabe que esas máquinas existen sin que se le diga cuál falta.

  | Máquina | Coste |
  | --- | --- |
  | Horno de coque | 20 ladrillos + 10 placas de acero |
  | Convertidor | 40 placas de acero + 20 de hormigón + 10 tubos |
  | Molino de escoria | 10 placas de acero + 10 engranajes + 10 ladrillos |

- **Al despertar:** el horno, las estufas, los hornos de coque y los convertidores pasan al jugador. Se pueden abrir, pero no minar. Es una acería de 45 placas de acero por minuto.
- **En la decisión:** la llave **Quality module**, en los dos finales. [arbol.md](arbol.md) dice que llega «tras la decisión final».
- La radio (m40–m43) y las placas.

## El libro de cuentas y la pregunta 4

**Apuesta (17 dic 2026, Claude, acto4.md).**

- Las oficinas del horno son el primer edificio al entrar por la puerta, a la izquierda. La guía lleva ahí antes que a la línea.
- `toc-furnace-ledger` funciona como la caja del archivo de las ruinas menores: es un contenedor sin huecos. Al abrirlo (`on_gui_opened`) llegan **m37** (pregunta 4) y la patente «Number One drawings».
- **La reacción, m38 (a/b/c),** llega en el siguiente hito después de m37: la primera estación que se encienda. Si no se enciende ninguna en 20 min, llega a los 20 min. Si el jugador no contestó, sale la variante del silencio. **Apuesta (19 dic 2026, Claude, v0.14.3):** nunca antes de que la pregunta lleve **un minuto** abierta (`ask.ready`, para las seis preguntas): en la undécima ronda m37 llegó con el horno ya encendido y el silencio se dio por respuesta un segundo después.
- Botones (`toc-ui.ask-4-a`, `ask-4-b`): «Tell me.» y «I'd rather see it for myself.». Se añaden a `KEYS` en `scripts/act2/ask.lua`.

## El mando del horno: pregunta 5 y la decisión

**Apuesta (17 dic 2026, Claude, acto4.md).**

- Con el horno despierto, cuando el jugador llega a menos de 8 casillas del mando, llega **m42** (pregunta 5). Es urgente.
- **m43 (a/b/c)** llega justo después de contestar, o a los **90 s** de silencio. También es urgente: la pausa mínima de 10 min entre mensajes de radio no puede retrasar la decisión.
- **La ventana del mando** es pequeña, como la del tablón de obras. Lleva el título «Number One furnace» y dos botones, que están en gris con el texto «Morwen is still on the line.» hasta que llega m43:
  - **Finish the work.** «The furnace burns at full. Its steel finishes the station upstairs. The villages stay as they are.»
  - **Give it to the villages.** «The furnace is put out and taken down. Every village grows by one stage.»
- Al pulsar uno, sale una confirmación: «This can't be undone.», con «Confirm» y «Back».
- La ventana dice las consecuencias porque es una decisión de verdad y no tiene vuelta atrás. Morwen sigue sin decir qué elegir.
- **Lo que hace la decisión.** Se guarda en `storage.act4.ending`, con el valor `"finish"` o `"villages"`:

| | Finish the work | Give it to the villages |
| --- | --- | --- |
| Horno y estufas | Siguen a pleno ritmo y son del jugador | Una cuadrilla los apaga y los desmonta en 60 s, como en el tablón de obras. Quedan escombros y la escoria. Los hornos de coque, los convertidores y el molino se quedan |
| Pueblos | Congelados: siguen pidiendo y dando Confianza, pero ya no suben de etapa (`storage.villages_frozen`) | Cada pueblo sube una etapa al momento; el que ya está en la etapa 4 recibe 500 de Confianza (la misma regla que las cápsulas del epílogo, [epilogo-impl.md](epilogo-impl.md#paso-6b-give-it-to-the-villages)) |
| Radio | e1f | e1v |
| En los dos finales | Llave Quality module; `epilogue.start(ending)` ([epilogo-impl.md](epilogo-impl.md#paso-1-la-decisión-llega-del-acto-iv)); la plataforma empieza a removerse; se activan las 6 placas ocultas; la guía pasa a la línea de metas del epílogo | Igual |

E1 y lo que viene después son del epílogo ([epilogo.md](epilogo.md)); este acto solo los dispara.

## Última ruina: la vieja plataforma de lanzamiento

**Apuesta (17 dic 2026, Claude, integración de acto4.md y epilogo-impl.md).** Las dos páginas la diseñaron a la vez y de forma distinta: aquí, un silo de 20 piezas sin hueco, con 14 hechas, una consola y un candado de tres investigaciones; en el epílogo, un silo de 50 piezas con un hueco (la máquina del combustible) y viaje del juego base a la plataforma. Queda **una sola**: el sitio y el aspecto de esta página, y el acertijo y el viaje del epílogo. Motivos: una ruina sin hueco rompe la regla común ([ruinas.md](ruinas.md)); la consola no sabe llevar al jugador a Upcast y el silo de Space Age sí; y con un hueco, la única investigación que cuenta es una (Rocket fuel), que el hueco dice.

- **Dónde:** detrás de la casa del horno, al norte. Centro (2420,5; 330,5), 9 × 9 (x 2416–2425, y 326–335). La caja de la ruina es x 2400–2445, y 315–345. La cinta «al trabajo de arriba» termina en una bodega de carga de decorado en (2446, 340). Id de sitio: `launchpad` (también para `reveal`, `drop_if_awake`, `key-list.lua` y `/toc-goto`).
- **Piezas** (posiciones relativas al centro del silo; las tuberías y los insertadores se tienden leyendo las conexiones reales de cada prototipo):

| Pieza | Relativo | Estado inicial |
| --- | --- | --- |
| `toc-old-launch-pad`: copia de `rocket-silo` de Space Age (50 piezas, `launch_to_space_platforms`), receta fija `rocket-part`, gris | (0, 0) | Dormida. **30 de 50 piezas** ya montadas (`rocket_parts = 30`): el último cohete de la Compañía, a medio hacer |
| Tolva `toc-pad-bay-lds` + insertador al silo | (−7, −3) | 20 estructuras de baja densidad (las de la Compañía) |
| Tolva `toc-pad-bay-processor` + insertador | (−7, 3) | 20 unidades de procesamiento |
| Tolva `toc-pad-bay-fuel` + insertador | (7, 0) | **Vacía** |
| Casa del combustible: hueco `toc-gap-3x3` | (12,5; 0,5) | La máquina que falta |
| Tanque de petróleo ligero + tubería al lado norte del hueco | (12,5; −5,5) | 10.000 de petróleo ligero; se rellena mientras duerme |
| `toc-pad-bin` (combustible sólido) + insertador al hueco | (16,5; 0,5) | 500 de combustible sólido; se rellena mientras duerme |
| Insertador del hueco a la tolva de combustible | (9,5; 0,5) | Dormido |
| Grúa de lanzamiento (`toc-pad-gantry`, decorado 4 × 8), postes, lámparas muertas | Alrededor | Gris |

- **Al pasar el ratón:** el silo dice «Rocket parts 30/50» y «Dormant»; cada tolva enseña lo que lleva; el hueco dice «Something stood here. In: light oil (pipe, north), solid fuel (inserter, east). Out: to the fuel bay (inserter, west).» Sin Rocket fuel investigado, debajo: «[technology=rocket-fuel] Not researched yet». Rocket fuel pide Flammables y Advanced oil processing (roja, verde y azul en 2.1.25), que el acto III ya dio. La guía nunca nombra la máquina.
- **Solución:** una máquina de ensamblaje 2 o 3 con la receta `rocket-fuel` en el hueco.
- **Estados:** dormida («Dormant») hasta la decisión. Desde la decisión se remueve: las tolvas y el silo trabajan en cuanto les llega algo.
- **Despierta** tras **60 s seguidos** en los que la máquina del hueco terminó al menos un combustible de cohete en los últimos 30 s y la tolva de combustible recibió algo (`products_finished`, como el lavadero). Con una máquina 2 (20 s por unidad) se cumple justo.
- **Al despertar:** vuelve el color, suena la sirena, la plataforma pasa al jugador y las tolvas y el tanque dejan de rellenarse. Se devuelve la llave **Rocket silo** (`lib.grant_tech("rocket-silo")`) y se marca la tecnología oculta `toc-upcast-boarding` (el permiso para subir, [epilogo-impl.md](epilogo-impl.md)). El silo monta las 20 piezas que faltan con las tolvas de la Compañía y el combustible del jugador: unos 7 min con una máquina 2.
- **Subir:** no hay consola. El jugador sube al cohete con el mecanismo del juego base de Space Age; Upcast, creada en la decisión, es el único destino. Lo cuenta [epilogo-impl.md](epilogo-impl.md#paso-3-el-lanzamiento).
- **Con «Finish the work»** la Compañía rellena las tolvas de estructuras y procesadores tras cada lanzamiento, hasta 6 cohetes; con «Give it to the villages», no.
- **Pistas:** el reloj de atasco empieza con la decisión y solo corre con Rocket fuel investigado (regla de [acto3.md](acto3.md#lecciones-de-la-prueba-de-juego-que-aplica-esta-página)). A los 8 min la guía señala el hueco; **E2** y **xE2** a los 10 y 20 min desde v0.13.0 (ver [Histórico](#histórico)).

## Récords

**Apuesta (17 dic 2026, Claude, acto4.md).** El sistema de récords todavía no está hecho ([records.md](records.md)). Estos son los enganches que necesita el acto IV.

**Cambio de integración (17 dic 2026, Claude):** se sigue el modelo de [records-impl.md](records-impl.md) (una placa por marca, cada una con su sitio) y su cambio a [records.md](records.md): el mejor año del hierro (900/min, año 31) pasa a este acto, porque es la cifra que nombra m39.

- **Placa en las oficinas:** Advanced circuit (`adv-1`, marca del año, 30/min) en (2346,5; 496,5), fuera de la caja de la ruina.
- **Muro de placas de Number One** (y = 416, al norte de la casa del horno, fuera de la caja): `lds-1` (6/min) y los mejores años que se abren aquí: `iron-2` (900/min, año 31), `steel-2` (240/min), `circuit-2` (1.200/min), `concrete-2` (2.000/min), `plastic-2` (600/min) y `engine-2` (90/min). Se destapan las ocho (con `adv-1`) al cruzar la tapia (m36). `adv-2` y `lds-2` se destapan con la decisión.
- **m39:** llega cuando se bate `iron-2` («Nine hundred plates a minute, year thirty-one»), no con cualquier récord del acto. Si se bate antes otra placa, Morwen calla; el chat y la luz de la placa lo celebran.
- **Récords ocultos («Last order»):** las 6 placas tapadas del muro de Number One.
  - Se ven desde que se entra en el recinto, con el nombre «Covered plate».
  - Se activan con la decisión, en los dos finales. En «Give it to the villages» se desmonta el horno, pero la casa y sus placas se quedan.
  - La cifra se destapa cuando el jugador llega a la mitad, y batirla da la receta legendaria.

  **En el juego (v0.12.2):** las ocho placas de m36 cuentan desde v0.12.0, y las tapadas están en el muro desde m36. La decisión pone la marca `furnace-decision` (`records.set_flag`), y con ella empiezan a contar `adv-2`, `lds-2` y las 6 tapadas, en los dos finales. La cifra de una tapada sigue saliendo al llegar a la mitad.

  Cifras propuestas, 4 veces el mejor año:

  | Cadena | Récord oculto |
  | --- | --- |
  | Placa de hierro | 3.600/min |
  | Acero | 960/min |
  | Circuito electrónico | 4.800/min |
  | Plástico | 2.400/min |
  | Circuito avanzado | 960/min |
  | Estructura de baja densidad | 180/min |

## Radio del acto IV

**Apuesta (17 dic 2026, Claude, acto4.md)** en los disparadores y los campos. Los textos de 36–43, E1 y E2 son los del [guion aprobado](radio-guion.md).

| Id | Momento exacto | Campos en `radio-messages.lua` |
| --- | --- | --- |
| m36 | Primera vez dentro de la tapia (x 2331–2489, y 291–549) con la puerta abierta | `reveal = {"furnace", "offices"}` |
| m37 | Al abrir el libro de cuentas | `ask = 4`, `reveal = {"furnace"}` |
| m38a/b/c | Primera estación encendida tras m37, o 20 min después | — |
| m39 | Se bate `iron-2` (mejor año del hierro, 900/min), ver [Récords](#récords) | — |
| m40 | 10 min de atasco por escoria | `reveal = {"furnace"}`, `drop_if_awake = "furnace"` |
| m41 | 20 min de atasco por escoria | `drop_if_awake = "furnace"` |
| m42 | Horno despierto y jugador a menos de 8 casillas del mando | `ask = 5`, `urgent = true` |
| m43a/b/c | Al contestar la pregunta 5, o a los 90 s | `urgent = true` |
| e1f/e1v | Al confirmar la decisión (f = Finish, v = Villages); lo encola `epilogue.start` | `urgent = true`, `reveal = {"launchpad"}` |
| e2 | 20 min de atasco en la plataforma (desde la decisión, con Rocket fuel investigado) | `drop_if_awake = "launchpad"` |
| xE2 | 40 min, en las mismas condiciones | `drop_if_awake = "launchpad"` (nuevo; texto en [epilogo-impl.md](epilogo-impl.md)) |
| xN1 | Los pueblos rehacen la calzada de Number One | `urgent = true` (nuevo) |

**Mensajes nuevos, fuera del guion aprobado.** Son apuesta: Jorge no los ha revisado. Se quedan, con su español en castellano: **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).

| Id | Texto (en) | Texto (es-ES) |
| --- | --- | --- |
| xN1 | The villages paid for that causeway in bread and bricks, and they'd like you to know it. Grindle Row sent a man to count the stones. He says they're all there. | Los pueblos han pagado esa calzada con pan y ladrillos, y quieren que lo sepas. Grindle Row mandó a un hombre a contar las piedras. Dice que están todas. |

Sitios nuevos para `lib.place_area`:

- `furnace-landmark`: ±48 casillas alrededor del horno.
- `furnace`: el recinto.
- `offices`: las oficinas del horno.
- `launchpad`: la plataforma.
- `nocauseway`: la calzada, con 64 casillas de margen.
- `gate`: la puerta de la tapia (2330, 528), con 32 casillas de margen. La cartografía m35 junto a `works-gate` y `nocauseway`.

El `works-gate` de [acto3.md](acto3.md), en el extremo de la barra, sigue siendo suyo: es lo que cartografía m35.

## Llaves y patentes

**Apuesta (17 dic 2026, Claude, acto4.md).**

- En `key-list.lua`, `quality-module` pasa a `ruin = "furnace"` y `rocket-silo` a `ruin = "launchpad"`.
- En `keys.finders` de `control.lua`:
  - `furnace`: se cumple al cruzar la tapia con la puerta ya abierta (m36; `discovered_tick` del horno). Entrar antes por el postigo no cuenta.
  - `launchpad`: se cumple al tomar la decisión.
- Quality module se concede en la decisión (`lib.grant_tech("quality-module")`). Rocket silo se concede al completar el cohete.
- **Hecho en v0.12.0 (cambio de texto):** el texto del disparador de Quality module decía «Wake the blast furnace»; ahora dice «Decide at the blast furnace» («Decide en el horno alto»), para que no mienta.
- Patente nueva: `toc-number-one-drawings`, al leer el libro.

## Obra de Confianza: la calzada de Number One

**Apuesta (17 dic 2026, Claude, acto4.md).** Es una obra más del tablón de obras ([pueblos.md](pueblos.md)), con el mismo código: `scripts/act2/works.lua`, lista `WORKS`.

- El tablón está en el islote, en (2172, 560).
- Cuesta **6.000 de Confianza** (**apuesta, 19 dic 2026, Claude, v0.12.0**). Un pueblo en la etapa 3 da unos 140 por minuto (210 en tren) y la etapa 4 unos 40 más; en el acto IV hay seis pueblos que dan entre todos varios cientos por minuto, y 2.500 se juntaban sin notarlo. Con 6.000 es una obra, como el puente de Emsbach en el acto II. Sigue siendo opcional: el estrecho se vadea y el relleno está abierto para la vía propia.
- Al rehacerla queda terraplén y vía en los dos tramos (de (2100, 645) a (2186, 528) y de (2186, 528) a (2330, 528)), y llega xN1.
- Es el atajo de la vía vieja. Sin ella, el estrecho se vadea a pie y el jugador puede tender su vía con relleno propio.
- **Partidas viejas (v0.14.0):** en una partida de 0.10.0 o anterior los chunks de la calzada no se habían hecho nunca, y rehacerla paraba el juego (una baldosa de un chunk sin hacer no se puede leer). Ahora se hacen antes los chunks a lo largo de los dos tramos. Lo encontró `e2e_migrate`.

## Lo que necesita del acto III

**Apuesta (17 dic 2026, Claude, acto4.md).** Está casado con lo que propone [acto3.md](acto3.md). Si el acto III cambia, se ajusta esta sección.

1. El acto III ocupa Saltmouth, su caja es x 1520–2300 e y 620–1260, y no construye en el promontorio ni en el islote.
2. Su vía llega por la barra hasta `works-gate`, en (2100, 645). Desde ahí sigue la calzada de este acto.
3. Al despertar el cargadero de mineral, en (2080, 760), llama a `act4.open_gate()`, y m35 cartografía `works-gate` y el recinto. Desde el muelle del cargadero se ve el horno, a unas 400 casillas.
4. El vagón cisterna (llave del muelle de Saint Orrin) y el gas de petróleo (marisma de Ebbwater) ya existen: las estufas los necesitan.
5. Los dos actos usan los mismos capítulos de la guía y la misma placa de hueco (`toc-gap-3x3`) y el mismo ajuste «Act goals».

## En el código

**Apuesta (17 dic 2026, Claude, acto4.md).** Sigue el modelo del acto II.

- **Archivos nuevos:**
  - `layout-act4.lua`: la caja, la calzada, la tapia, la puerta y las piezas de esta página.
  - `data-act4.lua`: entidades, objetos, el fluido, las recetas y la patente.
  - `locale/*/act4.cfg`: los textos.
  - `scripts/act4/init.lua`: `setup` por versiones, `tick`, `status` y `goto_target`.
  - `scripts/act4/furnace.lua`: estaciones, tablero, hueco, despertar y reloj de atasco.
  - `scripts/act4/decision.lua`: el mando, las preguntas, la ventana y los finales.
  - `scripts/act4/pad.lua`: la plataforma de lanzamiento (`build`, `on_built`, `tick`, `upkeep`, `force_wake`, como `washery.lua`). El epílogo la usa, no la duplica.
- **Cuándo se construye:** todo al crear el mundo, dormido, para que el horno se vea desde el principio. En partidas viejas se construye al actualizar el mod, si el jugador no tiene nada dentro de la caja.
- **Estado en `storage.act4`:** `gate_open`, `stations` (las encendidas), `seconds`, `choke_seconds`, `ending` y `pad`.
- **Órdenes de depuración** (solo en `act-1-debug`):
  - `/toc-goto works|furnace|launchpad|nocauseway`
  - `/toc-wake gate|furnace|launchpad`
  - `/toc-feed act4`: llena las tolvas y el tanque.
  - `/toc-decide finish|villages`
- **Terreno:** **hecho en v0.10.2** ([Terreno en el juego](#terreno-en-el-juego-v0102)): el bajío de la calzada lo hace `scripts/act4/terrain.lua`, el horneado cubre el promontorio y `e2e_act3` comprueba los sitios en el juego (en vez de `nauvis_seeds.py`).

## Sprites

**Apuesta (17 dic 2026, Claude, acto4.md).** Se hacen con el flujo de [arte.md](arte.md): piezas propias, nada del juego base tal cual.

| Pieza | Tamaño | Nota |
| --- | --- | --- |
| Horno alto | 9 × 9, unas 14 casillas de alto | La pieza principal: se ve desde el islote y desde el muelle. Versión fría y encendida (con resplandor en la piquera) |
| Estufa de viento caliente | 3 × 3, alta | Cilindro con cúpula |
| Horno de coque | 3 × 3 | Batería de ladrillo con puertas |
| Convertidor | 5 × 5 | Vasija basculante |
| Molino de escoria | 3 × 3 | Lo construye el jugador, así que también lleva icono |
| Tolva de la Compañía | 2 × 2 | Se usa en los apartaderos, el horno y la plataforma |
| Mando del horno | 2 × 2 | Pupitre con palancas |
| Libro de cuentas | 1 × 1 | Pupitre con libro (o la caja del archivo) |
| Placa de bronce y placa tapada | 1 × 1 | La tapada, con una lona |
| Muro y puerta del recinto | 1 × 1 y 1 × 2 | Ladrillo de la Compañía; la puerta, cerrada |
| Vertedero de escoria | 8 × 6 | Montaña gris que baja al agua |
| Vieja plataforma de lanzamiento | 9 × 9 | Copia del silo con dibujo propio: cuna, grúa y un cohete a medio montar. Tolvas, casa del combustible y grúa: ver [epilogo-impl.md](epilogo-impl.md#arte) |
| Postigo de la tapia | 1 × 1 | Puerta pequeña de hierro, siempre abierta |
| Placa de hueco `toc-gap-3x3` | 3 × 3 | Contorno en el suelo, común a todas las ruinas (encargo único, ver [epilogo-impl.md](epilogo-impl.md#arte)) |
| Iconos | — | Coque, escoria, arrabio, viento caliente (fluido) y la patente «Number One drawings» |

## Pruebas

**Apuesta (17 dic 2026, Claude, acto4.md).**

**Hecho en v0.12.0 (tramo 11):** `python3 -m tools.factorio.e2e_act4` cubre los puntos 1–6 y 12 (24 comprobaciones), con m40 y m41 a los 10 y 20 min; el horno está en `e2e_playthrough`. Lo demás llega con los tramos siguientes.

**Hecho en v0.12.2 (tramo 12):** `e2e_act4` cubre también los puntos 7, 8, 9 y 11 (la decisión, 17 comprobaciones más; la 17, de la revisión, que con «Finish the work» las metas opcionales del acto III que piden crecer ya no cuentan como abiertas), con dos diferencias: en el punto 8 no llega e1f ni se remueve la plataforma, y en el 9 tampoco e1v (tramo 13). Sin jugador en el servidor, «llegar al mando» es la misma llamada que hace el mando con un jugador a 8 casillas, y los clics van al mismo manejador; la ventana de verdad la usa el jugador de `e2e_playthrough`.

**Hecho en v0.13.0 (tramo 13):** `python3 -m tools.factorio.e2e_epilogue` cubre el punto 10 y lo que faltaba del 8 y el 9 (e1f, e1v, la plataforma que se remueve), con E2 y xE2 a los 10 y 20 min, más una partida vieja (setup v2) con y sin cosas del jugador en la caja, una partida decidida con 0.12.2, el lanzamiento con un personaje dentro (E3) y el relleno de las tolvas con «Finish the work» (22 comprobaciones). `e2e_playthrough` juega la plataforma con un jugador de verdad: investiga la cadena de Rocket fuel en sus laboratorios, fabrica la máquina 2, la pone en el hueco, espera el cohete, sube con `/toc-board` y sigue en Upcast. `e2e_act4` espera ahora que la meta tras la decisión sea `ep-pad` y la versión 3 del `setup`.

Una prueba nueva, `python3 -m tools.factorio.e2e_act4`, en el escenario `act-1-debug`, como `e2e_act2`. Comprueba:

1. Todas las entidades del recinto existen (cuenta por nombre, porque `create_entity` falla en silencio sobre agua) y todo está en tierra.
2. Con la puerta cerrada se entra a pie por el postigo, pero no hay hueco para una vía, el libro no se abre y m36 no sale; tras `/toc-wake gate`, la vía vieja entra por y = 528 y al entrar sale m36. La calzada se vadea a pie.
3. Al entrar llega m36. Al abrir el libro llegan m37, con sus botones, y la patente, con las tres recetas activas.
4. Con `/toc-feed act4` y el hueco vacío:
   - las cuatro estaciones se encienden;
   - el horno acaba en `full_output` con escoria y el reloj de atasco cuenta;
   - la guía señala el hueco a los 8 min, y llegan m40 a los 20 y m41 a los 40 (saltando ticks).
5. El molino en el hueco:
   - un horno de coque en el hueco no cuenta y se quita entero;
   - con el molino, la piedra llega a la tolva de fundente y la ruina despierta a los 60 s, no antes;
   - quitar el molino antes de despertar devuelve la ruina a «removiéndose».
6. Con la escoria sacada a un cofre por el jugador y el hueco vacío, no despierta.
7. Pregunta 5:
   - m42 llega al acercarse al mando, y al contestar llega la m43 de esa respuesta;
   - en otra partida, sin contestar, llega m43c a los 90 s;
   - los botones del mando siguen en gris hasta m43.
8. «Finish the work»: el horno sigue produciendo, los pueblos no suben de etapa aunque reciban entregas, llega la llave Quality module, llega e1f y la plataforma empieza a removerse.
9. «Give it to the villages», en una partida aparte: el horno y las estufas desaparecen en 60 s, cada pueblo sube una etapa, llegan la llave y e1v.
10. La plataforma empieza en 30/50, con el hueco leíble y «Not researched yet» sin Rocket fuel. Una máquina 2 con combustible de cohete en el hueco la despierta a los 60 s, no antes; da la llave Rocket silo y `toc-upcast-boarding`, y el silo llega a 50. E2 llega a los 20 min y xE2 a los 40, y el reloj no corre sin Rocket fuel.
11. Las 6 placas tapadas existen desde el principio y se activan con la decisión.
12. Al guardar y cargar a mitad de la cadena, se conservan las estaciones encendidas y la cuenta.

Además:

- `test/act4_test.lua` (fengari), para la cuenta del despertar y el reloj de atasco.
- Ampliar `e2e_progress`: cada meta del acto IV se puede fabricar con lo que está desbloqueado en ese momento, y se llega andando al recinto después de abrirse la puerta.
- Ampliar `e2e_playthrough` y `e2e_soak` (velocidad del juego con el recinto despierto).
- `python3 test/locale_check.py`.

## Riesgos abiertos

- **Casado con el acto III, pero sin probar juntos:** el acto III es una apuesta del mismo día. Si su barra, su islote o `works-gate` se mueven, hay que mover la calzada.
- **Mapa guardado y plano del Valle:** **resuelto en v0.10.2**: un solo horneado con los actos III y IV (8,6 MB por escenario) y el plano redibujado hasta x 2800, con la costa sin nombres ([mapa.md](mapa.md)).
- **m39 y las cifras:** resuelto al integrar: `iron-2` (900/min, año 31) pasa a este acto y m39 se ata a ella. Queda que el sistema de récords no existe todavía: sin él, m39 no sale.
- **Llave Quality module:** resuelto: el texto del disparador dice «Decide at the blast furnace» desde v0.12.0 y la llave llega con la decisión desde v0.12.2.
- **Investigación del hueco:** comprobado en `data/base/prototypes/technology.lua` de 2.1.25: Rocket fuel pide Flammables y Advanced oil processing, con roja, verde y azul, y no depende de Rocket silo. Con Space Age la receta del combustible de cohete admite también la categoría `organic`; en la máquina de ensamblaje sigue saliendo.
- **Ritmo del acto:** traer tres suministros por tren desde 1.600–2.000 casillas puede alargar el acto más de las 7 h previstas, o volverse rutina. Hay que ajustarlo con el diario de sesión.
- **De escoria a piedra:** es una ficción cómoda, porque la escoria real no sirve de fundente. Además, el acero de la Compañía sale barato (2 de mineral por placa, frente a 5 en el juego base): hay que comprobar que no rompe los récords de acero.
- **«Give it to the villages» con pueblos en la última etapa:** resuelto al integrar: la etapa 4 la define [acto3.md](acto3.md#pueblos) (engranajes y motores) y un pueblo que ya está en ella recibe 500 de Confianza. Falta construir la etapa 4.
- **La puerta:** si el jugador construye sobre las casillas de la puerta o de la vía de entrada antes de que se abra, hay que decidir si se quita lo suyo o se espera. Propuesta: las casillas de la puerta no admiten construir (las ocupan las piezas `toc-works-gate`) y la vía de la Compañía se pone igualmente, quitando lo del jugador que la pise y devolviéndolo a su inventario.
- **Guía por capítulos:** `scripts/guide.lua` solo sabe hacer la guía del acto I. Esta página, [acto3.md](acto3.md) y la línea de metas del epílogo piden capítulos, con el ajuste común «Act goals». El acto II todavía no tiene capítulo.
- **La marca del hueco como entidad:** hay que comprobar en 2.1 que se puede seleccionar y construir encima, y que las descripciones con iconos (`[item=…]`, `[technology=…]`) salen en la ventana que aparece al pasar el ratón.
- **Prohibir planos dentro de las ruinas:** no consta que esté hecho en el mod. Esta página solo marca la caja.
- **Epílogo pendiente de la decisión:** resuelto en v0.13.0: el `setup` del epílogo arranca el epílogo (y encola E1) en las partidas decididas con 0.12.2.
- **La plataforma como copia del silo:** resuelto en v0.13.0: `rocket_parts` se escribe, y la receta fija es una copia oculta que el escenario activa, así que no espera a la llave Rocket silo.
- **Cola de la radio:** m42, m43 y e1f/e1v van como urgentes. Si coinciden con otros urgentes (xN1, mensajes del acto III), el orden puede liarse.

## Histórico

- **Rocket fuel a precio del juego base, anunciado desde la línea del horno** (v0.14.1: 300 × 45 s con roja, verde y azul, y su cadena en las metas desde `a4-wake`): sustituido en v0.14.3 por la patente «Company rocket fuel» en la oficina de dibujo de la plataforma (50 × 15 s, roja y verde), que la decisión abre. El Rocket fuel del juego base sigue valiendo.
- **m36 y m37 con el hueco normal de la radio** (v0.12.0): sustituido en v0.14.3 por mensajes urgentes; m36 se descarta si el horno ya despertó.

- **Las tolvas y la meta del suministro sin decir qué vagón** (v0.12.0): sustituido en v0.14.1 por decir que es el segundo vagón tras la locomotora.
- **El hueco del combustible sin nombrar lo que salía** («Out: to the fuel bay», v0.13.0): sustituido en v0.14.1 por nombrar el combustible de cohete, como el hueco de la escoria nombra la piedra.
- **La plataforma rellena sus tolvas solo con «Finish the work», y su tanque y su depósito dejan de rellenarse al despertar** (v0.13.0): sustituido en v0.14.1 por rellenar todo hasta 6 cohetes con los dos finales.

- **E2 a los 20 min y xE2 a los 40 de atasco en la plataforma** (17 dic 2026): sustituido en v0.13.0 por 10 y 20, los tiempos del resto del juego desde v0.12.0.
- **Sin Space Age, las metas del epílogo en la lista como hechas** (v0.13.0 antes de su revisión): sustituido en la revisión por no listarlas y acabar diciendo que lo de después necesita Space Age.
- **Un cohete vacío no se rellena con «Give it to the villages»** (v0.13.0 antes de su revisión): sustituido por rellenarlo con los dos finales mientras nadie haya subido.
- **La ventana de metas tras la decisión** (v0.12.2): decía lo decidido y que la plataforma y lo de después eran la próxima versión. Sustituido en v0.13.0 por las metas del epílogo y, al despertar Upcast, lo decidido y que lo que hace la estación después es la próxima versión.

- **La ventana de metas al final del horno** (v0.12.0): con el horno despierto decía «The furnace is lit. The furnace control and what it decides come in the next version of the prototype.». Sustituido en v0.12.2 por la meta `a4-control` y, tras decidir, un texto con lo decidido.
- **Calzada de Number One a 2.500 de Confianza** (17 dic 2026): sustituido en v0.12.0 por 6.000 (ver [Obra de Confianza](#obra-de-confianza-la-calzada-de-number-one)).
- **m40 a los 20 min y m41 a los 40 de atasco** (17 dic 2026): sustituido en v0.12.0 por 10 y 20, los tiempos del resto del juego.
- **Reloj de atasco desde 10 de escoria en la salida** (17 dic 2026): la salida del horno se llena con 6, así que el reloj nunca arrancaba; desde v0.12.0, 2.
- **Tres hornos de coque y dos convertidores, con la receta de 10 carbón lavado → 8 coque** (plano del 17 dic 2026): en el juego hay uno de cada, y el coque sale a 5 → 4 en 8 s ([El recinto y el horno en el juego](#el-recinto-y-el-horno-en-el-juego-v0120)). Las posiciones del plano también cambiaron: manda la tabla de esa sección.

## Descartado

- **Tirar la escoria a un cofre o al agua como solución:** el horno no despierta sin el molino trabajando en el hueco.
- **Un horno que pide electricidad:** obligaría a montar una red eléctrica entera a 1.600 casillas sin enseñar nada nuevo. Todas las máquinas de la Compañía son de quemador o `void`.
- **Estufas que se calientan con el gas del propio horno** (un arranque en frío en el que cada una necesita a la otra): es bonito, pero dos bucles en la misma ruina son demasiado. Se queda solo el de la escoria.
- **Pistas desde que se encuentra el horno:** llegarían mientras el jugador monta los trenes, antes de llegar al acertijo.
- **Poner el recinto en la isla al sur de Saltmouth** (x 1480–2030, y 1400–2090; también la medí): está libre y es más grande, pero desde el cargadero no se ve, y [acto3.md](acto3.md) ya lleva su vía hacia el noreste.
- **Lanzar con un silo del juego base:** lo descartó el epílogo.
- **Una decisión que no dice sus consecuencias:** no tiene vuelta atrás y cambia los pueblos, así que la ventana las dice. Morwen sigue sin opinar.
