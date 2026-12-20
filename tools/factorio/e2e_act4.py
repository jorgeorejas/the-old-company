"""End-to-end check of Act IV (Number One Works) on a private headless server.

Compound and furnace section (slice 11 of docs/prototipo.md, v0.12.0; docs/acto4.md, «El horno en
el juego»):

  * built asleep (act IV setup version 1): the four stations, the bunkers and the gas tank, the
    Company's belts, pipes and inserters (each one taking from and giving to the right piece), the
    slag gap, the offices and their ledger, the station board, the plate wall; every machine grey
    with its own hover note; the furnace charted on the map from the first minute;
  * an older save with something of the player's inside the wall is not built over (skipped);
  * before the gate opens: nothing runs even fed, the ledger is shut, no m36, the Number One
    causeway's board waits for the gate;
  * the gate open: the sidings laid (a train stop), the line stirs; going in plays m36 and the act
    IV plates are uncovered; the act IV goals start at the ledger;
  * the ledger: the patent "Number One drawings" (the slag mill's recipe among them) and m37 with
    question 4; m38 (a, b or c) at the first station lit;
  * the causeway: 6,000 Trust (5,999 is not enough), a minute of works, its track laid, xN1;
  * fed and left alone: the four stations light one by one, then the furnace chokes on its slag;
    the goal points at the gap after 8 minutes choked, with its nudge; m40 and m41 at 10 and 20;
  * the bunkers say what they take; a ghost in the gap is nothing there;
  * a chest in the gap takes the slag but wakes nothing; a slag mill can be placed in the gap,
    and taking it out puts the count back to zero; with the mill the furnace wakes after a minute
    of the whole line working, not before; all act IV goals of this slice done;
  * /toc-goto lands by each of the works' places; all of it survives a save and a load;
  * no Lua error.

Decision section (slice 12, v0.12.2; docs/acto4.md «El mando del horno», checks 7-9 and 11), on two
copies of the save with the furnace lit:

  * the control "Cold" on hover until lit, then "Lit"; nothing can be chosen before Morwen; at the
    control m42 (question 5, urgent) and the goal's "Morwen speaks first" line;
  * answered: m43a right after; unanswered (the other copy): no m43 at a minute, m43c at 90 s;
  * a choice asks to confirm, Back clears it, Confirm decides, and it can't be decided twice;
  * in both endings the Quality module key comes back and adv-2, lds-2 and the six covered plates
    start counting; the act IV goals are done;
  * Finish the work: the furnace and stoves cast on, a village fed past its need stays at its stage
    and says why; survives a save and a load; an older save (setup v1) gets the control's hover;
  * Give it to the villages: every lived-in village up a stage at once, the furnace and stoves down
    after the crew's minute (not before), the coke oven and converter left, rubble where they stood.

Since 0.13.0 the decision starts the epilogue: the act IV goals go on to the old launch pad
(ep-pad); the pad and Upcast are checked in tools/factorio/e2e_epilogue.py.

    python -m tools.factorio.e2e_act4            # starts and stops its own server
    python -m tools.factorio.e2e_act4 --keep     # leave the server running afterwards
"""
import shutil
import sys
import time
from pathlib import Path

from .server import Factorio, FactorioError

MINUTE = 3600

MOD = """
local P = '__the-old-company__/'
local A4 = package.loaded[P .. 'scripts/act4/init.lua']
local F = package.loaded[P .. 'scripts/act4/furnace.lua']
local WK = package.loaded[P .. 'scripts/act2/works.lua']
local GO = package.loaded[P .. 'scripts/goals.lua']
local L4 = package.loaded[P .. 'layout-act4.lua']
local W = L4.works
local s = game.surfaces['toc-valley']
local S = storage.ruins.furnace
local R = storage.radio
local function sent(id) return R.sent[id] == true end
local function played(id) for _, l in ipairs(R.log) do if l.id == id then return true end end return false end
local function goal() local i, g = GO.a4_current() return g and g.id or 'none' end
local function stname(e)
  for n, v in pairs(defines.entity_status) do if v == e.status then return n end end
  return tostring(e.status)
end
"""

