-- Act IV, the decision at the furnace control (docs/acto4.md «El mando del horno»; slice 12 of
-- docs/prototipo.md, v0.12.2; apuesta, 19 Dec 2026, Claude).
--
--   * the control is "Cold" on hover until the furnace is lit; lit, a player within 8 tiles of it
--     hears m42 (question 5, urgent), and its small window opens there, as a works board does;
--   * m43 (a, b or c, urgent) right after the answer, or 90 s after m42 with no answer;
--   * the window says what each ending does, because it can't be undone; its two buttons stay
--     grey ("Morwen is still on the line.") until m43 has played; a choice asks to confirm;
--   * confirmed (storage.act4.ending = "finish" or "villages"), in both: the Quality module key
--     comes back, the Number One wall's last plates start counting (records flag
--     "furnace-decision": adv-2, lds-2 and the six covered "Last order" plates);
--     "finish": the furnace and its stoves burn on, the villages stay at their stage
--     (storage.villages_frozen: they still ask and pay Trust, they no longer grow);
--     "villages": every lived-in village goes up a stage now (one at its last stage gets 500 Trust
--     instead), and a crew puts the furnace and its stoves out and takes them down in 60 s,
--     leaving rubble and the slag; the coke oven, the converter and the slag mill stay.
--
-- Slice 13 (v0.13.0): the decision starts the epilogue (`lib.epilogue.start(ending)`, E1 e1f / e1v,
-- Upcast in orbit, the old launch pad stirring); a save decided with 0.12.2 starts it at setup.
local lib = require("scripts.lib")
local L4 = require("layout-act4")
local ask = require("scripts.act2.ask")
local village = require("scripts.act2.village")
local furnace = require("scripts.act4.furnace")

local D = {}
D.NEAR = 8            -- tiles from the control: m42, and the window
D.M43_WAIT = 90       -- seconds after m42 before m43 comes without an answer
D.CREW_S = 60         -- seconds the crew takes to put the furnace out and take it down
D.TOP_TRUST = 500     -- Trust for a village already at its last stage ("villages")
D.KEY = "quality-module"
D.FLAG = "furnace-decision"
D.ENDINGS = {finish = true, villages = true}

local W = L4.works
local CONTROL = {x = W.control.x, y = W.control.y}

local function a4()
  storage.act4 = storage.act4 or {}
  return storage.act4
end
local function fur() return storage.ruins and storage.ruins.furnace end
local function lit() local R = fur() return R ~= nil and R.state == "awake" and not a4().skipped end
local function heard(id)
  local R = storage.radio
  return R ~= nil and R.sent ~= nil and R.sent[id] == true
end
local function m43_heard() return heard("m43a") or heard("m43b") or heard("m43c") end
D.m43_heard = m43_heard
function D.ending() return a4().ending end
function D.lit() return lit() end

---------------------------------------------------------------------------
-- The control's hover: cold, lit (decide here), decided
---------------------------------------------------------------------------
function D.mark()
  local R = fur()
  local e = R and R.control
  if not (e and e.valid) then return end
  local s = a4()
  local want
  if s.ending then
    want = "decided-" .. s.ending
    if s.hover ~= want then
      lib.set(e, "custom_status", {diode = defines.entity_status_diode.green,
        label = {"toc-hover.n1-control-decided", {"toc-act4.ending-" .. s.ending}}})
    end
  elseif lit() then
    want = "lit"
    if s.hover ~= want then
      lib.set(e, "custom_status", {diode = defines.entity_status_diode.yellow, label = {"toc-hover.n1-control-lit"}})
    end
  else
    want = "cold"
    if s.hover ~= want then
      lib.set(e, "custom_status", {diode = defines.entity_status_diode.red, label = {"toc-hover.n1-control-cold"}})
    end
  end
  s.hover = want
end

---------------------------------------------------------------------------
-- The window
---------------------------------------------------------------------------
local function close(player)
  local f = player.gui.screen.toc_furnace
  if f and f.valid then f.destroy() end
