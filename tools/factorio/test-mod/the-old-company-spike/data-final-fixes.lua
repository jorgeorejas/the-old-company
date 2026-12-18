-- Epilogue risk spike (docs/epilogo-spike.md). Test-only: tools/factorio/e2e_epilogue_spike.py
-- loads this mod in its own mods folder; no other test and no game sees it.
-- Each block is the data-stage half of one risk from docs/epilogo-impl.md and records-impl.md.
local util = require("util")

-- (A) The Valley planet stops being hidden, and gets a route to Nauvis.
local valley = data.raw.planet and data.raw.planet["toc-valley"]
if valley then
  valley.hidden = nil
  local ref = data.raw["space-connection"]["nauvis-vulcanus"]
  data:extend({{
    type = "space-connection",
    name = "toc-valley-nauvis",
    subgroup = "planet-connections",
    from = "toc-valley",
    to = "nauvis",
    order = "z",
    length = 6000,
    icons = util.table.deepcopy(ref.icons) or {{icon = ref.icon, icon_size = ref.icon_size or 64}},
    -- asteroids are a separate risk (epilogo-impl.md, risk 8): none here, so the flight is deterministic
  }})
end

-- (C) Boarding permission: a hidden technology with only unlock-travel-to-space-platforms.
local sp = data.raw.technology["space-platform"]
data:extend({{
  type = "technology",
  name = "toc-spike-boarding",
  icons = sp and (sp.icons and util.table.deepcopy(sp.icons) or {{icon = sp.icon, icon_size = sp.icon_size or 256}}),
  effects = {{type = "unlock-travel-to-space-platforms", modifier = true}},
  research_trigger = {type = "scripted", trigger_description = {"toc-spike.boarding-trigger"}},
  enabled = false,
  visible_when_disabled = false,
  order = "z-toc-spike",
}})

-- (C) The Old Launch Pad as a copy of the Space Age silo (acto4.md): 50 parts, launches to platforms.
local silo = util.table.deepcopy(data.raw["rocket-silo"]["rocket-silo"])
silo.name = "toc-spike-launch-pad"
silo.minable = nil
silo.placeable_by = nil
silo.next_upgrade = nil
silo.fast_replaceable_group = nil
silo.localised_name = {"toc-spike.launch-pad"}
data:extend({silo})

-- (G) Records check A: fixed output quality on a recipe result.
-- toc-spike-grade: quality_min = quality_max = uncommon (the "Company grade" recipe as records-impl.md wants it).
-- toc-spike-grade-change: quality_change = 2, affected_by_quality = false (rare from a normal recipe, no roll).
-- toc-spike-grade-change-roll: quality_change = 2 alone.
local function grade(name, result)
  return {
    type = "recipe",
    name = name,
    localised_name = {"toc-spike." .. name},
    categories = {"crafting"}, -- 2.1: `category` became `categories`
    enabled = false,
    energy_required = 0.5,
    ingredients = {{type = "item", name = "iron-plate", amount = 2}},
    results = {result},
  }
end
data:extend({
  grade("toc-spike-grade", {type = "item", name = "iron-gear-wheel", amount = 1,
    quality_min = "uncommon", quality_max = "uncommon"}),
  grade("toc-spike-grade-change", {type = "item", name = "iron-gear-wheel", amount = 1,
    quality_change = 2, affected_by_quality = false}),
  grade("toc-spike-grade-change-roll", {type = "item", name = "iron-gear-wheel", amount = 1, quality_change = 2}),
})
