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

local function inv() return player().get_main_inventory() end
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
    if W.hops > 0 then
      return "you can't find a way there on foot (you got to " .. fmt(p.position) .. ", " .. string.format("%.0f", dist(p.position, W.goal)) .. " tiles short)"
    end
    return "you can't find a way there on foot"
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
  local list = p.surface.find_entities_filtered{position = pos, radius = 0.75}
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
  -- what is in the queue already (crafted first: the queue goes in order)
  queued_before, ahead_before = {}, 0
  for _, c in pairs(p.crafting_queue or {}) do
    queued_before[c.recipe] = (queued_before[c.recipe] or 0) + c.count
    ahead_before = ahead_before + c.count
  end
  local started = 0
  local okc, err = pcall(function() started = p.begin_crafting{count = n, recipe = name, silent = true} end)
  if not okc or started == 0 then
    local missing = {}
    for _, ing in pairs(rec.ingredients) do
      local have = ing.type == "item" and count(ing.name) or 0
      if have < ing.amount then missing[#missing + 1] = string.format("%s (have %d, need %d each)", ing.name, have, ing.amount) end
    end
    if #missing == 0 then missing[1] = "the ingredients" end
    return nil, "you can't craft " .. name .. ": not enough " .. table.concat(missing, ", ")
  end
  local t0 = game.tick
  if not a.wait then
    ok(string.format("queued %d × %s%s", started, name, started < n and (" (only enough for " .. started .. ")") or ""))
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
      ok(string.format("crafted %d × %s (%.0f s)%s%s", started, name, (game.tick - t0) / 60,
        started < n and (", only enough for " .. started) or "",
        W.ahead > 0 and string.format("; the %d crafts queued before them came first", W.ahead) or ""))
      return true
    end
  end}
end

local DIR4 = {"north", "east", "south", "west"}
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
  local dir = CARDINAL[a.dir or "north"]
  if not dir then return nil, "dir must be north, east, south or west" end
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
      local okx, x = pcall(build_extra, e)
      if okx and x then extra = "; " .. x end
      local facing = ""
      if e.supports_direction and e.type ~= "pipe" and e.type ~= "electric-pole" then facing = " facing " .. (DIR_NAME[e.direction] or "?") end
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

