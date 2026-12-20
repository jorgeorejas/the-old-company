-- The Old Company · Act IV data: Number One Works, the compound and the blast furnace (slice 11
-- of docs/prototipo.md, v0.12.0; apuesta, 19 Dec 2026, Claude, docs/acto4.md «El horno en el juego»).
--
--   * coke, pig iron, slag and hot blast (a fluid);
--   * the furnace line's four stations: the coke oven (burner, washed coal into coke), the hot
--     blast stove (void, petroleum gas into hot blast), the blast furnace (void, 9 x 9: ore, coke,
--     stone for flux and hot blast into pig iron and slag) and the converter (void, pig iron into
--     steel); each with one fixed recipe in a category of its own;
--   * the slag mill (burner, slag into stone): what the furnace's gap wants, never named by it;
--   * Company pieces: bunkers that take one thing, the sidings' gas tank, inserters on no power
--     that can be filtered, the furnace ledger, the furnace control, the slag tip, the gap;
--   * the patent "Number One drawings" (the ledger gives it): the recipes of the coke oven, the
--     converter and the slag mill.
-- Machines of the player's force only run recipes the force has: the process recipes are known
-- from the start (no machine but these takes their categories), only the machines themselves wait
-- for the patent. Art: vanilla sprites tinted and scaled until the own sprites come (docs/arte.md).
local util = require("util")
local deepcopy = util.table.deepcopy

local function version()
  local v = (mods and mods["base"]) or "2.0.0"
  local a, b, c = v:match("^(%d+)%.(%d+)%.?(%d*)")
  return tonumber(a) or 2, tonumber(b) or 0, tonumber(c) or 0
end
local MAJ, MIN, PAT = version()
local IS_21 = MAJ > 2 or (MAJ == 2 and MIN >= 1)
local PLURAL_FUEL = MAJ > 2 or (MAJ == 2 and (MIN > 1 or (MIN == 1 and PAT >= 20)))
local function set_category(recipe, cat)
  if IS_21 then recipe.categories = {cat}; recipe.category = nil else recipe.category = cat end
end
local D = defines.direction

local extend = {}

