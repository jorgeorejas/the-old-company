-- Act II terrain (Cwm Doran slice) on top of the generated ground (terrain.lua):
-- the old line east of the strait, Doran's finite ores, and clear, dry ground for the
-- village and the ruins. Works on new chunks (on_chunk_generated) and, once, on chunks
-- an older save already had.
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local L = require("layout-act2")

local T = {}

local RAIL_BB = mapgen.bbox(L.old_rail, mapgen.CAUSEWAY_HW + 9)
local BOX = {x1 = L.box.left_top.x, y1 = L.box.left_top.y, x2 = L.box.right_bottom.x, y2 = L.box.right_bottom.y}

-- Ground to clear of trees, rocks and cliffs: the village and its yard, and each ruin.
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
  if not mapgen.hits(BOX, area) then return end
  storage.act2 = storage.act2 or {}
  storage.act2.chunks = storage.act2.chunks or {}
  local key = chunk_key(area)
  if storage.act2.chunks[key] then return end
  storage.act2.chunks[key] = true

  for _, b in pairs(CLEAR) do mapgen.clear_box(surface, area, b) end
  for _, r in pairs(L.ruins) do mapgen.clear_box(surface, area, lib.ruin_box(r, 0), nil, nil, true) end
  if mapgen.hits(RAIL_BB, area) then mapgen.lay_line(surface, area, L.old_rail) end
  for _, r in pairs(L.resources) do mapgen.place_ore(surface, r, area) end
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
