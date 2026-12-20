-- The Old Company · signal ruin 1 · Hollow Cross Junction (shape of the Hitchin Flyover)
--
-- Read by geo.hollow_cross_spec. Everything is relative to the ruin's origin.
-- Every piece below was found by connecting it in the game (Factorio 2.1.25):
-- docs/rail-geometry-2.1.md.
--
--            N exit (both main tracks)
--              |   |
--    SB x=-3   |   |  NB x=1
--              |   |\______ return branch, ground, y=-15, from the east
--              |   |   <- the junction: return joins NB at grade (y -29..-23)
--          ___/|   |
--  branch | x=-7   |
--   ramp up y -30..-14
--          \__ bridge over SB and NB (elevated, y -13..1)
--              |   |  \___ elevated east, ramp down x 16..32, ground y=1 east
--              |   |
--            S entry/exit
--
-- Right-hand running: southbound on the west track (x=-3), northbound on the
-- east track (x=1), 4 tiles apart. The outbound branch leaves the southbound
-- track at y=-61, moves 4 tiles west, climbs a ramp and turns east over both
-- main tracks. The return branch comes in from the east at ground level and
-- joins the northbound track at grade. Outbound and return never touch.
-- Without elevated rails (no Space Age) the branch stays on the ground: see below.
local N, E, S, W = 0, 4, 8, 12

-- The layout is chosen when the ruin is built: with elevated rails (the elevated-rails mod,
-- which Space Age brings) the branch climbs over the northbound track; without them there is no
-- rail-ramp and no elevated rail, so the branch stays on the ground and runs south on its own
-- track, 4 tiles west of the southbound main (apuesta, 20 Dec 2026, Claude: docs/ruinas-senales.md).
-- The puzzle is the same in both: the branch has nothing to meet, the Company's two signals on
-- it are useless, and the junction where the return branch joins the northbound main is the
-- danger. Same levers, trains, timetable and solution signals.
local function has_elevated()
  local ok, p = pcall(function() return prototypes.entity["rail-ramp"] end)
  if ok then return p ~= nil end
  local mods = script and script.active_mods
  return mods ~= nil and mods["elevated-rails"] ~= nil
end

-- Both layouts can be made: a ruin keeps the one it was built with (geo.hollow_cross_spec,
-- spec.use), so a game started without Space Age and loaded with it keeps its ground track.
local function make(elevated)
local L = {}
L.elevated = elevated
L.layout = elevated and "elevated" or "ground"

-- Lever area: the bridge (or, on the ground, that stretch of the branch) and the junction, tight.
L.area = {{-12, -50}, {24, 6}}
L.box = {x = -22, y = -30}

