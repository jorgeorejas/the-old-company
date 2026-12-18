"""End-to-end check of Act II (Cwm Doran slice) on a private headless server.

Checks the terrain east of the strait (the shoal on the old line, the sea, Doran ores), that Grindle Row
is built (houses, goods shed, demand board), that the board shows what is missing,
that the village uses coal and pays Trust, grows to stage 2 with bricks after 600 coal,
that the Maestro Pit wakes after three shifts sent through a wired cage,
that Hollow Cross Junction is built east of Cwm Doran without harming act II,
fails with the Company's signals and wakes with the solution (elevated rail),
the south (Samar and Emsbach): the branch line, the shoal at the broken Emsbach bridge, the ores,
Low Kessick built whole, the bakery and cannery patents opening at stage 2, Grindle Row's stage 3
with bread and tins (stale bread pays half Trust),
the villages rebuilding the bridge with their Trust (track across, Trust spent),
Tallyman's Crossing in Emsbach (0.9.10: every rail on dry ground, clear of the bridge, the halts
and Emsbach's ores, levers only in its corridors, stuck hints, fails as left, wakes with the
solution and hands its line over), and that no Lua error was logged.

    python -m tools.factorio.e2e_act2            # starts and stops its own server
    python -m tools.factorio.e2e_act2 --keep     # leave the server running afterwards
"""
import sys
import time

from .server import Factorio, FactorioError

S = "local s = game.surfaces['toc-valley'] "
MINUTE = 3600


ENGINE = "local E = package.loaded['__the-old-company__/scripts/signals/engine.lua'] "
HC = "local R = storage.sig and storage.sig.ruins['hollow-cross'] "


def hc_state(f):
    return f.lua(HC + "rcon.print(R.state .. ' ' .. R.fails .. ' ' .. tostring(R.last_fail))", mod=True).split()


def hollow_cross(f, row):
    """Hollow Cross Junction in the Valley: built, act II intact, fails as the
    Company left it, wakes with the solution and grants elevated rail."""
    built = f.lua(HC + ENGINE + """
if not R then rcon.print('no ruin') return end
local s = game.surfaces[R.surface]
local f = E.spec('hollow-cross').footprint
local a = {{R.ox + f[1][1], R.oy + f[1][2]}, {R.ox + f[2][1], R.oy + f[2][2]}}
local rails = s.count_entities_filtered{area = a, type = {'straight-rail', 'half-diagonal-rail', 'curved-rail-a', 'curved-rail-b',
  'elevated-straight-rail', 'elevated-curved-rail-a', 'elevated-curved-rail-b', 'rail-ramp'}}
local wet = #s.find_tiles_filtered{area = a, collision_mask = 'water_tile'}
local att = 0
for _, e in pairs(R.company_signals) do if e.valid and #e.get_connected_rails() > 0 then att = att + 1 end end
rcon.print('surface=' .. s.name .. ' origin=' .. R.ox .. ',' .. R.oy .. ' build_errors=' .. (R.build_errors or 0)
  .. ' rails=' .. rails .. ' water=' .. wet .. ' signals_attached=' .. att .. '/' .. #R.company_signals)""", mod=True)
    row("Hollow Cross built", "surface=toc-valley" in built and "build_errors=0" in built and "rails=454" in built
        and "water=0" in built and "signals_attached=2/2" in built, built)

    intact = f.lua("""
local v = storage.act2.village
local walls, ok = 0, 0
for _, h in pairs(v.houses) do for _, w in pairs(h.walls or {}) do walls = walls + 1 if w.valid then ok = ok + 1 end end end
local s = game.surfaces['toc-valley']
local m = s.count_entities_filtered{area = {{830, 360}, {890, 420}}}
rcon.print('house walls ' .. ok .. '/' .. walls .. ' depot=' .. tostring(v.depot.valid) .. ' board=' .. tostring(v.signal.valid)
  .. ' maestro area entities=' .. m)""", mod=True)
    row("act II intact", "depot=true" in intact and "board=true" in intact and "entities=0" not in intact
        and intact.split()[2].split("/")[0] == intact.split()[2].split("/")[1], intact)

    # A headless server has no player near: the test-only override starts the runs.
    f.lua("storage.sig.always_run = true", mod=True)
    st, used = hc_state(f), 0
    while st[1] == "0" and st[0] != "awake" and used < 3 * MINUTE:
        f.run_ticks(300)
        used += 300
        st = hc_state(f)
    row("Hollow Cross fails as left", st[0] != "awake" and st[1] != "0",
        f"state={st[0]} fails={st[1]} last={st[2]} after {used // 60} s")

    placed = f.lua(ENGINE + "rcon.print(tostring(E.apply_solution('hollow-cross')))", mod=True)
    used = 0
    while st[0] != "awake" and used < 5 * MINUTE:
        f.run_ticks(600)
        used += 600
        st = hc_state(f)
    tech = f.lua("local t = game.forces.player.technologies rcon.print(tostring(t['elevated-rail'].researched and t['toc-key-elevated-rail'].researched))")
    row("Hollow Cross wakes", placed == "true" and st[0] == "awake" and tech == "true",
        f"solution attached={placed}; state={st[0]} after {used // 60} s; elevated-rail researched={tech}")
    f.lua("storage.sig.always_run = nil", mod=True)