BUILT = MOD + """
local o = {}
o[#o + 1] = 'act4 v' .. tostring(storage.act4.version) .. ' state=' .. S.state .. ' built=' .. tostring(S.built)
local function v(e) return e ~= nil and e.valid end
o[#o + 1] = 'oven=' .. tostring(v(S.oven)) .. ' stoves=' .. #S.stoves .. ' furnace=' .. tostring(v(S.furnace))
  .. ' converter=' .. tostring(v(S.converter)) .. ' tank=' .. tostring(v(S.tank)) .. ' ledger=' .. tostring(v(S.ledger))
  .. ' control=' .. tostring(v(S.control))
local nb = 0 for _ in pairs(S.bunkers) do nb = nb + 1 end
o[#o + 1] = 'bunkers=' .. nb
local ok_ins, bad = 0, {}
local function at(p) local n = {} for _, x in pairs(s.find_entities_filtered{position = p}) do n[#n + 1] = x.name end return table.concat(n, '+') end
for k, e in pairs(S.ins) do
  local from, to = at(e.pickup_position), at(e.drop_position)
  if from ~= '' and to ~= '' then ok_ins = ok_ins + 1 else bad[#bad + 1] = k .. ':' .. from .. '->' .. to end
end
o[#o + 1] = 'inserters=' .. ok_ins .. ' bad=' .. (#bad == 0 and 'none' or table.concat(bad, ','))
local pipes = 0
for _, m in pairs({S.stoves[1], S.stoves[2], S.furnace}) do
  for i = 1, m.fluids_count do for _, pc in pairs(m.get_fluid_box_pipe_connections(i)) do if pc.target then pipes = pipes + 1 end end end
end
o[#o + 1] = 'fluid_links=' .. pipes
local grey, notes = 0, 0
for _, e in pairs({S.oven, S.stoves[1], S.stoves[2], S.furnace, S.converter}) do
  if not e.active or e.disabled_by_script then grey = grey + 1 end
  if e.custom_status then notes = notes + 1 end
end
o[#o + 1] = 'asleep=' .. grey .. ' notes=' .. notes
o[#o + 1] = 'gap=' .. s.count_entities_filtered{name = 'toc-gap-slag'} .. ' board_lamps=' .. (function() local n = 0 for _, b in pairs(S.board or {}) do if type(b) == 'table' and b.lamp then n = n + 1 end end return n end)()
  .. ' plate_wall=' .. #(storage.act4.plate_wall or {}) .. ' sidings=' .. tostring(S.sidings ~= nil)
o[#o + 1] = 'charted=' .. tostring(game.forces.player.is_chunk_charted(s, {math.floor(L4.furnace.x / 32), math.floor(L4.furnace.y / 32)}))
  .. ' revealed=' .. tostring(storage.revealed and storage.revealed['furnace-landmark'])
o[#o + 1] = 'mill_place=' .. tostring(s.can_place_entity{name = 'toc-slag-mill', position = {W.gap.x, W.gap.y}, force = 'player'})
local marked = 0
for _, e in pairs({S.bunkers.ore, S.bunkers.coal, S.steel}) do
  local cs = e.custom_status
  if cs and type(cs.label) == 'table' and cs.label[1] == 'toc-hover.n1-bunker' then marked = marked + 1 end
end
o[#o + 1] = 'bunkers_marked=' .. marked .. ' signs=' .. #(S.bunker_signs or {})
local ccs = S.control.custom_status
o[#o + 1] = 'control_hover=' .. tostring(ccs and type(ccs.label) == 'table' and ccs.label[1])
rcon.print(table.concat(o, ' '))
"""

# an older save: something of the player's inside the wall, the setup run again (as on_configuration_changed does)
SKIPPED = MOD + """
local chest = s.create_entity{name = 'wooden-chest', position = {2390.5, 470.5}, force = 'player'}
local inside = A4.players_inside(s)
local version, sk = storage.act4.version, storage.act4.skipped
storage.act4.version, storage.act4.skipped = nil, nil
local before = s.count_entities_filtered{name = 'toc-blast-furnace'}
A4.setup(s)
local o = 'inside=' .. inside .. ' skipped=' .. tostring(storage.act4.skipped) .. ' v=' .. tostring(storage.act4.version)
  .. ' furnaces=' .. before .. '->' .. s.count_entities_filtered{name = 'toc-blast-furnace'}
chest.destroy()
storage.act4.version, storage.act4.skipped = version, sk
rcon.print(o .. ' after=' .. A4.players_inside(s))
"""

SHUT = MOD + """
A4.on_gui_opened({entity = S.ledger})
local w for _, x in ipairs(WK.WORKS) do if x.id == L4.causeway.id then w = x end end
storage.act2.trust = 7000
local asked = WK.ask(L4.causeway.id)
rcon.print('state=' .. S.state .. ' crafts=' .. S.furnace.products_finished .. '/' .. S.oven.products_finished
  .. ' ledger=' .. tostring(storage.act4.ledger_read) .. ' m36=' .. tostring(sent('m36') or R.queued['m36'] == true)
  .. ' waiting=' .. tostring(WK.waiting(w)) .. ' asked=' .. tostring(asked) .. ' gate=' .. tostring(storage.act4.gate_open)
  .. ' goal=' .. goal())
"""

OPEN = MOD + """
storage.radio_gap_ticks = 120
A4.open_gate()
rcon.print('ok')
"""

STIRRED = MOD + """
local stop = S.stop and S.stop.valid and S.stop.backer_name or 'nil'
local on = 0
for k, e in pairs(S.ins) do if e.valid and not e.disabled_by_script then on = on + 1 end end
local plate = storage.records and storage.records.plates and storage.records.plates['iron-2']
rcon.print('state=' .. S.state .. ' rails=' .. tostring(S.rails) .. ' stop=' .. stop .. ' ins_on=' .. on
  .. ' gap_in=' .. tostring(S.ins.gap_in.disabled_by_script) .. ' m36=' .. tostring(played('m36'))
  .. ' iron2=' .. tostring(plate and plate.state) .. ' goal=' .. goal())
"""

LEDGER = MOD + """
A4.on_gui_opened({entity = S.ledger})
local f = game.forces.player
rcon.print('read=' .. tostring(storage.act4.ledger_read ~= nil) .. ' tech=' .. tostring(f.technologies['toc-number-one-drawings'].researched)
  .. ' mill=' .. tostring(f.recipes['toc-slag-mill'].enabled) .. ' oven=' .. tostring(f.recipes['toc-coke-oven'].enabled)
  .. ' converter=' .. tostring(f.recipes['toc-converter'].enabled))
"""

HEARD = MOD + """
rcon.print('m37=' .. tostring(played('m37')) .. ' ask4=' .. tostring(storage.ask_since ~= nil and storage.ask_since[4] ~= nil)
  .. ' goal=' .. goal())
"""

