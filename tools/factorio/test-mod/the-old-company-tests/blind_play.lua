-- Blind play: the real game, played one turn at a time by an agent that sees only what a player
-- sees (tools/factorio/play.py). Loaded by this test mod's control.lua in the "blind-play"
-- scenario only, under `factorio --test-scenario ... --test-arg <turns>`.
--
-- Factorio cannot save a game while it runs a test, so every run replays the whole game from the
-- start: --test-arg carries every turn played so far (deflated, base64), the simulation is
-- deterministic, and only the last turn is reported (script-output/blind/obs.json).
--
-- The driver acts only through the player, as a person at the keyboard would:
--   walk: the game's pathfinder plans a route, and the character walks it with walking_state
--     (the same input the keys give), at its real speed;
--   mine: walks within reach, selects the thing and holds the mine button (mining_state);
--   craft: player.begin_crafting, crafting takes its real time;
--   build: walks within reach, takes the item in the cursor and builds (build_from_cursor, so
--     on_built_entity fires as for a hand build);
--   insert / take: moves items by hand into or out of something that opens and is in reach;
--   rotate, research, open / close a building, click one of the mod's buttons (through the
--     mod's remote interface "toc_blind_play", which calls the mod's own click handler), wait.
-- It never reads the game mod's storage (it cannot: it is another Lua state). What the mod
-- prints in the chat comes through the same interface ("heard_since").

local DIRS = {"north", "northeast", "east", "southeast", "south", "southwest", "west", "northwest"}
local CARDINAL = {north = defines.direction.north, east = defines.direction.east,
  south = defines.direction.south, west = defines.direction.west}
local DIR_NAME = {}
for name, v in pairs(defines.direction) do DIR_NAME[v] = name end
local DIR16 = {}
for name, v in pairs(defines.direction) do DIR16[name] = v end
local STATUS_NAME = {}
for name, v in pairs(defines.entity_status) do STATUS_NAME[v] = name end

-- Things on the ground that are not things a player points at (corpses, smoke, ghosts...).
local SKIP_TYPES = {character = true, ["character-corpse"] = true, corpse = true, ["highlight-box"] = true,
  ["flying-text"] = true, ["smoke-with-trigger"] = true, ["particle-source"] = true, projectile = true,
  ["entity-ghost"] = false, ["item-request-proxy"] = true, ["deconstructible-tile-proxy"] = true}

local VIEW_W, VIEW_H = 30, 17 -- half of a 1080p screen at the default zoom, in tiles

local payload
local turns
local cap_ticks = 10 * 3600
local T, A = 1, 1        -- turn and action being played
local task               -- the current action
local turn_start = nil   -- tick the current turn started
local results = {}       -- results of the actions of the current turn
local stopped            -- why the current turn stopped early
local death              -- v0.14.1: the player died this turn (where, by what); the turn stops at respawn
local fps = {}           -- one fingerprint per finished turn (for the replay check)
local events = {}        -- what the game told the player during the current turn
local paths = {}         -- pathfinder answers, by request id
local last_built         -- the entity the last on_built_entity built
local want_map = false
local done = false
local final = false      -- playing the last turn (the one reported): only then is the screen read
local heard_before = 0   -- chat lines the mod had printed before the last turn began
local recipes_before     -- recipes known when the last turn began (to tell what is new)
local want_recipes = false
local hovers = {}        -- info boxes seen this turn (hover), in order
local give_kit           -- a harness-check kit (see KITS)

local function player() return game.get_player(1) end

local function P(pos) return {x = pos.x or pos[1], y = pos.y or pos[2]} end
-- A prototype's name from a name or an ID table ({name = ..., quality = ...} in Factorio 2.x).
local function id_name(x) if type(x) == "table" then return x.name end return x end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function fmt(pos) return string.format("[%.1f, %.1f]", pos.x, pos.y) end
local function round1(v) return math.floor(v * 10 + 0.5) / 10 end
local function rpos(pos) return {round1(pos.x), round1(pos.y)} end

local function compass(dx, dy)
  local a = math.atan2(dx, -dy) / (2 * math.pi)
  return DIRS[(math.floor(a * 8 + 0.5) % 8) + 1]
end

local function walk_dir(dx, dy)
  return defines.direction[compass(dx, dy)]
end

