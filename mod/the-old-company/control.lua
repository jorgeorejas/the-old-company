-- The Old Company · runtime
--
-- Everything here runs only inside the mod's own scenario ("The Old Company",
-- under New game > Mod scenarios). In any other game the mod stays quiet, so
-- normal games are not touched. The one exception (apuesta, 20 Dec 2026, Claude;
-- docs/decisiones.md): in Freeplay each player gets one chat line saying where the
-- story is, and nothing else happens.
local level = script.level or {}
-- "the-old-company-tests" is a test-only mod with the test scenarios, act-1-debug
-- among them since 0.15.0 (tools/factorio/test-mod); it is never installed for play.
if level.mod_name ~= "the-old-company" and level.mod_name ~= "the-old-company-tests" then
  -- 0.15.3: versions 0.14.7 to 0.15.2 turned Cargo Ships' water_transport off in the data stage,
  -- so in every game, not only ours. Since 0.15.3 only our scenario locks it (lib.sea_tech). A game
  -- elsewhere that one of those versions ran in gets it back once, on updating, if Cargo Ships
  -- itself has it on (its prototype) and nothing has researched it: what we turned off, and only that.
  local function sea_tech_back(event)
    local change = event and event.mod_changes and event.mod_changes["the-old-company"]
    local old = change and change.old_version
    if not old then return end
    local a, b, c = old:match("^(%d+)%.(%d+)%.(%d+)")
    local v = tonumber(a or 0) * 10000 + tonumber(b or 0) * 100 + tonumber(c or 0)
    if v < 1407 or v >= 1503 then return end
    local proto = prototypes.technology["water_transport"]
    if not (proto and proto.enabled) then return end
    for _, force in pairs(game.forces) do
      local tech = force.technologies["water_transport"]
      if tech and not tech.enabled and not tech.researched then tech.enabled = true end
    end
  end
  if level.level_name == "freeplay" then
    local function hint(player)
      storage.toc_hint = storage.toc_hint or {}
      if not (player and player.valid) or storage.toc_hint[player.index] then return end
      storage.toc_hint[player.index] = true
      player.print({"toc-msg.freeplay-hint"})
    end
    -- a new Freeplay game, a player joining one, and a Freeplay save the mod is added to
    script.on_event(defines.events.on_player_created, function(event) hint(game.get_player(event.player_index)) end)
    script.on_configuration_changed(function(event)
      sea_tech_back(event)
      for _, player in pairs(game.players) do hint(player) end
    end)
  else
    -- any other game: only that one repair, when the mod is updated
    script.on_configuration_changed(sea_tech_back)
  end
  return
end
-- The "signal-ruins" test scenario is a yard of its own: hand over and stop here.
if level.level_name == "signal-ruins" then
  require("scripts.signals.yard")
  return
end
-- "act-1-debug" (test-only mod since 0.15.0) is the same world with a starting kit, a 1-minute
-- radio gap, /toc-wake to skip any ruin and the signal yard (/toc-goto longwall…).
-- "player-test" (test-only mod) is act-1-debug driven by scripts/player_test.lua under factorio --test-scenario
-- (headless, with a player): tools/factorio/e2e_gui.py.
local DEBUG = level.level_name == "act-1-debug" or level.level_name == "player-test"
-- "valley-bake" (test-only mod) makes the Valley's ground and nothing else, for
-- tools/factorio/bake.py to save as the scenarios' map (blueprint.zip): no ruins, no players.
local BAKE = level.level_name == "valley-bake"

