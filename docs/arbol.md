# Árbol tecnológico

**Decidido (16 dic 2026, Jorge en el hilo, «Lo veo bien»):** todas las apuestas del boceto (sin responder preguntas dentro).

- Resumen original: [The Old Company: decisiones del árbol tecnológico](https://claude.ai/artifact/57vvLmnzU9bAbEeN689k1P)
- Boceto con simulador por horas: [Árbol tecnológico de The Old Company](https://claude.ai/artifact/4dD86sSBJL8srQFvqHiZio) (preguntas `arb-*`)

El laboratorio sigue siendo el de Factorio y Space Age; la Compañía guarda ocho llaves que solo devuelven sus ruinas.

## Decisiones

- **Tres clases de nodo.** **Del juego base:** en el laboratorio (casi todo). **Llave:** tecnología de Factorio que sale del laboratorio y solo la devuelve una ruina. **Patente:** tecnología propia (prefijo `toc-`), pequeña, regalada por una ruina o abierta por un pueblo. Sin recetas base nuevas.
- **Ocho llaves:** Railway, Elevated rail, Circuit network, Fluid wagon, Production science pack, Quality module, Rocket silo y los tres descubrimientos de planeta (cuentan como una).
- **El mapa manda antes que el candado:** el crudo solo está en la marisma de Ebbwater (acto III), así que el petróleo y la ciencia azul llegan por el disparador normal, sin candado.
- **Plano inclinado → Railway:** no hay trenes hasta cerrar el acto I; la ciencia verde sigue libre.
- **Visibilidad:** cada llave está oculta hasta que encuentras su ruina; entonces aparece con «Wake <ruina>».
- **Excepción, Railway (apuesta, 17 dic 2026, Claude, v0.9.9):** la llave de Railway se ve desde el principio, bloqueada con «Wake the Ermita Incline». Un veterano de la quinta ronda de partidas a ciegas buscó trenes al minuto 55, la encontró cerrada y nada decía qué ruina la devolvía. Revisa, solo para esta llave, el descarte «llaves visibles desde el principio» (abajo): es la llave que el jugador busca antes, y su texto lleva a la ruina. Las demás siguen ocultas hasta encontrar su ruina. Código: `shown = true` en `key-list.lua`. Se queda así: **apuesta (19 dic 2026, Claude; Jorge delegó)**, [decisiones.md](decisiones.md#19-dic-2026-castellano-y-decisiones-abiertas-v0146).
- **Calidad:** los módulos de calidad llegan con el horno alto (acto IV). Durante el arco, la calidad solo viene de los récords («Company grade», [records.md](records.md)).
- **Ruinas menores:** ocho mejoras del ingeniero: +10 huecos de inventario, +15 % al andar, +25 % fabricación a mano, +4 casillas de alcance, +5 % productividad minera, +1 objeto por brazo, +10 % frenada de trenes y el plano de la zona siguiente.
- **Pueblos:** Grindle Row en la etapa 2 abre «Company bakery» (rojo + verde, 100 unidades de 30 s; **apuesta, 18 dic 2026, Claude, v0.10.1:** 50 unidades de 15 s, investigables en la oficina de dibujo del pueblo, un laboratorio sin corriente junto al almacén, ver [pueblos.md](pueblos.md)); Low Kessick abre «Company cannery» (mismo coste).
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
| I | Plano inclinado (cierre) | Llave | Railway | Vía, locomotora y vagón; 67 tecnologías dependen de ella |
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
| Epílogo | Llegada a Nauvis (cierre) | Llave | Vulcano, Fulgora, Gleba | Luego Space Age normal |

<table>
<tr>
<td><img src="../art/icons/tech-coal-washing.png" width="128" alt="Icono de la patente Coal washing"><br><em>Patente Coal washing (lavadero), icono del mod, v0.3.1.</em></td>
<td><img src="../art/icons/tech-company-brickwork.png" width="128" alt="Icono de la patente Company brickwork"><br><em>Patente Company brickwork (caleras), icono del mod, v0.3.1.</em></td>
<td><img src="../art/screens/act2-trains/act-goals-incline-window.png" width="240" alt="Ventana de metas: el plano inclinado devuelve Railway"><br><em>Una llave devuelta: al despertar el plano inclinado, la ventana de metas dice que ha devuelto Railway, v0.9.8.</em></td>
</tr>
</table>

## Implementación (v0.9.1, PR 29)

Las llaves solo existen en el escenario: las partidas normales de Jorge no cambian.

- `mod/the-old-company/key-list.lua`: la lista de llaves (id, tecnologías del juego base, ruina que la muestra). La leen data y control.
- `data-final-fixes.lua`: crea `toc-key-<id>` por llave, con `research_trigger = {type = "scripted"}` (Factorio 2.0.69+), los efectos de la tecnología del juego base, `enabled = false` y oculta.
- `scripts/keys.lua`, solo en el escenario:
  - `setup()` (al empezar y al actualizar el mod): apaga y oculta cada tecnología del juego base con llave que aún no esté investigada; lo que depende de ella queda bloqueado. Una partida vieja que ya la tenía cuenta como devuelta.
  - `tick()` (cada segundo): muestra la llave cuando su ruina cuenta como encontrada (`keys.finders` en `control.lua`: plano inclinado y pozo Maestro por su `discovered_tick`; Hollow Cross al acercarse a 110 casillas).
  - `grant(nombre_vainilla)`: completa la llave con `LuaForce.script_trigger_research`, deja investigada la tecnología del juego base y avisa en el chat («Company patent recovered»). `lib.grant_tech` pasa por aquí, así que una ruina que dé una tecnología con llave la devuelve por su llave.
- Textos en `[toc-key]` de `locale/en` y `locale/es-ES` (nombre, descripción y texto del disparador). `test/locale_check.py` comprueba los de cada llave de `key-list.lua`.
- Para añadir una llave: una línea en `key-list.lua`, sus textos en los dos idiomas y `lib.grant_tech("<vainilla>")` donde despierte su ruina (y un `finder` en `control.lua` si se muestra al encontrarla).
- Pruebas: `node test/run.js test/keys_test.lua` (cerrar, mostrar, devolver, los tres planetas, partida vieja), `test/data_test.lua` (las llaves en data, 2.0 y 2.1), `e2e_act1` (railway, circuit-network y ciencia morada cerradas al empezar; el plano inclinado devuelve railway) y `e2e_act2` (Hollow Cross devuelve elevated-rail por su llave).
- `lib.keys` lo pone `control.lua` al cargar; `lib.grant_tech` y `signals/geo.lua` lo usan (nunca `require` en tiempo de ejecución, y no hay que leer `package.loaded`: Factorio guarda los módulos como `__the-old-company__/scripts/keys.lua`). La lista se llama `key-list.lua` porque `require("keys")` desde `scripts/keys.lua` se cargaba a sí mismo.
- En 2.1 la tecnología `rail-signals` ya no existe: las señales vienen en `automated-rail-transportation`.

Precedente oficial: en Fulgora, Recycling se abre al minar una vault ruin.

## Estado

- Patentes Coal washing y Company brickwork: en el mod. Desde v0.9.9 (apuesta, 17 dic 2026, Claude) no se ven en el árbol hasta que su ruina las da: en gris confundieron en las rondas 1, 2 y 5 de partidas a ciegas («Coal washing» bloqueada parecía «aún no puedo hacer el lavadero», aunque la receta se sabe desde el principio). Las llaves del juego base no cambian.
- **Sin Space Age (apuesta, 20 dic 2026, Claude, v0.14.9):** las llaves de investigaciones que no están en la partida (Elevated rail, del mod `elevated-rails`; Quality module, de `quality`; los planetas, de `space-age`) no existen: `data-final-fixes.lua` solo crea `toc-key-<id>` si la investigación está en la partida. Al despertar su ruina, `keys.grant` la da por devuelta sin decir nada en el chat (antes salía el aviso con una llave desconocida). Hollow Cross se construye a nivel ([ruinas-senales.md](ruinas-senales.md#sin-space-age-trazado-a-nivel-v0149)). Prueba: `keys_test` y `e2e_vanilla`.
- Llaves (v0.9.1): Railway vuelve con el plano inclinado, Elevated rail con Hollow Cross y Circuit network al encontrar el pozo Maestro. Fluid wagon, Production science pack, Quality module, Rocket silo y los tres planetas están cerradas hasta que existan sus ruinas.
- Patente Drained seams, mejoras de las ruinas menores e investigaciones de los pueblos: sin hacer.

## Descartado

Ciencia verde detrás del plano inclinado; plano inclinado sin tecnología; llaves visibles desde el principio; calidad de Space Age desde el acto III; ocultar la rama militar.

## Pendiente

- **Apuesta (17 dic 2026, Claude, integración):** el muelle de Saint Orrin ya está diseñado ([acto3.md](acto3.md#ruina-2-el-muelle-de-saint-orrin-saint-orrin-quay)). Sitios para `key-list.lua`: fluid-wagon → `orrin-quay`, production-science-pack → `staithe`, quality-module → `furnace` (se da en la decisión), rocket-silo → `launchpad`; planets se muestra al subir a Upcast ([acto4.md](acto4.md#llaves-y-patentes), [epilogo-impl.md](epilogo-impl.md)). Patentes nuevas: Marsh wells, Number One drawings, Upcast propellant. El texto del disparador de Quality module tiene que pasar a «Decide at the blast furnace».

- Diseñar la ruina del muelle de Saint Orrin.
- Nombres de las 8 ruinas menores y su sitio en el mapa.
- Coste exacto de bakery y cannery; multiplicador tras jugar.

## Fuentes

[FFF #376](https://direct.factorio.com/blog/post/fff-376) · [Trigger technologies](https://wiki.factorio.com/Trigger_technologies) · [ScriptedTechnologyTrigger](https://lua-api.factorio.com/latest/types/ScriptedTechnologyTrigger.html) · [Foro: prerequisitos desactivados](https://forums.factorio.com/viewtopic.php?p=673227) · [Bug 2.0.66](https://forums.factorio.com/viewtopic.php?p=680764) · [wube/factorio-data](https://github.com/wube/factorio-data) (2.1.27)
