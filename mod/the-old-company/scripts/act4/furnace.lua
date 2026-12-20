-- Act IV, the big ruin: the blast furnace of Number One Works (docs/acto4.md; slice 11 of
-- docs/prototipo.md, v0.12.0; apuesta, 19 Dec 2026, Claude).
--
-- A line of four stations north of the sidings: the coke oven (washed coal into coke), the two hot
-- blast stoves (petroleum gas into hot blast), the furnace (ore, coke, stone and hot blast into pig
-- iron and slag) and the converter (pig iron into steel). Trains bring washed coal and iron ore to
-- the Company's bunkers by the track and gas to its tank (the player's own inserters and pumps
-- unload them); the Company's belts, pipes and inserters do the rest.
--
-- The furnace makes slag as well, and the slag has nowhere to go: its belt west ends in the gap,
-- and the old belt to the tip outside the wall is broken. A gap that takes slag in (east) and puts
-- stone out (south), onto the Company's belt back into the furnace as flux: the furnace eats its
-- own slag. The Company left 50 stone in it, enough to start, never to keep going. Without the gap
-- working, the furnace chokes on its slag (the choke clock starts then, not when the furnace is
-- found).
--
-- States: dormant until the gate opens; stirring from then (the machines run whenever what they
-- take reaches them); awake after 60 s in a row with every station and the gap working (a recipe
-- finished in the last 12 s) and at least 6 furnace recipes in that minute. A station lights the
-- first time it works 10 s in a row, and stays lit: its lamp on the board by the furnace control,
-- the Company's "Stirring" gone from its hover (the game's own states from then on).
-- Hints: m40 and m41 at 10 and 20 minutes choked (the act's other hints' times), the act IV goal
-- points at the gap after 8.
local lib = require("scripts.lib")
local L4 = require("layout-act4")

local M = {}
M.ID = "furnace"
local W = L4.works
local F = L4.furnace
M.LAYOUT = W
M.RECENT = 12 * 60      -- a station works: a recipe finished in the last 12 s
M.LIGHT_S = 10          -- seconds in a row that light a station
M.WAKE_S = 60           -- seconds in a row of the whole line
M.WAKE_CRAFTS = 6       -- furnace recipes in that minute (72 pig iron, 80 % of its rate)
M.CHOKE_SLAG = 2         -- slag in the furnace's output (with it full, or not working) that counts as choked
M.NUDGE_S = 8 * 60
M.HINT1_S, M.HINT2_S = lib.HINT1_MINUTES * 60, lib.HINT2_MINUTES * 60
M.STATIONS = W.stations
M.ICON = {coke = "item/toc-coke", stoves = "fluid/toc-hot-blast", furnace = "item/toc-pig-iron",
  converter = "item/steel-plate", gap = "item/stone"}

local function R() return lib.ruin(M.ID) end
M.state = R

local function gate_open() return storage.act4 ~= nil and storage.act4.gate_open ~= nil and storage.act4.gate_open ~= false end

---------------------------------------------------------------------------
-- Building, asleep
---------------------------------------------------------------------------
local DIR = defines.direction
local OPP = {[DIR.north] = DIR.south, [DIR.south] = DIR.north, [DIR.east] = DIR.west, [DIR.west] = DIR.east}

local function filter_all(b, item)
  pcall(function()
    local i = b.get_inventory(defines.inventory.chest)
    for k = 1, #i do
      if not pcall(i.set_filter, k, {name = item, quality = "normal"}) then pcall(i.set_filter, k, item) end
    end
  end)
end

