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
local G = "__the-old-company__/graphics/"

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

-- The Company's pipe from the quay's heavy oil tank to the tanker jetty: an underground pipe that
-- runs 41 tiles under the quay (tanker pass, v0.14.10; apuesta, 20 Dec 2026, Claude, docs/arte.md
-- «Pantalán»), so the line to the ship reads without fencing off the quay's ground.
local ptg = data.raw["pipe-to-ground"] and data.raw["pipe-to-ground"]["pipe-to-ground"]
if ptg then
  local p = company(ptg, "toc-jetty-pipe")
  for _, c in pairs(p.fluid_box.pipe_connections or {}) do
    -- its own category underground: a pipe-to-ground the player lays on the line (y 1044.5)
    -- neither steals the Company's link nor gets the heavy oil
    if c.connection_type == "underground" then
      c.max_underground_distance = 45
      c.connection_category = "toc-jetty-pipe"
    end
  end
  extend[#extend + 1] = p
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

-- The Company's light oil cracking (since 0.11.3; apuesta, 19 Dec 2026, Claude, docs/acto3.md
-- «Tras la novena ronda»): a copy of light oil cracking that comes back with the Marsh wells
-- patent, so Saint Orrin quay needs Oil processing and the wells, not Advanced oil processing
-- (all of blue science: round 9 met it as a cliff). Made in a chemical plant, as the original.
local crack = data.raw.recipe["light-oil-cracking"]
local crack_name
if crack then
  local c = deepcopy(crack)
  c.name = "toc-company-light-oil-cracking"
  crack_name = c.name
  c.enabled = false
  c.localised_name = {"recipe-name.toc-company-light-oil-cracking"}
  c.order = (crack.order or "b") .. "-toc"
  extend[#extend + 1] = c
end

-- Patent: Marsh wells (Ebbwater Wells): +10 % productivity on crude oil refining.
extend[#extend + 1] = {
  type = "technology",
  name = "toc-patent-marsh-wells",
  icons = {{icon = "__base__/graphics/technology/oil-gathering.png", icon_size = 256}},
  effects = {
    {type = "change-recipe-productivity", recipe = "basic-oil-processing", change = 0.1},
    {type = "change-recipe-productivity", recipe = "advanced-oil-processing", change = 0.1},
    crack_name and {type = "unlock-recipe", recipe = crack_name} or nil,
  },
  unit = {count = 10, ingredients = {{"automation-science-pack", 1}}, time = 10},
  enabled = false,
  visible_when_disabled = false, -- the wells give it
  order = "a-toc-e",
}

-- Slice 10 (act III close, v0.11.2; apuesta, 18 Dec 2026, Claude, docs/acto3.md) --------------
-- The ore staithe: two bunkers that take iron ore only (their slots are filtered by the script),
-- the tipple at the end of the pier (a 2 x 2 box with circuit connectors that only the script
-- empties), the tide gauge and the Company clock (constant combinators the script writes T into).
local steel = data.raw.container["steel-chest"]
local iron = data.raw.container["iron-chest"]
if steel then
  local b = company(steel, "toc-staithe-bunker")
  b.inventory_size = 20
  b.inventory_type = "with_filters_and_bar"
  b.collision_box = {{-1.4, -1.4}, {1.4, 1.4}}
  b.selection_box = {{-1.5, -1.5}, {1.5, 1.5}}
  b.circuit_wire_max_distance = 9
  local layers = {}
  for _, l in pairs(steel.picture and (steel.picture.layers or {steel.picture}) or {}) do
    local c = deepcopy(l)
    c.scale = (c.scale or 1) * 3
    local sh = c.shift or {0, 0}
    c.shift = {(sh[1] or sh.x or 0) * 3, (sh[2] or sh.y or 0) * 3}
    layers[#layers + 1] = c
  end
  b.picture = {layers = layers}
  extend[#extend + 1] = b
end
if iron then
  local t = company(iron, "toc-staithe-tipple")
  t.inventory_size = 1
  t.collision_box = {{-0.9, -0.9}, {0.9, 0.9}}
  t.selection_box = {{-1, -1}, {1, 1}}
  t.circuit_wire_max_distance = 9
  local layers = {}
  for _, l in pairs(iron.picture and (iron.picture.layers or {iron.picture}) or {}) do
    local c = deepcopy(l)
    c.scale = (c.scale or 1) * 2
    local sh = c.shift or {0, 0}
    c.shift = {(sh[1] or sh.x or 0) * 2, (sh[2] or sh.y or 0) * 2}
    layers[#layers + 1] = c
  end
  t.picture = {layers = layers}
  extend[#extend + 1] = t
end
local cc = data.raw["constant-combinator"]["constant-combinator"]
if cc then
  -- a cast-iron pillar with a round dial (fourth pass, 19 dic 2026, Claude: a combinator with a
  -- dial floating over it read as a GUI widget). The face, its ticks and the red high-water mark are
  -- the sprite's (art/blender/props.py, dial); the needle is drawn by the script (staithe.lua).
  local D = require("prototypes.props_list").dial
  local function pillar()
    return {layers = {
      {filename = G .. "entity/props/dial.png", width = D.width, height = D.height, scale = D.scale, shift = D.shift},
      {filename = G .. "entity/props/dial-shadow.png", width = D.width, height = D.height, scale = D.scale, shift = D.shift,
        draw_as_shadow = true},
    }}
  end
  local none = {filename = "__core__/graphics/empty.png", width = 1, height = 1}
  for _, name in pairs({"toc-tide-gauge", "toc-staithe-clock"}) do
    local g = company(cc, name)
    g.circuit_wire_max_distance = 9
    g.sprites = {north = pillar(), east = pillar(), south = pillar(), west = pillar()}
    g.activity_led_sprites = {north = none, east = none, south = none, west = none}
    g.activity_led_light = nil
    g.selection_box = {{-0.6, -2.2}, {0.6, 0.4}}
    extend[#extend + 1] = g
  end
end

-- Number One Works, seen from afar (act IV's wall comes with the act III close): the gate of the
-- works, shut. A stone wall of the Company's that says what it is.
local wall = data.raw.wall and data.raw.wall["stone-wall"]
if wall then
  extend[#extend + 1] = company(wall, "toc-works-gate")
end

data:extend(extend)
