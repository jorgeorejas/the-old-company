"""End-to-end check of Act III (the Saltmouth coast) on a private headless server.

Terrain section (slice 7 of docs/prototipo.md, v0.10.2): the ground of acts III and IV in the
scenario's saved map, before any of their ruins exist.

  * the Valley's edges: the void past the old west and north edges, land out east to the Works;
  * the coast is in the saved map (its chunks are there before anyone walks near them);
  * every reserved site of layout-act3.lua and layout-act4.lua stands on dry ground (the moorings
    stay water), and so do the act III and IV record plates;
  * the old lines can be walked (the viaduct, the bar, the Thornfell and Number One causeways
    are shoals), and the estuary takes no landfill or rail supports anywhere but on the viaduct;
  * the Ebbwater marsh: its eleven crude oil wells, each with room for a pumpjack;
  * placement: nothing of acts III and IV overlaps a site of acts I and II (ruins, villages,
    halts, the Emsbach bridge, Tallyman's Crossing's corridors, the record plates, the pond);
  * walking: from Emsbach to Saint Orrin, Thornfell, the Ebbwater wells and inside the Works;
  * an older save (map 4000 x 2500) gets the coast when the mod updates;
  * no Lua error.

Entry section (slice 8, v0.11.0): the way into the coast.

  * before the Maestro Pit wakes: Halfway Loop built asleep (no ghost trains even with a run
    forced), Marrow Bank and Saint Orrin built with their boards waiting for the line and using
    nothing, Grindle Row held at stage 3 (stage 4 waits for the coast), Oil processing untouched;
  * the Maestro wakes: the viaduct is rebuilt (embankment, track from Emsbach's side to a buffer
    6 tiles short of the loop), Halfway Loop's tests start, the act III goals list its goals;
  * Halfway Loop on the coast: every rail on dry ground, Ebbwater's and the staithe's sites
    left alone, levers only in its corridor, fails as the Company left it, wakes with the
    solution, its track becomes the player's and the missing 6 tiles are laid (one line from
    the viaduct to the staithe);
  * stage 4: a village at stage 3 grows on 600 bread and then wants gears and engines;
  * the LIVE turn: a train of the player's stopping at Saint Orrin's Halt plays m28 (the variant
    of question 1) and the radio goes live; m29 asks question 3 at Saint Orrin's stage 2, and
    m30 answers it after 300 more bricks; the stuck hints xH1/xH2 wait for signals research;
  * the habits: Saint Orrin's fleet (three times the use while in, board signal F), Marrow
    Bank's books (Trust paid every 20 min with 10 % more, board signal B).

Oil section (slice 9, v0.11.1): the Ebbwater Wells, Ebbwater, Saint Orrin quay, the Fluid wagon key.

  * built asleep with the coast (setup version 2): the still runs at 82 % on the Company's three
    wells and says so, the empty footing is marked, the street's lamps are dead; the quay's
    refinery stands "Output full" with its light oil tank full; Ebbwater's shed waits;
  * the act III goals: wells grey with "Needs research" until Oil gathering, the quay until the
    Ebbwater Wells wake (v0.11.3: the Marsh wells patent brings the Company's light oil cracking,
    no Advanced oil processing); Ebbwater (optional) until Oil processing;
  * the stuck hints xW1/xW2 and xQ1/xQ2 at 10 and 20 min, the clock only running with the research;
  * a pumpjack of the player's on the footing, on its own power, wakes the wells within 3 min:
    patent Marsh wells, xW, gas lamps lit, the oil plate uncovered, Oil processing researched by
    its own trigger (the pumpjack's first crude);
  * Ebbwater burns solid fuel, never coal (said once), and grows after 300;
  * the quay: found, the Fluid wagon key shows; the tanker takes the heavy oil, berthed at the
    jetty (v0.14.10) with the loading arm out on its manifold and the Company's pipe from the
    heavy tank to the jetty fluid-connected (stowed again when it sails); light oil
    cracking on the footing wakes it: the key is given back, xQ;
  * /toc-goto wells, quay and ebbwater land by the right place.

Close section (slice 10, v0.11.2): the ore staithe, Thornfell, Number One Works from afar.

  * built asleep with the coast (setup version 3): the tipple on the Company clock's red wire
    (along the pier's telegraph, every pole locked but the last), the tide gauge unwired, the
    bunkers iron ore only; Thornfell dark and empty, its causeway broken; Number One's wall and
    its gate, shut; the staithe's goal waits for the quay, Thornfell's for m31;
  * on the clock, with the bunkers kept full, it spills and never sails three full colliers;
  * the stuck hints m33 and m34 at 10 and 20 min, the Production science pack key shows;
  * the gauge wired to the tipple and the last pole taken down: three colliers sail full with
    nothing spilled and the staithe wakes (15 min at least): the key back, m35, the bar line
    laid, the engine and copper plates, Number One's gate open;
  * m31 near Thornfell; its causeway costs 6,000 Trust (1,000 before v0.11.3) and is rebuilt in a minute; then coal,
    xTh, the kept clock (board signal K), back to zero when the shed runs out, 30 min grows it;
  * act III ends when its required goals are done, and a minute later the goals turn to act IV;
  * /toc-goto staithe, tipple, thornfell, causeway and number-one.

Later slices add their sections here (docs/acto3.md, «Pruebas»).

    python -m tools.factorio.e2e_act3            # starts and stops its own server
    python -m tools.factorio.e2e_act3 --keep     # leave the server running afterwards
    python -m tools.factorio.e2e_act3 --oil      # the oil section only
    python -m tools.factorio.e2e_act3 --close    # the act III close only
"""
import json
import shutil
import sys
import time
from pathlib import Path

MINUTE = 3600

from .server import Factorio, FactorioError

LOAD = """
local P = '__the-old-company__/'
local L1, L2 = package.loaded[P .. 'layout.lua'], package.loaded[P .. 'layout-act2.lua']
local L3, L4 = package.loaded[P .. 'layout-act3.lua'], package.loaded[P .. 'layout-act4.lua']
local TR = package.loaded[P .. 'terrain.lua']
local s = game.surfaces['toc-valley']
local function box(x1, y1, x2, y2) return {left_top = {x = x1, y = y1}, right_bottom = {x = x2, y = y2}} end
local function wet(b)
  return s.count_tiles_filtered{area = b, collision_mask = 'water_tile'}
end
local function walkable(x, y)
  local t = s.get_tile(x, y)
  return not t.prototype.collision_mask.layers.player
end
"""

EDGES = LOAD + """
local o = {}
local places = {{-2010, 0, true}, {0, -1260, true}, {2890, 500, true}, {0, 1360, true},
  {-1990, -600, false}, {2700, 300, false}, {2240, 1300, false}, {0, -1240, false}}
for _, p in ipairs(places) do s.request_to_generate_chunks({p[1], p[2]}, 0) end
s.force_generate_chunk_requests()
for _, p in ipairs(places) do
  local t = s.get_tile(p[1], p[2])
  -- past the game's own map there is no tile at all: that is the void too
  local void = not t.valid or t.name == 'out-of-map'
  if void ~= p[3] then o[#o + 1] = p[1] .. ',' .. p[2] .. (void and ' is void' or ' is not void') end
end
rcon.print(#o == 0 and 'ok' or table.concat(o, '; '))
"""

BAKED = LOAD + """
local o, n = {}, 0
for _, p in ipairs({{1700, 720}, {2050, 1075}, {2240, 1180}, {2100, 645}, {2420, 440}, {2700, 300}, {1670, 856}}) do
  n = n + 1
  if not s.is_chunk_generated({math.floor(p[1] / 32), math.floor(p[2] / 32)}) then o[#o + 1] = p[1] .. ',' .. p[2] end
end
local shaped = storage.shaped or {}
local function count(t) local k = 0 for _ in pairs(t or {}) do k = k + 1 end return k end
rcon.print((#o == 0 and 'ok' or ('not generated: ' .. table.concat(o, ' '))) .. ' | ' .. n .. ' places; act3 chunks '
  .. count(shaped.act3) .. ', act4 chunks ' .. count(shaped.act4) .. ', coast_terrain=' .. tostring(storage.coast_terrain))
"""

SITES = LOAD + """
local o, n = {}, 0
for act, L in pairs({[3] = L3, [4] = L4}) do
  for _, st in ipairs(L.sites) do
    if st.land then
      n = n + 1
      local w = wet(st.land)
      if w > 0 then o[#o + 1] = st.id .. ' wet ' .. w end
      local trees = s.count_entities_filtered{area = st.land, type = {'tree', 'simple-entity', 'cliff'}}
      if trees > 0 then o[#o + 1] = st.id .. ' trees/rocks/cliffs ' .. trees end
    end
    if st.water then
      n = n + 1
      local b = st.water
      local all = (b.right_bottom.x - b.left_top.x) * (b.right_bottom.y - b.left_top.y)
      local w = wet(b)
      if w < all then o[#o + 1] = st.id .. ' mooring dry ' .. (all - w) end
    end
    if st.at then
      n = n + 1
      local t = s.get_tile(st.at.x, st.at.y)
      local ok = st.wade and walkable(st.at.x, st.at.y) or not t.prototype.collision_mask.layers.water_tile
      if not ok then o[#o + 1] = st.id .. ' on ' .. t.name end
    end
  end
end
for _, p in pairs(package.loaded[P .. 'record-list.lua']) do
  if p.act and p.act >= 3 and p.pos then
    n = n + 1
    local t = s.get_tile(p.pos[1], p.pos[2])
    if t.prototype.collision_mask.layers.water_tile then o[#o + 1] = 'plate ' .. p.id .. ' on ' .. t.name end
  end
end
rcon.print((#o == 0 and 'ok' or table.concat(o, '; ')) .. ' | ' .. n .. ' checked')
"""

