-- The Old Company · the four signal ruins (closed design, 15 Dec 2026)
--
-- Coordinates are relative to each ruin's origin. Straight rails sit on odd
-- coordinates (2x2 pieces); see scripts/signals/geo.lua for the measured
-- Factorio 2.1 geometry (signals, curves, ramps).
local geo = require("scripts.signals.geo")
local D = defines.direction

local M = {}

local SEC = 60

---------------------------------------------------------------------------
-- 1. Hollow Cross Junction (shape of the Hitchin Flyover)
-- A branch leaves the southbound main, climbs over the northbound track on a
-- bridge and runs off east; the return branch joins the northbound track at
-- grade. The bridge needs no signals: the Company put its two rusty signals
-- there and left the junction underneath unprotected. 3 levers: take the two
-- old ones down, protect both entries of the junction and its exit.
-- 12 ghost trains in about 3 minutes; no collision, nobody waits over 1 min.
---------------------------------------------------------------------------
M.hollow_cross = geo.hollow_cross_spec{
  id = "hollow-cross",
  levers = 3,
  limit_s = 60,
  jam_s = 90,
  msgs = {hint20 = "m19", wake = "m20"},
  reward_tech = "elevated-rail",
}
-- In the Valley (act II, east of Cwm Doran) the north stretch is not laid yet:
-- same ruin, without the reward rails beyond the act II ground.
M.hollow_cross_valley = geo.hollow_cross_spec{
  id = "hollow-cross",
  levers = 3,
  limit_s = 60,
  jam_s = 90,
  msgs = {hint20 = "m19", wake = "m20"},
  reward_tech = "elevated-rail",
  reward_rails = false,
}

