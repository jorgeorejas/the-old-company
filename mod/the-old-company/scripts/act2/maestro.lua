-- The Maestro Pit headframe, in Cwm Doran: the last act goal of act II (the act ends from the
-- act goals, scripts/goals.lua, once every goal is done; since 0.9.9 not here).
-- "The winder at the Maestro reads the cage. Send it something it recognises and it'll pull."
-- Puzzle (first circuit ruin): the Company's wire from the cage to the winder is cut.
-- The shift board says what the cage must carry. The winder pulls only when the cage's own
-- network carries exactly what the board asks for, nothing more (M.check).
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
M.COAL_UP = 200 -- coal the cage brings back up from a day shift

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

  -- The shaft: its mouth in a timber collar (a rendered prop, fourth pass: a black square read as a
  -- missing texture), the rope and a cut wire from the cage towards the winder.
  S.shaft_mouth = M.draw_shaft(surface)
  lib.draw("draw_line", {surface = surface, color = {0.5, 0.45, 0.38, 0.9}, width = 2,
    from = {SHAFT.x, SHAFT.y}, to = {WINDER.x - 4, WINDER.y - 3}})
  lib.draw("draw_line", {surface = surface, color = {0.75, 0.2, 0.15, 0.9}, width = 1.5, dash_length = 0.3, gap_length = 0.2,
    from = {CAGE.x + 1, CAGE.y}, to = {CAGE.x + 6, CAGE.y + 0.5}})
  lib.draw("draw_line", {surface = surface, color = {0.75, 0.2, 0.15, 0.9}, width = 1.5, dash_length = 0.3, gap_length = 0.2,
    from = {WINDER.x - 5.5, WINDER.y + 0.3}, to = {WINDER.x - 0.6, WINDER.y}})

  -- the pit's name on its Company board; the cage and the winder name themselves on hover, as
  -- any machine does (second pass, 19 dic 2026, Claude: "cage" and "winder" read as debug tags)
  lib.sign(surface, {"toc-place.maestro"}, {R0.x, R0.y - R0.h / 2 - 1.5})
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
  if S.state == "awake" then
    lib.unsign("maestro-shift")
    if S.board and S.board.valid then lib.set(S.board, "custom_status", nil) end
    return
  end
  if not (S.board and S.board.valid) then return end
  -- the shift order: on the board's hover, "Day shift: 50 [coal]", and over the board in Alt-mode
  -- the icon of each thing it wants, as the game marks what a machine makes (second pass, 19 dic
  -- 2026, Claude: the order with its figure was lettered on a sign)
  lib.unsign("maestro-shift")
  local want = ""
  for name, n in pairs(shift.want) do
    want = want == "" and {"toc-maestro.shift-want", n, name} or {"toc-maestro.shift-and", want, {"toc-maestro.shift-want", n, name}}
  end
  lib.set(S.board, "custom_status", {diode = defines.entity_status_diode.yellow,
    label = {"toc-maestro.shift-order", {shift.label}, want}})
  local names = {}
  for name in pairs(shift.want) do names[#names + 1] = name end
  table.sort(names)
  for i, name in ipairs(names) do
    local o = lib.draw("draw_sprite", {sprite = "item/" .. name, surface = S.board.surface,
      target = {entity = S.board, offset = {(i - (#names + 1) / 2) * 0.55, -0.15}}, x_scale = 0.45, y_scale = 0.45,
      only_in_alt_mode = true})
    if o then S.board_marks[#S.board_marks + 1] = o end
  end
end

---------------------------------------------------------------------------
-- What the winder reads
---------------------------------------------------------------------------
-- Since 0.9.9 the winder reads the cage's own network apart from any other wire (apuesta,
-- 17 Dec 2026, Claude, after a round-5 blind playtest woke it with only the shift board wired:
-- the board's coal = 50 on green and nothing on red summed to exactly what the board asks).
-- It pulls when, and only when:
--  * one of its wires is on the same circuit network as the cage (never an empty or missing one),
--  * that network carries exactly what the board asks, nothing more,
--  * the cage itself holds exactly that (so the board's signal on the cage's wire never stands
--    in for the load), and
--  * its other wire, if it has one, carries nothing or the same (the board, wired apart).
local WIRES = {defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green}

local function net_of(e, id)
  local ok, net = pcall(e.get_circuit_network, id)
  if ok and net then return net end
end

local function signals_of(net)
  local got = {}
  for _, s in pairs(net and net.signals or {}) do
    local k = (s.signal.type or "item") .. "/" .. s.signal.name
    got[k] = (got[k] or 0) + s.count
  end
  return got
end

local function cage_contents(S)
  local got = {}
  pcall(function()
    for _, it in pairs(S.cage.get_inventory(defines.inventory.chest).get_contents()) do
      got["item/" .. it.name] = (got["item/" .. it.name] or 0) + it.count
    end
  end)
  return got
end

-- The winder's wires: the one on the cage's network, the other one, and whether it has any.
local function read_winder(S)
  local cage_ids = {}
  for _, id in pairs(WIRES) do
    local n = net_of(S.cage, id)
    if n then cage_ids[n.network_id] = true end
  end
  local cage_net, other, wired = nil, nil, false
  for _, id in pairs(WIRES) do
    local n = net_of(S.winder, id)
    if n then
      wired = true
      if not cage_net and n.network_id ~= nil and cage_ids[n.network_id] then cage_net = n else other = n end
    end
  end
  return cage_net, other, wired
end
M.read_winder = read_winder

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

local function empty(got)
  for _, v in pairs(got) do if v ~= 0 then return false end end
  return true
end

-- Signals as the game draws them: "[item=coal] 50, [item=small-lamp] 5" (or "nothing").
local function signal_text(got)
  local parts = {}
  for k, v in pairs(got) do
    if v ~= 0 then
      local t, name = k:match("^([^/]+)/(.+)$")
      parts[#parts + 1] = "[" .. (t == "virtual" and "virtual-signal" or t) .. "=" .. name .. "] " .. v
    end
  end
  table.sort(parts)
  if #parts == 0 then return {"toc-maestro.nothing"} end
  return table.concat(parts, ", ")
end

local function want_text(want)
  local got = {}
  for name, n in pairs(want) do got["item/" .. name] = n end
  return signal_text(got)
end

-- Does the winder pull for this shift? Also: what its hover says (nil while it runs).
function M.check(S, want)
  local cage_net, other, wired = read_winder(S)
  if not cage_net then return false, wired, {"entity-status.toc-winder-no-cage"} end
  local on_cage = signals_of(cage_net)
  if not matches(on_cage, want) or not matches(cage_contents(S), want) then
    return false, wired, {"entity-status.toc-winder-reads", signal_text(on_cage), want_text(want)}
  end
  local o = other and signals_of(other) or {}
  if not empty(o) and not matches(o, want) then
    return false, wired, {"entity-status.toc-winder-other", signal_text(o), want_text(want)}
  end
  return true, wired
end

function M.draw_shaft(surface)
  return lib.prop(surface, "shaft", {SHAFT.x, SHAFT.y}, {layer = "floor"})
end

-- Saves from before this pass's props (world_text 3): the black square is gone (lib.migrate_props);
-- the mouth is drawn in its place.
function M.after_props()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.entities) or (S.shaft_mouth and S.shaft_mouth.valid) then return end
  S.shaft_mouth = M.draw_shaft(lib.surface())
end

---------------------------------------------------------------------------
-- A run of the cage
---------------------------------------------------------------------------
local function start_run(S)
  S.run_start, S.run_end = game.tick, game.tick + RUN_TICKS
  S.status_key = nil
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
  S.status_key = nil
  local inv = S.cage.get_inventory(defines.inventory.chest)
  local shift = SHIFTS[S.shift]
  inv.clear()
  -- what comes back up: coal from the day shift, nothing from the night one (since 0.9.9 a
  -- note says so: a round-5 playtest saw the cage go from 50 to 200 coal by itself)
  if shift.want.coal then
    pcall(inv.insert, {name = "coal", count = M.COAL_UP})
    lib.note({S.shift < #SHIFTS and "toc-msg.maestro-cage-up" or "toc-msg.maestro-cage-up-last", M.COAL_UP})
  end
  lib.set(S.cage, "operable", true)
  if S.winder and S.winder.valid then
    lib.set(S.winder, "custom_status", {diode = defines.entity_status_diode.yellow, label = {"entity-status.toc-stirring"}})
  end
  S.state = "stirring"
  S.shift = S.shift + 1
  if S.shift > #SHIFTS then M.wake() else M.show_board() end
end

-- The winder's hover once awake (also for a pit woken before 0.9.9, from M.tick).
function M.show_awake(S)
  S.awake_shown = true
  if S.winder and S.winder.valid then
    lib.set(S.winder, "custom_status", {diode = defines.entity_status_diode.green, label = {"entity-status.toc-winder-awake"}})
  end
end

function M.wake()
  local S = R()
  if S.state == "awake" then return end
  S.shift = #SHIFTS + 1
  lib.wake_all(S)
  for _, e in pairs({S.cage, S.winder, S.board}) do if e and e.valid then lib.wake(e); lib.set(e, "minable_flag", false) end end
  -- awake, the winder says so (a lamp's own status, "turned off during daytime", read as a fault)
  M.show_awake(S)
  M.show_board()
  lib.enqueue("m26")
  -- act II ends once, from the act goals, when all of them are done (since 0.9.9; this note
  -- said "end of Act II" while the goals still showed 4 of 8)
  lib.note({"toc-msg.maestro-awake"})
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
  if S.state == "awake" then
    if not S.awake_shown then M.show_awake(S) end
    return
  end
  if not (S.cage and S.cage.valid and S.winder and S.winder.valid) then return end
  if S.run_end then
    if game.tick >= S.run_end then finish_run(S) else move_cage(S) end
    return
  end
  local ok, wired, why = M.check(S, SHIFTS[S.shift].want)
  S.wired = wired
  if ok then start_run(S) return end
  -- the hover says what the winder reads on the cage's wire against what the board asks
  local key = serpent and serpent.line(why) or nil
  if key == nil or key ~= S.status_key then
    S.status_key = key
    local diode = S.state == "stirring" and defines.entity_status_diode.yellow or defines.entity_status_diode.red
    lib.set(S.winder, "custom_status", {diode = diode, label = {"entity-status.toc-winder-wait", {"toc-state." .. (S.state or "dormant")}, why}})
  end
end

function M.status()
  local S = R()
  return {"toc-msg.status-maestro", {"toc-state." .. (S.state or "dormant")}, math.min(S.shift or 1, #SHIFTS + 1) - 1, #SHIFTS,
    tostring(S.wired == true)}
end

return M
