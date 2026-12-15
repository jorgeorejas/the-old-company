-- Natural shapes for the hand-made terrain: rivers that meander and change width,
-- ragged banks, slopes that wander, and ore patches with lobes instead of circles.
-- Everything here is a pure function of map position (fixed seeds, no math.random),
-- so chunks join without seams and every peer of a multiplayer game gets the same map.
local lib = require("scripts.lib")

local N = {}

-- Noise -------------------------------------------------------------------------

-- Integer hash -> [-1, 1]. Exact integer arithmetic in doubles (Park-Miller steps),
-- no bit operators (Factorio runs Lua 5.2) and no trig, so it is the same on every machine.
local function hash(seed, i, j)
  local h = (i * 73856093 + (j or 0) * 19349663 + seed * 83492791) % 2147483647
  h = (h * 16807 + 1) % 2147483647
  h = (h * 16807) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 1073741823.5 - 1
end

local function fade(t) return t * t * (3 - 2 * t) end

-- 1D value noise, smooth, about [-1, 1]
function N.noise1(seed, t)
  local i = math.floor(t)
  local f = fade(t - i)
  local a, b = hash(seed, i), hash(seed, i + 1)
  return a + (b - a) * f
end

-- 2D value noise, smooth, about [-1, 1]
function N.noise2(seed, x, y)
  local i, j = math.floor(x), math.floor(y)
  local fx, fy = fade(x - i), fade(y - j)
  local a, b = hash(seed, i, j), hash(seed, i + 1, j)
  local c, d = hash(seed, i, j + 1), hash(seed, i + 1, j + 1)
  local top = a + (b - a) * fx
  local bot = c + (d - c) * fx
  return top + (bot - top) * fy
end

-- a few octaves of noise1; `scale` is the main wavelength in tiles
function N.fbm1(seed, t, scale)
  return 0.65 * N.noise1(seed, t / scale) + 0.25 * N.noise1(seed + 7, t * 2.7 / scale)
    + 0.10 * N.noise1(seed + 13, t * 7.3 / scale)
end

function N.fbm2(seed, x, y, scale)
  return 0.7 * N.noise2(seed, x / scale, y / scale) + 0.3 * N.noise2(seed + 5, x * 2.9 / scale, y * 2.9 / scale)
end

local function smoothstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return fade(t)
end

-- Curves ------------------------------------------------------------------------
-- A curve is the hand-drawn polyline, resampled every `step` tiles and pushed sideways
-- by noise (the meander), with a half-width at every vertex. Near `anchors` (bridges,
-- fords, the gorge, the ends that join another act) the meander fades to nothing so
-- those places stay exactly where the layout puts them.

