-- Act IV terrain on top of the generated ground (terrain.lua): Number One Works on the
-- promontory north-east of Saltmouth (layout-act4.lua, docs/acto4.md). Slice 7 of
-- docs/prototipo.md: the ground only.
--
--   * clear dry ground inside the wall, under the slag tip and the works board;
--   * the Number One causeway: the old line from works-gate over the islet to the gate,
--     sunk: a shoal you can wade, until the villages rebuild it with their Trust.
--
-- Same three entry points as act III's (scripts/act3/terrain.lua).
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local L = require("layout-act4")

local T = {}
local PART = "act4"

local BOX = {x1 = L.box.left_top.x, y1 = L.box.left_top.y, x2 = L.box.right_bottom.x, y2 = L.box.right_bottom.y}
local LINE = L.causeway.line
local LINE_BB = mapgen.bbox(LINE, mapgen.CAUSEWAY_HW + 9)
BOX.x1, BOX.y2 = math.min(BOX.x1, LINE_BB.x1), math.max(BOX.y2, LINE_BB.y2)
local function always() return "shoal" end

function T.apply(surface, area, careful)
  if not mapgen.hits(BOX, area) then return end
  if careful and mapgen.player_built(surface, area) then return end
  if mapgen.memo(PART, area) then return end
  for _, s in pairs(L.sites) do
    if s.land then mapgen.clear_box(surface, area, s.land) end
  end
  if mapgen.hits(LINE_BB, area) then mapgen.lay_line(surface, area, LINE, always) end
end

function T.on_chunk_generated(event)
  local surface = event.surface
  if not (surface and surface.valid and surface.name == lib.SURFACE) then return end
  T.apply(surface, event.area)
end

function T.mark_shaped(surface)
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) and mapgen.hits(BOX, chunk.area) then mapgen.memo(PART, chunk.area) end
  end
end

function T.prepare(surface)
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) then T.apply(surface, chunk.area, true) end
  end
end

-- The Number One causeway rebuilt by the villages' Trust (scripts/act2/works.lua, slice 11,
-- v0.12.0; apuesta, 19 Dec 2026, Claude): the shoal along both legs becomes an embankment (the
-- line's band, mapgen.CAUSEWAY_HW + 1 either side), with a stone trackbed under the Company's
-- track on the straight leg (y 526-527, from the islet to the gate). Trees and rocks on it go.
-- Returns how many tiles changed.
local function seg_tiles(surface, a, b, hw, tiles, seen)
  local x1, x2 = math.floor(math.min(a[1], b[1]) - hw), math.ceil(math.max(a[1], b[1]) + hw)
  local y1, y2 = math.floor(math.min(a[2], b[2]) - hw), math.ceil(math.max(a[2], b[2]) + hw)
  local RY = L.causeway.rail.y
  for x = x1, x2 do
    for y = y1, y2 do
      local key = x * 100000 + y
      if not seen[key] and lib.dist_seg(x + 0.5, y + 0.5, a[1], a[2], b[1], b[2]) <= hw then
        seen[key] = true
        local t = surface.get_tile(x, y)
        local bed = a[2] == b[2] and (y == RY or y == RY - 1)
        if not t.valid then
          -- outside the map (never, once the chunks are made: restore_causeway makes them)
        elseif t.name == mapgen.SHOAL or mapgen.is_water(t.name) then
          tiles[#tiles + 1] = {name = bed and "stone-path" or "dirt-4", position = {x, y}}
        elseif bed and t.name ~= "stone-path" then
          tiles[#tiles + 1] = {name = "stone-path", position = {x, y}}
        end
      end
    end
  end
  return x1, y1, x2, y2
end

function T.restore_causeway(surface)
  local tiles, seen = {}, {}
  local hw = mapgen.CAUSEWAY_HW + 1
  -- 0.14.0: a save from before the coast (0.10.0 or older) has never made the chunks out here; a
  -- tile of a chunk not made yet can't be read, so make them first (found by e2e_migrate)
  for i = 1, #LINE - 1 do
    local a, b = LINE[i], LINE[i + 1]
    local n = math.max(1, math.ceil(math.max(math.abs(b[1] - a[1]), math.abs(b[2] - a[2])) / 32))
    for k = 0, n do
      surface.request_to_generate_chunks({x = a[1] + (b[1] - a[1]) * k / n, y = a[2] + (b[2] - a[2]) * k / n}, 1)
    end
  end
  surface.force_generate_chunk_requests()
  local bx1, by1, bx2, by2 = 1e9, 1e9, -1e9, -1e9
  for i = 1, #LINE - 1 do
    local x1, y1, x2, y2 = seg_tiles(surface, LINE[i], LINE[i + 1], hw, tiles, seen)
    bx1, by1, bx2, by2 = math.min(bx1, x1), math.min(by1, y1), math.max(bx2, x2), math.max(by2, y2)
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, false, true) end
  for _, e in pairs(surface.find_entities_filtered{area = {{bx1, by1}, {bx2 + 1, by2 + 1}}, type = {"tree", "simple-entity", "cliff"}}) do
    if e.valid and lib.dist_line(e.position.x, e.position.y, LINE) <= hw then e.destroy() end
  end
  return #tiles
end

-- The Company's track on the straight leg, from the islet to the gate (the sidings run on from
-- there). The player's to use and to take up. Returns how many rails were laid.
function T.lay_causeway_rails(surface)
  local R = L.causeway.rail
  local n = 0
  for x = R.x1, R.x2, 2 do
    local e = surface.create_entity{name = "straight-rail", position = {x, R.y}, direction = defines.direction.east,
      force = "player", raise_built = true}
    if e then n = n + 1 end
  end
  return n
end

T.BOX = BOX
return T