LINES = LOAD + """
local T3 = package.loaded[P .. 'scripts/act3/terrain.lua']
local lines = {}
for k, l in ipairs(T3.LINES) do lines[#lines + 1] = {'act3 line ' .. k, l.pts} end
lines[#lines + 1] = {'number-one causeway', L4.causeway.line}
local o, shoal, samples = {}, 0, 0
for _, l in ipairs(lines) do
  local bad = 0
  local pts = l[2]
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    for k = 0, math.floor(len) do
      local x, y = a[1] + (b[1] - a[1]) * k / len, a[2] + (b[2] - a[2]) * k / len
      samples = samples + 1
      if not walkable(x, y) then bad = bad + 1 end
      if s.get_tile(x, y).name == 'toc-shoal' then shoal = shoal + 1 end
    end
  end
  if bad > 0 then o[#o + 1] = l[1] .. ': ' .. bad .. ' tiles not walkable' end
end
-- the estuary: no water that takes landfill or rail supports (only the Company's sea and the shoal)
local E = L3.estuary
local soft = 0
for _, t in pairs(s.find_tiles_filtered{area = E, collision_mask = 'water_tile'}) do
  if not t.prototype.collision_mask.layers.toc_slope then soft = soft + 1 end
end
if soft > 0 then o[#o + 1] = 'estuary: ' .. soft .. ' tiles of water take landfill' end
-- the viaduct is a shoal, not an embankment, until the Maestro Pit wakes
local V = L3.viaduct
local mid = s.get_tile((V.from.x + V.to.x) / 2, V.from.y).name
if mid ~= 'toc-shoal' then o[#o + 1] = 'viaduct middle is ' .. mid end
rcon.print((#o == 0 and 'ok' or table.concat(o, '; ')) .. ' | ' .. samples .. ' tiles on the lines, ' .. shoal .. ' shoal; viaduct ' .. mid)
"""

CRUDE = LOAD + """
local o, n = {}, 0
for _, r in ipairs(L3.resources) do
  local pos = {math.floor(r.x) + 0.5, math.floor(r.y) + 0.5}
  local e = s.find_entities_filtered{position = pos, name = r.name}[1]
  if not e then o[#o + 1] = 'no ' .. r.name .. ' at ' .. r.x .. ',' .. r.y
  else
    n = n + 1
    if e.amount ~= r.amount then o[#o + 1] = r.x .. ',' .. r.y .. ' amount ' .. e.amount end
    -- since 0.11.1 three of them carry the Company's wells (scenery) and one is the wells' footing
    local company = s.count_entities_filtered{position = e.position, radius = 0.5, name = 'toc-company-pumpjack'} > 0
    if not company and not s.can_place_entity{name = 'pumpjack', position = e.position, force = 'player'} then
      o[#o + 1] = 'no room for a pumpjack at ' .. r.x .. ',' .. r.y
    end
  end
end
local all = s.count_entities_filtered{area = L3.box, name = 'crude-oil'}
local marsh = s.count_tiles_filtered{area = {{L3.marsh.x - L3.marsh.rx, L3.marsh.y - L3.marsh.ry}, {L3.marsh.x + L3.marsh.rx, L3.marsh.y + L3.marsh.ry}}, name = L3.marsh.ground}
if all ~= #L3.resources then o[#o + 1] = all .. ' crude oil wells in the box' end
rcon.print((#o == 0 and 'ok' or table.concat(o, '; ')) .. ' | ' .. n .. ' wells, ' .. marsh .. ' tiles of marsh ground')
"""

# Everything of acts I and II that acts III and IV must keep clear of, against everything of
# acts III and IV. Tallyman's Crossing: its corridors (the engine only dries and clears those);
# Marrow Bank stands in its box by design. The old line to the viaduct starts at the end of its
# weighbridge line (the junction): its first 14 tiles may touch that corridor. The acts' boxes
# (where their terrain code looks) are not sites: act III's overlaps act II's south at Emsbach.
OVERLAP = LOAD + """
local lib = package.loaded[P .. 'scripts/lib.lua']
local R = package.loaded[P .. 'scripts/signals/ruins.lua']
local T3 = package.loaded[P .. 'scripts/act3/terrain.lua']
local old = {}
local function add(id, b) old[#old + 1] = {id, b} end
local function around(id, p, r) add(id, box(p.x - r, p.y - r, p.x + r, p.y + r)) end
for _, L in pairs({L1, L2}) do for _, r in pairs(L.ruins) do add(r.id, lib.ruin_box(r, 4)) end end
around('capsule', L1.capsule, L1.capsule.clear_radius)
around('pond', L1.pond, 10)
around('ermita-halt', L1.halt, 6)
for _, v in pairs({L2.village, L2.low_kessick}) do add(v.id, v.yard); around(v.id .. '-halt', v.halt, 6) end
local BR = L2.south.bridge
add('emsbach-bridge', box(BR.from.x - BR.band, BR.from.y - BR.band, BR.to.x + BR.band, BR.to.y + BR.band))
around('emsbach-board', BR.board, 4)
local tm, o2 = R.tallymans_valley, L2.tallymans.origin
for k, d in ipairs(tm.dry) do add('tallymans-corridor-' .. k, box(o2.x + d[1][1], o2.y + d[1][2], o2.x + d[2][1], o2.y + d[2][2])) end
for _, p in pairs(package.loaded[P .. 'record-list.lua']) do
  if p.act and p.act <= 2 and p.pos then around('plate-' .. p.id, {x = p.pos[1], y = p.pos[2]}, 2) end
end
local function hit(a, b)
  return a.left_top.x < b.right_bottom.x and b.left_top.x < a.right_bottom.x
    and a.left_top.y < b.right_bottom.y and b.left_top.y < a.right_bottom.y
end
local new = {}
for act, L in pairs({[3] = L3, [4] = L4}) do
  for _, st in ipairs(L.sites) do
    for _, k in ipairs({'land', 'water'}) do if st[k] then new[#new + 1] = {st.id, st[k]} end end
    if st.at then new[#new + 1] = {st.id, box(st.at.x - 4, st.at.y - 4, st.at.x + 4, st.at.y + 4)} end
  end
end
local o = {}
for _, a in ipairs(new) do
  for _, b in ipairs(old) do
    if hit(a[2], b[2]) then o[#o + 1] = a[1] .. ' x ' .. b[1] end
  end
end
-- the old lines and the marsh, tile by tile (6 tiles either side: the shoal's half width)
local lines = {}
for k, l in ipairs(T3.LINES) do lines[#lines + 1] = {'act3 line ' .. k, l.pts} end
lines[#lines + 1] = {'number-one causeway', L4.causeway.line}
for _, l in ipairs(lines) do
  local pts, first = l[2], l[2][1]
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    for k = 0, math.floor(len) do
      local x, y = a[1] + (b[1] - a[1]) * k / len, a[2] + (b[2] - a[2]) * k / len
      local junction = i == 1 and l[1] == 'act3 line 1' and k <= 14
      for _, ob in ipairs(old) do
        if not junction and hit(box(x - 6, y - 6, x + 6, y + 6), ob[2]) then o[#o + 1] = l[1] .. ' x ' .. ob[1] break end
      end
    end
  end
end
local seen, out = {}, {}
for _, v in ipairs(o) do if not seen[v] then seen[v] = true out[#out + 1] = v end end
rcon.print((#out == 0 and 'ok' or table.concat(out, '; ')) .. ' | ' .. #new .. ' new places and ' .. #lines .. ' lines against ' .. #old .. ' of acts I and II')
"""

PATH_HANDLER = r"""
script.on_event(defines.events.on_script_path_request_finished, function(e)
  for i, p in pairs(TOC_PATHS or {}) do
    if p.id == e.id then p.done = true p.ok = e.path ~= nil p.len = e.path and #e.path or 0 p.retry = e.try_again_later end
  end
end)
rcon.print('ok')
"""

PATH = r"""
local s = game.surfaces['toc-valley']
TOC_PATHS = {}
local ch = prototypes.entity.character
local a = s.find_non_colliding_position('character', {%d, %d}, 40, 0.5)
local b = s.find_non_colliding_position('character', {%d, %d}, 40, 0.5)
if not a or not b then TOC_PATHS[1] = {done = true, ok = false, why = 'no free spot'}
else
  TOC_PATHS[1] = {done = false, id = s.request_path{bounding_box = ch.collision_box, collision_mask = ch.collision_mask,
    start = a, goal = b, force = 'player', radius = 4,
    pathfind_flags = {cache = false, low_priority = false, allow_paths_through_own_entities = true},
    max_gap_size = 0, path_resolution_modifier = 0}}
end
rcon.print('ok')
"""

WALKS = [
    ("Emsbach", (1500, 880), "Marrow Bank", (1585, 832)),
    ("Marrow Bank", (1585, 832), "Ebbwater wells (across the viaduct)", (1752, 740)),
    ("Ebbwater wells", (1752, 740), "Saint Orrin", (2050, 1075)),
    ("Saint Orrin", (2050, 1075), "Thornfell (on the causeway)", (2230, 1180)),
    ("Saint Orrin", (2050, 1075), "the staithe", (2050, 830)),
    ("the staithe", (2050, 830), "inside the Works (bar and causeway)", (2400, 470)),
]

# An older save: a coast chunk made as the void (the map was 4000 x 2500) comes back as land.
UPGRADE = LOAD + """
local coast = package.loaded[P .. 'scripts/coast.lua']
local c = {x = math.floor(2600 / 32), y = math.floor(300 / 32)}
local a = {{c.x * 32, c.y * 32}, {c.x * 32 + 32, c.y * 32 + 32}}
local before = s.count_tiles_filtered{area = a, name = 'out-of-map'}
local tiles = {}
for x = c.x * 32, c.x * 32 + 31 do for y = c.y * 32, c.y * 32 + 31 do tiles[#tiles + 1] = {name = 'out-of-map', position = {x, y}} end end
s.set_tiles(tiles, false, true, false)
local mgs = s.map_gen_settings
mgs.width, mgs.height = 4000, 2500
s.map_gen_settings = mgs
storage.coast_terrain = nil
if storage.shaped and storage.shaped.act4 then storage.shaped.act4[c.x .. ',' .. c.y] = nil end
local gone = coast.upgrade(s)
TOC_UPGRADE = 'void ' .. before .. ' -> 1024 -> '
rcon.print(gone)
"""

# the chunk is deleted at the end of the tick: make it again on the next one
UPGRADE_AFTER = LOAD + """
local c = {x = math.floor(2600 / 32), y = math.floor(300 / 32)}
local a = {{c.x * 32, c.y * 32}, {c.x * 32 + 32, c.y * 32 + 32}}
s.request_to_generate_chunks({c.x * 32 + 16, c.y * 32 + 16}, 0)
s.force_generate_chunk_requests()
local after = s.count_tiles_filtered{area = a, name = 'out-of-map'}
local mgs = s.map_gen_settings
rcon.print(TOC_UPGRADE .. after .. '; map ' .. mgs.width .. ' x ' .. mgs.height
  .. '; coast_terrain=' .. tostring(storage.coast_terrain))
"""


