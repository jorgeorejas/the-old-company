-- Act goals (apuesta, 17 Dec 2026, Claude, after round-3 blind playtests found act II "almost
-- unplayable blind"; slice 2 of the build order in docs/prototipo.md). When the incline wakes
-- (since 0.9.8; it waited for the start guide's end note before), a window of its own, in the
-- guide's place, leads through act II one goal at a time, with the guide's arrow and
-- map pin and a live progress line (stage, what the goods shed is short of, Trust). A goal
-- already done is skipped, and the count says so ("goals 7, 8 done earlier", since 0.9.9); the
-- window closes a minute after the last one. Act II ends here, once, when every goal is done
-- (since 0.9.9; the Maestro Pit said so before, with goals still open). It never names the
-- piece a ruin is missing. Words: locale/*/goals.cfg, section [toc-goals]. Off with the
-- per-player setting toc-goals, apart from toc-guide: turning the tutorial off still leaves
-- the goals.
local lib = require("scripts.lib")
local MESSAGES = require("scripts.radio-messages")
local L = require("layout-act2")
local L1 = require("layout")
local G = require("scripts.guide")
local village = require("scripts.act2.village")
local works = require("scripts.act2.works")
local sig = require("scripts.signals.engine")
local maestro = require("scripts.act2.maestro")
local L3 = require("layout-act3")
local L4 = require("layout-act4")
local LE = require("layout-epilogue")

local GO = {}

local GRINDLE, KESSICK = L.village, L.low_kessick
local END_SECONDS = 60

local function vstate(id) return village.state(id) end

local function shed(d) return {x = d.depot.x, y = d.depot.y + 2, r = 14} end

local function ruin_at(id)
  for _, r in pairs(L.ruins) do
    if r.id == id then return {x = r.x, y = r.y, r = math.max(G.HERE_MIN, math.min(r.w, r.h) / 2)} end
  end
end

local function sig_ruin(id)
  local ok, rs = pcall(sig.ruins)
  return ok and rs and rs[id] or nil
end
local function hollow_cross() return sig_ruin("hollow-cross") end

local function nl(lines)
  local out = {""}
  for i, l in ipairs(lines) do
    if i > 1 then out[#out + 1] = "\n" end
    out[#out + 1] = l
  end
  return out
end

-- Live lines for a village: its stage and what the next one takes, the shed, the Trust.
local function village_lines(d)
  local v = vstate(d.id)
  return {
    {"toc-goals.village-line", {"toc-place." .. d.id}, v.stage, village.grow_text(d.id)},
    {"toc-goals.shed-line", village.wants_text(d.id)},
    {"toc-goals.trust-line", village.trust()},
  }
end

-- How long the village still takes to grow, at its rate with a stocked shed, and something to do
-- meanwhile (apuesta, 18 Dec 2026, Claude: round 6 found the two 20-minute waits of stages 1 and
-- 2 felt like waiting; the numbers stay, the goal says how long and what else there is).
local function wait_lines(d, meanwhile)
  local l = village_lines(d)
  local g = village.growth(d.id)
  if g then
    local per = village.vrate(vstate(d.id), g.good)
    local left = math.max(0, g.need - g.used)
    l[#l + 1] = {"toc-goals.wait-line", math.ceil(left / per), g.next, per, village.item_name(g.good)}
  end
  if meanwhile then l[#l + 1] = meanwhile() end
  return l
end

-- The "meanwhile" lines say only what is still to do (apuesta, 18 Dec 2026, Claude: round 8
-- read "research Automated rail transportation" long after it was researched and the line ran).
local function researched(name)
  local ok, r = pcall(function() return game.forces["player"].technologies[name].researched end)
  return ok and r
end
local function puzzles_left()
  local R = hollow_cross()
  return not lib.is_awake("maestro"), not (R == nil or R.state == "awake")
end
local function meanwhile_bricks()
  local maestro_left, hc_left = puzzles_left()
  local m = ruin_at("maestro")
  local d, dir = math.floor(lib.dist(GRINDLE, m) / 10 + 0.5) * 10, {"toc-remind.dir-" .. village.compass(GRINDLE, m)}
  if maestro_left and hc_left then return {"toc-goals.meanwhile-bricks", d, dir} end
  if maestro_left then return {"toc-goals.meanwhile-maestro", d, dir} end
  if hc_left then return {"toc-goals.meanwhile-hollowcross"} end
  return nil
end
local function meanwhile_coal()
  if village.rail_total() > 0 then return meanwhile_bricks() end
  if researched("automated-rail-transportation") then return {"toc-goals.meanwhile-line"} end
  return {"toc-goals.meanwhile-coal"}
end

local function used(g)
  local n = 0
  for _, d in ipairs(village.DEFS) do n = n + (vstate(d.id).used[g] or 0) end
  return n
end

local function grow_need(stage)
  local gr = village.STAGES[stage] and village.STAGES[stage].grow
  return gr and gr.used or 0
end

-- Pins with an icon (apuesta, 17 Dec 2026, Claude, after the round-4 blind playtests):
-- the old line from Ermita Halt across the causeway marked with rails, as the way to lay a
-- railway to the villages; Cwm Doran's coal, stone and iron for Grindle Row's coal and bricks.
local RAIL = {type = "item", name = "rail"}
local function old_line_pins()
  local c = L1.causeway
  return {
    {x = L1.halt.x, y = L1.halt.y, icon = RAIL},
    {x = c.from.x, y = c.from.y, icon = RAIL},
    {x = c.to.x, y = c.to.y, icon = RAIL},
  }
end
local function doran_pins(names)
  return function()
    local out = {}
    for _, r in ipairs(L.resources) do
      for _, n in ipairs(names) do
        if r.name == n then out[#out + 1] = {x = r.x, y = r.y, icon = {type = "item", name = n}} end
      end
    end
    return out
  end
end

-- Low Kessick's bricks: once it wants them (its stage 2), the stone nearest it is pinned too
-- (apuesta, 17 Dec 2026, Claude: a round-5 playtest found no stone near Low Kessick).
local function with_kessick_stone(pins)
  return function(player)
    local out = pins and pins(player) or {}
    local st = KESSICK.stone
    if st and vstate(KESSICK.id).stage == 2 then
      out[#out + 1] = {x = st.x, y = st.y, icon = {type = "item", name = "stone"}}
    end
    return out
  end
end

local function halt(d) return {x = d.halt.x, y = d.halt.y, r = village.HALT_R} end

-- Each goal: id (locale key), text parameters, where it points, research it lists and ticks
-- off, live progress lines and when it is done.
GO.GOALS = {
  -- trains are the way over this distance once Railway is back (the incline gave it)
  {id = "grindle", params = function() return {{"technology-name.railway"}} end, target = function() return shed(GRINDLE) end, reveal = {"grindle"},
   pins = old_line_pins,
   done = function() local v = vstate(GRINDLE.id) return v.first_seen ~= nil or v.first_delivery ~= nil end},
  {id = "coal", params = function() return {grow_need(1)} end, target = function() return shed(GRINDLE) end,
   pins = doran_pins({"coal", "stone", "iron-ore"}),
   lines = function() return wait_lines(GRINDLE, meanwhile_coal) end,
   done = function() return vstate(GRINDLE.id).stage >= 2 end},
  {id = "bricks", params = function() return {grow_need(2)} end, target = function() return shed(GRINDLE) end,
   pins = doran_pins({"coal", "stone"}),
   techs = {"toc-company-bakery"},
   lines = function() return wait_lines(GRINDLE, meanwhile_bricks) end,
   done = function() return vstate(GRINDLE.id).stage >= 3 end},
  {id = "lowkessick", reveal = {"lowkessick"}, target = function() return shed(KESSICK) end,
   lines = function() return village_lines(KESSICK) end,
   done = function() return vstate(KESSICK.id).stage >= 2 end},
  {id = "bread", target = function() return shed(GRINDLE) end,
   pins = with_kessick_stone(),
   techs = {"toc-company-bakery", "toc-company-cannery"},
   lines = function()
     local l = village_lines(GRINDLE)
     table.insert(l, 1, {"toc-goals.bread-line", used("toc-bread"), used("toc-tins")})
     return l
   end,
   done = function() return used("toc-bread") > 0 and used("toc-tins") > 0 end},
  -- trains matter in act II (apuesta, 17 Dec 2026, Claude, after the round-5 blind playtests):
  -- stage 3 uses nearly a full backpack of coal and bricks every half hour, and the Halts
  -- unload trains into the sheds
  -- since 0.9.10 it says train stops need Automated rail transportation (round 6 drove a wagon
  -- to the Halt with no stop), lists that research, and rings the Halt zone on the ground
  {id = "rail", params = function()
     return {village.rate(3, "coal"), village.rate(3, "stone-brick"), village.RAIL_GOAL, village.HALT_R}
   end,
   techs = {"automated-rail-transportation"},
   open = function() village.show_halt_zones() end,
   target = function() return halt(GRINDLE) end,
   pins = with_kessick_stone(doran_pins({"coal", "stone"})),
   lines = function()
     local l = village_lines(GRINDLE)
     table.insert(l, 1, {"toc-goals.rail-line", village.rail_total(), village.RAIL_GOAL})
     return l
   end,
   done = function() return village.rail_total() >= village.RAIL_GOAL end},
  {id = "hollowcross", reveal = {"hollowcross"}, pins = with_kessick_stone(),
   target = function()
     local R = hollow_cross()
     if R and R.box and R.box.valid then return {x = R.box.position.x, y = R.box.position.y, r = 30} end
     local o = L.hollowcross_origin
     return {x = o.x + 70, y = o.y, r = 30}
   end,
   done = function() local R = hollow_cross() return R ~= nil and R.state == "awake" end},
  {id = "bridge", reveal = {"bridge"}, pins = with_kessick_stone(), params = function() return {L.south.bridge.cost} end,
   target = function() local b = L.south.bridge.board return {x = b.x + 0.5, y = b.y + 0.5, r = 8} end,
   lines = function() return {{"toc-goals.trust-of", village.trust(), L.south.bridge.cost}} end,
   done = function() return works.state(L.south.bridge.id).state ~= "broken" end},
  -- Tallyman's Crossing in Emsbach, past the bridge (since 0.9.10, apuesta, 18 Dec 2026, Claude).
  -- A save that could not place it (its track was built over) has nothing to wake: done.
  {id = "tallymans", reveal = {L.tallymans.id}, pins = with_kessick_stone(),
   target = function()
     local R = sig_ruin(L.tallymans.id)
     if R and R.box and R.box.valid then return {x = R.box.position.x, y = R.box.position.y, r = 30} end
     local o = L.tallymans.origin
     return {x = o.x - 20, y = o.y - 22, r = 30}
   end,
   done = function() local R = sig_ruin(L.tallymans.id) return R == nil or R.state == "awake" end},
  {id = "maestro", reveal = {"maestro"}, pins = with_kessick_stone(), target = function() return ruin_at("maestro") end,
   lines = function()
     local R = storage.ruins and storage.ruins.maestro or {}
     local n = #maestro.SHIFTS
     return {{"toc-goals.shifts", math.max(0, math.min((R.shift or 1) - 1, n)), n}}
   end,
   done = function() return lib.is_awake("maestro") end},
}

-- Ruins the radio names get a pin on the map the first time it names them (apuesta, 18 Dec 2026,
-- Claude, after blind round 8: Morwen named Tallyman's, Hollow Cross and the coast long before a
-- goal pinned them, and the veteran had to guess where they were). Radio entries say which with
-- `pin` (scripts/radio-messages.lua, scripts/signals/radio.lua). A pin goes once its ruin wakes.
local SIGNAL = {type = "item", name = "rail-signal"}
GO.PINS = {
  hollowcross = {icon = SIGNAL,
    at = function()
      local R = hollow_cross()
      if R and R.box and R.box.valid then return R.box.position end
      local o = L.hollowcross_origin
      return {x = o.x + 70, y = o.y}
    end,
    done = function() local R = hollow_cross() return R ~= nil and R.state == "awake" end},
  [L.tallymans.id] = {icon = SIGNAL,
    at = function()
      local R = sig_ruin(L.tallymans.id)
      if R and R.box and R.box.valid then return R.box.position end
      local o = L.tallymans.origin
      return {x = o.x - 20, y = o.y - 22}
    end,
    done = function() local R = sig_ruin(L.tallymans.id) return R ~= nil and R.state == "awake" end},
  maestro = {icon = {type = "item", name = "constant-combinator"},
    at = function() local r = ruin_at("maestro") return {x = r.x, y = r.y} end,
    done = function() return lib.is_awake("maestro") end},
  -- "The coast is open" (m26): the end of Tallyman's line, signed "To the coast"
  -- gone once its goal is: the player has crossed to Saltmouth (since 0.11.3; round 9 still had
  -- it on the map at the end of act III)
  coast = {icon = {type = "item", name = "rail"},
    at = function() local o = L.tallymans.origin return {x = o.x + 97, y = o.y - 3} end,
    done = function() return storage.act3 ~= nil and storage.act3.entered ~= nil end},
}

-- Called after a radio message is delivered (control.lua, lib.on_deliver).
function GO.on_deliver(id, msg)
  if not (msg and msg.pin) then return end
  storage.radio_pins = storage.radio_pins or {}
  for _, pid in pairs(msg.pin) do
    if GO.PINS[pid] and not storage.radio_pins[pid] then storage.radio_pins[pid] = {since = game.tick} end
  end
end

-- Once a second: place the radio's pins once the ground is charted; drop them once awake.
local function radio_pins()
  if not storage.radio_pins then
    -- a save from before 0.10.1: the places already named get their pins now
    storage.radio_pins = {}
    for id in pairs(storage.radio and storage.radio.sent or {}) do
      local msg = MESSAGES[id]
      if msg and msg.pin then GO.on_deliver(id, msg) end
    end
  end
  local pins = storage.radio_pins
  local surface = lib.surface()
  local force = game.forces["player"]
  if not (surface and force) then return end
  for pid, P in pairs(pins) do
    local spec = GO.PINS[pid]
    if spec and not P.gone then
      local okd, done = pcall(spec.done)
      if okd and done then
        P.gone = true
        if P.tag and P.tag.valid then P.tag.destroy() end
        P.tag = nil
      elseif not P.placed then
        -- placed once; a pin the player deletes from the map stays deleted
        local oka, at = pcall(spec.at)
        if oka and at then
          if not P.charted then
            P.charted = true
            pcall(force.chart, surface, {{at.x - 16, at.y - 16}, {at.x + 16, at.y + 16}})
          else
            local okt, tag = pcall(force.add_chart_tag, surface, {position = {at.x, at.y}, icon = spec.icon})
            if okt and tag then P.tag = tag P.placed = true end
          end
        end
      end
    end
  end
end

local function state()
  storage.goals = storage.goals or {players = {}, history = {}, revealed = {}}
  storage.goals.early = storage.goals.early or {}
  return storage.goals
end

local function wanted(player)
  local ok, v = pcall(function() return player.mod_settings["toc-goals"].value end)
  return not ok or v ~= false
end

local function frame(player)
  local screen = player.gui.screen
  local f = screen.toc_goals
  local at
  if f and f.valid then
    if f.inner and f.inner.news and f.head and f.head.toc_goals_next then return f end
    -- a window from before v0.9.8's news line: rebuild it where it was
    at = f.location
    f.destroy()
  end
  f = lib.add_el(screen, {type = "frame", name = "toc_goals", direction = "vertical"})
  local head = lib.add_el(f, {type = "flow", name = "head", direction = "horizontal"})
  lib.add_el(head, {type = "label", name = "title", caption = {"toc-goals.title"}, style = "frame_title"})
  local drag = lib.add_el(head, {type = "empty-widget", name = "drag", style = "draggable_space_header"})
  pcall(function()
    drag.style.horizontally_stretchable = true
    drag.style.height = 24
    drag.style.minimal_width = 24
    drag.drag_target = f
  end)
  lib.add_el(head, {type = "label", name = "count", caption = ""})
  -- act III: show another open goal (since 0.11.3: every open goal's words can be read)
  local nxt = lib.add_el(head, {type = "button", name = "toc_goals_next", caption = {"toc-goals.next"},
    tooltip = {"toc-goals.next-tip"}})
  pcall(function() nxt.visible = false nxt.style.left_margin = 8 nxt.style.height = 24 nxt.style.top_margin = 0 nxt.style.padding = {0, 8} end)
  local inner = lib.add_el(f, {type = "frame", name = "inner", direction = "vertical", style = "inside_shallow_frame_with_padding"})
  -- what the incline gave back, for a while after it wakes (the start guide closes then)
  local news = lib.add_el(inner, {type = "label", name = "news", caption = ""})
  G.style_text(news, {0.55, 0.9, 0.45})
  pcall(function()
    news.style.bottom_margin = 6
    news.visible = false
  end)
  local body = lib.add_el(inner, {type = "label", name = "body", caption = ""})
  local lines = lib.add_el(inner, {type = "label", name = "lines", caption = ""})
  local list = lib.add_el(inner, {type = "label", name = "list", caption = ""})
  local where = lib.add_el(inner, {type = "label", name = "where", caption = ""})
  G.style_text(body)
  G.style_text(lines, {0.95, 0.8, 0.55})
  G.style_text(list)
  G.style_text(where, {0.7, 0.7, 0.7})
  pcall(function()
    lines.style.top_margin = 4
    list.style.top_margin = 4
    where.style.top_margin = 4
    head.count.style.left_margin = 8
    head.count.style.top_margin = 2
  end)
  pcall(function()
    if at then f.location = at return end
    local scale = player.display_scale
    -- where the start guide stands, right of the radio (at 440 the radio's Map and close
    -- buttons went under it at a small UI scale)
    f.location = {x = math.floor(480 * scale), y = math.floor(110 * scale)}
  end)
  return f
end

local function hide(player, P)
  local f = player.gui.screen.toc_goals
  if f and f.valid then f.destroy() end
  G.clear_marks(P)
end

---------------------------------------------------------------------------
-- Act III chapter (slice 8, v0.11.0; apuesta, 18 Dec 2026, Claude, docs/acto3.md «Guía»). Not a
-- row of steps: the act's open goals in one list, in the same window. The current goal (the
-- nearest one not done or blocked, kept until it is done) has the arrow and the map pin; done
-- goals carry a check mark; blocked goals are grey with what opens them. Optional goals only
-- come up when no other is open. After 8 minutes near Halfway Loop's signal box with the loop
-- still asleep, the goal points at the box and says to hover it (never which signal).
---------------------------------------------------------------------------
local ORRIN, MARROW, EBB, THORN
for _, d in ipairs(L3.villages) do
  if d.id == "orrin" then ORRIN = d elseif d.id == "marrow" then MARROW = d elseif d.id == "ebbwater" then EBB = d
  elseif d.id == "thornfell" then THORN = d end
end
-- Slice 9 (act III oil, v0.11.1; apuesta, 18 Dec 2026, Claude): the wells, the quay and Ebbwater.
-- A goal whose ruin needs a research is grey until it is researched ("Needs research: X").
local function researched(name)
  local t = game.forces["player"].technologies[name]
  return t ~= nil and t.researched
end
local function needs(name)
  if not researched(name) then return {"toc-goals.a3-blocked-tech", name} end
end
local function ruin_awake(id) return storage.ruins and storage.ruins[id] and storage.ruins[id].state == "awake" end
local function ruin_built(id) return storage.ruins and storage.ruins[id] and storage.ruins[id].built end
local function gap_target(lay) return function() return {x = lay.gap.x, y = lay.gap.y, r = 10} end end
local HL = L3.halfway
local NUDGE_S, NUDGE_R = 8 * 60, 60
local COAST_X = L3.viaduct.from.x - 20 -- the viaduct's west end, and a little before it

local function halfway() return sig_ruin(HL.id) end
local function halfway_box()
  local R = halfway()
  if R and R.box and R.box.valid then return {x = R.box.position.x, y = R.box.position.y, r = 14} end
  local o = HL.origin
  return {x = o.x, y = o.y + 16, r = 14}
end
-- awake, or never placed (an older save had built on its track): nothing to wake
local function halfway_done() local R = halfway() return R == nil or R.state == "awake" end
local function a3() return storage.act3 or {} end
local function heard_m28()
  local R = storage.radio
  return R and R.sent and (R.sent.m28a or R.sent.m28b or R.sent.m28c) or false
end

local function a3_village_lines(d)
  local l = village_lines(d)
  local q = village.quirk_text(d.id)
  if q ~= "" and vstate(d.id).first_delivery then l[#l + 1] = q end
  return l
end

local function any_stage(n)
  for _, d in ipairs(village.DEFS) do
    local v = vstate(d.id)
    if v.built and not village.asleep(d.id) and v.stage >= n then return true end
  end
  return false
end

local function orrin_pins()
  local out = {}
  for _, p in ipairs(L3.orrin_branch) do out[#out + 1] = {x = p[1], y = p[2], icon = RAIL} end
  for _, r in ipairs(L.south.resources) do
    if r.name == "coal" and r.x > 1400 then out[#out + 1] = {x = r.x, y = r.y, icon = {type = "item", name = "coal"}} end
  end
  return out
end

-- Slice 10 (act III close, v0.11.2; apuesta, 18 Dec 2026, Claude): the ore staithe and Thornfell.
local SL = L3.staithe
local TC = L3.thornfell_causeway
local function staithe() return storage.ruins and storage.ruins[SL.id] or {} end
local function quay_done() return ruin_awake(L3.quay.id) or not ruin_built(L3.quay.id) end
local function heard(id)
  local R = storage.radio
  return R ~= nil and ((R.sent and R.sent[id]) or (R.queued and R.queued[id])) and true or false
end
local function causeway_done() return village.work_done(TC.id) end
local function staithe_pins()
  local out = {}
  for _, b in ipairs(SL.bunkers) do out[#out + 1] = {x = b.x, y = b.y, icon = {type = "item", name = "iron-ore"}} end
  for _, r in ipairs(L.resources) do
    if r.name == "iron-ore" then out[#out + 1] = {x = r.x, y = r.y, icon = {type = "item", name = "iron-ore"}} end
  end
  return out
end

GO.ACT3 = {
  {id = "a3-cross", reveal = {"viaduct"},
   target = function() local v = L3.viaduct return {x = v.to.x + 6, y = v.to.y, r = 10} end,
   pins = function()
     local out = {}
     for _, p in ipairs(L3.old_rail) do out[#out + 1] = {x = p[1], y = p[2], icon = RAIL} end
     return out
   end,
   done = function() return a3().entered ~= nil end},
  {id = "a3-halfway", reveal = {HL.id}, nudge = true,
   techs = {"automated-rail-transportation"},
   target = halfway_box,
   done = halfway_done},
  {id = "a3-orrin", reveal = {"orrin"}, params = function() return {village.HALT_R} end,
   blocked = function() if not halfway_done() then return {"toc-goals.a3-blocked-halfway"} end end,
   techs = {"automated-rail-transportation"},
   target = function() return halt(ORRIN) end,
   pins = orrin_pins,
   lines = function() return a3_village_lines(ORRIN) end,
   done = function() return heard_m28() or (a3().first_orrin_train ~= nil) end},
  -- the wells and the quay: done when awake, or never built (an older save had built there)
  {id = "a3-wells", reveal = {"ebbwater-wells"}, nudge = "toc-goals.a3-nudge-gap",
   blocked = function() return needs("oil-gathering") end,
   techs = {"oil-gathering"}, chain = true,
   target = gap_target(L3.wells),
   done = function() return ruin_awake(L3.wells.id) or not ruin_built(L3.wells.id) end},
  -- since 0.11.3 (apuesta, 19 Dec 2026, Claude, docs/acto3.md «Tras la novena ronda»): the quay
  -- needs the Ebbwater Wells' drawing (the Marsh wells patent brings back the Company's light oil
  -- cracking) and Oil processing, not Advanced oil processing (all of blue science: round 9 met
  -- it as a cliff, only visible on hover). Advanced oil processing still does it too.
  {id = "a3-quay", reveal = {"orrin-quay"}, nudge = "toc-goals.a3-nudge-gap",
   blocked = function()
     if not (researched("toc-patent-marsh-wells") or researched("advanced-oil-processing")) then
       return {"toc-goals.a3-blocked-wells"}
     end
     return needs("oil-processing")
   end,
   techs = {"oil-processing", "toc-patent-marsh-wells"},
   target = gap_target(L3.quay),
   done = function() return ruin_awake(L3.quay.id) or not ruin_built(L3.quay.id) end},
  -- the act's close: three colliers loaded full at the ore staithe (the tide, not the clock)
  {id = "a3-staithe", reveal = {"staithe"}, nudge = "toc-goals.a3-nudge-staithe",
   params = function() return {SL.wake_ships, SL.hold} end,
   blocked = function()
     if not (quay_done() and halfway_done()) then return {"toc-goals.a3-blocked-quay"} end
   end,
   target = function() return {x = SL.tipple.x, y = SL.tipple.y, r = 12} end,
   pins = staithe_pins,
   lines = function()
     local S = staithe()
     local ore = 0
     for _, b in ipairs(S.bunkers or {}) do
       if b.valid then ore = ore + b.get_inventory(defines.inventory.chest).get_item_count("iron-ore") end
     end
     return {{"toc-goals.staithe-line", S.streak or 0, SL.wake_ships, ore, 2 * SL.hold, math.floor(S.spilled_total or 0)}}
   end,
   done = function() return ruin_awake(SL.id) or not ruin_built(SL.id) end},
  {id = "a3-marrow", optional = true, grows = true, reveal = {"marrow"},
   params = function() return {MARROW.books.every_min, math.floor(MARROW.books.bonus * 100 + 0.5)} end,
   target = function() return shed(MARROW) end,
   lines = function() return a3_village_lines(MARROW) end,
   done = function() return vstate(MARROW.id).stage >= 2 end},
  {id = "a3-ebbwater", optional = true, grows = true, reveal = {"ebbwater"},
   params = function() return {EBB.fuel_rate, EBB.fuel_grow} end,
   blocked = function() return needs("oil-processing") end,
   target = function() return shed(EBB) end,
   lines = function() return a3_village_lines(EBB) end,
   done = function() return vstate(EBB.id).stage >= 2 or not vstate(EBB.id).built end},
  -- Thornfell (optional): the causeway, then a reserve kept 30 minutes at a time, to stage 4
  {id = "a3-thornfell", optional = true, grows = true, reveal = {"thornfell", "thornfell-causeway"},
   params = function() return {TC.cost, THORN.keep_min} end,
   blocked = function() if not heard("m31") then return {"toc-goals.a3-blocked-m31"} end end,
   target = function()
     if causeway_done() then return shed(THORN) end
     return {x = TC.board.x + 0.5, y = TC.board.y + 0.5, r = 6}
   end,
   lines = function()
     if not causeway_done() then return {{"toc-goals.causeway-line", TC.cost, village.trust()}} end
     return a3_village_lines(THORN)
   end,
   done = function() return vstate(THORN.id).stage >= 4 or not vstate(THORN.id).built end},
  {id = "a3-parts", optional = true, grows = true, params = function() return {grow_need(3)} end,
   blocked = function() if not any_stage(3) then return {"toc-goals.a3-blocked-stage3"} end end,
   done = function() return any_stage(4) end},
}

local function a3_name(g) return {"toc-goals." .. g.id .. "-name"} end

-- A goal's research with what it still needs first (the research chain to aim for, since 0.11.3):
-- each technology after the ones it waits on, the researched prerequisites dropped, at most 8.
function GO.chain(names)
  local force = game.forces["player"]
  local out, seen = {}, {}
  local main = {}
  for _, n in ipairs(names) do main[n] = true end
  local function add(name)
    if seen[name] or #out >= 8 then return end
    seen[name] = true
    local t = force.technologies[name]
    if not t then return end
    if not t.researched then
      for pn in pairs(t.prerequisites) do add(pn) end
    end
    if not t.researched or main[name] then out[#out + 1] = name end
  end
  for _, n in ipairs(names) do add(n) end
  return out
end

local function a3_blocked(g)
  if not g.blocked then return nil end
  local ok, why = pcall(g.blocked)
  return ok and why or nil
end

local function a3_done(g)
  local ok, d = pcall(g.done)
  return ok and d
end

local function a3_open(g) return not a3_done(g) and not a3_blocked(g) end
local function a3_required_open()
  for _, g in ipairs(GO.ACT3) do if not g.optional and a3_open(g) then return true end end
  return false
end

-- The player's current act III goal: kept while it is open; otherwise the nearest open one,
-- required goals before optional ones. nil once every goal is done or blocked. An optional goal
-- is only kept while no required goal is open (since 0.11.3: round 9 had Marrow Bank hold the
-- window while "Wake the Ebbwater Wells" stood open), unless the player picked it with the
-- window's "Next goal" button.
local function a3_current(player, P)
  local keep = P.a3 and GO.ACT3[P.a3]
  if keep and a3_open(keep) and (P.a3_chosen or not keep.optional or not a3_required_open()) then return P.a3, keep end
  P.a3_chosen = nil
  local best, bd, bopt
  for i, g in ipairs(GO.ACT3) do
    if not a3_done(g) and not a3_blocked(g) then
      local t = g.target and g.target(player)
      local d = t and lib.dist(player.position, t) or 1e9
      local opt = g.optional and 1 or 0
      if not best or opt < bopt or (opt == bopt and d < bd) then best, bd, bopt = i, d, opt end
    end
  end
  P.a3 = best
  return best, best and GO.ACT3[best]
end
GO.a3_current = a3_current

local function a3_list(idx)
  local out = {""}
  for i, g in ipairs(GO.ACT3) do
    if i > 1 then out[#out + 1] = "\n" end
    local why = a3_blocked(g)
    if a3_done(g) then
      out[#out + 1] = {"toc-goals.a3-item-done", a3_name(g)}
    elseif i == idx then
      out[#out + 1] = {"toc-goals.a3-item-now", a3_name(g)}
    elseif why then
      out[#out + 1] = {"toc-goals.a3-item-blocked", a3_name(g), why}
    else
      out[#out + 1] = {"toc-goals.a3-item-open", a3_name(g)}
    end
  end
  return out
end

local function a3_count()
  local n = 0
  for _, g in ipairs(GO.ACT3) do if a3_done(g) then n = n + 1 end end
  return n
end
GO.a3_count = a3_count

-- Act III is done when every goal that is not optional is (slice 10, v0.11.2).
local function a3_required_done()
  for _, g in ipairs(GO.ACT3) do
    if not g.optional and not a3_done(g) then return false end
  end
  return true
end
GO.a3_required_done = a3_required_done

-- (a goal that needs a village to grow no longer counts once "Finish the work" has frozen the
-- villages, act IV, v0.12.2: it could never tick off)
local function a3_optional_open()
  local n = 0
  for _, g in ipairs(GO.ACT3) do
    if g.optional and not a3_done(g) and not (g.grows and village.frozen()) then n = n + 1 end
  end
  return n
end
GO.a3_optional_open = a3_optional_open
-- act III's optional goals that wait for a village to grow, closed by "Finish the work" (the villages
-- stay at their stage): said in the window (v0.14.3) rather than dropped without a word
local function a3_optional_frozen()
  if not village.frozen() then return 0 end
  local n = 0
  for _, g in ipairs(GO.ACT3) do
    if g.optional and g.grows and not a3_done(g) then n = n + 1 end
  end
  return n
end
GO.a3_optional_frozen = a3_optional_frozen

---------------------------------------------------------------------------
-- Act IV (docs/acto4.md «La guía: capítulo del acto IV»). Slice 10 (v0.11.2) gave it its first
-- goal, a4-cross: a minute after act III's end note the window turns to act IV and points at
-- Number One's gate, opened by the ore staithe, across the strait from the end of the bar.
-- Slice 11 (v0.12.0; apuesta, 19 Dec 2026, Claude): the compound and the furnace, one goal at a
-- time as act II's chapter (a goal already done is skipped): cross, read the ledger, get the
-- line running (stations lit: N of 4), the furnace choked (after 8 minutes choked the arrow goes
-- to the gap and the window says so), keep the line running a minute. Every goal from the
-- third on shows the station board's lamps. It never names the gap's machine. Once the furnace
-- is lit the window goes to the furnace control (slice 12, v0.12.2: a4-control, done with the
-- decision); then it says what was decided and that the old launch pad is the next version's.
---------------------------------------------------------------------------
local W4 = L4.works
local function a4() return storage.act4 or {} end
local function fur() return storage.ruins and storage.ruins.furnace or {} end
local function fur_awake() local R = fur() return R.state == "awake" end
local BOARD = {"coke", "stoves", "furnace", "converter", "gap"}
-- the station board, as a line: which lamps are lit now (a lit station stays lit)
local function board_line()
  local R = fur()
  local out = {"", {"toc-goals.a4-board"}}
  for _, id in ipairs(BOARD) do
    local on
    if id == "gap" then on = R.gap_on or fur_awake() else on = (R.lit and R.lit[id]) or fur_awake() end
    out[#out + 1] = {on and "toc-goals.a4-lamp-on" or "toc-goals.a4-lamp-off", {"toc-act4.station-" .. id}}
  end
  return out
end
local function lit_count()
  local R = fur()
  local n = 0
  for _, id in ipairs(W4.stations) do if R.lit and R.lit[id] then n = n + 1 end end
  return n
end
local function choked() return fur().choke_start ~= nil end
local function in_gap()
  local R = fur()
  return R.gap_machine == true
end
local function iron_pins()
  local out = {{x = W4.stop.x, y = W4.stop.y, icon = RAIL}}
  for _, r in ipairs(L.resources) do
    if r.name == "iron-ore" then out[#out + 1] = {x = r.x, y = r.y, icon = {type = "item", name = "iron-ore"}} end
  end
  local w = L3.wells and L3.wells.gap
  if w then out[#out + 1] = {x = w.x, y = w.y, icon = {type = "fluid", name = "petroleum-gas"}} end
  return out
end

GO.ACT4 = {
  {id = "a4-cross", reveal = {"works-gate", "nocauseway", "gate"},
   target = function() return {x = L4.gate.x - 4, y = (L4.gate.y1 + L4.gate.y2) / 2, r = 10} end,
   pins = function()
     return {{x = 2100, y = 645, icon = RAIL}, {x = L4.postern.x - 1, y = L4.postern.y}}
   end,
   done = function() return a4().entered ~= nil end},
  {id = "a4-ledger", reveal = {"offices"},
   target = function() return {x = W4.ledger.x, y = W4.ledger.y, r = 4} end,
   done = function() return a4().ledger_read ~= nil or a4().skipped ~= nil end},
  {id = "a4-supply", reveal = {"furnace"},
   params = function() return {lit_count(), #W4.stations} end,
   techs = {"fluid-wagon", "toc-number-one-drawings"}, chain = true,
   target = function() return {x = W4.stop.x - 8, y = W4.stop.y, r = 12} end,
   pins = iron_pins,
   lines = function() return {board_line()} end,
   done = function() return lit_count() >= #W4.stations or choked() or fur_awake() or a4().skipped ~= nil end},
  {id = "a4-choke", nudge = "toc-goals.a4-nudge-gap",
   target = function()
     if (fur().choke_s or 0) >= 8 * 60 then return {x = W4.gap.x, y = W4.gap.y, r = 3} end
     return {x = L4.furnace.x, y = L4.furnace.y, r = 7}
   end,
   lines = function() return {board_line()} end,
   done = function() return in_gap() or fur_awake() or a4().skipped ~= nil end},
  {id = "a4-wake", ahead = true,
   lines = function()
     local R = fur()
     return {board_line(), {"toc-goals.a4-wake-line", math.min(R.together or 0, 60), 60, R.crafts or 0, 6}}
   end,
   target = function() return {x = W4.board.x, y = W4.board.y, r = 6} end,
   done = function() return fur_awake() or a4().skipped ~= nil end},
  -- slice 12 (v0.12.2): the decision at the furnace control; done once it is taken
  {id = "a4-control", ahead = true,
   target = function() return {x = W4.control.x, y = W4.control.y, r = 5} end,
   lines = function()
     local D = storage.act4 or {}
     if D.m42 and not (storage.radio and storage.radio.sent and (storage.radio.sent.m43a or storage.radio.sent.m43b
       or storage.radio.sent.m43c)) then
       return {{"toc-goals.a4-control-wait"}}
     end
     return {}
   end,
   done = function() return a4().ending ~= nil or a4().skipped ~= nil end},
}

---------------------------------------------------------------------------
-- The epilogue's first goals (slice 13, v0.13.0; apuesta, 19 Dec 2026, Claude), after the
-- decision in the same window: go to the old launch pad, give it its fuel (8 minutes stuck with
-- Rocket fuel researched: the arrow goes to the gap and the window says so), wait for the rocket
-- and ride it up (after 10 s by a ready rocket the window says how, and names /toc-board), find
-- out why Upcast's thrusters are dead (E6), and give them what they're missing (5 minutes after
-- E6 the arrow goes to the gap). Never the name of either gap's machine. Without Space Age they
-- count as done: the act ends at the decision.
---------------------------------------------------------------------------
local function ep() return storage.epilogue or {} end
local function pad_r() return storage.ruins and storage.ruins.launchpad or {} end
-- no epilogue: without Space Age, or an older save whose pad could not be built (pad.lua)
local function ep_off()
  return not (script.active_mods["space-age"] and prototypes.entity["toc-old-launch-pad"])
    or (pad_r().built == nil and (pad_r().skipped ~= nil or ep().blocked ~= nil))
end
GO.ep_off = ep_off
local function up_r() return storage.ruins and storage.ruins.upcast or {} end
local function pad_awake() return pad_r().state == "awake" end
local function up_surface()
  local p = ep().platform
  local s = p and p.valid and p.surface
  if s and s.valid then return s end
end
local function pad_parts()
  local R = pad_r()
  local silo = R.silo
  if not (silo and silo.valid) then return 0, 50, false end
  local need, ready = 50, false
  pcall(function() need = silo.prototype.rocket_parts_required end)
  pcall(function() ready = silo.rocket_silo_status == defines.rocket_silo_status.rocket_ready end)
  return ready and need or (silo.rocket_parts or 0), need, ready
end
local function parts_line()
  local have, need, ready = pad_parts()
  if ready then return {"toc-goals.ep-rocket-ready"} end
  return {"toc-goals.ep-parts", have, need}
end
local function stuck_s()
  local R = pad_r()
  if R.state ~= "stirring" or not R.solvable_tick then return 0 end
  return math.floor((game.tick - math.max(R.discovered_tick or game.tick, R.solvable_tick)) / 60)
end
local PADL = LE.pad
local UPL = LE.upcast
local PATENT = "toc-company-rocket-fuel"
-- the rocket fuel recipe is known (the Company's patent, or vanilla's Rocket fuel)
local function fuel_known()
  local f = game.forces["player"]
  local r = f.recipes["rocket-fuel"]
  if r and r.enabled then return true end
  for _, n in ipairs({PATENT, "rocket-fuel"}) do
    local t = f.technologies[n]
    if t and t.researched then return true end
  end
  return false
end
-- v0.14.1 (tenth blind round): before the launch, what "Finish the work" asks upstairs, so nobody
-- goes up without it. The Company sends the foundation by its own rockets; panels and turrets are
-- the player's to bring.
local function drawing_cost()
  if ep().ending ~= "finish" then return nil end
  local D = UPL.drawing
  local tiles = 0
  for _, z in ipairs(D.zones) do tiles = tiles + (z[3] - z[1]) * (z[4] - z[2]) end
  return {"toc-goals.ep-drawing-cost", tiles, #D.panels, #D.turrets}
end
-- the player is down in the Valley (dropped from Upcast to fetch something: v0.14.1)
local function in_valley(player)
  if not (player and player.valid) then return false end
  local ok, here = pcall(function() return player.physical_surface end)
  if not (ok and here) then here = player.surface end
  return here.name == lib.SURFACE
end
local function on_upcast(t)
  local s = up_surface()
  if not s then return nil end
  t.surface = s
  return t
end

local EPILOGUE = {
  {id = "ep-pad", reveal = {"launchpad"}, ahead = true,
   target = function() return {x = PADL.silo.x, y = PADL.silo.y, r = 10} end,
   done = function() return ep_off() or pad_r().seen ~= nil or pad_awake() or ep().arrived ~= nil end},
  {id = "ep-fuel", nudge = "toc-goals.a4-nudge-gap",
   nudge_when = function() return stuck_s() >= 8 * 60 end,
   target = function()
     if stuck_s() >= 8 * 60 then return {x = PADL.gap.x, y = PADL.gap.y, r = 3} end
     return {x = PADL.silo.x, y = PADL.silo.y, r = 10}
   end,
   lines = function()
     local out = {parts_line()}
     -- v0.14.3: where the rocket fuel recipe comes from, plainly (the Company's patent in the pad's
     -- drawing office, red and green packs), until it is known
     if not fuel_known() then
       out[#out + 1] = {"toc-goals.ep-fuel-patent", {"technology-name." .. PATENT}}
       out[#out + 1] = G.tech_list({techs = {PATENT}})
     end
     local c = drawing_cost()
     if c then out[#out + 1] = c end
     return out
   end,
   done = function() return ep_off() or pad_awake() or ep().arrived ~= nil end},
  {id = "ep-rocket",
   target = function() return {x = PADL.silo.x, y = PADL.silo.y, r = 8} end,
   lines = function()
     local out = {parts_line()}
     local c = drawing_cost()
     if c then out[#out + 1] = c end
     if pad_r().board_help then out[#out + 1] = {"toc-goals.ep-board-help"} end
     -- v0.14.3 (eleventh blind round, "a one-shot rocket with no packing list"): what to carry up for
     -- the thrusters, without naming the gap's machine, and that the way back down and up is there
     if not ep().arrived then out[#out + 1] = {"toc-goals.ep-packing"} end
     return out
   end,
   done = function() return ep_off() or ep().arrived ~= nil or up_r().state == "awake" end},
  {id = "ep-thrusters",
   target = function() return on_upcast({x = UPL.thrusters[1][1], y = UPL.thrusters[1][2], r = 4}) end,
   done = function() return ep_off() or ep().e6_tick ~= nil or up_r().state == "awake" end},
  {id = "ep-oxidiser", nudge = "toc-goals.a4-nudge-gap",
   nudge_when = function() local t = ep().e6_tick return t ~= nil and game.tick - t >= 5 * 3600 end,
   target = function()
     local t = ep().e6_tick
     if t and game.tick - t >= 5 * 3600 then return on_upcast({x = UPL.gap.x, y = UPL.gap.y, r = 3}) end
     return on_upcast({x = UPL.gap.x, y = UPL.gap.y + 6, r = 8})
   end,
   lines = function()
     local R = up_r()
     if R.state ~= "stirring" then return {} end
     local h = R.hist
     local cycles = h and #h > 0 and ((h[#h].pf or 0) - (h[1].pf or 0)) or 0
     return {{"toc-goals.ep-oxidiser-line", math.min(R.seconds or 0, 60), 60, cycles, 10}}
   end,
   done = function() return ep_off() or up_r().state == "awake" end},
  -- slice 14 (v0.13.1; apuesta, 19 Dec 2026, Claude): the ending's work in orbit (one of the two,
  -- the other one not listed), the schedule to Nauvis and the flight
  {id = "ep-finish", hide = function() return ep().ending ~= "finish" end,
   target = function(player)
     -- down in the Valley: the way back up is the old launch pad's rocket
     if in_valley(player) then return {x = PADL.silo.x, y = PADL.silo.y, r = 8} end
     local s = up_surface()
     if not s then return nil end
     -- the wing tip with more still to lay
     local function left(z)
       local ok, c = pcall(s.count_tiles_filtered, {area = {{z[1], z[2]}, {z[3], z[4]}}, name = "space-platform-foundation"})
       return (z[3] - z[1]) * (z[4] - z[2]) - (ok and c or 0)
     end
     local zs = UPL.drawing.zones
     local x = left(zs[1]) >= left(zs[2]) and -23.5 or 23.5
     return on_upcast({x = x, y = 0.5, r = 6})
   end,
   lines = function(player)
     local EN = lib.epilogue and lib.epilogue.endings
     if not EN then return {} end
     local t, p, g = EN.drawing()
     local out = {{"toc-goals.ep-drawing", t, EN.DRAW.tiles, p, EN.DRAW.panels, g, EN.DRAW.turrets}}
     local nxt = EN.supply_next_s and EN.supply_next_s()
     local sent = ep().supply and ep().supply.sent or 0
     if nxt then out[#out + 1] = {"toc-goals.ep-supply", sent, nxt} end
     out[#out + 1] = in_valley(player) and {"toc-goals.ep-way-up"} or {"toc-goals.ep-way-down"}
     local held = ep().held
     if held and game.tick - held < 30 * 60 then out[#out + 1] = {"toc-goals.ep-wont-leave"} end
     return out
   end,
   done = function() return ep_off() or ep().work_done ~= nil or ep().won ~= nil end},
  {id = "ep-villages", hide = function() return ep().ending == "finish" end,
   target = function()
     local R = up_r()
     for _, f in pairs(R.frames or {}) do
       if f.valid then return on_upcast({x = f.position.x, y = f.position.y, r = 3}) end
     end
     return on_upcast({x = 0, y = 0, r = 3})
   end,
   lines = function()
     local EN = lib.epilogue and lib.epilogue.endings
     if not EN then return {} end
     local out = {{"toc-goals.ep-pods", EN.landed(), EN.pods_needed(), EN.sections()}}
     local held = ep().held
     if held and game.tick - held < 30 * 60 then out[#out + 1] = {"toc-goals.ep-wont-leave"} end
     if ep().morwen and not ep().morwen.landed then out[#out + 1] = {"toc-goals.ep-morwen"} end
     return out
   end,
   done = function() return ep_off() or ep().work_done ~= nil or ep().won ~= nil end},
  {id = "ep-schedule",
   target = function() return on_upcast({x = 0, y = 0, r = 3}) end,
   done = function() return ep_off() or ep().departed ~= nil or ep().won ~= nil end},
  {id = "ep-flight",
   lines = function()
     local EN = lib.epilogue and lib.epilogue.endings
     local km = EN and EN.km_left()
     if km then return {{"toc-goals.ep-km", km}} end
     return {}
   end,
   done = function() return ep_off() or ep().won ~= nil end},
}
for _, g in ipairs(EPILOGUE) do g.epilogue = true; GO.ACT4[#GO.ACT4 + 1] = g end
local function hidden(g, off)
  if off and g.epilogue then return true end
  if g.hide then
    local ok, h = pcall(g.hide)
    return ok and h
  end
  return false
end
GO.hidden = hidden

local function a4_current()
  for i, g in ipairs(GO.ACT4) do
    if not (g.hide and hidden(g, false)) then
      local ok, d = pcall(g.done)
      if not (ok and d) then return i, g end
    end
  end
end
GO.a4_current = a4_current

local function show4(player, P)
  local f = frame(player)
  f.inner.news.visible = false
  -- act IV's goals are one after another, each needing the last, so no "Next goal" button; the
  -- polish9 order rule holds as it is: the required act IV goal first, the act III optional
  -- goals still open only as a line below it (since 0.12.1)
  f.head.toc_goals_next.visible = false
  local idx, goal = a4_current()
  -- without the epilogue (no Space Age) its goals are not listed: the act ends at the decision
  local off = ep_off()
  local n, before = 0, 0
  for i, g in ipairs(GO.ACT4) do
    if not hidden(g, off) then
      n = n + 1
      if idx and i < idx then before = before + 1 end
    end
  end
  f.head.count.caption = {"toc-goals.count-a4", idx and before or n, n}
  local list = {""}
  for i, g in ipairs(GO.ACT4) do
    if not hidden(g, off) then
      -- each line with its newline in one piece: a localised string takes at most 20 parameters
      local item = {(not idx or i < idx) and "toc-goals.a3-item-done" or (i == idx and "toc-goals.a3-item-now")
        or "toc-goals.a3-item-open", {"toc-goals." .. g.id .. "-name"}}
      list[#list + 1] = #list > 1 and {"", "\n", item} or item
    end
  end
  f.inner.list.visible = true
  f.inner.list.caption = list
  local lines = {}
  if not goal then
    local e = a4().ending
    local tail = off and "-ground" or ""
    if ep().won then
      -- after Nauvis (v0.13.1): free play
      f.inner.body.caption = {"toc-goals.ep-end"}
    else
      f.inner.body.caption = e and {"toc-goals.a4-end-" .. e .. tail} or {"toc-goals.a4-end" .. tail}
    end
  else
    local body = {"toc-goals." .. goal.id}
    for _, p in ipairs(goal.params and goal.params() or {}) do body[#body + 1] = p end
    f.inner.body.caption = body
    for _, l in ipairs(goal.lines and goal.lines(player) or {}) do lines[#lines + 1] = l end
    if goal.techs then lines[#lines + 1] = G.tech_list(goal.chain and {techs = GO.chain(goal.techs)} or goal) end
    -- v0.14.1: the research the old launch pad will want, from the furnace line on; since 0.14.3 it is
    -- the Company's own patent, short, in the pad's drawing office after the decision, and the line
    -- says only that (no research to start ahead)
    if goal.ahead and not off and not fuel_known() then
      if pad_r().office_opened then
        lines[#lines + 1] = {"toc-goals.ep-fuel-patent", {"technology-name." .. PATENT}}
      else
        lines[#lines + 1] = {"toc-goals.a4-ahead"}
      end
    end
    local nudge
    if goal.nudge_when then nudge = goal.nudge_when() else nudge = (fur().choke_s or 0) >= 8 * 60 end
    if goal.nudge and nudge then lines[#lines + 1] = {goal.nudge} end
  end
  local open3 = a3_optional_open()
  if open3 > 0 then lines[#lines + 1] = {"toc-goals.a4-act3-open", open3} end
  local frozen3 = a3_optional_frozen()
  if frozen3 > 0 then lines[#lines + 1] = {"toc-goals.a4-act3-frozen", frozen3} end
  f.inner.lines.visible = #lines > 0
  if #lines > 0 then f.inner.lines.caption = nl(lines) end
  if not goal or not goal.target then
    G.clear_marks(P)
    f.inner.where.caption = ""
    return
  end
  -- a new goal: the old goal's arrow and pins go
  if P.a4 ~= goal.id then G.clear_marks(P); P.a4 = goal.id end
  local S = state()
  if goal.reveal and not S.revealed[goal.id] then S.revealed[goal.id] = true; lib.reveal(goal.reveal) end
  local target = goal.target(player)
  local d, here = G.point(player, P, goal, target)
  if here then
    f.inner.where.caption = {"toc-guide.here"}
  elseif d then
    f.inner.where.caption = {"toc-guide.distance", math.floor(d)}
  else
    f.inner.where.caption = ""
  end
end

local function a3_open_count()
  local n = 0
  for _, g in ipairs(GO.ACT3) do if a3_open(g) then n = n + 1 end end
  return n
end

local function show3(player, P, act2_open)
  local f = frame(player)
  f.inner.news.visible = false
  local idx, goal = a3_current(player, P)
  f.head.toc_goals_next.visible = a3_open_count() > 1 and not a3_required_done()
  f.head.count.caption = {"toc-goals.count-a3", a3_count(), #GO.ACT3}
  f.inner.list.visible = true
  f.inner.list.caption = a3_list(idx)
  if not goal or a3_required_done() then
    f.inner.body.caption = {a3_required_done() and "toc-goals.a3-end" or "toc-goals.a3-wait"}
    f.inner.lines.visible = act2_open > 0
    if act2_open > 0 then f.inner.lines.caption = {"toc-goals.a3-act2-open", act2_open} end
    f.inner.where.caption = ""
    G.clear_marks(P)
    return
  end
  local body = {"toc-goals." .. goal.id}
  for _, p in ipairs(goal.params and goal.params() or {}) do body[#body + 1] = p end
  f.inner.body.caption = body
  local lines = goal.lines and goal.lines() or {}
  if goal.techs then lines[#lines + 1] = G.tech_list(goal.chain and {techs = GO.chain(goal.techs)} or goal) end
  local target = goal.target and goal.target(player)
  -- the 8-minute nudge: near the dormant ruin and nothing woke
  if goal.nudge and target then
    if lib.dist(player.position, target) <= NUDGE_R then
      if P.near_goal ~= goal.id then P.near_since, P.near_goal = nil, goal.id end
      P.near_since = P.near_since or game.tick
      if game.tick - P.near_since >= NUDGE_S * 60 then
        lines[#lines + 1] = {type(goal.nudge) == "string" and goal.nudge or "toc-goals.a3-nudge-box"}
      end
    else
      P.near_since = nil
    end
  end
  if act2_open > 0 then lines[#lines + 1] = {"toc-goals.a3-act2-open", act2_open} end
  f.inner.lines.visible = #lines > 0
  if #lines > 0 then f.inner.lines.caption = nl(lines) end
  -- G.point keys its pins by the goal's id
  local d, here = G.point(player, P, goal, target)
  if here then
    f.inner.where.caption = {"toc-guide.here"}
  elseif d then
    f.inner.where.caption = {"toc-guide.distance", math.floor(d)}
  else
    f.inner.where.caption = ""
  end
end

-- "Act II · 9 of 9", or "Act II · 9 of 9 · goals 7, 8 done earlier" (as the start guide
-- does: round 5 saw the count jump from 6 of 8 to the end and nothing said why)
local function count_caption(S, idx)
  local early = S.early or {}
  if #early == 0 then return {"toc-goals.count", idx, #GO.GOALS} end
  return {"toc-goals.count-early", idx, #GO.GOALS, table.concat(early, ", "), #early}
end

local function show(player, P, idx)
  local f = frame(player)
  f.head.toc_goals_next.visible = false
  local news = G.news and G.news()
  f.inner.news.visible = news ~= nil
  if news then f.inner.news.caption = news end
  local goal = GO.GOALS[idx]
  local S = state()
  if not goal then
    f.inner.body.caption = {"toc-goals.end"}
    f.inner.lines.visible = false
    f.inner.list.visible = false
    f.inner.where.caption = ""
    f.head.count.caption = {"toc-goals.count-all", #GO.GOALS}
    G.clear_marks(P)
    return
  end
  local body = {"toc-goals." .. goal.id}
  for _, p in ipairs(goal.params and goal.params() or {}) do body[#body + 1] = p end
  f.inner.body.caption = body
  f.head.count.caption = count_caption(S, idx)
  local lines = goal.lines and goal.lines()
  -- the Company plates found so far, once there is one (0.10.0): a count, not a goal
  local rec = lib.records
  local found, beaten = 0, 0
  if rec then found, beaten = rec.count() end
  if found > 0 then
    lines = lines or {}
    lines[#lines + 1] = {"toc-goals.records-line", found, #rec.LIST, beaten}
  end
  f.inner.lines.visible = lines ~= nil
  if lines then f.inner.lines.caption = nl(lines) end
  f.inner.list.visible = goal.techs ~= nil
  if goal.techs then f.inner.list.caption = G.tech_list(goal) end
  local target = goal.target and goal.target(player)
  local d, here = G.point(player, P, goal, target)
  if here then
    f.inner.where.caption = {"toc-guide.here"}
  elseif d then
    f.inner.where.caption = {"toc-guide.distance", math.floor(d)}
  else
    f.inner.where.caption = ""
  end
end

-- The first goal not done yet (nil once all are).
function GO.current()
  for i, g in ipairs(GO.GOALS) do
    local ok, done = pcall(g.done)
    if not (ok and done) then return i, g end
  end
end

-- Act II has begun for the goals: the incline is awake. Until 0.9.7 the goals also waited for
-- the start guide's end note (a minute); now they open at once and the guide closes for them.
function GO.active()
  return lib.is_awake("incline")
end

-- Once a second from control.lua.
function GO.tick()
  if not storage.world_built then return end
  radio_pins()
  local S = state()
  local active = GO.active()
  local idx, goal
  if active then
    idx, goal = GO.current()
    local id = goal and goal.id or "end"
    if S.cur ~= id then
      local n = idx or (#GO.GOALS + 1)
      -- an older save: where the goals stood, by id
      if S.cur and not S.idx then
        for i, g in ipairs(GO.GOALS) do if g.id == S.cur then S.idx = i end end
      end
      -- the goals between the old one and this one were done earlier, unseen: say so
      if S.cur and S.idx and n > S.idx + 1 then
        for k = S.idx + 1, n - 1 do S.early[#S.early + 1] = k end
      end
      S.idx = n
      -- act II ends once, here, when every goal is done (since 0.9.9; the Maestro Pit said
      -- "end of Act II" before, while the goals showed 4 of 8)
      if id == "end" and S.cur and not S.ended then
        S.ended = true
        lib.note({"toc-msg.act2-end"})
      end
      -- the goals between the old one and this one are done (in order, as they were seen)
      if S.cur then
        S.history[#S.history + 1] = {id = S.cur, tick = game.tick}
        for _, player in pairs(game.connected_players) do
          lib.sound(player, {"utility/new_objective", "utility/console_message"})
        end
      end
      S.cur, S.cur_tick = id, game.tick
      -- a save that had finished act II before the goals existed does not see the end note
      if id == "end" and #S.history == 0 then S.cur_tick = game.tick - END_SECONDS * 60 - 1 end
    end
    if goal and goal.reveal and not S.revealed[goal.id] then
      S.revealed[goal.id] = true
      lib.reveal(goal.reveal)
    end
    -- what a goal shows in the world from when it opens (the Halt ring); later goals keep it
    for k = 1, (idx or (#GO.GOALS + 1)) do
      local g = GO.GOALS[k]
      if g and g.open and not S.opened then S.opened = {} end
      if g and g.open and not S.opened[g.id] then
        S.opened[g.id] = true
        pcall(g.open)
      end
    end
  end
  local over = not active or (not goal and game.tick - (S.cur_tick or 0) > END_SECONDS * 60)
  -- act III: once the coast is open its chapter takes the window after act II's end note has had
  -- its minute, or while the player is at the viaduct or past it with act II goals still open
  -- (those are counted there and keep ticking off; back on the Valley side act II's goal shows)
  local coast = village.coast_open()
  local act2_open = 0
  if coast then
    for i = (idx or (#GO.GOALS + 1)), #GO.GOALS do
      local ok, done = pcall(GO.GOALS[i].done)
      if not (ok and done) then act2_open = act2_open + 1 end
    end
    for _, g in ipairs(GO.ACT3) do
      if g.reveal and not S.revealed[g.id] and not a3_done(g) and not a3_blocked(g) then
        S.revealed[g.id] = true
        lib.reveal(g.reveal)
      end
    end
    S.a3_done = S.a3_done or {}
    for _, g in ipairs(GO.ACT3) do
      if not S.a3_done[g.id] and a3_done(g) then
        S.a3_done[g.id] = game.tick
        for _, player in pairs(game.connected_players) do
          lib.sound(player, {"utility/new_objective", "utility/console_message"})
        end
      end
    end
    -- act III ends once, here, when every goal that is not optional is done
    if not S.a3_ended and a3_required_done() then
      S.a3_ended = game.tick
      lib.note({"toc-msg.act3-end"})
    end
  end
  S.act2_open = act2_open
  local act4 = coast and S.a3_ended ~= nil and game.tick - S.a3_ended > END_SECONDS * 60
  for _, player in pairs(game.players) do
    local P = S.players[player.index] or {}
    S.players[player.index] = P
    if not player.connected or not wanted(player) then
      hide(player, P)
    elseif act4 and (over or player.position.x >= COAST_X or player.surface.name ~= lib.SURFACE) then
      if P.chapter ~= 4 then
        G.clear_marks(P); P.chapter = 4
        if not S.revealed["a4-cross"] then S.revealed["a4-cross"] = true; lib.reveal(GO.ACT4[1].reveal) end
      end
      show4(player, P)
    elseif coast and (over or player.position.x >= COAST_X) then
      if P.chapter ~= 3 then G.clear_marks(P); P.chapter = 3 end
      show3(player, P, act2_open)
    elseif over then
      hide(player, P)
    else
      if P.chapter == 3 or P.chapter == 4 then G.clear_marks(P); P.chapter = 2 end
      show(player, P, idx)
    end
  end
end

-- The window's "Next goal" button (act III): the next open goal in the list becomes the current
-- one, with the arrow and the pin, and stays until it is done or the player picks another.
function GO.on_gui_click(el, player)
  if el.name ~= "toc_goals_next" then return false end
  local S = state()
  local P = S.players[player.index]
  if not P or P.chapter ~= 3 then return true end
  local n = #GO.ACT3
  local from = P.a3 or 0
  for k = 1, n do
    local i = (from + k - 1) % n + 1
    if i ~= from and a3_open(GO.ACT3[i]) then
      P.a3, P.a3_chosen = i, true
      break
    end
  end
  show3(player, P, S.act2_open or 0)
  return true
end

return GO
