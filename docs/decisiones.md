# Registro de decisiones

Todas las decisiones las toma Jorge (director). «Chat» es el chat del proyecto en claude.ai; «tarjeta», una tarjeta de elección en un hilo; «boceto», respuestas dentro de un boceto jugable. Las apuestas sin confirmar no van aquí: están en la página de cada área.

## 15 dic 2026

| Decisión | Dónde | Página |
| --- | --- | --- |
| Las 8 decisiones del PRD (nombre, ambientación, radio guionizada, ~36 h, récords sin reinicios, dos finales, planos, inicio en el Valle) | Chat | [prd.md](prd.md) |
| Nombre «The Old Company», en inglés, en vez de «Herencia»; no enlazar con el lore oficial del ingeniero; evitar «Ruins» | Chat | [README.md](README.md) |
| Textos del juego en inglés y español en paralelo; al final, los idiomas principales de Factorio | Chat | [prototipo.md](prototipo.md) |
| Área «ruinas como acertijos» cerrada: todas las apuestas («lo veo perfecto») | Chat | [ruinas.md](ruinas.md) |
| Área «la radio» cerrada: las 10 respuestas = las apuestas | Boceto | [radio.md](radio.md) |
| Guion completo de la radio aprobado con 3 cambios | Chat | [radio-guion.md](radio-guion.md) |
| Área «pueblos» cerrada: todas las apuestas | Chat | [pueblos.md](pueblos.md) |
| Área «récords» cerrada: todas las apuestas (+10 % productividad sustituye al +5 % velocidad del PRD) | Chat | [records.md](records.md) |
| Área «epílogo orbital» cerrada: todas las apuestas, Morwen en la estación | Chat | [epilogo.md](epilogo.md) |
| Área «ruinas de señales» cerrada: ruinas 1 y 2 | Chat | [ruinas-senales.md](ruinas-senales.md) |
| Área «mapa del Valle» cerrada, con el plano inclinado como cierre del acto I | Chat | [mapa.md](mapa.md) |
| Plano del acto I a escala: todas las apuestas plano-* | Chat | [mapa.md](mapa.md) |
| Sprites con piezas propias sobre bases de Factorio; nada de piezas del juego base ni isométrico por IA | Hilo de sprites | [arte.md](arte.md) |
| El mod se juega como escenario; las partidas normales no se tocan | Chat | [prototipo.md](prototipo.md) |
| Detalles del prototipo v0.2 = apuestas de Claude | Tarjeta | [prototipo.md](prototipo.md) |
| Botón de radio con icono (no de texto); historial de radio | Hilo del prototipo | [prototipo.md](prototipo.md) |
| Primer prototipo del acto II = «Cwm Doran completa» (Grindle Row + Hollow Cross + pozo Maestro) | Tarjeta | [prototipo.md](prototipo.md) |
| Los hilos mergean sus propios PR sin esperar visto bueno | Chat | — |
| Valle orgánico por islas, con acantilados como barrera («no forcemos un valle»); semilla fija + anclas | Hilo «Diseñar el Valle como islas» | [islas.md](islas.md) |

## 16 dic 2026

