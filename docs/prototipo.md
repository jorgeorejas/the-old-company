# Prototipo jugable: estado

Estado a 16 dic 2026: **v0.9.5** en `main` (`mod/the-old-company/`, `factorio_version` 2.1). Cubre el acto I entero y un primer trozo del acto II (Cwm Doran). Actualiza esta página con cada PR que cambie lo que hay en el juego.

## Cómo se juega

- **Decidido (15 dic 2026, Jorge):** se juega como **escenario**; las partidas normales no se tocan. `control.lua` no hace nada si `script.level.mod_name` no es el del mod (o el del mod de pruebas). El escenario corre freeplay por debajo; el planeta del Valle está oculto y las recetas y tecnologías propias están apagadas en data y las enciende el escenario. `test/gate_freeplay_test.lua` lo comprueba.
- **Decidido (16 dic 2026, Jorge, «cada vez más escenarios»):** en Jugar > Escenarios solo aparecen:
  - `the-old-company`: «Actos I y II (prototipo)».
  - `act-1-debug`: pruebas, con kit inicial, radio con 1 min de pausa, `/toc-wake <ruina|all>` y el patio de señales.
  - Los escenarios de pruebas automáticas (`player-test`, `signal-ruins`) viven en el mod aparte `tools/factorio/test-mod/the-old-company-tests/`. **No añadir escenarios de pruebas al mod**: van ahí.
- Factorio 2.1 **no carga** mods con `factorio_version` 2.0. El código lee `mods.base` y usa `recipe.categories` / `item.fuel_categories` de 2.1.
- En el Mac de Jorge el mod está enlazado desde la carpeta de mods al repo: carga lo que haya en la rama sacada. Tras cada merge hay que dejar su checkout en `main` con `git pull`.
- **Apuesta (16 dic 2026, Claude, a partir de «quiero que al principio te lleve un poco de la mano», Jorge tras jugar v0.9.4):** guía de inicio. Una ventana pequeña a la derecha de la radio da un paso cada vez, con su número («1 de 8»), una flecha amarilla junto al jugador hacia el sitio (si está a más de 40 casillas) y una marca en el mapa. Los pasos: ir al lavadero, mirar la ruina, fundir hierro, fabricar y poner la pieza que falta, dejar que despierte, montar el vapor en el estanque, investigar Automatización e ir a la casa de bombas y las caleras (que se marcan en el mapa al llegar a ese paso). Un paso ya hecho se salta. Al terminar dice que desde ahí guían la radio y el plano, y se cierra al minuto. Va aparte de la radio porque Morwen nunca explica mecánicas ([radio.md](radio.md)), y nunca nombra la pieza que falta en una ruina ([ruinas.md](ruinas.md)). Se quita en Ajustes > Ajustes de mods («Guía de inicio», por jugador). Código: `scripts/guide.lua`; textos: `locale/*/guide.cfg`. Capturas en el PR 37.
- Órdenes: `/toc-goto <ruina|gorge>`, `/toc-goto-washery`, `/toc-status`, `/toc-radio`, `/toc-wake`, `/toc-feed`; señales: `/toc-sig-goto`, `/toc-sig-status`, `/toc-sig-wake`.

## Textos

**Decidido (15 dic 2026):** todo el texto en `locale/` (radio.cfg, ui.cfg, act2.cfg, signals.cfg, the-old-company.cfg), en inglés (`en`) y español (`es-ES`) siempre en paralelo. Nunca cadenas en Lua. `python3 test/locale_check.py` falla si falta una clave en algún idioma. Los idiomas principales de Factorio se añaden al final.

## Acto I: Ermita Head (completo)

Mapa: ver [mapa.md](mapa.md). Inicio en la Cápsula (−910, −310), modo pacífico, menas finitas.

| Ruina | Qué hay que hacer | Recompensa |
| --- | --- | --- |
| Lavadero (primera) | Poner el lavadero (hueco 3×3; horno + 5 engranajes + 5 tubos) y darle carbón | Patente Coal washing (+20 %) y radio |
| Casa de bombas | Bomba en el pozo inundado; drena en menos de 1 min | Radio (patente Drained seams: **pendiente**) |
| Caleras | Taladros en la cantera de caliza junto a la cinta; hornos por ritmo (10 s) | Patente Company brickwork (+10 %) |
| Plano inclinado (cierre) | Cargarlo tres veces | Restaura la calzada sobre el estrecho; radio m15 y devuelve la llave Railway (sin trenes antes) |
| 2 ruinas menores | Con caja del archivo | Mensajes extra |

