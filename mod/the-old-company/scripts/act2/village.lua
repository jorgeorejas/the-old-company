-- The villages of Act II: Grindle Row (Cwm Doran) and Low Kessick (Samar).
-- Decided in the villages area: continuous use every minute with up to 30 min of reserve,
-- four stages that each add houses and a good (coal, bricks, bread and tins, parts),
-- villages never die or lose a stage, Trust shared by every village, bread spoils in
-- 30 min and tins in 3 h (under 50 % fresh they pay half Trust), what spoils stays in the
-- goods shed for the player to take away, and a circuit signal with what is missing.
-- Act II has stages 1 to 3; stage 4 (parts) waits for the coast.
local lib = require("scripts.lib")
local L = require("layout-act2")

local V = {}

local RESERVE_MIN = 30
-- trust per unit used; perishable goods check freshness; rate: per minute at stages 1 and 2
local GOODS = {
  coal = {rate = 30, trust = 1},
  ["stone-brick"] = {rate = 20, trust = 2},
  ["toc-bread"] = {rate = 10, trust = 4, fresh = true},
  ["toc-tins"] = {rate = 5, trust = 6, fresh = true},
}
-- Use grows with the stage (apuesta, 17 Dec 2026, Claude, after the round-5 blind playtests:
-- both players met every demand on foot and a veteran who wanted trains never needed one).
-- Stages 1 and 2 stay walkable; stage 3 takes three times the coal and bricks and twice the
-- bread and tins: on foot, 72 of the 80 inventory slots every half hour for the coal and
-- bricks alone. Still possible on foot (a short shed costs no Trust, it only earns none);
-- the Halts are the easy way, and pay more.
local STAGES = {
  {goods = {"coal"}, grow = {good = "coal", used = 600}},
  {goods = {"coal", "stone-brick"}, grow = {good = "stone-brick", used = 600}},
  -- stage 3: bread and tins; stage 4 (parts) comes with the coast, so the village stays here
  {goods = {"coal", "stone-brick", "toc-bread", "toc-tins"},
   rates = {coal = 90, ["stone-brick"] = 60, ["toc-bread"] = 20, ["toc-tins"] = 10}},
}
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
-- Only a train that has come from at least HALT_FROM tiles away since it last left the Halt's
-- zone is unloaded (apuesta, 17 Dec 2026, Claude, in the 0.9.9 review): a wagon parked at the
-- Halt and filled by hand would otherwise pay the rail Trust for walked goods and meet the
-- rail goal with no line at all.
V.HALT_FROM = 100
V.HALT_ZONE = 60
V.STAGES, V.GOODS = STAGES, GOODS

-- The villages, in the order they appear. Grindle Row keeps its old storage place
-- (storage.act2.village) so saves from before Low Kessick carry on.
local DEFS = {L.village, L.low_kessick}
V.DEFS = DEFS
local BY_ID = {}
for _, d in ipairs(DEFS) do BY_ID[d.id] = d end
V.ID = L.village.id

-- Goods whose item exists (bread and tins come with this mod; the test mocks have no prototypes).
local function is_item(g)
  local ok, r = pcall(function() return prototypes.item[g] end)
  if not ok then return true end
  return r ~= nil
end

local PLACE = {grindle = "toc-place.grindle", lowkessick = "toc-place.lowkessick"}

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
  h.glow = lib.draw("draw_rectangle", {surface = surface, filled = true,
    color = dim and {0.7, 0.5, 0.2, 0.35} or {0.9, 0.65, 0.25, 0.55},
    left_top = {h.x - 0.4, h.y - 0.4}, right_bottom = {h.x + 0.4, h.y + 0.4}})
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
  -- yard: worn paving under the terrace and the goods shed
  lib.clear_floor(surface, {left_top = {x = d.x - 54, y = d.depot.y - 3}, right_bottom = {x = d.x + 44, y = d.y + 24}},
    nil, d.id ~= V.ID) -- Grindle Row keeps its old yard
  build_row(surface, d, v, 1)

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
  lib.label(surface, {place}, {d.x + 4, d.y - 9}, 2.5)
  lib.label(surface, {"toc-place.halt-of", {place}}, {d.halt.x, d.halt.y - 3}, 1.5)
  lib.label(surface, {"toc-place.grindle-depot"}, {d.depot.x, d.depot.y - 1.8}, 1)
  v.status_text = lib.draw("draw_text", {text = "", surface = surface, target = {d.x + 4, d.y - 6.5},
    color = {0.95, 0.8, 0.55, 0.95}, scale = 1.4, alignment = "center", vertical_alignment = "middle"})
  V.refresh_status(d.id)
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
local ROW_GOOD = {[1] = {"coal", 75}, [2] = {"stone-brick", 100}, [3] = {"toc-bread", 40}}
local function update_lights(d, v)
  local n, want = {}, {}
  for r, rg in pairs(ROW_GOOD) do
    local u = v.used[rg[1]] or 0
    want[r] = (u > 0 and d.rows[r]) and math.min(#d.rows[r].x, 1 + math.floor(u / rg[2])) or 0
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
  for _, g in ipairs(STAGES[v.stage].goods) do
    out[g] = math.max(0, rate(v.stage, g) * RESERVE_MIN - have(i, g))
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
    for _, g in ipairs(STAGES[v.stage].goods) do
      if is_item(g) then
        sec.set_slot(slot, {value = {type = "item", name = g, quality = "normal"}, min = miss[g]})
        slot = slot + 1
      end
    end
    for k = slot, 4 do pcall(sec.clear_slot, k) end
  end)