CAUSEWAY_ASK = MOD + """
storage.act2.trust = 5999
local short = WK.ask(L4.causeway.id)
storage.act2.trust = 6000
local ok = WK.ask(L4.causeway.id)
rcon.print('short=' .. tostring(short) .. ' ok=' .. tostring(ok) .. ' trust=' .. storage.act2.trust
  .. ' state=' .. WK.state(L4.causeway.id).state .. ' cost=' .. L4.causeway.cost)
"""

CAUSEWAY_BUILT = MOD + """
local r = L4.causeway.rail
local rails = s.count_entities_filtered{type = 'straight-rail', area = {{r.x1 - 1, r.y - 1}, {r.x2 + 1, r.y + 1}}}
local shoal = s.count_tiles_filtered{area = {{r.x1, r.y - 1}, {r.x2, r.y + 1}}, name = 'toc-shoal'}
-- v0.14.5: no Company sign stands on the new track (the gate's stood on it)
local onrail = 0
for _, sg in pairs(storage.signs or {}) do
  local e = sg.entity
  if e and e.valid and sg.layout then
    local w = sg.layout.w / 2
    if e.surface.count_entities_filtered{area = {{e.position.x - w, e.position.y - 1}, {e.position.x + w, e.position.y + 0.3}},
        type = {'straight-rail', 'curved-rail-a', 'curved-rail-b', 'half-diagonal-rail'}} > 0 then onrail = onrail + 1 end
  end
end
rcon.print('state=' .. WK.state(L4.causeway.id).state .. ' rails=' .. rails .. ' shoal=' .. shoal .. ' xN1=' .. tostring(played('xN1'))
  .. ' signs_over_track=' .. onrail)
"""

FEED = MOD + "F.feed() rcon.print('fed')"

LINE = MOD + """
local lit = {}
for _, id in ipairs(F.STATIONS) do if S.lit[id] then lit[#lit + 1] = id end end
local tgt = GO.ACT4[4].target()
rcon.print('state=' .. S.state .. ' lit=' .. #lit .. ' [' .. table.concat(lit, ',') .. '] choke=' .. (S.choke_s or 0)
  .. ' choked_now=' .. tostring(S.choked_now) .. ' slag=' .. F.slag_out(S) .. ' furnace=' .. stname(S.furnace)
  .. ' together=' .. (S.together or 0) .. ' crafts=' .. (S.crafts or 0) .. ' gap_on=' .. tostring(S.gap_on)
  .. ' gap_machine=' .. tostring(S.gap_machine) .. ' goal=' .. goal() .. ' target=' .. tgt.x .. ',' .. tgt.y
  .. ' m38=' .. tostring(played('m38a') or played('m38b') or played('m38c'))
  .. ' m40=' .. tostring(played('m40')) .. ' m41=' .. tostring(played('m41')))
"""

# a slag mill only planned (a ghost) in the gap is nothing there: the feed stays off
GHOST = MOD + """
local g = s.create_entity{name = 'entity-ghost', inner_name = 'toc-slag-mill', position = {W.gap.x, W.gap.y}, force = 'player'}
local F4 = F
F4.tick()
local off = S.ins.gap_in.disabled_by_script
local m = S.gap_machine
if g and g.valid then g.destroy() end
rcon.print('ghost=' .. tostring(g ~= nil) .. ' feed_off=' .. tostring(off) .. ' gap_machine=' .. tostring(m))
"""

CHEST_IN = MOD + """
-- where the gap's feed drops: a chest there instead of a machine
local d = S.ins.gap_in.drop_position
local c = s.create_entity{name = 'iron-chest', position = {math.floor(d.x) + 0.5, math.floor(d.y) + 0.5}, force = 'player', raise_built = true}
storage.e2e_chest = c
rcon.print('chest=' .. tostring(c ~= nil))
"""
CHEST_OUT = MOD + """
local c = storage.e2e_chest
local n = c and c.valid and c.get_item_count('toc-slag') or -1
if c and c.valid then c.destroy() end
storage.e2e_chest = nil
rcon.print('chest_slag=' .. n)
"""
MILL_IN = MOD + """
local ok = s.can_place_entity{name = 'toc-slag-mill', position = {W.gap.x, W.gap.y}, force = 'player'}
if not ok then
  local why = {}
  for _, e in pairs(s.find_entities_filtered{area = {{W.gap.x - 1.5, W.gap.y - 1.5}, {W.gap.x + 1.5, W.gap.y + 1.5}}}) do why[#why + 1] = e.name end
  ok = 'false(' .. table.concat(why, ',') .. ')'
end
local m = s.create_entity{name = 'toc-slag-mill', position = {W.gap.x, W.gap.y}, force = 'player', raise_built = true}
m.get_fuel_inventory().insert{name = 'coal', count = 50}
storage.e2e_mill = m
storage.e2e_mill_tick = game.tick
rcon.print('placeable=' .. tostring(ok) .. ' mill=' .. tostring(m ~= nil))
"""
MILL_OUT = MOD + """
local m = storage.e2e_mill
if m and m.valid then m.destroy() end
rcon.print('removed')
"""
AWAKE = MOD + """
local lamps = 0
for _, b in pairs(S.board or {}) do if type(b) == 'table' and b.lamp and b.lamp.valid and b.lamp.color.g > 0.5 then lamps = lamps + 1 end end
rcon.print('state=' .. S.state .. ' after=' .. math.floor((game.tick - (storage.e2e_mill_tick or 0)) / 60)
  .. ' awake_tick=' .. tostring(S.awake_tick) .. ' lamps=' .. lamps .. ' control_sign=' .. tostring(S.control_sign ~= nil and S.control_sign.valid)
  .. ' goal=' .. goal() .. ' furnace_minable=' .. tostring(S.furnace.minable_flag) .. ' ledger=' .. tostring(storage.act4.ledger_read ~= nil)
  .. ' works=' .. WK.state(L4.causeway.id).state .. ' m41_left=' .. tostring(R.queued['m41'] == true))
"""
GOTO = MOD + """
local o = {}
for _, w in ipairs({'works', 'sidings', 'furnace', 'offices', 'ledger', 'gap', 'control', 'nocauseway', 'plates-n1'}) do
  local t = A4.goto_target(w)
  if not t then o[#o + 1] = w .. '=nil'
  elseif not s.can_place_entity{name = 'character', position = t} then
    local p = s.find_non_colliding_position('character', t, 4, 0.5)
    if not p then o[#o + 1] = w .. '=blocked' end
  end
end
rcon.print(#o == 0 and 'ok' or table.concat(o, ' '))
"""

