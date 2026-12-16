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
T.SEED = 4701609

-- Elevation: max(noise * NOISE + BIAS, (ANCHOR + 100) * raise - 100) - depth * (strait profile).
-- raise is 1 near what is built and fades out along a ragged edge (WOBBLE noise), so the
-- land under the anchors reads as a headland or an islet, not a disc; where the noise is
-- already land it changes nothing. Water is anything below 0; deep water below -2.
T.NOISE, T.BIAS, T.ANCHOR = 40, 2, 10
T.INPUT_SCALE = 1 / 320
T.WOBBLE = {scale = 1 / 70, amount = 0.6}
-- Small-scale detail added to the elevation: the big noise is so smooth that where the sea is
-- shallow over a wide area the shallow/deep edge came out as a straight line.
T.DETAIL = {scale = 1 / 60, amount = 1.5}

-- The strait between the acts: a gently winding line, x = X0 + TILT * y + sum of
-- amp * sin(2 pi y / len + phase). depth at the axis, fading to 0 at half tiles either side
-- (the edge wanders with noise). It is only forced near where the old line crosses (yc):
-- full strength within reach * 0.6 of it, gone beyond reach, so it reads as a sound between
-- two coasts, not a river across the map. Elsewhere the sea is the generator's own; the seed
-- tool rejects seeds where Ermita Head and Cwm Doran still touch.
T.STRAIT = {x0 = -430, tilt = 0.1, half = 110, depth = 80, yc = -230, reach = 520,
  wind = {{amp = 30, len = 900, phase = 0.6}, {amp = 12, len = 300, phase = 2.1}}}

function T.strait_x(y)
  local S = T.STRAIT
  local x = S.x0 + S.tilt * y
  for _, w in pairs(S.wind) do x = x + w.amp * math.sin(2 * math.pi * y / w.len + w.phase) end
  return x
end
-- the most the winding moves the axis off the straight line
T.STRAIT_SWAY = 0
for _, w in pairs(T.STRAIT.wind) do T.STRAIT_SWAY = T.STRAIT_SWAY + w.amp end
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
      if not T.in_strait(x, y, 20) then add(x, y, 90) end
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

-- Two sets of expressions: toc_valley_* use the fixed seed (T.SEED) written into them, so
-- the Valley is the same whatever seed or order its chunks are made in; toc_try_* use the
-- surface's map_seed, for tools/factorio/seeds.py to try other seeds.
local function set(prefix, seed)
  local S = T.STRAIT
  local P0 = prefix
  local axis = num(S.x0) .. " + " .. num(S.tilt) .. " * y"
  for _, w in pairs(S.wind) do
    axis = axis .. " + " .. num(w.amp) .. " * sin(" .. num(2 * math.pi / w.len) .. " * y + " .. num(w.phase) .. ")"
  end
  local function noise(seed1, octaves, scale, persistence)
    return "multioctave_noise{x = x, y = y, persistence = " .. num(persistence) .. ", seed0 = " .. seed .. ", seed1 = "
      .. seed1 .. ", octaves = " .. octaves .. ", input_scale = " .. num(scale) .. ", output_scale = 1}"
  end
  local edge = num(S.half) .. " * (1 + 0.35 * " .. noise(7400, 3, 1 / 90, 0.5) .. ")"
  local along = "clamp((" .. num(S.reach) .. " - abs(y - (" .. num(S.yc) .. "))) / " .. num(S.reach * 0.4) .. ", 0, 1)"
  -- small-scale noise on the profile too (none at the axis, none past the edge), so where the
  -- natural sea is shallow the edge of the deep water is ragged, not a line parallel to the axis
  local raw = "max(0, 1 - abs(x - (" .. axis .. ")) / (" .. edge .. "))"
  local strait = "clamp(" .. P0 .. "_strait_raw * (1 + 0.8 * (1 - " .. P0 .. "_strait_raw) * "
    .. noise(7500, 2, 1 / 40, 0.5) .. "), 0, 1) * " .. along
  local wobble = noise(7200, 3, T.WOBBLE.scale, 0.5)
  local base = noise(7100, 6, T.INPUT_SCALE, 0.55)
  local P = prefix
  return {
    {type = "noise-expression", name = P .. "_anchor", expression = anchor_expr()},
    {type = "noise-expression", name = P .. "_strait_raw", expression = raw},
    {type = "noise-expression", name = P .. "_strait", expression = strait},
    {type = "noise-expression", name = P .. "_raise",
      expression = "clamp(2.5 * " .. P .. "_anchor - 0.2 + " .. num(T.WOBBLE.amount) .. " * " .. wobble .. ", 0, 1)"},
    {type = "noise-expression", name = P .. "_elevation",
      expression = "max(" .. num(T.NOISE) .. " * " .. base .. " + " .. num(T.BIAS) .. " + " .. num(T.DETAIL.amount)
        .. " * " .. noise(7600, 3, T.DETAIL.scale, 0.5) .. ", "
        .. num(T.ANCHOR + 100) .. " * " .. P .. "_raise - 100) - " .. num(S.depth) .. " * " .. P .. "_strait"},
    -- cliffs follow the elevation contours, broken into lengths with gaps, never on anchors
    {type = "noise-expression", name = P .. "_cliffiness",
      expression = "10 * (quick_multioctave_noise{x = x, y = y, seed0 = " .. seed .. ", seed1 = 7300, input_scale = 1/48, "
        .. "output_scale = 1, octaves = 2, octave_output_scale_multiplier = 1, octave_input_scale_multiplier = 1/3} > -0.25)"
        .. " * (" .. P .. "_anchor < 0.3)"},
  }
end

function T.expressions()
  local out = set("toc_valley", tostring(T.SEED))
  for _, e in pairs(set("toc_try", "map_seed")) do out[#out + 1] = e end
  return out
end

-- What the control stage writes into the surface's map_gen_settings.
T.PROPERTIES = {
  elevation = "toc_valley_elevation",
  cliff_elevation = "toc_valley_elevation",
  cliffiness = "toc_valley_cliffiness",
}
T.TRY_PROPERTIES = {
  elevation = "toc_try_elevation",
  cliff_elevation = "toc_try_elevation",
  cliffiness = "toc_try_cliffiness",
}
T.CLIFFS = {elevation_0 = 12, interval = 16, richness = 1}

return T
