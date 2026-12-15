-- Grindle Row, the first village (Act II, Cwm Doran).
-- Decided in the villages area: continuous use every minute with up to 30 min of reserve,
-- stages that each add houses and a good, villages never die or lose a stage,
-- Trust shared by every village, and a circuit signal with what is missing.
-- This prototype has stages 1 (coal) and 2 (bricks). Stage 3 (bread and tins) needs
-- the food items, which come later; the village waits there.
local lib = require("scripts.lib")
local L = require("layout-act2")

local V = {}
local VL = L.village
V.ID = VL.id

local RESERVE_MIN = 30
-- per minute; trust per unit used
local GOODS = {
  coal = {rate = 30, trust = 1},
  ["stone-brick"] = {rate = 20, trust = 2},
}
local STAGES = {
  {goods = {"coal"}, grow = {good = "coal", used = 600}},
  {goods = {"coal", "stone-brick"}, grow = {good = "stone-brick", used = 600}},
  {goods = {"coal", "stone-brick"}}, -- stage 3: waits for bread and tins (not in this prototype)
}
V.STAGES, V.GOODS = STAGES, GOODS

local function S()
  storage.act2 = storage.act2 or {}
  local v = storage.act2.village
  if not v then
    v = {stage = 1, used = {}, acc = {}, houses = {}, lit = {}, built = false}
    storage.act2.village = v
  end
  return v
end
V.state = S

function V.trust() return (storage.act2 and storage.act2.trust) or 0 end
local function add_trust(n)
  storage.act2 = storage.act2 or {}
  storage.act2.trust = (storage.act2.trust or 0) + n
end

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

