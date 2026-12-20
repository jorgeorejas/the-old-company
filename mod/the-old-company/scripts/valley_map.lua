-- The Valley map: an old Company survey (graphics/gui/valley-map-{en,es}.png, drawn by
-- art/map/valley_map.py from the chosen Nauvis map). Like the mission maps of Story Missions,
-- it shows where everything is before you have seen it: it opens once when you arrive, and
-- again from the radio's "Map" button or /toc-map. The game map (M) only reveals a place
-- when Morwen sends you there (lib.reveal, radio-messages.lua "reveal").
local lib = require("scripts.lib")

local M = {}
local W, H = 1720, 848  -- graphics/gui/valley-map-*.png (data.lua)

function M.sprite(player)
  local loc = player.locale or "en"
  if loc:sub(1, 2) == "es" then return "toc-valley-map-es" end
  return "toc-valley-map-en"
end

function M.close(player)
  local f = player.gui.screen.toc_valley_map
  if f and f.valid then f.destroy() end
end

-- The picture's size for this player's screen, in GUI units: at most 85% of the screen's width
-- and 75% of its height (the title and the hint need the rest), never above its native size.
local function fit(player, pic, hint)
  local w, h = lib.fit_size(player, W, H, 0.85, 0.75, {w = 60, h = 170})
  pcall(function()
    pic.style.width = w
    pic.style.height = h
    pic.style.stretch_image_to_widget_size = true
  end)
  -- the hint wraps under the picture instead of widening the window past it
  pcall(function() hint.style.single_line = false; hint.style.maximal_width = w; hint.style.top_margin = 6 end)
end

function M.open(player)
  M.close(player)
  if storage.map_due then storage.map_due[player.index] = nil end
  local f = lib.add_el(player.gui.screen, {type = "frame", name = "toc_valley_map", direction = "vertical"})
  local head = lib.add_el(f, {type = "flow", direction = "horizontal"})
  lib.add_el(head, {type = "label", caption = {"toc-ui.map-title"}, style = "frame_title"})
  local drag = lib.add_el(head, {type = "empty-widget", style = "draggable_space_header"})
  pcall(function()
    drag.style.horizontally_stretchable = true
    drag.style.height = 24
    drag.style.minimal_width = 24
    drag.drag_target = f
  end)
  lib.add_el(head, {type = "button", name = "toc_map_close", caption = "x", style = "mini_button"})
  local inner = lib.add_el(f, {type = "frame", name = "inner", direction = "vertical", style = "inside_shallow_frame_with_padding"})
  local pic = lib.add_el(inner, {type = "sprite", name = "pic", sprite = M.sprite(player)})
  local hint = lib.add_el(inner, {type = "label", name = "hint", caption = {"toc-ui.map-hint"}})
  fit(player, pic, hint)
  pcall(function() f.force_auto_center() end)
  pcall(function() f.bring_to_front() end)
  player.opened = f
end

function M.toggle(player)
  local f = player.gui.screen.toc_valley_map
  if f and f.valid then f.destroy() else M.open(player) end
end

-- Once per player, when they first reach the Valley. Not at once: during on_player_created the
-- game says every screen is 1920x1080 at 100% (LuaPlayer.display_resolution, display_scale) and
-- sends the real ones shortly after, so a map sized then overflowed a Retina Mac at 200% (Jorge,
-- 20 dic 2026). It opens at the first word of the player's real screen (M.on_display_changed) or
-- a moment later (M.tick, every second); if the screen comes after that, it fits itself again.
function M.first(player)
  storage.map_shown = storage.map_shown or {}
  if storage.map_shown[player.index] then return end
  storage.map_shown[player.index] = true
  storage.map_due = storage.map_due or {}
  storage.map_due[player.index] = game.tick + 10
end

function M.tick()
  if not (storage.map_due and next(storage.map_due)) then return end
  for index, due in pairs(storage.map_due) do
    local player = game.get_player(index)
    if not (player and player.valid) then
      storage.map_due[index] = nil
    elseif player.connected and game.tick >= due then
      M.open(player)
    end
  end
end

-- The screen changed (or the game said what it really is): an open map is fitted again, a map
-- still to open opens now.
function M.on_display_changed(event)
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return end
  if storage.map_due and storage.map_due[player.index] and player.connected then M.open(player) return end
  local f = player.gui.screen.toc_valley_map
  if not (f and f.valid and f.inner and f.inner.pic and f.inner.hint) then return end
  fit(player, f.inner.pic, f.inner.hint)
  pcall(function() f.force_auto_center() end)
end

-- The player's language came in: an open map takes the picture in that language. Like the
-- screen, LuaPlayer.locale is "en" for everyone during on_player_created and the real one comes
-- shortly after with on_player_locale_changed, often after the arrival map is open (Jorge's
-- Spanish game showed the English picture, 20 dic 2026).
function M.on_locale_changed(event)
  local player = game.get_player(event.player_index)
  if not (player and player.valid) then return end
  local f = player.gui.screen.toc_valley_map
  if not (f and f.valid and f.inner and f.inner.pic) then return end
  pcall(function() f.inner.pic.sprite = M.sprite(player) end)
end

return M
