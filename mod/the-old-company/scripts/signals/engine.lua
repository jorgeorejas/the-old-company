-- The Old Company · signal ruins · runtime engine
--
-- A signal ruin is a stretch of Company track that the Company signalled badly.
-- The player fixes the signals; a timetable of Company ghost trains then tests
-- the layout. The ruin wakes after one clean run: no collision and no train
-- waiting longer than the ruin allows.
--
-- Rules from the closed design (see docs/signal-ruins.md):
-- * The signal box has a fixed number of levers; every signal inside the ruin
--   takes one. A signal with no free lever is refused and handed back.
-- * Ghost trains run on the Company's own timetable; the player needs no trains.
-- * Failing stops the ghosts, they blink and fade. Nothing is damaged; the next
--   test starts on its own a few seconds later.
--
-- The engine knows nothing about where a ruin is: a host (the signal-ruins
-- scenario now, the Valley later) calls M.place(surface, spec, origin) and
-- forwards the events listed at the bottom.
local M = {}
-- required here: require only works while control.lua loads
local geo = require("scripts.signals.geo")
local lib = require("scripts.lib")

local GHOST_LOCO = "toc-ghost-locomotive"
local GHOST_WAGON = "toc-ghost-wagon"
local SIGNAL_TYPES = {"rail-signal", "rail-chain-signal"}
local RAIL_TYPES = {"straight-rail", "half-diagonal-rail", "curved-rail-a", "curved-rail-b",
  "elevated-straight-rail", "elevated-half-diagonal-rail", "elevated-curved-rail-a", "elevated-curved-rail-b",
  "rail-ramp"}
local PAUSE_AFTER_FAIL = 8 * 60
local PAUSE_AFTER_CHANGE = 4 * 60
local NEAR = 140          -- tiles: tests run only while a player is this close
local FAR = NEAR + 40     -- a test under way stops quietly once nobody is this close
local STALL_TICKS = 4 * 60
local POLL = 10           -- ticks between train checks while a test runs

local SPECS = {}          -- id -> spec (code, not saved)

-- A failed test run is the puzzle's normal answer, not an error: the engine writes its own
-- lines to the log only when a host asks for it (the debug scenarios, the signal yard tests),
-- or when storage.sig.debug is set (apuesta, 17 Dec 2026, Claude: the round-4 blind playtests
-- saw every failed run of Hollow Cross reported to them as a game error).
M.debug = false
local function dlog(text)
  if M.debug or (storage.sig and storage.sig.debug) then log(text) end
end

---------------------------------------------------------------------------
-- small helpers
---------------------------------------------------------------------------
local function S()
  storage.sig = storage.sig or {ruins = {}, order = {}}
  return storage.sig
end

local function set(e, k, v) pcall(function() e[k] = v end) end

local function draw(fn, args)
  local ok, obj = pcall(rendering[fn], args)
  if ok then return obj end
end

local function undraw(obj)
  if obj then pcall(function() if obj.valid then obj.destroy() end end) end
end

local function abs(R, x, y) return {x = R.ox + x, y = R.oy + y} end

local function in_box(a, pos)
  return pos.x >= a[1][1] and pos.x <= a[2][1] and pos.y >= a[1][2] and pos.y <= a[2][2]
end

local function in_area(R, pos) return in_box(R.area, pos) end

