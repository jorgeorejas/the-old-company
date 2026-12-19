"""End-to-end check of the epilogue's first slice on a private headless server (Space Age on).

Slice 13 of docs/prototipo.md (v0.13.0; docs/acto4.md «La última ruina en el juego», docs/epilogo-impl.md
steps 1-5): the old launch pad and the step up to Upcast Station.

  * the pad built asleep behind the furnace house (act IV setup version 3): the silo with 30 of its 50
    parts, its bays (20 low density structures, 20 processing units, the fuel bay empty), the fuel
    house's gap with its own words, the light oil tank and the solid fuel bin, every piece grey with
    its hover; "Not researched yet" under the gap while Rocket fuel isn't; the Valley orbitable;
  * an older save (setup version 2) gets the pad, unless something of the player's stands in its box;
  * before the decision nothing at the pad runs, a machine in the gap included, and no E2;
  * the decision ("Finish the work"): E1 (e1f), the pad charted, Upcast Station made over the Valley,
    paused, its hub indestructible, its 930 tiles and its pieces asleep, the thrusters full of fuel and
    no oxidiser; the pad stirs with its own power; the Rocket silo key shown;
  * the pad's clock only runs with Rocket fuel researched: no E2 at 11 minutes without it; E2 at 10
    minutes with it, xE2 at 20; the goal points at the gap after 8;
  * an assembling machine on Rocket fuel in the gap: not awake before a minute, awake after it; the
    Rocket silo key and the boarding permission come back; the silo finishes the rocket from its bays
    and the machine's fuel; a rocket ordered up with a character in it: E3; with Finish the bays are
    refilled for the next one;
  * Upcast: a chemical plant in the gap on Thruster oxidiser stirs the station; taken out it sleeps
    again; put back it wakes Upcast after a minute running, and the thrusters fill with oxidiser;
  * all of it survives a save and a load; "Give it to the villages" (a copy of the save): E1 (e1v),
    no refill after a launch; no Lua error.

Slice 14 (v0.13.1; docs/epilogo-impl.md steps 6-8 and "Después del final"): after the load, "Finish the
work" in orbit: E7 (e7f), the Company's drawing as ghosts on the wing tips (170 tiles, 12 panels, 4
turrets), a ghost taken away back within 10 s, a schedule set too early brings Upcast back to the
Valley's orbit (paused, the goal says why), the drawing built by the hub from what is in it, the goal on
to the schedule; the schedule to Nauvis: E8 (e8f), the goal counts the km; the flight with its asteroids
(the hub stands, the rock-breakers spend magazines); a save and a load in mid-flight; at Nauvis: E9 (e9f,
and e9q with four silences), the Planets key, the plate by the hub, the hub breakable again, the radio
takes nothing but the postcards, the victory screen three seconds later with the game going on; the
Ledger's line; the postcards (P1 on another planet, P2 after 1,000 more goods, P3 ten hours after P2, two
hours apart at least); a new planet's surface peaceful. A station made by 0.13.0 gets its rock-breakers
and wing frames on loading (epilogue setup v2). "Give it to the villages" in orbit (the second game):
E7 (e7v), the ten frames taken down by the hub into ten wing sections, a pod to each lived-in village
that lands on its spot (a hall, a stage up), a second pod to the same village refused, then Morwen's pod
to Saint Orrin (Relay 7 empty, the radio "LIVE · Saint Orrin harbour"), Upcast unpaused; at Nauvis E9
(e9v) and the victory.

What needs a real player (getting in the rocket, arriving on Upcast, E4, E5, question 6, E6, building
from the hub, blueprints refused) is in the scripted playthrough (tools/factorio/e2e_playthrough.py).

    python -m tools.factorio.e2e_epilogue            # starts and stops its own server
    python -m tools.factorio.e2e_epilogue --keep     # leave the server running afterwards
"""
import re
import shutil
import sys
import time
from pathlib import Path

from .server import Factorio, FactorioError

MINUTE = 3600

MOD = """
local P = '__the-old-company__/'
local EP = package.loaded[P .. 'scripts/epilogue/init.lua']
local PAD = package.loaded[P .. 'scripts/act4/pad.lua']
local UP = package.loaded[P .. 'scripts/epilogue/upcast.lua']
local A4 = package.loaded[P .. 'scripts/act4/init.lua']
local D = package.loaded[P .. 'scripts/act4/decision.lua']
local GO = package.loaded[P .. 'scripts/goals.lua']
local LE = package.loaded[P .. 'layout-epilogue.lua']
local PL, UL = LE.pad, LE.upcast
local s = game.surfaces['toc-valley']
local R = storage.radio
local PR = storage.ruins.launchpad or {}
local UR = storage.ruins.upcast or {}
local f = game.forces.player
local function sent(id) return R.sent[id] == true end
local function heard(id) for _, l in ipairs(R.log) do if l.id == id then return true end end return false end
local function goal() local i, g = GO.a4_current() return g and g.id or 'none' end
local function label(e)
  local cs = e and e.valid and e.custom_status
  if not cs then return 'none' end
  local l = cs.label
  if type(l) == 'table' then
    local k = l[1]
    if k:match('note$') and type(l[2]) == 'table' then return k .. ':' .. tostring(l[2][1]) end
    return k
  end
  return tostring(l)
end
local function v(e) return e ~= nil and e.valid end
"""

