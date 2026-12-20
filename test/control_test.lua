local MOD = "mod/the-old-company/"
package.path = MOD .. "?.lua;" .. package.path
log = function(s) print("LOG", s) end
defines = {
  direction = {north = 0, east = 4, south = 8, west = 12},
  entity_status_diode = {red = 1, yellow = 2, green = 3},
  inventory = {chest = 1},
  wire_connector_id = {pole_copper = 5},
  events = {on_chunk_generated="chunk", on_player_created="pc", on_player_respawned="pr", on_built_entity="built",
    on_robot_built_entity="rbuilt", script_raised_built="srb", script_raised_revive="srr", on_object_destroyed="od", on_gui_click="gc"},
}
local handlers, nth = {}, {}
script = {level = {level_name = "the-old-company", mod_name = "the-old-company"},
  on_init = function(f) handlers.init = f end,
  on_load = function(f) handlers.load = f end,
  on_configuration_changed = function(f) handlers.cc = f end,
  on_event = function(ev, f, filt) handlers[ev] = f end,
  on_nth_tick = function(n, f) nth[n] = f end,
  register_on_object_destroyed = function() return 1 end,
}
commands = {add_command = function() end}
storage = {}
settings = {global = {["toc-radio-min-gap"] = {value = 10}}}
prototypes = {tile = {["toc-ermita-deep-water"]=true, ["water-shallow"]=true, water=true, ["stone-path"]=true},
  entity = {["iron-ore"]=true, ["copper-ore"]=true, coal=true, stone=true},
  autoplace_control = {["iron-ore"]={category="resource"}, ["enemy-base"]={category="enemy"}, trees={category="terrain"}}}
helpers = {is_valid_sound_path = function(p) return p == "utility/new_objective" or p == "utility/research_completed" end}
remote = {interfaces = {freeplay = {set_disable_crashsite = true, set_skip_intro = true}}, call = function(...) print("remote", ...) end}
local rcount = 0
rendering = setmetatable({}, {__index = function(_, k) return function(a) rcount = rcount + 1; return {valid = true, destroy = function(self) self.valid = false end} end end})

local tick = 0
local entities, tilecount, rescount, restotal = {}, {}, {}, {}
local function new_entity(spec)
  local e = {valid = true, name = spec.name, position = {x = spec.position.x or spec.position[1], y = spec.position.y or spec.position[2]},
    direction = spec.direction or 0, type = spec.name, products_finished = 0, fuel = {}, items = {}}
  e.surface = spec.surface
  e.destroy = function() e.valid = false end
  e.get_fuel_inventory = function() return {insert = function(s) e.fuel[s.name] = (e.fuel[s.name] or 0) + s.count end,
    get_item_count = function(n) if n then return e.fuel[n] or 0 end local t=0 for _,c in pairs(e.fuel) do t=t+c end return t end} end
  e.insert = function(s) e.items[s.name] = (e.items[s.name] or 0) + s.count end
  e.get_item_count = function(n) return e.items[n] or 0 end
  e.get_transport_line = function() return {insert_at_back = function() end} end
  e.get_inventory = function() local inv = {set_filter = function(i, f) if type(f) ~= "string" then error("x") end end}; for i=1,48 do inv[i]=true end; return setmetatable(inv, {__len=function() return 48 end}) end
  e.set_infinity_pipe_filter = function() end
  e.get_wire_connector = function() return {connect_to = function() end} end
  e.create_build_effect_smoke = function() end
  -- convention under test: pickup is opposite of direction
  local dv = {[0]={0,-1},[4]={1,0},[8]={0,1},[12]={-1,0}}
  setmetatable(e, {__index = function(t, k)
    if k == "pickup_position" then local v = dv[t.direction]; return {x = t.position.x - v[1], y = t.position.y - v[2]} end
  end})
  return e
