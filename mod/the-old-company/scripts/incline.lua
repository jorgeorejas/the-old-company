-- Ruin 4 of Act I: the Ermita Incline. No engine: full tubs going down pull the empties up.
-- Gap = weight. The foot tub is loaded with Company spoil; load the top heavier than the foot.
local lib = require("scripts.lib")
local mapgen = require("scripts.mapgen")

local I = {}
local IR = lib.find_ruin("incline")
I.ID, I.RUIN = "incline", IR

local RUN_TICKS = 10 * 60
local RUNS_TO_WAKE = 3
local MIN_LOAD = 50
local TOP = {x = IR.x - IR.w / 2 + 4.5, y = IR.y + 0.5}
local FOOT = {x = IR.x + IR.w / 2 - 4.5, y = IR.y + 0.5}

function I.build(surface)
  local R = lib.ruin(I.ID)
  local box = lib.ruin_box(IR, 1)
  lib.clear_floor(surface, box)
  local all = {}
  local function add(e) if e then all[#all + 1] = e end return e end

  R.top = add(lib.make(surface, "toc-incline-tub", TOP))
  R.foot = add(lib.make(surface, "toc-incline-tub", FOOT))
  if R.foot then pcall(function() R.foot.insert{name = "stone", count = 600} end) end
  -- Drum house walls around the top tub (decor, part of the ruin).
  for dx = -3, 3 do
    for _, dy in pairs({-3, 3}) do add(lib.make(surface, "stone-wall", {TOP.x + dx, TOP.y + dy})) end
  end
  for dy = -2, 2 do add(lib.make(surface, "stone-wall", {TOP.x - 3, TOP.y + dy})) end

  for _, e in pairs(all) do lib.sleep(e) end
  -- The tubs can be opened and loaded even while the ruin sleeps: loading them is the puzzle.
  for _, t in pairs({R.top, R.foot}) do
    if t then
      lib.set(t, "disabled_by_script", false)
      lib.set(t, "operable", true)
      lib.set(t, "custom_status", nil)
    end
  end
  R.entities, R.state, R.runs = all, "dormant", 0
  R.rope = lib.draw("draw_line", {surface = surface, color = {0.55, 0.5, 0.4, 0.9}, width = 3,
    from = {TOP.x + 1, TOP.y}, to = {FOOT.x - 1, FOOT.y}, draw_on_ground = true})
  R.overlay = lib.dim(surface, box)
  lib.label(surface, {"toc-place." .. IR.id}, {IR.x, IR.y - IR.h / 2 - 1.5}, 2.5)
  lib.label(surface, {"toc-place.incline-top"}, {TOP.x, TOP.y - 1.6}, 1.2)
  lib.label(surface, {"toc-place.incline-foot"}, {FOOT.x, FOOT.y - 1.6}, 1.2)
end

local function inv(e) return e.get_inventory(defines.inventory.chest) end

local function start_run(R, surface)
  R.run_start, R.run_end = game.tick, game.tick + RUN_TICKS
  for _, t in pairs({R.top, R.foot}) do lib.set(t, "operable", false) end
  R.cars = {
    lib.draw("draw_rectangle", {surface = surface, filled = true, color = {0.35, 0.25, 0.15, 1},
      left_top = {TOP.x - 0.8, TOP.y - 0.6}, right_bottom = {TOP.x + 0.8, TOP.y + 0.6}}),
    lib.draw("draw_rectangle", {surface = surface, filled = true, color = {0.5, 0.45, 0.4, 1},
      left_top = {FOOT.x - 0.8, FOOT.y - 0.6}, right_bottom = {FOOT.x + 0.8, FOOT.y + 0.6}}),
  }
  for _, player in pairs(game.connected_players) do
    if player.surface.name == lib.SURFACE and lib.dist(player.position, IR) < 80 then
      lib.sound(player, {"utility/build_large", "utility/build_medium"})
    end
  end
end

local function move_cars(R)
  if not R.cars then return end
  local p = math.min(1, (game.tick - R.run_start) / RUN_TICKS)
  local function place(obj, from, to)
    if not obj then return end
    local x = from.x + (to.x - from.x) * p
    pcall(function()
      obj.left_top = {x - 0.8, from.y - 0.6}
      obj.right_bottom = {x + 0.8, from.y + 0.6}
    end)
  end
  place(R.cars[1], TOP, FOOT)
  place(R.cars[2], FOOT, TOP)
end

local function finish_run(R)
  local a, b = inv(R.top), inv(R.foot)
  local ca, cb = lib.contents(a), lib.contents(b)
  a.clear(); b.clear()
  for _, s in pairs(cb) do pcall(a.insert, s) end
  for _, s in pairs(ca) do pcall(b.insert, s) end
  for _, c in pairs(R.cars or {}) do lib.destroy_render(c) end
  R.cars, R.run_end, R.run_start = nil, nil, nil
  for _, t in pairs({R.top, R.foot}) do lib.set(t, "operable", true) end
  if R.state == "dormant" then
    R.runs = (R.runs or 0) + 1
    if R.runs >= RUNS_TO_WAKE then I.wake() end
  end
end

function I.wake()
  local R = lib.ruin(I.ID)
  lib.wake_all(R)
  for _, t in pairs({R.top, R.foot}) do lib.set(t, "minable_flag", false) end
  local surface = lib.surface()
  local line = mapgen.restore_causeway(surface)
  lib.draw("draw_line", {surface = surface, color = {0.85, 0.6, 0.2, 0.6}, width = 4, from = line[1], to = line[#line], render_mode = "chart"})
  lib.label(surface, {"toc-place.ledge"}, {lib.layout.causeway.label.x, lib.layout.causeway.label.y + 40}, 2)
  lib.open_landfill()
  lib.enqueue("m15")
  lib.note({"toc-msg.act1-end"})
  lib.grant_tech("railway") -- Company key: no trains until the incline runs again
end

-- What the tubs say on hover while the incline sleeps (apuesta, 17 Dec 2026, Claude: a
-- playtest found only "one tub at the top, one at the foot" and loaded the wrong one): the rule
-- of the rope, not how much to load, and both loads as they are now.
local function tub_hover(R, top_n, foot_n)
  if R.state == "awake" then return end
  local label = {"toc-hover.incline-tub", top_n, foot_n, R.runs or 0, RUNS_TO_WAKE}
  if R.run_end then label = {"toc-hover.incline-tub-running", R.runs or 0, RUNS_TO_WAKE} end
  for _, t in pairs({R.top, R.foot}) do
    lib.set(t, "custom_status", {diode = defines.entity_status_diode.yellow, label = label})
  end
end

function I.tick()
  local R = lib.ruin(I.ID)
  lib.watch(I.ID, {x = IR.x, y = IR.y}, nil, "m13", "m14", {"pumphouse", "limekilns"})
  if not (R.top and R.top.valid and R.foot and R.foot.valid) then return end
  if R.run_end then
    if game.tick >= R.run_end then finish_run(R) else move_cars(R) end
    tub_hover(R, lib.count(inv(R.top)), lib.count(inv(R.foot)))
    return
  end
  local top_n, foot_n = lib.count(inv(R.top)), lib.count(inv(R.foot))
  if top_n >= MIN_LOAD and top_n > foot_n then start_run(R, R.top.surface) end
  tub_hover(R, top_n, foot_n)
end

function I.upkeep() end

function I.status()
  local R = lib.ruin(I.ID)
  local t = R.top and R.top.valid and lib.count(inv(R.top)) or 0
  local f = R.foot and R.foot.valid and lib.count(inv(R.foot)) or 0
  return {"toc-msg.status-incline", {"toc-state." .. R.state}, R.runs or 0, RUNS_TO_WAKE, t, f}
end

I.force_wake = I.wake
return I
