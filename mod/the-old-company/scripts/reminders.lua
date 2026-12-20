-- Reminders (apuesta, 17 Dec 2026, Claude, after the round-4 blind playtests): short notes in
-- the chat, and an alert where it helps, when something the player left running has stopped
-- and nothing in the game says so. Not the radio: Morwen never explains a mechanic.
--  * Mining drills whose ore has run out (both playtests lost their power or their bricks to
--    thin patch edges and found out much later), and burner drills whose fuel has (0.9.10).
--  * A village's goods shed with none of a good it has been getting, for 5 minutes.
--  * Research that has not moved for 10 minutes (labs short of packs or power), or no research
--    for 10 minutes while the player carries science packs.
--  * The player's power (0.10.1): boilers out of fuel or water, steam engines with no steam,
--    and machines running slow for want of power (round 8: a veteran's base went dark twice and
--    nothing said so; he lost 8 minutes of science before he noticed).
--  * Labs out of science packs (0.11.3): labs that were researching and have stood 2 minutes with
--    none of the packs the research needs, naming where (round 9: the base's labs ran dry and
--    research stood at 84 % for 10 minutes before anyone noticed).
-- Checked every 10 s, cheaply. Off with the per-player setting toc-reminders.
-- Words: locale/*/ui.cfg, section [toc-remind].
local lib = require("scripts.lib")
local village = require("scripts.act2.village")

local M = {}

M.DRY_MIN = 5        -- minutes a shed may stand empty of a good before the note
M.RESEARCH_MIN = 10  -- minutes research may stand still before the note
local MAX_PENDING = 400
local MAX_ALERTS = 12

local function st()
  storage.reminders = storage.reminders or {}
  local s = storage.reminders
  s.depleted = s.depleted or {}
  s.drills = s.drills or {}   -- unit_number -> drill with an alert up
  s.dry = s.dry or {}         -- "village/good" -> tick it went empty (or true once said)
  return s
end

local function wanted(player)
  local ok, v = pcall(function() return player.mod_settings["toc-reminders"].value end)
  return not ok or v ~= false
end

local function each_player(fn)
  for _, player in pairs(game.connected_players) do
    if wanted(player) then fn(player) end
  end
end

local function note(player, text)
  lib.print(player, {"", "[color=0.6,0.6,0.6][", {"mod-name.the-old-company"}, "] ", text, "[/color]"})
end

local function gps(pos)
  return ("[gps=%d,%d,%s]"):format(math.floor(pos.x), math.floor(pos.y), lib.SURFACE)
end

---------------------------------------------------------------------------
-- Ore run out under the player's drills
---------------------------------------------------------------------------
-- on_resource_depleted: a tile of ore is gone; the drills round it are looked at later.
function M.on_resource_depleted(event)
  local e = event.entity
  if not (e and e.valid and e.surface.name == lib.SURFACE) then return end
  local s = st()
  if #s.depleted < MAX_PENDING then s.depleted[#s.depleted + 1] = {x = e.position.x, y = e.position.y, ore = e.name} end
end

-- The ore by its name in the game ("Coal"), or "ore" when unknown.
local function ore_name(name)
  local ok, ls = pcall(function() return prototypes.entity[name].localised_name end)
  if ok and ls then return ls end
  return {"toc-remind.ore"}
end

-- Where a place is from the player: "140 tiles north-east of you" (since 0.9.9: the map link
-- alone showed as "near ." where rich text is not drawn, as in a round-5 playtest).
local COMPASS = {"north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"}
local function where(player, pos)
  local p = player.position
  local dx, dy = pos.x - p.x, pos.y - p.y
  local d = math.sqrt(dx * dx + dy * dy)
  if d < 16 then return {"toc-remind.here"} end
  local k = math.floor(((math.atan2(dx, -dy) / (2 * math.pi)) % 1) * 8 + 0.5) % 8 + 1
  return {"toc-remind.from-you", math.floor(d), {"toc-remind.dir-" .. COMPASS[k]}}
end
M.where = where

local function ore_out(drill)
  return drill.valid and drill.status == defines.entity_status.no_minable_resources
end

local function check_drills(s, surface)
  -- drills with an alert up: gone, or working again (ore under another corner), drop the alert
  for k, d in pairs(s.drills) do
    if not d.valid then
      s.drills[k] = nil
    elseif not ore_out(d) then
      s.drills[k] = nil
      each_player(function(player) pcall(player.remove_alert, {entity = d}) end)
    end
  end
  if #s.depleted == 0 then return end
  local found, ore = {}, nil
  for _, p in ipairs(s.depleted) do
    local ok, list = pcall(surface.find_entities_filtered, {position = p, radius = 3.5, type = "mining-drill", force = "player"})
    for _, d in pairs(ok and list or {}) do
      if d.unit_number and not s.drills[d.unit_number] and ore_out(d) then
        s.drills[d.unit_number] = d
        found[#found + 1] = d
        ore = ore or p.ore
      end
    end
  end
  s.depleted = {}
  if #found == 0 then return end
  each_player(function(player)
    note(player, {"toc-remind.ore-out", #found, ore_name(ore), where(player, found[1].position), gps(found[1].position)})
    for i = 1, math.min(#found, MAX_ALERTS) do
      local d = found[i]
      local icon = prototypes.item[d.name] and {type = "item", name = d.name} or {type = "virtual", name = "signal-info"}
      pcall(player.add_custom_alert, d, icon, {"toc-remind.alert-ore-out"}, true)
    end
  end)
end

---------------------------------------------------------------------------
-- Burner mining drills out of fuel (apuesta, 18 Dec 2026, Claude: round 6 read "run out of
-- Coal" on drills standing on coal as their fuel; the ore note now says it is the ore, and this
-- one says when it is the fuel). A drill that had fuel and burnt it, said once until it burns
-- again; drills never fuelled say nothing. Looked at once a minute (a search of the surface, a
-- strip every 10 s).
---------------------------------------------------------------------------
M.FUEL_EVERY = 6 -- in 10-second ticks

-- What the minute's checks look at (v0.14.5, docs/rendimiento.md): one search for the four kinds,
-- spread over the minute a strip of the map at a time, one strip every 10 s. A search of the whole
-- Valley costs about 20 ms whatever it looks for (its 15,000 chunks and 200,000 trees), and there
-- were four in the same tick, and a fifth for the machines short of power: 150 ms on a big base,
-- a stutter once a minute. A map with no edges (not the Valley) is searched whole, once a minute.
local SCANNED = {"mining-drill", "boiler", "generator", "lab"}

local function empty_found()
  local by = {}
  for _, t in ipairs(SCANNED) do by[t] = {} end
  return by
end

-- Strip i of n (1..n) of the surface, by y: what of the four kinds stands in it goes into by.
local function scan_strip(surface, i, n, by)
  local mgs = surface.map_gen_settings
  local w, h = mgs.width or 0, mgs.height or 0
  local filter = {type = SCANNED, force = "player"}
  local y1, y2
  if w > 0 and h > 0 and w < 100000 and h < 100000 then
    y1 = i == 1 and -h / 2 - 64 or -h / 2 + (i - 1) * h / n
    y2 = i == n and h / 2 + 64 or -h / 2 + i * h / n
    filter.area = {{-w / 2 - 64, y1}, {w / 2 + 64, y2}}
  elseif i < n then
    return true
  end
  local ok, list = pcall(surface.find_entities_filtered, filter)
  if not ok then return false end
  for _, e in pairs(list) do
    local t = by[e.type]
    -- one that crosses the strip's edge is the strip's where its centre is
    if t and (not y1 or (e.position.y >= y1 and e.position.y < y2)) then t[#t + 1] = e end
  end
  return true
end

-- All of it at once (the checks' own fallback when called on their own).
local function scan(surface)
  local by = empty_found()
  if not scan_strip(surface, 1, 1, by) then return nil end
  return by
end
M.scan = scan

local function check_fuel(s, surface)
  s.fuel_n = (s.fuel_n or 0) + 1
  -- a minute starts with its first strip (also in a save from before the strips)
  if s.fuel_n == 1 or not s.found then
    s.fuel_n, s.found = 1, empty_found()
  end
  -- this 10 s's strip; the checks once the minute's strips are all in
  if not scan_strip(surface, math.min(s.fuel_n, M.FUEL_EVERY), M.FUEL_EVERY, s.found) then s.found = nil end
  if s.fuel_n < M.FUEL_EVERY then return end
  s.fuel_n = 0
  local found = s.found
  s.found = nil
  if not found then return end
  -- what went in the minute is gone from the lists
  for t, list in pairs(found) do
    local live = {}
    for _, e in ipairs(list) do if e.valid then live[#live + 1] = e end end
    found[t] = live
  end
  if M.check_power then pcall(M.check_power, s, surface, found) end
  if M.check_labs then pcall(M.check_labs, s, surface, found) end
  s.fuelled = s.fuelled or {} -- unit_number -> true (had fuel) or "said"
  local list = found["mining-drill"]
  local out, seen = {}, {}
  for _, d in pairs(list) do
    local burner = d.burner
    if burner then
      local k = d.unit_number
      seen[k] = true
      local empty = d.status == defines.entity_status.no_fuel
      if not empty then
        if s.fuelled[k] == "said" then each_player(function(player) pcall(player.remove_alert, {entity = d}) end) end
        s.fuelled[k] = true
      elseif s.fuelled[k] == true then
        s.fuelled[k] = "said"
        out[#out + 1] = d
      end
    end
  end
  for k in pairs(s.fuelled) do if not seen[k] then s.fuelled[k] = nil end end
  if #out == 0 then return end
  each_player(function(player)
    note(player, {"toc-remind.fuel-out", #out, where(player, out[1].position), gps(out[1].position)})
    for i = 1, math.min(#out, MAX_ALERTS) do
      pcall(player.add_custom_alert, out[i], {type = "item", name = "coal"}, {"toc-remind.alert-fuel-out"}, true)
    end
  end)
end
M.check_fuel = check_fuel

---------------------------------------------------------------------------
-- The player's power (apuesta, 18 Dec 2026, Claude, after blind round 8: the veteran's base
-- power died twice, once with the coal under the boilers' drills mined out and once with
-- electric inserters feeding the boilers, and nothing said so). Looked at once a minute, with
-- the fuel check: boilers that had worked and now have no fuel or no water, steam engines that
-- had worked and now have no steam, and machines running slow or stopped for want of power
-- while the steam engines run flat out. Each said once, naming where, until it works again.
---------------------------------------------------------------------------
M.SHORT_MIN = 3 -- machines short of power before the note (one may just be starting up)
-- not inserters (v0.14.5): one short of power stands by a machine that is too, and in a big base
-- they are two in three of these
local CONSUMERS = {"lab", "assembling-machine", "mining-drill", "furnace", "pump", "radar", "roboport"}

-- Is one of these generators giving all it can? A network short of power has every generator on
-- it at full output, so while none is the machines are not looked at (v0.14.5: that search of
-- the surface, and the status of every machine in it, was 100 ms on a big base, once a minute).
local function flat_out(engines)
  for _, g in pairs(engines) do
    local ok, full = pcall(function()
      return g.energy_generated_last_tick >= 0.99 * g.prototype.get_max_energy_production(g.quality)
    end)
    if not ok or full then return true end
  end
  return false
end
M.flat_out = flat_out

local function first_where(list)
  return list[1] and list[1].position
end

local function check_power(s, surface, found)
  s.power = s.power or {boilers = {}, engines = {}}
  local P = s.power
  found = found or scan(surface)
  if not found then return end
  local boilers, engines = found.boiler, found.generator
  local fuel, water, steam, seen = {}, {}, {}, {}
  for _, b in pairs(boilers) do
    local k = b.unit_number
    seen[k] = true
    local st = b.status
    local bad = (st == defines.entity_status.no_fuel and "fuel") or (st == defines.entity_status.no_input_fluid and "water") or nil
    if not bad then
      if P.boilers[k] == "said" then each_player(function(player) pcall(player.remove_alert, {entity = b}) end) end
      if st == defines.entity_status.working or st == defines.entity_status.output_full then P.boilers[k] = true end
    elseif P.boilers[k] == true then
      P.boilers[k] = "said"
      if bad == "fuel" then fuel[#fuel + 1] = b else water[#water + 1] = b end
    end
  end
  for _, g in pairs(engines) do
    local k = g.unit_number
    seen[k] = true
    local st = g.status
    if st ~= defines.entity_status.no_input_fluid then
      if P.engines[k] == "said" then each_player(function(player) pcall(player.remove_alert, {entity = g}) end) end
      if st == defines.entity_status.working then P.engines[k] = true end
    elseif P.engines[k] == true then
      P.engines[k] = "said"
      steam[#steam + 1] = g
    end
  end
  for k in pairs(P.boilers) do if not seen[k] then P.boilers[k] = nil end end
  for k in pairs(P.engines) do if not seen[k] then P.engines[k] = nil end end
  -- engines starved because their boilers went out: one note, about the boilers
  local said_boilers = #fuel + #water > 0
  if #fuel > 0 then
    each_player(function(player)
      local at = first_where(fuel)
      note(player, {"toc-remind.power-fuel", #fuel, where(player, at), gps(at)})
      for i = 1, math.min(#fuel, MAX_ALERTS) do
        pcall(player.add_custom_alert, fuel[i], {type = "item", name = "coal"}, {"toc-remind.alert-power"}, true)
      end
    end)
  end
  if #water > 0 then
    each_player(function(player)
      local at = first_where(water)
      note(player, {"toc-remind.power-water", #water, where(player, at), gps(at)})
      for i = 1, math.min(#water, MAX_ALERTS) do
        pcall(player.add_custom_alert, water[i], {type = "fluid", name = "water"}, {"toc-remind.alert-power"}, true)
      end
    end)
  end
  if #steam > 0 and not said_boilers then
    each_player(function(player)
      local at = first_where(steam)
      note(player, {"toc-remind.power-steam", #steam, where(player, at), gps(at)})
      for i = 1, math.min(#steam, MAX_ALERTS) do
        pcall(player.add_custom_alert, steam[i], {type = "fluid", name = "steam"}, {"toc-remind.alert-power"}, true)
      end
    end)
  end
  -- short of power: machines slow or stopped for want of it, on networks with power at all
  if #engines == 0 or not flat_out(engines) then P.short = nil return end
  local okc, list = pcall(surface.find_entities_filtered, {type = CONSUMERS, force = "player"})
  if not okc then return end
  local short = {}
  for _, e in pairs(list) do
    local st = e.status
    if st == defines.entity_status.low_power then short[#short + 1] = e end
  end
  if #short < M.SHORT_MIN then
    P.short = nil
    return
  end
  if P.short then return end
  P.short = true
  each_player(function(player)
    local at = first_where(short)
    note(player, {"toc-remind.power-short", #short, where(player, at), gps(at)})
  end)
end
M.check_power = check_power

---------------------------------------------------------------------------
-- Labs out of science packs (apuesta, 19 Dec 2026, Claude, after blind round 9). Looked at once a
-- minute with the power: a lab that has worked and now has none of the packs the current
-- research needs, for LABS_MIN minutes, is said once (all such labs in one note, naming where the
-- first stands), and not again until it has worked again; at most one note every LABS_GAP min.
---------------------------------------------------------------------------
M.LABS_MIN, M.LABS_GAP = 2, 10

local function check_labs(s, surface, found)
  s.labs = s.labs or {}
  local L = s.labs
  local cur = game.forces["player"].current_research
  found = found or scan(surface)
  if not found then return end
  local labs = found.lab
  local starved, seen = {}, {}
  for _, l in pairs(labs) do
    local k = l.unit_number
    seen[k] = true
    local st = l.status
    if st == defines.entity_status.working then
      if L[k] == "said" then each_player(function(player) pcall(player.remove_alert, {entity = l}) end) end
      L[k] = true
    elseif cur and st == defines.entity_status.missing_science_packs then
      if L[k] == true then
        L[k] = game.tick
      elseif type(L[k]) == "number" and game.tick - L[k] >= M.LABS_MIN * 3600 then
        starved[#starved + 1] = l
      end
    end
  end
  for k in pairs(L) do if not seen[k] then L[k] = nil end end
  if #starved == 0 or game.tick - (s.labs_said or -1e9) < M.LABS_GAP * 3600 then return end
  s.labs_said = game.tick
  for _, l in ipairs(starved) do L[l.unit_number] = "said" end
  each_player(function(player)
    local at = starved[1].position
    note(player, {"toc-remind.labs-starved", #starved, cur.localised_name, where(player, at), gps(at)})
    for i = 1, math.min(#starved, MAX_ALERTS) do
      pcall(player.add_custom_alert, starved[i], {type = "item", name = "automation-science-pack"}, {"toc-remind.alert-labs"}, true)
    end
  end)
end
M.check_labs = check_labs

---------------------------------------------------------------------------
-- A village's shed empty of a good it has been getting
---------------------------------------------------------------------------
local function check_villages(s)
  for _, d in ipairs(village.DEFS) do
    local v = village.state(d.id)
    if v.built and v.depot and v.depot.valid then
      local inv = v.depot.get_inventory(defines.inventory.chest)
      for _, g in ipairs(village.stage_of(d.id, v.stage).goods) do
        local k = d.id .. "/" .. g
        local ok, n = pcall(function() return inv.get_item_count(g) end)
        n = ok and n or 0
        if n > 0 or (v.used[g] or 0) == 0 then
          if s.dry[k] == true then
            each_player(function(player) pcall(player.remove_alert, {entity = v.depot}) end)
          end
          s.dry[k] = nil
        elseif s.dry[k] == nil then
          s.dry[k] = game.tick
        elseif s.dry[k] ~= true and game.tick - s.dry[k] >= M.DRY_MIN * 3600 then
          s.dry[k] = true
          each_player(function(player)
            note(player, {"toc-remind.shed-dry", {"toc-place." .. d.id}, village.item_name(g), M.DRY_MIN, gps(v.depot.position)})
            pcall(player.add_custom_alert, v.depot, {type = "item", name = g}, {"toc-remind.alert-shed-dry", {"toc-place." .. d.id}}, true)
          end)
        end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Research standing still
---------------------------------------------------------------------------
local function carries_packs()
  for _, player in pairs(game.connected_players) do
    local inv = player.get_main_inventory()
    if inv then
      for _, it in pairs(inv.get_contents()) do
        local proto = prototypes.item[it.name]
        if proto and proto.type == "tool" then return true end
      end
    end
  end
  return false
end

local function check_research(s, surface)
  local force = game.forces["player"]
  local cur = force.current_research
  local name = cur and cur.name or false
  local prog = cur and force.research_progress or 0
  local r = s.research
  if not r or r.name ~= name or math.abs((r.prog or 0) - prog) > 1e-9 then
    s.research = {name = name, prog = prog, since = game.tick}
    return
  end
  if r.said or game.tick - r.since < M.RESEARCH_MIN * 3600 then return end
  -- only now look for a lab (a search of the whole surface, so not every 10 s): no lab, no note
  local ok, labs = pcall(surface.find_entities_filtered, {type = "lab", force = force, limit = 1})
  if not (ok and labs and labs[1]) then
    r.since = game.tick
    return
  end
  if cur then
    r.said = true
    -- where the labs are (v0.14.1: round 10 heard it 3,096 tiles from them, not knowing which)
    local at = labs[1].position
    each_player(function(player)
      note(player, {"toc-remind.research-stalled", cur.localised_name, M.RESEARCH_MIN, where(player, at), gps(at)})
    end)
  elseif carries_packs() then
    r.said = true
    each_player(function(player) note(player, {"toc-remind.research-none", M.RESEARCH_MIN}) end)
  end
end

-- Every 10 s from control.lua.
function M.tick()
  if not storage.world_built then return end
  local surface = lib.surface()
  if not surface then return end
  local s = st()
  check_drills(s, surface)
  check_fuel(s, surface)
  check_villages(s)
  check_research(s, surface)
end

return M