| Decisión | Dónde | Página |
| --- | --- | --- |
| Semilla 4701609 para el Valle por islas (luego sustituida) | Tarjeta | [islas.md](islas.md) |
| Valle al estilo Story Missions: terreno de Nauvis tal cual, mover el plano encima, retoques a mano, mapa guardado en el escenario | Tarjeta + «si, empieza» | [mapa.md](mapa.md) |
| Terreno de Nauvis con semilla 8960000, agua tamaño 2 / frecuencia 0,5 | Tarjeta | [mapa.md](mapa.md) |
| Seguir con el mapa: mar como barrera sin relleno hasta el plano inclinado, plano del Valle al empezar con sitios revelados por la radio, mapa guardado en el escenario | Tarjeta (chat del proyecto) | [mapa.md](mapa.md) |
| Abrir Factorio siempre sin sonido (capturas y pruebas) | Hilo | [herramientas.md](herramientas.md) |
| Probar todo sin ventana (capturas y jugador headless) | Hilo | [herramientas.md](herramientas.md) |
| ~~Menos escenarios: solo la partida y el de pruebas; los de pruebas automáticas, en un mod aparte~~ **Histórico:** sustituida el 20 dic 2026 (v0.15.0): el jugador ve solo la partida; el de pruebas, `act-1-debug`, va también al mod de pruebas (abajo, «primera versión publicable») | Hilo | [prototipo.md](prototipo.md#histórico) |
| Área «árbol tecnológico» cerrada: todas las apuestas («Lo veo bien») | Hilo | [arbol.md](arbol.md) |
| Mods externos: «solo el pack ligero» (flib obligatoria; Informatron y Better Victory Screen opcionales); sin Alien Biomes | Tarjeta | [mods.md](mods.md) |
| Documentar todo el diseño en `docs/` del repo | Hilo | [README.md](README.md) |
| La Confianza se gasta en un tablón de obras con botón junto a cada obra rota (primera: el puente de Emsbach) | Tarjeta | [pueblos.md](pueblos.md) |

## 17 dic 2026 (apuestas delegadas)

Jorge delegó en Claude el diseño de los actos III y IV, los récords y el epílogo («I trust your design decisions»). Por eso estas líneas, aunque son apuestas, van aquí: son el registro de lo que se decidió en su nombre. Todas son **Apuesta (17 dic 2026, Claude)**; cualquiera se puede devolver.

| Apuesta | Dónde | Página |
| --- | --- | --- |
| Saltmouth es la península al este de Emsbach; se entra por el viaducto del estuario (y = 856), que restaura el pozo Maestro con `act3.open()` | Hilo de diseño | [acto3.md](acto3.md) |
| Acto III en cuatro ruinas, en este orden: Halfway Loop (vía única de la costa), pozos de Ebbwater (cuarta bomba, Oil gathering), muelle de Saint Orrin (petróleo ligero sin salida, Advanced oil processing), cargadero de mineral (mareógrafo en vez del reloj, y reserva de mineral) | Hilo de diseño + integración | [acto3.md](acto3.md) |
| Llave Fluid wagon en el muelle de Saint Orrin; Production science pack en el cargadero; Oil processing por su disparador normal | Hilo de diseño | [acto3.md](acto3.md) |
| Manías: Saint Orrin (la flota, el triple 10 min cada 40), Marrow Bank (paga por cuentas cada 20 min, +10 %), Ebbwater (combustible sólido, nada de carbón); etapa 4 = engranajes y motores | Hilo de diseño | [acto3.md](acto3.md) |
| Thornfell en el islote frente a Saint Orrin; calzada de 1.000 de Confianza; crece tras 30 min seguidos con reserva | Hilo de diseño | [acto3.md](acto3.md) |
| Giro LIVE con el primer tren del jugador en Saint Orrin (m28); m32 atado a la placa del plástico | Hilo de diseño | [acto3.md](acto3.md) |
| Cargo Ships fuera; barcos de la Compañía como fantasmas por script | Hilo de diseño | [acto3.md](acto3.md) |
| Longwall Crossing fuera del arco, a la reserva de cruces sin señalizar (secundaria del acto II) | Integración | [acto3.md](acto3.md) |
| Number One Works en el promontorio al noreste de Saltmouth, tapia con puerta (la abre el cargadero) y postigo a pie; calzada de 2.500 de Confianza; el horno se ve desde el principio | Hilo de diseño + integración | [acto4.md](acto4.md) |
| Horno alto: coque → estufas → horno → convertidores; el hueco convierte la escoria en piedra que vuelve como fundente; despierta con las cuatro estaciones y el hueco trabajando 60 s | Hilo de diseño | [acto4.md](acto4.md) |
| Pregunta 4 al abrir el libro de cuentas (con la patente «Number One drawings»); pregunta 5 en el mando; ventana de decisión que dice las consecuencias y pide confirmar | Hilo de diseño | [acto4.md](acto4.md) |
| Quality module en la decisión, en los dos finales; un pueblo ya en la etapa 4 recibe 500 de Confianza en vez de subir | Hilo de diseño + integración | [acto4.md](acto4.md) |
| Una sola vieja plataforma de lanzamiento: en (2420,5; 330,5), silo de Space Age a medio hacer (30/50), hueco = máquina del combustible de cohete; devuelve Rocket silo y el permiso de subir; se sube con el mecanismo de Space Age | Integración de acto4 y epilogo-impl | [acto4.md](acto4.md), [epilogo-impl.md](epilogo-impl.md) |
| Récords: `record-list.lua` compartido; media de 10 min solo de la superficie del Valle; una placa cuenta desde que se destapa; recompensas con tecnologías ocultas `toc-record-*` y recetas `toc-grade-*` | Hilo de diseño | [records-impl.md](records-impl.md) |
| Placas: muro de Ermita Halt (hierro y cobre), Emsbach = mejor año del carbón en la báscula de Tallyman's; el mejor año del hierro (900/min, m39) pasa al acto IV; cada placa fuera de la caja de su ruina | Hilo de diseño + integración | [records-impl.md](records-impl.md) |
| The Company Ledger como ventana propia (botón en la radio, `/toc-ledger`, clic en una placa) | Hilo de diseño | [records-impl.md](records-impl.md) |
| Tallyman's Crossing en Emsbach, origen (1520, 900); el motor de señales solo seca, despeja y cuenta señales en pasillos `dry`; pistas xT1/xT2 | Hilo de diseño + integración | [records-impl.md](records-impl.md) |
| Epílogo: el Valle deja de ser planeta oculto; ruta Valle–Nauvis de 6.000 km; Upcast creada en la decisión, con un solo hueco (planta de oxidante) y la patente «Upcast propellant» al subir | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| «Finish the work»: el plano de la Compañía como fantasmas que se reponen, sin planos propios; «Give it to the villages»: 10 piezas de ala en cápsulas a los pueblos, Morwen baja la última | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| Victoria del juego base con cifras y «seguir jugando», sin créditos; tras ella la radio solo acepta las 3 postales | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| Reglas comunes para lo nuevo (de las partidas de prueba): placa de hueco `toc-gap-<an>x<al>` que se puede señalar; capítulos de metas con flecha y marca y su propio ajuste «Act goals»; lo que pide investigar lo dice en el sitio; empujón de la guía a los 8 min; el reloj de atasco solo corre cuando la ruina se puede resolver | Integración | [acto3.md](acto3.md), [acto4.md](acto4.md), [epilogo-impl.md](epilogo-impl.md) |
| Pistas de Upcast a los 10 y 20 min, no a los 20 y 40 | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| Un solo horneado del mapa para los actos III y IV | Integración | [acto3.md](acto3.md), [acto4.md](acto4.md) |

## 17 dic 2026

| Decisión | Dónde | Página |
| --- | --- | --- |
| Documentar en el repo el proceso de creación, el arte y el marketing (`docs/proceso/`, `marketing/`, README del repo) | Hilo | [proceso/README.md](proceso/README.md) |
| **Apuesta (Claude, delegada por Jorge):** cambios tras la prueba de riesgos del epílogo: E3 con `on_rocket_launch_ordered`, respaldo para subir al cohete, recetas «Company grade» con `quality_min = quality_max` (sin plan B), `records.rate` con `count = false`, quitar la caja de la cápsula en el reparto | Hilo `epilogue-spike` | [epilogo-spike.md](epilogo-spike.md) |

## 18 dic 2026 (apuestas delegadas, v0.10.0)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: las de `polish7` tras la séptima ronda de partidas a ciegas (un veterano en v0.9.9) y lo que quedaba de la sexta; las de `records` y `tallymans`, de sus planes en [records-impl.md](records-impl.md). Las tres ramas se juntan en v0.10.0.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** un tren se descarga en el apeadero si ha parado en otra parada desde su última visita al apeadero; sustituye a «visto a 100 casillas del cartel», que dejaba fuera un lazo local | Rama `polish7` | [pueblos.md](pueblos.md) |
| **Apuesta:** las paradas cerca de un cartel dicen si son el apeadero; un tren que no se descarga dice por qué (sin otra parada, almacén lleno, nada que quiera el pueblo); círculo de 30 casillas en el suelo y en el mapa | Rama `polish7` | [pueblos.md](pueblos.md) |
| **Apuesta:** la nota del primer tren sale al acabar de descargarlo, con el total; los vecinos siguen descargando lo que el pueblo quiere mientras quepa | Rama `polish7` | [pueblos.md](pueblos.md) |
| **Apuesta:** la meta del tren nombra Automated rail transportation y la lista; dice dónde va cada parada | Rama `polish7` | [prototipo.md](prototipo.md) |
| **Apuesta:** m21 («a new street with your bricks») con los primeros ladrillos usados, no al llegar a la etapa 2 | Rama `polish7` | [radio-guion.md](radio-guion.md) |
| **Apuesta:** las esperas de las etapas 1 y 2 no cambian de cifras; la meta dice cuánto falta y qué hacer mientras | Rama `polish7` | [pueblos.md](pueblos.md) |
| **Apuesta:** el aviso de mena dice que es la mena, no el combustible; aviso nuevo de perforadoras a combustión sin combustible | Rama `polish7` | [prototipo.md](prototipo.md) |
| **Apuesta:** el plano inclinado sigue pesando por número de objetos, y lo dice; no se pasa a un peso por objeto | Rama `polish7` | [ruinas.md](ruinas.md) |
| **Apuesta:** la guía dice que la pieza del lavadero quema combustible y que el primer laboratorio enseña los paquetes de ciencia de automatización | Rama `polish7` | [prototipo.md](prototipo.md) |
| Arnés: `research` con el nombre del juego, `research-list`, ratón sobre edificios grandes en cualquier casilla, la guía y las metas nunca resumidas | Rama `polish7` | [herramientas.md](herramientas.md) |
| **Apuesta (18 dic 2026, Claude):** base de los récords construida (v0.10.0) según [records-impl.md](records-impl.md); mientras Tallyman's no esté en el Valle, la placa de Emsbach y `rail-1` se destapan al oír m18; toda receta que premia un récord pasa a `allow_productivity = true`; la ventana de metas cuenta las placas encontradas y batidas, sin meta nueva; el hover da tu media de ahora y la mejor | Rama `records` | [prototipo.md](prototipo.md#récords-de-la-compañía-v0100), [records-impl.md](records-impl.md) |
| **Apuesta (Claude, delegada por Jorge; v0.9.10):** Tallyman's Crossing construida en Emsbach, origen (1520, 900). La línea de paso empieza en y = 821 (−79), no en 801: en el juego la tierra de Emsbach empieza en y ≈ 846 bajo la línea y más al norte está el mar profundo, que no se rellena; los 25 primeros tramos van en terraplén sobre la ensenada poco profunda. Los trenes de paso salen en −55 | Rama `tallymans` | [ruinas-senales.md](ruinas-senales.md), [records-impl.md](records-impl.md#tallymans-crossing-en-emsbach) |
| **Apuesta (Claude, v0.9.10):** el motor de señales con pasillos `dry`: solo seca, despeja y cuenta señales dentro de ellos (y despeja el sitio de la caseta); una señal del jugador fuera de los pasillos no gasta palanca | Rama `tallymans` | [ruinas-senales.md](ruinas-senales.md) |
| **Apuesta (Claude, v0.9.10):** al despertar, el tramo al sur hasta y = 1019 con un tope de muro de piedra, el rótulo «To the coast» en el extremo este, y las dos líneas pasan a ser del jugador (se pueden desmontar); la caseta dice qué señales admite y, si aún no se pueden fabricar, qué investigación las da; pistas xT1 (10 min, la marca) y xT2 (20 min) desde que se encuentra o desde que despierta Hollow Cross, con el reloj parado hasta investigar las señales (el plan decía 20 y 40; se alinea con las pistas de v0.9.6 y la regla del reloj de atasco de acto3.md); m18 y xB la marcan en el mapa | Rama `tallymans` | [ruinas-senales.md](ruinas-senales.md), [radio-guion.md](radio-guion.md) |
| **Apuesta (Claude, v0.9.10):** Tallyman's es una meta del acto II, después del puente y antes del pozo Maestro (10 metas); una partida vieja que no pudo colocarla (había algo del jugador en sus pasillos) la da por hecha | Rama `tallymans` | [prototipo.md](prototipo.md) |
| **Apuesta (Claude, v0.10.0):** al juntar `records` con `tallymans`, Tallyman's ya está en el Valle: la placa de Emsbach (`coal-2`) y `rail-1` esperan a que despierte, como pedía el plan; solo una partida vieja que no pudo colocar la ruina las destapa al oír m18 | Integración de `polish7`, `records` y `tallymans` | [records-impl.md](records-impl.md#la-placa-de-emsbach-m23) |

## 20 dic 2026 (apuestas delegadas, v0.15.4: el repo público)

Jorge quiere hacer público el repo de GitHub. Antes, tres revisiones solo leyendo (secretos, datos personales y del trabajo, contenido y licencias) de todas las ramas, y la limpieza de lo que hay hoy en el repo. Claude, con las decisiones delegadas. Rama `opensource`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** repo público con MIT para todo (código, textos del juego, sprites e iconos propios, guiones de Blender), «Copyright (c) 2026 Jorge Orejas», en `LICENSE` en la raíz y en el mod (va en el zip), con una nota: Factorio y lo que sale en las capturas es de Wube, y siete sprites del acto I están repintados con Vertex AI. `vertex-gen.sh` pide el proyecto en `VERTEX_PROJECT` o en `vertex.local.env`; fuera `vertex-test/`; `publish.py details --source` manda `source_url`. El historial queda como está: lo que pediría reescribirlo, en publicar.md | Rama `opensource` | [publicar.md](publicar.md#repo-público) |

## 20 dic 2026 (apuestas delegadas, v0.15.3: Cargo Ships solo en nuestro escenario)

La revisión del paquete antes de subirlo al portal encontró un fallo de verdad: con Cargo Ships instalado, `water_transport` quedaba bloqueada también en las demás partidas (el modo libre, otros escenarios), porque v0.14.7 la apagaba en `data-final-fixes.lua`, que vale para todas. La ficha promete que el mod no hace nada en tus otras partidas. Claude, con las decisiones delegadas. Rama `package`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** el bloqueo de `water_transport` pasa a la partida: solo nuestro escenario (y los de pruebas) la apaga al empezar o al cargar (`lib.sea_tech`), y la enciende al abrirse el acto III. Los datos ya no la tocan: en cualquier otra partida queda como la define Cargo Ships | Rama `package` | [mods-prueba.md](mods-prueba.md#con-cargo-ships) |
| **Apuesta (20 dic 2026, Claude):** una partida fuera de nuestro escenario que jugó una versión de la 0.14.7 a la 0.15.2 la recupera una vez, al actualizar el mod (`on_configuration_changed` con la versión vieja en ese tramo), solo si Cargo Ships la tiene encendida en su prototipo y nadie la ha investigado: es lo único que apagamos nosotros. Fuera del modo libre el mod solo registra ese arreglo; en el modo libre, eso y la línea del chat. Factorio guarda en la partida si la tecnología está encendida: sin el arreglo seguía apagada (`e2e_cargo_ships`) | Rama `package` | [publicar.md](publicar.md#decisiones) |
| **Apuesta (20 dic 2026, Claude):** la ficha del portal deja la línea «Problema conocido: Cargo Ships», y la galería, el tren en Grindle Row y la pregunta del horno viejos (capturas de 960 px con un rótulo de depuración en el minimapa) | Rama `package` | [publicar.md](publicar.md#los-textos) |
| **Apuesta (20 dic 2026, coordinador y Jorge; lo aplica Claude):** por las normas de la comunidad de Factorio (dic 2026), la página lleva arriba un bloque corto en primera persona de Jorge, «How this was made», que dice cómo se usó la IA (texto de Jorge) y ofrece versiones sin repintar en Discussion; y ni la miniatura ni la galería enseñan los siete sprites repintados con Gemini: fuera el key art y la primera ruina con la guía; entra una captura nueva de un tren en Grindle Row Halt. Quedan tres imágenes | Rama `package` | [publicar.md](publicar.md#decisiones) |

## 20 dic 2026 (apuestas delegadas, publicar en el portal)

Jorge pidió publicar el mod en el portal de mods y delegó las decisiones: licencia y ficha. Claude. Rama `package`, sobre v0.15.2, sin cambiar el código del mod.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** se publica ~~la 0.15.2 tal cual~~ (**Histórico:** la 0.15.3, con el arreglo de Cargo Ships, arriba), con licencia MIT (`default_mit`), categoría `scenarios`, etiqueta `trains`, sin enlace al código (el repo es privado) ni web | Rama `package` | [publicar.md](publicar.md#decisiones) |
| **Apuesta (20 dic 2026, Claude):** la ficha dice que el mod está hecho con Claude Code (código y textos con ayuda de IA) y de dónde sale el arte: maquetas de Blender; los siete sprites de edificios del acto I, repintados con Vertex AI sobre esas maquetas; iconos y plano dibujados con código; las imágenes del escenario y de la galería, capturas del juego; ninguna imagen generada por IA desde cero. «Un jugador; el multijugador no está probado.» Quest Book, sin probar: desactivarlo en este escenario. ~~Cargo Ships, problema conocido: `water_transport` bloqueada también fuera del escenario; desactivar The Old Company en esas partidas (revisión del paquete, mismo día)~~ **Histórico:** arreglado en v0.15.3 (arriba); la línea sale de la ficha | Rama `package` | [publicar.md](publicar.md#decisiones), [marketing/portal/](../marketing/portal/description.md) |
| **Apuesta (20 dic 2026, Claude):** el zip lleva solo lo que git sigue en el mod y lee el juego, bajo una carpeta `the-old-company_<versión>/`, sin `scripts/*_test.lua`, y sale igual byte a byte (`tools/package.py`); `e2e_package` lo prueba instalado en limpio; `publish.py` sube con la clave de `~/.config/factorio/mod-portal-api-key` | Rama `package` | [publicar.md](publicar.md) |

## 20 dic 2026 (apuestas delegadas, v0.15.2: el plano cabe en la pantalla)

Jorge, al empezar una partida en su Mac (Retina, interfaz en español): «el mapa aparece demasiado grande al empezar una partida como si fueses a jugar normal». El plano del Valle se salía por la derecha y por abajo, y el texto de debajo iba en una sola línea. Claude, con las decisiones de diseño delegadas. Rama `mapfit`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** el plano del Valle ocupa como mucho el **85 % del ancho y el 75 % del alto** de la pantalla (en unidades de la interfaz, resolución entre escala), nunca más que su tamaño natural (1720 × 848), y el texto de debajo se parte en líneas al ancho del plano. Al llegar no se abre en el mismo instante: se abre en cuanto el juego dice cómo es la pantalla del jugador, o un segundo después, y vuelve a ajustarse si cambia la ventana o la escala de la interfaz; si el idioma del jugador llega después (`on_player_locale_changed`), cambia al dibujo de ese idioma. Las ventanas que se ponen a mano junto al centro (la decisión del horno, las obras del acto II) y la guía y las metas se mueven para no salirse de la pantalla | Rama `mapfit` | [mapa.md](mapa.md#barrera-plano-del-valle-y-revelado-pr-30-v090) |

## 20 dic 2026 (apuestas delegadas, v0.15.1: las letras de los letreros, siempre)

Jorge, jugando: «los textos de las señales se ven solo con el alt» (su captura: el tablón «Ermita Coal Washery» en blanco sin Alt). Claude, con las decisiones de diseño delegadas. Rama `signs-always`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** las letras pintadas en un letrero (tablón, chapa, placa) y en la franja del tablero de estaciones del horno se ven **siempre, con Alt o sin él**: son parte del objeto, como su esmalte. El estilo aprobado el 19 dic no cambia. Los iconos y vistos encima de algo (el visto de una placa batida, los iconos de la pizarra del Maestro, el visto o la cruz de una parada) siguen **solo con Alt**. Las partidas viejas se repintan al cargar | Rama `signs-always` | [arte.md](arte.md#las-letras-siempre-v0151-20-dic-2026-claude) |

## 20 dic 2026 (primera versión publicable, v0.15.0)

Jorge abrió Nuevo juego, vio «The Old Company/Acts I–II (prototype)» y «The Old Company/Testing: Acts I–II and signal ruins» y preguntó: «qué modo tengo que escoger, me gustaría que fuese super claro, déjalo ya como si fuese de producción». Claude, con las decisiones de diseño delegadas. Rama `release`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** el jugador ve **un solo escenario**, «The Old Company» (el nombre propio también en es-ES), el primero, con una descripción corta: la historia completa, empieza aquí; sin enemigos; Space Age opcional, necesario para el epílogo; el mod no hace nada en otras partidas. Su imagen sale de una captura nuestra con el título (ver la fila de la imagen, abajo). Sustituye a la decisión del 16 dic «solo la partida y el de pruebas» | Rama `release` | [prototipo.md](prototipo.md#cómo-se-juega) |
| **Apuesta (20 dic 2026, Claude):** `act-1-debug` pasa al mod de pruebas (`tools/factorio/test-mod/the-old-company-tests/`), como pide CLAUDE.md para los escenarios de pruebas. Jorge lo pierde en su Factorio salvo que enlace esa carpeta en su carpeta de mods | Rama `release` | [herramientas.md](herramientas.md#mapa-guardado-en-los-escenarios) |
| **Apuesta (20 dic 2026, Claude):** en la partida de verdad solo quedan las órdenes para el jugador (`/toc-map`, `/toc-radio`, `/toc-ledger`, `/toc-board`); `/toc-goto`, `/toc-goto-washery` y `/toc-status` pasan a los escenarios de pruebas con las demás de depuración | Rama `release` | [prototipo.md](prototipo.md#cómo-se-juega) |
| **Apuesta (20 dic 2026, Claude):** en el modo libre con el mod activo, una línea en el chat a cada jugador, una sola vez, que dice dónde está la historia. Matiza «las partidas normales no se tocan» (15 dic, Jorge): no cambia nada del juego, solo avisa | Rama `release` | [prototipo.md](prototipo.md#cómo-se-juega) |
| **Apuesta (20 dic 2026, Claude):** la imagen del escenario y la miniatura del mod salen de capturas reales del cliente, con el rótulo «THE OLD COMPANY» en el estilo de los letreros. La imagen, a 1920 × 1080 (la de 480 × 270 se veía borrosa en Nuevo juego, según Jorge): el petrolero en el pantalán de Saint Orrin. La miniatura: la proa del carbonero cargado de carbón. Las eligió un juez a ciegas; sustituyen al lavadero sobre el panel oscuro (miniatura) y al cargadero de 480 × 270 | Rama `release` | [arte.md](arte.md#imagen-del-escenario-y-miniatura-del-mod-v0150-20-dic-2026-claude) |
| **Apuesta (20 dic 2026, Claude):** ningún texto que vea el jugador dice «prototipo», «pruebas» ni «actos I y II» (título y descripción del mod, escenario, final de los actos I y IV, ajuste de metas, README y textos del portal). `info.json` pide `base >= 2.1.0`. Versión 0.15.0, primera publicable | Rama `release` | [prototipo.md](prototipo.md) |

## 20 dic 2026 (castellano en las docs)

Jorge delegó las decisiones abiertas el 19 dic 2026 («Las decisiones abiertas decídelas tú»). Rama `docs-es`, solo docs.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** la regla del idioma vale también para la prosa en español de `docs/` y `tools/factorio/README.md`: del juego base (no «vainilla»; lo que solo trae Space Age, como la calidad, el centro de mando o los propulsores, es «de Space Age», no «del juego base»), centro de mando (no «hub»), paquetes de ciencia, máquina de ensamblaje, motor de vapor, bomba costera, petróleo, perforadora a combustión, Energía a vapor, torreta ametralladora, vía (no «raíl»), Vulcano, modo libre, en directo, bibliotecas, y «paquete de mods» para el *mod pack*. Se quedan como están las citas (las palabras de Jorge y los textos del juego en inglés), el código, los nombres de archivo, las claves y las páginas en inglés | Rama `docs-es` | [README.md](README.md#idioma) |
| **Apuesta (20 dic 2026, Claude):** en las docs, los nombres de tecnologías y objetos que el mod enseña en inglés (Production science pack, Rocket fuel, Fluid wagon, Advanced oil processing…) se quedan en inglés, porque son los que ven las pruebas, el arnés y las metas citadas; en el texto del juego en español van con su nombre de Factorio es-ES | Rama `docs-es` | [README.md](README.md#idioma) |

## 20 dic 2026 (apuestas delegadas, v0.14.10)

El juez a ciegas de las capturas de v0.14.7: el petrolero de Saint Orrin flota a unas 8 casillas del muelle sin pantalán ni tubo, y su cubierta roja está desnuda. Claude, con las decisiones de diseño delegadas. Rama `tanker`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** el petrolero atraca en un **pantalán de la Compañía** (Blender: estribo, caballete de madera, cabeza de hormigón con defensas y bolardos) a una casilla de su cabeza, con el colector en la línea del tubo; un **brazo de carga** que se despliega sobre el colector mientras el barco está en puerto y se recoge cuando se va. Se descartó solo mover el barco a la orilla: el acertijo lo permitía (el petrolero es de script), pero seguía sin tubo | Rama `tanker` | [acto3.md](acto3.md#el-pantalán-del-petrolero-v01410), [arte.md](arte.md#pantalán-del-petrolero-v01410-20-dic-2026-claude) |
| **Apuesta (20 dic 2026, Claude):** el petróleo pesado va del tanque al pantalán por un **tubo de verdad**: un tubo en la salida sur del tanque y una tubería subterránea de la Compañía de 41 casillas (`toc-jetty-pipe`, alcance 45) bajo la refinería y el muelle, con una fila de losas encima (dibujo en el suelo, debajo de lo que se construya). Bajo tierra para no partir el suelo del muelle. El petrolero sigue llevándose el pesado por script: el acertijo no cambia | Rama `tanker` | [acto3.md](acto3.md#el-pantalán-del-petrolero-v01410) |
| **Apuesta (20 dic 2026, Claude):** más detalle en la cubierta del petrolero: ramales con volante a cada tapa, tapas de limpieza, troncos de expansión, colector contra incendios rojo con hidrantes, chigres de amarre | Rama `tanker` | [arte.md](arte.md#pantalán-del-petrolero-v01410-20-dic-2026-claude) |

## 20 dic 2026 (apuestas delegadas, v0.14.9: sin Space Age)

Claude, con las decisiones de diseño delegadas por Jorge. Lo encontró `e2e_perf` el 19 dic: sin Space Age, Hollow Cross no podía montar su viaducto. Rama `hollowcross`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** el mod sigue funcionando sin Space Age (no pasa a pedirlo). Sin vías elevadas (sin el prototipo `rail-ramp`, que trae el mod `elevated-rails` de Space Age), Hollow Cross se construye con un **trazado a nivel**: el ramal de ida no sube al puente, sigue al sur por su propia vía, 4 casillas al oeste de la principal hacia el sur, y las dos señales oxidadas de la Compañía están en ese ramal. Mismo acertijo (el ramal no se cruza con nada; el peligro es el empalme a nivel de la vuelta con la principal hacia el norte), mismas 3 palancas, los mismos 12 trenes fantasma con el mismo horario, las mismas 3 señales de la solución, la misma meta y la misma placa del Ledger. Se elige al construir la ruina; con Space Age el trazado no cambia. Descartado: un cruce a nivel del ramal sobre la principal hacia el norte (otro peligro, otra solución, más palancas) y llevar el ramal al oeste (pisa la vía vieja del sur y sale de la caja de la ruina) | Rama `hollowcross` | [ruinas-senales.md](ruinas-senales.md#sin-space-age-trazado-a-nivel-v0149) |
| **Apuesta (20 dic 2026, Claude):** con el trazado a nivel, la pista de Morwen de los 20 min es **m19g** (fuera del guion: «el ramal, donde no se cruzaba nadie» en vez de «el puente»), y la caseta nombra «el ramal» y «las vías principales» en vez del puente y la rampa | Rama `hollowcross` | [radio-guion.md](radio-guion.md), [ruinas-senales.md](ruinas-senales.md#sin-space-age-trazado-a-nivel-v0149) |
| **Apuesta (20 dic 2026, Claude):** una llave cuya investigación no está en la partida (Elevated rail o Quality module sin Space Age) se da por devuelta sin decir nada en el chat (antes salía «llave desconocida») | Rama `hollowcross` | [arbol.md](arbol.md) |
| **Apuesta (20 dic 2026, Claude, revisión de la rama):** Hollow Cross conserva el trazado con el que se construyó. Una partida sin Space Age de una versión anterior (ruina a medias, que no podía despertar) recibe al cargarla el trazado a nivel si la ruina duerme; una partida a nivel cargada después con Space Age sigue a nivel | Rama `hollowcross` | [ruinas-senales.md](ruinas-senales.md#sin-space-age-trazado-a-nivel-v0149) |

## 20 dic 2026 (un solo mapa guardado, v0.14.8)

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (20 dic 2026, Claude):** el mapa guardado del Valle (`blueprint.zip`, 8,6 MB) va en git una sola vez, en el escenario `the-old-company`. Las herramientas lo reparten antes de cada prueba (`place_maps` en `server.py`): ~~una copia de verdad a `act-1-debug` (el zip del mod para el portal necesita el fichero, no un enlace; Factorio solo lee el mapa de la carpeta del propio escenario) y~~ un enlace simbólico a los escenarios del mod de pruebas que se juegan en el Valle (**Histórico:** desde v0.15.0 `act-1-debug` está en el mod de pruebas y recibe un enlace como los demás; la copia solo se hace para versiones viejas en `e2e_migrate`), todo fuera de git. Si un día se empaqueta el mod, el empaquetador reparte antes | Rama `dedup` | [herramientas.md](herramientas.md#mapa-guardado-en-los-escenarios) |

## 19 dic 2026 (apuestas delegadas, v0.14.7)

Jorge, al ver los barcos de v0.14.5: «los barcos hay que mejorarlos o usar el mod de barcos que ya existe». Claude, con las decisiones de diseño delegadas.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (19 dic 2026, Claude):** se mejoran nuestros barcos en Blender (casco con arrufo, castillo y toldilla, flotación sin fondo rojo, anillo de espuma aparte, chapa, óxido y hollín, bodegas abiertas con sus tapas apiladas, palos con plumas, botes, ventiladores; el petrolero con pasarela elevada y colector), a 64 px por casilla, y el carbonero pasa de 16 a 10 casillas de manga. **No se usan los dibujos de Cargo Ships**, ni por defecto ni cuando esté instalado. Por qué: (1) **tamaño**: su barco mide unas 4,3 × 22 casillas y nuestro atraque 16 × 40; para llenarlo habría que ampliarlo ×1,8 (unos 21 px de origen por casilla, contra nuestros 64) y se vería borroso, y la manga no llegaría; (2) **bodegas cerradas**: su carbonero lleva las tapas puestas y el nuestro tiene que enseñar el mineral que carga el jugador; adaptarlo (sus puertas, anclas nuevas, otra escala) costaba casi lo mismo que mejorar el nuestro; (3) **estilo**: texturas fotográficas casi cenitales junto a letreros y atrezo en la vista 3/4 con la luz de `studio.py`; (4) **83 MB** de PNG (`cargo-ships-graphics`) que casi ningún jugador tendrá; (5) la **licencia** no era el problema: `cargo-ships-graphics` es LGPLv3 y apuntar a sus ficheros con una dependencia opcional, sin copiarlos, habría sido legal. Si tras el juicio a ciegas el nuestro se lee peor, el plan B es ese cambio opcional | Hilo de los barcos, rama `ships` | [arte.md](arte.md#barcos-quinta-pasada-v0147-19-dic-2026-claude) |
| **Apuesta (19 dic 2026, Claude):** con `cargo-ships` instalado, su tecnología `water_transport` (la barca suelta, que cruza el mar del acto I) queda apagada hasta que se abre el acto III; dependencia opcional `? cargo-ships`. ~~Se apaga en `data-final-fixes.lua`~~ **Histórico:** desde v0.15.3 se apaga en la partida y solo en nuestro escenario (20 dic 2026, arriba): en los datos valía para todas las partidas | Rama `ships` | [arte.md](arte.md#barcos-quinta-pasada-v0147-19-dic-2026-claude), [mods-prueba.md](mods-prueba.md#con-cargo-ships) |

## 19 dic 2026 (castellano y decisiones abiertas, v0.14.6)

Jorge, en el chat: «Los textos deben ser en castellano no en español latino» y «Las decisiones abiertas decídelas tú». Rama `castellano`, sobre `signs`. Las decisiones que quedaban en [Sin confirmar](#sin-confirmar-que-conviene-llevar-a-jorge) las toma Claude; salvo publicar y lo que se apunta en Sin confirmar, ya no están abiertas.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Decidido (19 dic 2026, Jorge):** el español del juego, de la radio y de `marketing/es/` es castellano peninsular, nunca español latinoamericano | Chat | [README.md](README.md#idioma) |
| **Decidido (19 dic 2026, Jorge):** las decisiones abiertas las toma Claude; publicar y contar cómo está hecho siguen siendo de Jorge | Chat | — |
| **Confirmado por Jorge (19 dic 2026, en el chat: «El board está bien y el rótulo también»).** El estilo de los letreros: el tablón esmaltado de la Compañía («el rótulo») y el tablero de estaciones del horno («el board»), y con ellos las reglas de los letreros de v0.14.5 que los dibujan (abajo, en v0.14.5, las filas marcadas así) | Chat | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** la regla del idioma: términos del es-ES oficial de Factorio (petróleo pesado y ligero, motor de vapor, bomba costera, perforadora a combustión, paquetes de ciencia, torreta ametralladora, vía, barra de acero, Vulcano, centro de mando, tecnologías en español, Ajustes > Configuración de mods, modo libre), pretérito perfecto para lo reciente, comillas «», tú con género neutro y vosotros. Aplicada a todo el es-ES, a las líneas en español de [radio-guion.md](radio-guion.md) y a `marketing/es/` (unas 120 filas de la auditoría). Palabras elegidas: «bastón piloto» para el *token* (xH1, xS4 y su placa, «Bastón piloto: averiado», más corta para que quepa), «Mando del horno» también en su letrero, «Romperrocas», «Nudo de Hollow Cross» en el Ledger, en las metas y también en el letrero y la llave de su ruina de señales, la tetera de Morwen, «Te doy la bienvenida aquí arriba» (E4). En la revisión de la misma rama: «como escarmiento» por *to make a point* (m31 y la calzada de Thornfell; «para dar ejemplo» decía lo contrario), «Izando» para la máquina de extracción del Maestro (no «Bobinando»), «el Valle» con mayúscula también en el epílogo y en el final sin Space Age, «una sola perforadora» en xL1 como en xL2 y en la cantera, «Funciona a combustión» para el molino de escoria, «Ponle un horario, como a un tren» (E8) y «Ahí vas tú, subiendo» (E3, sin género) | Rama `castellano` | [README.md](README.md#idioma) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** `marketing/es/` dice el alcance de hoy: los actos I a IV, los récords y, con Space Age, el epílogo, jugables; sin Space Age la historia acaba en la decisión del horno. Solo el texto: no se publica nada | Rama `castellano` | [../marketing/README.md](../marketing/README.md) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** m12 ya no dice «en esa pared» («That bronze plate with a number on it: the Company put it there so the men would chase the number.» / «Esa placa de bronce con un número la puso ahí la Compañía para que los hombres fueran a por él.»): la primera placa batida del acto I puede ser la del lavadero o la de las caleras, que no están en el muro de Ermita Halt. Se queda atada a cualquier placa del acto I | Rama `castellano` | [records-impl.md](records-impl.md#6-radio), [radio-guion.md](radio-guion.md) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** la llave Trenes (Railway) se sigue viendo desde el principio con «Wake the Ermita Incline»: es la que el jugador busca antes, y su texto lleva a la ruina. Las demás llaves siguen ocultas hasta encontrar su ruina | Rama `castellano` | [arbol.md](arbol.md) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** los textos al pasar el ratón se quedan como están: dicen qué entra, qué sale, qué admite, su estado y el tamaño del hueco, nunca la pieza, la señal ni el cable que hay que poner. El del mareógrafo sigue diciendo «Nothing is wired to it» / «No tiene nada cableado»: es lo que se ve (no hay cable) y m34 ya pide mirar a qué está cableado; ningún texto dice que el cable vaya a la volcadora ni que haya que quitar el del reloj | Rama `castellano` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112), [ruinas.md](ruinas.md) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** los mensajes de radio fuera del guion aprobado se quedan, con su español pasado a castellano: xL, xL1–xL2, xP, xP1–xP2, xPs, xPe, xS2–xS4, xG2, xG3, xK1, xBk, xT, xT1, xT2, xR1, xB, xH1, xH2, xW1, xW2, xW, xQ1, xQ2, xQ, xTh, xN1, xE2, xU1, xU2, e9r, y el español de m12, m23, m31–m35, m39, m42 y m43 | Rama `castellano` | [radio.md](radio.md), [radio-guion.md](radio-guion.md) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** las ruinas de señales 3 y 4 (Longwall Crossing en la reserva, Halfway Loop en la costa) se quedan como están en el mod | Rama `castellano` | [ruinas-senales.md](ruinas-senales.md) |
| **Apuesta (19 dic 2026, Claude; Jorge delegó):** se quedan como están en el juego todas las apuestas que esperaban a Jorge en la lista de abajo: los detalles del acto II, la guía de inicio, lo de las rondas de partidas a ciegas 2 a 9, el petróleo y el cierre del acto III, la decisión del acto IV, la primera pista que marca una ruina en el mapa y el estanque junto a la cápsula. El tramo al sur de Tallyman's también se queda | Rama `castellano` | [prototipo.md](prototipo.md), [records-impl.md](records-impl.md) |

## 19 dic 2026 (apuestas delegadas, v0.14.5: rendimiento)

De Claude, con las decisiones de diseño delegadas por Jorge, a partir de su pregunta en el chat: «a nivel rendimiento qué tal funcionará?». Medido con `e2e_perf` sobre una base grande hecha por script; cifras en [rendimiento.md](rendimiento.md).

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (19 dic 2026, Claude):** los avisos («Reminders») buscan perforadoras, calderas, generadores y laboratorios en una sola búsqueda, por franjas del mapa, una cada 10 s, y comprueban al tener el minuto entero (antes, cinco búsquedas de toda la superficie en el mismo tick: 120–155 ms una vez por minuto en una base grande); las máquinas cortas de corriente, solo mientras algún generador del jugador da todo lo que puede, y sin contar los insertadores. Descartado: llevar la cuenta de cada pieza con los eventos de construir (más código y se pierde lo que pone otro mod sin avisar) | Rama `signs` | [rendimiento.md](rendimiento.md), [prototipo.md](prototipo.md) |
| **Apuesta (19 dic 2026, Claude):** el paso «power» de la guía de inicio busca el motor de vapor del jugador cada 5 s, no cada segundo (9–20 ms cada vez); la respuesta se guarda en `storage`, para que todos en una partida multijugador vean lo mismo | Rama `signs` | [rendimiento.md](rendimiento.md), [prototipo.md](prototipo.md) |
| **Apuesta (19 dic 2026, Claude):** umbrales de `e2e_perf` con el mod sobre la base grande: scripts por debajo de 0,5 ms por tick de media (medido 0,02–0,03), 2 ms en el p99 (medido 1,0) y 20 ms en el peor tick (medido 8; antes del arreglo, 123), y el tick entero a menos de un 50 % del tick del juego base, holgado porque la máquina varía hasta un 20 % | Rama `signs` | [rendimiento.md](rendimiento.md#la-prueba-e2e_perf), [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.14.5)

Todas de Claude, con las decisiones de diseño delegadas por Jorge, a partir de su pregunta en el chat: «¿No hay algo tipo carteles?», con el mod [sign-post](https://mods.factorio.com/mod/sign-post) de Quezler, de donde sale la idea. Rama `maptext` (numerada allí 0.14.2, sobre 0.14.0), llevada en un solo commit encima de v0.14.4 en la rama `signs`. La segunda revisión (mismo día) sale de la revisión a ciegas de las 23 parejas de capturas antes y después; la tercera pasada, de las reglas del líder tras medir el texto a 1920×1080 (`art/screens/maptext-v1/`, en la historia de `maptext`).

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (19 dic 2026, Claude), al juntar `maptext` con v0.14.4:** las placas de récord siguen con una marca y un rótulo del mapa **por sitio** (v0.14.4), pero el rótulo es un nombre, «Company plates» («Placas de la Compañía»), sin cifras, como los nombres de los letreros en el mapa; la cifra de cada placa va al pasar el ratón y cuántas hay y cuántas batidas, en el Ledger. El rótulo se aparta de los nombres de los letreros del mapa (debajo, encima o más lejos de la marca: `records.label_at`); `e2e_records` comprueba que ninguno pisa otro. Descartado: una marca por placa (la de `maptext`; treinta marcas en Number One) y el recuento en el rótulo (es estado) | Rama `signs` | [records-impl.md](records-impl.md#al-destaparse) |
| **Apuesta (19 dic 2026, Claude), al juntar:** los textos del mundo que trajeron v0.14.3 y v0.14.4 siguen las reglas de los letreros: el nombre de la oficina de dibujo de la plataforma, en una chapa de la Compañía con el icono del laboratorio; «… not researched yet» bajo el hueco del combustible, al pasar el ratón por el hueco (con la patente de la Compañía en cuanto la plataforma se remueve) y encima el icono tachado de la cuarta pasada, que se quita al conocer la receta por cualquiera de las dos investigaciones (`pad.fuel_known`). La máquina equivocada en un hueco (v0.14.4) se queda como está: rojo al pasar el ratón y un texto que sube y se va al ponerla, que es la regla de lo que pasa en un momento | Rama `signs` | [acto4.md](acto4.md#letreros-v0145) |
| **Apuesta (19 dic 2026, Claude), al juntar:** un letrero que acaba con una vía encima (las obras de los pueblos tienden la suya después, y el letrero no choca con nada) se vuelve a poner en la casilla libre más cercana al acabar la obra y al actualizar el mod (`lib.signs_off_rails`); el de la puerta de Number One se pide al norte de la vía de su calzada. Lo encontró `e2e_migrate` con la partida de `515b97a` | Rama `signs` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Apuesta (19 dic 2026, Claude), al juntar:** `e2e_migrate` carga también partidas de 0.14.3 (`e23b956`), 0.14.4 (`a33e7c8`) y de la cuarta pasada de `maptext` (`515b97a`); la de 0.14.0 (`20576d7`) sale, porque 0.14.1 (`d63d316`) es la última con letras en el aire y la cubre | Rama `signs` | [herramientas.md](herramientas.md) |
| **Apuesta (19 dic 2026, Claude), revisión de v0.14.5:** la ventana encendida de cada casa de los pueblos es el brillo del cristal de las lámparas (`toc-prop-glow`, tintado), no un cuadrado naranja: era la última forma plana del mundo tras la cuarta pasada. Las partidas de antes, también las de la propia rama, cambian al cargar (`village.lights_again`, en cada actualización del mod) | Revisión de la rama `signs` | [arte.md](arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude) |
| **Apuesta (19 dic 2026, Claude), revisión de v0.14.5:** todo letrero se llama «Company sign» al pasar el ratón, sea tablón, chapa o placa de bronce; lo que lo distingue es lo que dice | Revisión de la rama `signs` | [arte.md](arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude) |
| **Apuesta (19 dic 2026, Claude), revisión de v0.14.5:** la partida a ciegas nombra el atrezo por lo que se ve, con el color de cada lámpara, y no cuenta lo escondido | Revisión de la rama `signs` | [herramientas.md](herramientas.md) |
| **Confirmado por Jorge (19 dic 2026, en el chat: «El board está bien y el rótulo también»).** Era apuesta (19 dic 2026, Claude): los nombres de sitios y los avisos fijos van en letreros de la Compañía (`toc-sign`, copia del panel de texto de Factorio: no se mina, no se rompe, no se abre, sin cables ni receta), no en letras en el aire; no dependemos de sign-post | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| ~~Apuesta (19 dic 2026, Claude), segunda revisión: el nombre de cada letrero va pintado encima en el estilo de la casa (`lib.world_text`: la letra con contorno del juego, pergamino, solo con Alt, escala 2,2 los sitios principales y 1,3 el resto); el rótulo propio del panel con Alt, apagado. Sustituye al primer corte, que dejaba el nombre en ese rótulo: Factorio lo dibuja de unos 6 píxeles a zoom 1 y el juez a ciegas no pudo leer ninguno~~ **Histórico:** sustituida en la tercera pasada (19 dic 2026): las letras van sobre la cara de un letrero tan ancho como ellas, a escala 1,2 y 1 | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| ~~Apuesta (19 dic 2026, Claude), segunda revisión: el letrero también lleva el estado que la Compañía pintaría o que lee un instrumento (puerta «(shut)»/«(open)», obra y viaducto «(broken)», mando del horno «Lit»/«Out», «T = 9» del mareógrafo y del reloj, palancas y lo que hace la caja, «Rocket fuel: not researched yet»); las cifras del jugador (ritmo, Confianza, etapa, almacén) siguen solo al pasar el ratón, en las metas o el Ledger. Sustituye a «todo estado al pasar el ratón; de lejos, iconos y luces» del primer corte, que dejó sin ver la puerta, la calzada rota, el reloj y las palancas~~ **Histórico:** sustituida en la tercera pasada (19 dic 2026): ni cifras ni estados en un letrero; van al pasar el ratón, a un instrumento o a un icono | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| ~~Apuesta (19 dic 2026, Claude), segunda revisión: vuelven como letreros los avisos fijos que el primer corte había quitado: los tres tanques del muelle («the tanker takes it»), las estaciones y el tanque del horno, la jaula y el torno del Maestro, arriba y abajo del plano inclinado, el almacén de cada pueblo, «Track restored» y «The line runs on from the viaduct»~~ **Histórico:** en la tercera pasada siguen todos salvo la jaula y el torno del Maestro, que se nombran solos al pasar el ratón («cage» y «winder» parecían etiquetas de depuración) | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| ~~Apuesta (19 dic 2026, Claude), segunda revisión: las placas de récord pintan encima su cadena y la cifra de la Compañía (y un visto al batirla), no solo el icono del objeto: la cifra es la meta de la escena~~ **Histórico:** sustituida en la tercera pasada (19 dic 2026): la placa es una placa de bronce con el objeto en la cara; la cadena y las cifras, al pasar el ratón y en el Ledger | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145), [records-impl.md](records-impl.md#la-placa) |
| **Apuesta (19 dic 2026, Claude), segunda revisión:** un letrero nunca está en el agua (va a la casilla seca más cercana; el de una obra, junto a su tablón); el carbonero y el petrolero se dibujan como barcos (`lib.ship`), el tablero del horno como un panel con su título, las palancas de una caja como una palanca de verdad y el visto de una parada en la parada, del tamaño de los iconos del juego. El juez a ciegas leyó los rectángulos y puntos sueltos del primer corte como depuración | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Confirmado por Jorge (19 dic 2026, en el chat: «El board está bien y el rótulo también»).** Era apuesta (19 dic 2026, Claude, cuarta pasada): nada del mundo se dibuja con primitivas planas: barcos, esferas de los instrumentos, lámparas, marcos de palancas, el tablero de estaciones, la boca del pozo, las zapatas de los huecos y el rollo de cable son objetos renderizados en Blender con la luz de los letreros (`art/blender/props.py`, sin IA), dibujados como sprites `toc-prop-*`; el carbonero enseña la carga con mineral en sus bodegas, no con una barra | Rama `maptext` | [arte.md](arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude) |
| **Confirmado por Jorge (19 dic 2026, en el chat: «El board está bien y el rótulo también»).** Era apuesta (19 dic 2026, Claude, cuarta pasada): un solo tamaño de letra en todos los letreros (`lib.LETTER_SCALE` 1,25, unos 14 px de mayúscula a zoom 1 y 7 a 0,5) y cada letrero un 10 % más ancho que sus palabras más un margen | Rama `maptext` | [arte.md](arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude) |
| **Apuesta (19 dic 2026, Claude), cuarta pasada:** vuelven las chapas «Crude oil» y «Light oil» de los tanques del muelle (nombre fijo, sin cifra); el icono de Rocket fuel tachado se ve también sin Alt, como el aviso de sin corriente del juego; las frases largas de un letrero («Line open to the viaduct», el aviso del telégrafo) pasan a un título corto y la frase al pasar el ratón; cada señal de las ruinas de señales lleva una chapa con su número; el tren parado de una historia es opaco y oxidado | Rama `maptext` | [arte.md](arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude) |
| **Apuesta (19 dic 2026, Claude), cuarta pasada:** las partidas de la tercera pasada (`31d203b`, `world_text` 2) cambian sus dibujos planos por los objetos al cargar (`lib.migrate_props`) y vuelven a poner cada letrero de otro ancho; `e2e_migrate` lo prueba | Rama `maptext` | [arte.md](arte.md#atrezo-de-la-compañía-cuarta-pasada-19-dic-2026-claude) |
| **Apuesta (19 dic 2026, Claude):** los sitios principales salen en el mapa con el letrero (nombre e icono); los avisos pequeños, no. ~~Las placas de récord ya no escriben su nombre en el mapa: su marca lleva el objeto, y un visto al batirla~~ (**Histórico:** sustituido al llevarla encima de v0.14.4 por una marca y un rótulo por sitio, abajo) | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145), [records-impl.md](records-impl.md#la-placa) |
| ~~Apuesta (19 dic 2026, Claude): el dibujo del letrero es una chapa esmaltada hecha en código (`art/sprites/draw_sign.py`) con los colores de los bocetos (`#16191c` y rojo minio `#d9472b`)~~ **Histórico:** sustituida en la tercera pasada (19 dic 2026): los letreros salen de maquetas de Blender (`art/blender/sign.py`) | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Apuesta (19 dic 2026, Claude):** el texto del panel (al pasar el ratón y en el mapa) se traduce al idioma del primer jugador conectado (el panel no admite claves de idioma); lo pintado y el estado al pasar el ratón, cada uno en el suyo | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Apuesta (19 dic 2026, Claude):** al cargar una partida de antes de 0.14.5 se quitan todas las letras del aire del mod y se ponen los letreros en el sitio de cada nombre (antes que nada se pinte de nuevo, para no borrar lo pintado); `e2e_migrate` lo prueba también con partidas de 0.14.0 | Rama `maptext` | [herramientas.md](herramientas.md) |
| **Confirmado por Jorge (19 dic 2026, en el chat: «El board está bien y el rótulo también»).** Era apuesta (19 dic 2026, Claude, tercera pasada): el texto del mundo va **sobre un letrero que se ve como objeto**; nada flota suelto. Los nombres siguen la convención del juego: con Alt (y los sitios principales en el mapa, como el nombre de una parada de tren en 2.1, que no se pinta en el suelo) | Rama `maptext`, reglas del líder tras ver las capturas de `cfd8e87` a 1080p | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Apuesta (19 dic 2026, Claude), tercera pasada:** un letrero lleva **nombres y avisos fijos, nada más**: ni cifras, ni recuentos, ni relojes, ni encendido/apagado. El estado va al pasar el ratón (`custom_status`: «Number One gate: shut»), a las metas, al Ledger o a un instrumento: las lecturas T del mareógrafo y del reloj, una esfera con aguja; lo que hace una caja de señales, su lámpara (gris, ámbar, roja, verde) y el marco de palancas; el mando del horno, una lámpara; el turno del Maestro y Rocket fuel sin investigar, iconos con Alt al estilo del juego | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| ~~Apuesta (19 dic 2026, Claude), tercera pasada: tres clases de letrero, maquetas de Blender (`art/blender/sign.py`, sin IA): **tablón** esmaltado sobre dos postes para los sitios principales (de 3 a 10 casillas de ancho, 0,9 de cara), **chapa** para nombres pequeños y avisos (de 2 a 10, 0,55 de cara) y **placa de bronce** en un poste para las pistas de una historia (su título con Alt, la pista al pasar el ratón). Cada letrero es tan ancho como sus palabras, medidas con la letra del juego (`tools/signs/widths.py`)~~ **Histórico:** sustituida en la cuarta pasada (19 dic 2026): la placa de las pistas es de dos postes y de 2 a 10 casillas; los letreros con icono llevan un disco crema; un solo tamaño de cara por clase (1 y 0,7) | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| ~~Apuesta (19 dic 2026, Claude), tercera pasada: las letras, en la cara del letrero, con la letra del juego (`lib.world_text`), solo con Alt: a escala 1 en una chapa (el tamaño de los nombres de la interfaz del juego a zoom 1, unos 11 px de mayúscula) y 1,2 en un tablón. El rótulo del panel no sirve: 6 px a cualquier zoom~~ **Histórico:** sustituida en la cuarta pasada (19 dic 2026): un solo tamaño de letra, 1,25, en todos los letreros | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Apuesta (19 dic 2026, Claude), tercera pasada:** un letrero se pone en tierra, junto a lo que nombra, con toda su planta seca y sin vías, edificios ni otros letreros (la casilla libre más cercana, hasta 14; en agua abierta, la orilla, hasta 30); quita los árboles que lo taparían | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| **Apuesta (19 dic 2026, Claude), tercera pasada:** las placas de récord son placas de bronce con el objeto de su cadena en la cara; la cadena, la cifra de la Compañía y la del jugador, al pasar el ratón y en el Ledger | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145), [records-impl.md](records-impl.md#la-placa) |
| **Apuesta (19 dic 2026, Claude), tercera pasada:** el círculo de la zona del apeadero ya no está siempre en el suelo: se ve al señalar el letrero del apeadero o una parada cerca, o con una parada en la mano, como el alcance de un roboport; en el mapa, siempre | Rama `maptext` | [pueblos.md](pueblos.md) |
| **Apuesta (19 dic 2026, Claude), tercera pasada:** las partidas de `cfd8e87` (letreros de una casilla) cambian solas al cargar: cada letrero se quita y se vuelve a poner como tablón, chapa o placa; los que eran una lectura se van, y los que llevaban un estado se quedan con el nombre y el estado al pasar el ratón. `e2e_migrate` lo prueba con partidas de 0.14.0 y de `cfd8e87` | Rama `maptext` | [herramientas.md](herramientas.md) |
| ~~Apuesta (19 dic 2026, Claude): el estado se ve al pasar el ratón y en las metas o el Ledger; de lejos, solo iconos o luces~~ **Histórico:** sustituida el mismo día por la segunda revisión (el estado que pinta la Compañía va en el letrero) | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |
| ~~Apuesta (19 dic 2026, Claude): si algún día un letrero no puede, un solo estilo de texto, `lib.world_text`, que hoy no usa nada~~ **Histórico:** sustituida el mismo día: `lib.world_text` es ahora como se pinta cada letrero y cada placa | Rama `maptext` | [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145) |

## 19 dic 2026 (apuestas delegadas, v0.14.4)

Todas de Claude, con las decisiones de diseño delegadas por Jorge, tras la duodécima ronda de partidas a ciegas (un jugador típico desde el mando del horno, capítulo `act4-control`, v0.14.3: 14 de 14 metas, «Give it to the villages», Nauvis en 17 min de juego, diversión 8/10). Rama `polish12`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (19 dic 2026, Claude):** el hueco del combustible no cambia de receta: en Factorio 2.1 con Space Age `rocket-fuel` se hace en la máquina de ensamblaje 2 y 3 (`crafting-with-fluid`) o en la biocámara, nunca en la planta química, y la de la Compañía es esa misma receta. La regla de no nombrar la pieza ni la máquina se mantiene antes de probar; una máquina que no puede hacer el producto, puesta en el hueco, se pone en rojo y dice lo que dice la receta del juego («Its recipe is made in: …»). También en el hueco del oxidante de Upcast. Descartado: que la planta química haga el combustible de la Compañía (enseña algo falso del juego base) y nombrar la máquina en el hueco desde el principio | Rama `polish12` | [acto4.md](acto4.md#tras-la-duodécima-ronda-v0144) |
| **Apuesta (19 dic 2026, Claude):** la ventana del horno dice, en elegir y en confirmar, «Either way, the old launch pad's rocket and Upcast, the station upstairs, stay yours.» (solo con Space Age) | Rama `polish12` | [acto4.md](acto4.md#tras-la-duodécima-ronda-v0144) |
| **Apuesta (19 dic 2026, Claude):** la última frase de Morwen depende de las respuestas: con 4 o más silencios, e9q solo si no contestó la 5 y la 6; si las contestó, e9r («You didn't say much on the way here. You said it when it counted, at the end. That's how the Valley talks too.»). Sustituye a e9q con 4 silencios contestara lo que contestara (v0.14.3) | Rama `polish12` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0144), [radio-guion.md](radio-guion.md) |
| **Apuesta (19 dic 2026, Claude):** pasar el ratón por un propulsor cuenta desde la llegada a bordo, también antes de E5; E6 sale cuando E5 ha sonado y la pregunta 6 tiene respuesta o su minuto. Sustituye a «solo después de E5» (v0.13.0) | Rama `polish12` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0144) |
| **Apuesta (19 dic 2026, Claude):** las placas de la Compañía llevan una marca en el mapa y un rótulo por sitio, no por placa («Company plates: 7 (0 beaten)»); la marca se quita cuando un jugador pasa a 40 casillas de una placa del sitio, y la de la meta se vuelve a poner encima de las de placas. Sustituye a una etiqueta y un rótulo por placa | Rama `polish12` | [records-impl.md](records-impl.md#al-destaparse) |
| Pantalla de victoria: comprobada en los dos finales (`set_win_ending_info` y `set_game_state` sin error); el mod guarda sus textos para el arnés. Sin cambio de diseño: sigue sin créditos ([epilogo.md](epilogo.md)) | Rama `polish12` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0144) |
| Arnés: la pantalla de victoria se enseña el turno en que sale (título, mensaje, cifras, «Continue»), y después una línea; un grupo de 16 o menos de lo mismo lista cada posición; el mismo edificio con el ratón dos veces en un turno sale una vez y después solo lo que cambió; el dibujo sin ventana del mapa (`--map`) pinta las marcas y los rótulos del mapa | Rama `polish12` | [herramientas.md](herramientas.md) |
| **Apuesta (19 dic 2026, Claude, revisión de v0.14.4):** la marca de un sitio de placas que el jugador borra del mapa no vuelve (cuenta como sitio visto); antes el mod la volvía a poner cada 10 s. Arnés: el segundo `hover` del mismo edificio en un turno dice también si cambió su primera línea (orientación o estado), como «now: …» | Rama `polish12` | [records-impl.md](records-impl.md#al-destaparse), [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.14.3)

Todas de Claude, con las decisiones de diseño delegadas por Jorge, tras la undécima ronda de partidas a ciegas (un veterano desde el mando del horno, capítulo `act4-control`, v0.14.1: 14 de 14 metas, «Finish the work», Nauvis a las 3:08:45, diversión 7/10). Rama `polish11`. (La 0.14.2 era la de los letreros del mapa, rama `maptext`; llegaron encima de esta como 0.14.5.)

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (19 dic 2026, Claude):** la decisión del horno abre la oficina de dibujo de la vieja plataforma (un laboratorio sin corriente, como las de los pueblos) con la patente «Company rocket fuel»: 50 unidades de roja y verde, 15 s, solo la receta del combustible de cohete. Las metas dicen antes de la decisión que la habrá y después dónde está. Rocket fuel del juego base sigue valiendo. Sustituye a «Rocket fuel a precio del juego base, anunciado» (v0.14.1). Descartado: abaratar Rocket fuel del juego base en el mod (cambia el árbol de todo el que use el mod); que la Compañía mande paquetes azules (sigue pidiendo 300 × 45 s de laboratorio) | Rama `polish11` | [acto4.md](acto4.md#tras-la-undécima-ronda-v0143) |
| **Apuesta (19 dic 2026, Claude):** la corriente propia de la plataforma (2 MW) se queda como está, conectable: con la patente en una oficina sin corriente ya no compensa usarla para laboratorios, y es la corriente de la Compañía que vuelve con la decisión. Descartado: aislar su red | Rama `polish11` | [acto4.md](acto4.md#tras-la-undécima-ronda-v0143) |
| **Apuesta (19 dic 2026, Claude):** ninguna pregunta de Morwen se decide por silencio antes de llevar un minuto abierta (`ask.ready`, las seis); la 6 tampoco al pasar el ratón por un propulsor nada más oír E5. m36 y m37 pasan a urgentes (responden a lo que el jugador acaba de hacer) y m36 se descarta si el horno ya despertó | Rama `polish11` | [acto4.md](acto4.md#el-libro-de-cuentas-y-la-pregunta-4), [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0143) |
| **Apuesta (19 dic 2026, Claude):** e9q («You never said much») cuenta solo las preguntas que la radio llegó a hacer. *Completada en v0.14.4: con la 5 y la 6 contestadas, e9r* | Rama `polish11` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0143) |
| **Apuesta (19 dic 2026, Claude):** antes de subir, `ep-rocket` dice qué llevar sin nombrar la máquina del hueco: «a machine of the Company's, a 3 × 3 one that works with fluids», que la estación tiene agua, mineral y corriente para ella, y que el viaje tiene vuelta («Drop to a planet» y los cohetes que guarda la plataforma). La regla de no nombrar la pieza ni la máquina sigue (acto4.md, v0.14.1); decir «lo que hace una planta química» se descartó por nombrarla | Rama `polish11` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0143) |
| **Apuesta (19 dic 2026, Claude):** un solo reloj: la victoria (placa, chat, Ledger, viñeta) usa el del mapa (`game.tick`), como el chat y los récords. Sustituye a `game.ticks_played` (v0.13.1) | Rama `polish11` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0143) |
| **Apuesta (19 dic 2026, Claude):** E7f dice «A hundred and seventy tiles to go» (decía «Eleven hundred tiles», el tamaño de toda la estación) | Rama `polish11` | [radio-guion.md](radio-guion.md) |
| **Apuesta (19 dic 2026, Claude):** las metas opcionales del acto III que esperan a que crezca un pueblo siguen sin contar con «Finish the work» (revisión de v0.12.2), y la ventana lo dice con una línea en vez de quitarlas sin más. Las placas destapadas dicen cuál de su cadena son (marca del año, mejor año, último pedido) | Rama `polish11` | [acto4.md](acto4.md#tras-la-undécima-ronda-v0143) |
| Arnés: mientras el personaje va en una cápsula de carga, todo menos mirar, esperar, los botones y la investigación espera a que aterrice y lo dice; una pregunta de Morwen para el turno; `build` acepta `recipe` y gira la máquina a su `dir` (sin receta, dice que no gira) | Rama `polish11` | [herramientas.md](herramientas.md) |
| **Apuesta (19 dic 2026, Claude, revisión de v0.14.3):** la oficina de dibujo de la plataforma nunca se pone encima de lo que el jugador haya construido: sin sitio libre a 10 casillas de la casa del combustible no hay oficina (la patente sigue abierta y cualquier laboratorio del jugador sirve). En una partida ya removida, el letrero del hueco pasa a nombrar la patente | Rama `polish11` | [acto4.md](acto4.md#tras-la-undécima-ronda-v0143) |
| Arnés (revisión de v0.14.3): a bordo de una plataforma `walk` mueve la vista derecha al sitio y lo dice (el personaje espera en el centro); antes la vista se iba al vacío aun con la cápsula en el suelo | Rama `polish11` | [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.14.1)

Todas de Claude, con las decisiones de diseño delegadas por Jorge, tras la décima ronda de partidas a ciegas (un veterano desde la puerta de Number One, v0.14.0: 11 de 14 metas, atascado a bordo de Upcast con «Finish the work», diversión 6/10). Rama `polish10`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta (19 dic 2026, Claude):** con «Finish the work» la vieja plataforma sube el cimiento del plano en cohetes de la propia Compañía, 50 baldosas cada 2 min desde que el plano sale (el primero al minuto), hasta que lo puesto y lo que hay en el centro lo cubren, sin nadie abajo: el acero del horno va a la estación. Los 12 paneles y las 4 torretas siguen siendo del jugador. El plano no se abarata (170 baldosas). Descartado: abaratar el plano; que los cohetes dependan de que la línea del horno siga andando | Rama `polish10` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0141) |
| **Apuesta (19 dic 2026, Claude):** antes del lanzamiento, las metas `ep-fuel` y `ep-rocket` dicen qué pide el plano con «Finish the work» (baldosas, paneles, torretas) y que el cimiento lo sube la Compañía | Rama `polish10` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0141) |
| **Apuesta (19 dic 2026, Claude):** bajar de Upcast es el «Drop to a planet» del propio juego; la meta del plano lo dice, y en el Valle la cápsula del jugador baja junto a la vieja plataforma de lanzamiento (el juego la dejaba a unas 250 casillas, entre árboles). La plataforma rellena sus tolvas, su tanque y su depósito tras cada lanzamiento hasta 6 cohetes con los dos finales (antes, las tolvas y solo con «Finish the work»), para que siempre haya un cohete de vuelta | Rama `polish10` | [acto4.md](acto4.md#tras-la-décima-ronda-v0141), [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0141) |
| **Apuesta (19 dic 2026, Claude):** al morir, una línea en el chat con qué mató al jugador (un tren, por su nombre) y dónde ([gps]), y una chincheta con calavera en el cadáver, una por cadáver (una segunda muerte no le quita la suya al primero), que se quita cuando el cadáver se vacía o desaparece | Rama `polish10` | [prototipo.md](prototipo.md#muerte) |
| **Apuesta (19 dic 2026, Claude):** la cadena de Rocket fuel sale en las metas desde la de la línea del horno (`a4-wake`, `a4-control`, `ep-pad`), con «Ahead: the Company's old launch pad… will want rocket fuel». Su coste no cambia (300 × 45 s del juego base). Descartado: abaratarla en el mod. *Sustituida en v0.14.3 por la patente de la Compañía en la oficina de dibujo de la plataforma* | Rama `polish10` | [acto4.md](acto4.md#tras-la-décima-ronda-v0141) |
| **Apuesta (19 dic 2026, Claude):** la regla de no nombrar la pieza del hueco se mantiene, también la máquina; lo que se iguala es el producto: el hueco del combustible y el del oxidante dicen qué salía («[item=rocket-fuel] rocket fuel», «[fluid=thruster-oxidizer] thruster oxidizer»), como el de la escoria dice «stone». La máquina que lo hace la enseña la receta en el juego | Rama `polish10` | [acto4.md](acto4.md#tras-la-décima-ronda-v0141) |
| **Apuesta (19 dic 2026, Claude):** la Confianza de las cuentas de Marrow Bank cuenta para las obras: el tablón la enseña junto al precio y, al pedir la obra, se salda sin su bonificación. El 5.999 de 6.000 no era redondeo | Rama `polish10` | [pueblos.md](pueblos.md) |
| **Apuesta (19 dic 2026, Claude):** la parada «Number One» se queda en x = 2437 y el ratón sobre las tolvas y la meta `a4-supply` dicen cómo aparcar: el segundo vagón (locomotora y dos vagones) queda junto a las dos tolvas. Descartado: mover la parada para que fuera el primero (paradas de 2 en 2 y vagones de 7 en 7: el primero nunca llega a las dos tolvas) | Rama `polish10` | [acto4.md](acto4.md#tras-la-décima-ronda-v0141) |
| **Apuesta (19 dic 2026, Claude):** Halfway Loop no cambia (pasa en los dos sentidos); el capítulo `act4` del arnés sigue sin tender las uniones del acto III y su primera pantalla lo dice | Rama `polish10` | [herramientas.md](herramientas.md) |
| **Apuesta (19 dic 2026, Claude):** sin cambio en Ebbwater y Thornfell: sus almacenes ya dicen qué piden, y Thornfell vacío es su historia hasta la calzada | Rama `polish10` | [pueblos.md](pueblos.md) |
| **Apuesta (19 dic 2026, Claude, revisión de v0.14.1):** abajo en el Valle con el plano de «Finish the work» abierto, la meta `ep-finish` cambia la línea de bajar por la de subir («Back up to Upcast: the old launch pad's rocket…») y la flecha señala el silo; y una partida de 0.14.0 que ya estaba con el plano oye una vez el plan de los cohetes de suministro | Rama `polish10` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0141) |
| Arnés: `land` (bajar de la plataforma), la muerte para el turno y se ve, cadáveres en pantalla, `drive` dice qué es delante, picar un cofre que no cabe, tope de tiempo por paseo, la casilla bajo un vehículo, la plataforma más rápida | Rama `polish10` | [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.14.0)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 15 del orden de construcción de [prototipo.md](prototipo.md), el arco entero en `e2e_playthrough` y `e2e_soak`. Rama `act4`. Jorge dijo en el chat que no hace falta la repetición (la grabación con el sistema de repeticiones de Factorio), y no se hizo.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** con «Give it to the villages», si las tres escotillas del centro de mando están ocupadas, la cápsula de un pueblo se acepta y espera escotilla con sus dos piezas apartadas («Waiting for a hatch»); baja sola en cuanto llega otra, la más antigua primero | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0140) |
| **Apuesta:** `e2e_playthrough` juega el arco dos veces, una por final, en dos escenarios del mod de pruebas con el mismo mapa (`playthrough` y `playthrough-villages`), en vez de una partida que se bifurque en la decisión (una prueba con `--test-scenario` no puede guardar y cargar) | Rama `act4` | [herramientas.md](herramientas.md) |
| **Apuesta:** `e2e_soak` pide 2.000 UPS (antes 120) con todo el arco despierto y en el escenario real | Rama `act4` | [herramientas.md](herramientas.md) |
| **Apuesta:** la migración se prueba con partidas de verdad de 0.10.0, 0.11.2 y 0.12.1, jugadas y guardadas con el mod de entonces sacado de git (`e2e_migrate`) | Rama `act4` | [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.13.1)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 14 del orden de construcción de [prototipo.md](prototipo.md), los dos finales en órbita, el vuelo, la victoria y las postales. Rama `act4`. Jorge decidió en el chat que no hace falta la grabación de la partida (la repetición).

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** el agua y la mena de la Compañía en Upcast se rellenan hasta Nauvis (no solo hasta despertar), porque sigue sin cinta de la trituradora | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** el plano de la Compañía con 12 paneles en dos columnas por ala (±21,5 y ±24,5) y 4 torretas en (±25, ±3); los armazones de ala en x = ±13 y ±18 (las posiciones del plano se pisaban) | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** la Compañía tiene las 4 torretas de su plano con cargadores hasta Nauvis, como las rompe-rocas: las puntas de las alas quedan fuera de su alcance | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** con «Give it to the villages», tantas cápsulas como pueblos con gente (hasta 5), en el orden que quiera el jugador; la de Morwen baja sola tras la última | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** una partida sin final (e1s) va por los pueblos en órbita | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** antes de acabar, Upcast en pausa y, si el horario ya la sacó, de vuelta en la órbita del Valle | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** la pantalla de victoria 3 s después de E9; los armazones se pueden desmontar tras la victoria en los dos finales | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** las postales con imagen en la ventana de la radio, compuestas de capturas del juego por `tools/factorio/postcards.py` | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** Nauvis tranquilo y sin enemigos desde `epilogue.start`; los planetas nuevos nacen tranquilos | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** la ruta del Valle a Nauvis de 6.000 km, rocas medianas solo a mitad de camino y a la mitad del pico de Nauvis–Vulcano (en la revisión, una de cada cuatro pruebas perdió un panel del plano por el camino; a un cuarto del pico hubo vuelos sin una roca para las rompe-rocas, así que se queda en la mitad y las pruebas admiten perder un panel o una torreta) | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |
| **Apuesta:** capítulo `epilogue` del arnés (sobre los actos III y IV del guion, Upcast despierta con su planta de oxidante en el hueco, el cohete listo y las piezas del plano en los bolsillos) | Rama `act4` | [herramientas.md](herramientas.md) |
| **Apuesta (revisión de v0.13.1):** al llegar a Nauvis, una pregunta de Morwen aún abierta (o una reacción pendiente de otro acto) se cierra sin reacción y sin la línea «You didn't answer Morwen…», porque la radio ya solo dice postales; para e9q cuenta como silencio | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0131) |

## 19 dic 2026 (apuestas delegadas, v0.13.0)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 13 del orden de construcción de [prototipo.md](prototipo.md), la vieja plataforma de lanzamiento y el paso a Upcast. Rama `act4`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** el epílogo solo existe con Space Age; sin él la plataforma no se construye, sus metas cuentan como hechas y el acto acaba en la decisión | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130) |
| **Apuesta:** la plataforma lleva su propia corriente de la Compañía (2 MW, sin combustible), encendida desde la decisión, para que la máquina del hueco no pida tender corriente detrás de la casa del horno | Rama `act4` | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta:** el silo hace sus piezas con una copia oculta de la receta, activada por el escenario: el cohete de la Compañía no espera a la llave Rocket silo | Rama `act4` | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta:** la plataforma despierta con un minuto de la máquina del hueco trabajando y su combustible llegando (a la tolva, o una pieza de cohete en los últimos 30 s) | Rama `act4` | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta:** E2 y xE2 a los 10 y 20 min de atasco (no 20 y 40), como el resto del juego desde v0.12.0 | Rama `act4` | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta:** `/toc-board` en todos los escenarios, para subir si montar con Intro no lleva al jugador; la meta lo nombra a los 10 s junto al cohete listo | Rama `act4` | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta:** E3 en `on_rocket_launch_ordered` con un jugador o un pasajero en la cápsula; E6 la primera vez que se pasa el ratón por un propulsor tras E5, o a los 3 min | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130) |
| **Apuesta:** e1s, una E1 para la partida vieja sin horno («Number One's done with, one way or another.») | Rama `act4` | [radio-guion.md](radio-guion.md) |
| **Apuesta:** Upcast con 930 baldosas y sin cinta de la trituradora, rompe-rocas ni armazones de ala hasta el tramo 14; la tolva de mena se sigue rellenando hasta entonces | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130) |
| **Apuesta:** la meta del oxidante dice que en una plataforma el centro de mando construye con lo que tiene dentro, y a los 5 min de E6 señala el hueco; sin la línea de pedir cosas desde el centro de mando | Rama `act4` | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130) |
| **Apuesta:** las metas del epílogo siguen en el capítulo del acto IV (cinco más tras `a4-control`), con flecha y marca en la superficie de Upcast | Rama `act4` | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta:** `setup` del acto IV versión 3 construye la plataforma salvo con cosas del jugador en su caja, y el del epílogo arranca el epílogo en las partidas decididas con 0.12.2 | Rama `act4` | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta (revisión):** un cohete que sube vacío antes de que nadie haya subido se rellena con los dos finales | Rama `act4`, revisión de v0.13.0 | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta (revisión):** sin plataforma (sin Space Age, o una partida vieja con cosas del jugador en su caja) no hay epílogo, sus metas no salen en la lista y la ventana acaba diciendo que lo de después necesita Space Age | Rama `act4`, revisión de v0.13.0 | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta (revisión):** la meta de subir avisa de que se sube con lo que se lleva encima, sin decir qué | Rama `act4`, revisión de v0.13.0 | [acto4.md](acto4.md#la-última-ruina-en-el-juego-v0130) |
| **Apuesta (revisión):** la llegada a Upcast es la del personaje (`physical_surface`), no la vista remota; el recolector con su fila delantera sobre el vacío | Rama `act4`, revisión de v0.13.0 | [epilogo-impl.md](epilogo-impl.md#en-el-juego-v0130) |
| **Apuesta (revisión):** capítulo `act4-pad` del arnés y `ride` sobre un silo con el cohete listo | Rama `act4`, revisión de v0.13.0 | [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.12.2)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 12 del orden de construcción de [prototipo.md](prototipo.md), la decisión del acto IV.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** la ventana del mando se abre sola a 8 casillas con el horno encendido, como el tablón de obras, y m42 llega la primera vez que alguien está ahí; el mando dice «Cold», «Lit» o lo decidido al pasar el ratón | Rama `act4` | [acto4.md](acto4.md#la-decisión-en-el-juego-v0122) |
| **Apuesta:** la ventana dice más que el plan: con «Finish the work» los pueblos siguen pidiendo y pagando Confianza; con «Give it to the villages», los 500 de Confianza del que está en la última etapa y que el horno de coque, el convertidor y el molino se quedan; y en los dos, que vuelve la llave Quality module | Rama `act4` | [acto4.md](acto4.md#la-decisión-en-el-juego-v0122) |
| **Apuesta:** con «Give it to the villages» solo suben los pueblos con gente; uno vacío (Thornfell antes de su calzada) se queda como está. Quedan escombros y la escoria del horno en el suelo; las lámparas del horno y las estufas pasan a rojo y el mando dice «Out» | Rama `act4` | [acto4.md](acto4.md#la-decisión-en-el-juego-v0122), [pueblos.md](pueblos.md) |
| **Apuesta:** la decisión no encola E1 (e1f/e1v) hasta que exista la plataforma (tramo 13), porque E1 la nombra; la partida guarda `ending` para que el tramo 13 arranque el epílogo al cargar | Rama `act4` | [acto4.md](acto4.md#la-decisión-en-el-juego-v0122), [epilogo-impl.md](epilogo-impl.md) |
| **Apuesta:** español de m42 y m43a/b/c y de las respuestas de la pregunta 5 («Todo.», «Nada. Era un trabajo.») | Rama `act4` | [radio-guion.md](radio-guion.md) |
| **Apuesta (revisión):** con «Finish the work», las metas opcionales del acto III que piden que crezca un pueblo dejan de contar en «Act III: N optional goals still open (they tick off here too).», porque ya no se pueden cumplir; una partida vieja sin horno (`skipped`) recibe al abrirse la puerta la llave Quality module y las placas de la decisión, sin decisión; la línea de la meta mientras Morwen pregunta dice que hay que contestarle o callar | Rama `act4` | [acto4.md](acto4.md#la-decisión-en-el-juego-v0122) |
| Pruebas a ciegas de la decisión: capítulo `act4-control` del arnés (el horno encendido con `furnace.force_wake`, atajo declarado) | Rama `act4` | [herramientas.md](herramientas.md) |
| Depuración: `/toc-decide finish|villages`; pruebas: la decisión en `e2e_act4` (dos copias, una por final) y en `e2e_playthrough` («Finish the work» con la ventana de verdad) | Rama `act4` | [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.12.1)

De Claude, al juntar `polish9` (v0.11.3) con `act4` (v0.12.0).

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** la regla de orden de la novena ronda vale también en el capítulo del acto IV: la meta obligatoria del acto IV va primero y las opcionales del acto III que queden abiertas salen en una línea debajo; sin «Next goal >», porque cada meta del acto IV pide la anterior. La meta de los apartaderos enseña la cadena de investigación que le falta, como la de los pozos | Rama `act4` | [acto4.md](acto4.md), [prototipo.md](prototipo.md) |
| Arnés: el capítulo `act4` parte de la base del acto III de `polish9` (ciencia roja y verde automática y mena) y solo le añade la ciencia azul | Rama `act4` | [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.12.0)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 11 del orden de construcción de [prototipo.md](prototipo.md), el recinto y el horno del acto IV.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** la línea del horno en una sola fila entre la vía y la casa del horno, con un horno de coque y un convertidor (no tres y dos); el coque a 5 de carbón lavado → 4 en 8 s, lo que come el horno; el script le pone coque al horno de coque | Rama `act4` | [acto4.md](acto4.md#el-recinto-y-el-horno-en-el-juego-v0120) |
| **Apuesta:** los apartaderos (vía, explanada y parada) se ponen al abrirse la puerta; la parada se llama «Number One», el nombre de la obra, igual en los dos idiomas, porque el nombre de una parada no se traduce | Rama `act4` | [acto4.md](acto4.md#el-recinto-y-el-horno-en-el-juego-v0120) |
| **Apuesta:** una estación también cuenta como trabajando si espera con la salida llena después de haber trabajado (va por delante del horno); el horno alto, no: eso es el atasco | Rama `act4` | [acto4.md](acto4.md#el-recinto-y-el-horno-en-el-juego-v0120) |
| **Apuesta:** el reloj de atasco arranca con 2 de escoria en la salida llena (no 10: la salida se llena con 6); m40 y m41 a los 10 y 20 min, como las demás pistas | Rama `act4` | [acto4.md](acto4.md#pistas) |
| **Apuesta:** un cofre u otra máquina en el hueco se lleva la escoria y quita el atasco, pero no enciende la lámpara del hueco ni despierta el horno; el insertador del hueco espera a que haya algo puesto | Rama `act4` | [acto4.md](acto4.md#el-recinto-y-el-horno-en-el-juego-v0120) |
| **Apuesta:** la calzada de Number One cuesta 6.000 de Confianza (antes 2.500): con seis pueblos 2.500 se juntaba sin notarlo | Rama `act4` | [acto4.md](acto4.md#obra-de-confianza-la-calzada-de-number-one), [pueblos.md](pueblos.md) |
| **Apuesta:** partidas viejas: el recinto no se construye si el jugador tiene algo suyo dentro de la tapia; entonces el horno cuenta como despierto al abrirse la puerta | Rama `act4` | [acto4.md](acto4.md#el-recinto-y-el-horno-en-el-juego-v0120) |
| **Apuesta:** la meta `a4-supply` marca la parada, los campos de hierro del acto II y el pozo de gas de Ebbwater, y lista Fluid wagon y Number One drawings; `a4-wake` dice los segundos seguidos y las recetas del horno | Rama `act4` | [acto4.md](acto4.md#el-recinto-y-el-horno-en-el-juego-v0120) |
| **Apuesta (revisión):** las tolvas de la Compañía llevan su objeto dibujado en la tapa y lo dicen al pasar el ratón; un fantasma, un cadáver o una cinta en el hueco no cuentan como algo puesto | Rama `act4` | [acto4.md](acto4.md#el-recinto-y-el-horno-en-el-juego-v0120) |
| Arnés: capítulo `act4` (el acto III hecho por guion, campos solares del jugador para la bomba de crudo y el craqueo, ciencia roja, verde y azul junto a la Cápsula, el jugador a la puerta); en `e2e_playthrough`, el gas del tanque del horno como segundo atajo declarado | Rama `act4` | [herramientas.md](herramientas.md) |

## 19 dic 2026 (apuestas delegadas, v0.11.3)

Todas de Claude, con las decisiones de diseño delegadas por Jorge, tras la novena ronda de partidas a ciegas (un veterano desde el inicio del capítulo del acto III, v0.11.2: 5 de 10 metas en unos 70 min, diversión 6/10). Rama `polish9`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** la patente Marsh wells (pozos de Ebbwater) trae el craqueo de petróleo ligero de la Compañía; el muelle de Saint Orrin se despierta con Oil processing y la patente, sin Advanced oil processing (que sigue valiendo). La meta lo dice antes y la de los pozos enseña la cadena de investigación. Descartado: oficina de dibujo que abarate la escalada, receta barata sin historia | Rama `polish9` | [acto3.md](acto3.md#tras-la-novena-ronda-v0113) |
| **Apuesta:** al despertar Halfway Loop, cada señal fija de un sentido de sus extremos recibe otra para el sentido contrario: el viaducto va en los dos sentidos. Descartado: explicarlo con texto | Rama `polish9` | [acto3.md](acto3.md#tras-la-novena-ronda-v0113) |
| **Apuesta:** la prueba de Halfway Loop pide 3 cruces este-oeste en la vía doble; las palancas llevan su número en el suelo y la caseta dice dónde están; las señales fijas no cuentan nunca | Rama `polish9` | [ruinas-senales.md](ruinas-senales.md) |
| **Apuesta:** una meta opcional no ocupa la ventana mientras haya una obligatoria abierta; botón «Next goal >» para ver otra meta abierta | Rama `polish9` | [acto3.md](acto3.md#tras-la-novena-ronda-v0113) |
| **Apuesta:** Ebbwater desde la etapa 3 a 20/min y 1,5 de Confianza (como el carbón); calzada de Thornfell a 6.000; la calzada de Number One, por revisar con el acto IV (revisada: 6.000 desde v0.12.0, se queda al juntar en v0.12.1) | Rama `polish9` | [pueblos.md](pueblos.md#tras-la-novena-ronda-ebbwater-y-la-calzada-apuesta-19-dic-2026-claude-v0113) |
| **Apuesta:** aviso de laboratorios sin paquetes de ciencia en «Reminders» (2 min sin los paquetes, una vez, como mucho cada 10 min); la marca de la costa se quita al cruzar | Rama `polish9` | [prototipo.md](prototipo.md) |
| Arnés: base del capítulo del acto III con ciencia roja y verde automática y mena; paradas y señales con el giro pedido y el porqué de verdad; planificador con desvío desde o hasta el medio de una vía y aviso si no empalma; radio solo con lo nuevo; `e2e_harness` | Rama `polish9` | [herramientas.md](herramientas.md) |

## 18 dic 2026 (apuestas delegadas, v0.11.2)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 10 del orden de construcción de [prototipo.md](prototipo.md), el cierre del acto III.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** el cargadero sin cinta ni cargadores: el script pasa el mineral de las tolvas (2 × 1.000, solo hierro) al carbonero o al mar, 8 por segundo | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** el carbonero atraca y zarpa con lo que leen los cables el segundo anterior, no zarpa al llenarse, y no se tira nada mientras está atracado | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** el cable del reloj va por 21 postes bloqueados menos el último: se arregla quitando ese poste y cableando el mareógrafo a la volcadora | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** m33 y m34 a los 10 y 20 min (no 20 y 40), contando desde encontrar el cargadero o desde el muelle de Saint Orrin despierto, con circuitos investigados y Halfway Loop despierta | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** la vía de la Compañía por la barra en x = 2091, de y 647 a 845, sobre terraplén; el jugador la une a Halfway Loop | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** la tapia, el postigo y la puerta del acto IV se construyen ya con el cierre del acto III; la puerta son 8 piezas de 1 × 1 y el cargadero la abre al despertar (m35 «The gate's open») | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** Thornfell con sus cuatro filas construidas y oscuras desde el principio, vacío hasta la calzada; carbón 20/min; crece tras 30 min seguidos con algo de todo en el almacén; una fila encendida por etapa | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** la calzada de Thornfell es una obra de `works.lua` que no se puede pedir hasta abrir la costa; las obras llevan su propia función de terreno | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** el acto III acaba con sus metas no opcionales; un minuto después la ventana pasa al acto IV con una sola meta, «Go into Number One Works», que dice que ahí acaba esta versión | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** `setup` versión 3 para partidas viejas: no se construye donde hay algo del jugador, y un cargadero no construido cuenta como despierto y da la llave | Rama `act3` | [acto3.md](acto3.md#el-cierre-en-el-juego-v0112) |
| **Apuesta:** al juntar `polish8` con `act3`, la etapa 4 sigue las cifras de la octava ronda: 60 de carbón y 40 ladrillos por minuto (no 90 y 60) y la Confianza de la etapa 3 por carbón, ladrillo, pan y conservas (la mitad); engranajes y motores pagan lo suyo. Los precios de las obras del acto III (calzada de Thornfell, 1.000) siguen por revisar | Rama `act3` | [pueblos.md](pueblos.md#etapa-4-y-los-pueblos-de-la-costa-apuesta-18-dic-2026-claude-v0110) |

## 18 dic 2026 (apuestas delegadas, v0.11.1)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 9 del orden de construcción de [prototipo.md](prototipo.md), el petróleo del acto III.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** el alambique de Ebbwater y la refinería del muelle hacen copias ocultas de las recetas de petróleo, en una categoría solo suya: en 2.1 una máquina no hace una receta sin investigar | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** un anillo de tubo de la Compañía rodea el pozo vacío, para que la bomba del jugador conecte mire hacia donde mire; el alambique mira al sur y el gasómetro va pegado a su salida de gas | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** Ebbwater quema 10 de gas por segundo del gasómetro, dormido o despierto, para que el alambique nunca se pare por gasómetro lleno | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** los pozos despiertan con la ventana móvil de 60 s tal cual, aunque eso sean unos 50 s desde que se pone la bomba | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** el muelle con otras posiciones (refinería en (2130,5, 1046,5), hueco al norte del tanque de petróleo ligero con agua al lado y la conducción de gas encima), y el petrolero como un rectángulo con nombre en el atraque | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** huecos propios `toc-gap-well` y `toc-gap-quay`, con su descripción (qué entra y qué sale), en vez de `toc-gap-3x3` | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** xW2 ya no nombra la pieza («Put a fourth head back…» pasa a «The fourth footing in the reeds is still empty…») | Rama `act3` | [radio-guion.md](radio-guion.md#pistas-y-avisos-del-petróleo-apuesta-18-dic-2026-claude-v0111) |
| **Apuesta:** pistas de los pozos y del muelle con `lib.watch` y una investigación (`needs`): el reloj cuenta desde lo último de encontrar la ruina, tener la investigación y abrir el acto | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** Ebbwater pide combustible sólido en lugar de carbón en todas sus etapas (10/min, 30 desde la 3, 3 de Confianza), crece tras 300, y avisa una vez si se le deja carbón | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** tres metas nuevas del acto III (pozos, muelle y Ebbwater opcional), grises con «Needs research» y su icono; el empujón de los 8 min dice que lo que falta es el sitio marcado | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta:** `setup` versión 2 pone los pozos, el muelle y Ebbwater en partidas de v0.11.0, salvo donde el jugador ya haya construido | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta (revisión):** una ruina del petróleo que no se construyó en una partida vieja cuenta como despierta al abrirse el acto III y da lo suyo (patente o llave Fluid wagon), para que la llave no quede cerrada para siempre | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |
| **Apuesta (revisión):** antes de abrirse el acto III los pozos y el muelle no despiertan ni enseñan la llave, aunque se resuelvan; cuentan al abrirse | Rama `act3` | [acto3.md](acto3.md#el-petróleo-en-el-juego-v0111) |

## 18 dic 2026 (apuestas delegadas, v0.11.0)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 8 del orden de construcción de [prototipo.md](prototipo.md), la entrada del acto III.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** el acto III se abre desde `act3.tick` en cuanto el pozo Maestro está despierto (también en partidas viejas) | Rama `act3` | [acto3.md](acto3.md#la-entrada-en-el-juego-v0110) |
| **Apuesta:** la vía del viaducto va en y = 853 de x 1641 a 1687 con un tope de muro en 1689; las vías que faltan (1689–1693) llegan al despertar Halfway Loop | Rama `act3` | [acto3.md](acto3.md#la-entrada-en-el-juego-v0110) |
| **Apuesta:** Halfway Loop se construye dormida (`held`) y el acto la suelta; su caseta lo dice al pasar el ratón | Rama `act3` | [acto3.md](acto3.md#la-entrada-en-el-juego-v0110), [ruinas-senales.md](ruinas-senales.md) |
| **Apuesta:** cifras de Halfway Loop acortada movidas una casilla para los centros impares (−161, 141, −89, ±181) y caseta al sur de la vía | Rama `act3` | [ruinas-senales.md](ruinas-senales.md) |
| **Apuesta:** xH1 y xH2 a los 10 y 20 min, como las demás pistas, y solo con la investigación de señales | Rama `act3` | [radio-guion.md](radio-guion.md) |
| **Apuesta:** etapa 4 tras 600 panes, solo con la costa abierta; sin cuarta fila de casas en los pueblos del acto II | Rama `act3` | [pueblos.md](pueblos.md) |
| **Apuesta:** la primera flota de Saint Orrin entra 30 min después de abrirse el acto; Marrow Bank paga cada 20 min desde entonces | Rama `act3` | [pueblos.md](pueblos.md) |
| **Apuesta:** el capítulo de metas del acto III (cruzar, Halfway Loop, un tren a Saint Orrin y dos opcionales) sale al acabar el acto II o mientras el jugador está en la costa; empujón a los 8 min que manda a la caseta, nunca a la señal | Rama `act3` | [acto3.md](acto3.md#la-entrada-en-el-juego-v0110) |
| **Apuesta:** cabecera «RELAY 7 · ● LIVE» con el punto en rojo y un icono provisional de la radio con un punto rojo | Rama `act3` | [acto3.md](acto3.md#la-entrada-en-el-juego-v0110) |

## 18 dic 2026 (apuestas delegadas, v0.10.2)

Todas de Claude, con las decisiones de diseño delegadas por Jorge: tramo 7 del orden de construcción de [prototipo.md](prototipo.md), el terreno de los actos III y IV.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** bordes del Valle x −2000 a 2880, y −1250 a 1350; el mapa de Factorio mide 5760 × 2700 y lo de fuera es vacío, para que los bordes oeste y norte no se muevan | Rama `act3` | [mapa.md](mapa.md#la-costa-de-los-actos-iii-y-iv-v0102) |
| **Apuesta:** la marisma de Ebbwater es tierra mojada con charcas (en 2.1 el agua poco profunda y el barro no admiten bombas de crudo), con los 11 pozos de crudo en el horneado | Rama `act3` | [acto3.md](acto3.md#terreno-en-el-juego-v0102) |
| **Apuesta:** el estuario entero no admite relleno ni pilares (agua que se ve igual, `toc-company-water`); solo se cruza por el viaducto | Rama `act3` | [acto3.md](acto3.md#terreno-en-el-juego-v0102) |
| **Apuesta:** la barra y las calzadas de Thornfell y de Number One son bajíos vadeables, para que todo se alcance a pie | Rama `act3` | [acto3.md](acto3.md#terreno-en-el-juego-v0102), [acto4.md](acto4.md#terreno-en-el-juego-v0102) |
| **Apuesta:** terreno ganado al mar bajo el cargadero, el muelle de Saint Orrin y el final de Halfway Loop; el atraque del cargadero se draga | Rama `act3` | [acto3.md](acto3.md#terreno-en-el-juego-v0102) |
| **Apuesta:** cambios de sitio al medir las casillas: apeadero de Marrow Bank en (1638, 866), crudo de la orilla en (1962, 836) y (1996, 834), recinto de Thornfell x 2204–2256, y 1150–1212 | Rama `act3` | [acto3.md](acto3.md#terreno-en-el-juego-v0102) |
| **Apuesta:** el plano del Valle llega a la costa sin nombres nuevos; los nombres llegan con cada acto | Rama `act3` | [mapa.md](mapa.md#barrera-plano-del-valle-y-revelado-pr-30-v090) |
| **Apuesta:** las partidas viejas reciben la costa al actualizar, solo en los chunks donde el jugador no ha construido | Rama `act3` | [mapa.md](mapa.md#la-costa-de-los-actos-iii-y-iv-v0102) |

## 18 dic 2026 (apuestas delegadas, v0.10.1)

Todas de Claude, con las decisiones de diseño delegadas por Jorge, tras la octava ronda de partidas a ciegas (un veterano en v0.10.0). Rama `polish8`.

| Decisión | Dónde | Página |
| --- | --- | --- |
| **Apuesta:** aviso de corriente en «Reminders»: calderas sin combustible o agua, motores de vapor sin vapor, 3 o más máquinas cortas de corriente; una vez por caída, con dónde | Rama `polish8` | [prototipo.md](prototipo.md) |
| **Apuesta:** una pregunta de Morwen abre la radio delante, lo dice en el chat y deja pulsado el botón de la radio; con la radio cerrada un minuto, se abre otra vez una vez; decidida por silencio, una nota lo dice | Rama `polish8` | [radio-guion.md](radio-guion.md) |
| **Apuesta:** las líneas «mientras tanto» de las metas de carbón y ladrillos dicen solo lo que falta | Rama `polish8` | [prototipo.md](prototipo.md) |
| **Apuesta:** etapa 3 a 60 de carbón y 40 ladrillos por minuto (eran 90 y 60), y el almacén dice lo que gastará la etapa siguiente antes de llegar | Rama `polish8` | [pueblos.md](pueblos.md) |
| **Apuesta:** la etapa 3 paga media Confianza por unidad; el puente de Emsbach cuesta 4.000; revisar los precios de las obras de los actos III y IV | Rama `polish8` | [pueblos.md](pueblos.md) |
| **Apuesta:** oficina de dibujo de cada pueblo (laboratorio sin corriente junto al almacén) desde la etapa 2; patentes a 50 unidades de 15 s. Descartado: paquetes de ciencia a cambio de Confianza | Rama `polish8` | [pueblos.md](pueblos.md), [arbol.md](arbol.md) |
| **Apuesta:** los sitios que nombra la radio (Hollow Cross, Tallyman's, el pozo Maestro, la costa) llevan marca en el mapa la primera vez | Rama `polish8` | [radio.md](radio.md) |
| Arnés: `craft` con `"front": true`, libro de cuentas en texto, quién encierra al jugador, otro combustible en la ranura, inicio por capítulos (`play new NOMBRE --chapter act3`) | Rama `polish8` | [herramientas.md](herramientas.md) |

## Sin confirmar que conviene llevar a Jorge

- Cargo Ships solo en nuestro escenario (20 dic, v0.15.3, Claude): el bloqueo de `water_transport` en la partida y el arreglo único de las partidas de otros modos ([mods-prueba.md](mods-prueba.md#con-cargo-ships)).
- Publicar en el portal (20 dic, Claude): MIT, categoría `scenarios`, etiqueta `trains`, y cómo cuenta la ficha el arte (siete sprites repintados con IA sobre maquetas propias; el encargo decía «sin imágenes de IA») ([publicar.md](publicar.md#decisiones)). Nada subido aún.
- La primera versión publicable (20 dic, v0.15.0, Claude): un solo escenario para el jugador, `act-1-debug` fuera del mod, las órdenes de teletransporte y estado solo en pruebas, el aviso en el modo libre y la imagen del escenario y la miniatura nuevas ([prototipo.md](prototipo.md#cómo-se-juega)).
- Publicar el kit de marketing en redes, y si los posts cuentan cómo está hecho (con Claude Code): es de Jorge; el portal ya tiene su ficha y sus herramientas ([publicar.md](publicar.md)) ([marketing/README.md](../marketing/README.md)). Los textos de `marketing/es/` están al día (v0.14.6) y no se ha publicado nada.
- El pantalán del petrolero en Saint Orrin y su tubo enterrado (20 dic, v0.14.10, Claude) ([acto3.md](acto3.md#el-pantalán-del-petrolero-v01410)).
- Los barcos de la quinta pasada (19 dic, v0.14.7, Claude): mejorar los nuestros en vez de usar Cargo Ships, el carbonero de 10 casillas de manga y `water_transport` apagada hasta el acto III con Cargo Ships instalado ([arte.md](arte.md#barcos-quinta-pasada-v0147-19-dic-2026-claude)).

El resto de lo que había aquí (las ruinas de señales 3 y 4, los detalles del acto II, los mensajes de radio fuera del guion, la guía de inicio, lo de las rondas de partidas a ciegas, el petróleo, el cierre del acto III y la decisión del acto IV) lo decidió Claude el 19 dic 2026, porque Jorge lo delegó: ver [19 dic 2026 (castellano y decisiones abiertas)](#19-dic-2026-castellano-y-decisiones-abiertas-v0146). Hollow Cross sin Space Age (si el mod pedía Space Age o la ruina tenía otro trazado) lo decidió Claude el 20 dic 2026: ver [20 dic 2026 (sin Space Age)](#20-dic-2026-apuestas-delegadas-v0149-sin-space-age).