def walk(f, a, b):
    res = None
    for _attempt in range(6):
        assert f.lua(PATH % (a[0], a[1], b[0], b[1])) == "ok"
        waited = 0
        while waited < 60 * 60:
            f.run_ticks(60)
            waited += 60
            res = json.loads(f.lua("local p = TOC_PATHS[1] rcon.print(helpers.table_to_json({p.done, p.ok or false, "
                                   "p.len or 0, p.why or (p.retry and 'busy') or ''}))"))
            if res[0]:
                break
        if res[0] and res[3] != "busy":
            break
    return res


def terrain(f, row):
    """The ground of acts III and IV in the saved map (slice 7)."""
    out = f.lua(BAKED, mod=True)
    row("terrain: coast in the saved map", out.startswith("ok") and "coast_terrain=1" in out
        and "act3 chunks 0" not in out and "act4 chunks 0" not in out, out)
    out = f.lua(EDGES, mod=True)
    row("terrain: the Valley's edges", out == "ok", out)
    out = f.lua(SITES, mod=True)
    row("terrain: reserved sites on dry ground", out.startswith("ok |"), out)
    out = f.lua(LINES, mod=True)
    row("terrain: old lines walkable, estuary takes no landfill", out.startswith("ok |"), out)
    out = f.lua(CRUDE, mod=True)
    row("terrain: Ebbwater crude oil, room for pumpjacks", out.startswith("ok |"), out)
    out = f.lua(OVERLAP, mod=True)
    row("terrain: nothing over acts I and II", out.startswith("ok |"), out)
    assert f.lua(PATH_HANDLER) == "ok"
    for an, a, bn, b in WALKS:
        done, ok, n, why = walk(f, a, b)
        row(f"terrain: walk {an} -> {bn}", done and ok,
            f"{n} waypoints" if ok else (why or "no path") if done else "pathfinder did not answer")
    gone = f.lua(UPGRADE, mod=True)
    f.run_ticks(2)
    out = f.lua(UPGRADE_AFTER, mod=True) + f"; chunks made again {gone}"
    row("terrain: an older save gets the coast", out.startswith("void 0 -> 1024 -> 0;") and "map 5760 x 2700" in out
        and "coast_terrain=1" in out and gone == "1", out)


# ---------------------------------------------------------------------------
# Slice 8: the entry to act III
# ---------------------------------------------------------------------------
MOD = """
local P = '__the-old-company__/'
local s = game.surfaces['toc-valley']
local A3 = package.loaded[P .. 'scripts/act3/init.lua']
local V = package.loaded[P .. 'scripts/act2/village.lua']
local E = package.loaded[P .. 'scripts/signals/engine.lua']
local GO = package.loaded[P .. 'scripts/goals.lua']
local M2 = package.loaded[P .. 'scripts/act2/maestro.lua']
local L3 = package.loaded[P .. 'layout-act3.lua']
local HL = storage.sig and storage.sig.ruins['halfway-loop']
local function has(id) return storage.radio.queued[id] or storage.radio.sent[id] or false end
local function sig_of(e, kind, name)
  local cb = e.get_control_behavior()
  local sec = cb and cb.get_section(1)
  for i = 1, 10 do
    local sl = sec and sec.get_slot(i)
    if sl and sl.value and sl.value.name == name and sl.value.type == kind then return sl.min end
  end
end
local function label_key(e)
  local l = e.custom_status and e.custom_status.label
  return type(l) == 'table' and l[1] or tostring(l)
end
"""

ASLEEP = MOD + """
local o, m = V.state('orrin'), V.state('marrow')
o.depot.get_inventory(defines.inventory.chest).insert{name = 'coal', count = 900}
-- Grindle Row at stage 3 with its bread used: no stage 4 before the coast
local g = V.state()
g.stage = 3
g.used['toc-bread'] = 700
rcon.print('ok')
"""

ASLEEP_AFTER = MOD + """
local o, m, g = V.state('orrin'), V.state('marrow'), V.state()
local f = game.forces.player
rcon.print('act3 v' .. tostring(storage.act3.version) .. ' opened=' .. tostring(storage.act3.opened)
  .. ' held=' .. tostring(HL and HL.held) .. ' runs=' .. tostring(HL and HL.runs)
  .. ' orrin used=' .. (o.used.coal or 0) .. ' orrin shed=' .. label_key(o.depot) .. ' board=' .. label_key(o.signal)
  .. ' marrow shed=' .. label_key(m.depot) .. ' grindle stage=' .. g.stage .. ' oil=' .. tostring(f.technologies['oil-processing'].researched)
  .. ' box=' .. tostring(HL.box.custom_status and HL.box.custom_status.label[2] and HL.box.custom_status.label[2][1]))
"""

OPENED = MOD + """
local a = storage.act3
local rails, missing = 0, {}
for x = 1641, 2093, 2 do
  if s.count_entities_filtered{type = 'straight-rail', position = {x, 853}, radius = 0.5} > 0 then rails = rails + 1
  else missing[#missing + 1] = x end
end
local wet = s.count_tiles_filtered{area = {{1640, 851}, {1689, 855}}, collision_mask = 'water_tile'}
local locked = 0
for _, e in pairs(s.find_entities_filtered{type = 'straight-rail', area = {{1640, 852}, {1688, 854}}}) do
  if not e.minable_flag then locked = locked + 1 end
end
rcon.print('opened=' .. tostring(a.opened ~= nil) .. ' viaduct_rails=' .. tostring(a.viaduct_rails) .. ' locked=' .. locked .. ' buffer=' .. #(a.buffer or {})
  .. ' wet=' .. wet .. ' rails853=' .. rails .. ' missing=' .. table.concat(missing, ',') .. ' held=' .. tostring(HL.held)
  .. ' a3goals=' .. #GO.ACT3)
"""

HL_BUILT = MOD + """
local rails, wet, out = 0, 0, 0
for _, e in pairs(HL.entities) do
  if e.valid and e.type:find('rail') and e.type ~= 'rail-signal' and e.type ~= 'rail-chain-signal' then
    rails = rails + 1
    local p = e.position
    if s.get_tile(p.x, p.y).prototype.collision_mask.layers.water_tile then wet = wet + 1 end
    if p.x < 1689 or p.x > 2099 then out = out + 1 end
  end
end
local att = 0
for _, e in pairs(HL.company_signals) do if e.valid and #e.get_connected_rails() > 0 then att = att + 1 end end
-- Ebbwater's shed site and the staithe's are left alone: nothing of the ruin in them
local function inside(b)
  local n = 0
  for _, e in pairs(HL.entities) do
    if e.valid and e.position.x >= b.left_top.x and e.position.x <= b.right_bottom.x and e.position.y >= b.left_top.y
      and e.position.y <= b.right_bottom.y then n = n + 1 end
  end
  return n
end
local on = {}
for _, st in ipairs(L3.sites) do
  if (st.id == 'ebbwater' or st.id == 'staithe' or st.id == 'marrow' or st.id == 'orrin') and st.land then on[#on + 1] = st.id .. '=' .. inside(st.land) end
end
-- a signal of the player's outside the corridor (by Ebbwater's halt) takes no lever
local before = E.count_signals(HL)
local e = s.create_entity{name = 'rail-signal', position = {1830.5, 836.5}, force = 'player', raise_built = true}
local after = E.count_signals(HL)
local kept = e and e.valid
if kept then e.destroy() end
rcon.print('origin=' .. HL.ox .. ',' .. HL.oy .. ' build_errors=' .. (HL.build_errors or 0) .. ' rails=' .. rails .. ' wet=' .. wet
  .. ' outside=' .. out .. ' signals_attached=' .. att .. '/' .. #HL.company_signals .. ' ' .. table.concat(on, ' ')
  .. ' levers before=' .. before .. ' after=' .. after .. ' kept=' .. tostring(kept)
  -- the box can be seen and reached: no trees or rocks round it or between it and the line
  .. ' box trees=' .. s.count_entities_filtered{area = {{HL.box.position.x - 8, 859}, {HL.box.position.x + 8, HL.box.position.y + 6}},
    type = {'tree', 'simple-entity'}})
"""

HL_STATE = MOD + "rcon.print(HL.state .. ' ' .. HL.fails .. ' ' .. tostring(HL.last_fail))"

HL_AWAKE = MOD + """
local a = storage.act3
local locked = 0
for _, e in pairs(HL.entities) do
  if e.valid and e.type:find('rail') and not e.minable_flag then locked = locked + 1 end
end
local gap = 0
for x = 1689, 1693, 2 do gap = gap + s.count_entities_filtered{type = 'straight-rail', position = {x, 853}, radius = 0.5} end
local walls = 0
for _, w in pairs(a.buffer or {}) do if w.valid then walls = walls + 1 end end
local ex = s.count_entities_filtered{name = 'stone-wall', area = {{1688, 851}, {1691, 856}}}
rcon.print('state=' .. HL.state .. ' locked rails=' .. locked .. ' gap rails=' .. gap .. ' buffer=' .. ex
  .. ' xS4=' .. tostring(has('xS4')) .. ' orrin goal blocked=' .. tostring(GO.ACT3[3].blocked() ~= nil)
  .. ' paired=' .. tostring(a.paired) .. ' west_back=' .. s.count_entities_filtered{type = 'rail-signal', position = {1729.5, 851.5}, radius = 0.3, force = 'player'}
  .. ' east_back=' .. s.count_entities_filtered{type = 'rail-signal', position = {2059.5, 850.5}, radius = 0.3, force = 'player'}
  .. ' coast_pin_done=' .. tostring(GO.PINS.coast.done()))
"""

HINTS = MOD + """
storage.radio.sent.xH1, storage.radio.sent.xH2, storage.radio.queued.xH1, storage.radio.queued.xH2 = nil, nil, nil, nil
game.forces.player.technologies['automated-rail-transportation'].researched = false
HL.solvable_tick = nil
HL.found = game.tick - 41 * 3600
rcon.print('ok')
"""
HINTS_HAS = MOD + "rcon.print('xH1=' .. tostring(has('xH1')) .. ' xH2=' .. tostring(has('xH2')))"

STAGE4 = MOD + """
local g = V.state()
rcon.print('stage=' .. g.stage .. ' gears=' .. tostring(sig_of(g.signal, 'item', 'iron-gear-wheel'))
  .. ' engines=' .. tostring(sig_of(g.signal, 'item', 'engine-unit')) .. ' rate=' .. V.rate(4, 'iron-gear-wheel') .. '/' .. V.rate(4, 'engine-unit'))
"""