end

function V.refresh_status(id)
  local v = S(id)
  if v.status_text then
    pcall(function() v.status_text.text = {"toc-msg.village-label", v.stage, V.trust()} end)
  end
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
  for _, g in ipairs(STAGES[v.stage].goods) do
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
  local gr = STAGES[v.stage].grow
  if not gr then return nil end
  return {good = gr.good, used = math.min(v.used[gr.good] or 0, gr.used), need = gr.used, next = v.stage + 1}
end

function V.grow_text(id)
  local g = V.growth(id)
  if not g then return {"toc-village.grow-last"} end
  return {"toc-village.grow-next", g.next, g.need, V.item_name(g.good), g.used}
end

-- Goods a later stage wants, each with its stage; nil if none.
function V.later(id)
  local v = S(id)
  local now, out = {}, {}
  for _, g in ipairs(STAGES[v.stage].goods) do now[g] = true end
  for st = v.stage + 1, #STAGES do
    for _, g in ipairs(STAGES[st].goods) do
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
  return {"toc-village.shed-status", v.stage, V.trust(), V.wants_text(id), V.grow_text(id), V.later_text(id)}
end

local function update_hover(v)
  local miss = V.missing(v.id)
  local short, all_empty = false, true
  for g, n in pairs(miss) do
    if is_item(g) then
      if n > 0 then short = true end
      if n < rate(v.stage, g) * RESERVE_MIN then all_empty = false end
    end
  end
  local diode = defines.entity_status_diode
  local d = (not short) and diode.green or (all_empty and diode.red or diode.yellow)
  local label = V.shed_status(v.id)
  for _, e in pairs({v.depot, v.signal}) do
    if e and e.valid then lib.set(e, "custom_status", {diode = d, label = label}) end
  end
end

-- The shed's hover and demand board read again now, not at the next second (apuesta, 17 Dec
-- 2026, Claude: both round-4 playtests saw "900 short" right after filling the shed). From
-- control.lua when a player fills or empties the shed, closes it, or points at it.
function V.refresh_entity(e)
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
    if d.id == V.ID then lib.enqueue("m21") end
    -- what it wants now and when bread comes (the playtests baked bread an hour too early)
    local g = V.growth(d.id)
    lib.note({"toc-msg.village-stage2", place, g and g.need or 600})
    -- where its bricks' stone is (apuesta, 17 Dec 2026, Claude: a round-5 playtest found no
    -- stone near Low Kessick when it asked for 600 bricks); the act goals pin it too
    if d.stone then
      lib.note({"toc-msg.village-stone", place, ("[gps=%d,%d,%s]"):format(d.stone.x, d.stone.y, lib.SURFACE)})
    end
    unlock(d.unlocks)
  elseif v.stage == 3 then
    lib.note({"toc-msg.village-stage3", place, rate(3, "coal"), rate(3, "stone-brick")})
  end
  lib.siren()
end

-- Take n of good g from the shed. Perishable goods are taken freshest last (the oldest
-- first, as a shopkeeper would); returns how many were taken and the Trust they pay.
local take_plain
local function take(d, i, g, n, v)
  local got, trust = take_plain(d, i, g, n)
  -- the first goods used are the ones the villagers unloaded off a train: they pay more
  local r = v and math.min(got, (v.rail and v.rail[g]) or 0) or 0
  if r > 0 then
    v.rail[g] = v.rail[g] - r
    v.rail_used = (v.rail_used or 0) + r
    -- the bonus keeps its fractions from second to second (1 coal a second pays 1.5 on average)
    local b = trust * (r / got) * V.RAIL_BONUS + (v.rail_frac or 0)
    local whole = math.floor(b)
    v.rail_frac = b - whole
    trust = trust + whole
  end
  return got, trust
end

take_plain = function(d, i, g, n)
  local spec = GOODS[g]
  if not spec.fresh then
    local got = i.remove{name = g, count = n}
    return got, got * spec.trust
  end
  local per = spec.trust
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
  return got, math.floor(trust + 0.5)
end