function ACT.research(a)
  local f = player().force
  local t = a.tech and f.technologies[a.tech]
  if not t then return nil, "there is no technology called \"" .. tostring(a.tech) .. "\"" end
  if t.researched then return nil, a.tech .. " is already researched" end
  if not t.enabled then return nil, a.tech .. " can't be researched (it is locked)" end
  for n, pre in pairs(t.prerequisites) do
    if not pre.researched then return nil, a.tech .. " needs " .. n .. " first" end
  end
  local trig = t.prototype.research_trigger
  if trig then
    local what = ""
    pcall(function()
      local it = trig.item and (type(trig.item) == "string" and trig.item or trig.item.name)
      what = " " .. (trig.count and (trig.count .. " ") or "") .. (it or trig.entity or "")
    end)
    local verb = ({["craft-item"] = "make", ["mine-entity"] = "mine", ["build-entity"] = "build"})[trig.type] or trig.type:gsub("-", " ")
    return nil, a.tech .. " isn't researched in labs: it completes by itself when you " .. verb .. what
  end
  for _, q in pairs(f.research_queue or {}) do
    if q.name == t.name then return nil, a.tech .. " is already in the research queue" end
  end
  local r = f.add_research(t)
  if not r then return nil, "the game didn't take " .. a.tech .. " into the research queue" end
  -- the research queue: what labs work on, in order (the harness never adds to it by itself)
  local q = {}
  for _, x in pairs(f.research_queue or {}) do q[#q + 1] = x.name end
  if #q <= 1 then ok("research chosen: " .. a.tech .. " (the labs work on it now)")
  else ok("research queued: " .. a.tech .. " (the queue is now: " .. table.concat(q, ", ") .. "; the labs work on the first)") end
  return {step = function() return true end}
end

function ACT.open(a)
  local e, why = target_entity(a, "at")
  if not e then return nil, why end
  return approach_then(e, "reach", {step = function()
    if not e.valid then return "it is gone" end
    if not e.operable then return "the " .. e.name .. " doesn't open" end
    player().opened = e
    if player().opened ~= e then return "the " .. e.name .. " doesn't open" end
    ok("opened " .. e.name .. " at " .. fmt(e.position))
    return true
  end})
end

local describe -- entity_detail, defined further down
function ACT.hover(a)
  if not a.at then return nil, "hover needs \"at\": [x, y]" end
  local pos = P(a.at)
  local p = player()
  if math.abs(pos.x - p.position.x) > VIEW_W or math.abs(pos.y - p.position.y) > VIEW_H then
    return nil, "that spot is off the screen"
  end
  local e = entity_at(pos, true)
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
      how = " — it needs no labs: it finished by itself because you " .. (verb and (verb .. " " .. (trig.count and (trig.count .. " ") or "") .. (it or trig.entity or "")) or "did what it asks")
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
-- (joined on one side or none), on anything else every free connection point.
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
  local free = {}
  for _, b in pairs(boxes) do
    for _, c in pairs(b.conns) do if not c.joined then free[#free + 1] = c.to end end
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

local function wire_reach(e)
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

local function entity_brief(e, p)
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

local function view(p)
  local s, pos = p.surface, p.position
  local area = {{pos.x - VIEW_W, pos.y - VIEW_H}, {pos.x + VIEW_W, pos.y + VIEW_H}}
  local V = {area = {rpos({x = area[1][1], y = area[1][2]}), rpos({x = area[2][1], y = area[2][2]})},
    resources = {}, trees = nil, rocks = {}, things = {}, groups = {}, texts = {}}
  local res, trees, by_name = {}, {n = 0}, {}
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
      V.groups[#V.groups + 1] = {name = name, n = g.n, from = rpos({x = g.x1, y = g.y1}), to = rpos({x = g.x2, y = g.y2}),
        status = g.status, custom_status = g.custom_status, open = g.open}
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
  -- water
  local water = s.count_tiles_filtered{area = area, collision_mask = "water_tile"}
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
        if o.valid and vis_ok and o.type ~= "text" and o.surface == s and o.render_mode == "game"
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
              V.texts[#V.texts + 1] = {text = o.text, pos = rpos(tp)}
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
          pcall(function() if trig.entity then e.trigger_entity = trig.entity; lname("entity", trig.entity) end end)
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

local function observe()
  local p = player()
  local O = {tick = game.tick, turn = T, turns = #turns, results = results, stopped = stopped, fps = fps, kit = payload.kit}
  O.player = {pos = rpos(p.position), surface = p.surface.name, reach = p.reach_distance,
    resource_reach = p.resource_reach_distance, health = p.character and math.floor(p.character.health) or nil}
  O.inventory = contents(inv())
  local okc, cs = pcall(function() return p.cursor_stack end)
  if okc and cs and cs.valid_for_read then O.cursor = {name = cs.name, count = cs.count}; lname("item", cs.name) end
  O.crafting = {queue = {}, progress = math.floor((p.crafting_queue_progress or 0) * 100)}
  for _, c in pairs(p.crafting_queue or {}) do
    if not c.prerequisite then O.crafting.queue[#O.crafting.queue + 1] = {recipe = c.recipe, count = c.count}; lname("recipe", c.recipe) end
  end
  O.research = research_view(p)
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
  O.opened = opened_detail(p)
  O.hovered = hovers
  -- the chat lines printed during this turn (counted, not by tick: a line printed on the tick one
  -- turn ends and the next begins belongs to one turn only)
  local okh, heard = pcall(remote.call, "toc_blind_play", "heard_since", p.index, 0)
  O.heard = {}
  if okh then for i = heard_before + 1, #heard do O.heard[#O.heard + 1] = heard[i] end end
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
  if want_recipes then O.recipes = crafting_menu(p); O.machine_recipes = machine_recipes(p) end
  O.events = events
  O.arrow = guide_arrow(p)
  O.tags = {}
  for _, t in pairs(p.force.find_chart_tags(p.surface)) do
    O.tags[#O.tags + 1] = {pos = rpos(t.position), text = t.text, icon = t.icon and (t.icon.type .. "/" .. t.icon.name) or nil,
      distance = math.floor(dist(p.position, t.position)), compass = compass(t.position.x - p.position.x, t.position.y - p.position.y)}
  end
  O.alerts = {}
  pcall(function()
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
  O.view = view(p)
  if want_map then O.map = map_view(p, want_map) end
  O.names = names
  return O
end

---------------------------------------------------------------------------
-- The turn loop
---------------------------------------------------------------------------
local function fingerprint()
  local p = player()
  local n = 0
  for _, it in pairs(inv().get_contents()) do n = n + it.count end
  return {tick = game.tick, x = round1(p.position.x), y = round1(p.position.y), items = n}
end

local function begin_turn()
  results, stopped, events, task, A, want_map, want_recipes, hovers = {}, nil, {}, nil, 1, false, false, {}
  turn_start = game.tick
  final = T >= #turns
  if final then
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
    helpers.write_file("blind/obs.json", helpers.table_to_json(observe()), false)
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

local function step_turn()
  local actions = turns[T] or {}
  -- at most a few actions start per tick (instant ones run back to back)
  for _ = 1, 20 do
    if game.tick - turn_start > cap_ticks then
      stopped = string.format("the turn reached its limit of %d minutes of game time", cap_ticks / 3600)
      return end_turn()
    end
    if not task then
      local a = actions[A]
      if not a then return end_turn() end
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
  },
}
give_kit = function(name)
  local k = KITS[name]
  if not k then log("TOC-BLIND unknown kit " .. tostring(name)) return end
  local p = player()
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
  step_turn()
end)
