local MOD = "mod/the-old-company/"
package.path = MOD .. "?.lua;" .. package.path
log = function(s) print("LOG", s) end
defines = {
  direction = {north = 0, east = 4, south = 8, west = 12},
  entity_status_diode = {red = 1, yellow = 2, green = 3},
  entity_status = {working = 1, no_ingredients = 2},
  mouse_button_type = {left = 2, right = 4},
  inventory = {chest = 1},
  wire_connector_id = {pole_copper = 5},
  events = {on_chunk_generated="chunk", on_player_created="pc", on_player_respawned="pr", on_built_entity="built",
    on_robot_built_entity="rbuilt", script_raised_built="srb", script_raised_revive="srr", on_object_destroyed="od", on_gui_click="gc", on_gui_opened="go"},
}
local handlers, nth = {}, {}
script = {level = {level_name = "freeplay", mod_name = nil},
  on_init = function(f) handlers.init = f end,
  on_load = function(f) handlers.load = f end,
  on_configuration_changed = function(f) handlers.cc = f end,
  on_event = function(ev, f) handlers[ev] = f end,
  on_nth_tick = function(n, f) nth[n] = f end,
  register_on_object_destroyed = function() return 1 end,
}
commands = {add_command = function() end}
storage = {}
settings = {global = {["toc-radio-min-gap"] = {value = 10}}}
prototypes = {tile = {["toc-ermita-deep-water"]=true, ["water-shallow"]=true, water=true, ["stone-path"]=true, ["toc-valley-slope"]=true},
  entity = {["iron-ore"]=true, ["copper-ore"]=true, coal=true, stone=true},
  autoplace_control = {["iron-ore"]={category="resource"}, ["enemy-base"]={category="enemy"}, trees={category="terrain"}}}
helpers = {is_valid_sound_path = function(p) return p == "utility/new_objective" or p == "utility/research_completed" end}
remote = {interfaces = {}, call = function() end}
rendering = setmetatable({}, {__index = function() return function(a) return {valid = true, destroy = function(self) self.valid = false end} end end})

