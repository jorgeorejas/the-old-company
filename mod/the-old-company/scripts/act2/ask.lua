-- Morwen's questions (6 in the whole arc; Act II has 1 and 2).
-- When a message marked `ask = n` arrives, two answers appear under it in the radio.
-- Saying nothing also counts: the reaction is chosen when the next milestone comes.
local lib = require("scripts.lib")
local ok_mod_gui, mod_gui = pcall(require, "mod-gui")
if not ok_mod_gui then mod_gui = nil end

local A = {}
local KEYS = {
  [1] = {a = "toc-ui.ask-1-a", b = "toc-ui.ask-1-b"},
  [2] = {a = "toc-ui.ask-2-a", b = "toc-ui.ask-2-b"},
  -- act III: Saint Orrin's harbourmaster (m29)
  [3] = {a = "toc-ui.ask-3-a", b = "toc-ui.ask-3-b"},
  -- act IV: the furnace ledger (m37)
  [4] = {a = "toc-ui.ask-4-a", b = "toc-ui.ask-4-b"},
  -- act IV: the furnace control, before the decision (m42)
  [5] = {a = "toc-ui.ask-5-a", b = "toc-ui.ask-5-b"},
  -- the epilogue: Morwen aboard Upcast (E5)
  [6] = {a = "toc-ui.ask-6-a", b = "toc-ui.ask-6-b"},
}

local function answers()
  storage.answers = storage.answers or {}
  return storage.answers
end

function A.answer(q) return answers()[q] end

-- Every question stays open at least this long before its reaction may take silence for an answer
-- (v0.14.3, eleventh blind round: question 4 reached the player half an hour late, behind the radio's
-- gap, with its "next milestone" long past, and was decided one second later).
A.MIN_S = 60

-- May the reaction to question q come now? Yes once it is answered, or once it has been open for
-- A.MIN_S; a question never delivered (an older save) does not hold anything up.
function A.ready(q)
  if answers()[q] then return true end
  local since = storage.ask_since and storage.ask_since[q]
  if not since then return true end
  return game.tick - since >= A.MIN_S * 60
end

-- Questions still open: q -> true, from delivery until their reaction is queued.
local function open_set()
  storage.asks_open = storage.asks_open or {}
  return storage.asks_open
end

local function remove_buttons(player)
  local f = player.gui.screen.toc_radio
  if f and f.valid and f.inner and f.inner.toc_ask and f.inner.toc_ask.valid then f.inner.toc_ask.destroy() end
end

local function add_buttons(player, q)
  local f = lib.radio_frame(player)
  remove_buttons(player)
  local idx
  pcall(function() idx = f.inner.body.get_index_in_parent() + 1 end)
  local box = lib.add_el(f.inner, {type = "flow", name = "toc_ask", direction = "vertical", index = idx})
  pcall(function() box.style.top_margin = 8; box.style.vertical_spacing = 4 end)
  for _, k in pairs({"a", "b"}) do
    local b = lib.add_el(box, {type = "button", name = "toc_ask_" .. q .. "_" .. k,
      caption = {KEYS[q][k]}})
    pcall(function() b.style.horizontally_stretchable = true; b.style.horizontal_align = "left" end)
  end
  local hint = lib.add_el(box, {type = "label", caption = {"toc-ui.ask-silence"}})
  pcall(function() hint.style.font_color = {0.6, 0.6, 0.6} end)
end

-- The radio button in the mod button row stands pressed while a question waits for an answer
-- (apuesta, 18 Dec 2026, Claude, after blind round 8: a veteran missed question 2 with the radio
-- closed, and nothing said a question was waiting).
local function flag(player, on)
  pcall(function()
    local b = (mod_gui and mod_gui.get_button_flow(player) or player.gui.top).toc_radio_toggle
    if b and b.valid then b.toggled = on end
  end)
end

local function any_open()
  return next(open_set()) ~= nil
end

-- When a question is asked: the radio opens (the message does that) with its two answers, the
-- chat line says where to answer and that saying nothing is an answer too.
function A.on_deliver(id, msg)
  if not (msg and msg.ask) then return end
  open_set()[msg.ask] = true
  storage.ask_since = storage.ask_since or {}
  storage.ask_since[msg.ask] = game.tick
  for _, player in pairs(game.connected_players) do
    add_buttons(player, msg.ask)
    flag(player, true)
    pcall(function() player.gui.screen.toc_radio.bring_to_front() end)
    lib.print(player, {"", "[color=0.75,0.85,1]", {"toc-ui.ask-where"}, "[/color]"})
  end
end

function A.close(q)
  open_set()[q] = nil
  local still = any_open()
  for _, player in pairs(game.players) do
    remove_buttons(player)
    if not still then flag(player, false) end
  end
  -- another question still open (never in act II, but cheap to keep right) keeps its buttons
  if still then for _, player in pairs(game.connected_players) do A.restore(player) end end
end

-- The reaction message for question q: "<base>a", "<base>b" or "<base>c" (silence). A question
-- left unanswered says so when it is decided (round 8: "defaulted silently").
function A.reaction(q, base)
  local a = answers()[q]
  A.close(q)
  -- after the first ship reached Nauvis (v0.13.1) the radio says only the postcards: a question
  -- still open closes without a word (its reaction would never play)
  if storage.epilogue and storage.epilogue.won then return end
  if not a then lib.note({"toc-ui.ask-decided-silence"}) end
  lib.enqueue(base .. (a or "c"))
end

A.NUDGE_S = 60 -- seconds with the radio closed and a question open before it opens again, once

-- Once a second (act2.tick): a question still open while a player's radio is closed opens the
-- radio again, once per question and player, with a line in the chat.
function A.tick()
  local open = open_set()
  if not next(open) then return end
  storage.ask_since = storage.ask_since or {}
  storage.ask_nudged = storage.ask_nudged or {}
  for q in pairs(open) do
    local since = storage.ask_since[q] or game.tick
    storage.ask_since[q] = since
    if game.tick - since >= A.NUDGE_S * 60 then
      local said = storage.ask_nudged[q] or {}
      storage.ask_nudged[q] = said
      for _, player in pairs(game.connected_players) do
        local f = player.gui.screen.toc_radio
        if not said[player.index] and not (f and f.valid and f.visible) then
          said[player.index] = true
          f = lib.radio_frame(player)
          f.visible = true
          add_buttons(player, q)
          flag(player, true)
          lib.print(player, {"", "[color=0.75,0.85,1]", {"toc-ui.ask-waiting"}, "[/color]"})
        end
      end
    end
  end
end

function A.on_gui_click(el, player)
  local q, k = el.name:match("^toc_ask_(%d+)_([ab])$")
  if not q then return false end
  q = tonumber(q)
  if not open_set()[q] then remove_buttons(player); return true end
  answers()[q] = k
  A.close(q)
  for _, p in pairs(game.connected_players) do
    lib.print(p, {"", "[color=0.75,0.85,1]", {"toc-ui.ask-you", player.name}, "[/color] ", {KEYS[q][k]}})
  end
  return true
end

-- A rebuilt or newly opened radio gets the buttons back while a question is open.
function A.restore(player)
  for q in pairs(open_set()) do add_buttons(player, q) end
  if any_open() then flag(player, true) end
end

return A
