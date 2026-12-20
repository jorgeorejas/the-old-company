-- Act III, ruin 2: Saint Orrin quay (docs/acto3.md; slice 9 of docs/prototipo.md, v0.11.1;
-- apuesta, 18 Dec 2026, Claude).
--
-- The coast refinery runs advanced oil processing (100 crude and 50 water every 5 s into 25 heavy,
-- 45 light and 55 gas). It has stood still since the Company left: its light oil tank is full and
-- a refinery stops when any one of its outputs has nowhere to go. The heavy oil goes to the heavy
-- tank, and the Company tanker takes up to 2,000 of it every 4 minutes; the gas goes along the
-- quay's gas main to Saint Orrin, which burns 1,200 a minute. The light oil tank's outlet ends at
-- an empty footing, with a water main beside it and the gas main past it: whatever uses up 540
-- light oil a minute there (light oil cracking into the gas main, as the Company meant, or solid
-- fuel from light oil) lets the refinery turn. Since 0.11.3 the Marsh wells patent (the Ebbwater
-- Wells) brings back the Company's own light oil cracking, in a chemical plant with Oil processing;
-- Advanced oil processing (blue science) still does it too. The goal says so up front.
--
-- Wakes when the refinery has run at 90 % or more (10.8 cycles a minute) over the last 60 s; the
-- crude tank holds 20,000, enough for about 16 minutes. Gives the Fluid wagon key back (scripts/
-- keys.lua), the refinery and the tanks; the tanker keeps coming. xQ1 and xQ2 at 10 and 20 min,
-- counted from when the quay is found with the Marsh wells patent (or Advanced oil processing)
-- researched and the act open.
local lib = require("scripts.lib")
local L = require("layout-act3")

local M = {}
local Q = L.quay
M.ID = Q.id
M.LAYOUT = Q
local WINDOW = 60

local function R() return lib.ruin(M.ID) end
M.state = R

local function opened() return storage.act3 ~= nil and storage.act3.opened ~= nil end

