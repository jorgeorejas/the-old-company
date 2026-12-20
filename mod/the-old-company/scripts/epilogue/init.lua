-- The epilogue (docs/epilogo.md, docs/epilogo-impl.md). Slice 13 of docs/prototipo.md, the old
-- launch pad and the step up to Upcast (v0.13.0; apuesta, 19 Dec 2026, Claude):
--
--   * start(ending), from the decision at the furnace (or, on an older save, from setup): E1 (e1f /
--     e1v, or e1s on a save whose furnace never came), urgent, charting the launch pad; Upcast
--     Station made in orbit, paused, the Valley's own platform (scripts/epilogue/upcast.lua);
--     Space Age's victory off (the scenario's own ending is slice 14); the pad stirs
--     (scripts/act4/pad.lua);
--   * the pad's clock: E2 and xE2 at 10 and 20 minutes stuck with Rocket fuel researched;
--   * a rocket going up with the player (on_rocket_launch_ordered): E3;
--   * aboard Upcast (on_player_changed_surface): E4; ten seconds later E5 (question 6); the radio
--     says "LIVE · Upcast Station"; the patent "Recovered from Upcast Station" (thruster fuel and
--     oxidiser, ice melting) and Space platform (to build the station's gap from the hub); the
--     Planets key shown;
--   * E6, the answer's reaction and the thrusters' hint, when a player first hovers a thruster or
--     3 minutes after E5; xU1 and xU2 at 10 and 20 minutes after E6, unless Upcast wakes first;
--   * Upcast wakes with the oxidiser plant running.
--
-- Slice 14 (v0.13.1; apuesta, 19 Dec 2026, Claude): once Upcast is awake, E7 and the ending's work in
-- orbit (scripts/epilogue/endings.lua: the Company's drawing, or the wings dropped to the villages),
-- held in the Valley's orbit until it is done; the schedule to Nauvis and E8; at Nauvis the victory
-- (scripts/epilogue/victory.lua: E9, the Planets key, the plate, the victory screen); after it the
-- postcards (scripts/epilogue/postcards.lua). Nauvis is calmed at the start (no enemies).
local lib = require("scripts.lib")
local ask = require("scripts.act2.ask")
local pad = require("scripts.act4.pad")
local upcast = require("scripts.epilogue.upcast")
local endings = require("scripts.epilogue.endings")
local victory = require("scripts.epilogue.victory")
local postcards = require("scripts.epilogue.postcards")

local E = {}
E.pad, E.upcast, E.endings, E.victory, E.postcards = pad, upcast, endings, victory, postcards
E.E5_WAIT = 10        -- seconds after E4
E.E6_WAIT = 3 * 60    -- seconds after E5 with no thruster hovered
E.PATENTS = {"space-platform", "toc-upcast-propellant"}

local function st()
  storage.epilogue = storage.epilogue or {}
  return storage.epilogue
end
E.state = st

local function heard(id)
  local R = storage.radio
  return R ~= nil and R.sent ~= nil and R.sent[id] == true
end
E.heard = heard

-- The epilogue needs Space Age (an orbital station, a rocket silo that launches to it) and this
-- mod's data for it (data-epilogue.lua).
function E.available()
  return script.active_mods["space-age"] ~= nil and prototypes.entity["toc-old-launch-pad"] ~= nil
    and prototypes.entity["toc-relay-seven"] ~= nil
end

function E.started() local s = storage.epilogue return s ~= nil and s.start_tick ~= nil end
function E.arrived() local s = storage.epilogue return s ~= nil and s.arrived ~= nil end

---------------------------------------------------------------------------
-- Start
---------------------------------------------------------------------------
-- ending: "finish", "villages" or nil (an older save whose furnace never came).
function E.start(ending)
  local s = st()
  if s.start_tick or not E.available() then return false end
  local surface = game.surfaces[lib.SURFACE]
  if not surface then return false end
  -- the pad, if an older save did not have it yet (act IV setup version 3 builds it); an older save
  -- with the player's own things in its box gets no pad, and so no epilogue: E1 would name a pad
  -- that is not there (the act ends at the decision, as without Space Age)
  local P = pad.build(surface)
  if not P.built then
    s.blocked = game.tick
    return false
  end
  s.start_tick = game.tick
  s.ending = ending
  -- no Space Age victory on the first rocket: the scenario's ending is the flight to Nauvis
  if remote.interfaces["space_finish_script"] and remote.interfaces["space_finish_script"]["set_no_victory"] then
    pcall(remote.call, "space_finish_script", "set_no_victory", true)
  end
  upcast.create()
  victory.calm_nauvis()
  pad.stir()
  lib.enqueue(ending == "finish" and "e1f" or (ending == "villages" and "e1v" or "e1s"))
  return true
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
-- A rocket ordered up: E3 when a player is riding it from the pad.
function E.on_rocket_launch_ordered(event)
  if not pad.is_pad(event.rocket_silo) then return end
  local s = st()
  local rider = event.player_index ~= nil
  if not rider then
    pcall(function()
      local pod = event.rocket and event.rocket.attached_cargo_pod
      rider = pod ~= nil and pod.get_passenger() ~= nil
    end)
  end
  pad.on_launch(event, rider)
  if rider then
    s.launched = s.launched or game.tick
    lib.enqueue("e3")
  end
end

-- A player arriving on Upcast's surface: the character itself, not a look at it from the map
-- (remote view changes the player's surface too, and would give E4 to someone still on the ground).
function E.on_player_changed_surface(event)
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return end
  postcards.on_player_changed_surface(player)
  endings.steer_pod(player)
  local ok, here = pcall(function() return player.physical_surface end)
  if not ok then here = player.surface end
  local s = upcast.surface()
  if not (s and here == s) then return end
  E.arrive()
end

-- Aboard for the first time (also the epilogue chapter's start, tools/factorio/chapter.py).
function E.arrive()
  local s = st()
  if s.arrived then return end
  s.arrived = game.tick
  lib.set_where("upcast")
  for _, name in ipairs(E.PATENTS) do lib.grant_tech(name) end
  lib.note({"toc-msg.upcast-patent"})
  if lib.keys then pcall(lib.keys.show, "planets") end
  lib.enqueue("e4")
end

-- Hovering a thruster on Upcast, before E6: E6 comes now.
-- From the arrival on (v0.14.4, blind round 12: a thruster hovered in the seconds between E4 and E5
-- was forgotten, and "Find out why the thrusters are dead" waited for a second hover). The hover is
-- remembered; E6 comes once E5 has been delivered and question 6 has had its minute or its answer.
local function e6_due(s)
  return s.e5_tick ~= nil and not s.e6_tick and heard("e5") and ask.ready(6)
end

function E.on_selected(player)
  local s = st()
  if not s.arrived or s.e6_tick then return end
  local e = player.selected
  if e and e.valid and e.name == "thruster" and upcast.is_on(e) then
    -- not before question 6 has had its minute (ask.ready, v0.14.3): a thruster hovered right after
    -- E5 would take silence for its answer; it is remembered, and E6 comes once the minute is up
    s.thruster_seen = s.thruster_seen or game.tick
    if e6_due(s) then E.e6() end
  end
end

function E.e6()
  local s = st()
  if s.e6_tick then return end
  s.e6_tick = game.tick
  ask.reaction(6, "e6")
end

---------------------------------------------------------------------------
-- Every second
---------------------------------------------------------------------------
function E.tick()
  local s = storage.epilogue
  pad.tick()
  if not (s and s.start_tick) then return end
  upcast.tick()
  if s.arrived then
    if heard("e4") and not s.e5_tick then
      s.e4_heard = s.e4_heard or game.tick
      if game.tick - s.e4_heard >= E.E5_WAIT * 60 then
        s.e5_tick = game.tick
        lib.enqueue("e5")
      end
    end
    if s.e5_tick and not s.e6_tick then
      storage.ask_since = storage.ask_since or {}
      local since = storage.ask_since[6] or s.e5_tick
      if (game.tick - since >= E.E6_WAIT * 60 or s.thruster_seen) and e6_due(s) then E.e6() end
    end
    if s.e6_tick and not lib.is_awake(upcast.ID) then
      local t = game.tick - s.e6_tick
      if t >= lib.HINT1_MINUTES * 3600 then lib.enqueue("xU1") end
      if t >= lib.HINT2_MINUTES * 3600 then lib.enqueue("xU2") end
    end
  end
  -- slice 14: the ending's work once Upcast is awake, the hold, the flight, the victory
  if lib.is_awake(upcast.ID) and not s.phase then endings.begin() end
  endings.tick()
  victory.tick()
end

-- Every 10 s.
function E.upkeep()
  pad.upkeep()
  if E.started() then
    upcast.upkeep()
    endings.upkeep()
    postcards.upkeep()
  end
end

-- Upcast's state changed (on_space_platform_changed_state): held, on its way, at Nauvis.
function E.on_platform_state(event)
  if not E.started() then return end
  endings.on_state(event)
  victory.on_state(event)
end

---------------------------------------------------------------------------
-- Older saves (act IV setup version 3 builds the pad; this starts what a decided save missed)
---------------------------------------------------------------------------
function E.setup()
  local s = st()
  if (s.version or 0) < 1 then
    local a4 = storage.act4 or {}
    if a4.ending then
      E.start(a4.ending)
    elseif a4.skipped and a4.skip_given then
      E.start(nil)
    end
    s.version = 1
  end
  -- 0.13.1 (slice 14): a station made by 0.13.0 gets its rock-breakers and wing frames; Nauvis is
  -- calmed; a station already awake starts its ending's work on the next second (E.tick)
  if s.version < 2 then
    if s.start_tick then
      local us = upcast.surface()
      if us then upcast.extras(us) end
      victory.calm_nauvis()
    end
    s.version = 2
  end
end

---------------------------------------------------------------------------
-- Boarding fallback, status, debug
---------------------------------------------------------------------------
function E.board(player)
  local key = pad.board(player)
  lib.print(player, {"", "[color=0.85,0.8,0.7]", {key, pad.NEAR}, "[/color]"})
  return key
end

function E.status()
  local s = storage.epilogue or {}
  return {"", {"toc-epilogue.status", s.start_tick and (s.ending or "skipped") or "-", pad.status(), upcast.status(),
    tostring(s.arrived ~= nil)}, " · ", endings.status(), " · ", victory.status(), " · ", postcards.status()}
end

-- /toc-epilogue (debug): the decision taken if it was not ("finish"), so the epilogue starts.
function E.force_start(ending)
  if E.started() then return true end
  local a4 = storage.act4 or {}
  if not a4.ending and lib.act4 then
    pcall(lib.act4.decision.force, ending or "finish")
  end
  if not E.started() then E.start(a4.ending or ending or "finish") end
  return E.started()
end

-- /toc-goto launchpad|padgap|upcast (debug)
function E.goto_target(where)
  return pad.goto_target(where)
end

return E
