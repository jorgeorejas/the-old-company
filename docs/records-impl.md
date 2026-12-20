# Récords de la Compañía: plan de implementación (y restos del acto II)

Plan para construir los récords que cierra [records.md](records.md), más lo que quedó sin hacer del acto II: Tallyman's Crossing en Emsbach, la placa de Emsbach (m23) y los sprites del huerto y del tablón de obras.

**Jorge delegó estas decisiones en Claude el 17 dic 2026 («I trust your design decisions»).** Todo lo que esta página añade a lo decidido es **Apuesta (17 dic 2026, Claude, records-impl.md)**; lo ya decidido se cita con su página. Donde esta página cambia algo de una página cerrada, lo dice en [Cambios a páginas cerradas](#cambios-a-páginas-cerradas) para que se integre allí.

Base: [records.md](records.md) (qué cuenta, ventana, 30 placas, recompensas, radio), [ruinas-senales.md](ruinas-senales.md) (Tallyman's), [radio-guion.md](radio-guion.md) (m12, m23, m32, m39), [arbol.md](arbol.md) (patentes y llaves), [prototipo.md](prototipo.md) (código actual), lecciones de las partidas de prueba del 17 dic (veterano y novato).

## Resumen de las apuestas

| # | Apuesta (17 dic 2026, Claude, records-impl.md) |
| --- | --- |
| 1 | Una lista de datos, `record-list.lua`, compartida por data y control como `key-list.lua`: 30 placas, cada una con cadena, marca, cifra, año, sitio, cuándo se destapa, recompensa y mensaje de radio |
| 2 | Se mide con las estadísticas de producción del Valle (solo la superficie del Valle), media de 10 min, cada 10 s. Una placa solo cuenta desde que está destapada |
| 3 | Las placas de iron plate y copper plate del acto I van en un muro de placas en Ermita Halt (no hay «iron works» ni «Low Furnaces» en el mapa); el muro está desde el principio, tapado, y se destapa al despertar el lavadero |
| 4 | Cada comentario de Morwen va atado a la placa que nombra su texto, no a «el primer récord del acto»: m12 cualquier placa del acto I, m23 la placa de Emsbach (carbón, mejor año), m32 el plástico (acto III), m39 el hierro del mejor año, que pasa del acto III al IV, en el horno alto |
| 5 | La placa de Emsbach es la del **mejor año del carbón** (1.200/min, año 19), en la báscula de Tallyman's Crossing; se destapa cuando despierta la ruina («la báscula cuenta el carbón para los récords») |
| 6 | Tallyman's Crossing va en Emsbach con origen **(1520, 900)**; el agua solo se rellena en pasillos bajo la vía, no en todo el recuadro |
| 7 | «Company grade»: para cadenas cuyo producto no gana nada con calidad (carbón, ladrillo, vía, hormigón), la receta de calidad da la máquina o pieza de esa cadena |
| 8 | «The Company Ledger» es una ventana propia: botón en la radio, `/toc-ledger` y clic en cualquier placa |
| 9 | Al destaparse, cada placa se marca en el mapa (etiqueta) y avisa en el chat; el aviso de las del lavadero espera a que acabe la guía de inicio |
| 10 | Tallyman's tiene pistas de atasco nuevas, xT1 (20 min, la nombra y la marca) y xT2 (40 min) — **en v0.9.10, 10 y 20 min y solo con las señales investigadas** (apuesta, 18 dic 2026, Claude); la caseta dice qué señales admite y qué investigación las da |

## 0. Comprobaciones antes de construir

Cinco preguntas a la API que deciden detalles. Se resuelven con una prueba corta en el servidor de pruebas (`python3 -m tools.factorio lua`) antes de escribir el resto, y su resultado se apunta aquí.

| # | Pregunta | Si sí | Si no |
| --- | --- | --- | --- |
| A | ¿Un `ItemProductPrototype` de 2.1 acepta calidad fija en el resultado? | Recetas «Company grade» normales (sección 4) | Plan B de la sección 4: banco de la Compañía con cambio de calidad por script |
| B | ¿`change-recipe-productivity` funciona en recetas con `allow_productivity = false` (rail, concrete)? | No tocar nada | Poner `allow_productivity = true` en esas recetas, como ya se hizo con `stone-brick` (cambio global, también fuera del escenario: apuntarlo en [prototipo.md](prototipo.md)) |
| C | Qué devuelve `LuaFlowStatistics.get_flow_count{name, category = "input", precision_index = ten_minutes}` con `count = false` y con `count = true` | Se elige la fórmula que pasa la prueba de calibración (sección 9) | — |
| D | ¿`custom_status` de una copia de combinador constante (como `toc-works-board`) sale al pasar el ratón? | Placa = copia de combinador | Placa = `simple-entity-with-owner` y todo el texto en el `draw_text` de encima |
| E | ¿`player.set_controller{type = defines.controllers.remote, position = p}` abre la vista remota en 2.1? | Botón «Show on map» en el libro | El botón abre el mapa con `player.open_map` si existe; si no, se quita y queda la etiqueta del mapa |

### Resultado de las comprobaciones (18 dic 2026, v0.10.0)

| # | Resultado |
| --- | --- |
| A | Sí: `quality_min = quality_max` en el resultado ([epilogo-spike.md](epilogo-spike.md), prueba G). Sin plan B; recetas con `categories = {"toc-company-grade"}` en 2.1 |
| B | No se probó aparte: se pone `allow_productivity = true` en toda receta que premia un récord (en el acto II solo cambia `rail`), como con `stone-brick`. **Apuesta (18 dic 2026, Claude, prototipo.md)** |
| C | `count = false` en `ten_minutes` = unidades por minuto (prueba G del spike). Calibración en `e2e_records`: 4 hornos de piedra dan 77,6/min (esperado 75 ± 5 %) |
| D | `custom_status` se guarda en la copia del combinador y `e2e_records` lo lee (tapada, contando, «hace falta investigar», batida en verde). Que salga al pasar el ratón con ventana falta verlo en una partida de prueba |
| E | «Show on map» usa `set_controller{type = remote}`; si falla, `open_map`. Falta verlo con ventana |

## 1. Modelo de datos

**Apuesta (17 dic 2026, Claude, records-impl.md).**

### `mod/the-old-company/record-list.lua`

Datos puros, leídos por `data-final-fixes.lua` (tecnologías y recetas) y por `scripts/records.lua` (placas). Campos:

| Campo | Qué es |
| --- | --- |
| `id` | `<cadena>-<marca>`: `iron-1`, `iron-2`, `iron-x` (oculto) |
| `item` | Nombre en las estadísticas de producción (calidad normal) |
| `mark` | 1 = marca del año, 2 = mejor año, `"x"` = récord oculto («Last order») |
| `act` | Acto al que pertenece la marca (decide qué comentario de radio puede disparar) |
| `rate` | Cifra de la Compañía, por minuto, media de 10 min |
| `year` | Año que pone la placa (inventado, ajustable) |
| `at` | Sitio (id de ruina o lugar) |
| `pos` | Posición nominal en el Valle; la real es la libre más cercana (sección 2) |
| `uncover` | Cuándo se destapa: `{awake = "<ruina>"}`, `{stage = {"grindle", 2}}` o `{after_end = true}` |
| `covered` | `true` si la placa está tapada en el mundo desde el principio (solo el muro de Ermita Halt) |
| `reward` | `{productivity = {recetas}}`, `{grade = {recipe, product, quality, times, time_mult}}` |
| `radio` | Mensaje atado a esta placa (m23, m32, m39) |

Ejemplo (acto I y II completos en la sección 2):

```lua
return {
  {id = "coal-1", item = "coal", mark = 1, act = 1, rate = 90, year = 9,
   at = "washery", pos = {-722, -211}, uncover = {awake = "washery"},
   reward = {productivity = {"toc-wash-coal"}}},
  {id = "iron-1", item = "iron-plate", mark = 1, act = 1, rate = 60, year = 12,
   at = "halt", pos = {-973, -246}, uncover = {awake = "washery"}, covered = true,
   reward = {productivity = {"iron-plate"}}},
  {id = "coal-2", item = "coal", mark = 2, act = 2, rate = 1200, year = 19,
   at = "tallymans-crossing", pos = {1569, 895}, uncover = {awake = "tallymans-crossing"},
   reward = {grade = {product = "toc-coal-washery", quality = "uncommon", times = 2}},
   radio = "m23"},
  -- ...
}
```

`act = 1` en cualquier placa la hace candidata a m12 (sección 6).

### Estado en `storage.records`

```lua
storage.records = {
  version = 1,
  plates = {
    ["iron-1"] = {
      state = "absent" | "covered" | "counting" | "beaten",
      entity = LuaEntity, text = LuaRenderObject, tag = LuaCustomChartTag,
      uncovered_tick = n, beaten_tick = n,
      last = 47.3,     -- última media leída (/min)
      best = 58.1,     -- mejor media vista desde que cuenta
      half_seen = true -- solo ocultos: ya se enseña la cifra
    },
  },
  m12_done = true,     -- el comentario del acto I ya salió (o está en cola)
  announce = {"iron-1", "copper-1", "coal-1"}, -- avisos que esperan a la guía
}
```

Estados: `absent` (aún no está en el mundo), `covered` (está, tapada, no cuenta), `counting` (destapada, cuenta), `beaten` (batida; la recompensa ya se dio).

## 2. Dónde están las placas

**Apuesta (17 dic 2026, Claude, records-impl.md):** regla común.

- Cada placa se pone fuera de la caja de su ruina (`lib.ruin_box(r, 1)`), a 3 casillas del borde, en el lado por el que se llega. Nunca dentro: una placa dentro de una ruina dormida se podría confundir con la pieza que falta.
- La posición real es `surface.find_non_colliding_position("toc-record-plate", pos, 6, 1)` sobre tierra (se descarta si la casilla es agua). La prueba e2e comprueba que cada placa queda a menos de 6 casillas de su `pos`.
- Al aparecer: su cadena y la cifra de la Compañía pintadas encima (con Alt, en el estilo de la casa), etiqueta en el mapa y aviso en el chat (sección 5).

### Acto I (Ermita Head)

| Placa | Cadena | Cifra | Año | Sitio | `pos` | Aparece |
| --- | --- | --- | --- | --- | --- | --- |
| `coal-1` | Coal | 90/min | 9 | Lavadero, al sur, junto a la bocamina | (−722, −211) | Al despertar el lavadero |
| `iron-1` | Iron plate | 60/min | 12 | Muro de placas de Ermita Halt | (−973, −246) | Tapada desde el principio; se destapa al despertar el lavadero |
| `copper-1` | Copper plate | 45/min | 14 | Muro de placas de Ermita Halt | (−967, −246) | Igual |
| `brick-1` | Stone brick | 30/min | 16 | Caleras, al sureste | (−460, −515) | Al despertar las caleras |

**Muro de placas de Ermita Halt.** El apeadero (−970, −236) es solo un nombre en el bosque (las dos partidas de prueba lo notaron). Se construye con el mundo: 6 trozos de `stone-wall` en y = −247,5, de x = −975 a −965 (bloqueados con `lib.lock`, como las ruinas menores), y las dos placas delante, tapadas. Rótulo «Ermita iron works · Low Furnaces» (los dos sitios de la tabla de [records.md](records.md), que no existen en el mapa: ahora son las dos placas del muro). La vía vieja pasa 8 casillas al sur.

<img src="../art/screens/records/records-halt-wall.png" width="640" alt="Muro de placas de Ermita Halt con las placas de hierro y cobre">

_El muro de placas de Ermita Halt en el juego, v0.10.0: rótulo «Ermita iron works · Low Furnaces», la placa del hierro batida (63/min, en dorado) y la del cobre contando (41/min frente a 45)._

### Acto II (las tres cuencas)

| Placa | Cadena | Cifra | Año | Sitio | `pos` | Aparece |
| --- | --- | --- | --- | --- | --- | --- |
| `steel-1` | Steel plate | 20/min | 21 | Pozo Maestro, esquina sureste | (876, 409) | Al despertar el pozo Maestro |
| `circuit-1` | Electronic circuit | 60/min | 26 | Hollow Cross, junto a la caseta de señales (1048, 470), fuera de su huella | (1042, 466) | Al despertar Hollow Cross |
| `rail-1` | Rail | 30/min | 18 | Tallyman's Crossing, junto a la caseta (1500, 878) | (1494, 878) | Al despertar Tallyman's |
| `coal-2` | Coal (mejor año) | 1.200/min | 19 | **Placa de Emsbach**: báscula de Tallyman's | (1569, 895) | Al despertar Tallyman's |
| `brick-2` | Stone brick (mejor año) | 300/min | 22 | Grindle Row, junto al almacén (690, −26) | (684, −26) | Cuando Grindle Row llega a la etapa 2 (la calle de ladrillo) |

Los sitios de la tabla de [records.md](records.md) que no existen se resuelven así: «Valley line depot» (rail) → Tallyman's, la línea de la báscula; «Signal works» (circuitos) → la caseta de Hollow Cross. La placa de ladrillo del mejor año está en un pueblo, pero mide producción, no entregas: no choca con «ningún récord mide entregas».

### Actos III y IV (sitios de las páginas de esos actos)

**Cambio de integración (17 dic 2026, Claude):** alineado con [acto3.md](acto3.md#récords) y [acto4.md](acto4.md#récords). Cada placa, fuera de la caja de su ruina (regla común de arriba).

| Placa | Cadena | Cifra | Sitio | Aparece | Radio |
| --- | --- | --- | --- | --- | --- |
| `plastic-1` | Plastic bar | 60/min | Alambique de Ebbwater («Coast refinery»), pozos de la marisma | Al despertar los pozos de Ebbwater | **m32** |
| `concrete-1` | Concrete | 200/min | Malecón de Saint Orrin («Harbour wall»), junto a (2130, 1074) | Al despertar el muelle | — |
| `rail-2` | Rail (mejor año) | 400/min | Malecón de Saint Orrin | Al despertar el muelle | — |
| `engine-1` | Engine unit | 10/min | Cobertizos del cargadero («Ore loader sheds»), junto a (2030, 828) | Al despertar el cargadero | — |
| `copper-2` | Copper plate (mejor año) | 600/min | Cobertizos del cargadero | Al despertar el cargadero | — |
| `adv-1` | Advanced circuit | 30/min | Oficinas del horno, (2346,5; 496,5) | Al cruzar la tapia con la puerta abierta (m36) | — |
| `lds-1` | Low density structure | 6/min | Muro de placas de Number One (y = 416, x 2404–2436) | Igual | — |
| `iron-2` | Iron plate (mejor año) | 900/min, año 31 | Muro de placas de Number One | Igual | **m39** |
| `steel-2`, `circuit-2`, `concrete-2`, `plastic-2`, `engine-2` | Mejores años | 240 / 1.200 / 2.000 / 600 / 90 | Muro de placas de Number One | Igual | — |
| `adv-2`, `lds-2` | Mejores años | 240 / 45 | Muro de placas de Number One | Con la decisión del horno («tras el acto IV») | — |
| 6 ocultos `*-x` | iron, steel, circuit, plastic, adv, lds | 4 × mejor año ([acto4.md](acto4.md#récords)) | Muro de placas de Number One, tapadas desde el principio (`covered = true`) | Cuentan desde la decisión del horno | — |

Se cuentan 24 placas de cadena (12 × 2) y 6 ocultas: las 30 de [records.md](records.md).

## 3. Cómo se mide un récord

**Decidido ([records.md](records.md)):** ritmo medio sostenido, media de los últimos 10 min, leída de las estadísticas de producción. **Apuesta (17 dic 2026, Claude, records-impl.md)** en los detalles:

- **Una función:** `records.rate(item)` = producción del ítem (calidad normal) en la superficie del Valle, `force.get_item_production_statistics(surface)`, categoría `input` (lo producido), ventana `defines.flow_precision_index.ten_minutes`, en unidades por minuto. La fórmula exacta la fija la comprobación C y la prueba de calibración.
- **Solo el Valle:** lo producido en Nauvis o en plataformas tras el epílogo no cuenta. Los récords son del Valle, y siguen activos tras el epílogo ([epilogo.md](epilogo.md)).
- **Cada 10 s** (`on_nth_tick(600)`), para las placas en `counting`: se lee `rate`, se guarda en `last` y `best`, se actualiza el texto y el estado de la placa. Si `rate >= plate.rate`, la placa se bate.
- **Solo cuenta desde que la placa está destapada.** Si el jugador ya producía a ese ritmo, la bate a los 10 s de destaparla: es una recompensa por lo hecho, no un truco.
- **Qué no se puede hacer trampa:** vaciar un cofre no es producción; lo que el script mete (la bocamina del lavadero rellena 400 de carbón) tampoco. Picar a mano y fabricar a mano sí cuentan, como en Factorio.
- **Carbón:** cuenta el carbón minado. El lavado es otro ítem.
- **Ocultos:** cuentan igual; la cifra se enseña cuando `best >= 0,5 × rate` (decidido).
- **Coste:** 30 lecturas cada 10 s; despreciable frente al presupuesto de 0,3 ms por ciclo del PRD.

## 4. Mejoras permanentes y cómo se aplican

### Marca del año: +10 % de productividad (decidido)

- Una tecnología por placa de marca 1: `toc-record-<id>`, con `change-recipe-productivity` de +0,1 en cada receta de `reward.productivity`. `enabled = false`, `visible_when_disabled = false`, coste simbólico (1 roja), igual que `toc-coal-washing`.
- Al batir la placa: `lib.grant_tech("toc-record-<id>")`. Desde ese momento se ve en el árbol con su nombre: «Company record: Iron plate, year 12» y el texto «+10 % productivity. Recovered from the plate at Ermita Halt.» (nombre y texto se ponen en data con `localised_name` a partir de `[toc-records]`).
- Icono: el del ítem con una placa de bronce encima (`icons` en capas; un solo dibujo nuevo, sección 10).
- Recetas: coal → `toc-wash-coal` (el carbón no tiene receta; la cadena del Valle es el lavado); iron → `iron-plate`; copper → `copper-plate`; brick → `stone-brick` (se suma al +10 % de «Company brickwork»); steel → `steel-plate`; rail → `rail`; circuit → `electronic-circuit`; concrete → `concrete`; plastic → `plastic-bar`; engine → `engine-unit`; adv → `advanced-circuit`; lds → `low-density-structure`.

### Mejor año: receta «Company grade» (decidido; producto, apuesta)

- Una receta por placa de marca 2: `toc-grade-<cadena>`, categoría propia `toc-company-grade`, que se añade a las máquinas de ensamblaje 1–3 (no a los hornos: dos recetas de fundición con la misma mena confunden al horno). Cuesta ×2 ingredientes (poco común) o ×4 (rara) de la receta base, mismo tiempo.
- Al batir la placa: `force.recipes["toc-grade-<cadena>"].enabled = true` y aviso.
- Solo existe si hay calidad (Space Age): `data.raw.quality.uncommon`; sin ella, la placa de marca 2 da solo el aviso y la radio.

**Apuesta (17 dic 2026, Claude, records-impl.md):** en cuatro cadenas el producto no gana nada con calidad, así que la receta da la máquina o pieza de esa cadena:

| Placa | Abre en | Calidad | Producto | Por qué |
| --- | --- | --- | --- | --- |
| `coal-2` (Emsbach) | II | Poco común | `toc-coal-washery` | Lavadero más rápido; Emsbach era el carbón |
| `brick-2` | II | Poco común | `steel-furnace` | El horno que lleva ladrillo |
| `rail-2` | III | Rara | `rail-support` | El soporte de vía elevada gana alcance con la calidad (verificar) |
| `concrete-2` | IV | Rara | `medium-electric-pole` | El poste gana alcance y área con la calidad |
| `copper-2`, `iron-2`, `steel-2`, `circuit-2`, `plastic-2`, `engine-2`, `adv-2`, `lds-2` | III–IV | Rara | El mismo ítem | Con ingredientes de calidad salen piezas de calidad |

`iron-2` pasa del acto III al IV (por m39, sección 6), así que es rara.

**Ocultos (decidido):** receta legendaria del mismo ítem, ×10 ingredientes y el doble de tiempo: `toc-grade-<cadena>-x`.

**Plan B si la comprobación A falla:** un banco de la Compañía (`toc-grade-bench`, copia de máquina de ensamblaje 2 con la categoría `toc-company-grade` y sin módulos) y un script que cada 60 ciclos cambia lo que hay en su salida por lo mismo en la calidad de la receta (`remove` + `insert{name, count, quality}`). Solo se revisan los bancos registrados al construirse (`on_built_entity` con filtro por nombre). Si un brazo saca piezas normales antes del cambio, son piezas normales: no se pierde nada. Necesita sprite propio (sección 10).

### Cómo se mantienen

`records.setup()` (al empezar y al actualizar el mod) vuelve a dar lo que esté batido y no aplicado: tecnología sin investigar o receta apagada. Así una partida vieja o un cambio de datos no deja una recompensa perdida.

## 5. Lo que ve el jugador

**Apuesta (17 dic 2026, Claude, records-impl.md).** La lección de las partidas de prueba: todo se lee al pasar el ratón, cada cosa dice si espera a algo y por qué, y nada llega cuando el jugador ya se rindió.

### La placa

- Entidades: `toc-record-plate` (destapada) y `toc-record-plate-covered` (tapada). Copias de combinador constante como `toc-works-board`, no se pueden minar ni romper, 1 × 1. Si la comprobación D falla, `simple-entity-with-owner`.
- **Al pasar el ratón** (`custom_status` y descripción):
  - Descripción fija: «The Company's figure for one chain, as a ten-minute average. Beat it and the Company's know-how is yours.»
  - Tapada: diodo amarillo, «Under thirty years of soot. Uncovered when the Ermita Coal Washery runs again.»
  - Contando: diodo amarillo, «Iron plate · Company: 60/min (year 12) · You: 47/min».
  - Si la receta base aún no está desbloqueada: añade «Needs research: Steel processing» (la tecnología que la desbloquea se busca una vez en `prototypes.technology` y se guarda).
  - Batida: diodo verde, «Beaten: 64/min at 3:12:40 · +10 % productivity: iron plate».
- **La placa (tercera pasada de v0.14.5, apuesta, 19 dic 2026, Claude):** una placa de bronce en un poste (el dibujo de `toc-sign-plaque`, de Blender), con el icono del objeto de su cadena en la cara; al batirla, un visto verde encima con Alt y una luz pequeña. La cadena y las cifras, al pasar el ratón y en el Ledger; la placa escondida, oscurecida. Sin diodos ni cables.
- **Histórico (segunda revisión de v0.14.5, sustituida el mismo día): encima, con Alt** (apuesta, 19 dic 2026, Claude, v0.14.5; ver [arte.md](arte.md#texto-en-el-mundo-letreros-de-la-compañía-v0145)): dos líneas pintadas en el estilo de la casa (`lib.world_text`): la cadena («Iron plate») y la cifra de la Compañía («Company: 60/min · year 12», «???» en una placa escondida hasta llegar a la mitad); al batirla, un visto verde encima y una luz pequeña (`draw_light`). Lo del jugador («You: 47/min») está al pasar el ratón y en el Ledger (el primer corte de v0.14.5 solo ponía el icono del objeto). En el muro de placas de Ermita Halt, un letrero de la Compañía con su nombre.
- **Histórico (sustituido en v0.14.5):** texto encima (`draw_text`, escala 1,2, dos líneas): «ERMITA IRON WORKS · IRON PLATE · 60 A MINUTE · YEAR 12» y «You: 47/min»; al batirla, la segunda línea pasaba a dorado («Beaten»).
- **Clic en la placa:** abre el libro en su fila (`on_gui_opened`: se cierra la ventana del combinador con `player.opened = nil` y se abre el libro). Así se evita que la placa parezca un combinador.

### Al destaparse

- **Una marca en el mapa por sitio, no por placa** (v0.14.4; apuesta, 19 dic 2026, Claude, tras la duodécima ronda de partidas a ciegas: las quince placas de Number One Works hacían treinta marcas y rótulos alrededor del horno y tapaban la marca de la meta). La marca (`force.add_chart_tag`, con el icono de la primera placa encontrada) va en el centro de las placas del sitio, y un rótulo del mapa con el nombre, **«Company plates»** («Placas de la Compañía»), sin cifras (v0.14.5: el mapa lleva nombres, como los letreros; la cifra de cada placa va al pasar el ratón, y cuántas hay y cuántas batidas, en el Ledger). El rótulo va debajo de la marca, o encima, o más lejos (3, 6 o 9 casillas), donde no haya el nombre de un letrero del mapa a menos de 12 casillas de ancho y 4 de alto (`records.label_at`): un rótulo limpio por sitio, sin pisar otro (`e2e_records` lo comprueba). *(De v0.14.4 a v0.14.5, con cifras: «Company plate: 60/min», «Company plate: beaten», «Company plates: 7 (0 beaten)».)* **La marca se quita** cuando un jugador pasa a 40 casillas o menos de una placa del sitio (ya las ha encontrado), y también si el jugador la borra del mapa: no vuelve (revisión de v0.14.4: volvía cada 10 s); el rótulo se queda. La marca de la meta se vuelve a poner cada vez que sale una marca de placas, para quedar encima (`storage.pin_serial`, `guide.point`). Las partidas viejas pasan de una marca y un rótulo por placa a uno por sitio al cargar (`records.sites_migrate`; también las de la rama de los letreros, con una marca por placa y sin rótulo). Se cartografía el sitio.
- **Histórico (rama `maptext`, numerada allí 0.14.2, sustituido al llevarla encima de v0.14.4):** una etiqueta por placa con el icono del ítem, sin texto, que pasaba a un visto al batirla.
- Aviso en el chat: «Company plates uncovered: iron plate, copper plate (Ermita Halt), coal (washery). The Ledger in the radio window lists them.»
- **El aviso espera a la guía:** las placas del lavadero se destapan justo cuando la guía de inicio pasa a montar el vapor. Para no meter más de tres cosas nuevas a la vez (Hodent, en la investigación del 17 dic), el aviso y las etiquetas esperan a que la guía termine; si la guía está apagada, 5 min. Las placas sí aparecen en el mundo en el momento.

### The Company Ledger

- Ventana `toc_ledger` en `player.gui.screen`. Se abre con el botón «Ledger» de la radio (`toc_radio_ledger`, junto a «Mapa» e «Historial»), con `/toc-ledger` y con clic en una placa. Se cierra con Esc (`on_gui_closed`) y con su botón.
- Cabecera: «Plates found: 7 of 30 · Beaten: 3».
- Una fila por placa destapada, agrupadas por acto: icono del ítem, cadena, sitio, cifra y año de la Compañía, tu media de 10 min con barra de progreso, estado y recompensa (al pasar el ratón por la fila). Las placas tapadas aparecen con «Covered: uncovered when <ruina> runs again». Las que aún no están en el mundo no salen: no se enseña lo que el jugador no ha encontrado.
- Bajo cada marca del año batida, una línea gris: «Best year: in the Company's books» y, si ya se sabe el sitio, «plate at <sitio>». Es el aviso de que hay una segunda marca más adelante.
- Ocultos: «Last order: ???/min» hasta llegar a la mitad.
- Botón «Show on map» por fila (comprobación E).
- Se refresca cada 10 s mientras esté abierta.
- **Nombres de elementos:** todos con prefijo `toc_ledger_`; ninguno igual a una propiedad de `LuaGuiElement` (`text`, `caption`, `value`…): la lección del tablón de obras en 0.9.3.

<img src="../art/screens/records/records-ledger.png" width="640" alt="The Company Ledger abierto delante del muro de Ermita Halt">

_The Company Ledger en el juego, v0.10.0: «Plates found 3 of 30 · Beaten 1», las tres placas del acto I con su barra y «Show on map», y bajo el hierro batido la línea gris del mejor año._

## 6. Radio

**Decidido:** un comentario de Morwen en el primer récord de cada acto ([records.md](records.md)), con los textos del guion aprobado.

**Apuesta (17 dic 2026, Claude, records-impl.md):** el texto de m23, m32 y m39 nombra una placa concreta, así que cada uno se ata a esa placa. Si el jugador bate antes otra placa del acto, Morwen calla; el chat y la luz de la placa ya lo celebran.

| Mensaje | Se dispara | Placa |
| --- | --- | --- |
| m12 | Primera placa con `act = 1` batida | `coal-1`, `iron-1`, `copper-1` o `brick-1` |
| m23 | `coal-2` batida | Placa de Emsbach (texto: «That plate in Emsbach… Year 19») |
| m32 | `plastic-1` batida | «The oil plate» |
| m39 | `iron-2` batida | «Nine hundred plates a minute, year thirty-one»: por eso `iron-2` pasa al horno alto, acto IV |

- Van a `scripts/radio-messages.lua` como mensajes normales (`n = 12`, etc.), sin `urgent`: respetan los 10 min entre mensajes. Ninguno lleva `reveal`.
- Los ocultos no tienen radio: tras el epílogo Morwen solo manda las 3 postales.
- Textos en `locale/*/radio.cfg`. El inglés es el del guion; el español, nuevo:

| Id | es-ES |
| --- | --- |
| m12 | Esa placa de bronce con un número la puso ahí la Compañía para que los hombres fueran a por él. Tú acabas de hacerlo sin que nadie te lo dijera. No sé si es buena noticia. |
| m23 | Esa placa de Emsbach era la cifra de la que más presumía la Compañía. Del año 19, creo. Los hombres que la hicieron se llevaron un jamón cada uno y una semana de preaviso. |
| m32 | La placa del petróleo. Llegaron a esa cifra el mes antes de que ardiera la marisma. Para eso nadie puso placa. |
| m39 | Esa era la cifra del horno. Novecientas placas por minuto, año treinta y uno. La última placa que llegaron a poner. Le has ganado a la Compañía en su propio juego; aún estoy decidiendo qué me parece. |

m12 decía «There's a bronze plate on that wall» / «En esa pared hay una placa de bronce», pero suena con la primera placa del acto I batida, que puede ser la del lavadero o la de las caleras, fuera del muro de Ermita Halt. Desde v0.14.6 no nombra la pared: **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).

## 7. Código

**Apuesta (17 dic 2026, Claude, records-impl.md).** Mismo patrón que las llaves ([arbol.md](arbol.md)).

| Fichero | Qué |
| --- | --- |
| `record-list.lua` | La lista (sección 1) |
| `data-final-fixes.lua` | Por placa: `toc-record-<id>` (marca 1), `toc-grade-<cadena>` (marca 2 y ocultos), categoría `toc-company-grade` en las máquinas de ensamblaje; entidades `toc-record-plate` y `-covered`; sprite `toc-ledger` |
| `scripts/records.lua` | `setup()`, `tick()` (cada 10 s), `rate(item)`, `uncover(id)`, `beat(id)`, `status()`, `on_gui_opened`, `on_gui_click`; el libro |
| `scripts/lib.lua` | `place_area` conoce los sitios `plate-<id>` (para `reveal`); botón `toc_radio_ledger` en `radio_frame` |
| `control.lua` | `lib.records = records`; `records.setup()` en `on_init` y `on_configuration_changed` (después de `act2.setup`); `records.tick()` en `on_nth_tick(600)`; `records.on_gui_opened` en `on_gui_opened`; clics y cierre del libro; `/toc-ledger`; en depuración `/toc-record <id> beat|uncover` y `/toc-goto plate-<id>` |
| `scripts/washery.lua`, `limekilns.lua`, `act2/maestro.lua`, `signals/engine.lua`, `act2/village.lua` | Nada: `records.tick()` pregunta el estado (`lib.is_awake`, `storage.sig.ruins[id].state`, `village.state(id).stage`) en vez de que cada ruina avise. Así ninguna ruina se toca |
| `locale/{en,es-ES}/records.cfg` | Sección `[toc-records]`; nombres de las entidades; m12, m23, m32, m39 en `radio.cfg` |
| `test/locale_check.py` | Comprueba una clave de sitio por cada `at` de `record-list.lua` |

`records.awake(place)` es el único sitio que sabe dónde guarda cada ruina su estado: `storage.ruins` (actos I y II), `storage.sig.ruins` (señales) o lo que traigan los actos III y IV.

Claves principales de `[toc-records]` (en / es-ES):

| Clave | en | es-ES |
| --- | --- | --- |
| `ledger` | The Company Ledger | El libro de cuentas de la Compañía |
| `plate` | Company plate | Placa de la Compañía |
| `plate-desc` | The Company's figure for one chain, as a ten-minute average. Beat it and the Company's know-how is yours. | La cifra de la Compañía para una cadena, en media de diez minutos. Si la superas, lo que sabía la Compañía es tuyo. |
| `covered` | Under thirty years of soot. Uncovered when __1__ runs again. | Bajo treinta años de hollín. Se destapa cuando __1__ vuelva a funcionar. |
| `counting` | __1__ · Company: __2__/min (year __3__) · You: __4__/min | __1__ · Compañía: __2__/min (año __3__) · Tú: __4__/min |
| `row-beaten` | Beaten: __1__/min, after __2__ of play | Batida: __1__/min, tras __2__ de partida |
| `needs` | Needs research: __1__ | Hace falta investigar: __1__ |
| `reward-prod` | +10 % productivity: __1__ | +10 % de productividad: __1__ |
| `reward-grade` | Company grade recipe: __1__ (__2__) | Receta de la Compañía: __1__ (__2__) |
| `uncovered` | Company plates uncovered: __1__. The Ledger in the radio window lists them. | Placas de la Compañía destapadas: __1__. El libro de la ventana de la radio las recoge. |
| `beat-note` | Company record beaten: __1__, __2__/min. __3__ | Récord de la Compañía batido: __1__, __2__/min. __3__ |
| `best-later` | Best year: in the Company's books | Mejor año: en los libros de la Compañía |
| `hidden` | Last order: ???/min | Último pedido: ???/min |
| `tech-name` | Company record: __1__, year __2__ | Récord de la Compañía: __1__, año __2__ |
| `tech-desc` | Recovered from the plate at __1__. | Recuperado de la placa de __1__. |
| `found` | Plates found: __1__ of 30 · Beaten: __2__ | Placas encontradas: __1__ de 30 · Batidas: __2__ |

## 8. Partidas guardadas

**Apuesta (17 dic 2026, Claude, records-impl.md).**

- Prototipos nuevos, ninguno renombrado: no hace falta `migrations/*.json`.
- `records.setup()` crea `storage.records` si no existe (`version = 1`). Para cada placa cuya condición ya se cumple (lavadero despierto, Grindle Row en etapa 2…), la pone destapada sin radio retroactiva; un solo aviso en el chat con todas. Si después se bate una del acto I, m12 sale normal.
- El muro de Ermita Halt se construye en partidas viejas solo si no hay nada del jugador en (−978, −250)–(−962, −242), como el estanque ([mapa.md](mapa.md)). Si lo hay, las dos placas van al libre más cercano en 20 casillas.
- Versión del acto II en partida: **5** = Tallyman's en Emsbach (sección 10). Partidas en 4 la reciben al cargar si la zona está libre (sección 10).
- `storage.records.version` existe para cambios futuros (por ejemplo, mover una placa): cada cambio sube la versión y migra en `setup()`.

## 9. Pruebas

**Apuesta (17 dic 2026, Claude, records-impl.md).** Todas sin ventana ([herramientas.md](herramientas.md)).

| Prueba | Qué comprueba |
| --- | --- |
| `node test/run.js test/records_test.lua` (nueva) | Máquina de estados con `rate` simulado: `absent → covered → counting → beaten`; la recompensa se da una vez; m12 sale una vez aunque se batan cuatro del acto I; m23 solo con `coal-2`; ocultos enseñan la cifra al 50 %; `setup()` vuelve a dar recompensas perdidas |
| `test/data_test.lua` (ampliar) | 12 tecnologías `toc-record-*` (una por marca del año) y 18 recetas `toc-grade-*` (12 de mejor año y 6 ocultas), ocultas hasta que se dan; sin calidad, no hay recetas de grado y no falla; categoría en las máquinas de ensamblaje y no en hornos |
| `python3 test/locale_check.py` | Claves de `[toc-records]` y un sitio por cada `at` |
| `python3 -m tools.factorio.e2e_records` (nueva) | **Calibración:** 4 hornos de piedra con mena y carbón durante 12 min; `records.rate("iron-plate")` = 75/min ± 5 %. **Flujo:** despertar el lavadero; las placas `coal-1`, `iron-1`, `copper-1` existen a menos de 6 casillas de su `pos` y sobre tierra; meter 70 placas/min con `LuaFlowStatistics.on_flow` durante 10 min; `iron-1` batida, `toc-record-iron-1` investigada, `force.recipes["iron-plate"].productivity_bonus` = 0,1; m12 en cola; batir `copper-1` no repite m12; etiqueta del mapa cambiada. **Emsbach:** `/toc-sig-wake tallymans-crossing`; aparecen `rail-1` y `coal-2`; 1.300 de carbón/min → `coal-2` batida, m23 en cola, `toc-grade-coal` activa |
| `e2e_gui` (ampliar) | Botón «Ledger», `/toc-ledger`, clic en una placa abre el libro y no la ventana del combinador; nada se cierra con error |
| `e2e_act2` (ampliar) | Tallyman's en (1520, 900): cada vía del spec existe (cuenta exacta; detecta vías que fallan en silencio sobre agua), ninguna sobre agua; la solución de `ruins.lua` la despierta; xS2 en cola; la placa `rail-1` aparece |
| `e2e_progress` (ampliar) | Se llega andando a Tallyman's y a cada placa de los actos I y II; Tallyman's da xT1 y xT2 |
| `e2e_soak` | Con todas las placas de los actos I y II contando, se mantienen 120 UPS |
| Migración | Partida de v0.9.5 con el lavadero despierto y el acto II en versión 4: al cargar, placas destapadas, Tallyman's puesto, ningún mensaje viejo repetido |

## 10. Restos del acto II

### Tallyman's Crossing en Emsbach

**Decidido ([ruinas-senales.md](ruinas-senales.md)):** la ruina, las 3 palancas, la solución (la señal de antes del cruce en la línea de la báscula pasa a ser en cadena), la pista (tren congelado), la condición de despertar y que la báscula cuenta el carbón para los récords. **Apuesta (17 dic 2026, Claude, records-impl.md):** todo lo de abajo.

**Sitio.** Origen **(1520, 900)** (par, como pide el motor). Leído de `art/screens/nauvis/valley-8960000.png` (4 casillas por píxel): Emsbach es una tierra de unas 200 × 300 casillas (x 1408–1615, y 750–1050), con el canal de Kessick al oeste (x 1336–1407 a la altura de y = 900) y otro canal al este (x 1616–1695). La línea de la báscula mide 230 casillas: cruza Emsbach de canal a canal sin cerrar ninguno.

| Pieza | Relativo al origen | Absoluto |
| --- | --- | --- |
| Línea de paso (norte–sur) | x = 1, y −99 … 101 | x = 1521, y 801–1001 |
| Línea de la báscula (oeste–este) | y = 1, x −129 … 101 | y = 901, x 1391–1621 |
| Báscula | x = 45 | (1565, 901) |
| Caseta de señales | (−20, −22) | (1500, 878) |
| Señales de la Compañía (3 palancas) | (1, −9) sur; (−9, 1) este; (9, 1) este | (1521, 891); (1511, 901); (1529, 901) |
| Señales fijas | (1, −49); (−49, 1) | (1521, 851); (1471, 901) |
| Recompensa: tramo al sur | x = 1, y 103 … 119, con tope | x = 1521, y 1003–1019, hasta la orilla |

- **Qué choca y cómo se resuelve:**
  - La línea de paso cruza el carbón de Emsbach (1510, 950; r 48) por su lado este. Se deja: las vías van sobre la mena y las perforadoras caben a los lados. Si en la prueba molesta, se mueve el carbón 40 casillas al oeste en `layout-act2.lua` al siguiente horneado del mapa.
  - La vía vieja (solo suelo) llega a (1500, 880), junto a la caseta: el jugador que sigue la vía vieja desde el puente llega a la ruina.
  - El norte de la línea de paso (y 801–829) pasa sobre la boca de una ensenada: hace falta un terraplén.
- **Agua:** hoy `engine.place` convierte en hierba toda el agua del recuadro de la ruina y **destruye todas las entidades** que hay en él (no solo árboles y rocas; `scripts/signals/engine.lua`); en Emsbach eso rellenaría un trozo de mar de unas 140 × 25 casillas. Se añade al spec un campo `dry` (lista de recuadros relativos) y, si existe, solo se rellenan esos. Para Tallyman's: `{{-3, -101}, {5, 121}}` (pasillo de la línea de paso y el tramo de recompensa) y `{{-131, -3}, {103, 5}}` (pasillo de la báscula). **Cambio de integración (17 dic 2026, Claude):** con `dry`, el motor también despeja entidades solo dentro de los pasillos, y solo cuenta como palancas las señales que caen dentro de ellos (hoy cuenta todas las del recuadro). Así Marrow Bank ([acto3.md](acto3.md)), que cae dentro del recuadro pero fuera de los pasillos, no se borra, y las señales que el jugador ponga para su estación no gastan palancas. Halfway Loop usa lo mismo.
- **Spec:** `M.tallymans_valley` en `scripts/signals/ruins.lua`, igual que `tallymans_crossing` pero con `dry`, la recompensa corta y las pistas. Se registra en el Valle como `hollow_cross_valley` y se quita de la lista del patio de pruebas (`yard.register(rest)`), con el mismo id `tallymans-crossing`. Las partidas viejas de `act-1-debug` que ya tenían Tallyman's en el patio se quedan así; las nuevas lo tienen en el Valle.
- **Hecho en v0.9.10 (18 dic 2026, Claude):** construida como se describe aquí, con un cambio medido en el juego: la línea de paso empieza en −79 (y = 821) y los trenes de paso salen en −55, porque al norte de y ≈ 813–818 hay mar profundo y la tierra empieza en y ≈ 846 ([ruinas-senales.md](ruinas-senales.md)). La placa `coal-2` y la báscula de récords esperan a los récords.
- **Partidas viejas (acto II versión 5):** antes de `sig.place`, se mira si hay entidades del jugador en el recuadro. Si no hay, se pone. Si hay, no se pone, se avisa en el registro, y la placa de Emsbach (`coal-2`) va a (1500, 900) (libre más cercano) y se destapa al llegar a Emsbach (m18).
- **Al pasar el ratón por la caseta:** nombre; «Levers: 3 of 3 in use»; «Admits: rail signal, rail chain signal»; si el jugador aún no puede fabricar señales en cadena, «Rail chain signals come with Automated rail transportation (research)»; tras cada prueba fallida, lo que ya dice el motor («A through train waited 41 s; the limit is 15 s» o «Collision»). Dice qué admite cada pieza, como pide [ruinas.md](ruinas.md), sin decir cuál cambiar.
- **Al pasar el ratón por cada señal de la Compañía:** «Company signal. Takes a lever.» (ya existe en el motor).
- **Despierta (decidido; cifras del motor):** una vuelta del horario (12 trenes en unos 130 s) sin choques y sin que la línea de paso espere más de 15 s; los trenes de carbón pueden esperar, siempre antes del cruce.
- **Recompensa:** tramo al sur hasta la orilla (y = 1019). **Cambio de integración (17 dic 2026, Claude):** las dos líneas de la ruina pasan a ser vía del jugador, como Halfway Loop en el acto III, y el rótulo «To the coast» va en el extremo este de la línea de la báscula (1621, 901), de donde sale la vía vieja hacia el viaducto del estuario (y = 856, [acto3.md](acto3.md#sitios-y-coordenadas)). El tramo al sur queda como estaba decidido, aunque no lleva a ningún sitio. La báscula vuelve a pesar: se destapan `coal-2` (placa de Emsbach) y `rail-1`. Radio xS2 (ya escrito). Sin tecnología ([arbol.md](arbol.md)).
- **Cómo se llega:**
  - m18 (al entrar en Emsbach, radio 120 de (1500, 900)) gana `reveal = {"tallymans-crossing"}` y una etiqueta en el mapa; el jugador que llega a Emsbach ya está a 20 casillas de la caseta.
  - El aviso del puente (xB) también la cartografía.
  - Reloj de atasco con `lib.watch(…, after = {"hollow-cross"})`: si a los 20 min de despertar Hollow Cross el jugador no la ha encontrado, xT1 la nombra y la marca en el mapa. `lib.watch` mira `storage.ruins`; para las ruinas de señales se usa `records.awake` (sección 7).
- **Pistas nuevas (apuesta, fuera del guion; en `signals.cfg`):**

| Id | Cuándo | en | es-ES |
| --- | --- | --- | --- |
| xT1 | 20 min tras encontrarla (o tras despertar Hollow Cross sin encontrarla); `reveal` | Emsbach weighed every ton it sent out, at Tallyman's Crossing, past the channel. Rees kept the weighbridge and the signals both. He said a coal train never minded waiting, as long as it waited in the right place. | Emsbach pesaba cada tonelada que sacaba, en Tallyman's Crossing, al otro lado del canal. Rees llevaba la báscula y las señales. Decía que a un tren de carbón no le importa esperar, siempre que espere donde debe. |
| xT2 | 40 min | Rees never let the second coal train up to the crossing until the first was off the weighbridge. A train held at his signal cost the Company a minute. A train stood across the through line cost it a great deal more. | Rees nunca dejaba que el segundo tren de carbón llegara al cruce hasta que el primero salía de la báscula. Un tren parado en su señal le costaba un minuto a la Compañía. Uno atravesado en la línea de paso le costaba mucho más. |

### La placa de Emsbach (m23)

Es `coal-2`: carbón, mejor año, 1.200/min, año 19, en (1569, 895), al norte de la báscula, junto a sus muros. Se destapa al despertar Tallyman's. Al batirla: m23 y la receta del lavadero poco común. Ver secciones 2, 4 y 6.

**Apuesta (18 dic 2026, Claude, rama `records`, v0.10.0):** los récords se construyeron antes que Tallyman's en el Valle. Mientras Tallyman's no esté en el Valle (`records.in_valley`), `coal-2` y `rail-1` van a sus sitios nominales y se destapan al oír m18 (el jugador ha llegado a Emsbach), en vez de a (1500, 900) como decía el plan para partidas sin sitio. En cuanto Tallyman's entre en el Valle, esperan a que despierte; las ya destapadas siguen contando. Desde v0.10.0 (`records` junto con `tallymans`) Tallyman's está en el Valle: m18 solo destapa estas placas en una partida vieja que no pudo colocar la ruina.

### Sprites para arte

Flujo de [arte.md](arte.md): Blender a 64 px por casilla en vista 3/4, sombra aparte, sin piezas del juego base tal cual. Nunca imitar un juego concreto.

| Sprite | Tamaño | Encargo |
| --- | --- | --- |
| **Huerto de la Compañía** (`toc-farm`) | 3 × 3 (la base es una máquina de ensamblaje 2), 192 × 192 px más margen arriba | Huerto obrero de la Compañía: dos bancales de tablones con hileras de cereal (avena o cebada), una pequeña cerca de estacas y alambre, un cobertizo de herramientas con tejado de chapa ondulada en una esquina y, en el lado de la tubería de agua (norte, centro, donde la máquina tiene la toma de fluido), un pilón de piedra con una bomba de mano de hierro fundido. Encima del cobertizo, un molino de viento pequeño de aspas de chapa: es la animación de trabajo (8 fotogramas, aspas girando). Parado: cereal corto y tierra oscura; trabajando: cereal dorado (capa `working_visualisations`). Colores apagados, como el resto de la Compañía; una plaquita esmaltada con «Co.» en el cobertizo, sin logotipos reales. Rehacer también `icon-farm.png` a juego |
| **Tablón de obras** (`toc-works-board`) | 1 × 1 de colisión; dibujo de 1 × 2 casillas de alto | Tablón de madera sobre dos postes con un tejadillo a dos aguas, una chapa esmaltada arriba («THE OLD COMPANY · WORKS») y papeles clavados con chinchetas, viejos y despegados en una esquina. Una sola dirección. Variante opcional «obra hecha»: un papel nuevo, blanco, encima de los viejos. Sombra aparte. Mantener `icon-notice-board.png` o redibujarlo a juego |
| **Placa de la Compañía** (`toc-record-plate`) | 1 × 1 de colisión; dibujo de ~1,4 × 1,2 casillas | Pedestal bajo de piedra labrada con una placa de bronce atornillada en la cara frontal, con líneas grabadas que no se leen a escala de juego. Bronce pulido con verdín en los bordes |
| **Placa tapada** (`toc-record-plate-covered`) | Igual | El mismo pedestal con la placa cubierta de hollín y una lona embreada atada con cuerda |
| Icono de placa | 64 px | La placa de frente, para iconos de tecnología en capas y para el mapa |
| Botón del libro (`toc-ledger`) | 64 px, icono de interfaz | Libro de cuentas cerrado, de tapas verdes con cantos de cuero y una etiqueta |
| Banco de la Compañía (`toc-grade-bench`) | 3 × 3 | **Solo si falla la comprobación A.** Banco de ajustador con tornillo, una prensa de estampar con el sello de la Compañía y un cajón de piezas terminadas |

## Riesgos abiertos

- **Calidad fija en el resultado de una receta (comprobación A).** Si no existe en 2.1, el plan B pide un banco nuevo, un sprite y un script; el récord del mejor año se retrasa.
- **Fórmula de `get_flow_count` (comprobación C).** Si se lee mal, todas las placas se baten antes o nunca. La prueba de calibración es obligatoria antes de ajustar cifras.
- **Cifras del mejor año en el acto II.** 1.200 de carbón/min son unas 40 perforadoras eléctricas: puede que nadie la bata en el acto II. Es una meta lejana, pero hay que medirla al jugar; [records.md](records.md) ya dice que las cifras se ajustan.
- **Productividad en `rail` y `concrete` (comprobación B).** Si hace falta `allow_productivity`, el cambio se ve también fuera del escenario.
- **Tallyman's sobre el mapa real.** Comprobado en v0.9.10: la línea de la báscula no cierra ningún canal (terraplenes de unas 6 casillas en cada orilla), todos las vías quedan en tierra o en los pasillos `dry`, y la línea de paso se acortó por el norte para no rellenar mar profundo (`e2e_act2`). Hollow Cross no usa `dry` y sigue igual.
- **Sitio para el acto III en Emsbach:** resuelto al integrar. Marrow Bank va en (1585, 832), dentro del recuadro de Tallyman's y fuera de sus pasillos `dry`; depende del cambio del motor de arriba.
- **El tramo al sur de Tallyman's** no lleva a ningún sitio (el viaducto está al este, en y = 856). Se deja por ser lo decidido; se queda: **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).
- **Tallyman's dormida corta Emsbach.** Sus dos líneas cruzan la isla de lado a lado. Una vía del jugador que las cruce antes de despertarla se encuentra con los trenes fantasma. **Apuesta (18 dic 2026, Claude, v0.9.10):** se tolera; las pruebas solo corren con el jugador cerca, y al despertar las dos líneas son suyas.
- **Pistas a los 20 y 40 min.** Las partidas de prueba se perdieron a los 15 min de acabar la guía. Para Tallyman's, xT1 llega 20 min después de Hollow Cross: puede ser tarde. **Apuesta (18 dic 2026, Claude, v0.9.10):** se adelantan a 10 y 20 min, como el resto de pistas desde v0.9.6, y el reloj no corre hasta investigar Automated rail transportation. Queda medirlo en una partida de prueba.
- **Placas que distraen.** Que una placa aparezca junto a una ruina recién despierta, en plena guía de inicio, puede despistar al novato. Por eso se retrasa el aviso; aun así, conviene mirarlo en la próxima partida de prueba.
- **`act-1-debug` viejo** con Tallyman's en el patio: allí no aparece en el Valle. Solo afecta a partidas de depuración.
- **Placas de los actos III y IV:** alineadas con [acto3.md](acto3.md) y [acto4.md](acto4.md) el 17 dic; si cambian esas páginas, cambia la tabla de la sección 2.

## Histórico

- **Una etiqueta en el mapa y un rótulo por placa** (hasta v0.14.3): sustituido en v0.14.4 por una marca y un rótulo por sitio, y la marca fuera cuando el jugador ha estado allí ([Al destaparse](#al-destaparse)).

## Cambios a páginas cerradas

Para quien integre (todo **Apuesta (17 dic 2026, Claude, records-impl.md)**):

- [records.md](records.md): el mejor año del hierro (900/min, año 31) se abre en el acto IV, en el horno alto, no en el III, para que cuadre con m39. Los sitios «Ermita Pit iron works» y «Low Furnaces» pasan a ser el muro de placas de Ermita Halt; «Brickfield road» son las caleras; «Valley line depot» es Tallyman's; «Signal works» es la caseta de Hollow Cross. Los comentarios de Morwen se atan a la placa que nombra su texto. Mejor año del carbón: año 19, en Emsbach. Productos de «Company grade» para carbón, ladrillo, vía y hormigón.
- [ruinas-senales.md](ruinas-senales.md): sitio de Tallyman's en Emsbach; «tramo de vía al sur» pasa a ser un tramo corto hasta la orilla; pistas xT1 y xT2; campo `dry` en el motor.
- [radio-guion.md](radio-guion.md) y [radio.md](radio.md): xT1 y xT2 (fuera del guion); m18 cartografía Tallyman's.
- [prototipo.md](prototipo.md): acto II versión 5; quitar de «Pendiente» Tallyman's, la placa de Emsbach y los sprites cuando se hagan.