end
local surface
surface = {
  name = "toc-valley", valid = true, index = 2,
  map_gen_settings = {autoplace_controls = {["iron-ore"] = {size=1}, ["enemy-base"] = {size=1}, water = {size=1}, trees = {size=1}}, cliff_settings = {richness = 1}},
  find_entities_filtered = function() return {} end,
  set_tiles = function(t) for _, x in ipairs(t) do tilecount[x.name] = (tilecount[x.name] or 0) + 1 end end,
  create_entity = function(spec)
    spec.surface = surface
    if spec.amount then rescount[spec.name] = (rescount[spec.name] or 0) + 1; restotal[spec.name] = (restotal[spec.name] or 0) + spec.amount; return end
    local e = new_entity(spec); entities[#entities+1] = e; return e end,
  request_to_generate_chunks = function() end,
  force_generate_chunk_requests = function() end,
  find_non_colliding_position = function(_, p) return p end,
}
local player = {valid = true, index = 1, surface = {name = "nauvis"}, position = {x=0,y=0}, display_resolution = {width=1920,height=1080}, display_scale = 1,
  printed = {}, gui = {}}
player.teleport = function(pos, s) player.surface = s; player.position = {x = pos.x or pos[1], y = pos.y or pos[2]} end
player.print = function(m) player.printed[#player.printed+1] = m end
player.play_sound = function(s) print("sound", s.path) end
local function gui_el(name)
  local el = {name = name, valid = true, visible = true, style = {}, children = {}}
  el.add = function(spec) local c = gui_el(spec.name); c.caption = spec.caption; if spec.name then el[spec.name] = c end; return c end
  el.clear = function() end
  return el
end
player.gui.screen = gui_el("screen"); player.gui.top = gui_el("top")
game = {tick = 0, surfaces = {}, planets = {["toc-valley"] = {create_surface = function() game.surfaces["toc-valley"] = surface; return surface end}},
  forces = {player = {set_spawn_position = function() end, chart = function() end, technologies = {["toc-coal-washing"] = {}}}},
  players = {}, connected_players = {player}, get_player = function() return player end}

dofile(MOD .. "control.lua")
handlers.init()
print("mapgen after config:", surface.map_gen_settings.width, surface.map_gen_settings.height, surface.map_gen_settings.autoplace_controls["iron-ore"].size, surface.map_gen_settings.autoplace_controls.water.size, surface.map_gen_settings.autoplace_controls.trees.size, surface.map_gen_settings.cliff_settings.richness)
handlers.pc({player_index = 1})
print("player at", player.surface.name, player.position.x, player.position.y)
print("ruin entities:", #entities, "renders:", rcount)
-- inserter orientation check
for _, e in ipairs(entities) do if e.name == "burner-inserter" then
  local p = e.pickup_position; print("inserter", e.position.x, e.position.y, "dir", e.direction, "pickup", p.x, p.y) end end
-- generate chunks across the bowl
for cx = -62, -9 do for cy = -36, -5 do
  handlers.chunk({surface = surface, area = {left_top = {x = cx*32, y = cy*32}, right_bottom = {x = cx*32+32, y = cy*32+32}}})
end end
for k, v in pairs(tilecount) do print("tiles", k, v) end
for k, v in pairs(rescount) do print("ore", k, v, "tiles, total", restotal[k]) end

-- radio: m1 at 30s
local function advance(sec) for i = 1, sec do tick = tick + 60; game.tick = tick; nth[60](); if tick % 600 == 0 then nth[600]() end end end
advance(31); print("log after 31s:", #storage.radio.log)
-- walk to washery
player.position = {x = -710, y = -240}
advance(20); print("log after study:", #storage.radio.log, "queued", #storage.radio.queue)
-- place wrong machine: nothing
handlers.built({entity = new_entity({name = "stone-furnace", position = {x=-709.5, y=-229.5}, surface = surface})})
print("state after furnace:", storage.washery.state)
-- place washery off by one
local bad = new_entity({name = "toc-coal-washery", position = {x=-708.5, y=-229.5}, surface = surface})
handlers.built({entity = bad}); print("state after misplaced:", storage.washery.state)
local m = new_entity({name = "toc-coal-washery", position = {x=-709.5, y=-229.5}, surface = surface})
handlers.built({entity = m}); print("state after placing:", storage.washery.state)
-- simulate production: boiler gets coal, machine finishes cycles every 17s
local boiler = storage.washery.boiler
for s = 1, 90 do
  if s % 17 == 0 then m.products_finished = m.products_finished + 1; boiler.fuel["toc-washed-coal"] = 3 end
  advance(1)
  if storage.washery.state == "awake" then print("awake after", s, "s"); break end
end
print("tech:", game.forces.player.technologies["toc-coal-washing"].researched)
advance(5)
for i, l in ipairs(storage.radio.log) do print("radio", l.n, l.tick/3600 .. " min", l.text:sub(1,50)) end
print("queued:", table.concat(storage.radio.queue, ","))
advance(600)
for i, l in ipairs(storage.radio.log) do print("radio", l.n, string.format("%.1f min", l.tick/3600)) end
local ok = 0 for _, e in ipairs(entities) do if e.operable then ok = ok + 1 end end
print("operable after wake:", ok, "of", #entities)
