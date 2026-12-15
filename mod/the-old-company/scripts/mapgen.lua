-- The Valley's hand-made terrain: river, brook, ford, bridges, slopes, the gorge, trackbed, finite ores.
local lib = require("scripts.lib")
local layout = lib.layout

local M = {}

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

local RIVER_BB = bbox(layout.river.points, layout.river.width)
local BROOK_BB = bbox(layout.brook.points, layout.brook.width)
local RAIL_BB = bbox(layout.old_rail, 3)

-- Bowl edge as separate segments, leaving out the open gorge mouth (the segment on x = -310).
M.SLOPE_HALF = 3
local EDGE = {}
do
  local pts = layout.bowl_edge
  for i = 1, #pts do
    local a, b = pts[i], pts[i % #pts + 1]
    local mouth = a[1] == b[1] and a[1] >= -320
    if not mouth then EDGE[#EDGE + 1] = {a, b} end
  end
end
local EDGE_BB = bbox(layout.bowl_edge, M.SLOPE_HALF + 1)

local function near_edge(px, py)
  for _, s in pairs(EDGE) do
    if lib.dist_seg(px, py, s[1][1], s[1][2], s[2][1], s[2][2]) <= M.SLOPE_HALF then return true end
  end
  return false
end

-- The collapsed ledge: the whole gorge cross-section east of the bowl is closed to trains
-- until the incline wakes and the ledge is rebuilt.
M.GORGE_BLOCK = {left_top = {x = -620, y = -345}, right_bottom = {x = -520, y = -215}}
local GORGE_BB = {x1 = -620, y1 = -345, x2 = -520, y2 = -215}

local function near_bridge(px, py)
  for _, b in pairs(layout.bridges) do
    if math.abs(px - b[1]) <= 12 and math.abs(py - b[2]) <= 12 then return true end
  end
  return false
end

local function tile_name(name, fallback)
  if prototypes.tile[name] then return name end
  return fallback
end

-- Ground the brook must never cover: the pumphouse's shaft and steam engine stand
-- on its bank, and a tank or engine cannot stand on water.
local KEEP_DRY = {}
for _, r in pairs(layout.ruins) do
  if r.id == "pumphouse" then
    -- shaft, gap, drain line, boiler and steam engine
    KEEP_DRY[#KEEP_DRY + 1] = {left_top = {x = r.x - 10, y = r.y - 10}, right_bottom = {x = r.x + 6, y = r.y + 4}}
  end
end
M.KEEP_DRY = KEEP_DRY

local function keep_dry(px, py)
  for _, b in pairs(KEEP_DRY) do if lib.in_box(px, py, b) then return true end end
  return false
end

function M.on_chunk_generated(event)
  local surface = event.surface
  if not (surface and surface.valid and surface.name == lib.SURFACE) then return end
  local area = event.area
  local lt, rb = area.left_top, area.right_bottom

  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"resource", "unit-spawner", "turret", "unit", "cliff"}}) do
    if e.valid then e.destroy() end
  end

  local river_tile = tile_name("toc-" .. layout.river.tile, "deepwater")
  local slope_tile = tile_name("toc-valley-slope", nil)
  local shallow = tile_name("water-shallow", "water")
  local ford = layout.gorge and layout.gorge.ford
  local ford_box = ford and {
    left_top = {x = ford.x - ford.w / 2, y = ford.y - ford.h / 2},
    right_bottom = {x = ford.x + ford.w / 2, y = ford.y + ford.h / 2},
  }

  local c_river, c_brook, c_rail = hits(RIVER_BB, area), hits(BROOK_BB, area), hits(RAIL_BB, area)
  local c_edge, c_gorge = slope_tile and hits(EDGE_BB, area), slope_tile and hits(GORGE_BB, area)
  local tiles, wet = {}, {}
  if c_river or c_brook or c_rail or c_edge or c_gorge or ford_box then
    for x = lt.x, rb.x - 1 do
      for y = lt.y, rb.y - 1 do
        local px, py = x + 0.5, y + 0.5
        local name
        if ford_box and lib.in_box(px, py, ford_box) then name = shallow end
        if not name and c_river and lib.dist_line(px, py, layout.river.points) <= layout.river.width / 2 then
          if near_bridge(px, py) then name = "stone-path" else name = river_tile end
        end
        if not name and c_brook and not keep_dry(px, py)
          and lib.dist_line(px, py, layout.brook.points) <= layout.brook.width / 2 then
          name = "water"
        end
        if not name and c_gorge and lib.in_box(px, py, M.GORGE_BLOCK) then name = slope_tile end
        if not name and c_edge and near_edge(px, py) then name = slope_tile end
        if not name and c_rail and lib.dist_line(px, py, layout.old_rail) <= 1.5 then name = "stone-path" end
        if name then
          tiles[#tiles + 1] = {name = name, position = {x, y}}
          if name ~= "stone-path" and name ~= slope_tile then wet[x .. "," .. y] = true end
        end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, true, true) end

  for _, r in pairs(layout.resources) do
    M.place_ore(surface, r, area, wet)
  end

  -- Clear trees and rocks around the capsule and inside ruin footprints.
  local CAP = lib.CAPSULE
  local cr = layout.capsule.clear_radius
  local clear = {{box = {left_top = {x = CAP.x - cr, y = CAP.y - cr}, right_bottom = {x = CAP.x + cr, y = CAP.y + cr}}, circle = cr}}
  for _, r in pairs(layout.ruins) do clear[#clear + 1] = {box = lib.ruin_box(r, 4)} end
  for _, c in pairs(clear) do
    local b = c.box
    local inter = {
      left_top = {x = math.max(lt.x, b.left_top.x), y = math.max(lt.y, b.left_top.y)},
      right_bottom = {x = math.min(rb.x, b.right_bottom.x), y = math.min(rb.y, b.right_bottom.y)},
    }
    if inter.left_top.x < inter.right_bottom.x and inter.left_top.y < inter.right_bottom.y then
      for _, e in pairs(surface.find_entities_filtered{area = inter, type = {"tree", "simple-entity"}}) do
        if e.valid and (not c.circle or lib.dist(e.position, CAP) <= c.circle) then e.destroy() end
      end
    end
  end
end

-- Finite ore patch, linear falloff, total ~= amount. `area` limits it to one chunk (or nil = whole patch).
function M.place_ore(surface, r, area, wet)
  if not prototypes.entity[r.name] then return end
  local x1, y1, x2, y2 = r.x - r.radius, r.y - r.radius, r.x + r.radius, r.y + r.radius
  if area then
    if x2 < area.left_top.x or x1 > area.right_bottom.x or y2 < area.left_top.y or y1 > area.right_bottom.y then return end
    x1, y1 = math.max(x1, area.left_top.x), math.max(y1, area.left_top.y)
    x2, y2 = math.min(x2, area.right_bottom.x - 1), math.min(y2, area.right_bottom.y - 1)
  end
  local peak = 3 * r.amount / (math.pi * r.radius * r.radius)
  for x = math.floor(x1), math.floor(x2) do
    for y = math.floor(y1), math.floor(y2) do
      local d = math.sqrt((x + 0.5 - r.x) ^ 2 + (y + 0.5 - r.y) ^ 2)
      if d <= r.radius and not (wet and wet[x .. "," .. y]) then
        local amount = math.max(20, math.floor(peak * (1 - d / r.radius)))
        surface.create_entity{name = r.name, position = {x + 0.5, y + 0.5}, amount = amount}
      end
    end
  end
end

-- Rebuild the ledge: a 4-tile stone-path shelf along the collapsed ledge, through the gorge block.
function M.restore_ledge(surface)
  local pts = layout.gorge.collapsed_ledge
  -- Extend the ledge to both sides of the gorge block so it joins the trackbed.
  local line = {{-626, -268}, pts[1], pts[2], {-514, -251}}
  local tiles = {}
  local b = M.GORGE_BLOCK
  for x = b.left_top.x - 8, b.right_bottom.x + 8 do
    for y = b.left_top.y, b.right_bottom.y do
      if lib.dist_line(x + 0.5, y + 0.5, line) <= 2 then
        local t = surface.get_tile(x, y)
        local n = t and t.valid and t.name
        if n ~= "water" and n ~= "toc-" .. layout.river.tile and n ~= "water-shallow" and n ~= "deepwater" then
          tiles[#tiles + 1] = {name = "stone-path", position = {x, y}}
        end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, false, true) end
  return line
end

return M
