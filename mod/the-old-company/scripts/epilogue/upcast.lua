-- Upcast Station, the Company's half-built ship in orbit over the Valley (docs/epilogo-impl.md
-- «Paso 4» and «Paso 5»). Slice 13 of docs/prototipo.md (v0.13.0; apuesta, 19 Dec 2026, Claude).
--
-- Made at the decision (epilogue.start): a space platform of the player's force over the Valley,
-- paused, its hub indestructible (no asteroid may break the ending). On it, the Company's plan
-- (layout-epilogue.lua): 930 tiles of foundation, Morwen's post (Relay 7), twelve solar panels and
-- their poles, a water tank and an ore bin feeding the gap, the oxidiser pipe from the gap to both
-- thrusters, a full tank of thruster fuel piped to them, the asteroid collector and the crusher.
-- Everything dormant, grey, saying on hover what goes in and comes out; the thrusters say why they
-- are dead ("No oxidiser since the Company left").
--
-- The gap is the oxidiser plant the Company took with it: a chemical plant there (built by the hub
-- from a ghost, as everything on a platform is) stirs the water, the ore bin's inserter and the
-- panels; Upcast wakes after 60 s in a row with at least 10 of its cycles in the last 60 s and water
-- left in the tank. Taking the plant out puts it back to sleep, nothing lost. While Upcast is a
-- ruin, blueprints can't be used on it (the floating text says why); single pieces can.
--
-- Awake (this slice): the siren, the colours, the thrusters ready with oxidiser in them; the two
-- endings in orbit, the flight to Nauvis and the victory are slice 14.
--
-- Slice 14 (v0.13.1; apuesta, 19 Dec 2026, Claude): four rock-breakers (the Company's gun turrets,
-- a hundred magazines each) at the bow and the stern, asleep until Upcast wakes, and ten wing
-- frames on the wings, locked until "Give it to the villages" takes them down
-- (scripts/epilogue/endings.lua); a station made by 0.13.0 gets them on loading (U.extras). The
-- Company keeps the water and the ore topped up until Nauvis, awake too (the station's own crusher
-- line was never built: replaced design in docs/epilogo-impl.md «Histórico»). Blueprints: free once
-- awake with "Give it to the villages"; with "Finish the work" only from Nauvis on.
local lib = require("scripts.lib")
local LE = require("layout-epilogue")
local pad = require("scripts.act4.pad")

local U = {}
U.ID = "upcast"
local L = LE.upcast
U.LAYOUT = L
U.WAKE_S = 60
U.WAKE_CYCLES = 10
U.WINDOW = 60 * 60

local function R() return lib.ruin(U.ID) end
U.state = R
local function E() storage.epilogue = storage.epilogue or {} return storage.epilogue end

function U.platform()
  local p = E().platform
  if p and p.valid then return p end
end
function U.surface()
  local p = U.platform()
  local s = p and p.surface
  if s and s.valid then return s end
end
function U.is_on(entity_or_player)
  local s = U.surface()
  return s ~= nil and entity_or_player and entity_or_player.valid and entity_or_player.surface == s
end

local function at(p) return {x = p[1] or p.x, y = p[2] or p.y} end

