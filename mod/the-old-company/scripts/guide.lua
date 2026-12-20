-- The start guide (apuesta, 16 Dec 2026; through the whole of act I since 17 Dec 2026):
-- one plain step at a time for act I, in its own small window, apart from the radio (Morwen never
-- explains a mechanic). Each step can point at a place: an arrow next to the
-- player and a pin on the map. It never names the piece a ruin is missing.
-- Words: locale/*/guide.cfg, section [toc-guide]. Off with the per-player
-- setting toc-guide.
local lib = require("scripts.lib")
local layout = require("layout")

local G = {}

-- A place to point at: x, y and r, how close counts as there ("You're there.").
local HERE_MIN = 12 -- tiles

local function ruin_centre(id)
  local r = lib.find_ruin(id)
  return r and {x = r.x, y = r.y, r = math.max(HERE_MIN, math.max(r.w, r.h) / 2)}
end

local function produced(item)
  local force = game.forces["player"]
  local surface = game.surfaces[lib.SURFACE]
  local n = 0
  pcall(function() n = force.get_item_production_statistics(surface).get_input_count(item) end)
  if n == 0 then pcall(function() n = force.item_production_statistics.get_input_count(item) end) end
  return n
end

-- A technology's name as the game shows it: "Automation 2" is {"technology-name.automation"}
-- plus its level, so there is no "technology-name.automation-2" to ask for.
local function tech_name(name)
  local ok, ls = pcall(function() return prototypes.technology[name].localised_name end)
  if ok and ls then return ls end
  return {"technology-name." .. name}
end

local function researched(name)
  local t = game.forces["player"].technologies[name]
  return t and t.researched
end

-- A steam engine of the player's that is making power right now (not one just placed:
-- a playtest saw the step move on while the boiler had no water yet). Looked for every
-- ENGINE_EVERY ticks, not every second (v0.14.5, docs/rendimiento.md: a search of the whole
-- Valley is about 9 ms, 20 with a big base, and the step can stand for many minutes).
local ENGINE_EVERY = 300
local function engine_running()
  -- in storage, so every peer in a multiplayer game sees the same answer
  storage.guide_engine = storage.guide_engine or {}
  local engine_look = storage.guide_engine
  if engine_look.tick and game.tick - engine_look.tick < ENGINE_EVERY and game.tick >= engine_look.tick then
    return engine_look.found == true
  end
  engine_look.tick = game.tick
  engine_look.found = false
  local surface = game.surfaces[lib.SURFACE]
  local ok, found = pcall(surface.find_entities_filtered, {name = "steam-engine", force = "player"})
  if not ok then return false end
  -- the ruins' own engines (the washery's lights its lamps once awake) are not the player's
  local ruin_part = {}
  for _, R in pairs(storage.ruins or {}) do
    for _, e in pairs(R.entities or {}) do if e.valid then ruin_part[e.unit_number] = true end end
    if R.engine and R.engine.valid then ruin_part[R.engine.unit_number] = true end
  end
  for _, e in pairs(found) do
    local ok2, w = pcall(function() return not ruin_part[e.unit_number] and e.energy_generated_last_tick end)
    if ok2 and w and w > 0 then
      engine_look.found = true
      return true
    end
  end
  return false
end

local function ruin(id) return storage.ruins and storage.ruins[id] or {} end
G.STUDY_S = 8    -- seconds of looking round the washery (15 until 0.9.9)
G.STUDY_R = 26   -- tiles: where they count (lib.watch)
local function awake(id) return lib.is_awake(id) end

-- The pond's centre is water: point at the dry shore tile nearest the player instead.
local function pond_shore(player)
  local P = layout.pond
  local surface = game.surfaces[lib.SURFACE]
  local dx, dy = 1, 0
  if player and player.valid then
    local d = lib.dist(player.position, P)
    if d > 0.5 then dx, dy = (player.position.x - P.x) / d, (player.position.y - P.y) / d end
  end
  -- out from the centre, towards the player, until the ground is dry
  for r = 0, 30, 0.5 do
    local x, y = math.floor(P.x + dx * r), math.floor(P.y + dy * r)
    local wet = true
    pcall(function() wet = surface.get_tile(x, y).collides_with("water_tile") end)
    if not wet then return {x = x + 0.5, y = y + 0.5, r = HERE_MIN} end
  end
  return {x = P.x, y = P.y, r = HERE_MIN}
end

-- The nearest patch of an ore of act I's layout, for a pin with its icon (apuesta, 17 Dec
-- 2026, Claude: a round-4 playtest found copper only by scanning the map, though the poles and
-- the lab of the power and research steps need it).
local function ore_pin(name)
  return function(player)
    local from = player and player.valid and player.position or layout.capsule
    local best, bd
    for _, r in pairs(layout.resources) do
      if r.name == name then
        local d = lib.dist(from, r)
        if not bd or d < bd then best, bd = r, d end
      end
    end
    if best then return {{x = best.x, y = best.y, icon = {type = "item", name = name}}} end
    return {}
  end
end
G.ore_pin = ore_pin

-- Each step: id (locale key), where it points (target: arrow and pin; pins: more pins,
-- no arrow), the research it waits on (techs: listed and ticked off) and when it is done.
G.STEPS = {
  {id = "go-washery", target = function() return ruin_centre("washery") end, place = "washery",
   done = function() return ruin("washery").discovered_tick ~= nil or awake("washery") end},
  -- the seconds spent looking round count within STUDY_R of the washery (lib.watch); "You're
  -- there" shows at the same distance, with the seconds left (apuesta, 17 Dec 2026, Claude:
  -- round 5 stood 10 tiles off for 15 s with nothing saying what the step waited for)
  {id = "study", target = function() local c = ruin_centre("washery") c.r = G.STUDY_R return c end,
   wait = function() return math.max(0, G.STUDY_S - (ruin("washery").study or 0)) end,
   done = function() local R = ruin("washery") return (R.study or 0) >= G.STUDY_S or R.machine ~= nil or awake("washery") end},
  -- fifty: Steam power (and with it pipes, which the gap's machine needs) comes at 50 plates
  {id = "smelt",
   done = function() return produced("iron-plate") >= 50 or awake("washery") end},
  {id = "fill-gap", target = function() return ruin_centre("washery") end,
   done = function() local R = ruin("washery") return (R.machine and R.machine.valid) or awake("washery") end},
  {id = "wake",
   done = function() return awake("washery") end},
  -- done when an engine actually makes power (apuesta, 17 Dec 2026; was: when one was placed),
  -- or, for a save that has gone past it, once Automation is researched
  {id = "power", target = pond_shore, pins = ore_pin("copper-ore"),
   done = function() return engine_running() or researched("automation") end},
  {id = "research", pins = ore_pin("copper-ore"),
   done = function() return researched("automation") end},
  -- Both ruins go on the map, but one at a time on foot (apuesta, 17 Dec 2026, after a
  -- playtest walked 850 tiles to the pumphouse and was sent back): the arrow and the pin
  -- go to the Limekilns, which can be woken now; the Pumphouse gets a second pin.
  {id = "next-ruins", reveal = {"pumphouse", "limekilns"},
   target = function() return ruin_centre("limekilns") end,
   pins = function() return {ruin_centre("pumphouse")} end,
   done = function() return ruin("limekilns").discovered_tick ~= nil or awake("limekilns") end},
  {id = "limekilns", target = function() return ruin_centre("limekilns") end,
   pins = function() return {ruin_centre("pumphouse")} end,
   done = function() return awake("limekilns") end},
  -- its piece comes from research an hour or so later: the window lists that research and
  -- ticks each one off, so the long stretch has beats (apuesta, 17 Dec 2026)
  {id = "pumphouse", target = function() return ruin_centre("pumphouse") end,
   techs = {"logistic-science-pack", "steel-processing", "automation-2", "engine", "fluid-handling"},
   -- the research is named, the machine it gives is not (the guide never names a ruin's piece)
   name_techs = {"fluid-handling", "steel-processing", "automation-2", "engine"},
   done = function() return awake("pumphouse") end},
  {id = "incline", reveal = {"incline"}, target = function() return ruin_centre("incline") end,
   done = function() return awake("incline") end},
}
-- What each act I ruin gives back, shown in the window for a while when it wakes
-- (apuesta, 17 Dec 2026: a playtest could not tell what the Limekilns had given).
G.WOKE = {"washery", "limekilns", "pumphouse", "incline"}
local WOKE_GAVE = {
  washery = {"toc-coal-washing"}, limekilns = {"toc-company-brickwork"}, incline = {"railway", "landfill"},
}
local function woke_text(id)
  local text = {"toc-guide.woke-" .. id}
  for _, t in ipairs(WOKE_GAVE[id] or {}) do text[#text + 1] = tech_name(t) end
  return text
end
local WOKE_SECONDS = 20
G.END = "end"
local END_SECONDS = 60

local function state()
  storage.guide = storage.guide or {step = 1, players = {}}
  storage.guide.players = storage.guide.players or {}
  return storage.guide
end

local function wanted(player)
  local ok, v = pcall(function() return player.mod_settings["toc-guide"].value end)
  return not ok or v ~= false
end

local function goals_wanted(player)
  local ok, v = pcall(function() return player.mod_settings["toc-goals"].value end)
  return not ok or v ~= false
end

local function style_text(el, colour)
  pcall(function()
    el.style.single_line = false
    el.style.width = 300
    if colour then el.style.font_color = colour end
  end)
end

local function frame(player)
  local screen = player.gui.screen
  local f = screen.toc_guide
  local at
  if f and f.valid then
    if f.inner and f.inner.news and f.inner.list then return f end
    -- a window from before v0.9.6's news and research lines: rebuild it where it was
    at = f.location
    f.destroy()
  end
  f = lib.add_el(screen, {type = "frame", name = "toc_guide", direction = "vertical"})
  local head = lib.add_el(f, {type = "flow", name = "head", direction = "horizontal"})
  lib.add_el(head, {type = "label", name = "title", caption = {"toc-guide.title"}, style = "frame_title"})
  local drag = lib.add_el(head, {type = "empty-widget", name = "drag", style = "draggable_space_header"})
  pcall(function()
    drag.style.horizontally_stretchable = true
    drag.style.height = 24
    drag.style.minimal_width = 24
    drag.drag_target = f
  end)
  lib.add_el(head, {type = "label", name = "count", caption = ""})
  local inner = lib.add_el(f, {type = "frame", name = "inner", direction = "vertical", style = "inside_shallow_frame_with_padding"})
  -- what a ruin just gave back, for a while after it wakes
  local news = lib.add_el(inner, {type = "label", name = "news", caption = ""})
  local body = lib.add_el(inner, {type = "label", name = "body", caption = ""})
  -- the research a step waits on, ticked off one by one
  local list = lib.add_el(inner, {type = "label", name = "list", caption = ""})
  local hint = lib.add_el(inner, {type = "label", name = "where", caption = ""})
  style_text(news, {0.55, 0.9, 0.45})
  style_text(body)
  style_text(list)
  style_text(hint, {0.7, 0.7, 0.7})
  pcall(function()
    news.style.bottom_margin = 6
    news.visible = false
    list.style.top_margin = 4
    list.visible = false
    hint.style.top_margin = 4
    head.count.style.left_margin = 8
    head.count.style.top_margin = 2
  end)
  pcall(function()
    if at then f.location = at return end
    local scale = player.display_scale
    -- right of the radio window, so the two never cover each other
    f.location = {x = math.floor(480 * scale), y = math.floor(110 * scale)}
  end)
  return f
end

local function clear_pins(P)
  for _, t in pairs(P.pins or {}) do
    if t.valid then t.destroy() end
  end
  P.pins, P.pins_step = nil, nil
end

local function clear_marks(P)
  if P.arrow then lib.destroy_render(P.arrow) P.arrow = nil end
  if P.tag and P.tag.valid then P.tag.destroy() end
  P.tag, P.tag_step = nil, nil
  clear_pins(P)
end

local function hide(player, P)
  local f = player.gui.screen.toc_guide
  if f and f.valid then f.destroy() end
  clear_marks(P)
end

local ARROW_FROM = 40 -- tiles: closer than this the place is in sight

local function add_pin(player, surface, at)
  -- a pin needs charted ground: chart a small patch round the place (it shows next second)
  pcall(player.force.chart, surface, {{at.x - 16, at.y - 16}, {at.x + 16, at.y + 16}})
  local tag
  pcall(function()
    -- a chart tag's text is a plain string, not localised: the pin is an icon only
    -- (at.icon: an ore or a rail for the pins that mark one; the check mark otherwise)
    tag = player.force.add_chart_tag(surface, {position = {at.x, at.y}, icon = at.icon or {type = "virtual", name = "signal-check"}})
  end)
  return tag
end

-- the step's other pins (no arrow): placed once per step, tried again until charted
local function extra_pins(player, P, step, surface)
  if not step.pins then clear_pins(P) return end
  if P.pins_step ~= step.id then clear_pins(P) P.pins, P.pins_step = {}, step.id end
  for i, at in pairs(step.pins(player) or {}) do
    if at and not (P.pins[i] and P.pins[i].valid) then P.pins[i] = add_pin(player, surface, at) end
  end
end

local function point(player, P, step, target)
  local surface = game.surfaces[lib.SURFACE]
  -- a goal on another surface (Upcast, the epilogue): its pin and arrow on that surface
  if target and target.surface then
    surface = target.surface.valid and target.surface or nil
    if not surface then clear_marks(P) return end
  end
  if not (player.character and player.surface == surface) then
    -- aboard a platform the character rides in the hub: no arrow, but the pin still goes on the map
    if surface and target and target.surface and player.surface == surface then
      if P.arrow then lib.destroy_render(P.arrow) P.arrow = nil end
      if P.tag_step ~= step.id or not (P.tag and P.tag.valid) then
        if P.tag and P.tag.valid then P.tag.destroy() end
        P.tag = add_pin(player, surface, target)
        P.tag_step = step.id
      end
      local p = player.position
      local d = math.sqrt((target.x - p.x) ^ 2 + (target.y - p.y) ^ 2)
      return d, d < (target.r or HERE_MIN)
    end
    clear_marks(P)
    return
  end
  extra_pins(player, P, step, surface)
  if not target then
    if P.arrow then lib.destroy_render(P.arrow) P.arrow = nil end
    if P.tag and P.tag.valid then P.tag.destroy() end
    P.tag, P.tag_step = nil, nil
    return
  end
  -- the map pin; made again when another pin came after it (storage.pin_serial: the plates' site
  -- pins, v0.14.4), so the goal's pin is drawn over the others
  if P.tag_step ~= step.id or not (P.tag and P.tag.valid) or P.tag_serial ~= (storage.pin_serial or 0) then
    if P.tag and P.tag.valid then P.tag.destroy() end
    P.tag = add_pin(player, surface, target)
    P.tag_step = step.id
    P.tag_serial = storage.pin_serial or 0
  elseif P.tag.position.x ~= target.x or P.tag.position.y ~= target.y then
    pcall(function() P.tag.position = {target.x, target.y} end)
  end
  -- the arrow beside the player, until the place is close enough to see
  local p = player.position
  local dx, dy = target.x - p.x, target.y - p.y
  local d = math.sqrt(dx * dx + dy * dy)
  local here = target.r or HERE_MIN
  if d < math.min(ARROW_FROM, here) then
    if P.arrow then lib.destroy_render(P.arrow) P.arrow = nil end
    return d, true
  end
  local orientation = (math.atan2(dx, -dy) / (2 * math.pi)) % 1
  local offset = {dx / d * 4, dy / d * 4}
  local obj = P.arrow
  if obj and obj.valid then
    pcall(function()
      obj.orientation = orientation
      obj.target = {entity = player.character, offset = offset}
    end)
  else
    P.arrow = lib.draw("draw_sprite", {
      sprite = "utility/indication_arrow", orientation = orientation, x_scale = 2.5, y_scale = 2.5,
      target = {entity = player.character, offset = offset}, surface = surface, players = {player},
      render_layer = "arrow",
    })
  end
  return d, false
end

-- "10 of 11", or "10 of 11 · step 9 done earlier" when steps went by unseen
local function count_caption(S, step_n)
  local early = S.early or {}
  if #early == 0 then return {"toc-guide.count", step_n, #G.STEPS} end
  return {"toc-guide.count-early", step_n, #G.STEPS, table.concat(early, ", "), #early}
end

local function tech_list(step)
  local force = game.forces["player"]
  local out = {""}
  for i, name in ipairs(step.techs) do
    local t = force.technologies[name]
    local key = (t and t.researched) and "toc-guide.tech-done" or "toc-guide.tech-todo"
    if i > 1 then out[#out + 1] = "\n" end
    out[#out + 1] = {key, tech_name(name)}
  end
  return out
end

local function show(player, P, step_n, S)
  local f = frame(player)
  local news = S.woke_news
  if news and game.tick - news.tick <= WOKE_SECONDS * 60 then
    f.inner.news.caption = woke_text(news.id)
    f.inner.news.visible = true
  else
    f.inner.news.visible = false
  end
  local step = G.STEPS[step_n]
  if not step then
    f.inner.body.caption = {"toc-guide." .. G.END}
    f.inner.where.caption = ""
    f.inner.list.visible = false
    f.head.count.caption = ""
    clear_marks(P)
    return
  end
  local body = {"toc-guide." .. step.id}
  for _, t in ipairs(step.name_techs or {}) do body[#body + 1] = tech_name(t) end
  f.inner.body.caption = body
  f.head.count.caption = count_caption(S, step_n)
  if step.techs then
    f.inner.list.caption = tech_list(step)
    f.inner.list.visible = true
  else
    f.inner.list.visible = false
  end
  local target = step.target and step.target(player)
  local d, here = point(player, P, step, target)
  local wait = here and step.wait and step.wait()
  if wait and wait > 0 then
    f.inner.where.caption = {"toc-guide.here-wait", wait}
  elseif here then
    f.inner.where.caption = {"toc-guide.here"}
  elseif d then
    f.inner.where.caption = {"toc-guide.distance", math.floor(d)}
  else
    f.inner.where.caption = ""
  end
end

-- A ruin of act I that has just woken: its news shows in the window and in the chat.
local function watch_wakes(S)
  if not S.woke then
    -- first second with this code (or an old save): what is awake already says nothing
    S.woke = {}
    for _, id in ipairs(G.WOKE) do if awake(id) then S.woke[id] = true end end
    return
  end
  for _, id in ipairs(G.WOKE) do
    if awake(id) and not S.woke[id] then
      S.woke[id] = true
      S.woke_news = {id = id, tick = game.tick}
      lib.note(woke_text(id))
    end
  end
end

-- Once a second from control.lua.
function G.tick()
  if not storage.world_built then return end
  local S = state()
  -- steps already done (an old save, or a player ahead of the guide) are skipped
  -- a save whose guide had already ended with the 8 steps of v0.9.5: the new steps it has
  -- done already are skipped quietly, so a finished act I does not see the end note again
  local quiet = S.n_steps == nil and S.step > 8
  S.n_steps = #G.STEPS
  local moved, first = false, true
  while G.STEPS[S.step] and G.STEPS[S.step].done() do
    S.history = S.history or {}
    -- the first step done is the one on screen; any after it went by unseen, done earlier
    -- (apuesta, 17 Dec 2026: the count jumped from 8 to 10 and nothing said why)
    S.history[#S.history + 1] = {id = G.STEPS[S.step].id, tick = game.tick, early = not first or nil}
    if first then S.early = {} elseif not quiet then S.early[#S.early + 1] = S.step end
    first = false
    S.step = S.step + 1
    if not quiet then S.step_tick = game.tick end
    moved = not quiet
  end
  -- one sound however many steps were skipped at once (an old save can skip three)
  if moved then
    for _, player in pairs(game.connected_players) do
      lib.sound(player, {"utility/new_objective", "utility/console_message"})
    end
  end
  watch_wakes(S)
  -- a step with places to reveal charts them once (before 0.9.6 S.revealed was one boolean, for next-ruins)
  if type(S.revealed) ~= "table" then S.revealed = {["next-ruins"] = S.revealed or nil} end
  local cur = G.STEPS[S.step]
  if cur and cur.reveal and not S.revealed[cur.id] then
    S.revealed[cur.id] = true
    lib.reveal(cur.reveal)
  end
  local news_on = S.woke_news and game.tick - S.woke_news.tick <= WOKE_SECONDS * 60
  local over = not G.STEPS[S.step] and game.tick - (S.step_tick or 0) > END_SECONDS * 60 and not news_on
  for _, player in pairs(game.players) do
    local P = S.players[player.index] or {}
    S.players[player.index] = P
    -- the act goals open the moment the incline wakes and carry its news (apuesta, 17 Dec 2026,
    -- Claude: a round-4 playtest saw nothing on screen for 20 minutes after act I): a player with
    -- the goals on gets them straight away, in the guide's place; the end note stays for the rest
    -- (incline awake, not "steps over": a step left undone, as after /toc-wake, kept the guide's
    -- window and arrow under the goals' own)
    if over or not player.connected or not wanted(player) or (awake("incline") and goals_wanted(player)) then
      hide(player, P)
    else
      show(player, P, S.step, S)
    end
  end
end

G.engine_running = engine_running
G.tech_name = tech_name
-- shared with the act goals (scripts/goals.lua): the same arrow, pins and research list
G.point, G.clear_marks, G.add_pin, G.style_text = point, clear_marks, add_pin, style_text
G.tech_list = tech_list
G.HERE_MIN = HERE_MIN

-- What an act I ruin just gave back, while it is news (the act goals show the incline's).
function G.news()
  local S = state()
  local n = S.woke_news
  if n and game.tick - n.tick <= WOKE_SECONDS * 60 then return woke_text(n.id) end
end

-- The start guide is over (act I done and its closing words shown), whether or not a player
-- has it turned on: the act goals take over from here.
function G.finished()
  local S = state()
  if G.STEPS[S.step] then return false end
  local news_on = S.woke_news and game.tick - S.woke_news.tick <= WOKE_SECONDS * 60
  return game.tick - (S.step_tick or 0) > END_SECONDS * 60 and not news_on
end

function G.current()
  local S = state()
  local step = G.STEPS[S.step]
  return step and step.id or G.END, S.step
end

return G
