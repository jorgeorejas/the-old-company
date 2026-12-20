-- Company works the villages rebuild with their Trust (decided by Jorge, 16 Dec 2026:
-- "a notice board with a button"). Next to each broken work stands a Company notice board.
-- Walk up to it and a small window says what the work is, what it costs in Trust (shared by
-- every village) and how much the villages have. "Ask the villages" spends the Trust and a
-- crew rebuilds the work in about a minute. Trust is never traded for items.
-- Act II has one work: the old line's bridge across the Kessick channel to Emsbach. Act III adds
-- the Thornfell causeway (slice 10, v0.11.2; apuesta, 18 Dec 2026, Claude, docs/acto3.md): 1,000
-- Trust, its board on the Saint Orrin side, asked only once the coast is open (`coast`); rebuilt,
-- Thornfell can be lived in again. Act IV adds the Number One causeway (slice 11, v0.12.0;
-- apuesta, 19 Dec 2026, Claude, docs/acto4.md): 6,000 Trust, its board on the islet, asked only
-- once Number One's gate is open (`gate`); rebuilt, an embankment on both legs and the Company's
-- track on the straight one into the sidings, and xN1.
local lib = require("scripts.lib")
local L = require("layout-act2")
local L3 = require("layout-act3")
local terrain = require("scripts.act2.terrain")
local terrain3 = require("scripts.act3.terrain")
local village = require("scripts.act2.village")
local L4 = require("layout-act4")
local terrain4 = require("scripts.act4.terrain")

local W = {}

