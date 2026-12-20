-- Act III terrain on top of the generated ground (terrain.lua): the Saltmouth coast
-- (layout-act3.lua, docs/acto3.md). Slice 7 of docs/prototipo.md: the ground only.
--
--   * clear dry ground under every reserved site (the Company's made ground under the staithe,
--     the quay and Halfway Loop's shore end);
--   * the Ebbwater marsh: wet ground with pools, and its crude oil;
--   * the estuary between Emsbach and Saltmouth: water that takes no landfill and no rail
--     supports (it looks the same), so trains cross only on the viaduct;
--   * the old lines: Emsbach to the viaduct (a shoal across the estuary until the Maestro Pit
--     wakes), the branch to Saint Orrin, the bar out to works-gate (a shoal), and the sunk
--     Thornfell causeway (a shoal).
--
-- Works on new chunks (on_chunk_generated), on the scenario's saved map (mark_shaped) and,
-- once, on the chunks an older save had (prepare, careful: never where the player built).
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local N = require("scripts.natural")
local L = require("layout-act3")

local T = {}
local PART = "act3"

local function as_box(b) return {x1 = b.left_top.x, y1 = b.left_top.y, x2 = b.right_bottom.x, y2 = b.right_bottom.y} end
local BOX = as_box(L.box)
-- the shoals and lines reach a little past the box (the bar to works-gate)
BOX.y1 = math.min(BOX.y1, 630)

local V = L.viaduct
local function in_viaduct(px, py, margin)
  return lib.dist_seg(px, py, V.from.x, V.from.y, V.to.x, V.to.y) <= V.band + (margin or 0)
end
T.in_viaduct = in_viaduct
local function always() return true end
local function never() return false end

local TC = L.thornfell_causeway
T.LINES = {
  {pts = L.old_rail, gap = in_viaduct},
  {pts = L.orrin_branch, gap = never},
  {pts = L.bar, gap = always},
  {pts = {{TC.from.x, TC.from.y}, {TC.to.x, TC.to.y}}, gap = always},
}
for _, l in pairs(T.LINES) do l.bb = mapgen.bbox(l.pts, mapgen.CAUSEWAY_HW + 9) end

-- The marsh: inside the ellipse (ragged by noise) water becomes wet ground, with pools away
-- from the crude oil and outside the wells' ruin; a fringe of shallow water just outside.
local M = L.marsh
local WELLS
for _, s in pairs(L.sites) do if s.id == "ebbwater-wells" then WELLS = s.land end end
local MARSH_BB = {x1 = M.x - M.rx * 1.5, y1 = M.y - M.ry * 1.5, x2 = M.x + M.rx * 1.5, y2 = M.y + M.ry * 1.5}

local function marsh_d(px, py)
  local dx, dy = (px - M.x) / M.rx, (py - M.y) / M.ry
  return math.sqrt(dx * dx + dy * dy) * (1 + 0.22 * N.fbm2(3301, px, py, 30)) + 0.07 * N.fbm2(3303, px, py, 8)
end

local function near_crude(px, py, r)
  for _, o in pairs(L.resources) do
    if math.abs(o.x - px) <= r and math.abs(o.y - py) <= r then return true end
  end
  return false
end

local function shape_marsh(surface, area)
  if not mapgen.hits(MARSH_BB, area) then return end
  local lt, rb = area.left_top, area.right_bottom
  local tiles = {}
  for x = lt.x, rb.x - 1 do
    for y = lt.y, rb.y - 1 do
      local px, py = x + 0.5, y + 0.5
      local d = marsh_d(px, py)
      if d < 1.08 then
        local name = surface.get_tile(x, y).name
        local wet = mapgen.is_water(name)
        local want
        local in_wells = lib.in_box(px, py, WELLS)
        if d < 1 or in_wells then
          local pool = not in_wells and d < 0.95 and not near_crude(px, py, M.keep_dry)
            and N.fbm2(3307, px, py, 8) > 0.3
          if pool then
            want = (N.fbm2(3309, px, py, 5) > 0.2) and M.edge or M.pool
          elseif wet then
            want = M.ground[(N.fbm2(3311, px, py, 6) > 0) and 1 or 2]
          end
        elseif wet and name ~= M.edge then
          want = M.edge
        end
        if want and want ~= name then tiles[#tiles + 1] = {name = want, position = {x, y}} end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, true, true) end
end

-- The estuary: water that takes landfill becomes its look-alike that does not (deep water the
-- Company's sea, water the Company's water, shallow water and mud the shoal), so nothing shows.
local EST = as_box(L.estuary)
local HARD = {water = mapgen.COMPANY_WATER, deepwater = mapgen.SEA, ["water-green"] = mapgen.COMPANY_WATER,
  ["deepwater-green"] = mapgen.SEA, ["water-shallow"] = mapgen.SHOAL, ["water-mud"] = mapgen.SHOAL}
local function shape_estuary(surface, area)
  if not mapgen.hits(EST, area) then return end
  local lt, rb = area.left_top, area.right_bottom
  local tiles = {}
  for x = math.max(lt.x, EST.x1), math.min(rb.x, EST.x2) - 1 do
    for y = math.max(lt.y, EST.y1), math.min(rb.y, EST.y2) - 1 do
      local hard = HARD[surface.get_tile(x, y).name]
      if hard then tiles[#tiles + 1] = {name = hard, position = {x, y}} end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, true, true) end
end

-- A berth the Company dredged: land in it becomes water (and its trees and rocks go).
local function dredge(surface, area, b)
  local x1, y1 = math.max(area.left_top.x, b.left_top.x), math.max(area.left_top.y, b.left_top.y)
  local x2, y2 = math.min(area.right_bottom.x, b.right_bottom.x), math.min(area.right_bottom.y, b.right_bottom.y)
  if x1 >= x2 or y1 >= y2 then return end
  for _, e in pairs(surface.find_entities_filtered{area = {{x1, y1}, {x2, y2}}, type = {"tree", "simple-entity", "cliff"}}) do
    if e.valid then e.destroy() end
  end
  local tiles = {}
  for x = x1, x2 - 1 do
    for y = y1, y2 - 1 do
      if not mapgen.is_water(surface.get_tile(x, y).name) then tiles[#tiles + 1] = {name = "water", position = {x, y}} end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, true, true) end
end

-- One crude oil well where the layout says (on the ground the marsh made dry).
local function place_crude(surface, r, area)
  if not prototypes.entity[r.name] then return end
  if not lib.in_box(r.x, r.y, {left_top = area.left_top, right_bottom = area.right_bottom}) then return end
  local pos = {x = math.floor(r.x) + 0.5, y = math.floor(r.y) + 0.5}
  if surface.count_entities_filtered{position = pos, type = "resource"} > 0 then return end
  surface.create_entity{name = r.name, position = pos, amount = r.amount}
end

function T.apply(surface, area, careful)
  if not mapgen.hits(BOX, area) then return end
  if careful and mapgen.player_built(surface, area) then return end
  if mapgen.memo(PART, area) then return end
  for _, s in pairs(L.sites) do
    if s.land then
      mapgen.clear_box(surface, area, s.land, nil, nil, s.made and "dirt-4" or nil)
    end
  end
  for _, s in pairs(L.sites) do
    if s.water and s.dredge then dredge(surface, area, s.water) end
  end
  shape_marsh(surface, area)
  shape_estuary(surface, area)
  for _, l in pairs(T.LINES) do
    if mapgen.hits(l.bb, area) then
      mapgen.lay_line(surface, area, l.pts, function(px, py) return l.gap(px, py) and "shoal" or false end)
    end
  end
  for _, r in pairs(L.resources) do place_crude(surface, r, area) end
end

function T.on_chunk_generated(event)
  local surface = event.surface
  if not (surface and surface.valid and surface.name == lib.SURFACE) then return end
  T.apply(surface, event.area)
end

-- A map saved with the scenario was shaped when it was made: remember its chunks.
function T.mark_shaped(surface)
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) and mapgen.hits(BOX, chunk.area) then mapgen.memo(PART, chunk.area) end
  end
end

-- An older save: shape the chunks it already has, only where the player built nothing.
function T.prepare(surface)
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) then T.apply(surface, chunk.area, true) end
  end
end

-- The estuary viaduct rebuilt (act3.open, when the Maestro Pit wakes): the shoal under the line
-- becomes an embankment, with a stone trackbed under the track (y = viaduct_rail.y). Returns how
-- many tiles changed.
function T.restore_viaduct(surface)
  local VR = L.viaduct_rail
  local tiles = {}
  for x = V.from.x - 10, V.to.x + 6 do
    for y = VR.y - 6, VR.y + 9 do
      local t = surface.get_tile(x, y)
      local bed = y >= VR.y - 2 and y <= VR.y + 1
      if t.name == mapgen.SHOAL or mapgen.is_water(t.name) then
        tiles[#tiles + 1] = {name = bed and "stone-path" or "dirt-4", position = {x, y}}
      elseif bed and t.name ~= "stone-path" then
        tiles[#tiles + 1] = {name = "stone-path", position = {x, y}}
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, false, true) end
  return #tiles
end

-- The Thornfell causeway rebuilt by the villages' Trust (scripts/act2/works.lua, slice 10,
-- v0.11.2): the shoal along the line becomes an embankment with a stone trackbed under the track
-- (works.lua lays it on y = 1131, a few tiles past each end), and trees and rocks on it go.
-- Returns how many tiles changed.
function T.restore_causeway(surface)
  local y0 = math.floor(TC.from.y / 2) * 2 - 1
  local x1, x2 = math.floor(TC.from.x / 2) * 2 - 8, math.ceil(TC.to.x / 2) * 2 + 8
  local tiles = {}
  for x = x1, x2 do
    for y = y0 - 5, y0 + 5 do
      local t = surface.get_tile(x, y)
      local bed = y >= y0 - 1 and y <= y0
      if t.name == mapgen.SHOAL or mapgen.is_water(t.name) then
        tiles[#tiles + 1] = {name = bed and "stone-path" or "dirt-4", position = {x, y}}
      elseif bed and t.name ~= "stone-path" then
        tiles[#tiles + 1] = {name = "stone-path", position = {x, y}}
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, false, true) end
  for _, e in pairs(surface.find_entities_filtered{area = {{x1, y0 - 2}, {x2 + 1, y0 + 2}}, type = {"tree", "simple-entity", "cliff"}}) do
    if e.valid then e.destroy() end
  end
  -- the wood on the islet between the causeway's end and Thornfell's yard goes too, so the
  -- player's curve down to the halt is not a tree-felling job (apuesta, 18 Dec 2026, Claude)
  for _, d in ipairs(L.villages) do
    if d.id == "thornfell" then
      local area = {{TC.to.x - 6, y0 - 14}, {d.yard.right_bottom.x, d.yard.left_top.y + 2}}
      for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity", "cliff"}}) do
        if e.valid then e.destroy() end
      end
    end
  end
  return #tiles
end

T.BOX = BOX
return T
