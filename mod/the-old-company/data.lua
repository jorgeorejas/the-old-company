-- The Old Company · Act I prototype · data stage
local util = require("util")
local deepcopy = util.table.deepcopy

-- Factorio 2.0 and 2.1 differ in a few prototype fields. Read the base version.
local function base_version()
  local v = (mods and mods["base"]) or "2.0.0"
  local a, b, c = v:match("^(%d+)%.(%d+)%.(%d+)")
  return tonumber(a) or 2, tonumber(b) or 0, tonumber(c) or 0
end
local MAJ, MIN, PAT = base_version()
local IS_21 = MAJ > 2 or (MAJ == 2 and MIN >= 1)
-- ItemPrototype::fuel_category became fuel_categories in 2.1.20
local PLURAL_FUEL = MAJ > 2 or (MAJ == 2 and (MIN > 1 or (MIN == 1 and PAT >= 20)))

local function set_recipe_category(recipe, cat)
  if IS_21 then recipe.categories = {cat} else recipe.category = cat end
end

local function tinted_icons(proto, tint)
  local out = {}
  if proto.icons then
    for _, ic in pairs(proto.icons) do
      local c = deepcopy(ic)
      c.tint = tint
      c.icon_size = c.icon_size or proto.icon_size or 64
      out[#out + 1] = c
    end
  else
    out[1] = {icon = proto.icon, icon_size = proto.icon_size or 64, tint = tint}
  end
  return out
end

local WASHED_TINT = {r = 0.62, g = 0.74, b = 0.95, a = 1}
local WASHERY_TINT = {r = 0.95, g = 0.72, b = 0.55, a = 1}
local G = "__the-old-company__/graphics/"
local WASHED_ICON = {{icon = G .. "icons/icon-washed-coal.png", icon_size = 64}}
local WASHERY_ICON = {{icon = G .. "icons/icon-coal-washery.png", icon_size = 64}}

-- Fuel category and recipe category ------------------------------------------
data:extend({
  {type = "fuel-category", name = "toc-washed"},
  {type = "recipe-category", name = "toc-coal-washing"},
})

-- Washed coal ------------------------------------------------------------------
local coal = data.raw.item["coal"]
local washed = {
  type = "item",
  name = "toc-washed-coal",
  icons = WASHED_ICON,
  fuel_value = "6MJ",
  subgroup = coal.subgroup or "raw-resource",
  order = (coal.order or "b") .. "-z[toc-washed]",
  stack_size = 50,
}
if PLURAL_FUEL then washed.fuel_categories = {"toc-washed"} else washed.fuel_category = "toc-washed" end
data:extend({washed})

-- Coal washery (burner machine, fixed recipe, water from any side) ------------
local am2 = data.raw["assembling-machine"]["assembling-machine-2"]
local washery = deepcopy(am2)
washery.name = "toc-coal-washery"
washery.icon = nil
washery.icons = WASHERY_ICON
washery.minable = {mining_time = 0.3, result = "toc-coal-washery"}
washery.crafting_categories = {"toc-coal-washing"}
washery.crafting_speed = 1
washery.fixed_recipe = "toc-wash-coal"
washery.energy_usage = "150kW"
washery.energy_source = {
  type = "burner",
  fuel_categories = {"chemical", "toc-washed"},
  effectivity = 1,
  fuel_inventory_size = 1,
  emissions_per_minute = {pollution = 4},
}
washery.next_upgrade = nil
washery.graphics_set = {
  animation = {
    layers = {
      {
        filename = G .. "entity/coal-washery.png",
        width = 288, height = 429, frame_count = 1, scale = 0.5,
        shift = {0, -1.35},
      },
      {
        filename = G .. "entity/coal-washery-shadow.png",
        width = 288, height = 429, frame_count = 1, scale = 0.5,
        shift = {0, -1.35}, draw_as_shadow = true,
      },
    },
  },
}
washery.graphics_set_flipped = nil
washery.fast_replaceable_group = nil
washery.module_slots = 0
washery.allowed_effects = {"productivity"}

local fb0 = am2.fluid_boxes and am2.fluid_boxes[1] or {}
local function conn(dir, pos) return {flow_direction = "input", direction = dir, position = pos} end
washery.fluid_boxes = {
  {
    production_type = "input",
    pipe_picture = fb0.pipe_picture,
    pipe_covers = fb0.pipe_covers,
    secondary_draw_orders = fb0.secondary_draw_orders,
    volume = 200,
    pipe_connections = {
      conn(defines.direction.north, {0, -1}),
      conn(defines.direction.east, {1, 0}),
      conn(defines.direction.south, {0, 1}),
      conn(defines.direction.west, {-1, 0}),
    },
  },
}
washery.fluid_boxes_off_when_no_fluid_recipe = false

data:extend({
  washery,
  {
    type = "item",
    name = "toc-coal-washery",
    icons = WASHERY_ICON,
    subgroup = "smelting-machine",
    order = "a[stone-furnace]-b[toc-coal-washery]",
    place_result = "toc-coal-washery",
    stack_size = 10,
  },
})

-- Recipes ------------------------------------------------------------------------
local washery_recipe = {
  type = "recipe",
  name = "toc-coal-washery",
  enabled = false, -- turned on by the scenario
  energy_required = 2,
  ingredients = {
    {type = "item", name = "stone-furnace", amount = 1},
    {type = "item", name = "iron-gear-wheel", amount = 5},
    {type = "item", name = "pipe", amount = 5},
  },
  results = {{type = "item", name = "toc-coal-washery", amount = 1}},
}

local wash_recipe = {
  type = "recipe",
  name = "toc-wash-coal",
  enabled = false, -- turned on by the scenario
  energy_required = 2,
  icons = WASHED_ICON,
  subgroup = coal.subgroup or "raw-resource",
  order = "z[toc-wash-coal]",
  ingredients = {
    {type = "item", name = "coal", amount = 10},
    {type = "fluid", name = "water", amount = 20},
  },
  results = {
    {type = "item", name = "toc-washed-coal", amount = 7},
    {type = "item", name = "stone", amount = 3},
  },
  main_product = "toc-washed-coal",
  allow_productivity = true,
}
set_recipe_category(wash_recipe, "toc-coal-washing")
data:extend({washery_recipe, wash_recipe})

-- Ruin pieces --------------------------------------------------------------------
-- Our own sprite (Blender blockout, Vertex repaint) with its shadow pass, at 64 px a tile.
local function own_sprite(file, w, h, shift_y)
  return {layers = {
    {filename = G .. "entity/" .. file .. ".png", width = w, height = h, scale = 0.5, shift = {0, shift_y}},
    {filename = G .. "entity/" .. file .. "-shadow.png", width = w, height = h, scale = 0.5, shift = {0, shift_y},
      draw_as_shadow = true},
  }}
end

-- Company boiler: burns washed coal only.
local boiler = deepcopy(data.raw.boiler["boiler"])
boiler.name = "toc-company-boiler"
boiler.energy_source.fuel_categories = {"toc-washed"}
boiler.energy_source.fuel_category = nil
boiler.minable = {mining_time = 0.5, result = "boiler"}
boiler.next_upgrade = nil
boiler.fast_replaceable_group = nil
boiler.placeable_by = {item = "boiler", count = 1}
-- The script always places it facing north: an old Lancashire boiler in a brick setting.
-- The other directions keep the vanilla look (only a player could rotate one).
boiler.pictures = boiler.pictures or {}
boiler.pictures.north = {structure = own_sprite("company-boiler", 230, 339, -1.25)}

-- Pithead: a chest the script keeps full of coal.
local pithead = deepcopy(data.raw.container["iron-chest"])
pithead.name = "toc-pithead"
pithead.inventory_size = 32
pithead.minable = {mining_time = 1, result = "iron-chest"}
pithead.next_upgrade = nil
pithead.fast_replaceable_group = nil
pithead.placeable_by = {item = "iron-chest", count = 1}
-- The mouth of the drift mine, drawn bigger than its one tile.
pithead.picture = own_sprite("pithead", 154, 205, -0.7)

-- Spoil heap: takes stone only (filters set by script).
local heap = deepcopy(data.raw.container["wooden-chest"])
heap.name = "toc-spoil-heap"
heap.inventory_size = 48
heap.inventory_type = "with_filters_and_bar"
heap.minable = {mining_time = 1, result = "wooden-chest"}
heap.next_upgrade = nil
heap.fast_replaceable_group = nil
heap.placeable_by = {item = "wooden-chest", count = 1}
heap.picture = own_sprite("spoil-heap", 90, 119, -0.225)

-- Water main: the Company's old supply, an infinity pipe without a GUI.
local main = deepcopy(data.raw["infinity-pipe"]["infinity-pipe"])
main.name = "toc-water-main"
main.gui_mode = "none"
main.hidden = nil
main.minable = nil
main.placeable_by = nil
main.next_upgrade = nil
main.fast_replaceable_group = nil

data:extend({boiler, pithead, heap, main})

-- More ruin pieces (Act I) ------------------------------------------------------------
local function chest_clone(base, name, size, filtered)
  local c = deepcopy(data.raw.container[base])
  c.name = name
  c.inventory_size = size
  if filtered then c.inventory_type = "with_filters_and_bar" end
  c.minable = {mining_time = 1, result = base}
  c.placeable_by = {item = base, count = 1}
  c.next_upgrade = nil
  c.fast_replaceable_group = nil
  return c
end
local tub = chest_clone("iron-chest", "toc-incline-tub", 16)
tub.picture = own_sprite("incline-tub", 90, 115, -0.25)
data:extend({
  tub,
  chest_clone("wooden-chest", "toc-brick-stack", 32),
  chest_clone("wooden-chest", "toc-coal-bunker", 16, true),
  chest_clone("wooden-chest", "toc-archive-box", 16),
})

-- Lime kiln: a stone furnace fired by the Company's old gas (no fuel), half speed.
local kiln = deepcopy(data.raw.furnace["stone-furnace"])
kiln.name = "toc-lime-kiln"
kiln.energy_source = {type = "void"}
kiln.crafting_speed = 0.5
kiln.minable = {mining_time = 1, result = "stone-furnace"}
kiln.placeable_by = {item = "stone-furnace", count = 1}
kiln.next_upgrade = nil
kiln.fast_replaceable_group = nil
-- Our own kiln: a battered limestone tower with a draw arch to the south.
kiln.graphics_set = {
  animation = {
    layers = {
      {filename = G .. "entity/lime-kiln.png", width = 192, height = 276, frame_count = 1, scale = 0.5,
        shift = {0, -0.85}},
      {filename = G .. "entity/lime-kiln-shadow.png", width = 192, height = 276, frame_count = 1, scale = 0.5,
        shift = {0, -0.85}, draw_as_shadow = true},
    },
  },
  -- Burning: a warm glow from the draw arch.
  working_visualisations = {
    {light = {intensity = 0.55, size = 5, shift = {0, 0.75}, color = {1, 0.55, 0.2}}},
  },
}
kiln.graphics_set_flipped = nil

-- Flooded shaft: a storage tank with one connection in the middle of each side.
local shaft = deepcopy(data.raw["storage-tank"]["storage-tank"])
shaft.name = "toc-flooded-shaft"
shaft.minable = {mining_time = 1, result = "storage-tank"}
shaft.placeable_by = {item = "storage-tank", count = 1}
shaft.next_upgrade = nil
shaft.fast_replaceable_group = nil
shaft.fluid_box.pipe_connections = {
  {direction = defines.direction.north, position = {0, -1}},
  {direction = defines.direction.east, position = {1, 0}},
  {direction = defines.direction.south, position = {0, 1}},
  {direction = defines.direction.west, position = {-1, 0}},
}
-- A round brick shaft collar full of water under a timber headframe; no fluid window.
shaft.pictures = shaft.pictures or {}
shaft.pictures.picture = own_sprite("flooded-shaft", 230, 390, -1.15)
shaft.window_bounding_box = {{0, 0}, {0, 0}}

-- Outfall to the brook: an infinity pipe that swallows water.
local outfall = deepcopy(main)
outfall.name = "toc-outfall"

data:extend({kiln, shaft, outfall})

-- Valley slope: walkable, but no rails and no floor tiles on it -----------------
data:extend({{type = "collision-layer", name = "toc_slope"}})
local slope_base = data.raw.tile["dirt-7"] or data.raw.tile["dirt-1"]
local slope = deepcopy(slope_base)
slope.name = "toc-valley-slope"
slope.autoplace = nil
slope.tint = {r = 0.72, g = 0.66, b = 0.6, a = 1}
slope.map_color = {r = 0.32, g = 0.26, b = 0.21}
slope.walking_speed_modifier = 0.8
slope.collision_mask = {layers = {ground_tile = true, toc_slope = true}}
data:extend({slope})

-- The sea between the acts: deep water that takes no landfill and no rail supports
-- (toc_slope layer, see data-final-fixes). The map generator places it instead of
-- deepwater. The name is kept from the old river so older saves still load.
local deep = deepcopy(data.raw.tile["deepwater"])
deep.name = "toc-ermita-deep-water"
deep.collision_mask = deepcopy(deep.collision_mask or {layers = {}})
deep.collision_mask.layers = deep.collision_mask.layers or {}
deep.collision_mask.layers.toc_slope = true
data:extend({deep})

-- Shoal: the broken causeway across the strait. Walkable, but no rails, supports or floor.
local shoal_base = data.raw.tile["water-shallow"] or data.raw.tile["water"]
local shoal = deepcopy(shoal_base)
shoal.name = "toc-shoal"
shoal.autoplace = nil
-- shallow water already keeps out buildings (water_tile) but lets people through
shoal.collision_mask = deepcopy(shoal_base.collision_mask or {layers = {water_tile = true, floor = true}})
shoal.collision_mask.layers = shoal.collision_mask.layers or {}
shoal.collision_mask.layers.toc_slope = true
data:extend({shoal})

-- The estuary between Emsbach and Saltmouth (act III, scripts/act3/terrain.lua): water that looks
-- like the game's own but takes no landfill and no rail supports either, so trains cross it only on
-- the viaduct, with no visible edge where the plain water around it stops (0.10.2).
if data.raw.tile["water"] then
  local cwater = deepcopy(data.raw.tile["water"])
  cwater.name = "toc-company-water"
  cwater.autoplace = nil
  cwater.localised_name = {"tile-name.water"}
  cwater.collision_mask = deepcopy(cwater.collision_mask or {layers = {}})
  cwater.collision_mask.layers = cwater.collision_mask.layers or {}
  cwater.collision_mask.layers.toc_slope = true
  data:extend({cwater})
end

-- The Valley (a planet cloned from Nauvis) ---------------------------------------
if data.raw.planet and data.raw.planet["nauvis"] then
  local p = deepcopy(data.raw.planet["nauvis"])
  p.name = "toc-valley"
  p.order = "a[nauvis]-z[toc-valley]"
  p.orientation = 0.62
  p.distance = 9
  p.label_orientation = 0.15
  p.hidden = true -- only the scenario uses it; keep it off the map in normal games
  p.hidden_in_factoriopedia = true
  -- the ground is plain Nauvis (terrain.lua; control.lua sets the seed and water)
  local mg = p.map_gen_settings
  if mg then
    local tiles = mg.autoplace_settings and mg.autoplace_settings.tile and mg.autoplace_settings.tile.settings
    if tiles then tiles["deepwater"] = nil; tiles["toc-ermita-deep-water"] = {} end
  end
  data:extend({p})
end

-- Reward technology (granted by script when the washery wakes) -----------------
data:extend({
  {
    type = "technology",
    name = "toc-coal-washing",
    icons = {{icon = G .. "technology/tech-coal-washing.png", icon_size = 256}},
    effects = {
      {type = "change-recipe-productivity", recipe = "toc-wash-coal", change = 0.2},
    },
    unit = {count = 10, ingredients = {{"automation-science-pack", 1}}, time = 10},
    enabled = false,
    visible_when_disabled = false, -- the scenario shows it
    order = "a-toc-a",
  },
})

data:extend({
  {
    type = "technology",
    name = "toc-company-brickwork",
    icons = {{icon = G .. "technology/tech-company-brickwork.png", icon_size = 256}},
    effects = {
      {type = "change-recipe-productivity", recipe = "stone-brick", change = 0.1},
    },
    unit = {count = 10, ingredients = {{"automation-science-pack", 1}}, time = 10},
    enabled = false,
    visible_when_disabled = false, -- the scenario shows it
    order = "a-toc-b",
  },
})
if data.raw.recipe["stone-brick"] then data.raw.recipe["stone-brick"].allow_productivity = true end

-- Own icons (Vertex, official style) on every prototype that carries these names
local OWN_ICONS = {
  ["toc-archive-box"] = "archive-box", ["toc-brick-stack"] = "brick-stack",
  ["toc-coal-bunker"] = "coal-bunker", ["toc-company-boiler"] = "company-boiler",
  ["toc-flooded-shaft"] = "flooded-shaft", ["toc-incline-tub"] = "incline-tub",
  ["toc-lime-kiln"] = "lime-kiln", ["toc-pithead"] = "pithead",
  ["toc-spoil-heap"] = "spoil-heap",
}
for _, protos in pairs(data.raw) do
  for name, file in pairs(OWN_ICONS) do
    local p = protos[name]
    if p then
      p.icon = nil
      p.icons = {{icon = G .. "icons/icon-" .. file .. ".png", icon_size = 64}}
    end
  end
end

-- A dead lamp: looks like a small lamp that is off, has no energy source, so no
-- "no power" alert over the dormant ruin.
do
  local lamp = data.raw.lamp and data.raw.lamp["small-lamp"]
  if lamp then
    data:extend({{
      type = "simple-entity-with-owner",
      name = "toc-dead-lamp",
      icons = {{icon = lamp.icon or "__base__/graphics/icons/small-lamp.png", icon_size = lamp.icon_size or 64}},
      flags = {"placeable-neutral", "player-creation", "not-blueprintable"},
      minable = {mining_time = 0.2, result = "small-lamp"},
      max_health = 100,
      collision_box = lamp.collision_box,
      selection_box = lamp.selection_box,
      picture = deepcopy(lamp.picture_off),
      render_layer = "object",
    }})
  end
end

-- The marked gap of a ruin, as something to hover (apuesta, 17 Dec 2026): invisible,
-- collides with nothing (the missing piece is built over it), and its name and
-- description say that something is missing there and how big it is.
for _, g in pairs({{name = "toc-gap-3x3", w = 3, h = 3}, {name = "toc-gap-2x1", w = 2, h = 1}}) do
  data:extend({{
    type = "simple-entity-with-owner",
    name = g.name,
    icons = {{icon = "__core__/graphics/icons/unknown.png", icon_size = 64}},
    flags = {"placeable-off-grid", "not-on-map", "not-blueprintable", "not-deconstructable", "not-flammable",
      "not-repairable", "not-upgradable", "no-copy-paste"},
    hidden_in_factoriopedia = true,
    max_health = 1,
    collision_box = {{-g.w / 2 + 0.1, -g.h / 2 + 0.1}, {g.w / 2 - 0.1, g.h / 2 - 0.1}},
    collision_mask = {layers = {}},
    selection_box = {{-g.w / 2, -g.h / 2}, {g.w / 2, g.h / 2}},
    selection_priority = 1,
    picture = {filename = "__core__/graphics/empty.png", width = 1, height = 1},
    render_layer = "floor",
  }})
end

-- The Company signs (apuesta, 19 dic 2026, Claude; the idea of signs is Jorge's, after the mod
-- sign-post by Quezler): every name the Company left in the world is lettered on one of these,
-- never floating in the air (docs/arte.md, «Texto en el mundo»). Copies of the game's display
-- panel: the sign's name on hover and, for the main sites, on the map (display_panel_show_in_chart);
-- its icon drawn on the left of the face. The name on the face is lettered by the script
-- (lib.world_text, with Alt and without since 0.15.1): the panel's own caption is a few pixels high at any zoom.
-- The Company's, not the player's: no item, no recipe, not minable, not blueprintable, no wires,
-- collides with nothing.
--   toc-sign-board-<W>[-i]  a site's name board, W tiles wide (3 to 10), 0.9 tiles of face
--   toc-sign-plate-<W>[-i]  a small name or a notice, W tiles wide (2 to 10), 0.75 tiles of face
--                           (-i: with the cream roundel the sign's icon is drawn on)
--   toc-sign-plaque-<W>     a story clue: dark bronze, W tiles wide (2 to 10), its title on the
--                           face, the clue on hover
--   toc-sign-plaque         the third pass's one-post plaque: kept so those saves load
--   toc-sign            the 0.14.5 first cut (a 1-tile plate): kept so older saves load; each one
--                       is replaced on load (lib.migrate_signs)
-- Sprites: Blender blockouts, art/blender/sign.py and make_signs.py (no AI).
do
  local base = data.raw["display-panel"] and data.raw["display-panel"]["display-panel"]
  local function company_sign(name, w, face_y, sprite_layers, sel)
    local sign = deepcopy(base)
    sign.name = name
    -- every width and kind is the one "Company sign" on hover (the generated names had no locale
    -- key: the hover's title read "Unknown key")
    sign.localised_name = {"entity-name.toc-sign"}
    sign.localised_description = nil
    sign.icon = nil
    sign.icons = {{icon = G .. "icons/icon-company-sign.png", icon_size = 64}}
    sign.flags = {"placeable-off-grid", "not-blueprintable", "not-deconstructable", "not-flammable",
      "not-repairable", "not-upgradable", "no-copy-paste", "not-rotatable"}
    sign.minable = nil
    sign.placeable_by = nil
    sign.hidden_in_factoriopedia = true
    sign.factoriopedia_simulation = nil
    sign.corpse = nil
    sign.dying_explosion = nil
    sign.max_health = 1000
    sign.collision_box = {{-0.29, -0.29}, {0.29, 0.29}}
    sign.collision_mask = {layers = {}}
    sign.selection_box = sel
    sign.selection_priority = 40
    sign.circuit_wire_max_distance = 0
    sign.circuit_connector = nil
    sign.draw_copper_wires = false
    sign.draw_circuit_wires = false
    sign.open_sound = nil
    sign.close_sound = nil
    sign.water_reflection = nil
    sign.sprites = {north = sprite_layers(), east = sprite_layers(), south = sprite_layers(), west = sprite_layers()}
    sign.text_shift = {0, -face_y - 0.6}
    sign.text_color = {0.85, 0.8, 0.7, 1}
    sign.background_color = {0, 0, 0, 0}
    sign.max_text_width = 400
    return sign
  end
  local function rendered(kind, w, ic)
    local file = G .. "entity/signs/" .. kind .. "-" .. w .. (ic or "")
    return function()
      local px = (w + 3.4) * 64
      return {layers = {
        {filename = file .. ".png", width = px, height = 175, scale = 0.5, shift = {0, -0.375}},
        {filename = file .. "-shadow.png", width = px, height = 175, scale = 0.5,
          shift = {0, -0.375}, draw_as_shadow = true},
      }}
    end
  end
  if base then
    local out = {}
    -- the first cut's 1-tile plate (older saves)
    local old = company_sign("toc-sign", 1, 0.4, function()
      return {layers = {
        {filename = G .. "entity/company-sign.png", width = 128, height = 128, scale = 0.5},
        {filename = G .. "entity/company-sign-shadow.png", width = 128, height = 128, scale = 0.5, draw_as_shadow = true},
      }}
    end, {{-0.65, -0.75}, {0.65, 0.2}})
    old.icon_draw_specification = {shift = util.by_pixel(0, -6.5), scale = 0.3}
    out[#out + 1] = old
    -- face centre above the post's foot, in tiles (sign.py: face z + its front), and the icon's spot:
    -- on a cream roundel 0.6 tiles in from the left end (the -i sprites; a sign with no icon has
    -- none). One lettering size on every sign (fourth pass): the plate's face is as tall as it needs.
    for _, ic in pairs({"", "-i"}) do
      for w = 3, 10 do
        local e = company_sign("toc-sign-board-" .. w .. ic, w, 1.0, rendered("board", w, ic), {{-w / 2, -1.6}, {w / 2, 0.2}})
        e.icon_draw_specification = {shift = {-w / 2 + 0.6, -1.0}, scale = 0.4}
        out[#out + 1] = e
      end
      for w = 2, 10 do
        local e = company_sign("toc-sign-plate-" .. w .. ic, w, 0.7, rendered("plate", w, ic), {{-w / 2, -1.25}, {w / 2, 0.2}})
        e.icon_draw_specification = {shift = {-w / 2 + 0.6, -0.7}, scale = 0.36}
        out[#out + 1] = e
      end
    end
    -- a story clue's plaque: dark bronze, its title on the face, the clue on hover
    for w = 2, 10 do
      out[#out + 1] = company_sign("toc-sign-plaque-" .. w, w, 0.7, rendered("plaque", w), {{-w / 2, -1.25}, {w / 2, 0.2}})
    end
    -- the third pass's one-post plaque (saves from before this pass put their clue up again)
    local q = company_sign("toc-sign-plaque", 1, 0.83, rendered("plaque", 1), {{-0.65, -1.35}, {0.65, 0.2}})
    q.icon_draw_specification = {shift = {0, -0.83}, scale = 0.45}
    out[#out + 1] = q
    data:extend(out)
  end
end

-- The Company's instruments and fittings the script draws (fourth pass, 19 dic 2026, Claude: flat
-- shapes in their place read as a debug overlay): Blender blockouts, art/blender/props.py and
-- make_props.py (no AI). toc-prop-<name>: lamp, glow (a lamp's lit glass, tinted), stationboard,
-- leverframe-1..6, lever-pulled, lever-back, ship-collier, ship-tanker (and their foam,
-- ship-collier-wake and ship-tanker-wake, since the fifth pass), ore-hold, shaft, footing-3x3,
-- footing-2x1, coil, numberplate; the dial is the gauge's and the clock's sprite (data-act3.lua).
do
  local PROPS = require("prototypes.props_list")
  local out = {}
  for name, p in pairs(PROPS) do
    out[#out + 1] = {type = "sprite", name = "toc-prop-" .. name, filename = G .. "entity/props/" .. name .. ".png",
      width = p.width, height = p.height, scale = p.scale, shift = p.shift}
  end
  data:extend(out)
end

-- Sprite for the radio button in the mod button row
data:extend({{
  type = "sprite", name = "toc-relay-radio",
  filename = G .. "icons/relay-radio.png", size = 64, flags = {"gui-icon"},
}, {
  -- the same with a red dot: the channel is LIVE (m28, act III)
  type = "sprite", name = "toc-relay-radio-live",
  filename = G .. "icons/relay-radio-live.png", size = 64, flags = {"gui-icon"},
}})
-- The Valley map on the start screen (art/map/valley_map.py), one per language.
for _, lang in pairs({"en", "es"}) do
  data:extend({{
    type = "sprite", name = "toc-valley-map-" .. lang,
    filename = G .. "gui/valley-map-" .. lang .. ".png", width = 1720, height = 848, flags = {"gui"},
  }})
end
require("data-act2")
require("data-act3")
require("data-act4")

-- Signal ruins: ghost trains and the signal box
require("prototypes.signals")