BUILT = MOD + """
local o = {}
local silo = PR.silo
o[#o + 1] = 'act4 v' .. tostring(storage.act4.version) .. ' state=' .. tostring(PR.state) .. ' built=' .. tostring(PR.built)
o[#o + 1] = 'parts=' .. tostring(v(silo) and silo.rocket_parts) .. ' minable=' .. tostring(v(silo) and silo.minable_flag)
o[#o + 1] = 'lds=' .. PR.bays.lds.get_item_count('low-density-structure') .. ' pu=' .. PR.bays.processor.get_item_count('processing-unit')
  .. ' fuelbay=' .. PR.bays.fuel.get_item_count()
o[#o + 1] = 'oil=' .. math.floor(PR.tank.get_fluid_count('light-oil')) .. ' bin=' .. PR.bin.get_item_count('solid-fuel')
o[#o + 1] = 'gap=' .. tostring(v(PR.gap_entity) and PR.gap_entity.name)
o[#o + 1] = 'silo_hover=' .. label(silo) .. ' bay_hover=' .. label(PR.bays.fuel) .. ' tank_hover=' .. label(PR.tank)
o[#o + 1] = 'research_sign=' .. tostring(PR.research_sign ~= nil and PR.research_sign.valid)
local asleep = 0
for _, e in pairs(PR.entities) do if e.valid and e.disabled_by_script then asleep = asleep + 1 end end
o[#o + 1] = 'asleep=' .. asleep .. '/' .. #PR.entities
o[#o + 1] = 'valley_hidden=' .. tostring(prototypes.space_location['toc-valley'].hidden)
o[#o + 1] = 'upcast=' .. tostring(UP.platform() ~= nil) .. ' started=' .. tostring(EP.started())
o[#o + 1] = 'key=' .. tostring(storage.keys.shown['rocket-silo']) .. '/' .. tostring(f.technologies['rocket-silo'].researched)
rcon.print(table.concat(o, ' '))
"""

# an older save (act IV setup version 2): the pad is not there yet; first with a chest of the
# player's in its box (not built), then without (built)
MIGRATE = MOD + """
local function clear()
  for _, e in pairs(s.find_entities_filtered{area = PL.box}) do
    if e.valid and e.type ~= 'character' then e.destroy() end
  end
  for _, o in pairs(rendering.get_all_objects('the-old-company')) do
    local ok, t = pcall(function() return o.target end)
    if not ok then pcall(function() t = {position = o.left_top.position} end) end
    local pos = t and t.position
    if pos and pos.x >= PL.box.left_top.x and pos.x <= PL.box.right_bottom.x and pos.y >= PL.box.left_top.y
      and pos.y <= PL.box.right_bottom.y then o.destroy() end
  end
  storage.ruins.launchpad = nil
  storage.act4.version = 2
end
clear()
local chest = s.create_entity{name = 'wooden-chest', position = {2405.5, 340.5}, force = 'player'}
A4.setup(s)
local first = storage.ruins.launchpad or {}
local o = {'with_chest=' .. tostring(first.built) .. '/' .. tostring(first.skipped) .. ' v' .. storage.act4.version}
clear()
A4.setup(s)
local again = storage.ruins.launchpad or {}
o[#o + 1] = 'without=' .. tostring(again.built) .. ' v' .. storage.act4.version .. ' parts=' .. tostring(v(again.silo) and again.silo.rocket_parts)
rcon.print(table.concat(o, ' '))
"""

# an assembling machine 2 on Rocket fuel in the fuel house's gap, as a player builds it
GAP_MACHINE = MOD + """
local e = s.create_entity{name = 'assembling-machine-2', position = {PL.gap.x, PL.gap.y}, force = 'player', raise_built = true}
e.set_recipe('rocket-fuel')
rcon.print('machine=' .. tostring(v(e)) .. ' recipe=' .. tostring(e.get_recipe() and e.get_recipe().name))
"""

PAD_STATE = MOD + """
local m = PR.machine
local have, need, ready = PAD.parts()
rcon.print('state=' .. tostring(PR.state) .. ' seconds=' .. tostring(PR.seconds) .. ' made=' .. tostring(v(m) and m.products_finished)
  .. ' parts=' .. have .. '/' .. need .. ' ready=' .. tostring(ready) .. ' fuelbay=' .. PR.bays.fuel.get_item_count('rocket-fuel')
  .. ' key=' .. tostring(f.technologies['rocket-silo'].researched) .. ' boarding=' .. tostring(f.technologies['toc-upcast-boarding'].researched)
  .. ' goal=' .. goal() .. ' power=' .. tostring(m and m.valid and m.status == defines.entity_status.working))
"""

# a character by the pad gets in the ready rocket, sent to Upcast's hub
LAUNCH = MOD + """
local hub = UP.platform().hub
local c = s.create_entity{name = 'character', position = {PL.silo.x, PL.silo.y + 7}, force = 'player'}
local ok, r = pcall(PR.silo.launch_rocket, {type = defines.cargo_destination.station, station = hub}, c)
storage.e2e_char = c
rcon.print('launched=' .. tostring(ok) .. '/' .. tostring(r) .. ' launches=' .. tostring(PR.launches))
"""

AFTER_LAUNCH = MOD + """
local lds, pu = PR.bays.lds.get_item_count('low-density-structure'), PR.bays.processor.get_item_count('processing-unit')
rcon.print('e3=' .. tostring(sent('e3') or R.queued.e3 == true) .. ' launches=' .. tostring(PR.launches)
  .. ' lds=' .. lds .. ' pu=' .. pu .. ' refilled=' .. tostring(lds >= 40 and pu >= 40) .. ' parts=' .. tostring(PR.silo.rocket_parts))
"""

UPCAST = MOD + """
local plat = UP.platform()
local us = UP.surface()
local o = {}
o[#o + 1] = 'paused=' .. tostring(plat.paused) .. ' hub_destructible=' .. tostring(plat.hub.destructible)
o[#o + 1] = 'tiles=' .. us.count_tiles_filtered{name = 'space-platform-foundation'}
o[#o + 1] = 'state=' .. tostring(UR.state) .. ' panels=' .. #UR.panels .. ' thrusters=' .. #UR.thrusters
o[#o + 1] = 'thruster_hover=' .. label(UR.thrusters[1]) .. ' relay=' .. tostring(v(UR.relay))
o[#o + 1] = 'fuel=' .. math.floor(UR.thrusters[1].get_fluid_count('thruster-fuel')) .. '/' .. math.floor(UR.thrusters[2].get_fluid_count('thruster-fuel'))
o[#o + 1] = 'oxid=' .. math.floor(UP.oxidiser())
o[#o + 1] = 'gap=' .. tostring(v(UR.gap_entity) and UR.gap_entity.name)
rcon.print(table.concat(o, ' '))
"""

