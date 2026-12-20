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
script = {level = {level_name = "the-old-company", mod_name = "the-old-company"},
  on_init = function(f) handlers.init = f end,
  on_load = function(f) handlers.load = f end,
  on_configuration_changed = function(f) handlers.cc = f end,
  on_event = function(ev, f) if ev ~= nil then handlers[ev] = f end end,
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
-- the game's serpent, as much of it as lib.sign uses (a sign's id is its text, serialised)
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
    direction = spec.direction or 0, type = TYPES[spec.name] or spec.name, products_finished = 0, fluid = 0,
    unit_number = #entities + 1000}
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
  el._n = 0
  el.add = function(spec) local c = gui_el(spec.name); el._n = el._n + 1; if spec.name then el[spec.name] = c end; return c end
  el.clear = function() el._n = 0 end
  el.destroy = function() el.valid = false end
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
handlers.built({entity = new_entity({name = "pump", position = {x=-1700, y=-389.5}, surface = surface})})
print("pump outside the ruin (expect dormant) ->", R.state)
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

-- RADIO HISTORY (GUI clicks)
local f = player.gui.screen.toc_radio
handlers.gc({element = {valid = true, name = "toc_radio_toggle"}, player_index = 1, button = defines.mouse_button_type.right})
print("right-click -> frame", f.visible, "hist", f.inner.hist.visible, "head", f.inner.hhead.visible, "entries", f.inner.hist._n)
handlers.gc({element = {valid = true, name = "toc_radio_history"}, player_index = 1, button = defines.mouse_button_type.left})
print("history button -> hist", f.inner.hist.visible, "head", f.inner.hhead.visible)

-- An old window saved by v0.5.1 (no hhead) must be rebuilt, not crash.
local old = {valid = true, visible = true, inner = {hist = {visible = false}}}
old.destroy = function() old.valid = false; player.gui.screen.toc_radio = nil end
player.gui.screen.toc_radio = old
handlers.gc({element = {valid = true, name = "toc_radio_history"}, player_index = 1, button = defines.mouse_button_type.left})
local nf = player.gui.screen.toc_radio
print("old window -> rebuilt", nf ~= old, "hist", nf.inner.hist.visible, "head", nf.inner.hhead.visible, "body", type(nf.inner.body.caption))