end
D.close = close

local function confirming(player)
  local c = a4().confirm
  return c and c[player.index]
end

-- What the window shows now: waiting for Morwen, the two choices, confirming one, decided.
local function view(player)
  local s = a4()
  if s.ending then return "done-" .. s.ending end
  if not m43_heard() then return "wait" end
  local c = confirming(player)
  if c then return "confirm-" .. c end
  return "choose"
end

local function label(parent, caption, color, bold)
  local l = parent.add{type = "label", caption = caption}
  pcall(function()
    l.style.single_line = false
    l.style.maximal_width = 380
    if color then l.style.font_color = color end
    if bold then l.style.font = "default-bold" end
  end)
  return l
end

local GREY = {0.65, 0.65, 0.65}

local function fill(player, f, v)
  f.clear()
  label(f, {"toc-act4.decide-text"})
  if v:match("^done%-") then
    local ending = v:sub(6)
    label(f, {"toc-act4.decided", {"toc-act4.ending-" .. ending}}, {1, 0.75, 0.45}, true)
    local crew = a4().crew
    if crew and not crew.done_at then
      local left = math.max(0, math.ceil((crew.done_tick - game.tick) / 60))
      f.add{type = "label", name = "toc_furnace_crew", caption = {"toc-act4.crew-working", left}}
    elseif crew then
      label(f, {"toc-act4.crew-done"})
    end
    return
  end
  if v:match("^confirm%-") then
    local ending = v:sub(9)
    label(f, {"toc-act4.end-" .. ending}, nil, true)
    label(f, {"toc-act4.end-" .. ending .. "-what"})
    if prototypes.entity["toc-old-launch-pad"] then label(f, {"toc-act4.rocket-both"}, GREY) end
    label(f, {"toc-act4.cant-undo"}, {1, 0.6, 0.5}, true)
    local row = f.add{type = "flow", direction = "horizontal"}
    row.add{type = "button", name = "toc_furnace_confirm", caption = {"toc-act4.confirm"}, tags = {ending = ending}}
    row.add{type = "button", name = "toc_furnace_back", caption = {"toc-act4.back"}}
    return
  end
  local waiting = v == "wait"
  for _, ending in ipairs({"finish", "villages"}) do
    local b = f.add{type = "button", name = "toc_furnace_" .. ending, caption = {"toc-act4.end-" .. ending},
      tags = {ending = ending}}
    pcall(function() b.style.horizontally_stretchable = true; b.style.horizontal_align = "left" end)
    b.enabled = not waiting
    if waiting then b.tooltip = {"toc-act4.still-on-line"} end
    label(f, {"toc-act4.end-" .. ending .. "-what"}, GREY)
  end
  label(f, {"toc-act4.key-both"}, GREY)
  -- v0.14.4 (blind round 12: a typical player feared "Give it to the villages" cut off the station):
  -- either ending reaches the rocket and Upcast. Without Space Age there is no pad (data-epilogue.lua).
  if prototypes.entity["toc-old-launch-pad"] then label(f, {"toc-act4.rocket-both"}, GREY) end
  if waiting then label(f, {"toc-act4.still-on-line"}, {0.75, 0.85, 1}) end
end

local function open(player)
  local v = view(player)
  local f = player.gui.screen.toc_furnace
  if f and f.valid and f.tags and f.tags.view == v then
    if f.toc_furnace_crew and f.toc_furnace_crew.valid and a4().crew and not a4().crew.done_at then
      local left = math.max(0, math.ceil((a4().crew.done_tick - game.tick) / 60))
      f.toc_furnace_crew.caption = {"toc-act4.crew-working", left}
    end
    return f
  end
  if not (f and f.valid) then
    f = player.gui.screen.add{type = "frame", name = "toc_furnace", direction = "vertical", caption = {"toc-act4.decide-title"}}
    pcall(function() f.style.maximal_width = 420 end)
    local res, sc = player.display_resolution, player.display_scale
    -- right of the centre, but kept on a small or high-scale screen (lib.on_screen, 0.15.3)
    pcall(function() f.location = lib.on_screen(player, res.width / 2 + 220 * sc, res.height / 2 - 160 * sc, 420, 360) end)
  end
  f.tags = {view = v}
  fill(player, f, v)
  return f
