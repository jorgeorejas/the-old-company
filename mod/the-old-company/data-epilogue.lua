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

-- The Company's rocket fuel patent (v0.14.3; apuesta, 19 Dec 2026, Claude, after blind round 11:
-- Rocket fuel's 300 units with blue packs were a wall at the pad, with no ore near it). The decision
-- at the furnace shows it, and the pad's drawing office (a lab that needs no power, as the villages')
-- stands by the fuel house to research it: 50 units of red and green packs, 15 s each, as the
-- villages' patents. It unlocks only the rocket fuel recipe; the vanilla research still does too.
local office = raw.lab and raw.lab["toc-drawing-office"]
if office then
  local o = deepcopy(office)
  o.name = "toc-pad-office"
  extend[#extend + 1] = o
end
local rf = raw.technology["rocket-fuel"]
if raw.recipe["rocket-fuel"] then
  extend[#extend + 1] = {
    type = "technology",
    name = "toc-company-rocket-fuel",
    icons = rf and tinted_icons(rf, {r = 0.9, g = 0.82, b = 0.7, a = 1}, 256) or sp_icons,
    effects = {{type = "unlock-recipe", recipe = "rocket-fuel"}},
    unit = {count = 50, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}, time = 15},
    enabled = false,
    visible_when_disabled = false, -- the decision at the furnace shows it (scripts/act4/pad.lua)
    order = "a-toc-t",
  }
end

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