# A short line in Saint Orrin's yard, between the goods shed and the first row of houses: a stop
# at the west end ("Orrin sidings", 37 tiles from the halt sign: not the Halt) and one at the east
# end within 30 tiles of the sign (the Halt). A locomotive and a wagon of coal, scheduled from the
# sidings to the Halt (a train is only unloaded after standing at another stop).
ORRIN_LINE = MOD + """
local D = defines.direction
local made = 0
for x = 1991, 2073, 2 do
  if s.create_entity{name = 'straight-rail', position = {x, 1051}, direction = D.east, force = 'player'} then made = made + 1 end
end
local function stop(name, x)
  local e = s.create_entity{name = 'train-stop', position = {x, 1053}, direction = D.east, force = 'player', raise_built = true}
  if e then e.backer_name = name end
  return e
end
local a, b = stop('Orrin sidings', 2009), stop('Saint Orrin Halt', 2061)
local loco = s.create_entity{name = 'locomotive', position = {2004, 1051}, direction = D.east, force = 'player'}
local wagon = s.create_entity{name = 'cargo-wagon', position = {1997, 1051}, direction = D.east, force = 'player'}
if not (loco and wagon) then rcon.print('rails=' .. made .. ' no train: loco=' .. tostring(loco) .. ' wagon=' .. tostring(wagon)) return end
loco.get_fuel_inventory().insert{name = 'coal', count = 50}
wagon.get_inventory(defines.inventory.cargo_wagon).insert{name = 'coal', count = 600}
storage.toc_test_wagon = wagon
local t = loco.train
t.schedule = {current = 1, records = {
  {station = 'Orrin sidings', wait_conditions = {{type = 'time', compare_type = 'or', ticks = 120}}},
  {station = 'Saint Orrin Halt', wait_conditions = {{type = 'time', compare_type = 'or', ticks = 30 * 60}}}}}
t.manual_mode = false
rcon.print('rails=' .. made .. ' stops=' .. tostring(a and a.connected_rail ~= nil) .. ',' .. tostring(b and b.connected_rail ~= nil)
  .. ' sidings halt=' .. tostring(V.stop_village(a) and V.stop_village(a).id)
  .. ' carriages=' .. #t.carriages .. ' halt=' .. tostring(V.stop_village(b) and V.stop_village(b).id)
  .. ' live=' .. tostring(storage.radio.live))
"""

LIVE = MOD + """
local w = storage.toc_test_wagon
rcon.print('first_orrin_train=' .. tostring(storage.act3.first_orrin_train ~= nil) .. ' m28c=' .. tostring(storage.radio.sent.m28c)
  .. ' m28a=' .. tostring(has('m28a')) .. ' live=' .. tostring(storage.radio.live) .. ' title=' .. package.loaded[P .. 'scripts/lib.lua'].radio_title()[1]
  .. ' coal left=' .. w.get_inventory(defines.inventory.cargo_wagon).get_item_count('coal') .. ' orrin rail=' .. (V.state('orrin').rail_total or 0))
"""

M29 = MOD + """
local o = V.state('orrin')
o.used.coal = 599
o.depot.get_inventory(defines.inventory.chest).insert{name = 'coal', count = 200}
rcon.print('ok')
"""
M29_AFTER = MOD + """
local o = V.state('orrin')
rcon.print('stage=' .. o.stage .. ' m29=' .. tostring(has('m29')) .. ' open3=' .. tostring(storage.asks_open and storage.asks_open[3]))
"""
M30 = MOD + """
local o = V.state('orrin')
o.used['stone-brick'] = (o.used['stone-brick'] or 0) + 300
rcon.print('ok')
"""
M30_AFTER = MOD + "rcon.print('m30c=' .. tostring(has('m30c')) .. ' m30a=' .. tostring(has('m30a')) .. ' open3=' .. tostring(storage.asks_open and storage.asks_open[3]))"

# m28 and m30 follow the answers to questions 1 and 3 (a, b; silence is the playthrough above):
# replay the choice on a copy of the radio's state and put it back
VARIANTS = MOD + """
local R = storage.radio
local ask = package.loaded[P .. 'scripts/act2/ask.lua']
local function unqueue(id)
  R.queued[id], R.sent[id] = nil, nil
  for i = #R.queue, 1, -1 do if R.queue[i] == id then table.remove(R.queue, i) end end
end
local keep = {}
for _, id in ipairs({'m28a', 'm28b', 'm28c', 'm30a', 'm30b', 'm30c'}) do keep[id] = {R.sent[id], R.queued[id]} end
storage.answers = storage.answers or {}
local a1, a3 = storage.answers[1], storage.answers[3]
local out = {}
for _, k in ipairs({'a', 'b'}) do
  for _, id in ipairs({'m28a', 'm28b', 'm28c', 'm30a', 'm30b', 'm30c'}) do unqueue(id) end
  storage.answers[1], storage.answers[3] = k, k
  A3.m28()
  ask.reaction(3, 'm30')
  out[#out + 1] = 'm28' .. k .. '=' .. tostring(R.queued['m28' .. k] == true) .. ' m30' .. k .. '=' .. tostring(R.queued['m30' .. k] == true)
end
for id, v in pairs(keep) do unqueue(id); R.sent[id], R.queued[id] = v[1], v[2] end
storage.answers[1], storage.answers[3] = a1, a3
rcon.print(table.concat(out, ' '))
"""

LIVE_RELOAD = MOD + """
rcon.print('live=' .. tostring(storage.radio.live) .. ' title=' .. package.loaded[P .. 'scripts/lib.lua'].radio_title()[1]
  .. ' opened=' .. tostring(storage.act3.opened ~= nil) .. ' halfway=' .. HL.state)
"""

# Saint Orrin's fleet: a minute with the fleet out, then a minute with it in (a stocked shed)
FLEET = MOD + """
local o = V.state('orrin')
local inv = o.depot.get_inventory(defines.inventory.chest)
inv.clear()
inv.insert{name = 'coal', count = 2000}
o.acc = {}
o.quirk_t0 = game.tick - 5 * 3600   -- 5 minutes after it last sailed: out for another 25
TOC_C0 = o.used.coal
rcon.print('ok')
"""
FLEET_MID = MOD + """
local o = V.state('orrin')
local out_used = o.used.coal - TOC_C0
local F_out = sig_of(o.signal, 'virtual', 'signal-F')
o.depot.get_inventory(defines.inventory.chest).insert{name = 'coal', count = 200}
o.acc = {}
o.quirk_t0 = game.tick - 31 * 3600  -- in port, 9 minutes to go
TOC_C1 = o.used.coal
TOC_FLEET = 'out used=' .. out_used .. ' F=' .. tostring(F_out)
rcon.print('ok')
"""
FLEET_AFTER = MOD + """
local o = V.state('orrin')
rcon.print(TOC_FLEET .. ' | in used=' .. (o.used.coal - TOC_C1) .. ' F=' .. tostring(sig_of(o.signal, 'virtual', 'signal-F'))
  .. ' hover=' .. serpent.line(o.depot.custom_status.label[7]))
"""

BOOKS = MOD + """
local m = V.state('marrow')
local inv = m.depot.get_inventory(defines.inventory.chest)
inv.insert{name = 'coal', count = 900}
m.acc = {}
m.book = 0
m.paid_tick = game.tick
TOC_P0 = m.paid_total or 0
rcon.print('ok')
"""
BOOKS_MID = MOD + """
local m = V.state('marrow')
TOC_BOOKS = 'after a minute: paid ' .. ((m.paid_total or 0) - TOC_P0) .. ' book=' .. math.floor(m.book or 0)
  .. ' B=' .. tostring(sig_of(m.signal, 'virtual', 'signal-B'))
TOC_BOOK = m.book
m.paid_tick = game.tick - 20 * 3600 + 30
TOC_P1 = m.paid_total or 0
rcon.print('ok')
"""
BOOKS_AFTER = MOD + """
local m = V.state('marrow')
rcon.print(TOC_BOOKS .. ' | paid ' .. ((m.paid_total or 0) - TOC_P1) .. ' for ' .. math.floor(TOC_BOOK)
  .. ' book now=' .. math.floor(m.book or 0))
"""