PLANT_IN = MOD + """
local us = UP.surface()
local e = us.create_entity{name = 'chemical-plant', position = {UL.gap.x, UL.gap.y}, force = 'player', raise_built = true}
e.set_recipe('thruster-oxidizer')
storage.e2e_plant = e
rcon.print('plant=' .. tostring(v(e)) .. ' state=' .. tostring(storage.ruins.upcast.state))
"""
PLANT_OUT = MOD + """
storage.e2e_plant.destroy()
rcon.print('ok')
"""
UP_STATE = MOD + """
local m = UR.machine
rcon.print('state=' .. tostring(UR.state) .. ' seconds=' .. tostring(UR.seconds) .. ' cycles=' .. UP.cycles()
  .. ' made=' .. tostring(v(m) and m.products_finished) .. ' oxid=' .. math.floor(UP.oxidiser())
  .. ' collector=' .. tostring(UR.collector and UR.collector.valid and UR.collector.disabled_by_script)
  .. ' ore_ins=' .. tostring(UR.feed and UR.feed[#UR.feed] and UR.feed[#UR.feed].disabled_by_script) .. ' goal=' .. goal())
"""


# slice 14 (v0.13.1)
ORBIT = MOD + """
local N = EP.endings
local plat = UP.platform()
local us = UP.surface()
local t, pn, g = N.drawing()
local o = {}
o[#o + 1] = 'phase=' .. tostring(storage.epilogue.phase) .. ' ending=' .. N.ending()
o[#o + 1] = 'drawing=' .. t .. '/' .. pn .. '/' .. g
o[#o + 1] = 'tile_ghosts=' .. us.count_entities_filtered{name = 'tile-ghost'} .. ' ghosts=' .. us.count_entities_filtered{name = 'entity-ghost'}
o[#o + 1] = 'paused=' .. tostring(plat.paused) .. ' state=' .. plat.state .. ' at=' .. tostring(plat.space_location and plat.space_location.name)
o[#o + 1] = 'pods=' .. N.landed() .. '/' .. N.pods_needed() .. ' sections=' .. N.sections()
o[#o + 1] = 'breakers=' .. #(UR.breakers or {}) .. ' frames=' .. #(UR.frames or {})
o[#o + 1] = 'departed=' .. tostring(storage.epilogue.departed ~= nil) .. ' won=' .. tostring(storage.epilogue.won ~= nil)
o[#o + 1] = 'goal=' .. goal()
rcon.print(table.concat(o, ' '))
"""

FILL_HUB = MOD + """
local hub = UP.platform().hub
local a = hub.insert{name = 'space-platform-foundation', count = 200}
local b = hub.insert{name = 'solar-panel', count = 12}
local c = hub.insert{name = 'gun-turret', count = 4}
rcon.print('in_hub=' .. a .. '/' .. b .. '/' .. c)
"""

SCHEDULE = MOD + """
local plat = UP.platform()
plat.schedule = {current = 1, records = {{station = 'nauvis'}}}
plat.paused = false
rcon.print('ok')
"""

FLIGHT = MOD + """
local plat = UP.platform()
local ammo = 0
for _, b in pairs(UR.breakers or {}) do if b.valid then ammo = ammo + b.get_item_count('firearm-magazine') end end
local i, g = GO.a4_current()
local lines = g and g.lines and serpent.line(g.lines()) or ''
local dt, dp, dg = EP.endings.drawing()
rcon.print('state=' .. plat.state .. ' km=' .. tostring(EP.endings.km_left()) .. ' hub=' .. tostring(plat.hub and plat.hub.valid) .. ' drawing=' .. dt .. '/' .. dp .. '/' .. dg
  .. ' ammo=' .. ammo .. ' e8=' .. tostring(heard('e8f') or heard('e8v')) .. ' goal=' .. goal() .. ' lines=' .. lines:sub(1, 80)
  .. ' won=' .. tostring(storage.epilogue.won ~= nil))
"""

VICTORY = MOD + """
local s = storage.epilogue
local t = f.technologies
local plat = UP.platform()
rcon.print('won=' .. tostring(s.won ~= nil) .. ' at=' .. tostring(plat.space_location and plat.space_location.name)
  .. ' e9f=' .. tostring(heard('e9f')) .. ' e9v=' .. tostring(heard('e9v')) .. ' e9q=' .. tostring(heard('e9q')) .. ' e9r=' .. tostring(heard('e9r'))
  .. ' planets=' .. tostring(t['planet-discovery-vulcanus'].researched and t['planet-discovery-fulgora'].researched and t['planet-discovery-gleba'].researched)
  .. ' plate=' .. tostring(s.plate ~= nil and s.plate.valid and s.plate.surface == UP.surface())
  .. ' hub_destructible=' .. tostring(plat.hub.destructible) .. ' screen=' .. tostring(s.screen ~= nil)
  .. ' screen_ok=' .. tostring(s.screen_ok) .. ' finished=' .. tostring(game.finished)
  .. ' title=' .. tostring(s.screen_info and s.screen_info.title and s.screen_info.title[1])
  .. ' continuing=' .. tostring(game.finished_but_continuing) .. ' goal=' .. goal())
"""


EP_SUPPLY_FIRST_S = 60


