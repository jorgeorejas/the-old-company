-- The Old Company · the signal yard
--
-- A flat surface with signal ruins side by side, for the ones that are not in
-- the Valley yet (acts III-IV). Two users:
--   * the debug scenario (act-1-debug, test-only mod): /toc-goto tallymans|longwall|halfway
--     builds the yard the first time and takes you there;
--   * the automatic test scenario "signal-ruins" (tools/factorio/test-mod),
--     which builds all four ruins at start.
-- Specs must be registered with the engine when the file loads (not only when
-- the yard is built), so a saved game finds them again: call M.register.
local lib = require("scripts.lib")
local engine = require("scripts.signals.engine")

local M = {}

M.SURFACE = "toc-signal-yard"
M.SPACING = 640   -- the widest ruin (Halfway Loop) runs 281 tiles each way
M.KIT = {{"rail-signal", 12}, {"rail-chain-signal", 12}, {"rail", 50}}

local specs = {}

function M.register(list)
  specs = list
  for _, spec in ipairs(list) do engine.register(spec) end
end

function M.has(id)
  for _, spec in ipairs(specs) do if spec.id == id then return true end end
  return false
end

local function origin(i) return {x = (i - 1) * M.SPACING, y = 0} end

local function surface()
  local s = game.surfaces[M.SURFACE]
  if s then return s end
  local mgs = {
    seed = 1927,
    width = 2 * (M.SPACING * 4 + 400),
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
  s = game.create_surface(M.SURFACE, mgs)
  pcall(function() s.always_day = true end)
  return s
end

-- Build the yard (once): every registered spec in its slot.
function M.build()
  local s = surface()
  local all = engine.ruins()
  local todo = {}
  for i, spec in ipairs(specs) do
    if not all[spec.id] then todo[#todo + 1] = i end
  end
  if #todo == 0 then return s end
  for _, i in ipairs(todo) do s.request_to_generate_chunks(origin(i), 10) end
  s.force_generate_chunk_requests()
  for _, i in ipairs(todo) do engine.place(s, specs[i], origin(i)) end
  pcall(game.forces["player"].chart, s, {{-200, -200}, {M.SPACING * #specs, 200}})
  for _, t in pairs({"railway", "automated-rail-transportation", "rail-signals"}) do lib.grant_tech(t) end
  storage.yard_built = true
  return s
end

function M.give_kit(player)
  storage.yard_kit = storage.yard_kit or {}
  if storage.yard_kit[player.index] then return end
  storage.yard_kit[player.index] = true
  for _, it in pairs(M.KIT) do pcall(function() player.insert{name = it[1], count = it[2]} end) end
  player.print({"", "[color=0.6,0.6,0.6]", {"toc-sig.welcome"}, "[/color]"})
end

-- Teleport next to a signal ruin's box (any placed ruin, Valley ones too).
function M.goto_ruin(player, id)
  if M.has(id) then M.build() end
  local R = engine.ruins()[id]
  local spec = engine.spec(id)
  if not (player and R and spec) then return false end
  local s = game.surfaces[R.surface]
  local target = {x = R.ox + spec.box.x, y = R.oy + spec.box.y + 4}
  local pos = s.find_non_colliding_position("character", target, 20, 1) or target
  player.teleport(pos, s)
  if s.name == M.SURFACE then M.give_kit(player) end
  return true
end

-- "1".."n" in the engine's order, a ruin id, or a short name (tallymans, longwall, halfway…)
function M.pick(param)
  param = param or ""
  local _, order = engine.ruins()
  local n = tonumber(param)
  if n and order[n] then return order[n] end
  for _, spec in ipairs(specs) do
    if spec.id == param or spec.id:sub(1, #param) == param and #param >= 4 then return spec.id end
  end
  for _, id in ipairs(order) do
    if id == param or id:sub(1, #param) == param and #param >= 4 then return id end
  end
end

-- /toc-sig-goto, /toc-sig-status, /toc-sig-wake
function M.add_commands()
  commands.add_command("toc-sig-goto", {"toc-cmd.toc-sig-goto"}, function(cmd)
    local player = cmd.player_index and game.get_player(cmd.player_index)
    if not player then return end
    local id = M.pick(cmd.parameter or (specs[1] and specs[1].id))
    if not (id and M.goto_ruin(player, id)) then player.print({"toc-sig.which"}) end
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
    if cmd.parameter == "all" then list = order else list = {M.pick(cmd.parameter)} end
    for _, id in pairs(list) do engine.force_wake(id) end
    if player then player.print({"toc-msg.woken", cmd.parameter or "?"}) end
  end)
end

return M
