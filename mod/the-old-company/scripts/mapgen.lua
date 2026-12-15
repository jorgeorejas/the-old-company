-- The Valley's hand-made terrain: river, brook, ford, bridges, slopes, the gorge, trackbed, finite ores.
local lib = require("scripts.lib")
local N = require("scripts.natural")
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

local RIVER_BB, BROOK_BB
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
-- Natural shapes (scripts/natural.lua): the river and brook meander and change width,
-- but sit still at the bridges, the ford, the gorge and the pumphouse; the slopes wander.
local ANCHORS = {}
for _, b in pairs(layout.bridges) do ANCHORS[#ANCHORS + 1] = {b[1], b[2], 70} end
if layout.gorge and layout.gorge.ford then
  ANCHORS[#ANCHORS + 1] = {layout.gorge.ford.x, layout.gorge.ford.y, 130}
end
ANCHORS[#ANCHORS + 1] = {-450, -280, 110}
-- What the water must keep clear of: the old line, every ruin, the capsule's clearing.
local DRY = {}
for _, r in pairs(layout.ruins) do DRY[#DRY + 1] = lib.ruin_box(r, 6) end
local CAPX, CAPY, CAPR = layout.capsule.x, layout.capsule.y, layout.capsule.clear_radius + 8
local function avoid(gap)
  return function(x, y, hw)
    local reach = hw + 3
    if lib.dist_line(x, y, layout.old_rail) <= reach + gap then return true end
    if math.sqrt((x - CAPX) ^ 2 + (y - CAPY) ^ 2) <= reach + CAPR then return true end
    for _, b in pairs(DRY) do
      if x >= b.left_top.x - reach and x <= b.right_bottom.x + reach
        and y >= b.left_top.y - reach and y <= b.right_bottom.y + reach then return true end
    end
    return false
  end
end
M.RIVER = N.curve(layout.river.points, {seed = 11, smooth = 3, amp = 55, wavelength = 380,
  width = layout.river.width, width_var = 0.3, min_width = layout.river.width - 3,
  anchors = ANCHORS, avoid = avoid(12)})
local BROOK_ANCHORS = {}
for _, r in pairs(layout.ruins) do
  if r.id == "pumphouse" then BROOK_ANCHORS[#BROOK_ANCHORS + 1] = {r.x - 5, r.y, 80} end
end
M.BROOK = N.curve(layout.brook.points, {seed = 23, smooth = 3, amp = 20, wavelength = 170,
  width = layout.brook.width, width_var = 0.4, min_width = 4, anchors = BROOK_ANCHORS, avoid = avoid(6)})
-- bounding boxes of the shaped water, for the per-chunk test
local function curve_bb(c, margin)
  local pts = {}
  for _, p in pairs(c.pts) do pts[#pts + 1] = {p[1], p[2]} end
  return bbox(pts, c.max_hw + margin)
end
RIVER_BB = curve_bb(M.RIVER, 4)
BROOK_BB = curve_bb(M.BROOK, 3)

M.EDGES = {}
for i, s in pairs(EDGE) do
  M.EDGES[#M.EDGES + 1] = N.curve({s[1], s[2]}, {seed = 31 + i, amp = 16, wavelength = 140,
    width = 2 * M.SLOPE_HALF, width_var = 0.45, min_width = 5})
end
local EDGE_BB = bbox(layout.bowl_edge, M.SLOPE_HALF + 22)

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
  local river_segs = c_river and N.near(M.RIVER, area, 4) or {}
  local brook_segs = c_brook and N.near(M.BROOK, area, 3) or {}
  c_river, c_brook = #river_segs > 0, #brook_segs > 0
  local edges = {}
  if c_edge then
    for _, e in pairs(M.EDGES) do
      local segs = N.near(e, area, 1)
      if #segs > 0 then edges[#edges + 1] = {e, segs} end
    end
    c_edge = #edges > 0
  end
  local tiles, wet = {}, {}
  if c_river or c_brook or c_rail or c_edge or c_gorge or ford_box then
    for x = lt.x, rb.x - 1 do
      for y = lt.y, rb.y - 1 do
        local px, py = x + 0.5, y + 0.5
        local name
        if ford_box and lib.in_box(px, py, ford_box) then name = shallow end
        if not name and c_river then
          local d, hw = N.query(M.RIVER, px, py, river_segs)
          if d <= hw + 3 then
            if d <= hw then
              name = near_bridge(px, py) and "stone-path" or river_tile
            elseif d <= hw + N.bank(11, px, py) then
              -- ragged bank of shallow water; deep water inside keeps the river a barrier
              name = near_bridge(px, py) and "stone-path" or shallow
            end
          end
        end
        if not name and c_brook and not keep_dry(px, py) then
          local d, hw = N.query(M.BROOK, px, py, brook_segs)
          if d <= hw then name = "water"
          elseif d <= hw + 0.6 * N.bank(23, px, py) then name = shallow end
        end
        if not name and c_gorge and lib.in_box(px, py, M.GORGE_BLOCK) then name = slope_tile end
        if not name and c_edge then
          for _, e in pairs(edges) do
            local d, hw = N.query(e[1], px, py, e[2])
            if d <= hw then name = slope_tile; break end
          end
        end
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

-- Finite ore patch with a natural, lobed outline (scripts/natural.lua); total ~= amount.
-- `area` limits it to one chunk (or nil = whole patch).
function M.place_ore(surface, r, area, wet)
  if not prototypes.entity[r.name] then return end
  local R = N.ore_reach(r)
  local x1, y1, x2, y2 = r.x - R, r.y - R, r.x + R, r.y + R
  if area then
    if x2 < area.left_top.x or x1 > area.right_bottom.x or y2 < area.left_top.y or y1 > area.right_bottom.y then return end
    x1, y1 = math.max(x1, area.left_top.x), math.max(y1, area.left_top.y)
    x2, y2 = math.min(x2, area.right_bottom.x - 1), math.min(y2, area.right_bottom.y - 1)
  end
  for x = math.floor(x1), math.floor(x2) do
    for y = math.floor(y1), math.floor(y2) do
      if not (wet and wet[x .. "," .. y]) then
        local amount = N.ore_amount(r, x + 0.5, y + 0.5)
        if amount > 0 then
          surface.create_entity{name = r.name, position = {x + 0.5, y + 0.5}, amount = amount}
        end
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
