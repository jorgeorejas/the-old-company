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

Later slices add their sections here (docs/acto3.md, «Pruebas»).

    python -m tools.factorio.e2e_act3            # starts and stops its own server
    python -m tools.factorio.e2e_act3 --keep     # leave the server running afterwards
"""
import json
import sys
import time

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
    if not s.can_place_entity{name = 'pumpjack', position = e.position, force = 'player'} then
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


def main(argv):
    keep = "--keep" in argv
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = Factorio.start("debug")
    try:
        f.run_ticks(60)
        terrain(f, row)
        errs = f.errors()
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