---------------------------------------------------------------------------
-- Building, asleep
---------------------------------------------------------------------------
local function tank(surface, at, fluid, amount, all)
  local e = lib.make(surface, "toc-quay-tank", at)
  if e then
    all[#all + 1] = e
    if fluid then pcall(e.set_fluid, 1, {name = fluid, amount = amount}) end
  end
  return e
end

-- The heavy oil tank says on hover that the tanker takes it (and its sign, in M.build).
function M.tank_hover()
  local S = R()
  if S.heavy and S.heavy.valid then
    lib.set(S.heavy, "custom_status", {diode = defines.entity_status_diode.green, label = {"toc-act3.tank-heavy"}})
  end
end

function M.build(surface)
  local S = R()
  if S.built then return S end
  S.built = true
  local all = {}
  surface.request_to_generate_chunks({x = Q.centre.x, y = Q.centre.y}, 3)
  surface.force_generate_chunk_requests()
  S.refinery = lib.make(surface, "toc-coast-refinery", Q.refinery, defines.direction.north)
  if S.refinery then
    all[#all + 1] = S.refinery
    pcall(S.refinery.set_recipe, "toc-company-advanced-oil")
  end
  S.crude = tank(surface, Q.crude, "crude-oil", Q.crude.amount, all)
  S.heavy = tank(surface, Q.heavy, nil, nil, all)
  S.light = tank(surface, Q.light, "light-oil", 25000, all)
  S.main = lib.make(surface, "toc-gas-main", Q.main)
  if S.main then all[#all + 1] = S.main end
  local pipes = {}
  lib.pipe_line(surface, Q.heavy_pipe, pipes)
  lib.pipe_line(surface, Q.light_pipe, pipes)
  lib.pipe_line(surface, {{Q.stub.x, Q.stub.y}}, pipes)
  lib.pipe_line(surface, Q.gas_pipe, pipes)
  for _, p in ipairs(pipes) do all[#all + 1] = p end
  -- the Company's water: one main on the refinery's water inlet, one by the empty footing
  lib.water_main(surface, {Q.water.x, Q.water.y})
  lib.water_main(surface, {Q.gap_water.x, Q.gap_water.y})
  for _, e in pairs(all) do lib.lock(e) end
  M.tank_signs(surface)
  M.tank_hover()
  lib.gap_marker(surface, S, "toc-gap-quay", Q.gap)
  -- where the missing piece goes: the footing of what stood there (fourth pass: a white outline
  -- read as a debug box)
  S.gap_mark = lib.footing(surface, Q.gap, 3, 3)
  lib.sign(surface, {"toc-place.orrin-quay"}, {Q.label.x, Q.label.y})
  M.jetty(surface, S, all)
  S.entities, S.state = all, "dormant"
  S.hist = {}
  S.tanker_t0 = game.tick
  M.show_status()
  return S
end

---------------------------------------------------------------------------
-- The refinery's rate, what it says on hover
---------------------------------------------------------------------------
local function count(e)
  local ok, n = pcall(function() return e.products_finished + e.crafting_progress end)
  return ok and n or 0
end

function M.rate()
  local h = R().hist or {}
  if #h <= WINDOW then return nil end
  return (h[#h] - h[#h - WINDOW]) * 60 / WINDOW
end

local function status_of(e)
  local ok, st = pcall(function() return e.status end)
  return ok and st or nil
end

function M.show_status()
  local S = R()
  local e = S.refinery
  if S.state == "awake" or not (e and e.valid) then return end
  local st = status_of(e)
  local r = M.rate()
  local label, diode = nil, defines.entity_status_diode.yellow
  if st == defines.entity_status.full_output then
    label, diode = {"toc-act3.refinery-stopped"}, defines.entity_status_diode.red
  elseif st == defines.entity_status.no_ingredients or st == defines.entity_status.no_input_fluid then
    label, diode = {"toc-act3.refinery-no-crude"}, defines.entity_status_diode.red
  elseif r then
    label = {"toc-act3.refinery-running", math.floor(r / 12 * 100 + 0.5)}
  else
    label = {"toc-act3.refinery-starting"}
  end
  lib.set(e, "custom_status", {diode = diode, label = label})
end

---------------------------------------------------------------------------
-- The Company tanker: in for a minute every 4, it takes up to 2,000 heavy oil
---------------------------------------------------------------------------
local function tanker(S)
  local T = Q.tanker
  local phase = (game.tick - (S.tanker_t0 or 0)) % (T.every_s * 60)
  local in_port = phase < T.stay_s * 60
  if in_port and not S.tanker_in then
    S.tanker_in = true
    local took = 0
    if S.heavy and S.heavy.valid then
      local ok, f = pcall(S.heavy.remove_fluid, 1, T.takes)
      if ok and type(f) == "table" then took = f.amount or 0 elseif ok and type(f) == "number" then took = f end
    end
    S.tanker_took = (S.tanker_took or 0) + took
    local surface = lib.surface()
    local b = T.hull
    -- the tanker alongside: a ship needs no name in the air (lib.ship draws it); never two
    for _, o in pairs(S.hull or {}) do lib.destroy_render(o) end
    S.hull = lib.ship(surface, b, {style = "tanker"})
    M.arm(S)
  elseif not in_port and S.tanker_in then
    S.tanker_in = false
    for _, o in pairs(S.hull or {}) do lib.destroy_render(o) end
    S.hull = nil
    M.arm(S)
  end
end

---------------------------------------------------------------------------
-- The tanker jetty (tanker pass, v0.14.10; apuesta, 20 Dec 2026, Claude, docs/arte.md «Pantalán»)
---------------------------------------------------------------------------
-- The loading arm on the jetty head: swung out onto the tanker's manifold while it is alongside,
-- folded up on its riser while it is away.
function M.arm(S)
  if not S.jetty_art then return end
  if S.arm then lib.destroy_render(S.arm) end
  S.arm = lib.prop(lib.surface(), S.tanker_in and "jetty-arm-out" or "jetty-arm-stowed",
    {Q.jetty.at.x, Q.jetty.at.y}, {layer = "lower-object-overlay"})
end

-- The jetty (a prop over the water, under everything) and the Company's pipe to it: a pipe on the
-- heavy tank's south connection, then an underground pipe under the quay to the quay edge, where
-- the jetty's own pipe comes up; a line of cover slabs on the ground shows where it runs. Where
-- something of the player's stands on a head's tile (an old save), that piece of pipe is left
-- out; the jetty is drawn all the same.
function M.jetty(surface, S, all)
  local J = Q.jetty
  if not S.jetty_art then
    S.jetty_art = lib.prop(surface, "jetty", {J.at.x, J.at.y}, {layer = "floor"})
    -- the cover slabs over the underground pipe, on the ground between its two heads (under
    -- anything built over them)
    S.trench = lib.prop(surface, "pipe-trench", {(J.under[1].x + J.under[2].x) / 2, J.under[1].y}, {layer = "floor"})
  end
  if not S.jetty_pipes then
    S.jetty_pipes = {}
    -- what stands on a tile: trees and rocks go; anything built there keeps the tile (the ground
    -- itself may still be water in an old save whose made ground comes after, as for the rest of
    -- the quay: the tiles are not checked)
    local function taken(at)
      local ok, found = pcall(surface.find_entities_filtered,
        {area = {{at.x - 0.4, at.y - 0.4}, {at.x + 0.4, at.y + 0.4}}})
      if not ok then return nil end
      for _, e in pairs(found or {}) do
        if e.valid then
          if e.type == "tree" or e.type == "simple-entity" or e.type == "fish" then e.destroy()
          elseif e.type ~= "resource" and e.type ~= "corpse" and e.type ~= "character" and e.type ~= "item-entity" then
            return e
          end
        end
      end
    end
    local function put(name, at, dir)
      if taken(at) then
        log("[the-old-company] the jetty pipe has no room at " .. at.x .. "," .. at.y)
        return
      end
      local e = lib.make(surface, name, at, dir)
      if e then
        lib.lock(e)
        S.jetty_pipes[#S.jetty_pipes + 1] = e
        if all then all[#all + 1] = e end
      end
    end
    -- a plain pipe joins on all four sides: next to a pipe of the player's (an old save) it would
    -- run the heavy oil into their line, maybe into another fluid, so it is left out there
    local function beside_theirs(at)
      for _, d in pairs({{-1, 0}, {0, 1}}) do
        local ok, found = pcall(surface.find_entities_filtered,
          {area = {{at.x + d[1] - 0.4, at.y + d[2] - 0.4}, {at.x + d[1] + 0.4, at.y + d[2] + 0.4}}})
        for _, e in pairs(ok and found or {}) do
          local fb_ok, n = pcall(function() return #e.fluidbox end)
          if e.valid and fb_ok and n > 0 then
            local ours = false
            for _, c in pairs(all or {}) do if c == e then ours = true break end end
            if not ours then return e end
          end
        end
      end
    end
    if beside_theirs(J.tank_pipe) then
      log("[the-old-company] the jetty pipe would join a pipe of the player's at the heavy tank")
    else
      put("pipe", J.tank_pipe)
    end
    -- a pipe-to-ground's direction is the side its pipe end faces
    put("toc-jetty-pipe", J.under[1], defines.direction.west)
    put("toc-jetty-pipe", J.under[2], defines.direction.east)
  end
  M.arm(S)
end

-- What each tank holds and the gas main, names on Company plates by them (fourth pass: «Crude
-- oil» and «Light oil» are names, as a tank's name painted on it; the heavy tank's plate says
-- «Heavy oil», the tanker that takes it on its hover: a sentence on a sign read as a tutorial)
function M.tank_signs(surface)
  -- the plates an older version put up (another spot, or the heavy tank's sentence) come down first
  lib.unsign({"toc-act3.tank-heavy"}); lib.unsign({"toc-act3.tank-crude"}); lib.unsign({"toc-act3.tank-light"})
  lib.sign(surface, {"toc-act3.tank-crude"}, {Q.crude.x, Q.crude.y - 2.2})
  lib.sign(surface, {"toc-act3.sign-heavy"}, {Q.heavy.x, Q.heavy.y - 2.2})
  lib.sign(surface, {"toc-act3.tank-light"}, {Q.light.x + 6, Q.light.y + 0.5})   -- east of the gas pipe
  lib.sign(surface, {"toc-act3.gas-main"}, {Q.main.x, Q.main.y - 2.2})
end

-- Saves from before this pass's props (world_text 3): the tanker alongside drawn again (it was a
-- vector shape), the tanks' plates as this pass names them; the gap's white outline is its
-- footing now (lib.migrate_props).
function M.after_props()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.entities) then return end
  M.tank_signs(lib.surface())
  if S.tanker_in and S.hull then
    for _, o in pairs(S.hull) do lib.destroy_render(o) end
    S.hull = lib.ship(lib.surface(), Q.tanker.hull, {style = "tanker"})
  end
end

-- Saves from before the fifth pass of the ships (0.14.7): the tanker alongside is drawn again,
-- with its foam (the old sprite is gone already, lib.clear_ships).
function M.after_ships()
  local S = storage.ruins and storage.ruins[M.ID]
  if not S then return end
  S.hull = nil
  if S.tanker_in then S.hull = lib.ship(lib.surface(), Q.tanker.hull, {style = "tanker"}) end
end

-- Saves from before the tanker pass (0.14.10): the tanker berthed 9 tiles off the quay with no way
-- ashore. The jetty and its pipe go in, and a tanker alongside is drawn again at the jetty.
function M.after_jetty()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.built and S.entities) then return end
  local surface = lib.surface()
  for _, o in pairs(S.hull or {}) do lib.destroy_render(o) end
  S.hull = nil
  if S.tanker_in then S.hull = lib.ship(surface, Q.tanker.hull, {style = "tanker"}) end
  M.jetty(surface, S, S.entities)
  -- an awake quay's Company pieces are the player's to use: the new pipe like the rest
  if S.state == "awake" then
    for _, e in pairs(S.jetty_pipes or {}) do
      if e.valid then lib.wake(e) end
    end
  end
end

---------------------------------------------------------------------------
-- Waking
---------------------------------------------------------------------------
local function wake()
  local S = R()
  if S.state == "awake" then return end
  lib.wake_all(S)
  if S.refinery and S.refinery.valid then lib.set(S.refinery, "custom_status", nil) end
  M.tank_hover()
  lib.grant_tech("fluid-wagon")
  lib.note({"toc-msg.quay-awake"})
  lib.enqueue("xQ")
end
M.force_wake = wake

---------------------------------------------------------------------------
-- Every second
---------------------------------------------------------------------------
function M.tick()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.built) then return end
  -- Saint Orrin burns the gas main's gas; the tanker comes for the heavy oil, asleep or awake
  if S.main and S.main.valid then pcall(S.main.remove_fluid, 1, Q.main_burn) end
  tanker(S)
  if S.state == "awake" then return end
  local e = S.refinery
  S.hist = S.hist or {}
  S.hist[#S.hist + 1] = (e and e.valid) and count(e) or 0
  if #S.hist > WINDOW + 1 then table.remove(S.hist, 1) end
  lib.watch(M.ID, Q.centre, nil, "xQ1", "xQ2", nil, {needs = {"toc-patent-marsh-wells", "advanced-oil-processing"}, held = function() return not opened() end})
  M.show_status()
  local r = M.rate()
  if r and r >= Q.wake_rate and opened() then wake() end
end

function M.status()
  local S = R()
  return S.state, M.rate()
end

return M