TM = "local R = storage.sig and storage.sig.ruins['tallymans-crossing'] "


def tm_state(f):
    return f.lua(TM + "rcon.print(R.state .. ' ' .. R.fails .. ' ' .. tostring(R.last_fail))", mod=True).split()


def tallymans(f, row):
    """Tallyman's Crossing in Emsbach (0.9.10): every rail of the spec on dry ground, nothing of
    Emsbach, the bridge or the halts under it, only its corridors count for levers, the stuck
    hints, fails as the Company left it, wakes with the solution, the stretch south."""
    built = f.lua(TM + ENGINE + f"""
if not R then rcon.print('no ruin; act2 v' .. tostring(storage.act2.version)) return end
local s = game.surfaces[R.surface]
-- the ruin's own rails (the rebuilt bridge's rails also fall in its box, off the corridors)
local rails = {{}}
for _, e in pairs(R.entities) do if e.valid and e.type == 'straight-rail' then rails[#rails + 1] = e end end
local wet = 0
for _, e in pairs(rails) do
  local p = e.position
  for dx = -1, 0 do for dy = -1, 0 do
    if s.get_tile(p.x + dx, p.y + dy).prototype.collision_mask.layers.water_tile then wet = wet + 1 end
  end end
end
local att = 0
for _, e in pairs(R.company_signals) do if e.valid and #e.get_connected_rails() > 0 then att = att + 1 end end
rcon.print('surface=' .. s.name .. ' origin=' .. R.ox .. ',' .. R.oy .. ' build_errors=' .. (R.build_errors or 0)
  .. ' rails=' .. #rails .. ' wet=' .. wet .. ' signals_attached=' .. att .. '/' .. #R.company_signals
  .. ' box=' .. tostring(R.box and R.box.valid) .. ' act2 v' .. storage.act2.version)""", mod=True)
    # 91 rails on the through line (-79..101), 116 on the weighbridge line (-129..101)
    row("Tallyman's built in Emsbach", "surface=toc-valley" in built and "origin=1520,900" in built
        and "build_errors=0" in built and "rails=207" in built and "wet=0" in built
        and "signals_attached=3/3" in built and "box=true" in built and "act2 v5" in built, built)

    clear = f.lua(TM + W + S + """
local L = package.loaded['__the-old-company__/layout-act2.lua']
local function near(p, r)
  local n = 0
  for _, e in pairs(R.entities) do
    if e.valid and math.abs(e.position.x - p.x) <= r and math.abs(e.position.y - p.y) <= r then n = n + 1 end
  end
  return n
end
local b = L.south.bridge
local on_bridge = 0
for _, e in pairs(R.entities) do
  if e.valid then
    local x, y = e.position.x, e.position.y
    if x >= b.from.x - 8 and x <= b.to.x + 8 and y >= b.from.y - b.band - 4 and y <= b.from.y + b.band + 4 then on_bridge = on_bridge + 1 end
  end
end
local st = W.state('emsbach-bridge')
local coal = s.count_entities_filtered{name = 'coal', area = {{1462, 902}, {1558, 998}}}
local path = s.get_tile(1500, 880).name
local box = R.box.position
local m18 = L.south.emsbach
local dm = math.sqrt((box.x - m18.x) ^ 2 + (box.y - m18.y) ^ 2)
rcon.print('on_bridge=' .. on_bridge .. ' board=' .. tostring(st.board and st.board.valid) .. ' bridge=' .. st.state
  .. ' near_grindle_halt=' .. near(L.village.halt, 60) .. ' near_kessick_halt=' .. near(L.low_kessick.halt, 60)
  .. ' near_emsbach_stone=' .. near({x = 1460, y = 792}, 24) .. ' emsbach_coal=' .. coal .. ' old_line_end=' .. path
  .. ' box_from_m18=' .. math.floor(dm))""", mod=True)
    row("Tallyman's clear of the bridge, the halts and Emsbach's ores", "on_bridge=0" in clear and "board=true" in clear
        and "near_grindle_halt=0" in clear and "near_kessick_halt=0" in clear and "near_emsbach_stone=0" in clear
        and "emsbach_coal=0" not in clear and int(clear.split("box_from_m18=")[1]) < 40, clear)

    # Only signals inside the corridors take a lever: one the player puts in the ruin's box
    # beside the track (a station of their own) does not, and is not handed back.
    dry = f.lua(TM + ENGINE + """
local s = game.surfaces[R.surface]
local before = E.count_signals(R)
local e = s.create_entity{name = 'rail-signal', position = {R.ox - 39.5, R.oy + 40.5}, force = 'player', raise_built = true}
local after = E.count_signals(R)
local kept = e and e.valid
if kept then e.destroy() end
rcon.print('levers before=' .. before .. ' after=' .. after .. ' kept=' .. tostring(kept))""", mod=True)
    row("Tallyman's: a signal outside its corridors takes no lever", "before=3" in dry and "after=3" in dry
        and "kept=true" in dry, dry)

    # The stuck hints: 10 and 20 minutes after finding it (xT1 charts it), and the clock only
    # runs once signals are researched (researching is not being stuck)
    HAS = """
local Q = storage.radio
local function has(id) return Q.queued[id] or Q.sent[id] or false end
rcon.print('xT1=' .. tostring(has('xT1')) .. ' xT2=' .. tostring(has('xT2')))"""
    f.lua(TM + """
storage.revealed = storage.revealed or {}
storage.revealed['tallymans-crossing'] = nil
game.forces.player.technologies['automated-rail-transportation'].researched = false
R.solvable_tick = nil
R.found = game.tick - 41 * 3600
rcon.print('ok')""", mod=True)
    f.run_ticks(120)
    before = f.lua(HAS, mod=True)
    f.lua(TM + "game.forces.player.technologies['automated-rail-transportation'].researched = true rcon.print('ok')", mod=True)
    f.run_ticks(120)
    f.lua(TM + "R.solvable_tick = game.tick - 21 * 3600 rcon.print('ok')", mod=True)
    f.run_ticks(120)
    hints = f.lua(HAS, mod=True)
    row("Tallyman's stuck hints at 10 and 20 minutes, only with signals researched",
        "xT1=false" in before and "xT2=false" in before and "xT1=true" in hints and "xT2=true" in hints,
        f"unresearched: {before}; researched: {hints}")

    f.lua("storage.sig.always_run = true", mod=True)
    st, used = tm_state(f), 0
    while st[1] == "0" and st[0] != "awake" and used < 3 * MINUTE:
        f.run_ticks(300)
        used += 300
        st = tm_state(f)
    hover = f.lua(TM + """
local l = R.box.custom_status and R.box.custom_status.label
local keys = {}
local function walk(t) if type(t) ~= 'table' then return end
  if type(t[1]) == 'string' and t[1] ~= '' then keys[#keys + 1] = t[1] end
  for k = 2, #t do walk(t[k]) end end
walk(l)
rcon.print(table.concat(keys, ' '))""", mod=True)
    row("Tallyman's fails as left, and the box says so", st[0] != "awake" and st[1] != "0"
        and "toc-sig.report" in hover and "toc-sig.hover-admits" in hover,
        f"state={st[0]} fails={st[1]} last={st[2]} after {used // 60} s; hover: {hover}")

    placed = f.lua(TM + ENGINE + "local ok = E.apply_solution('tallymans-crossing') rcon.print(tostring(ok) .. ' levers=' .. E.count_signals(R) .. '/' .. R.levers)", mod=True)
    used = 0
    while st[0] != "awake" and used < 6 * MINUTE:
        f.run_ticks(600)
        used += 600
        st = tm_state(f)
    reward = f.lua(TM + f"""
local s = game.surfaces[R.surface]
local rails = {{}}
for _, e in pairs(R.entities) do if e.valid and e.type == 'straight-rail' then rails[#rails + 1] = e end end
local minable = 0
for _, e in pairs(rails) do if e.minable then minable = minable + 1 end end
local south = s.count_entities_filtered{{area = {{{{R.ox - 1, R.oy + 102}}, {{R.ox + 3, R.oy + 120}}}}, type = 'straight-rail'}}
local R2 = storage.radio
rcon.print('rails=' .. #rails .. ' south=' .. south .. ' minable=' .. minable .. ' xS2=' .. tostring(R2.queued.xS2 or R2.sent.xS2)
  .. ' hints queued=' .. tostring(R2.queued.xT1 or R2.queued.xT2 or false))""", mod=True)
    row("Tallyman's wakes: stretch south, the line handed over", placed.startswith("true levers=3/3") and st[0] == "awake"
        and "rails=216" in reward and "south=9" in reward and "minable=216" in reward and "xS2=true" in reward
        and "hints queued=false" in reward,
        f"solution {placed}; state={st[0]} after {used // 60} s; {reward}")
    f.lua("storage.sig.always_run = nil", mod=True)


