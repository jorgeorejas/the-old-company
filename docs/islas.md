# El Valle por islas (histórico)

> **Histórico.** Sustituido el 16 dic 2026 por el terreno de Nauvis con semilla 8960000 ([mapa.md](mapa.md)). Se deja para entender el código y las capturas de esos días (PR 23 y 24).

- Boceto: [The Old Company: el Valle por islas](https://claude.ai/artifact/FZ9HoksS9rhtBQ8aXpzhPp) (preguntas `isl-*`: forma, cuántas, acantilados, canal, cruces, a pie, mar, recinto, hornear, migrar). Jorge contestó en el chat, no dentro.

## Qué se decidió

- **Decidido (15 dic 2026, Jorge en el hilo «Diseñar el Valle como islas»):** mapa orgánico al estilo del juego, «no forcemos un valle», con acantilados como barreras además del mar. Sustituía al río, las laderas, los puentes, el vado y la garganta; los actos, ruinas, pueblos y menas seguían igual.
- **Decidido (15 dic, «Dale»):** generar con semilla fija más anclas; probar semillas en el Mac de Jorge y enseñarle las tres mejores; empezar por los actos I y II; bloquear solo lo que hace barrera (no quitar relleno ni explosivos del todo, al revés que Story Missions).
- **Decidido (16 dic, tarjeta):** semilla 4701609 (88 de 600 pasaban). Alternativas 4879652 y 3888804.

## Cómo se hizo (PR 23, v0.8.0)

- `terrain.lua` con expresiones de ruido propias (`toc_valley_elevation`, `anchor`, `strait`, `cliffiness`): estrecho en x = −430 + 0,1·y, media anchura 90, solo forzado cerca del cruce.
- Mar profundo propio (`toc-ermita-deep-water`, sin relleno ni pilares); bajío `toc-shoal` bajo la vía; el plano inclinado restauraba la calzada (`mapgen.restore_causeway`).
- Textos: gorge pasó a Ermita Sound / Estrecho de Ermita; ledge, a causeway / calzada (en y es-ES).
- `tools/factorio/seeds.py` ordenaba semillas con `calculate_tile_properties` sin generar chunks.

## Por qué se dejó

El 16 dic Jorge pidió «inspirarnos mucho en cómo lo hace Story Missions, que es muy natural». El PR 24 (cartografiar del inicio al estrecho) se cerró sin mergear y el plano se movió sobre Nauvis tal cual (PR 25).
