-- The Old Company · "signal ruins" scenario
--
-- A flat yard with the four signal ruins side by side, to play them before they
-- move into the Valley (acts II-IV). The mod's control.lua hands over to this
-- file when the scenario is "signal-ruins", so nothing of Act I runs here.
local lib = require("scripts.lib")
local engine = require("scripts.signals.engine")
local ruins = require("scripts.signals.ruins")
require("scripts.signals.radio")

local SURFACE = "toc-signal-yard"
local SPACING = 640   -- the widest ruin (Halfway Loop) runs 281 tiles each way

for _, spec in ipairs(ruins.list) do engine.register(spec) end

local function origin(i) return {x = (i - 1) * SPACING, y = 0} end

local function yard_surface()
  local s = game.surfaces[SURFACE]
  if s then return s end
  local mgs = {
    seed = 1927,
    width = 2 * (SPACING * #ruins.list + 400),
    height = 640,
    starting_area = "none",
    peaceful_mode = true,
    no_enemies_mode = true,
    default_enable_all_autoplace_controls = false,
    autoplace_controls = {},
    autoplace_settings = {
      tile = {treat_missing_as_default = false, settings = {["grass-1"] = {}}},
      entity = {treat_missing_as_default = false, settings = {}},
      decorative = {treat_missing_as_default = false, settings = {}},
    },
    cliff_settings = {name = "cliff", cliff_elevation_0 = 1024, cliff_elevation_interval = 10, richness = 0},
  }
  s = game.create_surface(SURFACE, mgs)
  pcall(function() s.always_day = true end)
  return s
end

local function setup()
  local s = yard_surface()
  for i = 1, #ruins.list do
    local o = origin(i)
    s.request_to_generate_chunks(o, 10)
  end
  s.force_generate_chunk_requests()
  for i, spec in ipairs(ruins.list) do
    engine.place(s, spec, origin(i))
  end
  storage.yard_built = true
  local force = game.forces["player"]
  pcall(force.set_spawn_position, {0, 60}, s)
  pcall(force.chart, s, {{-200, -200}, {SPACING * #ruins.list, 200}})
  for _, t in pairs({"railway", "automated-rail-transportation", "rail-signals"}) do
    lib.grant_tech(t)
  end
end

local KIT = {{"rail-signal", 12}, {"rail-chain-signal", 12}, {"rail", 50}}

local function welcome(player)
  if not (player and player.valid) then return end
  local s = game.surfaces[SURFACE]
  if not s then return end
  if player.surface ~= s then
    local pos = s.find_non_colliding_position("character", {0, 60}, 30, 1) or {0, 60}
    player.teleport(pos, s)
  end
  storage.kit = storage.kit or {}
  if not storage.kit[player.index] then
    storage.kit[player.index] = true
    for _, it in pairs(KIT) do pcall(function() player.insert{name = it[1], count = it[2]} end) end
    player.print({"", "[color=0.6,0.6,0.6]", {"toc-sig.welcome"}, "[/color]"})
  end
  lib.ensure_toggle(player)
end

script.on_init(function()
  storage.radio = storage.radio or {queue = {}, queued = {}, sent = {}, log = {}, last_tick = -1}
  storage.ruins = storage.ruins or {}
  storage.radio_gap_ticks = 60 * 60
  local fp = remote.interfaces["freeplay"]
  if fp then
    if fp["set_disable_crashsite"] then pcall(remote.call, "freeplay", "set_disable_crashsite", true) end
    if fp["set_skip_intro"] then pcall(remote.call, "freeplay", "set_skip_intro", true) end
  end
  setup()
  for _, p in pairs(game.players) do welcome(p) end
end)


script.on_event(defines.events.on_player_created, function(e) welcome(game.get_player(e.player_index)) end)
script.on_event(defines.events.on_player_respawned, function(e) welcome(game.get_player(e.player_index)) end)

local ev = engine.events()
local signal_filter = {{filter = "type", type = "rail-signal"}, {filter = "type", type = "rail-chain-signal"}}
for _, id in pairs(ev.built) do script.on_event(id, engine.on_built, signal_filter) end
for _, id in pairs(ev.removed) do script.on_event(id, engine.on_removed, signal_filter) end
script.on_event(defines.events.on_player_rotated_entity, engine.on_rotated)
script.on_event(defines.events.on_entity_damaged, engine.on_damaged,
  {{filter = "name", name = "toc-ghost-locomotive"}, {filter = "name", name = "toc-ghost-wagon"}})
script.on_event(defines.events.on_player_driving_changed_state, engine.on_driving)

script.on_nth_tick(engine.POLL, function()
  engine.on_tick()
  engine.on_later()
end)

script.on_nth_tick(60, function()
  engine.on_second()
  lib.radio_pump()
end)

script.on_event(defines.events.on_gui_click, function(event)
  local el = event.element
  if not (el and el.valid) then return end
  local player = game.get_player(event.player_index)
  if el.name == "toc_radio_close" then
    lib.radio_frame(player).visible = false
  elseif el.name == "toc_radio_toggle" then
    if event.button == defines.mouse_button_type.right then
      lib.show_history(player, true)
    else
      local f = lib.radio_frame(player)
      f.visible = not f.visible
    end
  elseif el.name == "toc_radio_history" then
    lib.show_history(player)
  end
end)

---------------------------------------------------------------------------
-- commands
---------------------------------------------------------------------------
local function pick(param)
  local _, order = engine.ruins()
  local n = tonumber(param or "")
  if n and order[n] then return order[n] end
  for _, id in ipairs(order) do if id == param then return id end end
end

commands.add_command("toc-sig-goto", {"toc-cmd.toc-sig-goto"}, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  local id = pick(cmd.parameter or "1")
  if not (player and id) then if player then player.print({"toc-sig.which"}) end return end
  local spec = engine.spec(id)
  local all = engine.ruins()
  local R = all[id]
  local s = game.surfaces[R.surface]
  local target = {x = R.ox + spec.box.x, y = R.oy + spec.box.y + 4}
  local pos = s.find_non_colliding_position("character", target, 20, 1) or target
  player.teleport(pos, s)
end)

commands.add_command("toc-sig-status", {"toc-cmd.toc-sig-status"}, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  local all, order = engine.ruins()
  for _, id in ipairs(order) do
    local line = engine.status_line(all[id])
    if player then player.print(line) else rcon.print(serpent.line(line)) end
  end
end)

commands.add_command("toc-sig-wake", {"toc-cmd.toc-sig-wake"}, function(cmd)
  local player = cmd.player_index and game.get_player(cmd.player_index)
  local _, order = engine.ruins()
  local list = {}
  if cmd.parameter == "all" then list = order else list = {pick(cmd.parameter)} end
  for _, id in pairs(list) do engine.force_wake(id) end
  if player then player.print({"toc-msg.woken", cmd.parameter or "?"}) end
end)

-- For the headless test (tools/factorio): remote calls into the engine.
remote.add_interface("toc_signals", {
  status = function()
    local all, order = engine.ruins()
    local out = {}
    for _, id in ipairs(order) do
      local R = all[id]
      out[#out + 1] = {id = id, state = R.state, runs = R.runs, fails = R.fails, last_fail = R.last_fail,
        build_errors = R.build_errors or 0, done = R.run and R.run.done or 0, total = R.run and R.run.total or 0,
        failed = R.run and R.run.failed or nil, levers = R.levers, signals = engine.count_signals(R),
        last_fail_at = R.last_fail_at, last_fail_run_s = R.last_fail_run_s, awake_tick = R.awake_tick,
        run_s = R.run and math.floor((game.tick - R.run.start) / 60) or nil}
    end
    return out
  end,
  solve = function(id) return engine.apply_solution(id) end,
  -- Test only: run the tests with no player near (a headless server has none).
  always_run = function(on)
    storage.sig = storage.sig or {ruins = {}, order = {}}
    storage.sig.always_run = on and true or nil
  end,
  origin = function(id)
    local all = engine.ruins()
    local R = all[id]
    return R and {x = R.ox, y = R.oy, surface = R.surface}
  end,
})
