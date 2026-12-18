-- Reminders (apuesta, 17 Dec 2026, Claude, after the round-4 blind playtests): short notes in
-- the chat, and an alert where it helps, when something the player left running has stopped
-- and nothing in the game says so. Not the radio: Morwen never explains a mechanic.
--  * Mining drills whose ore has run out (both playtests lost their power or their bricks to
--    thin patch edges and found out much later), and burner drills whose fuel has (0.9.10).
--  * A village's goods shed with none of a good it has been getting, for 5 minutes.
--  * Research that has not moved for 10 minutes (labs short of packs or power), or no research
--    for 10 minutes while the player carries science packs.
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
-- again; drills never fuelled say nothing. Looked at once a minute (a search of the surface).
---------------------------------------------------------------------------
M.FUEL_EVERY = 6 -- in 10-second ticks

local function check_fuel(s, surface)
  s.fuel_n = (s.fuel_n or 0) + 1
  if s.fuel_n < M.FUEL_EVERY then return end
  s.fuel_n = 0
  s.fuelled = s.fuelled or {} -- unit_number -> true (had fuel) or "said"
  local ok, list = pcall(surface.find_entities_filtered, {type = "mining-drill", force = "player"})
  if not ok then return end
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
  local ok, labs = pcall(surface.count_entities_filtered, {type = "lab", force = force, limit = 1})
  if not (ok and labs and labs > 0) then
    r.since = game.tick
    return
  end
  if cur then
    r.said = true
    each_player(function(player) note(player, {"toc-remind.research-stalled", cur.localised_name, M.RESEARCH_MIN}) end)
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
