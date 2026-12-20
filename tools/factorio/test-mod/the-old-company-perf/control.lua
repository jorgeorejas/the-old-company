-- A big synthetic player base, built by script, for the performance test
-- (tools/factorio/e2e_perf.py, docs/rendimiento.md). The same base goes on any surface:
--   remote.call("toc_perf", "generate", surface_name, opts)   (then run ticks until "ready")
--   remote.call("toc_perf", "build", surface_name, opts)      -> JSON with what it built
--   opts = {x = x0, y = y0, width = 840, height = 2640, machines = 24000}
-- It is the same in every configuration (vanilla, The Old Company, Space Age), so the difference
-- in ms per tick is what the mod costs on top of a player's base. Everything is kept busy by
-- infinity chests (a source at one end of each belt, a sink at the other) so that nothing goes
-- to sleep: machines craft, inserters swing, belts move, trains shuttle, bots fly, labs research.
--
-- What it builds (all on refined concrete, everything else in its area removed):
--   rows     rows of MACHINES machines, 3x3, fed from an express belt by a fast inserter and
--            emptied onto a second belt; the four kinds alternate (gears and copper cable in
--            assembling machine 1, iron and steel in electric furnaces); in columns, one
--            electric network per column
--   trains   TRAINS straight lines, each with a stop at each end and one double-headed train
--            (two locomotives, two cargo wagons) shuttling between them
--   bots     a logistic network of ROBOPORTS roboports, ROBOTS logistic robots carrying plates
--            from passive provider chests to requester chests 200 tiles away
--   labs     LABS labs, each fed red and green science from an infinity chest, on a long
--            research that starts again when it ends
--   steam    STEAM boilers on offshore pumps, two steam engines each
-- Power: electric energy interfaces on the poles, so nothing waits for electricity.

local MACHINES = 25 -- per production row
local TRAINS, LINE = 50, 160
local ROBOTS, ROBOPORTS = 500, 6
local LABS = 80
local STEAM = 10

local KINDS = {
  {machine = "assembling-machine-1", recipe = "iron-gear-wheel", input = "iron-plate"},
  {machine = "assembling-machine-1", recipe = "copper-cable", input = "copper-plate"},
  {machine = "electric-furnace", input = "iron-ore"},
  {machine = "electric-furnace", input = "iron-plate"}, -- steel
}

local S, count

local function make(t)
  t.force = t.force or "player"
  -- create_entity does not check what is already there: two things on one tile would be a
  -- mistake of this file, so it is an error
  if not S.can_place_entity{name = t.name, position = t.position, direction = t.direction, force = t.force} then
    error("toc_perf: no room for " .. t.name .. " at " .. serpent.line(t.position))
  end
  local e = S.create_entity(t)
  if not e then error("toc_perf: could not place " .. t.name .. " at " .. serpent.line(t.position)) end
  count[t.name] = (count[t.name] or 0) + 1
  return e
end

local function source(pos, items)
  local c = make{name = "infinity-chest", position = pos}
  local f = {}
  for i, name in ipairs(items) do f[i] = {index = i, name = name, count = 100, mode = "exactly"} end
  c.infinity_container_filters = f
  return c
end

local function sink(pos)
  local c = make{name = "infinity-chest", position = pos}
  c.remove_unfiltered_items = true
  return c
end

