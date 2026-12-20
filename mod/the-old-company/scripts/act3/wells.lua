-- Act III, ruin 1: the Ebbwater Wells (docs/acto3.md; slice 9 of docs/prototipo.md, v0.11.1;
-- apuesta, 18 Dec 2026, Claude).
--
-- The still on the marsh refines crude oil to petroleum gas (basic oil processing: 100 crude
-- every 5 s, 20 a second at full speed). The Company's three wells give it 16.5 a second (5.5
-- each), so it runs at 82 %. The fourth footing is empty: a pumpjack of the player's there (on
-- the player's own power: there is none on the marsh) puts another 5.5 a second into the ring of
-- Company pipe round it and the still runs full. The Company wells are scenery: the script pumps
-- their crude into the still, because a pumpjack of the player's force would research Oil
-- processing by its own trigger the moment the act opened. The first crude the player's pumpjack
-- mines does that instead, as in any game.
--
-- Wakes when the still has run at 95 % or more (11.4 cycles a minute) over the last 60 s. Gives
-- the patent Marsh wells, the still, the holder and the pipes (the still can change recipe), the
-- street's gas lamps, xW. The stuck hints xW1 and xW2 come at 10 and 20 min, counted from when
-- the wells are found with Oil gathering researched and the act open.
local lib = require("scripts.lib")
local L = require("layout-act3")

local M = {}
local W = L.wells
M.ID = W.id
M.LAYOUT = W
local WINDOW = 60 -- seconds the wake rate is measured over

local function R() return lib.ruin(M.ID) end
M.state = R

local function opened() return storage.act3 ~= nil and storage.act3.opened ~= nil end

---------------------------------------------------------------------------
-- Building, asleep
---------------------------------------------------------------------------
local function ring_points()
  local r = W.ring
  return {{r.x1, r.y1}, {r.x2, r.y1}, {r.x2, r.y2}, {r.x1, r.y2}, {r.x1, r.y1 + 1}}
end

function M.build(surface)
  local S = R()
  if S.built then return S end
  S.built = true
  local all = {}
  local function add(e) if e then all[#all + 1] = e end return e end
  surface.request_to_generate_chunks({x = W.centre.x, y = W.centre.y}, 3)
  surface.force_generate_chunk_requests()
  -- the Company's three wells (scenery, they rock their horseheads)
  S.decor = {}
  for _, p in ipairs(W.decor) do
    local e = lib.make(surface, "toc-company-pumpjack", p)
    if e then lib.lock(e); S.decor[#S.decor + 1] = e end
  end
  -- the ring of Company pipe round the empty footing, and the trunk down to the still
  local pipes = lib.pipe_line(surface, ring_points())
  lib.pipe_line(surface, W.trunk, pipes)
  for _, p in ipairs(pipes) do add(p) end
  S.still = add(lib.make(surface, "toc-ebbwater-still", W.still, defines.direction.south))
  if S.still then pcall(S.still.set_recipe, "toc-company-basic-oil") end
  S.holder = add(lib.make(surface, "toc-gas-holder", W.holder))
  for _, e in pairs(all) do lib.lock(e) end
  -- the gas lamps of Ebbwater's street, dead until the still burns again
  S.lamps = {}
  for _, p in ipairs(W.lamps) do
    local e = lib.make(surface, "toc-dead-lamp", p)
    if e then lib.lock(e); S.lamps[#S.lamps + 1] = e end
  end
  lib.gap_marker(surface, S, "toc-gap-well", W.gap)
  S.gap_mark = lib.draw("draw_rectangle", {surface = surface, filled = false, width = 2, color = {0.75, 0.75, 0.75, 0.5},
    left_top = {W.gap.x - 1.5, W.gap.y - 1.5}, right_bottom = {W.gap.x + 1.5, W.gap.y + 1.5}, draw_on_ground = true})
  lib.label(surface, {"toc-place.ebbwater-wells"}, {W.label.x, W.label.y}, 2.5)
  S.entities, S.state = all, "dormant"
  S.hist = {}
  M.show_status()
  return S
end

---------------------------------------------------------------------------
-- The still's rate, what it says on hover
---------------------------------------------------------------------------
local function count(e)
  local ok, n = pcall(function() return e.products_finished + e.crafting_progress end)
  return ok and n or 0
end

-- Cycles a minute over the last WINDOW seconds (nil until the window is full).
function M.rate()
  local S = R()
  local h = S.hist or {}
  if #h <= WINDOW then return nil end
  return (h[#h] - h[#h - WINDOW]) * 60 / WINDOW
end

local function output_full(e)
  local ok, st = pcall(function() return e.status end)
  return ok and st == defines.entity_status.full_output
end

function M.show_status()
  local S = R()
  local e = S.still
  if S.state == "awake" or not (e and e.valid) then return end
  local r = M.rate()
  local label
  if output_full(e) then
    label = {"toc-act3.still-full"}
  elseif r then
    label = {"toc-act3.still-status", string.format("%.1f", r * 100 / 60), math.floor(r / 12 * 100 + 0.5)}
  else
    label = {"toc-act3.still-starting"}
  end
  lib.set(e, "custom_status", {diode = defines.entity_status_diode.yellow, label = label})
end

---------------------------------------------------------------------------
-- Waking
---------------------------------------------------------------------------
local function light_lamps(S)
  for i, e in pairs(S.lamps or {}) do
    if e.valid and e.name == "toc-dead-lamp" then
      local s, pos = e.surface, e.position
      e.destroy()
      local l = s.create_entity{name = "toc-gas-lamp", position = pos, force = "player"}
      if l then lib.lock(l); pcall(l.create_build_effect_smoke) end
      S.lamps[i] = l
    end
  end
end

local function wake()
  local S = R()
  if S.state == "awake" then return end
  lib.wake_all(S)
  if S.still and S.still.valid then lib.set(S.still, "custom_status", nil) end
  light_lamps(S)
  lib.grant_tech("toc-patent-marsh-wells")
  lib.note({"toc-msg.wells-awake", {"technology-name.toc-patent-marsh-wells"}})
  lib.enqueue("xW")
end
M.force_wake = wake

---------------------------------------------------------------------------
-- Every second
---------------------------------------------------------------------------
function M.tick()
  local S = storage.ruins and storage.ruins[M.ID]
  if not (S and S.built) then return end
  local e = S.still
  -- the Company wells pump on, asleep or awake, while the still takes crude
  if e and e.valid then pcall(e.add_fluid, 1, {name = "crude-oil", amount = W.feed}) end
  -- Ebbwater burns the holder's gas
  local h = S.holder
  if h and h.valid then pcall(h.remove_fluid, 1, W.burn) end
  if S.state == "awake" then return end
  S.hist = S.hist or {}
  S.hist[#S.hist + 1] = (e and e.valid) and count(e) or 0
  if #S.hist > WINDOW + 1 then table.remove(S.hist, 1) end
  lib.watch(M.ID, W.centre, nil, "xW1", "xW2", nil, {needs = "oil-gathering", held = function() return not opened() end})
  M.show_status()
  -- a well put in before the act opens counts once it is open (the story comes in order)
  local r = M.rate()
  if r and r >= W.wake_rate and opened() then wake() end
end

function M.status()
  local S = R()
  local r = M.rate()
  return S.state, r
end

return M