def entry(f, row):
    """Slice 8: the way into the coast (docs/acto3.md, checks 2, 10, 15-18, 20c)."""
    assert f.lua(ASLEEP, mod=True) == "ok"
    f.lua("storage.sig.always_run = true", mod=True)
    f.run_ticks(120 * 60)
    out = f.lua(ASLEEP_AFTER, mod=True)
    row("entry: before the Maestro, act III sleeps", "act3 v4" in out and "opened=nil" in out and "held=true" in out
        and "runs=0" in out and "orrin used=0" in out and "orrin shed=toc-village.shed-asleep" in out
        and "board=toc-village.shed-asleep" in out and "marrow shed=toc-village.shed-asleep" in out
        and "grindle stage=3" in out and "oil=false" in out and "box=toc-sig.hover-held" in out, out)

    built = f.lua(HL_BUILT, mod=True)
    # 200 main-line rails, 20 + 21 on the end spurs, 16 on the loop, 4 S-bends of 3 pieces
    row("entry: Halfway Loop on the coast, dry, clear of Ebbwater and the staithe, its box in a clearing", "origin=1894,852" in built
        and "build_errors=0" in built and "wet=0" in built and "outside=0" in built and "signals_attached=4/4" in built
        and "ebbwater=0" in built and "staithe=0" in built and "marrow=0" in built and "orrin=0" in built
        and "levers before=4 after=4 kept=true" in built and "box trees=0" in built, built)

    f.lua(MOD + "M2.force_wake() rcon.print('ok')", mod=True)
    f.run_ticks(180)
    out = f.lua(OPENED, mod=True)
    row("entry: the Maestro wakes, the viaduct is rebuilt to a buffer short of the loop", "opened=true" in out
        and "viaduct_rails=24" in out and "locked=24" in out and "buffer=3" in out and "wet=0" in out and "rails853=224" in out
        and "missing=1689,1691,1693" in out and "held=nil" in out, out)

    # stage 4: Grindle Row had its 600 bread; with the coast open it grows
    f.run_ticks(120)
    out = f.lua(STAGE4, mod=True)
    row("entry: stage 4 for every village once the coast opens (gears and engines)", "stage=4" in out
        and "gears=" in out and "gears=nil" not in out and "engines=nil" not in out and "rate=20/2" in out, out)

    # stuck hints wait for signals research
    f.lua(HINTS, mod=True)
    f.run_ticks(120)
    before = f.lua(MOD + HINTS_HAS[len(MOD):], mod=True)
    f.lua(MOD + "game.forces.player.technologies['automated-rail-transportation'].researched = true rcon.print('ok')", mod=True)
    f.run_ticks(120)
    f.lua(MOD + "HL.solvable_tick = game.tick - 21 * 3600 rcon.print('ok')", mod=True)
    f.run_ticks(120)
    hints = f.lua(HINTS_HAS, mod=True)
    row("entry: Halfway Loop's stuck hints at 10 and 20 min, only with signals researched",
        "xH1=false" in before and "xH2=false" in before and "xH1=true" in hints and "xH2=true" in hints,
        f"unresearched: {before}; researched: {hints}")

    st, used = f.lua(HL_STATE, mod=True).split(), 0
    while st[1] == "0" and st[0] != "awake" and used < 4 * MINUTE:
        f.run_ticks(300)
        used += 300
        st = f.lua(HL_STATE, mod=True).split()
    row("entry: Halfway Loop fails as the Company left it", st[0] != "awake" and st[1] != "0",
        f"state={st[0]} fails={st[1]} last={st[2]} after {used // 60} s")
    placed = f.lua(MOD + "rcon.print(tostring(E.apply_solution('halfway-loop')))", mod=True)
    used = 0
    while st[0] != "awake" and used < 6 * MINUTE:
        f.run_ticks(600)
        used += 600
        st = f.lua(HL_STATE, mod=True).split()
    out = f.lua(HL_AWAKE, mod=True)
    row("entry: Halfway Loop wakes, its track is the player's, the line runs on from the viaduct",
        placed == "true" and "state=awake" in out and "locked rails=0" in out and "gap rails=3" in out
        and "buffer=0" in out and "xS4=true" in out and "orrin goal blocked=false" in out,
        f"solution attached={placed}; {used // 60} s; {out}")
    row("entry: awake, the one-way end signals get a partner the other way (the viaduct runs both ways, v0.11.3)",
        "paired=2" in out and "west_back=1" in out and "east_back=1" in out, out)
    f.lua("storage.sig.always_run = nil", mod=True)

    out = f.lua(ORRIN_LINE, mod=True)
    ok_line = "rails=42" in out and "stops=true,true" in out and "sidings halt=nil" in out and "carriages=2" in out and "halt=orrin" in out
    row("entry: a short line in Saint Orrin's yard (the sidings and the Halt)", ok_line and "live=nil" in out, out)
    seen, used = "", 0
    # 0.11.1: up to 3 min (one run of 0.11.1 saw the test train still short of the Halt at 90 s)
    while used < 180 * 60:
        f.run_ticks(300)
        used += 300
        seen = f.lua(LIVE, mod=True)
        if "live=true" in seen and "orrin rail=0" not in seen:
            break
    row("entry: the first train at Saint Orrin's Halt is the LIVE turn (m28, silence variant)",
        "first_orrin_train=true" in seen and "m28c=true" in seen and "m28a=false" in seen and "live=true" in seen
        and "title=toc-ui.radio-title-live" in seen and "orrin rail=0" not in seen, f"{used // 60} s; {seen}")

    f.lua(M29, mod=True)
    f.run_ticks(70 * 60)
    out = f.lua(M29_AFTER, mod=True)
    row("entry: Saint Orrin's stage 2 asks question 3 (m29)", "stage=2" in out and "m29=true" in out and "open3=true" in out, out)
    # 0.14.3: the silence is taken only after the question has had a minute (ask.ready)
    f.run_ticks(60 * 60)
    f.lua(M30, mod=True)
    f.run_ticks(180)
    out = f.lua(M30_AFTER, mod=True)
    row("entry: m30 answers question 3 after 300 more bricks (silence)", "m30c=true" in out and "m30a=false" in out
        and "open3=nil" in out, out)
    out = f.lua(VARIANTS, mod=True)
    row("entry: m28 and m30 follow answers a and b", "m28a=true m30a=true" in out and "m28b=true m30b=true" in out, out)

    f.lua(FLEET, mod=True)
    f.run_ticks(60 * 60)
    f.lua(FLEET_MID, mod=True)
    f.run_ticks(60 * 60)
    out = f.lua(FLEET_AFTER, mod=True)
    row("entry: Saint Orrin's fleet uses three times the coal while in (board signal F)",
        "out used=30 F=25" in out and "in used=90 F=0" in out and "toc-village.fleet-in" in out, out)

    f.lua(BOOKS, mod=True)
    f.run_ticks(60 * 60)
    f.lua(BOOKS_MID, mod=True)
    f.run_ticks(120)
    out = f.lua(BOOKS_AFTER, mod=True)
    row("entry: Marrow Bank keeps the books (paid every 20 min with 10 % more, board signal B)",
        "paid 0 book=30 B=30" in out and any(f"paid {n} for 30" in out for n in (33, 34, 35)), out)

OIL_MOD = MOD + """
local W = storage.ruins['ebbwater-wells']
local Q = storage.ruins['orrin-quay']
local EV = V.state('ebbwater')
local f = game.forces.player
local function tech(n) return f.technologies[n].researched end
local function key3(id)
  for _, g in ipairs(GO.ACT3) do
    if g.id == id then
      local ok, b = pcall(g.blocked or function() end)
      local okd, d = pcall(g.done)
      return (b and b[1] or 'open') .. '/' .. tostring(okd and d)
    end
  end
  return 'missing'
end
"""

OIL_ASLEEP = OIL_MOD + """
local dead = 0
for _, l in pairs(W.lamps) do if l.valid and l.name == 'toc-dead-lamp' then dead = dead + 1 end end
local decor = 0
for _, d in pairs(W.decor) do if d.valid then decor = decor + 1 end end
local lab = W.still.custom_status and W.still.custom_status.label
rcon.print('act3 v' .. storage.act3.version .. ' wells=' .. W.state .. ' still=' .. label_key(W.still)
  .. ' pct=' .. tostring(type(lab) == 'table' and lab[3]) .. ' gap=' .. tostring(W.gap_entity and W.gap_entity.valid and W.gap_entity.name)
  .. ' decor=' .. decor .. ' dead=' .. dead .. ' holder=' .. tostring(W.holder.get_fluid_box_neighbours(1)[1] ~= nil)
  .. ' quay=' .. Q.state .. ' refinery=' .. label_key(Q.refinery) .. ' full=' .. tostring(Q.refinery.status == defines.entity_status.full_output)
  .. ' light=' .. math.floor((Q.light.get_fluid(1) or {amount = 0}).amount)
  .. ' crude=' .. math.floor((Q.crude.get_fluid(1) or {amount = 0}).amount)
  .. ' qgap=' .. tostring(Q.gap_entity and Q.gap_entity.valid and Q.gap_entity.name)
  .. ' ebb=' .. tostring(EV.built) .. ' ebbstage=' .. EV.stage
  .. ' g_wells=' .. key3('a3-wells') .. ' g_quay=' .. key3('a3-quay') .. ' g_ebb=' .. key3('a3-ebbwater')
  .. ' oilproc=' .. tostring(tech('oil-processing')))
"""

# the stuck clocks: found 21 min ago, research not done
OIL_HINTS_SET = OIL_MOD + """
W.discovered_tick = game.tick - 21 * 3600
Q.discovered_tick = game.tick - 21 * 3600
rcon.print('ok')
"""
OIL_HINTS = OIL_MOD + """
rcon.print('xW1=' .. tostring(has('xW1')) .. ' xW2=' .. tostring(has('xW2')) .. ' xQ1=' .. tostring(has('xQ1')) .. ' xQ2=' .. tostring(has('xQ2')))
"""
OIL_RESEARCH = OIL_MOD + """
f.technologies['oil-gathering'].researched = true
rcon.print('ok')
"""
OIL_HINTS_AGE = OIL_MOD + """
W.solvable_tick = game.tick - 21 * 3600
Q.solvable_tick = game.tick - 21 * 3600
rcon.print(tostring(storage.keys.shown['fluid-wagon']))
"""

# the fourth well: a pumpjack of the player's on the footing, any way round, on its own power
WELL4 = OIL_MOD + """
local g = L3.wells.gap
local pj = s.create_entity{name = 'pumpjack', position = {g.x, g.y}, direction = defines.direction.west, force = 'player', raise_built = true}
local ei = s.create_entity{name = 'electric-energy-interface', position = {g.x + 5, g.y}, force = 'player'}
local pole = s.create_entity{name = 'medium-electric-pole', position = {g.x + 3, g.y - 3}, force = 'player'}
rcon.print('placed=' .. tostring(pj ~= nil and ei ~= nil and pole ~= nil))
"""
WELLS_STATE = OIL_MOD + "rcon.print(W.state)"
WELLS_AWAKE = OIL_MOD + """
local lit = 0
for _, l in pairs(W.lamps) do if l.valid and l.name == 'toc-gas-lamp' then lit = lit + 1 end end
local p = storage.records and storage.records.plates and storage.records.plates['plastic-1']
rcon.print('wells=' .. W.state .. ' patent=' .. tostring(tech('toc-patent-marsh-wells')) .. ' xW=' .. tostring(has('xW'))
  .. ' lit=' .. lit .. ' gap=' .. tostring(W.gap_entity ~= nil) .. ' still_operable=' .. tostring(W.still.operable)
  .. ' plastic=' .. tostring(p and (p.state == 'counting' or p.state == 'beaten')) .. '/' .. tostring(p and p.state) .. ' oilproc=' .. tostring(tech('oil-processing'))
  .. ' g_wells=' .. key3('a3-wells') .. ' g_ebb=' .. key3('a3-ebbwater'))
"""

EBB_FEED = OIL_MOD + """
local i = EV.depot.get_inventory(defines.inventory.chest)
i.insert{name = 'coal', count = 100}
i.insert{name = 'solid-fuel', count = 300}
rcon.print('ok')
"""
EBB_AFTER = OIL_MOD + """
local i = EV.depot.get_inventory(defines.inventory.chest)
rcon.print('used=' .. (EV.used['solid-fuel'] or 0) .. ' coal_used=' .. (EV.used.coal or 0) .. ' coal_left=' .. i.get_item_count('coal')
  .. ' said=' .. tostring(EV.coal_said ~= nil) .. ' board=' .. tostring((sig_of(EV.signal, 'item', 'solid-fuel'))) .. ' boardcoal=' .. tostring((sig_of(EV.signal, 'item', 'coal'))))
"""
EBB_GROW = OIL_MOD + """
EV.used['solid-fuel'] = 299
EV.depot.get_inventory(defines.inventory.chest).insert{name = 'solid-fuel', count = 50}
rcon.print('ok')
"""
EBB_GROWN = OIL_MOD + "rcon.print('stage=' .. EV.stage .. ' wants=' .. table.concat(V.stage_of('ebbwater', EV.stage).goods, ',') .. ' g_ebb=' .. key3('a3-ebbwater'))"

