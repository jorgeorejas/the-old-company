-- The Old Company · how the Valley's ground is made (shared by the data and control stages).
--
-- Factorio makes the terrain: sea, islands, coasts and cliffs come from our elevation
-- noise expression with a fixed map seed, so every game gets the same map. We only:
--   * anchor land under what is already built (capsule, ruins, villages, ores, old line),
--   * cut a sea strait between act I (Ermita Head) and act II (Cwm Doran),
--   * keep cliffs off the anchors so they never land on a ruin.
-- Absolute tile coordinates, map 4000 x 2500 centred on (0, 0).
local L1 = require("layout")
local L2 = require("layout-act2")

local T = {}

-- The chosen map seed. tools/factorio seeds tries others; change it here once chosen.
T.SEED = 1897

-- Elevation: noise * NOISE + BIAS + ANCHOR * (nearest anchor bump) - STRAIT * (strait profile).
-- Water is anything below 0; deep water (our own, no landfill, no rail supports) below -2.
T.NOISE, T.BIAS, T.ANCHOR = 16, 6, 34
T.INPUT_SCALE = 1 / 320

-- The strait between the acts: a straight, slightly tilted line, x = X0 + TILT * y.
-- STRAIT_DEPTH at the axis, fading to 0 at STRAIT_HALF tiles either side.
T.STRAIT = {x0 = -430, tilt = 0.1, half = 90, depth = 70}

function T.strait_x(y) return T.STRAIT.x0 + T.STRAIT.tilt * y end
-- Is (x, y) inside the strait band (where the old line crosses on a causeway)?
function T.in_strait(x, y, margin)
  return math.abs(x - T.strait_x(y)) <= T.STRAIT.half + (margin or 0)
end

-- Anchors: {x, y, r}. Land is guaranteed near the centre and cliffs stay away.
local A = {}
local function add(x, y, r) A[#A + 1] = {x, y, r} end
local function ruin_r(r) return math.max(110, math.max(r.w, r.h) * 1.1 + 60) end

add(L1.capsule.x, L1.capsule.y, 260)
for _, r in pairs(L1.ruins) do add(r.x, r.y, ruin_r(r)) end
for _, r in pairs(L1.resources) do add(r.x, r.y, r.radius * 2.2 + 50) end
add(L1.halt.x, L1.halt.y, 120)
for _, r in pairs(L2.ruins) do add(r.x, r.y, ruin_r(r)) end
for _, r in pairs(L2.resources) do add(r.x, r.y, r.radius * 2.2 + 50) end
add(L2.village.x, L2.village.y, 180)
add(L2.doran.x, L2.doran.y, L2.doran.radius + 120)

-- The old line: anchors every ~60 tiles so the trackbed stays on land, except in the strait.
local function line_anchors(pts)
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    local n = math.max(1, math.ceil(len / 60))
    for k = 0, n do
      local x, y = a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n
      if not T.in_strait(x, y, 60) then add(x, y, 90) end
    end
  end
end
line_anchors(L1.old_rail)
line_anchors(L2.old_rail)
T.ANCHORS = A

-- Noise expression strings -------------------------------------------------------
local function num(v) return string.format("%.6g", v) end

local function anchor_expr()
  local parts = {}
  for _, a in pairs(A) do
    parts[#parts + 1] = "max(0, 1 - ((x - (" .. num(a[1]) .. "))^2 + (y - (" .. num(a[2]) .. "))^2) / "
      .. num(a[3] * a[3]) .. ")"
  end
  -- nest binary max() so it works whatever the arity limit is
  local e = parts[1]
  for i = 2, #parts do e = "max(" .. e .. ", " .. parts[i] .. ")" end
  return e
end

function T.expressions()
  local S = T.STRAIT
  local strait = "max(0, 1 - abs(x - (" .. num(S.x0) .. " + " .. num(S.tilt) .. " * y)) / " .. num(S.half) .. ")"
  local base = "multioctave_noise{x = x, y = y, persistence = 0.55, seed0 = map_seed, seed1 = 7100, octaves = 6, input_scale = "
    .. num(T.INPUT_SCALE) .. ", output_scale = 1}"
  return {
    {type = "noise-expression", name = "toc_valley_anchor", expression = anchor_expr()},
    {type = "noise-expression", name = "toc_valley_strait", expression = strait},
    {type = "noise-expression", name = "toc_valley_elevation",
      expression = num(T.NOISE) .. " * " .. base .. " + " .. num(T.BIAS)
        .. " + " .. num(T.ANCHOR) .. " * toc_valley_anchor - " .. num(S.depth) .. " * toc_valley_strait"},
    -- cliffs follow the elevation contours, broken into lengths with gaps, never on anchors
    {type = "noise-expression", name = "toc_valley_cliffiness",
      expression = "10 * (quick_multioctave_noise{x = x, y = y, seed0 = map_seed, seed1 = 7300, input_scale = 1/48, "
        .. "output_scale = 1, octaves = 2, octave_output_scale_multiplier = 1, octave_input_scale_multiplier = 1/3} > -0.25)"
        .. " * (toc_valley_anchor < 0.3)"},
  }
end

-- What the control stage writes into the surface's map_gen_settings.
T.PROPERTIES = {
  elevation = "toc_valley_elevation",
  cliff_elevation = "toc_valley_elevation",
  cliffiness = "toc_valley_cliffiness",
}
T.CLIFFS = {elevation_0 = 12, interval = 16, richness = 1}

return T
