-- After the end: the three postcards (docs/epilogo-impl.md «Después del final», docs/radio-guion.md
-- «Postales»). Slice 14 of docs/prototipo.md (v0.13.1; apuesta, 19 Dec 2026, Claude).
--
--   P1 the first time a player's character stands on another planet (Vulcanus, Fulgora, Gleba,
--      Aquilo);
--   P2 when a Valley village has used 1,000 more goods since the victory;
--   P3 ten hours of play after P2.
-- At least two hours of play between two postcards; one that is due waits its turn. Each comes in
-- the ending's voice (f or v), with its picture under the line. They are the only things the radio
-- says after the victory (lib.enqueue).
-- And every new planet surface is made peaceful when it is created.
local lib = require("scripts.lib")
local village = require("scripts.act2.village")
local endings = require("scripts.epilogue.endings")

local C = {}
C.PLANETS = {vulcanus = true, fulgora = true, gleba = true, aquilo = true}
C.P2_GOODS = 1000
C.P3_AFTER = 10 * 216000
C.GAP = 2 * 216000

local function E() storage.epilogue = storage.epilogue or {} return storage.epilogue end
local function cards()
  local s = E()
  s.cards = s.cards or {base = {}}
  s.cards.due = s.cards.due or {}
  return s.cards
end

local function due(n)
  local c = cards()
  if c.due[n] or (c.sent and c.sent[n]) then return end
  c.due[n] = game.tick
end
C.due = due

-- A player's character on a surface: another planet is P1.
function C.on_player_changed_surface(player)
  if not E().won then return end
  local ok, here = pcall(function() return player.physical_surface end)
  if not ok then here = player.surface end
  local planet = here and here.valid and here.planet
  if planet and C.PLANETS[planet.name] then due(1) end
end

-- Every 10 s after the victory.
function C.upkeep()
  local s = E()
  if not s.won then return end
  local c = cards()
  c.sent = c.sent or {}
  if not c.due[2] and not c.sent[2] then
    for _, d in ipairs(village.DEFS) do
      local base = c.base[d.id] or 0
      if village.lived(d.id) and village.used_total(d.id) - base >= C.P2_GOODS then due(2) break end
    end
  end
  if c.sent[2] and not c.due[3] and not c.sent[3] and game.tick - c.sent[2] >= C.P3_AFTER then due(3) end
  -- one postcard at a time, two hours apart
  if c.last and game.tick - c.last < C.GAP then return end
  for n = 1, 3 do
    if c.due[n] and not c.sent[n] then
      c.sent[n] = game.tick
      c.last = game.tick
      lib.enqueue(endings.tag("p" .. n))
      return
    end
  end
end

-- A new surface on a planet: peaceful (the Valley's player plays without combat).
function C.on_surface_created(event)
  local s = game.surfaces[event.surface_index]
  if s and s.valid and s.planet and s.name ~= lib.SURFACE then pcall(function() s.peaceful_mode = true end) end
end

function C.status()
  local c = cards()
  local o = {}
  for n = 1, 3 do o[#o + 1] = (c.sent and c.sent[n]) and "sent" or (c.due[n] and "due" or "-") end
  return table.concat(o, "/")
end

return C
