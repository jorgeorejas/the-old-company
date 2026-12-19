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

local function st()
  storage.deaths = storage.deaths or {}
  return storage.deaths
end

-- Before the character goes: where it stands.
function D.on_pre_player_died(event)
  local p = game.get_player(event.player_index)
  if not (p and p.valid) then return end
  local c = p.character
  if not (c and c.valid) then return end
  st()[p.index] = {pos = {x = c.position.x, y = c.position.y}, surface = c.surface.name, tick = game.tick}
end

local function cause_text(cause)
  if not (cause and cause.valid) then return {"toc-msg.died-cause-unknown"} end
  if TRAIN[cause.type] then return {"toc-msg.died-cause-train"} end
  return {"toc-msg.died-cause", cause.localised_name}
end

function D.on_player_died(event)
  local p = game.get_player(event.player_index)
  if not (p and p.valid) then return end
  local S = st()
  local d = S[p.index] or {}
  S[p.index] = d
  local surface = game.surfaces[d.surface or lib.SURFACE]
  local pos = d.pos
  if not (surface and pos) then return end
  local corpse = surface.find_entities_filtered{type = "character-corpse", position = pos, radius = 4, limit = 1}[1]
  if corpse then pos = {x = corpse.position.x, y = corpse.position.y} end
  if d.tag and d.tag.valid then d.tag.destroy() end
  local ok, tag = pcall(p.force.add_chart_tag, surface,
    {position = pos, icon = {type = "virtual", name = "signal-skull"}})
  if not (ok and tag) then
    ok, tag = pcall(p.force.add_chart_tag, surface, {position = pos, icon = {type = "virtual", name = "signal-info"}})
  end
  d.tag = ok and tag or nil
  d.corpse = corpse
  d.pos = pos
  local gps = string.format("[gps=%d,%d,%s]", math.floor(pos.x), math.floor(pos.y), surface.name)
  lib.print(p, {"", "[color=1,0.45,0.35]", {"toc-msg.died", cause_text(event.cause), gps}, "[/color]"})
end

-- Every 10 s: the pin goes with the corpse (emptied, mined or expired).
function D.upkeep()
  for _, d in pairs(storage.deaths or {}) do
    if d.tag and not (d.corpse and d.corpse.valid) then
      if d.tag.valid then d.tag.destroy() end
      d.tag = nil
    end
  end
end

return D
