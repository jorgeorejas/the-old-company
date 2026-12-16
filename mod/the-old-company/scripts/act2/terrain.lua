-- Act II terrain on top of the generated ground (terrain.lua): the old line east of the
-- strait and its south branch to Samar and Emsbach, the finite ores of the three basins, the
-- broken bridge across the Kessick channel, and clear, dry ground for the villages and the
-- ruins. Works on new chunks (on_chunk_generated) and, once, on chunks an older save had.
-- Two parts with their own memory of which chunks they shaped: Cwm Doran (since v0.7) and
-- the south (Samar and Emsbach, act2 version 4), so older saves get the south too.
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local L = require("layout-act2")

local T = {}
local SO = L.south
local BR = SO.bridge

local RAIL_BB = mapgen.bbox(L.old_rail, mapgen.CAUSEWAY_HW + 9)
local SOUTH_BB = mapgen.bbox(SO.rail, mapgen.CAUSEWAY_HW + 9)
local function as_box(b) return {x1 = b.left_top.x, y1 = b.left_top.y, x2 = b.right_bottom.x, y2 = b.right_bottom.y} end
local BOX = as_box(L.box)
local BOX_S = as_box(SO.box)

-- The broken bridge: within BR.band tiles of its span, water on the line is a shoal.
local function in_bridge(px, py, margin)
  local a, b = BR.from, BR.to
  return lib.dist_seg(px, py, a.x, a.y, b.x, b.y) <= BR.band + (margin or 0)
end
T.in_bridge = in_bridge
local function no_gap() return false end

-- Ground to clear of trees, rocks and cliffs: the villages and their yards, and each ruin.
local function clear_boxes()
  local v = L.village
  local out = {{left_top = {x = v.x - 60, y = v.halt.y - 4}, right_bottom = {x = v.x + 60, y = v.y + 30}}, v.yard}
  for _, r in pairs(L.ruins) do out[#out + 1] = lib.ruin_box(r, 4) end
  return out
end
local CLEAR = clear_boxes()
local K = L.low_kessick
local CLEAR_S = {
  {left_top = {x = K.yard.left_top.x - 6, y = K.halt.y - 6}, right_bottom = {x = K.yard.right_bottom.x + 6, y = K.yard.right_bottom.y + 4}},
  {left_top = {x = BR.board.x - 6, y = BR.board.y - 6}, right_bottom = {x = BR.board.x + 6, y = BR.board.y + 6}},
}

local function chunk_key(area)
  return math.floor(area.left_top.x / 32) .. "," .. math.floor(area.left_top.y / 32)
end

local function memo(name, area)
  storage.act2 = storage.act2 or {}
  storage.act2[name] = storage.act2[name] or {}
  local key = chunk_key(area)
  if storage.act2[name][key] then return true end
  storage.act2[name][key] = true
  return false
end

local function apply_doran(surface, area)
  if not mapgen.hits(BOX, area) or memo("chunks", area) then return end
  for _, b in pairs(CLEAR) do mapgen.clear_box(surface, area, b) end
  for _, r in pairs(L.ruins) do mapgen.clear_box(surface, area, lib.ruin_box(r, 0), nil, nil, true) end
  if mapgen.hits(RAIL_BB, area) then mapgen.lay_line(surface, area, L.old_rail) end
  for _, r in pairs(L.resources) do mapgen.place_ore(surface, r, area) end
end

local function apply_south(surface, area)
  if not mapgen.hits(BOX_S, area) or memo("chunks_south", area) then return end
  for _, b in pairs(CLEAR_S) do mapgen.clear_box(surface, area, b) end
  if mapgen.hits(SOUTH_BB, area) then
    -- the whole branch is an embankment over water except across the channel (a shoal),
    -- and nothing of the main line's strait applies here
    mapgen.lay_line(surface, area, SO.rail, function(px, py)
      if in_bridge(px, py) then return "shoal" end
      return false
    end)
  end
  for _, r in pairs(SO.resources) do mapgen.place_ore(surface, r, area) end
end

function T.apply(surface, area)
  apply_doran(surface, area)
  apply_south(surface, area)
end

-- A map saved with the scenario (tools/factorio/bake.py) was shaped when it was made:
-- mark its chunks so prepare() does not place the ores a second time.
function T.mark_shaped(surface)
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) then
      if mapgen.hits(BOX, chunk.area) then memo("chunks", chunk.area) end
      if mapgen.hits(BOX_S, chunk.area) then memo("chunks_south", chunk.area) end
    end
  end
end

function T.on_chunk_generated(event)
  local surface = event.surface
  if not (surface and surface.valid and surface.name == lib.SURFACE) then return end
  T.apply(surface, event.area)
end

-- Shape the chunks an older save already had, then generate the rest of a box.
-- Newly generated chunks are shaped by on_chunk_generated, which Factorio raises after
-- act I's handler has cleared the chunk's own resources; shaping them here first would
-- let that handler wipe the ores again.
local function prepare_box(surface, box, fn)
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) then fn(surface, chunk.area) end
  end
  for x = box.x1, box.x2, 32 do
    for y = box.y1, box.y2, 32 do
      surface.request_to_generate_chunks({x = x + 16, y = y + 16}, 0)
    end
  end
  surface.force_generate_chunk_requests()
end

function T.prepare(surface) prepare_box(surface, BOX, apply_doran) end
function T.prepare_south(surface) prepare_box(surface, BOX_S, apply_south) end

-- Rebuild the bridge: every shoal or water tile on the line across the channel becomes an
-- embankment with a stone-path trackbed (the villages' work, scripts/act2/works.lua).
function T.restore_bridge(surface)
  local hw = mapgen.CAUSEWAY_HW
  local a, b = BR.from, BR.to
  local tiles = {}
  for x = math.floor(math.min(a.x, b.x) - BR.band - hw), math.ceil(math.max(a.x, b.x) + BR.band + hw) do
    for y = math.floor(math.min(a.y, b.y) - BR.band - hw), math.ceil(math.max(a.y, b.y) + BR.band + hw) do
      local px, py = x + 0.5, y + 0.5
      if in_bridge(px, py, 2) then
        local d = lib.dist_line(px, py, SO.rail)
        if d <= hw then
          local t = surface.get_tile(x, y)
          if t.name == mapgen.SHOAL or mapgen.is_water(t.name) or d <= 1.5 then
            tiles[#tiles + 1] = {name = d <= 1.5 and "stone-path" or "dirt-4", position = {x, y}}
          end
        end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, false, true) end
  return #tiles
end

return T
