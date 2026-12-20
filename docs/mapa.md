# Mapa del Valle

El mapa ha pasado por tres versiones. Lo vigente es el **terreno de Nauvis con semilla 8960000** (16 dic 2026). Las zonas por acto, las ruinas, los pueblos y las menas del área «mapa» siguen valiendo; lo que cambió es el terreno (de río dibujado a islas y luego a Nauvis tal cual).

- Resumen original del área: [The Old Company — decisiones del mapa del Valle](https://claude.ai/artifact/NsQXnhp3Vy6PHHDg2cVYUr)
- Boceto: [The Old Company: boceto del mapa del Valle](https://claude.ai/artifact/Edoic9rox6ehaE2YyJegg8) (preguntas `mapa-*`)
- Plano del acto I: [The Old Company: plano del acto I](https://claude.ai/artifact/4NSHBRRJH5qP8oL6q29af2) (preguntas `plano-*`)
- Boceto de islas: [The Old Company: el Valle por islas](https://claude.ai/artifact/FZ9HoksS9rhtBQ8aXpzhPp) (ver [islas.md](islas.md))

## Terreno vigente: Nauvis, semilla 8960000

**Decidido (16 dic 2026, Jorge en tarjeta + «si, empieza»):** el Valle al estilo de Story Missions: terreno de Nauvis tal cual (sin anclas ni estrecho forzado), elegir una semilla, mover el plano (cápsula, ruinas, menas, vía vieja) encima, retocar a mano y guardar el mapa en el escenario. El mar hace de barrera hasta el plano inclinado. Pantalla de inicio con el mapa del Valle y sitios que se revelan cuando la radio los nombra.

**Decidido (16 dic 2026, Jorge en tarjeta):** semilla **8960000**, agua tamaño 2 / frecuencia 0,5.

- Ermita Head (acto I) en una tierra grande al oeste; Cwm Doran (acto II) en una isla alargada al este; el estrecho natural entre las dos mide unas 130 casillas.
- El plano se desplazó: acto I +440, +320; acto II +680, +120.
- Coordenadas actuales: Cápsula (−910, −310); Grindle Row (690, 8); origen de Hollow Cross (1070, 500); pozo Maestro (860, 390).
- La vía vieja cruza el estrecho sobre un bajío hasta que el plano inclinado lo restaura.
- El spawn de Nauvis no se mueve (moverlo movería el mapa).
- Sin expresiones de ruido propias: `terrain.lua` solo fija la semilla (`T.SEED = 8960000`) y los ajustes de agua.
- Hecho en el PR 25. Vistas: `art/screens/nauvis/valley-8960000.png` y `art/screens/valle-nauvis/`. Herramienta: `tools/factorio/nauvis_seeds.py` comprueba que todo lo construido queda en tierra.

Referencia: Story Missions (GreenFlag) usa el generador de Nauvis más retoques en el editor, guarda el mapa en el escenario (4–14 MB por nivel), cartografía solo ±25 casillas alrededor de cada objetivo, abre pasos con `set_tiles` y apaga relleno (landfill) y explosivos de acantilados.

![Plano del Valle, actos I y II](../art/docs/valle-plano.png)

_El Valle hoy: vista previa de Nauvis con semilla 8960000 y los sitios de los actos I y II sacados de `layout*.lua` (v0.10.0). Se rehace con `python3 art/docs/make.py`._

| <img src="../art/screens/valle-nauvis/doran.png" width="440" alt="Cwm Doran sobre Nauvis"> | <img src="../art/screens/valle-nauvis/estrecho.png" width="440" alt="Estrecho de Ermita"> |
|---|---|
| _Cwm Doran sobre Nauvis, todavía sin ruinas: costa y bosque (v0.8.0)_ | _El estrecho de Ermita con la calzada sumergida, el bajío por donde se cruza a pie (v0.8.0)_ |

### Barrera, plano del Valle y revelado (PR 30, v0.9.0)

**Decidido (16 dic 2026, Jorge en tarjeta del chat del proyecto):** seguir con el mar como barrera, la pantalla de inicio con el mapa del Valle y el mapa guardado en el escenario.

- **Barrera** (`scripts/lib.lua`, `lock_landfill`): la tecnología de relleno de agua está apagada (pero a la vista) hasta que despierta el plano inclinado (`scripts/incline.lua`), que también reconstruye la calzada. Antes de eso, el estrecho solo se cruza a pie por el bajío. El agua profunda (`toc-ermita-deep-water`) no admite pilares de vía elevada.
- **Plano del Valle** (`scripts/valley_map.lua`): se abre una vez al llegar y luego desde el botón «Mapa» de la radio o con `/toc-map`; se cierra con Esc. Hay una imagen por idioma, porque los nombres van escritos en ella: `graphics/gui/valley-map-{en,es}.png`. La dibuja `art/map/valley_map.py` a partir de la vista del mapa, las coordenadas de `layout*.lua` y los nombres de los archivos de idioma. Si cambia el mapa, el plano o un nombre, hay que volver a ejecutarlo.
  - **Apuesta (20 dic 2026, Claude, v0.15.2):** el plano cabe en la pantalla. Ocupa como mucho el 85 % del ancho y el 75 % del alto (en unidades de la interfaz: resolución entre escala), nunca más que sus 1720 × 848, y el texto de debajo se parte al ancho del plano. Al llegar se abre en cuanto el juego dice cómo es la pantalla (durante `on_player_created` dice siempre 1920 × 1080 al 100 %, y así se salía en el Mac de Jorge) o un segundo después, por encima de la radio y de la guía; si luego cambia la ventana o la escala, se ajusta otra vez. El dibujo sale en el idioma del jugador aunque el juego lo diga después de abrirse: `LuaPlayer.locale` vale `en` en `on_player_created` y el de verdad llega con `on_player_locale_changed`, que cambia el dibujo del plano abierto. Capturas en `art/screens/mapfit/`.
  - Desde v0.10.2 la vista sale del mapa guardado (`python3 -m tools.factorio.valley_preview` → `art/screens/nauvis/valley-8960000-coast.png`, con la marisma, los terrenos ganados al mar y los bajíos) y el plano llega hasta la costa de los actos III y IV: 1720 × 848 píxeles, x −1500 a 2800, y −820 a 1300. **Apuesta (18 dic 2026, Claude, tramo 7 de [prototipo.md](prototipo.md)):** la costa sale dibujada pero sin nombres; los nombres de Saltmouth, sus pueblos y Number One Works se escriben en el plano con su acto. Después hay que rehacer `tools/factorio/valley-map-caption.txt` (`python3 -m tools.factorio.valley_map_caption`), que ya describe la costa sin nombres.
- **Revelar sitios** (campo `reveal` en `scripts/radio-messages.lua`, `lib.reveal`): al empezar solo se ve el entorno de la Cápsula (±256 casillas). Cuando llega un mensaje, se cartografía el sitio que nombra:

| Mensaje | Sitio |
|---|---|
| m2 | lavadero |
| m7 | apeadero de Ermita |
| m13, m14 | plano inclinado (m13 también el estrecho) |
| m15 | estrecho y Grindle Row |
| xL / xP | caleras / casa de bombas |
| m8, m16 | Cwm Doran (m16 también Grindle Row) |
| m24, m25 | pozo Maestro |

En las partidas viejas, al actualizar el mod se revela lo que la radio ya había nombrado.

### Mapa guardado en el escenario

**Decidido (16 dic 2026, Jorge en tarjeta del chat del proyecto):** guardar el mapa en el escenario, como Story Missions.

- Cada escenario que se juega en el Valle lleva su mapa en `blueprint.zip`: `the-old-company` y, en el mod de pruebas, `act-1-debug` (desde v0.15.0; antes estaba en el mod), `player-test`, `playthrough`, `playthrough-villages` y `blind-play`. Desde v0.14.8 solo el de `the-old-company` está en git; las herramientas enlazan los demás antes de cada prueba ([herramientas.md](herramientas.md#mapa-guardado-en-los-escenarios)).
- Lo que se guarda es la zona de los actos I a IV (con Samar, Emsbach, Saltmouth y Number One Works) más 256 casillas de margen, sin pasar de los bordes del Valle: 10.224 chunks, 4512 × 2304 casillas (desde v0.10.2; antes, solo los actos I y II: 7797 chunks y 6,5 MB).
  - Ocupa 8,6 MB por escenario. Story Missions ocupa entre 4 y 14 MB por nivel.
  - Una partida nueva arranca en 1 s.
- Solo va el terreno: el suelo de Nauvis y lo que le añade el mod (menas, vía vieja, bajío de la calzada, suelo seco bajo las ruinas; desde v0.10.2 también la costa de los actos III y IV, ver abajo).
  - Las ruinas, el pueblo y las ruinas de señales los construye `on_init` encima, como antes.
  - `act2.terrain.mark_shaped` evita que se pongan dos veces las menas de Doran, Samar y Emsbach.
- Fuera de esa zona el juego sigue generando con la misma semilla, así que no se ven costuras.
- Ventaja: el mapa ya no cambia si Factorio cambia su ruido en otra versión.
- Se rehace con `python3 -m tools.factorio.bake` (ver [herramientas.md](herramientas.md)).
  - Hay que rehacerlo tras cualquier cambio en `terrain.lua`, `layout*.lua` o el moldeado del terreno (`scripts/mapgen.lua`, `scripts/act2/terrain.lua`, `scripts/act3/terrain.lua`, `scripts/act4/terrain.lua`), y pasar después los e2e.
  - Desde v0.10.2 genera los chunks por columnas: todo de una vez tardaba más de lo que espera RCON.
  - Al rehacerlo cambian unos 20 MB en git (tres copias), así que conviene agrupar los cambios.

### Estanque junto a la Cápsula (v0.9.4)

**Apuesta (16 dic 2026, Claude, hilo «hasta que sea jugable»):** en este terreno el agua más cercana queda a 421 casillas de la Cápsula y a 256 de la mena de hierro; las ruinas tienen su propia agua, pero el jugador no, y sin agua no hay bomba costera, ni motor de vapor, ni laboratorios. La partida completa automática no podía investigar nada. El mod cava un estanque pequeño (19 × 11, agua y agua poco profunda) en (−840, −300), a 70 casillas de la Cápsula, al construir el mundo (`layout.pond`, `mapgen.make_pond`). En partidas viejas se cava al actualizar solo si el jugador no ha construido nada ahí.

<img src="../art/screens/jugable/pond.png" width="600" alt="Estanque junto a la Cápsula">

_El estanque entre los árboles, cerca de los restos de la Cápsula (v0.9.4)_

### La costa de los actos III y IV (v0.10.2)

**Apuesta (18 dic 2026, Claude, tramo 7 de [prototipo.md](prototipo.md)):** el terreno de Saltmouth y de Number One Works, con un solo horneado del mapa para los dos, sin ruinas todavía: solo suelo y sitios reservados (`layout-act3.lua`, `layout-act4.lua`). Lo detallan [acto3.md](acto3.md#terreno-en-el-juego-v0102) y [acto4.md](acto4.md#terreno-en-el-juego-v0102).

- **Bordes del Valle** (`terrain.lua`, `T.BOUNDS`): x −2000 a 2880, y −1250 a 1350. El mapa de Factorio siempre va centrado en (0, 0), así que mide 5760 × 2700 casillas y el mod convierte en vacío (`out-of-map`) lo que queda fuera de esos bordes (`mapgen.void_outside`): los bordes oeste y norte siguen donde estaban con el mapa de 4000 × 2500, y el Valle crece solo hacia el este (hasta el promontorio del noreste, x 2760) y el sur (Thornfell, y 1240).
- **Moldeado:** `scripts/act3/terrain.lua` y `scripts/act4/terrain.lua`, con la misma forma que el del acto II (`on_chunk_generated`, `mark_shaped` para el mapa guardado, memoria de chunks en `storage.shaped`).
- **Partidas viejas** (`scripts/coast.lua`, al actualizar el mod): se ensancha el mapa; los chunks que se hicieron como vacío dentro de los nuevos bordes se borran para que se hagan otra vez, y los chunks de la costa que ya existían se moldean, siempre que el jugador no haya construido nada en ellos.
- Comprobado en `python3 -m tools.factorio.e2e_act3` (sección del terreno).

### Pendiente del terreno

- Retocar a mano el mapa guardado: en el editor, o con `set_tiles` en la herramienta antes de guardarlo.
- Comprobar si la vía elevada pasa sobre acantilados. Dato: los pilares de vía elevada van sobre el agua de Nauvis sin investigar nada; `support_range` 9.

## Zonas por acto (vigente)

**Decidido (15 dic 2026, Jorge en el chat, «lo veo perfecto»).** Los nombres de zona son provisionales.

| Acto | Zona | Ruinas del arco | Pueblos | Menas | Barrera que abre |
| --- | --- | --- | --- | --- | --- |
| I · 0–5 h | Ermita Head | Lavadero (primera), casa de bombas, caleras, plano inclinado (cierre) | — | Carbón, hierro, cobre y piedra pequeñas; caliza | El estrecho de Ermita (antes, la garganta) |
| II · 5–15 h | Cwm Doran (hierro, Gales), Samar (cobre, Asturias), Emsbach (carbón y piedra, Ruhr) | Cargadero de hierro, caseta de señales (Hollow Cross), ladrillera, castillete del pozo Maestro (cierre) | Grindle Row, Low Kessick | Hierro, cobre, carbón, piedra | Viaducto del estuario |
| III · 15–25 h | Costa de Saltmouth | Pozos de la marisma, conservera, cargadero de mineral (cierre) | Saint Orrin, Marrow Bank, Ebbwater; Thornfell vacío | Petróleo (solo en la marisma de Ebbwater) | Puerta del recinto |
| IV · 25–32 h | Number One Works | Tolvas, estufas, horno alto, vieja plataforma de lanzamiento | — | Ninguna | Final |
| Epílogo | Órbita | Upcast Station | — | — | Fuera del mapa |

- Cada cuenca evoca una real (Gales, Asturias, Ruhr) con nombres inventados.
- El horno alto de Number One Works se ve desde el inicio (la montaña de The Witness).
- Corrección al PRD: el lavadero abre el acto I y lo cierra el plano inclinado.
- A pie se va a todas partes desde el principio; el tren cruza cuando la ruina grande del acto restaura el paso.
- A mano: menas finitas por acto (al acabar la historia aparecen dos infinitas), 25 ruinas (15 del arco, 8 menores, 2 cruces sin señalizar), 6 pueblos, la vía vieja. La vía vieja vuelve como vía real tramo a tramo; los ramales los construye el jugador.
- Generado: suelo, decorativos, árboles, rocas, charcas.
- Técnica: ruinas desde tablas con `create_entity` (`create_entities_from_blueprint_string` no está documentado); `surface.map_gen_settings` devuelve una copia, hay que asignar la tabla entera.

### Pendiente de zonas

- **Apuesta (17 dic 2026, Claude, integración):** sitios de los actos III y IV medidos en el terreno de la semilla 8960000: Saltmouth, caja x 1520–2300, y 620–1260 ([acto3.md](acto3.md#geografía)); Number One Works en el promontorio del noreste, caja x 2140–2760, y 130–620, con tapia, puerta, postigo y calzada ([acto4.md](acto4.md#dónde-está)). Un solo horneado del mapa para los dos. La tapia deja pasar a pie por un postigo, para no romper «a pie a todas partes». **Hecho en v0.10.2** (terreno y sitios reservados; ver arriba).

- Nombres definitivos de zonas.
- Ruinas de Samar y Emsbach (ladrillera, cargadero de hierro, Tallyman's Crossing) y todo lo de la costa. Samar y Emsbach ya tienen sitio (apuesta, 16 dic): Samar al sur de la isla de Doran, Emsbach al este del canal de Kessick; ver [prototipo.md](prototipo.md).

## Histórico

![El Valle en tres pasos](../art/docs/valle-evolucion.png)

_El Valle en tres pasos: río dibujado (15 dic, v0.7.4), islas con semilla 4701609 (16 dic, v0.8.0) y Nauvis con semilla 8960000, el vigente_

### Valle de río dibujado (15 dic 2026, sustituido)

**Decidido (15 dic 2026, chat)**, sustituido el mismo día por las islas y luego por Nauvis:

- Río en árbol de oeste a este: Ermita Head (cabecera) → 3 cuencas → costa de Saltmouth. Mapa cerrado de 4.000 × 2.500 casillas; troncal de ~3,6 km.
- Barreras: garganta, estuario/viaducto, tapia del recinto. Regla dura: el río y las laderas de barrera no aceptaban relleno ni explosivos (agua propia fuera del `tile_condition` del relleno).
- Plano del acto I (decidido 15 dic, apuestas `plano-*`): Cápsula en (−1350, −630); hoya de ~1.300 × 900; lavadero a 215 casillas, orilla sur junto a la vía; río de 16 casillas con 3 puentes de la Compañía de 24; arroyo normal; menas hierro 700k, cobre 450k, carbón 350k, piedra 120k, caliza 80k (norte, junto a las caleras); garganta en x ≈ −550 con cornisa caída de 90 casillas que restaura el plano inclinado; vado de agua poco profunda. Datos en [acto1-layout.lua](acto1-layout.lua).
- PR 22 (v0.7.4): Jorge veía el Valle artificial y pidió formas naturales: `scripts/natural.lua` dio meandros, orillas y menas con lóbulos. Factorio no genera ríos; había que dibujarlos.

### Valle por islas (15–16 dic 2026, sustituido)

Ver [islas.md](islas.md).