def orbit_finish(f, row):
    f.run_ticks(120)
    out = f.lua(ORBIT, mod=True)
    row("Upcast awake: E7 (e7f) and the Company's drawing as ghosts on the wing tips (170 tiles, 12 panels, 4 turrets)",
        "phase=work ending=finish" in out and f.lua(MOD + "rcon.print(tostring(heard('e7f')))", mod=True) == "true"
        and "ghosts=16" in out and "goal=ep-finish" in out, out)
    # the hub lays tiles from its starter pack: ghosts plus tiles are the 170
    t = f.lua(MOD + """
local us = UP.surface()
local N = EP.endings
local t = N.drawing()
rcon.print(t + us.count_entities_filtered{name = 'tile-ghost'})""", mod=True)
    row("every tile of the drawing is laid or marked", t.strip() == "170", t)
    out = f.lua(ORBIT, mod=True)
    row("a station made by this version has its 4 rock-breakers and 10 wing frames; the frames locked with Finish",
        "breakers=4 frames=10" in out and f.lua(MOD + "rcon.print(tostring(UR.frames[1].minable_flag))", mod=True) == "false", out)
    # a ghost taken away comes back within 10 s
    f.lua(MOD + """
local us = UP.surface()
for _, e in pairs(us.find_entities_filtered{ghost_name = 'gun-turret'}) do e.destroy() end
rcon.print('ok')""", mod=True)
    f.run_ticks(11 * 60)
    out = f.lua(MOD + "rcon.print('turret_ghosts=' .. UP.surface().count_entities_filtered{ghost_name = 'gun-turret'})", mod=True)
    row("a turret ghost taken away is back within 10 s", "turret_ghosts=4" in out, out)
    # v0.14.1: the Company's supply rockets bring the foundation, nobody on the ground; the goal says
    # when the next comes and how to go down (Drop to a planet)
    f.run_ticks((EP_SUPPLY_FIRST_S + 5) * 60)
    out = f.lua(MOD + """
local s = storage.epilogue.supply or {}
local i, g = GO.a4_current()
local lines = serpent.line(g.lines())
local hub = UP.platform().hub
rcon.print('sent=' .. tostring(s.sent) .. ' hub=' .. hub.get_item_count('space-platform-foundation') .. ' laid=' .. EP.endings.drawing()
  .. ' supply_line=' .. tostring(lines:find('ep-supply', 1, true) ~= nil) .. ' way_down=' .. tostring(lines:find('ep-way-down', 1, true) ~= nil))""", mod=True)
    m = re.search(r"sent=(\d+)", out)
    row("Finish the work: a Company supply rocket brings the drawing's foundation to the hub, and the goal names the next and the way down",
        bool(m) and int(m.group(1)) > 0 and "supply_line=true" in out and "way_down=true" in out, out)
    # a schedule before the work is done: held in the Valley's orbit, and the goal says why
    f.lua(SCHEDULE, mod=True)
    f.run_ticks(5 * 60)
    out = f.lua(ORBIT, mod=True)
    lines = f.lua(MOD + "local i, g = GO.a4_current() rcon.print(serpent.line(g.lines()))", mod=True)
    row("a schedule set before the drawing is done: Upcast stays in the Valley's orbit, paused; the goal says it won't leave",
        "paused=true" in out and "at=toc-valley" in out and "departed=false" in out and "ep-wont-leave" in lines, out + " | " + lines[:160])
    out = f.lua(FILL_HUB, mod=True)
    used, out = wait_for(f, ORBIT, "phase=go", 5 * MINUTE, step=10 * 60)
    # the schedule set too early is still there: done, Upcast leaves at once (the goal skips to the flight)
    row("the hub builds the drawing from what is put into it; done, Upcast is free to leave on the schedule it has",
        "drawing=170/12/4" in out and "phase=go" in out and "paused=false" in out and ("goal=ep-schedule" in out or "goal=ep-flight" in out),
        f"{used / 60:.0f} s; {out}")
    # the station's oxidiser plant may have been taken out by a test before: it is in the gap
    f.lua(SCHEDULE, mod=True)
    used, out = wait_for(f, FLIGHT, "state=2", MINUTE, step=5 * 60)
    f.run_ticks(5 * 60)
    out = f.lua(FLIGHT, mod=True)
    row("a schedule to Nauvis: Upcast sets off, E8 (e8f), the goal counts the km",
        "state=2" in out and "e8=true" in out and "goal=ep-flight" in out and "ep-km" in out, out)
    return out


def flight_to_victory(f, row, tag):
    used, out = wait_for(f, VICTORY, "won=true", 8 * MINUTE, step=30 * 60)
    fl = f.lua(FLIGHT, mod=True)
    ok = "won=true" in out and "hub=true" in fl and "ammo=400" not in fl
    if tag == "Finish":
        # the drawing came through (its turrets kept in magazines): a rock may still take one panel or
        # one turret on the way (Space Age as usual; the hub puts back what it has spares of)
        m = re.search(r"drawing=(\d+)/(\d+)/(\d+)", fl)
        ok = ok and m is not None and int(m.group(2)) >= 11 and int(m.group(3)) >= 3
    row(f"the flight: Upcast reaches Nauvis with its hub standing, the rock-breakers spent magazines ({tag})",
        ok, f"{used / 60:.0f} s; {fl}")
    f.run_ticks(4 * 60)
    return f.lua(VICTORY, mod=True)


def after_victory(f, row):
    out = f.lua(MOD + """
local lib = package.loaded[P .. 'scripts/lib.lua']
lib.enqueue('xU1') lib.enqueue('m40')
local ok = R.queued.xU1 == nil and R.queued.m40 == nil
rcon.print('radio_quiet=' .. tostring(ok))""", mod=True)
    row("after the victory the radio takes nothing but the postcards", "radio_quiet=true" in out, out)
    out = f.lua(MOD + """
local C = EP.postcards
local c = storage.epilogue.cards
C.due(1)
C.upkeep()
local p1 = R.queued.p1f == true or sent('p1f')
-- 1,000 more goods at Grindle Row: P2 is due, and waits two hours after P1
local V = package.loaded[P .. 'scripts/act2/village.lua']
V.state('grindle').used.coal = (V.state('grindle').used.coal or 0) + 1000
C.upkeep()
local p2_early = R.queued.p2f == true or sent('p2f')
c.last = game.tick - C.GAP
C.upkeep()
local p2 = R.queued.p2f == true or sent('p2f')
-- ten hours after P2, P3
c.sent[2] = game.tick - C.P3_AFTER
c.last = game.tick - C.GAP
C.upkeep()
local p3 = R.queued.p3f == true or sent('p3f')
rcon.print('p1=' .. tostring(p1) .. ' p2_early=' .. tostring(p2_early) .. ' p2=' .. tostring(p2) .. ' p3=' .. tostring(p3))""", mod=True)
    row("postcards: P1 on another planet; P2 after 1,000 more goods, not within two hours of P1; P3 ten hours after P2",
        "p1=true p2_early=false p2=true p3=true" in out, out)
    f.run_ticks(60 * 60)
    out = f.lua(MOD + """
local ok = false
for _, l in ipairs(R.log) do if l.id == 'p1f' then ok = true end end
local s = game.planets['vulcanus'].create_surface()
rcon.print('p1_heard=' .. tostring(ok) .. ' vulcanus_peaceful=' .. tostring(s.peaceful_mode) .. ' nauvis_peaceful=' .. tostring(game.surfaces.nauvis.peaceful_mode))""", mod=True)
    row("the postcard plays with its picture's line; a new planet's surface is peaceful, and Nauvis",
        "p1_heard=true vulcanus_peaceful=true nauvis_peaceful=true" in out, out)


