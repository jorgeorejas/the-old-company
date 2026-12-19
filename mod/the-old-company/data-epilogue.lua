-- The Old Company · Epilogue data (docs/epilogo-impl.md «Datos nuevos»). Slice 13 of
-- docs/prototipo.md (v0.13.0; apuesta, 19 Dec 2026, Claude): the old launch pad and the step up to
-- Upcast Station. Loaded from data-final-fixes.lua, so Space Age's own changes to the silo (50 parts,
-- launches to platforms) are in place, and only with Space Age (the epilogue is orbital).
--
--   * the Valley planet is not hidden any more (a platform can't orbit a hidden planet; the spike
--     showed it stays locked, so out of reach, in a normal game: only the scenario unlocks it);
--   * toc-old-launch-pad: a copy of the Space Age silo that can't be mined, needs no power (the
--     Company's machines are void or burners), and builds its parts with a hidden copy of the rocket
--     part recipe (a machine won't run a recipe its force hasn't researched: the scenario enables
--     the copy, so the silo key is not needed to finish the Company's last rocket);
--   * the two gaps' words (the fuel house by the pad, the oxidiser plant on Upcast);
--   * the pad's own power: an electric interface of the Company's, on only once the pad stirs;
--   * Relay 7, Morwen's post on Upcast;
--   * toc-upcast-boarding: the hidden permission to ride a rocket up (unlock-travel-to-space-platforms);
--   * the patent "Recovered from Upcast Station": thruster fuel, thruster oxidiser and ice melting.
if not (mods and mods["space-age"]) then return end
local util = require("util")
local deepcopy = util.table.deepcopy
local raw = data.raw
local silo = raw["rocket-silo"] and raw["rocket-silo"]["rocket-silo"]
local part = raw.recipe and raw.recipe["rocket-part"]
if not (silo and part) then return end

local function tinted_icons(proto, tint, size)
  if proto.icons then
    local out = {}
    for _, ic in pairs(proto.icons) do
      local c = deepcopy(ic)
      c.icon_size = c.icon_size or proto.icon_size or size or 64
      c.tint = tint
      out[#out + 1] = c
    end
    return out
  end
  return {{icon = proto.icon, icon_size = proto.icon_size or size or 64, tint = tint}}
end

local extend = {}

-- The Valley: orbitable (its route to Nauvis comes with the flight, slice 14)
local valley = raw.planet and raw.planet["toc-valley"]
if valley then valley.hidden = nil end

-- The old launch pad
local pad = deepcopy(silo)
pad.name = "toc-old-launch-pad"
pad.minable = nil
pad.placeable_by = nil
pad.next_upgrade = nil
pad.fast_replaceable_group = nil
pad.hidden_in_factoriopedia = true
pad.energy_source = {type = "void"}
pad.fixed_recipe = "toc-pad-rocket-part"
pad.flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable", "not-upgradable"}
pad.icons = tinted_icons(raw.item["rocket-silo"] or silo, {r = 0.85, g = 0.75, b = 0.62, a = 1})
pad.icon = nil
extend[#extend + 1] = pad

local rp = deepcopy(part)
rp.name = "toc-pad-rocket-part"
rp.localised_name = {"recipe-name.rocket-part"}
rp.enabled = false
rp.hidden = true
rp.hidden_in_factoriopedia = true
rp.hide_from_player_crafting = true
extend[#extend + 1] = rp

-- The gaps: like toc-gap-3x3 (data.lua), each with its own words
for _, name in ipairs({"toc-gap-fuel", "toc-gap-oxidiser"}) do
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

-- The pad's own power: an electric energy interface the script switches on when the pad stirs
local eei = raw["electric-energy-interface"] and raw["electric-energy-interface"]["electric-energy-interface"]
if eei then
  local p = deepcopy(eei)
  p.name = "toc-pad-power"
  p.minable = nil
  p.hidden_in_factoriopedia = true
  p.gui_mode = "none"
  p.flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable", "not-upgradable"}
  p.energy_source = {type = "electric", usage_priority = "primary-output", buffer_capacity = "2MJ",
    output_flow_limit = "2MW", input_flow_limit = "0W"}
  p.energy_production = "0W"
  p.energy_usage = "0W"
  extend[#extend + 1] = p
end

-- Relay 7: Morwen's post on Upcast (a desk with a radio, a kettle and books), a closed box
local iron = raw.container and raw.container["iron-chest"]
if iron then
  local r = deepcopy(iron)
  r.name = "toc-relay-seven"
  r.minable = nil
  r.next_upgrade = nil
  r.fast_replaceable_group = nil
  r.hidden_in_factoriopedia = true
  r.inventory_size = 1
  r.collision_box = {{-1.4, -1.4}, {1.4, 1.4}}
  r.selection_box = {{-1.5, -1.5}, {1.5, 1.5}}
  r.flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-deconstructable", "not-upgradable"}
  r.surface_conditions = nil
  local layers = {}
  for _, l in pairs(iron.picture and (iron.picture.layers or {iron.picture}) or {}) do
    local c = deepcopy(l)
    c.scale = (c.scale or 1) * 3
    local sh = c.shift or {0, 0}
    c.shift = {(sh[1] or sh.x or 0) * 3, (sh[2] or sh.y or 0) * 3}
    if not c.draw_as_shadow then c.tint = {r = 0.7, g = 0.78, b = 0.85, a = 1} end
    layers[#layers + 1] = c
  end
  r.picture = {layers = layers}
  extend[#extend + 1] = r
end

-- The Company's bunker and inserter (data-act4.lua) also work in space
for _, n in ipairs({{"container", "toc-company-bunker"}, {"inserter", "toc-company-inserter"}}) do
  local p = raw[n[1]] and raw[n[1]][n[2]]
  if p then p.surface_conditions = nil end
end

-- Permission to ride a rocket up (the pad gives it when it wakes)
local sp = raw.technology["space-platform"]
local sp_icons = sp and (sp.icons and deepcopy(sp.icons) or {{icon = sp.icon, icon_size = sp.icon_size or 256}})
extend[#extend + 1] = {
  type = "technology",
  name = "toc-upcast-boarding",
  icons = sp_icons,
  effects = {{type = "unlock-travel-to-space-platforms", modifier = true}},
  research_trigger = {type = "scripted", trigger_description = {"toc-epilogue.boarding-trigger"}},
  enabled = false,
  visible_when_disabled = false,
  order = "a-toc-u",
}

-- The patent from Upcast: the station's propellant recipes, not the thruster itself
local thr = raw.technology["space-platform-thruster"]
local effects = {}
for _, r in ipairs({"thruster-fuel", "thruster-oxidizer", "ice-melting"}) do
  if raw.recipe[r] then effects[#effects + 1] = {type = "unlock-recipe", recipe = r} end
end
extend[#extend + 1] = {
  type = "technology",
  name = "toc-upcast-propellant",
  icons = thr and tinted_icons(thr, {r = 0.85, g = 0.8, b = 0.7, a = 1}, 256) or sp_icons,
  effects = effects,
  unit = {count = 10, ingredients = {{"automation-science-pack", 1}}, time = 10},
  enabled = false,
  visible_when_disabled = false, -- boarding Upcast gives it
  order = "a-toc-v",
}

data:extend(extend)
