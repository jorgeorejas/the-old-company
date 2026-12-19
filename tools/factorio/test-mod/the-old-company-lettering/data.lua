-- Test-only (tools/factorio/lettering_ref.py): can a display panel be bigger than 1x1 and keep
-- its Alt caption, its hover text and its map caption? Two copies of the vanilla panel, 2x1 and
-- 3x1, with the vanilla sprite stretched (only the size matters here, not the look).
local util = require("util")
local base = data.raw["display-panel"]["display-panel"]
for _, w in pairs({2, 3}) do
  local p = util.table.deepcopy(base)
  p.name = "toc-lettering-panel-" .. w .. "x1"
  p.minable = nil
  p.collision_box = {{-w / 2 + 0.1, -0.4}, {w / 2 - 0.1, 0.4}}
  p.selection_box = {{-w / 2, -0.5}, {w / 2, 0.5}}
  -- scale only the art; the caption and icon are drawn by the engine
  for _, dir in pairs({"north", "east", "south", "west"}) do
    local layers = p.sprites[dir].layers
    for _, l in pairs(layers) do
      l.scale = 0.5 * w
    end
  end
  p.max_text_width = 400 * w
  data:extend({p})
end