---------------------------------------------------------------------------
-- 2. Tallyman's Crossing (shape of Newark flat crossing)
-- The through line (north-south) crosses the weighbridge line (west-east) at
-- grade; coal trains stop ~25 s on the weighbridge, in pairs. The Company's 3
-- plain signals are in the right places (3/3 levers): the one before the
-- crossing on the weighbridge line must become a chain signal, or the second
-- coal train stops with its tail across the through line.
-- Wakes when the through line never waits over 15 s and nothing collides.
--
-- In the Valley since 0.9.10 (apuesta, 18 Dec 2026, Claude, docs/records-impl.md):
-- Emsbach, origin (1520, 900). Emsbach's land runs from y ~846 to ~1033 under the
-- through line, so the line starts at -79 (y 821), on an embankment over the shallow
-- inlet, short of the deep sea (the closed design had -99, read off a 4-tiles-a-pixel
-- view). Only the `dry` corridors under the track are dried and cleared, and only
-- signals inside them take levers: Marrow Bank (act III) and the player's own
-- signals in the ruin's box stay safe. The reward is the short stretch south to
-- the shore (decided), and both lines become the player's track.
---------------------------------------------------------------------------
do
  local X = 1           -- through line (southbound)
  local Y = 1           -- weighbridge line (eastbound)
  local WEIGH_X = 45
  local NORTH = -79     -- first rail of the through line
  M.tallymans_valley = {
    id = "tallymans-crossing",
    levers = 3,
    area = {{-135, -105}, {105, 125}},
    -- relative boxes: the through line and its reward stretch, the weighbridge line
    dry = {{{X - 4, NORTH - 2}, {X + 4, 123}}, {{-131, Y - 4}, {103, Y + 4}}},
    box = {x = -20, y = -22},
    limit_s = nil,      -- coal trains may queue
    jam_s = 150,
    msgs = {wake = "xS2"},
    -- stuck hints (apuesta, 17 Dec 2026, Claude, records-impl.md): after the player found it, or
    -- after Hollow Cross woke if they have not found it yet, and only with signals researched.
    -- 10 and 20 minutes, like every stuck hint since 0.9.6 (apuesta, 18 Dec 2026, Claude; the
    -- plan had 20 and 40, from before the blind playtests moved them)
    hints = {{id = "xT1", min = 10}, {id = "xT2", min = 20}},
    hints_after = "hollow-cross",
    hints_tech = "automated-rail-transportation",
    -- what the box admits on hover, and the research that gives each signal
    admits = {{name = "rail-signal", tech = "automated-rail-transportation"},
      {name = "rail-chain-signal", tech = "automated-rail-transportation"}},
    places = {{X, Y, "crossing"}, {WEIGH_X, Y, "weighbridge"}, {X, -60, "north"}, {-70, Y, "west"},
      {X, 70, "south"}, {90, Y, "east"}},
    build = function(ctx)
      geo.line_ns(ctx, X, NORTH, 101)
      geo.line_ew(ctx, Y, -129, 101)
      geo.signal(ctx, "rail-signal", X, -9, "south")   -- through entry
      geo.signal(ctx, "rail-signal", -9, Y, "east")    -- weighbridge entry (the one to change)
      geo.signal(ctx, "rail-signal", 9, Y, "east")     -- weighbridge exit
      -- fixed block signals on both approaches (no lever): trains queue there
      -- instead of running into the one in front
      geo.fixed_signal(ctx, "rail-signal", X, -49, "south")
      geo.fixed_signal(ctx, "rail-signal", -49, Y, "east")
      ctx.label({"toc-sig.weighbridge"}, WEIGH_X - 6, Y - 4, 1.4)
      for i = -1, 1 do ctx.make("stone-wall", WEIGH_X - 6 + i * 4, Y - 2.5, nil) end
    end,
    clue = function(ctx)
      -- the coal train that froze across the crossing, drawn as a faded ghost
      for i = 0, 3 do
        ctx.sprite("item/" .. (i == 0 and "locomotive" or "cargo-wagon"), X + 4 - i * 6, Y, 2.4, 0.25,
          {0.55, 0.68, 0.78, 0.35})
      end
      ctx.label({"toc-sig.clue-frozen"}, X - 6, Y + 5, 1.2, {0.7, 0.8, 0.9, 0.8})
    end,
    reward = function(ctx)
      -- the stretch south to the shore, with stone blocks for a buffer
      geo.line_ns(ctx, X, 103, 119)
      for dx = -1, 1 do ctx.make("stone-wall", X + dx + 0.5, 121.5, nil) end
      ctx.label({"toc-sig.restored"}, X + 6, 112, 1.4, {0.6, 0.95, 0.6})
      ctx.label({"toc-sig.to-coast"}, 97, Y - 4, 1.4, {0.6, 0.95, 0.6})
      -- both lines are the player's now: their rails and the fixed signals can be taken up
      ctx.hand_over()
    end,
    routes = {
      through = {spawn = {x = X, y = -55}, dir = D.south, wagons = 2, limit_s = 15,
        path = {{x = X, y = 95}}},
      coal = {spawn = {x = -100, y = Y}, dir = D.east, wagons = 3, limit_s = nil,
        path = {{x = WEIGH_X, y = Y, wait = 25 * SEC}, {x = 95, y = Y}}},
    },
    timetable = {
      {0, "coal"}, {3, "coal"}, {10, "through"}, {28, "through"},
      {50, "coal"}, {53, "coal"}, {60, "through"}, {78, "through"},
      {100, "coal"}, {103, "coal"}, {110, "through"}, {130, "through"},
    },
    solution = {
      remove = {geo.signal_at("rail-signal", -9, Y, "east")},
      add = {geo.signal_at("rail-chain-signal", -9, Y, "east")},
    },
  }
end