local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local washery = require("scripts.washery")
local incline = require("scripts.incline")
local limekilns = require("scripts.limekilns")
local pumphouse = require("scripts.pumphouse")
local minor = require("scripts.minor")
local act2 = require("scripts.act2.init")
local act3_terrain = require("scripts.act3.terrain")
local act3 = require("scripts.act3.init")
local act4_terrain = require("scripts.act4.terrain")
local act4 = require("scripts.act4.init")
local keys = require("scripts.keys")
local guide = require("scripts.guide")
local goals = require("scripts.goals")
local reminders = require("scripts.reminders")
local records = require("scripts.records")
local epilogue = require("scripts.epilogue.init")
local death = require("scripts.death")
lib.keys = keys -- lib.grant_tech gives keyed technologies back through their key
lib.records = records -- the act goals show the plates found (scripts/goals.lua)
lib.epilogue = epilogue -- the decision at the furnace starts the epilogue (scripts/act4/decision.lua)
lib.act4 = act4 -- /toc-epilogue takes the decision first (scripts/epilogue/init.lua)
local valley_map = require("scripts.valley_map")
local sig = require("scripts.signals.engine")
local sig_ruins = require("scripts.signals.ruins")
sig.register(sig_ruins.hollow_cross_valley)
sig.register(sig_ruins.tallymans_valley)
sig.register(sig_ruins.halfway_loop_valley)
-- failed test runs are written to the log only in the debug scenarios (never in a real game)
sig.debug = DEBUG
-- Debug: the signal ruins that are not in the Valley yet, on their own yard.
local yard = DEBUG and require("scripts.signals.yard_world")
if yard then
  -- Hollow Cross (act II) and Tallyman's Crossing (Emsbach, since 0.9.10) are in the Valley
  -- and Halfway Loop is on the coast since 0.11.0 (act III)
  local valley = {[sig_ruins.hollow_cross_valley.id] = true, [sig_ruins.tallymans_valley.id] = true,
    [sig_ruins.halfway_loop_valley.id] = true}
  local rest = {}
  for _, spec in ipairs(sig_ruins.list) do
    if not valley[spec.id] then rest[#rest + 1] = spec end
  end
  yard.register(rest)
end
require("scripts.signals.radio")
lib.on_deliver = function(id, msg)
  act2.ask.on_deliver(id, msg)
  goals.on_deliver(id, msg)
end
lib.on_radio_built = function(player) act2.ask.restore(player) end

local SURFACE = lib.SURFACE
local CAPSULE = lib.CAPSULE
local RUINS = {washery, pumphouse, limekilns, incline}

---------------------------------------------------------------------------
-- The Valley surface
---------------------------------------------------------------------------
local TERRAIN = require("terrain")

-- The ground is the map generator's (terrain.lua): plain Nauvis with a fixed seed and water
-- setting, and our sea tile. Ores and enemies are ours or off.
local function configure_mapgen(surface)
  local mgs = surface.map_gen_settings
  mgs.seed = TERRAIN.SEED
  mgs.width = TERRAIN.MAP_SIZE.width
  mgs.height = TERRAIN.MAP_SIZE.height
  -- the map was chosen with Nauvis's starting island here (terrain.lua), not at the capsule
  mgs.starting_points = {{x = TERRAIN.START.x, y = TERRAIN.START.y}}
  mgs.no_enemies_mode = true
  -- plain Nauvis ground: the game's own elevation and cliffs, more water
  mgs.property_expression_names = {}
  mgs.autoplace_controls = mgs.autoplace_controls or {}
  mgs.autoplace_controls.water = {size = TERRAIN.WATER.size, frequency = TERRAIN.WATER.frequency, richness = 1}
  -- deep water is our sea tile (no landfill, no rail supports)
  local as = mgs.autoplace_settings or {}
  as.tile = as.tile or {settings = {}}
  as.tile.settings = as.tile.settings or {}
  if prototypes.tile["toc-ermita-deep-water"] then
    as.tile.settings["deepwater"] = nil
    as.tile.settings["toc-ermita-deep-water"] = {}
  end
  mgs.autoplace_settings = as
  if mgs.autoplace_controls then
    for name, c in pairs(mgs.autoplace_controls) do
      local proto = prototypes.autoplace_control[name]
      if proto and (proto.category == "resource" or proto.category == "enemy") then
        c.size = 0
      end
    end
  end
  surface.map_gen_settings = mgs
  lib.set(surface, "peaceful_mode", true)
end

local function get_or_create_valley()
  local surface = game.surfaces[SURFACE]
  if surface then return surface, false end
  local planet = game.planets and game.planets[SURFACE]
  if planet then
    surface = planet.surface or planet.create_surface()
  else
    surface = game.create_surface(SURFACE, game.surfaces["nauvis"].map_gen_settings)
  end
  configure_mapgen(surface)
  return surface, true
end

local coast = require("scripts.coast")
local COAST_VERSION = coast.VERSION

local function build_world(surface)
  local wrecks = {
    {"crash-site-spaceship-wreck-big-1", -5, -3}, {"crash-site-spaceship-wreck-medium-1", 4, -4},
    {"crash-site-spaceship-wreck-medium-2", -6, 4}, {"crash-site-spaceship-wreck-small-1", 6, 3},
    {"crash-site-spaceship-wreck-small-2", 1, 7}, {"crash-site-spaceship-wreck-small-3", -9, 0},
  }
  for _, w in pairs(wrecks) do
    pcall(surface.create_entity, {name = w[1], position = {CAPSULE.x + w[2], CAPSULE.y + w[3]}, force = "neutral"})
  end
  for _, mod in pairs(RUINS) do mod.build(surface) end
  minor.build(surface)
  mapgen.make_pond(surface)
  storage.pond = true
  lib.sign(surface, {"toc-place.halt"}, {lib.layout.halt.x, lib.layout.halt.y - 3})
  lib.sign(surface, {"toc-place.gorge"}, {lib.layout.causeway.label.x, lib.layout.causeway.label.y})
end

local function setup_valley()
  local surface, created = get_or_create_valley()
  surface.request_to_generate_chunks(CAPSULE, 4)
  for _, r in pairs(lib.layout.ruins) do
    surface.request_to_generate_chunks({x = r.x, y = r.y}, 2)
  end
  surface.request_to_generate_chunks({x = -480, y = -590}, 2)   -- limestone quarry
  surface.request_to_generate_chunks({x = 403, y = -50}, 3)   -- the strait
  surface.force_generate_chunk_requests()
  if not created and not storage.world_built then
    -- the scenario's saved map (tools/factorio/bake.py): its ground is already shaped
    act2.terrain.mark_shaped(surface)
    act3_terrain.mark_shaped(surface)
    act4_terrain.mark_shaped(surface)
  end
  if created or not storage.world_built then storage.coast_terrain = COAST_VERSION end
  if created or not storage.world_built then
    build_world(surface)
    storage.world_built = true
    storage.world_version = 2
  end
  act2.setup(surface)
  act3.setup(surface)
  act4.setup(surface)
  epilogue.setup()
  local force = game.forces["player"]
  pcall(force.set_spawn_position, {CAPSULE.x + 2, CAPSULE.y + 2}, surface)
  pcall(force.chart, surface, {{CAPSULE.x - 256, CAPSULE.y - 256}, {CAPSULE.x + 256, CAPSULE.y + 256}})
  return surface
end

---------------------------------------------------------------------------
-- Players
---------------------------------------------------------------------------
local function bring_to_valley(player)
  local surface = game.surfaces[SURFACE] or setup_valley()
  if player.surface == surface then return end
  local pos = surface.find_non_colliding_position("character", {CAPSULE.x + 2, CAPSULE.y + 2}, 30, 1)
    or {CAPSULE.x + 2, CAPSULE.y + 2}
  player.teleport(pos, surface)
end

local function init_storage()
  storage.radio = storage.radio or {queue = {}, queued = {}, sent = {}, log = {}, last_tick = -1}
  storage.ruins = storage.ruins or {}
end

local function freeplay_tweaks()
  local fp = remote.interfaces["freeplay"]
  if fp then
    if fp["set_disable_crashsite"] then pcall(remote.call, "freeplay", "set_disable_crashsite", true) end
    if fp["set_skip_intro"] then pcall(remote.call, "freeplay", "set_skip_intro", true) end
  end
end

-- Company keys (scripts/keys.lua): where each key's ruin counts as found.
local LA2 = require("layout-act2")
keys.finders = {
  incline = function() return lib.ruin("incline").discovered_tick ~= nil end,
  maestro = function() return lib.ruin("maestro").discovered_tick ~= nil end,
  ["hollow-cross"] = function()
    local o = LA2.hollowcross_origin
    if not o then return false end
    for _, p in pairs(game.connected_players) do
      if p.surface.name == SURFACE and lib.dist(p.position, {x = o.x + 70, y = o.y}) < 110 then return true end
    end
    return false
  end,
  -- Saint Orrin quay (act III, v0.11.1): found within 45 tiles of it once the act is open
  ["orrin-quay"] = function()
    return lib.ruin("orrin-quay").discovered_tick ~= nil and storage.act3 ~= nil and storage.act3.opened ~= nil
  end,
  -- the ore staithe (act III close, v0.11.2): the same, within 45 tiles of its yard
  staithe = function()
    return lib.ruin("staithe").discovered_tick ~= nil and storage.act3 ~= nil and storage.act3.opened ~= nil
  end,
  -- the blast furnace (act IV, v0.12.0): found on going in through the open gate (m36); walking
  -- in by the postern before the gate is worked does not count
  furnace = function() return storage.act4 ~= nil and storage.act4.entered ~= nil end,
  -- the old launch pad (v0.13.0): found once the decision has started the epilogue (E1 names it)
  launchpad = function() return epilogue.started() end,
  -- Upcast Station: the Planets key shows on arriving there (it is given at Nauvis, slice 14)
  upcast = function() return epilogue.arrived() end,
}

local function unlock_for_scenario()
  keys.setup()
  for _, force in pairs(game.forces) do
    for _, r in pairs({"toc-coal-washery", "toc-wash-coal"}) do
      local rec = force.recipes and force.recipes[r]
      if rec then rec.enabled = true end
    end
    -- the ruins' reward technologies stay out of the tree until the ruin gives them (since
    -- 0.9.9: "Coal washing" shown Locked confused players in rounds 1, 2 and 5, though the
    -- washery's recipe is known from the start); lib.grant_tech shows them
    for _, t in pairs({"toc-coal-washing", "toc-company-brickwork"}) do
      local tech = force.technologies and force.technologies[t]
      if tech then pcall(function() tech.visible_when_disabled = tech.researched end) end
    end
  end
  lib.lock_landfill(not lib.is_awake("incline"))
  lib.sea_tech()
end

local DEBUG_KIT = {
  {"toc-coal-washery", 2}, {"coal", 400}, {"toc-washed-coal", 100}, {"wood", 50},
  {"pump", 4}, {"offshore-pump", 2}, {"pipe", 100}, {"pipe-to-ground", 20},
  {"burner-mining-drill", 10}, {"electric-mining-drill", 4}, {"stone-furnace", 20},
  {"transport-belt", 200}, {"underground-belt", 20}, {"splitter", 10},
  {"burner-inserter", 30}, {"inserter", 30}, {"small-electric-pole", 50},
  {"boiler", 2}, {"steam-engine", 4}, {"wooden-chest", 20}, {"iron-chest", 20},
  {"stone", 1500}, {"iron-plate", 400}, {"copper-plate", 200}, {"iron-gear-wheel", 100},
  {"stone-brick", 200}, {"rail", 100}, {"locomotive", 1}, {"cargo-wagon", 2},
}

local function give_debug_kit(player)
  if not (DEBUG and player and player.valid) then return end
  storage.kit_given = storage.kit_given or {}
  if storage.kit_given[player.index] then return end
  storage.kit_given[player.index] = true
  for _, it in pairs(DEBUG_KIT) do
    pcall(function() player.insert{name = it[1], count = it[2]} end)
  end
  player.print({"", "[color=0.6,0.6,0.6]", {"toc-msg.debug-kit"}, "[/color]"})
end

script.on_init(function()
  init_storage()
  if BAKE then -- only the ground: bake.py asks for the chunks
    get_or_create_valley()
    return
  end
  if DEBUG then storage.radio_gap_ticks = 60 * 60 end
  unlock_for_scenario()
  freeplay_tweaks()
  setup_valley()
  records.setup()
  storage.start_tick = game.tick
  storage.world_text = 3 -- words in the world are lettered on Company signs, instruments are props (lib.sign, lib.prop)
  storage.ships_art = 2   -- the ships of the fifth pass: the collier 10 wide, foam round both (lib.ship)
  storage.jetty_art = 1   -- the tanker at Saint Orrin's jetty, its pipe to the heavy tank (0.14.10)
  storage.letters_always = lib.LETTERS_ALWAYS -- a sign's lettering shows with Alt or without (0.15.1)
  for _, player in pairs(game.players) do
    bring_to_valley(player)
    lib.ensure_toggle(player)
    give_debug_kit(player)
    if level.level_name ~= "player-test" then valley_map.first(player) end
  end
end)

-- each signal ruin's code as it was built (Hollow Cross on the ground or over its bridge): code
-- tables only, the same on every machine that loads the game
script.on_load(function() sig.adopt() end)

script.on_configuration_changed(function()
  init_storage()
  -- 0.14.5: no words in the air (apuesta, 19 dic 2026, Claude; docs/arte.md «Texto en el mundo»).
  -- First, before anything new is painted: what read an old word goes (the furnace control's
  -- "Lit" or "Out"), then every word goes and the names come back as Company signs where they
  -- stood; at the end of the handler, what replaces each readout.
  local migrate_words = storage.world_built and (storage.world_text or 0) < 1
  -- the first cut of the signs (world_text 1): 1-tile plates, names painted wider than them and
  -- readings on some; they come down and go up again as boards, plates and plaques (second pass,
  -- 19 dic 2026, Claude), and what read a figure goes to its instrument or hover
  local migrate_signs = storage.world_built and (storage.world_text or 0) == 1
  -- the fourth pass (world_text 3, 19 dic 2026, Claude): the Company's instruments and fittings are
  -- drawn objects (art/blender/props.py); the flat shapes of older saves go, and each module draws
  -- its prop again at the end of the handler
  local migrate_props = storage.world_built and (storage.world_text or 0) < 3
  if migrate_props then
    storage.props_migrated = {gone = lib.migrate_props(), tick = game.tick}
  end
  if migrate_words then
    pcall(act4.furnace.after_migrate)
    local gone, signs = lib.migrate_world_text()
    storage.world_text_migrated = {gone = gone, signs = signs, tick = game.tick}
  elseif migrate_signs then
    local down, up = lib.migrate_signs()
    pcall(act4.furnace.after_migrate)
    storage.world_text_migrated = {down = down, signs = up, tick = game.tick}
  end
  unlock_for_scenario()
  if storage.world_built then
    local surface = game.surfaces[lib.SURFACE]
    if surface then
      for _, mod in pairs(RUINS) do if mod.repair then pcall(mod.repair, surface) end end
      -- hover notes and the hoverable gap (0.9.6) on ruins built by an older version
      for _, mod in pairs(RUINS) do if mod.notes then pcall(mod.notes, surface) end end
      act2.setup(surface)
      act3.setup(surface)
      act4.setup(surface)
      epilogue.setup()
    end
  end
  -- 0.14.9: a signal ruin built by an older version or with other mods (Hollow Cross without
  -- elevated rails gets its ground layout; one built on the ground keeps it)
  local ok_sig, err_sig = pcall(sig.migrate)
  if not ok_sig then log("[the-old-company] signal ruins migration: " .. tostring(err_sig)) end
  -- a save that heard m28 before the LIVE header existed gets it now
  local R = storage.radio
  if R and R.sent and (R.sent.m28a or R.sent.m28b or R.sent.m28c) and not R.live then lib.set_live() end
  -- Company records (0.10.0): the Ermita Halt wall, plates whose ruin already woke, rewards
  records.setup()
  -- Remove the dark rectangle that older versions drew over dormant ruins.
  for _, R in pairs(storage.ruins or {}) do
    if type(R) == "table" and R.overlay then lib.destroy_render(R.overlay); R.overlay = nil end
  end
  if storage.world_built and not storage.revealed then lib.reveal_heard() end
  if storage.world_built and not storage.pond and game.surfaces[lib.SURFACE] then
    storage.pond = true
    mapgen.make_pond(game.surfaces[lib.SURFACE], true)
  end
  if storage.world_built and (storage.coast_terrain or 0) < COAST_VERSION and game.surfaces[lib.SURFACE] then
    coast.upgrade(game.surfaces[lib.SURFACE])
  end
  if storage.world_built and not storage.world_version then
    storage.old_world = true
  end
  -- 0.14.5: no words in the air, the rest of the handler (records, every sign) after it
  if migrate_words or migrate_signs then
    pcall(records.after_signs)
    pcall(act2.village.halt_zones_again)
    pcall(act2.village.remark_stops)
    pcall(act2.maestro.show_board)
    pcall(act2.works.hover_all)
    pcall(act3.staithe.after_migrate)
    pcall(act3.quay.tank_hover)
    pcall(act4.furnace.board_again)
    pcall(act4.pad.mark)
    pcall(sig.refresh_all)
  end
  if migrate_props then
    -- the signs of another width first, so what a site keeps a hand on is the sign that stays up
    lib.signs_refresh()
    pcall(act2.maestro.after_props)
    pcall(act3.staithe.after_migrate)
    pcall(act3.quay.after_props)
    pcall(act4.furnace.board_again)
    pcall(act4.furnace.after_props)
    pcall(act4.pad.after_props)
    pcall(sig.refresh_all)
  end
  storage.world_text = 3
  -- 0.14.7: the ships of the fifth pass (apuesta, 19 dic 2026, Claude; docs/arte.md «Barcos»): the
  -- collier is 10 tiles wide, not 16, and both ships have their foam. What an older version drew of
  -- them goes, and a ship alongside is drawn again.
  if storage.world_built and (storage.ships_art or 0) < 2 then
    storage.ships_cleared = {gone = lib.clear_ships(), tick = game.tick}
    pcall(act3.staithe.after_ships)
    pcall(act3.quay.after_ships)
  end
  storage.ships_art = 2
  -- 0.14.10: the tanker jetty at Saint Orrin quay (apuesta, 20 dic 2026, Claude; docs/arte.md
  -- «Pantalán»): the jetty and its pipe go in, and the tanker berths at it, not 9 tiles off the quay.
  if storage.world_built and (storage.jetty_art or 0) < 1 then
    pcall(act3.quay.after_jetty)
  end
  storage.jetty_art = 1
  lib.sea_tech()
  -- a lit house's window glows (review of v0.14.5; it was a flat square, also in the signs
  -- branch's own saves at world_text 3)
  if storage.world_built then pcall(act2.village.lights_again) end
  -- every sign lettered as this version letters it (on its face, not the panel's caption)
  lib.signs_refresh()
  lib.signs_joined()
  -- 0.15.1: a sign's lettering shows with Alt or without (apuesta, 20 dic 2026, Claude, after Jorge;
  -- docs/arte.md «Texto en el mundo»). The signs were just lettered again; what else was lettered
  -- Alt-only (the furnace board's title) keeps its flag in an older save, so it is set here.
  if (storage.letters_always or 0) < lib.LETTERS_ALWAYS then
    storage.letters_migrated = {n = lib.letters_always(), tick = game.tick}
  end
  storage.letters_always = lib.LETTERS_ALWAYS
end)

script.on_event(defines.events.on_chunk_generated, function(event)
  mapgen.on_chunk_generated(event)
  act2.terrain.on_chunk_generated(event)
  act3_terrain.on_chunk_generated(event)
  act4_terrain.on_chunk_generated(event)
  lib.signs_chunk(event)
end)

-- A chapter start (blind play only: tools/factorio/chapter.py): the save was built with acts I
-- and II done and the player's character left standing where the chapter begins. The first
-- player to join takes that character over, with what it carries.
local function take_chapter(player)
  if level.level_name ~= "blind-play" then return false end
  local C = storage.chapter
  local c = C and C.stand_in
  if not (c and c.valid) or C.taken then return false end
  local old = player.character
  local ok = pcall(function() player.set_controller{type = defines.controllers.character, character = c} end)
  if not ok or player.character ~= c then
    -- move what it carries instead
    player.teleport(c.position, c.surface)
    local from, to = c.get_main_inventory(), player.get_main_inventory()
    if from and to then
      for i = 1, #from do if from[i].valid_for_read then to.insert(from[i]) end end
    end
    c.destroy()
  elseif old and old.valid then
    old.destroy()
  end
  C.taken = player.index
  C.stand_in = nil
  -- seen already, long ago: no survey map over the screen at the start
  storage.map_shown = storage.map_shown or {}
  storage.map_shown[player.index] = true
  return true
end

script.on_event(defines.events.on_player_created, function(event)
  local player = game.get_player(event.player_index)
  if not take_chapter(player) then bring_to_valley(player) end
  lib.ensure_toggle(player)
  give_debug_kit(player)
  if level.level_name ~= "player-test" then valley_map.first(player) end
  lib.signs_joined()
end)

-- Company signs: their words are translated for the first player in the game (lib.sign)
script.on_event(defines.events.on_string_translated, lib.on_string_translated)
script.on_event(defines.events.on_player_joined_game, function() lib.signs_joined() end)

-- A new window size or UI scale: the Valley map fits itself again (GUI only, the same on every machine)
script.on_event(defines.events.on_player_display_resolution_changed, valley_map.on_display_changed)
script.on_event(defines.events.on_player_display_scale_changed, valley_map.on_display_changed)
-- and its language: the picture in the player's language (LuaPlayer.locale is "en" until this event)
if defines.events.on_player_locale_changed then
  script.on_event(defines.events.on_player_locale_changed, valley_map.on_locale_changed)
end
if defines.events.on_player_display_density_scale_changed then
  script.on_event(defines.events.on_player_display_density_scale_changed, valley_map.on_display_changed)
end

script.on_event(defines.events.on_player_respawned, function(event)
  bring_to_valley(game.get_player(event.player_index))
end)

-- A death is never silent (v0.14.1, scripts/death.lua): what killed you, where, a pin on the corpse
script.on_event(defines.events.on_pre_player_died, function(event)
  if BAKE then return end
  death.on_pre_player_died(event)
end)
script.on_event(defines.events.on_player_died, function(event)
  if BAKE then return end
  death.on_player_died(event)
end)

local function on_built(event)
  local e = event.entity or event.destination
  if not (e and e.valid) then return end
  if e.type == "rail-signal" or e.type == "rail-chain-signal" then sig.on_built(event) return end
  if e.type == "locomotive" then lib.enqueue("m7") return end
  if e.type == "train-stop" then act2.village.on_built_stop(e) return end
  if e.type == "entity-ghost" then epilogue.upcast.on_ghost(event) return end
  if e.type == "assembling-machine" or e.type == "furnace" then
    epilogue.pad.on_built(e)
    epilogue.upcast.on_built(e)
  end
  washery.on_built(e)
  pumphouse.on_built(e)
  limekilns.on_built(e)
end

local build_filters = {
  {filter = "name", name = "toc-coal-washery"},
  {filter = "type", type = "locomotive"},
  {filter = "type", type = "train-stop"},
  {filter = "type", type = "pump"},
  {filter = "type", type = "mining-drill"},
  {filter = "type", type = "rail-signal"},
  {filter = "type", type = "rail-chain-signal"},
  -- the old launch pad's fuel house and Upcast's oxidiser plant (v0.13.0), and ghosts on Upcast
  {filter = "type", type = "assembling-machine"},
  {filter = "type", type = "entity-ghost"},
}
for _, ev in pairs({
  defines.events.on_built_entity,
  defines.events.on_robot_built_entity,
  defines.events.on_space_platform_built_entity,
  defines.events.script_raised_built,
  defines.events.script_raised_revive,
}) do
  if ev then script.on_event(ev, on_built, build_filters) end
end

-- The epilogue (v0.13.0): a rocket ordered up from the old pad, a player arriving on Upcast
script.on_event(defines.events.on_rocket_launch_ordered, function(event)
  if BAKE then return end
  epilogue.on_rocket_launch_ordered(event)
end)
script.on_event(defines.events.on_player_changed_surface, function(event)
  if BAKE then return end
  epilogue.on_player_changed_surface(event)
end)
-- slice 14 (v0.13.1): Upcast held, on its way, at Nauvis; the villages' pods landing; new planets
script.on_event(defines.events.on_space_platform_changed_state, function(event)
  if BAKE then return end
  epilogue.on_platform_state(event)
end)
script.on_event(defines.events.on_cargo_pod_delivered_cargo, function(event)
  if BAKE then return end
  epilogue.endings.on_delivered(event)
end)
script.on_event(defines.events.on_surface_created, function(event)
  if BAKE then return end
  epilogue.postcards.on_surface_created(event)
end)

script.on_event(defines.events.on_object_destroyed, function()
  washery.on_destroyed()
  pumphouse.on_destroyed()
  epilogue.pad.on_destroyed()
  epilogue.upcast.on_destroyed()
end)

local function on_gui_opened(event)
  if records.on_gui_opened(event) then return end
  if act4.on_gui_opened(event) then return end
  minor.on_gui_opened(event)
end
script.on_event(defines.events.on_gui_opened, on_gui_opened)

-- Signal ruins (Hollow Cross in act II): the engine in scripts/signals.
local sig_filter = {{filter = "type", type = "rail-signal"}, {filter = "type", type = "rail-chain-signal"}}
for _, ev in pairs(sig.events().removed) do script.on_event(ev, sig.on_removed, sig_filter) end
script.on_event(defines.events.on_player_rotated_entity, sig.on_rotated)
script.on_event(defines.events.on_entity_damaged, sig.on_damaged,
  {{filter = "name", name = "toc-ghost-locomotive"}, {filter = "name", name = "toc-ghost-wagon"}})
script.on_event(defines.events.on_player_driving_changed_state, sig.on_driving)
script.on_nth_tick(sig.POLL, function()
  if BAKE then return end
  sig.on_tick()
  sig.on_later()
end)

script.on_nth_tick(60, function()
  if BAKE then return end
  if storage.old_world then
    storage.old_world = nil
    lib.note({"toc-msg.old-save"})
  end
  if storage.start_tick and game.tick >= storage.start_tick + 30 * 60 then lib.enqueue("m1") end
  if storage.ruins and next(storage.ruins) then
    for _, mod in pairs(RUINS) do mod.tick() end
  end
  act2.tick()
  act3.tick()
  act4.tick()
  if storage.epilogue then epilogue.endings.steer_pods() end
  epilogue.tick()
  keys.tick()
  sig.on_second()
  lib.radio_pump()
  guide.tick()
  goals.tick()
  -- the arrival map, once the game knows the player's screen; last, so it opens over the radio
  -- and the start guide that open in the same second
  valley_map.tick()
end)

script.on_nth_tick(600, function()
  if BAKE then return end
  for _, mod in pairs(RUINS) do mod.upkeep() end
  epilogue.upkeep()
  death.upkeep()
  reminders.tick()
  records.tick()
end)

-- Act III: the player's first train into Saint Orrin is the LIVE turn (m28)
script.on_event(defines.events.on_train_changed_state, function(event)
  if BAKE then return end
  act3.on_train_changed_state(event)
end)

script.on_event(defines.events.on_resource_depleted, function(event)
  if BAKE then return end
  reminders.on_resource_depleted(event)
end)

local function on_gui_click(event)
  local el = event.element
  if not (el and el.valid) then return end
  local player = game.get_player(event.player_index)
  if act2.ask.on_gui_click(el, player) then return end
  if act2.works.on_gui_click(el, player) then return end
  if records.on_gui_click(el, player) then return end
  if goals.on_gui_click(el, player) then return end
  if act4.decision.on_gui_click(el, player) then return end
  if epilogue.endings.on_gui_click(el, player) then return end
  if el.name == "toc_radio_close" then
    lib.radio_frame(player).visible = false
  elseif el.name == "toc_radio_toggle" then
    if event.button == defines.mouse_button_type.right then
      lib.show_history(player, true) -- right-click: straight to the history
    else
      -- a window made by this click (a player who joined after the last message, as at a chapter
      -- start) opens: it would have been made visible and hidden in the same click
      local had = player.gui.screen.toc_radio
      local f = lib.radio_frame(player)
      f.visible = not (had and had.valid and had.visible) or false
    end
  elseif el.name == "toc_radio_history" then
    lib.show_history(player)
  elseif el.name == "toc_radio_map" then
    valley_map.toggle(player)
  elseif el.name == "toc_map_close" then
    valley_map.close(player)
  end
end
script.on_event(defines.events.on_gui_click, on_gui_click)

script.on_event(defines.events.on_gui_closed, function(event)
  local el = event.element
  if el and el.valid and el.name == "toc_valley_map" then el.destroy() end
  records.on_gui_closed(event)
  if event.entity then act2.village.refresh_entity(event.entity) end
end)

-- A village's goods shed says what it is short of the moment goods go in (scripts/act2/village.lua).
script.on_event(defines.events.on_player_fast_transferred, function(event)
  act2.village.refresh_entity(event.entity)
end)
script.on_event(defines.events.on_selected_entity_changed, function(event)
  local player = game.get_player(event.player_index)
  if player and player.selected then
    act2.village.refresh_entity(player.selected)
    epilogue.on_selected(player)
  end
  -- the Halt zone on the ground while pointing at a halt sign or a stop (act2/village.lua)
  pcall(act2.village.update_zone_views)
end)

script.on_event(defines.events.on_player_cursor_stack_changed, function()
  pcall(act2.village.update_zone_views)
end)

---------------------------------------------------------------------------
-- Commands. /toc-map, /toc-radio, /toc-ledger and /toc-board are for players; everything
-- else (teleports, state, wake, feed...) only in the test scenarios (DEBUG), since 0.15.0.
---------------------------------------------------------------------------
commands.add_command("toc-map", {"toc-cmd.toc-map"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if player then valley_map.toggle(player) end
end)

commands.add_command("toc-radio", {"toc-cmd.toc-radio"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if player then
    lib.show_history(player, true)
  end
end)

local function goto_place(player, where)
  local surface = game.surfaces[SURFACE]
  if not (player and surface) then return end
  local yard_id = yard and yard.pick(where)
  if yard_id and yard.has(yard_id) then
    yard.goto_ruin(player, yard_id)
    return
  end
  if where == "upcast" then -- Upcast Station: onto its hub (the character rides in it)
    local plat = epilogue.upcast.platform()
    local s = plat and plat.surface
    if not s then player.print({"toc-msg.unknown-place"}) return end
    pcall(player.teleport, {0, 4}, s)
    return
  end
  local target
  if where == "gorge" then -- the strait and its causeway
    target = {x = lib.layout.causeway.from.x - 40, y = lib.layout.causeway.from.y + 8}
  elseif where and where:match("^plate%-") then -- a Company plate: /toc-goto plate-iron-1
    target = records.where(where:sub(7))
  elseif act2.goto_target(where) then
    target = act2.goto_target(where)
  elseif act3.goto_target(where) then
    target = act3.goto_target(where)
  elseif act4.goto_target(where) then
    target = act4.goto_target(where)
  else
    local r = lib.find_ruin(where or "washery")
    if r then target = {x = r.x, y = r.y + r.h / 2 + 4} end
  end
  if not target then
    player.print({"toc-msg.unknown-place"})
    return
  end
  local pos = surface.find_non_colliding_position("character", target, 20, 1)
  if pos then player.teleport(pos, surface) end
end

commands.add_command("toc-ledger", {"toc-cmd.toc-ledger"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if player then records.toggle(player) end
end)

-- The way up when Enter by the ready rocket does not take the player (v0.13.0; docs/epilogo-spike.md):
-- in every scenario, since it only works by the woken pad with its rocket ready.
commands.add_command("toc-board", {"toc-cmd.toc-board"}, function(cmd)
  local player = game.get_player(cmd.player_index)
  if player then epilogue.board(player) end
end)

if DEBUG then
  yard.add_commands()
  commands.add_command("toc-goto", {"toc-cmd.toc-goto"}, function(cmd)
    goto_place(game.get_player(cmd.player_index), cmd.parameter)
  end)
  commands.add_command("toc-goto-washery", {"toc-cmd.toc-goto-washery"}, function(cmd)
    goto_place(game.get_player(cmd.player_index), "washery")
  end)

  commands.add_command("toc-status", {"toc-cmd.toc-status"}, function(cmd)
    local player = game.get_player(cmd.player_index)
    if not player then return end
    for _, mod in pairs(RUINS) do player.print(mod.status()) end
    for _, line in pairs(act2.status()) do player.print(line) end
    player.print(act3.status())
    player.print(act4.status())
    player.print(epilogue.status())
    player.print({"toc-msg.status-radio", #storage.radio.log, #storage.radio.queue})
    player.print("keys: " .. keys.status())
    player.print(records.status())
  end)
  commands.add_command("toc-feed", {"toc-cmd.toc-feed"}, function(cmd)
    -- /toc-feed act4: Number One's bunkers and gas tank full
    if cmd.parameter == "act4" then
      local player = cmd.player_index and game.get_player(cmd.player_index)
      act4.furnace.feed()
      if player then player.print(act4.status()) end
      return
    end
    act2.village.debug_feed(tonumber(cmd.parameter or "") or 200)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    if player then for _, l in pairs(act2.village.status_all()) do player.print(l) end end
  end)
  commands.add_command("toc-trust", {"toc-cmd.toc-trust"}, function(cmd)
    act2.village.add_trust(tonumber(cmd.parameter or "") or 500)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    if player then player.print({"toc-msg.trust-now", act2.village.trust()}) end
  end)
  -- /toc-record <id> beat|uncover (debug): skip a Company plate's wait
  commands.add_command("toc-record", {"toc-cmd.toc-record"}, function(cmd)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    local id, what = (cmd.parameter or ""):match("^(%S+)%s*(%S*)$")
    if not (id and records.BY_ID[id]) then
      if player then player.print({"toc-msg.record-usage"}) end
      return
    end
    if what == "beat" then records.beat(id) else records.uncover(id) end
    if player then player.print(records.status()) end
  end)
  -- /toc-decide finish|villages: the furnace lit (if it is not) and its decision taken, without the
  -- control's window or Morwen's question 5
  commands.add_command("toc-decide", {"toc-cmd.toc-decide"}, function(cmd)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    local what = cmd.parameter or ""
    if not act4.decision.ENDINGS[what] then
      if player then player.print({"toc-msg.decide-usage"}) end
      return
    end
    act4.decision.force(what)
    if player then player.print(act4.status()) end
  end)
  -- /toc-tide <0-100> holds the staithe's tide there (testing); /toc-tide alone lets it run again
  commands.add_command("toc-tide", {"toc-cmd.toc-tide"}, function(cmd)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    local S = storage.ruins and storage.ruins.staithe
    if not (S and S.built) then return end
    local n = tonumber(cmd.parameter or "")
    S.debug_tide = n and math.max(0, math.min(100, math.floor(n))) or nil
    if player then player.print({"toc-msg.tide-now", S.debug_tide and tostring(S.debug_tide) or "-"}) end
  end)
  local BY_NAME = {washery = washery, pumphouse = pumphouse, limekilns = limekilns, incline = incline, maestro = act2.maestro,
    wells = act3.wells, quay = act3.quay, staithe = act3.staithe, furnace = act4.furnace,
    launchpad = epilogue.pad, upcast = epilogue.upcast}
  -- /toc-epilogue [finish|villages]: the decision taken (the furnace lit first) and the epilogue started
  commands.add_command("toc-epilogue", {"toc-cmd.toc-epilogue"}, function(cmd)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    local what = cmd.parameter
    if what ~= "villages" then what = "finish" end
    epilogue.force_start(what)
    if player then player.print(epilogue.status()) end
  end)
  commands.add_command("toc-wake", {"toc-cmd.toc-wake"}, function(cmd)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    local what = cmd.parameter or ""
    local list = {}
    if what == "all" then
      list = {washery, pumphouse, limekilns, incline}
    elseif what == "halfway" or what == "halfway-loop" then
      -- the coast's signal ruin: open act III first if the Maestro is still asleep
      if not lib.is_awake("maestro") then pcall(act2.maestro.force_wake) end
      act3.open()
      sig.force_wake("halfway-loop")
      if player then player.print({"toc-msg.woken", what}) end
      return
    elseif what == "causeway" or what == "thornfell" then
      -- the Thornfell causeway rebuilt without asking (act III must be open for anyone to live there)
      if not lib.is_awake("maestro") then pcall(act2.maestro.force_wake) end
      act3.open()
      act2.works.force("thornfell-causeway")
      if player then player.print({"toc-msg.woken", what}) end
      return
    elseif what == "gate" then
      -- Number One's gate opened by its ore staithe: act III opened and the staithe woken first
      if not lib.is_awake("maestro") then pcall(act2.maestro.force_wake) end
      act3.open()
      if not lib.is_awake("staithe") then pcall(act3.staithe.force_wake) end
      act4.open_gate()
      if player then player.print({"toc-msg.woken", what}) end
      return
    elseif what == "nocauseway" or what == "number-one-causeway" then
      act2.works.force("number-one-causeway")
      if player then player.print({"toc-msg.woken", what}) end
      return
    elseif (what == "launchpad" or what == "upcast") and not epilogue.started() then
      epilogue.force_start("finish")
      list = {BY_NAME[what]}
    elseif BY_NAME[what] then
      list = {BY_NAME[what]}
    end
    if #list == 0 then
      if player then player.print({"toc-msg.wake-usage"}) end
      return
    end
    for _, m in pairs(list) do
      if not lib.is_awake(m.ID) then pcall(m.force_wake) end
    end
    if player then player.print({"toc-msg.woken", what}) end
  end)
end

-- "playthrough" (test-only mod): the real game (no kit, no debug commands) played from act I to
-- the victory by scripts/playthrough_test.lua under factorio --test-scenario:
-- tools/factorio/e2e_playthrough.py. "playthrough" ends "Finish the work"; "playthrough-villages"
-- the same game ending "Give it to the villages" (0.14.0).
if level.level_name == "playthrough" or level.level_name == "playthrough-villages" then
  require("scripts.playthrough_test").start({surface = SURFACE, on_gui_click = on_gui_click,
    ending = level.level_name == "playthrough-villages" and "villages" or "finish"})
end

-- "blind-play" (test-only mod): the real game played one turn at a time by an agent that sees
-- only what a player sees (tools/factorio/play.py; its driver is the test mod's control.lua, in
-- its own Lua state). Three doors, and nothing else: a click on one of our buttons goes to the
-- same handler a real click does, the chat lines we print are handed over, and opening an entity
-- goes to the same handler the game's on_gui_opened does (a headless test player gets no entity
-- windows, so the game never raises it: the furnace ledger, the archive boxes).
if level.level_name == "blind-play" then
  local heard = {}
  lib.on_print = function(player, msg) heard[#heard + 1] = {tick = game.tick, player = player.index, msg = msg} end
  remote.add_interface("toc_blind_play", {
    click = function(player_index, element, button)
      on_gui_click({element = element, player_index = player_index, name = defines.events.on_gui_click, tick = game.tick,
        button = button or defines.mouse_button_type.left, alt = false, control = false, shift = false})
    end,
    opened = function(player_index, entity)
      on_gui_opened({entity = entity, player_index = player_index, gui_type = defines.gui_type.entity,
        name = defines.events.on_gui_opened, tick = game.tick})
    end,
    -- the victory screen as the game showed it (v0.14.4): its texts, and whether play goes on
    ending = function()
      local s = storage.epilogue
      if not (s and s.screen) then return nil end
      return {tick = s.screen, info = s.screen_info, ok = s.screen_ok, finished = game.finished,
        continuing = game.finished_but_continuing}
    end,
    heard_since = function(player_index, tick)
      local out = {}
      for _, h in ipairs(heard) do
        if h.tick >= tick and h.player == player_index then out[#out + 1] = {tick = h.tick, msg = h.msg} end
      end
      return out
    end,
  })
end

if level.level_name == "player-test" then
  require("scripts.player_test").start({
    lib = lib, goto_place = goto_place, on_gui_click = on_gui_click, surface = SURFACE, capsule = CAPSULE, valley_map = valley_map,
  })
end
