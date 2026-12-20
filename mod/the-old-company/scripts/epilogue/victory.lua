-- Upcast at Nauvis: the victory, and what comes after it (docs/epilogo-impl.md «Paso 8» and «Después
-- del final»). Slice 14 of docs/prototipo.md (v0.13.1; apuesta, 19 Dec 2026, Claude).
--
-- When Upcast stops in Nauvis's orbit after its work (endings.lua), in this order:
--   1. E9 (e9f or e9v, urgent), and after it, if the player kept quiet in 4 or more of the six
--      questions (no answer, or the silent one), e9q, or e9r when the last two were answered
--      (W.last_word); from here the radio takes only E9 and the postcards;
--   2. the Planets key: Vulcanus, Fulgora and Gleba discovered;
--   3. the plate "First ship to Nauvis" by the hub, with the play time and the ending; the same line
--      in The Company Ledger;
--   4. the hub can be broken again and Upcast is no ruin any more: blueprints are free, the wing
--      frames can be taken down, the Company stops topping up its water and ore;
--   5. three seconds later (E9 on the screen), the victory screen: set_win_ending_info just before
--      set_game_state, with can_continue (the game goes on: Space Age as usual).
-- Only Upcast counts: another platform of the player's reaching Nauvis first does nothing.
--
-- After the end (postcards.lua): the three postcards; every new planet surface is peaceful.
local lib = require("scripts.lib")
local LE = require("layout-epilogue")
local village = require("scripts.act2.village")
local ask = require("scripts.act2.ask")
local upcast = require("scripts.epilogue.upcast")
local endings = require("scripts.epilogue.endings")
local MESSAGES = require("scripts.radio-messages")
local RECORDS = require("record-list")

local W = {}
W.SCREEN_DELAY = 3 * 60
W.PLANETS = "planet-discovery-vulcanus"

local function E() storage.epilogue = storage.epilogue or {} return storage.epilogue end

local function clock(ticks)
  local m = math.floor(ticks / 3600)
  return string.format("%d:%02d", math.floor(m / 60), m % 60)
end
W.clock = clock

-- The radio line that asks each question (radio-messages.lua: `ask = q`).
local ASKED_BY = {}
for id, m in pairs(MESSAGES) do if m.ask then ASKED_BY[m.ask] = id end end

-- How many of the six questions went unanswered or were met with silence. Only questions the radio
-- really asked count (v0.14.3): a question never put to the player is not a silence of theirs.
function W.silences()
  local A = storage.answers or {}
  local sent = storage.radio and storage.radio.sent or {}
  local n = 0
  for q = 1, 6 do
    local a = A[q]
    local asked = ASKED_BY[q] == nil or sent[ASKED_BY[q]]
    if asked and (a == nil or a == "c") then n = n + 1 end
  end
  return n
end

-- Morwen's last word after E9 (v0.14.4, blind round 12: "You never said much" played for a player
-- who had just answered the last two questions, 5 at the furnace and 6 aboard Upcast, because the
-- four before them had met silence). Four or more silences: e9q, unless both last questions were
-- answered, then e9r ("You said it when it counted"); fewer: nothing more.
function W.last_word()
  if W.silences() < 4 then return nil end
  local A = storage.answers or {}
  local function said(q) return A[q] == "a" or A[q] == "b" end
  if said(5) and said(6) then return "e9r" end
  return "e9q"
end

local function ruins_awake()
  local awake, all = 0, 0
  for _, R in pairs(storage.ruins or {}) do
    if type(R) == "table" and R.state then
      all = all + 1
      if R.state == "awake" then awake = awake + 1 end
    end
  end
  for _, R in pairs(storage.sig and storage.sig.ruins or {}) do
    all = all + 1
    if R.state == "awake" then awake = awake + 1 end
  end
  return awake, all
end

local function answered()
  local A = storage.answers or {}
  local n = 0
  for q = 1, 6 do if A[q] == "a" or A[q] == "b" then n = n + 1 end end
  return n
end

