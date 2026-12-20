-- The two endings in orbit and the way to Nauvis (docs/epilogo-impl.md «Paso 6a», «Paso 6b» and
-- «Paso 7»). Slice 14 of docs/prototipo.md (v0.13.1; apuesta, 19 Dec 2026, Claude).
--
-- Once Upcast is awake (its oxidiser plant running), E7 (e7f or e7v), and the work of the ending:
--
--   * "Finish the work": the Company's drawing goes down as ghosts on the wing tips: 170 tiles of
--     foundation, 12 solar panels and 4 gun turrets. The hub builds them from what is in it, as it
--     builds everything; a ghost taken away comes back within 10 s. Blueprints of the player's own
--     stay refused on Upcast until Nauvis (scripts/epilogue/upcast.lua). The goal counts them.
--   * "Give it to the villages" (and a save whose furnace never came): the ten wing frames can be
--     taken down (marked for deconstruction, the hub takes them into its storage: one wing section
--     each). A panel beside the hub's window drops a pod with two sections to each lived-in village,
--     up to five: the pod lands on the village's spot, the village raises a hall from the wing and
--     goes up a stage (500 Trust at its last). After the last, Morwen goes down in a pod of her own to
--     Saint Orrin: Relay 7 is an empty desk, and the radio says "LIVE · Saint Orrin harbour".
--
-- Supply rockets (v0.14.1, after the tenth blind round; apuesta, 19 Dec 2026, Claude): with "Finish
-- the work" the furnace's steel goes to the station, so the old pad sends the drawing's foundation up
-- on the Company's own rockets, SUPPLY_N tiles every SUPPLY_S seconds from the moment the drawing is
-- out, until what is laid and what is in the hub covers it. Nobody has to be on the ground. The
-- solar panels and the gun turrets stay the player's to bring (the goals say so before the launch).
--
-- Upcast won't leave until its work is done: it stays paused, and a schedule set before that
-- brings it back to the Valley's orbit with a word in the goal. Done, it is unpaused, and the goal
-- asks for a schedule to Nauvis; E8 (e8f or e8v) when it sets off. The arrival is victory.lua's.
local lib = require("scripts.lib")
local LE = require("layout-epilogue")
local L3 = require("layout-act3")
local village = require("scripts.act2.village")
local upcast = require("scripts.epilogue.upcast")