--[[ opts:
  seed, step (4), amp (tiles of meander), wavelength (tiles),
  width (full width), width_var (0..1), min_width,
  anchors = {{x, y, r}} (r = distance over which the meander fades back),
  pin_ends (true)
]]
-- Round off the corners of a hand-drawn polyline (Chaikin), keeping its two ends.
function N.smooth(points, rounds)
  local pts = points
  for _ = 1, rounds or 2 do
    local out = {pts[1]}
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      out[#out + 1] = {0.75 * a[1] + 0.25 * b[1], 0.75 * a[2] + 0.25 * b[2]}
      out[#out + 1] = {0.25 * a[1] + 0.75 * b[1], 0.25 * a[2] + 0.75 * b[2]}
    end
    out[#out + 1] = pts[#pts]
    pts = out
  end
  return pts
end

function N.curve(points, opts)
  if opts.smooth then points = N.smooth(points, opts.smooth) end
  local step = opts.step or 4
  local seed = opts.seed or 1
  local anchors = opts.anchors or {}
  local out = {}
  local s = 0
  local total = 0
  for i = 1, #points - 1 do
    total = total + lib.dist(points[i], points[i + 1])
  end
  for i = 1, #points - 1 do
    local a, b = points[i], points[i + 1]
    local len = lib.dist(a, b)
    local n = math.max(1, math.ceil(len / step))
    local nx, ny = -(b[2] - a[2]) / len, (b[1] - a[1]) / len
    local last = (i == #points - 1) and n or n - 1
    for k = 0, last do
      local t = k / n
      local x, y = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
      local d = s + len * t
      local w = 1
      if opts.pin_ends ~= false then
        w = math.min(w, smoothstep(0, 60, d), smoothstep(0, 60, total - d))
      end
      for _, an in pairs(anchors) do
        local da = math.sqrt((x - an[1]) ^ 2 + (y - an[2]) ^ 2)
        w = math.min(w, smoothstep(an[3] * 0.25, an[3], da))
      end
      local off = (opts.amp or 0) * w * 1.5 * N.fbm1(seed, d, opts.wavelength or 200)
      local hw = (opts.width or 8) / 2 * (1 + (opts.width_var or 0) * w * N.fbm1(seed + 101, d, (opts.wavelength or 200) * 0.6))
      hw = math.max(hw, (opts.min_width or 0) / 2)
      out[#out + 1] = {x, y, hw, nx, ny, off}
    end
    s = s + len
  end
  -- `avoid(x, y, hw)` says a point is too close to something that must stay dry (the old
  -- line, a ruin). Find how much of the meander each point can keep, then spread the
  -- cut along the river so it bends away smoothly instead of kinking.
  local keep = {}
  for i, p in ipairs(out) do
    local f = 1
    if opts.avoid then
      while f > 0.02 and opts.avoid(p[1] + p[4] * p[6] * f, p[2] + p[5] * p[6] * f, p[3]) do f = f * 0.7 end
      if f <= 0.02 then f = 0 end
    end
    keep[i] = f
  end
  local R = 12
  local lo = {}
  for i = 1, #out do
    local m = 1
    for j = math.max(1, i - R), math.min(#out, i + R) do if keep[j] < m then m = keep[j] end end
    lo[i] = m
  end
  for i, p in ipairs(out) do
    local sum, n = 0, 0
    for j = math.max(1, i - R), math.min(#out, i + R) do sum = sum + lo[j]; n = n + 1 end
    local off = p[6] * math.min(keep[i], sum / n)
    out[i] = {p[1] + p[4] * off, p[2] + p[5] * off, p[3]}
  end
  local c = {pts = out, max_hw = 0}
  for _, p in pairs(out) do if p[3] > c.max_hw then c.max_hw = p[3] end end
  return c
end

-- The segments of a curve that can reach `area` (plus margin), so a chunk only tests a few.
function N.near(c, area, margin)
  local m = c.max_hw + (margin or 0)
  local x1, y1 = area.left_top.x - m, area.left_top.y - m
  local x2, y2 = area.right_bottom.x + m, area.right_bottom.y + m
  local segs = {}
  local p = c.pts
  for i = 1, #p - 1 do
    local a, b = p[i], p[i + 1]
    if math.max(a[1], b[1]) >= x1 and math.min(a[1], b[1]) <= x2
      and math.max(a[2], b[2]) >= y1 and math.min(a[2], b[2]) <= y2 then
      segs[#segs + 1] = i
    end
  end
  return segs
end

-- Distance from (px, py) to the curve's centre line and the half-width there.
-- `segs` from N.near (nil = all). Returns math.huge, 0 when no segment is near.
function N.query(c, px, py, segs)
  local best, hw = math.huge, 0
  local p = c.pts
  local function test(i)
    local a, b = p[i], p[i + 1]
    local dx, dy = b[1] - a[1], b[2] - a[2]
    local l2 = dx * dx + dy * dy
    local t = 0
    if l2 > 0 then t = ((px - a[1]) * dx + (py - a[2]) * dy) / l2 end
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local cx, cy = a[1] + t * dx, a[2] + t * dy
    local d = math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2)
    if d < best then best = d; hw = a[3] + (b[3] - a[3]) * t end
  end
  if segs then
    for _, i in pairs(segs) do test(i) end
  else
    for i = 1, #p - 1 do test(i) end
  end
  return best, hw
end

-- How far past the edge the ragged bank of shallow water reaches here (0..~2.5 tiles).
function N.bank(seed, px, py)
  local v = N.fbm2(seed, px, py, 9)
  if v < -0.1 then return 0 end
  return 0.8 + 1.8 * (v + 0.1)
end

-- Ore patches ---------------------------------------------------------------------
-- A lobed blob instead of a disc: the edge radius changes with the angle, the field
-- inside is patchy, and the total stays close to the layout's amount.

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

local function ore_seed(r)
  return math.floor(r.x * 3 + r.y * 7) % 9973 + 11
end

-- weight of one tile in the patch (0 = outside)
function N.ore_weight(r, px, py)
  local dx, dy = px - r.x, py - r.y
  local d = math.sqrt(dx * dx + dy * dy)
  if d > r.radius * 1.45 then return 0 end
  local seed = ore_seed(r)
  local ang = atan2(dy, dx)
  -- angle noise on a circle: sample 2D noise around the ring so it wraps cleanly
  local ring = N.noise2(seed, 1.6 * math.cos(ang) + 10, 1.6 * math.sin(ang) + 10)
  local edge = r.radius * (1 + 0.38 * ring) * (1 + 0.12 * N.fbm2(seed + 3, px, py, 11))
  local t = d / edge
  if t >= 1 then return 0 end
  local rich = 0.75 + 0.45 * N.fbm2(seed + 9, px, py, 14)
  return (1 - t) * rich
end

local SUMS = {}
local function ore_sum(r)
  local key = r.name .. ":" .. r.x .. ":" .. r.y
  if SUMS[key] then return SUMS[key] end
  local sum = 0
  local R = math.ceil(r.radius * 1.45)
  for x = math.floor(r.x - R), math.floor(r.x + R) do
    for y = math.floor(r.y - R), math.floor(r.y + R) do
      sum = sum + N.ore_weight(r, x + 0.5, y + 0.5)
    end
  end
  SUMS[key] = sum
  return sum
end

-- amount for one tile, 0 = no ore there
function N.ore_amount(r, px, py)
  local w = N.ore_weight(r, px, py)
  if w <= 0 then return 0 end
  return math.max(20, math.floor(r.amount * w / ore_sum(r)))
end

function N.ore_reach(r)
  return math.ceil(r.radius * 1.45)
end

return N