V = "local V = package.loaded['__the-old-company__/scripts/act2/village.lua'] "
W = "local W = package.loaded['__the-old-company__/scripts/act2/works.lua'] "


def walls(name):
    """Lua: valid walls / walls expected for a village (19 per house)."""
    return f"""local v = {name}
local ok, n = 0, 0
for _, h in pairs(v.houses) do n = n + 19 for _, w in pairs(h.walls or {{}}) do if w.valid then ok = ok + 1 end end end
"""


def south(f, row):
    """Samar and Emsbach: terrain, Low Kessick, bread and tins, the Emsbach bridge."""
    terrain = f.lua(S + """
local function t(x, y) local x_ = s.get_tile(x, y) return x_ and x_.valid and x_.name or '?' end
local shoal = 0
for x = 1300, 1420 do for y = 836, 843 do if t(x, y) == 'toc-shoal' then shoal = shoal + 1 end end end
local path = 0
for x = 1061, 1179, 6 do local y = math.floor(740 + (x - 1060) / 6) if t(x, y) == 'stone-path' or t(x, y - 1) == 'stone-path' then path = path + 1 end end
local ores = {}
for _, o in pairs({{'copper-ore', 1170, 930}, {'coal', 960, 880}, {'coal', 1510, 950}, {'stone', 1460, 792}}) do
  ores[#ores + 1] = o[1] .. '=' .. s.count_entities_filtered{name = o[1], area = {{o[2] - 8, o[3] - 8}, {o[2] + 8, o[3] + 8}}}
end
rcon.print('bridge_shoal=' .. shoal .. ' branch_path=' .. path .. '/20 ' .. table.concat(ores, ' '))""")
    row("Samar and Emsbach terrain", "bridge_shoal=0" not in terrain and "branch_path=0/" not in terrain
        and "=0 " not in terrain + " ", terrain)

    lk = f.lua(V + W + walls("V.state('lowkessick')") + """
local v = V.state('lowkessick')
local g = V.state()
local ok2, n2 = 0, 0
for _, h in pairs(g.houses) do n2 = n2 + 19 for _, w in pairs(h.walls or {}) do if w.valid then ok2 = ok2 + 1 end end end
local st = W.state('emsbach-bridge')
rcon.print('lk houses=' .. #v.houses .. ' walls=' .. ok .. '/' .. n .. ' depot=' .. tostring(v.depot and v.depot.valid)
  .. ' board=' .. tostring(v.signal and v.signal.valid) .. ' | grindle walls=' .. ok2 .. '/' .. n2
  .. ' | works board=' .. tostring(st.board and st.board.valid) .. ' state=' .. st.state
  .. ' | act2 v' .. storage.act2.version)""", mod=True)
    nums = [p.split("=")[1] for p in lk.split() if p.startswith("walls=")]
    whole = all(a == b for a, b in (x.split("/") for x in nums))
    row("Low Kessick built", "lk houses=8" in lk and "depot=true" in lk and "works board=true" in lk and whole, lk)

    techs = f.lua("""
local t = game.forces.player.technologies
rcon.print('bakery=' .. tostring(t['toc-company-bakery'].enabled) .. ' cannery=' .. tostring(t['toc-company-cannery'].enabled))""")
    row("bakery opens at Grindle stage 2", "bakery=true" in techs and "cannery=false" in techs, techs)

    # Low Kessick to stage 2 (as if 600 coal had been used): the cannery appears
    f.lua(V + "V.state('lowkessick').used.coal = 600 rcon.print('ok')", mod=True)
    f.run_ticks(120)
    lk2 = f.lua(V + """
local v = V.state('lowkessick')
rcon.print('stage=' .. v.stage .. ' houses=' .. #v.houses .. ' cannery=' .. tostring(game.forces.player.technologies['toc-company-cannery'].enabled))""", mod=True)
    row("Low Kessick stage 2 opens the cannery", "stage=2" in lk2 and "houses=14" in lk2 and "cannery=true" in lk2, lk2)

    # Grindle Row to stage 3 (600 bricks used): row 3 and bread and tins on the board
    f.lua(V + "V.state().used['stone-brick'] = 600 rcon.print('ok')", mod=True)
    f.run_ticks(120)
    g3 = f.lua(V + walls("V.state()") + """
local v = V.state()
local cb = v.signal.get_or_create_control_behavior()
local sec = cb.get_section(1)
local o = {}
for i = 1, 4 do local sl = sec and sec.get_slot(i) if sl and sl.value then o[#o + 1] = sl.value.name .. '=' .. tostring(sl.min) end end
rcon.print('stage=' .. v.stage .. ' houses=' .. #v.houses .. ' walls=' .. ok .. '/' .. n .. ' board ' .. table.concat(o, ' '))""", mod=True)
    nums = [p.split("=")[1] for p in g3.split() if p.startswith("walls=")]
    whole = all(a == b for a, b in (x.split("/") for x in nums))
    # 0.10.1: stage 3 uses 60 coal, 40 bricks, 20 bread and 10 tins a minute (30 min on the board;
    # 90 and 60 in 0.9.9-0.10.0)
    row("Grindle Row stage 3", "stage=3" in g3 and "houses=19" in g3 and "coal=1800" in g3 and "stone-brick=1200" in g3
        and "toc-bread=600" in g3 and "toc-tins=300" in g3 and whole, g3)

    # Bread: 20 fresh, then 20 stale (spoiled 60 %, under Grindle Row's 75 %): half Trust.
    # Tins at Low Kessick pay double. Measured over 2 s (10 bread a minute is 1 every 6 s).
    def trust():
        return int(float(f.lua("rcon.print(storage.act2.trust)", mod=True)))
    pays = []
    for label, setup in (("fresh bread", "V.state().depot.get_inventory(defines.inventory.chest).insert{name = 'toc-bread', count = 20}"),
                         ("stale bread", "local i = V.state().depot.get_inventory(defines.inventory.chest) i.insert{name = 'toc-bread', count = 20} "
                          "for k = 1, #i do local st = i[k] if st.valid_for_read and st.name == 'toc-bread' then pcall(function() st.spoil_percent = 0.6 end) end end")):
        f.lua(V + """
local v = V.state()
local i = v.depot.get_inventory(defines.inventory.chest)
i.clear()
v.acc = {}
""" + setup + " rcon.print('ok')", mod=True)
        t0 = trust()
        f.run_ticks(60 * 60)
        used = f.lua(V + "rcon.print(20 - V.state().depot.get_inventory(defines.inventory.chest).get_item_count('toc-bread'))", mod=True)
        pays.append((label, used, trust() - t0))
    (_, u1, p1), (_, u2, p2) = pays
    row("bread pays by freshness", u1 == u2 and u1 != "0" and p1 > 0 and p1 == 2 * p2,
        "; ".join(f"{l}: {u} used, +{p} Trust" for l, u, p in pays))

    halt(f, row)

    # The Emsbach bridge: not enough Trust, then enough; a crew rebuilds it in a minute.
    early = f.lua(W + "storage.act2.trust = 100 rcon.print(tostring(W.ask('emsbach-bridge')))", mod=True)
    f.lua(W + "storage.act2.trust = 4100 rcon.print('ok')", mod=True)
    asked = f.lua(W + "rcon.print(tostring(W.ask('emsbach-bridge')) .. ' trust=' .. storage.act2.trust)", mod=True)
    f.run_ticks(62 * 60)
    done = f.lua(W + S + """
local st = W.state('emsbach-bridge')
local shoal = #s.find_tiles_filtered{area = {{1296, 830}, {1424, 850}}, name = 'toc-shoal'}
local rails = s.count_entities_filtered{area = {{1280, 836}, {1440, 842}}, type = 'straight-rail'}
rcon.print('state=' .. st.state .. ' rails=' .. rails .. ' shoal_left=' .. shoal .. ' tiles=' .. tostring(st.tiles)
  .. ' xB=' .. tostring(storage.radio.queued.xB or storage.radio.sent.xB))""", mod=True)
    row("villages rebuild the Emsbach bridge", early == "false" and asked.startswith("true trust=1") and "state=done" in done
        and "rails=0" not in done and "shoal_left=0" in done and "xB=true" in done,
        f"with 100 Trust: {early}; with 4100: {asked}; after 62 s: {done}")