- **Apuesta (16 dic 2026, Claude, hilo «hasta que sea jugable»):** la casa de bombas y las caleras no tenían pistas de atasco (el guion aprobado solo las daba para las ruinas grandes), aunque la regla común de [ruinas.md](ruinas.md) las pide en todas. Ahora la radio da xP1/xP2 y xL1/xL2 a los 20 y 40 min de encontrarlas ([radio-guion.md](radio-guion.md)).
- **Apuesta (16 dic 2026, Claude, mismo hilo):** tras el lavadero nada llevaba al jugador a las demás ruinas: la casa de bombas, las caleras y el plano inclinado quedan fuera de lo cartografiado al empezar, y sus mensajes con `reveal` salían al despertarlas o a los 20 min de haberlas encontrado. Ahora, si el jugador aún no ha encontrado una ruina, su reloj de atasco empieza cuando despiertan las anteriores (casa de bombas y caleras tras el lavadero; plano inclinado tras las dos), y la primera pista la nombra y la marca en el mapa (xP1, xL1, m13). En la partida completa automática llegan a los 30, 10 y 20 min.
- Lámparas muertas (`toc-dead-lamp`) que pasan a lámparas normales al despertar.
- Sprites propios: lavadero, horno de cal, caldera de la Compañía, pozo inundado, bocamina, vagoneta, escombrera ([arte.md](arte.md)).
- Radio arriba a la izquierda con historial ([radio.md](radio.md)).

## Acto II: las tres cuencas

**Decidido (15 dic 2026, tarjeta):** el primer prototipo del acto II es «Cwm Doran completa»: Grindle Row + Hollow Cross + castillete del pozo Maestro. Código: `layout-act2.lua`, `data-act2.lua`, `scripts/act2/`, `locale/*/act2.cfg`.

**Apuestas sin confirmar:**

- Grindle Row (690, 8): almacén 6×2 abierto y tablón (combinador constante con lo que falta). Carbón 30/min; etapa 2 tras 600 de carbón (ladrillo 20/min, calle nueva). Confianza: 1 por carbón, 2 por ladrillo; todavía no se gasta.
- Preguntas de Morwen como botones bajo el mensaje; la reacción llega en el siguiente hito después de contestar. La calle nueva toma el nombre de la respuesta a la pregunta 2.
- Pozo Maestro (860, 390), primer acertijo de circuitos: el cable de la jaula a la máquina está cortado; la máquina tira si las señales de sus cables son exactamente lo que pide la pizarra. 3 turnos (50 carbón, 5 lámparas, 50 carbón). Encontrarlo devuelve la llave Circuit network ([arbol.md](arbol.md)). Cierra el acto II (m26).
- Menas de Doran: hierro 1,2M, carbón 250k, piedra 120k, cobre 150k.
- Hollow Cross en el Valle (origen (1070, 500)); ver [ruinas-senales.md](ruinas-senales.md).

### Samar, Emsbach y Low Kessick (v0.9.0, hilo «Completar el acto II»)

Código: `layout-act2.lua` (`south`, `low_kessick`), `scripts/act2/terrain.lua` (parte sur, con su propia memoria de chunks), `scripts/act2/village.lua` (ya sirve para varios pueblos), `scripts/act2/works.lua` (tablón de obras), `data-act2.lua` (grano, pan, conservas, huerto, patentes), `locale/*/act2-south.cfg`. Versión del acto II en partida: 4 (las partidas viejas reciben el sur al cargar).

**Decidido (16 dic 2026, Jorge en tarjeta):** la Confianza se gasta en un **tablón de obras con botón** junto a cada obra rota de la Compañía. Te acercas, una ventana dice qué es, cuánto cuesta y cuánta Confianza tienen los pueblos; «Ask the villages» la gasta y una cuadrilla la rehace en un minuto. Nunca se cambia por objetos.

**Apuestas sin confirmar:**

