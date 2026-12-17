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
| Sprites con piezas propias sobre bases de Factorio; nada de piezas vainilla ni isométrico por IA | Hilo de sprites | [arte.md](arte.md) |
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
| Menos escenarios: solo la partida y el de pruebas; los de pruebas automáticas, en un mod aparte | Hilo | [prototipo.md](prototipo.md) |
| Área «árbol tecnológico» cerrada: todas las apuestas («Lo veo bien») | Hilo | [arbol.md](arbol.md) |
| Mods externos: «solo el pack ligero» (flib obligatoria; Informatron y Better Victory Screen opcionales); sin Alien Biomes | Tarjeta | [mods.md](mods.md) |
| Documentar todo el diseño en `docs/` del repo | Hilo | [README.md](README.md) |
| La Confianza se gasta en un tablón de obras con botón junto a cada obra rota (primera: el puente de Emsbach) | Tarjeta | [pueblos.md](pueblos.md) |

## 17 dic 2026 (apuestas delegadas)

Jorge delegó en Claude el diseño de los actos III y IV, los récords y el epílogo («I trust your design decisions»). Por eso estas líneas, aunque son apuestas, van aquí: son el registro de lo que se decidió en su nombre. Todas son **Apuesta (17 dic 2026, Claude)**; cualquiera se puede devolver.

| Apuesta | Dónde | Página |
| --- | --- | --- |
| Saltmouth es la península al este de Emsbach; se entra por el viaducto del estuario (y = 856), que restaura el pozo Maestro con `act3.open()` | Hilo de diseño | [acto3.md](acto3.md) |
| Acto III en cuatro ruinas, en este orden: Halfway Loop (vía única de la costa), pozos de Ebbwater (cuarta bomba, Oil gathering), muelle de Saint Orrin (aceite ligero sin salida, Advanced oil processing), cargadero de mineral (mareógrafo en vez del reloj, y reserva de mineral) | Hilo de diseño + integración | [acto3.md](acto3.md) |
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
| Una sola vieja plataforma de lanzamiento: en (2420,5; 330,5), silo de Space Age a medio hacer (30/50), hueco = máquina del combustible de cohete; devuelve Rocket silo y el permiso de subir; se sube con el mecanismo vainilla | Integración de acto4 y epilogo-impl | [acto4.md](acto4.md), [epilogo-impl.md](epilogo-impl.md) |
| Récords: `record-list.lua` compartido; media de 10 min solo de la superficie del Valle; una placa cuenta desde que se destapa; recompensas con tecnologías ocultas `toc-record-*` y recetas `toc-grade-*` | Hilo de diseño | [records-impl.md](records-impl.md) |
| Placas: muro de Ermita Halt (hierro y cobre), Emsbach = mejor año del carbón en la báscula de Tallyman's; el mejor año del hierro (900/min, m39) pasa al acto IV; cada placa fuera de la caja de su ruina | Hilo de diseño + integración | [records-impl.md](records-impl.md) |
| The Company Ledger como ventana propia (botón en la radio, `/toc-ledger`, clic en una placa) | Hilo de diseño | [records-impl.md](records-impl.md) |
| Tallyman's Crossing en Emsbach, origen (1520, 900); el motor de señales solo seca, despeja y cuenta señales en pasillos `dry`; pistas xT1/xT2 | Hilo de diseño + integración | [records-impl.md](records-impl.md) |
| Epílogo: el Valle deja de ser planeta oculto; ruta Valle–Nauvis de 6.000 km; Upcast creada en la decisión, con un solo hueco (planta de oxidante) y la patente «Upcast propellant» al subir | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| «Finish the work»: el plano de la Compañía como fantasmas que se reponen, sin planos propios; «Give it to the villages»: 10 piezas de ala en cápsulas a los pueblos, Morwen baja la última | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| Victoria vainilla con cifras y «seguir jugando», sin créditos; tras ella la radio solo acepta las 3 postales | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| Reglas comunes para lo nuevo (de las partidas de prueba): placa de hueco `toc-gap-<an>x<al>` que se puede señalar; capítulos de metas con flecha y marca y su propio ajuste «Act goals»; lo que pide investigar lo dice en el sitio; empujón de la guía a los 8 min; el reloj de atasco solo corre cuando la ruina se puede resolver | Integración | [acto3.md](acto3.md), [acto4.md](acto4.md), [epilogo-impl.md](epilogo-impl.md) |
| Pistas de Upcast a los 10 y 20 min, no a los 20 y 40 | Hilo de diseño | [epilogo-impl.md](epilogo-impl.md) |
| Un solo horneado del mapa para los actos III y IV | Integración | [acto3.md](acto3.md), [acto4.md](acto4.md) |

## Sin confirmar que conviene llevar a Jorge

- Ruinas de señales 3 y 4 (Longwall Crossing, Halfway Loop): están en el mod como apuestas; Jorge no contestó sus preguntas ([ruinas-senales.md](ruinas-senales.md)).
- Detalles del acto II (sitio de Samar, Emsbach y Low Kessick, precio del puente, manías de los pueblos, receta del pan y las conservas, sitio de Grindle Row, cifras de carbón y ladrillo, preguntas como botones, pozo Maestro como acertijo de circuitos) ([prototipo.md](prototipo.md)).
- Mensajes de radio inventados fuera del guion: xL, xP, xS2–xS4 ([radio.md](radio.md)), y las pistas de atasco xP1–xP2 (casa de bombas) y xL1–xL2 (caleras), 16 dic ([radio-guion.md](radio-guion.md)); y que la primera pista de una ruina aún no encontrada la marque en el mapa ([prototipo.md](prototipo.md)); estanque junto a la Cápsula para la primera máquina de vapor ([mapa.md](mapa.md)).
- Mensajes nuevos de radio de las páginas del 17 dic: xW1, xW2, xW, xH1, xH2, xQ1, xQ2, xQ, xTh ([acto3.md](acto3.md)), xT1, xT2 ([records-impl.md](records-impl.md)), xN1 ([acto4.md](acto4.md)), xE2, xU1, xU2 ([epilogo-impl.md](epilogo-impl.md)); y el texto en español de m12, m23, m32 y m39.
- Guía de inicio (16 dic, a petición de Jorge tras jugar v0.9.4): los 8 pasos, sus textos, la flecha y la marca en el mapa, que vaya en ventana aparte de la radio y que se pueda quitar en ajustes ([prototipo.md](prototipo.md)).
