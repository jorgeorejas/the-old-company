-- Act III: the Saltmouth coast (docs/acto3.md). Slice 8 of docs/prototipo.md, the act's entry
-- (v0.11.0; apuesta, 18 Dec 2026, Claude):
--
--   * setup: built asleep with the world (and on an older save, where the player built nothing):
--     Halfway Loop first (the coast's single line, signal ruin 4, held: no ghost trains, no stuck
--     clock), then Marrow Bank and Saint Orrin (their boards wait for the line);
--   * open(): when the Maestro Pit wakes (act II's last ruin), the estuary viaduct is rebuilt (an
--     embankment and track to a buffer 6 tiles short of the loop), Halfway Loop's tests start,
--     the coast's villages wake and every village can grow to stage 4 (gears and engines);
--   * radio: m27 on crossing to Saltmouth, m28 (the LIVE turn) on the player's first train into
--     Saint Orrin (or at its stage 2, if that comes first), m29 (question 3) at its stage 2, m30
--     when it has used 300 more bricks;
--   * Halfway Loop wakes: its track is the player's line, and the missing 6 tiles are laid.
--
-- Slice 9 (act III oil, v0.11.1; apuesta, 18 Dec 2026, Claude): setup version 2 builds the
-- Ebbwater Wells (scripts/act3/wells.lua), Saint Orrin quay (scripts/act3/quay.lua) and the
-- village Ebbwater, asleep with the rest; on an older save each only where nothing of the
-- player's stands.
--
-- Slice 10 (act III close, v0.11.2; apuesta, 18 Dec 2026, Claude): setup version 3 builds the ore
-- staithe (scripts/act3/staithe.lua), Thornfell on its islet with the causeway's works board, and
-- the wall of Number One Works with its gate shut (scripts/act4/wall.lua), seen from afar; m31 on
-- seeing Thornfell from the coast, xTh when its first family is back.
local lib = require("scripts.lib")
local L = require("layout-act3")
local L4 = require("layout-act4")
local terrain = require("scripts.act3.terrain")
local village = require("scripts.act2.village")
local ask = require("scripts.act2.ask")
-- required here, not inside setup: require only works while control.lua loads
local sig = require("scripts.signals.engine")
local sig_ruins = require("scripts.signals.ruins")
local wells = require("scripts.act3.wells")
local quay = require("scripts.act3.quay")
local staithe = require("scripts.act3.staithe")
local works = require("scripts.act2.works")
local wall = require("scripts.act4.wall")

local M = {}
M.terrain = terrain
M.wells, M.quay, M.staithe, M.wall = wells, quay, staithe, wall
M.HL = L.halfway
M.SPEC = sig_ruins.halfway_loop_valley
M.VILLAGES = {}
for _, d in ipairs(L.villages) do M.VILLAGES[d.id] = d end
local ORRIN = M.VILLAGES.orrin

local function st()
  storage.act3 = storage.act3 or {}
  return storage.act3
end
M.state = st

---------------------------------------------------------------------------
-- Building, asleep
---------------------------------------------------------------------------
-- Halfway Loop dries and clears its corridor under the track: on an older save it is only placed
-- if nothing of the player's stands there (as Tallyman's Crossing, act2/init.lua).
function M.place_halfway(surface)
  local spec, o = M.SPEC, M.HL.origin
  for _, x in ipairs({o.x - 160, o.x, o.x + 160}) do surface.request_to_generate_chunks({x = x, y = o.y}, 3) end
  surface.force_generate_chunk_requests()
  local mine = 0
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
    log(("[toc] Halfway Loop not placed: %d of your entities stand on its track"):format(mine))
    st().halfway_skipped = mine
    return nil
  end
  local R = sig.place(surface, spec, o)
  -- the signal box stands in Saltmouth's woods: clear a yard round it and a way up to the line,
  -- so it can be seen and reached (only trees and rocks go)
  local area = {{o.x + bx - 10, o.y + spec.dry[1][2][2]}, {o.x + bx + 10, o.y + by + 8}}
  for _, e in pairs(surface.find_entities_filtered{area = area, type = {"tree", "simple-entity"}}) do
    if e.valid then e.destroy() end
  end
  return R
