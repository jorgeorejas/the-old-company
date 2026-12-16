local MOD = "mod/the-old-company/"
package.path = MOD .. "?.lua;" .. package.path
local function deepcopy(o, seen)
  if type(o) ~= "table" then return o end
  seen = seen or {}
  if seen[o] then return seen[o] end
  local r = {}; seen[o] = r
  for k, v in pairs(o) do r[deepcopy(k, seen)] = deepcopy(v, seen) end
  return r
end
package.preload["util"] = function() return {table = {deepcopy = deepcopy}} end
package.preload["collision-mask-util"] = function() return {get_mask = function(p) return p.collision_mask or {layers = {rail = true}} end} end
defines = {direction = {north = 0, east = 4, south = 8, west = 12}}
for _, ver in ipairs({"2.0.77", "2.1.27"}) do
  mods = {base = ver, ["space-age"] = ver}
  data = {raw = {
    item = {concrete = {type="item", name="concrete", place_as_tile={result="concrete", condition={layers={water_tile=true}}}}, ["stone-brick"] = {type="item", name="stone-brick", icon="b.png"}, coal = {type="item", name="coal", icon="__base__/graphics/icons/coal.png", subgroup="raw-resource", order="b[coal]", fuel_category="chemical"}},
    ["assembling-machine"] = {["assembling-machine-2"] = {type="assembling-machine", name="assembling-machine-2", icon="am2.png", next_upgrade="assembling-machine-3", fast_replaceable_group="assembling-machine",
      energy_source={type="electric"}, fluid_boxes={{production_type="input", pipe_picture={}, pipe_covers={}, pipe_connections={{flow_direction="input", direction=0, position={0,-1}}}}}}},
    boiler = {boiler = {type="boiler", name="boiler", energy_source={type="burner", fuel_categories={"chemical"}}}},
    container = {["iron-chest"] = {type="container", name="iron-chest"}, ["wooden-chest"] = {type="container", name="wooden-chest"}, ["steel-chest"] = {type="container", name="steel-chest", picture={layers={{filename="s.png", shift={0, 0}}}}}},
    ["constant-combinator"] = {["constant-combinator"] = {type="constant-combinator", name="constant-combinator"}},
    lamp = {["small-lamp"] = {type="lamp", name="small-lamp", picture_off={}, picture_on={}}},
    ["infinity-pipe"] = {["infinity-pipe"] = {type="infinity-pipe", name="infinity-pipe", hidden=true}},
    tile = {deepwater = {type="tile", name="deepwater", autoplace={}, collision_mask={layers={water_tile=true}}}, ["water-shallow"] = {type="tile", name="water-shallow", collision_mask={layers={water_tile=true, floor=true}}}, ["dirt-7"] = {type="tile", name="dirt-7"}},
    planet = {nauvis = {type="planet", name="nauvis", map_gen_settings={}}},
    furnace = {["stone-furnace"] = {type="furnace", name="stone-furnace", next_upgrade="steel-furnace", energy_source={type="burner", fuel_categories={"chemical"}}}},
    ["storage-tank"] = {["storage-tank"] = {type="storage-tank", name="storage-tank", fluid_box={pipe_connections={}}}},
    ["straight-rail"] = {["straight-rail"] = {type="straight-rail", name="straight-rail"}},
    recipe = {["stone-brick"] = {type="recipe", name="stone-brick"}},
    concrete_item = nil,
    locomotive = {locomotive = {type="locomotive", name="locomotive", energy_source={type="burner"}}},
    technology = {
      railway = {type="technology", name="railway", icon="r.png", icon_size=256, effects={{type="unlock-recipe", recipe="rail"}}},
      ["planet-discovery-vulcanus"] = {type="technology", name="planet-discovery-vulcanus", icons={{icon="v.png", icon_size=256}}, effects={{type="unlock-space-location", space_location="vulcanus"}}},
      ["planet-discovery-gleba"] = {type="technology", name="planet-discovery-gleba", icons={{icon="g.png", icon_size=256}}, effects={{type="unlock-space-location", space_location="gleba"}}},
    },
  }}
  function data:extend(list) for _, p in ipairs(list) do self.raw[p.type] = self.raw[p.type] or {}; self.raw[p.type][p.name] = p end end
  package.loaded["data"] = nil
  dofile(MOD .. "data.lua")
  dofile(MOD .. "data-final-fixes.lua")
  local w = data.raw.item["toc-washed-coal"]
  local r = data.raw.recipe["toc-wash-coal"]
  print(ver, "washed fuel:", w.fuel_category, w.fuel_categories and w.fuel_categories[1],
    "recipe cat:", r.category, r.categories and r.categories[1])
  print("  furnace cats:", table.concat(data.raw.furnace["stone-furnace"].energy_source.fuel_categories, ","),
    " loco:", table.concat(data.raw.locomotive.locomotive.energy_source.fuel_categories, ","),
    " company boiler:", table.concat(data.raw.boiler["toc-company-boiler"].energy_source.fuel_categories, ","),
    " washery:", table.concat(data.raw["assembling-machine"]["toc-coal-washery"].energy_source.fuel_categories, ","),
    " planet:", data.raw.planet["toc-valley"] and "yes", " am2 upgrade kept:", data.raw["assembling-machine"]["assembling-machine-2"].next_upgrade)
  -- Company keys: own technology per key, scripted trigger, vanilla effects, off outside the scenario
  local kr, kp = data.raw.technology["toc-key-railway"], data.raw.technology["toc-key-planets"]
  assert(kr and kr.research_trigger.type == "scripted" and kr.enabled == false and kr.effects[1].recipe == "rail", "toc-key-railway")
  assert(kp and #kp.effects == 2 and kp.localised_name[1] == "toc-key.name-planets", "toc-key-planets")
  assert(data.raw.technology["toc-key-fluid-wagon"] == nil, "no key without its vanilla technology")
  print("  keys:", kr.name, kp.name, kr.localised_name[1])
end

print("rail mask:", data.raw["straight-rail"]["straight-rail"].collision_mask.layers.toc_slope, "concrete cond:", data.raw.item.concrete.place_as_tile.condition.layers.toc_slope,
  "kiln:", data.raw.furnace["toc-lime-kiln"].energy_source.type, "shaft conns:", #data.raw["storage-tank"]["toc-flooded-shaft"].fluid_box.pipe_connections,
  "slope:", data.raw.tile["toc-valley-slope"].collision_mask.layers.toc_slope, "brickwork:", data.raw.technology["toc-company-brickwork"] ~= nil)
