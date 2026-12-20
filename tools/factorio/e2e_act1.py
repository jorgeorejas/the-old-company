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


LIB = "local lib = package.loaded['__the-old-company__/scripts/lib.lua'] "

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
local e = s.create_entity{name = 'toc-coal-washery', position = {-709.5, -229.5}, force = 'player', raise_built = true}
if not e then rcon.print('could not place the washery') return end
e.get_fuel_inventory().insert{name = 'coal', count = 50}
rcon.print('washery placed and fuelled')""")


def act_pumphouse(f):
    return f.lua(S + """
local p = s.create_entity{name = 'pump', position = {-1204, -69.5}, direction = defines.direction.east, force = 'player', raise_built = true}
local n = 0
for _, b in pairs(s.find_entities_filtered{name = 'toc-coal-bunker', area = {{-1220, -80}, {-1180, -60}}}) do
  n = n + b.insert{name = 'toc-washed-coal', count = 100}
end
rcon.print((p and 'pump placed' or 'could not place the pump') .. ', washed coal in bunker: ' .. n)""")


def act_limekilns(f):
    # Wake trigger: any drill built on the limestone. Then the three kilns must keep
    # burning for a minute, so the player adds fuelled burner drills on the ore beside
    # the quarry belt (it runs south at x=-485.5 from y=-606.5), dropping onto it.
    return f.lua(S + """