local TYPES = {["burner-inserter"]="inserter", ["transport-belt"]="transport-belt", ["burner-mining-drill"]="mining-drill", pump="pump"}
local entities, tiles, failures = {}, {}, {}
local function new_inv(size)
  local inv = {items = {}}
  inv.insert = function(s) inv.items[s.name] = (inv.items[s.name] or 0) + s.count; return s.count end
  inv.get_item_count = function(n) if n then return inv.items[n] or 0 end local t=0 for _,c in pairs(inv.items) do t=t+c end return t end
  inv.get_contents = function() local out={} for k,v in pairs(inv.items) do out[#out+1]={name=k,count=v,quality="normal"} end return out end
  inv.clear = function() inv.items = {} end
  inv.set_filter = function(i, f) if type(f) ~= "string" then error("x") end end
  return setmetatable(inv, {__len = function() return size or 16 end})
end
local function new_entity(spec)
  local e = {valid = true, name = spec.name, position = {x = spec.position.x or spec.position[1], y = spec.position.y or spec.position[2]},
    direction = spec.direction or 0, type = TYPES[spec.name] or spec.name, products_finished = 0, fluid = 0}
  e.surface = spec.surface
  local fuel, chest = new_inv(), new_inv()
  e.destroy = function() e.valid = false end
  e.get_fuel_inventory = function() return fuel end
  e.get_inventory = function() return chest end
  e.insert = function(s) return chest.insert(s) end
  e.get_item_count = function(n) return chest.get_item_count(n) end
  e.get_transport_line = function() return {insert_at_back = function() end} end
  e.set_infinity_pipe_filter = function() end
  e.get_wire_connector = function() return {connect_to = function() end} end
  e.create_build_effect_smoke = function() end
  e.insert_fluid = function(f) e.fluid = e.fluid + f.amount end
  e.get_fluid_count = function() return e.fluid end
  e._fuel = fuel
  local dv = {[0]={0,-1},[4]={1,0},[8]={0,1},[12]={-1,0}}
  setmetatable(e, {__index = function(t, k)
    if k == "pickup_position" then local v = dv[t.direction]; return {x = t.position.x - v[1], y = t.position.y - v[2]} end
  end})
  return e
end
local surface
surface = {
  name = "toc-valley", valid = true,
  map_gen_settings = {autoplace_controls = {water = {size=1}}, cliff_settings = {richness = 1}},
  find_entities_filtered = function() return {} end,
  set_tiles = function(t) for _, x in ipairs(t) do tiles[x.position[1] .. "," .. x.position[2]] = x.name end end,
  get_tile = function(x, y) return {valid = true, name = tiles[x .. "," .. y] or "grass-1"} end,
  create_entity = function(spec)
    spec.surface = surface
    if spec.amount then return end
    local e = new_entity(spec); entities[#entities+1] = e; return e end,
  request_to_generate_chunks = function() end,
  force_generate_chunk_requests = function() end,
  find_non_colliding_position = function(_, p) return p end,
}
local player = {valid = true, index = 1, surface = {name = "nauvis"}, position = {x=0,y=0}, display_resolution = {width=1920,height=1080}, display_scale = 1, gui = {}}
player.teleport = function(pos, s) player.surface = s; player.position = {x = pos.x or pos[1], y = pos.y or pos[2]} end
player.print = function(m) if type(m) == "table" then print("PRINT", m[2], m[3] and m[3]:sub(1,60)) end end
player.play_sound = function() end
local function gui_el(name)
  local el = {name = name, valid = true, visible = true, style = {}}
  el.add = function(spec) local c = gui_el(spec.name); if spec.name then el[spec.name] = c end; return c end
  el.clear = function() end
  return el
end
player.gui.screen = gui_el("screen"); player.gui.top = gui_el("top")
local techs = {}
game = {tick = 0, surfaces = {}, planets = {["toc-valley"] = {create_surface = function() game.surfaces["toc-valley"] = surface; return surface end}},
  forces = {player = {set_spawn_position = function() end, chart = function() end, technologies = setmetatable({}, {__index=function(t,k) techs[k]=techs[k] or {}; return techs[k] end})}},
  players = {}, connected_players = {player}, get_player = function() return player end}

local said = {}
player.print = function(m) said[#said + 1] = type(m) == "table" and m[1] or m end
game.players = {player}

dofile(MOD .. "control.lua")
-- In Freeplay (since 0.15.0, apuesta 20 Dec 2026): one chat line per player saying where the story
-- is, and nothing else: no init, no ticks, no other event.
local names = {}
for k in pairs(handlers) do names[#names + 1] = tostring(k) end
table.sort(names)
print("freeplay: handlers registered =", table.concat(names, ","), "init =", handlers.init ~= nil)
assert(#names == 2 and handlers.pc and handlers.cc, "in Freeplay only the hint: on_player_created and on_configuration_changed")
assert(not handlers.init and next(nth) == nil, "no init and no ticks in Freeplay")
handlers.pc({player_index = 1})
assert(#said == 1 and said[1] == "toc-msg.freeplay-hint", "the new player gets the hint")
handlers.cc({})
handlers.pc({player_index = 1})
assert(#said == 1, "the hint only once per player")
-- a Freeplay save the mod is added to: the players there get it once
storage = {}
handlers.cc({})
assert(#said == 2, "a save the mod is added to gets the hint")


-- Cargo Ships' water_transport (0.15.3): 0.14.7 to 0.15.2 turned it off in the data stage, so in
-- every game. A game outside our scenario gets it back once, on updating from one of those
-- versions, if Cargo Ships has it on; nothing else is ever touched.
local function sea(proto_on, tech)
  prototypes.technology = {water_transport = proto_on ~= nil and {enabled = proto_on} or nil}
  techs.water_transport = tech
  return tech
end
local function update(from) return {mod_changes = {["the-old-company"] = {old_version = from, new_version = "0.15.3"}}} end
local t = sea(true, {enabled = false, researched = false})
said = {}
handlers.cc(update("0.15.2"))
assert(t.enabled == true, "Freeplay updated from 0.15.2: water_transport back on")
assert(#said == 0, "the players there had the hint already")
t = sea(true, {enabled = false, researched = false})
handlers.cc(update("0.14.7"))
assert(t.enabled == true, "updated from 0.14.7 (the first version that turned it off): back on")
for _, from in ipairs({"0.14.6", "0.15.3", "0.16.0"}) do
  t = sea(true, {enabled = false, researched = false})
  handlers.cc(update(from))
  assert(t.enabled == false, "updated from " .. from .. ": not ours to turn on")
end
t = sea(true, {enabled = false, researched = false})
handlers.cc({mod_changes = {["cargo-ships"] = {old_version = "2.1.8", new_version = "2.1.9"}}})
assert(t.enabled == false, "another mod's update: untouched")
t = sea(false, {enabled = false, researched = false})
handlers.cc(update("0.15.2"))
assert(t.enabled == false, "Cargo Ships (or another mod) has it off itself: untouched")
sea(nil, nil)
techs.water_transport = nil
prototypes.technology = {}
handlers.cc(update("0.15.2"))   -- without Cargo Ships: nothing, and no error
print("freeplay: water_transport repair on updating from 0.14.7..0.15.2 only")

-- In any other game (here Sandbox): only that repair, on configuration change; no init, no events,
-- no ticks.
handlers = {}
for k in pairs(nth) do nth[k] = nil end
script.level = {level_name = "sandbox", mod_name = "base"}
dofile(MOD .. "control.lua")
names = {}
for k in pairs(handlers) do names[#names + 1] = tostring(k) end
print("sandbox: handlers registered =", table.concat(names, ","))
assert(#names == 1 and handlers.cc and next(nth) == nil, "outside its scenario and Freeplay, only the one-time repair")
storage = {}
said = {}
t = sea(true, {enabled = false, researched = false})
handlers.cc({})
handlers.cc({mod_changes = {}})
assert(t.enabled == false and #said == 0 and next(storage) == nil, "nothing happens without an update from 0.14.7..0.15.2")
handlers.cc(update("0.15.0"))
assert(t.enabled == true and #said == 0 and next(storage) == nil, "sandbox updated from 0.15.0: back on, nothing kept")
print("OK gate")
