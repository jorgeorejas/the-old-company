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
  if ver == "2.1.27" then mods["cargo-ships"] = "2.1.9" end   -- with Cargo Ships in one of the two runs
  data = {raw = {
    item = {["iron-plate"] = {type="item", name="iron-plate", icon="ip.png"}, concrete = {type="item", name="concrete", place_as_tile={result="concrete", condition={layers={water_tile=true}}}}, ["stone-brick"] = {type="item", name="stone-brick", icon="b.png"}, coal = {type="item", name="coal", icon="__base__/graphics/icons/coal.png", subgroup="raw-resource", order="b[coal]", fuel_category="chemical"}},
    ["assembling-machine"] = {["assembling-machine-2"] = {type="assembling-machine", name="assembling-machine-2", icon="am2.png", next_upgrade="assembling-machine-3", fast_replaceable_group="assembling-machine",
      energy_source={type="electric"}, fluid_boxes={{production_type="input", pipe_picture={}, pipe_covers={}, pipe_connections={{flow_direction="input", direction=0, position={0,-1}}}}}}},
    boiler = {boiler = {type="boiler", name="boiler", energy_source={type="burner", fuel_categories={"chemical"}}}},
    container = {["iron-chest"] = {type="container", name="iron-chest"}, ["wooden-chest"] = {type="container", name="wooden-chest"}, ["steel-chest"] = {type="container", name="steel-chest", picture={layers={{filename="s.png", shift={0, 0}}}}}},
    ["constant-combinator"] = {["constant-combinator"] = {type="constant-combinator", name="constant-combinator"}},
    lamp = {["small-lamp"] = {type="lamp", name="small-lamp", picture_off={}, picture_on={}}},
    ["infinity-pipe"] = {["infinity-pipe"] = {type="infinity-pipe", name="infinity-pipe", hidden=true}},
    tile = {deepwater = {type="tile", name="deepwater", autoplace={}, collision_mask={layers={water_tile=true}}}, ["water-shallow"] = {type="tile", name="water-shallow", collision_mask={layers={water_tile=true, floor=true}}}, ["dirt-7"] = {type="tile", name="dirt-7"}, water = {type="tile", name="water", autoplace={}, collision_mask={layers={water_tile=true, player=true}}}},
    planet = {nauvis = {type="planet", name="nauvis", map_gen_settings={}}},
    furnace = {["stone-furnace"] = {type="furnace", name="stone-furnace", next_upgrade="steel-furnace", energy_source={type="burner", fuel_categories={"chemical"}}}},
    ["storage-tank"] = {["storage-tank"] = {type="storage-tank", name="storage-tank", fluid_box={pipe_connections={}}}},
    ["straight-rail"] = {["straight-rail"] = {type="straight-rail", name="straight-rail"}},
    recipe = {["stone-brick"] = {type="recipe", name="stone-brick"},
      ["iron-plate"] = {type="recipe", name="iron-plate", energy_required=3.2, ingredients={{type="item", name="iron-ore", amount=1}}, results={{type="item", name="iron-plate", amount=1}}, allow_productivity=true},
      rail = {type="recipe", name="rail", ingredients={{type="item", name="stone", amount=1}, {type="item", name="iron-stick", amount=1}, {type="item", name="steel-plate", amount=1}}, results={{type="item", name="rail", amount=2}}}},
    ["rail-planner"] = {rail = {type="rail-planner", name="rail", icon="rail.png"}},
    quality = ver == "2.1.27" and {normal = {type="quality", name="normal"}, uncommon = {type="quality", name="uncommon"}, rare = {type="quality", name="rare"}} or nil,
    concrete_item = nil,
    locomotive = {locomotive = {type="locomotive", name="locomotive", energy_source={type="burner"}}},
    technology = {
      railway = {type="technology", name="railway", icon="r.png", icon_size=256, effects={{type="unlock-recipe", recipe="rail"}}},
      water_transport = {type="technology", name="water_transport", icon="w.png", icon_size=256, effects={{type="unlock-recipe", recipe="indep-boat"}}},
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
  -- Cargo Ships' boat: the data stage leaves it as Cargo Ships defines it, with the mod or without
  -- (since 0.15.3; data is the same for every game). Our scenario locks it at runtime (lib.sea_tech).
  local wt = data.raw.technology.water_transport
  assert(wt.enabled == nil and wt.visible_when_disabled == nil and wt.hidden == nil,
    "water_transport untouched in the data stage (" .. (mods["cargo-ships"] and "with" or "without") .. " Cargo Ships)")
  print("  cargo-ships:", mods["cargo-ships"] or "-", "water_transport enabled:", tostring(wt.enabled))
  -- Company records (record-list.lua): a hidden technology per year's mark, a fixed-quality
  -- recipe per best year where there is quality, in a category only assembling machines take
  local ti, tr = data.raw.technology["toc-record-iron-1"], data.raw.technology["toc-record-rail-1"]
  assert(ti and ti.enabled == false and ti.visible_when_disabled == false and ti.effects[1].type == "change-recipe-productivity"
    and ti.effects[1].recipe == "iron-plate" and ti.effects[1].change == 0.1, "toc-record-iron-1")
  assert(tr and data.raw.recipe.rail.allow_productivity == true, "rail's productivity bonus counts")
  local grade = data.raw.recipe["toc-grade-iron"]
  local am2 = data.raw["assembling-machine"]["assembling-machine-2"]
  local has_cat = false
  for _, c in ipairs(am2.crafting_categories or {}) do if c == "toc-company-grade" then has_cat = true end end
  if ver == "2.1.27" then
    local res = grade and grade.results[1]
    assert(grade and grade.enabled == false and res.quality_min == "rare" and res.quality_max == "rare"
      and grade.ingredients[1].amount == 4 and grade.categories[1] == "toc-company-grade" and grade.category == nil, "toc-grade-iron")
    assert(has_cat and data.raw["recipe-category"]["toc-company-grade"], "assemblers take Company grade")
    for _, f in pairs(data.raw.furnace) do
      for _, c in ipairs(f.crafting_categories or {}) do assert(c ~= "toc-company-grade", "not furnaces") end
    end
  else
    assert(grade == nil and not has_cat, "no quality: no grade recipes")
  end
  assert(data.raw["constant-combinator"]["toc-record-plate"] and data.raw["constant-combinator"]["toc-record-plate-covered"], "plates")
  local n = 0
  for name in pairs(data.raw.technology) do if name:find("^toc%-record%-") then n = n + 1 end end
  print("  records: techs", n, "grade iron", grade and grade.results[1].quality_min, "am2 takes grade", has_cat)
end

print("rail mask:", data.raw["straight-rail"]["straight-rail"].collision_mask.layers.toc_slope, "concrete cond:", data.raw.item.concrete.place_as_tile.condition.layers.toc_slope,
  "kiln:", data.raw.furnace["toc-lime-kiln"].energy_source.type, "shaft conns:", #data.raw["storage-tank"]["toc-flooded-shaft"].fluid_box.pipe_connections,
  "slope:", data.raw.tile["toc-valley-slope"].collision_mask.layers.toc_slope, "brickwork:", data.raw.technology["toc-company-brickwork"] ~= nil,
  "company water:", data.raw.tile["toc-company-water"] and data.raw.tile["toc-company-water"].collision_mask.layers.toc_slope == true
    and data.raw.tile["toc-company-water"].autoplace == nil)