---------------------------------------------------------------------------
-- Slice 14 (v0.13.1; apuesta, 19 Dec 2026, Claude): the endings in orbit, the flight, the victory
---------------------------------------------------------------------------
-- The route from the Valley to Nauvis: 6,000 km (about two minutes with Upcast's two thrusters).
-- Asteroids: Nauvis chunks all the way, medium ones in the middle at half of Nauvis–Vulcanus's
-- peak, no big or huge (nothing to fight; the rock-breakers keep the path clear). A rock can still
-- take a panel of the drawing at a wing tip now and then (one test flight in four); at a quarter of
-- the peak a flight could pass with no rock for the rock-breakers at all.
local ok_util, asteroid_util = pcall(require, "__space-age__.prototypes.planet.asteroid-spawn-definitions")
local ref = raw["space-connection"] and raw["space-connection"]["nauvis-vulcanus"]
if valley and ref then
  local spawns
  if ok_util and asteroid_util and asteroid_util.spawn_definitions then
    local A = asteroid_util
    spawns = A.spawn_definitions({
      probability_on_range_chunk = {
        {position = 0.1, probability = A.nauvis_chunks, angle_when_stopped = A.chunk_angle},
        {position = 0.9, probability = A.nauvis_chunks, angle_when_stopped = A.chunk_angle},
      },
      probability_on_range_medium = {
        {position = 0.1, probability = 0, angle_when_stopped = A.medium_angle},
        {position = 0.5, probability = A.vulcanus_medium * 0.5, angle_when_stopped = A.medium_angle},
        {position = 0.9, probability = 0, angle_when_stopped = A.medium_angle},
      },
      type_ratios = {
        {position = 0.1, ratios = A.nauvis_ratio},
        {position = 0.9, ratios = A.nauvis_ratio},
      },
    })
  end
  extend[#extend + 1] = {
    type = "space-connection",
    name = "toc-valley-nauvis",
    subgroup = "planet-connections",
    from = "toc-valley",
    to = "nauvis",
    order = "z[toc]",
    length = 6000,
    icons = ref.icons and deepcopy(ref.icons) or {{icon = ref.icon, icon_size = ref.icon_size or 64}},
    asteroid_spawn_definitions = spawns,
  }
end

-- A picture made from a vanilla box: scaled to the size, tinted (the sprites are still to draw)
local function boxed(proto, size, tint)
  local layers = {}
  local pic = proto and (proto.picture or proto.pictures)
  for _, l in pairs(pic and (pic.layers or {pic}) or {}) do
    local c = deepcopy(l)
    c.scale = (c.scale or 1) * size
    local sh = c.shift or {0, 0}
    c.shift = {(sh[1] or sh.x or 0) * size, (sh[2] or sh.y or 0) * size}
    if not c.draw_as_shadow then c.tint = tint end
    layers[#layers + 1] = c
  end
  return {layers = layers}
end
local steel = raw.container and raw.container["steel-chest"]
local foundation = raw.item and raw.item["space-platform-foundation"]

-- Rock-breakers: the Company's gun turrets on Upcast (bow and stern)
local gt = raw["ammo-turret"] and raw["ammo-turret"]["gun-turret"]
if gt then
  local t = deepcopy(gt)
  t.name = "toc-rock-breaker"
  t.minable = {mining_time = 0.5, result = "gun-turret"}
  t.placeable_by = {item = "gun-turret", count = 1}
  t.next_upgrade = nil
  t.hidden_in_factoriopedia = true
  t.flags = {"placeable-player", "player-creation", "not-blueprintable", "not-upgradable"}
  t.icons = tinted_icons(raw.item["gun-turret"] or gt, {r = 0.85, g = 0.75, b = 0.62, a = 1})
  t.icon = nil
  extend[#extend + 1] = t
end

-- A wing section (the villages' pods carry two each) and the frame it comes from
local section_icons = foundation and tinted_icons(foundation, {r = 0.8, g = 0.8, b = 0.75, a = 1})
  or {{icon = "__core__/graphics/icons/unknown.png", icon_size = 64}}
extend[#extend + 1] = {
  type = "item",
  name = "toc-wing-section",
  icons = section_icons,
  subgroup = "space-platform",
  order = "z[toc-wing-section]",
  stack_size = 10,
  weight = 200 * 1000,
}
local function decor(name, size, tint, minable)
  return {
    type = "simple-entity-with-owner",
    name = name,
    icons = section_icons,
    flags = {"placeable-neutral", "player-creation", "not-blueprintable", "not-upgradable", "no-copy-paste"},
    hidden_in_factoriopedia = true,
    max_health = 500,
    minable = minable,
    collision_box = {{-size[1] / 2 + 0.1, -size[2] / 2 + 0.1}, {size[1] / 2 - 0.1, size[2] / 2 - 0.1}},
    selection_box = {{-size[1] / 2, -size[2] / 2}, {size[1] / 2, size[2] / 2}},
    picture = steel and boxed(steel, math.min(size[1], size[2]), tint)
      or {filename = "__core__/graphics/empty.png", width = 1, height = 1},
    render_layer = "object",
  }
end
extend[#extend + 1] = decor("toc-wing-frame", {4, 4}, {r = 0.55, g = 0.57, b = 0.6, a = 1},
  {mining_time = 2, result = "toc-wing-section"})
-- the hall a village raises with its pod (6 x 4, on the ground)
local hall = decor("toc-wing-hall", {6, 4}, {r = 0.95, g = 0.85, b = 0.6, a = 1}, nil)
extend[#extend + 1] = hall

-- Relay 7 after Morwen goes down ("Give it to the villages"): the desk without the kettle
local relay = nil
for _, e in ipairs(extend) do if e.name == "toc-relay-seven" then relay = e end end
if relay then
  local r = deepcopy(relay)
  r.name = "toc-relay-seven-empty"
  for _, l in pairs(r.picture and r.picture.layers or {}) do
    if not l.draw_as_shadow then l.tint = {r = 0.5, g = 0.52, b = 0.55, a = 1} end
  end
  extend[#extend + 1] = r
end

-- The bronze plate "First ship to Nauvis", by Upcast's hub: a Company plate (data-final-fixes.lua)
local plate = raw["constant-combinator"] and raw["constant-combinator"]["toc-record-plate"]
if plate then
  local p = deepcopy(plate)
  p.name = "toc-plate-first-ship"
  p.surface_conditions = nil
  extend[#extend + 1] = p
end

-- The three postcards (P1 to P3) and the two victory pictures: composed from our own in-game
-- pictures (tools/factorio/postcards.py), shown in the radio with their line
for i = 1, 3 do
  for _, e in ipairs({"f", "v"}) do
    extend[#extend + 1] = {
      type = "sprite",
      name = "toc-postcard-" .. i .. e,
      filename = "__the-old-company__/graphics/gui/postcard-" .. i .. e .. ".png",
      width = 380, height = 220,
    }
  end
end

data:extend(extend)
