# Factorio de pruebas

Un Factorio sin ventana para probar el mod: arranca en su propia carpeta (`.factorio-test/`, o `$TOC_FACTORIO_DATA`), así que **nunca toca tus partidas, ajustes ni mods** y puede correr mientras juegas. El mod se carga del repo con un enlace. Solo usa la biblioteca estándar de Python (3.9+).

## Línea de órdenes

```sh
python3 -m tools.factorio start            # escenario act-1-debug (o: act1, mod/escenario, --save x.zip)
python3 -m tools.factorio status           # tick, estado de las ruinas, radio
python3 -m tools.factorio mod-lua "=storage.ruins.washery.state"
python3 -m tools.factorio lua "rcon.print(game.tick)"
python3 -m tools.factorio tick 3600        # avanza un minuto de juego lo más rápido posible y pausa
python3 -m tools.factorio save prueba      # a .factorio-test/data/saves/
python3 -m tools.factorio log 50 error
python3 -m tools.factorio stop
```

`mod-lua` corre dentro del mod (con su `storage`); `lua`, en el escenario. Un código que empieza por `=` imprime el valor.

## Prueba del acto I

```sh
python3 -m tools.factorio.e2e_act1        # --keep deja el servidor abierto al acabar
```

Despierta cada ruina como lo haría un jugador (lavadero puesto y con carbón, bomba en el hueco y carbón lavado en la tolva, caleras con taladros en la cantera junto a la cinta, plano inclinado cargado tres veces) y comprueba que pasa de dormida a despierta. También comprueba las dos ruinas pequeñas, la radio, las tecnologías y que no hay errores de Lua.

## Prueba del acto II (Cwm Doran)

```sh
python3 -m tools.factorio.e2e_act2        # --keep deja el servidor abierto al acabar
```

Comprueba el terreno al este de la garganta (río, vía vieja, menas de Doran), que Grindle Row está construido (casas, almacén y tablón de pedidos), que el tablón marca lo que falta, que el pueblo gasta carbón y da Confianza, y que pasa a la etapa 2 con ladrillos tras usar 600 de carbón.

## MCP

`.mcp.json` en la raíz registra el servidor `factorio` para Claude Code en este repo, con las herramientas `factorio_start`, `factorio_stop`, `factorio_lua`, `factorio_run_ticks`, `factorio_status`, `factorio_save`, `factorio_log` y `factorio_e2e_act1`.

Sin ventana no hay jugador conectado: lo que depende de `on_player_created` (kit de pruebas, botón de la radio, teletransporte) no se prueba aquí. Tampoco hay capturas.

`FACTORIO_BIN` cambia el ejecutable (por defecto, el de Steam en el Mac).
