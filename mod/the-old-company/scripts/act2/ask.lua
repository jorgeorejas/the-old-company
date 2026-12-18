-- Morwen's questions (6 in the whole arc; Act II has 1 and 2).
-- When a message marked `ask = n` arrives, two answers appear under it in the radio.
-- Saying nothing also counts: the reaction is chosen when the next milestone comes.
local lib = require("scripts.lib")

local A = {}
local KEYS = {
  [1] = {a = "toc-ui.ask-1-a", b = "toc-ui.ask-1-b"},
  [2] = {a = "toc-ui.ask-2-a", b = "toc-ui.ask-2-b"},
  -- act III: Saint Orrin's harbourmaster (m29)
  [3] = {a = "toc-ui.ask-3-a", b = "toc-ui.ask-3-b"},
}

local function answers()
  storage.answers = storage.answers or {}
  return storage.answers
end

function A.answer(q) return answers()[q] end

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

-- Called by lib after a radio message is delivered.
function A.on_deliver(id, msg)
  if not (msg and msg.ask) then return end
  open_set()[msg.ask] = true
  for _, player in pairs(game.connected_players) do add_buttons(player, msg.ask) end
end

function A.close(q)
  open_set()[q] = nil
  for _, player in pairs(game.players) do remove_buttons(player) end
end

-- The reaction message for question q: "<base>a", "<base>b" or "<base>c" (silence).
function A.reaction(q, base)
  local a = answers()[q] or "c"
  A.close(q)
  lib.enqueue(base .. a)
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
end

return A
