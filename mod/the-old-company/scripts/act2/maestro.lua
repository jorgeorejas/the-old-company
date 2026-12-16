-- Closing ruin of Act II: the Maestro Pit headframe, in Cwm Doran.
-- "The winder at the Maestro reads the cage. Send it something it recognises and it'll pull."
-- Puzzle (first circuit ruin): the Company's wire from the cage to the winder is cut.
-- The shift board says what the cage must carry. The winder pulls only when the signals
-- it reads on its wires are exactly what the board asks for, nothing more.
-- Three shifts (coal, lamps for the night shift, coal) and the pit wakes.
local lib = require("scripts.lib")
local L = require("layout-act2")

local M = {}
M.ID = "maestro"
local R0
for _, r in pairs(L.ruins) do if r.id == M.ID then R0 = r end end
M.RUIN = R0

local CAGE = {x = R0.x - 6, y = R0.y + 2}
local WINDER = {x = R0.x + 9.5, y = R0.y + 2.5}
local BOARD = {x = R0.x + 9.5, y = R0.y - 3.5}
local SHAFT = {x = R0.x - 6, y = R0.y - 6}

-- The shifts the board asks for, in order.
local SHIFTS = {
  {label = "toc-place.maestro-day", want = {coal = 50}},
  {label = "toc-place.maestro-night", want = {["small-lamp"] = 5}},
  {label = "toc-place.maestro-day", want = {coal = 50}},
}
M.SHIFTS = SHIFTS
local RUN_TICKS = 8 * 60

local function R() return lib.ruin(M.ID) end

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------
function M.build(surface)
  local S = R()
  if S.built then return end
  S.built = true
  local box = lib.ruin_box(R0, 1)
  lib.clear_floor(surface, box)
  local all = {}
  local function add(e) if e then all[#all + 1] = e end return e end

  -- Winding house: stone walls around the winder and the board, door to the west.
  for dx = -4, 4 do
    for _, dy in pairs({-6, 6}) do add(lib.make(surface, "stone-wall", {WINDER.x + dx, WINDER.y + dy - 3})) end
  end
  for dy = -5, 5 do
    add(lib.make(surface, "stone-wall", {WINDER.x + 4, WINDER.y + dy - 3}))
    if math.abs(dy) > 1 then add(lib.make(surface, "stone-wall", {WINDER.x - 4, WINDER.y + dy - 3})) end
  end
  -- Headframe legs around the shaft (decor).
  for _, d in pairs({{-3, -3}, {3, -3}, {-3, 3}, {3, 3}}) do
    add(lib.make(surface, "stone-wall", {SHAFT.x + d[1], SHAFT.y + d[2]}))
  end
  for _, e in pairs(all) do lib.lock(e) end

  S.cage = lib.make(surface, "toc-maestro-cage", CAGE)
  S.winder = lib.make(surface, "toc-maestro-winder", WINDER)
  S.board = lib.make(surface, "toc-maestro-board", BOARD)
  for _, e in pairs({S.cage, S.winder, S.board}) do
    if e then
      lib.set(e, "minable_flag", false)
      lib.set(e, "destructible", false)
    end
  end
  if S.winder then
    lib.set(S.winder, "custom_status", {diode = defines.entity_status_diode.red, label = {"entity-status.toc-dormant"}})
  end

  -- The shaft: a dark square, the rope and a cut wire from the cage towards the winder.
  lib.draw("draw_rectangle", {surface = surface, filled = true, color = {0.04, 0.04, 0.05, 1},
    left_top = {SHAFT.x - 2, SHAFT.y - 2}, right_bottom = {SHAFT.x + 2, SHAFT.y + 2}, draw_on_ground = true})
  lib.draw("draw_line", {surface = surface, color = {0.5, 0.45, 0.38, 0.9}, width = 2,
    from = {SHAFT.x, SHAFT.y}, to = {WINDER.x - 4, WINDER.y - 3}})
  lib.draw("draw_line", {surface = surface, color = {0.75, 0.2, 0.15, 0.9}, width = 1.5, dash_length = 0.3, gap_length = 0.2,
    from = {CAGE.x + 1, CAGE.y}, to = {CAGE.x + 6, CAGE.y + 0.5}})
  lib.draw("draw_line", {surface = surface, color = {0.75, 0.2, 0.15, 0.9}, width = 1.5, dash_length = 0.3, gap_length = 0.2,
    from = {WINDER.x - 5.5, WINDER.y + 0.3}, to = {WINDER.x - 0.6, WINDER.y}})

  lib.label(surface, {"toc-place.maestro"}, {R0.x, R0.y - R0.h / 2 - 1.5}, 2.5)
  lib.label(surface, {"toc-place.maestro-cage"}, {CAGE.x, CAGE.y - 1.8}, 1)
  lib.label(surface, {"toc-place.maestro-winder"}, {WINDER.x, WINDER.y + 1.4}, 1)
  S.entities, S.state, S.shift = all, "dormant", 1
  M.show_board()
end

---------------------------------------------------------------------------
-- The shift board
---------------------------------------------------------------------------
function M.show_board()
  local S = R()
  local shift = SHIFTS[math.min(S.shift or 1, #SHIFTS)]
  if S.board and S.board.valid then
    pcall(function()
      local cb = S.board.get_or_create_control_behavior()
      local sec = cb.get_section(1) or cb.add_section()
      local i = 1
      for name, n in pairs(shift.want) do
        sec.set_slot(i, {value = {type = "item", name = name, quality = "normal"}, min = n})
        i = i + 1
      end
      for k = i, 4 do pcall(sec.clear_slot, k) end
    end)
  end
  for _, o in pairs(S.board_marks or {}) do lib.destroy_render(o) end
  S.board_marks = {}
  if S.state == "awake" then return end
  local surface = lib.surface()
  local x = BOARD.x - 1.2
  S.board_marks[#S.board_marks + 1] = lib.draw("draw_text", {text = {shift.label}, surface = surface,
    target = {BOARD.x, BOARD.y - 2.2}, color = {0.95, 0.85, 0.6, 1}, scale = 1, alignment = "center"})
  for name, n in pairs(shift.want) do
    S.board_marks[#S.board_marks + 1] = lib.draw("draw_sprite", {sprite = "item/" .. name, surface = surface,
      target = {x, BOARD.y - 1.1}, x_scale = 0.7, y_scale = 0.7})
    S.board_marks[#S.board_marks + 1] = lib.draw("draw_text", {text = tostring(n), surface = surface,
      target = {x + 0.5, BOARD.y - 1.5}, color = {1, 1, 1, 1}, scale = 1})
    x = x + 1.6
  end
