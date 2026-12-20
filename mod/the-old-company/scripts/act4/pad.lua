-- Act IV's last ruin and the epilogue's door: the old launch pad behind the furnace house
-- (docs/acto4.md «Última ruina», docs/epilogo-impl.md «Paso 2»). Slice 13 of docs/prototipo.md
-- (v0.13.0; apuesta, 19 Dec 2026, Claude).
--
-- A Space Age silo of the Company's, half built: 30 of its 50 parts are in. Its bays hold the
-- Company's low density structures and processing units, enough for the last 20 parts; the third
-- bay, for the fuel, is empty. The fuel house beside it is the gap: light oil from the Company's
-- tank comes in by pipe from the north, solid fuel from its bin by an inserter from the east, and an
-- inserter to the west takes what stood there out into the fuel bay. The pad has its own power (the
-- Company's, no fuel to bring), on from the decision.
--
-- States: dormant until the decision at the furnace (act IV); stirring from then: the bays, the
-- silo and the fuel house work with whatever reaches them; awake after 60 s in a row with the
-- machine in the gap having finished something in the last 30 s and its fuel reaching the pad (rocket
-- fuel in the fuel bay, or a rocket part made in the last 30 s). Awake: the Rocket silo key comes back and the permission to ride the rocket up
-- (toc-upcast-boarding); the silo finishes the Company's last
-- rocket from its bays and the player's fuel (20 parts, about 7 minutes with an assembling machine 2).
-- The Company refills the bays (and, from 0.14.1, the tank and the bin) after each launch, up to 6
-- rockets, with either ending (until 0.14.0, with "Finish the work" only).
--
-- Hints: the stuck clock starts at the decision and only runs with Rocket fuel researched (being
-- far from it in research is not being stuck): E2 at 10 minutes, xE2 at 20 (the game's other hints'
-- times), the epilogue goal points at the gap after 8.
local lib = require("scripts.lib")
local LE = require("layout-epilogue")

local M = {}
M.ID = "launchpad"
local P = LE.pad
M.LAYOUT = P
M.WAKE_S = 60
M.RHYTHM = 30 * 60
M.NEAR = 12            -- tiles from the silo: "by the pad"
M.SEEN = 30            -- tiles from the silo: the goal "go to the pad" is done
M.HELP_S = 10          -- seconds by a ready rocket before the goal says how to board
M.NUDGE_S = 8 * 60
M.TECH = "rocket-fuel"
-- v0.14.3 (apuesta, 19 Dec 2026, Claude, after blind round 11: Rocket fuel's 300 blue-pack units were
-- a wall at the pad): the decision shows the Company's own patent and opens the pad's drawing office
-- (a lab that needs no power) to research it, 50 units of red and green packs. Either research
-- unlocks the rocket fuel recipe.
M.PATENT = "toc-company-rocket-fuel"
M.OFFICE = "toc-pad-office"
M.OFFICE_AT = {x = 2433.5, y = 336.5}
M.KEY = "rocket-silo"
M.BOARDING = "toc-upcast-boarding"
M.RECIPE = "toc-pad-rocket-part"
M.POWER = 2000000 / 60 -- J per tick: 2 MW, enough for an assembling machine 3 with modules

local function R() return lib.ruin(M.ID) end
M.state = R
local DIR = defines.direction
local OPP = {[DIR.north] = DIR.south, [DIR.south] = DIR.north, [DIR.east] = DIR.west, [DIR.west] = DIR.east}

local function filter_all(b, item)
  pcall(function()
    local i = b.get_inventory(defines.inventory.chest)
    for k = 1, #i do
      if not pcall(i.set_filter, k, {name = item, quality = "normal"}) then pcall(i.set_filter, k, item) end
    end
  end)
end
M.filter_all = filter_all

-- A Company inserter (no power) at `at`, taking from `from` and dropping at `to`.
local function inserter(surface, at, from, to)
  local pos = {x = at.x, y = at.y}
  local f, t = {x = from[1], y = from[2]}, {x = to[1], y = to[2]}
  local e = lib.make(surface, "toc-company-inserter", pos, lib.dir_towards(pos, t))
  if not e then return nil end
  local ok, pick = pcall(function() return e.pickup_position end)
  if ok and pick and lib.dist(pick, f) > lib.dist(pick, t) then lib.set(e, "direction", OPP[e.direction] or e.direction) end
  lib.lock(e)
  return e
end
M.inserter = inserter

-- What of the player's stands in the pad's box (an older save is not built over).
local function players_inside(surface)
  local n = 0
  for _, e in pairs(surface.find_entities_filtered{area = P.box, force = "player"}) do
    if e.valid and e.type ~= "character" and e.minable_flag then n = n + 1 end
  end
  return n
end

---------------------------------------------------------------------------
-- Building, asleep
---------------------------------------------------------------------------
function M.build(surface)
  local S = R()
  if S.built then return S end
  -- without Space Age there is no pad (data-epilogue.lua): the act ends at the decision
  if not prototypes.entity["toc-old-launch-pad"] then return S end
  surface.request_to_generate_chunks(P.silo, 2)
  surface.force_generate_chunk_requests()
  local mine = players_inside(surface)
  if mine > 0 then
    -- tried again at the decision (epilogue.start), in case the box has been cleared by then
    log(("[toc] the old launch pad not built: %d of your entities stand in its box"):format(mine))
    S.skipped = mine
    return S
  end
  S.built, S.skipped = true, nil
  for _, e in pairs(surface.find_entities_filtered{area = P.box, type = {"tree", "simple-entity", "cliff", "fish"}}) do
    if e.valid then e.destroy() end
  end
  local all = {}
  local function add(e, key)
    if not e then return end
    all[#all + 1] = e
    if key then lib.hover_note(e, key) end
    return e
  end
  pcall(function() game.forces["player"].recipes[M.RECIPE].enabled = true end)
  S.silo = add(lib.make(surface, "toc-old-launch-pad", P.silo))
  if S.silo then pcall(function() S.silo.rocket_parts = P.parts end) end
  S.bays = {}
  for _, b in ipairs(P.bays) do
    local e = add(lib.make(surface, "toc-company-bunker", {b.x, b.y}), "pad-bay-" .. b.id)
    if e then
      filter_all(e, b.item)
      if b.count > 0 then pcall(function() e.insert{name = b.item, count = b.count} end) end
      lib.draw("draw_sprite", {surface = surface, sprite = "item/" .. b.item, target = e, x_scale = 0.8, y_scale = 0.8})
      S.bays[b.id] = e
    end
    add(inserter(surface, b.ins, b.ins.from, b.ins.to), "pad-bay-ins")
  end
  add(inserter(surface, P.gap_out, P.gap_out.from, P.gap_out.to), "pad-gap-out")
  S.bin = add(lib.make(surface, "toc-company-bunker", {P.bin.x, P.bin.y}), "pad-bin")
  if S.bin then
    filter_all(S.bin, P.bin.item)
    pcall(function() S.bin.insert{name = P.bin.item, count = P.bin.count} end)
    lib.draw("draw_sprite", {surface = surface, sprite = "item/" .. P.bin.item, target = S.bin, x_scale = 0.8, y_scale = 0.8})
  end
  add(inserter(surface, P.bin_ins, P.bin_ins.from, P.bin_ins.to), "pad-bin-ins")
  S.tank = add(lib.make(surface, "storage-tank", P.oil_tank), "pad-oil")
  if S.tank then pcall(function() S.tank.insert_fluid{name = P.oil_tank.fluid, amount = P.oil_tank.amount} end) end
  for _, p in ipairs(P.oil_pipe) do add(lib.make(surface, "pipe", {p[1], p[2]}), "pad-pipe") end
  S.power = lib.make(surface, "toc-pad-power", P.power)
  if S.power then
    lib.lock(S.power)
    pcall(function() S.power.power_production = 0; S.power.electric_buffer_size = M.POWER * 60 end)
  end
  S.pole = lib.make(surface, "medium-electric-pole", P.pole)
  if S.pole then lib.lock(S.pole) end
  for _, l in ipairs(P.lamps) do add(lib.make(surface, "toc-dead-lamp", {l[1], l[2]})) end
  for _, e in pairs(all) do lib.sleep(e) end
  S.entities, S.feed, S.state, S.seconds = all, all, "dormant", 0
  lib.gap_marker(surface, S, "toc-gap-fuel", P.gap)
  -- where the missing piece goes: the footing of what stood there (fourth pass: a white outline
  -- read as a debug box)
  S.gap_mark = lib.footing(surface, P.gap, 3, 3)
  lib.sign(surface, {"toc-place.launchpad"}, {P.label.x, P.label.y})
  M.mark()
  return S
end

---------------------------------------------------------------------------
-- What it says on hover: the silo's parts, and the research the gap's work needs
---------------------------------------------------------------------------
local function researched(name)
  local t = game.forces["player"].technologies[name]
  return t ~= nil and t.researched
end

-- the rocket fuel recipe is known: the Company's patent or the vanilla research
local function fuel_known()
  local r = game.forces["player"].recipes["rocket-fuel"]
  return (r ~= nil and r.enabled) or researched(M.TECH) or researched(M.PATENT)
end
M.fuel_known = fuel_known

function M.parts()
  local S = R()
  local s = S.silo
  if not (s and s.valid) then return 0, 50 end
  local need = 50
  pcall(function() need = s.prototype.rocket_parts_required end)
  local ready = false
  pcall(function() ready = s.rocket_silo_status == defines.rocket_silo_status.rocket_ready end)
  if ready then return need, need, true end
  return s.rocket_parts or 0, need, false
end

-- Saves from before this pass's props (world_text 3): the crossed-out fuel was Alt-only; drawn again.
function M.after_props()
  local S = storage.ruins and storage.ruins[M.ID]
  if not S then return end
  lib.destroy_render(S.research_sign); S.research_sign = nil
  lib.destroy_render(S.research_icon); S.research_icon = nil
  M.mark()
end

function M.mark()
  local S = R()
  local s = S.silo
  if not (s and s.valid) then return end
  local have, need = M.parts()
  if S.state == "awake" then
    if S.silo_said then lib.set(s, "custom_status", nil); S.silo_said = nil end
  else
    local want = S.state .. have
    if S.silo_said ~= want then
      S.silo_said = want
      lib.set(s, "custom_status", {diode = S.state == "dormant" and defines.entity_status_diode.red
        or defines.entity_status_diode.yellow, label = {"toc-hover.pad-silo-" .. S.state, have, need}})
    end
  end
  -- while Rocket fuel is not known: over the gap, the fuel's icon crossed out, the game's own way
  -- of saying a recipe is not there yet, and the gap's hover says it in words (second pass, 19 dic
  -- 2026, Claude: "Rocket fuel: not researched yet" was a state lettered in the world; a greyed
  -- icon alone before it said too little). The hover names the Company's patent once the pad stirs
  -- (its drawing office is open, v0.14.3), vanilla's research before.
  local show = S.state ~= "awake" and not fuel_known()
  local gap = S.gap_entity
  if S.research_sign and S.research_sign.object_name == "LuaEntity" then
    lib.unsign("pad-research"); S.research_sign = nil
  end
  local tech = (S.state == "stirring" and prototypes.technology[M.PATENT]) and M.PATENT or M.TECH
  if show and not (S.research_sign and S.research_sign.valid) then
    lib.destroy_render(S.research_text); S.research_text = nil
    lib.destroy_render(S.research_icon); S.research_icon = nil
    lib.unsign("pad-research")
    -- always shown, as the game's own warnings on a machine are (no power, no fuel), not only in
    -- Alt-mode (fourth pass: in Alt alone it could not be seen at a glance)
    local at = {P.gap.x, P.gap.y}
    S.research_sign = lib.draw("draw_sprite", {sprite = "item/rocket-fuel", surface = s.surface, target = at,
      x_scale = 1.1, y_scale = 1.1, render_layer = "entity-info-icon"})
    S.research_icon = lib.draw("draw_sprite", {sprite = "virtual-signal/signal-deny", surface = s.surface,
      target = {at[1] + 0.5, at[2] + 0.5}, x_scale = 0.7, y_scale = 0.7, render_layer = "entity-info-icon-above"})
    S.research_tech = nil
  elseif not show and (S.research_sign or S.research_icon or S.research_text) then
    lib.unsign("pad-research")
    lib.destroy_render(S.research_sign); S.research_sign = nil
    lib.destroy_render(S.research_icon); S.research_icon = nil
    lib.destroy_render(S.research_text); S.research_text = nil
    S.research_tech = nil
    if gap and gap.valid then lib.set(gap, "custom_status", nil) end
  end
  if show and S.research_tech ~= tech and gap and gap.valid then
    S.research_tech = tech
    lib.set(gap, "custom_status", {diode = defines.entity_status_diode.red,
      label = {"toc-epilogue.not-researched", {"technology-name." .. tech}}})
  end
end

---------------------------------------------------------------------------
-- Stirring (the decision), the machine in the gap, waking
---------------------------------------------------------------------------
-- The pad's drawing office and the Company's rocket fuel patent (v0.14.3): from the decision on, and
-- on an older save already stirring, the next second. Says so once, in the chat.
function M.open_office()
  local S = R()
  if not S.built or S.office_opened then return end
  local f = game.forces["player"]
  local t = f.technologies[M.PATENT]
  if not (t and prototypes.entity[M.OFFICE]) then return end
  local surface = S.silo and S.silo.valid and S.silo.surface
  if not surface then return end
  S.office_opened = game.tick
  if not t.researched then
    pcall(function() t.enabled = true; t.visible_when_disabled = true end)
  end
  -- the gap's hover names the patent from here on (M.mark writes it again; an older save's words
  -- under the gap went with every other word in the air, lib.migrate_world_text)
  lib.destroy_render(S.research_text); S.research_text = nil
  S.research_tech = nil
  -- never on top of what the player built there (create_entity does not check): with no room near
  -- the fuel house, no office, and any lab of the player's does the patent
  local pos = surface.find_non_colliding_position(M.OFFICE, M.OFFICE_AT, 10, 0.5, true)
  local e = pos and lib.make(surface, M.OFFICE, pos)
  if e then
    lib.set(e, "minable_flag", false)
    lib.set(e, "destructible", false)
    pcall(function()
      e.custom_status = {diode = defines.entity_status_diode.green, label = {"toc-hover.pad-office"}}
    end)
    S.office = e
    -- its name on a Company plate beside it (v0.14.5: no words in the air); the patent on its hover
    lib.sign(surface, {"toc-place.pad-office"}, {pos.x, pos.y - 2.5}, {id = "pad-office"})
  end
  if not fuel_known() then lib.note({"toc-msg.pad-office", {"technology-name." .. M.PATENT}}) end