---------------------------------------------------------------------------
-- 3. Longwall Crossing: crossing + coal loader, 8-wagon trains (my bet)
-- The Company kept "chain in, rail out", but the block after the exit signal
-- only holds 3 wagons before the signal in front of the loader. 4 levers.
-- Fix: take away the signal before the loader (or move it after the loader).
-- Clue: the last Longwall train, too long for that block, on a dead siding.
---------------------------------------------------------------------------
do
  local X = 1
  local Y = 1
  local LOAD_X = 115
  M.longwall_crossing = {
    id = "longwall-crossing",
    levers = 4,
    area = {{-235, -105}, {190, 105}},
    box = {x = -24, y = -22},
    jam_s = 150,
    msgs = {wake = "xS3"},
    places = {{X, Y, "crossing"}, {LOAD_X, Y, "loader"}, {30, Y, "block"}, {X, -70, "north"},
      {-110, Y, "west"}, {X, 70, "south"}, {170, Y, "east"}},
    build = function(ctx)
      geo.line_ns(ctx, X, -99, 101)
      geo.line_ew(ctx, Y, -229, 181)
      geo.signal(ctx, "rail-chain-signal", -9, Y, "east")  -- chain in
      geo.signal(ctx, "rail-signal", X, -9, "south")       -- through entry
      geo.signal(ctx, "rail-signal", 9, Y, "east")         -- rail out
      geo.signal(ctx, "rail-signal", 35, Y, "east")        -- before the loader: the trap
      -- fixed block signals on both approaches (no lever): trains queue there
      geo.fixed_signal(ctx, "rail-signal", X, -49, "south")
      geo.fixed_signal(ctx, "rail-signal", -89, Y, "east")
      ctx.label({"toc-sig.loader"}, LOAD_X - 30, Y - 4, 1.4)
    end,
    clue = function(ctx)
      -- a dead siding west of the through line (it must not cross it)
      geo.line_ew(ctx, Y - 14, -121, -41)
      ctx.dead_train(-45, Y - 14, D.east, 8)
      ctx.label({"toc-sig.clue-dead-train"}, -80, Y - 18, 1.2, {0.8, 0.7, 0.6, 0.85})
    end,
    reward = function(ctx)
      geo.line_ns(ctx, X, -181, -101)
      ctx.label({"toc-sig.restored"}, X + 6, -150, 1.4, {0.6, 0.95, 0.6})
    end,
    routes = {
      through = {spawn = {x = X, y = -75}, dir = D.south, wagons = 2, limit_s = 20,
        path = {{x = X, y = 95}}},
      coal = {spawn = {x = -150, y = Y}, dir = D.east, wagons = 8, limit_s = nil,
        path = {{x = LOAD_X, y = Y, wait = 25 * SEC}, {x = 175, y = Y}}},
    },
    timetable = {
      {0, "coal"}, {4, "coal"}, {12, "through"}, {30, "through"},
      {55, "coal"}, {59, "coal"}, {68, "through"}, {86, "through"},
      {110, "coal"}, {114, "coal"}, {124, "through"}, {142, "through"},
    },
    solution = {
      remove = {geo.signal_at("rail-signal", 35, Y, "east")},
      add = {},
    },
  }
end

---------------------------------------------------------------------------
-- 4. Halfway Loop: single track with a passing loop (my bet)
-- The Company split the single track in the middle with a signal each way and
-- left the loop entries bare, so trains meet head on and lock. 4 levers.
-- Fix: move the two middle signals to the entries of the loop.
---------------------------------------------------------------------------
M.halfway_loop = geo.halfway_loop_spec{
  id = "halfway-loop",
  levers = 4,
  limit_s = 90,
  jam_s = 60,
  msgs = {wake = "xS4"},
}

-- On the coast (act III, slice 8; apuesta, 18 Dec 2026, Claude, docs/acto3.md): origin
-- (1894, 852), main line y 853 from the viaduct (x 1695) to the staithe (x 2093). Only the
-- corridor under the track is dried and cleared (`dry`), so Ebbwater's shed (y 815-842) and the
-- shore stay. The signal box stands south of the line, on Saltmouth's ground. Built asleep
-- (`held`) with the world: no ghost trains and no stuck clock until act III opens (the Maestro
-- Pit wakes). Stuck hints xH1 and xH2 at 10 and 20 min after it is found, with signals
-- researched. The reward: its track becomes the player's line, and the missing piece between
-- the viaduct's buffer and the loop's west end is laid (scripts/act3/init.lua, M.reward_hook).
M.halfway_loop_valley = geo.halfway_loop_spec{
  id = "halfway-loop",
  levers = 4,
  limit_s = 90,
  jam_s = 60,
  msgs = {wake = "xS4"},
  box = {x = 0, y = 16},
  dry = {{{-205, -9}, {205, 7}}},
  held = true,
  hints = {{id = "xH1", min = 10}, {id = "xH2", min = 20}},
  hints_tech = "automated-rail-transportation",
  admits = {{name = "rail-signal", tech = "automated-rail-transportation"},
    {name = "rail-chain-signal", tech = "automated-rail-transportation"}},
  reward = function(ctx)
    ctx.hand_over()
    if M.reward_hook then pcall(M.reward_hook, ctx) end
  end,
}

M.list = {}
for _, k in ipairs({"hollow_cross", "tallymans_valley", "longwall_crossing", "halfway_loop"}) do
  if M[k] then M.list[#M.list + 1] = M[k] end
end

return M
