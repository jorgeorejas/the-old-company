local MOD = "mod/the-old-company/"
package.path = MOD .. "?.lua;" .. package.path
log = function(s) print("LOG", s) end
defines = {
  direction = {north = 0, east = 4, south = 8, west = 12},
  rail_layer = {ground = 0, elevated = 1},
  entity_status_diode = {red = 1, yellow = 2, green = 3},
  entity_status = {working = 1, no_ingredients = 2},
  mouse_button_type = {left = 2, right = 4},
  inventory = {chest = 1},
  wire_connector_id = {pole_copper = 5, circuit_red = 1, circuit_green = 2},
  events = {on_chunk_generated="chunk", on_player_created="pc", on_player_respawned="pr", on_built_entity="built",
    on_robot_built_entity="rbuilt", script_raised_built="srb", script_raised_revive="srr", on_object_destroyed="od", on_gui_click="gc", on_gui_opened="go", on_player_rotated_entity="rot", on_entity_damaged="dmg", on_player_driving_changed_state="drv", on_player_mined_entity="pm", on_robot_mined_entity="rm", on_entity_died="died", script_raised_destroy="srd"},
}
local handlers, nth = {}, {}
script = {level = {level_name = "act-1-debug", mod_name = "the-old-company-tests"},
  on_init = function(f) handlers.init = f end,
  on_load = function(f) handlers.load = f end,
  on_configuration_changed = function(f) handlers.cc = f end,
  on_event = function(ev, f) if ev ~= nil then handlers[ev] = f end end,
  on_nth_tick = function(n, f) nth[n] = f end,
  register_on_object_destroyed = function() return 1 end,
}
COMMANDS = {}
commands = {add_command = function(n, _, f) COMMANDS[n] = f end}
storage = {}
settings = {global = {["toc-radio-min-gap"] = {value = 10}}}
prototypes = {tile = {["toc-ermita-deep-water"]=true, ["water-shallow"]=true, water=true, ["stone-path"]=true, ["toc-valley-slope"]=true},
  entity = {["iron-ore"]=true, ["copper-ore"]=true, coal=true, stone=true},
  autoplace_control = {["iron-ore"]={category="resource"}, ["enemy-base"]={category="enemy"}, trees={category="terrain"}}}