# The decision (slice 12, v0.12.2; docs/acto4.md «El mando del horno»). No player on this server: the
# control's "someone is here" is D.arrive(), what its tick calls for a player within 8 tiles, and
# the window's clicks go to the same handler with a stand-in element (the window itself is driven
# by a real player in e2e_playthrough).
DMOD = MOD + """
local D = package.loaded[P .. 'scripts/act4/decision.lua']
local ASK = package.loaded[P .. 'scripts/act2/ask.lua']
local V = package.loaded[P .. 'scripts/act2/village.lua']
local A = storage.act4
local NOBODY = {index = 1, valid = false, name = 'e2e'}
local function click(name, ending) return D.on_gui_click({name = name, tags = {ending = ending}}, NOBODY) end
local function stages()
  local o = {}
  for _, d in ipairs(V.DEFS) do
    local v = V.state(d.id)
    if v.built then o[#o + 1] = d.id .. ':' .. v.stage .. (V.asleep(d.id) and 'z' or '') end
  end
  return table.concat(o, ',')
end
local function plates()
  local n, want = 0, {'adv-2', 'lds-2', 'iron-x', 'steel-x', 'circuit-x', 'plastic-x', 'adv-x', 'lds-x'}
  for _, id in ipairs(want) do
    local p = storage.records.plates[id]
    if p and p.state == 'counting' then n = n + 1 end
  end
  return n .. '/' .. #want
end
local function hover()
  local cs = S.control and S.control.valid and S.control.custom_status
  return tostring(cs and type(cs.label) == 'table' and cs.label[1])
end
local function key()
  return tostring(storage.keys.granted['quality-module'] == true) .. '/' .. tostring(game.forces.player.technologies['quality-module'].researched)
end
"""

ARRIVE = DMOD + """
local early = click('toc_furnace_finish', 'finish')
local confirm_early = A.confirm and A.confirm[1]
D.arrive()
rcon.print('hover=' .. hover() .. ' m42_queued=' .. tostring(R.queued['m42'] == true or sent('m42'))
  .. ' early_confirm=' .. tostring(confirm_early) .. ' goal=' .. goal() .. ' stages=' .. stages())
"""

Q5 = DMOD + """
rcon.print('m42=' .. tostring(played('m42')) .. ' ask5=' .. tostring(storage.ask_since ~= nil and storage.ask_since[5] ~= nil)
  .. ' m43=' .. tostring(D.m43_heard()) .. ' m43a=' .. tostring(played('m43a')) .. ' m43c=' .. tostring(played('m43c'))
  .. ' answer=' .. tostring(ASK.answer(5)) .. ' wait_line=' .. tostring(#GO.ACT4[6].lines() > 0))
"""

ANSWER_A = DMOD + """
ASK.on_gui_click({name = 'toc_ask_5_a'}, NOBODY)
rcon.print('answer=' .. tostring(ASK.answer(5)))
"""

# a choice before m43 does nothing; after it, a choice asks to confirm; Back clears it; Confirm decides
def choose(ending):
    return DMOD + f"""
click('toc_furnace_{ending}', '{ending}')
local asked = A.confirm and A.confirm[1]
click('toc_furnace_back')
local back = A.confirm and A.confirm[1]
click('toc_furnace_{ending}', '{ending}')
click('toc_furnace_confirm', '{ending}')
local g = storage.act2.village
rcon.print('asked=' .. tostring(asked) .. ' back=' .. tostring(back) .. ' ending=' .. tostring(A.ending)
  .. ' key=' .. key() .. ' plates=' .. plates() .. ' hover=' .. hover() .. ' frozen=' .. tostring(V.frozen())
  .. ' stages=' .. stages() .. ' trust=' .. math.floor(V.trust()) .. ' goal=' .. goal() .. ' crew=' .. tostring(A.crew ~= nil))
"""