def migrate_extras(f, row):
    out = f.lua(MOD + """
for _, e in pairs(UR.breakers or {}) do if e.valid then e.destroy() end end
for _, e in pairs(UR.frames or {}) do if e.valid then e.destroy() end end
UR.breakers, UR.frames, UR.extras = nil, nil, nil
storage.epilogue.version = 1
EP.setup()
rcon.print('breakers=' .. #(UR.breakers or {}) .. ' frames=' .. #(UR.frames or {}) .. ' version=' .. storage.epilogue.version)""", mod=True)
    row("a station made by 0.13.0 gets its rock-breakers and wing frames on loading (epilogue setup v2)",
        "breakers=4 frames=10 version=2" in out, out)


def orbit_villages(f, row):
    f.run_ticks(120)
    out = f.lua(ORBIT, mod=True)
    e7 = f.lua(MOD + "rcon.print(tostring(heard('e7v')))", mod=True)
    row("Give it to the villages, Upcast awake: E7 (e7v); no drawing; the frames can come down; the goal is the wings",
        e7 == "true" and "ending=villages" in out and "ghosts=0" in out and "goal=ep-villages" in out
        and f.lua(MOD + "rcon.print(tostring(UR.frames[1].minable_flag))", mod=True) == "true", e7 + " " + out)
    f.lua(MOD + "for _, e in pairs(UR.frames) do if e.valid then e.order_deconstruction('player') end end rcon.print('ok')", mod=True)
    used, out = wait_for(f, ORBIT, "sections=10", 3 * MINUTE, step=5 * 60)
    row("the ten frames marked for deconstruction: the hub takes them down into ten wing sections",
        "sections=10" in out, f"{used / 60:.0f} s; {out}")
    out = f.lua(MOD + """
local N = EP.endings
local V = package.loaded[P .. 'scripts/act2/village.lua']
storage.e2e_stage = V.state('grindle').stage
local a = N.drop('grindle')
local b = N.drop('grindle')
local c = N.drop('lowkessick')
rcon.print('first=' .. a .. ' again=' .. b .. ' second=' .. c .. ' sections=' .. N.sections())""", mod=True)
    row("a pod to Grindle Row and one to Low Kessick, two sections each; a second pod to the same village refused",
        "first=toc-msg.drop-sent-ok again=toc-msg.drop-done second=toc-msg.drop-sent-ok sections=6" in out, out)
    used, out = wait_for(f, MOD + """
local s = storage.epilogue
local V = package.loaded[P .. 'scripts/act2/village.lua']
local LE2 = package.loaded[P .. 'layout-epilogue.lua']
local p = s.pods.grindle
local d = p and p.hall and p.hall.valid and math.sqrt((p.hall.position.x - LE2.drops.grindle.x) ^ 2 + (p.hall.position.y - LE2.drops.grindle.y) ^ 2)
rcon.print('landed=' .. EP.endings.landed() .. ' hall_from_spot=' .. tostring(d and math.floor(d)) .. ' stage_up=' .. tostring(V.state('grindle').stage > storage.e2e_stage)
  .. ' containers=' .. s.platform.surface.count_entities_filtered{name = 'cargo-pod-container'} + game.surfaces['toc-valley'].count_entities_filtered{name = 'cargo-pod-container'})""",
        "landed=2", 3 * MINUTE, step=5 * 60)
    row("the pods land on each village's spot: a hall from the wing, the village a stage up, no pod box left",
        "landed=2" in out and "hall_from_spot=0" in out and "stage_up=true" in out and "containers=0" in out, out)
    used, out = wait_for(f, MOD + """
local s = storage.epilogue
rcon.print('morwen=' .. tostring(s.morwen and s.morwen.landed ~= nil) .. ' where=' .. tostring(R.where) .. ' relay=' .. tostring(UR.relay and UR.relay.valid and UR.relay.name)
  .. ' title=' .. serpent.line(package.loaded[P .. 'scripts/lib.lua'].radio_title()) .. ' phase=' .. tostring(s.phase) .. ' paused=' .. tostring(s.platform.paused) .. ' goal=' .. goal())""",
        "morwen=true", 3 * MINUTE, step=5 * 60)
    row("after the last village's pod, Morwen's to Saint Orrin: Relay 7 empty, the radio LIVE · Saint Orrin harbour, Upcast free to leave, the goal asks for a schedule",
        "morwen=true where=orrin relay=toc-relay-seven-empty" in out and "radio-title-orrin" in out and "phase=go paused=false" in out and "goal=ep-schedule" in out, out)


def wait_for(f, code, word, ticks, step=30 * 60):
    used, out = 0, f.lua(code, mod=True)
    while word not in out and used < ticks:
        f.run_ticks(step)
        used += step
        out = f.lua(code, mod=True)
    return used, out


def pad_section(f, row):
    out = f.lua(BUILT, mod=True)
    row("the old launch pad built asleep behind the furnace house: 30 of 50 parts, its bays, the gap, its hovers",
        "act4 v3 state=dormant built=true" in out and "parts=30" in out and "minable=false" in out
        and "lds=20 pu=20 fuelbay=0" in out and "bin=500" in out and "oil=9" in out and "gap=toc-gap-fuel" in out
        and "silo_hover=toc-hover.pad-silo-dormant" in out and "bay_hover=entity-status.toc-dormant-note:toc-hover.pad-bay-fuel" in out
        and "research_sign=true" in out, out)
    row("the Valley is orbitable; no Upcast yet; the Rocket silo key not shown",
        "valley_hidden=false" in out and "upcast=false started=false" in out and "key=nil/false" in out, out)
    out = f.lua(MIGRATE, mod=True)
    row("an older save (act IV setup v2): not built over the player's chest, built without it",
        "with_chest=nil/1 v3" in out and "without=true v3 parts=30" in out, out)
    # before the decision: a machine in the gap does nothing, no E2 with Rocket fuel researched
    f.lua(MOD + "f.technologies['rocket-fuel'].researched = true rcon.print('ok')", mod=True)
    f.lua(GAP_MACHINE, mod=True)
    f.run_ticks(11 * MINUTE)
    out = f.lua(PAD_STATE + "rcon.print('e2=' .. tostring(sent('e2') or R.queued.e2 == true))", mod=True)
    row("before the decision: the pad sleeps with a machine in the gap, and no E2 at 11 minutes",
        "state=dormant" in out and "e2=false" in out and "made=0" in out, out)
    f.lua(MOD + """
for _, e in pairs(s.find_entities_filtered{name = 'assembling-machine-2', area = PL.box}) do e.destroy() end
f.technologies['rocket-fuel'].researched = false
rcon.print('ok')""", mod=True)