end

function M.stir()
  local S = R()
  if not S.built or S.state ~= "dormant" then return end
  S.state, S.seconds = "stirring", 0
  -- the stuck clock counts from the decision (only with Rocket fuel researched: lib.watch's needs)
  S.discovered_tick = S.discovered_tick or game.tick
  for _, e in pairs(S.entities or {}) do if e.valid then lib.stir(e) end end
  if S.power and S.power.valid then pcall(function() S.power.power_production = M.POWER end) end
  -- a machine already standing in the gap (built before the decision) counts now
  if S.machine and S.machine.valid then
    S.last_pf = S.machine.products_finished or 0
    S.last_pf_tick = -1
  end
  S.silo_said = nil
  -- the gap's hover names the patent from here on (open_office, then M.mark)
  M.open_office()
  M.mark()
end

local function in_gap(e)
  return e and e.valid and e.surface.name == lib.SURFACE and e.type == "assembling-machine"
    and math.abs(e.position.x - P.gap.x) < 0.6 and math.abs(e.position.y - P.gap.y) < 0.6
end

function M.on_built(e)
  local S = R()
  if not S.built or S.state == "awake" or not in_gap(e) then return end
  -- a machine that can't make rocket fuel (a chemical plant, round 12) says which ones do
  lib.gap_wrong(e, "rocket-fuel", "item", "rocket-fuel")
  S.machine = e
  S.last_pf = e.products_finished or 0
  S.last_pf_tick = -1
  S.seconds = 0
  pcall(script.register_on_object_destroyed, e)
end

function M.on_destroyed()
  local S = R()
  if S.machine and not S.machine.valid then S.machine, S.seconds = nil, 0 end
end

local function grant_boarding()
  local f = game.forces["player"]
  local t = f.technologies[M.BOARDING]
  if not t or t.researched then return end
  pcall(function() t.enabled = true end)
  local ok = pcall(f.script_trigger_research, t)
  if not ok or not t.researched then pcall(function() t.researched = true end) end
  pcall(function() f.unlock_travel_to_space_platforms = true end)
end
M.grant_boarding = grant_boarding

local function wake()
  local S = R()
  if S.state == "awake" then return end
  lib.wake_all(S)
  -- the gap's machine and the pad are the player's now; the Company's tank and bin, too
  if S.silo and S.silo.valid then lib.set(S.silo, "custom_status", nil) end
  S.silo_said = nil
  lib.destroy_render(S.research_text); S.research_text = nil
  lib.grant_tech(M.KEY)
  grant_boarding()
  lib.note({"toc-msg.pad-awake"})
end
M.wake = wake

-- Debug (/toc-wake launchpad): stirred first if it is not, then woken.
function M.force_wake()
  local S = R()
  if not S.built then return end
  if S.state == "dormant" then M.stir() end
  wake()
end

function M.tick()
  local S = R()
  if not S.built then return end
  local started = storage.epilogue ~= nil and storage.epilogue.start_tick ~= nil
  -- seen: the goal "go to the pad" is done once a player comes within sight of it after the decision
  if started and not S.seen then
    for _, p in pairs(game.connected_players) do
      if p.surface.name == lib.SURFACE and lib.dist(p.position, P.silo) <= M.SEEN then S.seen = game.tick end
    end
  end
  lib.watch(M.ID, P.silo, nil, "e2", "xE2", nil, {needs = {M.PATENT, M.TECH}, held = function() return not started end})
  -- an older save stirring before 0.14.3: its drawing office and patent now
  if S.state == "stirring" and not S.office_opened then M.open_office() end
  M.mark()
  if S.state == "stirring" then
    local m = S.machine
    if not (m and m.valid and in_gap(m)) then S.machine, S.seconds = nil, 0 return end
    local pf = m.products_finished or 0
    if pf > (S.last_pf or 0) then S.last_pf, S.last_pf_tick = pf, game.tick end
    -- the fuel reaches the pad: rocket fuel in its bay, or a rocket part made in the last 30 s
    local fuel = 0
    pcall(function()
      local bay = S.bays and S.bays.fuel
      if bay and bay.valid then fuel = fuel + bay.get_item_count("rocket-fuel") end
    end)
    local parts = S.silo and S.silo.valid and S.silo.rocket_parts or 0
    if parts > (S.parts_seen or P.parts) then S.parts_tick = game.tick end
    S.parts_seen = math.max(S.parts_seen or P.parts, parts)
    local fed = fuel > 0 or (S.parts_tick ~= nil and game.tick - S.parts_tick <= M.RHYTHM)
    local rhythm = (S.last_pf_tick or -1) >= 0 and game.tick - S.last_pf_tick <= M.RHYTHM
    if fed and rhythm then S.seconds = (S.seconds or 0) + 1 else S.seconds = 0 end
    if S.seconds >= M.WAKE_S then wake() end
  elseif S.state == "awake" then
    -- by a ready rocket for a while: the goal says how to board (Enter, or /toc-board)
    local _, _, ready = M.parts()
    local near = false
    if ready then
      for _, p in pairs(game.connected_players) do
        if p.surface.name == lib.SURFACE and lib.dist(p.position, P.silo) <= M.NEAR then near = true end
      end
    end
    if near then S.near_s = (S.near_s or 0) + 1 else S.near_s = 0 end
    if (S.near_s or 0) >= M.HELP_S then S.board_help = S.board_help or game.tick end
  end
end

-- The stuck clock in seconds (for the goal's nudge to the gap), or nil.
function M.stuck_s()
  local S = R()
  if S.state ~= "stirring" or not S.solvable_tick then return nil end
  local since = math.max(S.discovered_tick or game.tick, S.solvable_tick)
  return math.floor((game.tick - since) / 60)
end

-- Every 10 s: the Company's light oil and solid fuel stay full until the pad wakes, and after it
-- while the pad has rockets left (P.refill: v0.14.1, so the player who drops back down to the Valley
-- from Upcast always has a rocket to go up in again, in either ending).
function M.rockets_left()
  local S = R()
  return math.max(0, P.refill - (S.launches or 0))
end

function M.upkeep()
  local S = R()
  if not S.built then return end
  if S.state == "awake" and M.rockets_left() <= 0 then return end
  if S.tank and S.tank.valid then
    pcall(function()
      local n = S.tank.get_fluid_count(P.oil_tank.fluid)
      if n < P.oil_tank.amount then S.tank.insert_fluid{name = P.oil_tank.fluid, amount = P.oil_tank.amount - n} end
    end)
  end
  if S.bin and S.bin.valid then
    pcall(function()
      local n = S.bin.get_item_count(P.bin.item)
      if n < P.bin.count then S.bin.insert{name = P.bin.item, count = P.bin.count - n} end
    end)
  end
end

-- A rocket ordered up from the pad (on_rocket_launch_ordered). The Company fills the bays again for
-- the next one, up to P.refill rockets in all. Until 0.14.0 only with "Finish the work" (and a first
-- rocket sent up empty by mistake); since 0.14.1 with either ending, because a player can drop from
-- Upcast to the Valley (Factorio's "Drop to a planet") and must have a way back up.
function M.is_pad(silo)
  local S = R()
  return S.silo ~= nil and S.silo.valid and silo == S.silo
end

function M.on_launch(event, rider)
  local S = R()
  if not M.is_pad(event.rocket_silo) then return false end
  S.launches = (S.launches or 0) + 1
  if rider then S.ridden = S.ridden or game.tick end
  local again = S.launches < P.refill or not S.ridden
  if again then
    for _, b in ipairs(P.bays) do
      local bay = S.bays and S.bays[b.id]
      if b.count > 0 and bay and bay.valid then
        pcall(function()
          local n = bay.get_item_count(b.item)
          if n < 50 then bay.insert{name = b.item, count = 50 - n} end
        end)
      end
    end
  end
  return true
end

-- The boarding fallback (/toc-board): when the vanilla way in (Enter by the ready rocket) does not
-- take the player up, the pad sends the player's character up to Upcast's hub. Returns a message key.
function M.board(player)
  local S = R()
  local hub = storage.epilogue and storage.epilogue.platform and storage.epilogue.platform.valid
    and storage.epilogue.platform.hub
  if not (S.built and S.state == "awake" and hub and hub.valid) then return "toc-msg.board-no" end
  -- where the character is, not where the map is looking (remote view)
  local surface, pos = player.surface, player.position
  pcall(function() surface, pos = player.physical_surface, player.physical_position end)
  if not (player.character and surface.name == lib.SURFACE) then return "toc-msg.board-no" end
  if lib.dist(pos, P.silo) > M.NEAR then return "toc-msg.board-far" end
  local _, _, ready = M.parts()
  if not ready then return "toc-msg.board-not-ready" end
  local ok, launched = pcall(S.silo.launch_rocket, {type = defines.cargo_destination.station, station = hub}, player.character)
  if ok and launched then return "toc-msg.board-ok" end
  return "toc-msg.board-not-ready"
end

function M.status()
  local S = R()
  local have, need = M.parts()
  local state = S.skipped and "skipped" or (S.state or "-")
  return {"toc-epilogue.status-pad", state, have, need, S.seconds or 0, S.launches or 0}
end

function M.goto_target(where)
  if where == "launchpad" or where == "pad" then return {x = P.silo.x, y = P.silo.y + 7} end
  if where == "padgap" or where == "fuelhouse" then return {x = P.gap.x, y = P.gap.y + 4} end
end

return M
