-- Ruin 1: the Ermita Coal Washery. Gap = the washery itself; power only comes after the gap.
local lib = require("scripts.lib")
local DIR = lib.DIR

local W = {}
local WR = lib.find_ruin("washery")
local G = {x = WR.x + 0.5, y = WR.y + 0.5}
W.ID, W.RUIN, W.GAP = "washery", WR, G

local WAKE_SECONDS = 60
local RHYTHM_WINDOW = 30 * 60

local function at(dx, dy) return {x = G.x + dx, y = G.y + dy} end

function W.build(surface)
  local R = lib.ruin(W.ID)
  local box = lib.ruin_box(WR, 1)
  lib.clear_floor(surface, box)

  local all, feed = {}, {}
  local function add(e, is_feed)
    if not e then return end
    all[#all + 1] = e
    if is_feed then feed[#feed + 1] = e end
    return e
  end
  local make, ins = lib.make, lib.make_inserter

  R.pithead = add(make(surface, "toc-pithead", at(-14, 0)))
  if R.pithead then pcall(function() R.pithead.insert{name = "coal", count = 400} end) end
  add(ins(surface, at(-13, 0), at(-14, 0), at(-12, 0)), true)
  for dx = -12, -3 do
    local b = add(make(surface, "transport-belt", at(dx, 0), DIR.east), true)
    if b then lib.fill_belt(b) end
  end
  add(ins(surface, at(-2, 0), at(-3, 0), at(0, 0)), true)
  add(ins(surface, at(2, 0), at(0, 0), at(3, 0)), true)
  -- stone out on the south-west corner, so the washery's tall sprite never hides it
  add(ins(surface, at(-2, 1), at(-1, 1), at(-3, 1)), true)
  R.heap = add(make(surface, "toc-spoil-heap", at(-3, 1)))
  if R.heap then
    pcall(function()
      local inv = R.heap.get_inventory(defines.inventory.chest)
      for i = 1, #inv do
        if not pcall(inv.set_filter, i, "stone") then pcall(inv.set_filter, i, {name = "stone"}) end
      end
    end)
  end
  R.boiler = add(make(surface, "toc-company-boiler", at(4, 0.5), DIR.north), true)
  R.engine = add(make(surface, "steam-engine", at(4, -3), DIR.north))
  lib.water_main(surface, at(6, 0)); lib.water_main(surface, at(6, 1))
  for dy = 2, 4 do add(make(surface, "pipe", at(0, dy))) end
  lib.water_main(surface, at(0, 5))
  local poles = {
    add(make(surface, "small-electric-pole", at(6, -3))),
    add(make(surface, "small-electric-pole", at(0, -6))),
    add(make(surface, "small-electric-pole", at(-6, -6))),
    add(make(surface, "small-electric-pole", at(-9, -1))),
  }
  for i = 1, #poles - 1 do lib.connect_poles(poles[i], poles[i + 1]) end
  for _, p in pairs({at(7, -2), at(1, -6), at(-5, -6), at(-8, -1)}) do add(make(surface, "toc-dead-lamp", p)) end

  W.notes(surface)
  for _, e in pairs(all) do lib.sleep(e) end
  R.entities, R.feed, R.state, R.seconds = all, feed, "dormant", 0
  R.overlay = lib.dim(surface, box)
  R.gap_mark = lib.draw("draw_rectangle", {
    surface = surface, filled = false, width = 2, color = {0.75, 0.75, 0.75, 0.5},
    left_top = {G.x - 1.5, G.y - 1.5}, right_bottom = {G.x + 1.5, G.y + 1.5}, draw_on_ground = true,
  })
  lib.label(surface, {"toc-place." .. WR.id}, {WR.x, WR.y - WR.h / 2 - 1.5}, 2.5)
end

-- What each piece says on hover: what goes in and what comes out, never the missing
-- piece (lib.hover_note). Also on older saves (control.lua, on_configuration_changed).
function W.notes(surface)
  local R = lib.ruin(W.ID)
  if R.state == "awake" then return end
  local function note(dx, dy, key, name) lib.hover_note_at(surface, at(dx, dy), key, name) end
  note(-14, 0, "pithead", "toc-pithead")
  note(-13, 0, "pithead-inserter", "burner-inserter")
  for dx = -12, -3 do note(dx, 0, "washery-belt", "transport-belt") end
  note(-2, 0, "gap-in-inserter", "burner-inserter")
  note(2, 0, "gap-out-inserter", "burner-inserter")
  note(-2, 1, "gap-stone-inserter", "burner-inserter")
  note(-3, 1, "spoil-heap", "toc-spoil-heap")
  note(4, 0.5, "washery-boiler", "toc-company-boiler")
  note(4, -3, "washery-engine", "steam-engine")
  for dy = 2, 4 do note(0, dy, "gap-water", "pipe") end
  lib.gap_marker(surface, R, "toc-gap-3x3", G)
end

local function sleep_feed()
  local R = lib.ruin(W.ID)
  for _, e in pairs(R.feed or {}) do if e.valid then lib.sleep(e) end end
  R.state, R.machine, R.seconds = "dormant", nil, 0
end

function W.on_built(e)
  if e.name ~= "toc-coal-washery" then return end
  local R = lib.ruin(W.ID)
  if R.state ~= "dormant" or e.surface.name ~= lib.SURFACE then return end
  if math.abs(e.position.x - G.x) >= 0.6 or math.abs(e.position.y - G.y) >= 0.6 then return end
  R.machine, R.state, R.seconds = e, "stirring", 0
  R.last_pf = e.products_finished or 0
  R.last_pf_tick = -1
  for _, f in pairs(R.feed) do if f.valid then lib.stir(f) end end
  pcall(script.register_on_object_destroyed, e)
end

function W.on_destroyed()
  local R = lib.ruin(W.ID)
  if R.state == "stirring" and not (R.machine and R.machine.valid) then sleep_feed() end
end

local function wake()
  local R = lib.ruin(W.ID)
  lib.wake_all(R)
  lib.grant_tech("toc-coal-washing")
  lib.enqueue("m4")
  lib.enqueue("m5")
end

function W.tick()
  local R = lib.ruin(W.ID)
  lib.watch(W.ID, {x = WR.x, y = WR.y}, "m2", "m3", "m11")
  if R.state ~= "stirring" then return end
  local m = R.machine
  if not (m and m.valid) then sleep_feed(); return end
  local pf = m.products_finished or 0
  if pf > (R.last_pf or 0) then R.last_pf, R.last_pf_tick = pf, game.tick end
  local fed = false
  pcall(function()
    local inv = R.boiler.get_fuel_inventory()
    fed = inv and inv.get_item_count("toc-washed-coal") > 0
  end)
  -- a line backed up to the end (washed coal waiting in the boiler, the washery's output full)
  -- still counts as steady work, and the washery says so on hover (apuesta, 17 Dec 2026,
  -- Claude: in round 5 "full output" at wake time read as a fault; the boiler has no load
  -- until the ruin wakes, so the line always backs up)
  local full = false
  pcall(function() full = m.status == defines.entity_status.full_output end)
  local rhythm = (R.last_pf_tick >= 0 and game.tick - R.last_pf_tick <= RHYTHM_WINDOW) or full
  if fed and rhythm then R.seconds = R.seconds + 1 else R.seconds = 0 end
  if full ~= (R.full_said or false) then
    R.full_said = full
    if full then
      lib.set(m, "custom_status", {diode = defines.entity_status_diode.green, label = {"entity-status.toc-washery-backed-up"}})
    else
      lib.set(m, "custom_status", nil)
    end
  end
  if R.seconds >= WAKE_SECONDS then
    if m.valid then lib.set(m, "custom_status", nil) end
    wake()
  end
end

function W.upkeep()
  local R = lib.ruin(W.ID)
  if R.pithead and R.pithead.valid then
    pcall(function()
      local n = R.pithead.get_item_count("coal")
      if n < 400 then R.pithead.insert{name = "coal", count = 400 - n} end
    end)
  end
  lib.refuel(R.entities)
end

function W.status()
  local R = lib.ruin(W.ID)
  return {"toc-msg.status-washery", {"toc-state." .. R.state}, R.seconds or 0}
end

W.force_wake = wake
return W
