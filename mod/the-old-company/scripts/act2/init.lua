-- Act II: the three basins. Cwm Doran (Grindle Row, Hollow Cross, the Maestro Pit), Samar
-- (Low Kessick) and Emsbach, with the broken bridge the villages rebuild with their Trust.
-- Radio (approved script): 8 you reach the three basins, 16 Cwm Doran, 9 Grindle Row sees
-- your smoke (question 1), 10 reaction at the first delivery, 21 Grindle Row reaches
-- stage 2 (question 2), 22 reaction once the new street is lived in.
local lib = require("scripts.lib")
local L = require("layout-act2")
local terrain = require("scripts.act2.terrain")
local village = require("scripts.act2.village")
local ask = require("scripts.act2.ask")
local maestro = require("scripts.act2.maestro")
local works = require("scripts.act2.works")
-- required here, not inside setup: require only works while control.lua loads
local sig = require("scripts.signals.engine")
local sig_ruins = require("scripts.signals.ruins")

local M = {}
M.ASK_OPEN_MIN = 5 -- minutes a question stays open when the player says nothing
M.terrain, M.village, M.ask, M.maestro, M.works = terrain, village, ask, maestro, works

local function st()
  storage.act2 = storage.act2 or {}
  return storage.act2
end

-- New game or an older save: shape the ground and build the village once.
function M.setup(surface)
  local s = st()
  if not s.built then
    terrain.prepare(surface)
    village.build(surface)
    s.built = true
    s.version = 1
  end
  -- v2: the Maestro Pit
  if (s.version or 1) < 2 then
    maestro.build(surface)
    s.version = 2
  end
  -- v3: Hollow Cross Junction, the first signal ruin (scripts/signals)
  if (s.version or 1) < 3 then
    local o = L.hollowcross_origin
    surface.request_to_generate_chunks(o, 6)
    surface.force_generate_chunk_requests()
    sig.place(surface, sig_ruins.hollow_cross_valley, o)
    s.version = 3
  end
  -- v4: Samar and Emsbach (the south branch, Low Kessick, the broken Emsbach bridge),
  -- Grindle Row's third row, bread and tins
  if (s.version or 1) < 4 then
    terrain.prepare_south(surface)
    village.build(surface, L.low_kessick.id)
    works.build(surface)
    -- a save already past Grindle Row's stage 2 gets the bakery patent it missed
    if village.state().stage >= 2 then village.unlock(L.village.unlocks) end
    s.version = 4
  end
  -- v5: Tallyman's Crossing, the second signal ruin, in Emsbach (0.9.10)
  if (s.version or 1) < 5 then
    M.place_tallymans(surface)
    s.version = 5
  end
end

