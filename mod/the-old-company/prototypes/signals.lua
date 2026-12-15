-- The Old Company · signal ruins · data stage
-- Company ghost trains (they need no fuel and nobody can drive or mine them)
-- and the signal box that holds the levers.
local deepcopy = require("util").table.deepcopy

local GHOST_TINT = {r = 0.55, g = 0.68, b = 0.78, a = 0.55}

local function ghostify(proto, name)
  local p = deepcopy(proto)
  p.name = name
  p.minable = nil
  p.placeable_by = nil
  p.fast_replaceable_group = nil
  p.next_upgrade = nil
  p.hidden = true
  p.allow_manual_color = false
  p.color = GHOST_TINT
  p.default_copy_color_from_train_stop = false
  p.flags = {"not-blueprintable", "not-deconstructable", "not-on-map", "placeable-off-grid", "no-copy-paste"}
  p.max_health = 100000
  return p
end

local out = {}
local loco = data.raw.locomotive and data.raw.locomotive["locomotive"]
if loco then
  local g = ghostify(loco, "toc-ghost-locomotive")
  g.energy_source = {type = "void"}
  g.max_power = "3MW" -- ghosts pull away briskly, so tests stay short
  out[#out + 1] = g
end
local wagon = data.raw["cargo-wagon"] and data.raw["cargo-wagon"]["cargo-wagon"]
if wagon then
  local g = ghostify(wagon, "toc-ghost-wagon")
  g.inventory_size = 1
  out[#out + 1] = g
end

-- The signal box: a small Company building beside each signal ruin. It only
-- shows the levers; the puzzle itself lives in control.
local chest = data.raw.container["wooden-chest"]
local box = deepcopy(chest)
box.name = "toc-signal-box"
box.inventory_size = 1
box.minable = nil
box.placeable_by = nil
box.next_upgrade = nil
box.fast_replaceable_group = nil
box.flags = {"placeable-neutral", "not-blueprintable", "not-deconstructable"}
box.collision_box = {{-0.9, -0.9}, {0.9, 0.9}}
box.selection_box = {{-1, -1}, {1, 1}}
local function scale_sprite(s, k)
  if type(s) ~= "table" then return end
  if s.layers then
    for _, l in pairs(s.layers) do scale_sprite(l, k) end
    return
  end
  s.scale = (s.scale or 1) * k
  if s.shift then s.shift = {s.shift[1] * k, s.shift[2] * k} end
end
scale_sprite(box.picture, 2)
out[#out + 1] = box

data:extend(out)
