# Árbol tecnológico

**Decidido (16 dic 2026, Jorge en el hilo, «Lo veo bien»):** todas las apuestas del boceto (sin responder preguntas dentro).

- Resumen original: [The Old Company: decisiones del árbol tecnológico](https://claude.ai/artifact/57vvLmnzU9bAbEeN689k1P)
- Boceto con simulador por horas: [Árbol tecnológico de The Old Company](https://claude.ai/artifact/4dD86sSBJL8srQFvqHiZio) (preguntas `arb-*`)

El laboratorio sigue siendo el de Factorio y Space Age; la Compañía guarda ocho llaves que solo devuelven sus ruinas.

## Decisiones

- **Tres clases de nodo.** Vainilla en el laboratorio (casi todo). **Llave:** tecnología de Factorio que sale del laboratorio y solo la devuelve una ruina. **Patente:** tecnología propia (prefijo `toc-`), pequeña, regalada por una ruina o abierta por un pueblo. Sin recetas base nuevas.
- **Ocho llaves:** Railway, Elevated rail, Circuit network, Fluid wagon, Production science pack, Quality module, Rocket silo y los tres descubrimientos de planeta (cuentan como una).
- **El mapa manda antes que el candado:** el crudo solo está en la marisma de Ebbwater (acto III), así que el petróleo y la ciencia azul llegan por el disparador normal, sin candado.
- **Plano inclinado → Railway:** no hay trenes hasta cerrar el acto I; la ciencia verde sigue libre.
- **Visibilidad:** cada llave está oculta hasta que encuentras su ruina; entonces aparece con «Wake <ruina>».
- **Calidad:** los módulos de calidad llegan con el horno alto (acto IV). Durante el arco, la calidad solo viene de los récords («Company grade», [records.md](records.md)).
- **Ruinas menores:** ocho mejoras del ingeniero: +10 huecos de inventario, +15 % al andar, +25 % fabricación a mano, +4 casillas de alcance, +5 % productividad minera, +1 objeto por brazo, +10 % frenada de trenes y el plano de la zona siguiente.
- **Pueblos:** Grindle Row en la etapa 2 abre «Company bakery» (rojo + verde, 100 unidades); Low Kessick abre «Company cannery».
- **Coste:** ×1, a revisar con el diario de sesión.
- **Rama militar:** intacta (el epílogo necesita torretas contra asteroides).
- **Uranio:** no hay en el Valle; la nuclear llega en Nauvis.
- **Nombre en el juego:** «Company patent», con el texto «Recovered from <ruina>».

## Qué abre cada ruina

| Acto | Ruina o hito | Tipo | Recompensa | Efecto |
| --- | --- | --- | --- | --- |
| I | Lavadero (Pozo Ermita) | Patente | Coal washing | +20 % productividad del carbón lavado (ya en el mod) |
| I | Casa de bombas | Patente | Drained seams | +10 % productividad minera |
| I | Caleras | Patente | Company brickwork | +10 % productividad del ladrillo (ya en el mod) |
| I | 8 ruinas menores | Mejora | Una mejora del ingeniero cada una | Ver arriba |
| I | Plano inclinado (cierre) | Llave | Railway | Raíl, locomotora y vagón; 67 tecnologías dependen de ella |
| II | Hollow Cross Junction | Llave | Elevated rail | Vías elevadas |
| II | Grindle Row, etapa 2 | Pueblo | Company bakery | Aparece la investigación del pan |
| II | Tallyman's Crossing | Vía | Tramo al sur | Sin tecnología; la báscula cuenta para récords |
| II | Low Kessick, etapa 2 | Pueblo | Company cannery | Aparece la investigación de las conservas |
| II | Pozo Maestro (cierre) | Llave | Circuit network | Cables y combinadores |
| III | Marisma de Ebbwater | Mapa | Oil processing | Disparador normal: minar crudo |
| III | Muelle de Saint Orrin (por diseñar) | Llave | Fluid wagon | Vagones cisterna |
| III | Cargadero de mineral (cierre) | Llave | Production science pack | Ciencia morada; 62 tecnologías detrás |
| IV | Horno alto | Llave | Quality module | Calidad de verdad tras la decisión final |
| IV | Vieja plataforma de lanzamiento (cierre) | Llave | Rocket silo | Abre el epílogo |
| Epílogo | Upcast Station | Space Age | Space platform, space science | Disparadores normales |
| Epílogo | Llegada a Nauvis (cierre) | Llave | Vulcanus, Fulgora, Gleba | Luego Space Age normal |

## Implementación

Las llaves solo existen en el escenario: las partidas normales de Jorge no cambian.

1. Cada llave es una tecnología propia (`toc-key-railway`, etc.) con `research_trigger = {type = "scripted", trigger_description = ...}` (desde Factorio 2.0.69), los mismos efectos que la vainilla y `enabled = false` en data.
2. Al empezar el escenario se apaga la tecnología vainilla y se enciende la llave cuando se descubre su ruina.
3. Al despertar la ruina: `LuaForce.script_trigger_research(llave)` y la vainilla pasa a investigada, para que sus dependientes vuelvan a su sitio.
4. Probar sin ventana que una llave apagada no se completa sola (hubo un bug así en 2.0.66).

Precedente oficial: en Fulgora, Recycling se abre al minar una vault ruin.

## Estado

- Patentes Coal washing y Company brickwork: en el mod.
- Llaves: **sin candado todavía**: elevated-rail y circuit-network se pueden investigar antes de su ruina. Hay un hilo implementándolas (16 dic).

## Descartado

Ciencia verde detrás del plano inclinado; plano inclinado sin tecnología; llaves visibles desde el principio; calidad vainilla desde el acto III; ocultar la rama militar.

## Pendiente

- Diseñar la ruina del muelle de Saint Orrin.
- Nombres de las 8 ruinas menores y su sitio en el mapa.
- Coste exacto de bakery y cannery; multiplicador tras jugar.

## Fuentes

[FFF #376](https://direct.factorio.com/blog/post/fff-376) · [Trigger technologies](https://wiki.factorio.com/Trigger_technologies) · [ScriptedTechnologyTrigger](https://lua-api.factorio.com/latest/types/ScriptedTechnologyTrigger.html) · [Foro: prerequisitos desactivados](https://forums.factorio.com/viewtopic.php?p=673227) · [Bug 2.0.66](https://forums.factorio.com/viewtopic.php?p=680764) · [wube/factorio-data](https://github.com/wube/factorio-data) (2.1.27)