def decision(f, row, ending):
    out = f.lua(MOD + f"""
-- act IV's first goals as a player has done them (through the gate, the ledger read)
storage.act4.entered = storage.act4.entered or game.tick
storage.act4.ledger_read = storage.act4.ledger_read or game.tick
local ok = D.force('{ending}')
local hub = UP.platform() and UP.platform().hub
rcon.print('decided=' .. tostring(ok) .. ' started=' .. tostring(EP.started()) .. ' ending=' .. tostring(storage.epilogue.ending)
  .. ' pad=' .. tostring(storage.ruins.launchpad.state) .. ' upcast=' .. tostring(UP.platform() ~= nil)
  .. ' hub=' .. tostring(hub and hub.valid) .. ' power=' .. tostring(storage.ruins.launchpad.power.power_production > 0))""", mod=True)
    return out


def clock_section(f, row):
    f.run_ticks(5 * 60)
    out = f.lua(MOD + """
rcon.print('e1f=' .. tostring(heard('e1f')) .. ' revealed=' .. tostring(storage.revealed.launchpad)
  .. ' key_shown=' .. tostring(storage.keys.shown['rocket-silo']) .. ' goal=' .. goal() .. ' silo_hover=' .. label(PR.silo))""", mod=True)
    row("E1 (e1f) heard, the launch pad charted, the Rocket silo key shown, the goal at the pad, the silo stirring",
        "e1f=true revealed=true key_shown=true" in out and "goal=ep-pad" in out and "pad-silo-stirring" in out, out)
    # v0.14.3: the decision opens the pad's drawing office with the Company's rocket fuel patent
    out = f.lua(MOD + """
local t = f.technologies['toc-company-rocket-fuel']
local o = PR.office
local cost = t and (t.research_unit_count .. 'x' .. #t.research_unit_ingredients .. '@' .. t.research_unit_energy / 60)
rcon.print('patent=' .. tostring(t and t.enabled) .. '/' .. tostring(t and t.researched) .. ' cost=' .. tostring(cost)
  .. ' office=' .. tostring(o and o.valid and o.name) .. ' lab=' .. tostring(o and o.valid and o.type)
  .. ' powerless=' .. tostring(o and o.valid and o.prototype.electric_energy_source_prototype == nil)
  .. ' at=' .. tostring(o and o.valid and (o.position.x .. ',' .. o.position.y))
  .. ' recipe=' .. tostring(f.recipes['rocket-fuel'].enabled)
  .. ' crossed=' .. tostring(PR.research_sign ~= nil and PR.research_sign.valid and PR.research_text == nil)
  .. ' gap_hover=' .. tostring(PR.gap_entity and PR.gap_entity.valid and PR.gap_entity.custom_status
       and serpent.line(PR.gap_entity.custom_status.label):find('toc-company-rocket-fuel', 1, true) ~= nil)
  .. ' plate=' .. tostring((function()
       for _, sg in pairs(storage.signs or {}) do
         if sg.key == '{"toc-place.pad-office"}' and sg.entity and sg.entity.valid then return true end
       end
       return false end)())
  .. ' known=' .. tostring(PAD.fuel_known()))""", mod=True)
    # v0.14.5 (signs): no words in the air: the office's name on a Company plate, rocket fuel crossed out
    # over the gap, whose hover names the patent
    row("the decision opens the pad's drawing office (a lab with no power, its name on a plate) with the Company's rocket fuel patent: 50 units of red and green, 15 s, shown, not researched; the gap's hover names it",
        "patent=true/false cost=50x2@15" in out and "office=toc-pad-office lab=lab powerless=true" in out
        and "recipe=false" in out and "crossed=true gap_hover=true plate=true" in out and "known=false" in out, out)
    out = f.lua(UPCAST, mod=True)
    row("Upcast Station over the Valley: paused, the hub indestructible, 930 tiles, asleep, fuel in both thrusters, no oxidiser",
        "paused=true hub_destructible=false" in out and "tiles=930" in out and "state=dormant panels=12 thrusters=2" in out
        and "thruster_hover=entity-status.toc-dormant-note:toc-hover.up-thruster" in out and "relay=true" in out
        and "oxid=0" in out and "gap=toc-gap-oxidiser" in out and "fuel=0/" not in out, out)
    # the player within sight of the pad: its first goal is done (a character standing there)
    f.lua(MOD + "storage.ruins.launchpad.seen = game.tick rcon.print('ok')", mod=True)
    f.run_ticks(11 * MINUTE)
    out = f.lua(MOD + "rcon.print('e2=' .. tostring(sent('e2') or R.queued.e2 == true) .. ' goal=' .. goal())", mod=True)
    row("no E2 at 11 minutes while Rocket fuel is not researched; the goal is to fuel the rocket",
        "e2=false" in out and "goal=ep-fuel" in out, out)
    out = f.lua(MOD + """
local ep_lines = serpent.line(GO.ACT4[select(1, GO.a4_current())].lines())
f.technologies['toc-company-rocket-fuel'].researched = true
rcon.print('lines=' .. ep_lines .. ' recipe=' .. tostring(f.recipes['rocket-fuel'].enabled) .. ' known=' .. tostring(PAD.fuel_known()))""", mod=True)
    row("the fuel goal says where the patent is (ep-fuel-patent) until it is known; the patent researched unlocks rocket fuel",
        "toc-goals.ep-fuel-patent" in out and "recipe=true known=true" in out, out)
    f.run_ticks(8 * MINUTE + 120)
    out = f.lua(MOD + """
local i, g = GO.a4_current()
local t = g.target()
rcon.print('e2=' .. tostring(sent('e2') or R.queued.e2 == true) .. ' target=' .. t.x .. ',' .. t.y .. ' nudge=' .. tostring(g.nudge_when()))""", mod=True)
    row("8 minutes stuck with the Company's patent researched: the goal's arrow goes to the gap; no E2 yet",
        "e2=false" in out and "target=2430.5,330.5 nudge=true" in out, out)
    f.run_ticks(2 * MINUTE + 120)
    out = f.lua(MOD + "rcon.print('e2=' .. tostring(sent('e2') or R.queued.e2 == true) .. ' xE2=' .. tostring(sent('xE2') or R.queued.xE2 == true))", mod=True)
    row("E2 at 10 minutes stuck with Rocket fuel researched", "e2=true xE2=false" in out, out)
    f.run_ticks(10 * MINUTE + 120)
    out = f.lua(MOD + "rcon.print('xE2=' .. tostring(sent('xE2') or R.queued.xE2 == true))", mod=True)
    row("xE2 at 20 minutes", "xE2=true" in out, out)


