"""End-to-end check of Act I on a private headless server.

For each ruin it does what a player would do to wake it (build the missing
piece, feed it, load the incline) and checks the state goes
dormant -> stirring -> awake within a time limit. It also checks the radio
delivered messages, the two minor ruins exist and no Lua error was logged.

    python -m tools.factorio.e2e_act1            # starts and stops its own server
    python -m tools.factorio.e2e_act1 --keep     # leave the server running afterwards
"""
import sys
import time

from .server import Factorio, FactorioError

S = "local s = game.surfaces['toc-valley'] "
MINUTE = 3600


def state(f, rid):
    return f.lua(f"rcon.print(storage.ruins.{rid}.state)", mod=True)


def wait_state(f, rid, want, limit_ticks, step=600):
    """Advance until the ruin reaches `want` or the limit runs out. Returns (ok, ticks used, seen)."""
    seen, used = [state(f, rid)], 0
    while used < limit_ticks and seen[-1] != want:
        f.run_ticks(step)
        used += step
        st = state(f, rid)
        if st != seen[-1]:
            seen.append(st)
    return seen[-1] == want, used, seen


# -- what the player does at each ruin -------------------------------------
def act_washery(f):
    return f.lua(S + """
local e = s.create_entity{name = 'toc-coal-washery', position = {-1149.5, -549.5}, force = 'player', raise_built = true}
if not e then rcon.print('could not place the washery') return end
e.get_fuel_inventory().insert{name = 'coal', count = 50}
rcon.print('washery placed and fuelled')""")


def act_pumphouse(f):
    return f.lua(S + """
local p = s.create_entity{name = 'pump', position = {-1644, -389.5}, direction = defines.direction.east, force = 'player', raise_built = true}
local n = 0
for _, b in pairs(s.find_entities_filtered{name = 'toc-coal-bunker', area = {{-1660, -400}, {-1620, -380}}}) do
  n = n + b.insert{name = 'toc-washed-coal', count = 100}
end
rcon.print((p and 'pump placed' or 'could not place the pump') .. ', washed coal in bunker: ' .. n)""")


def act_limekilns(f):
    # Wake trigger: any drill built on the limestone. Then the three kilns must all burn
    # for a minute, which needs about 1 stone/s on the belt: the Company's one drill gives
    # 0.25/s, so the player tops the belt up from chests (two chests + burner inserters
    # just upstream of the kilns).
    return f.lua(S + """
local d = s.create_entity{name = 'burner-mining-drill', position = {-930, -935}, direction = defines.direction.south,
  force = 'player', raise_built = true}
if d then d.get_fuel_inventory().insert{name = 'coal', count = 20} end
local fed = 0
for _, x in pairs({-923.5, -922.5, -921.5}) do
  local c = s.create_entity{name = 'wooden-chest', position = {x, -852.5}, force = 'player'}
  local i = s.create_entity{name = 'burner-inserter', position = {x, -851.5}, direction = defines.direction.north, force = 'player'}
  if c and i then
    c.insert{name = 'stone', count = 800}
    i.get_fuel_inventory().insert{name = 'coal', count = 10}
    fed = fed + 1
  end
end
rcon.print((d and 'drill on the quarry' or 'could not place a drill') .. ', ' .. fed .. ' chest feeders on the belt')""")


def load_incline(f):
    """Load the top tub heavier than the foot (what the player does before each run)."""
    return f.lua("""
local R = storage.ruins.incline
local function n(t) local c = 0 for _, it in pairs(t.get_inventory(defines.inventory.chest).get_contents()) do c = c + it.count end return c end
local top, foot = n(R.top), n(R.foot)
local add = math.max(60, foot + 60 - top)
local got = R.top.insert{name = 'stone', count = add}
rcon.print('top ' .. top .. ' foot ' .. foot .. ' +' .. got)""", mod=True)


def check_incline(f, limit_runs=3):
    """The incline has no 'stirring': it wakes after three loaded runs."""
    seen, used = [state(f, "incline")], 0
    notes = []
    for _ in range(limit_runs + 2):
        if seen[-1] == "awake":
            break
        notes.append(load_incline(f))
        f.run_ticks(12 * 60)  # a run takes 10 s
        used += 12 * 60
        st = state(f, "incline")
        if st != seen[-1]:
            seen.append(st)
    runs = f.lua("rcon.print(storage.ruins.incline.runs or 0)", mod=True)
    return seen[-1] == "awake", used, seen, f"runs={runs}; " + " | ".join(notes)


# -- the run ---------------------------------------------------------------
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
        st = f.status()
        row("world built", st["surface"] and all(v == "dormant" for v in st["ruins"].values()),
            "ruins: " + ", ".join(f"{k}={v}" for k, v in sorted(st["ruins"].items())))

        minors = f.lua(S + """
local o = {}
for _, m in pairs({{'minor1', -1770, -930}, {'minor2', -790, -290}}) do
  local n = s.count_entities_filtered{area = {{m[2] - 10, m[3] - 8}, {m[2] + 10, m[3] + 8}}}
  local c = s.count_entities_filtered{area = {{m[2] - 10, m[3] - 8}, {m[2] + 10, m[3] + 8}}, type = 'container'}
  o[#o + 1] = m[1] .. ': ' .. n .. ' entities, ' .. c .. ' chest'
end
rcon.print(table.concat(o, '; '))""")
        row("minor ruins", " 0 entities" not in minors and "0 chest" not in minors, minors)

        # Each ruin: act, then wait for stirring and awake.
        for rid, act, limit in [("washery", act_washery, 4 * MINUTE), ("pumphouse", act_pumphouse, 4 * MINUTE),
                                ("limekilns", act_limekilns, 5 * MINUTE)]:
            note = act(f)
            f.run_ticks(60)
            s1 = state(f, rid)
            ok, used, seen = wait_state(f, rid, "awake", limit)
            path = " -> ".join(["dormant"] + [x for x in seen if x != "dormant"]) if seen[0] != "dormant" or len(seen) > 1 else "dormant"
            row(rid, ok and s1 in ("stirring", "awake"),
                f"{note}; after 1 s: {s1}; path {path}; {used // 60} s of game time")

        ok, used, seen, note = check_incline(f)
        row("incline", ok, f"path {' -> '.join(seen)}; {used // 60} s; {note}")

        # Let the radio catch up (debug gap is 1 minute) and look at it.
        f.run_ticks(3 * MINUTE)
        radio = f.lua("""
local R = storage.radio
local ids = {}
for _, e in pairs(R.log) do ids[#ids + 1] = e.id end
rcon.print(#R.log .. ' sent [' .. table.concat(ids, ',') .. '], ' .. #R.queue .. ' queued')""", mod=True)
        row("radio", not radio.startswith("0 sent"), radio)

        techs = f.lua("""
local t = game.forces.player.technologies
rcon.print('toc-coal-washing=' .. tostring(t['toc-coal-washing'].researched) .. ' toc-company-brickwork=' .. tostring(t['toc-company-brickwork'].researched))""")
        row("technologies", "false" not in techs, techs)

        errs = f.errors()
        row("no Lua errors", not errs.strip(), errs.strip()[:300] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nAct I end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
