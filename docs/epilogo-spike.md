# Epílogo: prueba de riesgos (spike)

Antes de construir los actos III y IV, una prueba corta comprueba en el juego (Factorio 2.1.25 con Space Age, sin ventana y sin sonido) cada API de la que depende el diseño del epílogo: [epilogo.md](epilogo.md) y, en la rama `design-acts`, `epilogo-impl.md` (sus «Riesgos abiertos»), `acto4.md` (la vieja plataforma de lanzamiento) y `records-impl.md` (comprobaciones A y C).

**Apuesta (17 dic 2026, Claude, epilogo-spike.md):** los cambios de diseño de esta página. Jorge delegó estas decisiones el 17 dic 2026. Los resultados (PASS/FAIL) son medidas, no apuestas.

## Cómo se ejecuta

```sh
python3 -m tools.factorio.e2e_epilogue_spike
```

- `factorio --test-scenario the-old-company-tests/epilogue-spike` con un jugador, sin ventana y con `--disable-audio`. Unos 22 s para unos 12 min de juego.
- El escenario está en el mod de pruebas: `tools/factorio/test-mod/the-old-company-tests/scenarios/epilogue-spike/` (`spike.lua` hace las comprobaciones). El mod del juego corre su escenario normal a la vez (Valle, ruinas, llaves), como en la partida real; el Valle se genera al empezar (este escenario no lleva el mapa guardado).
- Lo que hace falta en la etapa de datos va en un segundo mod de pruebas, `tools/factorio/test-mod/the-old-company-spike/`: el planeta `toc-valley` sin ocultar, la conexión `toc-valley-nauvis` (6.000 km), la tecnología oculta de permiso para subir, una copia del silo y cuatro recetas de calidad fija. Solo lo carga este script, en su propia carpeta (`.factorio-test/epilogue-spike/`); las demás pruebas no lo ven y el mod del juego no cambia.
- Resultados en `.factorio-test/epilogue-spike/data/script-output/toc-test/epilogue-spike.json`.

## Resultado (17 dic 2026)

38 de 42 comprobaciones pasan. Ningún riesgo tumba el epílogo; los cuatro fallos piden cambios pequeños (abajo).