# v0.14.4 (blind rounds 10 and 12): a chemical plant in the pad's fuel gap says it can't make rocket
# fuel and which machines do, as the game's recipe tooltip says; the assembling machine 2 does not
WRONG_MACHINE = MOD + """
local e = s.create_entity{name = 'chemical-plant', position = {PL.gap.x, PL.gap.y}, force = 'player', raise_built = true}
local cs = e.custom_status
local l = cs and cs.label
local list = l and serpent.line(l[3]) or ''
local o = 'wrong=' .. tostring(l and l[1]) .. ' diode=' .. tostring(cs and cs.diode == defines.entity_status_diode.red)
  .. ' am2=' .. tostring(list:find('assembling-machine-2', 1, true) ~= nil) .. ' chem=' .. tostring(list:find('chemical-plant', 1, true) ~= nil)
  .. ' product=' .. tostring(l and serpent.line(l[2]):find('rocket-fuel', 1, true) ~= nil)
e.destroy()
local a = s.create_entity{name = 'assembling-machine-2', position = {PL.gap.x, PL.gap.y}, force = 'player', raise_built = true}
local acs = a.custom_status
o = o .. ' right=' .. tostring(acs and acs.label and acs.label[1] or 'none')
a.destroy()
rcon.print(o)
"""


def wake_section(f, row):
    out = f.lua(WRONG_MACHINE, mod=True)
    row("a chemical plant in the pad's fuel gap: red, can't make rocket fuel, made in the assembling machine 2 (not the chemical plant); an assembling machine 2 is not told so",
        "wrong=toc-hover.gap-wrong diode=true am2=true chem=false product=true right=none" in out, out)
    f.run_ticks(60)
    out = f.lua(GAP_MACHINE, mod=True)
    f.run_ticks(50 * 60)
    out = f.lua(PAD_STATE, mod=True)
    early = out
    used, out = wait_for(f, PAD_STATE, "state=awake", 4 * MINUTE, step=10 * 60)
    row("an assembling machine on Rocket fuel in the gap: stirring at 50 s, awake after a minute of fuel",
        "state=stirring" in early and "state=awake" in out, early + " | " + out)
    row("awake: the Rocket silo key and the permission to ride the rocket up come back",
        "key=true boarding=true" in out and "goal=ep-rocket" in out, out)
    used, out = wait_for(f, PAD_STATE, "ready=true", 12 * MINUTE, step=MINUTE)
    row("the silo finishes the Company's rocket from its bays and the machine's fuel",
        "ready=true" in out and "parts=50/50" in out, f"{used / MINUTE:.0f} min more; {out}")
    out = f.lua(LAUNCH, mod=True)
    f.run_ticks(120)
    out += " | " + f.lua(AFTER_LAUNCH, mod=True)
    return out


def upcast_section(f, row):
    # what arriving aboard gives (the playthrough checks the arrival itself): the station's patent
    f.lua(MOD + "f.technologies['toc-upcast-propellant'].researched = true rcon.print('ok')", mod=True)
    f.lua(PLANT_IN, mod=True)
    f.run_ticks(20 * 60)
    stir = f.lua(UP_STATE, mod=True)
    f.lua(PLANT_OUT, mod=True)
    f.run_ticks(120)
    out = f.lua(UP_STATE, mod=True)
    row("a chemical plant in Upcast's gap stirs the station; taken out, it sleeps again",
        "state=stirring" in stir and "collector=true" in stir and "state=dormant" in out, stir + " | " + out)
    f.lua(PLANT_IN, mod=True)
    f.run_ticks(50 * 60)
    early = f.lua(UP_STATE, mod=True)
    used, out = wait_for(f, UP_STATE, "state=awake", 4 * MINUTE, step=10 * 60)
    row("put back on Thruster oxidiser: not awake at 50 s, awake after a minute running; oxidiser in the thrusters",
        "state=stirring" in early and "state=awake" in out and "oxid=0" not in out and "collector=false" in out, early + " | " + out)
    row("once Upcast is awake the goals go on to the Company's drawing (Finish the work)", "goal=ep-finish" in out, out)