# Blind round 7's layout (0.9.10): a veteran's loop of track by Grindle Row, a loading stop
# "Doran pickup" on its north side, and a stop renamed "Grindle Row Halt" by the halt sign
# (681, -49): the train arrived with 1200 bricks and 30 tins and nothing was unloaded, because
# the 0.9.9 rule wanted the train seen 100 tiles from the sign. Clockwise: west along y = -47,
# north, east along y = -75, south. Turns from docs/rail-geometry-2.1.md (right turns).
LOOP = V + S + """
local D = defines.direction
for _, e in pairs(s.find_entities_filtered{area = {{610, -95}, {745, -38}}, type = {'tree', 'simple-entity', 'cliff', 'fish'}}) do e.destroy() end
local made, failed = 0, 0
local function rail(name, x, y, d)
  local e = s.create_entity{name = name, position = {x, y}, direction = d, force = 'player'}
  if e then made = made + 1 else failed = failed + 1 end
  return e
end
local W, E, B, T = 633, 717, -47, -75
for x = W, E, 2 do rail('straight-rail', x, B, D.east) rail('straight-rail', x, T, D.east) end
-- W -> N at the west end of the bottom line
rail('curved-rail-a', W - 3, B, 14) rail('curved-rail-b', W - 8, B - 2, 14) rail('curved-rail-b', W - 12, B - 6, 8)
rail('curved-rail-a', W - 14, B - 11, 8) rail('straight-rail', W - 14, B - 14, D.north)
-- N -> E onto the top line
local x0, y0 = W - 14, B - 14
rail('curved-rail-a', x0, y0 - 3, 2) rail('curved-rail-b', x0 + 2, y0 - 8, 2) rail('curved-rail-b', x0 + 6, y0 - 12, 12)
rail('curved-rail-a', x0 + 11, y0 - 14, 12)
-- E -> S at the east end of the top line
rail('curved-rail-a', E + 3, T, 6) rail('curved-rail-b', E + 8, T + 2, 6) rail('curved-rail-b', E + 12, T + 6, 0)
rail('curved-rail-a', E + 14, T + 11, 0) rail('straight-rail', E + 14, T + 14, D.north)
-- S -> W onto the bottom line
x0, y0 = E + 14, T + 14
rail('curved-rail-a', x0, y0 + 3, 10) rail('curved-rail-b', x0 - 2, y0 + 8, 10) rail('curved-rail-b', x0 - 6, y0 + 12, 4)
rail('curved-rail-a', x0 - 11, y0 + 14, 4)
local function stop(name, x, y, d)
  local e = s.create_entity{name = 'train-stop', position = {x, y}, direction = d, force = 'player', raise_built = true}
  if e then e.backer_name = name end
  return e
end
local pick = stop('Doran pickup', 661, T + 2, D.east)
local halt = stop('Grindle Row Halt', 681, B - 2, D.west)
-- the train stands at the Halt as left by hand: a locomotive and a wagon of bricks and tins
local loco = s.create_entity{name = 'locomotive', position = {682, B}, direction = D.west, force = 'player'}
local wagon = s.create_entity{name = 'cargo-wagon', position = {689, B}, direction = D.west, force = 'player'}
if loco then loco.get_fuel_inventory().insert{name = 'coal', count = 50} end
local cargo = wagon and wagon.get_inventory(defines.inventory.cargo_wagon)
if cargo then cargo.insert{name = 'stone-brick', count = 1200} cargo.insert{name = 'toc-tins', count = 30} end
storage.toc_test_wagon = wagon
local v = V.state()
v.depot.get_inventory(defines.inventory.chest).clear()
v.acc = {}
v.rail_frac = 0
local connected = 0
for _, st in pairs({pick, halt}) do if st and st.connected_rail then connected = connected + 1 end end
local train = wagon and wagon.train
rcon.print('rails=' .. made .. ' failed=' .. failed .. ' stops on the track=' .. connected .. '/2 carriages='
  .. (train and #train.carriages or 0) .. ' stage=' .. v.stage .. ' trust=' .. math.floor(storage.act2.trust))"""