local function ok(msg) results[#results + 1] = {ok = true, text = msg} end
local function fail(msg) results[#results + 1] = {ok = false, text = msg} end
local function warn(msg) results[#results + 1] = {ok = true, warn = true, text = msg} end

-- Aboard a space platform the player looks on from the hub and the character waits inside it: its
-- inventory is what the inventory window shows (v0.13.1)
local function inv()
  local p = player()
  local c = p.character
  if c and c.valid and p.controller_type ~= defines.controllers.character then return c.get_main_inventory() end
  return p.get_main_inventory()
end
local function count(item) local i = inv() return i and i.get_item_count(item) or 0 end

local function item_name(name)
  local p = prototypes.item[name]
  return p and p.localised_name or name
end

---------------------------------------------------------------------------
-- Walking: the game's pathfinder plans, the keys walk it
---------------------------------------------------------------------------
script.on_event(defines.events.on_script_path_request_finished, function(e)
  paths[e.id] = {path = e.path, try_again_later = e.try_again_later}
end)

-- Bounding boxes to plan with: the character's own first; wider ones when it gets stuck (the
-- route squeezed between trees or round a corner the keys can't follow).
local PATH_BOXES = {false, {{-0.45, -0.45}, {0.45, 0.45}}, {{-0.7, -0.7}, {0.7, 0.7}}}

local function request_path(goal, radius, box)
  local p = player()
  local ch = prototypes.entity["character"]
  return p.surface.request_path{
    bounding_box = box or ch.collision_box, collision_mask = ch.collision_mask,
    start = p.position, goal = goal, force = p.force, radius = radius or 0.5,
    pathfind_flags = {cache = false, low_priority = false, allow_paths_through_own_entities = false, prefer_straight_paths = true},
    can_open_gates = true, path_resolution_modifier = 0, entity_to_ignore = p.character,
  }
end

local function is_water(s, pos)
  local okw, w = pcall(function() return s.get_tile(pos.x, pos.y).collides_with("water_tile") end)
  return okw and w
end

-- Ground the character can't stand on (deep water; shallow water can be walked through).
local function unwalkable(s, pos)
  local okw, w = pcall(function()
    local t = s.get_tile(pos.x, pos.y)
    for layer in pairs(prototypes.entity["character"].collision_mask.layers) do
      if t.collides_with(layer) then return true end
    end
    return false
  end)
  return okw and w
end

-- A walker: plan, then follow the waypoints; returns nil while walking, true when there, or a reason.
-- When the spot is in the water it walks to the nearest land instead (W.note says so).
-- When the pathfinder finds no way it does what a person would: steps about a little (a
-- character pressed against a cliff), plans again with a wider goal, then heads for a point part
-- of the way there, off to one side or the other (round a forest or a line of cliffs), and plans
-- on from there.
local WIGGLE_TICKS = 30
local MAX_HOPS = 8

-- Points part of the way towards the goal, straight on first, then off to either side.
local function detour_points(s, from, goal)
  local dx, dy = goal.x - from.x, goal.y - from.y
  local D = math.sqrt(dx * dx + dy * dy)
  if D < 8 then return {} end
  local ux, uy = dx / D, dy / D
  local out = {}
  for _, step in pairs({math.min(D * 0.5, 120), math.min(D * 0.25, 50)}) do
    for _, off in pairs({0, 25, -25, 50, -50, 90, -90}) do
      local c = {x = from.x + ux * step - uy * off, y = from.y + uy * step + ux * off}
      if not unwalkable(s, c) then
        local q = s.find_non_colliding_position("character", c, 8, 0.5)
        if q and not unwalkable(s, q) then out[#out + 1] = q end
      end
    end
  end
  return out
end

-- Room round a spot: no tree, rock or building within `r` of it (a wider berth than the
-- character's own box: a spot where the keys can turn round).
local CHAR_LAYERS
local function roomy(s, pos, r)
  if not CHAR_LAYERS then
    CHAR_LAYERS = {}
    for layer in pairs(prototypes.entity["character"].collision_mask.layers) do CHAR_LAYERS[#CHAR_LAYERS + 1] = layer end
  end
  local okc, n = pcall(function()
    local k = 0
    for _, e in pairs(s.find_entities_filtered{area = {{pos.x - r, pos.y - r}, {pos.x + r, pos.y + r}}, collision_mask = CHAR_LAYERS}) do
      if e.valid and e.type ~= "character" and e.type ~= "resource" and not SKIP_TYPES[e.type] then k = k + 1 end
    end
    return k
  end)
  return okc and n == 0 and not unwalkable(s, pos)
end

-- The keys walk in eight directions only. Heading slantwise into a corner (a one-tile gap, the
-- turn of a narrow way) the character snags on it; a person then taps the straight key along the
-- wall, then the other one. So: when a slantwise step made no headway on the last tick, walk
-- straight along one of its two axes for a few ticks (the longer way first, then the other).
local function steer(W, pos, dx, dy)
  local want = walk_dir(dx, dy)
  local diag = math.abs(dx) > 0.05 and math.abs(dy) > 0.05
  local moved = W.prev_pos and dist(pos, W.prev_pos) or 1
  W.prev_pos = pos
  local sl = W.slide
  if sl and game.tick < sl.till then
    -- a straight key that makes no headway for a few ticks: the other one
    if moved < 0.01 then sl.still = sl.still + 1 else sl.still = 0 end
    if sl.still >= 4 then sl.dir, sl.alt, sl.still = sl.alt, sl.dir, 0 end
    return sl.dir
  end
  W.slide = nil
  if diag and W.prev_dir == want and moved < 0.01 then
    W.still = (W.still or 0) + 1
  else
    W.still = 0
  end
  W.prev_dir = want
  if W.still >= 3 then
    W.still = 0
    local ax = dx > 0 and defines.direction.east or defines.direction.west
    local ay = dy > 0 and defines.direction.south or defines.direction.north
    local first, other = ax, ay
    if math.abs(dy) > math.abs(dx) then first, other = ay, ax end
    W.slide = {dir = first, alt = other, till = game.tick + 24, still = 0}
    return first
  end
  return want
end

local MAX_BACKS = 4

-- Giving up: say what is in the way (the nearest tree, rock or building), and step back out of
-- the pocket so the next action doesn't start wedged in it.
local function blocked_here(p, pos)
  local near = {}
  for _, e in pairs(p.surface.find_entities_filtered{position = pos, radius = 1.5}) do
    if e.valid and e ~= p.character and not SKIP_TYPES[e.type] and e.type ~= "resource" and e.type ~= "item-entity" then
      near[#near + 1] = {e = e, d = dist(e.position, pos)}
    end
  end
  table.sort(near, function(a, b) return a.d < b.d end)
  local parts, minable = {}, false
  for i = 1, math.min(2, #near) do
    local e = near[i].e
    parts[#parts + 1] = string.format("the %s at %s", e.name, fmt(e.position))
    if e.type == "tree" or e.type == "simple-entity" then minable = true end
  end
  local what = #parts > 0 and (": " .. table.concat(parts, " and ") .. (#parts > 1 and " are" or " is") .. " in the way"
    .. (minable and " (mine it, or go round)" or "")) or ""
  return "something blocks your way at " .. fmt(pos) .. what
end

-- When the walk gives up with no room round you: what boxes you in, within 3 tiles, so you know
-- what to mine to get out (round 8 was caught between boilers and poles and read only "you can't
-- find a way there on foot", twice).
local function boxed_in(p)
  local pos = p.position
  local near = {}
  for _, e in pairs(p.surface.find_entities_filtered{position = pos, radius = 3}) do
    if e.valid and e ~= p.character and not SKIP_TYPES[e.type] and e.type ~= "resource" and e.type ~= "item-entity"
      and e.type ~= "entity-ghost" and e.type ~= "tile-ghost" then
      near[#near + 1] = {e = e, d = dist(e.position, pos)}
    end
  end
  if #near == 0 then return "" end
  table.sort(near, function(a, b) return a.d < b.d end)
  local parts = {}
  for i = 1, math.min(5, #near) do
    local e = near[i].e
    parts[#parts + 1] = string.format("the %s at %s", e.name, fmt(e.position))
  end
  return "; you are boxed in at " .. fmt(pos) .. " by " .. table.concat(parts, ", ")
    .. (#near > 5 and string.format(" (and %d more)", #near - 5) or "")
    .. ": mine one of them (or a neighbour of it) to get out"
end

local TRAIL = {} -- where the character has walked lately (every walk adds to it): the way back out

local function walker(goal, radius)
  local W = {goal = P(goal), radius = radius or 0.5, phase = "plan", tries = 0, level = 1, replans = 0, extra = 0,
    wiggles = 0, hops = 0, crumbs = TRAIL, backs = 0}
  local s = player().surface
  if unwalkable(s, W.goal) then
    local land = s.find_non_colliding_position("character", W.goal, 60, 0.5)
    if land then
      W.note = "you can't stand at " .. fmt(W.goal) .. " (water); you walked to the nearest ground you can stand on, " .. fmt(land)
      W.goal = land
      W.radius = math.min(W.radius, 1)
    end
  end
  local function stop(p) p.walking_state = {walking = false, direction = defines.direction.north} end
  local function replan()
    W.phase, W.tries, W.level, W.extra = "plan", 0, 1, 0
  end
  -- No path: the next thing to try, or a reason to give up.
  local back_out
  local function no_path(p)
    -- wedged in a pocket (no room round you): back out the way you came first
    if back_out and not roomy(s, p.position, 1.0) and back_out(p) then return nil end
    if W.wiggles < 2 then
      -- pressed against a cliff or between trees, the pathfinder sees no start: step about first
      W.wiggles = W.wiggles + 1
      -- away from the nearest cliff if there is one (the pathfinder sees a cliff as its whole
      -- box, so a character pressed against one has no start), else towards the goal
      local away = W.goal
      local cl = s.find_entities_filtered{position = p.position, radius = 6, type = "cliff"}
      local best, bd
      for _, c in pairs(cl) do local dd = dist(c.position, p.position) if not bd or dd < bd then best, bd = c, dd end end
      if best then away = {x = 2 * p.position.x - best.position.x, y = 2 * p.position.y - best.position.y} end
      local a = math.atan2(away.x - p.position.x, -(away.y - p.position.y)) / (2 * math.pi)
      local k0 = math.floor(a * 8 + 0.5) % 8
      W.wig = {order = {k0, k0 + 1, k0 - 1, k0 + 2, k0 - 2, k0 + 3, k0 - 3, k0 + 4}, k = 1, t0 = game.tick, origin = p.position}
      W.phase = "wiggle"
      return nil
    end
    if W.extra < 3 and dist(p.position, W.goal) > W.radius + 6 then W.extra = W.extra + 1.5; W.phase = "plan"; return nil end
    if W.hops < MAX_HOPS then
      W.cands = W.cands or detour_points(s, p.position, W.goal)
      W.ci = (W.ci or 0) + 1
      if W.cands[W.ci] then W.phase = "plan_via"; return nil end
    end
    local boxed = not roomy(s, p.position, 1.0) and boxed_in(p) or ""
    if W.hops > 0 then
      return "you can't find a way there on foot (you got to " .. fmt(p.position) .. ", " .. string.format("%.0f", dist(p.position, W.goal)) .. " tiles short)" .. boxed
    end
    return "you can't find a way there on foot" .. boxed
  end
  -- Stuck in a pocket (between trees or buildings the route squeezed into): go back the way you
  -- came, to the last spot with room round it, and plan again from there with a wider berth.
  back_out = function(p)
    if W.backs >= MAX_BACKS or #W.crumbs == 0 then return false end
    local pos = p.position
    local trail, target = {}, nil
    for i = #W.crumbs, 1, -1 do
      local c = W.crumbs[i]
      trail[#trail + 1] = c
      if dist(c, pos) >= 2 and roomy(s, c, 1.2) then target = c break end
      if #trail >= 40 then break end
    end
    if not target then
      if #trail == 0 then return false end
      target = trail[#trail] -- as far back as the trail goes
    end
    W.backs = W.backs + 1
    W.back = {trail = trail, k = 1, t0 = game.tick, last = pos, still = 0}
    W.phase = "back"
    return true
  end
  function W.step()
    local p = player()
    if not p.character then return "you have no body to walk with" end
    local pos = p.position
    if dist(pos, W.goal) <= W.radius then stop(p) return true end
    -- a time budget (v0.14.1, round 10: a walk round water "took 527 s" and pipes among trees ate a
    -- whole turn): five times the straight way at a run, and a minute more; then it stops and says so
    if not W.t0 then
      W.t0, W.d0 = game.tick, dist(pos, W.goal)
      W.budget = math.floor((W.d0 / 8.9 * 5 + 60) * 60)
    elseif game.tick - W.t0 > W.budget then
      stop(p)
      return string.format("after %d s of walking you are still %.0f tiles from %s (you started %.0f tiles away): the way round is long (water, trees or buildings); try a nearer spot, or another way",
        math.floor((game.tick - W.t0) / 60), dist(pos, W.goal), fmt(W.goal), W.d0)
    end
    if W.phase == "walk" or W.phase == "back" then
      local last = W.crumbs[#W.crumbs]
      if W.phase == "walk" and (not last or dist(last, pos) >= 0.7) then
        W.crumbs[#W.crumbs + 1] = {x = pos.x, y = pos.y}
        if #W.crumbs > 300 then table.remove(W.crumbs, 1) end
      end
    end
    if W.phase == "back" then
      local B = W.back
      local c = B.trail[B.k]
      while c and dist(pos, c) < 0.35 do B.k = B.k + 1; c = B.trail[B.k] end
      if not c or game.tick - B.t0 > 600 then
        -- back at a spot with room: forget the trail up to here, plan again with a wide berth
        stop(p)
        if W.final_msg then return W.final_msg .. "; you stepped back out to " .. fmt(pos) end
        for _ = 1, math.min(B.k - 1, #W.crumbs) do W.crumbs[#W.crumbs] = nil end
        W.phase, W.tries, W.extra, W.stuck = "plan", 0, 0, 0
        W.level = #PATH_BOXES
        W.replans = 0
        return nil
      end
      p.walking_state = {walking = true, direction = walk_dir(c.x - pos.x, c.y - pos.y)}
      if game.tick % 30 == 0 then
        if dist(pos, B.last) < 0.3 then B.still = B.still + 1 else B.still = 0 end
        B.last = pos
        if B.still >= 2 then B.k = #B.trail + 1 end -- can't go back further: plan from here
      end
      return nil
    end
    if W.phase == "wiggle" then
      local g = W.wig
      if game.tick - g.t0 < WIGGLE_TICKS then
        p.walking_state = {walking = true, direction = defines.direction[DIRS[(g.order[g.k] % 8) + 1]]}
        return nil
      end
      if dist(pos, g.origin) >= 1 then stop(p); replan(); return nil end
      g.k, g.t0, g.origin = g.k + 1, game.tick, pos
      if g.k > #g.order then stop(p); W.wiggles = 2; return no_path(p) end
      return nil
    end
    if W.phase == "plan" or W.phase == "plan_via" then
      W.via = W.phase == "plan_via" and W.cands[W.ci] or nil
      W.id = W.via and request_path(W.via, 3, PATH_BOXES[1]) or request_path(W.goal, W.radius + W.extra, PATH_BOXES[W.level])
      W.phase = "wait"
      W.asked = game.tick
      return nil
    end
    if W.phase == "wait" then
      local r = paths[W.id]
      if not r then
        if game.tick - W.asked > 600 then return "the way there is too long to see; walk part of the way first" end
        return nil
      end
      paths[W.id] = nil
      if not r.path then
        if W.via then return no_path(p) end
        if r.try_again_later and W.tries < 3 then W.tries = W.tries + 1; W.phase = "plan"; return nil end
        if W.level > 1 then W.level = 1; W.replans = W.replans + 1; W.phase = "plan"; return nil end
        return no_path(p)
      end
      W.path, W.i, W.phase = r.path, 1, "walk"
      W.last_pos, W.last_check = pos, game.tick
      W.stuck = 0
    end
    -- walk: aim at the next waypoint
    local path = W.path
    while W.i < #path and dist(pos, path[W.i].position) < 0.6 do W.i = W.i + 1 end
    local wp = path[W.i].position
    local d = dist(pos, wp)
    if W.i == #path and d < 0.25 then
      stop(p)
      if W.via then
        -- at the detour point: plan on to the goal from here
        W.hops, W.via, W.cands, W.ci = W.hops + 1, nil, nil, nil
        replan()
        return nil
      end
      if dist(pos, W.goal) <= W.radius + W.extra + 0.5 then return true end
      return "you stopped " .. string.format("%.0f", dist(pos, W.goal)) .. " tiles short of it"
    end
    p.walking_state = {walking = true, direction = steer(W, pos, wp.x - pos.x, wp.y - pos.y)}
    if game.tick - W.last_check >= 30 then
      if dist(pos, W.last_pos) < 0.5 then
        W.stuck = (W.stuck or 0) + 1
        if W.stuck >= 2 then
          -- stuck (trees, a corner): plan again from here, giving things a wider berth
          W.replans = W.replans + 1
          if not W.via and dist(pos, W.goal) <= W.radius + 2 then
            -- the last steps are blocked (a spot among trees): this is as close as you get
            stop(p)
            W.note = (W.note and (W.note .. "; ") or "") .. string.format("you got as close as you could: %.1f tiles from %s", dist(pos, W.goal), fmt(W.goal))
            return true
          end
          if W.replans >= 2 and back_out(p) then stop(p) return nil end
          if W.replans > 6 then
            stop(p)
            if W.wiggles < 2 then W.replans = 0; return no_path(p) end
            local msg = blocked_here(p, pos)
            if not W.final_msg then
              -- out of the pocket first, so the next action doesn't start wedged in it
              W.backs = math.min(W.backs, MAX_BACKS - 1)
              if back_out(p) then W.final_msg = msg; return nil end
            end
            return msg
          end
          W.level = math.min(#PATH_BOXES, W.level + 1)
          W.phase = W.via and "plan_via" or "plan"
          W.stuck = 0
        end
      else
        W.stuck = 0
      end
      W.last_pos, W.last_check = pos, game.tick
    end
    return nil
  end
  return W
end

---------------------------------------------------------------------------
-- What is at a spot
---------------------------------------------------------------------------

local function entity_at(pos, want_resource)
  local p = player()
  -- a radius search goes by each entity's centre: a big one (the 6 x 2 goods shed) was only
  -- found near its middle (round 7); what covers the spot is looked for too
  local list = p.surface.find_entities_filtered{position = pos, radius = 0.75}
  local function key(e) return e.name .. "@" .. e.position.x .. "," .. e.position.y end
  local seen = {}
  for _, e in pairs(list) do seen[key(e)] = true end
  for _, e in pairs(p.surface.find_entities_filtered{position = pos}) do
    if not seen[key(e)] then list[#list + 1] = e end
  end
  local best, bd
  for _, e in pairs(list) do
    if e.valid and not SKIP_TYPES[e.type] and (want_resource or e.type ~= "resource") then
      local d = dist(e.position, pos)
      -- prefer what covers the spot
      local bb = e.bounding_box
      if pos.x >= bb.left_top.x and pos.x <= bb.right_bottom.x and pos.y >= bb.left_top.y and pos.y <= bb.right_bottom.y then d = d - 10 end
      if e.type == "resource" then d = d + 20 end
      if not bd or d < bd then best, bd = e, d end
    end
  end
  return best
end

-- How far the player is from the nearest edge of an entity's selection box.
local function edge_dist(p, e)
  local b = e.selection_box or e.bounding_box
  local x = math.max(b.left_top.x, math.min(p.position.x, b.right_bottom.x))
  local y = math.max(b.left_top.y, math.min(p.position.y, b.right_bottom.y))
  return dist(p.position, {x = x, y = y})
end

-- Within reach to mine it by hand: ore by the resource reach, anything else as the game says.
local function can_mine_reach(p, e)
  -- the game measures ore reach from the character to the middle of the ore tile
  if e.type == "resource" then return dist(p.position, e.position) <= p.resource_reach_distance - 0.05 end
  return p.can_reach_entity(e)
end

local function nothing_there(pos)
  return "there is nothing at " .. fmt(pos)
end

-- Walk into reach of an entity (reach: "reach" or "resource"), then run `after`.
local function approach_then(e_or_pos, kind, after, build_r)
  local W
  local T_ = {}
  function T_.step()
    local p = player()
    local target = e_or_pos
    if type(target) == "table" and target.valid == false then return "it is gone" end
    local in_reach
    if kind == "resource" or kind == "mine" then
      in_reach = can_mine_reach(p, target)
    elseif kind == "build" then
      in_reach = dist(p.position, target) <= p.build_distance - 0.5
    else
      in_reach = p.can_reach_entity(target)
    end
    if not in_reach and p.vehicle then return "it is out of your reach, and you are riding the " .. p.vehicle.name .. ": get off first (\"leave\")" end
    if in_reach then
      p.walking_state = {walking = false, direction = defines.direction.north}
      T_.step = after.step
      if after.start then local r = after.start() if r ~= nil then return r end end
      return after.step()
    end
    if not W then
      local goal = target.position or target
      local r
      if kind == "resource" then r = ({math.max(0.5, p.resource_reach_distance - 1.2), 1, 0.6})[(T_.tries or 0) + 1] or 0.6
      elseif kind == "mine" then r = ({2, 1.2, 0.7})[(T_.tries or 0) + 1] or 0.7
      elseif kind == "build" then r = math.max(1.5, math.min(p.build_distance - 2, build_r or 4))
      else r = math.max(1.5, math.min(4, p.reach_distance - 2)) end
      W = walker(goal, r)
    end
    local r = W.step()
    if r == true then
      W = nil
      -- there, but still out of reach (a big building): one more go, closer
      local p2 = player()
      local still
      if kind == "resource" or kind == "mine" then still = not can_mine_reach(p2, target)
      elseif kind == "build" then still = dist(p2.position, target) > p2.build_distance - 0.5
      else still = not p2.can_reach_entity(target) end
      if still then
        T_.tries = (T_.tries or 0) + 1
        if T_.tries > 2 then return "it is out of reach: you can't get close enough to it" end
      end
      return nil
    end
    return r
  end
  return T_
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------
local ACT = {}

function ACT.walk(a)
  if not a.to then return nil, "walk needs \"to\": [x, y]" end
  local goal = P(a.to)
  local within = a.within or 0.5
  if player().vehicle then return nil, "you are riding the " .. player().vehicle.name .. ": get off first (\"leave\")" end
  -- Aboard a space platform (v0.14.3, review of round 11): the character waits in the hub and the
  -- keys only move the view. The pathfinder found no way and the walk drifted 50 tiles off into
  -- empty space even after the pod had landed; now the view goes straight there and says so.
  do
    local p = player()
    local here
    pcall(function() here = p.physical_surface end)
    if here and here.platform and p.controller_type ~= defines.controllers.character then
      local t0, from, best, still = game.tick, p.position, math.huge, 0
      local function halt() p.walking_state = {walking = false, direction = defines.direction.north} end
      return {step = function()
        local pos = p.position
        local d = dist(pos, goal)
        if d <= math.max(within, 1) or still > 30 or game.tick - t0 > 60 * 60 then
          halt()
          local over = ""
          pcall(function()
            if p.surface.get_tile(pos.x, pos.y).name == "empty-space" then over = " (over empty space: the platform's foundation is elsewhere)" end
          end)
          ok(string.format("aboard the platform your character waits in the hub: your view moved from %s to %s (%.0f s)%s",
            fmt(from), fmt(pos), (game.tick - t0) / 60, over))
          return true
        end
        if d < best - 0.05 then best, still = d, 0 else still = still + 1 end
        p.walking_state = {walking = true, direction = walk_dir(goal.x - pos.x, goal.y - pos.y)}
      end, on_cap = halt}
    end
  end
  local W = walker(goal, within)
  local t0, from = game.tick, player().position
  if dist(from, W.goal) <= W.radius then
    ok("you are already at " .. fmt(from))
    return {step = function() return true end}
  end
  return {step = function()
    local r = W.step()
    local here = player().position
    if r == true then
      if dist(here, from) < 0.3 then
        -- a step away or less: you are there already (never a failure)
        if dist(here, W.goal) <= math.max(W.radius, 0.5) + 1.5 then
          ok(string.format("you are already there: at %s, %.1f tiles from %s", fmt(here), dist(here, W.goal), fmt(W.goal)))
          return true
        end
        -- never "walked" when the character didn't move
        return string.format("you didn't move: you are still at %s, %.0f tiles from %s", fmt(here), dist(here, W.goal), fmt(W.goal))
      end
      ok(string.format("walked to %s (%.0f s)", fmt(here), (game.tick - t0) / 60))
      if W.note then warn(W.note) end
    elseif r ~= nil and dist(here, from) >= 0.3 then
      r = r .. string.format(" (you walked from %s to %s)", fmt(from), fmt(here))
    end
    return r
  end}
end

function ACT.wait(a)
  local secs = tonumber(a.seconds) or 1
  local untl = game.tick + math.floor(secs * 60)
  return {step = function()
    if game.tick >= untl then ok(string.format("waited %g s", secs)) return true end
  end}
end

function ACT.look() ok("you look around") return {step = function() return true end} end

function ACT.map(a)
  want_map = a.radius or 400
  ok("you open the map")
  return {step = function() return true end}
end

local function mine_products(e)
  local out = {}
  local ok_, props = pcall(function() return e.prototype.mineable_properties end)
  if ok_ and props and props.products then
    for _, pr in pairs(props.products) do if pr.type == "item" then out[#out + 1] = pr.name end end
  end
  return out
end

function ACT.mine(a)
  if not a.at then return nil, "mine needs \"at\": [x, y]" end
  local pos = P(a.at)
  local e = entity_at(pos, true)
  if not e then return nil, nothing_there(pos) end
  if not e.minable then return nil, "you can't mine the " .. e.name .. " at " .. fmt(e.position) end
  local is_res = e.type == "resource"
  -- what a box holds comes with it: if it can't all go into your inventory the game won't mine it
  -- (v0.14.1: round 10's chest of 373 coal with a full inventory hung a whole turn)
  if not is_res then
    local okc, contents = pcall(function()
      local out = {}
      for _, k in pairs({defines.inventory.chest, defines.inventory.cargo_wagon, defines.inventory.car_trunk}) do
        local i = e.get_inventory(k)
        if i then for _, it in pairs(i.get_contents()) do out[#out + 1] = it end end
      end
      return out
    end)
    if okc and #contents > 0 then
      local mine = inv()
      local short = {}
      for _, it in pairs(contents) do
        local fits = mine and mine.get_insertable_count({name = it.name, quality = it.quality}) or 0
        if fits < it.count then short[#short + 1] = (it.count - fits) .. " " .. it.name end
      end
      if #short > 0 then
        return nil, "your inventory can't hold what is in the " .. e.name .. " (no room for " .. table.concat(short, ", ")
          .. "): take some out first, or make room"
      end
    end
  end
  local secs = tonumber(a.seconds)
  local want = tonumber(a.count)
  if is_res and not secs and not want then secs = 10 end
  local name = e.name
  local products = mine_products(e)
  local before = {}
  for _, it in pairs(products) do before[it] = count(it) end
  local t0
  local idle = 0
  local function gained()
    local n, parts = 0, {}
    for _, it in pairs(products) do
      local d = count(it) - (before[it] or 0)
      if d > 0 then n = n + d; parts[#parts + 1] = d .. " " .. it end
    end
    return n, table.concat(parts, ", ")
  end
  local function finish(why)
    local p = player()
    p.mining_state = {mining = false}
    local n, what = gained()
    if n > 0 or not why then
      ok(string.format("mined %s: got %s (%.0f s)%s", name, n > 0 and what or "nothing", (game.tick - t0) / 60, why and (" — " .. why) or ""))
      return true
    end
    return why
  end
  local after = {}
  function after.start() t0 = game.tick end
  function after.step()
    local p = player()
    if not e.valid then return finish() end
    if secs and game.tick - t0 >= secs * 60 then return finish() end
    if want and gained() >= want then return finish() end
    for _, it in pairs(products) do
      if not p.can_insert{name = it, count = 1} then return finish("your inventory is full") end
    end
    if not can_mine_reach(p, e) then
      return finish("it is out of reach")
    end
    p.update_selected_entity(e.position)
    if p.selected ~= e then
      -- the cursor lands on something else at that spot (a building over the ore)
      pcall(function() p.selected = e end)
    end
    p.mining_state = {mining = true, position = e.position}
    -- a building that keeps starting and never comes up (v0.14.1): say so instead of using the turn
    if not is_res and gained() == 0 and game.tick - t0 > 30 * 60 then
      return finish("it doesn't come up after 30 s of mining")
    end
    if (p.character_mining_progress or 0) == 0 and gained() == 0 then
      idle = idle + 1
      if idle > 180 then
        log(string.format("TOC-BLIND mine idle: target %s at %s, selected %s, player %s, edge %.2f, can_reach %s",
          e.name, fmt(e.position), p.selected and p.selected.name or "nil", fmt(p.position), edge_dist(p, e), tostring(p.can_reach_entity(e))))
        return finish("nothing happens when you mine it")
      end
    else
      idle = 0
    end
    return nil
  end
  return approach_then(e, is_res and "resource" or "mine", after)
end

-- The crafting menu (E): open it, and the observation lists what you can make by hand.
function ACT.recipes()
  want_recipes = true
  ok("you open the crafting menu (E)")
  return {step = function() return true end}
end

local function known_recipes(p)
  local out = {}
  for name, r in pairs(p.force.recipes) do if r.enabled then out[name] = true end end
  return out
end

local function hand_categories(p)
  local cats = {}
  pcall(function() for c in pairs(p.character.prototype.crafting_categories) do cats[c] = true end end)
  return cats
end

local function by_hand(rec, cats)
  if rec.hidden then return false end
  local hid = false
  pcall(function() hid = rec.prototype.hidden_from_player_crafting end)
  if hid then return false end
  for _, c in pairs(rec.categories or {}) do
    if cats[type(c) == "string" and c or c.name] then return true end
  end
  return false
end

-- The machines that can make a recipe (the buildings whose crafting categories include one of
-- its own), as the recipe's tooltip lists them: only ones a player can build.
local machines_cache = {}
local function machines_for(rec)
  local key = rec.name
  if machines_cache[key] then return machines_cache[key] end
  local want = {}
  for _, c in pairs(rec.categories or {}) do want[type(c) == "string" and c or c.name] = true end
  local out = {}
  for _, t in pairs({"assembling-machine", "furnace", "rocket-silo"}) do
    for name, ep in pairs(prototypes.get_entity_filtered{{filter = "type", type = t}}) do
      local buildable = false
      pcall(function() buildable = #(ep.items_to_place_this or {}) > 0 and not ep.hidden end)
      if buildable then
        for c in pairs(ep.crafting_categories or {}) do
          if want[c] and c ~= "parameters" then out[#out + 1] = name; break end
        end
      end
    end
  end
  table.sort(out)
  machines_cache[key] = out
  return out
end

local crafted_watch = {}   -- crafts being waited for ("wait": true)
local queued_before, ahead_before
script.on_event(defines.events.on_player_crafted_item, function(e)
  for _, w in pairs(crafted_watch) do
    if e.recipe and e.recipe.name == w.recipe then w.done = w.done + 1 end
  end
end)

function ACT.craft(a)
  local p = player()
  local name = a.recipe
  local n = tonumber(a.count) or 1
  local rec = name and p.force.recipes[name]
  if not rec then return nil, "there is no recipe called \"" .. tostring(name) .. "\"" end
  if not rec.enabled then return nil, "you don't know how to make " .. name .. " yet" end
  local cats = {}
  pcall(function() for c in pairs(p.character.prototype.crafting_categories) do cats[c] = true end end)
  local hand, rcats = false, {}
  for _, c in pairs(rec.categories or {}) do
    local cn = type(c) == "string" and c or c.name
    rcats[#rcats + 1] = cn
    if cats[cn] then hand = true end
  end
  if not hand then
    local m = machines_for(rec)
    return nil, name .. " can't be made by hand: it is made in " .. (#m > 0 and table.concat(m, ", ") or ("a machine (" .. table.concat(rcats, ", ") .. ")"))
  end
  -- "front": true crafts these first (round 8: a chest and a pump waited behind 30 green packs).
  -- The game has no such button: like a player, the harness cancels what is queued (its
  -- ingredients come back), queues these, and queues the rest again in the same order. What was
  -- being crafted starts over; anything that can't be queued again (these used its ingredients)
  -- is said.
  local requeue
  if a.front then
    requeue = {}
    for _, c in pairs(p.crafting_queue or {}) do
      if not c.prerequisite then requeue[#requeue + 1] = {recipe = c.recipe, count = c.count} end
    end
    for _ = 1, 200 do
      local q = p.crafting_queue or {}
      local last
      for i = #q, 1, -1 do if not q[i].prerequisite then last = q[i] break end end
      if not last then break end
      if not pcall(p.cancel_crafting, {index = last.index, count = last.count}) then break end
    end
  end
  -- what is in the queue already (crafted first: the queue goes in order)
  queued_before, ahead_before = {}, 0
  for _, c in pairs(p.crafting_queue or {}) do
    queued_before[c.recipe] = (queued_before[c.recipe] or 0) + c.count
    ahead_before = ahead_before + c.count
  end
  local started = 0
  local okc, err = pcall(function() started = p.begin_crafting{count = n, recipe = name, silent = true} end)
  local requeue_note = ""
  if requeue then
    local lost = {}
    for _, c in ipairs(requeue) do
      local got = 0
      pcall(function() got = p.begin_crafting{count = c.count, recipe = c.recipe, silent = true} end)
      if got < c.count then lost[#lost + 1] = (c.count - got) .. " × " .. c.recipe end
    end
    if #requeue > 0 then
      requeue_note = "; put first: what was queued before goes after it" .. (#lost > 0 and
        (" (could not queue again, short of ingredients: " .. table.concat(lost, ", ") .. ")") or "")
    end
  end
  if not okc or started == 0 then
    local missing = {}
    for _, ing in pairs(rec.ingredients) do
      local have = ing.type == "item" and count(ing.name) or 0
      if have < ing.amount then missing[#missing + 1] = string.format("%s (have %d, need %d each)", ing.name, have, ing.amount) end
    end
    if #missing == 0 then return nil, "you can't craft " .. name .. ": you don't have what it takes (the game wouldn't start it)" end
    return nil, "you can't craft " .. name .. ": not enough " .. table.concat(missing, ", ")
  end
  local t0 = game.tick
  if not a.wait then
    ok(string.format("queued %d × %s%s%s", started, name, started < n and (" (only enough for " .. started .. ")") or "", requeue_note))
    return {step = function() return true end}
  end
  -- wait for these crafts only: the queue is crafted in order, so they are done once the crafts
  -- of this recipe that were queued before them, and they, have come out
  local W = {want = (queued_before[name] or 0) + started, ahead = ahead_before}
  crafted_watch[#crafted_watch + 1] = W
  W.recipe, W.done = name, 0
  return {step = function()
    if W.done >= W.want or p.crafting_queue_size == 0 then
      for i, w in pairs(crafted_watch) do if w == W then table.remove(crafted_watch, i) break end end
      ok(string.format("crafted %d × %s (%.0f s)%s%s%s", started, name, (game.tick - t0) / 60,
        started < n and (", only enough for " .. started) or "",
        W.ahead > 0 and string.format("; the %d crafts queued before them came first", W.ahead) or "", requeue_note))
      return true
    end
  end}
end

local DIR4 = {"north", "east", "south", "west"}
local describe -- entity_detail, defined further down
local wire_reach -- a pole's copper wire reach, defined with the observation
local rail_spots, spot_text, nearest_rail, travel_dir -- rails, defined with the trains
local beside_spots -- where a signal or stop fits for a way of travel, defined with the trains
-- A signal or a train stop and the way its trains travel (since 0.11.3, from its own direction,
-- not from where the nearest rail lies: docs/rail-geometry-2.1.md f). A stop faces the way its
-- trains go; a signal faces the trains coming at it, so they travel the other way.
local function travel_of(etype, dv)
  if etype == "train-stop" then return DIR_NAME[dv] end
  return DIR_NAME[(dv + 8) % 16]
end
-- the direction to build it with, for trains travelling `tv` (a defines.direction)
local function beside_dir(etype, tv)
  if etype == "train-stop" then return tv end
  return (tv + 8) % 16
end
-- the turns to try, the compass points first (the game also takes the in-between values of a
-- 16-point compass and rounds them: they are no different places)
local BESIDE_DIRS = {}
for _, step in ipairs({4, 2, 1}) do
  for v = 0, 15 do
    if v % step == 0 then
      local dup = false
      for _, w in ipairs(BESIDE_DIRS) do if w == v then dup = true end end
      if not dup then BESIDE_DIRS[#BESIDE_DIRS + 1] = v end
    end
  end
end
local inserter_hand_text, build_extra -- defined with the observation

-- Which side of `c` (north, east, south, west) the spot `q` is on.
local function side_of(c, q)
  local dx, dy = q.x - c.x, q.y - c.y
  if math.abs(dx) > math.abs(dy) then return dx > 0 and "east" or "west" end
  return dy > 0 and "south" or "north"
end

-- Where an offshore pump fits (as the game's ghost would show it): tile centres near `pos`,
-- with the direction the game takes (the side the water is on). Nearest first.
local function pump_spots(s, name, pos, radius, max)
  local out = {}
  local cx, cy = math.floor(pos.x), math.floor(pos.y)
  for x = cx - radius, cx + radius do
    for y = cy - radius, cy + radius do
      local c = {x = x + 0.5, y = y + 0.5}
      if not is_water(s, c) then
        for _, dn in pairs(DIR4) do
          if s.can_place_entity{name = name, position = c, direction = CARDINAL[dn], force = "player",
              build_check_type = defines.build_check_type.manual} then
            out[#out + 1] = {pos = c, dir = dn, d = dist(c, pos)}
          end
        end
      end
    end
  end
  table.sort(out, function(a, b) return a.d < b.d end)
  for i = #out, (max or 1) + 1, -1 do out[i] = nil end
  return out
end

local function footprint(name, pos, dir)
  local box = prototypes.entity[name].collision_box
  if dir == defines.direction.east or dir == defines.direction.west then
    return {{pos.x + box.left_top.y, pos.y + box.left_top.x}, {pos.x + box.right_bottom.y, pos.y + box.right_bottom.x}}
  end
  return {{pos.x + box.left_top.x, pos.y + box.left_top.y}, {pos.x + box.right_bottom.x, pos.y + box.right_bottom.y}}
end

local function in_area(area, q, pad)
  return q.x >= area[1][1] - pad and q.x <= area[2][1] + pad and q.y >= area[1][2] - pad and q.y <= area[2][2] + pad
end

-- A spot just outside a building's footprint where the character can stand (to step aside).
local function aside_spot(p, area)
  local s, pos = p.surface, p.position
  local cands = {}
  local mx, my = (area[1][1] + area[2][1]) / 2, (area[1][2] + area[2][2]) / 2
  local gap = 0.9
  for _, c in pairs({{area[1][1] - gap, pos.y}, {area[2][1] + gap, pos.y}, {pos.x, area[1][2] - gap}, {pos.x, area[2][2] + gap},
      {area[1][1] - gap, my}, {area[2][1] + gap, my}, {mx, area[1][2] - gap}, {mx, area[2][2] + gap}}) do
    cands[#cands + 1] = {x = c[1], y = c[2]}
  end
  table.sort(cands, function(a, b) return dist(a, pos) < dist(b, pos) end)
  for _, c in pairs(cands) do
    local q = s.find_non_colliding_position("character", c, 2, 0.25)
    if q and not in_area(area, q, 0.45) then return q end
  end
end

local function cant_place_reason(p, name, pos, dir)
  local s = p.surface
  local proto = prototypes.entity[name]
  local box = proto.collision_box
  local area = {{pos.x + box.left_top.x, pos.y + box.left_top.y}, {pos.x + box.right_bottom.x, pos.y + box.right_bottom.y}}
  if dir == defines.direction.east or dir == defines.direction.west then
    area = {{pos.x + box.left_top.y, pos.y + box.left_top.x}, {pos.x + box.right_bottom.y, pos.y + box.right_bottom.x}}
  end
  local water = s.count_tiles_filtered{area = area, collision_mask = "water_tile"}
  if water > 0 and proto.type ~= "offshore-pump" then return "water is in the way" end
  local in_way = {}
  for _, e in pairs(s.find_entities_filtered{area = area}) do
    if e.valid and e.type ~= "resource" and not SKIP_TYPES[e.type] and e ~= p.character then
      in_way[#in_way + 1] = e.name .. " at " .. fmt(e.position)
    elseif e.valid and e == p.character then
      in_way[#in_way + 1] = "you are standing there"
    end
  end
  if #in_way > 0 then return "something is in the way: " .. table.concat(in_way, ", ", 1, math.min(3, #in_way)) end
  if proto.type == "mining-drill" then
    if s.count_entities_filtered{area = area, type = "resource"} == 0 then return "there is no ore under it" end
  end
  if proto.type == "offshore-pump" then
    local spots = pump_spots(s, name, pos, 12, 1)
    local hint = spots[1] and string.format("; the nearest place it fits (where the game shows its ghost): %s, dir %s",
      fmt(spots[1].pos), spots[1].dir) or "; there is no shore it fits on near there"
    return "it must stand on a shore with \"dir\" pointing at the water" .. hint
  end
  return "the game won't let you place it there"
end

function ACT.build(a)
  local p = player()
  local item = a.item
  local ip = item and prototypes.item[item]
  if not ip then return nil, "there is no item called \"" .. tostring(item) .. "\"" end
  if count(item) < 1 then return nil, "you have no " .. item end
  local ent = ip.place_result
  if not ent then return nil, item .. " can't be built (it isn't a building)" end
  if not a.at then return nil, "build needs \"at\": [x, y]" end
  local pos = P(a.at)
  local etype = ent.type
  local BESIDE = etype == "rail-signal" or etype == "rail-chain-signal" or etype == "train-stop"
  local ON_RAILS = etype == "locomotive" or etype == "cargo-wagon" or etype == "fluid-wagon" or etype == "artillery-wagon"
  local RAIL = ip.type == "rail-planner"
  local dir = (RAIL or ON_RAILS or BESIDE) and DIR16[a.dir or "north"] or CARDINAL[a.dir or "north"]
  if not dir then
    return nil, (RAIL or ON_RAILS or BESIDE) and "dir must be a compass direction (north, northeast, east...)" or "dir must be north, east, south or west"
  end
  -- a curved rail piece (the rail planner lays them when you drag round a bend)
  if RAIL and a.piece and a.piece ~= "straight-rail" then
    local pp = prototypes.entity[a.piece]
    if not pp or not (pp.type == "curved-rail-a" or pp.type == "curved-rail-b" or pp.type == "half-diagonal-rail") then
      return nil, "\"piece\" is curved-rail-a, curved-rail-b or half-diagonal-rail (or leave it out for a straight rail)"
    end
    local cost = 0
    for _, it in pairs(pp.items_to_place_this or {}) do if it.name == item then cost = it.count end end
    if count(item) < cost then return nil, string.format("a %s takes %d %s; you have %d", a.piece, cost, item, count(item)) end
    return approach_then(pos, "build", {step = function()
      local s = p.surface
      if not s.can_place_entity{name = a.piece, position = pos, direction = dir, force = p.force, build_check_type = defines.build_check_type.manual} then
        local spots = rail_spots(p, a.piece, pos, 2, 3)
        local hints = {}
        for _, o in ipairs(spots) do hints[#hints + 1] = fmt(o.pos) .. " dir " .. o.dir end
        return "can't lay a " .. a.piece .. " at " .. fmt(pos) .. " dir " .. a.dir .. (#hints > 0 and ("; it fits at " .. table.concat(hints, ", ")) or "; it fits nowhere within 2 tiles")
      end
      local e = s.create_entity{name = a.piece, position = pos, direction = dir, force = p.force, player = p, raise_built = true}
      if not e then return "nothing was built" end
      inv().remove{name = item, count = cost}
      ok(string.format("laid a %s at %s facing %s (it used %d %s)", e.name, fmt(e.position), DIR_NAME[e.direction] or "?", cost, item))
      return true
    end}, 3)
  end
  -- "recipe" (v0.14.3, round 11: "dir" was lost on an assembling machine 2 built without one, which
  -- the game does not turn): the recipe chosen in its window right after building, then the turn
  local want_recipe
  if a.recipe then
    if not (etype == "assembling-machine") then return nil, "\"recipe\" is for an assembling machine or a chemical plant; the " .. ent.name .. " has none to choose" end
    local rec = p.force.recipes[a.recipe]
    if not rec then return nil, "there is no recipe called \"" .. tostring(a.recipe) .. "\"" end
    if not rec.enabled then return nil, "you don't know how to make " .. a.recipe .. " yet" end
    local cats = ent.crafting_categories or {}
    local okc = false
    for _, c in pairs(rec.categories or {}) do if cats[type(c) == "string" and c or c.name] then okc = true end end
    if not okc then
      local m = machines_for(rec)
      return nil, "the " .. ent.name .. " can't make " .. a.recipe .. (#m > 0 and (": it is made in " .. table.concat(m, ", ")) or "")
    end
    want_recipe = a.recipe
  end
  local area = footprint(ent.name, pos, dir)
  local half = math.max(area[2][1] - area[1][1], area[2][2] - area[1][2]) / 2
  local after = {}
  local aside_w, stepped
  function after.step()
    if aside_w then
      local r = aside_w.step()
      if r == nil then return nil end
      aside_w = nil
      if r ~= true then return "can't build " .. item .. " at " .. fmt(pos) .. ": you are standing there and can't step aside (" .. r .. ")" end
    end
    p.clear_cursor()
    local stack = inv().find_item_stack(item)
    if not stack then return "you have no " .. item end
    p.cursor_stack.transfer_stack(stack)
    local spec = {position = pos, direction = dir}
    local travel
    if BESIDE then
      -- "dir" is the way the trains it is for travel (right-hand running): a stop faces the way
      -- its trains go, a signal faces the trains coming at it. Since 0.11.3 the build asks the
      -- game for exactly that turn (round 9: the old way read the travel off the nearest rail's
      -- centre, which beside a junction or a parallel track was the wrong rail, and refused
      -- stops on the side they belong on).
      local want = a.dir
      if want then
        spec.direction = beside_dir(etype, DIR16[want])
        travel = want
        if not p.can_build_from_cursor(spec) then
          -- does it fit here for the other way of travel?
          local other
          for _, dv in ipairs(BESIDE_DIRS) do
            if dv ~= spec.direction and p.can_build_from_cursor{position = pos, direction = dv} then other = travel_of(etype, dv) break end
          end
          if other then
            local hints = beside_spots(p, ent.name, etype, pos, want, 6, 2)
            p.clear_cursor()
            return string.format("can't build %s at %s for trains travelling %s: there it is for trains travelling %s (signals and stops stand on the right-hand side of the way trains go)%s",
              item, fmt(pos), want, other, #hints > 0 and ("; for trains travelling " .. want .. " it fits at " .. table.concat(hints, ", ")) or "")
          end
        end
      else
        for _, dv in ipairs(BESIDE_DIRS) do
          if p.can_build_from_cursor{position = pos, direction = dv} then spec.direction = dv; travel = travel_of(etype, dv) break end
        end
      end
    end
    if not p.can_build_from_cursor(spec) then
      if not stepped and in_area(area, p.position, 0.3) then
        -- standing on the spot: step aside first, as a person would
        p.clear_cursor()
        stepped = true
        local q = aside_spot(p, area)
        if q then aside_w = walker(q, 0.2) return nil end
      end
      local why
      if dist(p.position, pos) > p.build_distance then why = "it is out of reach" end
      if not why and BESIDE then
        -- the real reason first (round 9 was told "it must stand beside a rail" with a curve of
        -- its own junction in the way), then where it fits for its way of travel
        local real = cant_place_reason(p, ent.name, pos, spec.direction)
        local hints
        if a.dir then
          hints = beside_spots(p, ent.name, etype, pos, a.dir, 6, 3)
        else
          hints = {}
          for _, o in ipairs(rail_spots(p, ent.name, pos, 4, 3)) do hints[#hints + 1] = spot_text(p, ent.name, o) end
        end
        local rail_txt = ""
        local r = nearest_rail(p.surface, pos, 6)
        if r then rail_txt = string.format(" (the nearest rail is the %s at %s, facing %s)", r.name, fmt(r.position), DIR_NAME[r.direction] or "?") end
        why = (real ~= "the game won't let you place it there" and real
            or (etype == "train-stop" and "a train stop must stand beside a straight rail, its centre 2 tiles from the rail's centre line, on the right-hand side of the way its trains go"
              or "a signal must stand beside a rail, 1.5 tiles from its centre line, on the right-hand side of the way its trains go")) .. rail_txt
          .. (#hints > 0 and ("; " .. (a.dir and ("for trains travelling " .. a.dir .. " ") or "") .. "it fits at " .. table.concat(hints, ", "))
            or "; there is no rail near there it fits beside" .. (a.dir and (" for trains travelling " .. a.dir) or ""))
      elseif not why and ON_RAILS then
        local hints = {}
        for _, o in ipairs(rail_spots(p, ent.name, pos, 3, 3)) do hints[#hints + 1] = spot_text(p, ent.name, o) end
        why = "it must stand on rails" .. (#hints > 0 and ("; it fits at " .. table.concat(hints, ", ")) or "; there is no rail near there it fits on")
      end
      why = why or cant_place_reason(p, ent.name, pos, dir)
      p.clear_cursor()
      return "can't build " .. item .. " at " .. fmt(pos) .. ": " .. why
    end
    last_built = nil
    p.build_from_cursor(spec)
    p.clear_cursor()
    local e = last_built
    if e and e.valid then
      local extra = ""
      if e.type == "inserter" then
        -- "dir" is the side it takes from, whatever the game's own idea of an inserter's direction
        -- (it has changed between versions): turn it until its hand picks up on that side
        local want = a.dir or "north"
        for _ = 1, 3 do
          local okp, side = pcall(function() return side_of(e.position, e.pickup_position) end)
          if not okp or side == want then break end
          e.rotate{by_player = p}
        end
        local okh, h = pcall(inserter_hand_text, e)
        if okh and h then extra = "; " .. h end
        ok(string.format("built %s at %s%s", e.name, fmt(e.position), extra))
        return true
      end
      if e.type == "assembling-machine" then
        if want_recipe then
          local okr, why = pcall(function() return e.set_recipe(want_recipe) end)
          if okr then extra = extra .. "; it makes " .. want_recipe .. " (chosen in its window)"
          else extra = extra .. "; it would not take the recipe " .. want_recipe .. " (" .. tostring(why) .. ")" end
        end
        -- the turn asked for: a machine with a recipe turns (one with no fluid in its recipe looks
        -- the same every way); one without a recipe doesn't, and the build says so
        if a.dir and e.direction ~= dir then
          for _ = 1, 3 do
            if e.direction == dir then break end
            if not e.rotate{by_player = p} then break end
          end
          if e.direction ~= dir then
            if want_recipe then
              extra = extra .. "; it doesn't turn with this recipe (no fluid goes in or out: it works the same every way), so it faces " .. (DIR_NAME[e.direction] or "?")
            else
              extra = extra .. "; it doesn't turn without a recipe, so it faces " .. (DIR_NAME[e.direction] or "?")
                .. " (build it with \"recipe\", or \"set-recipe\" and then \"rotate\")"
            end
          end
        end
      end
      local okx, x = pcall(build_extra, e)
      if okx and x then extra = extra .. "; " .. x end
      local facing = ""
      if e.supports_direction and e.type ~= "pipe" and e.type ~= "electric-pole" then facing = " facing " .. (DIR_NAME[e.direction] or "?") end
      if travel then facing = facing .. (e.type == "train-stop" and " (a stop for trains travelling " or " (it signals trains travelling ") .. travel .. ")" end
      if e.type == "train-stop" then facing = facing .. ", named \"" .. e.backer_name .. "\" (\"rename\" to change it)" end
      if ON_RAILS then
        pcall(function() facing = string.format(" facing %s, on the rails (train of %d)", compass(math.sin(e.orientation * 2 * math.pi), -math.cos(e.orientation * 2 * math.pi)), #e.train.carriages) end)
      end
      ok(string.format("built %s at %s%s%s", e.name, fmt(e.position), facing, extra))
      return true
    end
    return "you tried to build " .. item .. " at " .. fmt(pos) .. " but nothing was built"
  end
  return approach_then(pos, "build", after, half + 1.5)
end

script.on_event(defines.events.on_built_entity, function(e)
  if e.player_index == 1 then last_built = e.entity end
end)

local function target_entity(a, key)
  if not a[key] then return nil, "needs \"" .. key .. "\": [x, y]" end
  local pos = P(a[key])
  local e = entity_at(pos, false)
  if not e then return nil, nothing_there(pos) end
  return e
end

function ACT.rotate(a)
  local e, why = target_entity(a, "at")
  if not e then return nil, why end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.rotatable then return "the " .. e.name .. " doesn't turn" end
    local r = e.rotate{reverse = a.reverse and true or false, by_player = player()}
    if not r then return "the " .. e.name .. " doesn't turn" end
    ok(string.format("rotated %s; it now faces %s", e.name, DIR_NAME[e.direction] or "?"))
    return true
  end})
end

local SLOTS = {
  fuel = function(e) return e.get_fuel_inventory() end,
  input = function(e)
    for _, k in pairs({"furnace_source", "crafter_input", "assembling_machine_input", "lab_input", "chest", "rocket_silo_input"}) do
      local idx = defines.inventory[k]
      if idx then
        local okk, i = pcall(e.get_inventory, idx)
        if okk and i and i.name == k then return i end
      end
    end
  end,
  output = function(e) return e.get_output_inventory() end,
}

-- The slot an item would go into by hand, if the building takes that item at all: its name and
-- what it holds now. nil when the building doesn't take the item anywhere.
local function slot_for(e, item, given)
  local ip = prototypes.item[item]
  local function held(iv)
    local parts = {}
    for _, it in pairs(iv.get_contents()) do parts[#parts + 1] = it.count .. " " .. it.name end
    return table.concat(parts, ", ")
  end
  if given then return (given.name or "slot"):gsub("_", " "), held(given) end
  local fuel = e.get_fuel_inventory()
  if fuel and (ip.fuel_value or 0) > 0 then
    local okc, cats = pcall(function() return e.prototype.burner_prototype.fuel_categories end)
    local fits = not okc or not cats
    for _, c in pairs(ip.fuel_categories or {}) do if fits or cats[c] then fits = true end end
    if fits then return "fuel slot", held(fuel) end
  end
  local t = e.type
  if t == "container" or t == "logistic-container" then return "chest", held(e.get_inventory(defines.inventory.chest)) end
  if t == "lab" then
    for _, pk in pairs(e.prototype.lab_inputs or {}) do
      if pk == item then return "science pack slots", held(e.get_inventory(defines.inventory.lab_input)) end
    end
  end
  if t == "assembling-machine" or t == "furnace" then
    local r = e.get_recipe and e.get_recipe()
    local src = e.get_inventory(defines.inventory.crafter_input)
    if r then
      for _, i in pairs(r.ingredients) do if i.name == item then return "input slot", held(src) end end
    elseif t == "furnace" then
      for _, rp in pairs(prototypes.get_recipe_filtered{{filter = "has-ingredient-item", elem_filters = {{filter = "name", name = item}}}}) do
        for _, c in pairs(rp.categories or {}) do
          if e.prototype.crafting_categories[c] then return "input slot", held(src) end
        end
      end
    end
  end
end

function ACT.insert(a)
  local e, why = target_entity(a, "into")
  if not e then return nil, why end
  local item = a.item
  if not (item and prototypes.item[item]) then return nil, "there is no item called \"" .. tostring(item) .. "\"" end
  if count(item) < 1 then return nil, "you have no " .. item end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.operable then return "the " .. e.name .. " doesn't open" end
    local n = math.min(tonumber(a.count) or count(item), count(item))
    local target = e
    if a.slot then
      local f = SLOTS[a.slot]
      target = f and f(e)
      if not target then return "the " .. e.name .. " has no " .. tostring(a.slot) .. " slot" end
    end
    local got = 0
    pcall(function() got = target.insert{name = item, count = n} end)
    if got == 0 then
      -- the slot it would go in is full (or holds something else): a note, not a failure
      local okq, slot, held = pcall(slot_for, e, item, a.slot and target or nil)
      if not okq then slot = nil end
      if slot then
        -- a fuel slot holding another fuel is not full: it takes one kind at a time (round 8 read
        -- "its fuel slot is full" putting wood into a drill with 5 coal in it)
        local same = false
        for part in (held or ""):gmatch("[^,]+") do
          if part:match("^%s*%d+ (.+)$") == item then same = true end
        end
        if slot == "fuel slot" and held ~= "" and not same then
          warn(string.format("the %s at %s holds another fuel (%s): its fuel slot takes one kind at a time, so %s doesn't go in. Put in more of what it holds, or take that out first; you put nothing in",
            e.name, fmt(e.position), held, item))
          return true
        end
        warn(string.format("the %s at %s has no room for %s: its %s is full%s; you put nothing in", e.name, fmt(e.position),
          item, slot, held ~= "" and (" (it holds " .. held .. ")") or ""))
        return true
      end
      return "the " .. e.name .. " won't take " .. item
    end
    inv().remove{name = item, count = got}
    ok(string.format("put %d %s into %s at %s", got, item, e.name, fmt(e.position)))
    if got < n then warn(string.format("only %d of the %d fitted: the rest stay in your inventory", got, n)) end
    return true
  end})
end

local function inventories(e)
  local out = {}
  local okm, max = pcall(e.get_max_inventory_index)
  if not okm or not max then return out end
  for i = 1, max do
    local okk, iv = pcall(e.get_inventory, i)
    if okk and iv and iv.valid then out[#out + 1] = iv end
  end
  return out
end

function ACT.take(a)
  local e, why = target_entity(a, "from")
  if not e then return nil, why end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.operable then return "the " .. e.name .. " doesn't open" end
    local want = tonumber(a.count) or math.huge
    local got = {}
    local invs = inventories(e)
    if not a.item then
      local out = e.get_output_inventory()
      if out then invs = {out} end
    end
    local total = 0
    for _, iv in pairs(invs) do
      for _, it in pairs(iv.get_contents()) do
        if (not a.item or it.name == a.item) and total < want then
          local n = math.min(it.count, want - total)
          local moved = inv().insert{name = it.name, count = n, quality = it.quality}
          if moved > 0 then
            iv.remove{name = it.name, count = moved, quality = it.quality}
            got[it.name] = (got[it.name] or 0) + moved
            total = total + moved
          end
        end
      end
    end
    -- what was there to take (to tell an empty building from a full inventory)
    local there = 0
    for _, iv in pairs(invs) do
      for _, it in pairs(iv.get_contents()) do if not a.item or it.name == a.item then there = there + it.count end end
    end
    if total == 0 then
      if there > 0 then warn("your inventory is full: you took nothing out of the " .. e.name)
      elseif a.item then warn("there is no " .. a.item .. " in the " .. e.name .. "; you took nothing")
      else warn("there is nothing to take out of the " .. e.name) end
      return true
    end
    local parts = {}
    for k, v in pairs(got) do parts[#parts + 1] = v .. " " .. k end
    table.sort(parts)
    ok("took " .. table.concat(parts, ", ") .. " from " .. e.name)
    if there > 0 and total < math.min(want, total + there) then
      warn(string.format("your inventory is full: %d more stay in the %s", math.min(want - total, there), e.name))
    elseif a.count and total < want then warn(string.format("you wanted %d but there were only %d", want, total)) end
    return true
  end})
end

local function queue_names(f)
  local q = {}
  for _, x in pairs(f.research_queue or {}) do q[#q + 1] = x.name end
  return q
end

local function trigger_text(t)
  local trig = t.prototype.research_trigger
  if not trig then return nil end
  local what = ""
  pcall(function()
    local it = trig.item and (type(trig.item) == "string" and trig.item or trig.item.name)
    -- a mine-entity trigger names a list of entities in 2.1 ("entities"), not one: round 9 read
    -- "Oil processing: done by itself when you mine" and nothing after it
    local ent = trig.entity and id_name(trig.entity) or (trig.entities and trig.entities[1] and id_name(trig.entities[1]))
    local name = it or ent
    what = " " .. (trig.count and (trig.count .. " ") or "") .. (name and (name:gsub("-", " ") .. " (" .. name .. ")") or "")
  end)
  -- a Company key or patent (trigger "scripted"): the story gives it (round 7 read "it completes
  -- by itself when you scripted")
  if trig.type == "scripted" then
    return "the game gives it to you when the story gets there (a Company key comes back when the ruin that holds it"
      .. " wakes: its description says which)"
  end
  local verb = ({["craft-item"] = "make", ["mine-entity"] = "mine", ["build-entity"] = "build"})[trig.type] or trig.type:gsub("-", " ")
  return "it completes by itself when you " .. verb .. what
end

-- Choose research, as the research screen does: the technology goes at the end of the queue
-- ("front": true puts it first), and what it needs that isn't researched or queued yet goes in
-- before it. A technology already in the queue with "front" moves to the front.
function ACT.research(a)
  local f = player().force
  local t = a.tech and f.technologies[a.tech]
  if not t then return nil, "there is no technology called \"" .. tostring(a.tech) .. "\" ({\"do\": \"research-list\"} shows every technology you can research now with its name for \"tech\")" end
  if t.researched then return nil, a.tech .. " is already researched" end
  if not t.enabled then return nil, a.tech .. " can't be researched (it is locked)" end
  local trig = trigger_text(t)
  if trig then return nil, a.tech .. " isn't researched in labs: " .. trig end
  local q = queue_names(f)
  local queued = {}
  for _, n in pairs(q) do queued[n] = true end
  if queued[a.tech] and not a.front then
    warn(a.tech .. " is already in the research queue (\"front\": true moves it to the front): " .. table.concat(q, ", "))
    return {step = function() return true end}
  end
  -- what it needs first, in order (deepest first)
  local need, seen = {}, {}
  local function walk(tt)
    for n, pre in pairs(tt.prerequisites) do
      if not pre.researched and not seen[n] then
        seen[n] = true
        if not pre.enabled then error(a.tech .. " needs " .. n .. ", which is locked", 0) end
        local tr = trigger_text(pre)
        if tr then error(a.tech .. " needs " .. n .. " first, and " .. n .. " isn't researched in labs: " .. tr, 0) end
        walk(pre)
        need[#need + 1] = n
      end
    end
  end
  local okw, err = pcall(walk, t)
  if not okw then return nil, tostring(err) end
  local new
  if a.front then
    new = {}
    local put = {}
    for _, n in ipairs(need) do new[#new + 1] = n; put[n] = true end
    new[#new + 1] = a.tech; put[a.tech] = true
    for _, n in ipairs(q) do if not put[n] then new[#new + 1] = n end end
  else
    new = {}
    for _, n in ipairs(q) do new[#new + 1] = n end
    for _, n in ipairs(need) do if not queued[n] then new[#new + 1] = n end end
    new[#new + 1] = a.tech
  end
  local okq = pcall(function() f.research_queue = new end)
  local now = queue_names(f)
  local there = false
  for _, n in pairs(now) do if n == a.tech then there = true end end
  if not okq or not there then
    return nil, "the game didn't take " .. a.tech .. " into the research queue (the queue holds " .. #q .. " now)"
  end
  local added = {}
  for _, n in ipairs(need) do if not queued[n] then added[#added + 1] = n end end
  local pre = #added > 0 and (" with what it needs first: " .. table.concat(added, ", ")) or ""
  if #now <= 1 then ok("research chosen: " .. a.tech .. " (the labs work on it now)")
  else ok("research " .. (a.front and ("moved to the front" .. (#need > 0 and ", after what it needs first" or "")) or "queued") .. ": " .. a.tech .. pre .. " (the queue is now: " .. table.concat(now, ", ") .. "; the labs work on the first)") end
  return {step = function() return true end}
end

function ACT.open(a)
  local e, why = target_entity(a, "at")
  if not e then return nil, why end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if e.operable then player().opened = e end
    if e.operable and player().opened ~= e then
      -- a headless test player gets no entity windows: what opening it does in the mod still
      -- happens (the mod's own on_gui_opened handler, by its blind-play door)
      pcall(remote.call, "toc_blind_play", "opened", player().index, e)
    end
    if not e.operable or player().opened ~= e then
      -- nothing opens: you see its info box, as the mouse over it shows
      if final then local d = describe(e) d.tick = game.tick hovers[#hovers + 1] = d end
      warn("the " .. e.name .. " at " .. fmt(e.position) .. " has no window to open: you see its info box instead")
      return true
    end
    ok("opened " .. e.name .. " at " .. fmt(e.position))
    return true
  end})
end

local function rect_overlaps(b, area)
  return b.right_bottom.x >= area[1][1] and b.left_top.x <= area[2][1] and b.right_bottom.y >= area[1][2] and b.left_top.y <= area[2][2]
end

local function screen_area(p)
  local pos = p.position
  return {{pos.x - VIEW_W, pos.y - VIEW_H}, {pos.x + VIEW_W, pos.y + VIEW_H}}
end

function ACT.hover(a)
  if not a.at then return nil, "hover needs \"at\": [x, y]" end
  local pos = P(a.at)
  local p = player()
  -- the screen is the same rectangle "Around you" lists: what overlaps it can be pointed at
  local e = entity_at(pos, true)
  local area = screen_area(p)
  local on = e and rect_overlaps(e.selection_box or e.bounding_box, area)
    or (pos.x >= area[1][1] and pos.x <= area[2][1] and pos.y >= area[1][2] and pos.y <= area[2][2])
  if not on then
    return nil, string.format("that spot is off the screen (the screen is x %.1f to %.1f, y %.1f to %.1f)", area[1][1], area[2][1], area[1][2], area[2][2])
  end
  if not e then
    -- bare ground: no info box, nothing to stop for
    local t0 = game.tick
    return {step = function()
      if game.tick == t0 then return nil end
      warn("you hover over " .. fmt(pos) .. ": nothing there, no info box")
      return true
    end}
  end
  -- the mouse rests on it for a tick: the game selects it (on_selected_entity_changed) and the
  -- info box shows what it is then; every info box of the turn is reported, in order
  local t0 = game.tick
  p.update_selected_entity(e.position)
  return {step = function()
    if game.tick == t0 then return nil end
    if not e.valid then return "it is gone" end
    if final then
      local d = describe(e)
      d.tick = game.tick
      hovers[#hovers + 1] = d
    end
    ok("you hover over the " .. e.name .. " at " .. fmt(e.position))
    return true
  end}
end

local GUI_ROOTS = {"top", "left", "center", "screen", "relative", "goal"}

local function find_el(el, name)
  if not (el and el.valid and el.visible) then return nil end
  if el.name == name then return el end
  for _, c in pairs(el.children) do
    local f = find_el(c, name)
    if f then return f end
  end
end

-- The mod's windows that have a close button ("x") showing on the screen.
local function mod_close_buttons(p)
  local out = {}
  local function walk(el)
    if not (el and el.valid and el.visible) then return end
    if (el.type == "button" or el.type == "sprite-button") and el.name:match("_close$") and el.enabled then
      local okm, mod = pcall(el.get_mod)
      if okm and mod == "the-old-company" then out[#out + 1] = el end
    end
    for _, c in pairs(el.children) do walk(c) end
  end
  for _, root in pairs({"screen", "center", "left"}) do walk(p.gui[root]) end
  return out
end

-- Close: the open building's window, and the mod's windows on the screen (as their "x" would).
function ACT.close()
  local p = player()
  local closed = {}
  if p.opened ~= nil then p.opened = nil closed[#closed + 1] = "the open window" end
  for _, b in pairs(mod_close_buttons(p)) do
    if b.valid then
      local what = b.name:gsub("^toc_", ""):gsub("_close$", "")
      remote.call("toc_blind_play", "click", p.index, b, defines.mouse_button_type.left)
      closed[#closed + 1] = "the " .. what .. " window"
    end
  end
  if #closed == 0 then ok("nothing was open") else ok("closed " .. table.concat(closed, ", ")) end
  return {step = function() return true end}
end

-- Choose what an assembling machine (or a chemical plant, an oil refinery...) makes: its recipe
-- window, as a person picks a recipe there. "none" clears it. A furnace picks its own recipe from
-- what goes in. Items in it that the new recipe doesn't use come back to your inventory.
ACT["set-recipe"] = function(a)
  local e, why = target_entity(a, "at")
  if not e then return nil, why end
  local name = a.recipe
  if not name then return nil, "set-recipe needs \"recipe\": NAME (or \"none\")" end
  if e.type == "furnace" then return nil, "a " .. e.name .. " has no recipe to choose: it smelts whatever you put in it" end
  if e.type ~= "assembling-machine" then return nil, "the " .. e.name .. " has no recipe to choose" end
  local f = player().force
  local rec
  if name ~= "none" then
    rec = f.recipes[name]
    if not rec then return nil, "there is no recipe called \"" .. tostring(name) .. "\"" end
    if not rec.enabled then return nil, "you don't know how to make " .. name .. " yet" end
    local cats = e.prototype.crafting_categories or {}
    local okc = false
    for _, c in pairs(rec.categories or {}) do if cats[type(c) == "string" and c or c.name] then okc = true end end
    if not okc then
      local can = {}
      for c in pairs(cats) do if c ~= "parameters" then can[#can + 1] = c end end
      table.sort(can)
      local m = machines_for(rec)
      return nil, "the " .. e.name .. " can't make " .. name .. (#m > 0 and (": it is made in " .. table.concat(m, ", ")) or (" (it makes recipes of: " .. table.concat(can, ", ") .. ")"))
    end
  end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.operable then return "the " .. e.name .. " doesn't open" end
    if e.get_recipe and e.get_recipe() and e.get_recipe().name == name then ok("the " .. e.name .. " already makes " .. name) return true end
    if e.recipe_locked then return "the " .. e.name .. "'s recipe can't be changed" end
    local okr, back = pcall(function() return e.set_recipe(rec and name or nil) end)
    if not okr then return "the " .. e.name .. " won't make " .. name .. " (" .. tostring(back) .. ")" end
    -- what the old recipe left in it comes back to you (as when you change it in the window)
    local returned = {}
    for _, it in pairs(back or {}) do
      local nm_, n_ = it.name, it.count
      local put = n_ > 0 and inv().insert{name = nm_, count = n_, quality = it.quality} or 0
      if put < n_ then player().surface.spill_item_stack{position = player().position, stack = {name = nm_, count = n_ - put}} end
      returned[#returned + 1] = n_ .. " " .. nm_
    end
    ok(rec and string.format("the %s at %s now makes %s", e.name, fmt(e.position), name)
      or string.format("cleared the recipe of the %s at %s", e.name, fmt(e.position)))
    if #returned > 0 then warn("what was in it came back to you: " .. table.concat(returned, ", ")) end
    return true
  end})
end

function ACT.click(a)
  local p = player()
  local name = a.button
  if not name then return nil, "click needs \"button\": NAME" end
  local el
  for _, root in pairs(GUI_ROOTS) do
    el = el or find_el(p.gui[root], name)
  end
  if not el then return nil, "there is no button \"" .. name .. "\" on the screen" end
  if not el.enabled then return nil, "the button \"" .. name .. "\" is greyed out" end
  local mod = el.get_mod()
  if mod ~= "the-old-company" then return nil, "only The Old Company's own buttons can be clicked here" end
  local button = a.right and defines.mouse_button_type.right or defines.mouse_button_type.left
  remote.call("toc_blind_play", "click", p.index, el, button)
  ok("clicked " .. name .. (a.right and " (right button)" or ""))
  return {step = function() return true end}
end

---------------------------------------------------------------------------
-- Circuit wires, conditions and combinators: what their windows let a player set
---------------------------------------------------------------------------
-- A signal as the player names it: an item or fluid name ("coal"), a virtual signal
-- ("signal-A", or just "A"), or {"type": ..., "name": ...}.
local function signal_id(s)
  if type(s) == "table" and s.name then return {type = s.type or "item", name = s.name} end
  if type(s) ~= "string" then return nil end
  if prototypes.item[s] then return {type = "item", name = s} end
  if prototypes.fluid[s] then return {type = "fluid", name = s} end
  if prototypes.virtual_signal[s] then return {type = "virtual", name = s} end
  if prototypes.virtual_signal["signal-" .. s] then return {type = "virtual", name = "signal-" .. s} end
end

local COMPARATORS = {[">"] = ">", ["<"] = "<", ["="] = "=", ["=="] = "=", [">="] = "≥", ["≥"] = "≥",
  ["<="] = "≤", ["≤"] = "≤", ["!="] = "≠", ["~="] = "≠", ["≠"] = "≠"}

-- {"signal": "coal", "op": ">", "value": 100} (or "signal2": another signal instead of a value)
-- into the game's condition. Returns the condition, or nil and why.
local function make_condition(c)
  if type(c) ~= "table" then return nil, "a condition is {\"signal\": NAME, \"op\": \">\", \"value\": N} (or \"signal2\": NAME instead of value)" end
  local first = signal_id(c.signal)
  if not first then return nil, "there is no signal called \"" .. tostring(c.signal) .. "\" (an item, a fluid, or a virtual signal like signal-A)" end
  local op = COMPARATORS[c.op or ">"]
  if not op then return nil, "\"op\" is one of > < = >= <= !=" end
  local cond = {first_signal = first, comparator = op}
  if c.signal2 ~= nil then
    local second = signal_id(c.signal2)
    if not second then return nil, "there is no signal called \"" .. tostring(c.signal2) .. "\"" end
    cond.second_signal = second
  else
    cond.constant = math.floor(tonumber(c.value) or 0)
  end
  return cond
end

local COMBINATOR = {["decider-combinator"] = true, ["arithmetic-combinator"] = true, ["selector-combinator"] = true}
local WIRE_COLOURS = {red = true, green = true, copper = true}

-- The wire connector a player's wire of that colour goes to on this entity (a combinator has an
-- input side and an output side; a power switch two copper sides).
local function connector_for(e, colour, side)
  local W = defines.wire_connector_id
  if colour == "copper" then
    if e.type == "electric-pole" then return W.pole_copper end
    if e.type == "power-switch" then return side == "right" and W.power_switch_right_copper or W.power_switch_left_copper end
    return nil, "a copper cable joins electric poles (and power switches); the " .. e.name .. " takes none"
  end
  if COMBINATOR[e.type] then
    if side ~= "input" and side ~= "output" then
      return nil, "the " .. e.name .. " at " .. fmt(e.position) .. " has an input side and an output side: say which (\"from_side\" / \"to_side\": \"input\" or \"output\")"
    end
    if colour == "red" then return side == "input" and W.combinator_input_red or W.combinator_output_red end
    return side == "input" and W.combinator_input_green or W.combinator_output_green
  end
  return colour == "red" and W.circuit_red or W.circuit_green
end

local function wire_connector(e, id)
  local okc, c = pcall(e.get_wire_connector, id, true)
  if okc and c then return c end
end

local function circuit_unlocked(p)
  local t = p.force.technologies["circuit-network"]
  return not t or t.researched
end

local function max_circuit_reach(e)
  local r
  pcall(function() r = e.prototype.get_max_circuit_wire_distance() end)
  if not r then pcall(function() r = e.prototype.max_circuit_wire_distance end) end
  return r
end

-- Wire two things together as a player does with a wire in hand: click the first (in reach), walk
-- if needed, click the second (in reach). Red and green wires are free once the circuit network is
-- researched; a copper cable joins two poles and uses one copper cable from your inventory.
local function wire_action(a, connect)
  local p = player()
  local colour = a.color or a.colour or (connect and "red" or nil)
  if colour and not WIRE_COLOURS[colour] then return nil, "\"color\" is red, green or copper" end
  local e1, why = target_entity(a, "from")
  if not e1 then return nil, why end
  local e2, why2 = target_entity(a, "to")
  if not e2 then return nil, why2 end
  if e1 == e2 then return nil, "\"from\" and \"to\" are the same " .. e1.name end
  local colours = colour and {colour} or {"red", "green", "copper"}
  if connect and colour ~= "copper" and not circuit_unlocked(p) then
    return nil, "you have no red or green wire yet: they come with the circuit network (research)"
  end
  if connect and colour == "copper" and count("copper-cable") < 1 then return nil, "you have no copper-cable to wire with" end
  local function ids_for(col)
    local i1, w1 = connector_for(e1, col, a.from_side)
    local i2, w2 = connector_for(e2, col, a.to_side)
    return i1, i2, w1 or w2
  end
  if colour then
    local i1, i2, w = ids_for(colour)
    if not (i1 and i2) then return nil, w end
    if not wire_connector(e1, i1) then return nil, "the " .. e1.name .. " takes no " .. colour .. " wire" end
    if not wire_connector(e2, i2) then return nil, "the " .. e2.name .. " takes no " .. colour .. " wire" end
  end
  local second = {}
  function second.step()
    if not (e1.valid and e2.valid) then return "it is gone" end
    local done = {}
    for _, col in pairs(colours) do
      local i1, i2 = ids_for(col)
      local c1, c2 = i1 and wire_connector(e1, i1), i2 and wire_connector(e2, i2)
      if c1 and c2 then
        if connect then
          if c1.is_connected_to(c2) then
            warn(string.format("the %s at %s and the %s at %s are already joined by a %s wire", e1.name, fmt(e1.position), e2.name, fmt(e2.position), col))
            return true
          end
          local okc, r = pcall(c1.connect_to, c2, true, defines.wire_origin.player)
          if not okc or not r then
            local d = dist(e1.position, e2.position)
            local r1 = col == "copper" and wire_reach(e1) or max_circuit_reach(e1)
            local r2 = col == "copper" and wire_reach(e2) or max_circuit_reach(e2)
            local reach = (r1 and r2) and math.min(r1, r2) or (r1 or r2)
            if reach and d > reach then
              return string.format("the wire doesn't stretch that far: the two are %.1f tiles apart, and a %s wire between a %s and a %s reaches %g tiles (put a pole between them)",
                d, col, e1.name, e2.name, reach)
            end
            return "the game won't join them with a " .. col .. " wire"
          end
          if col == "copper" then inv().remove{name = "copper-cable", count = 1} end
          done[#done + 1] = col
        elseif c1.is_connected_to(c2) then
          pcall(c1.disconnect_from, c2, defines.wire_origin.player)
          if col == "copper" then
            local put = inv().insert{name = "copper-cable", count = 1}
            if put == 0 then p.surface.spill_item_stack{position = p.position, stack = {name = "copper-cable", count = 1}} end
          end
          done[#done + 1] = col
        end
      end
    end
    local what = string.format("the %s at %s%s and the %s at %s%s", e1.name, fmt(e1.position), a.from_side and (" (" .. a.from_side .. ")") or "",
      e2.name, fmt(e2.position), a.to_side and (" (" .. a.to_side .. ")") or "")
    if #done == 0 then
      if connect then return "nothing was wired" end
      warn("no wire joins " .. what .. "; nothing to cut")
      return true
    end
    ok((connect and "wired " or "cut the " .. table.concat(done, " and ") .. " wire between ") .. what
      .. (connect and (" with a " .. done[1] .. " wire" .. (done[1] == "copper" and " (it used 1 copper cable)" or "")) or ""))
    return true
  end
  -- click the first one (in reach), then the second one (in reach)
  return approach_then(e1, "reach", {step = function()
    local T2 = approach_then(e2, "reach", second)
    return {chain = T2}
  end})
end

-- approach_then returns a task; a step that returns {chain = task} hands over to that task.
local function chained(t)
  local cur = t
  return {step = function()
    local r = cur.step()
    if type(r) == "table" and r.chain then cur = r.chain; return nil end
    return r
  end}
end

ACT.wire = function(a) local t, why = wire_action(a, true) if not t then return nil, why end return chained(t) end
ACT.unwire = function(a) local t, why = wire_action(a, false) if not t then return nil, why end return chained(t) end

-- The entity's circuit wires (red/green), as its window would need to show circuit settings.
local function has_circuit_wire(e)
  for _, id in pairs({1, 2, 3, 4}) do
    local okc, c = pcall(e.get_wire_connector, id, false)
    if okc and c and c.connection_count and c.connection_count > 0 then
      local okw, real = pcall(function() return id <= 2 or COMBINATOR[e.type] end)
      if okw and real then return true end
    end
  end
  return false
end

local function cond_text(c)
  if not c or not c.first_signal then return "no condition" end
  local rhs = c.second_signal and tostring(c.second_signal.name) or tostring(c.constant or 0)
  return tostring(c.first_signal.name) .. " " .. (c.comparator or "<") .. " " .. rhs
end

-- Opens the window (in reach, it must open) then does `fn(e)`; fn returns true / a reason.
local function in_window(a, fn)
  local e, why = target_entity(a, "at")
  if not e then return nil, why end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.operable then return "the " .. e.name .. " doesn't open" end
    return fn(e)
  end})
end

ACT["set-condition"] = function(a)
  local cond, why = make_condition(a.condition)
  if a.condition ~= false and not cond then return nil, why end
  return in_window(a, function(e)
    local okb, cb = pcall(e.get_or_create_control_behavior)
    if not okb or not cb then return "the " .. e.name .. "'s window has no circuit condition" end
    local has = pcall(function() return cb.circuit_condition end)
    if not has then return "the " .. e.name .. "'s window has no circuit condition" end
    if not has_circuit_wire(e) then
      return "the " .. e.name .. "'s window shows no circuit settings until a red or green wire is connected to it (\"wire\")"
    end
    if a.condition == false then
      pcall(function() cb.circuit_enable_disable = false end)
      ok("the " .. e.name .. " at " .. fmt(e.position) .. " no longer reads a condition")
      return true
    end
    pcall(function() cb.circuit_enable_disable = true end)
    local okc, err = pcall(function() cb.circuit_condition = cond end)
    if not okc then return "the " .. e.name .. " won't take that condition (" .. tostring(err) .. ")" end
    local now
    pcall(function() now = cb.circuit_condition end)
    local verb = ({lamp = "lights up", inserter = "works", ["transport-belt"] = "moves", pump = "pumps", ["offshore-pump"] = "pumps",
      ["train-stop"] = "is open to trains", ["rail-signal"] = "shows red", ["rail-chain-signal"] = "shows red", ["mining-drill"] = "mines",
      ["power-switch"] = "is on"})[e.type] or "works"
    ok(string.format("the %s at %s now %s only when %s", e.name, fmt(e.position), verb, cond_text(now or cond)))
    return true
  end)
end

-- A constant combinator's signals: {"signals": [{"signal": "coal", "count": 50}, ...]}; "on": false switches it off.
ACT["set-signals"] = function(a)
  local list = {}
  for i, s in pairs(a.signals or {}) do
    local id = signal_id(s.signal)
    if not id then return nil, "there is no signal called \"" .. tostring(s.signal) .. "\"" end
    list[#list + 1] = {id = id, n = math.floor(tonumber(s.count) or 1)}
  end
  if not a.signals and a.on == nil then return nil, "set-signals needs \"signals\": [{\"signal\": NAME, \"count\": N}, ...] (or \"on\": true/false)" end
  return in_window(a, function(e)
    if e.type ~= "constant-combinator" then return "the " .. e.name .. " is not a constant combinator: it has no signals to set" end
    local cb = e.get_or_create_control_behavior()
    if a.on ~= nil then cb.enabled = a.on and true or false end
    if a.signals then
      for i = cb.sections_count, 2, -1 do pcall(cb.remove_section, i) end
      local sec = cb.get_section(1) or cb.add_section()
      for k = 1, math.max(#list, sec.filters_count or 0) do pcall(sec.clear_slot, k) end
      for k, s in ipairs(list) do
        local v = {type = s.id.type, name = s.id.name, quality = "normal"}
        local okv = pcall(sec.set_slot, k, {value = v, min = s.n})
        if not okv then
          v.quality = nil
          okv = pcall(sec.set_slot, k, {value = v, min = s.n})
        end
        if not okv then return "the " .. e.name .. " won't hold " .. s.id.name end
      end
    end
    local parts = {}
    for _, s in ipairs(list) do parts[#parts + 1] = s.n .. " " .. s.id.name end
    ok(string.format("the %s at %s now sends %s%s", e.name, fmt(e.position), #parts > 0 and table.concat(parts, ", ") or "nothing",
      cb.enabled and "" or " (it is switched off)"))
    return true
  end)
end

local ARITH_OPS = {["*"] = "*", ["/"] = "/", ["+"] = "+", ["-"] = "-", ["%"] = "%", ["^"] = "^", ["<<"] = "<<", [">>"] = ">>",
  AND = "AND", OR = "OR", XOR = "XOR", ["and"] = "AND", ["or"] = "OR", ["xor"] = "XOR"}

-- A decider combinator: {"conditions": [{"signal","op","value"|"signal2", "and": true}], "outputs": [{"signal", "copy_count": true | "value": N}]}
-- An arithmetic combinator: {"left": SIGNAL or N, "op": "*", "right": SIGNAL or N, "output": SIGNAL}
ACT["set-combinator"] = function(a)
  return in_window(a, function(e)
    local cb = e.get_or_create_control_behavior()
    if e.type == "decider-combinator" then
      local conds, outs = {}, {}
      for i, c in ipairs(a.conditions or (a.condition and {a.condition}) or {}) do
        local cond, why = make_condition(c)
        if not cond then return why end
        cond.compare_type = (i > 1 and c["and"]) and "and" or "or"
        conds[#conds + 1] = cond
      end
      if #conds == 0 then return "a decider combinator needs \"conditions\": [{\"signal\": NAME, \"op\": \">\", \"value\": N}]" end
      for _, o in ipairs(a.outputs or (a.output and {a.output}) or {}) do
        local id = signal_id(type(o) == "table" and o.signal or o)
        if not id then return "there is no signal called \"" .. tostring(type(o) == "table" and o.signal or o) .. "\"" end
        local copy = type(o) == "table" and o.copy_count and true or false
        outs[#outs + 1] = {signal = id, copy_count_from_input = copy, constant = (type(o) == "table" and tonumber(o.value)) or 1}
      end
      if #outs == 0 then return "a decider combinator needs \"outputs\": [{\"signal\": NAME, \"value\": 1}] (or \"copy_count\": true)" end
      local okp, err = pcall(function() cb.parameters = {conditions = conds, outputs = outs} end)
      if not okp then return "the decider combinator won't take that (" .. tostring(err) .. ")" end
      local cs, os_ = {}, {}
      for i, c in ipairs(conds) do cs[#cs + 1] = (i > 1 and (c.compare_type .. " ") or "") .. cond_text(c) end
      for _, o in ipairs(outs) do os_[#os_ + 1] = tostring(o.signal.name) .. (o.copy_count_from_input and " (its count on the input)" or (" = " .. o.constant)) end
      ok(string.format("the decider combinator at %s now outputs %s when %s", fmt(e.position), table.concat(os_, ", "), table.concat(cs, " ")))
      return true
    elseif e.type == "arithmetic-combinator" then
      local op = ARITH_OPS[a.op or "*"]
      if not op then return "\"op\" is one of * / + - % ^ << >> AND OR XOR" end
      local P_ = {operation = op}
      for _, side in pairs({{"left", "first"}, {"right", "second"}}) do
        local v = a[side[1]]
        if type(v) == "number" then P_[side[2] .. "_constant"] = math.floor(v)
        else
          local id = signal_id(v)
          if not id then return "\"" .. side[1] .. "\" is a signal or a number" end
          P_[side[2] .. "_signal"] = id
        end
      end
      local out = signal_id(a.output)
      if not out then return "\"output\" is the signal it outputs" end
      P_.output_signal = out
      local okp, err = pcall(function() cb.parameters = P_ end)
      if not okp then return "the arithmetic combinator won't take that (" .. tostring(err) .. ")" end
      ok(string.format("the arithmetic combinator at %s now outputs %s = %s %s %s", fmt(e.position), out.name,
        tostring(type(a.left) == "number" and a.left or (P_.first_signal and P_.first_signal.name)), op,
        tostring(type(a.right) == "number" and a.right or (P_.second_signal and P_.second_signal.name))))
      return true
    end
    return "the " .. e.name .. " is not a decider or arithmetic combinator (constant combinator: \"set-signals\")"
  end)
end

---------------------------------------------------------------------------
-- Trains
---------------------------------------------------------------------------
local ROLLING = {locomotive = true, ["cargo-wagon"] = true, ["fluid-wagon"] = true, ["artillery-wagon"] = true}
local RAILS = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail", "legacy-straight-rail", "legacy-curved-rail"}
-- The direction a rail runs along, as a unit vector (straight rails only).
local function rail_axis(r)
  if r.type ~= "straight-rail" then return nil end
  local d = r.direction
  local D = defines.direction
  if d == D.north or d == D.south then return {x = 0, y = 1} end
  if d == D.east or d == D.west then return {x = 1, y = 0} end
  if d == D.northeast or d == D.southwest then return {x = 0.7071, y = -0.7071} end
  if d == D.southeast or d == D.northwest then return {x = 0.7071, y = 0.7071} end
end

-- Signals and stops stand on the right-hand side of the way trains go: which way is that, for
-- something at `pos` beside the rail `r`? (a compass name, or nil beside a curve)
travel_dir = function(r, pos)
  local ax = rail_axis(r)
  if not ax then return nil end
  local s = {x = pos.x - r.position.x, y = pos.y - r.position.y}
  for _, t in pairs({ax, {x = -ax.x, y = -ax.y}}) do
    -- the right-hand side of travel t (y grows to the south): (-t.y, t.x)
    if s.x * (-t.y) + s.y * t.x > 0 then return compass(t.x, t.y) end
  end
end

nearest_rail = function(s, pos, r)
  local best, bd
  for _, x in pairs(s.find_entities_filtered{position = pos, radius = r or 3, type = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail"}}) do
    local d = dist(x.position, pos)
    if not bd or d < bd then best, bd = x, d end
  end
  return best
end

-- Where something that sits on or beside the rails fits near `pos` (as the game's ghost snaps
-- it): nearest first, with its direction.
rail_spots = function(p, name, pos, radius, max)
  local s = p.surface
  local out, seen = {}, {}
  for dx = -radius, radius, 0.5 do
    for dy = -radius, radius, 0.5 do
      local c = {x = pos.x + dx, y = pos.y + dy}
      for _, dv in ipairs(BESIDE_DIRS) do
        if s.can_place_entity{name = name, position = c, direction = dv, force = p.force, build_check_type = defines.build_check_type.manual} then
          local k = string.format("%.1f,%.1f", c.x, c.y)
          if not seen[k] then seen[k] = true; out[#out + 1] = {pos = c, dir = DIR_NAME[dv], d = dist(c, pos)} end
        end
      end
    end
  end
  table.sort(out, function(x, y) return x.d < y.d end)
  local res = {}
  for _, o in ipairs(out) do
    if #res >= (max or 3) then break end
    local dup = false
    for _, q in pairs(res) do if dist(q.pos, o.pos) < 0.6 then dup = true end end
    if not dup then res[#res + 1] = o end
  end
  return res
end

spot_text = function(p, name, o)
  local t = string.format("%s dir %s", fmt(o.pos), o.dir)
  if name == "rail-signal" or name == "rail-chain-signal" or name == "train-stop" then
    local tv = travel_of(prototypes.entity[name].type, DIR16[o.dir])
    if tv then t = t .. (name == "train-stop" and " (trains travelling " or " (for trains travelling ") .. tv .. ")" end
  end
  return t
end

-- Where a signal or a stop fits near `pos` for trains travelling `want` (a compass name): spots
-- on its grid (a stop's centre on whole tiles, a signal's on half tiles), nearest first, as text.
beside_spots = function(p, name, etype, pos, want, radius, max)
  local s = p.surface
  local dv = DIR16[want]
  if not dv then return {} end
  local bd = beside_dir(etype, dv)
  local half = etype ~= "train-stop"
  local out = {}
  local bx, by = math.floor(pos.x), math.floor(pos.y)
  -- the game takes a spot half a tile or so off and moves it: offer the one it moves it to, as
  -- far from the rail's centre line as it stands (a stop 2 tiles, a signal 1.5)
  local off = half and 1.5 or 2
  local function canonical(c)
    local r = nearest_rail(s, c, 3)
    if not r or r.type ~= "straight-rail" then return true end
    local D_ = defines.direction
    if r.direction == D_.north or r.direction == D_.south then return math.abs(math.abs(c.x - r.position.x) - off) < 0.01 end
    if r.direction == D_.east or r.direction == D_.west then return math.abs(math.abs(c.y - r.position.y) - off) < 0.01 end
    return true
  end
  for dx = -radius, radius do
    for dy = -radius, radius do
      local c = {x = bx + dx + (half and 0.5 or 0), y = by + dy + (half and 0.5 or 0)}
      if canonical(c) and s.can_place_entity{name = name, position = c, direction = bd, force = p.force, build_check_type = defines.build_check_type.manual} then
        out[#out + 1] = {pos = c, d = dist(c, pos)}
      end
    end
  end
  table.sort(out, function(x, y) return x.d < y.d end)
  local res, kept = {}, {}
  for _, o in ipairs(out) do
    if #res >= (max or 3) then break end
    local dup = false
    for _, q in ipairs(kept) do if dist(q, o.pos) < 1.5 then dup = true end end
    if not dup then kept[#kept + 1] = o.pos; res[#res + 1] = fmt(o.pos) .. " dir " .. want end
  end
  return res
end

local TRAIN_STATE = {}
for k, v in pairs(defines.train_state) do TRAIN_STATE[v] = k end

local function train_of(a)
  local e, why = target_entity(a, "at")
  if not e then return nil, why end
  if e.type == "space-platform-hub" then
    -- v0.14.1 (round 10): a platform has no manual or automatic mode; say what it has
    local paused = false
    pcall(function() paused = e.surface.platform.paused end)
    return nil, "a space platform has no automatic mode: it flies its hub's schedule (\"schedule\" with planets)"
      .. (paused and "; this one is paused, and the game says why in its goals" or "")
      .. "; to go down to the planet it orbits yourself, \"land\""
  end
  if not ROLLING[e.type] then return nil, "the " .. e.name .. " at " .. fmt(e.position) .. " is not a locomotive or a wagon" end
  return e
end

local WAIT = {time = true, inactivity = true, full = true, empty = true, item_count = true, fluid_count = true, circuit = true,
  passenger_present = true, passenger_not_present = true, robots_inactive = true, fuel_item_count_all = true}

-- {"stops": [{"station": "A", "wait": [{"type": "full"}, {"type": "time", "seconds": 30, "and": true}]}]}
ACT.schedule = function(a)
  local recs = {}
  for i, st in ipairs(a.stops or {}) do
    if type(st) == "string" then st = {station = st} end
    if not st.station then return nil, "each stop is {\"station\": NAME, \"wait\": [...]}" end
    local conds = {}
    for k, w in ipairs(st.wait or {}) do
      if not WAIT[w.type or ""] then return nil, "a wait condition's type is time, inactivity, full, empty, item_count, fluid_count, circuit, passenger_present or passenger_not_present" end
      local c = {type = w.type, compare_type = (k > 1 and w["and"]) and "and" or "or"}
      if w.type == "time" or w.type == "inactivity" then c.ticks = math.floor((tonumber(w.seconds) or 5) * 60) end
      if w.type == "item_count" or w.type == "fluid_count" or w.type == "circuit" then
        local cond, why = make_condition(w)
        if not cond then return nil, why end
        c.condition = cond
      end
      conds[#conds + 1] = c
    end
    recs[#recs + 1] = {station = st.station, wait_conditions = conds}
  end
  if #recs == 0 then return nil, "schedule needs \"stops\": [{\"station\": NAME, \"wait\": [{\"type\": \"full\"}]}]" end
  -- a space platform's hub (v0.13.1): its window's schedule, planets for stations
  local hub = target_entity(a, "at")
  if hub and hub.valid and hub.type == "space-platform-hub" then
    return approach_then(hub, "reach", {step = function()
      local plat = hub.valid and hub.surface.platform
      if not plat then return "it is gone" end
      local names, bad = {}, {}
      for _, r in ipairs(recs) do
        names[#names + 1] = r.station
        if not prototypes.space_location[r.station] then bad[#bad + 1] = r.station end
      end
      if #bad > 0 then return "the hub's schedule lists planets and space locations; there is none called " .. table.concat(bad, ", ") end
      local oks, err = pcall(function() plat.schedule = {current = 1, records = recs} end)
      if not oks then return "the hub won't take that schedule (" .. tostring(err) .. ")" end
      ok("the platform's schedule is now: " .. table.concat(names, " → ") .. (plat.paused and " (the platform is paused)" or ""))
      return true
    end})
  end
  local e, why = train_of(a)
  if not e then return nil, why end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.operable then return "the " .. e.name .. " doesn't open" end
    local tr = e.train
    local oks, err = pcall(function() tr.schedule = {current = 1, records = recs} end)
    if not oks then
      oks, err = pcall(function()
        local sc = tr.get_schedule()
        sc.clear_records()
        for _, r in ipairs(recs) do sc.add_record(r) end
      end)
    end
    if not oks then return "the train won't take that schedule (" .. tostring(err) .. ")" end
    local names = {}
    for _, r in ipairs(recs) do names[#names + 1] = r.station end
    ok("the train's schedule is now: " .. table.concat(names, " → ") .. (tr.manual_mode and " (it is in manual mode: \"auto\" sets it going)" or ""))
    local missing = {}
    for _, r in ipairs(recs) do
      local okf, found = pcall(function() return #game.train_manager.get_train_stops{surface = e.surface, station_name = r.station} > 0 end)
      if okf and not found then missing[#missing + 1] = r.station end
    end
    if #missing > 0 then warn("there is no train stop called " .. table.concat(missing, ", ") .. " (yet): the train will find no path to it") end
    return true
  end})
end

local function set_mode(a, manual)
  local e, why = train_of(a)
  if not e then return nil, why end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.operable then return "the " .. e.name .. " doesn't open" end
    local tr = e.train
    if not manual and #tr.locomotives.front_movers + #tr.locomotives.back_movers == 0 then return "this train has no locomotive" end
    tr.manual_mode = manual
    ok(manual and "the train is in manual mode now" or "the train runs on its schedule now (automatic)")
    return true
  end})
end
ACT.auto = function(a) return set_mode(a, false) end
ACT.manual = function(a) return set_mode(a, true) end

-- Get on: walk up to it and press Enter (the game's enter-vehicle distance).
ACT.ride = function(a)
  local e, why = target_entity(a, "at")
  if not e then return nil, why end
  if e.type ~= "rocket-silo" and not (ROLLING[e.type] or e.type == "car" or e.type == "spider-vehicle") then
    -- the rocket and its shadow stand over the silo: the silo under them is what you get in
    local silo = e.surface.find_entities_filtered{type = "rocket-silo", position = P(a.at), radius = 5, limit = 1}[1]
    if silo then e = silo end
  end
  if e.type == "rocket-silo" then
    -- Enter by a silo with its rocket ready, then Launch in the silo's window to the one space
    -- platform of the force (v0.13.0: Upcast Station). The engine's own launch with the character
    -- in it (LuaEntity.launch_rocket), as the window's button does; nothing of the mod's.
    return approach_then(e, "reach", {step = function()
      local p = player()
      if not e.valid then return "it is gone" end
      if e.rocket_silo_status ~= defines.rocket_silo_status.rocket_ready then return "the rocket isn't ready" end
      local dest
      for _, plat in pairs(p.force.platforms) do
        if plat.valid and plat.hub and plat.hub.valid then dest = {type = defines.cargo_destination.station, station = plat.hub} end
      end
      if not dest then return "the silo's window offers nowhere to send it" end
      local okl, went = pcall(e.launch_rocket, dest, p.character)
      if not (okl and went) then return "the rocket did not go up" end
      ok("you got in the rocket at " .. fmt(e.position) .. " and pressed Launch in the silo's window")
      return true
    end})
  end
  if not (ROLLING[e.type] or e.type == "car" or e.type == "spider-vehicle") then return nil, "the " .. e.name .. " is not something you can ride" end
  return approach_then(e, "reach", {step = function()
    local p = player()
    if not e.valid then return "it is gone" end
    local okd = pcall(function() if e.get_driver() == nil then e.set_driver(p.character) else e.set_passenger(p.character) end end)
    if not okd or not p.vehicle then return "you can't get on the " .. e.name end
    ok("you got on the " .. e.name .. " at " .. fmt(e.position))
    return true
  end})
end

ACT.leave = function()
  local p = player()
  if not p.vehicle then ok("you are not riding anything") return {step = function() return true end} end
  local v = p.vehicle
  p.driving = false
  if p.vehicle then return nil, "you can't get off here" end
  ok("you got off the " .. v.name .. "; you are at " .. fmt(p.position))
  return {step = function() return true end}
end

-- Down from a space platform to the planet it orbits (v0.14.1, round 10 was stuck aboard Upcast):
-- the game's own "Drop to a planet" in the remote view's list of surfaces (LuaPlayer.land_on_planet).
-- The character rides a cargo pod down; the action waits until it stands on the ground. Back up is
-- the game's own way too: a rocket ("ride" by a silo with its rocket ready).
ACT.land = function()
  local p = player()
  local here = p.surface
  pcall(function() here = p.physical_surface end)
  local plat = here and here.platform
  if not plat then return nil, "you are not aboard a space platform" end
  local at
  pcall(function() at = plat.space_location and plat.space_location.name end)
  if not at then return nil, "the platform is not in orbit over a planet (it is travelling): Drop to a planet waits for an orbit" end
  local okl, went = pcall(p.land_on_planet)
  if not okl or went == false then
    return nil, "Drop to a planet isn't offered now" .. (okl and "" or (": " .. tostring(went)))
  end
  local t0 = game.tick
  ok("you pressed Drop to a planet (remote view, surfaces list): a pod takes you down to " .. at)
  return {step = function()
    local q = player()
    local s2 = q.surface
    pcall(function() s2 = q.physical_surface end)
    -- on the ground: out of the pod (while it comes down the character is already on the planet)
    local inpod = false
    pcall(function() inpod = q.cargo_pod ~= nil and q.cargo_pod.valid end)
    if q.character and s2 and not s2.platform and not inpod then
      ok(string.format("you landed on %s at %s (%d s)", s2.name, fmt(q.position), math.floor((game.tick - t0) / 60)))
      return true
    end
    if game.tick - t0 > 120 * 60 then return "the pod hasn't landed after 2 minutes" end
  end}
end

-- Drive what you sit in as the driver (a train in manual mode): W/S and A/D held for some seconds.
ACT.drive = function(a)
  local p = player()
  local v = p.vehicle
  if not v then return nil, "you are not in a vehicle (\"ride\" first)" end
  local okd, drv = pcall(v.get_driver)
  if not okd or not drv or (drv ~= p.character and drv ~= p) then return nil, "you are a passenger: only the driver drives" end
  if v.train and not v.train.manual_mode then return nil, "the train is running on its schedule: \"manual\" first" end
  local secs = tonumber(a.seconds) or 5
  local acc = a.dir == "reverse" and defines.riding.acceleration.reversing or (a.dir == "brake" and defines.riding.acceleration.braking or defines.riding.acceleration.accelerating)
  local turn = a.turn == "left" and defines.riding.direction.left or (a.turn == "right" and defines.riding.direction.right or defines.riding.direction.straight)
  local untl = game.tick + math.floor(secs * 60)
  local from = v.position
  return {step = function()
    if not (v.valid and p.vehicle == v) then return "you are no longer in it" end
    if game.tick >= untl then
      p.riding_state = {acceleration = defines.riding.acceleration.nothing, direction = defines.riding.direction.straight}
      local facing = ""
      pcall(function() facing = compass(math.sin(v.orientation * 2 * math.pi), -math.cos(v.orientation * 2 * math.pi)) end)
      ok(string.format("drove %g s %s: the %s went from %s to %s, now at %.0f km/h (\"forward\" is the way the %s you sit in faces, now %s; \"reverse\" is backwards from it)",
        secs, a.dir == "reverse" and "in reverse" or (a.dir == "brake" and "braking" or "forward"), v.name, fmt(from), fmt(v.position),
        math.abs(v.speed) * 216, v.name, facing))
      return true
    end
    p.riding_state = {acceleration = acc, direction = turn}
  end}
end


-- A train stop's name, as its window's title edits it.
ACT.rename = function(a)
  if type(a.name) ~= "string" or a.name == "" then return nil, "rename needs \"name\": TEXT" end
  return in_window(a, function(e)
    if e.type ~= "train-stop" then return "the " .. e.name .. " has no name to change" end
    local old = e.backer_name
    e.backer_name = a.name
    ok(string.format("the train stop at %s is now called \"%s\" (it was \"%s\")", fmt(e.position), e.backer_name, old))
    return true
  end)
end

-- The rail planner, as the game's own: drag from one spot to another and it lays the track,
-- straight where it can and round bends (curved and half-diagonal pieces) where it must, out of the
-- rail in your inventory. The route is planned first (and refused, with the reason, if there is
-- none); then you walk along it laying each piece within your reach, and mine the trees and rocks
-- in its way, all in real time.
--
-- The pieces' shapes come from the game itself: each piece in each direction is laid once on a
-- scratch surface and its two rail ends read back (where each is, and which way it points). A
-- piece joins a rail end when one of its own ends is at the same spot pointing the other way.
local RAIL_PIECES = {"straight-rail", "half-diagonal-rail", "curved-rail-a", "curved-rail-b"}
local rail_lib       -- by the direction of the end a piece joins with: {piece, end offset, other end, ...}
local function rail_geometry()
  if rail_lib then return rail_lib end
  local s = game.create_surface("toc-blind-rail-shapes", {width = 64, height = 64})
  s.request_to_generate_chunks({0, 0}, 1)
  s.force_generate_chunk_requests()
  local tiles = {}
  for x = -12, 11 do for y = -12, 11 do tiles[#tiles + 1] = {name = "landfill", position = {x, y}} end end
  s.set_tiles(tiles)
  for _, e in pairs(s.find_entities_filtered{area = {{-12, -12}, {12, 12}}}) do e.destroy() end
  rail_lib = {}
  local seen = {}
  for _, name in ipairs(RAIL_PIECES) do
    local cost = 1
    for _, it in pairs(prototypes.entity[name].items_to_place_this or {}) do if it.name == "rail" then cost = it.count end end
    for d = 0, 15 do
      for _, o in ipairs({{0, 0}, {1, 0}, {0, 1}, {1, 1}}) do
        local e = s.create_entity{name = name, position = o, direction = d, force = "neutral"}
        if e then
          local px, py = e.position.x, e.position.y
          local key = name .. ":" .. e.direction .. ":" .. (px % 2) .. ":" .. (py % 2)
          if not seen[key] then
            seen[key] = true
            local ends = {}
            for _, rd in pairs({defines.rail_direction.front, defines.rail_direction.back}) do
              local loc = e.get_rail_end(rd).location
              ends[#ends + 1] = {x = loc.position.x - px, y = loc.position.y - py, dir = loc.direction}
            end
            -- what it covers: its collision box, turned as the piece lies, as a plain rectangle
            local bb = e.bounding_box
            local cx, cy = (bb.left_top.x + bb.right_bottom.x) / 2, (bb.left_top.y + bb.right_bottom.y) / 2
            local hx, hy = (bb.right_bottom.x - bb.left_top.x) / 2, (bb.right_bottom.y - bb.left_top.y) / 2
            local th = (bb.orientation or 0) * 2 * math.pi
            local ex_ = math.abs(hx * math.cos(th)) + math.abs(hy * math.sin(th))
            local ey_ = math.abs(hx * math.sin(th)) + math.abs(hy * math.cos(th))
            local box = {cx - ex_ - px, cy - ey_ - py, cx + ex_ - px, cy + ey_ - py}
            local len = dist({x = ends[1].x, y = ends[1].y}, {x = ends[2].x, y = ends[2].y})
            for k = 1, 2 do
              local mine_, other = ends[k], ends[3 - k]
              local want = (mine_.dir + 8) % 16 -- the direction of the rail end it joins
              rail_lib[want] = rail_lib[want] or {}
              table.insert(rail_lib[want], {name = name, dir = e.direction, mx = px % 2, my = py % 2, ex = mine_.x, ey = mine_.y,
                ox = other.x, oy = other.y, odir = other.dir, cost = cost, len = len, box = box})
            end
          end
          e.destroy()
        end
      end
    end
  end
  game.delete_surface(s)
  return rail_lib
end

-- A small binary heap (the route search's open list).
local function heap_push(h, f, v)
  local i = #h + 1
  h[i] = {f, v}
  while i > 1 do
    local j = math.floor(i / 2)
    if h[j][1] <= h[i][1] then break end
    h[i], h[j] = h[j], h[i]
    i = j
  end
end
local function heap_pop(h)
  local top = h[1]
  if not top then return nil end
  local last = table.remove(h)
  if #h > 0 then
    h[1] = last
    local i = 1
    while true do
      local l, r, m = 2 * i, 2 * i + 1, i
      if h[l] and h[l][1] < h[m][1] then m = l end
      if h[r] and h[r][1] < h[m][1] then m = r end
      if m == i then break end
      h[i], h[m] = h[m], h[i]
      i = m
    end
  end
  return top[2]
end

-- The free rail ends near a spot: ends of rails already there with nothing joined beyond them.
local function free_rail_ends(s, pos, radius)
  local out = {}
  for _, r in pairs(s.find_entities_filtered{position = pos, radius = radius, type = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail"}}) do
    for _, rd in pairs({defines.rail_direction.front, defines.rail_direction.back}) do
      pcall(function()
        local re = r.get_rail_end(rd)
        local c = re.make_copy()
        if not c.move_natural() then
          local loc = re.location
          out[#out + 1] = {x = loc.position.x, y = loc.position.y, dir = loc.direction, d = dist(loc.position, pos)}
        end
      end)
    end
  end
  table.sort(out, function(x, y) return x.d < y.d end)
  return out
end

-- Every rail end of the rails near a spot, joined beyond or not: where a switch can branch off
-- the middle of a track (since 0.11.3; round 9 started the planner by a track's middle and it
-- laid a second track beside it, saying nothing).
local function rail_ends_near(s, pos, radius)
  local out = {}
  for _, r in pairs(s.find_entities_filtered{position = pos, radius = radius, type = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail"}}) do
    for _, rd in pairs({defines.rail_direction.front, defines.rail_direction.back}) do
      pcall(function()
        local loc = r.get_rail_end(rd).location
        out[#out + 1] = {x = loc.position.x, y = loc.position.y, dir = loc.direction, d = dist(loc.position, pos)}
      end)
    end
  end
  table.sort(out, function(x, y) return x.d < y.d end)
  return out
end

-- The rail nearest a spot, not one of `skip` (unit numbers): for the planner's "did not join".
local function nearest_rail_but(s, pos, radius, skip)
  local best, bd
  for _, r in pairs(s.find_entities_filtered{position = pos, radius = radius, type = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail"}}) do
    if not skip[r.unit_number] then
      local d = dist(r.position, pos)
      if not bd or d < bd then best, bd = r, d end
    end
  end
  return best
end

-- Is the rail end of `e` at `at` joined to a rail other than the ones in `skip`?
local function end_joined(e, at, skip)
  local yes = false
  pcall(function()
    for _, rd in pairs({defines.rail_direction.front, defines.rail_direction.back}) do
      local re = e.get_rail_end(rd)
      if dist(re.location.position, at) < 0.6 then
        for _, cd in pairs(defines.rail_connection_direction) do
          if cd ~= defines.rail_connection_direction.none then
            local c = re.make_copy()
            if c.move_forward(cd) and c.rail and c.rail.valid and not skip[c.rail.unit_number] then yes = true end
          end
        end
      end
    end
  end)
  return yes
end

local OBSTACLE = {tree = true, ["simple-entity"] = true}
local RAIL_TYPE = {["straight-rail"] = true, ["curved-rail-a"] = true, ["curved-rail-b"] = true, ["half-diagonal-rail"] = true}

-- Can a piece go there? true (free), "there" (that very piece is already laid), a list of trees
-- and rocks to mine first, or nil (water, a cliff, a building, a rail that doesn't fit...).
local function piece_fits(p, c, pos)
  local s = p.surface
  if s.can_place_entity{name = c.name, position = pos, direction = c.dir, force = p.force, build_check_type = defines.build_check_type.manual} then
    return true
  end
  local area = {{pos.x + c.box[1], pos.y + c.box[2]}, {pos.x + c.box[3], pos.y + c.box[4]}}
  for _, e in pairs(s.find_entities_filtered{position = pos, radius = 0.1, name = c.name}) do
    if e.direction == c.dir and e.position.x == pos.x and e.position.y == pos.y then return "there" end
  end
  if s.count_tiles_filtered{area = area, collision_mask = "water_tile"} > 0 then return nil end
  local clear = {}
  for _, e in pairs(s.find_entities_filtered{area = area}) do
    if e.valid and e ~= p.character and not SKIP_TYPES[e.type] and e.type ~= "resource" and e.type ~= "item-entity"
      and not RAIL_TYPE[e.type] then
      if not (OBSTACLE[e.type] and e.minable) then return nil end
      clear[#clear + 1] = e
    end
  end
  if #clear > 0 then return clear end
  return nil
end

-- Plan the route: A* over rail ends (where the track has got to, and which way it points).
-- Returns the pieces in order, or nil and why.
local function plan_rail(p, from, to, from_radius, no_mid)
  local lib = rail_geometry()
  local s = p.surface
  local starts = {}
  local ends = free_rail_ends(s, from, from_radius or 4)
  local mid_from, mid_to = false, false
  if #ends > 1 then
    -- by several free ends (the two ends of one short piece, say): carry on the nearest
    local keep = {}
    for _, e in ipairs(ends) do if e.d <= ends[1].d + 0.01 then keep[#keep + 1] = e end end
    ends = keep
  end
  if not from_radius and not no_mid then
    -- "from" on (or right by) the middle of a track, nearer it than any free end: branch off it
    -- with a switch, from one of its rail ends near there, whichever suits the route (since
    -- 0.11.3)
    local mids = rail_ends_near(s, from, 3)
    if mids[1] and (not ends[1] or mids[1].d + 1.5 < ends[1].d) then
      ends = {}
      for _, e in ipairs(mids) do if e.d <= mids[1].d + 4 then ends[#ends + 1] = e end end
      mid_from = true
    end
  end
  if #ends > 0 then
    for _, e in ipairs(ends) do starts[#starts + 1] = {x = e.x, y = e.y, dir = e.dir} end
  end
  -- the end it should meet, when "to" is by the free end of a rail already laid
  local meet = free_rail_ends(s, to, 4)
  if #meet == 0 and not no_mid then
    -- "to" on (or right by) the middle of a track: join it with a switch, exactly on the line
    -- (round 9's 90-degree turn ended 2 tiles beside the line it was meant to join)
    meet = rail_ends_near(s, to, 3)
    mid_to = #meet > 0
  end
  local meet_key = {}
  for _, e in ipairs(meet) do meet_key[e.x .. "," .. e.y .. "," .. ((e.dir + 8) % 16)] = true end
  if #meet == 0 then meet_key = nil end
  local function goal(st)
    if meet_key then return meet_key[st.x .. "," .. st.y .. "," .. st.dir] end
    return dist(st, to) <= 2.1
  end
  local open, best, came = {}, {}, {}
  -- the cost of a route is the rail it takes (and a little for its length, and for trees to mine);
  -- at best a rail covers 2.83 tiles (a diagonal straight rail). A little greedy (W): a long route
  -- is found fast, at the price of a rail or two more now and then.
  local W = 1.5
  local function h(st) return dist(st, to) / 2.83 end
  local function step_cost(c) return c.cost + 0.05 * c.len end
  local function key(st) return st.x .. "," .. st.y .. "," .. st.dir end
  if #starts == 0 then
    -- nothing to carry on from: the first piece is a straight rail at "from", whichever way suits
    local function odd(v) return 2 * math.floor(v / 2) + 1 end
    local function even(v) return 2 * math.floor(v / 2 + 0.5) end
    for _, c0 in pairs(lib) do
      for _, c in pairs(c0) do
        if c.name == "straight-rail" then
          local diag = c.dir % 4 == 2
          local pos = diag and {x = even(from.x), y = even(from.y)} or {x = odd(from.x), y = odd(from.y)}
          if pos.x % 2 == c.mx and pos.y % 2 == c.my then
            local fit = piece_fits(p, c, pos)
            if fit then
              local st = {x = pos.x + c.ox, y = pos.y + c.oy, dir = c.odir}
              local piece = {c = c, pos = pos, fit = fit}
              local k = key(st)
              local g = step_cost(c) + (type(fit) == "table" and 2 * #fit or 0)
              if not best[k] or g < best[k] then
                best[k] = g
                came[k] = {piece = piece}
                heap_push(open, g + W * h(st), {st = st, g = g, k = k})
              end
            end
          end
        end
      end
    end
    if #open == 0 then
      local at = {{from.x - 1.5, from.y - 1.5}, {from.x + 1.5, from.y + 1.5}}
      local what = "something is in the way there"
      if s.count_tiles_filtered{area = at, collision_mask = "water_tile"} > 0 then what = "there is water there" else
        local l = {}
        for _, e in pairs(s.find_entities_filtered{area = at}) do
          if e.valid and e ~= p.character and not SKIP_TYPES[e.type] and e.type ~= "resource" and #l < 3 then l[#l + 1] = e.name .. " at " .. fmt(e.position) end
        end
        if #l > 0 then what = "in the way: " .. table.concat(l, ", ") end
      end
      return nil, "a rail can't be laid at " .. fmt(from) .. " (" .. what .. ")"
    end
  else
    for _, st in ipairs(starts) do
      local k = key(st)
      best[k] = 0
      heap_push(open, W * h(st), {st = st, g = 0, k = k})
    end
  end
  local span = dist(from, to)
  local margin = math.max(60, span * 0.5)
  local x1, x2 = math.min(from.x, to.x) - margin, math.max(from.x, to.x) + margin
  local y1, y2 = math.min(from.y, to.y) - margin, math.max(from.y, to.y) + margin
  local expanded, closest, cd, ck, since = 0, nil, nil, nil, 0
  local LIMIT, STALL = 60000, 12000
  local function path_to(k)
    local pieces = {}
    while k and came[k] do
      table.insert(pieces, 1, came[k].piece)
      k = came[k].prev
    end
    return pieces
  end
  while true do
    local n = heap_pop(open)
    if not n then break end
    if n.g <= (best[n.k] or math.huge) then
      local st = n.st
      local d = dist(st, to)
      if not cd or d < cd - 0.01 then closest, cd, ck, since = st, d, n.k, 0 else since = since + 1 end
      if goal(st) then return path_to(n.k), nil, {carried = #starts > 0 and n.g >= 0 and starts, joined = meet_key ~= nil, mid_from = mid_from, mid_to = mid_to} end
      -- as near as it gets (the spot itself is in water, say): the in-game planner stops there too
      if since > STALL and cd <= 10 and not meet_key then break end
      expanded = expanded + 1
      if expanded > LIMIT then break end
      for _, c in pairs(lib[st.dir] or {}) do
        local pos = {x = st.x - c.ex, y = st.y - c.ey}
        if pos.x % 2 == c.mx and pos.y % 2 == c.my then
          local nx = {x = pos.x + c.ox, y = pos.y + c.oy, dir = c.odir}
          if nx.x >= x1 and nx.x <= x2 and nx.y >= y1 and nx.y <= y2 then
            local nk = key(nx)
            local g = n.g + step_cost(c)
            if not best[nk] or g < best[nk] then
              local fit = piece_fits(p, c, pos)
              if fit then
                if fit == "there" then g = g - c.cost elseif type(fit) == "table" then g = g + 2 * #fit end
                if not best[nk] or g < best[nk] then
                  best[nk] = g
                  came[nk] = {piece = {c = c, pos = pos, fit = fit}, prev = n.k}
                  heap_push(open, g + W * h(nx), {st = nx, g = g, k = nk})
                end
              end
            end
          end
        end
      end
    end
  end
  if ck and cd <= 10 and not meet_key and came[ck] then
    local pieces = path_to(ck)
    return pieces, string.format("the nearest the track gets to %s is %s, %.0f tiles away", fmt(to), fmt(closest), cd),
      {carried = #starts > 0 and starts}
  end
  if (mid_from or mid_to) and not no_mid then
    -- no way to branch off or join the track in the middle: plan it as before, and say so after
    local pieces2, why2, how2 = plan_rail(p, from, to, from_radius, true)
    if pieces2 then
      how2 = how2 or {}
      how2.no_switch = true
      return pieces2, why2, how2
    end
  end
  local why = expanded > LIMIT and "the search gave up (too many ways round to try: lay it in shorter legs)" or "water, cliffs, buildings or rails that don't fit are in the way"
  return nil, string.format("no rail route from %s to %s: %s; the nearest it got was %s, %.0f tiles short",
    fmt(from), fmt(to), why, fmt(closest or from), cd or span)
end

-- Mine one tree or rock out of the way, by hand (walking up to it, holding the button).
local function mine_entity(e)
  local idle = 0
  return approach_then(e, "mine", {step = function()
    local p = player()
    if not e.valid then p.mining_state = {mining = false} return true end
    if not can_mine_reach(p, e) then p.mining_state = {mining = false} return "the " .. e.name .. " at " .. fmt(e.position) .. " is out of reach" end
    p.update_selected_entity(e.position)
    if p.selected ~= e then pcall(function() p.selected = e end) end
    p.mining_state = {mining = true, position = e.position}
    if (p.character_mining_progress or 0) == 0 then
      idle = idle + 1
      if idle > 300 then
        p.mining_state = {mining = false}
        return "nothing happens when you mine the " .. e.name .. " at " .. fmt(e.position) .. " (is your inventory full?)"
      end
    else
      idle = 0
    end
    return nil
  end})
end

ACT.rail = function(a)
  if not a.to then return nil, "rail needs \"to\": [x, y] (and \"from\": [x, y]; without it, from where you stand)" end
  local p = player()
  if p.vehicle then return nil, "you are riding the " .. p.vehicle.name .. ": get off first (\"leave\")" end
  local from = a.from and P(a.from) or {x = p.position.x, y = p.position.y}
  local to = P(a.to)
  -- no "from": the track you stand by (the free end of one within your reach), or else here
  -- the rails already by "from" and "to": the track should join them (checked once it is laid)
  local before = {}
  local near_from, near_to = false, false
  for _, r in pairs(p.surface.find_entities_filtered{position = from, radius = 3, type = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail"}}) do
    before[r.unit_number] = true; near_from = true
  end
  for _, r in pairs(p.surface.find_entities_filtered{position = to, radius = 4, type = {"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail"}}) do
    before[r.unit_number] = true; near_to = true
  end
  if not a.from then near_from = false end
  local pieces, why, how = plan_rail(p, from, to, not a.from and p.build_distance or nil)
  if not pieces then return nil, why end
  how = how or {}
  if why then warn(why) end
  if #pieces == 0 then return nil, "the track already reaches " .. fmt(to) end
  local need, new, trees = 0, 0, 0
  for _, pc in ipairs(pieces) do
    if pc.fit ~= "there" then need = need + pc.c.cost; new = new + 1 end
    if type(pc.fit) == "table" then trees = trees + #pc.fit end
  end
  if count("rail") < need then
    return nil, string.format("that route takes %d rail (%d pieces, bends included); you have %d", need, new, count("rail"))
  end
  local i, cur, first = 1, nil, #results
  local laid, used, cleared, already = 0, 0, 0, 0
  local t0 = game.tick
  local shown = #pieces
  local function last_end()
    local pc = pieces[math.max(1, i - 1)]
    return fmt({x = pc.pos.x + pc.c.ox, y = pc.pos.y + pc.c.oy})
  end
  local function trim() for k = #results, first + 1, -1 do table.remove(results, k) end end
  local function report_fail(msg)
    trim()
    return string.format("%s (laid %d of %d pieces, %d rail; the track so far ends at %s)", msg, laid, shown, used, laid > 0 and last_end() or fmt(from))
  end
  local T_ = {}
  -- the turn's time ran out half way: say how far the track got (the next "rail" from its end carries it on)
  function T_.on_cap()
    trim()
    warn(string.format("the turn ended while you laid the track: %d of %d pieces laid, %d rail; it ends at %s for now",
      laid, shown, used, laid > 0 and last_end() or fmt(from)))
  end
  function T_.step()
    local pl = player()
    for _ = 1, 50 do
      if cur then
        local r = cur.step()
        if r == nil then return nil end
        cur = nil
        if r ~= true then return report_fail(r) end
      end
      local pc = pieces[i]
      if not pc then
        trim()
        -- the track as laid: joined all the way? (follow it from its first piece both ways)
        local joined = 1
        pcall(function()
          local r0 = pl.surface.find_entity(pieces[1].c.name, pieces[1].pos)
          for _, rd in pairs({defines.rail_direction.front, defines.rail_direction.back}) do
            local re = r0.get_rail_end(rd).make_copy()
            local n = 0
            while n < 20000 and re.move_natural() do n = n + 1 end
            joined = joined + n
          end
        end)
        if joined < #pieces then warn(string.format("the track isn't joined all the way: following it from %s finds %d of its %d pieces", fmt(pieces[1].pos), joined, #pieces)) end
        -- did it join the track by "from" and the one by "to"? (round 9: a branch from the middle
        -- of a track and a turn meant to meet another ended beside them, and nothing said so)
        local laid_set = {}
        for _, pc_ in ipairs(pieces) do
          local e_ = pl.surface.find_entity(pc_.c.name, pc_.pos)
          if e_ then laid_set[e_.unit_number] = true end
        end
        local skip = {}
        for k in pairs(laid_set) do if not before[k] then skip[k] = true end end
        local function check(pc_, at, which)
          local e_ = pl.surface.find_entity(pc_.c.name, pc_.pos)
          if not e_ or end_joined(e_, at, skip) then return end
          local r_ = nearest_rail_but(pl.surface, at, 8, laid_set)
          warn(string.format("the track did NOT join the existing track at its %s (it %s %s%s)", which,
            which == "start" and "starts at" or "ends at", fmt(at),
            r_ and string.format("; the nearest rail of that track is the %s at %s", r_.name, fmt(r_.position)) or "")
            .. (which == "start" and ": give \"from\" on that track (a free end carries it on, its middle branches off it with a switch)"
              or ": give \"to\" on that track (its free end, or its middle for a switch)"))
        end
        if near_from then
          local pc1 = pieces[1]
          check(pc1, {x = pc1.pos.x + pc1.c.ex, y = pc1.pos.y + pc1.c.ey}, "start")
        end
        if near_to then
          local pcn = pieces[#pieces]
          check(pcn, {x = pcn.pos.x + pcn.c.ox, y = pcn.pos.y + pcn.c.oy}, "far end")
        end
        local from_text = fmt(pieces[1].pos)
        if how.carried then
          local pc1 = pieces[1]
          from_text = fmt({x = pc1.pos.x + pc1.c.ex, y = pc1.pos.y + pc1.c.ey}) .. " (carrying on the track that ended there)"
        end
        if how.mid_from then from_text = fmt(pieces[1].pos) .. " (branching off the track there with a switch)" end
        ok(string.format("laid the track from %s to %s%s: %d pieces, %d rail%s%s (%.0f s)", from_text, last_end(),
          how.joined and (how.mid_to and " (joined to the track there with a switch)" or " (joined to the track there)") or "", laid, used,
          already > 0 and string.format(", %d pieces were there already", already) or "",
          cleared > 0 and string.format(", %d trees and rocks mined out of the way", cleared) or "",
          (game.tick - t0) / 60))
        return true
      end
      -- within reach? if not, walk on along the route: to the farthest piece still near this one
      if dist(pl.position, pc.pos) > pl.build_distance - 1 then
        local j = i
        while pieces[j + 1] and dist(pieces[j + 1].pos, pc.pos) <= 7 do j = j + 1 end
        local goal = pieces[j].pos
        local W = walker(goal, 1.5)
        cur = {step = function()
          local r = W.step()
          if r == true and dist(player().position, pc.pos) > player().build_distance - 0.5 then return "you can't get close enough to " .. fmt(pc.pos) end
          return r
        end}
      else
        local s = pl.surface
        local c = pc.c
        local okp = s.can_place_entity{name = c.name, position = pc.pos, direction = c.dir, force = pl.force, build_check_type = defines.build_check_type.manual}
        local there = false
        if not okp then
          for _, e in pairs(s.find_entities_filtered{position = pc.pos, radius = 0.1, name = c.name}) do
            if e.direction == c.dir and e.position.x == pc.pos.x and e.position.y == pc.pos.y then there = true end
          end
        end
        if there then
          already = already + 1
          i = i + 1
        elseif okp then
          if count("rail") < c.cost then return report_fail("you ran out of rail") end
          local e = s.create_entity{name = c.name, position = pc.pos, direction = c.dir, force = pl.force, player = pl, raise_built = true}
          if not e then return report_fail("nothing was built at " .. fmt(pc.pos)) end
          inv().remove{name = "rail", count = c.cost}
          laid, used = laid + 1, used + c.cost
          i = i + 1
        else
          -- trees or rocks in the way: mine them (as a person would, holding the button)
          local fit = piece_fits(pl, c, pc.pos)
          if type(fit) ~= "table" then
            return report_fail(string.format("can't lay a %s at %s any more: something is in the way", c.name, fmt(pc.pos)))
          end
          cleared = cleared + 1
          cur = mine_entity(fit[1])
        end
      end
    end
    return nil
  end
  return T_
end

---------------------------------------------------------------------------
-- Research queue and the crafting queue: cancel, move to the front
---------------------------------------------------------------------------
ACT["cancel-research"] = function(a)
  local f = player().force
  local t = a.tech and f.technologies[a.tech]
  if not t then return nil, "there is no technology called \"" .. tostring(a.tech) .. "\" ({\"do\": \"research-list\"} shows every technology you can research now with its name for \"tech\")" end
  local q = queue_names(f)
  local inq = false
  for _, n in pairs(q) do if n == a.tech then inq = true end end
  if not inq then return nil, a.tech .. " is not in the research queue" end
  -- what needs it goes too (the research screen does the same)
  local function needs(name, seen)
    if name == a.tech then return true end
    seen = seen or {}
    if seen[name] then return false end
    seen[name] = true
    for pn in pairs(f.technologies[name].prerequisites) do if needs(pn, seen) then return true end end
    return false
  end
  local keep, gone = {}, {}
  for _, n in pairs(q) do if needs(n) then gone[#gone + 1] = n else keep[#keep + 1] = n end end
  f.research_queue = keep
  ok("removed from the research queue: " .. table.concat(gone, ", ") .. "; the queue is now: " .. (#keep > 0 and table.concat(keep, ", ") or "empty"))
  return {step = function() return true end}
end
ACT["research-cancel"] = ACT["cancel-research"]

-- The research list in full this turn, each technology with the name "research" takes (play.py
-- shows it; round 6 could not see it again once it was said "the same as on your last screen").
ACT["research-list"] = function()
  ok("the research list is shown in full below, each with its name for \"tech\"")
  return {step = function() return true end}
end

ACT["cancel-craft"] = function(a)
  local p = player()
  local want = tonumber(a.count) or math.huge
  local left = want
  local done = 0
  for _ = 1, 200 do
    if left <= 0 then break end
    local q = p.crafting_queue or {}
    local pick
    for i = #q, 1, -1 do
      if not q[i].prerequisite and (not a.recipe or q[i].recipe == a.recipe) then pick = q[i] break end
    end
    if not pick then break end
    local n = math.min(pick.count, left)
    local okc = pcall(p.cancel_crafting, {index = pick.index, count = n})
    if not okc then break end
    left, done = left - n, done + n
  end
  if done == 0 then return nil, a.recipe and ("there is no " .. a.recipe .. " in your crafting queue") or "your crafting queue is empty" end
  ok(string.format("cancelled %d %s from the crafting queue; the ingredients came back to you", done, a.recipe and ("× " .. a.recipe) or "crafts"))
  return {step = function() return true end}
end
ACT["craft-cancel"] = ACT["cancel-craft"]

---------------------------------------------------------------------------
-- Events the player is told about
---------------------------------------------------------------------------
-- Research the game finishes. A trigger technology (steel axe: "make 50 steel plates") finishes
-- by itself, without labs and whatever the labs are on: say so, so it isn't taken for the queue.
script.on_event(defines.events.on_research_finished, function(e)
  local how = ""
  pcall(function()
    local trig = e.research.prototype.research_trigger
    if trig then
      local it = trig.item and (type(trig.item) == "string" and trig.item or trig.item.name)
      local verb = ({["craft-item"] = "made", ["mine-entity"] = "mined", ["build-entity"] = "built", ["craft-fluid"] = "made"})[trig.type]
      how = " — it needs no labs: it finished by itself because you " .. (verb and (verb .. " " .. (trig.count and (trig.count .. " ") or "") .. (it or id_name(trig.entity) or "")) or "did what it asks")
    elseif e.by_script then
      how = " — given by the story, not by your labs"
    end
  end)
  events[#events + 1] = {tick = game.tick, msg = {"", "Research completed: ", e.research.localised_name, " (" .. e.research.name .. ")" .. how}}
end)

---------------------------------------------------------------------------
-- The observation: what is on the player's screen
---------------------------------------------------------------------------
local names = {}  -- "kind:name" -> LocalisedString, for the Python side
local function lname(kind, name)
  local key = kind .. ":" .. name
  if names[key] == nil then
    local protos = kind == "item" and prototypes.item or kind == "entity" and prototypes.entity
      or kind == "recipe" and prototypes.recipe or kind == "technology" and prototypes.technology
      or kind == "fluid" and prototypes.fluid or kind == "tile" and prototypes.tile
      or kind == "virtual-signal" and prototypes.virtual_signal
    local pr = protos and protos[name]
    names[key] = pr and pr.localised_name or name
  end
  return name
end

local function contents(iv)
  local out = {}
  if not (iv and iv.valid) then return out end
  for _, it in pairs(iv.get_contents()) do
    lname("item", it.name)
    out[#out + 1] = {name = it.name, count = it.count}
  end
  table.sort(out, function(x, y) return x.name < y.name end)
  return out
end

local function gui_tree(el, depth)
  if not (el and el.valid and el.visible) then return nil end
  if depth > 12 then return nil end
  local n = {type = el.type, name = el.name ~= "" and el.name or nil}
  pcall(function() if el.caption and el.caption ~= "" then n.caption = el.caption end end)
  pcall(function() if el.tooltip and el.tooltip ~= "" then n.tooltip = el.tooltip end end)
  pcall(function() if el.type == "textfield" or el.type == "text-box" then n.text = el.text end end)
  pcall(function() if el.type == "sprite" or el.type == "sprite-button" then n.sprite = el.sprite end end)
  pcall(function() if el.type == "progressbar" then n.value = el.value end end)
  pcall(function() if el.type == "checkbox" or el.type == "radiobutton" then n.state = el.state end end)
  if not el.enabled then n.disabled = true end
  if el.type == "button" or el.type == "sprite-button" then pcall(function() n.mod = el.get_mod() end) end
  local kids = {}
  for _, c in pairs(el.children) do
    local k = gui_tree(c, depth + 1)
    if k then kids[#kids + 1] = k end
  end
  if #kids > 0 then n.children = kids end
  return n
end

-- Fluid connections, as the game draws them: each fluid box with what is in it, and each of its
-- connection points with the tile a neighbour has to be on, and what (if anything) is joined there.
local FLOW = {input = "in", output = "out", ["input-output"] = "in/out"}
local function fluid_boxes(e)
  local okn, n = pcall(function() return e.fluids_count end)
  if not okn or not n or n == 0 then return nil end
  local out = {}
  for i = 1, n do
    local b = {index = i, conns = {}}
    local okf, f = pcall(e.get_fluid, i)
    if okf and f then b.fluid = f.name; b.amount = math.floor(f.amount * 10 + 0.5) / 10; b.temp = f.temperature and math.floor(f.temperature); lname("fluid", f.name) end
    pcall(function() b.capacity = e.get_fluid_capacity(i) end)
    pcall(function() local flt = e.get_fluid_filter(i) if flt then b.filter = flt.name; lname("fluid", flt.name) end end)
    pcall(function()
      for _, c in pairs(e.get_fluid_box_pipe_connections(i) or {}) do
        local k = {at = rpos(c.position), to = rpos(c.target_position), flow = FLOW[c.flow_direction] or c.flow_direction,
          kind = c.connection_type}
        local o = c.target
        if o and o.valid then k.joined = o.name; k.joined_at = rpos(o.position); lname("entity", o.name) end
        b.conns[#b.conns + 1] = k
      end
    end)
    out[#out + 1] = b
  end
  return out
end

-- Fluid connections with nothing joined to them, for the screen: on a pipe only a loose end
-- (joined on one side or none). On anything else only what may be a mistake: a fluid box with
-- nothing joined to it at all, or, on a machine, a box its recipe needs a fluid in that has none
-- (a box joined on one side, as a boiler's water or a washery's, is how it is meant to be; a box
-- the recipe doesn't use is no matter).
local CRAFTER = {["assembling-machine"] = true, furnace = true, ["rocket-silo"] = true}
local function open_fluid_ends(e)
  if e.type == "pipe" then
    local okb, boxes = pcall(fluid_boxes, e)
    if not okb or not boxes then return nil end
    local joined, free = 0, {}
    for _, b in pairs(boxes) do
      for _, c in pairs(b.conns) do if c.joined then joined = joined + 1 else free[#free + 1] = c.to end end
    end
    if joined <= 1 then return free, joined end
    return nil
  end
  local okb, boxes = pcall(fluid_boxes, e)
  if not okb or not boxes then return nil end
  local needs
  if CRAFTER[e.type] then
    needs = {}
    pcall(function()
      local r = e.get_recipe()
      if not r and e.type == "furnace" then r = e.previous_recipe and prototypes.recipe[type(e.previous_recipe.name) == "string" and e.previous_recipe.name or e.previous_recipe.name.name] end
      if not r then return end
      for _, i in pairs(r.products) do if i.type == "fluid" then needs[i.name] = "out" end end
      for _, i in pairs(r.ingredients) do if i.type == "fluid" then needs[i.name] = "in" end end
    end)
  end
  local free = {}
  for _, b in pairs(boxes) do
    local joined = false
    for _, c in pairs(b.conns) do if c.joined then joined = true end end
    local fluid = b.filter or b.fluid
    local show
    if needs then
      show = fluid and needs[fluid] and (not joined or (needs[fluid] == "in" and not b.fluid))
    else
      show = not joined
    end
    if show then
      for _, c in pairs(b.conns) do if not c.joined then free[#free + 1] = c.to end end
    end
  end
  if #free > 0 then return free end
end

-- An inserter's hand: where it takes from and where it drops, and what is there.
local function inserter_hand(e)
  if e.type ~= "inserter" then return nil end
  local h = {}
  pcall(function() h.from = rpos(e.pickup_position); h.from_side = side_of(e.position, e.pickup_position) end)
  pcall(function() h.to = rpos(e.drop_position); h.to_side = side_of(e.position, e.drop_position) end)
  pcall(function() local t = e.pickup_target if t and t.valid then h.from_what = t.name; lname("entity", t.name) end end)
  pcall(function() local t = e.drop_target if t and t.valid then h.to_what = t.name; lname("entity", t.name) end end)
  if not h.from_what or not h.to_what then
    -- a belt or the ground: what lies on that tile
    for _, k in pairs({{"from", "from_what"}, {"to", "to_what"}}) do
      if h[k[1]] and not h[k[2]] then
        pcall(function()
          local q = P(h[k[1]])
          for _, x in pairs(e.surface.find_entities_filtered{area = {{q.x - 0.05, q.y - 0.05}, {q.x + 0.05, q.y + 0.05}}}) do
            if x.valid and x ~= e and not SKIP_TYPES[x.type] and x.type ~= "resource" and x.type ~= "item-entity" then h[k[2]] = x.name; lname("entity", x.name) break end
          end
        end)
      end
    end
  end
  return h
end

inserter_hand_text = function(e)
  local h = inserter_hand(e)
  if not h then return nil end
  return "it takes from the " .. h.from_side .. " side, " .. fmt(P(h.from)) .. " (" .. (h.from_what and ("the " .. h.from_what) or "nothing there") .. ")"
    .. ", and drops into the " .. h.to_side .. " side, " .. fmt(P(h.to)) .. " (" .. (h.to_what and ("the " .. h.to_what) or "nothing there: it drops on the ground") .. ")"
end

-- What lies on a tile, as the eye sees it: a building (not the ore under it), else nothing.
local function thing_on(s, pos, except)
  -- what covers the spot (its box, not only its middle: a furnace is two tiles wide)
  for _, x in pairs(s.find_entities_filtered{area = {{pos.x - 0.05, pos.y - 0.05}, {pos.x + 0.05, pos.y + 0.05}}}) do
    if x.valid and x ~= except and not SKIP_TYPES[x.type] and x.type ~= "resource" and x.type ~= "item-entity" then
      lname("entity", x.name)
      return x
    end
  end
end

-- A mining drill's output: the tile it drops on and what is there (as its arrow shows).
local function drill_drop(e)
  if e.type ~= "mining-drill" then return nil end
  local d = {}
  local okp = pcall(function() d.to = rpos(e.drop_position); d.side = side_of(e.position, e.drop_position) end)
  if not okp then return nil end
  local t
  pcall(function() t = e.drop_target end)
  if not (t and t.valid) then t = thing_on(e.surface, P(d.to), e) end
  if t and t.valid then d.what = t.name; lname("entity", t.name) end
  return d
end

local function drop_text(d)
  return "it drops what it mines on the " .. d.side .. " side, " .. fmt(P(d.to)) .. " ("
    .. (d.what and ("into the " .. d.what) or "nothing there: on the ground") .. ")"
end

-- An electric pole's copper wires: the poles it is joined to.
local function pole_wires(e)
  local out = {}
  pcall(function()
    local c = e.get_wire_connector(defines.wire_connector_id.pole_copper, false)
    for _, cn in pairs(c and c.connections or {}) do
      local o = cn.target and cn.target.owner
      if o and o.valid and o ~= e and o.type == "electric-pole" then
        lname("entity", o.name)
        out[#out + 1] = {name = o.name, pos = rpos(o.position), d = round1(dist(o.position, e.position))}
      end
    end
  end)
  table.sort(out, function(x, y) return x.d < y.d end)
  return out
end

-- The electric network something is on: its number, and whether anything makes power in it now
-- (as the network's window shows). nil when it is on no network.
local function network_of(e)
  local id
  pcall(function() id = e.electric_network_id end)
  if not id then return nil end
  local n = {id = id}
  pcall(function()
    local st = e.electric_network_statistics
    local made = 0
    for name in pairs(st.input_counts) do
      made = made + st.get_flow_count{name = name, category = "input", precision_index = defines.flow_precision_index.five_seconds, count = false}
    end
    n.kw = math.floor(made * 60 / 1000 + 0.5) -- joules per tick → kW
  end)
  return n
end

wire_reach = function(e)
  local r
  pcall(function() r = e.prototype.get_max_wire_distance() end)
  if not r then pcall(function() r = e.prototype.max_wire_distance end) end
  return r
end

-- What the build result adds for a pole or a mining drill.
build_extra = function(e)
  if e.type == "mining-drill" then
    local d = drill_drop(e)
    return d and drop_text(d)
  end
  if e.type == "electric-pole" then
    local w = pole_wires(e)
    local parts = {}
    for _, x in pairs(w) do parts[#parts + 1] = string.format("the %s at %s (%.1f tiles)", x.name, fmt(P(x.pos)), x.d) end
    local txt
    if #parts > 0 then
      txt = "its wire joined " .. table.concat(parts, ", ")
    else
      local reach = wire_reach(e)
      local best, bd
      for _, o in pairs(e.surface.find_entities_filtered{type = "electric-pole", position = e.position, radius = 40}) do
        if o ~= e and o.valid then local dd = dist(o.position, e.position) if not bd or dd < bd then best, bd = o, dd end end
      end
      txt = "its wire joined no other pole" .. (reach and string.format(" (a %s's wire reaches %g tiles", e.name, reach) or " (")
        .. (best and string.format("; the nearest pole is the %s at %s, %.1f tiles away)", best.name, fmt(best.position), bd) or "; there is no other pole near)")
    end
    local n = network_of(e)
    if n then txt = txt .. string.format("; electric network #%d, %s", n.id, (n.kw or 0) > 0 and string.format("power flowing (%d kW now)", n.kw) or "no power flowing in it now") end
    return txt
  end
end


-- The circuit network as the info box and the window show it: the wires (each with what is at
-- its other end), the signals on each network, and what the entity does with them.
-- A SignalID or a pin's icon as "type/name": in Factorio 2.x an item's type is left out (nil).
local function sig_path(sig)
  if type(sig) ~= "table" then return tostring(sig) end
  return tostring(sig.type or "item") .. "/" .. tostring(sig.name)
end

local function sig_entry(sig, n)
  local t = sig.type or "item"
  local kind = t == "virtual" and "virtual-signal" or t
  local name = sig.name and tostring(sig.name) or "?"
  lname(kind, name)
  return {kind = kind, name = name, count = n}
end

local function cond_entry(c)
  if not (c and c.first_signal) then return nil end
  local out = {first = sig_entry(c.first_signal), op = c.comparator or "<"}
  if c.second_signal then out.second = sig_entry(c.second_signal) else out.constant = c.constant or 0 end
  if c.compare_type then out.compare = c.compare_type end
  return out
end

local CONN_NAME = {[1] = "red", [2] = "green", [3] = "red", [4] = "green"}
local function circuit_detail(e)
  local C = {wires = {}, networks = {}}
  local combi = COMBINATOR[e.type]
  for id = 1, combi and 4 or 2 do
    local okc, c = pcall(e.get_wire_connector, id, false)
    if okc and c then
      local side = combi and (id <= 2 and "input" or "output") or nil
      pcall(function()
        for _, cn in pairs(c.connections) do
          local o = cn.target.owner
          if o and o.valid and o ~= e then
            local tid = cn.target.wire_connector_id
            lname("entity", o.name)
            C.wires[#C.wires + 1] = {colour = CONN_NAME[id], side = side, to = o.name, at = rpos(o.position),
              to_side = COMBINATOR[o.type] and (tid <= 2 and "input" or "output") or nil}
          end
        end
      end)
      local okn, net = pcall(e.get_circuit_network, id)
      if okn and net then
        local sigs = {}
        for _, sg in pairs(net.signals or {}) do sigs[#sigs + 1] = sig_entry(sg.signal, sg.count) end
        table.sort(sigs, function(x, y) return x.name < y.name end)
        C.networks[#C.networks + 1] = {colour = CONN_NAME[id], side = side, id = net.network_id, signals = sigs}
      end
    end
  end
  local okb, cb = pcall(e.get_control_behavior)
  if okb and cb then
    pcall(function()
      local en = true
      pcall(function() en = cb.circuit_enable_disable end)
      local c = cb.circuit_condition
      if en and c then C.condition = cond_entry(c) end
      if C.condition then pcall(function() C.condition.fulfilled = not cb.disabled end) end
    end)
    if e.type == "constant-combinator" then
      pcall(function()
        C.on = cb.enabled
        C.sends = {}
        for _, sec in pairs(cb.sections) do
          if sec.active ~= false then
            for _, f in pairs(sec.filters) do
              if f.value and f.value.name then C.sends[#C.sends + 1] = sig_entry(f.value, f.min or 0) end
            end
          end
        end
      end)
    elseif e.type == "decider-combinator" then
      pcall(function()
        local P_ = cb.parameters
        C.decider = {conditions = {}, outputs = {}}
        for _, c in pairs(P_.conditions or {}) do C.decider.conditions[#C.decider.conditions + 1] = cond_entry(c) end
        for _, o in pairs(P_.outputs or {}) do
          if o.signal and o.signal.name then
            C.decider.outputs[#C.decider.outputs + 1] = {signal = sig_entry(o.signal), copy = o.copy_count_from_input, constant = o.constant or 1}
          end
        end
      end)
    elseif e.type == "arithmetic-combinator" then
      pcall(function()
        local P_ = cb.parameters
        C.arith = {op = P_.operation,
          left = P_.first_signal and P_.first_signal.name and sig_entry(P_.first_signal) or {constant = P_.first_constant or 0},
          right = P_.second_signal and P_.second_signal.name and sig_entry(P_.second_signal) or {constant = P_.second_constant or 0},
          output = P_.output_signal and P_.output_signal.name and sig_entry(P_.output_signal) or nil}
      end)
    end
  end
  if #C.wires == 0 and #C.networks == 0 and not C.sends and not C.decider and not C.arith then
    -- something wires can join: say so (nothing joined yet)
    local can = false
    pcall(function() can = e.get_wire_connector(1, false) ~= nil or (max_circuit_reach(e) or 0) > 0 end)
    if not can then return nil end
  end
  return C
end

-- What lies on a belt (both lanes), as the info box shows it.
local function belt_items(e)
  if e.type ~= "transport-belt" and e.type ~= "underground-belt" and e.type ~= "splitter" then return nil end
  local out = {}
  for i = 1, 2 do
    local okl, line = pcall(e.get_transport_line, i)
    if okl and line then
      local lane = {}
      for _, it in pairs(line.get_contents()) do lname("item", it.name); lane[#lane + 1] = {name = it.name, count = it.count} end
      table.sort(lane, function(x, y) return x.name < y.name end)
      out[i] = lane
    end
  end
  return out
end

-- A train, as its window shows it: what it is doing, its schedule, cargo and fuel.
local function train_detail(tr, p)
  local T_ = {id = tr.id, state = TRAIN_STATE[tr.state], manual = tr.manual_mode, kmh = math.floor(math.abs(tr.speed) * 216 + 0.5), cars = {}}
  for _, c in pairs(tr.carriages) do
    lname("entity", c.name)
    local car = {name = c.name, pos = rpos(c.position), facing = compass(math.sin(c.orientation * 2 * math.pi), -math.cos(c.orientation * 2 * math.pi))}
    pcall(function()
      local fi = c.get_fuel_inventory()
      if fi then car.fuel = contents(fi) end
    end)
    if c.type == "cargo-wagon" then
      pcall(function()
        local ci = c.get_inventory(defines.inventory.cargo_wagon)
        if ci then car.cargo = contents(ci) end
      end)
    end
    if c.type == "fluid-wagon" then
      pcall(function()
        local f = c.get_fluid(1)
        car.cargo = f and {{name = f.name, count = math.floor(f.amount)}} or {}
      end)
    end
    pcall(function() local d = c.get_driver() if d and (d == p.character or d == p) then car.you = "driving" end end)
    pcall(function() local d = c.get_passenger() if d and (d == p.character or d == p) then car.you = "a passenger" end end)
    T_.cars[#T_.cars + 1] = car
  end
  pcall(function() if tr.station and tr.station.valid then T_.station = tr.station.backer_name end end)
  pcall(function()
    local sc = tr.schedule
    if sc and sc.records then
      T_.schedule = {current = sc.current, stops = {}}
      for _, r in pairs(sc.records) do
        local waits = {}
        for _, w in pairs(r.wait_conditions or {}) do
          local t = w.type
          if w.ticks then t = t .. " " .. (w.ticks / 60) .. " s" end
          if w.condition then t = t .. " " .. cond_text(w.condition) end
          waits[#waits + 1] = (#waits > 0 and (w.compare_type or "or") .. " " or "") .. t
        end
        T_.schedule.stops[#T_.schedule.stops + 1] = (r.station or (r.rail and "a rail") or "?") .. (#waits > 0 and (" (wait: " .. table.concat(waits, " ") .. ")") or "")
      end
    end
  end)
  pcall(function() if tr.path_end_stop and tr.path_end_stop.valid then T_.going_to = tr.path_end_stop.backer_name end end)
  return T_
end

local entity_brief_
-- One thing on the screen; one that can't be read is still listed, with why.
local function entity_brief(e, p)
  local okb, b = pcall(entity_brief_, e, p)
  if okb then return b end
  log("TOC-BLIND could not read " .. e.name .. ": " .. tostring(b))
  return {name = e.name, pos = rpos(e.position), type = e.type, unreadable = tostring(b)}
end

entity_brief_ = function(e, p)
  lname("entity", e.name)
  local b = {name = e.name, pos = rpos(e.position), type = e.type}
  if e.supports_direction then b.dir = DIR_NAME[e.direction] end
  pcall(function()
    local cs = e.custom_status
    if cs then b.custom_status = cs.label end
  end)
  if e.type ~= "wall" and e.type ~= "gate" then
    pcall(function() if e.status then b.status = STATUS_NAME[e.status] end end)
  end
  if e.force and e.force.name ~= "player" then b.force = e.force.name end
  if not e.operable and e.type ~= "tree" then
    pcall(function() if e.prototype.flags == nil or true then b.locked = (not e.operable) end end)
  end
  if e.type == "simple-entity" or e.type == "tree" then b.locked = nil end
  local open, joined = open_fluid_ends(e)
  if open then b.open_fluid = open; b.pipe_joined = joined end
  b.hand = inserter_hand(e)
  if b.hand then b.dir = nil end -- its hand says which way it works
  b.drop = drill_drop(e)
  if e.type == "train-stop" then b.label = e.backer_name end
  if e.type == "rail-signal" or e.type == "rail-chain-signal" then
    pcall(function() for k, v in pairs(defines.signal_state) do if v == e.signal_state then b.signal = k end end end)
    pcall(function() b.travel = travel_of(e.type, e.direction) end)
  end
  return b
end

-- What the game shows about a building: its window when opened, its info box when hovered.
local function entity_detail(e, opened)
  local d = entity_brief(e, player())
  d.open_fluid, d.pipe_joined = nil, nil
  d.kind = "entity"
  pcall(function() d.description = e.prototype.localised_description end)
  d.inventories = {}
  for _, iv in pairs(inventories(e)) do
    local name = iv.name or "?"
    if #iv > 0 then d.inventories[#d.inventories + 1] = {name = name, slots = #iv, items = contents(iv)} end
  end
  pcall(function()
    local r = e.get_recipe()
    if r then d.recipe = r.name end
  end)
  pcall(function()
    if not d.recipe and e.type == "furnace" and e.previous_recipe then
      local n = e.previous_recipe.name
      d.recipe = type(n) == "string" and n or n.name
    end
  end)
  if d.recipe then
    lname("recipe", d.recipe)
    local rp = prototypes.recipe[d.recipe]
    if rp then
      d.ingredients, d.products = {}, {}
      for _, i in pairs(rp.ingredients) do d.ingredients[#d.ingredients + 1] = {name = i.name, amount = i.amount, type = i.type}; lname(i.type, i.name) end
      for _, i in pairs(rp.products) do d.products[#d.products + 1] = {name = i.name, amount = i.amount or i.amount_max, type = i.type}; lname(i.type, i.name) end
      d.recipe_seconds = rp.energy
    end
  end
  pcall(function() if e.crafting_progress and e.crafting_progress > 0 then d.progress = e.crafting_progress end end)
  pcall(function()
    local bn = e.burner
    if bn then
      d.burner = true
      d.burning = bn.currently_burning and bn.currently_burning.name.name or nil
      if d.burning then lname("item", d.burning) end
    end
  end)
  pcall(function() d.fluid_boxes = fluid_boxes(e) end)
  pcall(function() if e.electric_buffer_size and e.electric_buffer_size > 0 then d.power = math.floor(e.energy / e.electric_buffer_size * 100) end end)
  pcall(function() if e.type == "mining-drill" and e.mining_target then d.mining = e.mining_target.name; lname("entity", d.mining) end end)
  -- electricity: the network it is on (a pole also lists its wires and how far they reach)
  local okn, net = pcall(network_of, e)
  local electric = false
  pcall(function() electric = e.prototype.electric_energy_source_prototype ~= nil or e.type == "electric-pole" end)
  if okn and net then d.network = net elseif electric then d.network = false end
  if e.type == "electric-pole" then
    d.wires = pole_wires(e)
    d.wire_reach = wire_reach(e)
    pcall(function() d.supply = e.prototype.get_supply_area_distance() end)
  end
  local okk, circ = pcall(circuit_detail, e)
  if okk and circ then d.circuit = circ end
  local okbi, bi = pcall(belt_items, e)
  if okbi and bi then d.belt = bi end
  if ROLLING[e.type] then pcall(function() d.train = train_detail(e.train, player()) end) end
  -- an assembling machine's window with no recipe chosen shows the recipes it can make
  if opened and e.type == "assembling-machine" and not d.recipe then
    pcall(function()
      local cats = e.prototype.crafting_categories
      local list = {}
      for name, r in pairs(player().force.recipes) do
        if r.enabled and not r.hidden then
          for _, c in pairs(r.categories or {}) do
            local cn = type(c) == "string" and c or c.name
            if cn ~= "parameters" and cats[cn] then list[#list + 1] = name; lname("recipe", name) break end
          end
        end
      end
      table.sort(list)
      d.can_make = list
    end)
  end
  return d
end

describe = entity_detail

local function opened_detail(p)
  local o = p.opened
  if not o then return nil end
  if p.opened_gui_type ~= defines.gui_type.entity then
    local kind = "window"
    pcall(function() if o.object_name == "LuaGuiElement" then kind = "mod window \"" .. o.name .. "\"" end end)
    return {kind = kind}
  end
  return entity_detail(o, true)
end

-- The water's edge on the screen: land tiles with water beside them, in straight runs, by the
-- side the water is on (which is the "dir" an offshore pump takes), and whether a pump fits there.
local SIDE = {east = {1, 0}, west = {-1, 0}, south = {0, 1}, north = {0, -1}}
local function shore(s, area, pos)
  local wet = {}
  local function key(x, y) return x .. "," .. y end
  for _, t in pairs(s.find_tiles_filtered{area = {{area[1][1] - 1, area[1][2] - 1}, {area[2][1] + 1, area[2][2] + 1}}, collision_mask = "water_tile"}) do
    wet[key(t.position.x, t.position.y)] = true
  end
  local x0, y0, x1, y1 = math.floor(area[1][1]), math.floor(area[1][2]), math.ceil(area[2][1]) - 1, math.ceil(area[2][2]) - 1
  local runs = {}
  for dn, v in pairs(SIDE) do
    local lines = {}
    for x = x0, x1 do
      for y = y0, y1 do
        if not wet[key(x, y)] and wet[key(x + v[1], y + v[2])] then
          local line = v[1] ~= 0 and x or y
          local along = v[1] ~= 0 and y or x
          lines[line] = lines[line] or {}
          table.insert(lines[line], along)
        end
      end
    end
    for line, list in pairs(lines) do
      table.sort(list)
      local a, b = list[1], list[1]
      local function close_run()
        local r = {dir = dn, n = b - a + 1}
        if v[1] ~= 0 then r.from, r.to = {line + 0.5, a + 0.5}, {line + 0.5, b + 0.5}
        else r.from, r.to = {a + 0.5, line + 0.5}, {b + 0.5, line + 0.5} end
        -- does an offshore pump fit somewhere along it? (the middle first)
        local mid = math.floor((a + b) / 2)
        for k = 0, b - a do
          for _, sg in pairs({1, -1}) do
            local at = mid + sg * k
            if at >= a and at <= b and not r.pump then
              local c = v[1] ~= 0 and {x = line + 0.5, y = at + 0.5} or {x = at + 0.5, y = line + 0.5}
              if s.can_place_entity{name = "offshore-pump", position = c, direction = CARDINAL[dn], force = "player",
                  build_check_type = defines.build_check_type.manual} then r.pump = {c.x, c.y} end
            end
          end
          if r.pump or k > 12 then break end
        end
        local m = {x = (r.from[1] + r.to[1]) / 2, y = (r.from[2] + r.to[2]) / 2}
        r.d = dist(pos, m)
        runs[#runs + 1] = r
      end
      for i = 2, #list do
        if list[i] == b + 1 then b = list[i] else close_run(); a, b = list[i], list[i] end
      end
      close_run()
    end
  end
  -- the stretches where a pump fits first, then the longer ones; nearest first within each
  local function rank(r) return r.pump and 0 or (r.n > 1 and 1 or 2) end
  table.sort(runs, function(p1, p2)
    if rank(p1) ~= rank(p2) then return rank(p1) < rank(p2) end
    return p1.d < p2.d
  end)
  local total = #runs
  for i = #runs, 9, -1 do runs[i] = nil end
  for _, r in pairs(runs) do r.d = nil end
  return {runs = runs, total = total}
end

local GROUP_LIST = 16 -- a group of this many or fewer lists every position

local function view(p)
  local s, pos = p.surface, p.position
  local area = {{pos.x - VIEW_W, pos.y - VIEW_H}, {pos.x + VIEW_W, pos.y + VIEW_H}}
  local V = {area = {rpos({x = area[1][1], y = area[1][2]}), rpos({x = area[2][1], y = area[2][2]})},
    resources = {}, trees = nil, rocks = {}, things = {}, groups = {}, texts = {}, trains = {}}
  local res, trees, by_name = {}, {n = 0}, {}
  local seen_trains = {}
  for _, e in pairs(s.find_entities_filtered{area = area}) do
    if e.valid and e ~= p.character and not SKIP_TYPES[e.type] then
      local t = e.type
      if t == "resource" then
        local r = res[e.name] or {n = 0, amount = 0, x1 = 1e9, y1 = 1e9, x2 = -1e9, y2 = -1e9}
        res[e.name] = r
        r.n = r.n + 1; r.amount = r.amount + e.amount
        local x, y = e.position.x, e.position.y
        r.x1, r.y1, r.x2, r.y2 = math.min(r.x1, x), math.min(r.y1, y), math.max(r.x2, x), math.max(r.y2, y)
        local d = dist(pos, e.position)
        if not r.nd or d < r.nd then r.nd, r.near = d, rpos(e.position) end
        lname("entity", e.name)
      elseif t == "tree" then
        trees.n = trees.n + 1
        local d = dist(pos, e.position)
        trees.list = trees.list or {}
        trees.list[#trees.list + 1] = {d = d, pos = rpos(e.position)}
      elseif t == "fish" then
        V.fish = (V.fish or 0) + 1
      elseif t == "item-entity" then
        V.items_on_ground = (V.items_on_ground or 0) + 1
      elseif e.name:find("^toc%-sign") then
        -- a Company sign (v0.14.5): a board, a plate or a clue's plaque; what its hover says in
        -- the player's language: its name (and its state: "Number One gate: shut"), or a
        -- plaque's clue. Its Alt-mode lettering is the name.
        local okc, cs = pcall(function() return e.custom_status end)
        local words = okc and cs and cs.label or e.display_panel_text
        V.signs = V.signs or {}
        V.signs[#V.signs + 1] = {text = words, pos = rpos(e.position), d = dist(pos, e.position),
          kind = e.name:match("^toc%-sign%-(%a+)") or "plate"}
      elseif ROLLING[t] then
        local tr = e.train
        if tr and not seen_trains[tr.id] then
          seen_trains[tr.id] = true
          local okt, td = pcall(train_detail, tr, p)
          if okt then V.trains[#V.trains + 1] = td end
        end
      elseif t == "simple-entity" or t == "simple-entity-with-owner" and e.force.name == "neutral" then
        V.rocks[#V.rocks + 1] = {name = e.name, pos = rpos(e.position), d = dist(pos, e.position)}
        lname("entity", e.name)
      else
        by_name[e.name] = by_name[e.name] or {}
        table.insert(by_name[e.name], e)
      end
    end
  end
  for name, r in pairs(res) do
    V.resources[#V.resources + 1] = {name = name, tiles = r.n, amount = r.amount, from = rpos({x = r.x1, y = r.y1}),
      to = rpos({x = r.x2, y = r.y2}), nearest = r.near}
  end
  table.sort(V.resources, function(x, y) return x.tiles > y.tiles end)
  if trees.n > 0 then
    table.sort(trees.list, function(x, y) return x.d < y.d end)
    V.trees = {n = trees.n, nearest = {}}
    for i = 1, math.min(3, #trees.list) do V.trees.nearest[i] = trees.list[i].pos end
  end
  table.sort(V.rocks, function(x, y) return x.d < y.d end)
  for i = #V.rocks, 13, -1 do V.rocks[i] = nil end
  for _, r in pairs(V.rocks) do r.d = nil end
  -- buildings: one by one, or as a group when there are many of the same
  for name, list in pairs(by_name) do
    if #list > 6 then
      local g = {name = name, n = #list, x1 = 1e9, y1 = 1e9, x2 = -1e9, y2 = -1e9, status = {}}
      lname("entity", name)
      for _, e in pairs(list) do
        local x, y = e.position.x, e.position.y
        g.x1, g.y1, g.x2, g.y2 = math.min(g.x1, x), math.min(g.y1, y), math.max(g.x2, x), math.max(g.y2, y)
        local b = entity_brief(e, p)
        local st = b.custom_status and "custom" or b.status or "-"
        g.status[st] = (g.status[st] or 0) + 1
        if b.custom_status then g.custom_status = b.custom_status end
        if b.open_fluid then
          g.open = g.open or {}
          g.open[#g.open + 1] = {at = b.pos, to = b.open_fluid, joined = b.pipe_joined}
        end
      end
      -- a few of them (v0.14.4, round 12: "9 × Wing frame from [-18,-6] to [18,6]" hid where each
      -- frame was): every position too, nearest first
      local at
      if #list <= GROUP_LIST then
        at = {}
        table.sort(list, function(x, y) return dist(pos, x.position) < dist(pos, y.position) end)
        for _, e in ipairs(list) do at[#at + 1] = rpos(e.position) end
      end
      V.groups[#V.groups + 1] = {name = name, n = g.n, from = rpos({x = g.x1, y = g.y1}), to = rpos({x = g.x2, y = g.y2}),
        status = g.status, custom_status = g.custom_status, open = g.open, at = at}
    else
      for _, e in pairs(list) do
        local b = entity_brief(e, p)
        b.d = dist(pos, e.position)
        V.things[#V.things + 1] = b
      end
    end
  end
  table.sort(V.things, function(x, y) return x.d < y.d end)
  for _, b in pairs(V.things) do b.d = nil end
  if V.signs then
    table.sort(V.signs, function(x, y) return x.d < y.d end)
    for _, g in pairs(V.signs) do g.d = nil end
  end
  -- water (a space platform's empty space is no water: v0.13.1)
  local water = s.platform and 0 or s.count_tiles_filtered{area = area, collision_mask = "water_tile"}
  if s.platform then
    V.space = s.count_tiles_filtered{area = area, name = "empty-space"}
  end
  if water > 0 then
    local best, bd
    local x1, y1, x2, y2 = 1e9, 1e9, -1e9, -1e9
    for _, t in pairs(s.find_tiles_filtered{area = area, collision_mask = "water_tile"}) do
      local tp = {x = t.position.x + 0.5, y = t.position.y + 0.5}
      local d = dist(pos, tp)
      if not bd or d < bd then best, bd = tp, d end
      x1, y1, x2, y2 = math.min(x1, tp.x), math.min(y1, tp.y), math.max(x2, tp.x), math.max(y2, tp.y)
    end
    V.water = {tiles = water, nearest = rpos(best), from = rpos({x = x1, y = y1}), to = rpos({x = x2, y = y2})}
    V.shore = shore(s, area, pos)
  end
  local okt, tile = pcall(function() return s.get_tile(pos.x, pos.y).name end)
  if okt then V.tile = tile; lname("tile", tile) end
  -- words drawn on the ground
  for _, mod in pairs({"the-old-company"}) do
    local okr, objs = pcall(rendering.get_all_objects, mod)
    if okr then
      for _, o in pairs(objs) do
        local vis_ok = true
        pcall(function()
          local vis = o.players
          if vis and #vis > 0 then
            vis_ok = false
            for _, q in pairs(vis) do if q.index == p.index then vis_ok = true end end
          end
        end)
        -- hidden objects (a Halt zone's ring until a stop is pointed at) are not on the screen
        local shown = true
        pcall(function() shown = o.visible ~= false end)
        if o.valid and vis_ok and shown and o.type ~= "text" and o.surface == s and o.render_mode == "game"
          and not (o.type == "sprite" and o.sprite == "utility/indication_arrow") then
          local m = {type = o.type}
          pcall(function()
            if o.type == "rectangle" then
              m.from, m.to = rpos(o.left_top.position), rpos(o.right_bottom.position)
            elseif o.type == "line" then
              m.from, m.to = rpos(o.from.position), rpos(o.to.position)
            else
              local t = o.target
              m.pos = t.position and rpos(t.position) or (t.entity and t.entity.valid and rpos(t.entity.position))
              if o.type == "circle" then m.radius = o.radius end
              if o.type == "sprite" or o.type == "animation" then m.sprite = o.sprite or o.animation end
              if o.type == "sprite" and o.sprite == "toc-prop-glow" then
                local c = o.color
                if c then m.tint = {c.r or c[1] or 0, c.g or c[2] or 0, c.b or c[3] or 0} end
              end
            end
          end)
          local c = m.pos or m.from
          if c and math.abs(c[1] - pos.x) <= VIEW_W and math.abs(c[2] - pos.y) <= VIEW_H then
            V.marks = V.marks or {}
            if #V.marks < 20 then V.marks[#V.marks + 1] = m end
          end
        end
        if o.valid and o.type == "text" and o.surface == s and o.render_mode == "game" then
          local tp = o.target and o.target.position
          if tp and math.abs(tp.x - pos.x) <= VIEW_W and math.abs(tp.y - pos.y) <= VIEW_H then
            local vis = o.players
            if not vis or #vis == 0 or (function() for _, q in pairs(vis) do if q.index == p.index then return true end end end)() then
              V.texts[#V.texts + 1] = {text = o.text, pos = rpos(tp), alt = o.only_in_alt_mode or nil}
            end
          end
        end
      end
    end
  end
  return V
end

-- What the map (M) shows: places named on it, ore fields, the pins.
local function map_view(p, radius)
  local s, pos = p.surface, p.position
  local f = p.force
  local M = {labels = {}, ores = {}}
  -- the names on the map: Company signs shown on it (v0.14.5; before, words drawn on the map)
  local area0 = {{pos.x - radius, pos.y - radius}, {pos.x + radius, pos.y + radius}}
  local sign_names = {}
  for name in pairs(prototypes.get_entity_filtered{{filter = "type", type = "display-panel"}}) do
    if name:find("^toc%-sign") then sign_names[#sign_names + 1] = name end
  end
  for _, e in pairs(s.find_entities_filtered{area = area0, name = sign_names}) do
    local tp = e.position
    local on_map = false
    pcall(function() on_map = e.display_panel_show_in_chart end)
    if on_map and f.is_chunk_charted(s, {math.floor(tp.x / 32), math.floor(tp.y / 32)}) then
      local okc, cs = pcall(function() return e.custom_status end)
      M.labels[#M.labels + 1] = {text = okc and cs and cs.label or e.display_panel_text, pos = rpos(tp)}
    end
  end
  local okr, objs = pcall(rendering.get_all_objects, "the-old-company")
  if okr then
    for _, o in pairs(objs) do
      if o.valid and o.type == "text" and o.surface == s and o.render_mode == "chart" then
        local tp = o.target and o.target.position
        if tp and f.is_chunk_charted(s, {math.floor(tp.x / 32), math.floor(tp.y / 32)}) then
          M.labels[#M.labels + 1] = {text = o.text, pos = rpos(tp)}
        end
      end
    end
  end
  -- ore fields on charted ground, clustered by 32-tile chunk
  local area = {{pos.x - radius, pos.y - radius}, {pos.x + radius, pos.y + radius}}
  local cells = {}
  for _, e in pairs(s.find_entities_filtered{area = area, type = "resource"}) do
    local cx, cy = math.floor(e.position.x / 32), math.floor(e.position.y / 32)
    if f.is_chunk_charted(s, {cx, cy}) then
      local k = e.name .. ":" .. cx .. ":" .. cy
      local c = cells[k] or {name = e.name, n = 0, x = 0, y = 0}
      cells[k] = c
      c.n = c.n + 1; c.x = c.x + e.position.x; c.y = c.y + e.position.y
    end
  end
  -- join neighbouring cells of the same ore into fields
  local fields = {}
  for _, c in pairs(cells) do
    local cx, cy = c.x / c.n, c.y / c.n
    local joined
    for _, fl in pairs(fields) do
      if fl.name == c.name and math.abs(fl.x / fl.n - cx) < 64 and math.abs(fl.y / fl.n - cy) < 64 then
        fl.x, fl.y, fl.n = fl.x + c.x, fl.y + c.y, fl.n + c.n
        joined = true
        break
      end
    end
    if not joined then fields[#fields + 1] = {name = c.name, x = c.x, y = c.y, n = c.n} end
  end
  for _, fl in pairs(fields) do
    lname("entity", fl.name)
    M.ores[#M.ores + 1] = {name = fl.name, tiles = fl.n, centre = rpos({x = fl.x / fl.n, y = fl.y / fl.n})}
  end
  table.sort(M.ores, function(a, b) return dist(pos, P(a.centre)) < dist(pos, P(b.centre)) end)
  M.radius = radius
  return M
end

local function research_view(p)
  local f = p.force
  local R = {available = {}, queue = {}}
  local cur = f.current_research
  if cur then
    lname("technology", cur.name)
    R.current = {name = cur.name, progress = math.floor(f.research_progress * 100)}
  end
  for _, t in pairs(f.research_queue or {}) do R.queue[#R.queue + 1] = t.name; lname("technology", t.name) end
  local n = 0
  for name, t in pairs(f.technologies) do
    if t.researched then
      n = n + 1
    elseif not t.enabled then
      if t.visible_when_disabled then R.locked = R.locked or {}; R.locked[#R.locked + 1] = name; lname("technology", name) end
    else
      local ready = true
      for _, pre in pairs(t.prerequisites) do if not pre.researched then ready = false break end end
      if ready then
        lname("technology", name)
        local e = {name = name}
        local trig = t.prototype.research_trigger
        if trig then
          e.trigger = trig.type
          pcall(function()
            local it = trig.item and (trig.item.name or trig.item)
            if it then e.trigger_item = type(it) == "string" and it or it.name; lname("item", e.trigger_item) end
          end)
          pcall(function()
            local te = trig.entity or (trig.entities and trig.entities[1])
            if te then e.trigger_entity = type(te) == "string" and te or te.name; lname("entity", e.trigger_entity) end
          end)
          pcall(function() if trig.count then e.trigger_count = trig.count end end)
        else
          e.units = t.research_unit_count
          e.seconds = t.research_unit_energy / 60
          e.ingredients = {}
          for _, ing in pairs(t.research_unit_ingredients) do
            e.ingredients[#e.ingredients + 1] = {name = ing.name, amount = ing.amount}
            lname("item", ing.name)
          end
        end
        R.available[#R.available + 1] = e
      end
    end
  end
  table.sort(R.available, function(a, b) return a.name < b.name end)
  R.researched = n
  return R
end

-- The crafting menu (E): every recipe the player knows and can make by hand, by group and
-- subgroup as the menu lays them out, with what goes in and how long it takes.
local function crafting_menu(p)
  local cats = hand_categories(p)
  local list = {}
  for name, r in pairs(p.force.recipes) do
    if r.enabled and by_hand(r, cats) then
      lname("recipe", name)
      local g, sg = r.group, r.subgroup
      names["item-group:" .. g.name] = names["item-group:" .. g.name] or g.localised_name
      local e = {name = name, group = g.name, sort = {g.order or "", sg and sg.order or "", r.order or "", name},
        seconds = r.energy, ingredients = {}, products = {}}
      e.can = p.get_craftable_count(name)
      local lacking = {}
      for _, i in pairs(r.ingredients) do
        lname(i.type, i.name)
        e.ingredients[#e.ingredients + 1] = {name = i.name, amount = i.amount, type = i.type}
        local have = i.type == "item" and count(i.name) or 0
        if have < i.amount then lacking[#lacking + 1] = i.name end
      end
      for _, i in pairs(r.products) do
        lname(i.type, i.name)
        e.products[#e.products + 1] = {name = i.name, amount = i.amount or i.amount_max, type = i.type}
      end
      if e.can == 0 then e.lacking = lacking end
      list[#list + 1] = e
    end
  end
  table.sort(list, function(a, b)
    for k = 1, 4 do if a.sort[k] ~= b.sort[k] then return a.sort[k] < b.sort[k] end end
    return false
  end)
  for _, e in pairs(list) do e.sort = nil end
  return list
end

-- Recipes the player knows that only a machine makes (the crafting menu shows them greyed, with
-- the machines in their tooltip).
local function machine_recipes(p)
  local cats = hand_categories(p)
  local list = {}
  for name, r in pairs(p.force.recipes) do
    if r.enabled and not r.hidden and not by_hand(r, cats) then
      local m = machines_for(r)
      if #m > 0 then
        lname("recipe", name)
        local e = {name = name, seconds = r.energy, ingredients = {}, products = {}, machines = m}
        for _, mm in pairs(m) do lname("entity", mm) end
        for _, i in pairs(r.ingredients) do lname(i.type, i.name); e.ingredients[#e.ingredients + 1] = {name = i.name, amount = i.amount, type = i.type} end
        for _, i in pairs(r.products) do lname(i.type, i.name); e.products[#e.products + 1] = {name = i.name, amount = i.amount or i.amount_max, type = i.type} end
        list[#list + 1] = e
      end
    end
  end
  table.sort(list, function(a, b) return a.name < b.name end)
  return list
end

local function guide_arrow(p)
  local okr, objs = pcall(rendering.get_all_objects, "the-old-company")
  if not okr then return nil end
  for _, o in pairs(objs) do
    if o.valid and o.type == "sprite" and o.sprite == "utility/indication_arrow" then
      local mine = false
      local vis = o.players
      if not vis or #vis == 0 then mine = true else
        for _, q in pairs(vis) do if q.index == p.index then mine = true end end
      end
      local t = o.target
      if mine and t and t.entity == p.character then
        local a = o.orientation
        return {compass = DIRS[(math.floor(a * 8 + 0.5) % 8) + 1], degrees = math.floor(a * 360 + 0.5)}
      end
    end
  end
end

-- The crafting queue as the crafting panel shows it: what is being made, how many, and how long
-- until each is done (the hidden intermediate crafts it needs count in its time).
local function crafting_view(p)
  local C = {queue = {}, progress = math.floor((p.crafting_queue_progress or 0) * 100)}
  local speed = 1
  pcall(function() speed = 1 + (p.character_crafting_speed_modifier or 0) + (p.force.manual_crafting_speed_modifier or 0) end)
  if speed <= 0 then speed = 1 end
  local pending, total = 0, 0
  for i, c in ipairs(p.crafting_queue or {}) do
    local r = prototypes.recipe[c.recipe]
    local per = (r and r.energy or 0) / speed
    local secs = per * c.count
    if i == 1 then secs = secs - per * (p.crafting_queue_progress or 0) end
    secs = math.max(0, secs)
    if c.prerequisite then
      pending = pending + secs
    else
      lname("recipe", c.recipe)
      local e = {recipe = c.recipe, count = c.count}
      pcall(function()
        local pr = r.main_product or r.products[1]
        if pr then
          e.item, e.item_type = pr.name, pr.type
          e.items = c.count * (pr.amount or pr.amount_max or 1)
          lname(pr.type, pr.name)
        end
      end)
      total = total + secs + pending
      e.seconds = round1(secs + pending)
      e.done_in = round1(total)
      pending = 0
      C.queue[#C.queue + 1] = e
    end
  end
  C.seconds = round1(total + pending)
  return C
end

local function observe()
  local p = player()
  local O = {tick = game.tick, turn = T, turns = #turns, results = results, stopped = stopped, fps = fps, kit = payload.kit}
  -- Each part of the screen is read on its own: one that can't be read (a harness bug) is said
  -- so, "(could not read X: why)", and the rest of the screen is still shown.
  O.unreadable = {}
  local function section(what, fn)
    local okf, err = pcall(fn)
    if not okf then
      O.unreadable[#O.unreadable + 1] = {what = what, err = tostring(err)}
      log("TOC-BLIND could not read " .. what .. ": " .. tostring(err))
    end
  end
  section("where you are", function()
    O.player = {pos = rpos(p.position), surface = p.surface.name, reach = p.reach_distance,
      resource_reach = p.resource_reach_distance, health = p.character and math.floor(p.character.health) or nil}
    if p.vehicle then O.player.riding = p.vehicle.name; lname("entity", p.vehicle.name) end
  end)
  section("your inventory", function()
    O.inventory = contents(inv())
    local okc, cs = pcall(function() return p.cursor_stack end)
    if okc and cs and cs.valid_for_read then O.cursor = {name = cs.name, count = cs.count}; lname("item", cs.name) end
  end)
  section("the crafting queue", function() O.crafting = crafting_view(p) end)
  section("the research", function() O.research = research_view(p) end)
  section("the windows on the screen", function()
    O.gui = {}
    for _, root in pairs(GUI_ROOTS) do
      local okg, g = pcall(function() return p.gui[root] end)
      if okg and g then
        local kids = {}
        for _, c in pairs(g.children) do
          local k = gui_tree(c, 1)
          if k then kids[#kids + 1] = k end
        end
        if #kids > 0 then O.gui[#O.gui + 1] = {root = root, children = kids} end
      end
    end
  end)
  section("the open window", function() O.opened = opened_detail(p) end)
  O.hovered = hovers
  -- the chat lines printed during this turn (counted, not by tick: a line printed on the tick one
  -- turn ends and the next begins belongs to one turn only)
  section("the chat", function()
    local okh, heard = pcall(remote.call, "toc_blind_play", "heard_since", p.index, 0)
    O.heard = {}
    if okh then for i = heard_before + 1, #heard do O.heard[#O.heard + 1] = heard[i] end end
  end)
  section("the new recipes", function()
    O.new_recipes = {}
    if recipes_before then
      local cats = hand_categories(p)
      for name in pairs(known_recipes(p)) do
        if not recipes_before[name] then
          lname("recipe", name)
          local r = p.force.recipes[name]
          local e = {name = name, hand = by_hand(r, cats)}
          if not e.hand then e.machines = machines_for(r); for _, m in pairs(e.machines) do lname("entity", m) end end
          O.new_recipes[#O.new_recipes + 1] = e
        end
      end
      table.sort(O.new_recipes, function(x, y) return x.name < y.name end)
    end
  end)
  if want_recipes then
    section("the crafting menu", function() O.recipes = crafting_menu(p) end)
    section("the recipes only machines make", function() O.machine_recipes = machine_recipes(p) end)
  end
  O.events = events
  section("the guide arrow", function() O.arrow = guide_arrow(p) end)
  section("the pins on your map", function()
    O.tags = {}
    for _, t in pairs(p.force.find_chart_tags(p.surface)) do
      local tag = {pos = rpos(t.position), text = t.text, distance = math.floor(dist(p.position, t.position)),
        compass = compass(t.position.x - p.position.x, t.position.y - p.position.y)}
      pcall(function() if t.icon then tag.icon = sig_path(t.icon) end end)
      O.tags[#O.tags + 1] = tag
    end
  end)
  -- your corpses, with what is in them (v0.14.1): where to go back for your things
  section("your corpses", function()
    O.corpses = {}
    for _, sf in pairs(game.surfaces) do
      for _, c in pairs(sf.find_entities_filtered{type = "character-corpse"}) do
        local mine = false
        pcall(function() mine = c.character_corpse_player_index == p.index end)
        if mine then
          local n = 0
          pcall(function() for _, it in pairs(c.get_inventory(defines.inventory.character_corpse).get_contents()) do n = n + it.count end end)
          O.corpses[#O.corpses + 1] = {pos = rpos(c.position), surface = sf.name, items = n,
            distance = sf == p.surface and math.floor(dist(p.position, c.position)) or nil,
            compass = sf == p.surface and compass(c.position.x - p.position.x, c.position.y - p.position.y) or nil}
        end
      end
    end
    if #O.corpses == 0 then O.corpses = nil end
  end)
  section("the alerts", function()
    O.alerts = {}
    for _, by_type in pairs(p.get_alerts{}) do
      for atype, list in pairs(by_type) do
        for _, al in pairs(list) do
          local a = {type = atype}
          pcall(function() if al.target and al.target.valid then a.entity = al.target.name; a.pos = rpos(al.target.position); lname("entity", al.target.name) end end)
          pcall(function() if al.message then a.message = al.message end end)
          O.alerts[#O.alerts + 1] = a
        end
      end
    end
  end)
  -- the victory screen (v0.14.4, round 12: the typical player saw only the chat and "Free play"):
  -- what the game showed, as it showed it, until the turn after it came
  section("the victory screen", function()
    local okv, v = pcall(remote.call, "toc_blind_play", "ending")
    if okv and v and v.tick >= turn_start - 60 then O.ending = v end
    if okv and v then O.won = {tick = v.tick, continuing = v.continuing, finished = v.finished} end
  end)
  section("what is around you", function() O.view = view(p) end)
  if want_map then section("the map", function() O.map = map_view(p, want_map) end) end
  O.names = names
  if #O.unreadable == 0 then O.unreadable = nil end
  return O
end

---------------------------------------------------------------------------
-- The turn loop
---------------------------------------------------------------------------
local function fingerprint()
  local p = player()
  local n = 0
  -- riding a rocket up, or aboard a platform, there is no character's inventory to count
  local i = inv()
  for _, it in pairs(i and i.get_contents() or {}) do n = n + it.count end
  return {tick = game.tick, x = round1(p.position.x), y = round1(p.position.y), items = n}
end

-- What may run while the character still rides a cargo pod (v0.14.3, round 11: a walk right after
-- arriving on Upcast, the pod still in flight, took the character into empty space): looking,
-- the mod's buttons, the research screen. Everything else waits for the pod to land, and says so.
local IN_POD_OK = {wait = true, look = true, hover = true, click = true, close = true, map = true,
  research = true, ["cancel-research"] = true, ["research-list"] = true, recipes = true}
local POD_MAX = 120 * 60
local pod_since -- tick an action began waiting for the pod

local function in_pod(p)
  local inside = false
  pcall(function() inside = p.cargo_pod ~= nil and p.cargo_pod.valid end)
  return inside
end

-- Morwen's open questions, by their buttons in the radio window (toc_ask_<q>_a)
local function asks_open(p)
  local out = {}
  pcall(function()
    local box = p.gui.screen.toc_radio.inner.toc_ask
    for _, c in pairs(box.children) do
      local q = c.name:match("^toc_ask_(%d+)_a$")
      if q then out[q] = true end
    end
  end)
  return out
end
local asks_before = {}

local function begin_turn()
  results, stopped, events, task, A, want_map, want_recipes, hovers = {}, nil, {}, nil, 1, false, false, {}
  turn_start = game.tick
  pod_since = nil
  asks_before = asks_open(player())
  final = T >= #turns
  if final then
    -- the log from here on is this turn's (play.py reports only the errors after this line)
    log("TOC-BLIND final turn begins")
    -- only the last turn is shown: remember what the player had already seen before it
    local p = player()
    local okh, heard = pcall(remote.call, "toc_blind_play", "heard_since", p.index, 0)
    heard_before = okh and #heard or 0
    recipes_before = known_recipes(p)
  end
end

local function end_turn()
  local p = player()
  pcall(function() p.walking_state = {walking = false, direction = defines.direction.north} end)
  pcall(function() p.mining_state = {mining = false} end)
  fps[#fps + 1] = fingerprint()
  if T >= #turns then
    local oko, text = pcall(function() return helpers.table_to_json(observe()) end)
    if not oko then
      -- the screen could not be read at all: say so, rather than leave the turn without an answer
      log("TOC-BLIND could not read the screen: " .. tostring(text))
      text = helpers.table_to_json({tick = game.tick, turn = T, turns = #turns, results = results, stopped = stopped, fps = fps,
        kit = payload.kit, unreadable = {{what = "the screen", err = tostring(text)}}})
    end
    helpers.write_file("blind/obs.json", text, false)
    log("TOC-BLIND done turn " .. T .. " at tick " .. game.tick)
    done = true
    script.finish_test(true)
    return
  end
  T = T + 1
  begin_turn()
end

-- An action failed. It stops the turn (what came after it usually needed it), unless the action
-- said "stop_on_fail": false; the actions left unplayed are listed, so the player knows.
local function failed(a, msg)
  fail(msg)
  if a and a.stop_on_fail == false then return false end
  local actions = turns[T] or {}
  local rest = {}
  for i = A + 1, #actions do
    local b = actions[i]
    local what = tostring(b["do"])
    if b["do"] == "wait" then what = "wait " .. tostring(b.seconds or 1) .. " s"
    elseif b.item or b.recipe or b.tech or b.button then what = what .. " " .. tostring(b.item or b.recipe or b.tech or b.button) end
    rest[#rest + 1] = what
  end
  stopped = "an action failed" .. (#rest > 0 and ("; not played: " .. table.concat(rest, ", ")) or "")
  return true
end

-- A death stops the turn (v0.14.1, round 10: a death went unnoticed and the walk went on from where
-- the player came back to life, 527 s later). Said as a player would see it: what, where, the corpse.
script.on_event(defines.events.on_pre_player_died, function(e)
  local p = game.get_player(e.player_index)
  if not (p and p.index == 1 and p.character) then return end
  local by
  pcall(function() if e.cause and e.cause.valid then by = e.cause.name; lname("entity", e.cause.name) end end)
  death = {tick = game.tick, pos = {x = p.character.position.x, y = p.character.position.y}, by = by,
    surface = p.character.surface.name}
end)

local function report_death()
  local d = death
  death = nil
  task = nil
  local p = player()
  local why = d.by and ((d.by == "locomotive" or d.by:find("wagon")) and ("hit by a train (a " .. d.by .. ")") or ("killed by the " .. d.by))
    or "killed"
  fail(string.format("you died at %s, %s. Everything you carried is in your corpse there; you came back at %s, %d s later",
    fmt(d.pos), why, fmt(p.position), math.floor((game.tick - d.tick) / 60)))
  stopped = "you died" .. ((#(turns[T] or {}) > A) and "; the rest of the turn was not played" or "")
  return end_turn()
end


local function step_turn()
  if death then return report_death() end
  local actions = turns[T] or {}
  -- a question of Morwen's asked during the turn stops it (v0.14.3, round 11: one came in the middle
  -- of a 444 s walk, and the player could not answer it before the walk ended)
  do
    local now = asks_open(player())
    for q in pairs(now) do
      if not asks_before[q] then
        asks_before = now
        pcall(function() player().walking_state = {walking = false, direction = defines.direction.north} end)
        if task and task.on_cap then pcall(task.on_cap) end
        stopped = "Morwen asked you something: her two answers are under her words in the radio window (\"click\" one, or say nothing)"
        return end_turn()
      end
    end
    asks_before = now
  end
  -- at most a few actions start per tick (instant ones run back to back)
  for _ = 1, 20 do
    if game.tick - turn_start > cap_ticks then
      if task and task.on_cap then pcall(task.on_cap) end
      stopped = string.format("the turn reached its limit of %d minutes of game time", cap_ticks / 3600)
      return end_turn()
    end
    if not task then
      local a = actions[A]
      if not a then return end_turn() end
      if in_pod(player()) and not IN_POD_OK[a["do"] or ""] then
        pod_since = pod_since or game.tick
        if game.tick - pod_since > POD_MAX then
          pod_since = nil
          if failed(a, "you are still in the cargo pod after 2 minutes: it hasn't landed") then return end_turn() end
          A = A + 1
          goto continue
        end
        return -- the pod is still coming down: next tick
      end
      if pod_since then
        warn(string.format("you were still in the cargo pod: \"%s\" waited %d s for it to land", tostring(a["do"]),
          math.floor((game.tick - pod_since) / 60)))
        pod_since = nil
      end
      local f = ACT[a["do"] or ""]
      local t, why
      if not f then
        why = "unknown action \"" .. tostring(a["do"]) .. "\" (see: play help)"
      else
        local okf
        okf, t, why = pcall(f, a)
        if not okf then why = "action " .. A .. " (" .. tostring(a["do"]) .. ") broke: " .. tostring(t); t = nil end
      end
      if not t then
        if failed(a, why or "that didn't work") then return end_turn() end
        A = A + 1
        goto continue
      end
      task = t
    end
    do
      local okf, r = pcall(task.step)
      if not okf then r = "it broke: " .. tostring(r) end
      if r == nil then return end -- still busy: next tick
      task = nil
      if r ~= true then
        pcall(function() player().walking_state = {walking = false, direction = defines.direction.north} end)
        pcall(function() player().mining_state = {mining = false} end)
        if failed(actions[A], r) then return end_turn() end
      end
      A = A + 1
    end
    ::continue::
  end
end

-- Kits, only for checking the harness itself (`play new GAME --kit NAME`): a game that starts with
-- them is not an honest one, and every observation says so.
local KITS = {
  ["harness-check"] = {
    items = {["assembling-machine-1"] = 2, ["steel-plate"] = 10, ["iron-gear-wheel"] = 20, pipe = 40,
      ["offshore-pump"] = 1, boiler = 1, ["steam-engine"] = 1, ["small-electric-pole"] = 10, inserter = 4,
      ["burner-inserter"] = 2, ["iron-chest"] = 2, coal = 150, ["stone-furnace"] = 2, ["iron-plate"] = 100, ["copper-plate"] = 50},
    research = {"steam-power", "electronics", "automation", "steel-processing", "logistic-science-pack", "engine", "fluid-handling"},
    -- a map pin with an item icon: in Factorio 2.x its SignalID has no type (it crashed the screen once)
    tags = {{dx = 12, dy = 0, text = "harness-check pin", icon = {name = "copper-ore"}}},
  },
}
-- the rail planner over a long way
KITS["rail-planner"] = {
  items = {rail = 1500, coal = 50},
  research = {"railway"},
}
KITS["circuits-and-trains"] = {
  items = {["small-electric-pole"] = 20, ["medium-electric-pole"] = 10, ["copper-cable"] = 20, ["constant-combinator"] = 2,
    ["decider-combinator"] = 2, ["arithmetic-combinator"] = 2, ["small-lamp"] = 4, inserter = 4, ["iron-chest"] = 2, coal = 200,
    rail = 100, ["train-stop"] = 2, ["rail-signal"] = 4, ["rail-chain-signal"] = 2, locomotive = 2, ["cargo-wagon"] = 1,
    ["steam-engine"] = 1, boiler = 1, ["offshore-pump"] = 1, pipe = 20, ["iron-plate"] = 50},
  research = {"steam-power", "electronics", "automation", "logistics", "circuit-network", "lamp", "railway",
    "automated-rail-transportation", "rail-signals", "electric-energy-distribution-1"},
}
-- stops and signals on each side of a track, a branch off its middle (tools/factorio/e2e_harness.py)
KITS["rail-geometry"] = {
  items = {rail = 600, ["train-stop"] = 12, ["rail-signal"] = 12, ["rail-chain-signal"] = 4},
  research = {"railway", "automated-rail-transportation", "rail-signals"},
}
-- machines built with a recipe and a turn (tools/factorio/e2e_harness.py, v0.14.3)
KITS["machines"] = {
  items = {["assembling-machine-2"] = 2, ["chemical-plant"] = 1, ["iron-chest"] = 7},
  research = {"automation-2", "oil-processing"},
}
local kit_tags -- a kit's map pins, put on the map once the ground there is charted
give_kit = function(name)
  local k = KITS[name]
  if not k then log("TOC-BLIND unknown kit " .. tostring(name)) return end
  local p = player()
  if k.tags then
    kit_tags = {}
    for _, t in pairs(k.tags) do
      kit_tags[#kit_tags + 1] = {position = {p.position.x + t.dx, p.position.y + t.dy}, text = t.text, icon = t.icon}
    end
  end
  for item, n in pairs(k.items) do p.insert{name = item, count = n} end
  for _, t in pairs(k.research) do
    local tech = p.force.technologies[t]
    if tech then
      for n, pre in pairs(tech.prerequisites) do pre.researched = true end
      tech.researched = true
    end
  end
end

script.on_event(defines.events.on_tick, function()
  if done then return end
  local p = player()
  -- dead: the game brings the player back after its respawn time (at most 30 s here)
  if death and p and p.valid and not p.character and game.tick - death.tick > 30 * 60 then
    pcall(function() p.ticks_to_respawn = nil end)
  end
  if not (p and p.valid and p.connected and p.character) then return end
  if not payload then
    local okp, err = pcall(function()
      payload = helpers.json_to_table(helpers.decode_string(script.test_arg))
    end)
    if not okp or type(payload) ~= "table" then
      log("TOC-BLIND bad test arg: " .. tostring(err))
      done = true
      script.finish_test(false)
      return
    end
    turns = payload.turns or {}
    if payload.cap_seconds then cap_ticks = payload.cap_seconds * 60 end
    if payload.kit then give_kit(payload.kit) end
    if #turns == 0 then turns = {{}} end
    begin_turn()
  end
  if kit_tags then
    for i = #kit_tags, 1, -1 do
      local okt, tag = pcall(p.force.add_chart_tag, p.surface, kit_tags[i])
      if okt and tag then table.remove(kit_tags, i) end
    end
    if #kit_tags == 0 or game.tick > 3600 then kit_tags = nil end
  end
  step_turn()
end)