def main(argv):
    keep = "--keep" in argv
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = Factorio.start("debug", timeout=400)
    try:
        f.run_ticks(60)
        pad_section(f, row)
        out = decision(f, row, "finish")
        row("Finish the work: the epilogue starts; Upcast made; the pad stirs with its own power",
            "decided=true started=true ending=finish pad=stirring upcast=true hub=true power=true" in out, out)
        errs = f.errors()
        clock_section(f, row)
        out = wake_section(f, row)
        row("a rocket sent up with a character in it: E3; with Finish the bays are refilled",
            "launched=true/true" in out and "e3=true" in out and "launches=1" in out and "refilled=true" in out, out)
        out = f.lua(UPCAST, mod=True)
        upcast_section(f, row)
        errs += "\n" + f.errors()
        path2, _ = f.save("epilogue-awake")
        time.sleep(3)
        f.stop()
        copy2 = str(Path(path2).with_name("epilogue-awake-copy.zip"))
        shutil.copy(path2, copy2)
        f = Factorio.start(save=copy2, timeout=400)
        f.run_ticks(120)
        out = f.lua(MOD + """
rcon.print('pad=' .. tostring(PR.state) .. ' upcast=' .. tostring(UR.state) .. ' plat=' .. tostring(UP.platform() ~= nil)
  .. ' key=' .. tostring(f.technologies['rocket-silo'].researched) .. ' goal=' .. goal() .. ' version=' .. tostring(storage.epilogue.version))""", mod=True)
        row("after a save and a load: the pad and Upcast awake, the key kept; the station's work in orbit starts",
            "pad=awake upcast=awake plat=true key=true" in out and "goal=ep-finish" in out and "version=2" in out, out)
        # slice 14: Finish the work in orbit, the flight, Nauvis
        orbit_finish(f, row)
        path3, _ = f.save("epilogue-flight")
        time.sleep(3)
        f.stop()
        copy3 = str(Path(path3).with_name("epilogue-flight-copy.zip"))
        shutil.copy(path3, copy3)
        f = Factorio.start(save=copy3, timeout=400)
        f.run_ticks(120)
        out = f.lua(FLIGHT, mod=True)
        row("a save and a load in mid-flight: still on its way to Nauvis", "state=2" in out and "goal=ep-flight" in out, out)
        # four of the six questions asked and left unanswered, the last two (5 and 6) answered: e9r,
        # not e9q, follows E9 (v0.14.4, blind round 12; since 0.14.3 only the questions the radio asked
        # count, so a test game that never heard them says they were asked)
        f.lua(MOD + """for _, id in pairs({'m9', 'm21', 'm29', 'm37', 'm42', 'e5'}) do R.sent[id] = true end
storage.answers = storage.answers or {}
storage.answers[1], storage.answers[2], storage.answers[3], storage.answers[4] = nil, nil, 'c', nil
storage.answers[5], storage.answers[6] = 'a', 'a'
rcon.print('ok')""", mod=True)
        out = flight_to_victory(f, row, "Finish")
        row("at Nauvis: E9 (e9f), the Planets key, the plate by the hub, the hub breakable, the victory screen set (title, game state), the game goes on",
            "won=true at=nauvis e9f=true" in out and "planets=true plate=true hub_destructible=true screen=true" in out
            and "screen_ok=true" in out and "title=toc-ending.title" in out and "goal=none" in out, out)
        row("Finish, four silences but questions 5 and 6 answered: Morwen's last word is e9r, not \"You never said much\" (e9q)",
            "e9q=false e9r=true" in out, out)
        after_victory(f, row)
        migrate_extras(f, row)
        errs += "\n" + f.errors()
        f.stop()
        # Give it to the villages: a fresh game decided the other way
        # decided the way 0.12.2 did (no epilogue at the decision), then loaded by this version: the
        # epilogue setup starts it
        f = Factorio.start("debug", timeout=400)
        f.run_ticks(60)
        old = f.lua(MOD + """
local lib = package.loaded[P .. 'scripts/lib.lua']
local keep = lib.epilogue
lib.epilogue = nil
storage.act4.entered, storage.act4.ledger_read = game.tick, game.tick
D.force('villages')
lib.epilogue = keep
local before = tostring(EP.started())
storage.epilogue = nil
EP.setup()
rcon.print('before=' .. before .. ' after=' .. tostring(EP.started()) .. ' ending=' .. tostring(storage.epilogue.ending)
  .. ' plat=' .. tostring(UP.platform() ~= nil) .. ' version=' .. tostring(storage.epilogue.version))""", mod=True)
        row("a save decided with 0.12.2: the epilogue starts on loading this version, with its ending",
            "before=false after=true ending=villages plat=true version=2" in old, old)
        out = "decided=true started=true ending=villages"
        f.run_ticks(5 * 60)
        out += " | " + f.lua(MOD + "rcon.print('e1v=' .. tostring(heard('e1v')) .. ' e1f=' .. tostring(heard('e1f')))", mod=True)
        f.lua(MOD + "PAD.force_wake() PR = storage.ruins.launchpad PR.silo.rocket_parts = 49 rcon.print('ok')", mod=True)
        f.lua(MOD + """
storage.ruins.launchpad.bays.fuel.insert{name = 'rocket-fuel', count = 5}
rcon.print('ok')""", mod=True)
        wait_for(f, PAD_STATE, "ready=true", 3 * MINUTE, step=30 * 60)
        out2 = f.lua(LAUNCH, mod=True)
        f.run_ticks(120)
        out2 += " | " + f.lua(AFTER_LAUNCH, mod=True)
        # v0.14.1: refilled with either ending, so there is always a rocket back up from the Valley
        row("Give it to the villages: E1 is e1v; after a launch the bays are refilled too (a rocket back up)",
            "ending=villages" in out and "e1v=true e1f=false" in out and "launched=true/true" in out2 and "refilled=true" in out2, out + " || " + out2)
        # slice 14: Give it to the villages in orbit
        f.lua(MOD + """
f.technologies['toc-upcast-propellant'].researched = true
rcon.print('ok')""", mod=True)
        f.lua(PLANT_IN, mod=True)
        wait_for(f, UP_STATE, "state=awake", 4 * MINUTE, step=10 * 60)
        orbit_villages(f, row)
        # five silences, question 6 among them: e9q (v0.14.4)
        f.lua(MOD + """for _, id in pairs({'m9', 'm21', 'm29', 'm37', 'm42', 'e5'}) do R.sent[id] = true end
storage.answers = storage.answers or {}
for q = 1, 6 do storage.answers[q] = nil end
storage.answers[5] = 'b'
rcon.print('ok')""", mod=True)
        f.lua(SCHEDULE, mod=True)
        out = flight_to_victory(f, row, "Give it to the villages")
        row("Give it to the villages at Nauvis: E9 (e9v), the Planets key, the victory screen set",
            "won=true at=nauvis" in out and "e9v=true" in out and "e9f=false" in out and "planets=true" in out
            and "screen=true screen_ok=true" in out and "title=toc-ending.title" in out, out)
        row("Give it to the villages, five silences with question 6 unanswered: e9q, not e9r",
            "e9q=true e9r=false" in out, out)
        errs += "\n" + f.errors()
        errs = "\n".join(l for l in errs.splitlines() if "[toc signals]" not in l and "not built" not in l)
        row("no Lua errors", not errs.strip(), errs.strip()[:300] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nEpilogue (slices 13 and 14) end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