local BR = L.south.bridge
local TC = L3.thornfell_causeway
local NC = L4.causeway
local WORKS = {
  {id = BR.id, cost = BR.cost, board = BR.board, label = BR.label, seconds = 60,
    name = "toc-works.emsbach-bridge", text = "toc-works.emsbach-bridge-text",
    from = BR.from, to = BR.to, done_msg = "xB", restore = terrain.restore_bridge},
  {id = TC.id, cost = TC.cost, board = TC.board, label = {x = (TC.from.x + TC.to.x) / 2, y = TC.from.y - 8}, seconds = 60,
    name = "toc-works.thornfell-causeway", text = "toc-works.thornfell-causeway-text",
    from = TC.from, to = TC.to, restore = terrain3.restore_causeway, coast = true},
  {id = NC.id, cost = NC.cost, board = NC.board, label = {x = 2250, y = 518}, seconds = 60,
    name = "toc-works.number-one-causeway", text = "toc-works.number-one-causeway-text",
    from = {x = NC.line[1][1], y = NC.line[1][2]}, to = {x = NC.line[#NC.line][1], y = NC.line[#NC.line][2]},
    restore = terrain4.restore_causeway, lay = terrain4.lay_causeway_rails, gate = true, done_msg = "xN1"},
}
-- Is Number One's gate open (act IV)? Its causeway waits for it.
local function gate_open() return storage.act4 ~= nil and storage.act4.gate_open ~= nil and storage.act4.gate_open ~= false end
W.gate_open = gate_open
local function waiting(w)
  if w.coast and not village.coast_open() then return "toc-works.waiting-line" end
  if w.gate and not gate_open() then return "toc-works.waiting-gate" end
end
W.waiting = waiting
W.WORKS = WORKS
local BY_ID = {}
for _, w in ipairs(WORKS) do BY_ID[w.id] = w end
local NEAR = 8

local function S()
  storage.act2 = storage.act2 or {}
  storage.act2.works = storage.act2.works or {}
  return storage.act2.works
end

local function state(id)
  local s = S()
  s[id] = s[id] or {state = "broken"}
  return s[id]
end
W.state = state

-- The notice board says on hover what the work is and whether it is broken, being rebuilt or
-- rebuilt (apuesta, 19 dic 2026, Claude: "(broken)" used to float after the work's name).
local function board_hover(w, st)
  if not (st.board and st.board.valid) then return end
  local diode = defines.entity_status_diode
  local key = ({broken = "toc-works.state-broken", building = "toc-works.state-building", done = "toc-works.state-done"})[st.state]
  local d = st.state == "done" and diode.green or (st.state == "building" and diode.yellow or diode.red)
  lib.set(st.board, "custom_status", {diode = d, label = {"toc-works.board-hover", {w.name}, {key or "toc-works.state-broken"}, w.cost}})
end

-- where a work's sign stands: beside its notice board
local function sign_at(w) return {w.board.x + 2.5, w.board.y + 0.5} end

function W.build(surface)
  for _, w in ipairs(WORKS) do
    local st = state(w.id)
    if st.built then board_hover(w, st) end
    if not st.built then
      st.built = true
      st.board = lib.make(surface, "toc-works-board", {w.board.x + 0.5, w.board.y + 0.5})
      if st.board then
        lib.set(st.board, "minable_flag", false)
        lib.set(st.board, "destructible", false)
        lib.set(st.board, "operable", false)
      end
      -- the work's Company sign, by its notice board on the bank: its name; broken until it is
      -- rebuilt on its hover (the gap itself shows it). Not over the gap: it is open water.
      lib.sign(surface, {w.name}, sign_at(w), {id = "works:" .. w.name, style = w.name, state = {"toc-sign.state-broken"}})
      board_hover(w, st)
    end
  end
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local function close(player)
  local f = player.gui.screen.toc_works
  if f and f.valid then f.destroy() end
end

local function open(player, w)
  local st = state(w.id)
  local f = player.gui.screen.toc_works
  if f and f.valid and f.tags and f.tags.id ~= w.id then f.destroy(); f = nil end
  if not (f and f.valid) then
    f = player.gui.screen.add{type = "frame", name = "toc_works", direction = "vertical",
      caption = {w.name}, tags = {id = w.id}}
    pcall(function() f.style.maximal_width = 420 end)
    local res = player.display_resolution
    local sc = player.display_scale
    -- right of the centre, but kept on a small or high-scale screen (lib.on_screen, 0.15.3)
    pcall(function() f.location = lib.on_screen(player, res.width / 2 + 220 * sc, res.height / 2 - 120 * sc, 420, 240) end)
    local t = f.add{type = "label", name = "toc_works_text", caption = {w.text}}
    pcall(function() t.style.single_line = false end)
    f.add{type = "label", name = "toc_works_price"}
    f.add{type = "button", name = "toc_works_ask", caption = {"toc-works.ask"}, tags = {id = w.id}}
  end
  local trust = village.trust()
  local price = f.toc_works_price
  local btn = f.toc_works_ask
  if st.state == "broken" and waiting(w) then
    price.caption = {waiting(w)}
    btn.visible = false
  elseif st.state == "broken" then
    -- the Trust in Marrow Bank's books counts too, and is settled when the work is asked for (v0.14.1)
    local owed = village.books_owed()
    price.caption = owed > 0 and {"", {"toc-works.price", w.cost, trust}, " ", {"toc-works.price-books", owed}}
      or {"toc-works.price", w.cost, trust}
    btn.visible = true
    btn.enabled = trust + owed >= w.cost
    btn.tooltip = trust + owed >= w.cost and {"toc-works.ask-tip"} or {"toc-works.short", w.cost - trust - owed}
  elseif st.state == "building" then
    local left = math.max(0, math.ceil((st.done_tick - game.tick) / 60))
    price.caption = {"toc-works.building", left}
    btn.visible = false
  else
    price.caption = {"toc-works.done"}
    btn.visible = false
  end
end

---------------------------------------------------------------------------
-- Asking and building
---------------------------------------------------------------------------
-- Spend the Trust and start the crew. Returns true if it started.
function W.ask(id)
  local w = BY_ID[id]
  local st = w and state(id)
  if not st or st.state ~= "broken" then return false end
  if waiting(w) then return false end
  if village.trust() < w.cost then
    -- the Trust in the books counts: settled now, without its bonus (v0.14.1)
    if village.trust() + village.books_owed() < w.cost then return false end
    village.settle_books()
    if village.trust() < w.cost then return false end
  end
  village.add_trust(-w.cost)
  st.state = "building"
  st.start_tick = game.tick
  st.done_tick = game.tick + w.seconds * 60
  board_hover(w, st)
  lib.note({"toc-works.started", {w.name}, w.cost})
  for _, d in ipairs(village.DEFS) do village.refresh_status(d.id) end
  return true
end

-- Lay straight track across the rebuilt span (y of the span, every 2 tiles).
local function lay_rails(surface, w)
  local n = 0
  local y = math.floor(w.from.y / 2) * 2 - 1
  for x = math.floor(math.min(w.from.x, w.to.x) / 2) * 2 - 7, math.ceil(math.max(w.from.x, w.to.x) / 2) * 2 + 7, 2 do
    local e = surface.create_entity{name = "straight-rail", position = {x, y}, direction = defines.direction.east,
      force = "player", raise_built = true}
    if e then n = n + 1 end
  end
  return n
end

local function finish(w, st)
  local surface = lib.surface()
  st.tiles = w.restore(surface)
  st.rails = w.lay and w.lay(surface) or lay_rails(surface, w)
  st.state = "done"
  st.done_at = game.tick
  board_hover(w, st)
  lib.sign_state("works:" .. w.name, {"toc-sign.state-rebuilt"})
  -- a sign the new track crosses steps aside (v0.14.5)
  lib.signs_off_rails()
  if w.done_msg then lib.enqueue(w.done_msg) end
  lib.note({"toc-works.finished", {w.name}})
  for _, d in ipairs(village.DEFS) do village.refresh_status(d.id) end
  lib.siren()
end

local function smoke(surface, w)
  local t = math.random()
  local x = w.from.x + (w.to.x - w.from.x) * t
  local y = w.from.y + (w.to.y - w.from.y) * t
  pcall(surface.create_trivial_smoke, {name = "smoke-building", position = {x + math.random(-3, 3), y + math.random(-3, 3)}})
end

-- Every second.
function W.tick()
  local surface = lib.surface()
  for _, w in ipairs(WORKS) do
    local st = state(w.id)
    if st.state == "building" then
      if surface then for _ = 1, 4 do smoke(surface, w) end end
      if game.tick >= st.done_tick then finish(w, st) end
    end
  end
  for _, player in pairs(game.connected_players) do
    local near
    if player.surface.name == lib.SURFACE then
      for _, w in ipairs(WORKS) do
        if lib.dist(player.position, w.board) <= NEAR then near = w end
      end
    end
    if near then open(player, near) else close(player) end
  end
end

-- A pin on the map at a work's notice board, from when the villages have the Trust for it
-- until it is rebuilt (apuesta, 17 Dec 2026, Claude: a round-4 playtest heard of "the
-- Company's board by the channel" with nothing on the map to find it by). Every second.
function W.pin_boards()
  local surface = lib.surface()
  if not surface then return end
  local force = game.forces["player"]
  for _, w in ipairs(WORKS) do
    local st = state(w.id)
    if st.state == "broken" and village.trust() + village.books_owed() >= w.cost and not waiting(w) then
      if not (st.pin and st.pin.valid) then
        local at = {w.board.x + 0.5, w.board.y + 0.5}
        pcall(force.chart, surface, {{at[1] - 16, at[2] - 16}, {at[1] + 16, at[2] + 16}})
        local ok, tag = pcall(force.add_chart_tag, surface, {position = at, icon = {type = "virtual", name = "signal-info"}})
        if not (ok and tag) then
          ok, tag = pcall(force.add_chart_tag, surface, {position = at, icon = {type = "virtual", name = "signal-check"}})
        end
        if ok and tag then st.pin = tag end
      end
    elseif st.state ~= "broken" and st.pin then
      if st.pin.valid then st.pin.destroy() end
      st.pin = nil
    end
  end
end

function W.on_gui_click(el, player)
  if el.name ~= "toc_works_ask" then return false end
  local id = el.tags and el.tags.id
  if id and W.ask(id) then
    open(player, BY_ID[id])
  end
  return true
end

function W.status()
  local out = {}
  for _, w in ipairs(WORKS) do
    local st = state(w.id)
    local key = ({broken = "toc-works.state-broken", building = "toc-works.state-building", done = "toc-works.state-done"})[st.state]
    out[#out + 1] = {"toc-works.status", {w.name}, {key}, w.cost, village.trust()}
  end
  return out
end

-- Older saves (before 0.14.5): the boards get their hover, and each work's sign (put up where
-- its name floated, over the water for a causeway) goes beside its board.
function W.hover_all()
  for _, w in ipairs(WORKS) do
    local st = state(w.id)
    if st.built then
      board_hover(w, st)
      if storage.signs and storage.signs["works:" .. w.name] then
        lib.sign_state("works:" .. w.name, {st.state == "done" and "toc-sign.state-rebuilt" or "toc-sign.state-broken"})
      end
    end
  end
end

-- Debug: rebuild without asking (and without spending).
function W.force(id)
  local w = BY_ID[id or BR.id]
  local st = w and state(w.id)
  if st and st.state ~= "done" then finish(w, st) end
end

return W