local function build_row(surface, v, r)
  local row = VL.rows[r]
  for _, x in ipairs(row.x) do
    v.houses[#v.houses + 1] = house(surface, x, row.y)
    v.houses[#v.houses].row = r
  end
end

function V.build(surface)
  local v = S()
  if v.built then return end
  v.built = true
  -- yard: worn paving under the terrace and the goods shed
  lib.clear_floor(surface, {left_top = {x = VL.x - 54, y = VL.depot.y - 3}, right_bottom = {x = VL.x + 44, y = VL.y + 24}})
  build_row(surface, v, 1)

  v.depot = lib.make(surface, "toc-village-depot", {VL.depot.x, VL.depot.y})
  if v.depot then
    lib.set(v.depot, "minable_flag", false)
    lib.set(v.depot, "destructible", false)
  end
  v.signal = lib.make(surface, "toc-village-signal", {VL.signal.x + 0.5, VL.signal.y + 0.5})
  if v.signal then
    lib.set(v.signal, "minable_flag", false)
    lib.set(v.signal, "destructible", false)
    lib.set(v.signal, "operable", false)
  end

  lib.label(surface, {"toc-place.grindle"}, {VL.x + 4, VL.y - 9}, 2.5)
  lib.label(surface, {"toc-place.grindle-halt"}, {VL.halt.x, VL.halt.y - 3}, 1.5)
  lib.label(surface, {"toc-place.grindle-depot"}, {VL.depot.x, VL.depot.y - 1.8}, 1)
  v.status_text = lib.draw("draw_text", {text = "", surface = surface, target = {VL.x + 4, VL.y - 6.5},
    color = {0.95, 0.8, 0.55, 0.95}, scale = 1.4, alignment = "center", vertical_alignment = "middle"})
  V.refresh_status()
end

---------------------------------------------------------------------------
-- Lights in the windows
---------------------------------------------------------------------------
local function light_house(h)
  if h.light then return end
  local surface = lib.surface()
  h.light = lib.draw("draw_light", {sprite = "utility/light_small", surface = surface, target = {h.x, h.y},
    scale = 1.6, intensity = 0.85, color = {1, 0.78, 0.45}, minimum_darkness = 0.2})
  h.glow = lib.draw("draw_rectangle", {surface = surface, filled = true, color = {0.9, 0.65, 0.25, 0.55},
    left_top = {h.x - 0.4, h.y - 0.4}, right_bottom = {h.x + 0.4, h.y + 0.4}})
end

-- How many houses of each row are lived in.
local function update_lights(v)
  local used = v.used
  local want = {
    [1] = (used.coal or 0) > 0 and math.min(#VL.rows[1].x, 1 + math.floor((used.coal or 0) / 75)) or 0,
    [2] = (used["stone-brick"] or 0) > 0 and math.min(#VL.rows[2].x, 1 + math.floor((used["stone-brick"] or 0) / 100)) or 0,
  }
  local n = {[1] = 0, [2] = 0}
  for _, h in ipairs(v.houses) do
    n[h.row] = n[h.row] + 1
    if n[h.row] <= (want[h.row] or 0) then light_house(h) end
  end
end

---------------------------------------------------------------------------
-- Demand
---------------------------------------------------------------------------
local function inv(v)
  return v.depot and v.depot.valid and v.depot.get_inventory(defines.inventory.chest)
end

function V.missing()
  local v = S()
  local out = {}
  local i = inv(v)
  for _, g in ipairs(STAGES[v.stage].goods) do
    local have = i and i.get_item_count(g) or 0
    out[g] = math.max(0, GOODS[g].rate * RESERVE_MIN - have)
  end
  return out
end

local function update_signal(v)
  if not (v.signal and v.signal.valid) then return end
  local miss = V.missing()
  pcall(function()
    local cb = v.signal.get_or_create_control_behavior()
    local sec = cb.get_section(1) or cb.add_section()
    local slot = 1
    for _, g in ipairs(STAGES[v.stage].goods) do
      sec.set_slot(slot, {value = {type = "item", name = g, quality = "normal"}, min = miss[g]})
      slot = slot + 1
    end
    for k = slot, 4 do pcall(sec.clear_slot, k) end
  end)
end

function V.refresh_status()
  local v = S()
  if v.status_text then
    pcall(function() v.status_text.text = {"toc-msg.village-label", v.stage, V.trust()} end)
  end
end

local function grow(v)
  local surface = lib.surface()
  v.stage = v.stage + 1
  if v.stage == 2 then
    build_row(surface, v, 2)
    for _, h in ipairs(v.houses) do
      if h.row == 2 then for _, w in pairs(h.walls) do if w and w.valid then pcall(w.create_build_effect_smoke) end end end
    end
    lib.enqueue("m21")
    lib.note({"toc-msg.village-stage", {"toc-place.grindle"}, 2})
  elseif v.stage == 3 then
    lib.note({"toc-msg.village-stage3"})
  end
  lib.siren()
end

-- Every second: the village uses what it has, at its stage's rate.
function V.tick()
  local v = S()
  if not v.built then return end
  local i = inv(v)
  if not i then return end
  if not v.first_seen then
    for _, player in pairs(game.connected_players) do
      if player.surface.name == lib.SURFACE and lib.dist(player.position, VL) < 90 then
        v.first_seen = game.tick
        lib.enqueue("m9")
      end
    end
  end
  for _, g in ipairs(STAGES[v.stage].goods) do
    v.acc[g] = (v.acc[g] or 0) + GOODS[g].rate / 60
    local want = math.floor(v.acc[g])
    if want > 0 then
      local got = i.remove{name = g, count = want}
      v.acc[g] = v.acc[g] - want
      if got > 0 then
        v.used[g] = (v.used[g] or 0) + got
        add_trust(got * GOODS[g].trust)
        if not v.first_delivery then
          v.first_delivery = game.tick
          if not v.first_seen then v.first_seen = game.tick; lib.enqueue("m9") end
        end
      end
    end
  end
  local gr = STAGES[v.stage].grow
  if gr and (v.used[gr.good] or 0) >= gr.used then grow(v) end
  update_lights(v)
  update_signal(v)
  V.refresh_status()
end

function V.status()
  local v = S()
  return {"toc-msg.status-village", {"toc-place.grindle"}, v.stage, V.trust(),
    v.used.coal or 0, v.used["stone-brick"] or 0}
end

-- Debug: feed the village as if a train had unloaded.
function V.debug_feed(n)
  local v = S()
  local i = inv(v)
  if not i then return end
  for _, g in ipairs(STAGES[v.stage].goods) do pcall(i.insert, {name = g, count = n or 200}) end
end

return V