-- Icons: a vanilla icon with a tint (own icons later, docs/acto4.md «Sprites»)
local function tinted(proto, tint, fallback)
  if not proto then return {{icon = fallback or "__core__/graphics/icons/unknown.png", icon_size = 64, tint = tint}} end
  if proto.icons then
    local out = {}
    for _, ic in pairs(proto.icons) do
      local c = deepcopy(ic)
      c.icon_size = c.icon_size or proto.icon_size or 64
      c.tint = tint
      out[#out + 1] = c
    end
    return out
  end
  return {{icon = proto.icon or fallback or "__core__/graphics/icons/unknown.png", icon_size = proto.icon_size or 64, tint = tint}}
end

-- Every sprite in a graphics table, scaled by k (scale and shift) and tinted.
local function restyle(t, k, tint, seen)
  if type(t) ~= "table" then return end
  seen = seen or {}
  if seen[t] then return end
  seen[t] = true
  if t.filename or t.filenames or t.stripes then
    t.scale = (t.scale or 1) * k
    if t.shift then
      local sx, sy = t.shift[1] or t.shift.x or 0, t.shift[2] or t.shift.y or 0
      t.shift = {sx * k, sy * k}
    end
    if tint and not t.draw_as_shadow and not t.draw_as_light and not t.draw_as_glow then t.tint = tint end
  end
  for _, v in pairs(t) do restyle(v, k, tint, seen) end
end

local CRAFTER = data.raw["assembling-machine"] or {}
local AM1, AM2, AM3 = CRAFTER["assembling-machine-1"], CRAFTER["assembling-machine-2"], CRAFTER["assembling-machine-3"]
local CHEM, REF = CRAFTER["chemical-plant"], CRAFTER["oil-refinery"]
local ITEM = data.raw.item or {}
local FLUID = data.raw.fluid or {}

---------------------------------------------------------------------------
-- Items and the fluid
---------------------------------------------------------------------------
local coke = {type = "item", name = "toc-coke", icons = tinted(ITEM.coal, {r = 0.55, g = 0.55, b = 0.62, a = 1}),
  fuel_value = "8MJ", subgroup = "raw-material", order = "z[toc]-a[coke]", stack_size = 50}
-- coke burns wherever coal does (chemical) and in the Company's coke ovens
if PLURAL_FUEL then coke.fuel_categories = {"chemical"} else coke.fuel_category = "chemical" end
extend[#extend + 1] = coke
extend[#extend + 1] = {type = "item", name = "toc-pig-iron", icons = tinted(ITEM["iron-plate"], {r = 0.6, g = 0.5, b = 0.48, a = 1}),
  subgroup = "raw-material", order = "z[toc]-b[pig-iron]", stack_size = 100}
extend[#extend + 1] = {type = "item", name = "toc-slag", icons = tinted(ITEM.stone, {r = 0.5, g = 0.5, b = 0.55, a = 1}),
  subgroup = "raw-material", order = "z[toc]-c[slag]", stack_size = 50}
local steam = FLUID.steam
extend[#extend + 1] = {type = "fluid", name = "toc-hot-blast", icons = tinted(steam, {r = 1, g = 0.6, b = 0.35, a = 1}),
  default_temperature = 15, max_temperature = 15, heat_capacity = "0.2kJ",
  base_color = {r = 0.85, g = 0.45, b = 0.25}, flow_color = {r = 1, g = 0.7, b = 0.45},
  subgroup = "fluid", order = "z[toc]-a[hot-blast]"}

---------------------------------------------------------------------------
-- Recipe categories and the process recipes (known from the start, hidden from hand crafting)
---------------------------------------------------------------------------
for _, c in pairs({"toc-coking", "toc-hot-blast", "toc-blast-furnace", "toc-converting", "toc-slag-milling"}) do
  extend[#extend + 1] = {type = "recipe-category", name = c}
end
local function process(name, cat, time, ingredients, results, main, icons)
  local r = {type = "recipe", name = name, enabled = true, hide_from_player_crafting = true, energy_required = time,
    ingredients = ingredients, results = results, main_product = main, allow_productivity = false,
    subgroup = "raw-material", order = "z[toc]-" .. name}
  if icons then r.icons = icons end
  set_category(r, cat)
  extend[#extend + 1] = r
end
-- 5 washed coal into 4 coke every 8 s: one oven makes the 30 coke a minute the furnace eats
process("toc-make-coke", "toc-coking", 8, {{type = "item", name = "toc-washed-coal", amount = 5}},
  {{type = "item", name = "toc-coke", amount = 4}}, "toc-coke")
process("toc-heat-blast", "toc-hot-blast", 2, {{type = "fluid", name = "petroleum-gas", amount = 20}},
  {{type = "fluid", name = "toc-hot-blast", amount = 100}}, "toc-hot-blast")
process("toc-smelt-pig-iron", "toc-blast-furnace", 8, {
    {type = "item", name = "iron-ore", amount = 16}, {type = "item", name = "toc-coke", amount = 4},
    {type = "item", name = "stone", amount = 2}, {type = "fluid", name = "toc-hot-blast", amount = 100}},
  {{type = "item", name = "toc-pig-iron", amount = 12}, {type = "item", name = "toc-slag", amount = 2}}, "toc-pig-iron")
process("toc-convert-steel", "toc-converting", 4, {{type = "item", name = "toc-pig-iron", amount = 6}},
  {{type = "item", name = "steel-plate", amount = 3}}, "steel-plate")
process("toc-mill-slag", "toc-slag-milling", 2, {{type = "item", name = "toc-slag", amount = 1}},
  {{type = "item", name = "stone", amount = 1}}, "stone")

---------------------------------------------------------------------------
-- The machines
---------------------------------------------------------------------------
local function box(w, h)
  return {{-w / 2 + 0.3, -h / 2 + 0.3}, {w / 2 - 0.3, h / 2 - 0.3}}, {{-w / 2, -h / 2}, {w / 2, h / 2}}
end

local function pipe_art(src)
  local fb = src and src.fluid_boxes and src.fluid_boxes[1] or {}
  return fb.pipe_picture, fb.pipe_covers
end

-- A machine of the Company's from a vanilla crafter: one fixed recipe, its own size and energy.
local function machine(o)
  local base = o.base
  if not base then return nil end
  local m = deepcopy(base)
  m.name = o.name
  m.icon, m.icon_size = nil, nil
  m.icons = o.icons or tinted(base, o.tint)
  m.crafting_categories = {o.category}
  m.fixed_recipe = o.recipe
  m.crafting_speed = 1
  m.next_upgrade = nil
  m.fast_replaceable_group = nil
  m.module_slots = 0
  m.allowed_effects = {}
  m.effect_receiver = nil
  m.heating_energy = nil
  m.circuit_connector = nil
  m.circuit_wire_max_distance = 0
  m.minable = o.item and {mining_time = 1, result = o.name} or nil
  m.placeable_by = nil
  m.energy_usage = o.energy_usage or "90kW"
  m.energy_source = o.energy_source or {type = "void"}
  local col, sel = box(o.w, o.h)
  m.collision_box, m.selection_box = col, sel
  m.drawing_box = nil
  m.drawing_box_vertical_extension = o.extension
  m.fluid_boxes = o.fluid_boxes
  m.fluid_boxes_off_when_no_fluid_recipe = false
  m.flags = o.item and {"placeable-neutral", "placeable-player", "player-creation"}
    or {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable", "not-upgradable"}
  -- the art: the base's own sprites, scaled to the size and tinted (own sprites later)
  local gs = deepcopy(base.graphics_set or {})
  gs.working_visualisations = nil
  gs.reset_animation_when_frozen = nil
  restyle(gs, o.scale or 1, o.tint)
  m.graphics_set = gs
  m.graphics_set_flipped = nil
  m.water_reflection = nil
  extend[#extend + 1] = m
  if o.item then
    extend[#extend + 1] = {type = "item", name = o.name, icons = m.icons, subgroup = "production-machine",
      order = "z[toc]-" .. o.name, place_result = o.name, stack_size = 10}
  end
  return m
end

local function burner(effectivity)
  return {type = "burner", fuel_categories = {"chemical", "toc-washed"}, effectivity = effectivity or 1,
    fuel_inventory_size = 1, emissions_per_minute = {pollution = 6}}
end

local function fbox(kind, dir, pos, pic, covers)
  return {production_type = kind, volume = 400, pipe_picture = pic, pipe_covers = covers,
    pipe_connections = {{flow_direction = kind, direction = dir, position = pos}}}
end

local BRICK = {r = 0.78, g = 0.55, b = 0.45, a = 1}
local SOOT = {r = 0.55, g = 0.52, b = 0.5, a = 1}

-- 1 Coke oven: 3 x 3, a burner (washed coal or coke), 5 washed coal into 4 coke every 8 s
machine{base = AM1 or AM2, name = "toc-coke-oven", w = 3, h = 3, category = "toc-coking", recipe = "toc-make-coke",
  energy_source = burner(), energy_usage = "90kW", tint = BRICK, item = true}

-- 2 Hot blast stove: 3 x 3, no power; gas in on the south side, hot blast out on the north
local cp_pic, cp_cov = pipe_art(CHEM or AM2)
machine{base = CHEM or AM2, name = "toc-hot-blast-stove", w = 3, h = 3, category = "toc-hot-blast", recipe = "toc-heat-blast",
  tint = {r = 0.9, g = 0.75, b = 0.65, a = 1},
  fluid_boxes = {fbox("input", D.south, {0, 1}, cp_pic, cp_cov), fbox("output", D.north, {0, -1}, cp_pic, cp_cov)}}

-- 3 Blast furnace: 9 x 9, no power; hot blast in on the west side, at its north end
local rf_pic, rf_cov = pipe_art(REF or AM2)
machine{base = REF or AM3 or AM2, name = "toc-blast-furnace", w = 9, h = 9, category = "toc-blast-furnace",
  recipe = "toc-smelt-pig-iron", scale = REF and 1.8 or 3, extension = 5, tint = SOOT,
  fluid_boxes = {fbox("input", D.west, {-4, -4}, rf_pic, rf_cov)}}

-- 4 Converter: 5 x 5, no power, 6 pig iron into 3 steel every 4 s
machine{base = AM3 or AM2, name = "toc-converter", w = 5, h = 5, category = "toc-converting", recipe = "toc-convert-steel",
  scale = 5 / 3, tint = {r = 0.75, g = 0.7, b = 0.65, a = 1}, item = true}

-- The slag mill: 3 x 3, a burner, slag into stone. The furnace's gap wants it (never named there).
machine{base = AM1 or AM2, name = "toc-slag-mill", w = 3, h = 3, category = "toc-slag-milling", recipe = "toc-mill-slag",
  energy_source = burner(), energy_usage = "90kW", tint = {r = 0.62, g = 0.62, b = 0.66, a = 1}, item = true}

-- what the patent opens: the three machines a player can build
local function machine_recipe(name, ingredients)
  extend[#extend + 1] = {type = "recipe", name = name, enabled = false, energy_required = 5,
    ingredients = ingredients, results = {{type = "item", name = name, amount = 1}}}
end
machine_recipe("toc-coke-oven", {{type = "item", name = "stone-brick", amount = 20}, {type = "item", name = "steel-plate", amount = 10}})
machine_recipe("toc-converter", {{type = "item", name = "steel-plate", amount = 40}, {type = "item", name = "concrete", amount = 20},
  {type = "item", name = "pipe", amount = 10}})
machine_recipe("toc-slag-mill", {{type = "item", name = "steel-plate", amount = 10}, {type = "item", name = "iron-gear-wheel", amount = 10},
  {type = "item", name = "stone-brick", amount = 10}})

extend[#extend + 1] = {
  type = "technology",
  name = "toc-number-one-drawings",
  icons = tinted(ITEM["steel-plate"], {r = 0.85, g = 0.75, b = 0.6, a = 1}, "__base__/graphics/icons/steel-plate.png"),
  effects = {{type = "unlock-recipe", recipe = "toc-coke-oven"}, {type = "unlock-recipe", recipe = "toc-converter"},
    {type = "unlock-recipe", recipe = "toc-slag-mill"}},
  unit = {count = 10, ingredients = {{"automation-science-pack", 1}}, time = 10},
  enabled = false,
  visible_when_disabled = false, -- the furnace ledger gives it
  order = "a-toc-f",
}

---------------------------------------------------------------------------
-- Company pieces
---------------------------------------------------------------------------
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

-- Bunkers: 2 x 2, filtered by the script to one thing (washed coal, iron ore, steel)
local steel = data.raw.container and data.raw.container["steel-chest"]
if steel then
  local b = company(steel, "toc-company-bunker")
  b.inventory_size = 48
  b.inventory_type = "with_filters_and_bar"
  b.collision_box = {{-0.9, -0.9}, {0.9, 0.9}}
  b.selection_box = {{-1, -1}, {1, 1}}
  local layers = {}
  for _, l in pairs(steel.picture and (steel.picture.layers or {steel.picture}) or {}) do
    local c = deepcopy(l)
    c.scale = (c.scale or 1) * 2
    local sh = c.shift or {0, 0}
    c.shift = {(sh[1] or sh.x or 0) * 2, (sh[2] or sh.y or 0) * 2}
    if not c.draw_as_shadow then c.tint = {r = 0.8, g = 0.72, b = 0.62, a = 1} end
    layers[#layers + 1] = c
  end
  b.picture = {layers = layers}
  extend[#extend + 1] = b
end

-- The sidings' gas tank: a storage tank with a connection in the middle of each side
local tank = data.raw["storage-tank"] and data.raw["storage-tank"]["storage-tank"]
if tank then
  local t = company(tank, "toc-works-tank")
  t.fluid_box = deepcopy(t.fluid_box)
  t.fluid_box.filter = "petroleum-gas"
  t.fluid_box.pipe_connections = {
    {direction = D.north, position = {0, -1}}, {direction = D.east, position = {1, 0}},
    {direction = D.south, position = {0, 1}}, {direction = D.west, position = {-1, 0}},
  }
  extend[#extend + 1] = t
end

-- Company inserters: a fast inserter on no power that can take a filter (the furnace's outputs)
local fast = data.raw.inserter and data.raw.inserter["fast-inserter"]
if fast then
  local i = company(fast, "toc-company-inserter")
  i.energy_source = {type = "void"}
  i.filter_count = math.max(fast.filter_count or 0, 1)
  i.flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable", "not-upgradable"}
  i.circuit_wire_max_distance = 0
  i.circuit_connector = nil
  extend[#extend + 1] = i
end

-- The furnace ledger (opens like the archive box) and the furnace control (a desk, cold until lit)
local iron = data.raw.container and data.raw.container["iron-chest"]
if iron then
  local l = company(iron, "toc-furnace-ledger")
  l.inventory_size = 1
  extend[#extend + 1] = l
end
local cc = data.raw["constant-combinator"] and data.raw["constant-combinator"]["constant-combinator"]
if cc then
  local c = company(cc, "toc-furnace-control")
  c.collision_box = {{-0.9, -0.9}, {0.9, 0.9}}
  c.selection_box = {{-1, -1}, {1, 1}}
  c.circuit_wire_max_distance = 0
  local sprites = deepcopy(c.sprites)
  restyle(sprites, 2, {r = 0.75, g = 0.65, b = 0.5, a = 1})
  c.sprites = sprites
  c.flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable", "not-upgradable", "not-rotatable"}
  extend[#extend + 1] = c
end

-- The slag tip: the grey heap outside the west wall where the Company's slag went (scenery)
local rock = data.raw["simple-entity"] and (data.raw["simple-entity"]["huge-rock"] or data.raw["simple-entity"]["big-rock"])
local heap_pic = rock and rock.pictures and deepcopy(rock.pictures[1] or rock.pictures)
if heap_pic then restyle(heap_pic, 2.2, {r = 0.55, g = 0.55, b = 0.58, a = 1}) end
extend[#extend + 1] = {
  type = "simple-entity-with-owner",
  name = "toc-slag-tip",
  icons = tinted(ITEM.stone, {r = 0.5, g = 0.5, b = 0.55, a = 1}),
  flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable"},
  hidden_in_factoriopedia = true,
  max_health = 500,
  collision_box = {{-3.9, -2.9}, {3.9, 2.9}},
  selection_box = {{-4, -3}, {4, 3}},
  picture = heap_pic or {filename = "__core__/graphics/empty.png", width = 1, height = 1},
  render_layer = "object",
}

-- The furnace's gap: like toc-gap-3x3 (data.lua), with its own words (what goes in and out)
extend[#extend + 1] = {
  type = "simple-entity-with-owner",
  name = "toc-gap-slag",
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

data:extend(extend)