local placed, failed = {}, {}
for _, d in pairs({{-487, -604, 'east'}, {-484, -604, 'west'}, {-487, -602, 'east'}, {-484, -602, 'west'},
                   {-487, -600, 'east'}, {-484, -600, 'west'}}) do
  local e = s.create_entity{name = 'burner-mining-drill', position = {d[1], d[2]}, direction = defines.direction[d[3]],
    force = 'player', raise_built = true}
  if e then
    e.get_fuel_inventory().insert{name = 'coal', count = 50}
    placed[#placed + 1] = d[1] .. ',' .. d[2]
  else
    failed[#failed + 1] = d[1] .. ',' .. d[2]
  end
end
rcon.print(#placed .. ' drills beside the quarry belt' .. (#failed > 0 and (', could not place ' .. table.concat(failed, ' ')) or ''))""")


def limekilns_detail(f):
    """Drill, belt and kiln statuses, for a limekilns failure."""
    return f.lua(S + """
local function st(e) for k, v in pairs(defines.entity_status) do if v == e.status then return k end end return tostring(e.status) end
local R = storage.ruins.limekilns
local o = {'seconds=' .. tostring(R.seconds)}
for _, d in pairs(s.find_entities_filtered{type = 'mining-drill', area = {{-500, -625}, {-470, -580}}}) do
  o[#o + 1] = 'drill ' .. d.position.x .. ',' .. d.position.y .. ' ' .. st(d)
end
local items = 0
for _, e in pairs(R.feed) do
  if e.valid and e.type == 'transport-belt' then items = items + #e.get_transport_line(1) + #e.get_transport_line(2) end
end
o[#o + 1] = 'stone on belts ' .. items
for _, k in pairs(R.kilns) do o[#o + 1] = 'kiln ' .. st(k) .. ' bricks ' .. k.products_finished end
rcon.print(table.concat(o, ' | '))""", mod=True)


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
for _, m in pairs({{'minor1', -1330, -610}, {'minor2', -350, 30}}) do
  local n = s.count_entities_filtered{area = {{m[2] - 10, m[3] - 8}, {m[2] + 10, m[3] + 8}}}
  local c = s.count_entities_filtered{area = {{m[2] - 10, m[3] - 8}, {m[2] + 10, m[3] + 8}}, type = 'container'}
  o[#o + 1] = m[1] .. ': ' .. n .. ' entities, ' .. c .. ' chest'
end
rcon.print(table.concat(o, '; '))""")
        row("minor ruins", " 0 entities" not in minors and "0 chest" not in minors, minors)

        # Words in the world (v0.14.5, apuesta 19 dic 2026): no text drawn in the air or on the map
        # but in the house style (painted over a sign or a plate, shown with Alt and without since
        # 0.15.1); each act I name on
        # a Company sign (a display panel the player cannot mine, open or blueprint), painted, the
        # main ones shown on the map
        signs = f.lua("""
local texts = 0
for _, o in pairs(rendering.get_all_objects('the-old-company')) do
  if o.type == 'text' and not (o.font == 'default-game' and not o.only_in_alt_mode and o.render_mode == 'game') then texts = texts + 1 end
end
local want = {'washery', 'pumphouse', 'limekilns', 'incline', 'minor1', 'minor2', 'halt', 'gorge'}
local found, chart, locked = 0, 0, 0
for _, k in pairs(want) do
  for _, s in pairs(storage.signs or {}) do
    if s.key == '{"toc-place.' .. k .. '"}' and s.entity.valid then
      found = found + 1
      if s.entity.display_panel_show_in_chart then chart = chart + 1 end
      if not s.entity.minable_flag and not s.entity.operable and not s.entity.destructible
        and s.letters and s.letters.valid and not s.entity.display_panel_always_show then locked = locked + 1 end
    end
  end
end
local w = storage.signs and storage.signs['{"toc-place.washery"}@toc-valley:-1420,-493']
rcon.print('texts=' .. texts .. ' act1 signs=' .. found .. '/' .. #want .. ' on the map=' .. chart .. ' locked=' .. locked
  .. ' washery hover=' .. tostring(w and w.entity.custom_status and w.entity.custom_status.label[1])
  .. ' icon=' .. tostring(w and w.entity.display_panel_icon and w.entity.display_panel_icon.name))""", mod=True)
        row("words on Company signs", "texts=0 act1 signs=8/8 on the map=8 locked=8" in signs
            and "washery hover=toc-place.washery icon=toc-coal-washery" in signs, signs)

        # Each ruin: act, then wait for stirring and awake.
        for rid, act, limit in [("washery", act_washery, 4 * MINUTE), ("pumphouse", act_pumphouse, 4 * MINUTE),
                                ("limekilns", act_limekilns, 5 * MINUTE)]:
            note = act(f)
            f.run_ticks(60)
            s1 = state(f, rid)
            ok, used, seen = wait_state(f, rid, "awake", limit)
            path = " -> ".join(["dormant"] + [x for x in seen if x != "dormant"]) if seen[0] != "dormant" or len(seen) > 1 else "dormant"
            detail = f"{note}; after 1 s: {s1}; path {path}; {used // 60} s of game time"
            if rid == "limekilns":
                detail += "; " + limekilns_detail(f)
            row(rid, ok and s1 in ("stirring", "awake"), detail)

        KEYS_LUA = """
local t = game.forces.player.technologies
local function s(n) local x = t[n]; return x and (n .. ' enabled=' .. tostring(x.enabled) .. ' researched=' .. tostring(x.researched)) or (n .. ' missing') end
rcon.print(s('railway') .. '; ' .. s('toc-key-railway') .. '; ' .. s('circuit-network') .. '; ' .. s('production-science-pack'))"""
        keys0 = f.lua(KEYS_LUA)
        row("keys locked before the incline",
            "railway enabled=false researched=false" in keys0 and "circuit-network enabled=false" in keys0
            and "production-science-pack enabled=false" in keys0, keys0)

        # The sea is act I's barrier: no landfill until the incline wakes.
        landfill = f.lua("rcon.print(tostring(game.forces.player.technologies['landfill'].enabled))")
        row("landfill locked before the incline", landfill == "false", f"landfill enabled={landfill}")

        # Morwen names the incline and the causeway (m13): both are revealed on the game map.
        f.lua(LIB + "lib.enqueue('m13')", mod=True)
        sent, used = "false", 0
        while sent != "true" and used < 6 * MINUTE:
            f.run_ticks(600)
            used += 600
            sent = f.lua("rcon.print(tostring(storage.radio.sent['m13'] == true))", mod=True)
        # A server with no player charts nothing, so here only what is revealed; e2e_gui (with a
        # player) checks the chunks are charted.
        revealed = f.lua("rcon.print('incline=' .. tostring(storage.revealed and storage.revealed.incline == true) "
                         ".. ' causeway=' .. tostring(storage.revealed and storage.revealed.causeway == true))", mod=True)
        row("m13 reveals the strait", sent == "true" and "false" not in revealed,
            f"m13 sent={sent} after {used // 60} s; revealed: {revealed}")

        ok, used, seen, note = check_incline(f)
        row("incline", ok, f"path {' -> '.join(seen)}; {used // 60} s; {note}")
        keys1 = f.lua(KEYS_LUA)
        row("incline gives the railway key",
            "railway enabled=true researched=true" in keys1 and "toc-key-railway enabled=true researched=true" in keys1
            and "circuit-network enabled=false" in keys1, keys1)
        f.run_ticks(60)
        landfill = f.lua("rcon.print(tostring(game.forces.player.technologies['landfill'].enabled))")
        row("landfill open after the incline", landfill == "true", f"landfill enabled={landfill}")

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
