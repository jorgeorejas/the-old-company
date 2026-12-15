-- Act II terrain (Cwm Doran slice): the trunk river and the old line east of the gorge,
-- Doran's finite ores, and cleared ground for the village and the ruins.
-- Works on new chunks (on_chunk_generated) and, once, on chunks an older save already had.
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local L = require("layout-act2")

local T = {}

local function bbox(pts, margin)
  local b = {x1 = math.huge, y1 = math.huge, x2 = -math.huge, y2 = -math.huge}
  for _, p in pairs(pts) do
    b.x1 = math.min(b.x1, p[1] - margin); b.y1 = math.min(b.y1, p[2] - margin)
    b.x2 = math.max(b.x2, p[1] + margin); b.y2 = math.max(b.y2, p[2] + margin)
  end
  return b
end
local function hits(b, area)
  return not (b.x2 < area.left_top.x or b.x1 > area.right_bottom.x
    or b.y2 < area.left_top.y or b.y1 > area.right_bottom.y)
end
local RIVER_BB = bbox(L.river.points, L.river.width)
local RAIL_BB = bbox(L.old_rail, 3)
local BOX = {x1 = L.box.left_top.x, y1 = L.box.left_top.y, x2 = L.box.right_bottom.x, y2 = L.box.right_bottom.y}

-- Ground to clear of trees and rocks: the village and its yard, and each ruin.
local function clear_boxes()
  local v = L.village
  local out = {{left_top = {x = v.x - 60, y = v.halt.y - 4}, right_bottom = {x = v.x + 60, y = v.y + 30}}}
  for _, r in pairs(L.ruins) do out[#out + 1] = lib.ruin_box(r, 4) end
  return out
end
local CLEAR = clear_boxes()

local function chunk_key(area)
  return math.floor(area.left_top.x / 32) .. "," .. math.floor(area.left_top.y / 32)
end

function T.apply(surface, area)
  if not hits(BOX, area) then return end
  storage.act2 = storage.act2 or {}
  storage.act2.chunks = storage.act2.chunks or {}
  local key = chunk_key(area)
  if storage.act2.chunks[key] then return end
  storage.act2.chunks[key] = true

  local lt, rb = area.left_top, area.right_bottom
  local river_tile = prototypes.tile["toc-ermita-deep-water"] and "toc-ermita-deep-water" or "deepwater"
  local c_river, c_rail = hits(RIVER_BB, area), hits(RAIL_BB, area)
  local tiles, wet = {}, {}
  if c_river or c_rail then
    for x = lt.x, rb.x - 1 do
      for y = lt.y, rb.y - 1 do
        local px, py = x + 0.5, y + 0.5
        local name
        if c_river and lib.dist_line(px, py, L.river.points) <= L.river.width / 2 then name = river_tile end
        if not name and c_rail and lib.dist_line(px, py, L.old_rail) <= 1.5 then name = "stone-path" end
        if name then
          tiles[#tiles + 1] = {name = name, position = {x, y}}
          if name == river_tile then wet[x .. "," .. y] = true end
        end
      end
    end
  end
  if #tiles > 0 then
    -- clear what stands on the water first, so nothing is left floating
    if c_river then
      for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "resource"}}) do
        if e.valid then
          local p = e.position
          if lib.dist_line(p.x, p.y, L.river.points) <= L.river.width / 2 + 1 then e.destroy() end
        end
      end
    end
    surface.set_tiles(tiles, true, true, true)
  end

  for _, r in pairs(L.resources) do mapgen.place_ore(surface, r, area, wet) end

  for _, b in pairs(CLEAR) do
    local inter = {
      left_top = {x = math.max(lt.x, b.left_top.x), y = math.max(lt.y, b.left_top.y)},
      right_bottom = {x = math.min(rb.x, b.right_bottom.x), y = math.min(rb.y, b.right_bottom.y)},
    }
    if inter.left_top.x < inter.right_bottom.x and inter.left_top.y < inter.right_bottom.y then
      for _, e in pairs(surface.find_entities_filtered{area = inter, type = {"tree", "simple-entity"}}) do
        if e.valid then e.destroy() end
      end
    end
  end
end

function T.on_chunk_generated(event)
  local surface = event.surface
  if not (surface and surface.valid and surface.name == lib.SURFACE) then return end
  T.apply(surface, event.area)
end

-- Shape the chunks an older save already had, then generate the rest of the slice.
-- Newly generated chunks are shaped by on_chunk_generated, which Factorio raises after
-- act I's handler has cleared the chunk's own resources; shaping them here first would
-- let that handler wipe the Doran ores again.
function T.prepare(surface)
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) then T.apply(surface, chunk.area) end
  end
  for x = BOX.x1, BOX.x2, 32 do
    for y = BOX.y1, BOX.y2, 32 do
      surface.request_to_generate_chunks({x = x + 16, y = y + 16}, 0)
    end
  end
  surface.force_generate_chunk_requests()
end

return T