helpers = {is_valid_sound_path = function(p) return p == "utility/new_objective" or p == "utility/research_completed" end}
remote = {interfaces = {}, call = function() end}
serpent = {line = function(v)
  local function ser(x)
    if type(x) ~= "table" then return string.format("%q", tostring(x)) end
    local parts = {}
    for _, y in ipairs(x) do parts[#parts + 1] = ser(y) end
    return "{" .. table.concat(parts, ", ") .. "}"
  end
  return ser(v)
end}
rendering = setmetatable({}, {__index = function() return function(a) return {valid = true, destroy = function(self) self.valid = false end} end end})

local TYPES = {["burner-inserter"]="inserter", ["transport-belt"]="transport-belt", ["burner-mining-drill"]="mining-drill", pump="pump"}
local entities, tiles, failures = {}, {}, {}
local function new_inv(size)
  local inv = {items = {}}
  inv.insert = function(s) inv.items[s.name] = (inv.items[s.name] or 0) + s.count; return s.count end
  inv.get_item_count = function(n) if n then return inv.items[n] or 0 end local t=0 for _,c in pairs(inv.items) do t=t+c end return t end
  inv.get_contents = function() local out={} for k,v in pairs(inv.items) do out[#out+1]={name=k,count=v,quality="normal"} end return out end
  inv.clear = function() inv.items = {} end
  inv.remove = function(s) local n = math.min(inv.items[s.name] or 0, s.count); inv.items[s.name] = (inv.items[s.name] or 0) - n; return n end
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
  e.get_circuit_network = function(id) return e._nets and e._nets[id] end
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
  get_chunks = function()
    local list, i = {}, 0
    for cx = -2, 1 do for cy = -6, -3 do
      list[#list + 1] = {x = cx, y = cy, area = {left_top = {x = cx * 32, y = cy * 32}, right_bottom = {x = cx * 32 + 32, y = cy * 32 + 32}}}
    end end
    return function() i = i + 1; return list[i] end
  end,
  is_chunk_generated = function() return true end,
  find_non_colliding_position = function(_, p) return p end,
}
local player = {valid = true, index = 1, surface = {name = "nauvis"}, position = {x=0,y=0}, display_resolution = {width=1920,height=1080}, display_scale = 1, gui = {}}
player.teleport = function(pos, s) player.surface = s; player.position = {x = pos.x or pos[1], y = pos.y or pos[2]} end
local function flat(m) if type(m) ~= "table" then return tostring(m) end local o = {} for i = 1, #m do o[#o+1] = flat(m[i]) end return (type(m[1]) == "string" and m[1] ~= "" and m[1]:find("%.") and m[1] .. "(" .. table.concat(o, ",", 2) .. ")") or table.concat(o) end
player.print = function(m) print("PRINT", flat(m):sub(1, 90)) end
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

dofile(MOD .. "control.lua")
handlers.init()
handlers.pc({player_index = 1})
print("entities:", #entities)
-- chunks: slope band + gorge
local function gen(cx1, cx2, cy1, cy2) for cx = cx1, cx2 do for cy = cy1, cy2 do
  handlers.chunk({surface = surface, area = {left_top = {x = cx*32, y = cy*32}, right_bottom = {x = cx*32+32, y = cy*32+32}}}) end end end
gen(-20, -16, -11, -7)
local count = {}
for _, n in pairs(tiles) do count[n] = (count[n] or 0) + 1 end
for k, v in pairs(count) do print("tile", k, v) end
print("gorge sample before (-570,-262):", tiles["-570,-262"], " mouth (-310,-230):", tiles["-311,-230"], " edge (-1450,-1110):", tiles["-1450,-1110"] or tiles["-1450,-1109"])

local tick = 0
local function advance(sec) for i = 1, sec do tick = tick + 60; game.tick = tick; nth[60](); if tick % 600 == 0 then nth[600]() end end end
local function find(name, near) for _, e in ipairs(entities) do if e.name == name and (not near or math.abs(e.position.x - near.x) < 40 and math.abs(e.position.y - near.y) < 40) then return e end end end

-- WASHERY
local m = new_entity({name = "toc-coal-washery", position = {x=-1149.5, y=-549.5}, surface = surface})
handlers.built({entity = m})
local boiler = storage.ruins.washery.boiler
for s = 1, 90 do if s % 17 == 0 then m.products_finished = m.products_finished + 1; boiler._fuel.insert{name="toc-washed-coal", count=3} end; advance(1); if storage.ruins.washery.state=="awake" then print("washery awake at", s); break end end

-- PUMPHOUSE: wrong place then right place
local R = storage.ruins.pumphouse
print("shaft water:", R.shaft.fluid)
handlers.built({entity = new_entity({name = "pump", position = {x=-1645, y=-389.5}, surface = surface})})
print("pump wrong spot ->", R.state)
handlers.built({entity = new_entity({name = "pump", position = {x=-1644, y=-389.5}, surface = surface})})
print("pump gap ->", R.state)
advance(3); R.shaft.fluid = 100; advance(1); print("pumphouse ->", R.state)

-- LIMEKILNS
local K = storage.ruins.limekilns
handlers.built({entity = new_entity({name = "burner-mining-drill", position = {x=-1200, y=-900}, surface = surface})})
print("far drill ->", K.state)
handlers.built({entity = new_entity({name = "burner-mining-drill", position = {x=-930, y=-920}, surface = surface})})
print("quarry drill ->", K.state, "kilns:", #K.kilns)
K.kilns[1].status = defines.entity_status.working; K.kilns[2].status = defines.entity_status.working
advance(30); print("2 of 3 burning, seconds:", K.seconds)
K.kilns[3].status = defines.entity_status.working
advance(61); print("limekilns ->", K.state)

-- INCLINE
local I = storage.ruins.incline
print("foot start:", I.foot.get_inventory().get_item_count())
I.top.get_inventory().insert{name="iron-ore", count=300}; advance(15); print("300 vs 600 runs:", I.runs)
I.foot.get_inventory().clear(); advance(2); advance(12); print("after empty foot, runs:", I.runs, "foot has", I.foot.get_inventory().get_item_count("iron-ore"))
I.foot.get_inventory().clear(); I.top.get_inventory().clear(); I.top.get_inventory().insert{name="stone", count=60}; advance(13)
I.foot.get_inventory().clear(); I.top.get_inventory().clear(); I.top.get_inventory().insert{name="coal", count=60}; advance(13)
print("incline ->", I.state, "runs", I.runs)
print("ledge (-570,-262):", tiles["-570,-262"] , "(-600,-265):", tiles["-600,-265"])
handlers.go({entity = find("toc-archive-box")})
advance(1200)
for _, l in ipairs(storage.radio.log) do print("radio", l.n, string.format("%.1f min", l.tick/3600), tostring(l.id or l.text)) end
print("queue:", table.concat(storage.radio.queue, ","), "techs:", techs["toc-coal-washing"].researched, techs["toc-company-brickwork"].researched)
assert(COMMANDS["toc-wake"], "debug scenario must add /toc-wake")
COMMANDS["toc-wake"]({parameter = "all"})
print("debug: toc-wake all ok, radio gap ticks =", storage.radio_gap_ticks)
