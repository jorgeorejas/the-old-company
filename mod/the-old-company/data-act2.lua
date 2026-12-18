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

-- The village drawing office (apuesta, 18 Dec 2026, Claude, after blind round 8: the veteran's
-- labs were 2,000 tiles from Low Kessick when it found the cannery patent). From stage 2 each
-- village lends the player the Company's old drawing office by its goods shed: a lab that needs
-- no power, so its patent can be researched there. One per village, not minable.
local base_lab = data.raw.lab and data.raw.lab["lab"]
if base_lab then
  local office = deepcopy(base_lab)
  office.name = "toc-drawing-office"
  office.minable = nil
  office.energy_source = {type = "void"}
  office.next_upgrade = nil
  office.fast_replaceable_group = nil
  office.module_slots = 0
  office.allowed_effects = {}
  office.flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable", "not-upgradable"}
  office.placeable_by = nil
  data:extend({office})
end

-- Maestro Pit (closing ruin of Act II) -------------------------------------------
local iron = data.raw.container["iron-chest"]
local cage = deepcopy(iron)
cage.name = "toc-maestro-cage"
cage.minable = nil
cage.inventory_size = 32
cage.next_upgrade = nil
cage.fast_replaceable_group = nil
cage.circuit_wire_max_distance = 12

local lamp = data.raw.lamp["small-lamp"]
local winder = deepcopy(lamp)
winder.name = "toc-maestro-winder"
winder.minable = nil
winder.energy_source = {type = "void"}
winder.next_upgrade = nil
winder.fast_replaceable_group = nil
winder.circuit_wire_max_distance = 12

local board = deepcopy(cc)
board.name = "toc-maestro-board"
board.minable = nil
board.next_upgrade = nil
board.fast_replaceable_group = nil

data:extend({cage, winder, board})

-- Samar, Emsbach and the villages' third stage ----------------------------------------
-- Factorio 2.0 and 2.1 name a recipe's category differently (see data.lua).
local function is_21()
  local v = (mods and mods["base"]) or "2.0.0"
  local a, b = v:match("^(%d+)%.(%d+)")
  a, b = tonumber(a) or 2, tonumber(b) or 0
  return a > 2 or (a == 2 and b >= 1)
end
local function set_category(recipe, cat)
  if is_21() then recipe.categories = {cat} else recipe.category = cat end
end
local G = "__the-old-company__/graphics/"
local function icon(name) return {{icon = G .. "icons/" .. name .. ".png", icon_size = 64}} end

-- Company notice board: where the villages' Trust rebuilds a broken work (scripts/act2/works.lua).
local works_board = deepcopy(cc)
works_board.name = "toc-works-board"
works_board.minable = nil
works_board.next_upgrade = nil
works_board.fast_replaceable_group = nil
works_board.icons = icon("icon-notice-board")
works_board.icon = nil
works_board.icon_size = nil
data:extend({works_board})

-- Bread and tins. They spoil only where the game has spoiling (Space Age installed).
local spoils = feature_flags and feature_flags["spoiling"]
local spoil_to = data.raw.item["spoilage"] and "spoilage" or nil
local grain = {type = "item", name = "toc-grain", icons = icon("icon-grain"), subgroup = "intermediate-product",
  order = "z[toc]-a[grain]", stack_size = 100}
local bread = {type = "item", name = "toc-bread", icons = icon("icon-bread"), subgroup = "intermediate-product",
  order = "z[toc]-b[bread]", stack_size = 50}
local tins = {type = "item", name = "toc-tins", icons = icon("icon-tins"), subgroup = "intermediate-product",
  order = "z[toc]-c[tins]", stack_size = 50}
if spoils then
  bread.spoil_ticks = 30 * 60 * 60     -- 30 min (villages area)
  tins.spoil_ticks = 3 * 60 * 60 * 60  -- 3 h
  bread.spoil_result = spoil_to
  tins.spoil_result = spoil_to
end

