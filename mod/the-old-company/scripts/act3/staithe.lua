-- Act III, ruin 4 (the act's close): the Saltmouth ore staithe (docs/acto3.md; slice 10 of
-- docs/prototipo.md, v0.11.2; apuesta, 18 Dec 2026, Claude).
--
-- The Company tried to run the staithe by its clock; the sea keeps its own hours. Iron ore goes
-- into the two bunkers in the yard. The tipple at the end of the pier tips 8 ore a second into the
-- collier alongside whenever what it reads on its wires (red and green summed) says T >= 60, and
-- into the sea when no collier is alongside. A collier comes in on each high tide (T >= 60 on the
-- real tide) and sails on the ebb. The Company wired the tipple to its clock (the red wire along
-- the pier's telegraph poles): the clock's high window is 105 s of every 240, shorter than the
-- 125 s a hold takes, and drifts off the tide's 131 s of every 300, so it never fills a ship and
-- always spills. The tide gauge beside the tipple has the real tide; its wire was never run.
--
-- Wakes when three colliers in a row sail full (1,000) with nothing spilled since the one before:
-- 15 minutes at the least, and 3,000 ore through the bunkers (they hold 2,000). Gives the
-- Production science pack key back, the plates of the engine and copper's best year, the
-- Company's line along the bar out to works-gate, and m35. The tipple, the gauge and the clock
-- stay as they are: the staithe keeps loading colliers (a sink for ore). The stuck hints are m33
-- and m34 of the approved script, at 10 and 20 min, from when the staithe is found or, before
-- that, from when Saint Orrin quay and Halfway Loop are awake.
--
-- The script works once a second. What the wires carry is what was written into the gauge and
-- the clock the second before, so the collier follows that same value: it is alongside exactly
-- when a tipple wired to the gauge alone tips.
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local wall = require("scripts.act4.wall")
local L = require("layout-act3")

local M = {}
local ST = L.staithe
M.ID = ST.id
M.LAYOUT = ST
local TIDE = ST.tide
local SIGNAL_T = {type = "virtual", name = "signal-T"}
local WIRES = {defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green}

local function R() return lib.ruin(M.ID) end
M.state = R

local function opened() return storage.act3 ~= nil and storage.act3.opened ~= nil end

-- T of a sine of the given period, s seconds in (0-100).
function M.T(s, period)
  return math.floor(50 + 50 * math.sin(2 * math.pi * s / period) + 0.5)
end

---------------------------------------------------------------------------
-- Building, asleep
---------------------------------------------------------------------------
local function filter_bunker(b)
  pcall(function()
    local i = b.get_inventory(defines.inventory.chest)
    for k = 1, #i do
      if not pcall(i.set_filter, k, {name = "iron-ore", quality = "normal"}) then pcall(i.set_filter, k, "iron-ore") end
    end
  end)
end

local function tiles(surface, b, name)
  local out = {}
  for x = b.left_top.x, b.right_bottom.x - 1 do
    for y = b.left_top.y, b.right_bottom.y - 1 do out[#out + 1] = {name = name, position = {x, y}} end
  end
  surface.set_tiles(out, true, false, true)
end

local function red(e) return e.get_wire_connector(defines.wire_connector_id.circuit_red, true) end

function M.build(surface)
  local S = R()
  if S.built then return S end
  S.built = true
  for _, at in ipairs({ST.centre, {x = ST.tipple.x, y = ST.tipple.y + 40}, ST.tipple}) do
    surface.request_to_generate_chunks(at, 2)
  end
  surface.force_generate_chunk_requests()
  -- the pier's deck over the bar, and its head
  tiles(surface, ST.deck, "stone-path")
  tiles(surface, ST.head, "stone-path")
  for _, b in ipairs({ST.deck, ST.head}) do
    for _, e in pairs(surface.find_entities_filtered{area = {b.left_top, b.right_bottom}, type = {"tree", "simple-entity", "cliff"}}) do
      if e.valid then e.destroy() end
    end
  end
  local all = {}
  S.bunkers = {}
  for _, p in ipairs(ST.bunkers) do
    local b = lib.make(surface, "toc-staithe-bunker", p)
    if b then
      lib.set(b, "minable_flag", false)
      lib.set(b, "destructible", false)
      filter_bunker(b)
      S.bunkers[#S.bunkers + 1] = b
      all[#all + 1] = b
    end
  end
  S.tipple = lib.make(surface, "toc-staithe-tipple", ST.tipple)
  S.gauge = lib.make(surface, "toc-tide-gauge", ST.gauge)
  S.clock = lib.make(surface, "toc-staithe-clock", ST.clock)
  for _, e in pairs({S.tipple, S.gauge, S.clock}) do if e then lib.lock(e) end end
  -- the Company telegraph along the pier: the clock's red wire, pole to pole, into the tipple.
  -- Every pole is the Company's but the last, by the tipple: that one can be taken down.
  S.poles = {}
  local prev = S.clock
  local P = ST.poles
  for y = P.y1, P.y2, -P.every do
    local pole = lib.make(surface, "medium-electric-pole", {P.x, y})
    if pole then
      if y - P.every >= P.y2 then lib.lock(pole) end
      S.poles[#S.poles + 1] = pole
      if prev then pcall(function() red(prev).connect_to(red(pole), false, defines.wire_origin.player) end) end
      -- copper only between the Company's own poles (no power runs on them)
      pcall(function()
        local c = pole.get_wire_connector(defines.wire_connector_id.pole_copper, true)
        for _, other in pairs(c.connections) do c.disconnect_from(other.target) end
      end)
      if #S.poles > 1 then lib.connect_poles(S.poles[#S.poles - 1], pole) end
      prev = pole
    end
  end
  if prev and S.tipple then pcall(function() red(prev).connect_to(red(S.tipple), false, defines.wire_origin.player) end) end
  S.entities, S.state = all, "dormant"
  -- names and the telegraph's notice on Company signs (the tide and the clock read on hover)
  lib.sign(surface, {"toc-place.staithe"}, {ST.label.x, ST.label.y})
  lib.sign(surface, {"toc-act3.sheds"}, {ST.sheds.x, ST.sheds.y})
  lib.sign(surface, {"toc-act3.telegraph"}, {P.x - 3.5, P.y1 - 4})
  -- the gauge's cut wire towards the tipple, coiled on the deck where it was cut
  M.cut_wire(S, surface)
  S.t0 = game.tick
  S.shown = {tide = 0, clock = 0}
  S.streak, S.spilled, S.spilled_total, S.ships, S.loaded = 0, 0, 0, 0, 0
  M.write(S)
  M.show_status(S, 0)
  return S
end

---------------------------------------------------------------------------
-- The tide, the clock and what the tipple reads
---------------------------------------------------------------------------
local function set_T(e, n)
  if not (e and e.valid) then return end
  pcall(function()
    local cb = e.get_or_create_control_behavior()
    local sec = cb.get_section(1) or cb.add_section()
    sec.set_slot(1, {value = {type = "virtual", name = "signal-T", quality = "normal"}, min = n})
  end)
end

-- What the tipple reads: T on its red and green wires, summed.
function M.reads(S)
  local e = S.tipple
  if not (e and e.valid) then return 0 end
  local n = 0
  for _, id in pairs(WIRES) do
    local ok, net = pcall(e.get_circuit_network, id)
    if ok and net then
      local ok2, v = pcall(net.get_signal, SIGNAL_T)
      if ok2 and v then n = n + v end
    end
  end
  return n
end

-- The tide and the clock now, and what goes on the wires for the next second.
-- The tide gauge and the telegraph clock each read T on a dial over the instrument (second pass,
-- 19 dic 2026, Claude: "T = 94" lettered on a sign was a figure in the air): a cream face, a red
-- mark at the Company's high water (T 60) and a needle from 0 (left) to 100 (right). The figure
-- itself is on the instrument's hover.
-- Fourth pass (19 dic 2026, Claude): the dial is the instrument's own sprite, a cast-iron pillar
-- with the face, its ticks and the red mark painted on (art/blender/props.py, dial); only the
-- needle is drawn here, on the face (its centre 1.41 tiles over the pillar's foot).
local DIAL_R = 0.54
local DIAL_Y = -1.41
local function dial_point(c, T, r)
  local a = math.rad(-135 + 270 * math.max(0, math.min(100, T)) / 100)
  return {c[1] + math.sin(a) * r, c[2] - math.cos(a) * r}
end
local function dial(surface, c)
  local o = {}
  local needle = lib.draw("draw_line", {surface = surface, width = 2.5, color = {0.08, 0.07, 0.06, 1}, from = c, to = c,
    render_layer = "higher-object-under"})
  o[1] = needle
  return {objs = o, needle = needle, c = c}
end
M.dial_point = dial_point

-- The gauge's wire towards the tipple, cut: it hangs from the pillar to the deck and lies there in
-- a coil (it was a red line ending in the air)
function M.cut_wire(S, surface)
  lib.destroy_render(S.cut); lib.destroy_render(S.cut_coil)
  local g = ST.gauge
  local at = {g.x - 1.3, g.y + 1.1}
  S.cut = lib.draw("draw_line", {surface = surface, color = {0.75, 0.15, 0.1, 1}, width = 2,
    from = {g.x - 0.15, g.y - 0.2}, to = {at[1] + 0.12, at[2] - 0.05}})
  S.cut_coil = lib.prop(surface, "coil", at, {layer = "lower-object"})
end

function M.readings(S)
  local surface = lib.surface()
  if not (surface and S.next) then return end
  local spots = {gauge = {ST.gauge.x, ST.gauge.y + DIAL_Y}, clock = {ST.clock.x, ST.clock.y + DIAL_Y}}
  S.dials = S.dials or {}
  for k, c in pairs(spots) do
    local d = S.dials[k]
    if not (d and d.needle and d.needle.valid) then
      if d then for _, o in pairs(d.objs or {}) do lib.destroy_render(o) end end
      d = dial(surface, c)
      S.dials[k] = d
    end
    local T = k == "gauge" and S.next.tide or S.next.clock
    pcall(function() d.needle.to = dial_point(d.c, T, DIAL_R * 0.85) end)
    d.T = T
  end
end

function M.write(S)
  local s = (game.tick - (S.t0 or 0)) / 60
  if S.debug_tide then
    S.next = {tide = S.debug_tide, clock = M.T(s, TIDE.clock_period)}
  else
    S.next = {tide = M.T(s, TIDE.period), clock = M.T(s, TIDE.clock_period)}
  end
  set_T(S.gauge, S.next.tide)
  set_T(S.clock, S.next.clock)
  M.readings(S)
end

---------------------------------------------------------------------------
-- The collier
---------------------------------------------------------------------------
local function clear_ore(S)
  for _, o in pairs(S.ore or {}) do lib.destroy_render(o) end
  S.ore = nil
end

local function hull(S, on)
  local surface = lib.surface()
  for _, o in pairs(S.hull or {}) do lib.destroy_render(o) end
  lib.destroy_render(S.hold_bar)
  S.hull, S.hold_bar = nil, nil
  clear_ore(S)
  if not on then return end
  -- the collier (a rendered ship, fourth pass), its holds filling with ore as the tipple loads it:
  -- a hold heaped for each quarter loaded (apuesta, 19 dic 2026, Claude: it was "Company collier ·
  -- hold 0/1000" in the air, then a bar; the tipple's hover has the figure)
  S.hull = lib.ship(surface, ST.hull, {style = "collier"})
  S.ore = {}
  M.fill_bar(S)
end

-- Older saves (before 0.14.5): a collier alongside had its hold in words; it gets its holds, and
-- the gauge and the clock their needles. Before this pass's props (world_text 3): the same, and the
-- cut wire coiled.
function M.after_migrate()
  local S = R()
  S.texts, S.gauge_text, S.clock_text = nil, nil, nil
  lib.destroy_render(S.scale); S.scale = nil
  if S.dials then
    for _, d in pairs(S.dials) do for _, o in pairs(d.objs or {}) do lib.destroy_render(o) end end
    S.dials = nil
  end
  if S.built and S.state ~= "awake" and S.cut then M.cut_wire(S, lib.surface()) end
  if S.built and S.alongside then hull(S, true) end
  if S.built and S.next then M.readings(S) end
end

-- Saves from before the fifth pass of the ships (0.14.7): the collier alongside is drawn again,
-- narrower and with its foam, its holds where they are now (the old sprites are gone already,
-- lib.clear_ships).
function M.after_ships()
  local S = R()
  if not S then return end
  S.hull, S.ore, S.hold_bar = nil, nil, nil
  if S.built and S.alongside then hull(S, true) end
end

-- The holds: the i-th of four heaped once the hold is (i - 1/2) quarters full.
function M.fill_bar(S)
  if not S.ore then return end
  local surface = lib.surface()
  local P = lib.PROPS["ship-collier"]
  local b = ST.hull
  local cx, cy = (b.left_top.x + b.right_bottom.x) / 2, (b.left_top.y + b.right_bottom.y) / 2
  local f = math.max(0, math.min(1, (S.hold or 0) / ST.hold))
  -- the holds fill from the bow aft (the tipple stands by the bow)
  local ys = P and P.hatches or {}
  table.sort(ys)
  for i, dy in ipairs(ys) do
    local full = f >= (i - 0.5) / #ys
    local o = S.ore[i]
    if full and not (o and o.valid) then
      -- above the ship whatever its row: on one layer the game draws what stands further south
      -- on top, so a hold north of the ship's middle hid its ore under the hull (fifth pass)
      S.ore[i] = lib.prop(surface, "ore-hold", {cx, cy + dy}, {layer = "lower-object-above-shadow"})
    elseif not full and o then
      lib.destroy_render(o); S.ore[i] = nil
    end
  end
end

local function sail(S)
  local full = (S.hold or 0) >= ST.hold
  local clean = (S.spilled or 0) == 0
  S.ships = (S.ships or 0) + 1
  S.loaded = (S.loaded or 0) + (S.hold or 0)
  S.last = {hold = S.hold or 0, spilled = S.spilled or 0, tick = game.tick}
  if full and clean then S.streak = (S.streak or 0) + 1 else S.streak = 0 end
  S.alongside, S.hold, S.spilled = false, 0, 0
  hull(S, false)
end

-- Take up to n iron ore from the bunkers (the first one first). Returns how many.
local function from_bunkers(S, n)
  local got = 0
  for _, b in ipairs(S.bunkers or {}) do
    if got >= n then break end
    if b.valid then
      local ok, k = pcall(function() return b.get_inventory(defines.inventory.chest).remove{name = "iron-ore", count = n - got} end)
      if ok and k then got = got + k end
    end
  end
  return got
end

function M.ore(S)
  local n = 0
  for _, b in ipairs(S.bunkers or {}) do
    if b.valid then
      local ok, k = pcall(function() return b.get_inventory(defines.inventory.chest).get_item_count("iron-ore") end)
      if ok then n = n + k end
    end
  end
  return n
end

local function splash(S)
  local surface = lib.surface()
  local at = {ST.tipple.x + 5 + math.random() * 3, ST.tipple.y - 3 + math.random() * 6}
  if not pcall(surface.create_entity, {name = "water-splash", position = at}) then
    pcall(surface.create_trivial_smoke, {name = "smoke-building", position = at})
  end
end

---------------------------------------------------------------------------
-- What the tipple, the gauge and the clock say on hover
---------------------------------------------------------------------------
function M.show_status(S, reads)
  local e = S.tipple
  if not (e and e.valid) then return end
  local ship = S.alongside and {"toc-act3.tipple-ship", math.floor(S.hold or 0), ST.hold} or {"toc-act3.tipple-noship"}
  local diode = defines.entity_status_diode
  local d = reads >= TIDE.high and (S.alongside and diode.green or diode.red) or diode.yellow
  local label
  if S.state == "awake" then
    label = {"toc-act3.tipple-awake", reads, ship}
  else
    label = {"toc-act3.tipple-status", reads, ship, math.floor(S.spilled or 0), S.streak or 0, ST.wake_ships}
  end
  lib.set(e, "custom_status", {diode = d, label = label})
  lib.set(S.gauge, "custom_status", {diode = diode.green, label = {"toc-act3.gauge-status", S.next and S.next.tide or 0}})
  lib.set(S.clock, "custom_status", {diode = diode.yellow, label = {"toc-act3.clock-status", S.next and S.next.clock or 0}})
end

---------------------------------------------------------------------------
-- Waking
---------------------------------------------------------------------------
local function lay_bar_rail(surface)
  local B = ST.bar_rail
  local t = {}
  for x = B.x - 3, B.x + 2 do
    for y = B.y1 - 2, B.y2 + 1 do
      local name = surface.get_tile(x, y).name
      local bed = x >= B.x - 1 and x <= B.x
      local wet = name == mapgen.SHOAL or mapgen.is_water(name)
      if wet or bed then t[#t + 1] = {name = bed and "stone-path" or "dirt-4", position = {x, y}} end
    end
  end
  if #t > 0 then surface.set_tiles(t, true, false, true) end
  for _, e in pairs(surface.find_entities_filtered{area = {{B.x - 3, B.y1 - 2}, {B.x + 3, B.y2 + 2}}, type = {"tree", "simple-entity", "cliff"}}) do
    if e.valid then e.destroy() end
  end
  local n = 0
  for y = B.y1, B.y2, 2 do
    local r = surface.create_entity{name = "straight-rail", position = {B.x, y}, direction = defines.direction.north,
      force = "player", raise_built = true}
    if r then n = n + 1 end
  end
  return n
end

local function wake()
  local S = R()
  if S.state == "awake" then return end
  lib.wake_all(S)
  for _, b in pairs(S.bunkers or {}) do if b.valid then lib.set(b, "operable", true) end end
  local surface = lib.surface()
  if surface then S.bar_rails = lay_bar_rail(surface) end
  lib.grant_tech("production-science-pack")
  -- act IV's gate: its pieces go (docs/acto4.md, act4.open_gate)
  wall.open_gate()
  lib.note({"toc-msg.staithe-awake"})
  lib.enqueue("m35")
end
M.force_wake = wake

---------------------------------------------------------------------------
-- Every second
---------------------------------------------------------------------------
local function halfway_awake()
  local rs = storage.sig and storage.sig.ruins
  local h = rs and rs["halfway-loop"]
  return h == nil or h.state == "awake"
end

function M.tick()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.built) then return end
  -- what the wires carry now is what was written a second ago
  local shown = S.next or {tide = 0, clock = 0}
  local reads = M.reads(S)
  -- the collier: in on the high tide, out on the ebb
  if shown.tide >= TIDE.high and not S.alongside then
    S.alongside, S.hold = true, 0
    hull(S, true)
  elseif shown.tide < TIDE.high and S.alongside then
    sail(S)
  end
  -- the tipple
  if reads >= TIDE.high then
    if S.alongside then
      local n = from_bunkers(S, math.min(ST.tip, ST.hold - (S.hold or 0)))
      if n > 0 then
        S.hold = (S.hold or 0) + n
        M.fill_bar(S)
      end
    else
      local n = from_bunkers(S, ST.tip)
      if n > 0 then
        S.spilled = (S.spilled or 0) + n
        S.spilled_total = (S.spilled_total or 0) + n
        splash(S)
      end
    end
  end
  M.write(S)
  M.show_status(S, reads)
  -- the gauge's drawn cut wire goes once a real wire is on it
  if S.cut and S.gauge and S.gauge.valid then
    for _, id in pairs(WIRES) do
      local ok, net = pcall(S.gauge.get_circuit_network, id)
      if ok and net and S.cut then
        lib.destroy_render(S.cut); S.cut = nil
        lib.destroy_render(S.cut_coil); S.cut_coil = nil
      end
    end
  end
  if S.state == "awake" then return end
  lib.watch(M.ID, ST.centre, nil, "m33", "m34", {"orrin-quay"},
    {needs = "circuit-network", held = function() return not opened() or not halfway_awake() end})
  -- three in a row, counted once the act is open (the story comes in order)
  if opened() and (S.streak or 0) >= ST.wake_ships then wake() end
  if not opened() then S.streak = 0 end
end

function M.status()
  local S = R()
  return S.state, S.streak or 0
end

return M
