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

T.BOX = BOX
return T