| Riesgo | Qué se probó | Resultado | API que funciona |
| --- | --- | --- | --- |
| A. Planeta del Valle | Quitar `hidden` a `toc-valley`, conexión Valle–Nauvis, superficie del Valle unida al planeta, desbloqueo | **PASS** (5/5) | `planet.hidden = nil` en datos; `space-connection` con `icons`; `force.unlock_space_location("toc-valley")`; `game.planets["toc-valley"].create_surface()` deja `surface.planet` puesto |
| B. Upcast Station | Crear la plataforma sobre el Valle, centro de mando, centro de mando indestructible, en pausa, horario a Nauvis, vuelo y llegada | **PASS** (6/6) | `force.create_space_platform{name, planet = "toc-valley", starter_pack}`, `apply_starter_pack()`, `hub.destructible = false`, `paused`, `schedule = {current = 1, records = {{station = "nauvis"}}}`; con 2 propulsores: `on_the_path` y llega en 1.704 ticks |
| C. Silo y subir al jugador | Copia del silo, `rocket_parts` escrito, cohete listo, permiso, subir, lanzar, llegar a Upcast | **PASS** en lo que pide el diseño (6/8); **FAIL** subir con la tecla (no se puede simular) y el evento de subida | `pad.rocket_parts = 30` (se lee 30 de 50); con 50 y corriente, cohete listo en 889 ticks; tecnología con `unlock-travel-to-space-platforms` → `force.unlock_travel_to_space_platforms = true`; `pad.launch_rocket({type = station, station = hub}, character)` sube al jugador y llega a Upcast con su personaje |
| D. Cápsula a un punto exacto | `hub.create_cargo_pod()`, 20 placas, destino en el Valle con y sin `land_at_exact_position` | **PASS** (2/2) | Cae a 0,03 casillas del punto pedido; sin la opción, a 8–12 casillas. Deja un `cargo-pod-container` con la carga en el punto |
| E. Llave de planetas | Que las llaves del mod bloqueen `planet-discovery-*` y que la llave las devuelva | **PASS** (2/2) | `keys.setup` ya las bloquea (`add_research` devuelve `false`); `script_trigger_research(toc-key-planets)` con la tecnología ya habilitada abre Vulcano, Fulgora y Gleba |
| F. Victoria y postales | Victoria del juego base apagada, textos propios, estado de victoria, seguir jugando | **PASS** (4/4) | `remote.call("space_finish_script", "set_no_victory", true)`; `game.set_win_ending_info{title, message, bullet_points, final_message, image_path}`; `game.set_game_state{game_finished, player_won, can_continue, victorious_force}`; 600 ticks después el juego sigue (`finished_but_continuing = true`), así que las postales pueden llegar |
| G. Calidad fija y estadísticas (records-impl A y C) | Cuatro máquinas con recetas de calidad fija (con y sin módulos de calidad); flujo de 60/min durante 11 min | **PASS** con `quality_min`/`quality_max` (5/7); **FAIL** con `quality_change` | Resultado `{quality_min = "uncommon", quality_max = "uncommon"}`: 60 de 60 poco comunes, también con 2 módulos de calidad 3. `get_flow_count{count = false, precision_index = ten_minutes}` = 59,99 (unidades por minuto); `count = true` = 599,9 (total de la ventana). Un nombre sin calidad lee solo la calidad normal |
| H. Cables en postes bloqueados | Postes y un cofre con `minable_flag`, `operable` y `destructible` en `false`; el jugador arrastra el cable rojo | **PASS** (5/5) | `player.drag_wire` (la acción del cursor) quita y pone el cable igual que en postes libres; `disconnect_from` por script también |

### Las comprobaciones una a una