AFTER = DMOD + """
local again = D.decide('villages')
local n = function(name) return s.count_entities_filtered{name = name} end
rcon.print('ending=' .. tostring(A.ending) .. ' again=' .. tostring(again) .. ' furnaces=' .. n('toc-blast-furnace')
  .. ' stoves=' .. n('toc-hot-blast-stove') .. ' ovens=' .. n('toc-coke-oven') .. ' converters=' .. n('toc-converter')
  .. ' crafts=' .. ((S.furnace and S.furnace.valid) and S.furnace.products_finished or -1)
  .. ' rubble=' .. s.count_entities_filtered{name = {'big-remnants', 'medium-remnants'}, area = {{2390, 430}, {2430, 525}}}
  .. ' slag_ground=' .. s.count_entities_filtered{name = 'item-on-ground', area = {{2410, 430}, {2430, 450}}}
  .. ' down=' .. tostring(A.crew and A.crew.done_at ~= nil) .. ' stages=' .. stages() .. ' frozen=' .. tostring(V.frozen())
  .. ' hover=' .. hover() .. ' goal=' .. goal() .. ' plates=' .. plates() .. ' key=' .. key())
"""

# finish: a village fed past its next stage's need stays where it is
FROZEN_FEED = DMOD + """
local v = V.state('grindle')
storage.e2e_stage = v.stage
local g = V.growth('grindle')
v.used = v.used or {}
for _, good in ipairs({'coal', 'stone-brick', 'toc-bread'}) do v.used[good] = 100000 end
rcon.print('stage=' .. v.stage .. ' growth=' .. tostring(g ~= nil))
"""
FROZEN_CHECK = DMOD + """
local v = V.state('grindle')
local t = V.grow_text('grindle')
local raw, grows = 0, 0
for _, g in ipairs(GO.ACT3) do
  local ok, d = pcall(g.done)
  if g.optional and not (ok and d) then raw = raw + 1 if g.grows then grows = grows + 1 end end
end
local open3 = GO.a3_optional_open()
rcon.print('stage=' .. storage.e2e_stage .. '->' .. v.stage .. ' text=' .. tostring(type(t) == 'table' and t[1])
  .. ' open3=' .. open3 .. ' raw=' .. raw .. ' grows=' .. grows .. ' open3_ok=' .. tostring(open3 == raw - grows))
"""

# an older save (act IV setup version 1, from 0.12.0 or 0.12.1): the control gets its hover
MIGRATE = DMOD + """
A.version, A.hover = 1, nil
pcall(function() S.control.custom_status = nil end)
package.loaded[P .. 'scripts/act4/init.lua'].setup(s)
rcon.print('v=' .. A.version .. ' hover=' .. hover())
"""


def decision_finish(f, row):
    """Question 5 answered, then "Finish the work" (on a copy of the save with the furnace lit)."""
    out = f.lua(ARRIVE, mod=True)
    row("decision: the control lit on hover; nothing can be chosen before Morwen; at the control, m42 comes",
        "hover=toc-hover.n1-control-lit" in out and "m42_queued=true" in out and "early_confirm=nil" in out
        and "goal=a4-control" in out, out)
    _, out = wait_for(f, Q5, "m42=true", 10 * 60, step=60)
    row("m42 asks question 5 (urgent: no radio gap); the goal says Morwen speaks first",
        "m42=true" in out and "ask5=true" in out and "m43=false" in out and "wait_line=true" in out, out)
    f.lua(ANSWER_A, mod=True)
    _, out = wait_for(f, Q5, "m43a=true", 10 * 60, step=60)
    row("answered \"Everything.\": m43a right after, the choice opens", "m43a=true" in out and "answer=a" in out
        and "m43=true" in out and "wait_line=false" in out, out)
    out = f.lua(FROZEN_FEED, mod=True)
    stage0 = out
    out = f.lua(choose("finish"), mod=True)
    row("Finish the work: a choice asks to confirm, Back clears it, Confirm decides",
        "asked=finish" in out and "back=nil" in out and "ending=finish" in out, out)
    row("Finish the work: the Quality module key back; adv-2, lds-2 and the six covered plates counting",
        "key=true/true" in out and "plates=8/8" in out and "hover=toc-hover.n1-control-decided" in out, out)
    row("Finish the work: the villages frozen; the act IV goals go on to the old launch pad (0.13.0)", "frozen=true" in out and "goal=ep-pad" in out
        and "crew=false" in out, out)
    f.lua(FEED, mod=True)
    f.run_ticks(70 * 60)
    out = f.lua(AFTER, mod=True)
    frozen = f.lua(FROZEN_CHECK, mod=True)
    row("Finish the work: a minute later the furnace and stoves still stand and cast; it can't be decided twice",
        "again=false" in out and "furnaces=1" in out and "stoves=2" in out and "ending=finish" in out
        and "crafts=-1" not in out, f"{out}")
    s0 = stage0.split("stage=")[1].split()[0]
    row("Finish the work: a village fed past its next stage's need stays at its stage, and says why",
        f"stage={s0}->{s0}" in frozen and "text=toc-village.grow-frozen" in frozen, f"{stage0}; {frozen}")
    row("Finish the work: act III's optional goals that need a village to grow no longer count as open",
        "open3_ok=true" in frozen, frozen)
    out = f.lua(MIGRATE, mod=True)
    row("an older save (act IV setup v1): the control gets its hover on load", "v=3" in out
        and "hover=toc-hover.n1-control-decided" in out, out)