---------------------------------------------------------------------------
-- The Halts: trains unloaded into the goods shed
---------------------------------------------------------------------------
local function halt_stop(d, v)
  if v.halt_stop and v.halt_stop.valid then return v.halt_stop end
  v.halt_stop = nil
  -- look again every 10 s only (a search of a small circle)
  if v.halt_look and game.tick - v.halt_look < 600 then return end
  v.halt_look = game.tick
  local ok, list = pcall(lib.surface().find_entities_filtered,
    {type = "train-stop", position = {d.halt.x, d.halt.y}, radius = V.HALT_R, force = "player"})
  if ok and list and list[1] then v.halt_stop = list[1] end
  return v.halt_stop
end
-- A train stop built anywhere: the villages look for their Halt at once, not in 10 s.
function V.on_built_stop(e)
  for _, d in ipairs(DEFS) do
    local v = S(d.id)
    if not (v.halt_stop and v.halt_stop.valid) then v.halt_look = nil end
  end
end
V.halt_stop = function(id) local d = BY_ID[id or V.ID] return halt_stop(d, S(d.id)) end

-- Which trains in the Valley have been far from each village's Halt (by train id): a train
-- counts as come from afar once seen HALT_FROM tiles or more from the halt sign, and stops
-- counting when it leaves the Halt's zone (HALT_ZONE tiles) again. Looked at once a second.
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
      local r = old[t.id] or {far = {}, inside = {}}
      T[t.id] = r
      for _, d in ipairs(DEFS) do
        if d.halt then
          local dd = lib.dist(fs.position, d.halt)
          local inside = dd <= V.HALT_ZONE
          if r.inside[d.id] and not inside then r.far[d.id] = false end
          r.inside[d.id] = inside
          if dd >= V.HALT_FROM then r.far[d.id] = true end
        end
      end
    end
  end
  storage.toc_trains = T -- trains that are gone are forgotten
end
V.watch_trains = watch_trains

-- Did this train come from far enough away to be unloaded at village d's Halt?
local function came_far(t, d)
  local r = storage.toc_trains and storage.toc_trains[t.id]
  return r ~= nil and r.far[d.id] == true
end

-- Cargo wagons of trains standing at the Halt (a train with a locomotive, not moving, that
-- set out from at least HALT_FROM tiles away).
local function wagons_at(stop, d)
  local out, seen = {}, {}
  local ok, list = pcall(stop.surface.find_entities_filtered, {type = "cargo-wagon", position = stop.position, radius = 24})
  for _, w in pairs(ok and list or {}) do
    local t = w.train
    local still = false
    pcall(function()
      local locos = t.locomotives
      still = t.speed == 0 and ((#locos.front_movers + #locos.back_movers) > 0) and came_far(t, d)
    end)
    if still and not seen[w.unit_number] then
      seen[w.unit_number] = true
      out[#out + 1] = w
    end
  end
  return out
end

local function unload(d, v, i)
  local stop = halt_stop(d, v)
  if not stop then return end
  local moved = 0
  for _, w in ipairs(wagons_at(stop, d)) do
    local cargo = w.get_inventory(defines.inventory.cargo_wagon)
    if cargo then
      for _, g in ipairs(STAGES[v.stage].goods) do
        if is_item(g) then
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
                  moved = moved + put
                  v.rail = v.rail or {}
                  v.rail[g] = (v.rail[g] or 0) + put
                end
                if put < c then break end -- the shed is full of it
              end
            end
          end
        end
      end
    end
  end
  if moved > 0 then
    v.rail_total = (v.rail_total or 0) + moved
    if not v.first_train then
      v.first_train = game.tick
      lib.note({"toc-msg.halt-first", {PLACE[d.id]}, moved})
      lib.enqueue("xR1")
    end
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

local function tick_one(d)
  local v = S(d.id)
  if not v.built then return end
  fix_rows(v)
  -- a save that reached a stage before its row existed gets the row now
  for r = 1, v.stage do
    if not v.rows_built[r] and d.rows[r] then build_row(lib.surface(), d, v, r) end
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
  for _, g in ipairs(STAGES[v.stage].goods) do
    if is_item(g) then
      v.acc[g] = (v.acc[g] or 0) + rate(v.stage, g) / 60
      local want = math.floor(v.acc[g])
      if want > 0 then
        local got, trust = take(d, i, g, want, v)
        v.acc[g] = v.acc[g] - want
        if got > 0 then
          v.used[g] = (v.used[g] or 0) + got
          add_trust(trust)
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
  local gr = STAGES[v.stage].grow
  if gr and (v.used[gr.good] or 0) >= gr.used then grow(d, v) end
  update_lights(d, v)
  update_signal(v)
  update_hover(v)
  warn_early(d, v, i)
  V.refresh_status(d.id)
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
      for _, g in ipairs(STAGES[v.stage].goods) do
        if is_item(g) then pcall(i.insert, {name = g, count = n or 200}) end
      end
    end
  end
end

return V