| Riesgo | Comprobación | Resultado | Prueba |
| --- | --- | --- | --- |
| A | El planeta existe y no está oculto | PASS | `hidden=false` |
| A | La superficie del Valle es la del planeta | PASS | `surface.planet=toc-valley` |
| A | Conexión Valle–Nauvis | PASS | `from=toc-valley to=nauvis length=6000` |
| A | No está desbloqueado si el escenario no lo desbloquea | PASS | `is_space_location_unlocked` = `false` antes |
| A | `unlock_space_location` lo abre | PASS | `true` después |
| B | `create_space_platform` sobre el Valle | PASS | Plataforma 1, sin desbloquear las plataformas de la fuerza |
| B | `apply_starter_pack` pone el centro de mando | PASS | `space-platform-hub` en `platform-1` |
| B | Centro de mando indestructible | PASS | `destructible=false` |
| B | Upcast en órbita del Valle | PASS | `space_location=toc-valley`, `state=paused` |
| B | Horario a Nauvis: hay ruta | PASS | `on_the_path`, conexión `toc-valley-nauvis`, 2 propulsores |
| B | Llega a Nauvis | PASS | 1.704 ticks, sin empujar por script; `last_visited=nauvis` |
| C | `rocket_parts` se puede escribir (30 de 50) | PASS | Se lee 30; `rocket_parts_required=50` |
| C | Las piezas escritas montan el cohete | PASS | `doors_opening > rocket_rising > rocket_ready` en 889 ticks |
| C | Sin permiso, entrar en el silo no sube | PASS | `unlock_travel_to_space_platforms=false` |
| C | La tecnología oculta da el permiso | PASS | Con `script_trigger_research` una vez habilitada |
| C | Subir con la tecla de entrar en vehículo | **FAIL** | `player.driving = true` no sube desde ningún lado del silo; fuera de una simulación no hay pulsaciones de teclas (`game.simulation` es `nil`). No es un fallo del juego: no se puede probar sin ventana |
| C | `launch_rocket` al centro de mando de Upcast | PASS | `launch_rocket(hub, character)` → `true` |
| C | `on_cargo_pod_started_ascending` salta con el cohete del jugador | **FAIL** | Solo saltan `on_rocket_launch_ordered` (con `player_index`) y `on_cargo_pod_finished_ascending`. Con las cápsulas del centro de mando sí salta |
| C | El jugador llega a Upcast | PASS | Superficie `platform-1`, con su personaje, unos 28 s después |
| D | `create_cargo_pod` + `cargo_pod_destination` | PASS | 20 placas dentro |
| D | Cae en el punto exacto | PASS | Pedido (−857,5; −287,5), cae en (−857,50; −287,53); sin la opción, a 12 casillas |
| E | Las llaves bloquean los planetas | PASS | Deshabilitadas, invisibles, sin investigar, `add_research=false` |
| E | La llave abre los tres planetas | PASS | Basta la llave (sus efectos); después también las del juego base |
| F | `set_no_victory(true)` | PASS | `get_no_victory=true` |
| F | `set_win_ending_info` con textos propios | PASS | Textos del locale del escenario |
| F | `set_game_state{…, victorious_force}` | PASS | Acepta `victorious_force` (lo usa también la victoria del juego base) |
| F | El juego sigue tras la victoria | PASS | `finished_but_continuing=true` a los 600 ticks |
| G | La receta guarda `quality_min`/`quality_max` | PASS | Se leen en `prototypes.recipe[…].products` |
| G | `count = false` en `ten_minutes` = unidades por minuto | PASS | 59,99 (60/min inyectados con `on_flow`) |
| G | `count = true` en `ten_minutes` = total de la ventana | PASS | 599,9 |
| G | Las estadísticas van por calidad | PASS | Nombre solo = `{quality = "normal"}` = 120; poco comunes 120 aparte |
| G | Calidad fija min = max, con 2 módulos de calidad 3 | PASS | 60 poco comunes, 0 de otra |
| G | Calidad fija min = max, sin módulos | PASS | 60 poco comunes |
| G | `quality_change = 2` con `affected_by_quality = false` | **FAIL** | 60 normales: el cambio no se aplica |
| G | `quality_change = 2` solo | **FAIL** | 60 normales |
| H | Control: el jugador quita un cable entre postes libres | PASS | `drag_wire` dos veces |
| H | Quita un cable entre postes bloqueados | PASS | `minable=false operable=false` |
| H | Pone un cable entre postes bloqueados | PASS | |
| H | Pone y quita un cable a un cofre bloqueado | PASS | |
| H | `disconnect_from` por script | PASS | Por si alguna vez hiciera falta |

## Lo que la prueba encontró además

- **2.1 cambió tres campos de prototipo** que las páginas de diseño usan sin saberlo:
  - Receta: `category` ya no existe; ahora es `categories = {…}`. Afecta a la categoría `toc-company-grade` de `records-impl.md` (rama `design-acts`).
  - Efecto `unlock-travel-to-space-platforms`: pide `modifier = true`.
  - `space-connection`: pide `icon` o `icons`.
- **`script_trigger_research` no hace nada con una tecnología deshabilitada.** `keys.grant` ya la habilita antes (`K.show`), así que funciona; la tecnología `toc-upcast-boarding` tiene que hacer lo mismo.
- **Una plataforma sin propulsores no sale:** con el horario puesto se queda en `waiting_for_departure`. No es «sin ruta» (`no_path`): la ruta existe.
- **El permiso es un campo de la fuerza:** `force.unlock_travel_to_space_platforms` se puede escribir directamente. La tecnología oculta es más robusta (vuelve a aplicarse si se reinician los efectos de las tecnologías), así que se mantiene.
- **La cápsula deja una caja** (`cargo-pod-container`) con la carga en el punto de caída.