-- Tallyman's Crossing in Emsbach. A save from before 0.9.10 may have built there: the ruin
-- dries and clears its corridors under the track, so it is only placed if nothing of the
-- player's stands in them (apuesta, 18 Dec 2026, Claude, docs/records-impl.md).
function M.place_tallymans(surface)
  local T = L.tallymans
  local spec = sig_ruins.tallymans_valley
  local o = T.origin
  surface.request_to_generate_chunks({x = o.x - 15, y = o.y + 10}, 5)
  surface.force_generate_chunk_requests()
  local mine = 0
  -- the corridors and the patch the engine clears for the signal box
  local boxes = {}
  for _, b in ipairs(spec.dry) do boxes[#boxes + 1] = b end
  local bx, by = spec.box.x, spec.box.y
  boxes[#boxes + 1] = {{bx - 3, by - 3}, {bx + 3, by + 3}}
  for _, b in ipairs(boxes) do
    local area = {{o.x + b[1][1], o.y + b[1][2]}, {o.x + b[2][1], o.y + b[2][2]}}
    for _, e in pairs(surface.find_entities_filtered{area = area, force = "player"}) do
      if e.valid and e.type ~= "character" then mine = mine + 1 end
    end
  end
  if mine > 0 then
    log(("[toc] Tallyman's Crossing not placed: %d of your entities stand on its track in Emsbach"):format(mine))
    st().tallymans_skipped = mine
    return nil
  end
  return sig.place(surface, spec, o)
end

function M.tick()
  local s = st()
  if not s.built then return end
  for _, player in pairs(game.connected_players) do
    if player.surface.name == lib.SURFACE then
      local p = player.position
      if p.x > L.basins_x and lib.in_box(p.x, p.y, L.box) then lib.enqueue("m8") end
      if lib.dist(p, L.doran) < L.doran.radius then lib.enqueue("m16") end
      if lib.dist(p, L.south.samar) < L.south.samar.radius then lib.enqueue("m17") end
      if lib.dist(p, L.south.emsbach) < L.south.emsbach.radius then lib.enqueue("m18") end
    end
  end
  village.tick()
  works.tick()
  maestro.tick()
  ask.tick()
  local v = village.state()
  local R = storage.radio
  -- The reaction to a question comes at the next milestone after it was asked,
  -- so the player always has a while to answer (or to stay quiet).
  -- Question 1: the next coal Grindle Row uses once the player has answered, or once the
  -- question has been open for ASK_OPEN_MIN minutes. (Until 0.9.6 it was the next coal used at
  -- all: a village with coal in its shed uses some every second, so the buttons went away one
  -- second after they appeared and nobody could answer. Both round-3 blind playtests.)
  if R.sent.m9 and not s.reacted1 then
    s.base1 = s.base1 or (v.used.coal or 0)
    s.asked1 = s.asked1 or game.tick
    local waited = game.tick - s.asked1 >= M.ASK_OPEN_MIN * 3600
    if (ask.answer(1) or waited) and (v.used.coal or 0) > s.base1 and ask.ready(1) then
      s.reacted1 = true
      ask.reaction(1, "m10")
    end
  end
  -- Question 2: once the new street is lived in (300 more bricks used, 15 minutes).
  if R.sent.m21 and not s.reacted2 then
    s.base2 = s.base2 or (v.used["stone-brick"] or 0)
    if (v.used["stone-brick"] or 0) - s.base2 >= 300 and ask.ready(2) then
      s.reacted2 = true
      ask.reaction(2, "m22")
      local a = ask.answer(2) or "c"
      local street = {a = "toc-place.street-a", b = "toc-place.street-b", c = "toc-place.street-c"}
      lib.label(lib.surface(), {street[a]}, {L.village.street2_label.x, L.village.street2_label.y}, 1.4)
    end
  end
  M.beats(v)
end

-- Radio beats through act II's long middle (apuesta, 17 Dec 2026, Claude: both round-3
-- playtests heard nothing for over an hour after Grindle Row's stage 2). New lines, not in the
-- approved script: xG2 first bricks used, xBk bakery researched before bread is wanted, xG3
-- stage 3, xK1 Low Kessick not found 10 min after stage 2, xT enough Trust for the bridge.
function M.beats(v)
  local s = st()
  if not s.beats then
    -- a save from before 0.9.7: what has already happened is not announced late
    s.beats = true
    local sent = storage.radio.sent
    if (v.used["stone-brick"] or 0) > 0 then sent.xG2 = true end
    if v.stage >= 3 then sent.xG2, sent.xBk, sent.xG3 = true, true, true end
  end
  if (v.used["stone-brick"] or 0) > 0 and v.stage < 3 then lib.enqueue("xG2") end
  if v.stage >= 3 then lib.drop("xG2") end
  local f = game.forces["player"]
  local bakery = f and f.technologies and f.technologies["toc-company-bakery"]
  if bakery and bakery.researched and v.stage < 3 then lib.enqueue("xBk") end
  if v.stage >= 3 then lib.drop("xBk"); lib.enqueue("xG3") end
  local t2 = v.stage_tick and v.stage_tick[2]
  if v.stage >= 2 and not t2 then v.stage_tick = v.stage_tick or {}; v.stage_tick[2] = game.tick; t2 = game.tick end
  local lk = village.state(L.low_kessick.id)
  if t2 and game.tick - t2 >= 10 * 3600 and not lk.first_seen then lib.enqueue("xK1") end
  if lk.first_seen then lib.drop("xK1") end
  local bridge = works.state(L.south.bridge.id)
  if bridge.state == "broken" and village.trust() >= L.south.bridge.cost then lib.enqueue("xT") end
  works.pin_boards()
  -- a line still waiting in the queue when what it asks for is done is dropped
  if bridge.state ~= "broken" then lib.drop("xT") end
end

function M.status()
  local out = village.status_all()
  for _, l in ipairs(works.status()) do out[#out + 1] = l end
  out[#out + 1] = maestro.status()
  return out
end

function M.goto_target(where)
  if where == "grindle" or where == "doran" then
    return {x = L.village.x, y = L.village.halt.y + 6}
  elseif where == "basins" then
    return {x = L.basins_x + 20, y = L.basins_y}
  elseif where == "lowkessick" or where == "samar" then
    local K = L.low_kessick
    return {x = K.x, y = K.halt.y + 6}
  elseif where == "emsbach" then
    return {x = L.south.emsbach.x, y = L.south.emsbach.y}
  elseif where == "bridge" then
    local b = L.south.bridge.board
    return {x = b.x - 3, y = b.y + 3}
  elseif where == "tallymans" or where == L.tallymans.id then
    local o, bx = L.tallymans.origin, sig_ruins.tallymans_valley.box
    return {x = o.x + bx.x, y = o.y + bx.y + 4}
  end
  for _, r in pairs(L.ruins) do
    if r.id == where then return {x = r.x, y = r.y + r.h / 2 + 4} end
  end
end

return M