end

---------------------------------------------------------------------------
-- What the winder reads
---------------------------------------------------------------------------
local function read_winder(S)
  local got, wired = {}, false
  for _, id in pairs({defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green}) do
    local ok, net = pcall(S.winder.get_circuit_network, id)
    if ok and net then
      wired = true
      for _, s in pairs(net.signals or {}) do
        local k = (s.signal.type or "item") .. "/" .. s.signal.name
        got[k] = (got[k] or 0) + s.count
      end
    end
  end
  return got, wired
end

local function matches(got, want)
  local n = 0
  for k, v in pairs(got) do
    if v ~= 0 then
      n = n + 1
      local name = k:match("^item/(.+)$")
      if not name or want[name] ~= v then return false end
    end
  end
  local m = 0
  for _ in pairs(want) do m = m + 1 end
  return n == m
end
M.matches = matches

---------------------------------------------------------------------------
-- A run of the cage
---------------------------------------------------------------------------
local function start_run(S)
  S.run_start, S.run_end = game.tick, game.tick + RUN_TICKS
  lib.set(S.cage, "operable", false)
  S.cage_mark = lib.draw("draw_rectangle", {surface = lib.surface(), filled = true, color = {0.45, 0.4, 0.32, 1},
    left_top = {SHAFT.x - 0.9, SHAFT.y - 0.9}, right_bottom = {SHAFT.x + 0.9, SHAFT.y + 0.9}})
  if S.winder and S.winder.valid then
    lib.set(S.winder, "custom_status", {diode = defines.entity_status_diode.green, label = {"entity-status.toc-winding"}})
  end
  for _, player in pairs(game.connected_players) do
    if player.surface.name == lib.SURFACE and lib.dist(player.position, R0) < 80 then
      lib.sound(player, {"utility/build_large", "utility/build_medium"})
    end
  end
end

local function move_cage(S)
  if not S.cage_mark then return end
  local p = (game.tick - S.run_start) / RUN_TICKS
  local s = 0.9 * math.abs(1 - 2 * p) + 0.1 -- shrinks going down, grows coming up
  pcall(function()
    S.cage_mark.left_top = {SHAFT.x - s, SHAFT.y - s}
    S.cage_mark.right_bottom = {SHAFT.x + s, SHAFT.y + s}
  end)
end

local function finish_run(S)
  lib.destroy_render(S.cage_mark); S.cage_mark = nil
  S.run_end, S.run_start = nil, nil
  local inv = S.cage.get_inventory(defines.inventory.chest)
  local shift = SHIFTS[S.shift]
  inv.clear()
  -- what comes back up: coal from the day shift, nothing from the night one
  if shift.want.coal then pcall(inv.insert, {name = "coal", count = 200}) end
  lib.set(S.cage, "operable", true)
  if S.winder and S.winder.valid then
    lib.set(S.winder, "custom_status", {diode = defines.entity_status_diode.yellow, label = {"entity-status.toc-stirring"}})
  end
  S.state = "stirring"
  S.shift = S.shift + 1
  if S.shift > #SHIFTS then M.wake() else M.show_board() end
end

function M.wake()
  local S = R()
  if S.state == "awake" then return end
  S.shift = #SHIFTS + 1
  lib.wake_all(S)
  for _, e in pairs({S.cage, S.winder, S.board}) do if e and e.valid then lib.wake(e); lib.set(e, "minable_flag", false) end end
  if S.winder and S.winder.valid then lib.set(S.winder, "custom_status", nil) end
  M.show_board()
  lib.enqueue("m26")
  lib.note({"toc-msg.act2-end"})
end
M.force_wake = M.wake

function M.tick()
  local S = R()
  if not S.built then return end
  lib.watch(M.ID, R0, nil, "m24", "m25")
  -- The Company left its wiring behind: finding the pit gives the circuit network.
  if S.discovered_tick and not S.wires_given then
    S.wires_given = true
    -- Company key: the circuit network leaves the lab until the pit is found
    local t = game.forces["player"].technologies["circuit-network"]
    local had = t and t.researched
    lib.grant_tech("circuit-network")
    if t and not had and t.researched then lib.note({"toc-msg.maestro-wires"}) end
  end
  if S.state == "awake" then return end
  if not (S.cage and S.cage.valid and S.winder and S.winder.valid) then return end
  if S.run_end then
    if game.tick >= S.run_end then finish_run(S) else move_cage(S) end
    return
  end
  local got, wired = read_winder(S)
  S.wired = wired
  if wired and matches(got, SHIFTS[S.shift].want) then start_run(S) end
end

function M.status()
  local S = R()
  return {"toc-msg.status-maestro", {"toc-state." .. (S.state or "dormant")}, math.min(S.shift or 1, #SHIFTS + 1) - 1, #SHIFTS,
    tostring(S.wired == true)}
end

return M