QUAY_TANKER = OIL_MOD + """
-- the tanker's next call: now
Q.tanker_t0 = game.tick
Q.tanker_in = false
local before = (Q.heavy.get_fluid(1) or {amount = 0}).amount
rcon.print(tostring(math.floor(before)))
"""
QUAY_TANKER_AFTER = OIL_MOD + "rcon.print('took=' .. math.floor(Q.tanker_took or 0) .. ' heavy=' .. math.floor((Q.heavy.get_fluid(1) or {amount = 0}).amount) .. ' in=' .. tostring(Q.tanker_in))"
# the tanker jetty (v0.14.10): the jetty, the arm (out while the tanker is in port), the tanker at
# the jetty (x 2178.5), and the Company's pipe fluid-connected from the heavy tank to the quay edge's head
QUAY_JETTY = OIL_MOD + """
local n, tx = {}, '-'
for _, o in pairs(rendering.get_all_objects(script.mod_name)) do
  if o.valid and o.type == 'sprite' and type(o.sprite) == 'string' and o.sprite:find('^toc%-prop%-') then
    n[o.sprite] = (n[o.sprite] or 0) + 1
    if o.sprite == 'toc-prop-ship-tanker' then tx = o.target.position.x end
  end
end
local J = L3.quay.jetty
local head = s.find_entity('toc-jetty-pipe', {J.under[2].x, J.under[2].y})
local function nb(a, b)
  if not (a and a.valid and b and b.valid) then return false end
  for _, list in pairs(a.fluidbox_neighbours or {}) do
    for _, e in pairs(list) do if e == b then return true end end
  end
  return false
end
local JP = Q.jetty_pipes or {}
local linked = nb(Q.heavy, JP[1]) and nb(JP[1], JP[2]) and nb(JP[2], JP[3])
rcon.print('trench=' .. (n['toc-prop-pipe-trench'] or 0) .. ' jetty=' .. (n['toc-prop-jetty'] or 0) .. ' out=' .. (n['toc-prop-jetty-arm-out'] or 0) .. ' stowed=' .. (n['toc-prop-jetty-arm-stowed'] or 0)
  .. ' x=' .. tostring(tx) .. ' pipes=' .. #JP .. ' head=' .. tostring(head ~= nil and head == JP[3]) .. ' linked=' .. tostring(linked)
  .. ' tanker=' .. tostring(Q.tanker_in))
"""

CRACK = OIL_MOD + """
local g = L3.quay.gap
local cp = s.create_entity{name = 'chemical-plant', position = {g.x, g.y}, direction = defines.direction.south, force = 'player', raise_built = true}
local ok = cp and pcall(cp.set_recipe, 'toc-company-light-oil-cracking')
local ei = s.create_entity{name = 'electric-energy-interface', position = {g.x - 6, g.y}, force = 'player'}
local pole = s.create_entity{name = 'medium-electric-pole', position = {g.x - 3, g.y}, force = 'player'}
rcon.print('placed=' .. tostring(cp ~= nil and ok and ei ~= nil and pole ~= nil))
"""
QUAY_STATE = OIL_MOD + "rcon.print(Q.state)"
QUAY_AWAKE = OIL_MOD + """
rcon.print('quay=' .. Q.state .. ' key=' .. tostring(storage.keys.granted['fluid-wagon']) .. ' wagon=' .. tostring(tech('fluid-wagon'))
  .. ' xQ=' .. tostring(has('xQ')) .. ' g_quay=' .. key3('a3-quay') .. ' main=' .. math.floor((Q.main.get_fluid(1) or {amount = 0}).amount))
"""
GOTO = OIL_MOD + """
local out = {}
for _, w in ipairs({'wells', 'quay', 'ebbwater'}) do
  local t = A3.goto_target(w)
  out[#out + 1] = w .. '=' .. (t and math.floor(t.x) .. ',' .. math.floor(t.y) or 'nil')
end
rcon.print(table.concat(out, ' '))
"""


def oil(f, row):
    """Slice 9: the oil of the coast (docs/acto3.md, checks 3-9, 18, 20, 20b, 21, 22)."""
    f.lua(MOD + "if not storage.act3.opened then M2.force_wake() end rcon.print('ok')", mod=True)
    f.run_ticks(90 * 60)
    out = f.lua(OIL_ASLEEP, mod=True)
    row("oil: built with the coast, asleep: the still at 82 %, the quay's refinery 'Output full', Ebbwater waiting",
        "act3 v4" in out and "wells=dormant" in out and "still=toc-act3.still-status" in out
        and any(f"pct={n}" in out for n in (81, 82, 83)) and "gap=toc-gap-well" in out and "decor=3" in out
        and "dead=3" in out and "holder=true" in out and "quay=dormant" in out
        and "refinery=toc-act3.refinery-stopped" in out and "full=true" in out and "light=2" in out
        and "qgap=toc-gap-quay" in out and "ebb=true" in out and "ebbstage=1" in out, out)
    row("oil: goals grey: the wells and Ebbwater with 'Needs research' (Oil gathering, Oil processing), the quay until the Ebbwater Wells wake",
        "g_wells=toc-goals.a3-blocked-tech/false" in out and "g_quay=toc-goals.a3-blocked-wells/false" in out
        and "g_ebb=toc-goals.a3-blocked-tech/false" in out and "oilproc=false" in out, out)

    f.lua(OIL_HINTS_SET, mod=True)
    f.run_ticks(120)
    before = f.lua(OIL_HINTS, mod=True)
    f.lua(OIL_RESEARCH, mod=True)
    f.run_ticks(120)
    just = f.lua(OIL_HINTS, mod=True)
    shown = f.lua(OIL_HINTS_AGE, mod=True)
    f.run_ticks(120)
    hints = f.lua(OIL_HINTS, mod=True)
    row("oil: stuck hints xW1/xW2 at 10 and 20 min, the clock running only with the research; the quay's (xQ1/xQ2) waits for the Marsh wells patent",
        "xW1=false xW2=false xQ1=false xQ2=false" in before and "xW1=false xW2=false xQ1=false xQ2=false" in just
        and "xW1=true xW2=true xQ1=false xQ2=false" in hints,
        f"unresearched: {before}; just researched: {just}; 21 min later: {hints}")
    row("oil: the quay found, the Fluid wagon key shows", shown == "true", shown)

    out = f.lua(WELL4, mod=True)
    st, used = f.lua(WELLS_STATE, mod=True), 0
    while st != "awake" and used < 4 * MINUTE:
        f.run_ticks(600)
        used += 600
        st = f.lua(WELLS_STATE, mod=True)
    awake = f.lua(WELLS_AWAKE, mod=True)
    row("oil: a pumpjack on the footing, on its own power, wakes the wells (on the moving 60 s window, not at once)",
        "placed=true" in out and st == "awake" and 30 * 60 <= used <= 3 * MINUTE and "patent=true" in awake and "xW=true" in awake
        and "lit=3" in awake and "gap=false" in awake and "still_operable=true" in awake and "g_wells=open/true" in awake,
        f"{out}; {used // 60} s; {awake}")
    # the plates look every 10 s (records.tick, on_nth_tick 600): give it one look
    f.run_ticks(660)
    awake = f.lua(WELLS_AWAKE, mod=True)
    row("oil: the oil plate uncovered, Oil processing researched by the pumpjack's own crude",
        "plastic=true" in awake and "oilproc=true" in awake and "g_ebb=open/false" in awake, awake)
    out = f.lua(OIL_MOD + "rcon.print('crack=' .. tostring(f.recipes['toc-company-light-oil-cracking'].enabled) .. ' aop=' .. tostring(tech('advanced-oil-processing')) .. ' g_quay=' .. key3('a3-quay'))", mod=True)
    row("oil: the Marsh wells patent brings the Company's light oil cracking; the quay's goal opens without Advanced oil processing",
        "crack=true" in out and "aop=false" in out and "g_quay=open/false" in out, out)

    f.lua(EBB_FEED, mod=True)
    f.run_ticks(61 * 60)
    out = f.lua(EBB_AFTER, mod=True)
    row("oil: Ebbwater burns solid fuel (10 a minute), never coal, and says so once",
        "used=10" in out and "coal_used=0" in out and "coal_left=100" in out and "said=true" in out
        and "board=" in out and "board=nil" not in out and "boardcoal=nil" in out, out)
    f.lua(EBB_GROW, mod=True)
    f.run_ticks(10 * 60)
    out = f.lua(EBB_GROWN, mod=True)
    row("oil: Ebbwater grows after 300 solid fuel, and then wants bricks too", "stage=2" in out
        and "wants=solid-fuel,stone-brick" in out and "g_ebb=open/true" in out, out)

    before = f.lua(QUAY_TANKER, mod=True)
    f.run_ticks(120)
    out = f.lua(QUAY_TANKER_AFTER, mod=True)
    row("oil: the Company tanker takes the quay's heavy oil", "in=true" in out and "took=0" not in out,
        f"heavy before={before}; {out}")
    jet = f.lua(QUAY_JETTY, mod=True)
    f.lua(OIL_MOD + "Q.tanker_t0 = game.tick - 61 * 60 rcon.print('ok')", mod=True)
    f.run_ticks(120)
    sailed = f.lua(QUAY_JETTY, mod=True)
    row("oil: the tanker at the jetty, the loading arm out on its manifold, the Company's pipe from the heavy tank to it;"
        " the arm stowed when it sails",
        "trench=1 jetty=1 out=1 stowed=0 x=2178.5 pipes=3 head=true linked=true tanker=true" in jet
        and "jetty=1 out=0 stowed=1 x=- " in sailed and "tanker=false" in sailed, f"{jet}; {sailed}")

    out = f.lua(CRACK, mod=True)
    st, used = f.lua(QUAY_STATE, mod=True), 0
    while st != "awake" and used < 5 * MINUTE:
        f.run_ticks(600)
        used += 600
        st = f.lua(QUAY_STATE, mod=True)
    awake = f.lua(QUAY_AWAKE, mod=True)
    row("oil: the Company's light oil cracking on the quay's footing wakes it: the Fluid wagon key back, xQ",
        "placed=true" in out and st == "awake" and "key=true" in awake and "wagon=true" in awake and "xQ=true" in awake
        and "g_quay=open/true" in awake, f"{out}; {used // 60} s; {awake}")

    out = f.lua(GOTO, mod=True)
    row("oil: /toc-goto wells, quay and ebbwater", "wells=1776,757" in out and "quay=2123,1033" in out
        and "ebbwater=" in out and "ebbwater=nil" not in out, out)


