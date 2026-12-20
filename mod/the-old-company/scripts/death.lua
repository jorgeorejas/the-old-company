-- A death is never silent (v0.14.1, after the tenth blind round; apuesta, 19 Dec 2026, Claude,
-- docs/prototipo.md «Muerte»): in round 10 a veteran lost everything he carried, most likely run
-- over by his own train, and the game said nothing; his walk "took 527 s" from the capsule.
--
-- When a player dies: a line in the chat saying what killed them (a train by name) and where, with
-- a [gps] link, and a skull pin on the map at the corpse (a pin's text can't be localised: icon only). The pin goes when the corpse
-- is emptied, mined or gone.
local lib = require("scripts.lib")

local D = {}
local TRAIN = {locomotive = true, ["cargo-wagon"] = true, ["fluid-wagon"] = true, ["artillery-wagon"] = true}

-- storage.deaths[player index] = {pending = {pos, surface, tick} (between the two events),
-- pins = {{tag = LuaCustomChartTag, corpse = LuaEntity}, ...}}: one pin per corpse, so a second
-- death does not take the first corpse's pin while it still holds what was carried.
local function st(index)
  storage.deaths = storage.deaths or {}
  local d = storage.deaths[index] or {}
  storage.deaths[index] = d
  d.pins = d.pins or {}
  return d
end

-- Before the character goes: where it stands.
function D.on_pre_player_died(event)
  local p = game.get_player(event.player_index)
  if not (p and p.valid) then return end
  local c = p.character
  if not (c and c.valid) then return end
  st(p.index).pending = {pos = {x = c.position.x, y = c.position.y}, surface = c.surface.name, tick = game.tick}
end

local function cause_text(cause)
  if not (cause and cause.valid) then return {"toc-msg.died-cause-unknown"} end
  if TRAIN[cause.type] then return {"toc-msg.died-cause-train"} end
  return {"toc-msg.died-cause", cause.localised_name}
end

-- This death's corpse: the player's, made this tick, by where the character stood.
local function find_corpse(surface, pos, index)
  local best
  for _, c in pairs(surface.find_entities_filtered{type = "character-corpse", position = pos, radius = 4}) do
    local ok, mine = pcall(function()
      return c.character_corpse_player_index == index and c.character_corpse_tick_of_death == game.tick
    end)
    if ok and mine then best = c break end
  end
  return best
end

function D.on_player_died(event)
  local p = game.get_player(event.player_index)
  if not (p and p.valid) then return end
  local d = st(p.index)
  local pre = d.pending
  d.pending = nil
  local surface = pre and game.surfaces[pre.surface]
  local pos = pre and pre.pos
  if not (surface and pos) then return end
  local corpse = find_corpse(surface, pos, p.index)
  if corpse then pos = {x = corpse.position.x, y = corpse.position.y} end
  local ok, tag = pcall(p.force.add_chart_tag, surface,
    {position = pos, icon = {type = "virtual", name = "signal-skull"}})
  if not (ok and tag) then
    ok, tag = pcall(p.force.add_chart_tag, surface, {position = pos, icon = {type = "virtual", name = "signal-info"}})
  end
  if ok and tag then
    -- no corpse found: the pin stays ten minutes
    d.pins[#d.pins + 1] = {tag = tag, corpse = corpse, until_tick = not corpse and game.tick + 10 * 3600 or nil}
  end
  local gps = string.format("[gps=%d,%d,%s]", math.floor(pos.x), math.floor(pos.y), surface.name)
  lib.print(p, {"", "[color=1,0.45,0.35]", {"toc-msg.died", cause_text(event.cause), gps}, "[/color]"})
end

-- Every 10 s: each pin goes with its corpse (emptied, mined or expired).
function D.upkeep()
  for _, d in pairs(storage.deaths or {}) do
    local keep = {}
    for _, pin in ipairs(d.pins or {}) do
      local gone
      if pin.corpse then gone = not pin.corpse.valid else gone = game.tick >= (pin.until_tick or 0) end
      if gone or not (pin.tag and pin.tag.valid) then
        if pin.tag and pin.tag.valid then pin.tag.destroy() end
      else
        keep[#keep + 1] = pin
      end
    end
    d.pins = keep
  end
end

return D
