-- The villages of Act II: Grindle Row (Cwm Doran) and Low Kessick (Samar).
-- Decided in the villages area: continuous use every minute with up to 30 min of reserve,
-- four stages that each add houses and a good (coal, bricks, bread and tins, parts),
-- villages never die or lose a stage, Trust shared by every village, bread spoils in
-- 30 min and tins in 3 h (under 50 % fresh they pay half Trust), what spoils stays in the
-- goods shed for the player to take away, and a circuit signal with what is missing.
-- Act II has stages 1 to 3; stage 4 (parts) waits for the coast.
-- Act III (slice 8, v0.11.0; apuesta, 18 Dec 2026, Claude, docs/acto3.md) adds the coast's
-- villages, Marrow Bank and Saint Orrin (layout-act3.lua), each with its habit (Marrow Bank keeps
-- the books, Saint Orrin has the fleet), and stage 4 for every village: gears and engines, open
-- once act III is (act3.open, when the Maestro Pit wakes).
local lib = require("scripts.lib")
local L = require("layout-act2")
local L3 = require("layout-act3")

local V = {}

local RESERVE_MIN = 30
-- trust per unit used; perishable goods check freshness; rate: per minute at stages 1 and 2
local GOODS = {
  coal = {rate = 30, trust = 1},
  ["stone-brick"] = {rate = 20, trust = 2},
  ["toc-bread"] = {rate = 10, trust = 4, fresh = true},
  ["toc-tins"] = {rate = 5, trust = 6, fresh = true},
  -- stage 4, parts (docs/acto3.md): gears 20 a minute for 1 Trust each, engines 2 for 10
  ["iron-gear-wheel"] = {rate = 20, trust = 1},
  ["engine-unit"] = {rate = 2, trust = 10},
  -- Ebbwater burns solid fuel where the others burn coal (slice 9, v0.11.1, docs/acto3.md)
  ["solid-fuel"] = {rate = 10, trust = 3},
}
-- Use grows with the stage (apuesta, 17 Dec 2026, Claude, after the round-5 blind playtests:
-- both players met every demand on foot and a veteran who wanted trains never needed one).
-- Stages 1 and 2 stay walkable; stage 3 takes twice the coal and bricks and twice the bread and
-- tins (0.10.1; three times the coal and bricks in 0.9.9-0.10.0, which round 8's veteran found
-- a cliff: his line could not keep up): on foot, 66 of the 80 inventory slots every half hour.
-- Still possible on foot (a short shed costs no Trust, it only earns none); the Halts are the
-- easy way, and pay more. The shed and the goals say the next stage's use before it begins.
local STAGES = {
  {goods = {"coal"}, grow = {good = "coal", used = 600}},
  {goods = {"coal", "stone-brick"}, grow = {good = "stone-brick", used = 600}},
  -- stage 3: bread and tins; it grows to stage 4 after 600 bread, but only once the coast is
  -- open (act III): until then it is the last stage (`coast`)
  {goods = {"coal", "stone-brick", "toc-bread", "toc-tins"},
   rates = {coal = 60, ["stone-brick"] = 40, ["toc-bread"] = 20, ["toc-tins"] = 10},
   -- Trust a unit pays at stage 3 (apuesta, 18 Dec 2026, Claude, after blind round 8: the
   -- veteran had 14,000 Trust by 3:33 and the 1,500 bridge felt cheap). Stage 3 pays half per
   -- unit of every good, so a stocked village pays about twice what it paid at stage 2 a minute
   -- (140, or 210 by rail), not seven times.
   -- Ebbwater's solid fuel too, at half (since 0.11.3, round 9: it burnt three times as much
   -- from stage 3 and was paid in full)
   trust = {coal = 0.5, ["stone-brick"] = 1, ["toc-bread"] = 2, ["toc-tins"] = 3, ["solid-fuel"] = 1.5},
   grow = {good = "toc-bread", used = 600, coast = true}},
  -- stage 4: parts (gears and engines), the last stage; stage 3's goods at stage 3's use and
  -- Trust, the parts at their own
  {goods = {"coal", "stone-brick", "toc-bread", "toc-tins", "iron-gear-wheel", "engine-unit"},
   rates = {coal = 60, ["stone-brick"] = 40, ["toc-bread"] = 20, ["toc-tins"] = 10,
     ["iron-gear-wheel"] = 20, ["engine-unit"] = 2},
   trust = {coal = 0.5, ["stone-brick"] = 1, ["toc-bread"] = 2, ["toc-tins"] = 3, ["solid-fuel"] = 1.5}},
}
-- Is the coast open (act III)? Stage 4 waits for it, and the coast's villages sleep until then.
function V.coast_open() return storage.act3 ~= nil and storage.act3.opened ~= nil end
-- "Finish the work" at Number One's furnace (act IV, v0.12.2): the villages stay at their stage,
-- still asking and paying Trust (storage.villages_frozen, scripts/act4/decision.lua)
function V.frozen() return storage.villages_frozen ~= nil end
local function can_grow(gr) return gr and not V.frozen() and (not gr.coast or V.coast_open()) end
-- Trust one unit of good g pays at this stage (before freshness and the rail bonus).
local function unit_trust(stage, g)
  local st = STAGES[stage]
  return (st and st.trust and st.trust[g]) or GOODS[g].trust
end
-- What a village of this stage uses of good g a minute.
local function rate(stage, g)
  local st = STAGES[stage]
  return (st and st.rates and st.rates[g]) or GOODS[g].rate
end
V.rate = rate

-- The Halts (apuesta, 17 Dec 2026, Claude): a train stop the player builds within HALT_R tiles
-- of a village's halt sign is that village's Halt. A train standing at it has its cargo wagons
-- unloaded into the goods shed by the villagers (what the village wants now, UNLOAD_S of each
-- good a second per wagon, as far as the shed has room), and goods that came by rail earn
-- RAIL_BONUS more Trust when the village uses them. The first train at a Halt is a radio beat.
V.HALT_R = 30
V.UNLOAD_S = 200
V.RAIL_BONUS = 0.5
V.RAIL_GOAL = 500 -- goods unloaded at a Halt for the act goal "rail" (scripts/goals.lua)
-- Only a train that has stood at another train stop since it last stood at the Halt is
-- unloaded (apuesta, 18 Dec 2026, Claude, after blind round 7; watch_trains below): a wagon
-- parked at the Halt and filled by hand would otherwise pay the rail Trust for walked goods and
-- meet the rail goal with no line at all. In 0.9.9 a train had to be seen 100 tiles away
-- from the sign instead, and a veteran's short loop by the village never counted.
-- A stop within HALT_ZONE tiles of a sign but not HALT_R says it is too far to be the Halt.
V.HALT_ZONE = 60
V.STAGES, V.GOODS = STAGES, GOODS
V.unit_trust = function(stage, g) return unit_trust(stage, g) end