def decision_villages(f, row):
    """Question 5 left unanswered, then "Give it to the villages" (on another copy of the same save)."""
    # Low Kessick as if already at its last stage: it is paid 500 Trust instead of growing
    f.lua(DMOD + "storage.act2.trust = 0 V.state('lowkessick').stage = 4 rcon.print('ok')", mod=True)
    out = f.lua(ARRIVE, mod=True)
    before = out.split("stages=")[1].split()[0] if "stages=" in out else ""
    _, out = wait_for(f, Q5, "m42=true", 10 * 60, step=60)
    f.run_ticks(60 * 60)
    mid = f.lua(Q5, mod=True)
    _, out = wait_for(f, Q5, "m43c=true", 60 * 60, step=5 * 60)
    row("question 5 left unanswered: no m43 at a minute, m43c at 90 s", "m43=false" in mid and "m43c=true" in out
        and "answer=nil" in out, f"{mid}; {out}")
    out = f.lua(choose("villages"), mod=True)
    after = out.split("stages=")[1].split()[0] if "stages=" in out else ""

    def bump(b, a):
        bs = dict(x.split(":") for x in b.split(",") if x)
        as_ = dict(x.split(":") for x in a.split(",") if x)
        ok, n = True, 0
        for k, v in bs.items():
            if v.endswith("z"):
                ok = ok and as_.get(k) == v
            elif int(v) < 4:
                ok = ok and as_.get(k) == str(int(v) + 1)
                n += 1
        return ok and n > 0
    row("Give it to the villages: confirmed; the key and the plates as in the other ending",
        "ending=villages" in out and "key=true/true" in out and "plates=8/8" in out and "crew=true" in out, out)
    row("Give it to the villages: every lived-in village up a stage at once (empty ones left as they are); "
        "one at its last stage gets 500 Trust", bump(before, after) and "frozen=false" in out
        and "lowkessick:4" in after and "trust=500" in out, f"{before} -> {after}; {out}")
    f.run_ticks(30 * 60)
    mid = f.lua(AFTER, mod=True)
    f.run_ticks(35 * 60)
    out = f.lua(AFTER, mod=True)
    row("Give it to the villages: the crew takes the furnace and stoves down in a minute, not before",
        "furnaces=1" in mid and "stoves=2" in mid and "furnaces=0" in out and "stoves=0" in out and "down=true" in out,
        f"{mid}; {out}")
    row("Give it to the villages: the coke oven and converter stay; rubble where the furnace stood",
        "ovens=1" in out and "converters=1" in out and "rubble=0" not in out and "again=false" in out
        and "goal=ep-pad" in out, out)


def wait_for(f, code, word, ticks, step=60 * 60, between=None):
    """Run in steps until `word` is in what `code` prints (or the ticks run out)."""
    used, out = 0, f.lua(code, mod=True)
    while word not in out and used < ticks:
        f.run_ticks(step)
        used += step
        if between:
            f.lua(between, mod=True)
        out = f.lua(code, mod=True)
    return used, out


