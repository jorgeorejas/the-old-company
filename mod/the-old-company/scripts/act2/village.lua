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
-- per minute; trust per unit used; perishable goods check freshness
local GOODS = {
  coal = {rate = 30, trust = 1},
  ["stone-brick"] = {rate = 20, trust = 2},
  ["toc-bread"] = {rate = 10, trust = 4, fresh = true},
  ["toc-tins"] = {rate = 5, trust = 6, fresh = true},
}
local STAGES = {
  {goods = {"coal"}, grow = {good = "coal", used = 600}},
  {goods = {"coal", "stone-brick"}, grow = {good = "stone-brick", used = 600}},
  -- stage 3: bread and tins; stage 4 (parts) comes with the coast, so the village stays here
  {goods = {"coal", "stone-brick", "toc-bread", "toc-tins"}},
}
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
    out[g] = math.max(0, GOODS[g].rate * RESERVE_MIN - have(i, g))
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
  if v.stage == 2 then
    if d.id == V.ID then lib.enqueue("m21") end
    unlock(d.unlocks)
  elseif v.stage == 3 then
    lib.note({"toc-msg.village-stage3", place})
  end
  lib.siren()
end

-- Take n of good g from the shed. Perishable goods are taken freshest last (the oldest
-- first, as a shopkeeper would); returns how many were taken and the Trust they pay.
local function take(d, i, g, n)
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
      v.acc[g] = (v.acc[g] or 0) + GOODS[g].rate / 60
      local want = math.floor(v.acc[g])
      if want > 0 then
        local got, trust = take(d, i, g, want)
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
  V.refresh_status(d.id)
end

-- Every second: each village uses what it has, at its stage's rate.
function V.tick()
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
