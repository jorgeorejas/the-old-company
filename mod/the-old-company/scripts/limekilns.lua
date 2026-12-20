-- Act I ruin: the Limekilns. Gap = proportion. Three kilns, and the Company left one drill to feed them.
-- Wakes when all three kilns keep burning (each within every 10 s) for 60 s.
local lib = require("scripts.lib")
local DIR = lib.DIR

local K = {}
local KR = lib.find_ruin("limekilns")
K.ID, K.RUIN = "limekilns", KR

local WAKE_SECONDS = 60
local BELT_X = KR.x - 15.5           -- vertical belt from the quarry
local BELT_Y = KR.y - 0.5            -- horizontal belt along the kilns
local HEAD_Y = -606.5                -- belt head in the rich middle of the limestone patch
local KILNS_X = {KR.x - 10, KR.x - 4, KR.x + 2}
local KILN_Y = KR.y + 2

local function quarry()
  for _, r in pairs(lib.layout.resources) do
    if r.name == "stone" and math.abs(r.x - KR.x) < 60 and r.y < KR.y then return r end
  end
end

function K.build(surface)
  local R = lib.ruin(K.ID)
  local box = lib.ruin_box(KR, 1)
  lib.clear_floor(surface, box)
  local all, feed = {}, {}
  local function add(e, is_feed)
    if not e then return end
    all[#all + 1] = e
    if is_feed then feed[#feed + 1] = e end
    return e
  end
  local make = lib.make

  -- Quarry belt: from inside the patch down to the kilns, then along them.
  for y = HEAD_Y, BELT_Y - 1 do
    add(make(surface, "transport-belt", {BELT_X, y}, DIR.south), true)
  end
  for x = BELT_X, KILNS_X[3] + 4.5 do
    add(make(surface, "transport-belt", {x, BELT_Y}, DIR.east), true)
  end
  -- The Company's one drill at the belt head.
  R.drill = add(make(surface, "burner-mining-drill", {BELT_X - 0.5, HEAD_Y - 1.5}, DIR.south), true)
  if R.drill then pcall(function() R.drill.get_fuel_inventory().insert{name = "coal", count = 20} end) end

  R.kilns = {}
  for _, kx in pairs(KILNS_X) do
    local kiln = add(make(surface, "toc-lime-kiln", {kx, KILN_Y}), true)
    R.kilns[#R.kilns + 1] = kiln
    local feed_pos = {x = kx - 0.5, y = BELT_Y + 1}
    add(lib.make_inserter(surface, feed_pos, {x = kx - 0.5, y = BELT_Y}, {x = kx - 0.5, y = KILN_Y - 0.5}), true)
    local out_pos = {x = kx - 0.5, y = KILN_Y + 1.5}
    add(lib.make_inserter(surface, out_pos, {x = kx - 0.5, y = KILN_Y + 0.5}, {x = kx - 0.5, y = KILN_Y + 2.5}), true)
    add(make(surface, "toc-brick-stack", {kx - 0.5, KILN_Y + 2.5}))
  end

  K.notes(surface)
  for _, e in pairs(all) do lib.sleep(e) end
  R.entities, R.feed, R.state, R.seconds = all, feed, "dormant", 0
  R.overlay = lib.dim(surface, box)
  lib.label(surface, {"toc-place." .. KR.id}, {KR.x, KR.y - KR.h / 2 - 1.5}, 2.5)
end

-- What each piece says on hover (lib.hover_note): what goes in and what comes out.
-- There is no marked gap here: the gap is how much stone reaches the kilns.
function K.notes(surface)
  local R = lib.ruin(K.ID)
  if R.state == "awake" then return end
  lib.hover_note(R.drill, "quarry-drill")
  for y = HEAD_Y, BELT_Y - 1 do lib.hover_note_at(surface, {x = BELT_X, y = y}, "kiln-belt", "transport-belt") end
  for x = BELT_X, KILNS_X[3] + 4.5 do lib.hover_note_at(surface, {x = x, y = BELT_Y}, "kiln-belt", "transport-belt") end
  for _, kx in pairs(KILNS_X) do
    lib.hover_note_at(surface, {x = kx - 0.5, y = BELT_Y + 1}, "kiln-in-inserter", "burner-inserter")
    lib.hover_note_at(surface, {x = kx, y = KILN_Y}, "kiln", "toc-lime-kiln")
    lib.hover_note_at(surface, {x = kx - 0.5, y = KILN_Y + 1.5}, "kiln-out-inserter", "burner-inserter")
    lib.hover_note_at(surface, {x = kx - 0.5, y = KILN_Y + 2.5}, "brick-stack", "toc-brick-stack")
  end
end

-- Any drill built on the limestone wakes the line up (stirring).
function K.on_built(e)
  if e.type ~= "mining-drill" then return end
  local R = lib.ruin(K.ID)
  if R.state ~= "dormant" or e.surface.name ~= lib.SURFACE then return end
  local q = quarry()
  if not q or lib.dist(e.position, q) > q.radius + 6 then return end
  R.state, R.seconds = "stirring", 0
  for _, f in pairs(R.feed) do if f.valid then lib.stir(f) end end
  -- The Company drill was built before its ore was laid and cached "no resources":
  -- rebuild it so it starts mining.
  if R.drill and R.drill.valid then
    local surface, pos, dir = R.drill.surface, R.drill.position, R.drill.direction
    R.drill.destroy()
    local d = lib.make(surface, "burner-mining-drill", pos, dir)
    if d then
      pcall(function() d.get_fuel_inventory().insert{name = "coal", count = 20} end)
      for i, f in pairs(R.feed) do if not f.valid then R.feed[i] = d end end
      for i, f in pairs(R.entities) do if not f.valid then R.entities[i] = d end end
      R.drill = d
      lib.hover_note(d, "quarry-drill")
    end
  end
end

local function wake()
  local R = lib.ruin(K.ID)
  lib.wake_all(R)
  lib.grant_tech("toc-company-brickwork")
  lib.enqueue("xL")
end

function K.tick()
  local R = lib.ruin(K.ID)
  lib.watch(K.ID, {x = KR.x, y = KR.y}, nil, "xL1", "xL2", {"washery"})
  if R.state ~= "stirring" then return end
  -- A kiln counts as burning if it worked in the last 10 s: kilns fed from one
  -- belt take turns, and the line is judged by its rhythm, not one instant.
  R.last = R.last or {}
  local all_burning = #R.kilns > 0
  for i, k in pairs(R.kilns) do
    local ok, st = pcall(function() return k.status end)
    if k.valid and ok and st == defines.entity_status.working then R.last[i] = game.tick end
    if not (R.last[i] and game.tick - R.last[i] <= 600) then all_burning = false end
  end
  if all_burning then R.seconds = R.seconds + 1 else R.seconds = 0 end
  if R.seconds >= WAKE_SECONDS then wake() end
end

function K.upkeep()
  local R = lib.ruin(K.ID)
  lib.refuel(R.entities)
end

function K.status()
  local R = lib.ruin(K.ID)
  return {"toc-msg.status-limekilns", {"toc-state." .. R.state}, R.seconds or 0}
end

K.force_wake = wake
return K