## Cambios de diseño que pide

**Apuesta (17 dic 2026, Claude, epilogo-spike.md).** Se aplican cuando se construya el epílogo; las páginas de la rama `design-acts` los recogen al integrarse.

1. **E3 sale con `on_rocket_launch_ordered`** (si trae `player_index`), no con `on_cargo_pod_started_ascending`, que no salta con el cohete del jugador. Cambia el paso 3 de `epilogo-impl.md`.
2. **Subir al jugador: plan B listo.** El permiso funciona (la bandera que mira el silo pasa a `true`), pero subir con la tecla solo se puede probar con ventana. Hasta que alguien lo pruebe así, el paso 3 lleva un respaldo: si el cohete está listo y el jugador está junto a la plataforma 10 s sin subir, la meta dice «Board the rocket: stand at the pad and press Enter», y la orden de depuración `/toc-board` (solo en `act-1-debug`) llama a `launch_rocket({type = station, station = hub}, character)`, que sí está probado. **Pendiente:** una partida con ventana (Jorge) confirma la tecla; si no funciona, el respaldo pasa a ser un botón en la ventana de la meta.
3. **`toc-upcast-boarding`** se habilita antes de `script_trigger_research` (como `keys.grant`), y su efecto lleva `modifier = true`.
4. **Recetas «Company grade» con `quality_min = quality_max`** (la calidad de la placa), no con `quality_change`, que en 2.1.25 no hace nada en una máquina de ensamblaje. La comprobación A de `records-impl.md` pasa: no hace falta el plan B (banco de la Compañía ni su sprite). Los módulos de calidad no la cambian. Las recetas se escriben con `categories = {"toc-company-grade"}`.
5. **`records.rate(item)` = `get_flow_count{name = item, category = "input", precision_index = ten_minutes}`** con `count = false`: ya da unidades por minuto. Comprobación C de `records-impl.md` resuelta; la prueba de calibración con hornos de su sección 9 sigue haciendo falta para los récords, no para la fórmula. Un nombre sin calidad cuenta solo lo normal, como quiere el diseño: lo que sale de una receta «Company grade» no bate el récord de su mismo ítem.
6. **Reparto a los pueblos (paso 6b):** en `on_cargo_pod_finished_descending` el script quita la `cargo-pod-container` que deja la cápsula (o saca de ella las piezas) antes de levantar la sala del pueblo en su sitio.
7. **Cables en el muelle del acto III:** confirmado que el jugador quita y pone cables en postes y cajas bloqueados. El acertijo de `acto3.md` no cambia.

## Lo que esta prueba no cubre

- La tecla de subir al cohete (cambio 2).
- Que un planeta sin ocultar y sin desbloquear no se vea en el mapa estelar de una partida normal de Space Age: hace falta mirar con ventana. En esta prueba, sin desbloquear, la fuerza no lo tiene (`is_space_location_unlocked = false`) y sigue oculto en la Factoriopedia.
- Que la receta fija `rocket-part` de la copia del silo trabaje con la llave Rocket silo recién devuelta (`acto4.md`): aquí las piezas se escriben por script.
- Asteroides en la ruta (riesgo 8 de `epilogo-impl.md`): la conexión de la prueba no tiene.
- Que el modo libre vuelva a poner su texto de victoria en un `on_configuration_changed` (riesgo 5): hace falta cambiar de mods en mitad de la partida. Se sigue llamando a `set_win_ending_info` justo antes de `set_game_state`.
- El vuelo con la estación cargada: aquí, una plataforma casi vacía con 2 propulsores y combustible infinito tarda unos 28 s en 6.000 km; el diseño cuenta con unos 2 min.
- La flecha de la guía y `add_chart_tag` en órbita (riesgo 10), planos en Upcast (riesgo 4) y el mapa guardado: este escenario genera el Valle al empezar.