- **Samar** (cobre, Asturias) es el sur de la misma isla que Cwm Doran; **Emsbach** (carbón y piedra, Ruhr) es la tierra al este, al otro lado del canal de Kessick. Sitios leídos del mapa de la semilla 8960000 (`art/screens/nauvis/valley-8960000.png`).
- **Ramal sur de la vía vieja**: sale de la troncal en (950, −24), baja entre el pozo Maestro y Hollow Cross, pasa por Low Kessick y cruza el canal en recto (y = 840) hasta Emsbach (1500, 880).
- **Puente de Emsbach** (primera obra del tablón): roto, es un bajío que se vadea (x 1296–1424). Cuesta **1.500 de Confianza**; al rehacerlo queda terraplén con vía recta puesta de lado a lado. Ojo: al sur del canal (y ≈ 900–990) hay una franja de playa natural por la que también se puede tender vía; el puente es el atajo de la línea vieja, no una barrera total.
- **Menas**: Samar cobre 1,4M (1170, 930), carbón 200k, piedra 80k; Emsbach carbón 1,2M (1510, 950), piedra 150k.
- **Low Kessick** (1060, 770), con apeadero en la vía: mismo almacén y tablón de pedidos que Grindle Row, 3 filas de casas (8, 6, 5). Manía: deja una luz tenue en todas las ventanas desde el principio («por los que no subieron») y paga **doble Confianza por las conservas**. En la etapa 2 abre la patente «Company cannery».
- **Grindle Row**: las filas 2 y 3 pasan al oeste de la bahía (la fila 2 vieja caía en el agua en el mapa de Nauvis; las partidas que ya la tenían la conservan). Manía: el pan por debajo del **75 %** de frescura paga media Confianza (el resto de pueblos, 50 %). En la etapa 2 abre «Company bakery».
- **Etapas en el prototipo**: 1 carbón (crece tras 600), 2 + ladrillo (crece tras 600 ladrillos), 3 + pan y conservas (fila 3). La 4 (piezas) espera a la costa.
- **Pan y conservas**: el **huerto de la Compañía** (máquina de ensamblaje 2 con receta fija, aún sin sprite propio) da 4 de grano con 20 de agua en 20 s; el pan se hornea en cualquier horno (2 grano → 1 pan); las conservas, en ensambladora (2 grano + 1 placa de hierro → 2). Consumo: pan 10/min (4 de Confianza), conservas 5/min (6). Caducan solo con Space Age (pan 30 min, conservas 3 h; lo podrido se queda en el almacén para que el jugador se lo lleve). Los pueblos gastan primero lo más pasado.
- **Patentes**: «Company bakery» (huerto, grano, pan) y «Company cannery» (conservas; requiere la panadería), 100 × (roja + verde) cada una, ocultas hasta que el pueblo las pide.
- **Radio**: m17 al entrar en Samar, m18 en Emsbach (texto del guion aprobado); xB, nuevo fuera del guion, cuando los pueblos acaban el puente.
- Depuración: `/toc-goto lowkessick|emsbach|bridge`, `/toc-trust [N]`, `/toc-feed` llena los dos pueblos.

## Lecciones

- Un elemento de interfaz no puede llamarse como una propiedad de LuaGuiElement (`text`, `caption`…): la ventana del tablón de obras se llamaba `text` y cerraba la partida al acercarse al puente de Emsbach (arreglado en 0.9.3). Solo lo pilló la partida completa con jugador (`e2e_playthrough`).

- `create_entity` falla en silencio sobre agua: probar cada ruina sin ventana tras cualquier cambio de mapa.
- No dar forma a chunks nuevos en `prepare()`: `on_chunk_generated` del acto I borra los recursos después.
- Sin `require` en tiempo de ejecución (rompe `on_init`); en `mod-lua` usar `package.loaded[...]`.
- Cambiar la semilla o el terreno solo se ve en partida nueva.

## Pendiente

