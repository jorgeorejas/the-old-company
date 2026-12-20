-- Act IV: Number One Works (docs/acto4.md). Slice 11 of docs/prototipo.md, the compound and the
-- furnace (v0.12.0; apuesta, 19 Dec 2026, Claude):
--
--   * setup version 1: the works inside the wall (scripts/act4/furnace.lua), asleep: the sidings'
--     yard, the Company's bunkers and gas tank, the four stations and their belts and pipes, the
--     slag gap, the furnace offices and their ledger, the station board on the furnace control,
--     and the Number One causeway's works board on the islet (scripts/act2/works.lua). The wall
--     and its gate come with act III's close (scripts/act4/wall.lua, act III setup version 3). On
--     an older save the works are only built if nothing of the player's (that the player could
--     take up) stands inside the wall; if something does, the act counts the furnace as woken;
--   * radio: m36 on going in with the gate open, m37 (question 4) on opening the ledger (which
--     gives the patent "Number One drawings"), m38 at the next milestone after m37 (the first
--     station lit, or 20 minutes), m39 when the Number One iron plate (iron-2) is beaten
--     (scripts/records.lua), m40 and m41 at 10 and 20 minutes choked (the furnace's clock);
--   * before the gate opens the postern lets anyone in on foot, but nothing stirs: the ledger
--     says the offices are shut and m36 waits.
--
-- Slice 12 (v0.12.2; apuesta, 19 Dec 2026, Claude): the decision at the furnace control
-- (scripts/act4/decision.lua): m42 (question 5) and m43, the window with the two endings, their
-- effects, the Quality module key and the Number One wall's last plates. Setup version 2 gives
-- the control its hover (cold, lit, decided) on a save from 0.12.0 or 0.12.1.
--
-- Slice 13 (v0.13.0): setup version 3 builds the old launch pad (scripts/act4/pad.lua), the act's
-- last ruin; the decision starts the epilogue (scripts/epilogue/init.lua).
local lib = require("scripts.lib")
local L = require("layout-act4")
local ask = require("scripts.act2.ask")
local works = require("scripts.act2.works")
local wall = require("scripts.act4.wall")
local furnace = require("scripts.act4.furnace")
local decision = require("scripts.act4.decision")
local pad = require("scripts.act4.pad")

local M = {}
M.wall, M.furnace, M.decision, M.pad = wall, furnace, decision, pad
M.LEDGER_PATENT = "toc-number-one-drawings"
M.M38_WAIT = 20 * 60 -- seconds after m37 before m38 comes without a station lit

local function st()
  storage.act4 = storage.act4 or {}
  return storage.act4
end
M.state = st

local function gate_open() local s = storage.act4 return s ~= nil and s.gate_open ~= nil and s.gate_open ~= false end
M.gate_open = gate_open

---------------------------------------------------------------------------
-- Building, asleep
---------------------------------------------------------------------------
-- What the player could take up inside the wall: an older save is not built over. The
-- Company's own pieces (the wall, the record plates) can't be mined, so they don't count.
local function players_inside(surface)
  local W = L.wall
  local n = 0
  local area = {{W.left_top.x + 1, W.left_top.y + 1}, {W.right_bottom.x, W.right_bottom.y}}
  for _, e in pairs(surface.find_entities_filtered{area = area, force = "player"}) do
    if e.valid and e.type ~= "character" and e.minable_flag then n = n + 1 end
  end
  return n
end
M.players_inside = players_inside

-- The Number One plate wall: a low wall of the Company's north of the furnace house, its name on
-- the ground; the plates themselves are scripts/records.lua's (record-list.lua, y = 416).
local function plate_wall(surface, s)
  if s.plate_wall then return end
  s.plate_wall = {}
  for x = 2402, 2437 do
    local w = lib.make(surface, "stone-wall", {x + 0.5, 414.5})
    if w then lib.lock(w); s.plate_wall[#s.plate_wall + 1] = w end
  end
  lib.label(surface, {"toc-act4.plate-wall"}, {2420, 412.6}, 1.3)
end

function M.setup(surface)
  local s = st()
  if (s.version or 0) < 1 then
    local mine = players_inside(surface)
    if mine > 0 then
      log(("[toc] Number One's furnace not built: %d of your entities stand inside the wall"):format(mine))
      s.skipped = mine
    else
      furnace.build(surface)
      plate_wall(surface, s)
    end
    -- the Number One causeway's board on the islet (works.build builds every board not built yet)
    works.build(surface)
    -- seen from the first minute: the furnace charted on the map, a far point to the north-east
    lib.reveal({"furnace-landmark"})
    s.version = 1
  end
  if s.version < 2 then
    -- the decision (v0.12.2): the control says on hover whether it is cold, lit or decided
    s.hover = nil
    decision.mark()
    s.version = 2
  end
  if s.version < 3 then
    -- the old launch pad behind the furnace house (v0.13.0), asleep until the decision; on an older
    -- save, only if nothing of the player's stands in its box (pad.lua)
    pad.build(surface)
    s.version = 3
  end
end

---------------------------------------------------------------------------
-- The furnace ledger: question 4 and the patent
---------------------------------------------------------------------------
function M.on_gui_opened(event)
  local e = event.entity
  if not (e and e.valid and e.name == "toc-furnace-ledger") then return false end
  local player = event.player_index and game.get_player(event.player_index)
  local s = st()
  if not gate_open() then
    if player then
      player.opened = nil
      lib.print(player, {"", "[color=0.85,0.8,0.7]", {"toc-act4.offices-shut"}, "[/color]"})
    end
    return true
  end
  if not s.ledger_read then
    s.ledger_read = game.tick
    lib.grant_tech(M.LEDGER_PATENT)
    lib.note({"toc-msg.ledger-patent"})
    lib.enqueue("m37")
  end
  return true
end

---------------------------------------------------------------------------
-- Every second
---------------------------------------------------------------------------
local function heard(id)
  local R = storage.radio
  return R ~= nil and R.sent ~= nil and R.sent[id] == true
end

function M.tick()
  local s = st()
  if (s.version or 0) < 1 then return end
  furnace.tick()
  decision.tick()
  works.pin_boards()
  -- an older save where the player had built inside the wall: the furnace never comes, so once
  -- the gate is open it counts as woken (its goals would otherwise never be done)
  if s.skipped and gate_open() then
    local R = lib.ruin(furnace.ID)
    if R.state ~= "awake" then R.state, R.awake_tick = "awake", game.tick end
    -- no furnace, so no decision: the Quality module key and the wall's last plates come anyway
    -- (v0.12.2), or that save's tree would stay locked for good
    decision.skip()
  end
  -- m36: the first time inside the wall with the gate open (wall.tick keeps `entered`)
  if s.entered then
    local R = lib.ruin(furnace.ID)
    R.discovered_tick = R.discovered_tick or s.entered
    lib.enqueue("m36")
  end
  -- question 4: the reaction at the next milestone after m37 (the first station lit), or 20 min
  if heard("m37") and not s.reacted4 then
    s.m37_tick = s.m37_tick or game.tick
    -- never before the question has had its minute (ask.ready): with the furnace already lit when
    -- m37 plays, the "next milestone" is behind it (v0.14.3, eleventh blind round: one second)
    if (furnace.lit_count() > 0 or lib.is_awake(furnace.ID) or game.tick - s.m37_tick >= M.M38_WAIT * 60)
      and ask.ready(4) then
      s.reacted4 = game.tick
      ask.reaction(4, "m38")
    end
  end
end

---------------------------------------------------------------------------
-- Status and debug
---------------------------------------------------------------------------
function M.status()
  local s = st()
  local state, lit, choke, together = furnace.status()
  if s.skipped then state = "skipped" end
  return {"toc-act4.status-works", state, lit, #furnace.STATIONS, math.floor(choke / 60), together,
    tostring(s.ledger_read ~= nil), {"toc-works.state-" .. works.state(L.causeway.id).state}, decision.status()}
end

-- /toc-wake gate: the gate opened without the staithe (the ore staithe woken first if asleep).
function M.open_gate()
  wall.open_gate()
end

function M.goto_target(where)
  local W = L.works
  if where == "works" or where == "sidings" then
    return {x = W.stop.x - 6, y = W.stop.y + 3}
  elseif where == "furnace" then
    return {x = L.furnace.x, y = L.furnace.y + 8}
  elseif where == "offices" or where == "ledger" then
    return {x = W.ledger.x, y = W.ledger.y + 2}
  elseif where == "gap" or where == "slag" then
    return {x = W.gap.x - 3, y = W.gap.y + 3}
  elseif where == "control" or where == "board" then
    return {x = W.control.x - 3, y = W.control.y + 1}
  elseif where == "nocauseway" or where == L.causeway.id then
    local b = L.causeway.board
    return {x = b.x - 2, y = b.y + 3}
  elseif where == "plates-n1" then
    return {x = 2420, y = 418}
  end
  return pad.goto_target(where)
end

return M