def furnace_section(f, row):
    out = f.lua(BUILT, mod=True)
    row("built asleep: the four stations, bunkers, tank, ledger and control (act IV setup v1)",
        "state=dormant built=true" in out and "oven=true stoves=2 furnace=true converter=true tank=true ledger=true control=true" in out
        and "bunkers=2" in out, out)
    row("built asleep: every Company inserter takes from and gives to a piece; the stoves and furnace piped",
        "inserters=11 bad=none" in out and "fluid_links=5" in out, out)
    row("built asleep: the five machines grey with their hover notes; the gap, the board, the plate wall; no sidings yet",
        "asleep=5 notes=5" in out and "gap=1" in out and "board_lamps=5" in out and "plate_wall=36" in out
        and "sidings=false" in out, out)
    # (the chart itself is not drawn on a headless server with nobody in it: only the request is checked)
    row("the furnace charted on the map from the first minute; a slag mill can be placed in the gap",
        "revealed=true" in out and "mill_place=true" in out, out)
    row("the ore, coal and steel bunkers say what they take (item on the lid, on hover)",
        "bunkers_marked=3 signs=3" in out, out)
    row("the furnace control says on hover it is cold until the furnace is lit (act IV setup v2)",
        "control_hover=toc-hover.n1-control-cold" in out and "act4 v3 " in out, out)

    out = f.lua(SKIPPED, mod=True)
    row("an older save with the player's things inside the wall: not built over (counted as skipped)",
        "inside=1 " in out and "skipped=1 " in out and "v=3" in out and "furnaces=1->1" in out and "after=0" in out, out)

    f.lua(FEED, mod=True)
    f.run_ticks(30 * 60)
    out = f.lua(SHUT, mod=True)
    row("gate shut: fed, nothing runs; the ledger is shut; no m36; the causeway waits for the gate",
        "state=dormant crafts=0/0" in out and "ledger=nil" in out and "m36=false" in out
        and "waiting=toc-works.waiting-gate" in out and "asked=false" in out and "gate=false" in out
        and "goal=a4-cross" in out, out)

    f.lua(OPEN, mod=True)
    f.run_ticks(120)
    f.lua(MOD + "storage.act4.entered = game.tick rcon.print('in')", mod=True)  # a player walking in through the gate
    _, out = wait_for(f, STIRRED, "m36=true", 6 * MINUTE, step=600)
    row("gate open: the sidings laid with their stop, the line stirs (the gap's feed waits for a machine)",
        "state=stirring" in out and "rails=nil" not in out and "rails=0 " not in out and "stop=nil" not in out
        and "ins_on=10" in out and "gap_in=true" in out, out)
    # v0.14.1 (round 10): a locomotive and two wagons stopped at "Number One" have their second
    # wagon beside both bunkers, as the bunkers' hover and the goal say
    f.lua(MOD + """
local s = game.surfaces['toc-valley']
local y = W.rail.y
local l = s.create_entity{name = 'locomotive', position = {2380, y}, direction = defines.direction.east, force = 'player'}
s.create_entity{name = 'cargo-wagon', position = {2373, y}, direction = defines.direction.east, force = 'player'}
s.create_entity{name = 'cargo-wagon', position = {2366, y}, direction = defines.direction.east, force = 'player'}
l.insert{name = 'coal', count = 20}
l.train.schedule = {current = 1, records = {{station = 'Number One'}}}
l.train.manual_mode = false
storage.e2e_n1 = l
rcon.print('ok')""", mod=True)
    f.run_ticks(40 * 60)
    n1 = f.lua(MOD + """
local t = storage.e2e_n1.train
local w = t.carriages[3]
local near = 0
for _, b in pairs(W.bunkers) do if math.abs(b.x - w.position.x) <= 2.5 then near = near + 1 end end
rcon.print('state=' .. t.state .. ' stop_x=' .. S.stop.position.x .. ' wagon2_x=' .. w.position.x .. ' bunkers_beside_wagon2=' .. near)
for _, c in pairs(t.carriages) do c.destroy() end""", mod=True)
    row("a locomotive and two wagons at the stop Number One: the second wagon stands beside both bunkers",
        "bunkers_beside_wagon2=2" in n1, n1)
    row("going in: m36, the act IV plates uncovered, the goals at the ledger",
        "m36=true" in out and "iron2=counting" in out and "goal=a4-ledger" in out, out)

    out = f.lua(LEDGER, mod=True)
    row("the ledger: the patent Number One drawings (coke oven, converter, slag mill)",
        "read=true tech=true mill=true oven=true converter=true" in out, out)
    _, out = wait_for(f, HEARD, "m37=true", 6 * MINUTE, step=600)
    row("the ledger: m37 asks question 4; the goals turn to the supply", "m37=true ask4=true" in out
        and "goal=a4-supply" in out, out)

    out = f.lua(CAUSEWAY_ASK, mod=True)
    f.run_ticks(62 * 60)
    built = f.lua(CAUSEWAY_BUILT, mod=True)
    row("the Number One causeway: 6,000 Trust (5,999 is short), rebuilt in a minute, its track laid, xN1, no sign on it",
        "short=false ok=true trust=0 state=building cost=6000" in out and "state=done" in built
        and "rails=0" not in built and "shoal=0" in built and "xN1=true" in built and "signs_over_track=0" in built,
        f"{out}; {built}")

    f.lua(FEED, mod=True)
    used, out = wait_for(f, LINE, "lit=4", 8 * MINUTE, step=30 * 60, between=FEED)
    row("fed: the four stations light (coke, stoves, furnace, converter)",
        "lit=4" in out and "state=stirring" in out, f"{used // 60} s; {out}")
    _, out = wait_for(f, LINE, "m38=true", 6 * MINUTE, step=600)
    row("the first station lit: m38 (question 4's answer, or c if none)", "m38=true" in out, out)

    used, out = wait_for(f, LINE, "choked_now=true", 10 * MINUTE, step=30 * 60, between=FEED)
    row("left alone: the furnace chokes on its slag", "choked_now=true" in out and "gap_on=false" in out, f"{used // 60} s; {out}")
    _, out = wait_for(f, MOD + "rcon.print(((S.choke_s or 0) >= 485) and 'eight' or 'less')", "eight", 12 * MINUTE,
                      between=FEED)
    f.run_ticks(60)
    out = f.lua(LINE, mod=True)
    gx = f.lua(MOD + "rcon.print(W.gap.x .. ',' .. W.gap.y)", mod=True)
    row("8 minutes choked: the goal's arrow moves to the gap", f"target={gx}" in out and "goal=a4-supply" not in out
        and "state=stirring" in out, out)
    _, out = wait_for(f, LINE, "m40=true", 4 * MINUTE, between=FEED)
    row("10 minutes choked: m40", "m40=true" in out and "m41=false" in out, out)
    _, out = wait_for(f, LINE, "m41=true", 12 * MINUTE, between=FEED)
    row("20 minutes choked: m41", "m41=true" in out and "state=stirring" in out, out)

    out = f.lua(GHOST, mod=True)
    row("a slag mill only planned (a ghost) in the gap is nothing there: its feed stays off",
        "ghost=true feed_off=true gap_machine=false" in out, out)
    f.lua(CHEST_IN, mod=True)
    f.run_ticks(90 * 60)
    out = f.lua(LINE, mod=True)
    got = f.lua(CHEST_OUT, mod=True)
    row("a chest in the gap takes the slag away but wakes nothing (the gap lamp stays off)",
        "chest_slag=0" not in got and "chest_slag=-1" not in got and "state=stirring" in out and "gap_on=false" in out
        and "together=0" in out, f"{got}; {out}")

    f.lua(FEED, mod=True)
    out = f.lua(MILL_IN, mod=True)
    f.run_ticks(40 * 60)
    mid = f.lua(LINE, mod=True)
    f.lua(MILL_OUT, mod=True)
    f.run_ticks(120)
    reset = f.lua(LINE, mod=True)
    row("a slag mill in the gap: the count runs; taken out, it goes back to zero",
        "placeable=true mill=true" in out and "together=0" not in mid and "together=0" in reset
        and "state=stirring" in reset, f"{out}; {mid}; {reset}")

    f.lua(FEED, mod=True)
    f.lua(MILL_IN, mod=True)
    f.run_ticks(50 * 60)
    early = f.lua(AWAKE, mod=True)
    used, out = wait_for(f, AWAKE, "state=awake", 5 * MINUTE, step=10 * 60, between=FEED)
    after = int(out.split("after=")[1].split()[0]) if "after=" in out else -1
    row("with the mill the furnace wakes after a minute of the whole line working, not before",
        "state=stirring" in early and "state=awake" in out and 60 <= after <= 240, f"{after} s; {early}; {out}")
    row("awake: the control lit, the furnace the Company's again; the goals at the furnace control; m41 not left queued",
        "lamps=5" in out and "control_sign=true" in out and "furnace_minable=false" in out and "goal=a4-control" in out
        and "m41_left=false" in out, out)

    late_question(f, row)

    out = f.lua(GOTO, mod=True)
    row("/toc-goto works, sidings, furnace, offices, ledger, gap, control, nocauseway, plates-n1", out == "ok", out)