CLOSE_MOD = OIL_MOD + """
local ST = storage.ruins['staithe']
local SL = L3.staithe
local TH = V.state('thornfell')
local A4 = storage.act4 or {}
local SM = package.loaded[P .. 'scripts/act3/staithe.lua']
local WK = package.loaded[P .. 'scripts/act2/works.lua']
local function ore()
  local n = 0
  for _, b in pairs(ST.bunkers) do n = n + b.get_inventory(defines.inventory.chest).get_item_count('iron-ore') end
  return n
end
local function topup()
  for _, b in pairs(ST.bunkers) do b.insert{name = 'iron-ore', count = 1000} end
end
local function net(e, w)
  local n = e.get_circuit_network(w)
  return n and n.network_id or 0
end
local function lit_houses()
  local n = 0
  for _, h in pairs(TH.houses) do if h.light then n = n + 1 end end
  return n
end
"""

# Built asleep with the coast (setup version 3)
CLOSE_ASLEEP = CLOSE_MOD + """
local locked, free = 0, 0
for _, p in pairs(ST.poles) do if p.minable_flag then free = free + 1 else locked = locked + 1 end end
local shut = 0
for _, g in pairs(A4.gate or {}) do if g.valid and not g.minable_flag then shut = shut + 1 end end
local b = ST.bunkers[1]
b.insert{name = 'coal', count = 1}
local coal = b.get_inventory(defines.inventory.chest).get_item_count('coal')
rcon.print('act3 v' .. storage.act3.version .. ' staithe=' .. ST.state .. ' bunkers=' .. #ST.bunkers .. ' oreonly=' .. tostring(coal == 0)
  .. ' poles=' .. locked .. '+' .. free .. ' tipple_red=' .. tostring(net(ST.tipple, defines.wire_connector_id.circuit_red) ~= 0)
  .. ' same=' .. tostring(net(ST.tipple, defines.wire_connector_id.circuit_red) == net(ST.clock, defines.wire_connector_id.circuit_red))
  .. ' gauge_wired=' .. tostring(net(ST.gauge, defines.wire_connector_id.circuit_red) ~= 0 or net(ST.gauge, defines.wire_connector_id.circuit_green) ~= 0)
  .. ' reads=' .. SM.reads(ST) .. ' clock=' .. ST.next.clock .. ' tipple=' .. label_key(ST.tipple)
  .. ' th=' .. tostring(TH.built) .. ' houses=' .. #TH.houses .. ' lit=' .. lit_houses() .. ' thshed=' .. label_key(TH.depot)
  .. ' thboard=' .. label_key(TH.signal)
  .. ' works=' .. WK.state('thornfell-causeway').state .. ' walls=' .. tostring(A4.walls) .. ' gate=' .. shut
  .. ' quay=' .. Q.state .. ' g_staithe=' .. key3('a3-staithe') .. ' g_th=' .. key3('a3-thornfell') .. ' psp=' .. tostring(tech('production-science-pack')))
"""

CLOSE_FILL = CLOSE_MOD + "topup() rcon.print(ore())"
# the collier alongside (v0.14.7, the ships' fifth pass): its foam and the ship, centred in the
# 10-tile berth off the pier, and a hold heaped for each quarter loaded
CLOSE_SHIP = CLOSE_MOD + """
local names, x = {}, '-'
for _, o in pairs(ST.hull or {}) do
  if o.valid then
    names[#names + 1] = o.sprite
    if o.sprite == 'toc-prop-ship-collier' then x = o.target.position.x end
  end
end
local n = 0 for _, o in pairs(ST.ore or {}) do if o.valid then n = n + 1 end end
local f = math.max(0, math.min(1, (ST.hold or 0) / SL.hold))
local want = 0 for i = 1, 4 do if f >= (i - 0.5) / 4 then want = want + 1 end end
rcon.print('alongside=' .. tostring(ST.alongside) .. ' sprites=' .. table.concat(names, ',') .. ' x=' .. tostring(x)
  .. ' holds=' .. n .. '/' .. want .. ' hold=' .. math.floor(ST.hold or 0))
"""
CLOSE_STATE = CLOSE_MOD + """
rcon.print('state=' .. ST.state .. ' streak=' .. (ST.streak or 0) .. ' ships=' .. (ST.ships or 0) .. ' spilled=' .. math.floor(ST.spilled_total or 0)
  .. ' loaded=' .. math.floor(ST.loaded or 0) .. ' last=' .. tostring(ST.last and ST.last.hold) .. '/' .. tostring(ST.last and ST.last.spilled) .. ' ore=' .. ore())
"""

# the player's fix: a green wire from the gauge to the tipple, and the last pole of the
# Company's telegraph taken down (the clock's wire goes with it)
CLOSE_REWIRE = CLOSE_MOD + """
local ok1 = ST.gauge.get_wire_connector(defines.wire_connector_id.circuit_green, true).connect_to(
  ST.tipple.get_wire_connector(defines.wire_connector_id.circuit_green, true), false, defines.wire_origin.player)
local last = ST.poles[#ST.poles]
local p = game.connected_players[1]
local mined = last.valid and last.minable_flag and last.mine{inventory = p and p.get_main_inventory(), force = true, raise_destroyed = true}
local cut = net(ST.tipple, defines.wire_connector_id.circuit_red) == 0
rcon.print('wired=' .. tostring(ok1) .. ' mined=' .. tostring(mined) .. ' clock_cut=' .. tostring(cut)
  .. ' green_same=' .. tostring(net(ST.tipple, defines.wire_connector_id.circuit_green) == net(ST.gauge, defines.wire_connector_id.circuit_green)))
"""

# the stuck hints: found 21 min ago, Saint Orrin quay and Halfway Loop awake
CLOSE_HINTS_SET = CLOSE_MOD + """
-- the circuit network (the Maestro Pit's key, given when it is found: here it was woken by hand)
f.technologies['circuit-network'].researched = true
ST.discovered_tick = game.tick - 21 * 3600
rcon.print('ok')
"""
CLOSE_HINTS = CLOSE_MOD + """
rcon.print('m33=' .. tostring(has('m33')) .. ' m34=' .. tostring(has('m34')) .. ' key=' .. tostring(storage.keys.shown['production-science-pack'])
  .. ' (hl=' .. tostring(HL and HL.state) .. ' circuit=' .. tostring(tech('circuit-network')) .. ' solvable=' .. tostring(ST.solvable_tick) .. ')')
"""

CLOSE_AWAKE = CLOSE_MOD + """
local B = SL.bar_rail
local rails = s.count_entities_filtered{type = 'straight-rail', area = {{B.x - 1, B.y1 - 1}, {B.x + 1, B.y2 + 1}}}
local pl = storage.records and storage.records.plates or {}
local function plate(id) return pl[id] and pl[id].state or 'nil' end
rcon.print('staithe=' .. ST.state .. ' key=' .. tostring(storage.keys.granted['production-science-pack']) .. ' psp=' .. tostring(tech('production-science-pack'))
  .. ' m35=' .. tostring(has('m35')) .. ' rails=' .. rails .. '/' .. tostring(ST.bar_rails) .. ' gate_open=' .. tostring(A4.gate_open ~= nil and A4.gate_open ~= false)
  .. ' gate_left=' .. #(A4.gate or {}) .. ' tipple_locked=' .. tostring(not ST.tipple.minable_flag)
  .. ' bunker_operable=' .. tostring(ST.bunkers[1].operable) .. ' engine1=' .. plate('engine-1') .. ' copper2=' .. plate('copper-2')
  .. ' g_staithe=' .. key3('a3-staithe') .. ' ended=' .. tostring(storage.goals.a3_ended ~= nil))
"""

# Thornfell, seen from the coast: m31, its goal opens
CLOSE_SEE_TH = CLOSE_MOD + """
-- the headless server has no player: the check every player in Saltmouth gets, by hand
local far = A3.seen({x = 1900, y = 760})
local near = A3.seen({x = 2150, y = 1110})
rcon.print('far=' .. tostring(far) .. ' near=' .. tostring(near))
"""
CLOSE_SEEN = CLOSE_MOD + "rcon.print('m31=' .. tostring(has('m31')) .. ' seen=' .. tostring(storage.act3.thornfell_seen ~= nil) .. ' g_th=' .. key3('a3-thornfell'))"

CLOSE_ASK = CLOSE_MOD + """
-- v0.14.1: the Trust in Marrow Bank's books counts too; this check is of the Trust alone
local books = V.settle_books()
storage.act2.trust = 5999
local short = WK.ask('thornfell-causeway')
-- with 15.4 Trust in Marrow Bank's books, 5,990 is enough: the whole books are settled first
storage.act2.trust = 5990
local MB = V.state('marrow')
MB.book = 15.4
local ok = WK.ask('thornfell-causeway')
rcon.print('short=' .. tostring(short) .. ' ok=' .. tostring(ok) .. ' trust=' .. V.trust() .. ' book=' .. string.format('%.1f', MB.book)
  .. ' state=' .. WK.state('thornfell-causeway').state)
"""
CLOSE_BUILT = CLOSE_MOD + """
local c = L3.thornfell_causeway
local y = math.floor(c.from.y / 2) * 2 - 1
local rails = s.count_entities_filtered{type = 'straight-rail', area = {{c.from.x, y - 1}, {c.to.x, y + 1}}}
local shoal = s.count_tiles_filtered{area = {{c.from.x, y - 1}, {c.to.x, y + 1}}, name = 'toc-shoal'}
rcon.print('state=' .. WK.state('thornfell-causeway').state .. ' rails=' .. rails .. ' shoal=' .. shoal
  .. ' thboard=' .. label_key(TH.signal) .. ' thshed=' .. label_key(TH.depot))
"""
CLOSE_TH_FEED = CLOSE_MOD + """
TH.depot.get_inventory(defines.inventory.chest).insert{name = 'coal', count = 200}
rcon.print('ok')
"""
CLOSE_TH_AFTER = CLOSE_MOD + """
local q = V.quirk_signal(TH)
rcon.print('used=' .. (TH.used.coal or 0) .. ' kept=' .. (TH.kept or 0) .. ' K=' .. tostring(q and q.name) .. ' lit=' .. lit_houses()
  .. ' xTh=' .. tostring(has('xTh')) .. ' stage=' .. TH.stage .. ' grow=' .. tostring(V.grow_text('thornfell')[1]))
"""
CLOSE_TH_EMPTY = CLOSE_MOD + """
TH.depot.get_inventory(defines.inventory.chest).clear()
rcon.print('ok')
"""
CLOSE_TH_NEAR = CLOSE_MOD + """
TH.depot.get_inventory(defines.inventory.chest).insert{name = 'coal', count = 200}
TH.kept = 30 * 60 - 5
rcon.print('ok')
"""
CLOSE_TH_STAGE = CLOSE_MOD + "rcon.print('stage=' .. TH.stage .. ' kept=' .. (TH.kept or 0) .. ' lit=' .. lit_houses())"

