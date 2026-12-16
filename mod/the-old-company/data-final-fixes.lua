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
