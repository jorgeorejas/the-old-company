-- The Valley's terrain on top of what the map generator makes (terrain.lua):
-- the old line's trackbed, the broken causeway across the strait, finite ores,
-- and clear, dry ground under the capsule and every ruin.
local lib = require("scripts.lib")
local N = require("scripts.natural")
local TR = require("terrain")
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
M.bbox = bbox

local function hits(b, area)
  return not (b.x2 < area.left_top.x or b.x1 > area.right_bottom.x
    or b.y2 < area.left_top.y or b.y1 > area.right_bottom.y)
end
M.hits = hits

local function is_water(name)
  local p = name and prototypes.tile[name]
  if not p then return false end
  local ok, wet = pcall(function() return p.collision_mask.layers.water_tile end)
  return ok and wet or false
end
M.is_water = is_water

M.SHOAL = "toc-shoal"
M.SEA = "toc-ermita-deep-water"
M.COMPANY_WATER = "toc-company-water"   -- looks like water, takes no landfill (data.lua)
M.CAUSEWAY_HW = layout.causeway.half_width

-- Lay an old line on the generated ground: a stone-path trackbed; where it crosses water
-- outside the strait an embankment; inside the strait a shoal you can wade, until restored.
-- Cliffs on or near the line go (trains would hit them).
-- gap(px, py): optional, true where water on the line is a shoal instead of the strait.
function M.lay_line(surface, area, pts, gap)
  local lt, rb = area.left_top, area.right_bottom
  local hw = M.CAUSEWAY_HW
  for _, e in pairs(surface.find_entities_filtered{area = area, type = "cliff"}) do
    if e.valid and lib.dist_line(e.position.x, e.position.y, pts) <= 8 then e.destroy() end
  end
  local tiles = {}
  for x = lt.x, rb.x - 1 do
    for y = lt.y, rb.y - 1 do
      local px, py = x + 0.5, y + 0.5
      local d = lib.dist_line(px, py, pts)
      if d <= hw then
        local t = surface.get_tile(x, y)
        local wet = is_water(t.name)
        local name
        local in_gap
        if gap then in_gap = gap(px, py) else in_gap = TR.in_strait(px, py) end
        if in_gap then
          if wet then name = M.SHOAL end
        elseif d <= 1.5 then
          name = "stone-path"
        elseif wet and d <= 3.5 then
          name = "dirt-4"
        end
        if not name and d <= 1.5 and not wet then name = "stone-path" end
        if name and name ~= t.name then tiles[#tiles + 1] = {name = name, position = {x, y}} end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, true, true) end
end

-- Ground that must be dry and clear: capsule clearing and every ruin footprint (plus margin).
function M.clear_boxes(ruins, margin)
  local out = {}
  for _, r in pairs(ruins) do out[#out + 1] = lib.ruin_box(r, margin) end
  return out
end

local function clip(b, area)
  local lt, rb = area.left_top, area.right_bottom
  local i = {
    left_top = {x = math.max(lt.x, b.left_top.x), y = math.max(lt.y, b.left_top.y)},
    right_bottom = {x = math.min(rb.x, b.right_bottom.x), y = math.min(rb.y, b.right_bottom.y)},
  }
  if i.left_top.x < i.right_bottom.x and i.left_top.y < i.right_bottom.y then return i end
end

-- Clear a box of trees, rocks and cliffs; with `dry`, any water in it also becomes grass
-- (or the tile `dry` names: the Company's made ground under a staithe or a quay).
-- Only ruin footprints are made dry (the seed tool already keeps them on land), so no
-- straight-edged cut ever shows in a coast, except where the Company built out into the sea.
function M.clear_box(surface, area, b, circle, centre, dry)
  local i = clip(b, area)
  if not i then return end
  for _, e in pairs(surface.find_entities_filtered{area = i, type = {"tree", "simple-entity", "cliff"}}) do
    if e.valid and (not circle or lib.dist(e.position, centre) <= circle) then e.destroy() end
  end
  if not dry then return end
  local tiles = {}
  for x = math.floor(i.left_top.x), math.ceil(i.right_bottom.x) - 1 do
    for y = math.floor(i.left_top.y), math.ceil(i.right_bottom.y) - 1 do
      if not circle or lib.dist({x = x + 0.5, y = y + 0.5}, centre) <= circle then
        local t = surface.get_tile(x, y)
        if is_water(t.name) then
          tiles[#tiles + 1] = {name = type(dry) == "string" and dry or "grass-2", position = {x, y}}
        end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, true, true) end
end

-- The pumphouse's shaft and engine stand right at the ruin's edge: keep that ground dry
-- (scripts/pumphouse.lua also checks it when it builds).
M.KEEP_DRY = {}
for _, r in pairs(layout.ruins) do
  if r.id == "pumphouse" then
    M.KEEP_DRY[#M.KEEP_DRY + 1] = {left_top = {x = r.x - 10, y = r.y - 10}, right_bottom = {x = r.x + 6, y = r.y + 4}}
  end
end

local RAIL_BB = bbox(layout.old_rail, M.CAUSEWAY_HW + 9)
local CLEAR = M.clear_boxes(layout.ruins, 6)
local DRY = M.clear_boxes(layout.ruins, 0)

-- Memory of which chunks a part of the terrain has shaped (storage.shaped[part]), so ores are
-- never placed twice (acts III and IV; act II keeps its own in storage.act2).
function M.memo(part, area)
  storage.shaped = storage.shaped or {}
  storage.shaped[part] = storage.shaped[part] or {}
  local key = math.floor(area.left_top.x / 32) .. "," .. math.floor(area.left_top.y / 32)
  if storage.shaped[part][key] then return true end
  storage.shaped[part][key] = true
  return false
end

-- Has anything of the player force been built in this area? (characters do not count; on an
-- older save that is the player's own work, so the terrain leaves the chunk alone)
function M.player_built(surface, area)
  for _, e in pairs(surface.find_entities_filtered{area = area, force = "player"}) do
    if e.valid and e.type ~= "character" then return true end
  end
  return false
end

-- Outside the Valley's edges (terrain.lua, T.BOUNDS) the ground is the void, as it was when
-- the map was 4000 x 2500: the game's map is centred on (0, 0) and now reaches further west
-- and north than the Valley does. Returns true when the whole chunk is outside.
function M.void_outside(surface, area)
  local lt, rb = area.left_top, area.right_bottom
  local B = TR.BOUNDS
  if lt.x >= B.x1 and rb.x <= B.x2 and lt.y >= B.y1 and rb.y <= B.y2 then return false end
  local tiles, all = {}, true
  for x = lt.x, rb.x - 1 do
    for y = lt.y, rb.y - 1 do
      if TR.outside(x + 0.5, y + 0.5) then
        tiles[#tiles + 1] = {name = "out-of-map", position = {x, y}}
      else
        all = false
      end
    end
  end
  if #tiles == 0 then return false end
  for _, e in pairs(surface.find_entities_filtered{area = area}) do
    if e.valid and e.type ~= "character" and TR.outside(e.position.x, e.position.y) then e.destroy() end
  end
  surface.set_tiles(tiles, true, true, true)
  return all
end

function M.on_chunk_generated(event)
  local surface = event.surface
  if not (surface and surface.valid and surface.name == lib.SURFACE) then return end
  local area = event.area
  if M.void_outside(surface, area) then return end

  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"resource", "unit-spawner", "turret", "unit"}}) do
    if e.valid then e.destroy() end
  end

  local CAP = lib.CAPSULE
  local cr = layout.capsule.clear_radius
  M.clear_box(surface, area, {left_top = {x = CAP.x - cr, y = CAP.y - cr}, right_bottom = {x = CAP.x + cr, y = CAP.y + cr}}, cr, CAP, true)
  for _, b in pairs(CLEAR) do M.clear_box(surface, area, b) end
  for _, b in pairs(DRY) do M.clear_box(surface, area, b, nil, nil, true) end
  if hits(RAIL_BB, area) then M.lay_line(surface, area, layout.old_rail) end

  for _, r in pairs(layout.resources) do M.place_ore(surface, r, area) end
end

-- Finite ore patch with a natural, lobed outline (scripts/natural.lua); total ~= amount.
-- `area` limits it to one chunk (or nil = whole patch). No ore on water or on the trackbed.
function M.place_ore(surface, r, area)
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
      local amount = N.ore_amount(r, x + 0.5, y + 0.5)
      if amount > 0 then
        local t = surface.get_tile(x, y)
        if not is_water(t.name) and t.name ~= "stone-path" then
          surface.create_entity{name = r.name, position = {x + 0.5, y + 0.5}, amount = amount}
        end
      end
    end
  end
end

-- Rebuild the causeway: every shoal tile on the old line across the strait becomes an
-- embankment with a stone-path trackbed. Returns the line, for the map drawing.
function M.restore_causeway(surface)
  local pts = layout.old_rail
  local b = bbox(pts, M.CAUSEWAY_HW + 1)
  local tiles = {}
  local first, last
  local sb = TR.strait_box(M.CAUSEWAY_HW + 2)
  local x1, x2 = math.max(b.x1, sb.x1), math.min(b.x2, sb.x2)
  b.y1, b.y2 = math.max(b.y1, sb.y1), math.min(b.y2, sb.y2)
  for x = math.floor(x1), math.ceil(x2) do
    for y = math.floor(b.y1), math.ceil(b.y2) do
      local px, py = x + 0.5, y + 0.5
      if TR.in_strait(px, py, 2) then
        local d = lib.dist_line(px, py, pts)
        if d <= M.CAUSEWAY_HW then
          local t = surface.get_tile(x, y)
          if t.name == M.SHOAL or is_water(t.name) or d <= 1.5 then
            tiles[#tiles + 1] = {name = d <= 1.5 and "stone-path" or "dirt-4", position = {x, y}}
            if d <= 1.5 then
              if not first or px < first[1] then first = {px, py} end
              if not last or px > last[1] then last = {px, py} end
            end
          end
        end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, false, true) end
  return {first or TR.CROSSING.a, last or TR.CROSSING.b}
end

-- The pond near the capsule (layout.pond). On an old save it is dug only where the player
-- has built nothing. Returns the number of water tiles set.
function M.make_pond(surface, careful)
  local P = layout.pond
  if not P then return 0 end
  local area = {{P.x - P.rx - 1, P.y - P.ry - 1}, {P.x + P.rx + 1, P.y + P.ry + 1}}
  if careful and surface.count_entities_filtered{area = area, force = "player"} > 0 then return 0 end
  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity"}}) do
    if e.valid then e.destroy() end
  end
  local tiles = {}
  for x = P.x - P.rx, P.x + P.rx do
    for y = P.y - P.ry, P.y + P.ry do
      local dx, dy = (x + 0.5 - P.x) / P.rx, (y + 0.5 - P.y) / P.ry
      local d = dx * dx + dy * dy
      if d <= 1 then tiles[#tiles + 1] = {name = d <= 0.55 and "water" or "water-shallow", position = {x, y}} end
    end
  end
  surface.set_tiles(tiles, true, true, true)
  return #tiles
end

return M