end

local function label(surface, key, at, scale)
  lib.label(surface, {key}, {at.x, at.y}, scale or 2)
end

-- Anything of the player's (not a character) in a box: an older save is not built over.
local function players_in(surface, b)
  local n = 0
  for _, e in pairs(surface.find_entities_filtered{area = b, force = "player"}) do
    if e.valid and e.type ~= "character" then n = n + 1 end
  end
  return n
end
local function site(id)
  for _, x in ipairs(L.sites) do if x.id == id then return x end end
end

-- Slice 9: the wells, the quay and Ebbwater, each only where the player has built nothing.
-- Every site is counted before anything is built: the wells' lamps stand in Ebbwater's yard.
local function build_oil(surface, s, fresh)
  local E = M.VILLAGES.ebbwater
  local todo = {}
  for _, w in ipairs({{wells, "ebbwater-wells"}, {quay, "orrin-quay"}}) do
    local b = site(w[2]).land
    surface.request_to_generate_chunks({x = (b.left_top.x + b.right_bottom.x) / 2, y = (b.left_top.y + b.right_bottom.y) / 2}, 3)
    todo[#todo + 1] = {id = w[2], box = b, build = function() w[1].build(surface) end}
  end
  todo[#todo + 1] = {id = "ebbwater", box = E.yard, build = function() village.build(surface, E.id) end}
  surface.force_generate_chunk_requests()
  for _, t in ipairs(todo) do t.mine = fresh and 0 or players_in(surface, t.box) end
  for _, t in ipairs(todo) do
    if t.mine > 0 then
      log(("[toc] %s not built: %d of your entities stand on its site"):format(t.id, t.mine))
      s.skipped = s.skipped or {}
      s.skipped[t.id] = t.mine
    else
      t.build()
    end
  end
end

-- Slice 10: the staithe, Thornfell and its causeway board, and Number One's wall, each only where
-- the player has built nothing (all counted before anything is built).
local function build_close(surface, s, fresh)
  local T = M.VILLAGES.thornfell
  local sb = site("staithe").land
  local pier = L.staithe.deck
  local todo = {
    {id = staithe.ID, boxes = {sb, pier, L.staithe.head}, build = function() staithe.build(surface) end},
    {id = "thornfell", boxes = {T.yard}, build = function() village.build(surface, T.id) end},
  }
  for _, at in ipairs({sb.left_top, {x = 2107, y = 700}, {x = T.x, y = T.y}}) do surface.request_to_generate_chunks(at, 2) end
  surface.force_generate_chunk_requests()
  for _, t in ipairs(todo) do
    t.mine = 0
    if not fresh then for _, b in ipairs(t.boxes) do t.mine = t.mine + players_in(surface, b) end end
  end
  local wall_mine = fresh and 0 or wall.players_on(surface)
  for _, t in ipairs(todo) do
    if t.mine > 0 then
      log(("[toc] %s not built: %d of your entities stand on its site"):format(t.id, t.mine))
      s.skipped = s.skipped or {}
      s.skipped[t.id] = t.mine
    else
      t.build()
    end
  end
  -- the causeway's board (act II's works.build builds every work's board it has not built yet)
  works.build(surface)
  if wall_mine > 0 then
    log(("[toc] Number One's wall not built: %d of your entities stand on its line"):format(wall_mine))
    s.skipped = s.skipped or {}
    s.skipped.wall = wall_mine
  else
    wall.build(surface)
  end
end

function M.setup(surface)
  local s = st()
  local fresh = (s.version or 0) < 1
  if (s.version or 0) < 1 then
    M.place_halfway(surface)
    for _, d in ipairs(L.villages) do
      surface.request_to_generate_chunks({x = d.x, y = d.y}, 2)
    end
    surface.force_generate_chunk_requests()
    -- Ebbwater comes with the wells (version 2), in the same order on a new world
    for _, d in ipairs(L.villages) do if d.id ~= "ebbwater" then village.build(surface, d.id) end end
    s.viaduct_text = lib.draw("draw_text", {text = {"toc-act3.viaduct-broken"}, surface = surface,
      target = {L.viaduct.label.x, L.viaduct.label.y}, color = {0.85, 0.75, 0.6, 0.9}, scale = 2,
      alignment = "center", vertical_alignment = "middle"})
    label(surface, "toc-place.saltmouth", {x = 1800, y = 900}, 3)
    s.version = 1
  end
  if s.version < 2 then
    build_oil(surface, s, fresh)
    s.version = 2
  end
  if s.version < 3 then
    build_close(surface, s, fresh)
    s.version = 3
  end
  if s.version < 4 then
    -- 0.11.3: Halfway Loop already awake on an older save gets its end signals paired
    local R = storage.sig and storage.sig.ruins and storage.sig.ruins[M.HL.id]
    if R and R.state == "awake" then s.paired = M.pair_end_signals(surface) end
    -- and the Company's light oil cracking, if the Marsh wells patent was already given
    pcall(function()
      local f = game.forces["player"]
      if f.technologies["toc-patent-marsh-wells"].researched then f.recipes["toc-company-light-oil-cracking"].enabled = true end
    end)
    s.version = 4
  end
end

---------------------------------------------------------------------------
-- Opening the coast: the viaduct
---------------------------------------------------------------------------
local VR = L.viaduct_rail

local function rail(surface, x)
  return surface.create_entity{name = "straight-rail", position = {x, VR.y}, direction = defines.direction.east,
    force = "player", raise_built = true}
end

-- Stone blocks across the line at the buffer (the end of the rebuilt track), until the loop wakes.
local function buffer(surface, s)
  s.buffer = {}
  for dy = -1, 1 do
    local w = lib.make(surface, "stone-wall", {VR.gap[1] + 0.5, VR.y + dy + 0.5})
    if w then lib.lock(w); s.buffer[#s.buffer + 1] = w end
  end
end

function M.open()
  local s = st()
  if s.opened then return false end
  s.opened = game.tick
  local surface = lib.surface()
  if surface then
    s.viaduct_tiles = terrain.restore_viaduct(surface)
    local n = 0
    -- the viaduct's track is the Company's, like the incline's causeway: it can't be mined
    for x = VR.x1, VR.x2, 2 do
      local r = rail(surface, x)
      if r then lib.lock(r); n = n + 1 end
    end
    s.viaduct_rails = n
    buffer(surface, s)
    if s.viaduct_text then pcall(function() s.viaduct_text.text = {"toc-act3.viaduct"} end) end
    for _ = 1, 12 do
      local x = L.viaduct.from.x + math.random() * (L.viaduct.to.x - L.viaduct.from.x)
      pcall(surface.create_trivial_smoke, {name = "smoke-building", position = {x, VR.y + math.random(-3, 3)}})
    end
  end
  sig.release(M.HL.id)
  for _, d in ipairs(village.DEFS) do village.refresh_status(d.id) end
  lib.reveal({"viaduct"})
  lib.note({"toc-msg.act3-open"})
  return true
end

-- Halfway Loop wakes (the engine calls its reward): the missing 6 tiles between the viaduct's
-- buffer and the loop's first rail, and the buffer comes away.
-- The line both ways (since 0.11.3; apuesta, 19 Dec 2026, Claude, docs/acto3.md «Tras la novena
-- ronda»): the Company's two end signals were one-way (eastbound in by the viaduct, westbound in
-- at the east spur), so once the loop was the player's a train could not come back west over the
-- viaduct, and nothing said why. Waking pairs each with a signal for the other way, on the other
-- side of the same track. Idempotent: an older save with the loop awake gets them in setup.
local geo = require("scripts.signals.geo")
local END_PAIRS = {{-165, 1, "west"}, {165, -3, "east"}}
function M.pair_end_signals(surface)
  local o = M.HL.origin
  local n = 0
  for _, p in ipairs(END_PAIRS) do
    local x, y, dir = geo.SIGNAL[p[3]](p[1], p[2])
    local at = {o.x + x, o.y + y}
    if surface.count_entities_filtered{position = at, radius = 0.3, type = {"rail-signal", "rail-chain-signal"}} == 0 then
      local e = surface.create_entity{name = "rail-signal", position = at, direction = dir, force = "player", raise_built = false}
      if e and geo.attached(e) then n = n + 1 elseif e then e.destroy() end
    end
  end
  return n
end

sig_ruins.reward_hook = function(ctx)
  local s = st()
  local surface = ctx.surface
  s.paired = M.pair_end_signals(surface)
  for _, w in pairs(s.buffer or {}) do if w.valid then w.destroy() end end
  s.buffer = nil
  local n = 0
  for x = VR.gap[1], VR.gap[2], 2 do if rail(surface, x) then n = n + 1 end end
  s.gap_rails = n
  ctx.label({"toc-act3.line-open"}, -199, 8, 1.4, {0.6, 0.95, 0.6})
end

---------------------------------------------------------------------------
-- Radio
---------------------------------------------------------------------------
local THORNFELL_SEEN = 200
M.THORNFELL_SEEN = THORNFELL_SEEN

-- m31: Thornfell, seen from the coast (from Saint Orrin's quay it is in sight). Called with
-- each player's position in Saltmouth.
function M.seen(pos)
  local TH = M.VILLAGES.thornfell
  if not (TH and storage.act3 and storage.act3.opened) then return false end
  if lib.dist(pos, TH) >= THORNFELL_SEEN then return false end
  storage.act3.thornfell_seen = storage.act3.thornfell_seen or game.tick
  lib.enqueue("m31")
  return true
end

local function in_saltmouth(p)
  return p.x > L.entry_x and lib.in_box(p.x, p.y, L.box)
end

-- m28: the variant follows the answer to question 1 (a, b, or silence).
local function m28()
  local R = storage.radio
  if R.sent.m28a or R.sent.m28b or R.sent.m28c or R.queued.m28a or R.queued.m28b or R.queued.m28c then return end
  lib.enqueue("m28" .. (ask.answer(1) or "c"))
end
M.m28 = m28

local function heard_m28()
  local R = storage.radio
  return R.sent.m28a or R.sent.m28b or R.sent.m28c
end
M.heard_m28 = heard_m28

-- The player's train stops at Saint Orrin's Halt (on_train_changed_state).
function M.on_train_changed_state(event)
  local s = storage.act3
  if not (s and s.opened) then return end
  local t = event.train
  if not (t and t.valid and t.state == defines.train_state.wait_station) then return end
  local stop = t.station
  if not (stop and stop.valid and stop.force.name == "player" and stop.surface.name == lib.SURFACE) then return end
  if lib.dist(stop.position, ORRIN.halt) > village.HALT_R then return end
  -- a ghost train is never the player's (they run only in the signal ruins)
  local fs = t.front_stock
  if fs and fs.valid and fs.name == "toc-ghost-locomotive" then return end
  if not s.first_orrin_train then
    s.first_orrin_train = game.tick
    m28()
  end
end

function M.tick()
  local s = st()
  if (s.version or 0) < 1 then return end
  wells.tick()
  quay.tick()
  staithe.tick()
  wall.tick()
  if not s.opened and lib.is_awake("maestro") then M.open() end
  if not s.opened then return end
  -- an older save where the player had built on the wells' or the quay's site: that ruin never
  -- comes, so once the act is open it counts as woken and gives what it would have given (the
  -- Fluid wagon key would otherwise stay locked for good, and the plates that wait on it covered)
  local REWARD = {[wells.ID] = "toc-patent-marsh-wells", [quay.ID] = "fluid-wagon", [staithe.ID] = "production-science-pack"}
  for id, n in pairs(s.skipped or {}) do
    local R = REWARD[id] and lib.ruin(id)
    if R and n and not R.built and R.state ~= "awake" then
      R.state, R.awake_tick = "awake", game.tick
      lib.grant_tech(REWARD[id])
      -- the staithe is what opens Number One's gate: without it the act IV goal could never be done
      if id == staithe.ID then wall.open_gate() end
    end
  end
  local TH = M.VILLAGES.thornfell
  for _, player in pairs(game.connected_players) do
    if player.surface.name == lib.SURFACE and in_saltmouth(player.position) then
      if not s.entered then s.entered = game.tick end
      lib.enqueue("m27")
      M.seen(player.position)
    end
  end
  -- xTh: the first family back in Thornfell (its first delivery)
  if TH and village.state(TH.id).first_delivery then lib.enqueue("xTh") end
  local o = village.state(ORRIN.id)
  -- the fallback: Saint Orrin reaches stage 2 before any train of the player's stops there
  if o.stage >= 2 then m28() end
  if heard_m28() and o.stage >= 2 then lib.enqueue("m29") end
  -- question 3: the reaction once Saint Orrin has used 300 more bricks (as question 2)
  local R = storage.radio
  if R.sent.m29 and not s.reacted3 then
    s.base3 = s.base3 or (o.used["stone-brick"] or 0)
    if (o.used["stone-brick"] or 0) - s.base3 >= 300 and ask.ready(3) then
      s.reacted3 = true
      ask.reaction(3, "m30")
    end
  end
end

---------------------------------------------------------------------------
-- Status and debug
---------------------------------------------------------------------------
local function ruin_word(R, skipped)
  if skipped then return {"toc-act3.not-placed"} end
  if not (R and R.built) then return {"toc-act3.not-built"} end
  return {"toc-state." .. (R.state == "awake" and "awake" or "dormant")}
end

function M.status()
  local s = st()
  local R = storage.sig and storage.sig.ruins and storage.sig.ruins[M.HL.id]
  local sk = s.skipped or {}
  return {"toc-act3.status", tostring(s.opened ~= nil), R and {"toc-state." .. (R.state == "awake" and "awake" or "dormant")}
    or {"toc-act3.not-placed"}, tostring(storage.radio and storage.radio.live == true),
    ruin_word(storage.ruins and storage.ruins[wells.ID], sk[wells.ID]),
    ruin_word(storage.ruins and storage.ruins[quay.ID], sk[quay.ID]),
    ruin_word(storage.ruins and storage.ruins[staithe.ID], sk[staithe.ID]),
    {"toc-works.state-" .. works.state(L.thornfell_causeway.id).state}, wall.status()}
end

function M.goto_target(where)
  if where == "saltmouth" or where == "viaduct" then
    return {x = L.viaduct.from.x - 8, y = L.viaduct.from.y + 4}
  elseif where == "halfway" or where == M.HL.id then
    local o, b = M.HL.origin, M.SPEC.box
    return {x = o.x + b.x, y = o.y + b.y + 4}
  elseif where == "wells" or where == wells.ID then
    local g = wells.LAYOUT.gap
    return {x = g.x + 4, y = g.y + 5}
  elseif where == "quay" or where == quay.ID then
    local g = quay.LAYOUT.gap
    return {x = g.x - 6, y = g.y - 4}
  elseif where == "staithe" or where == "tipple" then
    local t = where == "tipple" and staithe.LAYOUT.tipple or staithe.LAYOUT.centre
    return {x = t.x - 4, y = t.y + 2}
  elseif where == "causeway" or where == L.thornfell_causeway.id then
    local b = L.thornfell_causeway.board
    return {x = b.x - 2, y = b.y + 3}
  elseif where == "number-one" or where == "gate" then
    local g = L4.gate
    return {x = g.x - 6, y = (g.y1 + g.y2) / 2}
  elseif M.VILLAGES[where] then
    local d = M.VILLAGES[where]
    return {x = d.halt.x, y = d.halt.y + 4}
  end
end

return M
