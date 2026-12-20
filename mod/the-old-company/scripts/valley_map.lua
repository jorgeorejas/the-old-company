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

function M.open(player)
  M.close(player)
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
  local inner = lib.add_el(f, {type = "frame", direction = "vertical", style = "inside_shallow_frame_with_padding"})
  local pic = lib.add_el(inner, {type = "sprite", sprite = M.sprite(player)})
  pcall(function()
    -- fit smaller screens: never wider than the screen less a margin
    local res, scale = player.display_resolution, player.display_scale
    local k = math.min(1, (res.width / scale - 80) / W, (res.height / scale - 180) / H)
    pic.style.width = math.floor(W * k)
    pic.style.height = math.floor(H * k)
    pic.style.stretch_image_to_widget_size = true
  end)
  local hint = lib.add_el(inner, {type = "label", caption = {"toc-ui.map-hint"}})
  pcall(function() hint.style.single_line = false; hint.style.top_margin = 6 end)
  pcall(function() f.force_auto_center() end)
  player.opened = f
end

function M.toggle(player)
  local f = player.gui.screen.toc_valley_map
  if f and f.valid then f.destroy() else M.open(player) end
end

-- Once per player, when they first reach the Valley.
function M.first(player)
  storage.map_shown = storage.map_shown or {}
  if storage.map_shown[player.index] then return end
  storage.map_shown[player.index] = true
  M.open(player)
end

return M