local function villages_line()
  local out = {""}
  local first = true
  for _, d in ipairs(village.DEFS) do
    if village.lived(d.id) then
      local v = village.state(d.id)
      out[#out + 1] = first and {"toc-ending.village", {village.PLACE[d.id]}, v.stage or 1}
        or {"", ", ", {"toc-ending.village", {village.PLACE[d.id]}, v.stage or 1}}
      first = false
    end
  end
  return out
end

-- The numbers on the victory screen.
function W.bullets()
  local s = E()
  local awake, all = ruins_awake()
  local beaten, total = 0, 0
  if lib.records then
    local ok, _, b = pcall(lib.records.count)
    if ok then beaten = b or 0 end
    total = #RECORDS
  end
  return {
    {"toc-ending.time", clock(s.won or game.tick)},
    {"toc-ending.ruins", awake, all},
    {"toc-ending.records", beaten, total},
    {"toc-ending.villages", villages_line()},
    {"toc-ending.trust", math.floor(village.trust())},
    {"toc-ending.questions", answered(), 6},
  }
end

local function place_plate(surface)
  local s = E()
  local e = lib.make(surface, "toc-plate-first-ship", LE.upcast.plate)
  if not e then return end
  lib.lock(e)
  s.plate = e
  lib.set(e, "custom_status", {diode = defines.entity_status_diode.green,
    label = {"toc-ending.plate", clock(s.won), {"toc-ending.ending-" .. endings.ending()}}})
end

function W.screen()
  local s = E()
  if s.screen then return end
  s.screen = game.tick
  local e = endings.ending()
  local short = e == "finish" and "f" or "v"
  local info = {
    title = {"toc-ending.title"},
    message = {"toc-ending.message-" .. short},
    bullet_points = W.bullets(),
    final_message = {"toc-ending.final"},
    image_path = "__the-old-company__/graphics/gui/ending-" .. e .. ".png",
  }
  local ok1, err1 = pcall(game.set_win_ending_info, info)
  local ok2, err2 = pcall(game.set_game_state, {game_finished = true, player_won = true, can_continue = true,
    victorious_force = game.forces["player"]})
  -- kept (v0.14.4): the game has no way to read the screen back, and the blind-play harness shows
  -- what it said (round 12's typical player saw only the chat and "Free play"); a failure is logged
  s.screen_info = info
  s.screen_ok = ok1 and ok2
  if not (ok1 and ok2) then log("[toc] victory screen: " .. tostring(err1 or "") .. " " .. tostring(err2 or "")) end
end

-- Upcast stopped at Nauvis after its work: the victory.
function W.arrive(plat)
  local s = E()
  if s.won or not (plat and plat.valid and plat == upcast.platform()) then return false end
  if s.phase ~= "go" then return false end
  s.won = game.tick
  -- one clock everywhere (v0.14.3, eleventh blind round): the map's, game.tick, as the chat, the
  -- Ledger and the records show it. ticks_played (until 0.14.2) also counts ticks the game stood
  -- paused by a script or a server, and said 3:26 for a game whose clock read 3:08.
  s.screen_at = game.tick + W.SCREEN_DELAY
  -- the radio: only E9 and the postcards from now on
  local R = storage.radio
  if R then
    for i = #R.queue, 1, -1 do
      local id = R.queue[i]
      if not (MESSAGES[id] and MESSAGES[id].after_end) then lib.drop(id) end
    end
  end
  -- a question still open closes without its reaction (it would never play)
  for q in pairs(storage.asks_open or {}) do ask.close(q) end
  lib.enqueue(endings.tag("e9"))
  local last = W.last_word()
  if last then lib.enqueue(last) end
  lib.grant_tech(W.PLANETS)
  local surface = upcast.surface()
  if surface then place_plate(surface) end
  local hub = plat.hub
  if hub and hub.valid then lib.set(hub, "destructible", true) end
  endings.frames_minable(true)
  lib.note({"toc-msg.first-ship", clock(s.won)})
  -- the postcards' second line counts the villages' deliveries from here
  s.cards = s.cards or {base = {}}
  for _, d in ipairs(village.DEFS) do s.cards.base[d.id] = village.used_total(d.id) end
  return true
end

-- on_space_platform_changed_state: arriving at Nauvis.
function W.on_state(event)
  local plat = event.platform
  if not (plat and plat.valid) then return end
  local ok, here = pcall(function() return plat.space_location and plat.space_location.name end)
  if ok and here == "nauvis" then W.arrive(plat) end
end

-- Every second: the arrival (if the event was missed) and the screen after its delay.
function W.tick()
  local s = E()
  if not s.won then
    local plat = upcast.platform()
    if plat and s.phase == "go" then
      local ok, here = pcall(function() return plat.space_location and plat.space_location.name end)
      if ok and here == "nauvis" then W.arrive(plat) end
    end
    return
  end
  if not s.screen and game.tick >= (s.screen_at or 0) then W.screen() end
end

-- Nauvis without enemies (the Valley's player plays without combat): its saved map has no
-- chunks of it, so it generates peaceful and empty of nests when Upcast gets there.
function W.calm_nauvis()
  local n = game.surfaces["nauvis"]
  if not n then return end
  pcall(function() n.peaceful_mode = true end)
  pcall(function()
    local mgs = n.map_gen_settings
    mgs.no_enemies_mode = true
    if mgs.autoplace_controls and mgs.autoplace_controls["enemy-base"] then
      mgs.autoplace_controls["enemy-base"] = {frequency = 0, size = 0, richness = 0}
    end
    n.map_gen_settings = mgs
  end)
  pcall(function()
    for _, e in pairs(n.find_entities_filtered{force = "enemy"}) do if e.valid then e.destroy() end end
  end)
end

function W.status()
  local s = E()
  return {"toc-epilogue.status-victory", tostring(s.won ~= nil), tostring(s.screen ~= nil and s.screen_ok ~= false),
    W.silences()}
end

return W
