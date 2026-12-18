-- Epilogue risk spike (docs/epilogo-spike.md), run by tools/factorio/e2e_epilogue_spike.py under
-- factorio --test-scenario (headless, with a real player). Each check writes
-- "TOC-SPIKE PASS|FAIL <name> <evidence>" to the log and the whole list to
-- script-output/toc-test/epilogue-spike.json, then script.finish_test.
-- Log lines are for the test runner, not the player: plain English, not locale.
--
-- Risks (letters as in the doc): A Valley planet and route, B Upcast Station, C silo and boarding,
-- D cargo pod at an exact spot, E planets key, F victory, G fixed quality and flow statistics,
-- H wires on locked poles.
local M = {}

local SURFACE = "toc-valley"
local FLOW_ITEM = "plastic-bar" -- nothing in the Valley makes plastic early: only the injected flow counts
local FLOW_MINUTES = 11

local results = {}
local S = {events = {}, states = {}} -- everything the steps share
local steps
local cur, step_start, wait_until = 1, nil, 0

local function rec(letter, name, ok, detail)
  results[#results + 1] = {risk = letter, name = name, ok = ok and true or false, detail = detail or ""}
  log(string.format("TOC-SPIKE %s %s %s %s", ok and "PASS" or "FAIL", letter, name, detail or ""))
end

local function line(v) return serpent.line(v, {comment = false, nocode = true}) end
local function dname(tbl, v) for k, x in pairs(tbl) do if x == v then return k end end return tostring(v) end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function player() return game.get_player(1) end
local function force() return game.forces["player"] end
local function valley() return game.surfaces[SURFACE] end

local function write()
  local passed = true
  for _, r in pairs(results) do passed = passed and r.ok end
  helpers.write_file("toc-test/epilogue-spike.json", helpers.table_to_json({passed = passed, tick = game.tick,
    results = results}), false)
  return passed
end

local function finish()
  local passed = write()
  log("TOC-SPIKE DONE " .. (passed and "passed" or "failed"))
  pcall(function() script.finish_test(passed) end)
end

local function place(name, near, radius, extra)
  local s = valley()
  local pos = s.find_non_colliding_position(name, near, radius or 30, 1, true)
  if not pos then return nil end
  local t = {name = name, position = pos, force = "player", raise_built = false}
  for k, v in pairs(extra or {}) do t[k] = v end
  local ok, e = pcall(s.create_entity, t)
  return ok and e or nil, (not ok) and e or nil
end

-- An unlimited power source and a substation, so that whatever stands within 7 tiles of `at` works.
local function power(at)
  local sub = place("substation", at, 10)
  local eei = place("electric-energy-interface", sub and sub.position or at, 6)
  if eei then
    pcall(function() eei.electric_buffer_size = 1e12; eei.power_production = 1e10 end)
  end
  return sub, eei
end

local function contents(inv)
  local out = {}
  if not inv then return out end
  for _, it in pairs(inv.get_contents()) do
    out[#out + 1] = it.name .. "@" .. (it.quality or "normal") .. "x" .. it.count
  end
  table.sort(out)
  return out
end

local function only_quality(inv, q)
  local n, other = 0, 0
  for _, it in pairs(inv and inv.get_contents() or {}) do
    if it.name == "iron-gear-wheel" then
      if (it.quality or "normal") == q then n = n + it.count else other = other + it.count end
    end
  end
  return n > 0 and other == 0, n, other
end

-- The player drags a red wire from a to b, as with the wire in the cursor (2.x: dragging over an
-- existing wire removes it).
local function player_wire(a, b)
  local p = player()
  local ok, err = pcall(function()
    p.cursor_stack.set_stack{name = "red-wire", count = 1}
    p.selected = a
    S.drag1 = p.drag_wire{position = a.position}
    p.selected = b
    S.drag2 = p.drag_wire{position = b.position}
  end)
  pcall(function() p.clear_cursor() end)
  return ok, err
end

-- As scripts/keys.lua K.grant does: show (enable) the technology, trigger it, else force it.
local function grant(name)
  local f = force()
  local t = f.technologies[name]
  if not t then return "missing" end
  local before = pcall(f.script_trigger_research, t) and t.researched
  if before then return "script_trigger_research while disabled" end
  t.enabled = true; t.visible_when_disabled = true
  if pcall(f.script_trigger_research, t) and t.researched then return "script_trigger_research once enabled" end
  t.researched = true
  return t.researched and "researched = true" or "failed"
end

local function red(e) return e.get_wire_connector(defines.wire_connector_id.circuit_red, true) end
local function wired(a, b) return red(a).is_connected_to(red(b), defines.wire_origin.player) end

local function boarded(pad)
  local p = player()
  local rocket = pad.rocket -- the rocket-silo-rocket; its cargo pod carries the passenger
  local pod = rocket and rocket.valid and rocket.attached_cargo_pod
  if not (pod and pod.valid) then return false, "no pod" end
  local ok, pass = pcall(pod.get_passenger)
  if not ok or not pass then return false, "pod without passenger" end
  local is_me = (pass.object_name == "LuaPlayer" and pass.index == p.index)
    or (pass.object_name == "LuaEntity" and p.character and pass == p.character)
  return is_me, "passenger=" .. tostring(pass.object_name)
end

-- Events --------------------------------------------------------------------------------
local function note(kind, extra) S.events[#S.events + 1] = kind .. (extra and ("(" .. extra .. ")") or "") .. "@" .. game.tick end

M.events = {
  [defines.events.on_space_platform_changed_state] = function(e)
    if e.platform and e.platform.valid then
      S.states[#S.states + 1] = dname(defines.space_platform_state, e.platform.state) .. "@" .. e.tick
    end
  end,
  [defines.events.on_rocket_launch_ordered] = function(e) note("launch_ordered", e.player_index and "player " .. e.player_index) end,
  [defines.events.on_cargo_pod_started_ascending] = function(e)
    local pass
    pcall(function() local x = e.cargo_pod.get_passenger(); pass = x and x.object_name end)
    note("pod_up", (e.player_index and "player " .. e.player_index or "no player") .. (pass and ", passenger " .. pass or ""))
    if e.player_index then S.rode_up = true end
  end,
  [defines.events.on_cargo_pod_finished_ascending] = function(e) note("pod_up_done", e.player_index and "player " .. e.player_index) end,
  [defines.events.on_cargo_pod_finished_descending] = function(e)
    local pod = e.cargo_pod
    if not (pod and pod.valid) then return end
    note("pod_down", pod.surface.name .. (e.player_index and ", player " .. e.player_index or ""))
    S.landed = S.landed or {}
    S.landed[#S.landed + 1] = {unit = pod.unit_number, surface = pod.surface.name,
      position = {x = pod.position.x, y = pod.position.y}, player = e.player_index}
  end,
}

-- (G) a steady flow of FLOW_ITEM: 1 every second = 60 per minute
M.on_nth_tick = {
  [60] = function()
    if S.flow_on and valley() then
      force().get_item_production_statistics(valley()).on_flow(FLOW_ITEM, 1)
      S.flow_sent = (S.flow_sent or 0) + 1
    end
  end,
  [1] = function() M.tick() end,
}

-- Steps: each returns true when done (nil: called again next tick). {name, fn, timeout ticks}
steps = {
  {"wait for the player in the Valley", function()
    local p = player()
    if not (p and p.character and valley() and p.surface == valley() and game.tick > 120) then return end
    S.home = {x = p.position.x, y = p.position.y}
    return true
  end, 60 * 120},

  {"A planet and route", function()
    local f = force()
    local planet = game.planets and game.planets[SURFACE]
    local proto = prototypes.space_location[SURFACE]
    rec("A", "Valley planet exists and is not hidden", planet ~= nil and proto ~= nil and not proto.hidden,
      "planet=" .. tostring(planet ~= nil) .. " hidden=" .. tostring(proto and proto.hidden))
    local sp = valley().planet
    rec("A", "the Valley surface belongs to the planet", sp ~= nil and sp.name == SURFACE,
      "surface.planet=" .. tostring(sp and sp.name))
    local conn = prototypes.space_connection["toc-valley-nauvis"]
    rec("A", "space connection Valley-Nauvis", conn ~= nil,
      conn and string.format("from=%s to=%s length=%d", conn.from.name, conn.to.name, conn.length) or "missing")
    local before = f.is_space_location_unlocked(SURFACE)
    rec("A", "not unlocked unless the scenario unlocks it", before == false,
      "is_space_location_unlocked before=" .. tostring(before))
    f.unlock_space_location(SURFACE)
    rec("A", "unlock_space_location makes it reachable", f.is_space_location_unlocked(SURFACE) == true,
      "after=" .. tostring(f.is_space_location_unlocked(SURFACE)))
    -- (F) the vanilla victory goes quiet; ours replaces it
    local fsi = remote.interfaces["space_finish_script"]
    local ok = fsi and fsi.set_no_victory and pcall(remote.call, "space_finish_script", "set_no_victory", true)
    local got = ok and remote.call("space_finish_script", "get_no_victory")
    rec("F", "space_finish_script.set_no_victory(true)", ok and got == true,
      "interface=" .. tostring(fsi ~= nil) .. " get_no_victory=" .. tostring(got))
    return true
  end},

  {"B create Upcast Station", function()
    local f = force()
    local ok, plat = pcall(f.create_space_platform,
      {name = "Upcast Station", planet = SURFACE, starter_pack = "space-platform-starter-pack"})
    rec("B", "create_space_platform over the Valley", ok and plat ~= nil,
      ok and ("index=" .. tostring(plat and plat.index) .. " platforms_unlocked=" .. tostring(f.is_space_platforms_unlocked()))
      or tostring(plat))
    if not (ok and plat) then return true end
    S.plat = plat
    local ok2, err = pcall(plat.apply_starter_pack)
    local hub = plat.hub
    rec("B", "apply_starter_pack gives the hub", ok2 and hub ~= nil and hub.valid,
      ok2 and ("hub=" .. tostring(hub and hub.name) .. " surface=" .. tostring(plat.surface and plat.surface.name)) or tostring(err))
    if hub then
      local ok3 = pcall(function() hub.destructible = false end)
      rec("B", "hub can be made indestructible", ok3 and hub.destructible == false, "destructible=" .. tostring(hub.destructible))
      S.hub = hub
    end
    plat.paused = true
    return true
  end},

  {"B Upcast parked over the Valley", function()
    local plat = S.plat
    if not plat then return true end
    local loc = plat.space_location
    if not (loc and loc.name == SURFACE) then return end
    rec("B", "Upcast orbits the Valley", true, "space_location=" .. loc.name .. " state="
      .. dname(defines.space_platform_state, plat.state) .. " paused=" .. tostring(plat.paused))
    return true
  end, 60 * 30},

  {"H wires on locked poles", function()
    local p = player()
    local base = p.position
    local U1 = place("small-electric-pole", {base.x + 2, base.y + 3}, 6)
    local U2 = U1 and place("small-electric-pole", {U1.position.x + 3, U1.position.y}, 3)
    local L1 = place("small-electric-pole", {base.x + 2, base.y - 3}, 6)
    local L2 = L1 and place("small-electric-pole", {L1.position.x + 3, L1.position.y}, 3)
    local C = L2 and place("steel-chest", {L2.position.x + 2, L2.position.y}, 3)
    if not (U1 and U2 and L1 and L2 and C) then
      rec("H", "place the poles", false, "could not place poles near the player")
      return true
    end
    -- the Company wired these; then the ruin locks them as lib.lock does
    red(U1).connect_to(red(U2), false, defines.wire_origin.player)
    red(L1).connect_to(red(L2), false, defines.wire_origin.player)
    for _, e in pairs({L1, L2, C}) do e.operable = false; e.minable_flag = false; e.destructible = false end
    -- control: unlocked poles
    local ok, err = player_wire(U1, U2)
    local removed_u = not wired(U1, U2)
    rec("H", "control: player drag removes a wire between free poles", ok and removed_u,
      "drag=" .. tostring(S.drag1) .. "/" .. tostring(S.drag2) .. " still wired=" .. tostring(not removed_u) .. (err and (" " .. tostring(err)) or ""))
    ok, err = player_wire(L1, L2)
    local removed_l = not wired(L1, L2)
    rec("H", "player drag removes a wire between locked poles", ok and removed_l,
      "minable=" .. tostring(L1.minable) .. " operable=" .. tostring(L1.operable) .. " drag=" .. tostring(S.drag1)
      .. "/" .. tostring(S.drag2) .. " still wired=" .. tostring(not removed_l) .. (err and (" " .. tostring(err)) or ""))
    ok, err = player_wire(L1, L2)
    rec("H", "player drag connects a wire between locked poles", ok and wired(L1, L2),
      "wired=" .. tostring(wired(L1, L2)) .. (err and (" " .. tostring(err)) or ""))
    ok, err = player_wire(L2, C)
    local to_chest = wired(L2, C)
    ok, err = player_wire(L2, C)
    rec("H", "player wires and unwires a locked chest", to_chest and not wired(L2, C),
      "connected=" .. tostring(to_chest) .. " after second drag=" .. tostring(wired(L2, C)))
    -- script fallback, if the player one ever fails
    red(L1).connect_to(red(L2), false, defines.wire_origin.player)
    local sok = red(L1).disconnect_from(red(L2), defines.wire_origin.player)
    rec("H", "script disconnect_from on locked poles", sok and not wired(L1, L2), "returned=" .. tostring(sok))
    return true
  end},

  {"G build the grade machines and start the flow", function()
    local f = force()
    for _, r in pairs({"toc-spike-grade", "toc-spike-grade-change", "toc-spike-grade-change-roll"}) do f.recipes[r].enabled = true end
    local prod = prototypes.recipe["toc-spike-grade"].products[1]
    local prod2 = prototypes.recipe["toc-spike-grade-change"].products[1]
    rec("G", "recipe result keeps quality_min/quality_max at runtime", prod.quality_min ~= nil or prod.quality_max ~= nil,
      "products[1]=" .. line(prod) .. " | change=" .. line(prod2))
    local at = {S.home.x - 25, S.home.y}
    power(at)
    local qm = prototypes.item["quality-module-3"] and "quality-module-3" or "quality-module"
    S.m = {}
    for i, def in ipairs({{"toc-spike-grade", qm}, {"toc-spike-grade"}, {"toc-spike-grade-change", qm},
      {"toc-spike-grade-change-roll"}}) do
      local m = place("assembling-machine-2", {at[1] + (i - 2) * 4, at[2] - 4}, 8)
      if m then
        m.set_recipe(def[1])
        if def[2] then m.get_module_inventory().insert{name = def[2], count = 2} end
        m.insert{name = "iron-plate", count = 200}
      end
      S.m[i] = m
    end
    rec("G", "four grade machines built", S.m[1] and S.m[2] and S.m[3] and S.m[4],
      "modules=" .. qm .. " recipe1=" .. tostring(S.m[1] and S.m[1].get_recipe() and S.m[1].get_recipe().name))
    S.flow_on, S.flow_from = true, game.tick
    return true
  end},

  {"C build the launch pad", function()
    local at = {S.home.x + 30, S.home.y}
    local pad, err = place("toc-spike-launch-pad", at, 40)
    if not pad then rec("C", "build the launch pad", false, tostring(err)) return true end
    S.pad = pad
    power({pad.position.x - 7, pad.position.y + 6})
    local req = prototypes.entity["toc-spike-launch-pad"].rocket_parts_required
    local ok = pcall(function() pad.rocket_parts = 30 end)
    rec("C", "rocket_parts can be written (30 of 50)", ok and pad.rocket_parts == 30,
      "rocket_parts=" .. tostring(pad.rocket_parts) .. " required=" .. tostring(req))
    pad.rocket_parts = req
    S.pad_req = req
    return true
  end},

  {"C rocket ready", function()
    local pad = S.pad
    if not pad then return true end
    local st = dname(defines.rocket_silo_status, pad.rocket_silo_status)
    if S.last_status ~= st then S.status_seen = (S.status_seen and S.status_seen .. ">" or "") .. st; S.last_status = st end
    if pad.rocket_silo_status ~= defines.rocket_silo_status.rocket_ready then return end
    rec("C", "parts written by script build a rocket", true, "statuses " .. S.status_seen .. " after "
      .. (game.tick - step_start) .. " ticks; parts now " .. pad.rocket_parts)
    return true
  end, 60 * 120},

  {"C board and launch", function()
    local pad, p, f = S.pad, player(), force()
    if not (pad and S.hub and pad.rocket_silo_status == defines.rocket_silo_status.rocket_ready) then
      rec("C", "board and launch", false, "no ready rocket")
      return true
    end
    p.teleport(valley().find_non_colliding_position("character", {pad.position.x, pad.position.y + 6}, 10, 0.5), valley())
    local perm = f.unlock_travel_to_space_platforms
    p.driving = true
    local b0, why0 = boarded(pad)
    rec("C", "without the permission, entering the silo does not board", perm == false and not b0,
      "unlock_travel_to_space_platforms=" .. tostring(perm) .. " boarded=" .. tostring(b0) .. " (" .. why0 .. ")")
    if b0 then p.driving = false end
    local how = grant("toc-spike-boarding")
    rec("C", "hidden tech with unlock-travel-to-space-platforms gives the permission",
      f.technologies["toc-spike-boarding"].researched and f.unlock_travel_to_space_platforms == true,
      "granted by " .. how .. "; unlock_travel_to_space_platforms=" .. tostring(f.unlock_travel_to_space_platforms))
    -- vanilla boarding is the "enter vehicle" key next to a ready rocket; the nearest a script gets
    -- is player.driving = true (the same action, for vehicles), from a few spots around the silo
    local b1, why1, tried = false, "", {}
    for _, off in pairs({{0, 5.5}, {0, 4.6}, {5.5, 0}, {-4.6, 0}}) do
      local at = valley().find_non_colliding_position("character", {pad.position.x + off[1], pad.position.y + off[2]}, 2, 0.1)
      if at then
        p.teleport(at, valley())
        p.selected = pad
        p.driving = true
        b1, why1 = boarded(pad)
        tried[#tried + 1] = string.format("(%.1f,%.1f) driving=%s", at.x - pad.position.x, at.y - pad.position.y,
          tostring(p.driving))
        if b1 then break end
      end
    end
    S.vanilla_board = b1
    rec("C", "player enters the rocket like a vehicle (vanilla boarding, from script)", b1,
      why1 .. "; tried " .. table.concat(tried, " ") .. "; game.simulation=" .. tostring(game.simulation ~= nil)
      .. " (no key presses outside simulations)")
    local dest = {type = defines.cargo_destination.station, station = S.hub}
    local ok, launched = pcall(pad.launch_rocket, dest, (not b1) and p.character or nil)
    S.launch_how = b1 and "vanilla boarding + launch_rocket(hub)" or "launch_rocket(hub, character)"
    rec("C", "launch_rocket to the Upcast hub", ok and launched == true, S.launch_how .. " -> " .. tostring(launched))
    return true
  end},

  {"C the player arrives on Upcast", function()
    local p, plat = player(), S.plat
    if not plat then return true end
    if p.surface ~= plat.surface then return end
    rec("C", "on_cargo_pod_started_ascending fires for the player's rocket", S.rode_up == true,
      "events=" .. table.concat(S.events, " "))
    rec("C", "the player rides the rocket up to Upcast", p.surface == plat.surface and p.character ~= nil,
      S.launch_how .. "; surface=" .. p.surface.name .. " physical=" .. tostring(p.physical_surface and p.physical_surface.name)
      .. " controller=" .. dname(defines.controllers, p.controller_type) .. " ticks=" .. (game.tick - step_start)
      .. " events=" .. table.concat(S.events, " "))
    return true
  end, 60 * 120},

  {"D drop two pods to the Valley", function()
    local hub = S.hub
    if not (hub and hub.valid) then rec("D", "drop", false, "no hub") return true end
    local base = S.pad and S.pad.position or S.home
    local t = valley().find_non_colliding_position("wooden-chest", {base.x + 20, base.y + 20}, 30, 1, true)
    S.target = {x = math.floor(t.x) + 0.5, y = math.floor(t.y) + 0.5}
    local t2 = valley().find_non_colliding_position("wooden-chest", {base.x - 20, base.y + 20}, 30, 1, true)
    S.target2 = {x = math.floor(t2.x) + 0.5, y = math.floor(t2.y) + 0.5}
    S.pods = {}
    for i, def in ipairs({{S.target, true}, {S.target2, false}}) do
      local ok, pod = pcall(hub.create_cargo_pod)
      if not (ok and pod) then rec("D", "hub.create_cargo_pod", false, tostring(pod)) return true end
      local inv = pod.get_inventory(defines.inventory.cargo_unit)
      local n = inv and inv.insert{name = "iron-plate", count = 20} or 0
      local ok2, err = pcall(function()
        pod.cargo_pod_destination = {type = defines.cargo_destination.surface, surface = SURFACE,
          position = def[1], land_at_exact_position = def[2]}
      end)
      S.pods[i] = {unit = pod.unit_number, inserted = n, ok = ok2, err = err}
    end
    rec("D", "hub.create_cargo_pod + cargo_pod_destination (surface, position)", S.pods[1].ok and S.pods[2].ok
      and S.pods[1].inserted == 20, "inserted=" .. S.pods[1].inserted .. " " .. tostring(S.pods[1].err or ""))
    return true
  end},

  {"D the pods land", function()
    local got = {}
    for _, l in pairs(S.landed or {}) do
      for i, pd in pairs(S.pods or {}) do if pd.unit == l.unit and l.surface == SURFACE then got[i] = l end end
    end
    if not (got[1] and got[2]) then return end
    local d1, d2 = dist(got[1].position, S.target), dist(got[2].position, S.target2)
    local box = valley().find_entities_filtered{name = "cargo-pod-container", position = S.target, radius = 3}[1]
    local items = box and contents(box.get_inventory(defines.inventory.chest)) or {}
    rec("D", "pod lands at the exact position (land_at_exact_position)", d1 < 0.6,
      string.format("target=(%.1f,%.1f) landed=(%.2f,%.2f) off=%.2f; container=%s %s; without the flag off=%.2f",
        S.target.x, S.target.y, got[1].position.x, got[1].position.y, d1, tostring(box and box.name),
        table.concat(items, ","), d2))
    return true
  end, 60 * 120},

  {"G wait for ten minutes of flow", function()
    if game.tick < S.flow_from + FLOW_MINUTES * 3600 then return end
    local st = force().get_item_production_statistics(valley())
    local function rd(name, prec, count)
      return st.get_flow_count{name = name, category = "input", precision_index = defines.flow_precision_index[prec], count = count}
    end
    local v10, c10 = rd(FLOW_ITEM, "ten_minutes", false), rd(FLOW_ITEM, "ten_minutes", true)
    local v1, c1 = rd(FLOW_ITEM, "one_minute", false), rd(FLOW_ITEM, "one_minute", true)
    local _, tot = pcall(st.get_input_count, FLOW_ITEM)
    rec("G", "get_flow_count count=false over ten_minutes is units per minute", math.abs(v10 - 60) <= 3,
      string.format("injected 60/min for %d min: ten_minutes false=%.2f true=%.2f; one_minute false=%.2f true=%.2f; total=%s",
        FLOW_MINUTES, v10, c10, v1, c1, tostring(tot)))
    rec("G", "get_flow_count count=true over ten_minutes is the total in the window", math.abs(c10 - 600) <= 30,
      string.format("true=%.2f (600 expected)", c10))
    local gq = rd({name = "iron-gear-wheel", quality = "uncommon"}, "one_hour", true)
    local gn = rd("iron-gear-wheel", "one_hour", true)
    local gr = rd({name = "iron-gear-wheel", quality = "rare"}, "one_hour", true)
    local gnn = rd({name = "iron-gear-wheel", quality = "normal"}, "one_hour", true)
    rec("G", "statistics split by quality (a plain name reads normal only)", gq > 0 and gn == gnn,
      string.format("last hour: plain name=%.0f, {quality=normal}=%.0f, uncommon=%.0f, rare=%.0f", gn, gnn, gq, gr))
    local labels = {"min=max=uncommon + 2 quality modules", "min=max=uncommon, no modules",
      "quality_change=2, affected_by_quality=false, + 2 quality modules", "quality_change=2, no modules"}
    local want = {"uncommon", "uncommon", "rare", "rare"}
    for i, m in ipairs(S.m or {}) do
      local out = m.get_output_inventory()
      local ok, n, other = only_quality(out, want[i])
      rec("G", "fixed output quality: " .. labels[i], ok,
        string.format("%d %s, %d other; output=%s", n, want[i], other, table.concat(contents(out), ",")))
    end
    S.flow_on = false
    return true
  end, 60 * 60 * 20},

  {"B fly to Nauvis", function()
    local plat = S.plat
    if not plat then return true end
    -- two thrusters fed by infinity pipes (fuel west, oxidizer east), on extra foundation south of the hub
    local ps = plat.surface
    local tiles = {}
    for x = -10, 9 do for y = 5, 16 do tiles[#tiles + 1] = {name = "space-platform-foundation", position = {x, y}} end end
    ps.set_tiles(tiles)
    S.thrusters = 0
    for _, cx in pairs({-4, 4}) do
      local th = ps.create_entity{name = "thruster", position = {cx, 11.5}, force = "player"}
      if th then
        S.thrusters = S.thrusters + 1
        for _, def in pairs({{-2.5, "thruster-fuel"}, {2.5, "thruster-oxidizer"}}) do
          local pipe = ps.create_entity{name = "infinity-pipe", position = {cx + def[1], 9.5}, force = "player"}
          if pipe then pipe.set_infinity_pipe_filter{name = def[2], percentage = 1, mode = "at-least"} end
        end
      end
    end
    plat.schedule = {current = 1, records = {{station = "nauvis", wait_conditions = {}}}}
    plat.paused = false
    S.fly_from = game.tick
    return true
  end},

  {"B on the path", function()
    local plat = S.plat
    if game.tick < S.fly_from + 120 then return end
    local st = dname(defines.space_platform_state, plat.state)
    rec("B", "a schedule to Nauvis gives a path", plat.state == defines.space_platform_state.on_the_path,
      "state=" .. st .. " thrusters=" .. tostring(S.thrusters) .. " can_leave=" .. tostring(plat.can_leave_current_location())
      .. " connection=" .. tostring(plat.space_connection and plat.space_connection.name)
      .. " distance=" .. tostring(plat.distance) .. " speed=" .. tostring(plat.speed) .. " states=" .. table.concat(S.states, " "))
    -- no thrusters here: push it by script (speed first; distance if the engine resets the speed)
    S.d0 = plat.distance
    S.push_at = game.tick + 60 * 30 -- push by script only if the thrusters have not moved it in 30 s
    return true
  end, 60 * 10},

  {"B arrive at Nauvis", function()
    local plat = S.plat
    if not plat then return true end
    if plat.space_location and plat.space_location.name == "nauvis" then
      rec("B", "Upcast arrives over Nauvis", true, "push by script=" .. tostring(S.push_how or "no, own thrusters") .. " flight ticks="
        .. (game.tick - S.fly_from) .. " states=" .. table.concat(S.states, " ") .. " last_visited="
        .. tostring(plat.last_visited_space_location and plat.last_visited_space_location.name))
      S.push = false
      return true
    end
    if not S.push and S.push_at and game.tick > S.push_at and (plat.distance or 0) <= (S.d0 or 0) + 0.001 then
      S.push = true
    end
    if S.push and plat.distance then
      if not S.push_how then
        pcall(function() plat.speed = 20 end)
        S.push_how = "speed"
        S.speed_tick = game.tick
      elseif S.push_how == "speed" then
        pcall(function() plat.speed = 20 end)
        if game.tick > S.speed_tick + 600 and plat.distance <= (S.d0 or 0) + 0.01 then
          S.push_how = "distance (speed write did not move it)"
        end
      end
      if S.push_how ~= "speed" then pcall(function() plat.distance = math.min(1, plat.distance + 0.01) end) end
    end
  end, 60 * 60 * 5},

  {"E planets key", function()
    local f = force()
    local names = {"vulcanus", "fulgora", "gleba"}
    local locked, info = true, {}
    for _, n in ipairs(names) do
      local t = f.technologies["planet-discovery-" .. n]
      local can = f.is_space_location_unlocked(n)
      info[#info + 1] = string.format("%s enabled=%s visible=%s researched=%s unlocked=%s", n, tostring(t.enabled),
        tostring(t.visible_when_disabled), tostring(t.researched), tostring(can))
      locked = locked and not t.enabled and not t.researched and not can
    end
    local queued = f.add_research("planet-discovery-vulcanus")
    rec("E", "the mod's keys lock planet discovery", locked and not queued,
      table.concat(info, "; ") .. "; add_research=" .. tostring(queued))
    local key = f.technologies["toc-key-planets"]
    local how = grant("toc-key-planets")
    local ok = key and key.researched
    local by_key = {}
    for _, n in ipairs(names) do by_key[#by_key + 1] = n .. "=" .. tostring(f.is_space_location_unlocked(n)) end
    for _, n in ipairs(names) do
      local t = f.technologies["planet-discovery-" .. n]
      t.enabled = true; t.visible_when_disabled = true; t.researched = true
    end
    local all = true
    for _, n in ipairs(names) do all = all and f.is_space_location_unlocked(n) end
    rec("E", "keys.grant opens the three planets", ok and key.researched and all,
      "toc-key-planets researched=" .. tostring(key and key.researched) .. " (" .. how .. "); by the key alone: "
      .. table.concat(by_key, " ") .. "; after vanilla researched: " .. tostring(all))
    return true
  end},

  {"F victory", function()
    local f = force()
    local ok1, e1 = pcall(game.set_win_ending_info, {
      title = {"toc-spike-victory.title"},
      message = {"toc-spike-victory.message"},
      bullet_points = {{"toc-spike-victory.bullet", math.floor(game.tick / 3600), {"toc-spike-victory.ending-finish"}}},
      final_message = {"toc-spike-victory.final"},
      image_path = "__base__/script/freeplay/victory-space-age.png",
    })
    rec("F", "set_win_ending_info with our texts", ok1, tostring(e1 or ""))
    local ok2, e2 = pcall(game.set_game_state, {game_finished = true, player_won = true, can_continue = true,
      victorious_force = f})
    rec("F", "set_game_state{game_finished, player_won, can_continue, victorious_force}", ok2, tostring(e2 or ""))
    S.won_at = game.tick
    write() -- in case the victory stops the run
    return true
  end},

  {"F keep playing after the victory", function()
    if game.tick < S.won_at + 600 then return end
    rec("F", "the game keeps running after the victory (postcards can still come)", game.tick >= S.won_at + 600,
      "finished=" .. tostring(game.finished) .. " finished_but_continuing=" .. tostring(game.finished_but_continuing)
      .. " ticks after=" .. (game.tick - S.won_at))
    return true
  end, 60 * 60},
}

function M.tick()
  if cur > #steps or game.tick < wait_until then return end
  local st = steps[cur]
  step_start = step_start or game.tick
  local ok, done = pcall(st[2])
  if not ok then
    rec("?", st[1], false, "error: " .. tostring(done))
    done = true
  elseif not done and st[3] and game.tick - step_start > st[3] then
    rec("?", st[1] .. " (timed out)", false, "after " .. st[3] .. " ticks; events=" .. table.concat(S.events, " ")
      .. " states=" .. table.concat(S.states, " ") .. " silo=" .. tostring(S.status_seen))
    done = true
  end
  if done then
    cur, step_start = cur + 1, nil
    if cur > #steps then finish() end
  end
end

return M