local rails = {}
local function add(name, x, y, dir) rails[#rails + 1] = {name, x, y, dir} end

-- the two main tracks
for y = -149, 149, 2 do
  add("straight-rail", -3, y, N)
  add("straight-rail", 1, y, N)
end
-- outbound branch: S-bend off the southbound track (switch at -3,-61) to x=-7
add("curved-rail-a", -3, -58, 10)
add("half-diagonal-rail", -5, -53, 2)
add("curved-rail-a", -7, -48, 2)
if L.elevated then
  for y = -45, -31, 2 do add("straight-rail", -7, y, N) end
  -- the ramp up (ground end y=-30, top y=-14) and the bridge
  add("rail-ramp", -7, -22, S)
  add("elevated-straight-rail", -7, -13, N)
  add("elevated-curved-rail-a", -7, -10, 8)
  add("elevated-curved-rail-b", -5, -5, 8)
  add("elevated-curved-rail-b", -1, -1, 14)
  add("elevated-curved-rail-a", 4, 1, 14)
  for x = 7, 15, 2 do add("elevated-straight-rail", x, 1, E) end
  -- the ramp down (top x=16, ground x=32) and away east
  add("rail-ramp", 24, 1, W)
  for x = 33, 149, 2 do add("straight-rail", x, 1, E) end
else
  -- on the ground: straight on south beside the southbound main, to the south end
  for y = -45, 149, 2 do add("straight-rail", -7, y, N) end
end
-- return branch: from the east on y=-15, turning north into the northbound
-- track (the curve's last piece joins straight-rail 1,-29: the junction)
for x = 15, 149, 2 do add("straight-rail", x, -15, E) end
add("curved-rail-a", 12, -15, 14)
add("curved-rail-b", 7, -17, 14)
add("curved-rail-b", 3, -21, 8)
add("curved-rail-a", 1, -26, 8)
L.rails = rails

-- The Company's two rusty signals, both on the bridge: one on the climb
-- (southbound), one on the elevated stretch east (eastbound). Useless.
-- A fifth field "elevated" puts a signal on the elevated rails.
-- On the ground, both on the branch beside the southbound main.
L.company_signals = L.elevated and {
  {"rail-signal", -8.5, -12.5, N, "elevated"},
  {"rail-signal", 12.5, 2.5, W, "elevated"},
} or {
  {"rail-signal", -8.5, -12.5, N},
  {"rail-signal", -8.5, 2.5, N},
}

-- Ghost routes. Spawns sit well inside the line ends so a 3-car train fits.
L.routes = {
  sb_main = {spawn = {x = -3, y = -125}, dir = S, wagons = 2, path = {{x = -3, y = 135}}},
  sb_branch = {spawn = {x = -3, y = -125}, dir = S, wagons = 2,
    path = {L.elevated and {x = 135, y = 1} or {x = -7, y = 135}}},
  ret = {spawn = {x = 125, y = -15}, dir = W, wagons = 2, path = {{x = 1, y = -135}}},
  nb_main = {spawn = {x = 1, y = 125}, dir = N, wagons = 2, path = {{x = 1, y = -135}}},
}

-- 12 trains in about 3 minutes. Each "ret" leaves with an "nb_main" timed so
-- that both reach the junction together.
L.timetable = {
  {0, "nb_main"}, {0, "ret"}, {6, "sb_branch"},
  {30, "sb_main"}, {45, "nb_main"}, {45, "ret"},
  {80, "sb_branch"}, {100, "nb_main"}, {100, "ret"},
  {130, "sb_main"}, {160, "sb_branch"}, {175, "nb_main"},
}

-- What the player does: take both bridge signals down (2 levers back), then
-- protect the junction: northbound main before it, return branch before it,
-- and an exit signal on the northbound main after it.
L.solution = {
  remove = {},
  add = {
    {name = "rail-signal", x = 2.5, y = -13.5, dir = S},   -- northbound main, before the junction
    {name = "rail-signal", x = 19.5, y = -16.5, dir = E},  -- return branch, before the junction
    {name = "rail-signal", x = 2.5, y = -45.5, dir = S},   -- northbound main, after the junction
  },
}
for _, c in ipairs(L.company_signals) do
  L.solution.remove[#L.solution.remove + 1] = {name = c[1], x = c[2], y = c[3], dir = c[4]}
end

-- Named places, for the signal box's account of a failed test (engine.lua, place_words):
-- {x, y, key}; the words are toc-sig-place.hollow-cross-<key>. The nearest one is used.
L.places = {
  {1, -26, "junction"},
  {-4, -58, "switch"},
  {-1, -120, "north"},
  {-1, 120, "south"},
  {70, -7, "east"},
}
if L.elevated then
  L.places[#L.places + 1] = {-1, 0, "bridge"}
  L.places[#L.places + 1] = {-7, -22, "ramp"}
else
  -- the branch on the ground, and the two main lines beside it. The branch is only 4 tiles from
  -- the southbound main and 8 from the northbound, so every track gets its own points, every
  -- 4 tiles, on the track itself: the nearest place to a train is then on the track it is on.
  -- North of the junction both mains (and the return branch's last stretch) are the junction's;
  -- past y=100 the south end's.
  local function along(key, x, y1, y2)
    for y = y1, y2, 4 do L.places[#L.places + 1] = {x, y, key} end
  end
  along("branch", -7, -44, 100)
  along("mains", -3, -18, 100)
  along("mains", 1, -14, 100)
  along("junction", 1, -50, -30)
  along("junction", -3, -42, -26)
  for x = 8, 26, 6 do L.places[#L.places + 1] = {x, -15, "junction"} end
  L.places[#L.places + 1] = {-3, -50, "switch"}
  -- the train for the branch, as the ruin labels it, and Morwen's 20-minute hint
  L.route_keys = {sb_branch = "sb_branch_ground"}
  L.hint20 = "m19g"
end

-- The clue: a wagon on its side beside the junction.
L.clue = {x = 10, y = -34}

-- The reward: the main line north, restored.
local reward = {}
for y = -229, -151, 2 do
  reward[#reward + 1] = {"straight-rail", -3, y, N}
  reward[#reward + 1] = {"straight-rail", 1, y, N}
end
L.reward_rails = reward
L.reward_label = {x = 10, y = -190}
return L
end

local M = make(has_elevated())
M.make = make
return M
