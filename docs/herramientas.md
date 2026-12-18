# Herramientas de prueba

Resumen de cómo se prueba el mod. El manual completo de órdenes está en [`tools/factorio/README.md`](../tools/factorio/README.md).

## Reglas de Jorge

- **Decidido (16 dic 2026):** abrir Factorio **siempre sin sonido**, también para capturas y pruebas. `screens.py` pone todos los volúmenes a 0 en el `config.ini` del cliente.
- **Decidido (16 dic 2026):** probar todo **sin ventana** siempre que se pueda. Lo único que aún pide un cliente con ventana son las capturas de la interfaz (`--client`), y solo si Jorge no está jugando (Steam deja abrir un solo Factorio).
- Las pruebas nunca tocan sus partidas, ajustes ni mods: usan `.factorio-test/` (o `$TOC_FACTORIO_DATA`).

## Dónde corren

El contenedor de los hilos de Claude **no tiene Factorio**. Las pruebas con el juego las corre una sesión en el Mac de Jorge (Remote Control), en un worktree aparte (por ejemplo `~/dev/herencia-arte-<tema>`), nunca en su checkout principal. Tras cada tanda se limpia `.factorio-test` salvo `act-1-debug.zip`.

## Pruebas sin el juego

```sh
npm install
node test/run.js test/data_test.lua      # también control_test2 y gate_freeplay_test
python3 test/locale_check.py             # misma clave en en y es-ES
```

Harness Lua (fengari) con mocks de las etapas data y control.

## Pruebas con el juego (sin ventana)

| Orden | Qué comprueba |
| --- | --- |
| `python3 -m tools.factorio.e2e_act1` | Despierta cada ruina del acto I como un jugador; ruinas menores, radio, tecnologías, sin errores de Lua |
| `python3 -m tools.factorio.e2e_act2` | Terreno al este del estrecho, Grindle Row, tablón, consumo, Confianza, etapa 2, Hollow Cross; Samar y Emsbach, Low Kessick, patentes de panadería y conservera, etapa 3, frescura del pan, puente de Emsbach con Confianza (20 filas) |
| `python3 -m tools.factorio.e2e_signals` | Cada ruina de señales: falla con las señales de la Compañía, la solución cabe en las palancas y despierta |
| `python3 -m tools.factorio.e2e_player` | Un personaje suelto anda (velocidad, camino de piedra, muros, mar) |
| `python3 -m tools.factorio.e2e_progress` | Escenario real, sin kit: cada meta se puede fabricar con lo que el jugador desbloquea en ese momento (llaves respetadas), se llega andando a cada mena, ruina y pueblo desde la cápsula (pathfinder del juego), y cada ruina da sus dos pistas de atasco |
| `python3 -m tools.factorio.e2e_playthrough` | La partida real (sin kit ni órdenes de depuración) jugada entera, actos I y II, por un jugador sin ventana (`--test-scenario`, escenario `playthrough` del mod de pruebas): solo anda, construye desde el cursor, mete cosas a mano en lo que se abre y está a su alcance, conecta un cable y pulsa el botón del tablón; espera a que la radio le señale cada ruina. Solo se le da la mena, la piedra y el carbón como picados a mano (y se cuentan); funde en sus hornos, fabrica a mano, monta una máquina de vapor en el estanque, investiga en 8 laboratorios y saca el motor de la bomba de una máquina de ensamblaje. 80 comprobaciones (también que la guía de inicio aparece, avanza y se cierra), unas 3 h de juego en 80 s |
| `python3 -m tools.factorio.e2e_soak` | 1 h del escenario real, 30 min con los actos I y II despiertos, guardar y cargar (el estado sobrevive) y velocidad mínima de 120 UPS |
| `python3 -m tools.factorio.e2e_epilogue_spike` | Riesgos del epílogo con Space Age (`--test-scenario`, escenario `epilogue-spike` y mod de datos `the-old-company-spike`, solo para esta prueba): planeta del Valle y ruta a Nauvis, Upcast Station, cohete con el jugador, cápsula a un punto exacto, llave de planetas, victoria, calidad fija, `get_flow_count`, cables en postes bloqueados. Resultados en [epilogo-spike.md](epilogo-spike.md) |
| `python3 -m tools.factorio.e2e_gui` | `--test-scenario` con jugador: aparece junto a la cápsula, kit, botón de radio, historial, `/toc-goto`, primer mensaje |

Servidor de pruebas por RCON: `python3 -m tools.factorio start|status|lua|mod-lua|tick|save|log|stop`. `.mcp.json` registra el servidor MCP `factorio` para Claude Code.

## Capturas

```sh
python3 -m tools.factorio screens                         # tanda del acto I, sin ventana
python3 -m tools.factorio screens --map --at valle=0,-600@0.05
python3 -m tools.factorio screens --client radio          # con cliente (interfaz)
```

- Sin ventana (por defecto): el servidor dice por RCON qué hay en cada vista y `render.py` la dibuja con los sprites del juego (`--dump-data`). Aproximación fiel; no dibuja transiciones de casillas, humo, luces ni interfaz.
- Salida en `art/screens/<rama>/` a 960 px. En la descripción de un PR (repo privado), enlazar con `https://github.com/jorgeorejas/herencia-arte/blob/<sha>/art/screens/<rama>/x.png?raw=true`.

## Mapa guardado en los escenarios

```sh
python3 -m tools.factorio.bake             # hornea y copia blueprint.zip a los escenarios
python3 -m tools.factorio.bake --dry-run   # hornea solo en .factorio-test
```

`tools/factorio/bake.py` hace cuatro pasos, todos sin ventana:

1. Carga el escenario `valley-bake` del mod de pruebas. En él el mod crea solo la superficie del Valle: ni ruinas, ni pueblo, ni jugador, y los temporizadores del mod no corren.
2. Genera los chunks alrededor de lo que colocan `layout*.lua`, con 256 casillas de margen, y borra los de las demás superficies.
3. Guarda la partida y la convierte en escenario con `factorio --map2scenario`.
4. Copia el `blueprint.zip` resultante a `the-old-company`, `act-1-debug` y `player-test`. El `script.dat` de la conversión no se usa.

Tarda unos 40 s. Después se pasan todos los e2e: se ejecutan sobre el mapa guardado. Ver [mapa.md](mapa.md).

## Semillas del mapa

- `python3 -m tools.factorio.nauvis_seeds`: comprueba sobre el terreno de Nauvis que todo lo construido queda en tierra (la herramienta del mapa vigente).
- `python3 -m tools.factorio.seeds`: la del Valle por islas ([islas.md](islas.md), histórico).

Ambas piden al juego la elevación con `calculate_tile_properties` sin generar chunks y dejan vistas previas en `.factorio-test/`.
