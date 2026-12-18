-- The Old Company · how the Valley's ground is made (shared by the data and control stages).
--
-- The ground is plain Nauvis, the way Story Missions does it: the game's own elevation, water
-- and cliffs, with a fixed seed and water setting so every game gets the same map. Nothing is
-- forced under the ruins: the layout (layout.lua, layout-act2.lua) was moved onto this map
-- with tools/factorio/nauvis_seeds.py, which checks that everything built stands on land and
-- that the old line crosses one arm of the sea between Ermita Head and the island of Cwm Doran.
-- Absolute tile coordinates, centred on (0, 0); the Valley's edges are T.BOUNDS.
local L1 = require("layout")

local T = {}

-- The chosen map (Jorge, 16 Dec 2026: candidate 1 of art/screens/nauvis/).
T.SEED = 8960000
T.WATER = {size = 2, frequency = 0.5}
-- Nauvis keeps land and a small lake around the starting point, so it is part of the map:
-- it stays where the map was chosen, whatever moves in the layout.
T.START = {x = -1350, y = -630}

-- The Valley's edges. Acts I and II fitted in 4000 x 2500 centred on (0, 0); the coast of
-- acts III and IV (Saltmouth and Number One Works) goes east to x 2760 and Thornfell south to
-- y 1240. The game's map is always centred on (0, 0), so it is made wide and tall enough for
-- the east and the south, and the mod turns the ground outside these edges into the void
-- (scripts/mapgen.lua), so the west and north edges stay where they were
-- (apuesta, 18 Dec 2026, Claude, slice 7 of docs/prototipo.md).
T.BOUNDS = {x1 = -2000, y1 = -1250, x2 = 2880, y2 = 1350}
T.MAP_SIZE = {width = 2 * math.max(-T.BOUNDS.x1, T.BOUNDS.x2), height = 2 * math.max(-T.BOUNDS.y1, T.BOUNDS.y2)}

-- Is (x, y) outside the Valley's edges?
function T.outside(x, y)
  local B = T.BOUNDS
  return x < B.x1 or x >= B.x2 or y < B.y1 or y >= B.y2
end

-- The strait: the stretch of the old line between where it meets water on the Ermita side and
-- where it leaves it on the Doran side (measured on this map). Within BAND tiles of that
-- stretch (and REACH past each end along it) the line is the broken causeway: a shoal you can
-- wade, until the incline wakes and it is rebuilt. Elsewhere water under the line is an
-- embankment.
local C = L1.causeway
T.CROSSING = {a = {C.from.x, C.from.y}, b = {C.to.x, C.to.y}, band = 40, reach = 24}

local function seg_dist(x, y, a, b, reach)
  local dx, dy = b[1] - a[1], b[2] - a[2]
  local len = math.sqrt(dx * dx + dy * dy)
  local ux, uy = dx / len, dy / len
  local t = (x - a[1]) * ux + (y - a[2]) * uy
  t = math.max(-reach, math.min(len + reach, t))
  local px, py = a[1] + ux * t, a[2] + uy * t
  return math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
end

-- Is (x, y) inside the strait band (where the old line crosses on the causeway)?
function T.in_strait(x, y, margin)
  local S = T.CROSSING
  return seg_dist(x, y, S.a, S.b, S.reach) <= S.band + (margin or 0)
end

-- The box that holds the whole band, for scans.
function T.strait_box(margin)
  local S = T.CROSSING
  local m = S.band + S.reach + (margin or 0)
  return {x1 = math.min(S.a[1], S.b[1]) - m, y1 = math.min(S.a[2], S.b[2]) - m,
    x2 = math.max(S.a[1], S.b[1]) + m, y2 = math.max(S.a[2], S.b[2]) + m}
end

return T
