-- The Old Company · Act II data: Grindle Row's goods shed and demand signal.
local deepcopy = require("util").table.deepcopy

-- Goods shed: a 6 x 2 Company container by the halt, drawn as a row of steel crates.
local steel = data.raw.container["steel-chest"]
local depot = deepcopy(steel)
depot.name = "toc-village-depot"
depot.minable = nil
depot.inventory_size = 96
depot.collision_box = {{-2.9, -0.9}, {2.9, 0.9}}
depot.selection_box = {{-3, -1}, {3, 1}}
depot.next_upgrade = nil
depot.fast_replaceable_group = nil
depot.circuit_wire_max_distance = 9
local layers = {}
for _, dx in pairs({-2.5, -1.5, -0.5, 0.5, 1.5, 2.5}) do
  for _, dy in pairs({-0.5, 0.5}) do
    local src = steel.picture.layers or {steel.picture}
    for _, l in pairs(src) do
      local c = deepcopy(l)
      local sh = c.shift or {0, 0}
      c.shift = {(sh[1] or sh.x or 0) + dx, (sh[2] or sh.y or 0) + dy}
      layers[#layers + 1] = c
    end
  end
end
depot.picture = {layers = layers}

-- Demand signal: a constant combinator the village writes into, one slot per good.
local cc = data.raw["constant-combinator"]["constant-combinator"]
local sig = deepcopy(cc)
sig.name = "toc-village-signal"
sig.minable = nil
sig.next_upgrade = nil
sig.fast_replaceable_group = nil

data:extend({depot, sig})