-- A Company inserter at pos taking from `from` and dropping at `to`; with a filter if given.
local function inserter(surface, at, from, to, filter, out)
  local pos = {x = at.x, y = at.y}
  local e = lib.make(surface, "toc-company-inserter", pos, lib.dir_towards(pos, to))
  if not e then return nil end
  local ok, pick = pcall(function() return e.pickup_position end)
  if ok and pick and lib.dist(pick, from) > lib.dist(pick, to) then lib.set(e, "direction", OPP[e.direction] or e.direction) end
  if filter then
    pcall(function()
      e.use_filters = true
      e.inserter_filter_mode = "whitelist"
      e.set_filter(1, {name = filter, quality = "normal"})
    end)
    pcall(function() if not e.get_filter(1) then e.set_filter(1, filter) end end)
  end
  lib.lock(e)
  out[#out + 1] = e
  return e
end

local function step(a, b) return b > a and 1 or (b < a and -1 or 0) end

-- Company belt from (x1, y1) to (x2, y2), straight, moving that way.
local function belt(surface, x1, y1, x2, y2, out, skip)
  local dx, dy = step(x1, x2), step(y1, y2)
  local dir = dx > 0 and DIR.east or dx < 0 and DIR.west or dy > 0 and DIR.south or DIR.north
  local n = math.max(math.abs(x2 - x1), math.abs(y2 - y1))
  for k = 0, n do
    local x, y = x1 + dx * k, y1 + dy * k
    if not (skip and skip(k, x, y)) then
      local e = lib.make(surface, "transport-belt", {x, y}, dir)
      if e then lib.lock(e); out[#out + 1] = e end
    end
  end
end

-- A bunker says what it takes: its item drawn on its lid and on hover (a playtest of v0.12.0
-- could not tell the ore bunker from the coal one: a filter only shows in the bunker's window).
function M.mark_bunker(surface, S, e, item)
  S.bunker_signs = S.bunker_signs or {}
  S.bunker_signs[#S.bunker_signs + 1] = lib.draw("draw_sprite", {surface = surface, sprite = "item/" .. item, target = e,
    x_scale = 0.8, y_scale = 0.8})
  lib.set(e, "custom_status", {diode = defines.entity_status_diode.green,
    label = {"toc-hover.n1-bunker", "[item=" .. item .. "]", {"item-name." .. item}}})
end

local function find_stop(surface, all)
  local S = W.stop
  for _, dy in ipairs({0, -1, 1, 2, -2}) do
    for _, dx in ipairs({0, 1, -1}) do
      local pos = {S.x + dx, S.y + dy}
      if surface.can_place_entity{name = "train-stop", position = pos, direction = DIR.east, force = "player"} then
        local e = surface.create_entity{name = "train-stop", position = pos, direction = DIR.east, force = "player", raise_built = false}
        if e and e.valid then
          local ok, rail = pcall(function() return e.connected_rail end)
          if ok and rail then return e end
          e.destroy()
        end
      end
    end
  end
end

local function sidings(surface, S, parts)
  local Y = W.yard
  local tiles = {}
  for x = Y.left_top.x, Y.right_bottom.x - 1 do
    for y = Y.left_top.y, Y.right_bottom.y - 1 do tiles[#tiles + 1] = {name = "stone-path", position = {x, y}} end
  end
  surface.set_tiles(tiles, true, false, true)
  S.rails = 0
  for x = W.rail.x1, W.rail.x2, 2 do
    local r = surface.create_entity{name = "straight-rail", position = {x, W.rail.y}, direction = DIR.east, force = "player", raise_built = false}
    if r then lib.lock(r); S.rails = S.rails + 1; parts[#parts + 1] = r end
  end
  for _, dy in ipairs({-1.5, -0.5}) do
    local w = lib.make(surface, "stone-wall", {W.rail.buffer, W.rail.y + dy + 1})
    if w then lib.lock(w); parts[#parts + 1] = w end
  end
  local stop = find_stop(surface)
  if stop then
    -- a train stop's name can't be localised: the works' own name, the same in every language
    -- (locale: toc-act3.number-one), so the player's schedules can find it
    lib.set(stop, "backer_name", "Number One")
    lib.set(stop, "minable_flag", false)
    lib.set(stop, "destructible", false)
    S.stop = stop
  end
end

function M.build(surface)
  local S = R()
  if S.built then return S end
  S.built = true
  for _, at in ipairs({F, {x = 2400, y = 520}, {x = 2350, y = 500}, {x = 2300, y = 440}}) do
    surface.request_to_generate_chunks(at, 2)
  end
  surface.force_generate_chunk_requests()
  -- trees and rocks inside the line's ground go (the works' site was cleared by the terrain)
  for _, e in pairs(surface.find_entities_filtered{area = {{2331, 420}, {2490, 534}}, type = {"tree", "simple-entity", "cliff"}}) do
    if e.valid then e.destroy() end
  end
  local machines, parts = {}, {}
  -- the sidings come with the gate (M.stir): their track runs through it
  -- the bunkers by the track (open to the player) and the gas tank
  S.bunkers = {}
  for _, b in ipairs(W.bunkers) do
    local e = lib.make(surface, "toc-company-bunker", {b.x, b.y})
    if e then
      lib.set(e, "minable_flag", false); lib.set(e, "destructible", false)
      filter_all(e, b.item)
      S.bunkers[b.id] = e
      M.mark_bunker(surface, S, e, b.item)
    end
  end
  S.tank = lib.make(surface, "toc-works-tank", W.tank)
  if S.tank then lib.lock(S.tank) end
  -- the stations
  S.oven = lib.make(surface, "toc-coke-oven", W.coke_oven)
  S.stoves = {}
  for _, p in ipairs(W.stoves) do
    local e = lib.make(surface, "toc-hot-blast-stove", p)
    if e then S.stoves[#S.stoves + 1] = e end
  end
  S.furnace = lib.make(surface, "toc-blast-furnace", F)
  S.converter = lib.make(surface, "toc-converter", W.converter)
  S.steel = lib.make(surface, "toc-company-bunker", {W.steel.x, W.steel.y})
  if S.steel then
    lib.set(S.steel, "minable_flag", false); lib.set(S.steel, "destructible", false)
    filter_all(S.steel, "steel-plate")
    M.mark_bunker(surface, S, S.steel, "steel-plate")
  end
  for _, e in pairs({S.oven, S.furnace, S.converter, S.stoves[1], S.stoves[2]}) do
    machines[#machines + 1] = e
    pcall(function() if not e.get_recipe() then e.set_recipe(e.prototype.fixed_recipe) end end)
  end
  -- pipes, belts and inserters: the Company's, for good
  for _, l in ipairs(W.gas_pipe) do lib.pipe_line(surface, l, parts) end
  for _, l in ipairs(W.blast_pipe) do lib.pipe_line(surface, l, parts) end
  belt(surface, W.ore_belt.x, W.ore_belt.y1, W.ore_belt.x, W.ore_belt.y2, parts)
  belt(surface, W.coke_belt.x, W.coke_belt.y1, W.coke_belt.x, W.coke_belt.y2, parts)
  belt(surface, W.slag_belt.x1, W.slag_belt.y, W.slag_belt.x2, W.slag_belt.y, parts)
  belt(surface, W.stone_belt.x1, W.stone_belt.y, W.stone_belt.x2, W.stone_belt.y, parts)
  local skip = {}
  for _, x in ipairs(W.dump_belt.skip or {}) do skip[x] = true end
  belt(surface, W.dump_belt.x1, W.dump_belt.y, W.dump_belt.x2, W.dump_belt.y, parts,
    function(k, x) return k % 3 == 2 or skip[x] end)
  local I, ins = W.inserters, {}
  local G = W.gap
  local function at(e) return e and e.valid and e.position end
  local ob, cb = S.bunkers.ore, S.bunkers.coal
  ins.ore_out = inserter(surface, I.ore_out, at(ob) or {x = I.ore_out.x, y = I.ore_out.y + 1}, {x = I.ore_out.x, y = I.ore_out.y - 1}, nil, parts)
  ins.coal_in = inserter(surface, I.coal_in, {x = I.coal_in.x, y = I.coal_in.y + 1}, {x = I.coal_in.x, y = I.coal_in.y - 1}, nil, parts)
  ins.coke_out = inserter(surface, I.coke_out, {x = I.coke_out.x, y = I.coke_out.y + 1}, {x = I.coke_out.x, y = I.coke_out.y - 1}, nil, parts)
  ins.ore_in = inserter(surface, I.ore_in, {x = I.ore_in.x, y = I.ore_in.y + 1}, {x = I.ore_in.x, y = I.ore_in.y - 1}, nil, parts)
  ins.coke_in = inserter(surface, I.coke_in, {x = I.coke_in.x, y = I.coke_in.y + 1}, {x = I.coke_in.x, y = I.coke_in.y - 1}, nil, parts)
  ins.slag_out = inserter(surface, I.slag_out, {x = I.slag_out.x + 1, y = I.slag_out.y}, {x = I.slag_out.x - 1, y = I.slag_out.y}, I.slag_out.filter, parts)
  ins.gap_in = inserter(surface, I.gap_in, {x = I.gap_in.x + 1, y = I.gap_in.y}, {x = I.gap_in.x - 1, y = I.gap_in.y}, nil, parts)
  ins.gap_out = inserter(surface, I.gap_out, {x = I.gap_out.x, y = I.gap_out.y - 1}, {x = I.gap_out.x, y = I.gap_out.y + 1}, nil, parts)
  ins.flux_in = inserter(surface, I.flux_in, {x = I.flux_in.x - 1, y = I.flux_in.y}, {x = I.flux_in.x + 1, y = I.flux_in.y}, nil, parts)
  ins.pig_out = inserter(surface, I.pig_out, {x = I.pig_out.x - 1, y = I.pig_out.y}, {x = I.pig_out.x + 1, y = I.pig_out.y}, I.pig_out.filter, parts)
  ins.steel_out = inserter(surface, I.steel_out, {x = I.steel_out.x - 1, y = I.steel_out.y}, {x = I.steel_out.x + 1, y = I.steel_out.y}, nil, parts)
  S.ins = ins
  -- the slag tip outside the west wall, the offices and the ledger, the furnace control
  S.tip = lib.make(surface, "toc-slag-tip", W.slag_tip)
  if S.tip then lib.lock(S.tip) end
  local O = W.offices
  for x = O.left_top.x, O.right_bottom.x do
    for y = O.left_top.y, O.right_bottom.y do
      local edge = x == O.left_top.x or x == O.right_bottom.x or y == O.left_top.y or y == O.right_bottom.y
      local door = y == O.right_bottom.y and x >= O.door[1] and x <= O.door[2]
      if edge and not door then
        local w = lib.make(surface, "stone-wall", {x + 0.5, y + 0.5})
        if w then lib.lock(w); parts[#parts + 1] = w end
      end
    end
  end
  lib.clear_floor(surface, {left_top = {x = O.left_top.x + 1, y = O.left_top.y + 1}, right_bottom = {x = O.right_bottom.x, y = O.right_bottom.y}}, "stone-path")
  S.ledger = lib.make(surface, "toc-furnace-ledger", W.ledger)
  if S.ledger then lib.set(S.ledger, "minable_flag", false); lib.set(S.ledger, "destructible", false) end
  S.control = lib.make(surface, "toc-furnace-control", {W.control.x, W.control.y})
  if S.control then lib.lock(S.control) end
  -- the Company's flux: enough to start
  if S.furnace then
    pcall(function() S.furnace.insert{name = "stone", count = W.flux} end)
  end
  -- the gap, marked and hoverable
  lib.gap_marker(surface, S, "toc-gap-slag", G)
  -- where the missing piece goes: the footing of what stood there (fourth pass: a white outline
  -- read as a debug box)
  S.gap_mark = lib.footing(surface, G, 3, 3)
  -- the works' names on Company signs, each station's too (and its hover note, below)
  lib.sign(surface, {"toc-act4.sidings"}, {W.stop.x - 12, W.rail.y + 4})
  lib.sign(surface, {"toc-act4.offices"}, {(O.left_top.x + O.right_bottom.x + 1) / 2, O.left_top.y - 1.2})
  lib.sign(surface, {"toc-act4.tip"}, {W.slag_tip.x, W.slag_tip.y - 3.8})
  lib.sign(surface, {"toc-act4.station-coke"}, {W.coke_oven.x, W.coke_oven.y - 2.2})
  lib.sign(surface, {"toc-act4.station-stoves"}, {(W.stoves[1].x + W.stoves[2].x) / 2, W.stoves[1].y - 2.4})
  lib.sign(surface, {"toc-act4.station-converter"}, {W.converter.x, W.converter.y - 3.2})
  lib.sign(surface, {"toc-act4.tank"}, {W.tank.x, W.tank.y - 2.2})
  M.tank_hover(S)
  lib.sign(surface, {"toc-place.furnace"}, {F.x, F.y - 6.5})
  for _, e in pairs(machines) do if e then lib.sleep(e) end end
  -- what goes in and what comes out, on hover (never the gap's machine)
  lib.hover_note(S.oven, "n1-oven")
  for _, e in pairs(S.stoves) do lib.hover_note(e, "n1-stove") end
  lib.hover_note(S.furnace, "n1-furnace")
  lib.hover_note(S.converter, "n1-converter")
  for _, e in pairs(ins) do if e and e.valid then lib.set(e, "disabled_by_script", true) end end
  S.entities, S.parts, S.state = machines, parts, "dormant"
  S.lit, S.run, S.last, S.done = {}, {}, {}, {}
  S.hist, S.together, S.choke_s = {}, 0, 0
  M.board(surface, S)
  return S
end

---------------------------------------------------------------------------
-- The station board, over the furnace control: a lamp per station and one for the gap
---------------------------------------------------------------------------
local ORDER = {"coke", "stoves", "furnace", "converter", "gap"}
local GREEN = {0.35, 0.95, 0.4, 1}

-- The board: a Company enamel board on two posts with five lamp sockets (a rendered prop, fourth
-- pass, 19 dic 2026, Claude: a flat dark rectangle with flat green dots read as a GUI widget), its
-- title lettered on its top band, each station's icon over its lamp; a lamp lit is its glass glowing
-- green. An older board (drawn with flat shapes) is drawn again, each lamp as it was lit.
local LAMP_Y, ICON_Y, TITLE_Y, FEET_Y = 0.65, -0.25, -1.1, 1.8

local DARK = {0.1, 0.11, 0.1, 0.35}
local function glass(surface, x, B, on)
  return lib.lamp_glass(surface, {x, B.y + LAMP_Y}, on and GREEN or DARK, 0.5)
end

function M.board(surface, S)
  S.board = S.board or {}
  local B = W.board
  if not (S.board.props and S.board.panel and S.board.panel[1] and S.board.panel[1].valid) then
    local was = {}
    for _, id in ipairs(ORDER) do
      local b = S.board[id]
      if b then
        was[id] = b.on
        pcall(function()
          if b.on == nil and b.lamp and b.lamp.valid and b.lamp.type == "circle" then
            local c = b.lamp.color
            was[id] = c and (c.g or c[2] or 0) > 0.8
          end
        end)
        lib.destroy_render(b.lamp); lib.destroy_render(b.icon); lib.destroy_render(b.rim)
        S.board[id] = nil
      end
    end
    lib.destroy_render(S.board.title)
    for _, o in pairs(S.board.panel or {}) do lib.destroy_render(o) end
    S.board.panel = {lib.prop(surface, "stationboard", {B.x, B.y + FEET_Y})}
    S.board.props = true
    -- its title lettered on the board's top band
    S.board.title = lib.world_text(surface, {"toc-act4.board"}, {B.x, B.y + TITLE_Y}, {scale = lib.LETTER_SCALE,
      vertical_alignment = "middle"})
    for i, id in ipairs(ORDER) do
      local x = B.x + (i - 3) * 1.1
      S.board[id] = {
        on = was[id] or false,
        lamp = glass(surface, x, B, was[id]),
        icon = lib.draw("draw_sprite", {surface = surface, sprite = M.ICON[id], target = {x, B.y + ICON_Y},
          x_scale = 0.55, y_scale = 0.55, render_layer = "higher-object-under"}),
      }
    end
  end
end

-- Older saves (before 0.14.5), before their words in the air go: the control's sign (lit, or out
-- if its "Lit" already read "Out"), the tank's hover; the board gets its panel.
function M.after_migrate()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.entities) then return end
  if S.board then
    lib.destroy_render(S.board.title); S.board.title = nil
    for _, o in pairs(S.board.panel or {}) do lib.destroy_render(o) end
    S.board.panel = nil
  end
  S.texts = nil
  M.tank_hover(S)
  if S.state == "awake" then
    local out = false
    pcall(function()
      local t = S.control_text and S.control_text.valid and S.control_text.text
      out = type(t) == "table" and t[1] == "toc-act4.control-out"
      -- or the control's sign said so (the first cut of the signs: its words, now its hover)
      local sg = storage.signs and storage.signs["n1-control"]
      local st = sg and (sg.state or (type(sg.text) == "table" and sg.text[2]))
      if type(st) == "table" and st[1] == "toc-act4.control-out" then out = true end
    end)
    M.control_lamp(S, not out)
  end
  lib.destroy_render(S.control_text)
  S.control_text = nil
end

-- Older saves: the station board on its panel (after their words in the air have gone)
-- Saves from before this pass's props (world_text 3): the board and the control's lamp, drawn as
-- props (control.lua calls board_again too).
function M.after_props()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.entities) then return end
  if S.control_lamps then
    local sg = storage.signs and storage.signs["n1-control"]
    local st = sg and sg.state
    M.control_lamp(S, not (type(st) == "table" and st[1] == "toc-act4.control-out"))
  end
end

function M.board_again()
  local S = storage.ruins and storage.ruins[M.ID]
  local surface = lib.surface()
  if S and S.board and surface then M.board(surface, S) end
end

-- "Gas for the stoves": its Company sign, and the tank's hover
function M.tank_hover(S)
  if S.tank and S.tank.valid then
    lib.set(S.tank, "custom_status", {diode = defines.entity_status_diode.green, label = {"toc-act4.tank"}})
  end
end

-- The furnace control's Company sign: "Furnace control: lit", "... out" when the crew takes it
-- down, and a glow by it while lit (until 0.14.5 the word "Lit" floated under it; a bare orange
-- dot in between read as an overlay).
M.LAMP_LIT = {1, 0.62, 0.25, 1}
function M.control_lamp(S, lit)
  local surface = lib.surface()
  if not (surface and S.control and S.control.valid) then return end
  lib.destroy_render(S.control_lamp); S.control_lamp = nil
  -- its name on a plate, lit or out on the plate's hover and as a lamp on the control (second
  -- pass, 19 dic 2026, Claude: "Furnace control: Lit" was on/off in words)
  S.control_sign = lib.sign(surface, {"toc-act4.control"}, {W.control.x + 2.2, W.control.y + 0.9},
    {id = "n1-control", style = "toc-act4.control", state = {lit and "toc-act4.control-lit" or "toc-act4.control-out"}})
  lib.destroy_render(S.control_light)
  for _, o in pairs(S.control_lamps or {}) do lib.destroy_render(o) end
  -- a signal lamp on its post by the control (a rendered prop, fourth pass: a bare dot read as an
  -- overlay), its glass amber while lit
  S.control_lamps = lib.lamp(surface, {W.control.x + 1.1, W.control.y - 0.3}, lit and M.LAMP_LIT or nil)
  S.control_light = nil
end

local function lamp(S, id, on)
  local b = S.board and S.board[id]
  if not b or b.on == on then return end
  b.on = on
  lib.destroy_render(b.lamp)
  local i = 0
  for k, x in ipairs(ORDER) do if x == id then i = k end end
  b.lamp = glass(lib.surface(), W.board.x + (i - 3) * 1.1, W.board, on)
end

---------------------------------------------------------------------------
-- Reading the line
---------------------------------------------------------------------------
local function finished(e)
  local ok, n = pcall(function() return e.products_finished end)
  return ok and n or 0
end

local function station_machines(S, id)
  if id == "coke" then return {S.oven}
  elseif id == "stoves" then return S.stoves or {}
  elseif id == "furnace" then return {S.furnace}
  elseif id == "converter" then return {S.converter} end
  return {}
end
M.station_machines = station_machines

-- Has e finished a recipe in the last 12 s? (remembered by unit number, once a second.) With
-- `backed`, a machine waiting with its output full counts too, once it has worked: it is keeping
-- up with what comes after it (a coke oven ahead of the furnace, the mill when the flux belt is
-- full). Never the furnace: its output full is the slag choke.
local function working(S, e, backed)
  if not (e and e.valid) then return false end
  local id = e.unit_number
  local n = finished(e)
  S.done[id] = S.done[id] or n
  if n > S.done[id] then S.done[id], S.last[id] = n, game.tick end
  if S.last[id] == nil then return false end
  if game.tick - S.last[id] <= M.RECENT then return true end
  return backed == true and e.status == defines.entity_status.full_output
end

local function slag_out(S)
  local e = S.furnace
  if not (e and e.valid) then return 0 end
  local ok, n = pcall(function()
    local inv = e.get_inventory(defines.inventory.crafter_output or defines.inventory.assembling_machine_output)
    return inv.get_item_count("toc-slag")
  end)
  return ok and n or 0
end
M.slag_out = slag_out

-- What stands in the gap (not the marker): the player's machine, a chest, nothing. A ghost (a
-- machine only planned), a corpse or a belt across it is nothing.
local NOT_THERE = {character = true, ["item-entity"] = true, ["transport-belt"] = true, ["entity-ghost"] = true,
  ["tile-ghost"] = true, corpse = true, ["rail-remnants"] = true}
local function in_gap(S)
  local surface = lib.surface()
  local G = W.gap
  local found = surface.find_entities_filtered{area = {{G.x - 1.4, G.y - 1.4}, {G.x + 1.4, G.y + 1.4}}}
  local mill, other
  for _, e in pairs(found) do
    if e.valid and e.name ~= "toc-gap-slag" and not NOT_THERE[e.type] then
      if e.name == "toc-slag-mill" and lib.dist(e.position, G) < 0.6 then mill = e else other = other or e end
    end
  end
  return mill, other
end
M.in_gap = in_gap

---------------------------------------------------------------------------
-- Stirring, lighting, waking
---------------------------------------------------------------------------
local function stir(S)
  if S.state ~= "dormant" then return end
  S.state = "stirring"
  S.stirred = game.tick
  local surface = lib.surface()
  if surface and not S.sidings then
    S.sidings = game.tick
    sidings(surface, S, S.parts)
  end
  for _, e in pairs(S.entities or {}) do if e and e.valid then lib.stir(e) end end
  for k, e in pairs(S.ins or {}) do
    if e and e.valid and k ~= "gap_in" then lib.set(e, "disabled_by_script", false) end
  end
end
M.stir = stir

local function light(S, id)
  if S.lit[id] then return end
  S.lit[id] = game.tick
  lamp(S, id, true)
  local surface = lib.surface()
  for _, e in pairs(station_machines(S, id)) do
    if e and e.valid then
      -- the game's own states from now on ("Output full", "Ingredient shortage"...)
      lib.set(e, "custom_status", nil)
      pcall(e.create_build_effect_smoke)
      S.lights = S.lights or {}
      S.lights[#S.lights + 1] = lib.draw("draw_light", {sprite = "utility/light_medium", surface = surface,
        target = e, scale = 2, intensity = 0.5, color = {1, 0.75, 0.45}})
    end
  end
  lib.note({"toc-msg.station-lit", {"toc-act4.station-" .. id}, M.lit_count(), #M.STATIONS})
  for _, player in pairs(game.connected_players) do lib.sound(player, {"utility/new_objective", "utility/console_message"}) end
end

function M.lit_count()
  local S = storage.ruins and storage.ruins[M.ID]
  local n = 0
  for _, id in ipairs(M.STATIONS) do if S and S.lit and S.lit[id] then n = n + 1 end end
  return n
end

local function wake()
  local S = R()
  if S.state == "awake" then return end
  lib.wake_all(S)
  for _, id in ipairs(ORDER) do lamp(S, id, true) end
  for _, e in pairs(S.entities or {}) do if e and e.valid then lib.set(e, "minable_flag", false) end end
  if S.ins and S.ins.gap_in and S.ins.gap_in.valid then lib.set(S.ins.gap_in, "disabled_by_script", false) end
  M.control_lamp(S, true)
  lib.note({"toc-msg.furnace-awake"})
end
M.force_wake = function()
  local S = R()
  if S.state == "dormant" then stir(S) end
  for _, id in ipairs(M.STATIONS) do light(S, id) end
  wake()
end

-- The Company's coke oven fires itself from its own coke (a little each time it runs low): the
-- player feeds it washed coal, never fuel.
local function fire(S)
  local e = S.oven
  if not (e and e.valid) then return end
  pcall(function()
    local fuel = e.get_fuel_inventory()
    if fuel.get_item_count() < 2 then fuel.insert{name = "toc-coke", count = 3} end
  end)
end

---------------------------------------------------------------------------
-- Every second
---------------------------------------------------------------------------
function M.tick()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.built) then return end
  if S.state == "dormant" then
    if gate_open() then stir(S) else return end
  end
  fire(S)
  -- the gap: its feed only runs with something there to take the slag
  local mill, other = in_gap(S)
  local feed = S.ins and S.ins.gap_in
  if feed and feed.valid then lib.set(feed, "disabled_by_script", not (mill or other)) end
  S.gap_machine = (mill or other) ~= nil
  local mill_on = mill ~= nil and working(S, mill, true)
  S.gap_on = mill_on
  if S.state ~= "awake" then lamp(S, "gap", mill_on) end
  -- the stations
  local all = true
  S.on = S.on or {}
  for _, id in ipairs(M.STATIONS) do
    local on = false
    for _, e in pairs(station_machines(S, id)) do if working(S, e, id ~= "furnace") then on = true end end
    S.on[id] = on
    if on then S.run[id] = (S.run[id] or 0) + 1 else S.run[id] = 0 end
    if S.run[id] >= M.LIGHT_S then light(S, id) end
    all = all and on
  end
  if S.state == "awake" then return end
  -- the choke: slag piling up in the furnace with nowhere to go
  local slag = slag_out(S)
  local fst = S.furnace and S.furnace.valid and S.furnace.status
  local choked = slag >= M.CHOKE_SLAG and (fst == defines.entity_status.full_output or not S.on.furnace)
  S.choked_now = choked
  if choked then
    S.choke_start = S.choke_start or game.tick
    S.choke_s = (S.choke_s or 0) + 1
  end
  if S.choke_start then
    if S.choke_s >= M.HINT1_S then lib.enqueue("m40") end
    if S.choke_s >= M.HINT2_S then lib.enqueue("m41") end
  end
  -- waking: the whole line and the gap, 60 s in a row, 6 furnace recipes in that minute
  S.hist[#S.hist + 1] = finished(S.furnace)
  if #S.hist > M.WAKE_S + 1 then table.remove(S.hist, 1) end
  if all and mill_on then S.together = (S.together or 0) + 1 else S.together = 0 end
  local crafts = #S.hist > M.WAKE_S and (S.hist[#S.hist] - S.hist[#S.hist - M.WAKE_S]) or 0
  S.crafts = crafts
  if S.together >= M.WAKE_S and crafts >= M.WAKE_CRAFTS then wake() end
end

-- Debug (/toc-feed act4): the bunkers and the tank full.
function M.feed()
  local S = R()
  if not S.built then return false end
  for _, b in ipairs(W.bunkers) do
    local e = S.bunkers and S.bunkers[b.id]
    if e and e.valid then pcall(e.insert, {name = b.item, count = 2000}) end
  end
  if S.tank and S.tank.valid then pcall(S.tank.insert_fluid, {name = "petroleum-gas", amount = 25000}) end
  return true
end

function M.status()
  local S = R()
  return S.state or "dormant", M.lit_count(), S.choke_s or 0, S.together or 0
end

return M