local N = {}
local L = LE.upcast
local D = L.drawing
N.REFILL_S = 10
N.TOP_TRUST = 500
N.DRAW = {tiles = 0, panels = #D.panels, turrets = #D.turrets}
for _, z in ipairs(D.zones) do N.DRAW.tiles = N.DRAW.tiles + (z[3] - z[1]) * (z[4] - z[2]) end
N.PODS_MAX = math.floor(#L.frames / L.sections_per_pod)
N.SUPPLY_N = 50
N.SUPPLY_S = 120
N.SUPPLY_FIRST_S = 60
N.FOUNDATION = "space-platform-foundation"
-- the villages in the order Morwen would have them ("Saint Orrin first"), then the rest
N.ORDER = {"orrin", "grindle", "lowkessick", "marrow", "ebbwater", "thornfell"}

local function E() storage.epilogue = storage.epilogue or {} return storage.epilogue end
local function U() return lib.ruin(upcast.ID) end

-- The ending in orbit: "finish", or "villages" (a save without a decision goes the villages' way:
-- nothing was finished at Number One).
function N.ending() return E().ending == "finish" and "finish" or "villages" end
local function tag(s) return N.ending() == "finish" and s .. "f" or s .. "v" end
N.tag = tag

function N.drop_at(id)
  return LE.drops[id] or (L3.drops and L3.drops[id])
end

---------------------------------------------------------------------------
-- Finish the work: the Company's drawing
---------------------------------------------------------------------------
local function count_in(surface, filter)
  local n = 0
  for _, a in ipairs(D.areas) do
    filter.area = a
    local ok, c = pcall(surface.count_entities_filtered, filter)
    if ok then n = n + c end
  end
  return n
end

-- How much of the drawing stands: tiles, panels, turrets.
function N.drawing()
  local s = upcast.surface()
  if not s then return 0, 0, 0 end
  local t = 0
  for _, z in ipairs(D.zones) do
    local ok, c = pcall(s.count_tiles_filtered, {area = {{z[1], z[2]}, {z[3], z[4]}}, name = "space-platform-foundation"})
    if ok then t = t + c end
  end
  return t, count_in(s, {name = "solar-panel"}), count_in(s, {type = "ammo-turret"})
end

function N.drawing_done()
  local t, p, g = N.drawing()
  return t >= N.DRAW.tiles and p >= N.DRAW.panels and g >= N.DRAW.turrets
end

-- The drawing's ghosts, put back wherever nothing stands and no ghost is (a panel or a turret only
-- where its tiles are laid or about to be).
function N.place_drawing()
  local s = upcast.surface()
  if not s then return 0 end
  local made = 0
  for _, z in ipairs(D.zones) do
    for x = z[1], z[3] - 1 do
      for y = z[2], z[4] - 1 do
        local tile = s.get_tile(x, y)
        if not (tile and tile.valid and tile.name == "space-platform-foundation") then
          local has = s.count_entities_filtered{name = "tile-ghost", position = {x + 0.5, y + 0.5}, radius = 0.2}
          if has == 0 then
            local ok = pcall(s.create_entity, {name = "tile-ghost", inner_name = "space-platform-foundation",
              position = {x + 0.5, y + 0.5}, force = "player"})
            if ok then made = made + 1 end
          end
        end
      end
    end
  end
  local function ghost(name, kind, pos, size)
    local area = {{pos[1] - size + 0.1, pos[2] - size + 0.1}, {pos[1] + size - 0.1, pos[2] + size - 0.1}}
    local real = s.count_entities_filtered(kind == "turret" and {area = area, type = "ammo-turret"} or {area = area, name = name})
    if real > 0 then return end
    local gh = s.count_entities_filtered{area = area, ghost_name = name}
    if gh > 0 then return end
    local ok, e = pcall(s.create_entity, {name = "entity-ghost", inner_name = name, position = {pos[1], pos[2]}, force = "player"})
    if ok and e then made = made + 1 end
  end
  for _, p in ipairs(D.panels) do ghost("solar-panel", "panel", p, 1.5) end
  for _, p in ipairs(D.turrets) do ghost("gun-turret", "turret", p, 1) end
  return made
end

-- The Company's supply rockets: how many foundation tiles the drawing still lacks, counting what
-- is laid and what is in the hub.
local function hub_count(item)
  local p = upcast.platform()
  local h = p and p.hub
  if not (h and h.valid) then return 0 end
  local ok, n = pcall(h.get_item_count, item)
  return ok and n or 0
end

function N.foundation_short()
  local t = N.drawing()
  return math.max(0, N.DRAW.tiles - t - hub_count(N.FOUNDATION))
end

local function supply()
  local s = E()
  s.supply = s.supply or {sent = 0, next = (s.work_tick or game.tick) + N.SUPPLY_FIRST_S * 60}
  return s.supply
end
N.supply = supply

-- From N.tick, while the drawing is open.
local function send_supply()
  local S = supply()
  -- a save from 0.14.0 already at work on the drawing hears the plan once, before the first rocket
  if not S.told then
    S.told = game.tick
    lib.note({"toc-msg.supply-plan", N.SUPPLY_N, N.SUPPLY_S, N.DRAW.panels, N.DRAW.turrets})
  end
  if game.tick < S.next then return end
  local short = N.foundation_short()
  if short <= 0 then S.next = game.tick + N.SUPPLY_S * 60 return end
  local p = upcast.platform()
  local h = p and p.hub
  if not (h and h.valid) then return end
  local n = math.min(N.SUPPLY_N, short)
  local ok, moved = pcall(h.insert, {name = N.FOUNDATION, count = n})
  moved = ok and moved or 0
  S.next = game.tick + N.SUPPLY_S * 60
  if moved > 0 then
    S.sent = S.sent + moved
    S.last = game.tick
    lib.note({"toc-msg.supply-up", moved, S.sent})
  end
end
N.send_supply = send_supply

-- For the goal: seconds to the next supply rocket, or nil when none is due.
function N.supply_next_s()
  local s = E()
  if N.ending() ~= "finish" or s.phase ~= "work" or N.foundation_short() <= 0 then return nil end
  return math.max(0, math.ceil((supply().next - game.tick) / 60))
end

---------------------------------------------------------------------------
-- Give it to the villages: frames, sections, pods
---------------------------------------------------------------------------
-- The villages that can take a pod: lived in (built and awake), in Morwen's order.
function N.villages()
  local out = {}
  for _, id in ipairs(N.ORDER) do
    if N.drop_at(id) and village.lived(id) then out[#out + 1] = id end
  end
  return out
end

-- How many pods the reparto needs: one for each lived-in village, up to five (ten frames).
function N.pods_needed()
  local s = E()
  return s.pods_needed or math.min(#N.villages(), N.PODS_MAX)
end

local function hub()
  local p = upcast.platform()
  local h = p and p.hub
  if h and h.valid then return h end
end
N.hub = hub

function N.sections()
  local h = hub()
  if not h then return 0 end
  local ok, n = pcall(h.get_item_count, "toc-wing-section")
  return ok and n or 0
end

local function pods() local s = E() s.pods = s.pods or {} return s.pods end
function N.landed()
  local n = 0
  for _, p in pairs(pods()) do if p.landed then n = n + 1 end end
  return n
end

local function frames_minable(on)
  for _, e in pairs(U().frames or {}) do
    if e.valid then lib.set(e, "minable_flag", on) end
  end
end
N.frames_minable = frames_minable

-- The pods waiting for a hatch: the hub sends three at a time (0.14.0, found by the playthrough of
-- the villages' ending: with five villages the fourth click found every hatch busy).
local function queued()
  local n = 0
  for _, p in pairs(pods()) do if p.queued then n = n + 1 end end
  return n
end

-- A pod with two sections out of the hub, down to village `id`. Returns true if it went.
local function launch(id)
  local P = pods()
  local h = hub()
  if not h then return false end
  local ok, pod = pcall(h.create_cargo_pod)
  if not (ok and pod and pod.valid) then return false end
  local inv = pod.get_inventory(defines.inventory.cargo_unit)
  local moved = inv and inv.insert{name = "toc-wing-section", count = L.sections_per_pod} or 0
  if moved > 0 then h.remove_item{name = "toc-wing-section", count = moved} end
  local at = N.drop_at(id)
  local ok2 = pcall(function()
    pod.cargo_pod_destination = {type = defines.cargo_destination.surface, surface = lib.SURFACE,
      position = {at.x, at.y}, land_at_exact_position = true}
  end)
  if not ok2 then
    pcall(function() h.insert{name = "toc-wing-section", count = moved} end)
    pcall(pod.destroy)
    return false
  end
  P[id] = {pod = pod, tick = game.tick}
  lib.note({"toc-msg.drop-sent", {village.PLACE[id]}})
  return true
end

-- Send a pod with two sections to village `id`. Returns a message key ("toc-msg.drop-…").
-- With every hatch busy the pod waits for one (its two sections kept for it) and goes on its own.
function N.drop(id, player)
  local s = E()
  if N.ending() ~= "villages" or s.phase ~= "work" then return "toc-msg.drop-not-now" end
  local P = pods()
  if P[id] then return "toc-msg.drop-done" end
  if not (village.lived(id) and N.drop_at(id)) then return "toc-msg.drop-no-village" end
  local sent = 0
  for _ in pairs(P) do sent = sent + 1 end
  if sent >= N.pods_needed() then return "toc-msg.drop-all" end
  if not hub() then return "toc-msg.drop-not-now" end
  if N.sections() - queued() * L.sections_per_pod < L.sections_per_pod then return "toc-msg.drop-short" end
  if queued() == 0 and launch(id) then return "toc-msg.drop-sent-ok" end
  P[id] = {queued = game.tick}
  lib.note({"toc-msg.drop-queued", {village.PLACE[id]}})
  return "toc-msg.drop-sent-ok"
end

-- The waiting pods go, oldest first, as hatches free (from N.tick).
local function launch_queued()
  local wait = {}
  for id, p in pairs(pods()) do if p.queued then wait[#wait + 1] = {id = id, t = p.queued} end end
  table.sort(wait, function(a, b) return a.t < b.t or (a.t == b.t and a.id < b.id) end)
  for _, w in ipairs(wait) do
    pods()[w.id] = nil
    if not launch(w.id) then
      pods()[w.id] = {queued = w.t}
      return
    end
  end
end
N.launch_queued = launch_queued

-- Morwen's own pod, after the last village's: to Saint Orrin's harbour.
local function send_morwen()
  local s = E()
  if s.morwen then return end
  local h = hub()
  if not h then return end
  local ok, pod = pcall(h.create_cargo_pod)
  if not (ok and pod and pod.valid) then return end
  local at = LE.morwen_drop
  local ok2 = pcall(function()
    pod.cargo_pod_destination = {type = defines.cargo_destination.surface, surface = lib.SURFACE,
      position = {at.x, at.y}, land_at_exact_position = true}
  end)
  if not ok2 then pcall(pod.destroy) return end
  s.morwen = {pod = pod, tick = game.tick}
  -- her post is empty from the moment she leaves it
  local S = U()
  local r = S.relay
  if r and r.valid then
    local surf, pos = r.surface, r.position
    r.destroy()
    S.relay = lib.make(surf, "toc-relay-seven-empty", pos)
    if S.relay then lib.lock(S.relay) end
  end
  lib.note({"toc-msg.morwen-pod"})
end
N.send_morwen = send_morwen

-- v0.14.1 (round 10; apuesta, 19 Dec 2026, Claude): a player who drops from Upcast to the Valley
-- (the game's "Drop to a planet") comes down beside the old launch pad, where a rocket waits to take
-- them back up, not hundreds of tiles off. The game raises no cargo pod event for that pod, so the
-- player's own pod is steered when they change surface and every second after: only a pod bound
-- for the Valley that the script has not steered yet.
N.PAD_LANDING = {x = LE.pad.silo.x, y = LE.pad.box.right_bottom.y - 3}
function N.steer_pod(player)
  local ok, pod = pcall(function() return player.cargo_pod end)
  if not (ok and pod and pod.valid) then return end
  local s = E()
  s.steered = s.steered or {}
  if s.steered[pod.unit_number] then return end
  local ok2, d = pcall(function() return pod.cargo_pod_destination end)
  if not (ok2 and d and d.type == defines.cargo_destination.surface and d.surface) then return end
  if d.surface.name ~= lib.SURFACE then return end
  s.steered[pod.unit_number] = game.tick
  -- exactly there (the game's "nearby" can be a few hundred tiles), on a clear spot
  local at = d.surface.find_non_colliding_position("character", N.PAD_LANDING, 12, 0.5) or N.PAD_LANDING
  pcall(function()
    pod.cargo_pod_destination = {type = defines.cargo_destination.surface, surface = d.surface, position = at,
      land_at_exact_position = true}
  end)
end
function N.steer_pods()
  for _, p in pairs(game.connected_players) do N.steer_pod(p) end
  local s = E()
  if s.steered then
    for k, t in pairs(s.steered) do if game.tick - t > 60 * 60 then s.steered[k] = nil end end
  end
end

-- A pod delivered (on_cargo_pod_delivered_cargo): a village's, or Morwen's.
function N.on_delivered(event)
  local pod = event.cargo_pod
  local s = E()
  if not (pod and pod.valid) then return end
  if s.morwen and s.morwen.pod == pod then
    s.morwen.landed = game.tick
    if event.spawned_container and event.spawned_container.valid then event.spawned_container.destroy() end
    lib.set_where("orrin")
    lib.note({"toc-msg.morwen-landed"})
    return
  end
  for id, p in pairs(pods()) do
    if p.pod == pod and not p.landed then
      p.landed = game.tick
      local surface = pod.surface
      local at = N.drop_at(id)
      if event.spawned_container and event.spawned_container.valid then event.spawned_container.destroy() end
      local pos = surface.find_non_colliding_position("toc-wing-hall", {at.x, at.y}, 24, 1)
      if pos then
        local hall = lib.make(surface, "toc-wing-hall", pos)
        if hall then
          lib.lock(hall)
          pcall(hall.create_build_effect_smoke)
          p.hall = hall
        end
      end
      p.result = village.raise_one(id, N.TOP_TRUST)
      lib.note({"toc-msg.drop-landed", {village.PLACE[id]}})
      return
    end
  end
end

---------------------------------------------------------------------------
-- The drop panel, beside the hub's window
---------------------------------------------------------------------------
local function panel_wanted(player)
  if N.ending() ~= "villages" or E().phase ~= "work" then return false end
  return upcast.is_on(player)
end

function N.refresh(player)
  local rel = player.gui.relative
  local f = rel.toc_upcast_drop
  if not panel_wanted(player) then
    if f and f.valid then f.destroy() end
    return
  end
  if not (f and f.valid) then
    local ok
    ok, f = pcall(rel.add, {type = "frame", name = "toc_upcast_drop", direction = "vertical", caption = {"toc-ui.drop-title"},
      anchor = {gui = defines.relative_gui_type.space_platform_hub_gui, position = defines.relative_gui_position.right}})
    if not ok then return end
    lib.add_el(f, {type = "label", name = "sections"})
    lib.add_el(f, {type = "table", name = "rows", column_count = 2})
  end
  local P = pods()
  local sent = 0
  for _ in pairs(P) do sent = sent + 1 end
  local here = N.villages()
  -- rebuilt only when something in it changed (a button rebuilt every second can eat a click)
  local sig = {N.sections(), N.landed(), N.pods_needed(), sent}
  for _, id in ipairs(here) do
    local p = P[id]
    sig[#sig + 1] = id .. ":" .. (village.state(id).stage or 1) .. (p and (p.landed and "L" or (p.queued and "Q" or "F")) or "")
  end
  sig = table.concat(sig, ",")
  local tags = f.tags or {}
  if tags.sig == sig then return end
  tags.sig = sig
  f.tags = tags
  f.sections.caption = {"toc-ui.drop-sections", N.sections(), L.sections_per_pod, N.landed(), N.pods_needed()}
  local rows = f.rows
  rows.clear()
  for _, id in ipairs(here) do
    local v = village.state(id)
    lib.add_el(rows, {type = "label", caption = {"toc-ui.drop-row", {village.PLACE[id]}, v.stage or 1}})
    local p = P[id]
    if p then
      lib.add_el(rows, {type = "label", caption = {p.landed and "toc-ui.drop-landed" or (p.queued and "toc-ui.drop-waiting" or "toc-ui.drop-falling")}})
    else
      local b = lib.add_el(rows, {type = "button", name = "toc_drop_" .. id, caption = {"toc-ui.drop-button", {village.PLACE[id]}},
        tags = {toc_drop = id}})
      b.enabled = N.sections() - queued() * L.sections_per_pod >= L.sections_per_pod and sent < N.pods_needed()
    end
  end
end

function N.on_gui_click(el, player)
  local id = el.tags and el.tags.toc_drop
  if not id then return false end
  local key = N.drop(id, player)
  if key ~= "toc-msg.drop-sent-ok" then lib.print(player, {key, L.sections_per_pod}) end
  N.refresh(player)
  return true
end

---------------------------------------------------------------------------
-- The work, the hold, the departure
---------------------------------------------------------------------------
-- Upcast is awake: E7 and the ending's work (from epilogue.tick, once).
function N.begin()
  local s = E()
  if s.phase then return end
  s.phase = "work"
  s.work_tick = game.tick
  s.pods_needed = math.min(#N.villages(), N.PODS_MAX)
  lib.enqueue(tag("e7"))
  if N.ending() == "finish" then
    N.place_drawing()
    supply().told = game.tick
    lib.note({"toc-msg.drawing-out", N.DRAW.tiles, N.DRAW.panels, N.DRAW.turrets})
    lib.note({"toc-msg.supply-plan", N.SUPPLY_N, N.SUPPLY_S, N.DRAW.panels, N.DRAW.turrets})
  else
    frames_minable(true)
    lib.note({"toc-msg.frames-free", #L.frames})
  end
end

function N.work_done()
  local s = E()
  if s.work_done then return true end
  if s.phase ~= "work" then return false end
  if N.ending() == "finish" then return N.drawing_done() end
  return N.landed() >= N.pods_needed() and s.morwen ~= nil and s.morwen.landed ~= nil
end

-- Keep Upcast in the Valley's orbit until its work is done.
local function hold(plat, why)
  pcall(function() plat.paused = true end)
  local ok, here = pcall(function() return plat.space_location and plat.space_location.name end)
  if not (ok and here == lib.SURFACE) then pcall(function() plat.space_location = lib.SURFACE end) end
  local s = E()
  if why then s.held = game.tick end
end

function N.tick()
  local s = E()
  local plat = upcast.platform()
  if not plat or s.won then return end
  if not s.phase then
    -- asleep: the thrusters can't move it anyway; paused it stays
    return
  end
  if s.phase == "work" then
    if N.ending() == "villages" then launch_queued() else send_supply() end
    if N.ending() == "villages" and N.landed() >= N.pods_needed() and not s.morwen then send_morwen() end
    if N.work_done() then
      s.work_done = game.tick
      s.phase = "go"
      pcall(function() plat.paused = false end)
      lib.note({"toc-msg.work-done"})
      lib.siren()
    elseif not plat.paused then
      hold(plat, true)
    end
  end
  for _, player in pairs(game.connected_players) do N.refresh(player) end
end

-- Every 10 s: the drawing's ghosts come back.
-- The drawing's turrets at the wing tips guard what the rock-breakers at the bow and stern can't
-- reach: the Company keeps them in magazines, as it does its rock-breakers, until Nauvis.
N.TURRET_AMMO = 50
local function arm_drawing()
  local surface = upcast.surface()
  if not surface then return end
  for _, at in ipairs(D.turrets) do
    local t = surface.find_entities_filtered{name = "gun-turret", position = {at[1], at[2]}, radius = 1, limit = 1}[1]
    if t and t.valid then
      local have = t.get_item_count("firearm-magazine")
      if have < N.TURRET_AMMO / 2 then
        pcall(function() t.insert{name = "firearm-magazine", count = N.TURRET_AMMO - have} end)
      end
    end
  end
end
N.arm_drawing = arm_drawing

function N.upkeep()
  local s = E()
  if s.won or N.ending() ~= "finish" then return end
  if s.phase == "work" then N.place_drawing() end
  arm_drawing()
end

-- on_space_platform_changed_state for Upcast: held before its work is done; E8 on its way.
function N.on_state(event)
  local plat = event.platform
  local s = E()
  if not (plat and plat.valid and plat == upcast.platform()) or s.won then return end
  local st = plat.state
  if st == defines.space_platform_state.on_the_path then
    if s.phase ~= "go" then
      hold(plat, true)
      return
    end
    if not s.departed then
      s.departed = game.tick
      lib.enqueue(tag("e8"))
    end
  end
end

-- How far is left to Nauvis, in km (nil when not on the way).
function N.km_left()
  local plat = upcast.platform()
  if not plat then return nil end
  local ok, conn = pcall(function() return plat.space_connection end)
  if not (ok and conn) then return nil end
  local d = plat.distance or 0
  local len = conn.length or LE.route_km
  local towards = conn.to and conn.to.name
  local left = towards == "nauvis" and (1 - d) * len or d * len
  return math.max(0, math.floor(left + 0.5))
end

function N.status()
  local s = E()
  local t, p, g = N.drawing()
  return {"", {"toc-epilogue.status-endings", s.phase or "-", N.ending(), t, p, g, N.landed(), N.pods_needed(),
    tostring(s.departed ~= nil), tostring(s.won ~= nil)}, " · ", {"toc-epilogue.status-supply", s.supply and s.supply.sent or 0}}
end

return N
