-- The Old Company · signal ruins · Factorio 2.1 rail geometry
-- All numbers measured in the game: docs/rail-geometry-2.1.md.
-- * straight-rail: 2x2 pieces on odd centres; direction north (N-S) or east (E-W).
-- * signals: 1.5 tiles off the rail centre line, at k+0.5 along it, facing the
--   train they protect; right-hand running.
-- * passing loop 4 tiles north of an E-W line: an S-bend of 16 tiles each way.
local _lib_ok, LIB = pcall(require, "scripts.lib") -- for the Company keys (lib.keys)
local D = defines.direction

local geo = {}

-- Is this signal on a rail? (create_entity does not fail for a loose signal.)
function geo.attached(e)
  local ok, n = pcall(function() return #e.get_connected_rails() end)
  return ok and n > 0
end

function geo.line_ns(ctx, x, y1, y2)
  for y = y1, y2, 2 do ctx.rail("straight-rail", x, y, D.north) end
end

function geo.line_ew(ctx, y, x1, x2)
  for x = x1, x2, 2 do ctx.rail("straight-rail", x, y, D.east) end
end

-- Where a signal goes for a train travelling `travel` on a straight rail line.
-- For north/south traffic `line` is the rail's x and `along` the y; for east/
-- west traffic `along` is the x and `line` the rail's y.
local SIGNAL = {
  north = function(line, along) return line + 1.5, along + 0.5, D.south end,
  south = function(line, along) return line - 1.5, along + 0.5, D.north end,
  east = function(along, line) return along + 0.5, line + 1.5, D.west end,
  west = function(along, line) return along + 0.5, line - 1.5, D.east end,
}
geo.SIGNAL = SIGNAL

-- geo.signal(ctx, name, a, b, travel): (a, b) = (x of the line, y along) for
-- north/south, (x along, y of the line) for east/west.
function geo.signal(ctx, name, a, b, travel)
  local x, y, dir = SIGNAL[travel](a, b)
  local e = ctx.signal(name, x, y, dir)
  if e and not geo.attached(e) then
    log(("[toc signals] %s: signal at %s,%s is attached to no rail"):format(ctx.R.id, x, y))
    ctx.R.build_errors = (ctx.R.build_errors or 0) + 1
  end
  return e
end

-- A fixed block signal (locked, no lever): lets trains queue on an approach.
function geo.fixed_signal(ctx, name, a, b, travel)
  local x, y, dir = SIGNAL[travel](a, b)
  local e = ctx.fixed_signal(name, x, y, dir)
  if e and not geo.attached(e) then
    log(("[toc signals] %s: fixed signal at %s,%s is attached to no rail"):format(ctx.R.id, x, y))
    ctx.R.build_errors = (ctx.R.build_errors or 0) + 1
  end
  return e
end

-- The same position as a plain table, for solutions and tests.
function geo.signal_at(name, a, b, travel)
  local x, y, dir = SIGNAL[travel](a, b)
  return {name = name, x = x, y = y, dir = dir}
end

-- S-bend from an eastbound main line (y = my) up to a parallel track 4 north,
-- switching at the main straight centred on x = sx (odd). The parallel track's
-- first straight is at sx + 16.
function geo.bend_up_east(ctx, sx, my)
  ctx.rail("curved-rail-a", sx + 3, my, 4)
  ctx.rail("half-diagonal-rail", sx + 8, my - 2, 4)
  ctx.rail("curved-rail-a", sx + 13, my - 4, 12)
end

-- S-bend from a parallel track 4 north (last straight at x = lx) back down to
-- the main line, which it joins at the main straight centred on lx + 16.
function geo.bend_down_east(ctx, lx, my)
  ctx.rail("curved-rail-a", lx + 3, my - 4, 6)
  ctx.rail("half-diagonal-rail", lx + 8, my - 2, 6)
  ctx.rail("curved-rail-a", lx + 13, my, 14)
end

---------------------------------------------------------------------------
-- 4. Halfway Loop
---------------------------------------------------------------------------
-- Main single track on y = 1 (eastbound runs on it through the loop); the loop
-- is 4 tiles north (y = -3), westbound only. At each end a short spur 4 tiles
-- north lets westbound trains enter and leave, so the two ends never meet head
-- on outside the ruin. The ends carry fixed Company signals, outside the
-- lever area: only the middle of the line is the puzzle.
--
-- Shortened for the coast (apuesta, 18 Dec 2026, Claude, docs/acto3.md: the closed design laid
-- 562 tiles and the coast has 400): track from -199 to 199, end spurs at -161 and 141, fixed
-- signals at +-165, the Company's middle pair at -89, ghost trains from +-181 to -+185. Rails
-- sit on odd centres, so the page's round numbers move by one where they must.
-- o.box, o.dry, o.hints... (the Valley's copy) pass through.
function geo.halfway_loop_spec(o)
  local Y, N = 1, -3
  local W_JOIN, E_SWITCH = -161, 141      -- end spurs (west: last spur straight; east: switch)
  local L_SWITCH, L_END = -31, 15         -- the loop: switch straight, last loop straight
  local MID = -89                         -- the Company's split of the west single track
  local spec = {
    id = o.id, levers = o.levers, limit_s = o.limit_s, jam_s = o.jam_s, msgs = o.msgs,
    area = {{-170, -40}, {170, 40}},
    -- only this corridor is cleared and dried (the yard; the Valley's copy also has `dry`)
    footprint = {{-205, -9}, {205, 7}},
    box = o.box or {x = 0, y = -22},
    -- named places for the signal box's account of a failed test (engine.lua, place_words)
    places = {{-8, N, "loop"}, {MID, Y, "west-single"}, {80, Y, "east-single"},
      {-181, Y, "west-end"}, {181, N, "east-end"}},
    -- the test only passes if eastbound and westbound trains go by each other where the line is
    -- double (since 0.11.3, apuesta, 19 Dec 2026, Claude: round 9 took the middle signals away
    -- and the end signals alone ran the line one train at a time)
    must_pass = {a = "east", b = "west", x1 = L_SWITCH, x2 = L_END + 16, count = 3},
  }
  for _, k in ipairs({"dry", "hints", "hints_after", "hints_tech", "admits", "held"}) do spec[k] = o[k] end
  spec.build = function(ctx)
    geo.line_ew(ctx, Y, -199, 199)
    -- west spur: westbound trains leave on it
    geo.line_ew(ctx, N, -199, W_JOIN)
    geo.bend_down_east(ctx, W_JOIN, Y)
    -- east spur: westbound trains arrive on it
    geo.bend_up_east(ctx, E_SWITCH, Y)
    geo.line_ew(ctx, N, E_SWITCH + 16, 199)
    -- the passing loop
    geo.bend_up_east(ctx, L_SWITCH, Y)
    geo.line_ew(ctx, N, L_SWITCH + 16, L_END)
    geo.bend_down_east(ctx, L_END, Y)
    -- fixed end signals (outside the levers). Plain signals, not chain: a
    -- chain signal here would hold each train out until the whole middle is
    -- clear, so the Company's bad middle signals would never be tested.
    geo.fixed_signal(ctx, "rail-signal", -165, Y, "east")
    geo.fixed_signal(ctx, "rail-signal", 165, N, "west")
    -- the Company's four: the single track split in the middle, loop exits
    geo.signal(ctx, "rail-signal", MID, Y, "east")
    geo.signal(ctx, "rail-signal", MID, Y, "west")
    geo.signal(ctx, "rail-signal", 13, Y, "east")     -- main exit of the loop
    geo.signal(ctx, "rail-signal", -15, N, "west")    -- loop exit, westbound
  end
  spec.clue = function(ctx)
    ctx.sign({"toc-sig.clue-token"}, MID, Y + 6)
  end
  spec.reward = function(ctx)
    ctx.sign({"toc-sig.restored"}, 0, Y + 8)
    if o.reward then o.reward(ctx) end
  end
  spec.routes = {
    east = {spawn = {x = -181, y = Y}, dir = D.east, wagons = 2, path = {{x = 185, y = Y}}},
    west = {spawn = {x = 181, y = N}, dir = D.west, wagons = 2, path = {{x = -185, y = N}}},
  }
  -- Ghost trains are fast and reserve blocks far ahead, so two trains only
  -- meet in the middle when the westbound is already on the single track as
  -- the eastbound leaves: each pair sets out a second apart, west first.
  spec.timetable = {
    {0, "west"}, {1, "east"}, {30, "west"}, {31, "east"}, {60, "west"}, {61, "east"},
    {90, "west"}, {91, "east"}, {120, "west"}, {121, "east"}, {150, "west"}, {151, "east"},
  }
  -- what a player does: move the two middle signals to the loop entries
  spec.solution = {
    remove = {geo.signal_at("rail-signal", MID, Y, "east"), geo.signal_at("rail-signal", MID, Y, "west")},
    add = {geo.signal_at("rail-signal", -15, Y, "east"), geo.signal_at("rail-signal", 13, N, "west")},
  }
  return spec
end

---------------------------------------------------------------------------
-- 1. Hollow Cross Junction: the layout lives in hollow_cross_layout.lua
-- (rails, the two rusty bridge signals, routes, timetable, solution).
---------------------------------------------------------------------------
function geo.hollow_cross_spec(o)
  local ok, L = pcall(require, "scripts.signals.hollow_cross_layout")
  if not ok or type(L) ~= "table" then return nil end
  local spec = {
    id = o.id, levers = o.levers, limit_s = o.limit_s, jam_s = o.jam_s,
    area = L.area, box = L.box, timetable = L.timetable,
  }
  -- What differs by layout: "elevated" (the bridge, with elevated rails) or "ground" (without
  -- them: no Space Age). A new ruin takes the layout this game can build (L.layout); a ruin keeps
  -- the one it was built with (R.layout): engine.adopt calls spec.use on loading.
  local variants = {[L.layout] = L}
  local function variant(layout)
    if layout ~= "elevated" and layout ~= "ground" then return nil end
    variants[layout] = variants[layout] or L.make(layout == "elevated")
    return variants[layout]
  end
  function spec.use(layout)
    local V = variant(layout)
    if not V then return end
    spec.layout, spec.routes, spec.solution, spec.places, spec.route_keys =
      V.layout, V.routes, V.solution, V.places, V.route_keys
    local msgs = o.msgs
    if msgs and V.hint20 then
      msgs = {}
      for k, v in pairs(o.msgs) do msgs[k] = v end
      msgs.hint20 = V.hint20
    end
    spec.msgs = msgs
  end
  spec.use(L.layout)
  -- the whole build (track runs far beyond the lever area), to clear the ground
  local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
  local rails = {}
  for _, r in ipairs(L.rails) do rails[#rails + 1] = r end
  if o.reward_rails ~= false then for _, r in ipairs(L.reward_rails or {}) do rails[#rails + 1] = r end end
  for _, r in ipairs(rails) do
    x1, y1 = math.min(x1, r[2]), math.min(y1, r[3])
    x2, y2 = math.max(x2, r[2]), math.max(y2, r[3])
  end
  spec.footprint = {{math.min(x1 - 4, L.box.x - 3), y1 - 4}, {x2 + 4, y2 + 4}}
  spec.build = function(ctx)
    local V = variant(spec.layout)
    for _, r in ipairs(V.rails) do ctx.rail(r[1], r[2], r[3], r[4]) end
    for _, s in ipairs(V.company_signals) do
      local e = ctx.signal(s[1], s[2], s[3], s[4], s[5] == "elevated")
      if e and not geo.attached(e) then ctx.R.build_errors = (ctx.R.build_errors or 0) + 1 end
    end
  end
  -- Loading a save. A ruin built before v0.14.9 has no R.layout: with elevated rails it was built
  -- whole; without them its ramp, bridge and Company signals could not be placed (a stub of branch
  -- to y=-31, a run of track east on y=1 that nothing reached, and a ghost train for the branch
  -- with nowhere to go: the ruin could never wake). The same if a game built with elevated rails
  -- is loaded without them (the game takes up the bridge). A ruin still asleep then gets the
  -- ground layout's branch and signals, and loses the run east; one already awake keeps what it
  -- has. A ground ruin loaded with elevated rails keeps its ground track (engine.adopt).
  spec.migrate = function(ctx)
    local R = ctx.R
    if L.elevated or R.layout == "ground" then
      R.layout = R.layout or L.layout
      return
    end
    if R.state == "awake" then R.layout = "ground" return end
    local G = variant("ground")
    local s = ctx.surface
    local keep = {}
    for _, e in pairs(R.entities) do
      if e.valid and e.type == "straight-rail" and math.abs(e.position.y - (R.oy + 1)) < 0.5
          and e.position.x > R.ox + 31 then
        e.destroy()
      elseif e.valid then
        keep[#keep + 1] = e
      end
    end
    R.entities = keep
    local function here(p, filter)
      filter.area = {{p.x - 0.1, p.y - 0.1}, {p.x + 0.1, p.y + 0.1}}
      return s.count_entities_filtered(filter) > 0
    end
    for _, r in ipairs(G.rails) do
      if not here(ctx.at(r[2], r[3]), {name = r[1]}) then ctx.rail(r[1], r[2], r[3], r[4]) end
    end
    -- the Company's signals: none that stands on no track (the bridge's, if the game left them)
    local kept = {}
    for _, e in pairs(R.company_signals or {}) do
      if e.valid and geo.attached(e) then kept[#kept + 1] = e elseif e.valid then e.destroy() end
    end
    R.company_signals = kept
    for _, c in ipairs(G.company_signals) do
      if not here(ctx.at(c[2], c[3]), {type = {"rail-signal", "rail-chain-signal"}}) then
        local e = ctx.signal(c[1], c[2], c[3], c[4])
        if e and not geo.attached(e) then R.build_errors = (R.build_errors or 0) + 1 end
      end
    end
    R.layout = "ground"
    R.migrated = game.tick
  end
  spec.clue = function(ctx)
    local c = L.clue
    if c then
      ctx.sprite("item/cargo-wagon", c.x, c.y, 2.6, 0.31, {0.45, 0.32, 0.22, 0.95})
      ctx.sign({"toc-sig.clue-wagon"}, c.x, c.y + 3.5)
    end
  end
  spec.reward = function(ctx)
    if o.reward_tech then
      -- behind a Company key: it comes back through the key (scripts/keys.lua)
      local keys = LIB and LIB.keys -- set by control.lua
      if not (keys and keys.grant(o.reward_tech)) then
        pcall(function()
          local t = game.forces["player"].technologies[o.reward_tech]
          if t then t.enabled = true; t.researched = true end
        end)
      end
    end
    if o.reward_rails ~= false then
      for _, r in ipairs(L.reward_rails or {}) do ctx.rail(r[1], r[2], r[3], r[4]) end
    end
    if L.reward_label and o.reward_rails ~= false then ctx.sign({"toc-sig.restored"}, L.reward_label.x, L.reward_label.y) end
  end
  return spec
end

return geo