# v0.14.3 (eleventh blind round): question 4 heard with its milestone already behind it (the furnace
# awake) was decided one second later. Every question now has at least a minute (ask.ready).
LATE_RESET = MOD + """
local lib = package.loaded[P .. 'scripts/lib.lua']
storage.answers = storage.answers or {}
storage.answers[4] = nil
storage.act4.reacted4, storage.act4.m37_tick = nil, nil
for _, id in pairs({'m37', 'm38a', 'm38b', 'm38c'}) do R.sent[id] = nil; R.queued[id] = nil end
for i = #R.queue, 1, -1 do if R.queue[i]:match('^m3[78]') then table.remove(R.queue, i) end end
-- the radio's gap just used by another line: m37 is urgent, so it plays anyway
R.last_tick = game.tick
storage.radio_gap_ticks = nil
lib.enqueue('m37')
rcon.print('ok')
"""
LATE = MOD + """
local ASK = package.loaded[P .. 'scripts/act2/ask.lua']
local function q(id) return tostring(R.sent[id] == true or R.queued[id] == true) end
rcon.print('m37=' .. q('m37') .. ' m38a=' .. q('m38a') .. ' m38c=' .. q('m38c') .. ' open=' .. tostring(storage.asks_open and storage.asks_open[4] == true)
  .. ' ready=' .. tostring(ASK.ready(4)) .. ' awake=' .. tostring(S.state == 'awake'))
"""


def late_question(f, row):
    f.lua(LATE_RESET, mod=True)
    f.run_ticks(2 * 60)
    out = f.lua(LATE, mod=True)
    row("question 4 heard with the furnace already awake: m37 plays at once (urgent), the question stays open",
        "m37=true m38a=false m38c=false open=true ready=false awake=true" in out, out)
    f.run_ticks(50 * 60)
    out = f.lua(LATE, mod=True)
    row("52 s later the question is still open: no reaction before its minute", "m38c=false open=true ready=false" in out, out)
    f.run_ticks(10 * 60)
    out = f.lua(LATE, mod=True)
    row("after its minute with no answer: m38c (silence), the question closed", "m38c=true open=false" in out, out)
    # answered within the minute: the reaction comes with the answer, not later
    f.lua(LATE_RESET, mod=True)
    f.run_ticks(2 * 60)
    f.lua(MOD + "storage.answers[4] = 'a' package.loaded[P .. 'scripts/act2/ask.lua'].close(4) rcon.print('ok')", mod=True)
    f.run_ticks(2 * 60)
    out = f.lua(LATE, mod=True)
    row("answered within its minute: m38a at once", "m38a=true m38c=false open=false" in out, out)


def main(argv):
    keep = "--keep" in argv
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = Factorio.start("debug", timeout=400)
    try:
        f.run_ticks(60)
        furnace_section(f, row)
        errs_before = f.errors()
        path, _ = f.save("act4-awake")
        time.sleep(3)
        f.stop()
        copy = str(Path(path).with_name("act4-awake-copy.zip"))
        shutil.copy(path, copy)
        f = Factorio.start(save=copy, timeout=400)
        f.run_ticks(120)
        out = f.lua(AWAKE, mod=True)
        row("after a save and a load: still awake, the ledger read, the causeway done",
            "state=awake" in out and "ledger=true" in out and "works=done" in out and "goal=a4-control" in out, out)
        decision_finish(f, row)
        errs_before += "\n" + f.errors()
        path2, _ = f.save("act4-finish")
        time.sleep(3)
        f.stop()
        copy2 = str(Path(path2).with_name("act4-finish-copy.zip"))
        shutil.copy(path2, copy2)
        f = Factorio.start(save=copy2, timeout=400)
        f.run_ticks(120)
        out = f.lua(DMOD + "rcon.print('ending=' .. tostring(A.ending) .. ' frozen=' .. tostring(V.frozen()) .. ' key=' .. key() .. ' goal=' .. goal())", mod=True)
        row("after a save and a load: still Finish the work, villages frozen, the key kept",
            "ending=finish frozen=true key=true/true goal=ep-pad" in out, out)
        errs_before += "\n" + f.errors()
        f.stop()
        copy3 = str(Path(path).with_name("act4-awake-copy2.zip"))
        shutil.copy(path, copy3)
        f = Factorio.start(save=copy3, timeout=400)
        f.run_ticks(120)
        decision_villages(f, row)
        errs = "\n".join(l for l in (errs_before + "\n" + f.errors()).splitlines()
                         if "[toc signals]" not in l and "furnace not built" not in l)
        row("no Lua errors", not errs.strip(), errs.strip()[:300] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nAct IV end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