def halt(f, row):
    """0.9.10: a train that has loaded at another stop since its last visit is unloaded at a
    village's Halt (any short line counts); a wagon parked there by hand is not, and says why.
    Goods that come by rail pay half as much Trust again; the first train is a radio beat."""
    built = f.lua(LOOP, mod=True)
    row("round 7's loop by Grindle Row built", "failed=0" in built and "stops on the track=2/2" in built
        and "carriages=2" in built and "stage=3" in built, built)
    f.run_ticks(5 * 60)
    parked = f.lua(V + """
local w = storage.toc_test_wagon
local t = w.train
local r = storage.toc_trains and storage.toc_trains[t.id]
local v = V.state()
local zone = v.zone and v.zone[1] and v.zone[1].valid
local hs, ps = {}, {}
for _, st in pairs(game.surfaces['toc-valley'].find_entities_filtered{type = 'train-stop', area = {{600, -100}, {760, -40}}}) do
  local l = st.custom_status and st.custom_status.label
  hs[#hs + 1] = st.backer_name .. '=' .. tostring(l and l[1])
end
rcon.print('parked bricks=' .. w.get_inventory(defines.inventory.cargo_wagon).get_item_count('stone-brick')
  .. ' rail_total=' .. tostring(V.rail_total()) .. ' told=' .. tostring(r and r.told[V.ID]) .. ' zone=' .. tostring(zone)
  .. ' stops: ' .. table.concat(hs, ', '))""", mod=True)
    row("a train left at the Halt by hand is not unloaded, and says why", "parked bricks=1200" in parked
        and "rail_total=0" in parked and "told=true" in parked, parked)
    row("the Halt zone shows on the ground; stops say on hover whether they count", "zone=true" in parked
        and "Grindle Row Halt=toc-village.stop-halt" in parked and "Doran pickup=toc-village.stop-too-far" in parked, parked)

    # its schedule: load at Doran pickup, then the Halt, round the loop
    sched = f.lua("""
local t = storage.toc_test_wagon.train
local ok, err = pcall(function()
  t.schedule = {current = 1, records = {
    {station = 'Doran pickup', wait_conditions = {{type = 'time', compare_type = 'or', ticks = 120}}},
    {station = 'Grindle Row Halt', wait_conditions = {{type = 'time', compare_type = 'or', ticks = 20 * 60}}}}}
  t.manual_mode = false
end)
rcon.print('schedule=' .. tostring(ok) .. ' ' .. tostring(err) .. ' state=' .. tostring(t.state))""", mod=True)
    seen, used = [], 0
    while used < 150 * 60:
        f.run_ticks(5 * 60)
        used += 5 * 60
        st = f.lua(V + """
local w = storage.toc_test_wagon
local t = w.train
local r = storage.toc_trains and storage.toc_trains[t.id]
rcon.print(math.floor(t.front_stock.position.x) .. ',' .. math.floor(t.front_stock.position.y) .. ' state=' .. t.state
  .. ' from=' .. tostring(r and r.from[V.ID]) .. ' bricks=' .. w.get_inventory(defines.inventory.cargo_wagon).get_item_count('stone-brick')
  .. ' rail_total=' .. V.rail_total())""", mod=True)
        seen.append(f"{used // 60}s {st}")
        if "rail_total=0" not in st and "bricks=" in st and int(st.split("bricks=")[1].split()[0]) < 1200:
            # unloading started: let it finish (5 s for 1200 bricks at 200 a second)
            f.run_ticks(8 * 60)
            break
    first = f.lua(V + """
local v = V.state()
local w = storage.toc_test_wagon
local c = w.get_inventory(defines.inventory.cargo_wagon)
rcon.print('wagon bricks=' .. c.get_item_count('stone-brick') .. ' tins=' .. c.get_item_count('toc-tins')
  .. ' rail_total=' .. tostring(V.rail_total()) .. ' first train said=' .. tostring(v.first_train_n)
  .. ' xR1=' .. tostring(storage.radio.queued.xR1 or storage.radio.sent.xR1))""", mod=True)
    row("the train round the loop, loaded at Doran pickup, is unloaded at Grindle Row Halt (radio beat)",
        "schedule=true" in sched and "wagon bricks=0" in first and "tins=0" in first and "rail_total=1230" in first
        and "first train said=1230" in first and "xR1=true" in first, sched + " | " + " ; ".join(seen[-4:]) + " | " + first)
    # what came by rail pays half as much again: a minute at stage 3 uses 40 bricks (1 Trust each
    # at stage 3, since 0.10.1) and 10 tins (3 each), all rail goods, besides the coal and bread
    # the shed does not have
    snap = """
local v = V.state()
rcon.print(math.floor(storage.act2.trust) .. ' ' .. (v.used['stone-brick'] or 0) .. ' ' .. (v.used['toc-tins'] or 0)
  .. ' ' .. (v.rail_used or 0))"""
    a = [int(x) for x in f.lua(V + snap, mod=True).split()]
    f.run_ticks(60 * 60)
    b = [int(x) for x in f.lua(V + snap, mod=True).split()]
    base = (b[1] - a[1]) * 1 + (b[2] - a[2]) * 3
    got = b[0] - a[0]
    row("rail goods earn half as much Trust again", base > 0 and b[3] > a[3] and abs(got - base * 1.5) <= 2,
        f"a minute: {b[1] - a[1]} bricks and {b[2] - a[2]} tins used ({base} Trust on foot), +{got} Trust by rail")
    f.lua("""
local w = storage.toc_test_wagon
if w and w.valid and w.train then for _, c in pairs(w.train.carriages) do c.destroy() end end
storage.toc_test_wagon = nil
rcon.print('ok')""", mod=True)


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
for _, o in pairs({{'iron-ore', 820, 250}, {'coal', 550, 190}, {'stone', 480, 60}, {'copper-ore', 1010, 160}}) do
  ores[#ores + 1] = o[1] .. '=' .. s.count_entities_filtered{name = o[1], area = {{o[2] - 8, o[3] - 8}, {o[2] + 8, o[3] + 8}}}
end
-- the strait (terrain.lua): the old line crosses it on a shoal until the incline wakes
local shoal, sea = 0, 0
for x = 320, 490 do
  local n = t(x, 55 + (x + 170) * -123 / 670)
  if n == 'toc-shoal' then shoal = shoal + 1 end
end
for x = 380, 420 do if t(x, -240) == 'toc-ermita-deep-water' then sea = sea + 1 end end
rcon.print('shoal=' .. shoal .. ' strait_sea=' .. sea .. ' rail(740,-36)=' .. t(740, -36) .. ' ' .. table.concat(ores, ' '))""")
        row("Doran terrain", "shoal=0" not in terrain and "strait_sea=0" not in terrain and "stone-path" in terrain
            and "=0 " not in terrain + " ", terrain)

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
        # 0.9.10: Morwen's "a new street with your bricks" (m21) waits for the first bricks used
        before = f.lua("rcon.print(tostring(storage.radio.queued.m21 or storage.radio.sent.m21))", mod=True)
        f.lua("""
local v = storage.act2.village
v.depot.get_inventory(defines.inventory.chest).insert{name = 'stone-brick', count = 50}
rcon.print('ok')""", mod=True)
        f.run_ticks(3 * MINUTE)
        row("the new street line waits for bricks", before == "nil", f"m21 at stage 2 with no brick used: {before}")
        radio = f.lua("""
local R = storage.radio
local ids = {}
for _, e in pairs(R.log) do ids[#ids + 1] = e.id end
rcon.print(#R.log .. ' sent [' .. table.concat(ids, ',') .. '], queued [' .. table.concat(R.queue, ',') .. ']')""", mod=True)
        row("radio", "m21" in radio, radio)

        # Maestro Pit, round 5's false positive: the shift board wired to the winder and the
        # cage on no wire (or on a wire that carries nothing) must not start a run (0.9.9).
        fp = f.lua("""
local S = storage.ruins.maestro
if not (S and S.cage and S.winder and S.board) then rcon.print('no maestro') return end
local red, green = defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green
local inv = S.cage.get_inventory(defines.inventory.chest)
inv.clear(); inv.insert{name = 'coal', count = 50}
local ok = S.board.get_wire_connector(green, true).connect_to(S.winder.get_wire_connector(green, true), false)
rcon.print('board wired=' .. tostring(ok))""", mod=True)
        f.run_ticks(5 * 60)
        fp += " | " + f.lua("""
local S = storage.ruins.maestro
local l = S.winder.custom_status and S.winder.custom_status.label
rcon.print('shift=' .. S.shift .. ' running=' .. tostring(S.run_end ~= nil) .. ' hover=' .. tostring(l and l[3] and l[3][1]))""", mod=True)
        row("Maestro: the board alone on the winder does not pull", "board wired=true" in fp and "shift=1" in fp
            and "running=false" in fp and "toc-winder-no-cage" in fp, fp)

        # Maestro Pit: wire the cage to the winder (the board stays on green), then send each shift's load.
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
        awake = f.lua("""
local S = storage.ruins.maestro
local l = S.winder.custom_status and S.winder.custom_status.label
rcon.print('winder hover=' .. tostring(l and l[1]) .. ' act2-end said=' .. tostring(storage.goals and storage.goals.ended))""", mod=True)
        row("Maestro wakes", "state=awake" in detail and "toc-winder-awake" in awake, detail + " | " + awake)

        hollow_cross(f, row)
        south(f, row)
        tallymans(f, row)

        # the engine's own "[toc signals]" lines (a failed test run) are not Lua errors
        errs = "\n".join(l for l in f.errors().splitlines() if "[toc signals]" not in l)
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
