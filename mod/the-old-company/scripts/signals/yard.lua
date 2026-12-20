-- The Old Company · "signal-ruins" test scenario
--
-- The four signal ruins side by side on the yard (scripts/signals/yard_world.lua),
-- for tools/factorio/e2e_signals.py. The scenario lives in the test-only mod
-- (tools/factorio/test-mod), so players never see it; to try the ruins, use
-- the debug scenario (act-1-debug, also in the test mod) and /toc-goto tallymans|longwall|halfway. The mod's
-- control.lua hands over to this file, so nothing of Act I runs here.
local lib = require("scripts.lib")
local engine = require("scripts.signals.engine")
local ruins = require("scripts.signals.ruins")
require("scripts.signals.radio")
-- a test scenario: the engine's own lines about each failed run go to the log
engine.debug = true

local yard = require("scripts.signals.yard_world")

yard.register(ruins.list)

local function setup()
  local s = yard.build()
  pcall(game.forces["player"].set_spawn_position, {0, 60}, s)
end

local function welcome(player)
  if not (player and player.valid) then return end
  local s = game.surfaces[yard.SURFACE]
  if not s then return end
  if player.surface ~= s then
    local pos = s.find_non_colliding_position("character", {0, 60}, 30, 1) or {0, 60}
    player.teleport(pos, s)
  end
  yard.give_kit(player)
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
yard.add_commands()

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
        layout = R.layout,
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