-- Company allotment: grows grain from water (an assembling machine 2 with one fixed recipe).
data:extend({{type = "recipe-category", name = "toc-farming"}})
local am2 = data.raw["assembling-machine"]["assembling-machine-2"]
local farm_item = {type = "item", name = "toc-farm", icons = icon("icon-farm"), subgroup = "production-machine",
  order = "z[toc-farm]", place_result = "toc-farm", stack_size = 20}
local extend = {grain, bread, tins, farm_item}
if am2 then
  local farm = deepcopy(am2)
  farm.name = "toc-farm"
  farm.icons = icon("icon-farm")
  farm.icon = nil
  farm.icon_size = nil
  farm.minable = {mining_time = 0.3, result = "toc-farm"}
  farm.crafting_categories = {"toc-farming"}
  farm.fixed_recipe = "toc-grow-grain"
  farm.next_upgrade = nil
  farm.fast_replaceable_group = nil
  farm.module_slots = 0
  farm.allowed_effects = {"consumption", "speed"}
  extend[#extend + 1] = farm
end

local grow = {type = "recipe", name = "toc-grow-grain", enabled = false, energy_required = 20,
  icons = icon("icon-grain"), subgroup = "intermediate-product", order = "z[toc]-a[grain]",
  ingredients = {{type = "fluid", name = "water", amount = 20}},
  results = {{type = "item", name = "toc-grain", amount = 4}}}
set_category(grow, "toc-farming")
-- baked in any furnace, like a plate
local bake = {type = "recipe", name = "toc-bake-bread", enabled = false, energy_required = 6,
  ingredients = {{type = "item", name = "toc-grain", amount = 2}},
  results = {{type = "item", name = "toc-bread", amount = 1}}}
set_category(bake, "smelting")
local pack = {type = "recipe", name = "toc-pack-tins", enabled = false, energy_required = 4,
  ingredients = {{type = "item", name = "toc-grain", amount = 2}, {type = "item", name = "iron-plate", amount = 1}},
  results = {{type = "item", name = "toc-tins", amount = 2}}}
local farm_recipe = {type = "recipe", name = "toc-farm", enabled = false, energy_required = 4,
  ingredients = {{type = "item", name = "stone-brick", amount = 10}, {type = "item", name = "pipe", amount = 10},
    {type = "item", name = "iron-gear-wheel", amount = 5}},
  results = {{type = "item", name = "toc-farm", amount = 1}}}
extend[#extend + 1] = grow
extend[#extend + 1] = bake
extend[#extend + 1] = pack
extend[#extend + 1] = farm_recipe

-- Company patents the villages open (tree decisions, 16 Dec 2026): Grindle Row's stage 2
-- shows the bakery, Low Kessick's the cannery. Researched in the lab like any technology,
-- but hidden until the village asks (scripts/act2/village.lua turns them on). 50 units of 15 s
-- since 0.10.1 (100 of 30 s before; apuesta, 18 Dec 2026, Claude): with the village's drawing
-- office alone that is 12.5 minutes.
local packs = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}
extend[#extend + 1] = {
  type = "technology", name = "toc-company-bakery",
  icons = {{icon = G .. "icons/icon-bread.png", icon_size = 64}},
  effects = {{type = "unlock-recipe", recipe = "toc-farm"}, {type = "unlock-recipe", recipe = "toc-grow-grain"},
    {type = "unlock-recipe", recipe = "toc-bake-bread"}},
  unit = {count = 50, ingredients = packs, time = 15},
  enabled = false, visible_when_disabled = false, order = "a-toc-c",
}
extend[#extend + 1] = {
  type = "technology", name = "toc-company-cannery",
  icons = {{icon = G .. "icons/icon-tins.png", icon_size = 64}},
  prerequisites = {"toc-company-bakery"},
  effects = {{type = "unlock-recipe", recipe = "toc-pack-tins"}},
  unit = {count = 50, ingredients = packs, time = 15},
  enabled = false, visible_when_disabled = false, order = "a-toc-d",
}
data:extend(extend)
