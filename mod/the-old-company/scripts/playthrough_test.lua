-- Playthrough of acts I and II, the way into act III, its oil and its ore staithe, act IV's furnace and its decision, with a real player, for `factorio --test-scenario
-- the-old-company-tests/playthrough` (headless; tools/factorio/e2e_playthrough.py runs it).
-- Only loaded in that scenario, which runs the real game: no debug kit, 10-minute radio gaps.
--
-- The driver plays only as a player can: it moves the character, builds from the cursor
-- (player.build_from_cursor, so on_built_entity fires as for a hand build), moves items by hand
-- into entities that are operable and within reach, connects a wire, and clicks the works button.
-- It never wakes a ruin, edits the mod's storage, grants a technology or feeds a village by command.
-- It reads storage only to find entities and to watch the state, as a player watches the screen.
-- The one shortcut: ore, stone and coal appear in the inventory as if mined by hand (counted); in
-- act IV, petroleum gas in the furnace's tank as if brought by fluid wagon (counted, data.gas), and
-- the furnace ledger's open event handed to the mod's handler (no entity window opens for this
-- headless player, so the game never raises on_gui_opened). In orbit (0.13.1): the Company drawing's
-- pieces (170 foundation, 12 solar panels, 4 gun turrets) appear as if made below and sent up by
-- the pad's rocket (counted, data.drawing), and the hub's schedule is set as its window sets it.
-- In the epilogue (0.13.0): the red,
-- green and blue science packs for Rocket fuel's research appear as if made in the player's own
-- lines (counted, data.packs; the labs still research them), and the console's /toc-board handed
-- to the mod's handler as the console hands it (a headless test player types no commands).
-- Plates, steel and bricks are smelted in the player's furnaces; everything else is handcrafted
-- with the recipes the force has, after real research in labs on a steam engine the player built;
-- washed coal comes out of the player's own washery.
-- Log lines are for the test runner: plain English, not locale.
local M = {}
local G = require("scripts.guide")
local LA2 = require("layout-act2")
local LAYOUT_RUIN = require("scripts.lib").find_ruin
local lib = require("scripts.lib")
local L3 = require("layout-act3")
local L4 = require("layout-act4")
local GOALS = require("scripts.goals")
local ACT4 = require("scripts.act4.init")
local LE = require("layout-epilogue")
local EPI = require("scripts.epilogue.init")
local VIL = require("scripts.act2.village")

local api
local results = {}
local steps = {}
local cur = 1
local wait_until = 0
local t_step = 0
local data = {}
-- 0.14.0 (slice 15): the whole arc in one game, once for each ending. The scenario picks it
-- ("playthrough": "Finish the work"; "playthrough-villages": "Give it to the villages"); the steps
-- of one ending only are marked with only() and dropped from the other's run in M.start.
local ENDING = "finish"
local ONLY = {}
local function only(ending, fn) ONLY[fn] = ending return fn end
-- or a run of steps: from_only(ending), the steps, end_only (markers, not steps: tables, because
-- Lua 5.2 may hand out one cached closure for two identical function expressions)
local function from_only(ending) return {from = ending} end
local end_only = {from = "end"}
-- a radio id of the ending's ("e1" -> "e1f" or "e1v")
local function T(id) return id .. (ENDING == "villages" and "v" or "f") end

local function rec(name, ok, detail)
  results[#results + 1] = {name = name, ok = ok and true or false, detail = detail or "", tick = game.tick}
  log(string.format("TOC-PLAY %s %s %s", ok and "PASS" or "FAIL", name, detail or ""))
end

local function player() return game.get_player(1) end
local function surface() return game.surfaces[api.surface] end
local function R(id) return storage.ruins and storage.ruins[id] or {} end
local function inv() return player().get_main_inventory() end

local function finish()
  local passed = true
  for _, r in pairs(results) do passed = passed and r.ok end
  helpers.write_file("toc-test/playthrough.json", helpers.table_to_json({passed = passed, tick = game.tick,
    results = results}), false)
  log("TOC-PLAY DONE " .. (passed and "passed" or "failed"))
  pcall(function() script.finish_test(passed) end)
end

-- "Walk" next to a spot: the pathfinder audit (e2e_progress) shows every leg is walkable.
local function go(x, y)
  local p = player()
  local pos = surface().find_non_colliding_position("character", {x, y}, 12, 0.5) or {x, y}
  p.teleport(pos, surface())
end

-- Build from the cursor, as a hand build.
local function build(name, x, y, dir)
  local p = player()
  if inv().get_item_count(name) < 1 then return nil, "no " .. name .. " in the inventory" end
  p.clear_cursor()
  inv().remove{name = name, count = 1}
  p.cursor_stack.set_stack{name = name, count = 1}
  local spec = {position = {x, y}, direction = dir or defines.direction.north}
  if not p.can_build_from_cursor(spec) then
    p.clear_cursor()
    return nil, "cannot build " .. name .. " at " .. x .. "," .. y
  end
  p.build_from_cursor(spec)
  p.clear_cursor()
  local e = surface().find_entities_filtered{name = name, position = {x, y}, radius = 1.5}[1]
  return e, e and "built" or "build did nothing"
end

-- Move items by hand into an entity: only if it opens for the player and is within reach.
local function hand(e, item, count, inv_id)
  local p = player()
  if not (e and e.valid) then return 0, "no entity" end
  if not e.operable then return 0, e.name .. " does not open" end
  if not p.can_reach_entity(e) then return 0, e.name .. " out of reach" end
  local have = inv().get_item_count(item)
  local n = math.min(count, have)
  if n <= 0 then return 0, "no " .. item end
  local target = inv_id and e.get_inventory(inv_id) or e
  local got = target.insert{name = item, count = n}
  if got > 0 then inv().remove{name = item, count = got} end
  return got, "moved " .. got .. " " .. item .. " into " .. e.name
end

local function take(e, item, count, inv_id)
  local p = player()
  if not (e and e.valid and e.operable and p.can_reach_entity(e)) then return 0 end
  local src = inv_id and e.get_inventory(inv_id) or e.get_output_inventory()
  local n = math.min(count, src.get_item_count(item))
  if n <= 0 then return 0 end
  local got = inv().insert{name = item, count = n}
  if got > 0 then src.remove{name = item, count = got} end
  return got
end

-- A step that waits: returns true when cond() holds, records failure after limit seconds.
local function until_(name, cond, limit_s, detail)
  return function()
    if t_step == 0 then t_step = game.tick end
    if cond() then
      rec(name, true, string.format("%s (%d s of game time)", detail and detail() or "", (game.tick - t_step) / 60))
      t_step = 0
      return true
    end
    if game.tick - t_step > limit_s * 60 then
      rec(name, false, string.format("not after %d s; %s", limit_s, detail and detail() or ""))
      t_step = 0
      return "stop"
    end
  end
end

local function revealed(place)
  return until_("radio or start guide points the player to the " .. place, function() return storage.revealed and storage.revealed[place] end,
    45 * 60, function()
      local ids = {} for _, l in ipairs(storage.radio.log) do ids[#ids + 1] = l.id end
      return "heard " .. table.concat(ids, ",")
    end)
end

local function state(id) return function() return R(id).state end end
local function awake(id) return function() return R(id).state == "awake" end end

-- What the player mines by hand: ore, stone and coal (counted in data.mined). Everything else is
-- smelted in the player's furnaces, handcrafted with the force's recipes or researched in labs.
local RAW = {["iron-ore"] = true, ["copper-ore"] = true, stone = true, coal = true}
data.mined = {}
local function mine(item, n)
  assert(RAW[item], item .. " is not mined by hand")
  local got = n > 0 and inv().insert{name = item, count = n} or 0
  data.mined[item] = (data.mined[item] or 0) + got
  return got
end
local function have(item) return inv().get_item_count(item) end

-- the base: furnaces, power and labs near the capsule
local BASE = {x = -880, y = -330}
local DIR4 = {defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west}

local function place_near(name, cx, cy, r, ok)
  local s, p = surface(), player()
  for d = 0, r do
    for dx = -d, d do
      for dy = -d, d do
        if math.max(math.abs(dx), math.abs(dy)) == d then
          for _, dir in ipairs(DIR4) do
            local pos = {cx + dx, cy + dy}
            if s.can_place_entity{name = name, position = pos, direction = dir, force = "player",
                build_check_type = defines.build_check_type.manual} then
              -- stand a few tiles off, within reach but never on the spot
              for _, o in ipairs({{0, 5}, {5, 0}, {0, -5}, {-5, 0}, {4, 4}, {-4, -4}}) do
                local q = s.find_non_colliding_position("character", {pos[1] + o[1], pos[2] + o[2]}, 2, 0.5)
                if q and math.max(math.abs(q.x - pos[1]), math.abs(q.y - pos[2])) >= 3 then p.teleport(q) break end
              end
              local e = build(name, pos[1], pos[2], dir)
              if e and e.valid and e.name == name then
                if not ok or ok(e) then return e end
                p.mine_entity(e, true)
              end
            end
          end
        end
      end
    end
  end
end

local function owners(fb, i)
  local out = {}
  pcall(function() for _, c in pairs(fb.get_connections(i)) do out[#out + 1] = c.owner end end)
  return out
end
local function linked(e, i, other)
  local ok, fb = pcall(function() return e.fluidbox end)
  if not ok then log("TOC-PLAY note no fluidbox on " .. tostring(e.valid and e.name) .. " " .. tostring(e.valid and e.type)) return false end
  for _, o in pairs(owners(fb, i)) do if o == other then return true end end
  return false
end

-- wait-steps -------------------------------------------------------------
local function step_smelt(input, output, target, label)
  return function()
    if t_step == 0 then t_step = game.tick end
    if game.tick % 60 ~= 0 then return end
    for _, f in pairs(data.furnaces) do
      local res = f.get_output_inventory()
      for _, it in pairs(res.get_contents()) do
        local got = inv().insert{name = it.name, count = it.count}
        if got > 0 then res.remove{name = it.name, count = got} end
      end
    end
    if have(output) >= target then
      rec("smelt " .. (label or output), true, string.format("%d %s (%d s of game time)", have(output), output, (game.tick - t_step) / 60))
      return true
    end
    if game.tick - t_step > 3 * 3600 * 60 then rec("smelt " .. output, false, have(output) .. "/" .. target) return "stop" end
    go(BASE.x, BASE.y)
    for _, f in pairs(data.furnaces) do
      local fuel = f.get_fuel_inventory()
      if fuel.get_item_count("coal") < 5 then
        if have("coal") < 10 then mine("coal", 100) end
        hand(f, "coal", 10, defines.inventory.fuel)
      end
      local src = f.get_inventory(defines.inventory.crafter_input)
      if src.is_empty() then
        if RAW[input] and have(input) < 20 then mine(input, 200) end
        if have(input) > 0 then hand(f, input, 20, defines.inventory.crafter_input) end
      end
    end
  end
end

local function step_craft(recipe, n)
  return function()
    local p = player()
    local item = (prototypes.recipe[recipe].products[1] or {}).name
    if not data.crafting then
      local r = p.force.recipes[recipe]
      if not (r and r.enabled) then rec("craft " .. n .. " " .. recipe, false, "recipe locked") return "stop" end
      data.craft_target = have(item) + n
      local ok, started = pcall(p.begin_crafting, {count = n, recipe = recipe, silent = true})
      if not ok or started < n then
        rec("craft " .. n .. " " .. recipe, false, "started " .. tostring(started) .. " " .. tostring(ok and "" or started))
        return "stop"
      end
      data.crafting = game.tick
      log("TOC-PLAY note craft start " .. recipe .. " x" .. n .. " started " .. started .. " have " .. have(item) .. " target " .. data.craft_target)
      return
    end
    if p.crafting_queue_size == 0 then
      local ok = have(item) >= data.craft_target
      local c = {} for _, it in pairs(inv().get_contents()) do c[#c + 1] = it.name .. "=" .. it.count end
      rec("craft " .. n .. " " .. recipe, ok, string.format("%d in hand, target %d (%d s of game time)%s", have(item), data.craft_target,
        (game.tick - data.crafting) / 60, ok and "" or (" free slots " .. inv().count_empty_stacks() .. " inv " .. table.concat(c, ","))))
      data.crafting = nil
      return ok and true or "stop"
    end
  end
end

local function feed_power()
  if data.boiler and data.boiler.valid and data.boiler.get_fuel_inventory().get_item_count("coal") < 20 then
    if have("coal") < 50 then mine("coal", 100) end
    hand(data.boiler, "coal", 50, defines.inventory.fuel)
  end
end

local function step_research(tech)
  return function()
    local f = player().force
    local t = f.technologies[tech]
    if t.researched then
      if tech == "automation" and not data.power_seen then
        rec("start guide: the power step counts an engine once it makes power", false, "never saw an engine making power")
      end
      rec("research " .. tech, true, string.format("(%d s of game time)", data.research and (game.tick - data.research) / 60 or 0))
      data.research = nil
      return true
    end
    if not data.research then
      if not t.enabled then rec("research " .. tech, false, "not available") return "stop" end
      local n = t.research_unit_count
      for _, ing in pairs(t.research_unit_ingredients) do
        if have(ing.name) < n * ing.amount then
          data.research_needs = {ing.name, n * ing.amount - have(ing.name)}
          return -- the caller's craft steps run first (see research())
        end
      end
      f.cancel_current_research()
      f.add_research(t)
      data.research = game.tick
      log("TOC-PLAY note research start " .. tech .. " current " .. tostring(f.current_research and f.current_research.name))
    end
    if game.tick % 120 ~= 0 then return end
    go(data.labs[1].position.x, data.labs[1].position.y + 3)
    feed_power()
    for _, l in pairs(data.labs) do
      for _, ing in pairs(t.research_unit_ingredients) do
        local li = l.get_inventory(defines.inventory.lab_input)
        if li.get_item_count(ing.name) < 5 then
          go(l.position.x, l.position.y + 2)
          hand(l, ing.name, 20, defines.inventory.lab_input)
        end
      end
    end
    if tech == "automation" and not data.power_seen and G.engine_running() then
      data.power_seen = true
      rec("start guide: the power step counts an engine once it makes power", true, "labs researching on it")
    end
    if game.tick - data.research > 2 * 3600 * 60 then rec("research " .. tech, false, "progress " .. f.research_progress) return "stop" end
  end
end

-- research a technology: craft exactly the packs it needs, then run the labs
local function research(tech)
  local list = {}
  local t = prototypes.technology[tech]
  for _, ing in pairs(t.research_unit_ingredients) do
    list[#list + 1] = function()
      if not data.sub then
        local need = t.research_unit_count * ing.amount - have(ing.name)
        if need <= 0 then return true end
        data.sub = step_craft(ing.name, need)
      end
      local r = data.sub()
      if r then data.sub = nil end
      return r
    end
  end
  list[#list + 1] = step_research(tech)
  return list
end

-- a step built when it starts (its numbers read the inventory then), rebuilt each time it runs
local function lazy(make)
  local f
  return function()
    f = f or make()
    local r = f()
    if r then f = nil end
    return r
  end
end

local BOOT = {}
local function add(...) for _, f in ipairs({...}) do BOOT[#BOOT + 1] = f end end
local function addl(l) for _, f in ipairs(l) do BOOT[#BOOT + 1] = f end end

local function guide_step()
  return (G.current())
end

-- the start guide: its window and the arrow to the washery are up before the player does anything
add(until_("start guide shows step 1 with an arrow to the washery", function()
  local f = player().gui.screen.toc_guide
  local P = storage.guide and storage.guide.players[1]
  return f and f.valid and guide_step() == "go-washery" and P and P.arrow and P.arrow.valid and P.tag and P.tag.valid
end, 10, function()
  local f = player().gui.screen.toc_guide
  local P = storage.guide and storage.guide.players[1] or {}
  return string.format("%s frame=%s arrow=%s tag=%s char=%s surf=%s", guide_step(), tostring(f and f.valid),
    tostring(P.arrow and P.arrow.valid), tostring(P.tag and P.tag.valid), tostring(player().character ~= nil),
    player().surface.name)
end))

add(function()
  -- stone furnaces from hand-mined stone
  mine("stone", 120)
  return true
end, step_craft("stone-furnace", 24), function()
  data.furnaces = {}
  for i = 0, 23 do
    local e = place_near("stone-furnace", BASE.x + (i % 8) * 3, BASE.y + math.floor(i / 8) * 3, 6)
    if e then data.furnaces[#data.furnaces + 1] = e end
  end
  rec("build 24 furnaces", #data.furnaces == 24, #data.furnaces .. " built")
  return #data.furnaces > 0 and true or "stop"
end,
step_smelt("iron-ore", "iron-plate", 400),
step_smelt("copper-ore", "copper-plate", 300),
function()
  local t = player().force.technologies
  rec("smelting unlocks steam power and electronics (triggers)", t["steam-power"].researched and t["electronics"].researched,
    "steam-power=" .. tostring(t["steam-power"].researched) .. " electronics=" .. tostring(t["electronics"].researched))
  return true
end,
step_craft("lab", 1),
function()
  local t = player().force.technologies["automation-science-pack"]
  rec("crafting a lab unlocks red science (trigger)", t.researched, "")
  return t.researched and true or "stop"
end,
step_smelt("iron-ore", "iron-plate", 1600, "iron for the power plant and labs"),
step_smelt("copper-ore", "copper-plate", 700),
function()
  -- wood for the poles: chop trees near the base
  local got = 0
  for _, tr in pairs(surface().find_entities_filtered{type = "tree", position = BASE, radius = 200, limit = 20}) do
    if have("wood") >= 20 then break end
    player().teleport(surface().find_non_colliding_position("character", tr.position, 6, 0.5) or tr.position)
    if player().mine_entity(tr, false) then got = got + 1 end
  end
  rec("chop trees for wood", have("wood") >= 5, have("wood") .. " wood from " .. got .. " trees")
  return have("wood") >= 5 and true or "stop"
end,
step_craft("offshore-pump", 1), step_craft("boiler", 1), step_craft("steam-engine", 1),
step_craft("small-electric-pole", 10), step_craft("lab", 7),
function()
  -- the power plant on the nearest shore: offshore pump, then a boiler that gets water, then an
  -- engine that gets steam (tried spot by spot: built, watched for a second, picked up if dry)
  local s, P = surface(), data
  if not P.pump then
    local water = s.find_tiles_filtered{position = BASE, radius = 400, collision_mask = "water_tile", limit = 4000}
    table.sort(water, function(a, b) return (a.position.x - BASE.x) ^ 2 + (a.position.y - BASE.y) ^ 2 < (b.position.x - BASE.x) ^ 2 + (b.position.y - BASE.y) ^ 2 end)
    for i = 1, math.min(#water, 400), 5 do
      P.pump = place_near("offshore-pump", water[i].position.x, water[i].position.y, 2)
      if P.pump then break end
    end
    if not P.pump then rec("power plant", false, "no shore for the offshore pump") return "stop" end
    P.cands = {}
    return
  end
  local function candidates(name, c, r)
    local out = {}
    for dx = -r, r do for dy = -r, r do for _, dir in ipairs(DIR4) do
      local pos = {c.x + dx, c.y + dy}
      if s.can_place_entity{name = name, position = pos, direction = dir, force = "player", build_check_type = defines.build_check_type.manual} then
        out[#out + 1] = {pos, dir}
      end
    end end end
    return out
  end
  local function fluid(e, f) local ok, n = pcall(e.get_fluid_count, f) return ok and n or 0 end
  local function try(name, around, r, test)
    P.try = P.try or {name = name, list = candidates(name, around, r), i = 0}
    local T = P.try
    if T.e and T.e.valid then
      if game.tick < T.at then return end
      if test(T.e) then P.try = nil return T.e end
      player().mine_entity(T.e, true)
      T.e = nil
    end
    T.i = T.i + 1
    local c = T.list[T.i]
    if not c then P.try = nil return false end
    player().teleport(s.find_non_colliding_position("character", {c[1][1], c[1][2] + 6}, 4, 0.5) or c[1])
    T.e = build(name, c[1][1], c[1][2], c[2])
    if T.e and name == "boiler" then hand(T.e, "coal", 20, defines.inventory.fuel) end
    T.at = game.tick + 90
  end
  if not P.boiler then
    local b = try("boiler", P.pump.position, 4, function(e) return fluid(e, "water") > 0 end)
    if b == false then rec("power plant", false, "no boiler spot gets water") return "stop" end
    P.boiler = b
    return
  end
  if not P.engine then
    local e = try("steam-engine", P.boiler.position, 5, function(e) return fluid(e, "steam") > 0 end)
    if e == false then rec("power plant", false, "no engine spot gets steam") return "stop" end
    P.engine = e
    return
  end
  local pole = place_near("small-electric-pole", P.engine.position.x, P.engine.position.y, 4,
    function(e) return e.electric_network_id and e.electric_network_id == P.engine.electric_network_id end)
  P.pole = pole
  feed_power()
  rec("power plant: offshore pump, boiler, steam engine, pole", pole ~= nil,
    string.format("pump at %.0f,%.0f", P.pump.position.x, P.pump.position.y))
  -- placed and full of steam, but nothing on the network uses it yet: not power for the guide
  rec("start guide: an engine with nothing to run is not power yet", not G.engine_running(), "")
  return pole and true or "stop"
end,
function()
  local labs, net = {}, data.engine.electric_network_id
  local last = data.pole
  for i = 1, 8 do
    local pole = place_near("small-electric-pole", last.position.x + 5, last.position.y, 4,
      function(e) return e.electric_network_id == net end)
    if not pole then break end
    last = pole
    local lab = place_near("lab", pole.position.x, pole.position.y + 2.5, 4, function(e) return e.electric_network_id == net end)
    if lab then labs[#labs + 1] = lab end
  end
  data.labs = labs
  rec("8 labs on the steam engine's network", #labs == 8, #labs .. " labs")
  return #labs > 0 and true or "stop"
end)
addl(research("automation"))
addl(research("logistic-science-pack"))
addl(research("steel-processing"))
addl(research("lamp"))
add(step_smelt("iron-ore", "iron-plate", 1800, "iron for green science"))
add(step_smelt("copper-ore", "copper-plate", 500, "copper for green science"))
addl(research("automation-2"))
add(step_smelt("iron-ore", "iron-plate", 1500, "more iron"))
addl(research("engine"))
add(step_smelt("iron-ore", "iron-plate", 900, "iron for fluid handling"))
addl(research("fluid-handling"))
add(step_smelt("iron-plate", "steel-plate", 4, "steel for the pump"))
add(step_smelt("iron-ore", "iron-plate", 200, "iron for the act I kit"))
add(function() mine("stone", 100) return true end)
add(step_craft("toc-coal-washery", 1), step_craft("assembling-machine-1", 1), step_craft("iron-gear-wheel", 2),
  step_craft("pipe", 4),
function()
  -- engine units are not handcrafted: an assembling machine on the labs' network makes one
  local net = data.engine.electric_network_id
  local last = data.labs[#data.labs]
  local am = place_near("assembling-machine-1", last.position.x, last.position.y + 4, 4,
    function(e) return e.electric_network_id == net end)
  if not am then rec("assembling machine on the network", false, "") return "stop" end
  am.set_recipe("engine-unit")
  local a = hand(am, "steel-plate", 2, defines.inventory.crafter_input)
  local b = hand(am, "iron-gear-wheel", 2, defines.inventory.crafter_input)
  local c = hand(am, "pipe", 4, defines.inventory.crafter_input)
  data.am = am
  rec("assembling machine set to engine units and fed", a > 0 and b > 0 and c > 0, a .. " steel, " .. b .. " gears, " .. c .. " pipes")
  return true
end,
until_("assembling machine makes an engine unit", function()
  feed_power()
  if take(data.am, "engine-unit", 2) > 0 or have("engine-unit") > 0 then return true end
end, 300, function() return have("engine-unit") .. " in hand" end),
step_craft("pump", 1), step_craft("burner-mining-drill", 6), step_craft("small-lamp", 5),
function()
  mine("coal", 400 - have("coal"))
  if have("stone") < 1500 then mine("stone", 1500 - have("stone")) end
  local m = {}
  for k, v in pairs(data.mined) do m[#m + 1] = k .. " " .. v end
  rec("act I kit made by the player", true, "mined by hand so far: " .. table.concat(m, ", "))
  return true
end)

steps = {
  function()
    local p = player()
    if p and p.character and p.surface.name == api.surface then
      local n = inv().get_item_count("toc-coal-washery")
      rec("real start: player at the capsule, no kit", n == 0 and storage.kit_given == nil,
        string.format("%.0f,%.0f; washeries in the inventory: %d", p.position.x, p.position.y, n))
      return true
    end
    if game.tick > 600 then rec("real start", false, "no player in the Valley") return "stop" end
  end,
  function()
    -- what a dormant ruin says on hover: a note on each piece, and the marked gaps as entities
    local n = 0
    for _ in pairs(storage.hover_notes or {}) do n = n + 1 end
    local W, P = storage.ruins.washery, storage.ruins.pumphouse
    local gaps = W.gap_entity and W.gap_entity.valid and P.gap_entity and P.gap_entity.valid
    local label
    pcall(function() label = W.pithead.custom_status.label[1] end)
    rec("dormant ruins say what goes in and out on hover, and the gaps can be hovered",
      n >= 40 and gaps and label == "entity-status.toc-dormant-note",
      string.format("%d notes; gaps %s; pithead status %s", n, tostring(gaps), tostring(label)))
    return true
  end,

  -- 0.9.9: a ruin's reward technology stays out of the tree until the ruin gives it ("Coal
  -- washing" shown Locked confused rounds 1, 2 and 5); the railway key shows from the start,
  -- its lock text naming the incline
  function()
    local t = game.forces.player.technologies
    local cw, key = t["toc-coal-washing"], t["toc-key-railway"]
    rec("reward technologies hidden until given; the railway key shows which ruin gives it back",
      not cw.enabled and not cw.visible_when_disabled and not t["toc-company-brickwork"].visible_when_disabled
      and key.enabled and key.visible_when_disabled and not key.researched,
      string.format("coal washing enabled=%s visible=%s; railway key enabled=%s visible=%s", tostring(cw.enabled),
        tostring(cw.visible_when_disabled), tostring(key.enabled), tostring(key.visible_when_disabled)))
    return true
  end,

  -- ACT I · the washery
  function()
    go(-709.5, -224)
    local e, why = build("toc-coal-washery", -709.5, -229.5)
    data.washery = e
    local got, w2 = hand(e, "coal", 50, defines.inventory.fuel)
    rec("washery: build it in the gap and fuel it", e ~= nil and got == 50, why .. "; " .. w2)
    return e and true or "stop"
  end,
  until_("washery wakes", awake("washery"), 300, state("washery")),
  until_("start guide moves on to the next ruins", function() return guide_step() == "next-ruins" end, 10, guide_step),
  until_("the guide window says what the washery gave back", function()
    local f = player().gui.screen.toc_guide
    local news = f and f.valid and f.inner.news
    return news and news.visible and type(news.caption) == "table" and news.caption[1] == "toc-guide.woke-washery"
  end, 5, function() return serpent.line(storage.guide.woke_news) end),
  -- the arrow and pin go to the limekilns, which can be woken now; the pumphouse gets a second pin
  until_("next ruins: arrow and pin on the limekilns, a second pin on the pumphouse", function()
    local P = storage.guide.players[1]
    local K, H = LAYOUT_RUIN("limekilns"), LAYOUT_RUIN("pumphouse")
    local pin = P and P.pins and P.pins[1]
    return P.arrow and P.arrow.valid and P.tag and P.tag.valid and pin and pin.valid
      and math.abs(P.tag.position.x - K.x) < 1 and math.abs(P.tag.position.y - K.y) < 1
      and math.abs(pin.position.x - H.x) < 1 and math.abs(pin.position.y - H.y) < 1
  end, 10, function() return guide_step() end),

  -- ACT I · the pumphouse: washed coal out of the player's own washery
  revealed("pumphouse"),
  -- Steel processing is researched and the pumphouse is on the map: Morwen's line for it waits its turn
  until_("radio has the Steel processing line ready (xPs)", function()
    return storage.radio.queued.xPs or storage.radio.sent.xPs
  end, 5, function() return "" end),
  -- 0.9.9: and the Engine one (the research stretch had one beat only)
  until_("radio has the Engine line ready (xPe)", function()
    return storage.radio.queued.xPe or storage.radio.sent.xPe
  end, 5, function() return "" end),
  -- the research the pumphouse step names and lists, by the game's own names ("Automation 2"
  -- has no technology-name.automation-2 key: a playtest screenshot showed "Unknown key")
  function()
    local bad = {}
    for _, step in ipairs(G.STEPS) do
      for _, list in pairs({step.techs or {}, step.name_techs or {}}) do
        for _, name in ipairs(list) do
          local ls = G.tech_name(name)
          if not prototypes.technology[name] or (type(ls) == "table" and ls[1] == "technology-name." .. name
              and serpent.line(prototypes.technology[name].localised_name) ~= serpent.line(ls)) then
            bad[#bad + 1] = name
          end
        end
      end
    end
    local a2 = G.tech_name("automation-2")
    rec("the guide names its research as the game does", #bad == 0 and a2[1] ~= "technology-name.automation-2",
      "bad=" .. table.concat(bad, ",") .. " automation-2=" .. serpent.line(a2))
    return true
  end,
  function()
    go(-709.5, -224)
    take(data.washery, "toc-washed-coal", 100)
    if inv().get_item_count("toc-washed-coal") < 100 then
      if game.tick - (data.wait_wc or game.tick) > 300 * 60 then
        rec("washed coal from the washery", false, "only " .. inv().get_item_count("toc-washed-coal")) return "stop"
      end
      data.wait_wc = data.wait_wc or game.tick
      return
    end
    rec("washed coal from the washery", true, inv().get_item_count("toc-washed-coal") .. " in hand")
    return true
  end,
  function()
    go(-1204, -66)
    local e, why = build("pump", -1204, -69.5, defines.direction.east)
    local got, w2 = hand(R("pumphouse").bunker, "toc-washed-coal", 100)
    rec("pumphouse: pump in the gap, washed coal in the bunker", e ~= nil and got > 0, why .. "; " .. w2)
    return (e and got > 0) and true or "stop"
  end,
  until_("pumphouse wakes", awake("pumphouse"), 300, state("pumphouse")),
  -- the pumphouse seen (and woken) first does not move the guide on: it still wants the limekilns
  function()
    rec("start guide still points at the limekilns after the pumphouse", guide_step() == "next-ruins", guide_step())
    return true
  end,

  -- ACT I · the limekilns
  revealed("limekilns"),
  function()
    -- where the guide's pin is: the ruin itself, by the kilns
    local c = LAYOUT_RUIN("limekilns")
    go(c.x, c.y + 14)
    return true
  end,
  -- both new ruins seen and the pumphouse already awake: the guide's next step is the limekilns
  until_("start guide points at the limekilns, with a pin", function()
    local P = storage.guide and storage.guide.players[1]
    local c = LAYOUT_RUIN("limekilns")
    return guide_step() == "limekilns" and P and P.tag and P.tag.valid
      and math.abs(P.tag.position.x - c.x) < 1 and math.abs(P.tag.position.y - c.y) < 1
  end, 10, guide_step),
  function()
    go(-485.5, -598)
    local ok, notes = 0, {}
    for _, d in pairs({{-487, -604, "east"}, {-484, -604, "west"}, {-487, -602, "east"}, {-484, -602, "west"},
                       {-487, -600, "east"}, {-484, -600, "west"}}) do
      local e, why = build("burner-mining-drill", d[1], d[2], defines.direction[d[3]])
      local got = e and hand(e, "coal", 50, defines.inventory.fuel) or 0
      if e and got > 0 then ok = ok + 1 else notes[#notes + 1] = why end
    end
    rec("limekilns: six fuelled drills by the quarry belt", ok == 6, ok .. " placed " .. table.concat(notes, "; "))
    return ok > 0 and true or "stop"
  end,
  until_("limekilns wake", awake("limekilns"), 400, state("limekilns")),
  -- the pumphouse step is skipped (awake already); the incline step shows it on the map at once
  until_("start guide skips the pumphouse and points at the incline", function()
    return guide_step() == "incline" and storage.revealed and storage.revealed.incline
  end, 10, guide_step),
  -- 0.9.8: the power and research steps pin the nearest copper (they went by unseen here)
  function()
    local ok, detail = true, {}
    for _, st in ipairs(G.STEPS) do
      if st.id == "power" or st.id == "research" then
        local pins = st.pins and st.pins(player()) or {}
        local c = pins[1]
        local good = c and c.icon and c.icon.name == "copper-ore" and math.abs(c.x + 1050) < 1 and math.abs(c.y + 170) < 1
        ok = ok and good and true or false
        detail[#detail + 1] = st.id .. " " .. serpent.line(c)
      end
    end
    rec("the power and research steps pin the nearest copper ore", ok, table.concat(detail, "; "))
    return true
  end,
  -- the count says so: "11 of 11 · step 10 done earlier"
  function()
    local f = player().gui.screen.toc_guide
    local c = f and f.valid and f.head.count.caption
    local early = storage.guide.early or {}
    rec("the count says the pumphouse step was done earlier", type(c) == "table" and c[1] == "toc-guide.count-early"
      and early[1] == 10 and #early == 1, serpent.line(c))
    return true
  end,

  -- ACT I · the incline: the radio has to point the player at it first (m13 charts it)
  revealed("incline"),
  -- 0.9.7: the tubs say the rule of the rope on hover, with both loads
  until_("incline tubs say the rule of the rope and both loads on hover", function()
    local I = R("incline")
    local l
    pcall(function() l = I.top.custom_status.label end)
    return type(l) == "table" and l[1] == "toc-hover.incline-tub" and tonumber(l[3]) == 600
  end, 5, function()
    local I = R("incline")
    local l
    pcall(function() l = I.top.custom_status.label end)
    return serpent.line(l)
  end),
  function()
    local I = R("incline")
    if I.state == "awake" then rec("incline wakes", true, "runs=" .. tostring(I.runs)) return true end
    if t_step == 0 then t_step = game.tick end
    if game.tick - t_step > 600 * 60 then rec("incline wakes", false, "runs=" .. tostring(I.runs)) return "stop" end
    if game.tick < (data.next_load or 0) then return end
    go(I.top.position.x, I.top.position.y + 3)
    local function n(t) local c = 0 for _, it in pairs(t.get_inventory(defines.inventory.chest).get_contents()) do c = c + it.count end return c end
    local add = math.max(60, n(I.foot) + 60 - n(I.top))
    local got, why = hand(I.top, "stone", add)
    if got == 0 and not data.top_noted then data.top_noted = true log("TOC-PLAY note incline top: " .. why) end
    data.next_load = game.tick + 12 * 60
  end,
  until_("start guide ends with the incline awake", function() return guide_step() == "end" end, 10, guide_step),
  function()
    local f = game.forces.player
    rec("incline gives back the railway and landfill", f.technologies["railway"].researched
      and f.technologies["landfill"].enabled, "railway=" .. tostring(f.technologies["railway"].researched)
      .. " landfill research open=" .. tostring(f.technologies["landfill"].enabled))
    return true
  end,

  -- 0.9.8: the act goals open the moment the incline wakes (round 4 saw 20 minutes of nothing),
  -- in the guide's place, with what the incline gave back, the arrow to Grindle Row, its pin and
  -- rail pins along the old line from Ermita Halt across the causeway
  until_("act goals open at once when the incline wakes: Grindle Row, the incline's news, arrow, pin, rail pins", function()
    local f = player().gui.screen.toc_goals
    local P = storage.goals and storage.goals.players[1]
    local gf = player().gui.screen.toc_guide
    local rails = 0
    for _, t in pairs(P and P.pins or {}) do
      if t.valid and t.icon and t.icon.name == "rail" then rails = rails + 1 end
    end
    return f and f.valid and storage.goals.cur == "grindle" and f.inner.news.visible and P and P.arrow and P.arrow.valid
      and P.tag and P.tag.valid and rails == 3 and not (gf and gf.valid)
  end, 5, function()
    local P = storage.goals and storage.goals.players[1] or {}
    local n = 0
    for _, t in pairs(P.pins or {}) do if t.valid then n = n + 1 end end
    local f = player().gui.screen.toc_goals
    return tostring(storage.goals and storage.goals.cur) .. " pins " .. n .. " window " .. tostring(f and f.valid)
      .. " incline awake " .. tostring(R("incline").state)
  end),

  -- 0.10.0: the Company plates of act I stand uncovered (washery: the Ermita Halt wall and coal;
  -- limekilns: brick) and are announced once the start guide is over, not during it
  until_("Company plates of act I uncovered, announced after the start guide", function()
    local S = storage.records
    if not S then return false end
    local n = 0
    for _, id in ipairs({"coal-1", "iron-1", "copper-1", "brick-1"}) do
      local st = S.plates[id] and S.plates[id].state
      if st == "counting" or st == "beaten" then n = n + 1 end
    end
    return n == 4 and #S.announce == 0
  end, 180, function()
    local S = storage.records or {plates = {}, announce = {}}
    local o = {}
    for _, id in ipairs({"coal-1", "iron-1", "copper-1", "brick-1"}) do
      local P = S.plates[id] or {}
      o[#o + 1] = id .. "=" .. tostring(P.state) .. (P.best and string.format(" (best %.1f/min)", P.best) or "")
    end
    return table.concat(o, ", ") .. "; waiting to announce: " .. #(S.announce or {})
  end),

  -- ACT II · Grindle Row: wade the strait, feed the village by hand
  step_smelt("stone", "stone-brick", 700, "stone into bricks for Grindle Row"),
  function()
    mine("coal", 1600 - have("coal"))
    go(690, 20)
    data.v = storage.act2.village
    return true
  end,
  until_("Grindle Row hears the player (m9)", function() return storage.radio.queued.m9 or storage.radio.sent.m9 end, 30,
    function()
      local v, p = storage.act2.village, player()
      return string.format("player %.0f,%.0f on %s; village built=%s first_seen=%s depot=%s act2 built=%s",
        p.position.x, p.position.y, p.surface.name, tostring(v.built), tostring(v.first_seen),
        tostring(v.depot and v.depot.valid), tostring(storage.act2.built))
        .. " connected=" .. #game.connected_players .. " p.connected=" .. tostring(p.connected)
        .. " ticked=" .. tostring(v.acc and v.acc.coal) .. " last_status=" .. tostring(v.status_tick)
    end),
  function()
    local v = storage.act2.village
    go(v.depot.position.x, v.depot.position.y + 3)
    local p = player()
    p.update_selected_entity({v.depot.position.x, v.depot.position.y + 12})
    local got, why = hand(v.depot, "coal", 700)
    rec("Grindle Row: coal into the goods shed by hand", got > 0, why)
    -- 0.9.8: pointing at the shed right after filling it shows the new shortage, not the old one
    p.update_selected_entity(v.depot.position)
    local l, short
    pcall(function() l = v.depot.custom_status.label end)
    pcall(function() short = tonumber(l[4][1] == "toc-village.want-short" and l[4][4] or (l[4][1] == "toc-village.want-ok" and 0)) end)
    rec("the shed's hover is fresh the moment coal goes in", short ~= nil and short <= 900 - got,
      "short " .. tostring(short) .. " after " .. got .. " coal")
    return got > 0 and true or "stop"
  end,
  until_("act goals move on to Grindle Row's coal, with live progress", function()
    local f = player().gui.screen.toc_goals
    local c = f and f.valid and f.inner.lines.visible and f.inner.lines.caption
    return storage.goals.cur == "coal" and type(c) == "table"
  end, 10, function() return tostring(storage.goals.cur) end),
  -- 0.9.8: the coal goal pins Cwm Doran's coal, stone and iron
  until_("the coal goal pins Cwm Doran's coal, stone and iron", function()
    local P = storage.goals.players[1] or {}
    local icons = {}
    for _, t in pairs(P.pins or {}) do if t.valid and t.icon then icons[t.icon.name] = true end end
    return icons.coal and icons.stone and icons["iron-ore"]
  end, 5, function()
    local P = storage.goals.players[1] or {}
    local l = {}
    for _, t in pairs(P.pins or {}) do l[#l + 1] = t.valid and t.icon and t.icon.name or "?" end
    return table.concat(l, ",")
  end),
  -- 0.9.7: the shed and the board say on hover what the village wants, its stage and what comes later
  until_("the goods shed and the demand board say what Grindle Row wants on hover", function()
    local v = storage.act2.village
    local a, b
    pcall(function() a = v.depot.custom_status.label end)
    pcall(function() b = v.signal.custom_status.label end)
    return type(a) == "table" and a[1] == "toc-village.shed-status" and type(b) == "table" and b[1] == a[1]
      and a[6] ~= ""
  end, 5, function()
    local l
    pcall(function() l = storage.act2.village.depot.custom_status.label end)
    return serpent.line(l)
  end),
  -- 0.9.7: Morwen's first question keeps its buttons while the village uses coal (round-3 bug:
  -- they went away a second after they appeared), and an answer gets its reaction
  until_("Morwen asks question 1 (m9)", function() return storage.radio.sent.m9 end, 45 * 60,
    function()
      local ids = {} for _, l in ipairs(storage.radio.log) do ids[#ids + 1] = l.id .. "@" .. math.floor(l.tick / 3600) end
      return "queue " .. table.concat(storage.radio.queue, ",") .. "; heard " .. table.concat(ids, ",")
        .. "; now " .. math.floor(game.tick / 3600) .. " last " .. math.floor(storage.radio.last_tick / 3600)
        .. " gap " .. tostring(storage.radio_gap_ticks)
    end),
  function()
    local f = player().gui.screen.toc_radio
    local box = f and f.inner.toc_ask
    rec("question 1 shows its two answers", box and box.valid and box.toc_ask_1_a and box.toc_ask_1_b and true,
      "coal used " .. tostring(storage.act2.village.used.coal))
    data.asked = game.tick
    -- the radio queue can bring the question after the first coal has run out: top the shed up
    local v = storage.act2.village
    mine("coal", 300)
    go(v.depot.position.x, v.depot.position.y + 3)
    hand(v.depot, "coal", 300)
    return true
  end,
  function()
    if game.tick - data.asked < 90 * 60 then return end
    local p = player()
    local box = p.gui.screen.toc_radio.inner.toc_ask
    local up = box and box.valid and box.toc_ask_1_a
    rec("question 1 still has its answers after 90 s of the village using coal", up and true,
      "coal used " .. tostring(storage.act2.village.used.coal))
    if not up then return true end
    api.on_gui_click({element = box.toc_ask_1_a, player_index = p.index, button = defines.mouse_button_type.left,
      alt = false, control = false, shift = false, name = defines.events.on_gui_click, tick = game.tick})
    return true
  end,
  until_("answering question 1 brings Morwen's reaction (m10a)", function()
    return storage.answers and storage.answers[1] == "a" and (storage.radio.queued.m10a or storage.radio.sent.m10a)
  end, 30, function() return serpent.line(storage.answers) end),
  until_("Grindle Row grows to stage 2", function() return storage.act2.village.stage >= 2 end, 30 * 60,
    function() return "stage " .. storage.act2.village.stage .. " trust " .. math.floor(storage.act2.trust or 0) end),
  -- 0.9.10: Morwen's "a new street with your bricks" waits for the first bricks used (round 6
  -- heard it at stage 2 with no brick delivered), and the goal says how long the wait is
  function()
    local R = storage.radio
    local said = R.queued.m21 or R.sent.m21
    rec("the new-street line waits for bricks", not said or (storage.act2.village.used["stone-brick"] or 0) > 0,
      "m21 " .. tostring(said) .. ", bricks used " .. tostring(storage.act2.village.used["stone-brick"]))
    return true
  end,
  until_("act goals move on to bricks and list the bakery patent", function()
    local f = player().gui.screen.toc_goals
    return storage.goals.cur == "bricks" and f and f.valid and f.inner.list.visible
  end, 10, function() return tostring(storage.goals.cur) end),
  function()
    local f = player().gui.screen.toc_goals
    local found = {}
    local function walk(t) if type(t) ~= "table" then return end
      if type(t[1]) == "string" then found[t[1]] = true end
      for k = 2, #t do walk(t[k]) end end
    walk(f and f.valid and f.inner.lines.caption)
    rec("the bricks goal says how long stage 3 takes and what to do meanwhile", found["toc-goals.wait-line"]
      and found["toc-goals.meanwhile-bricks"], serpent.line(f and f.valid and f.inner.lines.caption))
    return true
  end,
  function()
    local v = storage.act2.village
    local a = hand(v.depot, "stone-brick", 700)
    local b = hand(v.depot, "coal", 900)
    rec("Grindle Row: bricks and more coal", a > 0 and b > 0, a .. " bricks, " .. b .. " coal")
    return true
  end,
  until_("Grindle Row grows to stage 3", function() return storage.act2.village.stage >= 3 end, 40 * 60,
    function()
      local f = game.forces.player.technologies
      return "stage " .. storage.act2.village.stage .. " trust " .. math.floor(storage.act2.trust or 0)
        .. " bakery patent shown=" .. tostring(f["toc-company-bakery"].enabled)
    end),

  until_("act goals move on to Low Kessick and chart it", function()
    return storage.goals.cur == "lowkessick" and storage.revealed and storage.revealed.lowkessick
  end, 10, function() return tostring(storage.goals.cur) end),
  until_("radio beat once Grindle Row uses bricks (xG2)", function()
    return storage.radio.queued.xG2 or storage.radio.sent.xG2 end, 5, function() return "" end),
  until_("the new-street question once Grindle Row uses bricks (m21)", function()
    return storage.radio.queued.m21 or storage.radio.sent.m21 end, 5, function() return "" end),

  -- ACT II · the Maestro Pit: finding it gives circuits; wire the cage, three shifts by hand
  function()
    local S = storage.ruins.maestro
    if have("coal") < 100 then mine("coal", 100) end
    go(S.cage.position.x, S.cage.position.y + 4)
    return true
  end,
  until_("finding the Maestro gives the circuit network", function()
    return game.forces.player.technologies["circuit-network"].researched end, 30, function() return "" end),
  -- 0.9.9, round 5's false positive: the shift board wired to the winder, the cage loaded but
  -- on no wire: the winder must not pull
  function()
    local S = storage.ruins.maestro
    local green = defines.wire_connector_id.circuit_green
    if have("coal") < 50 then mine("coal", 50) end
    hand(S.cage, "coal", 50)
    local ok = false
    pcall(function()
      ok = S.board.get_wire_connector(green, true).connect_to(S.winder.get_wire_connector(green, true), false,
        defines.wire_origin.player)
    end)
    data.fp_tick = game.tick
    rec("Maestro: green wire from the shift board to the winder", ok, "")
    return ok and true or "stop"
  end,
  function()
    if game.tick - data.fp_tick < 5 * 60 then return end
    local S = storage.ruins.maestro
    local l
    pcall(function() l = S.winder.custom_status.label end)
    rec("Maestro: the board alone on the winder does not pull (the cage is on no wire)", S.shift == 1 and S.run_end == nil
      and type(l) == "table" and type(l[3]) == "table" and l[3][1] == "entity-status.toc-winder-no-cage",
      "shift " .. S.shift .. " running " .. tostring(S.run_end ~= nil) .. " hover " .. serpent.line(l))
    -- take the coal back: the shift loop below loads the cage once it is wired
    take(S.cage, "coal", 50, defines.inventory.chest)
    return true
  end,
  function()
    local S = storage.ruins.maestro
    local red = defines.wire_connector_id.circuit_red
    local ok = false
    pcall(function()
      ok = S.cage.get_wire_connector(red, true).connect_to(S.winder.get_wire_connector(red, true), false,
        defines.wire_origin.player)
    end)
    rec("Maestro: red wire from the cage to the winder", ok, "")
    data.shift = 0
    return ok and true or "stop"
  end,
  function()
    local S = storage.ruins.maestro
    if S.state == "awake" then
      local l
      pcall(function() l = S.winder.custom_status.label[1] end)
      rec("Maestro wakes after three shifts (cage on red, board on green), the winder says it is awake",
        l == "entity-status.toc-winder-awake", "shift " .. S.shift .. " hover " .. tostring(l))
      -- 0.9.9: act II ends from the act goals, not from the Maestro
      rec("the Maestro does not end act II while act goals are open", not storage.goals.ended
        and storage.goals.cur ~= "end", tostring(storage.goals.cur))
      return true
    end
    if t_step == 0 then t_step = game.tick end
    if game.tick - t_step > 10 * 3600 then rec("Maestro wakes after three shifts", false, "shift " .. S.shift .. " " .. S.state) return "stop" end
    if S.shift ~= data.shift then
      data.shift = S.shift
      local cage = S.cage.get_inventory(defines.inventory.chest)
      local load = ({{"coal", 50}, {"small-lamp", 5}, {"coal", 50}})[S.shift]
      -- what came back up (coal from a day shift) comes out first, by hand
      if load and S.cage.operable and not cage.is_empty() then
        for _, it in pairs(cage.get_contents()) do take(S.cage, it.name, it.count, defines.inventory.chest) end
      end
      if load and cage.is_empty() then
        local got, why = hand(S.cage, load[1], load[2])
        log("TOC-PLAY note maestro shift " .. S.shift .. ": " .. why)
      else
        data.shift = nil -- try again when the cage is empty
      end
    end
  end,

  -- ACT II · Hollow Cross: stand by the signal box and watch the Company's signals fail a test.
  -- 0.9.8: the box says on hover which trains met and where, and the levers in use; walking
  -- away stops the test quietly (no test runs with nobody near)
  function()
    local HC = storage.sig and storage.sig.ruins["hollow-cross"]
    if not (HC and HC.box and HC.box.valid) then rec("Hollow Cross has its signal box", false, "") return "stop" end
    go(HC.box.position.x, HC.box.position.y + 4)
    return true
  end,
  until_("Hollow Cross: the signal box tells the last failed test in player words", function()
    local HC = storage.sig.ruins["hollow-cross"]
    local l
    pcall(function() l = HC.box.custom_status.label end)
    local found = {}
    local function walk(t) if type(t) ~= "table" then return end
      if type(t[1]) == "string" then found[t[1]] = (found[t[1]] or 0) + 1 end
      for k = 2, #t do walk(t[k]) end end
    walk(l)
    return HC.fails >= 1 and found["toc-sig.report"] and found["toc-sig.train"] and found["toc-sig.hover-levers"]
  end, 300, function()
    local HC = storage.sig.ruins["hollow-cross"]
    local l
    pcall(function() l = HC.box.custom_status.label end)
    return "runs " .. HC.runs .. " fails " .. HC.fails .. " " .. serpent.line(l)
  end),
  function()
    local st = storage.act2.works["emsbach-bridge"]
    go(st.board.position.x, st.board.position.y + 2)
    return true
  end,
  until_("Hollow Cross stops its test once nobody is near", function()
    return storage.sig.ruins["hollow-cross"].run == nil
  end, 5, function() return "" end),
  -- 0.9.8: once the villages have the Trust, the notice board is pinned on the map
  -- 0.10.1: the bridge costs 4,000 and stage 3 pays half a unit: keep Grindle Row stocked by hand
  -- until the villages have the Trust (what a player on foot does)
  function()
    local cost = LA2.south.bridge.cost
    if (storage.act2.trust or 0) >= cost then return true end
    if t_step == 0 then t_step = game.tick end
    if game.tick - t_step > 90 * 3600 then rec("the villages earn the bridge's Trust", false, "trust " .. math.floor(storage.act2.trust or 0)) return "stop" end
    if game.tick < (data.next_top or 0) then return end
    data.next_top = game.tick + 5 * 3600
    local v = storage.act2.village
    local back = player().position
    go(v.depot.position.x, v.depot.position.y + 3)
    local need = 400 - v.depot.get_inventory(defines.inventory.chest).get_item_count("coal")
    if need > 0 then mine("coal", need) hand(v.depot, "coal", need) end
    if have("stone-brick") > 0 then hand(v.depot, "stone-brick", have("stone-brick")) end
    go(back.x, back.y)
  end,
  until_("the notice board is pinned once the villages have the Trust for the bridge", function()
    local st = storage.act2.works["emsbach-bridge"]
    return (storage.act2.trust or 0) >= LA2.south.bridge.cost and st.pin and st.pin.valid
  end, 5, function() return "trust " .. math.floor(storage.act2.trust or 0) end),
  function()
    local p = player()
    local f = p.gui.screen.toc_works
    if not (f and f.valid) then
      if t_step == 0 then t_step = game.tick end
      if game.tick - t_step > 300 then rec("works board opens near it", false, "") return "stop" end
      return
    end
    t_step = 0
    local btn = f.toc_works_ask
    rec("works board opens near it", true, "button enabled=" .. tostring(btn.enabled) .. " trust "
      .. math.floor(storage.act2.trust or 0))
    if not btn.enabled then return "stop" end
    api.on_gui_click({element = btn, player_index = p.index, button = defines.mouse_button_type.left,
      alt = false, control = false, shift = false, name = defines.events.on_gui_click, tick = game.tick})
    return true
  end,
  until_("villages rebuild the Emsbach bridge", function() return storage.act2.works["emsbach-bridge"].state == "done" end,
    120, function() return storage.act2.works["emsbach-bridge"].state end),
  until_("the notice board's pin goes once the bridge is rebuilt", function()
    local st = storage.act2.works["emsbach-bridge"]
    return not (st.pin and st.pin.valid)
  end, 5, function() return "" end),
  function()
    go(1500, 880)
    return true
  end,
  until_("radio reaches Emsbach (m18)", function() return storage.radio.queued.m18 or storage.radio.sent.m18 end, 30,
    function() return "" end),
  -- 0.9.10: Tallyman's Crossing is in Emsbach, 20 tiles from where m18 fires. Stand by its signal
  -- box: the Company's signals fail a test, and the box says what went wrong, the levers in use
  -- and which signals it admits.
  function()
    local T = storage.sig and storage.sig.ruins["tallymans-crossing"]
    local ok = T and T.box and T.box.valid and game.surfaces[T.surface].name == api.surface
    rec("Tallyman's Crossing stands in Emsbach with its signal box", ok and T.ox == 1520 and T.oy == 900
      and (T.build_errors or 0) == 0, T and string.format("origin %d,%d, build errors %d", T.ox, T.oy, T.build_errors or 0) or "no ruin")
    if not ok then return "stop" end
    go(T.box.position.x, T.box.position.y + 4)
    return true
  end,
  until_("Tallyman's: the signal box tells the failed test, the levers and the signals it admits", function()
    local T = storage.sig.ruins["tallymans-crossing"]
    local l
    pcall(function() l = T.box.custom_status.label end)
    local found = {}
    local function walk(t) if type(t) ~= "table" then return end
      if type(t[1]) == "string" then found[t[1]] = (found[t[1]] or 0) + 1 end
      for k = 2, #t do walk(t[k]) end end
    walk(l)
    return T.fails >= 1 and found["toc-sig.report"] and found["toc-sig.hover-levers"] and found["toc-sig.hover-admits"]
  end, 300, function()
    local T = storage.sig.ruins["tallymans-crossing"]
    local l
    pcall(function() l = T.box.custom_status.label end)
    return "runs " .. T.runs .. " fails " .. T.fails .. " " .. serpent.line(l)
  end),
  -- 0.11.0, ACT III · the entry: the Maestro is awake, so the estuary viaduct is rebuilt and
  -- Halfway Loop's tests start; crossing it is m27 and the act III goals; Halfway Loop's signal
  -- box tells its failed test; back on the Valley side the act II goal shows again
  until_("act III opens with the Maestro: the viaduct is rebuilt to a buffer short of Halfway Loop", function()
    local a, H = storage.act3, storage.sig.ruins["halfway-loop"]
    return a and a.opened and a.viaduct_rails == 24 and #(a.buffer or {}) == 3 and H and not H.held
  end, 10, function()
    local a, H = storage.act3 or {}, storage.sig.ruins["halfway-loop"] or {}
    return "opened " .. tostring(a.opened) .. " rails " .. tostring(a.viaduct_rails) .. " held " .. tostring(H.held)
  end),
  function()
    go(1712, 849)
    return true
  end,
  until_("across the viaduct: m27, and the act III goals take the window with Halfway Loop next", function()
    local f = player().gui.screen.toc_goals
    local c = f and f.valid and f.head.count.caption
    local P = storage.goals.players[player().index] or {}
    return storage.act3.entered and (storage.radio.queued.m27 or storage.radio.sent.m27)
      and type(c) == "table" and c[1] == "toc-goals.count-a3" and tonumber(c[2]) == 1 and P.a3 == 2
  end, 30, function()
    local f = player().gui.screen.toc_goals
    local P = storage.goals.players[player().index] or {}
    return "entered " .. tostring(storage.act3.entered) .. " count " .. serpent.line(f and f.valid and f.head.count.caption)
      .. " goal " .. tostring(P.a3)
  end),
  function()
    local H = storage.sig.ruins["halfway-loop"]
    go(H.box.position.x, H.box.position.y + 4)
    return true
  end,
  until_("Halfway Loop: the Company's signals fail a test, the box tells it in player words", function()
    local H = storage.sig.ruins["halfway-loop"]
    local l
    pcall(function() l = H.box.custom_status.label end)
    local found = {}
    local function walk(t) if type(t) ~= "table" then return end
      if type(t[1]) == "string" then found[t[1]] = (found[t[1]] or 0) + 1 end
      for k = 2, #t do walk(t[k]) end end
    walk(l)
    return H.fails >= 1 and found["toc-sig.report"] and found["toc-sig.train"] and found["toc-sig.hover-levers"]
  end, 400, function()
    local H = storage.sig.ruins["halfway-loop"]
    return "runs " .. H.runs .. " fails " .. H.fails .. " last " .. tostring(H.last_fail)
  end),
  function()
    go(1500, 880)
    return true
  end,
  until_("back on the Valley side the act II goal shows again", function()
    local f = player().gui.screen.toc_goals
    local c = f and f.valid and f.head.count.caption
    return type(c) == "table" and c[1] ~= "toc-goals.count-a3"
  end, 10, function() return "" end),
  function()
    local ids = {}
    for _, l in ipairs(storage.radio.log) do ids[#ids + 1] = l.id end
    rec("radio heard on the way", #ids >= 8, #ids .. " messages: " .. table.concat(ids, ","))
      local seen = {}
    for _, h in ipairs(storage.guide.history or {}) do seen[#seen + 1] = h.id end
    local want = {}
    for _, st in ipairs(G.STEPS) do want[#want + 1] = st.id end
    local f = player().gui.screen.toc_guide
    rec("start guide went through every step in order and closed", table.concat(seen, ",") == table.concat(want, ",")
      and not (f and f.valid), table.concat(seen, ","))
    -- the act goals went through the village goals in order and still show the next one
    local gseen = {}
    for _, h in ipairs(storage.goals.history or {}) do gseen[#gseen + 1] = h.id end
    gseen[#gseen + 1] = storage.goals.cur
    local gf = player().gui.screen.toc_goals
    -- 0.14.0: this summary comes after the decision; "Give it to the villages" put Low Kessick a
    -- stage up, so its goal is done there and the next (bread) is the one showing
    local want_g = ENDING == "villages" and "grindle,coal,bricks,lowkessick,bread" or "grindle,coal,bricks,lowkessick"
    local want_n = ENDING == "villages" and 5 or 4
    rec("act goals went grindle, coal, bricks, Low Kessick in order (bread next if the villages were given a stage) and stay up",
      table.concat(gseen, ",") == want_g and gf and gf.valid, table.concat(gseen, ","))
    -- 0.9.9: the rail goal after bread and tins; 0.9.10: Tallyman's Crossing after the bridge (ten goals)
    local c = gf and gf.valid and gf.head.count.caption
    rec("act goals count " .. want_n .. " of 10", type(c) == "table" and tonumber(c[2]) == want_n and tonumber(c[3]) == 10, serpent.line(c))
    return true
  end,
}

local OIL = {
  -- 0.11.1, ACT III · the oil (slice 9): the Ebbwater Wells. Oil gathering in the labs, a
  -- pumpjack handcrafted from smelted steel, then on the marsh a power plant of the player's own
  -- (the Company's poles are dead) on the nearest pool, poles to the empty footing and the
  -- pumpjack on it. The still runs full and the wells wake; the pumpjack's first crude researches
  -- Oil processing by its own trigger.
  function()
    local W = R("ebbwater-wells")
    local g = player().force.technologies["oil-gathering"]
    rec("the Ebbwater Wells stand on the marsh, asleep, the still short of crude", W.built and W.state == "dormant"
      and W.still and W.still.valid and W.still.custom_status ~= nil and not g.researched,
      tostring(W.state) .. " " .. serpent.line(W.still and W.still.valid and W.still.custom_status and W.still.custom_status.label))
    return W.built and true or "stop"
  end,
  lazy(function() return step_smelt("iron-ore", "iron-plate", have("iron-plate") + 120, "iron for the pumpjack and the marsh plant") end),
  lazy(function() return step_smelt("copper-ore", "copper-plate", have("copper-plate") + 20, "copper for the pumpjack's circuits") end),
  lazy(function() return step_smelt("iron-plate", "steel-plate", have("steel-plate") + 5, "steel for the pumpjack") end),
  step_craft("pumpjack", 1),
  step_craft("offshore-pump", 1), step_craft("boiler", 1), step_craft("steam-engine", 1),
  function()
    -- wood for the marsh poles: chop trees on the coast, near the wells
    local gap, got = L3.wells.gap, 0
    for _, tr in pairs(surface().find_entities_filtered{type = "tree", position = gap, radius = 150, limit = 40}) do
      if have("wood") >= 10 then break end
      player().teleport(surface().find_non_colliding_position("character", tr.position, 6, 0.5) or tr.position)
      if player().mine_entity(tr, false) then got = got + 1 end
    end
    rec("chop trees on the coast for the marsh poles", have("wood") >= 8, have("wood") .. " wood from " .. got .. " trees")
    return have("wood") >= 8 and true or "stop"
  end,
  step_craft("small-electric-pole", 8), -- 16 poles
  function()
    -- the marsh plant: the nearest pool to the footing that takes an offshore pump
    local s, P = surface(), data.marsh or {}
    data.marsh = P
    local gap = L3.wells.gap
    if have("coal") < 60 then mine("coal", 100) end
    if P.pump and not P.pump.valid then P.pump = nil end
    if not P.pump then
      local water = s.find_tiles_filtered{position = gap, radius = 90, collision_mask = "water_tile", limit = 3000}
      table.sort(water, function(a, b)
        return (a.position.x - gap.x) ^ 2 + (a.position.y - gap.y) ^ 2 < (b.position.x - gap.x) ^ 2 + (b.position.y - gap.y) ^ 2 end)
      for i = 1, math.min(#water, 600), 3 do
        P.pump = place_near("offshore-pump", water[i].position.x, water[i].position.y, 2)
        if P.pump then break end
      end
      if not P.pump then rec("marsh power plant", false, "no pool takes an offshore pump") return "stop" end
      return
    end
    local function fluid(e, f) local ok, n = pcall(e.get_fluid_count, f) return ok and n or 0 end
    local function first(name, around, r, test)
      for d = 1, r do for dx = -d, d do for dy = -d, d do
        if math.max(math.abs(dx), math.abs(dy)) == d then
          for _, dir in ipairs(DIR4) do
            local pos = {around.x + dx, around.y + dy}
            local key = name .. "@" .. pos[1] .. "," .. pos[2] .. "," .. dir
            P.bad = P.bad or {}
            if not P.bad[key] and s.can_place_entity{name = name, position = pos, direction = dir, force = "player", build_check_type = defines.build_check_type.manual} then
              P.bad[key] = true
              player().teleport(s.find_non_colliding_position("character", {pos[1], pos[2] + 6}, 4, 0.5) or pos)
              local e = build(name, pos[1], pos[2], dir)
              if e and e.valid then
                if name == "boiler" then hand(e, "coal", 50, defines.inventory.fuel) end
                -- a fluid box fills on the next tick: look once the game has moved on
                P.check = {e = e, test = test, at = game.tick + 60}
                return e
              end
            end
          end
        end
      end end end
    end
    if P.check then
      if game.tick < P.check.at then return end
      local c = P.check
      P.check = nil
      if not (c.e and c.e.valid) then
        log("TOC-PLAY note marsh plant: the piece just built is gone")
        return
      end
      if c.test(c.e) then
        if c.e.name == "boiler" then P.boiler = c.e else P.engine = c.e end
      else
        P.tried = (P.tried or 0) + 1
        player().mine_entity(c.e, true)
        if P.tried > 200 then rec("marsh power plant", false, "no spot for the " .. c.e.name) return "stop" end
      end
      return
    end
    if not P.boiler then
      if not first("boiler", P.pump.position, 4, function(e) return fluid(e, "water") > 0 end) then
        rec("marsh power plant", false, "no boiler spot by the pump") return "stop"
      end
      return
    end
    if not P.engine then
      if not first("steam-engine", P.boiler.position, 5, function(e) return fluid(e, "steam") > 0 end) then
        rec("marsh power plant", false, "no engine spot by the boiler") return "stop"
      end
      return
    end
    rec("marsh power plant: offshore pump on a marsh pool, boiler, steam engine", true,
      string.format("pump at %.0f,%.0f, %.0f tiles from the footing", P.pump.position.x, P.pump.position.y, lib.dist(P.pump.position, gap)))
    return true
  end,
  function()
    -- poles from the engine to the footing, then the pumpjack on it (any way round: the ring of
    -- Company pipe round the footing meets its outlet)
    local P, gap = data.marsh, L3.wells.gap
    local net = P.engine.electric_network_id
    -- the first pole on the engine (its supply area has to cover it), then one every 6 tiles
    local last = place_near("small-electric-pole", P.engine.position.x, P.engine.position.y, 4,
      function(e) return e.electric_network_id and e.electric_network_id == P.engine.electric_network_id end)
    if not last then rec("poles to the footing", false, "no pole reaches the engine") return "stop" end
    net = last.electric_network_id
    for i = 1, 20 do
      local d = lib.dist(last.position, gap)
      if d < 5 then break end
      local k = math.min(1, 6 / d)
      local tx, ty = last.position.x + (gap.x - last.position.x) * k, last.position.y + (gap.y - last.position.y) * k
      local pole = place_near("small-electric-pole", math.floor(tx) + 0.5, math.floor(ty) + 0.5, 3,
        function(e) return e.electric_network_id == net and lib.dist(e.position, gap) >= 2.6 end)
      if not pole then rec("poles to the footing", false, "stuck at " .. last.position.x .. "," .. last.position.y) return "stop" end
      last = pole
    end
    go(gap.x, gap.y + 5)
    local pj = build("pumpjack", gap.x, gap.y, defines.direction.east)
    rec("a pumpjack on the empty footing, on the player's own power", pj ~= nil and pj.valid and pj.electric_network_id == net,
      pj and pj.valid and ("network " .. tostring(pj.electric_network_id) .. " / " .. tostring(net)) or "not built")
    data.pumpjack = pj
    return pj and true or "stop"
  end,
  until_("the still runs full and the Ebbwater Wells wake", function()
    if game.tick % 600 == 0 then
      local b = data.marsh.boiler
      if b and b.valid and b.get_fuel_inventory().get_item_count("coal") < 10 then
        go(b.position.x, b.position.y + 3)
        hand(b, "coal", 30, defines.inventory.fuel)
      end
    end
    return R("ebbwater-wells").state == "awake"
  end, 300, function()
    local W = R("ebbwater-wells")
    return tostring(W.state) .. " " .. serpent.line(W.still and W.still.valid and W.still.custom_status and W.still.custom_status.label)
  end),
  function()
    local f = player().force
    local W = R("ebbwater-wells")
    local lit = 0
    for _, l in pairs(W.lamps or {}) do if l.valid and l.name == "toc-gas-lamp" then lit = lit + 1 end end
    local heard = storage.radio.queued.xW or storage.radio.sent.xW
    rec("wells awake: patent Marsh wells, xW, Ebbwater's gas lamps, Oil processing by the pumpjack's crude",
      f.technologies["toc-patent-marsh-wells"].researched and heard and lit == 3 and f.technologies["oil-processing"].researched,
      string.format("patent %s, xW %s, lamps %d, oil processing %s", tostring(f.technologies["toc-patent-marsh-wells"].researched),
        tostring(heard), lit, tostring(f.technologies["oil-processing"].researched)))
    go(1500, 880)
    return true
  end,
}

-- 0.11.2, ACT III · the close (slice 10): the ore staithe. Found on foot (its key shows), the
-- tide gauge wired to the tipple with a green wire and the last pole of the Company's telegraph
-- taken down (the clock's wire goes with it); then iron ore carried into the bunkers by hand
-- (mined by hand, counted) until three colliers sail full with nothing spilled. Then Thornfell,
-- seen from the coast (m31).
local CLOSE = {
  function()
    local S = R("staithe")
    local L = L3.staithe
    go(L.centre.x, L.centre.y)
    rec("the ore staithe stands asleep in Saltmouth, its tipple on the Company clock", S.built and S.state == "dormant"
      and S.tipple and S.tipple.valid and S.clock and S.clock.valid, tostring(S.state))
    return S.built and true or "stop"
  end,
  until_("the Production science pack key shows once the staithe is found", function()
    return storage.keys and storage.keys.shown and storage.keys.shown["production-science-pack"] ~= nil
  end, 30, function() return tostring(R("staithe").discovered_tick) end),
  -- a green wire in hand, dragged from the gauge (this tick) to the tipple (the next): the
  -- player's own input action, so the game itself says whether a player can wire the Company's
  -- locked pieces
  function()
    local S, p = R("staithe"), player()
    go(S.gauge.position.x, S.gauge.position.y + 3)
    p.clear_cursor()
    p.cursor_stack.set_stack{name = "green-wire", count = 1}
    p.update_selected_entity(S.gauge.position)
    data.drag1 = p.drag_wire{position = S.gauge.position}
    return true
  end,
  function()
    local S, p = R("staithe"), player()
    local green = defines.wire_connector_id.circuit_green
    p.update_selected_entity(S.tipple.position)
    local d2 = p.drag_wire{position = S.tipple.position}
    p.clear_cursor()
    local ok = false
    for _, w in pairs(S.tipple.get_wire_connector(green, true).connections) do
      if w.target.owner == S.gauge then ok = true end
    end
    if not ok then log(("[toc playthrough] drag_wire gauge %s, tipple %s: not joined; cursor %s, drag target %s"):format(tostring(data.drag1), tostring(d2),
      tostring(p.cursor_stack.valid_for_read and p.cursor_stack.name), tostring(p.drag_target and p.drag_target.target_entity and p.drag_target.target_entity.name))) end
    local last = S.poles[#S.poles]
    go(last.position.x + 2, last.position.y)
    local mined = last.valid and last.minable and player().mine_entity(last, false)
    local red = S.tipple.get_circuit_network(defines.wire_connector_id.circuit_red)
    rec("a green wire from the tide gauge to the tipple, the last Company pole taken down", ok and mined and red == nil,
      string.format("wire %s, pole mined %s, clock still on the red wire %s", tostring(ok), tostring(mined), tostring(red ~= nil)))
    data.staithe_t0 = game.tick
    return (ok and mined) and true or "stop"
  end,
  until_("three colliers sail full with nothing spilled: the ore staithe wakes", function()
    local S = R("staithe")
    if game.tick % 1800 == 0 then
      -- top the bunkers up by hand: ore mined by hand (counted), carried into each bunker
      for _, b in pairs(S.bunkers or {}) do
        if b.valid then
          local room = 1000 - b.get_inventory(defines.inventory.chest).get_item_count("iron-ore")
          if room > 0 then
            mine("iron-ore", room - have("iron-ore") > 0 and room - have("iron-ore") or 0)
            go(b.position.x, b.position.y + 3)
            hand(b, "iron-ore", room)
          end
        end
      end
    end
    return S.state == "awake"
  end, 30 * 60, function()
    local S = R("staithe")
    return string.format("%s, %d full in a row, %d colliers, %d spilled, %d min", tostring(S.state), S.streak or 0, S.ships or 0,
      math.floor(S.spilled_total or 0), (game.tick - (data.staithe_t0 or game.tick)) / 3600)
  end),
  function()
    local f, S = player().force, R("staithe")
    local B = L3.staithe.bar_rail
    local rails = surface().count_entities_filtered{type = "straight-rail", area = {{B.x - 1, B.y1 - 1}, {B.x + 1, B.y2 + 1}}}
    local heard = storage.radio.queued.m35 or storage.radio.sent.m35
    rec("staithe awake: the Production science pack back, m35, the Company's line along the bar laid",
      f.technologies["production-science-pack"].researched and heard and rails > 50,
      string.format("production science pack %s, m35 %s, %d rails on the bar, %d min on the tide",
        tostring(f.technologies["production-science-pack"].researched), tostring(heard), rails,
        (game.tick - (data.staithe_t0 or game.tick)) / 3600))
    go(2150, 1110)
    return true
  end,
  until_("Thornfell seen from the coast: m31", function()
    return storage.radio.queued.m31 or storage.radio.sent.m31
  end, 10, function() return tostring(storage.act3.thornfell_seen) end),
  -- the gate m35 says is open: its line through the wall is clear, and walking in through it
  -- ticks off the act IV goal of this version
  function()
    local G = L4.gate
    local y = (G.y1 + G.y2) / 2 + 0.5
    local blocking = surface().count_entities_filtered{area = {{G.x - 6, G.y1}, {G.x + 6, G.y2 + 1}},
      type = {"wall", "gate", "tree", "simple-entity", "cliff"}}
    local wet = 0
    for x = G.x - 6, G.x + 6 do
      if surface().get_tile(x, y).collides_with("player") then wet = wet + 1 end
    end
    data.gate_clear = blocking == 0 and wet == 0
    rec("Number One's gate open: nothing in its way and dry ground through it", data.gate_clear,
      string.format("%d walls or trees in the gateway, %d tiles a player can't walk", blocking, wet))
    go(G.x - 4, y)
    return true
  end,
  until_("walking in through the gate ticks off \"Go into Number One Works\"", function()
    local G = L4.gate
    if game.tick % 60 == 0 then go(G.x + 4, (G.y1 + G.y2) / 2 + 0.5) end
    return storage.act4 and storage.act4.entered ~= nil
  end, 10, function() return serpent.line({open = storage.act4 and storage.act4.gate_open, at = player().position}) end),
  -- back across the viaduct, where the summary reads the act II goals
  function() go(1500, 880) return true end,
}

-- 0.12.0, ACT IV · the compound and the furnace (slice 11): inside the gate, the ledger in the
-- offices (the patent), a slag mill handcrafted from it, the Company's bunkers filled by hand
-- (ore mined by hand, washed coal from the player's own washery), the line run until it chokes on
-- its slag, then the mill built in the gap. The one more shortcut, counted like the hand-mined
-- ore: the petroleum gas in the Company's tank, as if a fluid wagon of the player's had brought
-- it from the quay (a train of fluid wagons is beyond this driver).
local F4 = L4.works
local function fur() return R("furnace") end
local function lit4() local n = 0 for _, id in ipairs(F4.stations) do if fur().lit and fur().lit[id] then n = n + 1 end end return n end
data.gas = 0
local function top_up()
  local S = fur()
  if game.tick % 1800 ~= 0 then return end
  local ore, coal = S.bunkers and S.bunkers.ore, S.bunkers and S.bunkers.coal
  if ore and ore.valid and ore.get_item_count("iron-ore") < 400 then
    if have("iron-ore") < 400 then mine("iron-ore", 600) end
    go(ore.position.x, ore.position.y + 3)
    hand(ore, "iron-ore", 600)
  end
  if coal and coal.valid and coal.get_item_count("toc-washed-coal") < 150 and have("toc-washed-coal") > 0 then
    go(coal.position.x, coal.position.y + 3)
    hand(coal, "toc-washed-coal", have("toc-washed-coal"))
  end
  if S.tank and S.tank.valid and S.tank.get_fluid_count("petroleum-gas") < 5000 then
    local got = S.tank.insert_fluid{name = "petroleum-gas", amount = 20000}
    data.gas = data.gas + got
  end
end
local FURNACE = {
  function()
    local S = fur()
    local heard = storage.radio.queued.m36 or storage.radio.sent.m36
    rec("Number One's furnace stands inside the wall, stirring since the gate opened; m36 on going in",
      S.built and S.state == "stirring" and heard and S.stop and S.stop.valid,
      string.format("%s, m36 %s, sidings stop %s", tostring(S.state), tostring(heard), tostring(S.stop and S.stop.valid)))
    return (S.built and S.state == "stirring") and true or "stop"
  end,
  -- the ledger, opened as a player opens a chest
  -- whatever window is open first goes (Esc), as a player closes it before opening the ledger
  function()
    local p = player()
    data.was_open = p.opened and (p.opened.name or tostring(p.opened)) or "nothing"
    p.opened = nil
    return true
  end,
  function()
    local S, p = fur(), player()
    go(F4.ledger.x, F4.ledger.y + 2)
    data.ledger_reach = p.can_reach_entity(S.ledger)
    p.opened = S.ledger
    data.ledger_opened = p.opened ~= nil and (p.opened.name or tostring(p.opened)) or "nothing"
    if p.opened == nil and S.ledger.operable and data.ledger_reach then
      -- the headless test player gets no entity windows (no chest opens for it, the Company's or
      -- its own), so the game's on_gui_opened never comes: the click is handed to the mod as the
      -- game hands it, for the ledger the player stands at and can reach
      ACT4.on_gui_opened({entity = S.ledger, player_index = p.index, gui_type = defines.gui_type.entity})
      data.ledger_opened = "the open event, by hand (no entity windows headless)"
    end
    return true
  end,
  function()
    local p = player()
    p.opened = nil
    local reach = data.ledger_reach
    local f = p.force
    local ok = storage.act4.ledger_read ~= nil and f.technologies["toc-number-one-drawings"].researched
      and f.recipes["toc-slag-mill"].enabled
    rec("the furnace ledger, opened by hand: the patent Number One drawings; m37 asks question 4", ok and reach
      and (storage.radio.queued.m37 or storage.radio.sent.m37),
      string.format("closed first %s; reach %s, opened %s, read %s, slag mill recipe %s", data.was_open, tostring(reach), data.ledger_opened, tostring(storage.act4.ledger_read),
        tostring(f.recipes["toc-slag-mill"].enabled)))
    return ok and true or "stop"
  end,
  lazy(function() return step_smelt("iron-ore", "iron-plate", have("iron-plate") + 120, "iron for the slag mill") end),
  lazy(function() return step_smelt("iron-plate", "steel-plate", have("steel-plate") + 10, "steel for the slag mill") end),
  lazy(function() return step_smelt("stone", "stone-brick", have("stone-brick") + 10, "bricks for the slag mill") end),
  step_craft("toc-slag-mill", 1),
  -- washed coal for the coke oven, out of the player's own washery fed with hand-mined coal
  function()
    if t_step == 0 then t_step = game.tick end
    if game.tick % 120 ~= 0 then return end
    local w = data.washery
    if not (w and w.valid) then rec("washed coal for the coke oven", false, "no washery") return "stop" end
    go(w.position.x, w.position.y + 4)
    take(w, "toc-washed-coal", 500)
    if have("toc-washed-coal") >= 400 then
      rec("washed coal for the coke oven from the washery", true, string.format("%d in hand (%d s of game time)",
        have("toc-washed-coal"), (game.tick - t_step) / 60))
      t_step = 0
      return true
    end
    local input = w.get_inventory(defines.inventory.crafter_input)
    if input.get_item_count("coal") < 20 then
      if have("coal") < 100 then mine("coal", 200) end
      hand(w, "coal", 100, defines.inventory.crafter_input)
    end
    if w.get_fuel_inventory and w.get_fuel_inventory() and w.get_fuel_inventory().get_item_count("coal") < 10 then
      hand(w, "coal", 20, defines.inventory.fuel)
    end
    if game.tick - t_step > 20 * 3600 then
      rec("washed coal for the coke oven from the washery", false, have("toc-washed-coal") .. " in hand") t_step = 0 return "stop"
    end
  end,
  -- the Company's bunkers by the sidings, by hand; then the line runs on what reaches it
  function()
    local S = fur()
    mine("iron-ore", 1000)
    go(S.bunkers.ore.position.x, S.bunkers.ore.position.y + 3)
    local ore = hand(S.bunkers.ore, "iron-ore", 1000)
    go(S.bunkers.coal.position.x, S.bunkers.coal.position.y + 3)
    local coal = hand(S.bunkers.coal, "toc-washed-coal", have("toc-washed-coal"))
    data.gas = data.gas + S.tank.insert_fluid{name = "petroleum-gas", amount = 25000}
    rec("the bunkers filled by hand (ore, washed coal); gas in the Company's tank", ore > 0 and coal > 0 and data.gas > 0,
      string.format("%d ore, %d washed coal, %d gas", ore, coal, data.gas))
    return (ore > 0 and coal > 0) and true or "stop"
  end,
  until_("the four stations light on the board, one by one", function()
    top_up()
    return lit4() == #F4.stations
  end, 10 * 60, function() return serpent.line(fur().lit) end),
  until_("left alone the furnace chokes on its slag", function()
    top_up()
    return fur().choke_start ~= nil
  end, 10 * 60, function()
    local f = fur().furnace
    local slag = f and f.valid and f.get_inventory(defines.inventory.crafter_output).get_item_count("toc-slag") or -1
    return string.format("%d slag in the furnace, %s", slag, tostring(fur().state))
  end),
  -- the slag mill in the gap, fuelled with coal
  function()
    local G = F4.gap
    go(G.x - 3, G.y + 3)
    local e, why = build("toc-slag-mill", G.x, G.y)
    local fuel = 0
    if e then
      if have("coal") < 20 then mine("coal", 50) end
      fuel = hand(e, "coal", 20, defines.inventory.fuel)
    end
    data.mill_tick = game.tick
    rec("a slag mill built in the gap and fuelled", e ~= nil and fuel > 0, why)
    return e and true or "stop"
  end,
  until_("with the mill in the gap the furnace wakes after a minute of the whole line working", function()
    top_up()
    return fur().state == "awake"
  end, 8 * 60, function()
    local S = fur()
    return string.format("%s, %d s together, %d furnace crafts in the minute, %d s since the mill", tostring(S.state),
      S.together or 0, S.crafts or 0, (game.tick - (data.mill_tick or game.tick)) / 60)
  end),
  function()
    local _, g = GOALS.a4_current()
    local after = (game.tick - (data.mill_tick or game.tick)) / 60
    rec("the furnace awake: a minute at least after the mill; the act IV goals go to the furnace control",
      after >= 60 and g ~= nil and g.id == "a4-control", string.format("%d s after the mill, current goal %s, %d gas brought (shortcut)",
        after, tostring(g and g.id), data.gas))
    return true
  end,
  -- 0.12.2, the decision (slice 12): walk to the furnace control; Morwen's question 5 is answered by
  -- clicking its button in the radio, then the control's window: "Finish the work", confirmed
  function()
    local C = F4.control
    go(C.x - 3, C.y + 1)
    data.at_control = game.tick
    return true
  end,
  until_("at the furnace control: m42 asks question 5 and the control's window opens, its choices grey",
    function()
      local f = player().gui.screen.toc_furnace
      local fin = f and f.valid and f.toc_furnace_finish
      return storage.radio.sent.m42 and fin and fin.valid and not fin.enabled
    end, 30, function()
      local f = player().gui.screen.toc_furnace
      return string.format("m42 %s, window %s", tostring(storage.radio.sent.m42), tostring(f and f.valid))
    end),
  function()
    local p = player()
    local box = p.gui.screen.toc_radio and p.gui.screen.toc_radio.inner.toc_ask
    local b = box and box.valid and box.toc_ask_5_a
    rec("question 5 shows its two answers in the radio", b and b.valid and box.toc_ask_5_b and true, "")
    if not (b and b.valid) then return "stop" end
    api.on_gui_click({element = b, player_index = p.index, button = defines.mouse_button_type.left,
      alt = false, control = false, shift = false, name = defines.events.on_gui_click, tick = game.tick})
    return true
  end,
  until_("answered \"Everything.\": m43a, and the control's two choices open", function()
    local f = player().gui.screen.toc_furnace
    local fin = f and f.valid and f.toc_furnace_finish
    return storage.radio.sent.m43a and fin and fin.valid and fin.enabled
  end, 30, function() return tostring(storage.answers and storage.answers[5]) end),
  function()
    local p = player()
    local click = function(el)
      api.on_gui_click({element = el, player_index = p.index, button = defines.mouse_button_type.left,
        alt = false, control = false, shift = false, name = defines.events.on_gui_click, tick = game.tick})
    end
    local function find(el, name)
      if el.name == name then return el end
      for _, c in pairs(el.children) do local r = find(c, name) if r then return r end end
    end
    -- the villages as they stand before the choice ("Give it to the villages" raises each a stage)
    data.stages = {}
    for _, d in ipairs(VIL.DEFS) do
      if VIL.lived(d.id) then data.stages[d.id] = VIL.state(d.id).stage end
    end
    click(p.gui.screen.toc_furnace["toc_furnace_" .. ENDING])
    local confirm = find(p.gui.screen.toc_furnace, "toc_furnace_confirm")
    local undo = confirm and find(p.gui.screen.toc_furnace, "toc_furnace_back")
    rec((ENDING == "villages" and "\"Give it to the villages.\"" or "\"Finish the work.\"")
      .. " asks to confirm (it can't be undone) before anything happens",
      confirm ~= nil and undo ~= nil and storage.act4.ending == nil, "")
    if not confirm then return "stop" end
    click(confirm)
    return true
  end,
  only("finish", function()
    local f = player().force
    local plates = 0
    for _, id in ipairs({"adv-2", "lds-2", "iron-x", "steel-x", "circuit-x", "plastic-x", "adv-x", "lds-x"}) do
      local pl = storage.records.plates[id]
      if pl and pl.state == "counting" then plates = plates + 1 end
    end
    local _, g = GOALS.a4_current()
    -- 0.13.0: the act IV goals go on to the epilogue's, the old launch pad first
    local ok = storage.act4.ending == "finish" and f.technologies["quality-module"].researched
      and storage.villages_frozen ~= nil and plates == 8 and g ~= nil and g.id == "ep-pad"
    rec("confirmed: Finish the work; the Quality module key back, the villages frozen, the last plates counting, the goals on to the old launch pad",
      ok, string.format("ending %s, quality module %s, frozen %s, %d of 8 plates counting, goal %s", tostring(storage.act4.ending),
        tostring(f.technologies["quality-module"].researched), tostring(storage.villages_frozen ~= nil), plates, tostring(g and g.id)))
    data.decided_crafts = fur().furnace and fur().furnace.valid and fur().furnace.products_finished or -1
    return true
  end),
  only("finish", until_("the furnace burns on after the decision", function()
    top_up()
    local e = fur().furnace
    return e and e.valid and e.products_finished >= (data.decided_crafts or 0) + 3
  end, 3 * 60, function()
    local e = fur().furnace
    return tostring(e and e.valid and e.products_finished)
  end)),
  -- 0.14.0: "Give it to the villages": each lived-in village a stage up at once (Trust at its last),
  -- the villages not frozen, and the crew takes the furnace and its stoves down after a minute
  only("villages", function()
    local f = player().force
    local plates = 0
    for _, id in ipairs({"adv-2", "lds-2", "iron-x", "steel-x", "circuit-x", "plastic-x", "adv-x", "lds-x"}) do
      local pl = storage.records.plates[id]
      if pl and pl.state == "counting" then plates = plates + 1 end
    end
    local up, lived, moved = 0, 0, {}
    for id, before in pairs(data.stages) do
      lived = lived + 1
      local now = VIL.state(id).stage
      if now > before or before == #VIL.STAGES then up = up + 1 end
      moved[#moved + 1] = id .. " " .. before .. ">" .. now
    end
    local raised = storage.act4.raised or {}
    local _, g = GOALS.a4_current()
    local ok = storage.act4.ending == "villages" and f.technologies["quality-module"].researched
      and storage.villages_frozen == nil and plates == 8 and lived > 0 and up == lived
      and (raised.up or 0) + (raised.paid or 0) == lived and g ~= nil and g.id == "ep-pad"
      and fur().furnace and fur().furnace.valid
    rec("confirmed: Give it to the villages; the Quality module key back, every lived-in village a stage up (or Trust at its last), not frozen, the last plates counting, the goals on to the old launch pad",
      ok, string.format("ending %s, quality module %s, frozen %s, villages %s (raised %d, paid %d), %d of 8 plates counting, goal %s",
        tostring(storage.act4.ending), tostring(f.technologies["quality-module"].researched), tostring(storage.villages_frozen ~= nil),
        table.concat(moved, ", "), raised.up or 0, raised.paid or 0, plates, tostring(g and g.id)))
    data.decided_tick = game.tick
    return ok and true or "stop"
  end),
  only("villages", until_("the crew takes the furnace and its stoves down a minute after the choice, not before, and leaves rubble", function()
    return storage.act4.crew and storage.act4.crew.done_at ~= nil
  end, 3 * 60, function()
    local c = storage.act4.crew or {}
    return string.format("crew %s, furnace %s", tostring(c.start), tostring(fur().furnace and fur().furnace.valid))
  end)),
  only("villages", function()
    local c = storage.act4.crew
    local R = fur()
    local standing = 0
    for _, e in pairs({R.furnace, R.stoves and R.stoves[1], R.stoves and R.stoves[2]}) do
      if e and e.valid then standing = standing + 1 end
    end
    local C = F4.control
    local rubble = surface().count_entities_filtered{name = {"big-remnants", "medium-remnants"}, position = {C.x, C.y}, radius = 80}
    local after = (c.done_at - c.start) / 60
    rec("the furnace and its stoves gone after the crew's minute, rubble where they stood", standing == 0 and after >= 60
      and (storage.act4.taken_down or 0) == 3 and rubble > 0,
      string.format("%d standing, %d taken down, %d s after the choice, %d remnants near the control", standing,
        storage.act4.taken_down or 0, after, rubble))
    return true
  end),
}

-- 0.11.1: the oil steps run after the act III entry, before the summary (the last step)
local SUMMARY = table.remove(steps)
OIL = (function()
  local out = {OIL[1]}
  out[#out + 1] = lazy(function() return step_smelt("iron-ore", "iron-plate", have("iron-plate") + 1200, "iron for Oil gathering") end)
  out[#out + 1] = lazy(function() return step_smelt("copper-ore", "copper-plate", have("copper-plate") + 300, "copper for Oil gathering") end)
  for _, f in ipairs(research("oil-gathering")) do out[#out + 1] = f end
  for i = 2, #OIL do out[#out + 1] = OIL[i] end
  return out
end)()
for _, f in ipairs(OIL) do steps[#steps + 1] = f end
-- 0.11.2: the close after the oil; 0.12.0: act IV's furnace once inside the gate (before the
-- walk back across the viaduct, CLOSE's last step)
for i = 1, #CLOSE - 1 do steps[#steps + 1] = CLOSE[i] end
for _, f in ipairs(FURNACE) do steps[#steps + 1] = f end
steps[#steps + 1] = CLOSE[#CLOSE]
-- two seconds on the Valley side, so the goals window (once a second) has turned back to act II
steps[#steps + 1] = function()
  data.back_at = data.back_at or game.tick
  if game.tick - data.back_at < 120 then return end
  return true
end
steps[#steps + 1] = SUMMARY

---------------------------------------------------------------------------
-- 0.13.0, the epilogue's first slice (slice 13): after the summary of acts I to IV, the old launch
-- pad and the step up to Upcast Station, as a player does it. The Company's rocket fuel patent
-- (v0.14.3) is researched for real in the pad's drawing office; its red and green packs appear as if
-- made (counted, data.packs). The
-- assembling machine for the gap and the chemical plant for Upcast are handcrafted from smelted
-- plates. Getting in the ready rocket is the console's /toc-board, handed to its handler.
---------------------------------------------------------------------------
local PADL, UPL = LE.pad, LE.upcast
local function pad() return R("launchpad") end
local function upr() return R("upcast") end
local function heard_e(id) for _, l in ipairs(storage.radio.log) do if l.id == id then return true end end return false end
local function goal_id() local _, g = GOALS.a4_current() return g and g.id or "none" end
local function upcast_surface() local p = storage.epilogue and storage.epilogue.platform return p and p.valid and p.surface end
local CHAIN = {"toc-company-rocket-fuel"}
data.packs = {}
local function click(el)
  local p = player()
  api.on_gui_click({element = el, player_index = p.index, button = defines.mouse_button_type.left,
    alt = false, control = false, shift = false, name = defines.events.on_gui_click, tick = game.tick})
end
local EPILOGUE = {
  function()
    local ok = heard_e(T("e1")) and upcast_surface() ~= nil and pad().state == "stirring"
    rec("E1 (" .. T("e1") .. ") on the decision; Upcast Station made in orbit; the old launch pad stirring", ok,
      string.format("%s %s, Upcast %s, pad %s", T("e1"), tostring(heard_e(T("e1"))), tostring(upcast_surface() ~= nil), tostring(pad().state)))
    return ok and true or "stop"
  end,
  function()
    go(PADL.silo.x, PADL.silo.y + 8)
    return true
  end,
  until_("at the old launch pad the goal turns to fuelling the rocket; the gap shows rocket fuel crossed out, its hover names the Company's patent",
    function() return goal_id() == "ep-fuel" and pad().research_sign ~= nil and pad().research_tech == "toc-company-rocket-fuel" end, 10,
    function() return goal_id() end),
  -- v0.14.3: the pad's drawing office, a lab with no power, holds the patent; the goal says where
  function()
    local o = pad().office
    local t = player().force.technologies["toc-company-rocket-fuel"]
    local _, g = GOALS.a4_current()
    local lines = g and g.lines and serpent.line(g.lines(player())) or ""
    local ok = o ~= nil and o.valid and t.enabled and not t.researched and lines:find("ep-fuel-patent", 1, true) ~= nil
    rec("the pad's drawing office stands by the fuel house with the Company's rocket fuel patent; the goal says where", ok,
      string.format("office %s, patent %s/%s", tostring(o and o.valid), tostring(t.enabled), tostring(t.researched)))
    -- researched there, not in the labs by the capsule
    data.labs_kept = data.labs
    data.labs = {o}
    return ok and true or "stop"
  end,
  -- the packs for Rocket fuel and the research before it, as if made in the player's lines (counted)
  function()
    local need = {}
    local f = player().force
    for _, tech in ipairs(CHAIN) do
      if not f.technologies[tech].researched then
        local t = prototypes.technology[tech]
        for _, ing in pairs(t.research_unit_ingredients) do
          need[ing.name] = (need[ing.name] or 0) + t.research_unit_count * ing.amount
        end
      end
    end
    -- and what the labs hold between two researches (the next research counts only what is in hand)
    for item, n in pairs(need) do
      local got = inv().insert{name = item, count = n + #data.labs * 20}
      data.packs[item] = (data.packs[item] or 0) + got
    end
    return true
  end,
}
for _, tech in ipairs(CHAIN) do
  EPILOGUE[#EPILOGUE + 1] = lazy(function()
    if player().force.technologies[tech].researched then return function() return true end end
    return step_research(tech)
  end)
end
EPILOGUE[#EPILOGUE + 1] = function()
  data.labs = data.labs_kept or data.labs
  return true
end
local function addE(...) for _, fn in ipairs({...}) do EPILOGUE[#EPILOGUE + 1] = fn end end
addE(
  lazy(function() return step_smelt("iron-ore", "iron-plate", have("iron-plate") + 160, "iron for the fuel house's machine and the oxidiser plant") end),
  lazy(function() return step_smelt("copper-ore", "copper-plate", have("copper-plate") + 60, "copper for their circuits") end),
  lazy(function() return step_smelt("iron-plate", "steel-plate", have("steel-plate") + 8, "steel for them") end),
  step_craft("assembling-machine-2", 1),
  step_craft("chemical-plant", 1),
  -- the machine in the fuel house's gap, on Rocket fuel (chosen in its window)
  function()
    local G = PADL.gap
    go(G.x, G.y + 4)
    local e, why = build("assembling-machine-2", G.x, G.y)
    if e then e.set_recipe("rocket-fuel") end
    data.fuel_machine = game.tick
    rec("an assembling machine 2 built in the fuel house's gap, on Rocket fuel", e ~= nil and e.get_recipe() ~= nil, why)
    return e and true or "stop"
  end,
  until_("the pad wakes a minute after its fuel reaches it: the Rocket silo key and the ride up come back", function()
    return pad().state == "awake"
  end, 5 * 60, function()
    local P = pad()
    return string.format("%s, %d s, parts %s", tostring(P.state), P.seconds or 0, tostring(P.silo and P.silo.valid and P.silo.rocket_parts))
  end),
  function()
    local f = player().force
    local ok = f.technologies["rocket-silo"].researched and f.technologies["toc-upcast-boarding"].researched
      and goal_id() == "ep-rocket" and (game.tick - data.fuel_machine) / 60 >= 60
    rec("awake: Rocket silo and the boarding permission researched, the goal is to ride the rocket up", ok,
      string.format("rocket silo %s, boarding %s, goal %s, %d s after the machine", tostring(f.technologies["rocket-silo"].researched),
        tostring(f.technologies["toc-upcast-boarding"].researched), goal_id(), (game.tick - data.fuel_machine) / 60))
    return ok and true or "stop"
  end,
  until_("the silo finishes the Company's rocket", function()
    local _, _, ready = EPI.pad.parts()
    return ready
  end, 15 * 60, function() local a, b = EPI.pad.parts() return a .. " of " .. b end),
  -- by the silo for a while: the goal names /toc-board; then the player types it
  function()
    go(PADL.silo.x, PADL.silo.y + 6)
    data.by_silo = data.by_silo or game.tick
    if game.tick - data.by_silo < 12 * 60 then return end
    -- the goal's lines as the act IV window shows them (this run's window is still on act III's
    -- optional goals, so the goal itself is read)
    local _, g = GOALS.a4_current()
    local text = g and g.lines and serpent.line(g.lines()) or ""
    rec("by the ready rocket the goal says how to get in, and names /toc-board", g ~= nil and g.id == "ep-rocket"
      and text:find("ep-board-help", 1, true) ~= nil, text:sub(1, 200))
    local key = EPI.board(player())
    data.boarded = game.tick
    rec("/toc-board by the ready rocket: going up", key == "toc-msg.board-ok", key)
    return key == "toc-msg.board-ok" and true or "stop"
  end,
  until_("E3 as the rocket goes up with the player in it", function() return heard_e("e3") end, 30,
    function() return tostring(storage.epilogue.launched) end),
  until_("the player arrives aboard Upcast Station", function()
    return upcast_surface() ~= nil and player().surface == upcast_surface()
  end, 120, function() return player().surface.name end),
  function()
    local f = player().force
    local title = serpent.line(lib.radio_title())
    local ok = storage.epilogue.arrived ~= nil and f.technologies["toc-upcast-propellant"].researched
      and f.technologies["space-platform"].researched and storage.keys.shown.planets == true
      and title:find("radio-title-upcast", 1, true) ~= nil
    rec("aboard: the station's patent and Space platform, the Planets key shown, the radio says LIVE · Upcast Station", ok,
      string.format("propellant %s, space platform %s, planets key %s, title %s", tostring(f.technologies["toc-upcast-propellant"].researched),
        tostring(f.technologies["space-platform"].researched), tostring(storage.keys.shown.planets), title))
    return ok and true or "stop"
  end,
  -- v0.14.4 (blind round 12): a thruster hovered at once, before E5, as the typical player did; that
  -- hover is remembered and no second one is needed
  function()
    local thr = upr().thrusters[1]
    local ok = pcall(function() player().selected = thr end)
    data.hovered = ok and player().selected == thr
    data.hovered_early = storage.epilogue.thruster_seen
    data.e5_before_hover = heard_e("e5")
    return true
  end,
  until_("E4, then E5 ten seconds later with question 6's two answers in the radio", function()
    local box = player().gui.screen.toc_radio and player().gui.screen.toc_radio.inner.toc_ask
    return heard_e("e4") and heard_e("e5") and box and box.valid and box.toc_ask_6_a ~= nil
  end, 60, function() return tostring(heard_e("e4")) .. "/" .. tostring(heard_e("e5")) end),
  function()
    local box = player().gui.screen.toc_radio.inner.toc_ask
    click(box.toc_ask_6_a)
    data.asked6 = game.tick
    return true
  end,
  -- the thrusters were hovered before E5: E6 comes once "Tell me." is said, with no second hover
  until_("a thruster hovered before E5, the answer given: E6 (e6a) without another hover, and the goal turns to what they're missing", function()
    return heard_e("e6a") and goal_id() == "ep-oxidiser" and game.tick - data.asked6 < 30 * 60
      and storage.epilogue.thruster_seen ~= nil and data.e5_before_hover == false
  end, 4 * 60, function() return string.format("hover set %s (seen %s, E5 before it %s), answer %s, goal %s", tostring(data.hovered),
    tostring(data.hovered_early), tostring(data.e5_before_hover), tostring(storage.answers and storage.answers[6]), goal_id()) end),
  -- a blueprint is refused on Upcast while it is the Company's: its ghosts go
  function()
    local p = player()
    p.clear_cursor()
    p.cursor_stack.set_stack{name = "blueprint"}
    p.cursor_stack.set_blueprint_entities({{entity_number = 1, name = "pipe", position = {0.5, 0.5}}})
    local at = {x = 4.5, y = -2.5}
    pcall(p.build_from_cursor, {position = at})
    local ghosts = upcast_surface().count_entities_filtered{type = "entity-ghost", position = at, radius = 1}
    local said = upr().said_drawing and upr().said_drawing[p.index] ~= nil
    p.clear_cursor()
    rec("a blueprint on Upcast while it is the Company's: its ghost taken away, the floating text says why", ghosts == 0 and said,
      ghosts .. " ghosts, said " .. tostring(said))
    return true
  end,
  -- aboard a platform the player is in the hub (remote view; the character waits inside it, its
  -- inventory beside the hub's): the chemical plant goes from the character's inventory into the
  -- hub, as a player drags it across, and is placed in the gap as a ghost the hub builds from its stores
  function()
    local p = player()
    local hub = storage.epilogue.platform.hub
    local main = p.character and p.character.get_main_inventory()
    local moved = 0
    if main and main.get_item_count("chemical-plant") > 0 then
      moved = hub.insert{name = "chemical-plant", count = 1}
      if moved > 0 then main.remove{name = "chemical-plant", count = moved} end
    end
    p.clear_cursor()
    pcall(function() p.cursor_ghost = "chemical-plant" end)
    local spec = {position = {UPL.gap.x, UPL.gap.y}, direction = defines.direction.north}
    local can = p.can_build_from_cursor(spec)
    pcall(p.build_from_cursor, spec)
    p.clear_cursor()
    local ghost = upcast_surface().find_entities_filtered{ghost_name = "chemical-plant", position = {UPL.gap.x, UPL.gap.y}, radius = 0.6}[1]
    data.plant_try = string.format("into the hub %d, can build %s, ghost %s", moved, tostring(can), tostring(ghost ~= nil))
    rec("aboard: the chemical plant moved into the hub and placed in the gap (a ghost the hub builds)", moved == 1 and can,
      data.plant_try)
    return (moved == 1 and can) and true or "stop"
  end,
  until_("the chemical plant stands in Upcast's gap (the hub builds it)", function()
    local e = upcast_surface().find_entities_filtered{name = "chemical-plant", position = {UPL.gap.x, UPL.gap.y}, radius = 0.6}[1]
    if e and not data.plant then data.plant = e; pcall(e.set_recipe, "thruster-oxidizer") end
    return e ~= nil
  end, 120, function() return data.plant_try or "" end),
  until_("on Thruster oxidiser it wakes Upcast after a minute running; the thrusters fill with oxidiser", function()
    return upr().state == "awake"
  end, 5 * 60, function()
    local U = upr()
    return string.format("%s, %d s, %d cycles in the minute, recipe %s", tostring(U.state), U.seconds or 0, EPI.upcast.cycles(),
      tostring(data.plant and data.plant.valid and data.plant.get_recipe() and data.plant.get_recipe().name))
  end),
  until_("Upcast awake: oxidiser in the thrusters; E7 and the goal turns to the ending's work (the Company's drawing, or the wings)", function()
    return EPI.upcast.oxidiser() > 0 and heard_e(T("e7")) and goal_id() == (ENDING == "villages" and "ep-villages" or "ep-finish")
  end, 60, function()
    local packs = {}
    for k, n in pairs(data.packs) do packs[#packs + 1] = k .. " " .. n end
    return string.format("oxidiser %d, %s %s, goal %s; packs as if made (counted): %s", EPI.upcast.oxidiser(), T("e7"),
      tostring(heard_e(T("e7"))), goal_id(), table.concat(packs, ", "))
  end),
  from_only("finish"),
  -- 0.13.1 (slice 14): "Finish the work" in orbit, the flight and Nauvis
  function()
    local us = upcast_surface()
    local ghosts = us.count_entities_filtered{name = "entity-ghost"}
    local t = EPI.endings.drawing()
    local tiles = t + us.count_entities_filtered{name = "tile-ghost"}
    local ok = ghosts == EPI.endings.DRAW.panels + EPI.endings.DRAW.turrets and tiles == EPI.endings.DRAW.tiles
    rec("the Company's drawing marked out on the wing tips: 170 tiles, 12 panels and 4 turrets to build", ok,
      string.format("%d entity ghosts, %d tiles laid or marked", ghosts, tiles))
    return ok and true or "stop"
  end,
  -- with Finish, the player's own blueprints are still refused once Upcast is awake (until Nauvis)
  function()
    local p = player()
    p.clear_cursor()
    p.cursor_stack.set_stack{name = "blueprint"}
    p.cursor_stack.set_blueprint_entities({{entity_number = 1, name = "pipe", position = {0.5, 0.5}}})
    local at = {x = 4.5, y = -3.5}
    upr().said_drawing = nil
    pcall(p.build_from_cursor, {position = at})
    local ghosts = upcast_surface().count_entities_filtered{type = "entity-ghost", position = at, radius = 1}
    local said = upr().said_drawing and upr().said_drawing[p.index] ~= nil
    p.clear_cursor()
    rec("Finish the work: a blueprint on the awake station is still refused (the Company's drawing only, until Nauvis)",
      ghosts == 0 and said, ghosts .. " ghosts, said " .. tostring(said))
    return true
  end,
  -- a schedule before the drawing is done: the hub's schedule set as its window sets it; Upcast stays
  function()
    local plat = storage.epilogue.platform
    plat.schedule = {current = 1, records = {{station = "nauvis"}}}
    plat.paused = false
    data.early_schedule = game.tick
    return true
  end,
  until_("a schedule before the drawing is done: Upcast stays in the Valley's orbit and the goal says it won't leave", function()
    if game.tick - data.early_schedule < 3 * 60 then return false end
    local plat = storage.epilogue.platform
    local _, g = GOALS.a4_current()
    local lines = g and g.lines and serpent.line(g.lines()) or ""
    return plat.paused and plat.space_location ~= nil and plat.space_location.name == "toc-valley"
      and lines:find("ep-wont-leave", 1, true) ~= nil
  end, 30, function()
    local plat = storage.epilogue.platform
    return string.format("paused %s, at %s, state %d", tostring(plat.paused), tostring(plat.space_location and plat.space_location.name), plat.state)
  end),
  -- the drawing's pieces come up from the ground as if made in the player's lines and sent up by the
  -- pad's rocket (counted, data.drawing); the player moves them into the hub as the chemical plant
  function()
    local p = player()
    local main = p.character and p.character.get_main_inventory()
    data.drawing = {}
    local hub = storage.epilogue.platform.hub
    local moved = {}
    for _, it in ipairs({{"space-platform-foundation", 170}, {"solar-panel", 12}, {"gun-turret", 4}}) do
      local got = main.insert{name = it[1], count = it[2]}
      data.drawing[it[1]] = got
      local n = hub.insert{name = it[1], count = got}
      if n > 0 then main.remove{name = it[1], count = n} end
      moved[#moved + 1] = it[1] .. " " .. n
    end
    rec("the drawing's pieces moved from the character into the hub", true, table.concat(moved, ", ")
      .. " (as if made below and sent up by rocket, counted)")
    return true
  end,
  -- the schedule set too early is still there: done, Upcast leaves on it at once
  until_("the hub builds the Company's drawing; done, Upcast leaves on the schedule it has", function()
    return storage.epilogue.work_done ~= nil and (goal_id() == "ep-schedule" or storage.epilogue.departed ~= nil)
  end, 5 * 60, function()
    local t, pn, g = EPI.endings.drawing()
    local s = storage.epilogue
    local plat = s.platform
    local us = upcast_surface()
    local inv = plat.hub.get_inventory(defines.inventory.hub_main)
    return string.format("%d tiles, %d panels, %d turrets, goal %s; phase %s, won %s, departed %s, state %d, at %s, paused %s; tile ghosts %d, ghosts %d; hub has %d foundation, %d panels, %d turrets",
      t, pn, g, goal_id(), tostring(s.phase), tostring(s.won), tostring(s.departed), plat.state,
      tostring(plat.space_location and plat.space_location.name), tostring(plat.paused),
      us.count_entities_filtered{name = "tile-ghost"}, us.count_entities_filtered{name = "entity-ghost"},
      inv.get_item_count("space-platform-foundation"), inv.get_item_count("solar-panel"), inv.get_item_count("gun-turret"))
  end),
  end_only,
  -- 0.14.0 (slice 15): "Give it to the villages" in orbit: the ten wing frames taken down by the hub
  -- (marked with a deconstruction planner, as a player drags one over them), a pod to each lived-in
  -- village from the panel beside the hub's window, Morwen's own pod to Saint Orrin, then Nauvis
  from_only("villages"),
  function()
    local us = upcast_surface()
    local U = upr()
    local minable, frames = 0, 0
    for _, e in pairs(U.frames or {}) do
      if e.valid then
        frames = frames + 1
        if e.minable then minable = minable + 1 end
      end
    end
    local ghosts = us.count_entities_filtered{name = {"entity-ghost", "tile-ghost"}}
    local ok = ghosts == 0 and frames == 10 and minable == 10
    rec("Give it to the villages: no drawing on the wings; the ten wing frames can come down", ok,
      string.format("%d ghosts, %d frames, %d of them minable", ghosts, frames, minable))
    return ok and true or "stop"
  end,
  -- with the villages' ending the station is the player's once awake: a blueprint stays
  function()
    local p = player()
    p.clear_cursor()
    p.cursor_stack.set_stack{name = "blueprint"}
    p.cursor_stack.set_blueprint_entities({{entity_number = 1, name = "pipe", position = {0.5, 0.5}}})
    local at = {x = 4.5, y = -3.5}
    upr().said_drawing = nil
    pcall(p.build_from_cursor, {position = at})
    local us = upcast_surface()
    local g = us.find_entities_filtered{type = "entity-ghost", position = at, radius = 1}
    local kept = #g
    for _, e in pairs(g) do e.destroy() end
    p.clear_cursor()
    rec("Give it to the villages: a blueprint on the awake station stays (it is the player's now)", kept == 1,
      kept .. " ghosts kept")
    return true
  end,
  -- the deconstruction planner dragged over each frame
  function()
    local p = player()
    local us = upcast_surface()
    p.clear_cursor()
    p.cursor_stack.set_stack{name = "deconstruction-planner"}
    local marked = 0
    for _, e in pairs(upr().frames or {}) do
      if e.valid then
        local b = e.bounding_box
        us.deconstruct_area{area = {{b.left_top.x + 0.1, b.left_top.y + 0.1}, {b.right_bottom.x - 0.1, b.right_bottom.y - 0.1}},
          force = p.force, player = p, item = p.cursor_stack}
        if e.valid and e.to_be_deconstructed() then marked = marked + 1 end
      end
    end
    p.clear_cursor()
    rec("the deconstruction planner over the ten frames marks them", marked == 10, marked .. " marked")
    return marked == 10 and true or "stop"
  end,
  until_("the hub takes the frames down into ten wing sections", function()
    return EPI.endings.sections() >= 10
  end, 4 * 60, function() return EPI.endings.sections() .. " sections in the hub" end),
  -- the drop panel beside the hub's window: one button a village, pressed in turn
  function()
    local p = player()
    local f = p.gui.relative.toc_upcast_drop
    local wanted = EPI.endings.pods_needed()
    if not (f and f.valid) then
      rec("the drop panel beside the hub's window", false, "no panel")
      return "stop"
    end
    data.pod_stages = data.pod_stages or {}
    local sent = 0
    for _ in pairs(storage.epilogue.pods or {}) do sent = sent + 1 end
    if sent >= wanted then
      local names = {}
      for id in pairs(data.pod_stages) do names[#names + 1] = id end
      table.sort(names)
      local waiting = 0
      for _, q in pairs(storage.epilogue.pods) do if q.queued then waiting = waiting + 1 end end
      data.waited = waiting
      rec("the drop panel: a pod to each lived-in village; past the hub's three hatches they wait for one", sent == wanted
        and waiting == math.max(0, wanted - 3),
        string.format("%d of %d pods sent (%s), %d waiting for a hatch, %d sections in the hub", sent, wanted, table.concat(names, ", "),
          waiting, EPI.endings.sections()))
      return true
    end
    for _, b in pairs(f.rows.children) do
      local id = b.valid and b.tags and b.tags.toc_drop
      if id and b.enabled and not data.pod_stages[id] then
        data.pod_stages[id] = VIL.state(id).stage
        click(b)
        return
      end
    end
    data.drop_wait = (data.drop_wait or 0) + 1
    if data.drop_wait > 600 then
      local seen = {}
      for _, b in pairs(f.rows.children) do
        seen[#seen + 1] = b.valid and (b.type == "button" and ("[" .. tostring(b.tags.toc_drop) .. " " .. tostring(b.enabled) .. "]")
          or serpent.line(b.caption)) or "?"
      end
      rec("the drop panel: a pod to each lived-in village", false, string.format("%d of %d sent, %d sections, villages %s; panel: %s",
        sent, wanted, EPI.endings.sections(), table.concat(EPI.endings.villages(), ","), table.concat(seen, " ")))
      return "stop"
    end
  end,
  until_("the pods land on each village's spot, the waiting ones too: a hall from the wing, the village a stage up (or Trust at its last), two sections each", function()
    if EPI.endings.landed() < EPI.endings.pods_needed() then return false end
    if EPI.endings.sections() ~= 10 - 2 * EPI.endings.pods_needed() then return false end
    for id, before in pairs(data.pod_stages) do
      local p = storage.epilogue.pods[id]
      if not (p and p.hall and p.hall.valid) then return false end
      if not (VIL.state(id).stage > before or before == #VIL.STAGES) then return false end
    end
    return true
  end, 4 * 60, function()
    local t = {}
    for id, before in pairs(data.pod_stages or {}) do
      local p = storage.epilogue.pods[id]
      t[#t + 1] = string.format("%s %d>%d %s", id, before, VIL.state(id).stage, tostring(p and p.landed and "landed" or "falling"))
    end
    return table.concat(t, ", ")
  end),
  until_("after the last village's pod Morwen goes down to Saint Orrin: Relay 7 empty, the radio LIVE · Saint Orrin harbour, the goal asks for a schedule", function()
    local s = storage.epilogue
    local U = upr()
    return s.morwen ~= nil and s.morwen.landed ~= nil and U.relay ~= nil and U.relay.valid and U.relay.name == "toc-relay-seven-empty"
      and serpent.line(lib.radio_title()):find("radio-title-orrin", 1, true) ~= nil and s.phase == "go" and goal_id() == "ep-schedule"
  end, 4 * 60, function()
    local s = storage.epilogue
    return string.format("morwen %s, phase %s, goal %s, title %s", tostring(s.morwen and s.morwen.landed), tostring(s.phase), goal_id(),
      serpent.line(lib.radio_title()))
  end),
  end_only,
  function()
    local plat = storage.epilogue.platform
    plat.schedule = {current = 1, records = {{station = "nauvis"}}}
    data.scheduled = game.tick
    return true
  end,
  until_("a schedule to Nauvis: Upcast sets off, E8, the goal counts the km to Nauvis", function()
    local _, g = GOALS.a4_current()
    local lines = g and g.lines and serpent.line(g.lines()) or ""
    return heard_e(T("e8")) and goal_id() == "ep-flight" and lines:find("ep-km", 1, true) ~= nil
  end, 60, function() return string.format("state %d, goal %s", storage.epilogue.platform.state, goal_id()) end),
  until_("Upcast reaches Nauvis: E9, the Planets key, the plate by the hub; with Finish the drawing came through the rocks (a panel or a turret may go)", function()
    local f = player().force
    local _, pn, g = EPI.endings.drawing()
    local drawn = ENDING == "villages" or (pn >= EPI.endings.DRAW.panels - 1 and g >= EPI.endings.DRAW.turrets - 1)
    return storage.epilogue.won ~= nil and heard_e(T("e9")) and not heard_e(ENDING == "villages" and "e9f" or "e9v")
      and f.technologies["planet-discovery-vulcanus"].researched
      and storage.epilogue.plate ~= nil and storage.epilogue.plate.valid and drawn
  end, 8 * 60, function()
    local plat = storage.epilogue.platform
    local t, pn, g = EPI.endings.drawing()
    return string.format("state %d, km %s, drawing at the end %d tiles, %d panels, %d turrets", plat.state,
      tostring(EPI.endings.km_left()), t, pn, g)
  end),
  until_("the victory screen, and the game goes on (free play)", function()
    return storage.epilogue.screen ~= nil and storage.epilogue.screen_ok == true and game.finished_but_continuing
  end, 30, function() return tostring(storage.epilogue.screen) .. " ok " .. tostring(storage.epilogue.screen_ok) .. " "
    .. tostring(game.finished_but_continuing) end),
  function()
    local silent = EPI.victory.silences()
    local last = EPI.victory.last_word()
    local ok = (last == "e9q") == heard_e("e9q") and (last == "e9r") == heard_e("e9r") and (silent >= 4) == (last ~= nil)
    local drew = {}
    for k, n in pairs(data.drawing or {}) do drew[#drew + 1] = k .. " " .. n end
    rec("Morwen's last word: with four or more silences e9q, or e9r if questions 5 and 6 were answered; none with fewer", ok,
      string.format("%d silences, last word %s, e9q %s, e9r %s; goal %s; drawing pieces as if made (counted): %s", silent, tostring(last),
        tostring(heard_e("e9q")), tostring(heard_e("e9r")), goal_id(), table.concat(drew, ", ")))
    return true
  end
)
for _, fn in ipairs(EPILOGUE) do steps[#steps + 1] = fn end

function M.start(a)
  api = a
  -- the bootstrap runs right after the start check
  for i = #BOOT, 1, -1 do table.insert(steps, 2, BOOT[i]) end
  -- 0.14.0: the ending this run plays; the other's steps go
  ENDING = a.ending or "finish"
  local kept, range = {}, nil
  for _, fn in ipairs(steps) do
    if type(fn) == "table" then range = fn.from ~= "end" and fn.from or nil
    elseif (range == nil or range == ENDING) and (ONLY[fn] == nil or ONLY[fn] == ENDING) then kept[#kept + 1] = fn end
  end
  steps = kept
  log("TOC-PLAY note ending " .. ENDING .. ", " .. #steps .. " steps")
  script.on_nth_tick(1, function()
    if cur > #steps then return end
    if game.tick < wait_until then return end
    local ok, r = pcall(steps[cur])
    if not ok then
      rec("step " .. cur, false, tostring(r))
      r = "stop"
    end
    if r == "stop" then finish(); cur = #steps + 1
    elseif r then
      cur = cur + 1
      t_step = 0
      wait_until = game.tick + 30
      if cur > #steps then finish() end
    end
  end)
end

return M