-- Inside the ruin proper: its box and, for a ruin with `dry` corridors (apuesta, 18 Dec 2026,
-- Claude, docs/records-impl.md), inside one of them. Only there does a signal take a lever, so
-- what stands in the box beside the track (Marrow Bank in act III, the player's own station)
-- is not the ruin's business.
local function in_ruin(R, pos)
  if not in_area(R, pos) then return false end
  if not R.dry then return true end
  for _, a in ipairs(R.dry) do
    if in_box(a, pos) then return true end
  end
  return false
end

local function ruin_at(surface, pos)
  for _, R in pairs(S().ruins) do
    if R.surface == surface.index and in_ruin(R, pos) then return R end
  end
end

local function surface_of(R) return game.surfaces[R.surface] end

local function lock(e)
  set(e, "minable_flag", false)
  set(e, "destructible", false)
  set(e, "rotatable", false)
end

local function players_near(R, radius)
  local c = {x = (R.area[1][1] + R.area[2][1]) / 2, y = (R.area[1][2] + R.area[2][2]) / 2}
  for _, p in pairs(game.connected_players) do
    if p.surface.index == R.surface then
      local dx, dy = p.position.x - c.x, p.position.y - c.y
      if dx * dx + dy * dy <= radius * radius then return true end
    end
  end
  return false
end

local function enqueue(id)
  if not id then return end
  if storage.radio then pcall(lib.enqueue, id) end
end

local function note(text)
  for _, p in pairs(game.connected_players) do
    lib.print(p, {"", "[color=0.6,0.6,0.6][", {"mod-name.the-old-company"}, "] ", text, "[/color]"})
  end
end

---------------------------------------------------------------------------
-- building context handed to the specs
---------------------------------------------------------------------------
local function make_ctx(surface, R)
  local ctx = {surface = surface, R = R, force = "player"}
  function ctx.at(x, y) return abs(R, x, y) end
  -- Any entity, locked unless opts.free. Returns the entity or nil (and logs).
  function ctx.make(name, x, y, dir, opts)
    opts = opts or {}
    local args = {name = name, position = abs(R, x, y), direction = dir, force = opts.force or "player",
      raise_built = false, create_build_effect_smoke = false}
    for k, v in pairs(opts.extra or {}) do args[k] = v end
    local ok, e = pcall(surface.create_entity, args)
    if not (ok and e) then
      dlog(("[toc signals] %s: could not place %s at %s,%s dir %s (%s)"):format(R.id, name, x, y, tostring(dir), tostring(e)))
      R.build_errors = (R.build_errors or 0) + 1
      return nil
    end
    if not opts.free then lock(e) end
    R.entities[#R.entities + 1] = e
    return e
  end
  function ctx.rail(name, x, y, dir) return ctx.make(name, x, y, dir) end
  -- A Company signal: the player may dismantle it (it frees a lever).
  -- `elevated`: on elevated rails (rail_layer 1); create_entity puts a signal
  -- on the ground layer unless told.
  function ctx.signal(name, x, y, dir, elevated)
    local e = ctx.make(name, x, y, dir, {free = true,
      extra = elevated and {rail_layer = defines.rail_layer.elevated} or nil})
    if e then
      set(e, "destructible", false)
      R.company_signals[#R.company_signals + 1] = e
    end
    return e
  end
  -- A fixed Company signal: locked, holds no lever (queues on the approaches).
  function ctx.fixed_signal(name, x, y, dir, elevated)
    local e = ctx.make(name, x, y, dir, {extra = elevated and {rail_layer = defines.rail_layer.elevated} or nil})
    if e then
      R.fixed = R.fixed or {}
      R.fixed[#R.fixed + 1] = e
    end
    return e
  end
  -- A Company sign by the line (a name, a direction, or a story clue's plaque: scripts/signs.lua),
  -- never words in the air.
  function ctx.sign(text, x, y)
    local pos = abs(R, x, y)
    lib.sign(surface, text, pos)
    return pos
  end
  -- The ruin's track becomes the player's (a reward): its rails and fixed signals can be
  -- taken up like any other.
  function ctx.hand_over()
    for _, e in pairs(R.entities) do
      -- every kind of rail (Halfway Loop's loop and spurs bend), the signals and the buffers
      if e.valid and (e.type == "straight-rail" or e.type == "curved-rail-a" or e.type == "curved-rail-b"
          or e.type == "half-diagonal-rail" or e.type == "rail-signal" or e.type == "rail-chain-signal"
          or e.type == "wall") then
        set(e, "minable_flag", true)
        set(e, "destructible", true)
      end
    end
    R.handed_over = true
  end
  function ctx.sprite(sprite, x, y, scale, orientation, tint)
    R.renders[#R.renders + 1] = draw("draw_sprite", {sprite = sprite, surface = surface, target = abs(R, x, y),
      x_scale = scale or 1, y_scale = scale or 1, orientation = orientation or 0,
      tint = tint or {0.6, 0.5, 0.4, 0.8}, render_layer = "object"})
  end
  -- Rolling stock that never moves (a clue): ghost prototypes, rust coloured and opaque, engine and
  -- wagons alike (fourth pass, 19 dic 2026, Claude: the wagons kept the ghosts' see-through tint
  -- and read as glass on the rail).
  function ctx.dead_train(x, y, dir, wagons)
    local stock = {}
    local loco = ctx.make(GHOST_LOCO, x, y, dir, {force = "neutral"})
    if loco then stock[#stock + 1] = loco end
    local v = M.dir_vector(dir)
    for i = 1, wagons or 0 do
      local w = ctx.make(GHOST_WAGON, x - v.x * 7 * i, y - v.y * 7 * i, dir, {force = "neutral"})
      if w then stock[#stock + 1] = w end
    end
    M.rust(stock)
    for _, e in pairs(stock) do
      set(e, "operable", false)
      if e.train then set(e.train, "manual_mode", true) end
    end
    R.dead_trains = stock
    return stock
  end
  return ctx
end

M.RUST = {0.42, 0.27, 0.17, 1}
function M.rust(stock)
  for _, e in pairs(stock or {}) do
    if e.valid then set(e, "color", M.RUST) end
  end
end

function M.dir_vector(dir)
  local d = (dir or 0) % 16
  local a = d / 16 * 2 * math.pi
  return {x = math.floor(math.sin(a) * 1000 + 0.5) / 1000, y = -math.floor(math.cos(a) * 1000 + 0.5) / 1000}
end

---------------------------------------------------------------------------
-- signal box display
---------------------------------------------------------------------------
-- Fixed Company signals (block signals on the approaches, locked) hold no lever.
-- The signals that hold a lever, in the order they stand along the line (west to east, then
-- north to south): every signal inside the ruin but the fixed ones.
local function lever_signals(R)
  local s = surface_of(R)
  if not s then return {} end
  local fixed = {}
  for _, e in pairs(R.fixed or {}) do if e.valid then fixed[e.unit_number or 0] = true end end
  local out = {}
  for _, e in pairs(s.find_entities_filtered{area = R.area, type = SIGNAL_TYPES}) do
    if e.valid and not fixed[e.unit_number or -1] and (not R.dry or in_ruin(R, e.position)) then out[#out + 1] = e end
  end
  table.sort(out, function(a, b)
    if a.position.x ~= b.position.x then return a.position.x < b.position.x end
    return a.position.y < b.position.y
  end)
  return out
end
M.lever_signals = lever_signals

local function count_signals(R)
  return #lever_signals(R)
end

-- Words for the box's hover: a train as the ruin shows it ("Company train 3 (northbound
-- main)") and the nearest named place of the ruin (spec.places, relative to the origin).
local admits_words

local function route_name(R, route)
  -- spec.route_keys: a route whose words differ by layout (Hollow Cross on the ground)
  local spec = SPECS[R.id]
  local key = spec and spec.route_keys and spec.route_keys[route] or tostring(route)
  return {"toc-sig-route." .. R.id .. "-" .. key}
end

local function train_words(R, T)
  return {"toc-sig.train", T.index, route_name(R, T.route)}
end

local function place_words(R, where)
  local spec = SPECS[R.id]
  if not (where and spec and spec.places) then return {"toc-sig.place-line"} end
  local best, bd
  for _, pl in ipairs(spec.places) do
    local dx, dy = where.x - (R.ox + pl[1]), where.y - (R.oy + pl[2])
    local d = dx * dx + dy * dy
    if not bd or d < bd then best, bd = pl, d end
  end
  if not best then return {"toc-sig.place-line"} end
  return {"toc-sig-place." .. R.id .. "-" .. best[3]}
end

-- Which signals the box admits, and for one the player cannot make yet, the research that
-- gives it (apuesta, 17 Dec 2026, Claude, docs/records-impl.md: Tallyman's asks for a chain
-- signal, and a player who has never made one should know where it comes from). It never
-- says which signal to change.
admits_words = function(R)
  local spec = SPECS[R.id]
  if not (spec and spec.admits) then return nil end
  local list = {""}
  local needs
  local force = game.forces["player"]
  for i, a in ipairs(spec.admits) do
    if i > 1 then list[#list + 1] = ", " end
    list[#list + 1] = {"entity-name." .. a.name}
    local ok, enabled = pcall(function() return force.recipes[a.name].enabled end)
    if a.tech and ok and enabled == false and not needs then
      needs = {"toc-sig.hover-needs", {"entity-name." .. a.name}, {"technology-name." .. a.tech}}
    end
  end
  return {"toc-sig.hover-admits", list}, needs
end

-- What the box says on hover (apuesta, 17 Dec 2026, Claude: in the round-4 playtests the box
-- only said that signals take levers, and a player solved Hollow Cross without knowing why).
-- What is happening now, the last failed test in a player's words (which trains, and where),
-- and the levers in use. It says what went wrong, never which signal to place.
local function update_hover(R, used)
  local box = R.box
  if not (box and box.valid) then return end
  local now
  local diode = defines.entity_status_diode
  local d = diode.yellow
  if R.state == "awake" then
    now, d = {"toc-sig.awake"}, diode.green
  elseif R.held then
    now = {"toc-sig.hover-held"}
  elseif R.run and not R.run.failed then
    now = {"toc-sig.hover-testing", R.run.done, R.run.total}
  elseif R.status and R.status[1] == "toc-sig.changed" then
    now = {"toc-sig.changed"}
  elseif not R.report then
    now = {"toc-sig.hover-idle"}
  end
  local parts = {""}
  if now then parts[#parts + 1] = now end
  if R.state ~= "awake" then
    if R.report then
      if now then parts[#parts + 1] = " " end
      parts[#parts + 1] = R.report
      d = diode.red
    end
    parts[#parts + 1] = " "
    parts[#parts + 1] = {"toc-sig.hover-levers", math.min(used, R.levers), R.levers}
    -- where each of them is (round 9 read "1 of 4" and could not find the one left): the signal
    -- holding each lever carries its number on the ground, and the hover says where it stands
    local where = {""}
    for i, e in ipairs(R.lever_list or {}) do
      if i > 6 then break end
      if e.valid then
        if #where > 1 then where[#where + 1] = "; " end
        where[#where + 1] = {"toc-sig.lever-at", i, place_words(R, e.position)}
      end
    end
    if #where > 1 then
      parts[#parts + 1] = " "
      parts[#parts + 1] = {"toc-sig.hover-lever-list", where}
    end
    local admits, needs = admits_words(R)
    if admits then
      parts[#parts + 1] = " "
      parts[#parts + 1] = admits
    end
    if needs then
      parts[#parts + 1] = " "
      parts[#parts + 1] = needs
    end
  end
  lib.set(box, "custom_status", {diode = d, label = parts})
end

local function refresh_box(R)
  for _, r in pairs(R.box_renders or {}) do undraw(r) end
  R.box_renders = {}
  local s = surface_of(R)
  if not s then return end
  local spec = SPECS[R.id]
  local bx, by = spec.box.x, spec.box.y
  local list = lever_signals(R)
  local used = #list
  R.lever_list = list
  local add = function(o) if o then R.box_renders[#R.box_renders + 1] = o end end
  if R.state ~= "awake" then
    -- the lever's number by each signal that holds one, on a number plate on a stake beside the
    -- signal (as real signals carry their lever's number), on the side away from the track
    -- (fourth pass, 19 dic 2026, Claude: bare number badges on a boulder or on the rail read as
    -- debug ids; before that the words "Lever 1" in the air). The hover says where each is.
    local face = lib.PROPS.numberplate and lib.PROPS.numberplate.face or {0, -0.48}
    for i, e in ipairs(list) do
      if i > R.levers then break end
      local icon = "virtual-signal/signal-" .. i
      if not helpers.is_valid_sprite_path(icon) then icon = "virtual-signal/signal-info" end
      local p = e.position
      local at = {p.x + 0.9, p.y + 0.3}
      for _, d in ipairs({{0, -1.1}, {0, 1.3}, {-1.1, 0.3}, {1.1, 0.3}}) do
        local q = {p.x + d[1], p.y + d[2]}
        local rails = s.count_entities_filtered{position = q, radius = 0.8,
          type = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail", "rail-signal", "rail-chain-signal"}}
        if rails == 0 then at = q break end
      end
      add(lib.prop(s, "numberplate", at))
      add(draw("draw_sprite", {sprite = icon, surface = s, target = {at[1] + face[1], at[2] + face[2]},
        x_scale = 0.3, y_scale = 0.3, render_layer = "higher-object-under"}))
    end
  end
  -- the box's name board (a Company sign). What the box is doing is its instruments: the lever
  -- frame (a lever pulled over for each signal holding one) and the box's signal lamp (dark idle,
  -- amber while a test runs, red when the last one failed, green awake); the words are on its
  -- hover (update_hover). Second pass, 19 dic 2026, Claude: "Levers in use: 4 of 4 · Waiting for
  -- the Company timetable" was a readout lettered under the box. Fourth pass: the frame, its
  -- levers and the lamp are rendered props (they were flat rectangles and dots, a GUI widget).
  lib.sign(s, {"toc-place." .. R.id}, abs(R, bx, by - 3.2))
  local fy = by - 1.45
  do
    local lamp
    if R.state == "awake" then lamp = {0.35, 0.9, 0.35, 1}
    elseif R.report then lamp = {0.95, 0.2, 0.12, 1}
    elseif R.run and not R.run.failed then lamp = {1, 0.7, 0.15, 1} end
    local lx = R.state ~= "awake" and bx + math.min(R.levers, 6) * 0.35 + 0.55 or bx + 1.6
    for _, o in pairs(lib.lamp(s, abs(R, lx, fy), lamp)) do add(o) end
  end
  if R.state ~= "awake" then
    local n = math.max(1, math.min(6, R.levers))
    add(lib.prop(s, "leverframe-" .. n, abs(R, bx, fy)))
    for i = 1, n do
      local x = bx - (n - 1) * 0.35 + (i - 1) * 0.7
      add(lib.prop(s, i <= used and "lever-pulled" or "lever-back", abs(R, x, fy), {layer = "higher-object-under"}))
    end
  end
  update_hover(R, used)
end

local function set_status(R, text, color)
  R.status, R.status_color = text, color
  refresh_box(R)
end

---------------------------------------------------------------------------
-- placing a ruin
---------------------------------------------------------------------------
function M.register(spec) SPECS[spec.id] = spec end
function M.spec(id) return SPECS[id] end

function M.place(surface, spec, origin)
  M.register(spec)
  -- Rails sit on a 2-tile grid: an odd origin would shift every rail by one
  -- tile but not the signals, spawns and solution, which then miss the track.
  if origin.x % 2 ~= 0 or origin.y % 2 ~= 0 then
    dlog(("[toc signals] %s: origin %s,%s is not even; using %s,%s"):format(spec.id, origin.x, origin.y,
      origin.x - origin.x % 2, origin.y - origin.y % 2))
    origin = {x = origin.x - origin.x % 2, y = origin.y - origin.y % 2}
  end
  local st = S()
  if st.ruins[spec.id] then return st.ruins[spec.id] end
  local R = {
    id = spec.id, surface = surface.index, ox = origin.x, oy = origin.y,
    levers = spec.levers, state = "dormant", entities = {}, company_signals = {}, renders = {},
    area = {{origin.x + spec.area[1][1], origin.y + spec.area[1][2]}, {origin.x + spec.area[2][1], origin.y + spec.area[2][2]}},
    next_run_tick = game.tick + 5 * 60, runs = 0, fails = 0,
    -- held: built but asleep, no test runs and no stuck clock until its act opens (M.release)
    held = spec.held or nil,
    layout = spec.layout,
  }
  st.ruins[spec.id] = R
  st.order[#st.order + 1] = spec.id
  local ctx = make_ctx(surface, R)
  -- flat, clear ground under the whole build (track reaches past the levers); with `dry`,
  -- only under the corridors and the signal box: the rest of the box keeps its water,
  -- trees and whatever stands there
  local function rel(b) return {{origin.x + b[1][1], origin.y + b[1][2]}, {origin.x + b[2][1], origin.y + b[2][2]}} end
  local work
  if spec.dry then
    R.dry = {}
    for _, b in ipairs(spec.dry) do R.dry[#R.dry + 1] = rel(b) end
    work = {}
    for _, a in ipairs(R.dry) do work[#work + 1] = a end
    local bx, by = spec.box.x, spec.box.y
    work[#work + 1] = rel({{bx - 3, by - 3}, {bx + 3, by + 3}})
  else
    work = {rel(spec.footprint or spec.area)}
  end
  for _, a in ipairs(work) do
    for _, e in pairs(surface.find_entities_filtered{area = a}) do
      if e.valid and e.type ~= "character" and e.type ~= "resource" then pcall(e.destroy) end
    end
    local wet = {}
    pcall(function()
      for _, t in pairs(surface.find_tiles_filtered{area = a, collision_mask = "water_tile"}) do
        wet[#wet + 1] = {name = "grass-1", position = t.position}
      end
    end)
    if #wet > 0 then pcall(surface.set_tiles, wet) end
  end
  spec.build(ctx)
  if spec.clue then spec.clue(ctx) end
  local box = ctx.make("toc-signal-box", spec.box.x, spec.box.y, nil, {force = "neutral"})
  if box then set(box, "operable", false) end
  R.box = box
  refresh_box(R)
  return R
end

---------------------------------------------------------------------------
-- ghost trains
---------------------------------------------------------------------------
local function find_rail(surface, pos)
  local rails = surface.find_entities_filtered{position = pos, radius = 1.2, type = RAIL_TYPES}
  local best, bd
  for _, r in pairs(rails) do
    local dx, dy = r.position.x - pos.x, r.position.y - pos.y
    local d = dx * dx + dy * dy
    if not bd or d < bd then best, bd = r, d end
  end
  return best
end

local function spawn_clear(R, route)
  local s = surface_of(R)
  local p = abs(R, route.spawn.x, route.spawn.y)
  local v = M.dir_vector(route.dir)
  local len = 7 * ((route.wagons or 0) + 1) + 4
  local x2, y2 = p.x - v.x * len, p.y - v.y * len
  local area = {{math.min(p.x, x2) - 2, math.min(p.y, y2) - 2}, {math.max(p.x, x2) + 2, math.max(p.y, y2) + 2}}
  return s.count_entities_filtered{area = area, name = {GHOST_LOCO, GHOST_WAGON}} == 0
end

local function build_schedule(R, route)
  local s = surface_of(R)
  local records = {}
  for _, stop in ipairs(route.path) do
    local rail = find_rail(s, abs(R, stop.x, stop.y))
    if rail then
      local rec = {rail = rail, temporary = true}
      if stop.wait then
        rec.wait_conditions = {{type = "time", ticks = stop.wait, compare_type = "and"}}
      else
        rec.wait_conditions = {{type = "time", ticks = 60 * 600, compare_type = "and"}}
      end
      records[#records + 1] = rec
    else
      dlog(("[toc signals] %s route %s: no rail at %s,%s"):format(R.id, route.name, stop.x, stop.y))
    end
  end
  return records
end

local function spawn(R, route, index, name)
  local s = surface_of(R)
  local p = abs(R, route.spawn.x, route.spawn.y)
  local v = M.dir_vector(route.dir)
  local loco = s.create_entity{name = GHOST_LOCO, position = p, direction = route.dir, force = "player",
    raise_built = false}
  if not loco then
    dlog(("[toc signals] %s: ghost locomotive failed at %s,%s"):format(R.id, p.x, p.y))
    return nil
  end
  local stock = {loco}
  for i = 1, route.wagons or 0 do
    local w = s.create_entity{name = GHOST_WAGON, position = {p.x - v.x * 7 * i, p.y - v.y * 7 * i},
      direction = route.dir, force = "player", raise_built = false}
    if w then stock[#stock + 1] = w end
  end
  for _, e in pairs(stock) do
    set(e, "operable", false)
    set(e, "minable_flag", false)
    set(e, "color", route.color or {0.55, 0.68, 0.78, 0.55})
  end
  local train = loco.train
  local records = build_schedule(R, route)
  pcall(function() train.schedule = {current = 1, records = records} end)
  set(train, "manual_mode", false)
  return {id = train.id, train = train, loco = loco, stock = stock, route = name, index = index,
    born = game.tick, wait = 0, stall = 0, done = false,
    exit = abs(R, route.path[#route.path].x, route.path[#route.path].y)}
end

local function destroy_train(T)
  undraw(T.tag)
  for _, e in pairs(T.stock or {}) do if e.valid then e.destroy() end end
end

---------------------------------------------------------------------------
-- a test run
---------------------------------------------------------------------------
local WAITING = {}
local function waiting_states()
  if next(WAITING) then return WAITING end
  for _, k in pairs({"wait_signal", "no_path", "destination_full", "path_lost"}) do
    if defines.train_state[k] then WAITING[defines.train_state[k]] = true end
  end
  return WAITING
end

local function start_run(R)
  local spec = SPECS[R.id]
  R.runs = R.runs + 1
  R.run = {start = game.tick, next = 1, trains = {}, queued = {}, spawned = 0, done = 0,
    total = #spec.timetable, run_no = R.runs}
  set_status(R, {"toc-sig.testing", 0, #spec.timetable}, {0.8, 0.85, 0.6})
end

local function clear_run(R)
  if not R.run then return end
  for _, T in pairs(R.run.trains) do destroy_train(T) end
  for _, f in pairs(R.run.fx or {}) do undraw(f) end
  R.run = nil
end

-- The trains nearest a spot (any of their stock), nearest first, up to n of them within 20 tiles.
local function trains_near(run, where, n)
  local list = {}
  for _, T in pairs(run.trains) do
    local best
    for _, e in pairs(T.stock or {}) do
      if e.valid then
        local dx, dy = e.position.x - where.x, e.position.y - where.y
        local d = dx * dx + dy * dy
        if not best or d < best then best = d end
      end
    end
    if best and best <= 400 then list[#list + 1] = {T = T, d = best} end
  end
  table.sort(list, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.T.index < b.T.index end)
  local out = {}
  for i = 1, math.min(n, #list) do out[i] = list[i].T end
  return out
end

-- The last failed test in a player's words, kept for the box's hover.
-- who: the train(s) at fault (collision: the two that met); entering: a train kept outside.
local function report(R, reason, where, who, entering)
  local place = place_words(R, where)
  local limit = R.run and R.run.fail_limit or SPECS[R.id].limit_s
  local first = who and who[1]
  local t1 = first and (first.route and first.index) and train_words(R, first) or {"toc-sig.a-train"}
  local text
  if reason == "collision" then
    local second = who and who[2]
    local t2 = second and train_words(R, second) or {"toc-sig.another-train"}
    text = {"toc-sig.report-collision", t1, t2, place}
  elseif reason == "wait" and entering then
    text = {"toc-sig.report-enter", t1, limit or 0, place}
  elseif reason == "wait" then
    text = {"toc-sig.report-wait", t1, limit or 0, place}
  elseif reason == "alone" then
    text = {"toc-sig.report-alone"}
  else
    text = {"toc-sig.report-jam", t1, place}
  end
  R.report = {"toc-sig.report", R.run and R.run.run_no or R.runs, text}
end

-- Failing: the ghosts stop, blink and fade (cleared a few seconds later).
local function fail(R, reason, where, who, entering)
  local run = R.run
  if not run or run.failed then return end
  run.failed = reason
  run.fail_tick = game.tick
  local lines = {}
  for _, T in pairs(run.trains) do
    if T.loco.valid then
      lines[#lines + 1] = ("#%d %s at %.0f,%.0f state %s speed %.2f"):format(T.index, T.route,
        T.loco.position.x - R.ox, T.loco.position.y - R.oy, tostring(T.train.valid and T.train.state), T.train.valid and T.train.speed or 0)
    end
  end
  dlog(("[toc signals] %s run %d failed: %s at %s, %d s in; trains: %s"):format(R.id, run.run_no, reason,
    where and ("%.0f,%.0f"):format(where.x - R.ox, where.y - R.oy) or "?", math.floor((game.tick - run.start) / 60),
    table.concat(lines, "; ")))
  R.fails = R.fails + 1
  if where and not who and reason == "collision" then who = trains_near(run, where, 2) end
  report(R, reason, where, who, entering)
  local s = surface_of(R)
  run.fx = run.fx or {}
  for _, T in pairs(run.trains) do
    if T.train and T.train.valid then
      set(T.train, "manual_mode", true)
      set(T.train, "speed", 0)
    end
    for _, e in pairs(T.stock) do
      if e.valid then
        run.fx[#run.fx + 1] = draw("draw_circle", {surface = s, target = e, radius = 2.2, filled = false, width = 3,
          color = {0.95, 0.25, 0.15, 0.9}, blink_interval = 15, time_to_live = PAUSE_AFTER_FAIL - 60})
      end
    end
  end
  if where then
    -- where it went wrong: the game's warning sign, blinking (it was a red "✕" drawn as a word)
    run.fx[#run.fx + 1] = draw("draw_sprite", {sprite = "utility/warning_icon", surface = s, target = where,
      x_scale = 1.2, y_scale = 1.2, blink_interval = 30, time_to_live = PAUSE_AFTER_FAIL})
  end
  local limit = SPECS[R.id].limit_s
  local key
  if reason == "wait" then key = {"toc-sig.fail-wait", run.fail_limit or limit}
  elseif reason == "jam" then key = {"toc-sig.fail-jam"}
  elseif reason == "alone" then key = {"toc-sig.fail-alone"}
  else key = {"toc-sig.fail-collision"} end
  set_status(R, key, {1, 0.45, 0.35})
  R.next_run_tick = game.tick + PAUSE_AFTER_FAIL
  R.last_fail = reason
  R.last_fail_at = where and {x = math.floor(where.x - R.ox + 0.5), y = math.floor(where.y - R.oy + 0.5)} or nil
  R.last_fail_run_s = math.floor((game.tick - run.start) / 60)
end

local function finish(R)
  local spec = SPECS[R.id]
  clear_run(R)
  R.state = "awake"
  R.awake_tick = game.tick
  R.report = nil
  -- free the Company's track: signals no longer need levers
  set_status(R, {"toc-sig.awake"}, {0.6, 0.95, 0.6})
  local ctx = make_ctx(surface_of(R), R)
  if spec.reward then pcall(spec.reward, ctx) end
  for _, e in pairs(R.dead_trains or {}) do if e.valid then e.destroy() end end
  for _, p in pairs(game.connected_players) do
    pcall(p.play_sound, {path = "utility/research_completed"})
  end
  note({"toc-sig.woke", {"toc-place." .. R.id}})
  -- a stuck hint still waiting is no longer true
  for _, h in ipairs(spec.hints or {}) do
    if storage.radio then pcall(lib.drop, h.id) end
  end
  enqueue(spec.msgs and spec.msgs.wake)
end

local function route_limit(spec, route_name)
  local r = spec.routes[route_name]
  if r and r.limit_s ~= nil then return r.limit_s end
  return spec.limit_s
end

local function step_run(R)
  local run = R.run
  local spec = SPECS[R.id]
  local t = game.tick - run.start
  if run.failed then
    if game.tick >= R.next_run_tick - 60 then clear_run(R) end
    return
  end
  if run.collided then
    fail(R, "collision", run.collided)
    return
  end
  -- queue the trains whose time has come
  while run.next <= #spec.timetable and t >= spec.timetable[run.next][1] * 60 do
    run.queued[#run.queued + 1] = {route = spec.timetable[run.next][2], since = game.tick, index = run.next}
    run.next = run.next + 1
  end
  -- spawn queued trains when their entry is clear; a train kept outside also waits
  for i = #run.queued, 1, -1 do
    local q = run.queued[i]
    local route = spec.routes[q.route]
    if spawn_clear(R, route) then
      local T = spawn(R, route, q.index, q.route)
      table.remove(run.queued, i)
      if T then
        run.trains[T.id] = T
        run.spawned = run.spawned + 1
      else
        run.done = run.done + 1 -- nothing to test with; do not hang the run
      end
    else
      local lim = route_limit(spec, q.route)
      if lim and game.tick - q.since > lim * 60 then
        run.fail_limit = lim
        fail(R, "wait", abs(R, route.spawn.x, route.spawn.y), {{index = q.index, route = q.route}}, true)
        return
      end
    end
  end
  -- follow the trains
  local W = waiting_states()
  for id, T in pairs(run.trains) do
    local train = T.train
    if not (train and train.valid and T.loco.valid) then
      run.trains[id] = nil
    else
      local pos = T.loco.position
      local dx, dy = pos.x - T.exit.x, pos.y - T.exit.y
      if dx * dx + dy * dy < 64 then
        destroy_train(T)
        run.trains[id] = nil
        run.done = run.done + 1
        set_status(R, {"toc-sig.testing", run.done, run.total}, {0.8, 0.85, 0.6})
      else
        local st = train.state
        if W[st] then
          T.wait = T.wait + POLL
        else
          T.wait = 0
        end
        local lim = route_limit(spec, T.route)
        if lim and T.wait > lim * 60 then
          run.fail_limit = lim
          fail(R, "wait", pos, {T})
          return
        end
        if spec.jam_s and T.wait > spec.jam_s * 60 then
          fail(R, "jam", pos, {T})
          return
        end
        -- physically blocked while it has a path: it ran into something
        if st == defines.train_state.on_the_path and math.abs(train.speed) < 0.001 and game.tick - T.born > 120 then
          T.stall = T.stall + POLL
          if T.stall > STALL_TICKS then
            local others = trains_near(run, pos, 3)
            local who = {T}
            for _, o in ipairs(others) do if o ~= T and #who < 2 then who[#who + 1] = o end end
            fail(R, "collision", pos, who)
            return
          end
        else
          T.stall = 0
        end
      end
    end
  end
  -- a line that must have its trains pass (Halfway Loop, since 0.11.3): count each eastbound and
  -- westbound pair that went by each other where the track is double (round 9 took every middle
  -- signal away, and the line ran one train at a time with the end signals as the token)
  local mp = spec.must_pass
  if mp then
    run.passes = run.passes or 0
    run.side = run.side or {}
    run.counted = run.counted or {}
    for _, A in pairs(run.trains) do
      if A.route == mp.a and A.loco.valid then
        for _, B in pairs(run.trains) do
          if B.route == mp.b and B.loco.valid then
            local k = A.index .. "/" .. B.index
            local ax, bx = A.loco.position.x - R.ox, B.loco.position.x - R.ox
            local side = ax < bx
            local prev = run.side[k]
            if prev ~= nil and prev ~= side and not run.counted[k] then
              local mid = (ax + bx) / 2
              if mid >= mp.x1 and mid <= mp.x2 then
                run.passes = run.passes + 1
                run.counted[k] = true
              end
            end
            run.side[k] = side
          end
        end
      end
    end
  end
  if run.next > #spec.timetable and #run.queued == 0 and next(run.trains) == nil then
    if mp and run.passes < mp.count then
      dlog(("[toc signals] %s run %d: %d passes in the loop, %d needed"):format(R.id, run.run_no, run.passes, mp.count))
      fail(R, "alone")
      return
    end
    finish(R)
  end
end

---------------------------------------------------------------------------
-- events the host forwards
---------------------------------------------------------------------------
function M.on_tick()
  local st = storage.sig
  if not st then return end
  for _, id in ipairs(st.order) do
    local R = st.ruins[id]
    if R and R.state ~= "awake" and SPECS[id] and not R.held then
      if R.run and not (st.always_run or players_near(R, FAR)) then
        -- everyone has walked away: the test stops quietly and starts again when someone is back
        clear_run(R)
        R.next_run_tick = game.tick + PAUSE_AFTER_CHANGE
        set_status(R, {"toc-sig.idle"})
      elseif R.run then
        step_run(R)
      elseif game.tick >= R.next_run_tick and (st.always_run or players_near(R, NEAR)) then
        start_run(R)
      end
    end
  end
end
M.POLL = POLL

-- Hints: once a player has been near a dormant ruin for 20 minutes.
function M.on_second()
  local st = storage.sig
  if not st then return end
  for _, id in ipairs(st.order) do
    local R = st.ruins[id]
    local spec = SPECS[id]
    if R and spec and R.state ~= "awake" and not R.held then
      if not R.found and players_near(R, 60) then R.found = game.tick end
      if R.found and spec.msgs and spec.msgs.hint20 and game.tick - R.found >= 20 * 3600 then
        enqueue(spec.msgs.hint20)
      end
      -- stuck hints: their clock starts when the player finds the ruin, or for a ruin not found
      -- yet, when the ruin before it (hints_after) woke; and it only runs once the player can
      -- solve it, with `hints_tech` researched (apuesta, 18 Dec 2026, Claude: the common rule of
      -- docs/acto3.md, "researching is not being stuck")
      if spec.hints then
        local since = R.found
        local P = spec.hints_after and st.ruins[spec.hints_after]
        if not since and P and P.state == "awake" then since = P.awake_tick end
        if spec.hints_tech and not R.solvable_tick then
          local ok, done = pcall(function() return game.forces["player"].technologies[spec.hints_tech].researched end)
          if ok and done then R.solvable_tick = game.tick end
        end
        if spec.hints_tech then since = since and R.solvable_tick and math.max(since, R.solvable_tick) or nil end
        if since then
          for _, h in ipairs(spec.hints) do
            if game.tick - since >= h.min * 3600 then enqueue(h.id) end
          end
        end
      end
    end
  end
end

local function is_signal(e) return e and e.valid and (e.type == "rail-signal" or e.type == "rail-chain-signal") end

-- A signal built inside a dormant ruin needs a free lever.
function M.on_built(event)
  local e = event.entity or event.destination
  if not is_signal(e) then return end
  local R = ruin_at(e.surface, e.position)
  if not R or R.state == "awake" then return end
  if count_signals(R) > R.levers then
    local player = event.player_index and game.get_player(event.player_index)
    local pos, surface, item = e.position, e.surface, e.name
    e.destroy()
    if player then
      if player.can_insert({name = item, count = 1}) then player.insert({name = item, count = 1})
      else surface.spill_item_stack{position = pos, stack = {name = item, count = 1}} end
      pcall(player.create_local_flying_text, {text = {"toc-sig.no-lever", R.levers}, position = pos})
    else
      surface.spill_item_stack{position = pos, stack = {name = item, count = 1}}
    end
    return
  end
  M.changed(R)
end

function M.on_removed(event)
  local e = event.entity
  if not is_signal(e) then return end
  local R = ruin_at(e.surface, e.position)
  if R and R.state ~= "awake" then
    -- counted after the event, when the signal is really gone
    R.recount = true
    M.changed(R)
  end
end

function M.on_rotated(event)
  local e = event.entity
  if not is_signal(e) then return end
  local R = ruin_at(e.surface, e.position)
  if R and R.state ~= "awake" then M.changed(R) end
end

-- Signals changed: stop the current test and run a fresh one soon.
function M.changed(R)
  clear_run(R)
  R.next_run_tick = game.tick + PAUSE_AFTER_CHANGE
  set_status(R, {"toc-sig.changed"}, {0.9, 0.85, 0.55})
end

-- After removals the count must be read a tick later.
function M.on_later()
  local st = storage.sig
  if not st then return end
  for _, R in pairs(st.ruins) do
    if R.recount then R.recount = nil; refresh_box(R) end
  end
end

-- A ghost train collided (impact damage on ghost stock): undo the damage, fail.
function M.on_damaged(event)
  local e = event.entity
  if not (e and e.valid) then return end
  if e.name ~= GHOST_LOCO and e.name ~= GHOST_WAGON then return end
  pcall(function() e.health = e.max_health end)
  -- Do not touch the trains here: this event fires from inside the train
  -- update, and stopping a train there crashes the game (seen in 2.1.25).
  -- step_run fails the run on its next poll.
  local R = ruin_at(e.surface, e.position)
  if R and R.run and not R.run.failed and not R.run.collided then
    R.run.collided = {x = e.position.x, y = e.position.y}
  end
end

-- Nobody drives a ghost train.
function M.on_driving(event)
  local player = game.get_player(event.player_index)
  local v = event.entity
  if player and v and v.valid and (v.name == GHOST_LOCO or v.name == GHOST_WAGON) then
    set(player, "driving", false)
  end
end

function M.events()
  return {
    built = {defines.events.on_built_entity, defines.events.on_robot_built_entity,
      defines.events.script_raised_built, defines.events.script_raised_revive},
    removed = {defines.events.on_player_mined_entity, defines.events.on_robot_mined_entity,
      defines.events.on_entity_died, defines.events.script_raised_destroy},
  }
end

---------------------------------------------------------------------------
-- testing helpers
---------------------------------------------------------------------------
function M.status_line(R)
  local run = R.run
  return {"toc-sig.status", {"toc-place." .. R.id}, {"toc-state." .. (R.state == "awake" and "awake" or "dormant")},
    count_signals(R), R.levers, R.runs, R.fails, run and run.done or 0, run and run.total or 0}
end

function M.force_wake(id)
  local R = S().ruins[id]
  if R and R.state ~= "awake" then finish(R) end
end

function M.ruins() return S().ruins, S().order end

-- A ruin built asleep (spec.held: Halfway Loop until act III opens) starts its tests and its
-- stuck clock. Returns true if it was held.
function M.release(id)
  local R = S().ruins[id]
  if not (R and R.held) then return false end
  R.held = nil
  R.next_run_tick = game.tick + 5 * 60
  refresh_box(R)
  return true
end
function M.count_signals(R) return count_signals(R) end

-- Every box drawn again (older saves, 0.14.5: the name board becomes a sign, the lever tags icons).
function M.refresh_all()
  for _, R in pairs(S().ruins or {}) do
    if type(R) == "table" and R.box then pcall(refresh_box, R) end
    -- a dead train from before the fourth pass: rust, not the ghosts' see-through tint
    if type(R) == "table" and R.dead_trains then M.rust(R.dead_trains) end
  end
end

-- A ruin built by an older version: its spec lays what that build is missing (spec.migrate),
-- once (on_configuration_changed; v0.14.9: Hollow Cross on the ground without Space Age).
function M.migrate()
  for id, R in pairs(S().ruins or {}) do
    local spec = SPECS[id]
    local surface = type(R) == "table" and surface_of(R)
    if spec and spec.migrate and surface then
      spec.migrate(make_ctx(surface, R))
      pcall(refresh_box, R)
    end
  end
  M.adopt()
end

-- Each ruin's spec as the ruin was built (spec.use(R.layout): Hollow Cross keeps its ground track
-- in a game loaded with Space Age). Only code tables change, never storage: on_load and after
-- M.migrate, the same on every machine.
function M.adopt()
  local st = storage.sig -- read only: on_load may not write storage
  for id, R in pairs(st and st.ruins or {}) do
    local spec = SPECS[id]
    if spec and spec.use and type(R) == "table" and R.layout then spec.use(R.layout) end
  end
end

-- Testing: do what a player would do (spec.solution: signals to take away and
-- to place, relative to the origin), then restart the test.
function M.apply_solution(id)
  local R = S().ruins[id]
  local spec = SPECS[id]
  if not (R and spec and spec.solution) then return false end
  local s = surface_of(R)
  for _, r in pairs(spec.solution.remove or {}) do
    for _, e in pairs(s.find_entities_filtered{position = abs(R, r.x, r.y), radius = 0.6, type = SIGNAL_TYPES}) do
      e.destroy()
    end
  end
  local placed = 0
  for _, a in pairs(spec.solution.add or {}) do
    local e = s.create_entity{name = a.name, position = abs(R, a.x, a.y), direction = a.dir, force = "player"}
    if e and geo.attached(e) then placed = placed + 1 end
  end
  M.changed(R)
  R.next_run_tick = game.tick + 60
  return placed == #(spec.solution.add or {})
end

return M
