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
  local v = village.state()
  local R = storage.radio
  -- The reaction to a question comes at the next milestone after it was asked,
  -- so the player always has a while to answer (or to stay quiet).
  -- Question 1: the next delivery Grindle Row uses.
  if R.sent.m9 and not s.reacted1 then
    s.base1 = s.base1 or (v.used.coal or 0)
    if (v.used.coal or 0) > s.base1 then
      s.reacted1 = true
      ask.reaction(1, "m10")
    end
  end
  -- Question 2: once the new street is lived in (300 more bricks used, 15 minutes).
  if R.sent.m21 and not s.reacted2 then
    s.base2 = s.base2 or (v.used["stone-brick"] or 0)
    if (v.used["stone-brick"] or 0) - s.base2 >= 300 then
      s.reacted2 = true
      ask.reaction(2, "m22")
      local a = ask.answer(2) or "c"
      local street = {a = "toc-place.street-a", b = "toc-place.street-b", c = "toc-place.street-c"}
      lib.label(lib.surface(), {street[a]}, {L.village.street2_label.x, L.village.street2_label.y}, 1.4)
    end
  end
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
  end
  for _, r in pairs(L.ruins) do
    if r.id == where then return {x = r.x, y = r.y + r.h / 2 + 4} end
  end
end

return M