end
D.open = open

---------------------------------------------------------------------------
-- The decision and its effects
---------------------------------------------------------------------------
local function lamp_out(R, id)
  local b = R.board and R.board[id]
  if b and b.lamp then pcall(function() b.lamp.color = {0.55, 0.2, 0.15, 0.9} end) end
end

-- "Give it to the villages": the crew's minute is up. The furnace and its stoves go, rubble and
-- the furnace's slag left where they stood; the board says so.
local function take_down()
  local s, R = a4(), fur()
  local surface = lib.surface()
  if not (R and surface) then return end
  local gone = 0
  local spots = {}
  for _, e in pairs({R.furnace, R.stoves and R.stoves[1], R.stoves and R.stoves[2]}) do
    if e and e.valid then
      spots[#spots + 1] = {x = e.position.x, y = e.position.y, big = e.name == "toc-blast-furnace"}
      if e.name == "toc-blast-furnace" then
        pcall(function()
          local out = e.get_inventory(defines.inventory.crafter_output or defines.inventory.assembling_machine_output)
          local n = out and out.get_item_count("toc-slag") or 0
          if n > 0 then surface.spill_item_stack{position = e.position, stack = {name = "toc-slag", count = n}, enable_looted = true} end
        end)
      end
      e.destroy()
      gone = gone + 1
    end
  end
  for _, p in ipairs(spots) do
    for dx = p.big and -3 or 0, p.big and 3 or 0, 3 do
      for dy = p.big and -3 or 0, p.big and 3 or 0, 3 do
        pcall(surface.create_entity, {name = p.big and "big-remnants" or "medium-remnants", position = {p.x + dx, p.y + dy}})
      end
    end
    pcall(surface.create_trivial_smoke, {name = "smoke-building", position = {p.x, p.y}})
  end
  lamp_out(R, "furnace"); lamp_out(R, "stoves")
  if furnace.control_lamp then furnace.control_lamp(R, false) end
  s.crew.done_at = game.tick
  s.taken_down = gone
  -- an open window drops its countdown for "down"
  for _, player in pairs(game.players) do
    local f = player.gui.screen.toc_furnace
    if f and f.valid then f.tags = {view = "stale"} end
  end
  lib.note({"toc-msg.furnace-down"})
  lib.siren()
end

local function crew_tick()
  local s = a4()
  local c = s.crew
  if not c or c.done_at then return end
  local surface = lib.surface()
  local R = fur()
  if surface and R then
    for _, e in pairs({R.furnace, R.stoves and R.stoves[1], R.stoves and R.stoves[2]}) do
      if e and e.valid then
        for _ = 1, 2 do
          pcall(surface.create_trivial_smoke, {name = "smoke-building",
            position = {e.position.x + math.random(-3, 3), e.position.y + math.random(-3, 3)}})
        end
      end
    end
  end
  if game.tick >= c.done_tick then take_down() end
end

-- Confirmed: what the furnace is for, once. Returns true if it was decided now.
function D.decide(ending)
  local s = a4()
  if s.ending or not D.ENDINGS[ending] then return false end
  if not lit() then return false end
  s.ending = ending
  s.decided_tick = game.tick
  s.confirm = nil
  for _, player in pairs(game.players) do
    local f = player.gui.screen.toc_furnace
    if f and f.valid then f.tags = {view = "stale"} end
  end
  lib.note({"toc-msg.decided-" .. ending})
  if ending == "finish" then
    storage.villages_frozen = game.tick
    lib.note({"toc-msg.villages-frozen"})
  else
    s.crew = {start = game.tick, done_tick = game.tick + D.CREW_S * 60}
    s.raised = village.raise_all(D.TOP_TRUST)
    lib.note({"toc-msg.furnace-crew", D.CREW_S})
  end
  -- in both: the key, and the Number One wall's last plates start counting
  lib.grant_tech(D.KEY)
  if lib.records then
    pcall(lib.records.set_flag, D.FLAG)
    pcall(lib.records.tick)
  end
  D.mark()
  lib.siren()
  -- the epilogue (slice 13, v0.13.0): E1, Upcast made in orbit, the old launch pad stirs
  -- (control.lua sets lib.epilogue at load: no require at run time)
  if lib.epilogue then pcall(lib.epilogue.start, ending) end
  return true
end

---------------------------------------------------------------------------
-- Every second (act4.tick)
---------------------------------------------------------------------------
local function near(player)
  return player.valid and player.surface.name == lib.SURFACE and lib.dist(player.position, CONTROL) <= D.NEAR
end

-- Question 5: the first time someone is at the control with the furnace lit.
function D.arrive()
  local s = a4()
  if s.m42 or s.ending or not lit() then return end
  s.m42 = game.tick
  lib.enqueue("m42")
end

function D.tick()
  local s = a4()
  D.mark()
  crew_tick()
  if not lit() then
    for _, player in pairs(game.connected_players) do close(player) end
    return
  end
  local here = false
  for _, player in pairs(game.connected_players) do
    if near(player) then
      here = true
      open(player)
    else
      close(player)
      if s.confirm then s.confirm[player.index] = nil end
    end
  end
  if s.ending then return end
  if here then D.arrive() end
  -- its answer, or 90 s of silence: m43
  if heard("m42") and not s.reacted5 then
    storage.ask_since = storage.ask_since or {}
    local since = storage.ask_since[5] or s.m42 or game.tick
    if (ask.answer(5) or game.tick - since >= D.M43_WAIT * 60) and ask.ready(5) then
      s.reacted5 = game.tick
      ask.reaction(5, "m43")
    end
  end
end

function D.on_gui_click(el, player)
  local name = el.name
  if not name:match("^toc_furnace_") then return false end
  local s = a4()
  s.confirm = s.confirm or {}
  if name == "toc_furnace_finish" or name == "toc_furnace_villages" then
    if m43_heard() and not s.ending and lit() then s.confirm[player.index] = el.tags.ending end
  elseif name == "toc_furnace_back" then
    s.confirm[player.index] = nil
  elseif name == "toc_furnace_confirm" then
    local ending = el.tags and el.tags.ending
    if m43_heard() and s.confirm[player.index] == ending then D.decide(ending) end
  end
  if near(player) and lit() then open(player) end
  return true
end

-- An older save whose furnace never came (the player had built inside the wall: act4 `skipped`):
-- there is no decision, but what both endings give comes once the gate is open (no ending is set).
function D.skip()
  local s = a4()
  if s.skip_given or s.ending then return end
  s.skip_given = game.tick
  lib.grant_tech(D.KEY)
  if lib.records then
    pcall(lib.records.set_flag, D.FLAG)
    pcall(lib.records.tick)
  end
  -- and the epilogue, with no ending (v0.13.0)
  if lib.epilogue then pcall(lib.epilogue.start, nil) end
end

-- Debug (/toc-decide finish|villages): the furnace lit if it is not, m43 counted as heard, decided.
function D.force(ending)
  if not D.ENDINGS[ending] then return false end
  local R = fur()
  if R and R.state ~= "awake" then pcall(furnace.force_wake) end
  local radio = storage.radio
  if radio and not m43_heard() then
    for _, id in ipairs({"m42", "m43c"}) do lib.drop(id); radio.sent[id] = true end
    ask.close(5)
  end
  return D.decide(ending)
end

function D.status()
  local s = a4()
  return s.ending or (s.m42 and "asked" or "-")
end

return D