---------------------------------------------------------------------------
-- Making it
---------------------------------------------------------------------------
local function build(surface)
  local S = R()
  if S.built then return end
  S.built = true
  local tiles = {}
  for _, z in ipairs(L.zones) do
    for x = z[1], z[3] - 1 do
      for y = z[2], z[4] - 1 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end
    end
  end
  surface.set_tiles(tiles, true, false, true)
  local all, feed = {}, {}
  local function add(e, key, is_feed)
    if not e then return end
    all[#all + 1] = e
    if is_feed then feed[#feed + 1] = e end
    if key then lib.hover_note(e, key) end
    return e
  end
  S.relay = lib.make(surface, "toc-relay-seven", L.relay)
  if S.relay then lib.lock(S.relay) end
  S.panels = {}
  for _, p in ipairs(L.panels) do
    local e = add(lib.make(surface, "solar-panel", at(p)), "up-panel", true)
    if e then S.panels[#S.panels + 1] = e end
  end
  local poles = {}
  for _, p in ipairs(L.poles) do
    local e = lib.make(surface, "medium-electric-pole", at(p))
    if e then lib.lock(e); poles[#poles + 1] = e end
  end
  for i = 1, #poles - 1 do
    if lib.dist(poles[i].position, poles[i + 1].position) <= 9 then lib.connect_poles(poles[i], poles[i + 1]) end
  end
  lib.connect_poles(poles[1], poles[5])
  S.poles = poles
  S.water = add(lib.make(surface, "storage-tank", L.water_tank), "up-water")
  if S.water then pcall(function() S.water.insert_fluid{name = "water", amount = L.water_tank.amount} end) end
  for _, p in ipairs(L.water_pipe) do add(lib.make(surface, "pipe", at(p)), "up-water-pipe") end
  S.ore = add(lib.make(surface, "toc-company-bunker", {L.ore_bin.x, L.ore_bin.y}), "up-ore")
  if S.ore then
    pcall(function()
      local i = S.ore.get_inventory(defines.inventory.chest)
      for k = 1, #i do if not pcall(i.set_filter, k, {name = L.ore_bin.item, quality = "normal"}) then pcall(i.set_filter, k, L.ore_bin.item) end end
    end)
    pcall(function() S.ore.insert{name = L.ore_bin.item, count = L.ore_bin.count} end)
    lib.draw("draw_sprite", {surface = surface, sprite = "item/" .. L.ore_bin.item, target = S.ore, x_scale = 0.8, y_scale = 0.8})
  end
  -- the Company inserter: the same helper as the pad's
  local ins = pad.inserter(surface, L.ore_ins, L.ore_ins.from, L.ore_ins.to)
  add(ins, "up-ore-ins", true)
  for _, p in ipairs(L.oxid_pipe) do add(lib.make(surface, "pipe", at(p)), "up-oxid-pipe") end
  S.fuel = add(lib.make(surface, "storage-tank", L.fuel_tank), "up-fuel")
  if S.fuel then pcall(function() S.fuel.insert_fluid{name = L.fuel_tank.fluid, amount = L.fuel_tank.amount} end) end
  for _, p in ipairs(L.fuel_pipe) do add(lib.make(surface, "pipe", at(p)), "up-fuel-pipe") end
  S.thrusters = {}
  for _, p in ipairs(L.thrusters) do
    local e = add(lib.make(surface, "thruster", at(p)), "up-thruster")
    if e then S.thrusters[#S.thrusters + 1] = e end
  end
  S.collector = add(lib.make(surface, "asteroid-collector", L.collector, defines.direction.north), "up-collector")
  S.crusher = add(lib.make(surface, "crusher", L.crusher), "up-collector")
  if S.crusher then pcall(function() S.crusher.set_recipe("metallic-asteroid-crushing") end) end
  for _, e in pairs(all) do lib.sleep(e) end
  S.entities, S.feed, S.state, S.seconds = all, feed, "dormant", 0
  lib.gap_marker(surface, S, "toc-gap-oxidiser", L.gap)
  S.gap_mark = lib.draw("draw_rectangle", {surface = surface, filled = false, width = 2, color = {0.75, 0.75, 0.75, 0.5},
    left_top = {L.gap.x - 1.5, L.gap.y - 1.5}, right_bottom = {L.gap.x + 1.5, L.gap.y + 1.5}, draw_on_ground = true})
  lib.label(surface, {"toc-place.upcast"}, {0, -5.2}, 1.6)
  U.extras(surface)
end

-- The rock-breakers and the wing frames (slice 14): with the station, or on loading a station made
-- by 0.13.0. Rock-breakers sleep with the station and wake with it; frames stay locked.
function U.extras(surface)
  local S = R()
  if S.extras or not S.built then return end
  S.extras = true
  S.breakers, S.frames = {}, {}
  for _, p in ipairs(L.rock_breakers or {}) do
    local e = lib.make(surface, "toc-rock-breaker", at(p))
    if e then
      pcall(function() e.insert{name = "firearm-magazine", count = L.breaker_ammo} end)
      lib.hover_note(e, "up-breaker")
      if S.state == "awake" then lib.wake(e) else lib.sleep(e) end
      S.breakers[#S.breakers + 1] = e
      S.entities = S.entities or {}
      S.entities[#S.entities + 1] = e
    end
  end
  for _, p in ipairs(L.frames or {}) do
    local e = lib.make(surface, "toc-wing-frame", at(p))
    if e then
      lib.lock(e)
      S.frames[#S.frames + 1] = e
    end
  end
end

-- Made at the decision. Returns the platform.
function U.create()
  local s = E()
  if U.platform() then return s.platform end
  local f = game.forces["player"]
  pcall(f.unlock_space_location, lib.SURFACE)
  local ok, plat = pcall(f.create_space_platform, {name = L.name, planet = lib.SURFACE,
    starter_pack = "space-platform-starter-pack"})
  if not (ok and plat) then
    log("[toc] Upcast Station could not be made: " .. tostring(plat))
    return nil
  end
  pcall(plat.apply_starter_pack)
  s.platform = plat
  pcall(function() plat.paused = true end)
  local hub = plat.hub
  if hub and hub.valid then lib.set(hub, "destructible", false) end
  local surface = plat.surface
  if surface and surface.valid then build(surface) end
  return plat
end

---------------------------------------------------------------------------
-- The gap: the oxidiser plant
---------------------------------------------------------------------------
local function in_gap(e)
  return e and e.valid and U.is_on(e) and e.type == "assembling-machine"
    and math.abs(e.position.x - L.gap.x) < 0.6 and math.abs(e.position.y - L.gap.y) < 0.6
end

local function sleep_feed()
  local S = R()
  for _, e in pairs(S.feed or {}) do if e.valid then lib.sleep(e) end end
  S.state, S.machine, S.seconds, S.hist = "dormant", nil, 0, nil
end

function U.on_built(e)
  local S = R()
  if not S.built or S.state == "awake" or not in_gap(e) then return end
  lib.gap_wrong(e, "thruster-oxidizer", "fluid", "thruster-oxidizer")
  S.machine, S.state, S.seconds, S.hist = e, "stirring", 0, {}
  S.built_tick = S.built_tick or game.tick
  for _, f in pairs(S.feed or {}) do if f.valid then lib.stir(f) end end
  pcall(script.register_on_object_destroyed, e)
end

function U.on_destroyed()
  local S = R()
  if S.state == "stirring" and not (S.machine and S.machine.valid) then sleep_feed() end
end

local function wake()
  local S = R()
  if S.state == "awake" then return end
  lib.wake_all(S)
  S.machine_kept = S.machine
  E().upcast_awake = game.tick
  lib.note({"toc-msg.upcast-awake"})
end
U.force_wake = function()
  local S = R()
  if not S.built then return end
  wake()
end

-- Cycles of the plant in the last minute (sampled once a second).
function U.cycles()
  local S = R()
  local h = S.hist
  if not h or #h == 0 then return 0 end
  return (h[#h].pf or 0) - (h[1].pf or 0)
end

function U.tick()
  local S = R()
  if not S.built then return end
  if S.state ~= "stirring" then return end
  local m = S.machine
  if not (m and m.valid and in_gap(m)) then sleep_feed() return end
  S.hist = S.hist or {}
  S.hist[#S.hist + 1] = {tick = game.tick, pf = m.products_finished or 0}
  while #S.hist > 1 and game.tick - S.hist[1].tick > U.WINDOW do table.remove(S.hist, 1) end
  local water = 0
  pcall(function() water = S.water.get_fluid_count("water") end)
  if U.cycles() >= U.WAKE_CYCLES and water > 0 then S.seconds = (S.seconds or 0) + 1 else S.seconds = 0 end
  if S.seconds >= U.WAKE_S then wake() end
end

-- Every 10 s: the Company's water and ore stay topped up until Upcast reaches Nauvis (slice 14:
-- they stopped at waking before, and the oxidiser line ran dry with nothing to fill the bin).
function U.upkeep()
  local S = R()
  if not S.built or E().won then return end
  pcall(function()
    local n = S.water.get_fluid_count("water")
    if n < L.water_tank.amount then S.water.insert_fluid{name = "water", amount = L.water_tank.amount - n} end
  end)
  pcall(function()
    local n = S.ore.get_item_count(L.ore_bin.item)
    if n < L.ore_bin.count then S.ore.insert{name = L.ore_bin.item, count = L.ore_bin.count - n} end
  end)
end

-- While Upcast is a ruin, blueprints can't be used on it: a ghost placed from a blueprint goes, and
-- the floating text says why. Returns true if the event was Upcast's.
function U.on_ghost(event)
  local e = event.entity
  if not (e and e.valid and U.is_on(e)) then return false end
  local S = R()
  -- free once awake with "Give it to the villages"; with "Finish the work" from Nauvis on
  if S.state == "awake" and (E().ending ~= "finish" or E().won) then return true end
  local player = event.player_index and game.get_player(event.player_index)
  local from_blueprint = false
  if player then pcall(function() from_blueprint = player.is_cursor_blueprint() end) end
  if from_blueprint then
    local pos = e.position
    e.destroy()
    if not (S.said_drawing and S.said_drawing[player.index] == game.tick) then
      S.said_drawing = S.said_drawing or {}
      S.said_drawing[player.index] = game.tick
      local key = S.state == "awake" and "toc-epilogue.drawing-only-finish" or "toc-epilogue.drawing-only"
      pcall(player.create_local_flying_text, {text = {key}, position = pos})
    end
  end
  return true
end

-- How much oxidiser the thrusters hold (tests, status).
function U.oxidiser()
  local S = R()
  local n = 0
  for _, t in pairs(S.thrusters or {}) do
    if t.valid then pcall(function() n = n + t.get_fluid_count("thruster-oxidizer") end) end
  end
  return n
end

function U.status()
  local S = R()
  local plat = U.platform()
  return {"toc-epilogue.status-upcast", plat and "made" or "-", S.state or "-", S.seconds or 0, U.cycles(),
    math.floor(U.oxidiser())}
end

return U
