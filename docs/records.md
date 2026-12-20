# Récords de la Compañía

**Decidido (15 dic 2026, Jorge en el chat, «lo veo perfecto»):** todas las apuestas del boceto. Sustituye al pilar 4 del PRD donde difieran.

- Resumen original: [The Old Company — Decisiones de los récords](https://claude.ai/artifact/Cay5vTpHye6mLKNfQB6iTy)
- Boceto: [The Old Company: boceto de los récords](https://claude.ai/artifact/8CUPVCVFG71J1ZzmANmzrU) (preguntas `rec-*`)

## Decisiones

| Tema | Decisión |
| --- | --- |
| Qué cuenta | El ritmo medio sostenido (N por minuto), no el mejor minuto ni un total |
| Ventana | Media de los últimos 10 minutos, leída de las estadísticas de producción |
| Placas | 30: 12 cadenas con dos marcas cada una, más 6 récords ocultos |
| Primera marca (marca del año) | +10 % de productividad en la receta de esa cadena (cambia el «+5 % velocidad» del PRD, que no existe por receta en 2.x) |
| Segunda marca (mejor año) | Receta «Company grade» de calidad fija: poco común en actos I–II, rara en III–IV |
| Récords ocultos | 6 placas tapadas en el horno alto tras el acto IV; la cifra se revela al llegar a la mitad; dan receta legendaria; siguen activas tras el epílogo |
| Dónde se ven | Placa de bronce en la ruina de cada cadena (aparece al despertarla), el libro «The Company Ledger» y un comentario de Morwen en el primer récord de cada acto |
| Pueblos | Ningún récord mide entregas; los pueblos ya tienen su Confianza |

<table>
<tr>
<td><img src="../art/screens/records/records-halt-wall.png" width="420" alt="Muro de placas de Ermita Halt"><br><em>Las placas del muro de Ermita Halt, v0.10.0: hierro batido (63/min frente a 60), cobre contando.</em></td>
<td><img src="../art/screens/records/records-ledger.png" width="420" alt="The Company Ledger"><br><em>The Company Ledger, v0.10.0: 3 de 30 placas encontradas, 1 batida, con tu media de 10 min en barra.</em></td>
</tr>
</table>

## Coste de las recetas de calidad

| Calidad | Cuándo | Coste frente a la receta normal |
| --- | --- | --- |
| Poco común | Mejor año, actos I–II | ×2 ingredientes |
| Rara | Mejor año, actos III–IV | ×4 ingredientes |
| Legendaria | Récords ocultos | ×10 ingredientes y el doble de tiempo |

## Las 12 cadenas

| Cadena | Lugar | Acto | Marca del año | Mejor año (se abre en) |
| --- | --- | --- | --- | --- |
| Iron plate | Ermita Pit iron works | I | 60/min, año 12 | 900/min, año 31 (III) |
| Copper plate | Low Furnaces | I | 45/min | 600/min (III) |
| Coal | Ermita Pit | I | 90/min | 1200/min (II) |
| Stone brick | Brickfield road | I | 30/min | 300/min (II) |
| Steel plate | Maestro Pit | II | 20/min | 240/min (IV) |
| Rail | Valley line depot | II | 30/min | 400/min (III) |
| Electronic circuit | Signal works | II | 60/min | 1200/min (IV) |
| Concrete | Harbour wall | III | 200/min | 2000/min (IV) |
| Plastic bar | Coast refinery | III | 60/min | 600/min (IV) |
| Engine unit | Ore loader sheds | III | 10/min | 90/min (IV) |
| Advanced circuit | Blast furnace offices | IV | 30/min | 240/min (tras el IV) |
| Low density structure | Blast furnace | IV | 6/min | 45/min (tras el IV) |

Récords ocultos («Last order», entre 3 y 5 veces el mejor año): iron plate, steel plate, electronic circuit, plastic bar, advanced circuit, low density structure. Cifras y años inventados; se ajustan al probar el arco.

La báscula de Tallyman's Crossing cuenta el carbón para los récords ([ruinas-senales.md](ruinas-senales.md)).

## Descartado

- El mejor minuto suelto: se bate vaciando un cofre.
- Un total acumulado: premia esperar, no diseñar.
- +5 % de velocidad (PRD): no hay velocidad por receta en 2.x; la productividad por receta es nativa.
- Récords de entregas a pueblos: duplicaría la Confianza.
- Reinicios: ya descartados en el PRD.

## Cómo se implementa

- Ritmo: `LuaFlowStatistics` del force, ventana de 10 min.
- Productividad: tecnología oculta por cadena con el efecto `change-recipe-productivity`, marcada como investigada por script.
- Calidad: receta extra con el resultado en calidad fija, como hace el mod Quality Recipes Core.
- Los parches de productividad que ya existen en el mod («Coal washing» +20 %, «Company brickwork» +10 %) son patentes de ruina, no récords ([arbol.md](arbol.md)).

## Estado y pendiente

- **Apuesta (17 dic 2026, Claude, integración):** plan de implementación en [records-impl.md](records-impl.md). Cambios que propone a esta página: el mejor año del hierro (900/min, año 31) se abre en el acto IV, en el muro de placas de Number One, para que cuadre con m39; «Ermita Pit iron works» y «Low Furnaces» son un muro de placas en Ermita Halt; «Brickfield road» son las caleras; «Valley line depot» y la placa de Emsbach (mejor año del carbón, año 19) van en Tallyman's Crossing; «Signal works» es la caseta de Hollow Cross; «Coast refinery» es el alambique de Ebbwater ([acto3.md](acto3.md)); cada comentario de Morwen se ata a la placa que nombra su texto; ocultos a 4 veces el mejor año ([acto4.md](acto4.md)).

- **Implementada la base en v0.10.0** (rama `records`): lista de las 30 placas, placas de los actos I y II, medida, recompensas, The Company Ledger, m12 y m23 ([prototipo.md](prototipo.md#récords-de-la-compañía-v0100)). Las placas de los actos III y IV esperan a sus ruinas.
- ~~Comprobar que la API 2.x permite fijar la calidad del resultado de una receta.~~ Sí, con `quality_min = quality_max` ([epilogo-spike.md](epilogo-spike.md)).
- Ajustar cifras y años de las 30 placas al jugar el arco.
- Textos de las placas y los 4 comentarios de Morwen: hechos los de las placas y m12, m23 (v0.10.0); m32 y m39 van con los actos III y IV.
- The Company Ledger puede ir en Informatron (opcional, [mods.md](mods.md)).