-- ACT II · GRINDLE ROW
local V = storage.act2.village
print("act2 built:", storage.act2.built, "houses:", #V.houses, "depot:", V.depot ~= nil, "signal:", V.signal ~= nil)
player.surface = {name = "toc-valley"}
game.players = {player}
player.position = {x = -200, y = -190}; advance(1)
player.position = {x = 690, y = 8}; advance(1)
print("queued after walking in:", table.concat(storage.radio.queue, ","))
for _ = 1, 1300 do advance(1); if storage.radio.sent.m9 then break end end
print("m9 sent:", storage.radio.sent.m9 == true, "ask open:", storage.asks_open and storage.asks_open[1], "buttons:", player.gui.screen.toc_radio.inner.toc_ask ~= nil)
-- 0.9.7: the village using coal every second must not close the question (round-3 playtests)
V.depot.get_inventory().insert{name = "coal", count = 100}
advance(60)
print("after 60 s of coal used, unanswered: buttons", player.gui.screen.toc_radio.inner.toc_ask ~= nil
  and player.gui.screen.toc_radio.inner.toc_ask.valid ~= false, "reacted", storage.act2.reacted1 == true)
handlers.gc({element = {valid = true, name = "toc_ask_1_a"}, player_index = 1})
print("answer 1:", storage.answers[1], "buttons gone:", not player.gui.screen.toc_radio.inner.toc_ask.valid)
local inv = V.depot.get_inventory()
inv.insert{name = "coal", count = 900}
advance(2)
print("after 2 s: used coal", V.used.coal, "trust", storage.act2.trust, "queue", table.concat(storage.radio.queue, ","))
advance(20 * 60)
print("after 20 min: stage", V.stage, "houses", #V.houses, "trust", storage.act2.trust, "m21 before any brick (0.9.10: nil)", storage.radio.queued.m21 or storage.radio.sent.m21)
local gf = player.gui.screen.toc_goals
print("act goals:", storage.goals and storage.goals.cur, "window", gf ~= nil and gf.valid ~= false,
  "depot hover", V.depot.custom_status and V.depot.custom_status.label[1])
inv.insert{name = "coal", count = 900}; inv.insert{name = "stone-brick", count = 700}
for _ = 1, 1300 do advance(1); if storage.radio.sent.m21 then break end end
print("m21 sent once bricks are used:", storage.radio.sent.m21 == true, "bricks used", V.used["stone-brick"], "ask 2 open:", storage.asks_open[2])
handlers.gc({element = {valid = true, name = "toc_ask_2_b"}, player_index = 1})
inv.insert{name = "stone-brick", count = 400}
advance(20 * 60)
print("bricks used", V.used["stone-brick"], "stage", V.stage, "answer 2", storage.answers[2], "m22c:", storage.radio.queued.m22c or storage.radio.sent.m22c)

-- ACT II · MAESTRO PIT
local MS = storage.ruins.maestro
print("maestro built:", MS.built, "cage:", MS.cage ~= nil, "winder:", MS.winder ~= nil, "board:", MS.board ~= nil, "shift", MS.shift, "state", MS.state)
player.position = {x = 180, y = 310}; advance(2)
print("discovered:", MS.discovered_tick ~= nil, "circuit tech:", techs["circuit-network"].researched)
-- since 0.9.9 the winder reads the cage's own network (id 7 here) and the cage itself
local function cage_holds(signals)
  local i = MS.cage.get_inventory(); i.clear()
  for _, x in ipairs(signals) do i.insert{name = x.signal.name, count = x.count} end
end
local function net(signals, other)
  MS.winder._nets = {[1] = {network_id = 7, signals = signals}, [2] = other}
  MS.cage._nets = {[1] = {network_id = 7, signals = signals}}
  cage_holds(signals)
end
local coal50 = {{signal = {type = "item", name = "coal"}, count = 50}}
-- round 5: only the shift board wired to the winder (its coal = 50), the cage on no wire
MS.cage._nets = nil; cage_holds(coal50)
MS.winder._nets = {[2] = {network_id = 9, signals = coal50}}
advance(2); print("board only, cage unwired ->", MS.run_end ~= nil)
-- the cage on a wire that reaches the winder carrying nothing (a dead combinator between)
MS.cage._nets = {[1] = {network_id = 8, signals = coal50}}
MS.winder._nets = {[1] = {network_id = 7, signals = {}}, [2] = {network_id = 9, signals = coal50}}
advance(2); print("empty red + board green ->", MS.run_end ~= nil)
-- the board on the cage's own wire with the cage empty: the board's coal stands in for the load
MS.cage._nets = {[1] = {network_id = 7, signals = coal50}}; cage_holds({})
MS.winder._nets = {[1] = {network_id = 7, signals = coal50}}
advance(2); print("board on the cage's wire, cage empty ->", MS.run_end ~= nil, "hover", MS.winder.custom_status and MS.winder.custom_status.label[3][1])
net({{signal = {type = "item", name = "coal"}, count = 40}}); advance(2); print("coal 40 ->", MS.run_end ~= nil)
net({{signal = {type = "item", name = "coal"}, count = 50}, {signal = {type = "item", name = "stone"}, count = 3}}); advance(2); print("coal 50 + stone ->", MS.run_end ~= nil)
net(coal50, {network_id = 9, signals = coal50}); advance(2); print("cage 50 on red + board 50 on green ->", MS.run_end ~= nil)
advance(9); print("after run: shift", MS.shift, "state", MS.state, "cage coal", MS.cage.get_inventory().get_item_count("coal"))
net({{signal = {type = "item", name = "small-lamp"}, count = 5}}); advance(11); print("lamps: shift", MS.shift)
net({{signal = {type = "item", name = "coal"}, count = 50}}); advance(11); print("coal again: shift", MS.shift, "state", MS.state, "m26", storage.radio.sent.m26 or storage.radio.queued.m26,
  "winder hover", MS.winder.custom_status and MS.winder.custom_status.label[1])

-- COMPANY RECORDS (scripts/records.lua): plates, measuring with the production injected, rewards
-- once, m12 once, m23 only with the Emsbach plate, the Ledger (radio button, click on a plate)
local REC = storage.records
local function st(id) return REC.plates[id] and REC.plates[id].state end
print("records: wall built", REC.wall_built, "iron-1", st("iron-1"), "copper-1", st("copper-1"), "coal-1", st("coal-1"),
  "brick-1", st("brick-1"), "coal-2", st("coal-2"))
local flow = {}
defines.flow_precision_index = {five_seconds = 0, one_minute = 1, ten_minutes = 2}
game.forces.player.get_item_production_statistics = function()
  return {get_flow_count = function(spec)
    assert(spec.category == "input" and spec.count == false and spec.precision_index == 2, "rate: input, per minute, 10 min")
    return flow[spec.name] or 0
  end}
end
game.forces.player.add_chart_tag = function() return {valid = true} end
local m12_before = storage.radio.sent.m12 or storage.radio.queued.m12
storage.ruins.washery.state = "awake" -- the washery wakes: the Ermita Halt wall and coal-1 count
local TECH = game.forces.player.technologies
flow["iron-plate"] = 59; advance(10)
print("iron 59/min ->", st("iron-1"), "last", REC.plates["iron-1"].last, "hover", REC.plates["iron-1"].entity.custom_status.label[1])
flow["iron-plate"] = 70; advance(10)
print("iron 70/min ->", st("iron-1"), "tech", TECH["toc-record-iron-1"].researched, "m12 queued", storage.radio.queued.m12 == true or storage.radio.sent.m12 == true, "before", m12_before)
-- a second act I plate: no second m12
storage.radio.queue = {}; storage.radio.queued.m12 = nil; storage.radio.sent.m12 = true
flow["copper-plate"] = 50; advance(10)
print("copper 50/min ->", st("copper-1"), "queue after", table.concat(storage.radio.queue, ","))
flow["coal"] = 2000; advance(10)
print("coal 2000/min -> coal-1", st("coal-1"), "coal-2 (Emsbach not reached)", st("coal-2"), "m23", storage.radio.queued.m23)
-- reaching Emsbach (m18 heard): Tallyman's Crossing is in the Valley (since 0.10.0), so its
-- plates wait for it to wake
storage.radio.sent.m18 = true; advance(10)
print("after m18 -> coal-2", st("coal-2"), "rail-1", st("rail-1"))
assert(st("coal-2") == "absent" and st("rail-1") == "absent", "Emsbach plates wait for Tallyman's to wake")
-- Tallyman's wakes: the Emsbach plate counts
storage.sig.ruins["tallymans-crossing"].state = "awake"; advance(10)
print("Tallyman's awake -> coal-2", st("coal-2"), "rail-1", st("rail-1"), "m23 queued", storage.radio.queued.m23 == true)
-- rewards given once, and given back by setup if lost
TECH["toc-record-iron-1"].researched = false
lib_records = package.loaded["scripts.records"]
lib_records.setup()
print("setup gives back a lost reward:", TECH["toc-record-iron-1"].researched)
-- the Ledger: the radio's button, then a click on a plate
handlers.gc({element = {valid = true, name = "toc_radio_ledger"}, player_index = 1, button = defines.mouse_button_type.left})
local lf = player.gui.screen.toc_ledger
print("ledger button -> open", lf ~= nil and lf.valid, "found caption", lf and lf.toc_ledger_inner.toc_ledger_found.caption[1])
handlers.gc({element = {valid = true, name = "toc_ledger_close"}, player_index = 1})
print("close ->", lf.valid)
handlers.go({entity = REC.plates["iron-1"].entity, player_index = 1})
lf = player.gui.screen.toc_ledger
print("click on a plate -> ledger", lf ~= nil and lf.valid)
-- with the Ledger open, the 10 s reading changes the numbers in place (the list keeps its scroll)
-- and rebuilds it only when a plate changes state
flow["rail"] = 7; advance(10)
local tbl2 = lf.toc_ledger_inner.toc_ledger_pane["toc_ledger_table_2"]
local cell = tbl2 and tbl2["toc_ledger_you_rail-1"]
local txt1 = cell and cell["toc_ledger_youtxt_rail-1"] and cell["toc_ledger_youtxt_rail-1"].caption[2]
flow["rail"] = 12; advance(10)
local tbl2b = lf.toc_ledger_inner.toc_ledger_pane["toc_ledger_table_2"]
local txt2 = cell and cell.valid ~= false and cell["toc_ledger_youtxt_rail-1"] and cell["toc_ledger_youtxt_rail-1"].caption[2]
print("ledger refresh in place:", tbl2 ~= nil and tbl2 == tbl2b, "rail now", txt1, "->", txt2)
assert(tbl2 ~= nil and tbl2 == tbl2b and txt1 == "7.0" and txt2 == "12", "the Ledger updates its numbers in place")
flow["rail"] = 40; advance(10)
local tbl2c = lf.toc_ledger_inner.toc_ledger_pane["toc_ledger_table_2"]
print("rail beaten -> ledger rebuilt:", tbl2c ~= tbl2b, REC.plates["rail-1"].state)
assert(tbl2c ~= tbl2b and REC.plates["rail-1"].state == "beaten", "a plate beaten rebuilds the Ledger")