local function clear(area)
  for _, e in pairs(S.find_entities_filtered{area = area}) do
    if e.valid and e.type ~= "character" then e.destroy() end
  end
  S.destroy_decoratives{area = area}
  local tiles = {}
  for x = area[1][1], area[2][1] - 1 do
    for y = area[1][2], area[2][2] - 1 do tiles[#tiles + 1] = {name = "refined-concrete", position = {x, y}} end
  end
  S.set_tiles(tiles)
end

local function pole(x, y) make{name = "medium-electric-pole", position = {x, y}} end

local function belt(x1, x2, y)
  for x = x1, x2 do make{name = "express-transport-belt", position = {x + 0.5, y + 0.5}, direction = defines.direction.east} end
end

-- a loader at the west end of a belt that takes from a source chest, one at the east end that
-- puts into a sink chest
local function feed(x, y, items)
  source({x - 2.5, y + 0.5}, items)
  local l = make{name = "express-loader", position = {x - 1, y + 0.5}, direction = defines.direction.east, type = "output"}
  l.loader_type = "output"
end
local function drain(x, y)
  local l = make{name = "express-loader", position = {x + 2, y + 0.5}, direction = defines.direction.east, type = "input"}
  l.loader_type = "input"
  sink({x + 3.5, y + 0.5})
end

-- one inserter from (x, y_from) to (x, y_to) next to it, vertically
local function inserter(x, y, down)
  -- an inserter's direction is where it picks up from the far side: facing north it drops north
  make{name = "fast-inserter", position = {x, y}, direction = down and defines.direction.north or defines.direction.south}
end

-- One production row, its top left at (ox, y0): 8 tiles tall, ROW_W wide (ox - 3 .. ox + 82).
local ROW_W = 3 * MACHINES + 4
local function row(ox, y0, k)
  local W = ROW_W
  clear{{ox - 3, y0}, {ox + W + 4, y0 + 8}}
  belt(ox, ox + W - 1, y0)
  feed(ox, y0, {k.input})
  belt(ox, ox + W - 1, y0 + 6)
  drain(ox + W - 1, y0 + 6)
  for m = 0, MACHINES - 1 do
    local cx = ox + 2 + 3 * m + 1.5
    local e = make{name = k.machine, position = {cx, y0 + 3.5}}
    if k.recipe then e.set_recipe(k.recipe) end
    inserter(cx, y0 + 1.5, true)
    inserter(cx, y0 + 5.5, true)
    -- the poles of one row reach the next row's (4 tiles), so a column of rows is one network
    if m % 2 == 0 then
      pole(cx - 1, y0 + 1.5)
      pole(cx - 1, y0 + 5.5)
    end
  end
end

-- power for a column of rows: an interface just above its first row, on the first pole's area
local function power(ox, y0)
  clear{{ox + 3, y0 - 2}, {ox + 5, y0}}
  local eei = make{name = "electric-energy-interface", position = {ox + 4, y0 - 1}}
  eei.power_production = 1e12
  eei.electric_buffer_size = 1e12
end

local function trains(ox, oy)
  local E, Wd = defines.direction.east, defines.direction.west
  for i = 0, TRAINS - 1 do
    local ry = oy + 3 + i * 8 -- odd rail centres
    if ry % 2 == 0 then ry = ry + 1 end
    local x1 = ox + 1 - (ox + 1) % 2 + 1 -- first odd x
    for j = 0, LINE / 2 - 1 do make{name = "straight-rail", position = {x1 + 2 * j, ry}, direction = E} end
    local xe, xw = x1 + LINE - 6, x1 + 4
    local a = make{name = "train-stop", position = {xe, ry + 2}, direction = E}
    a.backer_name = "perf east " .. i
    local b = make{name = "train-stop", position = {xw, ry - 2}, direction = Wd}
    b.backer_name = "perf west " .. i
    local cx = x1 + LINE / 2
    local front = make{name = "locomotive", position = {cx + 10, ry}, direction = E}
    make{name = "cargo-wagon", position = {cx + 3, ry}, direction = E}
    make{name = "cargo-wagon", position = {cx - 4, ry}, direction = E}
    local back = make{name = "locomotive", position = {cx - 11, ry}, direction = Wd}
    for _, l in pairs({front, back}) do l.get_fuel_inventory().insert{name = "nuclear-fuel", count = 3} end
    local t = front.train
    -- waits of different lengths, so the trains do not all start and stop on the same tick
    local wait = {{type = "time", compare_type = "or", ticks = 120 + 7 * i}}
    t.schedule = {current = 1, records = {
      {station = a.backer_name, wait_conditions = wait},
      {station = b.backer_name, wait_conditions = wait},
    }}
    t.manual_mode = false
  end
  return oy + TRAINS * 8 + 8
end

local function bots(ox, oy)
  -- roboports in a row, 40 apart (logistic areas of 50 overlap), providers at the west end and
  -- requesters at the east end
  local per = math.ceil(ROBOTS / ROBOPORTS)
  for i = 0, ROBOPORTS - 1 do
    local rp = make{name = "roboport", position = {ox + 10 + 40 * i, oy + 10}}
    rp.get_inventory(defines.inventory.roboport_robot).insert{name = "logistic-robot", count = math.min(per, ROBOTS - i * per)}
    pole(ox + 13.5 + 40 * i, oy + 7.5)
    for x = 1, 39, 7 do pole(ox + 10 + 40 * i + x, oy + 7.5) end
  end
  local n = 12
  for j = 0, n - 1 do
    local y = oy + 2 + j * 2
    -- provider: source chest -> inserter -> passive provider
    source({ox + 0.5, y + 0.5}, {"iron-plate"})
    make{name = "fast-inserter", position = {ox + 1.5, y + 0.5}, direction = defines.direction.west}
    make{name = "passive-provider-chest", position = {ox + 2.5, y + 0.5}}
    -- requester -> inserter -> sink
    local xr = ox + 10 + 40 * (ROBOPORTS - 1) + 8
    local req = make{name = "requester-chest", position = {xr + 0.5, y + 0.5}}
    local point = req.get_logistic_point(defines.logistic_member_index.logistic_container)
    point.get_section(1).set_slot(1, {value = "iron-plate", min = 200})
    make{name = "fast-inserter", position = {xr + 1.5, y + 0.5}, direction = defines.direction.west}
    sink({xr + 2.5, y + 0.5})
  end
  local xr = ox + 10 + 40 * (ROBOPORTS - 1) + 8
  for py = oy + 3.5, oy + 3.5 + 2 * n, 6 do
    pole(ox + 3.5, py)
    pole(xr - 0.5, py)
  end
  return oy + 30
end

local function labs(ox, oy)
  local tech
  local force = game.forces.player
  -- the same long research in every configuration: its prerequisites are given
  for _, name in ipairs({"mining-productivity-1", "logistics-2", "automation-2"}) do
    local t = force.technologies[name]
    if t and t.enabled and not t.researched then tech = t break end
  end
  for i = 0, LABS - 1 do
    local x = ox + 2 + (i % 20) * 6
    local y = oy + 2 + math.floor(i / 20) * 7
    make{name = "lab", position = {x + 1.5, y + 1.5}}
    make{name = "fast-inserter", position = {x + 1.5, y + 3.5}, direction = defines.direction.south}
    source({x + 1.5, y + 4.5}, {"automation-science-pack", "logistic-science-pack"})
    pole(x + 3.5, y + 3.5)
  end
  if tech then
    local function give(t)
      for _, p in pairs(t.prerequisites) do if not p.researched then give(p) p.researched = true end end
    end
    give(tech)
    tech.researched = false
    force.add_research(tech)
  end
  return oy + 4 + 7 * math.ceil(LABS / 20), tech and tech.name
end

local function steam(ox, oy)
  -- water along the top; per unit an offshore pump, a boiler facing east with two engines after
  -- it, and an inserter feeding it coal from below (layout measured in the game, 2.1)
  local water = {}
  for x = ox, ox + STEAM * 14 + 2 do for y = oy, oy + 1 do water[#water + 1] = {name = "water", position = {x, y}} end end
  S.set_tiles(water)
  local E = defines.direction.east
  for i = 0, STEAM - 1 do
    local px = ox + 2.5 + i * 14
    -- facing north: the pump stands in the water to its north and gives into the boiler south of it
    make{name = "offshore-pump", position = {px, oy + 2.5}, direction = defines.direction.north}
    local b = make{name = "boiler", position = {px + 0.5, oy + 4.5}, direction = E}
    make{name = "steam-engine", position = {px + 4, oy + 4.5}, direction = E}
    make{name = "steam-engine", position = {px + 9, oy + 4.5}, direction = E}
    make{name = "inserter", position = {px + 0.5, oy + 6.5}, direction = defines.direction.south}
    source({px + 0.5, oy + 7.5}, {"coal"})
    pole(px + 2.5, oy + 6.5)
    pole(px + 8.5, oy + 6.5)
    b.insert{name = "coal", count = 5}
  end
  return oy + 10
end

-- Trains, bots, labs and steam, once, at (ox, oy): INFRA_W x INFRA_H.
local INFRA_W, INFRA_H = 280, TRAINS * 8 + 8 + 30 + 4 + 7 * math.ceil(LABS / 20) + 10 + 8
local function infra(ox, oy)
  local area = {{ox - 6, oy - 4}, {ox + INFRA_W - 6, oy + INFRA_H - 4}}
  clear(area)
  local y = trains(ox, oy)
  y = bots(ox, y)
  local tech
  y, tech = labs(ox, y)
  y = steam(ox, y)
  assert(y <= area[2][2], "toc_perf: the trains, bots, labs and steam are taller than INFRA_H")
  -- power for the bots, labs and steam: an interface at the top of a chain of poles down the
  -- west side, which the poles of each part reach
  local eei = make{name = "electric-energy-interface", position = {ox - 4, oy + 1}}
  eei.power_production = 1e12
  eei.electric_buffer_size = 1e12
  for py = oy + 1.5, y, 7 do pole(ox - 2.5, py) end
  return tech
end

-- The base, from (x, y) over a strip `width` x `height`: the trains, bots, labs and steam in
-- the top left corner, then columns of production rows (COL_W apart) until `machines` machines
-- (the default, 24,000, runs at about 200 UPS on the test machine in plain freeplay). The
-- Valley's west edge is x = -2000 and the map goes on to x = -2880 as void: the base goes
-- there (e2e_perf), clear of everything the mod builds.
local COL_W = ROW_W + 9

-- Every chunk of the base generated before it is built: one generated later would be the mod's
-- (the Valley's edge turns the ground outside it to void) and take part of the base with it. On
-- the Valley this takes a minute, so it is asked for here and done over the next ticks; build
-- waits for ready.
local function chunks(opts)
  local x0, y0 = opts.x or 0, opts.y or 0
  local width, height = opts.width or 840, opts.height or 2640
  return math.floor((x0 - 8) / 32), math.floor((y0 - 8) / 32), math.floor((x0 + width + 8) / 32), math.floor((y0 + height + 8) / 32)
end
local function generate(surface, opts)
  local s = game.surfaces[surface]
  local cx1, cy1, cx2, cy2 = chunks(opts or {})
  for cx = cx1, cx2 do
    for cy = cy1, cy2 do s.request_to_generate_chunks({cx * 32 + 16, cy * 32 + 16}, 0) end
  end
end
local function ready(surface, opts)
  local s = game.surfaces[surface]
  local cx1, cy1, cx2, cy2 = chunks(opts or {})
  for cx = cx1, cx2 do
    for cy = cy1, cy2 do if not s.is_chunk_generated({cx, cy}) then return false end end
  end
  return true
end
local function build(surface, opts)
  S = game.surfaces[surface]
  count = {}
  opts = opts or {}
  local x0, y0 = opts.x or 0, opts.y or 0
  local width, height = opts.width or 840, opts.height or 2640
  local want = opts.machines or 24000
  assert(ready(surface, opts), "toc_perf: generate the chunks first (remote.call('toc_perf', 'generate', ...))")
  local tech = infra(x0 + 6, y0 + 4)
  local made, r = 0, 0
  local cols = math.floor(width / COL_W)
  for c = 0, cols - 1 do
    local ox = x0 + 3 + c * COL_W
    -- the columns beside the trains, bots, labs and steam start under them
    local top = (ox < x0 + INFRA_W + 6) and (y0 + INFRA_H + 8) or (y0 + 4)
    if made < want then power(ox, top) end
    local y = top
    while made < want and y + 8 <= y0 + height do
      row(ox, y, KINDS[r % #KINDS + 1])
      made, r, y = made + MACHINES, r + 1, y + 8
    end
  end
  local machines = (count["assembling-machine-1"] or 0) + (count["electric-furnace"] or 0)
  local inserters = (count["fast-inserter"] or 0) + (count["inserter"] or 0)
  storage.perf_tech = tech
  storage.perf_area = {{x0, y0}, {x0 + width, y0 + height}}
  return helpers.table_to_json{count = count, machines = machines, rows = r, inserters = inserters,
    belts = count["express-transport-belt"] or 0, trains = TRAINS, robots = ROBOTS, labs = LABS,
    area = {{x0, y0}, {x0 + width, y0 + height}}, research = tech}
end

-- The labs never run out of research: the same one again when it ends (the base must stay the
-- same while it is measured)
script.on_event(defines.events.on_research_finished, function(event)
  local t = event.research
  if storage.perf_tech and t.name == storage.perf_tech then
    t.researched = false
    t.force.add_research(t)
  end
end)

-- How the base is doing: what of it still stands, unpowered or idle machines, trains that are
-- not moving, bots at work.
local function check(surface)
  S = game.surfaces[surface]
  local st = {}
  for _, e in pairs(S.find_entities_filtered{type = {"assembling-machine", "furnace", "lab", "inserter"}, force = "player",
      area = storage.perf_area}) do
    local k = e.type .. ":" .. tostring(e.status)
    st[k] = (st[k] or 0) + 1
  end
  local moving, waiting = 0, 0
  for _, t in pairs(game.train_manager.get_trains{surface = S}) do
    if t.speed ~= 0 then moving = moving + 1 end
    if t.state == defines.train_state.wait_station then waiting = waiting + 1 end
  end
  local bots_busy = 0
  for _, n in pairs(game.forces.player.logistic_networks[S.name] or {}) do
    bots_busy = bots_busy + n.all_logistic_robots - n.available_logistic_robots
  end
  local r = game.forces.player.current_research
  local base = {}
  for _, name in pairs({"assembling-machine-1", "electric-furnace", "fast-inserter", "express-transport-belt", "lab",
      "locomotive", "roboport", "steam-engine"}) do
    base[name] = S.count_entities_filtered{name = name, area = storage.perf_area}
  end
  return helpers.table_to_json{status = st, base = base, moving = moving, waiting = waiting, bots_busy = bots_busy,
    research = r and r.name, progress = game.forces.player.research_progress}
end

remote.add_interface("toc_perf", {generate = generate, ready = ready, build = build, check = check})
