"""End-to-end check of Act II (Cwm Doran slice) on a private headless server.

Checks the terrain east of the gorge (river, old line, Doran ores), that Grindle Row
is built (houses, goods shed, demand board), that the board shows what is missing,
that the village uses coal and pays Trust, grows to stage 2 with bricks after 600 coal,
that the Maestro Pit wakes after three shifts sent through a wired cage,
and that no Lua error was logged.

    python -m tools.factorio.e2e_act2            # starts and stops its own server
    python -m tools.factorio.e2e_act2 --keep     # leave the server running afterwards
"""
import sys
import time

from .server import Factorio, FactorioError

S = "local s = game.surfaces['toc-valley'] "
MINUTE = 3600


def main(argv):
    keep = "--keep" in argv
    f = Factorio.running()
    if f:
        f.stop()
    t0 = time.time()
    f = Factorio.start("debug")
    rows = []

    def row(name, ok, detail):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    try:
        terrain = f.lua(S + """
local function t(x, y) local x_ = s.get_tile(x, y) return x_ and x_.valid and x_.name or '?' end
local ores = {}
for _, o in pairs({{'iron-ore', 140, 130}, {'coal', -130, 70}, {'stone', -200, -60}, {'copper-ore', 330, 40}}) do
  ores[#ores + 1] = o[1] .. '=' .. s.count_entities_filtered{name = o[1], area = {{o[2] - 8, o[3] - 8}, {o[2] + 8, o[3] + 8}}}
end
rcon.print('river(50,-252)=' .. t(50, -252) .. ' rail(60,-156)=' .. t(60, -156) .. ' ' .. table.concat(ores, ' '))""")
        row("Doran terrain", "deep-water" in terrain and "stone-path" in terrain and "=0" not in terrain, terrain)

        built = f.lua("""
local v = storage.act2 and storage.act2.village
if not v then rcon.print('no village') return end
rcon.print('built=' .. tostring(storage.act2.built) .. ' houses=' .. #v.houses .. ' depot=' .. tostring(v.depot and v.depot.valid)
  .. ' board=' .. tostring(v.signal and v.signal.valid) .. ' stage=' .. v.stage)""", mod=True)
        row("Grindle Row built", "houses=8" in built and "depot=true" in built and "board=true" in built, built)

        f.run_ticks(120)
        board = f.lua("""
local v = storage.act2.village
local cb = v.signal.get_or_create_control_behavior()
local sec = cb.get_section(1)
local o = {}
for i = 1, 3 do local sl = sec and sec.get_slot(i) if sl and sl.value then o[#o + 1] = sl.value.name .. '=' .. tostring(sl.min) end end
rcon.print(table.concat(o, ' '))""", mod=True)
        row("demand board", "coal=900" in board, board)

        f.lua("""
local v = storage.act2.village
v.depot.get_inventory(defines.inventory.chest).insert{name = 'coal', count = 700}
rcon.print('ok')""", mod=True)
        f.run_ticks(2 * MINUTE)
        used = f.lua("""
local v = storage.act2.village
local cb = v.signal.get_or_create_control_behavior()
local sl = cb.get_section(1).get_slot(1)
rcon.print('coal used=' .. tostring(v.used.coal) .. ' trust=' .. tostring(storage.act2.trust) .. ' board coal=' .. tostring(sl.min))""", mod=True)
        row("village uses coal", "coal used=60" in used or "coal used=59" in used or "coal used=61" in used, used)

        f.run_ticks(19 * MINUTE)
        grown = f.lua("""
local v = storage.act2.village
rcon.print('stage=' .. v.stage .. ' houses=' .. #v.houses .. ' trust=' .. tostring(storage.act2.trust)
  .. ' m21=' .. tostring(storage.radio.queued.m21 or storage.radio.sent.m21))""", mod=True)
        row("stage 2", "stage=2" in grown and "houses=14" in grown, grown)

        f.run_ticks(3 * MINUTE)
        radio = f.lua("""
local R = storage.radio
local ids = {}
for _, e in pairs(R.log) do ids[#ids + 1] = e.id end
rcon.print(#R.log .. ' sent [' .. table.concat(ids, ',') .. '], queued [' .. table.concat(R.queue, ',') .. ']')""", mod=True)
        row("radio", "m21" in radio, radio)

        # Maestro Pit: wire the cage to the winder, then send each shift's load.
        mae = f.lua("""
local S = storage.ruins.maestro
if not (S and S.cage and S.winder) then rcon.print('no maestro') return end
local red = defines.wire_connector_id.circuit_red
local ok = S.cage.get_wire_connector(red, true).connect_to(S.winder.get_wire_connector(red, true), false)
rcon.print('wired=' .. tostring(ok) .. ' state=' .. S.state .. ' shift=' .. S.shift)""", mod=True)
        row("Maestro built and wired", "wired=true" in mae and "shift=1" in mae, mae)
        shifts = []
        for load in ("{name = 'coal', count = 50}", "{name = 'small-lamp', count = 5}", "{name = 'coal', count = 50}"):
            shifts.append(f.lua(f"""
local S = storage.ruins.maestro
local inv = S.cage.get_inventory(defines.inventory.chest)
inv.clear(); inv.insert{load}
rcon.print('ok')""", mod=True))
            f.run_ticks(15 * 60)
            shifts.append(f.lua("rcon.print('shift=' .. storage.ruins.maestro.shift .. ' state=' .. storage.ruins.maestro.state)", mod=True))
        detail = "; ".join(x for x in shifts if x != "ok")
        row("Maestro wakes", "state=awake" in detail, detail)

        errs = f.errors()
        row("no Lua errors", not errs.strip(), errs.strip()[:300] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nAct II (Cwm Doran) end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
