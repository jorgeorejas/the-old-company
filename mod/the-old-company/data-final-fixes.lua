-- Every burner that takes coal also takes washed coal (except the Company boiler,
-- which only takes washed coal already).
local function patch(es)
  if type(es) ~= "table" or es.type ~= "burner" then return end
  local cats = es.fuel_categories
  if not cats then
    cats = {es.fuel_category or "chemical"}
  end
  local has_chem, has_washed = false, false
  for _, c in pairs(cats) do
    if c == "chemical" then has_chem = true end
    if c == "toc-washed" then has_washed = true end
  end
  if has_chem and not has_washed then
    local out = {}
    for _, c in pairs(cats) do out[#out + 1] = c end
    out[#out + 1] = "toc-washed"
    es.fuel_categories = out
    es.fuel_category = nil
  end
end

for _, group in pairs(data.raw) do
  for _, proto in pairs(group) do
    if type(proto) == "table" then
      patch(proto.energy_source)
      patch(proto.burner)
    end
  end
end

-- The toc_slope layer (slopes, the shoal, the sea between acts) blocks rails, rail supports
-- and floor tiles (landfill included), not people or belts.
local cmu = require("collision-mask-util")
local util = require("util")
for _, t in pairs({"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail", "rail-ramp",
  "rail-support", "legacy-straight-rail", "legacy-curved-rail"}) do
  for _, p in pairs(data.raw[t] or {}) do
    local m = util.table.deepcopy(cmu.get_mask(p))
    m.layers = m.layers or {}
    m.layers.toc_slope = true
    p.collision_mask = m
  end
end
for _, group in pairs(data.raw) do
  for _, p in pairs(group) do
    if type(p) == "table" and type(p.place_as_tile) == "table" then
      local c = p.place_as_tile.condition or {layers = {}}
      c.layers = c.layers or {}
      c.layers.toc_slope = true
      p.place_as_tile.condition = c
    end
  end
end

-- Company keys (key-list.lua): a technology of our own per key, with a scripted trigger and the
-- vanilla effects. Disabled and invisible here; only the scenario shows and completes them.
for i, k in ipairs(require("key-list")) do
  local first = data.raw.technology[k.vanilla[1]]
  if first then
    local effects = {}
    for _, name in ipairs(k.vanilla) do
      local v = data.raw.technology[name]
      for _, e in ipairs(v and v.effects or {}) do effects[#effects + 1] = util.table.deepcopy(e) end
    end
    local icons = first.icons and util.table.deepcopy(first.icons)
      or {{icon = first.icon, icon_size = first.icon_size or 256}}
    data:extend({{
      type = "technology",
      name = "toc-key-" .. k.id,
      localised_name = #k.vanilla == 1 and {"toc-key.name", {"technology-name." .. k.vanilla[1]}} or {"toc-key.name-" .. k.id},
      localised_description = {"toc-key.desc-" .. k.id},
      icons = icons,
      effects = effects,
      research_trigger = {type = "scripted", trigger_description = {"toc-key.trigger-" .. k.id}, icons = util.table.deepcopy(icons)},
      enabled = false,
      visible_when_disabled = false, -- the scenario shows it when its ruin is found
      order = "a-toc-k-" .. string.format("%02d", i),
    }})
  end
end

-- Company records (record-list.lua, docs/records-impl.md) ------------------------------------
-- Mark 1 (the year's mark): a technology per plate, toc-record-<id>, +10 % productivity on the
-- chain's recipes; disabled and invisible until the scenario grants it (scripts/records.lua).
-- Mark 2 and the hidden plates: a recipe of fixed quality, toc-grade-<chain>[-x], in a category
-- of its own that only the assembling machines take (not furnaces: two smelting recipes for one
-- ore confuse a furnace). Fixed quality = quality_min and quality_max on the result, as the
-- epilogue spike measured in 2.1 (docs/epilogo-spike.md; quality_change does nothing there).
-- Without quality (no Space Age) there are no grade recipes: the plate gives its note and radio.
do
  local RECORDS = require("record-list")
  local function base_version()
    local v = (mods and mods["base"]) or "2.0.0"
    local a, b = v:match("^(%d+)%.(%d+)")
    a, b = tonumber(a) or 2, tonumber(b) or 0
    return a > 2 or (a == 2 and b >= 1)
  end
  local IS_21 = base_version()

  -- the prototype that names an item: item, or the entity it places (steel-furnace, rail-support)
  local function find_item(name)
    for _, t in ipairs({"item", "rail-planner", "item-with-entity-data", "tool", "capsule", "module"}) do
      local p = data.raw[t] and data.raw[t][name]
      if p then return p end
    end
  end
  local function item_icons(name)
    local p = find_item(name)
    if not p then return nil end
    if p.icons then return util.table.deepcopy(p.icons) end
    return {{icon = p.icon, icon_size = p.icon_size or 64}}
  end
  local function item_name(name)
    return {"?", {"item-name." .. name}, {"entity-name." .. name}}
  end

  -- technologies: one per mark 1
  for i, r in ipairs(RECORDS) do
    if r.mark == 1 and r.reward and r.reward.productivity then
      local effects = {}
      for _, rec in ipairs(r.reward.productivity) do
        local base = data.raw.recipe[rec]
        if base then
          effects[#effects + 1] = {type = "change-recipe-productivity", recipe = rec, change = 0.1}
          -- a recipe's productivity bonus only counts where productivity is allowed (rail and
          -- concrete are not, in vanilla); as with stone-brick in data.lua, this is global
          base.allow_productivity = true
        end
      end
      local icons = item_icons(r.item)
      if #effects > 0 and icons then
        data:extend({{
          type = "technology",
          name = "toc-record-" .. r.id,
          localised_name = {"toc-records.tech-name", {"toc-record-chain." .. r.chain}, tostring(r.year)},
          localised_description = {"toc-records.tech-desc", {"toc-record-site." .. r.at}},
          icons = icons,
          effects = effects,
          unit = {count = 1, ingredients = {{"automation-science-pack", 1}}, time = 1},
          enabled = false,
          visible_when_disabled = false, -- the scenario shows it when the plate is beaten
          order = "a-toc-r-" .. string.format("%02d", i),
        }})
      end
    end
  end

  -- grade recipes: one per mark 2 and per hidden plate
  local made = false
  if data.raw.quality and data.raw.quality.uncommon then
    for _, r in ipairs(RECORDS) do
      local g = r.reward and r.reward.grade
      local base = g and data.raw.recipe[g.product]
      if g and base and data.raw.quality[g.quality] and find_item(g.product) then
        local amount = 1
        for _, res in ipairs(base.results or {}) do
          if res.name == g.product then amount = res.amount or res.amount_max or 1 end
        end
        local ingredients = {}
        for _, ing in ipairs(base.ingredients or {}) do
          local c = util.table.deepcopy(ing)
          c.amount = math.ceil((c.amount or 1) * g.times)
          ingredients[#ingredients + 1] = c
        end
        local recipe = {
          type = "recipe",
          name = "toc-grade-" .. r.chain .. (r.mark == "x" and "-x" or ""),
          localised_name = {"toc-records.grade-recipe", item_name(g.product), {"quality-name." .. g.quality}},
          localised_description = {"toc-records.grade-desc", {"toc-record-site." .. r.at}},
          enabled = false, -- the scenario turns it on when the plate is beaten
          energy_required = (base.energy_required or 0.5) * (g.time_mult or 1),
          ingredients = ingredients,
          results = {{type = "item", name = g.product, amount = amount, quality_min = g.quality, quality_max = g.quality}},
          main_product = g.product,
          allow_productivity = false,
          allow_quality = false,
          allow_decomposition = false,
          order = "z[toc-grade]-" .. r.id,
        }
        if IS_21 then recipe.categories = {"toc-company-grade"} else recipe.category = "toc-company-grade" end
        data:extend({recipe})
        made = true
      end
    end
  end
  if made then
    data:extend({{type = "recipe-category", name = "toc-company-grade"}})
    for _, n in ipairs({"assembling-machine-1", "assembling-machine-2", "assembling-machine-3"}) do
      local m = data.raw["assembling-machine"] and data.raw["assembling-machine"][n]
      if m then
        m.crafting_categories = m.crafting_categories or {"crafting"}
        table.insert(m.crafting_categories, "toc-company-grade")
      end
    end
  end

  -- the plates: copies of the constant combinator (hover text = custom_status), placed and
  -- locked by script; a click opens the Ledger instead of the combinator's window
  local cc = data.raw["constant-combinator"] and data.raw["constant-combinator"]["constant-combinator"]
  if cc then
    for _, name in ipairs({"toc-record-plate", "toc-record-plate-covered"}) do
      local p = util.table.deepcopy(cc)
      p.name = name
      p.minable = nil
      p.next_upgrade = nil
      p.fast_replaceable_group = nil
      p.placeable_by = nil
      p.flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable",
        "not-upgradable", "no-copy-paste", "not-rotatable"}
      p.hidden_in_factoriopedia = true
      -- a bronze plaque on a post (the clue plaque's blockout, art/blender/sign.py), not a
      -- combinator: the chain's item is drawn on its face (records.lua), soot-dark while covered
      -- (apuesta, 19 dic 2026, Claude: a combinator with words over it read as debug)
      local tint = name == "toc-record-plate-covered" and {r = 0.35, g = 0.33, b = 0.31, a = 1} or nil
      local function plaque()
        return {layers = {
          {filename = "__the-old-company__/graphics/entity/signs/plaque-1.png", width = 282, height = 175,
            scale = 0.5, shift = {0, -0.375}, tint = tint},
          {filename = "__the-old-company__/graphics/entity/signs/plaque-1-shadow.png", width = 282, height = 175,
            scale = 0.5, shift = {0, -0.375}, draw_as_shadow = true},
        }}
      end
      p.sprites = {north = plaque(), east = plaque(), south = plaque(), west = plaque()}
      local none = {filename = "__core__/graphics/empty.png", width = 1, height = 1}
      p.activity_led_sprites = {north = none, east = none, south = none, west = none}
      p.activity_led_light = nil
      p.circuit_wire_max_distance = 0
      p.draw_circuit_wires = false
      p.circuit_connector = nil
      p.selection_box = {{-0.65, -1.35}, {0.65, 0.3}}
      data:extend({p})
    end
  end
end
require("data-epilogue")

-- Cargo Ships (an optional dependency, "? cargo-ships", so this runs after it): its boat would
-- cross the sea between the acts. Its first technology, water_transport (the boat, the water
-- ways; every other of its technologies needs it), is off until act III opens (lib.sea_tech).
-- apuesta, 19 dic 2026, Claude (docs/decisiones.md, docs/mods-prueba.md).
if mods and mods["cargo-ships"] then
  for _, name in pairs({"water_transport"}) do
    local t = data.raw.technology and data.raw.technology[name]
    if t then
      t.enabled = false
      t.visible_when_disabled = true
    end
  end
end
