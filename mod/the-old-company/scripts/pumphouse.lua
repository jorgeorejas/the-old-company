-- Act I ruin: the Ermita Pumphouse. The old shaft is flooded. Gap = the drainage pump,
-- and its engine burns washed coal only, so the washery comes first.
-- Wakes when the shaft is drained; the coal seam underneath opens.
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")
local DIR = lib.DIR

local P = {}
local PR = lib.find_ruin("pumphouse")
P.ID, P.RUIN = "pumphouse", PR

local SHAFT = {x = PR.x - 6.5, y = PR.y + 0.5}
local GAP = {x = PR.x - 4, y = PR.y + 0.5}      -- 1x2 pump lying east-west
local SEAM = {name = "coal", x = PR.x + 18, y = PR.y, radius = 9, amount = 120000}

-- A tank cannot stand on water: if the coast reaches the shaft's footprint, the
-- ground there is made solid first.
local function make_dry(surface)
  local tiles = {}
  for _, b in pairs(mapgen.KEEP_DRY) do
    for x = b.left_top.x, b.right_bottom.x - 1 do
      for y = b.left_top.y, b.right_bottom.y - 1 do
        local t = surface.get_tile(x, y)
        if t and t.valid and mapgen.is_water(t.name) then
          tiles[#tiles + 1] = {name = "stone-path", position = {x, y}}
        end
      end
    end
  end
  if #tiles > 0 then surface.set_tiles(tiles, true, true, true) end
end

local ENGINE = {x = PR.x + 0.5, y = PR.y - 6.5}

function P.make_shaft(surface)
  make_dry(surface)
  local shaft = lib.make(surface, "toc-flooded-shaft", SHAFT)
  if shaft then
    pcall(shaft.insert_fluid, {name = "water", amount = 25000})
  else
    log("[the-old-company] pumphouse: could not place the flooded shaft")
  end
  return shaft
end

-- Saves made before v0.5.7 may have no shaft or engine (they failed on the water).
function P.repair(surface)
  local R = lib.ruin(P.ID)
  if R.state ~= "dormant" and R.state ~= "stirring" then return end
  if R.shaft and R.shaft.valid and R.engine and R.engine.valid then return end
  if R.repair_tick and game.tick - R.repair_tick < 3600 then return end
  R.repair_tick = game.tick
  R.entities, R.feed = R.entities or {}, R.feed or {}
  if not (R.shaft and R.shaft.valid) then
    R.shaft = P.make_shaft(surface)
    if R.shaft then
      lib.sleep(R.shaft)
      R.entities[#R.entities + 1] = R.shaft
    end
  end
  if not (R.engine and R.engine.valid) then
    make_dry(surface)
    R.engine = lib.make(surface, "steam-engine", ENGINE, DIR.north)
    if R.engine then
      R.entities[#R.entities + 1] = R.engine
      R.feed[#R.feed + 1] = R.engine
      if R.state == "stirring" then lib.stir(R.engine) else lib.sleep(R.engine) end
    end
  end
end

-- What each piece says on hover (lib.hover_note): what goes in and what comes out,
-- never the missing piece. Also on older saves (control.lua).
function P.notes(surface)
  local R = lib.ruin(P.ID)
  if R.state == "awake" then return end
  local x0, y0 = PR.x, PR.y
  lib.hover_note_at(surface, SHAFT, "shaft", "toc-flooded-shaft")
  for x = x0 - 2.5, x0 + 3.5 do lib.hover_note_at(surface, {x = x, y = y0 + 0.5}, "drain-pipe", "pipe") end
  lib.hover_note_at(surface, {x = x0 + 0.5, y = y0 - 3}, "pumphouse-boiler", "toc-company-boiler")
  lib.hover_note_at(surface, ENGINE, "pumphouse-engine", "steam-engine")
  lib.hover_note_at(surface, {x = x0 - 1.5, y = y0 - 3.5}, "bunker-inserter", "burner-inserter")
  lib.gap_marker(surface, R, "toc-gap-2x1", GAP)
end

function P.build(surface)
  local R = lib.ruin(P.ID)
  local box = lib.ruin_box(PR, 3)
  lib.clear_floor(surface, box)
  local all, feed = {}, {}
  local function add(e, is_feed)
    if not e then return end
    all[#all + 1] = e
    if is_feed then feed[#feed + 1] = e end
    return e
  end
  local make = lib.make
  local x0, y0 = PR.x, PR.y

  R.shaft = add(P.make_shaft(surface))
  -- Drain line from the gap to the outfall.
  for x = x0 - 2.5, x0 + 3.5 do add(make(surface, "pipe", {x, y0 + 0.5})) end
  lib.water_main(surface, {x0 + 4.5, y0 + 0.5}, "toc-outfall", "at-most", 0)
  -- Boiler (washed coal only), its bunker and inserter, steam engine, water.
  R.boiler = add(make(surface, "toc-company-boiler", {x0 + 0.5, y0 - 3}, DIR.north), true)
  make_dry(surface)
  R.engine = add(make(surface, "steam-engine", ENGINE, DIR.north), true)
  lib.water_main(surface, {x0 + 2.5, y0 - 3.5}); lib.water_main(surface, {x0 + 2.5, y0 - 2.5})
  R.bunker = add(make(surface, "toc-coal-bunker", {x0 - 2.5, y0 - 3.5}))
  if R.bunker then
    pcall(function()
      local inv = R.bunker.get_inventory(defines.inventory.chest)
      for i = 1, #inv do
        if not pcall(inv.set_filter, i, "toc-washed-coal") then pcall(inv.set_filter, i, {name = "toc-washed-coal"}) end
      end
    end)
  end
  add(lib.make_inserter(surface, {x = x0 - 1.5, y = y0 - 3.5}, {x = x0 - 2.5, y = y0 - 3.5}, {x = x0 - 0.5, y = y0 - 3.5}), true)
  local poles = {
    add(make(surface, "small-electric-pole", {x0 + 2.5, y0 - 6.5})),
    add(make(surface, "small-electric-pole", {x0 + 2.5, y0 - 0.5})),
    add(make(surface, "small-electric-pole", {x0 - 2.5, y0 + 2.5})),
  }
  for i = 1, #poles - 1 do lib.connect_poles(poles[i], poles[i + 1]) end

  P.notes(surface)
  for _, e in pairs(all) do lib.sleep(e) end
  -- The bunker can be filled while the ruin sleeps.
  if R.bunker then
    lib.set(R.bunker, "disabled_by_script", false)
    lib.set(R.bunker, "operable", true)
    lib.set(R.bunker, "custom_status", nil)
  end
  R.entities, R.feed, R.state = all, feed, "dormant"
  R.overlay = lib.dim(surface, box)
  R.gap_mark = lib.draw("draw_rectangle", {surface = surface, filled = false, width = 2, color = {0.75, 0.75, 0.75, 0.5},
    left_top = {GAP.x - 1, GAP.y - 0.5}, right_bottom = {GAP.x + 1, GAP.y + 0.5}, draw_on_ground = true})
  lib.label(surface, {"toc-place." .. PR.id}, {PR.x, PR.y - PR.h / 2 - 1.5}, 2.5)
end

function P.on_built(e)
  if e.type ~= "pump" then return end
  local R = lib.ruin(P.ID)
  if R.state ~= "dormant" or e.surface.name ~= lib.SURFACE then return end
  -- A pump counts if it touches the shaft (any orientation, either side of it)
  -- or sits within a tile of the marked gap.
  local touches = false
  pcall(function()
    for _, group in pairs(e.neighbours or {}) do
      for _, n in pairs(type(group) == "table" and group or {group}) do
        if n == R.shaft then touches = true end
      end
    end
  end)
  local near = math.abs(e.position.x - GAP.x) <= 1.6 and math.abs(e.position.y - GAP.y) <= 1.6
  if not (touches or near) then return end
  R.pump, R.state = e, "stirring"
  for _, f in pairs(R.feed) do if f.valid then lib.stir(f) end end
  pcall(script.register_on_object_destroyed, e)
end

function P.on_destroyed()
  local R = lib.ruin(P.ID)
  if R.state == "stirring" and not (R.pump and R.pump.valid) then
    for _, f in pairs(R.feed) do if f.valid then lib.sleep(f) end end
    R.state, R.pump = "dormant", nil
  end
end

local function water_left(R)
  -- No shaft is not an empty shaft: never wake on a missing tank.
  if not (R.shaft and R.shaft.valid) then return math.huge end
  local ok, n = pcall(R.shaft.get_fluid_count, "water")
  if ok and n then return n end
  ok, n = pcall(function() local fb = R.shaft.fluidbox[1]; return fb and fb.amount or 0 end)
  return ok and n or 0
end

local function wake()
  local R = lib.ruin(P.ID)
  lib.wake_all(R)
  local surface = lib.surface()
  for _, e in pairs(surface.find_entities_filtered{area = {{SEAM.x - SEAM.radius - 1, SEAM.y - SEAM.radius - 1},
    {SEAM.x + SEAM.radius + 1, SEAM.y + SEAM.radius + 1}}, type = {"tree", "simple-entity"}}) do
    if e.valid then e.destroy() end
  end
  mapgen.place_ore(surface, SEAM, nil, nil)
  lib.label(surface, {"toc-place.seam"}, {SEAM.x, SEAM.y - SEAM.radius - 2}, 1.8)
  lib.enqueue("xP")
end

function P.tick()
  local R = lib.ruin(P.ID)
  if (R.state == "dormant" or R.state == "stirring")
    and not (R.shaft and R.shaft.valid and R.engine and R.engine.valid) then
    P.repair(lib.surface())
  end
  lib.watch(P.ID, {x = PR.x, y = PR.y}, nil, "xP1", "xP2", {"washery"})
  -- Steel processing, the first of the long research towards the missing piece, once the
  -- pumphouse is on the map: Morwen marks it (apuesta, 17 Dec 2026: an hour of research
  -- went by with nothing from the Valley)
  if R.state ~= "awake" and storage.revealed and storage.revealed[P.ID] then
    local t = game.forces["player"].technologies["steel-processing"]
    if t and t.researched then lib.enqueue("xPs") end
    local e = game.forces["player"].technologies["engine"]
    if e and e.researched then lib.enqueue("xPe") end
  end
  if R.state ~= "stirring" then return end
  if not (R.pump and R.pump.valid) then P.on_destroyed(); return end
  if water_left(R) < 500 then wake() end
end

function P.upkeep()
  lib.refuel(lib.ruin(P.ID).entities)
end

function P.status()
  local R = lib.ruin(P.ID)
  local w = water_left(R)
  return {"toc-msg.status-pumphouse", {"toc-state." .. R.state}, w == math.huge and 0 or math.floor(w)}
end

P.force_wake = wake
return P
