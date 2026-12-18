-- The Old Company · Act III data: the oil of the Saltmouth coast (slice 9 of docs/prototipo.md;
-- apuesta, 18 Dec 2026, Claude, docs/acto3.md «Los pozos y el muelle en el juego»).
--
--   * the Ebbwater Wells: three Company pumpjacks that are scenery (a pumpjack of the player's
--     force would research Oil processing by its own trigger the moment the act opened), the
--     still (an oil refinery on no power, its recipe set by the script), the gas holder and the
--     street's gas lamps (lamps on no power: they light at dusk);
--   * Saint Orrin quay: the coast refinery, the quay's tanks and the town gas main;
--   * two hoverable gaps with their own words (what goes in, what comes out, the research);
--   * the patent Marsh wells, hidden until the wells give it.
local util = require("util")
local deepcopy = util.table.deepcopy

local function company(proto, name)
  local p = deepcopy(proto)
  p.name = name
  p.minable = nil
  p.next_upgrade = nil
  p.fast_replaceable_group = nil
  p.placeable_by = nil
  p.hidden_in_factoriopedia = true
  return p
end

local extend = {}

-- A Company pumpjack: scenery that rocks its horsehead. The script puts its crude in the still.
local pj = data.raw["mining-drill"] and data.raw["mining-drill"]["pumpjack"]
if pj then
  local head = {
    filename = "__base__/graphics/entity/pumpjack/pumpjack-horsehead.png", priority = "high",
    animation_speed = 0.4, scale = 0.5, line_length = 8, width = 206, height = 172, frame_count = 40,
    shift = util.by_pixel(-4.5, -29),
  }
  local head_shadow = {
    filename = "__base__/graphics/entity/pumpjack/pumpjack-horsehead-shadow.png", priority = "high",
    animation_speed = 0.4, draw_as_shadow = true, line_length = 8, width = 292, height = 78, frame_count = 40,
    scale = 0.5, shift = util.by_pixel(17.75, 14.5),
  }
  local base = {
    filename = "__base__/graphics/entity/pumpjack/pumpjack-base.png", priority = "extra-high",
    width = 261, height = 273, scale = 0.5, shift = util.by_pixel(-2.25, -4.75), repeat_count = 40,
  }
  local base_shadow = {
    filename = "__base__/graphics/entity/pumpjack/pumpjack-base-shadow.png", width = 261, height = 273,
    scale = 0.5, draw_as_shadow = true, shift = util.by_pixel(-2, -5), repeat_count = 40,
  }
  extend[#extend + 1] = {
    type = "simple-entity-with-owner",
    name = "toc-company-pumpjack",
    icons = {{icon = pj.icon or "__base__/graphics/icons/pumpjack.png", icon_size = pj.icon_size or 64}},
    flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable"},
    hidden_in_factoriopedia = true,
    max_health = 200,
    collision_box = pj.collision_box,
    selection_box = pj.selection_box,
    animations = {layers = {base, base_shadow, head, head_shadow}},
    render_layer = "object",
  }
end

-- The Company's own refining recipes: copies of basic and advanced oil processing, always known
-- but hidden, in a category only the Company's two refineries have. A machine will not run a
-- recipe its force has not researched, and the still and the quay must run before the player
-- has Oil processing (the first crude a pumpjack of the player's mines researches it). Once
-- awake, they take any oil recipe the player knows as well.
local function is_21()
  local v = (mods and mods["base"]) or "2.0.0"
  local a, b = v:match("^(%d+)%.(%d+)")
  a, b = tonumber(a) or 2, tonumber(b) or 0
  return a > 2 or (a == 2 and b >= 1)
end
extend[#extend + 1] = {type = "recipe-category", name = "toc-company-refining"}
for _, pair in pairs({{"basic-oil-processing", "toc-company-basic-oil"}, {"advanced-oil-processing", "toc-company-advanced-oil"}}) do
  local v = data.raw.recipe[pair[1]]
  if v then
    local c = deepcopy(v)
    c.name = pair[2]
    c.enabled = true
    c.hidden = true
    c.hide_from_player_crafting = true
    c.localised_name = {"recipe-name." .. pair[1]}
    if is_21() then c.categories = {"toc-company-refining"}; c.category = nil else c.category = "toc-company-refining" end
    extend[#extend + 1] = c
  end
end

-- The Ebbwater still and the coast refinery: oil refineries of the Company's, on no power.
local ref = data.raw["assembling-machine"]["oil-refinery"]
if ref then
  for _, name in pairs({"toc-ebbwater-still", "toc-coast-refinery"}) do
    local r = company(ref, name)
    local cats = {"toc-company-refining"}
    for _, c in pairs(ref.crafting_categories or {}) do cats[#cats + 1] = c end
    r.crafting_categories = cats
    r.energy_source = {type = "void"}
    r.module_slots = 0
    r.allowed_effects = {"speed", "consumption"}
    extend[#extend + 1] = r
  end
end

-- Tanks: the gas holder at Ebbwater, the quay's three tanks, Saint Orrin's gas main.
local tank = data.raw["storage-tank"]["storage-tank"]
if tank then
  for _, name in pairs({"toc-gas-holder", "toc-quay-tank", "toc-gas-main"}) do
    extend[#extend + 1] = company(tank, name)
  end
end

-- Ebbwater's gas lamps: a small lamp on no power, lit at dusk once the still burns again.
local lamp = data.raw.lamp and data.raw.lamp["small-lamp"]
if lamp then
  local l = company(lamp, "toc-gas-lamp")
  l.energy_source = {type = "void"}
  l.light = {intensity = 0.85, size = 30, color = {1, 0.82, 0.55}}
  l.circuit_wire_max_distance = 0
  extend[#extend + 1] = l
end

-- The two hoverable gaps of this slice: like toc-gap-3x3 (data.lua), with their own words.
for _, name in pairs({"toc-gap-well", "toc-gap-quay"}) do
  extend[#extend + 1] = {
    type = "simple-entity-with-owner",
    name = name,
    icons = {{icon = "__core__/graphics/icons/unknown.png", icon_size = 64}},
    flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-flammable",
      "not-repairable", "not-upgradable", "no-copy-paste"},
    hidden_in_factoriopedia = true,
    max_health = 1,
    collision_box = {{-1.4, -1.4}, {1.4, 1.4}},
    collision_mask = {layers = {}},
    selection_box = {{-1.5, -1.5}, {1.5, 1.5}},
    selection_priority = 1,
    picture = {filename = "__core__/graphics/empty.png", width = 1, height = 1},
    render_layer = "floor",
  }
end

-- Patent: Marsh wells (Ebbwater Wells): +10 % productivity on crude oil refining.
extend[#extend + 1] = {
  type = "technology",
  name = "toc-patent-marsh-wells",
  icons = {{icon = "__base__/graphics/technology/oil-gathering.png", icon_size = 256}},
  effects = {
    {type = "change-recipe-productivity", recipe = "basic-oil-processing", change = 0.1},
    {type = "change-recipe-productivity", recipe = "advanced-oil-processing", change = 0.1},
  },
  unit = {count = 10, ingredients = {{"automation-science-pack", 1}}, time = 10},
  enabled = false,
  visible_when_disabled = false, -- the wells give it
  order = "a-toc-e",
}

data:extend(extend)
