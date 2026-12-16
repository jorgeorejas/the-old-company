# Prototipo jugable: estado

Estado a 16 dic 2026: **v0.8.1** en `main` (`mod/the-old-company/`, `factorio_version` 2.1). Cubre el acto I entero y un primer trozo del acto II (Cwm Doran). Actualiza esta página con cada PR que cambie lo que hay en el juego.

## Cómo se juega

- **Decidido (15 dic 2026, Jorge):** se juega como **escenario**; las partidas normales no se tocan. `control.lua` no hace nada si `script.level.mod_name` no es el del mod (o el del mod de pruebas). El escenario corre freeplay por debajo; el planeta del Valle está oculto y las recetas y tecnologías propias están apagadas en data y las enciende el escenario. `test/gate_freeplay_test.lua` lo comprueba.
- **Decidido (16 dic 2026, Jorge, «cada vez más escenarios»):** en Jugar > Escenarios solo aparecen:
  - `the-old-company`: «Actos I y II (prototipo)».
  - `act-1-debug`: pruebas, con kit inicial, radio con 1 min de pausa, `/toc-wake <ruina|all>` y el patio de señales.
  - Los escenarios de pruebas automáticas (`player-test`, `signal-ruins`) viven en el mod aparte `tools/factorio/test-mod/the-old-company-tests/`. **No añadir escenarios de pruebas al mod**: van ahí.
- Factorio 2.1 **no carga** mods con `factorio_version` 2.0. El código lee `mods.base` y usa `recipe.categories` / `item.fuel_categories` de 2.1.
- En el Mac de Jorge el mod está enlazado desde la carpeta de mods al repo: carga lo que haya en la rama sacada. Tras cada merge hay que dejar su checkout en `main` con `git pull`.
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
| Plano inclinado (cierre) | Cargarlo tres veces | Restaura la calzada sobre el estrecho; radio m15 (llave Railway: **pendiente**) |
| 2 ruinas menores | Con caja del archivo | Mensajes extra |

- Lámparas muertas (`toc-dead-lamp`) que pasan a lámparas normales al despertar.
- Sprites propios: lavadero, horno de cal, caldera de la Compañía, pozo inundado, bocamina, vagoneta, escombrera ([arte.md](arte.md)).
- Radio arriba a la izquierda con historial ([radio.md](radio.md)).

## Acto II: Cwm Doran (primer trozo)

**Decidido (15 dic 2026, tarjeta):** el primer prototipo del acto II es «Cwm Doran completa»: Grindle Row + Hollow Cross + castillete del pozo Maestro. Código: `layout-act2.lua`, `data-act2.lua`, `scripts/act2/`, `locale/*/act2.cfg`.

**Apuestas sin confirmar:**

- Grindle Row (690, 8): almacén 6×2 abierto y tablón (combinador constante con lo que falta). Carbón 30/min; etapa 2 tras 600 de carbón (ladrillo 20/min, calle nueva). Confianza: 1 por carbón, 2 por ladrillo; todavía no se gasta.
- Preguntas de Morwen como botones bajo el mensaje; la reacción llega en el siguiente hito después de contestar. La calle nueva toma el nombre de la respuesta a la pregunta 2.
- Pozo Maestro (860, 390), primer acertijo de circuitos: el cable de la jaula a la máquina está cortado; la máquina tira si las señales de sus cables son exactamente lo que pide la pizarra. 3 turnos (50 carbón, 5 lámparas, 50 carbón). Encontrarlo da circuit-network. Cierra el acto II (m26).
- Menas de Doran: hierro 1,2M, carbón 250k, piedra 120k, cobre 150k.
- Hollow Cross en el Valle (origen (1070, 500)); ver [ruinas-senales.md](ruinas-senales.md).

## Lecciones

- `create_entity` falla en silencio sobre agua: probar cada ruina sin ventana tras cualquier cambio de mapa.
- No dar forma a chunks nuevos en `prepare()`: `on_chunk_generated` del acto I borra los recursos después.
- Sin `require` en tiempo de ejecución (rompe `on_init`); en `mod-lua` usar `package.loaded[...]`.
- Cambiar la semilla o el terreno solo se ve en partida nueva.

## Pendiente

- Llaves del árbol (candados de railway, elevated-rail, circuit-network) — hilo en curso.
- Terreno como barrera, pantalla de inicio con mapa, mapa guardado en el escenario — hilo en curso.
- Acto II: Samar, Emsbach, Low Kessick, pan y conservas (etapa 3), gasto de Confianza.
- Récords, actos III y IV, epílogo: sin empezar.
- Tubos ocultos de las ruinas. `test/control_test.lua` (viejo) falla de antes; usar `control_test2.lua`.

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