- Terreno como barrera, pantalla de inicio con mapa, mapa guardado en el escenario — hilo en curso.
- Acto II: sprite propio del huerto y del tablón de obras; Tallyman's Crossing (ruina de señales 2) y la placa de récord de Emsbach (m23) sin colocar en Emsbach. Plan, encargo de sprites y pruebas en [records-impl.md](records-impl.md#10-restos-del-acto-ii). Falta un capítulo de metas para el acto II (las partidas de prueba se perdieron al acabar la guía de inicio).
- Récords: sin empezar; plan en [records-impl.md](records-impl.md).
- Acto III: sin empezar; diseño en [acto3.md](acto3.md).
- Acto IV: sin empezar; diseño en [acto4.md](acto4.md).
- Epílogo: sin empezar; plan en [epilogo-impl.md](epilogo-impl.md).
- Piezas comunes que piden esas cuatro páginas y no existen: la placa de hueco `toc-gap-<an>x<al>` (también para los huecos del acto I), los capítulos de metas con el ajuste «Act goals», `lib.watch` con condición de investigación, el campo `dry` del motor de señales, la prohibición de planos dentro de las ruinas y el indicador LIVE de la radio.
- **Orden de construcción propuesto (apuesta, 17 dic 2026, Claude, integración).** Un PR por línea; cada uno con sus pruebas y capturas:
  1. Placa de hueco `toc-gap-<an>x<al>`, también en el lavadero y la casa de bombas; el hover de la casa de bombas y las caleras dice qué falta y qué investigación pide (Fluid handling para la bomba).
  2. Capítulos de metas con el ajuste «Act goals», `lib.watch` con condición de investigación y empujón a los 8 min; primer capítulo: el resto del acto I y el acto II (lo que falló en las partidas de prueba).
  3. Prueba de riesgo del epílogo, sin contenido: el Valle sin ocultar, una plataforma en su órbita, ruta a Nauvis, subir en un cohete con `toc-upcast-boarding` y `cargo_pod_destination` exacto ([epilogo-impl.md](epilogo-impl.md#riesgos-abiertos), riesgos 1–3). Si falla, cambia el final antes de construir los actos III y IV.
  4. Motor de señales con `dry` y Tallyman's Crossing en Emsbach (acto II versión 5), xT1/xT2.
  5. Récords, base: comprobaciones A–E, `record-list.lua`, placas de los actos I y II, muro de Ermita Halt, The Company Ledger, m12 y m23, calibración.
  6. Récords, recompensas: `toc-record-*` y `toc-grade-*` (o el banco del plan B).
  7. Terreno de los actos III y IV y un solo horneado del mapa; `nauvis_seeds` con las dos cajas; plano del Valle redibujado.
  8. Acto III, entrada: `act3.setup/open`, viaducto, Halfway Loop acortada, Marrow Bank y Saint Orrin, m27–m30 con el giro LIVE, etapa 4 de todos los pueblos.
  9. Acto III, petróleo: pozos de Ebbwater, Ebbwater, muelle de Saint Orrin, llave Fluid wagon.
  10. Acto III, cierre: cargadero y mareógrafo, llave Production science pack, m31–m35; Thornfell aparte si el PR crece.
  11. Acto IV, recinto y horno: tapia, puerta, postigo, calzada, libro y pregunta 4, cuatro estaciones y tablero, hueco de la escoria, m36–m41.
  12. Acto IV, decisión: mando, pregunta 5, ventana y efectos de los dos finales, llave Quality module.
  13. Vieja plataforma de lanzamiento y paso a Upcast (`epilogue.start`, el hueco del oxidante, preguntas 6, E1–E6).
  14. Los dos finales en órbita, vuelo, victoria y postales.
  15. `e2e_playthrough` y `e2e_soak` del arco entero.
- Tubos ocultos de las ruinas. `test/control_test.lua` (viejo) falla de antes; usar `control_test2.lua` (al día desde 0.9.2: anda hasta Grindle Row en su sitio de Nauvis).

## Historial de versiones

| Versión | Fecha | Qué trajo |
| --- | --- | --- |
| 0.4.0 | 15 dic | Primera versión que carga en el Mac de Jorge (radio, `/toc-status`) |
| 0.4.1 | 15 dic | Escenario de pruebas act-1-debug |
| 0.5.0 | 15 dic | Todo el texto en locale, en y es-ES |
| 0.5.2 | 15 dic | Suelo gastado, chimenea, historial de radio |
| 0.5.7–0.5.8 | 15 dic | Casa de bombas y caleras arregladas |
| 0.5.10–0.5.11 | 15 dic | Horno de cal y sprites propios (caldera, pozo, bocamina, vagoneta, escombrera) |
| 0.7.0 | 15 dic | Acto II, fases 1 y 2 (PR 15) |
| 0.7.2 | 15 dic | Ruinas de señales y Hollow Cross en el Valle (PR 19) |
| 0.7.4 | 15 dic | Río y menas con formas naturales (PR 22, histórico) |
| 0.8.0 | 16 dic | Valle por islas (PR 23, histórico) |
| 0.8.1 | 16 dic | Terreno de Nauvis 8960000 (PR 25), capturas y jugador sin ventana (PR 26–27), menos escenarios (PR 28) |
| 0.9.0 | 16 dic | Samar, Emsbach, Low Kessick, pan y conservas, tablón de obras (puente de Emsbach) |
| 0.9.1 | 16 dic | Llaves del árbol tecnológico: railway, elevated-rail y circuit-network vuelven con sus ruinas; cinco más cerradas (PR 29) |
| 0.9.2 | 16 dic | Auditoría de jugabilidad del escenario real (`e2e_progress`, `e2e_soak`); pistas de atasco en la casa de bombas y las caleras |
| 0.9.3 | 16 dic | Partida completa automática de los actos I y II con jugador (`e2e_playthrough`); arreglado el cierre de la partida al abrir el tablón de obras; la radio lleva a cada ruina siguiente |
| 0.9.4 | 16 dic | La partida completa automática fabrica e investiga de verdad (solo la mena se da como picada a mano); estanque junto a la Cápsula para la primera máquina de vapor ([mapa.md](mapa.md)) |
| 0.9.5 | 16 dic | Guía de inicio: un paso cada vez, con flecha y marca en el mapa, hasta llegar a la casa de bombas y las caleras (apuesta) |