# Act III's end: the rest of its required goals done
CLOSE_FINISH = CLOSE_MOD + """
local A = package.loaded[P .. 'scripts/act3/wells.lua']
local QQ = package.loaded[P .. 'scripts/act3/quay.lua']
if W.state ~= 'awake' then A.force_wake() end
if Q.state ~= 'awake' then QQ.force_wake() end
storage.act3.entered = storage.act3.entered or game.tick
storage.act3.first_orrin_train = storage.act3.first_orrin_train or game.tick
rcon.print('ok')
"""
CLOSE_END = CLOSE_MOD + """
local G = storage.goals
local g = GO.ACT4[1]
rcon.print('ended=' .. tostring(G.a3_ended ~= nil) .. ' required=' .. tostring(GO.a3_required_done())
  .. ' act4=' .. tostring(G.a3_ended ~= nil and game.tick - G.a3_ended > 60 * 60) .. ' a4goals=' .. #GO.ACT4
  .. ' a4=' .. g.id .. ' a4done=' .. tostring(g.done()) .. ' a4target=' .. math.floor(g.target().x) .. ',' .. math.floor(g.target().y))
"""
CLOSE_GOTO = CLOSE_MOD + """
local out = {}
for _, w in ipairs({'staithe', 'tipple', 'thornfell', 'causeway', 'number-one'}) do
  local t = A3.goto_target(w)
  out[#out + 1] = w .. '=' .. (t and math.floor(t.x) .. ',' .. math.floor(t.y) or 'nil')
end
rcon.print(table.concat(out, ' '))
"""


def close(f, row):
    """Slice 10: the act III close (docs/acto3.md, checks 11-14, 19, «El cierre en el juego»)."""
    f.lua(MOD + "if not storage.act3.opened then M2.force_wake() end E.force_wake('halfway-loop') rcon.print('ok')", mod=True)
    f.run_ticks(60 * 60)
    out = f.lua(CLOSE_ASLEEP, mod=True)
    f.lua(CLOSE_FINISH, mod=True)
    f.run_ticks(120)
    opened = f.lua(CLOSE_MOD + "rcon.print('g_staithe=' .. key3('a3-staithe') .. ' ended=' .. tostring(storage.goals.a3_ended ~= nil))", mod=True)
    row("close: built asleep with the coast: the staithe's tipple on the Company clock's red wire, the gauge unwired",
        "act3 v4" in out and "staithe=dormant" in out and "bunkers=2" in out and "oreonly=true" in out
        and "+1 " in out and "tipple_red=true" in out and "same=true" in out and "gauge_wired=false" in out
        and "tipple=toc-act3.tipple-status" in out, out)
    row("close: Thornfell built dark and empty (all four rows), its causeway broken; Number One's wall and shut gate",
        "th=true" in out and "houses=16" in out and "lit=0" in out and "thboard=toc-village.shed-empty" in out
        and "works=broken" in out and "walls=nil" not in out and "gate=8" in out, out)
    row("close: goals: the staithe waits for the quay (if asleep), Thornfell for m31; no Production science pack",
        ("g_staithe=open/false" in out if "quay=awake" in out else "g_staithe=toc-goals.a3-blocked-quay/false" in out)
        and "g_th=toc-goals.a3-blocked-m31/false" in out
        and "psp=false" in out and "g_staithe=open/false" in opened and "ended=false" in opened, f"{out}; quay awake: {opened}")

    # the Company's way: 8 minutes on the clock with full bunkers, never a full ship, ore in the sea
    f.lua(CLOSE_FILL, mod=True)
    for _ in range(8):
        f.run_ticks(60 * 60)
        f.lua(CLOSE_FILL, mod=True)
    out = f.lua(CLOSE_STATE, mod=True)
    row("close: on the clock it spills and never sails three full colliers",
        "state=dormant" in out and "streak=0" in out and "spilled=0 " not in out and "ships=0" not in out, out)

    f.lua(CLOSE_HINTS_SET, mod=True)
    f.run_ticks(120)
    f.lua(CLOSE_MOD + "ST.solvable_tick = game.tick - 21 * 3600 rcon.print('ok')", mod=True)
    f.run_ticks(120)
    hints = f.lua(CLOSE_HINTS, mod=True)
    row("close: the stuck hints m33 and m34 at 10 and 20 min; the Production science pack key shows",
        "m33=true m34=true key=true" in hints, hints)

    out = f.lua(CLOSE_REWIRE, mod=True)
    row("close: the gauge wired to the tipple, the last Company pole taken down: the clock is cut",
        "wired=true" in out and "mined=true" in out and "clock_cut=true" in out and "green_same=true" in out, out)
    st, used = f.lua(CLOSE_STATE, mod=True), 0
    ships = []
    while "state=awake" not in st and used < 25 * MINUTE:
        f.run_ticks(60 * 60)
        used += 60 * 60
        s = f.lua(CLOSE_SHIP, mod=True)
        if "alongside=true" in s:
            ships.append(s)
        f.lua(CLOSE_FILL, mod=True)
        st = f.lua(CLOSE_STATE, mod=True)
    seen_ship = [s for s in ships if "sprites=toc-prop-ship-collier-wake,toc-prop-ship-collier,toc-prop-ship-collier-rig " in s and " x=2120 " in s]
    holds_ok = all(s.split("holds=")[1].split()[0].split("/")[0] == s.split("holds=")[1].split()[0].split("/")[1] for s in ships)
    row("close: the collier alongside: its foam under it, the ship in its 10-tile berth (x 2120), a hold heaped for each quarter loaded",
        bool(seen_ship) and holds_ok and any(" holds=0/" not in s for s in ships), "; ".join(ships[:4]))
    f.run_ticks(660)
    awake = f.lua(CLOSE_AWAKE, mod=True)
    row("close: on the tide three colliers sail full with nothing spilled: the staithe wakes (15 min at least)",
        "state=awake" in st and 14 * MINUTE <= used <= 22 * MINUTE, f"{used // 3600} min; {st}")
    row("close: awake: the Production science pack key, m35, the bar line laid, the plates, Number One's gate open",
        "key=true" in awake and "psp=true" in awake and "m35=true" in awake and "rails=0/" not in awake
        and "gate_open=true" in awake and "gate_left=0" in awake and "tipple_locked=true" in awake
        and "bunker_operable=true" in awake and "engine1=nil" not in awake and "copper2=nil" not in awake
        and "g_staithe=open/true" in awake and "ended=true" in awake, awake)

    seen = f.lua(CLOSE_SEE_TH, mod=True)
    f.run_ticks(120)
    out = f.lua(CLOSE_SEEN, mod=True)
    row("close: Thornfell seen from the coast (within 200 tiles): m31, its goal opens", "far=false near=true" in seen
        and "m31=true" in out and "seen=true" in out and "g_th=open/false" in out, f"{seen}; {out}")
    out = f.lua(CLOSE_ASK, mod=True)
    f.run_ticks(62 * 60)
    built = f.lua(CLOSE_BUILT, mod=True)
    row("close: the causeway costs 6,000 Trust (Marrow Bank's books count, settled whole) and is rebuilt in a minute, track across",
        "short=false" in out and "ok=true" in out and "trust=5 book=0.4" in out and "state=done" in built
        and "rails=0" not in built and "shoal=0" in built and "thboard=toc-village.shed-empty" not in built, f"{out}; {built}")
    f.lua(CLOSE_TH_FEED, mod=True)
    f.run_ticks(65 * 60)
    out = f.lua(CLOSE_TH_AFTER, mod=True)
    row("close: Thornfell takes coal (20 a minute), its first row lit, xTh, its kept clock on board signal K",
        any(f"used={n} " in out for n in (20, 21, 22, 23)) and "K=signal-K" in out and "lit=4" in out and "xTh=true" in out and "stage=1" in out
        and "grow=toc-village.grow-keep" in out and "kept=0" not in out, out)
    f.lua(CLOSE_TH_EMPTY, mod=True)
    f.run_ticks(120)
    reset = f.lua(CLOSE_TH_AFTER, mod=True)
    f.lua(CLOSE_TH_NEAR, mod=True)
    f.run_ticks(10 * 60)
    grown = f.lua(CLOSE_TH_STAGE, mod=True)
    row("close: Thornfell's clock goes back to zero when its shed runs out; 30 min kept grows it",
        "kept=0" in reset and "stage=2" in grown, f"{reset}; {grown}")

    mid = f.lua(CLOSE_END, mod=True)
    f.run_ticks(62 * 60)
    out = f.lua(CLOSE_END, mod=True)
    row("close: act III ends with the staithe (its required goals done); a minute later the goals turn to act IV",
        "ended=true" in mid and "required=true" in mid and "act4=true" in out
        and "a4goals=15" in out and "a4=a4-cross" in out and "a4done=false" in out and "a4target=2326,527" in out, f"{mid}; {out}")
    out = f.lua(CLOSE_GOTO, mod=True)
    row("close: /toc-goto staithe, tipple, thornfell, causeway and number-one", "nil" not in out, out)


def main(argv):
    keep = "--keep" in argv
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = Factorio.start("debug")
    try:
        f.run_ticks(60)
        if "--entry" not in argv and "--oil" not in argv and "--close" not in argv:
            terrain(f, row)
        errs_before = ""
        if "--close" in argv:
            close(f, row)
        elif "--oil" in argv:
            oil(f, row)
        elif "--terrain" not in argv:
            entry(f, row)
            errs_before = f.errors()
            # the LIVE header survives a save and a load (a copy: the server writes over what it loaded)
            path, _ = f.save("act3-live")
            time.sleep(3)
            f.stop()
            copy = str(Path(path).with_name("act3-live-copy.zip"))
            shutil.copy(path, copy)
            f = Factorio.start(save=copy)
            f.run_ticks(120)
            out = f.lua(LIVE_RELOAD, mod=True)
            row("entry: still LIVE after a save and a load", "live=true" in out and "title=toc-ui.radio-title-live" in out
                and "opened=true" in out and "halfway=awake" in out, out)
            oil(f, row)
            close(f, row)
        # the signal ruins' own failed-run lines (the yard's ruins run in the debug scenario)
        errs = "\n".join(l for l in (errs_before + "\n" + f.errors()).splitlines() if "[toc signals]" not in l)
        row("no Lua errors", not errs.strip(), errs.strip()[:300] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nAct III end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