-- The villages, in the order they appear. Grindle Row keeps its old storage place
-- (storage.act2.village) so saves from before Low Kessick carry on.
local DEFS = {L.village, L.low_kessick}
for _, d in ipairs(L3.villages or {}) do DEFS[#DEFS + 1] = d end
V.DEFS = DEFS
local BY_ID = {}
for _, d in ipairs(DEFS) do BY_ID[d.id] = d end
V.ID = L.village.id

-- A village's own view of a stage (slice 9, v0.11.1; apuesta, 18 Dec 2026, Claude): a village
-- with `fuel` (Ebbwater) wants that instead of coal at every stage, `fuel_rate` a minute (twice
-- as much from stage 3, like coal, at half the Trust; three times and full Trust before 0.11.3)
-- and grows to stage 2 after `fuel_grow` of it.
-- Thornfell (slice 10, v0.11.2): `coal_rate` is its coal a minute where the stage sets none
-- (stages 1 and 2).
local OWN = {}
local function stage_of(id, n)
  local d = BY_ID[id]
  local st = STAGES[n]
  if not (st and d and (d.fuel or d.coal_rate)) then return st end
  local key = id .. ":" .. n
  if OWN[key] then return OWN[key] end
  local o = {goods = {}, rates = {}}
  if d.coal_rate then
    for _, g in ipairs(st.goods) do o.goods[#o.goods + 1] = g end
    for g, r in pairs(st.rates or {}) do o.rates[g] = r end
    o.rates.coal = o.rates.coal or d.coal_rate
    if st.grow then o.grow = {good = st.grow.good, used = st.grow.used, coast = st.grow.coast} end
    OWN[key] = o
    return o
  end
  for _, g in ipairs(st.goods) do o.goods[#o.goods + 1] = (g == "coal") and d.fuel or g end
  for g, r in pairs(st.rates or {}) do if g ~= "coal" then o.rates[g] = r end end
  o.rates[d.fuel] = (d.fuel_rate or GOODS[d.fuel].rate) * (n >= 3 and 2 or 1)
  if st.grow then
    o.grow = {good = st.grow.good, used = st.grow.used, coast = st.grow.coast}
    if st.grow.good == "coal" then o.grow.good, o.grow.used = d.fuel, d.fuel_grow or st.grow.used end
  end
  OWN[key] = o
  return o
end
V.stage_of = stage_of
-- What village v uses of good g a minute at its stage.
local function vrate(v, g)
  local st = stage_of(v.id, v.stage)
  return (st and st.rates and st.rates[g]) or GOODS[g].rate
end
V.vrate = vrate

-- Goods whose item exists (bread and tins come with this mod; the test mocks have no prototypes).
local function is_item(g)
  local ok, r = pcall(function() return prototypes.item[g] end)
  if not ok then return true end
  return r ~= nil
end

local PLACE = {grindle = "toc-place.grindle", lowkessick = "toc-place.lowkessick", marrow = "toc-place.marrow",
  orrin = "toc-place.orrin", ebbwater = "toc-place.ebbwater", thornfell = "toc-place.thornfell"}
V.PLACE = PLACE
-- A village with a `work` (Thornfell) is empty until the villages rebuild that work (works.lua).
local function work_done(id)
  local w = storage.act2 and storage.act2.works and storage.act2.works[id]
  return w ~= nil and w.state == "done"
end
V.work_done = work_done
local function empty(d) return d.work ~= nil and not work_done(d.work) end
-- A coast village before act III opens: built, but its board waits for the line.
local function asleep(d) return d.act == 3 and (not V.coast_open() or empty(d)) end
V.asleep = function(id) return asleep(BY_ID[id or V.ID]) end

-- The compass word for "b as seen from a" (north, north-east, ...), as the reminders say it.
local COMPASS = {"north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"}
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
function V.compass(a, b)
  local dx, dy = b.x - a.x, b.y - a.y
  return COMPASS[math.floor(((atan2(dx, -dy) / (2 * math.pi)) % 1) * 8 + 0.5) % 8 + 1]
end

local function S(id)
  id = id or V.ID
  storage.act2 = storage.act2 or {}
  local v
  if id == V.ID then
    v = storage.act2.village
  else
    storage.act2.villages = storage.act2.villages or {}
    v = storage.act2.villages[id]
  end
  if not v then
    v = {stage = 1, used = {}, acc = {}, houses = {}, lit = {}, built = false}
    if id == V.ID then storage.act2.village = v else storage.act2.villages[id] = v end
  end
  v.id = id
  return v
end
V.state = S

function V.trust() return (storage.act2 and storage.act2.trust) or 0 end
local function add_trust(n)
  storage.act2 = storage.act2 or {}
  storage.act2.trust = (storage.act2.trust or 0) + n
end
V.add_trust = add_trust

---------------------------------------------------------------------------
-- Building
---------------------------------------------------------------------------
local function house(surface, x, y)
  local walls = {}
  for dx = -3, 3 do
    for _, dy in pairs({-2, 2}) do
      if not (dy == 2 and dx == 0) then -- the door
        walls[#walls + 1] = lib.make(surface, "stone-wall", {x + dx + 0.5, y + dy + 0.5})
      end
    end
  end
  for dy = -1, 1 do
    walls[#walls + 1] = lib.make(surface, "stone-wall", {x - 3 + 0.5, y + dy + 0.5})
    walls[#walls + 1] = lib.make(surface, "stone-wall", {x + 3 + 0.5, y + dy + 0.5})
  end
  for _, w in pairs(walls) do if w then lib.lock(w) end end
  return {x = x + 0.5, y = y + 0.5, walls = walls}
end

local function light_house(h, dim)
  if h.light and not (h.dim and not dim) then return end
  if h.light then lib.destroy_render(h.light); lib.destroy_render(h.glow) end
  local surface = lib.surface()
  h.dim = dim or nil
  h.light = lib.draw("draw_light", {sprite = "utility/light_small", surface = surface, target = {h.x, h.y},
    scale = dim and 1.0 or 1.6, intensity = dim and 0.45 or 0.85, color = {1, 0.78, 0.45}, minimum_darkness = 0.2})
  -- the lit window: the lamps' soft glass glow, tinted (review of v0.14.5, 19 dic 2026, Claude: it
  -- was a hard orange square, the last flat shape in the world after the fourth pass)
  h.glow = lib.lamp_glass(surface, {h.x, h.y}, dim and {0.7, 0.5, 0.2, 0.35} or {0.9, 0.65, 0.25, 0.55},
    dim and 0.8 or 1.0)
end

-- Older saves (any before this review, the signs branch's own too): each lit house's square goes,
-- its glow comes. On every mod update; a house already glowing is left as it is.
function V.lights_again()
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    for _, h in ipairs(v.houses or {}) do
      local glowing = false
      pcall(function() glowing = h.glow and h.glow.valid and h.glow.type == "sprite" end)
      if (h.light or h.glow) and not glowing then
        lib.destroy_render(h.glow)
        h.glow = lib.lamp_glass(lib.surface(), {h.x, h.y},
          h.dim and {0.7, 0.5, 0.2, 0.35} or {0.9, 0.65, 0.25, 0.55}, h.dim and 0.8 or 1.0)
      end
    end
  end
end

local function build_row(surface, d, v, r)
  local row = d.rows[r]
  if not row then return end
  v.rows_built = v.rows_built or {}
  if v.rows_built[r] then return end
  v.rows_built[r] = true
  -- floor under the new row (never over water)
  lib.clear_floor(surface, {left_top = {x = row.x[1] - 5, y = row.y - 4},
    right_bottom = {x = row.x[#row.x] + 5, y = row.y + 4}}, nil, true)
  for _, x in ipairs(row.x) do
    local h = house(surface, x, row.y)
    h.row = r
    v.houses[#v.houses + 1] = h
    -- Low Kessick leaves a lamp in every window, lived in or not
    if d.lamps_lit then light_house(h, true) end
  end
end

function V.build(surface, id)
  local d = BY_ID[id or V.ID]
  local v = S(d.id)
  if v.built then return end
  v.built = true
  v.rows_built = {}
  -- yard: worn paving under the terrace and the goods shed (a coast village: its reserved site)
  if d.act == 3 then
    lib.clear_floor(surface, d.yard, nil, true)
  else
    lib.clear_floor(surface, {left_top = {x = d.x - 54, y = d.depot.y - 3}, right_bottom = {x = d.x + 44, y = d.y + 24}},
      nil, d.id ~= V.ID) -- Grindle Row keeps its old yard
  end
  build_row(surface, d, v, 1)
  -- Thornfell: every row stands from the start, empty and dark
  if d.all_rows then for r = 2, #d.rows do build_row(surface, d, v, r) end end

  v.depot = lib.make(surface, "toc-village-depot", {d.depot.x, d.depot.y})
  if v.depot then
    lib.set(v.depot, "minable_flag", false)
    lib.set(v.depot, "destructible", false)
  end
  v.signal = lib.make(surface, "toc-village-signal", {d.signal.x + 0.5, d.signal.y + 0.5})
  if v.signal then
    lib.set(v.signal, "minable_flag", false)
    lib.set(v.signal, "destructible", false)
    lib.set(v.signal, "operable", false)
  end

  local place = PLACE[d.id]
  -- the village's name, its halt sign (the Halt zone is measured from it) and its goods shed are
  -- Company signs; the village's stage, Trust and waiting are on the shed's hover and in the
  -- goals window (apuesta, 19 dic 2026, Claude: no words in the air)
  lib.sign(surface, {place}, {d.x + 4, d.y - 9})
  lib.sign(surface, {"toc-place.halt-of", {place}}, {d.halt.x, d.halt.y - 3})
  lib.sign(surface, {"toc-place.grindle-depot"}, {d.depot.x, d.depot.y - 1.8})
  V.refresh_status(d.id)
end

-- The drawing office (apuesta, 18 Dec 2026, Claude, after blind round 8): from stage 2 a lab
-- that needs no power stands by the goods shed, so the patent the village finds can be
-- researched there instead of 2,000 tiles away at the player's labs.
function V.place_office(d, v)
  if v.office and v.office.valid then return v.office end
  local surface = lib.surface()
  if not surface then return end
  local at = {x = d.depot.x - 9.5, y = d.depot.y + 0.5}
  local pos = surface.find_non_colliding_position("toc-drawing-office", at, 12, 1, true)
  if not pos then return end
  local e = lib.make(surface, "toc-drawing-office", pos)
  if not e then return end
  lib.set(e, "minable_flag", false)
  lib.set(e, "destructible", false)
  pcall(function()
    e.custom_status = {diode = defines.entity_status_diode.green, label = {"entity-status.toc-drawing-office"}}
  end)
  v.office = e
  return e
end

-- Older saves: Grindle Row was built with rows 1 (and maybe 2) before rows were tracked.
local function fix_rows(v)
  if v.rows_built then return end
  v.rows_built = {}
  for _, h in ipairs(v.houses) do v.rows_built[h.row] = true end
end

---------------------------------------------------------------------------
-- Lights in the windows
---------------------------------------------------------------------------
-- How many houses of each row are lived in: row r fills with the good its stage added.
local ROW_GOOD = {[1] = {"coal", 75}, [2] = {"stone-brick", 100}, [3] = {"toc-bread", 40}, [4] = {"iron-gear-wheel", 60}}
local function update_lights(d, v)
  local n, want = {}, {}
  if d.all_rows then
    -- Thornfell: one row lit for each stage, from the first family back
    for r = 1, #d.rows do want[r] = (v.first_delivery and v.stage >= r) and #d.rows[r].x or 0 end
    for _, h in ipairs(v.houses) do
      n[h.row] = (n[h.row] or 0) + 1
      if n[h.row] <= (want[h.row] or 0) then light_house(h) end
    end
    return
  end
  for r, rg in pairs(ROW_GOOD) do
    local good, per = rg[1], rg[2]
    if r == 1 and d.fuel then good, per = d.fuel, 25 end
    local u = v.used[good] or 0
    want[r] = (u > 0 and d.rows[r]) and math.min(#d.rows[r].x, 1 + math.floor(u / per)) or 0
    n[r] = 0
  end
  for _, h in ipairs(v.houses) do
    n[h.row] = (n[h.row] or 0) + 1
    if n[h.row] <= (want[h.row] or 0) then light_house(h) end
  end
end

---------------------------------------------------------------------------
-- Demand
---------------------------------------------------------------------------
local function inv(v)
  return v.depot and v.depot.valid and v.depot.get_inventory(defines.inventory.chest)
end

local function have(i, g)
  if not i then return 0 end
  local ok, n = pcall(i.get_item_count, g)
  return ok and n or 0
end

function V.missing(id)
  local v = S(id)
  local out = {}
  local i = inv(v)
  for _, g in ipairs(stage_of(v.id, v.stage).goods) do
    out[g] = math.max(0, vrate(v, g) * RESERVE_MIN - have(i, g))
  end
  return out
end

local function update_signal(v)
  if not (v.signal and v.signal.valid) then return end
  local miss = V.missing(v.id)
  pcall(function()
    local cb = v.signal.get_or_create_control_behavior()
    local sec = cb.get_section(1) or cb.add_section()
    local slot = 1
    for _, g in ipairs(stage_of(v.id, v.stage).goods) do
      if is_item(g) then
        sec.set_slot(slot, {value = {type = "item", name = g, quality = "normal"}, min = miss[g]})
        slot = slot + 1
      end
    end
    -- the habit's own signal: F minutes until the fleet (Saint Orrin), B Trust in the books
    local q = V.quirk_signal(v)
    if q then
      sec.set_slot(slot, {value = {type = "virtual", name = q.name, quality = "normal"}, min = q.count})
      slot = slot + 1
    end
    for k = slot, 8 do pcall(sec.clear_slot, k) end
  end)
end

-- The village's state (stage, Trust, waiting for the line, empty) is read on the goods shed's
-- hover: read it again now (it was also drawn over the village until 0.14.5).
function V.refresh_status(id)
  local v = S(id)
  if v.built and V.hover then pcall(V.hover, v) end
end

---------------------------------------------------------------------------
-- What the shed and the board say on hover (apuesta, 17 Dec 2026, Claude: in two blind
-- playtests nobody could tell what Grindle Row wanted, when it would grow, or why the bread
-- sat in the shed until it spoiled). The same status line as act I's hover notes.
---------------------------------------------------------------------------
function V.item_name(g)
  local ok, n = pcall(function() return prototypes.item[g].localised_name end)
  if ok and n then return n end
  return {"item-name." .. g}
end

-- A list of localised parts joined with ", " (nested so it never passes 20 parameters).
local function join(parts)
  if #parts == 0 then return "" end
  local out = parts[1]
  for k = 2, #parts do out = {"", out, ", ", parts[k]} end
  return out
end
V.join = join

-- Each wanted good with what the shed is short of: "[coal] Coal 588 short".
function V.wants_text(id)
  local v = S(id)
  local miss = V.missing(id)
  local parts = {}
  for _, g in ipairs(stage_of(v.id, v.stage).goods) do
    if is_item(g) then
      if (miss[g] or 0) > 0 then
        parts[#parts + 1] = {"toc-village.want-short", g, V.item_name(g), miss[g]}
      else
        parts[#parts + 1] = {"toc-village.want-ok", g, V.item_name(g)}
      end
    end
  end
  return join(parts)
end

-- How far the village is from its next stage: {good, used, need, next stage} or nil at the last.
function V.growth(id)
  local v = S(id)
  local d = BY_ID[v.id]
  if d and d.keep_min then return nil end -- Thornfell grows on its kept reserve, not on goods used
  local gr = stage_of(v.id, v.stage).grow
  if not can_grow(gr) then return nil end
  return {good = gr.good, used = math.min(v.used[gr.good] or 0, gr.used), need = gr.used, next = v.stage + 1}
end

-- What a stage uses a minute, every good: "From stage 3 it uses, a minute: 60 Coal, 40 ..."
-- (apuesta, 18 Dec 2026, Claude: round 8's veteran met stage 3's use only once it had begun).
function V.rates_text(stage)
  local st = STAGES[stage]
  if not st then return "" end
  local parts = {}
  for _, g in ipairs(st.goods) do
    if is_item(g) then parts[#parts + 1] = {"toc-village.rate-good", rate(stage, g), g, V.item_name(g)} end
  end
  return {"toc-village.stage-rates", stage, join(parts)}
end

function V.grow_text(id)
  local d = BY_ID[id or V.ID]
  if d and d.keep_min then
    local v = S(d.id)
    if V.frozen() then return {"toc-village.grow-frozen", v.stage} end
    if v.stage >= #STAGES then return {"toc-village.grow-last"} end
    return {"toc-village.grow-keep", v.stage + 1, d.keep_min}
  end
  if V.frozen() then return {"toc-village.grow-frozen", S(id).stage} end
  local g = V.growth(id)
  if not g then return {"toc-village.grow-last"} end
  return {"toc-village.grow-next", g.next, g.need, V.item_name(g.good), g.used, V.rates_text(g.next)}
end

-- Goods a later stage wants, each with its stage; nil if none.
function V.later(id)
  local v = S(id)
  local now, out = {}, {}
  for _, g in ipairs(stage_of(v.id, v.stage).goods) do now[g] = true end
  for st = v.stage + 1, #STAGES do
    -- a stage that waits for the coast is not named before it opens
    if not can_grow(STAGES[st - 1].grow) then break end
    for _, g in ipairs(stage_of(v.id, st).goods) do
      if not now[g] and is_item(g) then
        now[g] = true
        out[#out + 1] = {good = g, stage = st}
      end
    end
  end
  return out
end

function V.later_text(id)
  local parts = {}
  for _, l in ipairs(V.later(id)) do parts[#parts + 1] = {"toc-village.later-good", l.good, V.item_name(l.good), l.stage} end
  if #parts == 0 then return "" end
  return {"toc-village.later", join(parts)}
end

function V.shed_status(id)
  local v = S(id)
  local d = BY_ID[v.id]
  if d and asleep(d) then
    if V.coast_open() and empty(d) then return {"toc-village.shed-empty", {PLACE[d.id]}} end
    return {"toc-village.shed-asleep", {PLACE[d.id]}}
  end
  return {"toc-village.shed-status", v.stage, V.trust(), V.wants_text(id), V.grow_text(id), V.later_text(id),
    V.quirk_text(id)}
end

local function update_hover(v)
  local miss = V.missing(v.id)
  local short, all_empty = false, true
  for g, n in pairs(miss) do
    if is_item(g) then
      if n > 0 then short = true end
      if n < vrate(v, g) * RESERVE_MIN then all_empty = false end
    end
  end
  local diode = defines.entity_status_diode
  local d = (not short) and diode.green or (all_empty and diode.red or diode.yellow)
  local label = V.shed_status(v.id)
  for _, e in pairs({v.depot, v.signal}) do
    if e and e.valid then lib.set(e, "custom_status", {diode = d, label = label}) end
  end
end
V.hover = update_hover

-- The shed's hover and demand board read again now, not at the next second (apuesta, 17 Dec
-- 2026, Claude: both round-4 playtests saw "900 short" right after filling the shed). From
-- control.lua when a player fills or empties the shed, closes it, or points at it.
function V.refresh_entity(e)
  if e and e.valid and e.type == "train-stop" then
    V.mark_stop(e)
    return true
  end
  if not (e and e.valid and e.name == "toc-village-depot") then return false end
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    if v.depot == e then
      update_signal(v)
      update_hover(v)
      return true
    end
  end
  return false
end

-- A good a later stage wants, found in the shed: say once that it will wait there (and may spoil).
local function warn_early(d, v, i)
  v.warned = v.warned or {}
  for _, l in ipairs(V.later(v.id)) do
    if not v.warned[l.good] and have(i, l.good) > 0 then
      v.warned[l.good] = true
      local key = GOODS[l.good].fresh and "toc-msg.village-not-yet-stale" or "toc-msg.village-not-yet"
      lib.note({key, {PLACE[d.id]}, V.item_name(l.good), l.stage})
    end
  end
end

local function unlock(name)
  if not name then return end
  pcall(function()
    local t = game.forces["player"].technologies[name]
    if t and not t.enabled then
      t.enabled = true
      t.visible_when_disabled = true
      lib.note({"toc-msg.patent-open", {"technology-name." .. name}})
    end
  end)
end
V.unlock = unlock

local function grow(d, v)
  local surface = lib.surface()
  v.stage = v.stage + 1
  build_row(surface, d, v, v.stage)
  for _, h in ipairs(v.houses) do
    if h.row == v.stage then
      for _, w in pairs(h.walls) do if w and w.valid then pcall(w.create_build_effect_smoke) end end
    end
  end
  local place = {PLACE[d.id]}
  lib.note({"toc-msg.village-stage", place, v.stage})
  v.stage_tick = v.stage_tick or {}
  v.stage_tick[v.stage] = game.tick
  if v.stage == 2 then
    -- what it wants now and when bread comes (the playtests baked bread an hour too early)
    local g = V.growth(d.id)
    lib.note({"toc-msg.village-stage2", place, g and g.need or 600})
    -- where its bricks' stone is (apuesta, 17 Dec 2026, Claude: a round-5 playtest found no
    -- stone near Low Kessick when it asked for 600 bricks); the act goals pin it too
    -- in words too (since 0.9.10: the map link alone showed as an empty place in round 7)
    if d.stone then
      lib.note({"toc-msg.village-stone", place, math.floor(lib.dist(d.stone, d) + 0.5), {"toc-remind.dir-" .. V.compass(d, d.stone)},
        d.stone.x, d.stone.y, ("[gps=%d,%d,%s]"):format(d.stone.x, d.stone.y, lib.SURFACE)})
    end
    unlock(d.unlocks)
    if V.place_office(d, v) then lib.note({"toc-msg.village-office", place}) end
  elseif v.stage == 3 then
    if d.fuel then
      lib.note({"toc-msg.village-stage3-fuel", place, vrate(v, d.fuel), V.item_name(d.fuel), vrate(v, "stone-brick")})
    else
      lib.note({"toc-msg.village-stage3", place, rate(3, "coal"), rate(3, "stone-brick")})
    end
  elseif v.stage == 4 then
    lib.note({"toc-msg.village-stage4", place, rate(4, "iron-gear-wheel"), rate(4, "engine-unit")})
  end
  lib.siren()
end

-- Take n of good g from the shed. Perishable goods are taken freshest last (the oldest
-- first, as a shopkeeper would); returns how many were taken and the Trust they pay. Trust
-- keeps its fractions from one second to the next (half a Trust a coal at stage 3, half as
-- much again by rail), in v.trust_frac.
local take_plain
local keep_tick
local function take(d, i, g, n, v)
  local per = unit_trust(v and v.stage or 1, g)
  local got, trust = take_plain(d, i, g, n, per)
  -- the first goods used are the ones the villagers unloaded off a train: they pay more
  local r = v and math.min(got, (v.rail and v.rail[g]) or 0) or 0
  if r > 0 then
    v.rail[g] = v.rail[g] - r
    v.rail_used = (v.rail_used or 0) + r
    trust = trust + trust * (r / got) * V.RAIL_BONUS
  end
  if not v then return got, math.floor(trust + 0.5) end
  -- an older save kept only the rail bonus's fractions
  local b = trust + (v.trust_frac or 0) + (v.rail_frac or 0)
  v.rail_frac = nil
  local whole = math.floor(b + 1e-9)
  v.trust_frac = b - whole
  return got, whole
end

take_plain = function(d, i, g, n, per)
  local spec = GOODS[g]
  per = per or spec.trust
  if not spec.fresh then
    local got = i.remove{name = g, count = n}
    return got, got * per
  end
  if g == "toc-tins" and d.tins_trust then per = per * d.tins_trust end
  local half_under = (g == "toc-bread" and d.fresh_bread) or 0.5
  local got, trust = 0, 0
  -- the stalest stacks first
  local stacks = {}
  for k = 1, #i do
    local st = i[k]
    if st.valid_for_read and st.name == g then
      local sp = 0
      pcall(function() sp = st.spoil_percent or 0 end)
      stacks[#stacks + 1] = {st = st, sp = sp}
    end
  end
  table.sort(stacks, function(a, b) return a.sp > b.sp end)
  for _, s in ipairs(stacks) do
    if got >= n then break end
    local t = math.min(n - got, s.st.count)
    local fresh = 1 - s.sp
    if t >= s.st.count then s.st.clear() else s.st.count = s.st.count - t end
    got = got + t
    trust = trust + t * (fresh < half_under and per / 2 or per)
  end
  return got, trust
end


---------------------------------------------------------------------------
-- The Halts: trains unloaded into the goods shed
---------------------------------------------------------------------------
-- Every player train stop within HALT_R tiles of a village's halt sign is one of its Halts.
local function halt_stops(d)
  local ok, list = pcall(lib.surface().find_entities_filtered,
    {type = "train-stop", position = {d.halt.x, d.halt.y}, radius = V.HALT_R, force = "player"})
  return ok and list or {}
end
local function halt_stop(d, v)
  if v.halt_stop and v.halt_stop.valid then return v.halt_stop end
  v.halt_stop = nil
  -- look again every 10 s only (a search of a small circle)
  if v.halt_look and game.tick - v.halt_look < 600 then return end
  v.halt_look = game.tick
  v.halt_stop = halt_stops(d)[1]
  return v.halt_stop
end
V.halt_stop = function(id) local d = BY_ID[id or V.ID] return halt_stop(d, S(d.id)) end

-- Which village's Halt a train stop is, if any; and the nearest village sign it is too far from
-- (within HALT_ZONE but not HALT_R), with the distance.
local function stop_village(stop)
  local near, nd
  for _, d in ipairs(DEFS) do
    if d.halt then
      local dd = lib.dist(stop.position, d.halt)
      if dd <= V.HALT_R then return d, nil, dd end
      if dd <= V.HALT_ZONE and (not nd or dd < nd) then near, nd = d, dd end
    end
  end
  return nil, near, nd
end
V.stop_village = stop_village

-- What a train stop says on hover, and over it on the ground (apuesta, 18 Dec 2026, Claude,
-- after blind round 7: a veteran's train stood at a stop by the sign and nothing said whether it
-- counted). A Halt says so and what makes a train count; a stop just too far from a sign says
-- how far, and how near it has to be.
local function stop_text(stop)
  local d, near, dd = stop_village(stop)
  if d then return {"toc-village.stop-halt", {PLACE[d.id]}}, true end
  if near then return {"toc-village.stop-too-far", {PLACE[near.id]}, math.floor(dd + 0.5), V.HALT_R}, false end
end

local function mark_stop(stop)
  if not (stop and stop.valid) then return end
  storage.toc_stops = storage.toc_stops or {}
  local k = stop.unit_number
  local old = storage.toc_stops[k]
  if old then lib.destroy_render(old.text); lib.destroy_render(old.mark) end
  local text, ok = stop_text(stop)
  if not text then
    storage.toc_stops[k] = nil
    pcall(function() stop.custom_status = nil end)
    return
  end
  local diode = defines.entity_status_diode
  lib.set(stop, "custom_status", {diode = ok and diode.green or diode.red, label = text})
  -- the words are the stop's hover; on it, in Alt-mode, a check or a cross as small as the game's
  -- own status icons, on the stop's body (apuesta, 19 dic 2026, Claude: the sentence used to
  -- float over the stop; a larger check high over it read as a stray marker)
  local icon = ok and "virtual-signal/signal-check" or "virtual-signal/signal-deny"
  if not helpers.is_valid_sprite_path(icon) then icon = ok and "utility/check_mark_green" or "utility/warning_icon" end
  storage.toc_stops[k] = {stop = stop, mark = lib.draw("draw_sprite", {sprite = icon, surface = stop.surface,
    target = {entity = stop, offset = {0, -0.4}}, x_scale = 0.4, y_scale = 0.4, only_in_alt_mode = true})}
  -- a stop built near a sign rings the Halt zone on the ground, as the rail goal does (after
  -- the stop is stored: the ring marks the stops it finds that are not, and would mark this
  -- one twice)
  V.show_halt_zones()
end
V.mark_stop = mark_stop

-- Older saves (0.14.5): each stop that said whether it is a Halt in words over it gets its icon.
function V.remark_stops()
  for _, rec in pairs(storage.toc_stops or {}) do
    if rec.stop and rec.stop.valid then mark_stop(rec.stop) end
  end
end

-- A train stop built anywhere: the villages look for their Halt at once, not in 10 s, and the
-- stop says on hover whether it is a village's Halt.
function V.on_built_stop(e)
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    if not (v.halt_stop and v.halt_stop.valid) then v.halt_look = nil end
  end
  mark_stop(e)
end

-- The Halt zone: a ring of HALT_R tiles round each built village's halt sign, once the rail goal
-- is open (scripts/goals.lua), so a player sees where a stop counts. On the map always; on the
-- ground only for a player who points at a halt sign or a train stop, or holds a train stop, as
-- the game shows a roboport's or a beacon's reach (second pass, 19 dic 2026, Claude: always on
-- the ground, it read as a debug overlay).
local function zone_ground(v, players)
  for i = 1, 2 do
    local o = v.zone and v.zone[i]
    if o and o.valid then
      pcall(function()
        if #players > 0 then o.players = players; o.visible = true else o.visible = false end
      end)
    end
  end
end

function V.show_halt_zones()
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    local gone = v.zone and v.zone[1] and not v.zone[1].valid
    if v.built and d.halt and (not v.zone or gone) then
      local surface = lib.surface()
      v.zone = {
        lib.draw("draw_circle", {surface = surface, target = {d.halt.x, d.halt.y}, radius = V.HALT_R, width = 6,
          color = {0.55, 0.85, 0.45, 0.55}, filled = false, draw_on_ground = true, visible = false}),
        lib.draw("draw_circle", {surface = surface, target = {d.halt.x, d.halt.y}, radius = V.HALT_R,
          color = {0.12, 0.2, 0.08, 0.12}, filled = true, draw_on_ground = true, visible = false}),
        lib.draw("draw_circle", {surface = surface, target = {d.halt.x, d.halt.y}, radius = V.HALT_R, width = 4,
          color = {0.55, 0.85, 0.45, 0.8}, filled = false, render_mode = "chart"}),
      }
      -- stops built before (a save from 0.9.9) say on hover whether they count
      local ok, list = pcall(surface.find_entities_filtered,
        {type = "train-stop", position = {d.halt.x, d.halt.y}, radius = V.HALT_ZONE, force = "player"})
      for _, st in pairs(ok and list or {}) do
        if not (storage.toc_stops and storage.toc_stops[st.unit_number]) then V.mark_stop(st) end
      end
    end
  end
end

-- Older saves: the rings drawn always on the ground are drawn again, hidden until pointed at.
function V.halt_zones_again()
  local had = false
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    if v.zone then had = true end
    for _, o in pairs(v.zone or {}) do lib.destroy_render(o) end
    v.zone = nil
  end
  if had then V.show_halt_zones() end
end

-- Who sees each ring on the ground now: players pointing at a halt sign or a stop near it, or
-- holding a train stop.
function V.update_zone_views()
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    if v.zone and d.halt then
      local who = {}
      for _, p in pairs(game.connected_players) do
        local show = false
        pcall(function()
          local c = p.cursor_stack
          if c and c.valid_for_read and c.name == "train-stop" then show = true end
          if p.cursor_ghost and p.cursor_ghost.name and p.cursor_ghost.name.name == "train-stop" then show = true end
          local e = p.selected
          if e and e.valid and (e.type == "train-stop" or e.name:find("^toc%-sign")) then
            local dx, dy = e.position.x - d.halt.x, e.position.y - d.halt.y
            if dx * dx + dy * dy <= V.HALT_ZONE * V.HALT_ZONE then show = true end
          end
        end)
        if show then who[#who + 1] = p end
      end
      zone_ground(v, who)
    end
  end
end

-- Say something once to the players near a spot: a flying text there and a line in the chat.
local function tell(pos, text)
  for _, player in pairs(game.connected_players) do
    if player.surface.name == lib.SURFACE then
      pcall(player.create_local_flying_text, {text = text, position = pos, time_to_live = 300})
    end
  end
  lib.note(text)
end

-- Which train stop a standing train is at: the one its schedule stopped it at, or (driven by
-- hand) a stop within 12 tiles of either end.
local function standing_at(t)
  local st
  pcall(function() st = t.station end)
  if st and st.valid then return st end
  -- a train on its schedule stands at a stop only when the stop holds it: one waiting at a
  -- signal by the Halt has not been there, and keeps its due
  local manual = true
  pcall(function() manual = t.manual_mode end)
  if not manual then return nil end
  local best, bd
  for _, end_ in pairs({t.front_stock, t.back_stock}) do
    if end_ and end_.valid then
      local ok, list = pcall(end_.surface.find_entities_filtered, {type = "train-stop", position = end_.position, radius = 12})
      for _, s in pairs(ok and list or {}) do
        local dd = lib.dist(s.position, end_.position)
        if not bd or dd < bd then best, bd = s, dd end
      end
    end
  end
  return best
end

-- The trains of the Valley, by train id (apuesta, 18 Dec 2026, Claude, after blind round 7; it
-- replaces the 0.9.9 rule of 100 tiles from the sign, which no short local line ever met): a
-- train is unloaded at a village's Halt once it has stood at another train stop (not one of that
-- village's Halts) since it last stood at the Halt. A wagon parked at the Halt and filled by hand
-- never qualifies; an honest line of any length does. Looked at once a second.
--   r.from[id]   stood at another stop since its last Halt visit
--   r.halt[id]   standing at (or just left) that village's Halt
--   r.at         the stop it stands at now (nil while it moves)
--   r.told[id]   said why it is not unloaded, this visit
--   r.got[id]    goods unloaded this visit
local function watch_trains()
  local tm = game.train_manager
  if not tm then return end
  local ok, list = pcall(tm.get_trains, {surface = lib.surface()})
  if not ok then return end
  local old = storage.toc_trains or {}
  local T = {}
  for _, t in pairs(list or {}) do
    local fs = t.valid and t.front_stock
    if fs and fs.valid then
      local r = old[t.id] or {}
      -- a record from 0.9.9 (far/inside): a train that had come from afar keeps its due
      if not r.from then r = {from = r.far or {}} end
      r.halt, r.told, r.got = r.halt or {}, r.told or {}, r.got or {}
      T[t.id] = r
      if t.speed ~= 0 then
        r.still, r.at = false, nil
      elseif not r.still then
        r.still = true
        r.at = standing_at(t)
      end
      if r.at and not r.at.valid then r.at = nil end
      local hd = r.at and stop_village(r.at)
      for _, d in ipairs(DEFS) do
        if d.halt then
          local id = d.id
          if r.at and hd == d then
            r.halt[id] = true
          elseif r.at then
            r.from[id] = true -- stood at a stop that is not this village's Halt
          end
          -- moving off the Halt: what it unloaded is said, and it needs another stop again
          if r.halt[id] and not (r.at and hd == d) then
            r.halt[id] = nil
            r.from[id] = false
            r.told[id] = nil
            if (r.got[id] or 0) > 0 then
              local v = S(id)
              if v.unload_now and v.unload_now.train == t.id then V.finish_unload(d, v) end
            end
            r.got[id] = nil
          end
        end
      end
    end
  end
  storage.toc_trains = T -- trains that are gone are forgotten
end
V.watch_trains = watch_trains

local function train_rec(t)
  return storage.toc_trains and storage.toc_trains[t.id]
end

-- Did this train come from another stop since it last stood at village d's Halt?
local function came_from_other(t, d)
  local r = train_rec(t)
  return r ~= nil and r.from[d.id] == true
end

-- Trains standing at the Halt with a locomotive, each with its cargo wagons.
local function trains_at(stop)
  local out, by = {}, {}
  local ok, list = pcall(stop.surface.find_entities_filtered, {type = "cargo-wagon", position = stop.position, radius = 24})
  for _, w in pairs(ok and list or {}) do
    local t = w.train
    local still = false
    pcall(function()
      local locos = t.locomotives
      still = t.speed == 0 and ((#locos.front_movers + #locos.back_movers) > 0)
    end)
    if still then
      local e = by[t.id]
      if not e then
        e = {train = t, wagons = {}}
        by[t.id] = e
        out[#out + 1] = e
      end
      e.wagons[#e.wagons + 1] = w
    end
  end
  return out
end

-- The first train at a village's Halt, or any train after it: what the villagers unloaded in
-- all (round 6 heard "200 goods", the first second's worth, of a 1000-coal train) and what
-- stayed in the wagons.
function V.finish_unload(d, v)
  local u = v.unload_now
  v.unload_now = nil
  if not (u and u.n > 0) then return end
  if not v.first_train then
    v.first_train = game.tick
    v.first_train_n = u.n
    if u.left > 0 then
      lib.note({"toc-msg.halt-first-left", {PLACE[d.id]}, u.n, u.left})
    else
      lib.note({"toc-msg.halt-first", {PLACE[d.id]}, u.n})
    end
    lib.enqueue("xR1")
  end
end

local function cargo_left(e, wanted)
  local n = 0
  for _, w in ipairs(e.wagons) do
    local c = w.get_inventory(defines.inventory.cargo_wagon)
    if c then
      for _, g in ipairs(wanted) do n = n + c.get_item_count(g) end
    end
  end
  return n
end

local function unload(d, v, i)
  local stops = halt_stops(d)
  if #stops == 0 then return end
  local wanted = {}
  for _, g in ipairs(stage_of(v.id, v.stage).goods) do if is_item(g) then wanted[#wanted + 1] = g end end
  local moved, seen = 0, {}
  for _, stop in ipairs(stops) do
    for _, e in ipairs(trains_at(stop)) do
      local r = train_rec(e.train)
      if seen[e.train.id] then
        -- standing by two Halts of the same village: unloaded once
      elseif not came_from_other(e.train, d) then
        seen[e.train.id] = true
        -- why it is not unloaded, once a visit
        if r and not r.told[d.id] then
          r.told[d.id] = true
          tell(stop.position, {"toc-msg.halt-not-from-other", {PLACE[d.id]}})
        end
      else
        seen[e.train.id] = true
        local here, full = 0, false
        for _, w in ipairs(e.wagons) do
          local cargo = w.get_inventory(defines.inventory.cargo_wagon)
          if cargo then
            for _, g in ipairs(wanted) do
              local n = math.min(V.UNLOAD_S, cargo.get_item_count(g))
              if n > 0 then
                -- perishable goods keep their freshness: stack by stack
                local left = n
                for k = 1, #cargo do
                  if left <= 0 then break end
                  local st = cargo[k]
                  if st.valid_for_read and st.name == g then
                    local c = math.min(left, st.count)
                    local put = 0
                    pcall(function()
                      local spoil = st.spoil_percent
                      put = i.insert{name = g, count = c, spoil_percent = spoil}
                    end)
                    if put == 0 then pcall(function() put = i.insert{name = g, count = c} end) end
                    if put > 0 then
                      if put >= st.count then st.clear() else st.count = st.count - put end
                      left = left - put
                      here = here + put
                      v.rail = v.rail or {}
                      v.rail[g] = (v.rail[g] or 0) + put
                    end
                    if put < c then full = true break end -- the shed is full of it
                  end
                end
              end
            end
          end
        end
        moved = moved + here
        if r then r.got[d.id] = (r.got[d.id] or 0) + here end
        if here > 0 then
          local u = v.unload_now
          if not (u and u.train == e.train.id) then
            if u then V.finish_unload(d, v) end
            u = {train = e.train.id, n = 0, left = 0}
            v.unload_now = u
          end
          u.n = u.n + here
          u.left = cargo_left(e, wanted)
          pcall(function()
            for _, player in pairs(game.connected_players) do
              player.create_local_flying_text{text = {"toc-msg.halt-unloaded", here}, position = stop.position, time_to_live = 90}
            end
          end)
        else
          -- nothing came off this second: the unloading of this train is over
          local u = v.unload_now
          if u and u.train == e.train.id then
            u.left = cargo_left(e, wanted)
            V.finish_unload(d, v)
          end
          if r and not r.told[d.id] then
            r.told[d.id] = true
            if (r.got[d.id] or 0) == 0 then
              if full then
                tell(stop.position, {"toc-msg.halt-shed-full", {PLACE[d.id]}})
              else
                tell(stop.position, {"toc-msg.halt-nothing-wanted", {PLACE[d.id]}, V.wants_text(d.id)})
              end
            end
          end
        end
      end
    end
  end
  if moved > 0 then
    v.rail_total = (v.rail_total or 0) + moved
  end
  -- what the player takes back out of the shed is no longer rail goods
  for g, n in pairs(v.rail or {}) do
    local h = have(i, g)
    if n > h then v.rail[g] = h end
  end
end

-- Goods unloaded at every Halt so far.
function V.rail_total()
  local n = 0
  for _, d in ipairs(DEFS) do n = n + (S(d.id).rail_total or 0) end
  return n
end

---------------------------------------------------------------------------
-- The coast villages' habits (apuesta, 17 Dec 2026, Claude, docs/acto3.md)
---------------------------------------------------------------------------
-- Saint Orrin's fleet: every `every_min` minutes from when act III opened, the fleet is in for
-- the last `stay_min` of them, and the town uses `factor` times everything.
function V.fleet(id)
  local d = BY_ID[id]
  local v = S(id)
  if not (d and d.fleet and v.quirk_t0) then return nil end
  local every, stay = d.fleet.every_min * 3600, d.fleet.stay_min * 3600
  local phase = (game.tick - v.quirk_t0) % every
  local inport = phase >= every - stay
  local mins = inport and math.ceil((every - phase) / 3600) or math.ceil((every - stay - phase) / 3600)
  return {in_port = inport, minutes = mins, factor = d.fleet.factor}
end

-- Marrow Bank's books: Trust written in the ledger, paid every `every_min` minutes with `bonus` more.
function V.books(id)
  local d = BY_ID[id]
  local v = S(id)
  if not (d and d.books and v.quirk_t0) then return nil end
  local every = d.books.every_min * 3600
  local since = game.tick - (v.paid_tick or v.quirk_t0)
  return {book = math.floor(v.book or 0), minutes = math.max(0, math.ceil((every - since) / 3600)),
    bonus = math.floor(d.books.bonus * 100 + 0.5)}
end

-- Trust written in every village's books and not paid yet (Marrow Bank), whole.
function V.books_owed()
  local n = 0
  for _, d in ipairs(DEFS) do
    if d.books then n = n + math.floor(S(d.id).book or 0) end
  end
  return n
end

-- A work asked for on a notice board with the books' Trust counted: the books are settled now,
-- without their bonus (v0.14.1, after the tenth blind round: Trust sat at 5,999 of 6,000 for four
-- minutes while Marrow Bank held its Trust in the books). Returns what was paid.
function V.settle_books()
  local paid = 0
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    local book = math.floor(v.book or 0)
    if d.books and book > 0 then
      v.book = (v.book or 0) - book
      v.paid_total = (v.paid_total or 0) + book
      add_trust(book)
      paid = paid + book
      lib.note({"toc-msg.books-settled", {PLACE[d.id]}, book})
    end
  end
  return paid
end

-- The habit's signal on the demand board: F = minutes until the fleet comes in (0 while it is
-- in), B = Trust in the books not paid yet.
function V.quirk_signal(v)
  local f = V.fleet(v.id)
  if f then return {name = "signal-F", count = f.in_port and 0 or f.minutes} end
  local b = V.books(v.id)
  if b then return {name = "signal-B", count = b.book} end
  local d = BY_ID[v.id]
  if d and d.keep_min then return {name = "signal-K", count = math.floor((v.kept or 0) / 60)} end
end

-- Thornfell's kept reserve, as mm:ss.
local function mmss(sec)
  sec = math.floor(sec or 0)
  return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end
V.mmss = mmss

-- What the habit says on hover (and in the act goals): "" for a village without one.
function V.quirk_text(id)
  local f = V.fleet(id)
  if f then
    if f.in_port then return {"toc-village.fleet-in", f.factor, f.minutes} end
    return {"toc-village.fleet-out", f.minutes, f.factor}
  end
  local b = V.books(id)
  if b then return {"toc-village.books", b.book, b.minutes, b.bonus} end
  local d = BY_ID[id]
  if d and d.keep_min then
    local v = S(id)
    if v.stage >= #STAGES then return {"toc-village.keep-last"} end
    return {"toc-village.keep", mmss(v.kept), d.keep_min}
  end
  if d and d.fuel then
    -- what it burns, and (until the player can make it) the research that makes it
    local t = game.forces["player"].technologies["oil-processing"]
    if t and not t.researched then return {"toc-village.fuel-needs", d.fuel, V.item_name(d.fuel)} end
    return {"toc-village.fuel", d.fuel, V.item_name(d.fuel)}
  end
  return ""
end

-- What village d uses of good g this minute: Saint Orrin uses more while the fleet is in.
local function use_rate(d, v, g)
  local r = vrate(v, g)
  local f = d.fleet and V.fleet(d.id)
  if f and f.in_port then r = r * f.factor end
  return r
end

local function quirk_tick(d, v)
  -- Ebbwater won't burn Company coal: said once, the first time some is left in its shed
  if d.fuel and not v.coal_said then
    local i = inv(v)
    if i and have(i, "coal") > 0 then
      v.coal_said = game.tick
      lib.note({"toc-msg.village-no-coal", {PLACE[d.id]}, V.item_name(d.fuel)})
    end
  end
  if not (d.fleet or d.books) then return end
  v.quirk_t0 = v.quirk_t0 or game.tick
  local place = {PLACE[d.id]}
  local f = d.fleet and V.fleet(d.id)
  if f then
    -- the fleet coming in and sailing is said once each time, from the first delivery on
    if f.in_port ~= (v.fleet_in or false) then
      v.fleet_in = f.in_port
      if v.first_delivery then
        lib.note(f.in_port and {"toc-msg.fleet-in", place, f.factor, d.fleet.stay_min}
          or {"toc-msg.fleet-out", place, d.fleet.every_min - d.fleet.stay_min})
      end
    end
  end
  if d.books then
    local every = d.books.every_min * 3600
    v.paid_tick = v.paid_tick or v.quirk_t0
    if game.tick - v.paid_tick >= every then
      v.paid_tick = game.tick
      local book = v.book or 0
      if book > 0 then
        local paid = math.floor(book * (1 + d.books.bonus) + 0.5)
        v.book = 0
        v.paid_total = (v.paid_total or 0) + paid
        add_trust(paid)
        lib.note({"toc-msg.books-paid", place, paid, math.floor(book)})
      end
    end
  end
end

-- Thornfell remembers the winter (apuesta, 17 Dec 2026, Claude, docs/acto3.md): it grows only
-- after `keep_min` minutes in a row with something of everything its stage wants still in the
-- shed after it has taken its share. The clock starts with the first family back (the first
-- delivery), goes back to zero the second one good runs out (said once each time), and again
-- after each stage.
function keep_tick(d, v, i, gr)
  if not v.first_delivery then return end
  local short
  for _, g in ipairs(stage_of(v.id, v.stage).goods) do
    if is_item(g) and have(i, g) <= 0 then short = short or g end
  end
  if short then
    if (v.kept or 0) > 0 then
      lib.note({"toc-msg.keep-reset", {PLACE[d.id]}, V.item_name(short), mmss(v.kept), d.keep_min})
    end
    v.kept = 0
    return
  end
  v.kept = (v.kept or 0) + 1
  if can_grow(gr) and v.kept >= d.keep_min * 60 then
    v.kept = 0
    grow(d, v)
  end
end

local function tick_one(d)
  local v = S(d.id)
  if not v.built then return end
  -- a coast village before act III: its board waits for the line, and it uses nothing
  if asleep(d) then
    -- said again when the reason changes (Thornfell: waiting for the line, then empty)
    local why = V.coast_open() and "empty" or "line"
    if v.asleep_shown ~= why then
      v.asleep_shown = why
      update_hover(v)
      V.refresh_status(d.id)
    end
    return
  end
  if v.asleep_shown then v.asleep_shown = nil; V.refresh_status(d.id) end
  quirk_tick(d, v)
  fix_rows(v)
  -- a save that reached a stage before its row existed gets the row now
  for r = 1, v.stage do
    if not v.rows_built[r] and d.rows[r] then build_row(lib.surface(), d, v, r) end
  end
  -- a save from before 0.10.1 gets its drawing office at stage 2 or later
  if v.stage >= 2 and not (v.office and v.office.valid) and not v.office_tried then
    v.office_tried = true
    if V.place_office(d, v) then lib.note({"toc-msg.village-office", {PLACE[d.id]}}) end
  end
  local i = inv(v)
  if not i then return end
  unload(d, v, i)
  if not v.first_seen then
    for _, player in pairs(game.connected_players) do
      if player.surface.name == lib.SURFACE and lib.dist(player.position, d) < 90 then
        v.first_seen = game.tick
        if d.id == V.ID then lib.enqueue("m9") end
      end
    end
  end
  for _, g in ipairs(stage_of(v.id, v.stage).goods) do
    if is_item(g) then
      v.acc[g] = (v.acc[g] or 0) + use_rate(d, v, g) / 60
      local want = math.floor(v.acc[g])
      if want > 0 then
        local got, trust = take(d, i, g, want, v)
        v.acc[g] = v.acc[g] - want
        if got > 0 then
          v.used[g] = (v.used[g] or 0) + got
          -- Morwen's "a new street with your bricks" waits for the first bricks used (since
          -- 0.9.10: round 6 heard it at stage 2 with no brick delivered yet)
          if g == "stone-brick" and d.id == V.ID and not v.street_asked then
            v.street_asked = game.tick
            lib.enqueue("m21")
          end
          -- Marrow Bank writes its Trust in the books and pays it later (quirk_tick)
          if d.books then v.book = (v.book or 0) + trust else add_trust(trust) end
          if not v.first_delivery then
            v.first_delivery = game.tick
            if not v.first_seen then
              v.first_seen = game.tick
              if d.id == V.ID then lib.enqueue("m9") end
            end
          end
        end
      end
    end
  end
  local gr = stage_of(v.id, v.stage).grow
  if d.keep_min then
    keep_tick(d, v, i, gr)
  elseif can_grow(gr) and (v.used[gr.good] or 0) >= gr.used then
    grow(d, v)
  end
  update_lights(d, v)
  update_signal(v)
  update_hover(v)
  warn_early(d, v, i)
  V.refresh_status(d.id)
end

-- "Give it to the villages" at Number One's furnace (act IV, v0.12.2; docs/acto4.md): every village
-- that is lived in goes up a stage now; one already at its last stage gets `top` Trust instead.
-- A village nobody lives in yet (Thornfell before its causeway) is left as it is. Returns how
-- many went up and how many were paid.
function V.raise_all(top)
  local up, paid = 0, 0
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    if v.built and not asleep(d) then
      if v.stage < #STAGES then
        v.kept = 0
        grow(d, v)
        up = up + 1
      else
        add_trust(top or 0)
        paid = paid + 1
        lib.note({"toc-msg.village-top-trust", {PLACE[d.id]}, top or 0})
      end
      V.refresh_status(d.id)
    end
  end
  return {up = up, paid = paid}
end

-- The epilogue's pods ("Give it to the villages", slice 14, v0.13.1; docs/epilogo-impl.md «Paso
-- 6b»): is a village lived in (built, and not asleep), and one village up a stage (or `top` Trust
-- at its last). Returns "up", "paid" or nil.
function V.lived(id)
  local d = BY_ID[id]
  local v = d and S(id)
  return v ~= nil and v.built == true and not asleep(d)
end
function V.raise_one(id, top)
  local d = BY_ID[id]
  if not (d and V.lived(id)) then return nil end
  local v = S(id)
  local r
  if v.stage < #STAGES then
    v.kept = 0
    grow(d, v)
    r = "up"
  else
    add_trust(top or 0)
    lib.note({"toc-msg.village-top-trust", {PLACE[d.id]}, top or 0})
    r = "paid"
  end
  V.refresh_status(d.id)
  return r
end
-- Everything a village has used (its deliveries), for the second postcard
function V.used_total(id)
  local v = BY_ID[id] and S(id)
  local n = 0
  for _, k in pairs(v and v.used or {}) do n = n + k end
  return n
end

-- Every second: each village uses what it has, at its stage's rate.
function V.tick()
  watch_trains()
  for _, d in ipairs(DEFS) do tick_one(d) end
end

function V.status(id)
  local v = S(id)
  local u = v.used
  return {"toc-msg.status-village2", {PLACE[v.id]}, v.stage, V.trust(),
    u.coal or 0, u["stone-brick"] or 0, u["toc-bread"] or 0, u["toc-tins"] or 0}
end

function V.status_all()
  local out = {}
  for _, d in ipairs(DEFS) do
    if S(d.id).built then out[#out + 1] = V.status(d.id) end
  end
  return out
end

-- Debug: feed every village as if a train had unloaded.
function V.debug_feed(n)
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    local i = inv(v)
    if i then
      for _, g in ipairs(stage_of(v.id, v.stage).goods) do
        if is_item(g) then pcall(i.insert, {name = g, count = n or 200}) end
      end
    end
  end
end

return V
