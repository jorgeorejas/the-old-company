-- The start guide (apuesta, 16 Dec 2026): one plain step at a time for the first
-- hours of act I, in its own small window, apart from the radio (Morwen never
-- explains a mechanic). Each step can point at a place: an arrow next to the
-- player and a pin on the map. It never names the piece a ruin is missing.
-- Words: locale/*/guide.cfg, section [toc-guide]. Off with the per-player
-- setting toc-guide.
local lib = require("scripts.lib")
local layout = require("layout")

local G = {}

local function ruin_centre(id)
  local r = lib.find_ruin(id)
  return r and {x = r.x, y = r.y}
end

local function produced(item)
  local force = game.forces["player"]
  local surface = game.surfaces[lib.SURFACE]
  local n = 0
  pcall(function() n = force.get_item_production_statistics(surface).get_input_count(item) end)
  if n == 0 then pcall(function() n = force.item_production_statistics.get_input_count(item) end) end
  return n
end

local function ruin(id) return storage.ruins and storage.ruins[id] or {} end
local function awake(id) return lib.is_awake(id) end

-- Each step: id (locale key), where it points (a function, so it can follow the
-- nearest place still to find), and when it is done.
G.STEPS = {
  {id = "go-washery", target = function() return ruin_centre("washery") end, place = "washery",
   done = function() return ruin("washery").discovered_tick ~= nil or awake("washery") end},
  {id = "study", target = function() return ruin_centre("washery") end,
   done = function() local R = ruin("washery") return (R.study or 0) >= 15 or R.machine ~= nil or awake("washery") end},
  {id = "smelt",
   done = function() return produced("iron-plate") >= 20 or awake("washery") end},
  {id = "fill-gap", target = function() return ruin_centre("washery") end,
   done = function() local R = ruin("washery") return (R.machine and R.machine.valid) or awake("washery") end},
  {id = "wake",
   done = function() return awake("washery") end},
  {id = "power", target = function() return {x = layout.pond.x, y = layout.pond.y} end,
   done = function() return storage.guide.engine or produced("automation-science-pack") > 0 end},
  {id = "research",
   done = function()
     local t = game.forces["player"].technologies["automation"]
     return t and t.researched
   end},
  {id = "next-ruins", reveal = {"pumphouse", "limekilns"},
   target = function(player)
     local best, bd
     for _, id in pairs({"pumphouse", "limekilns"}) do
       if not ruin(id).discovered_tick and not awake(id) then
         local c = ruin_centre(id)
         local d = lib.dist(player.position, c)
         if not bd or d < bd then best, bd = c, d end
       end
     end
     return best
   end,
   done = function()
     return (ruin("pumphouse").discovered_tick or awake("pumphouse"))
       and (ruin("limekilns").discovered_tick or awake("limekilns"))
   end},
}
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

local function frame(player)
  local screen = player.gui.screen
  local f = screen.toc_guide
  if f and f.valid then return f end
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
  local body = lib.add_el(inner, {type = "label", name = "body", caption = ""})
  local hint = lib.add_el(inner, {type = "label", name = "where", caption = ""})
  pcall(function()
    body.style.single_line = false
    body.style.width = 300
    hint.style.single_line = false
    hint.style.width = 300
    hint.style.font_color = {0.7, 0.7, 0.7}
    hint.style.top_margin = 4
    head.count.style.left_margin = 8
    head.count.style.top_margin = 2
  end)
  pcall(function()
    local scale = player.display_scale
    -- right of the radio window, so the two never cover each other
    f.location = {x = math.floor(440 * scale), y = math.floor(110 * scale)}
  end)
  return f
end

local function clear_marks(P)
  if P.arrow then lib.destroy_render(P.arrow) P.arrow = nil end
  if P.tag and P.tag.valid then P.tag.destroy() end
  P.tag, P.tag_step = nil, nil
end

local function hide(player, P)
  local f = player.gui.screen.toc_guide
  if f and f.valid then f.destroy() end
  clear_marks(P)
end

local ARROW_FROM = 40 -- tiles: closer than this the place is in sight

local function point(player, P, step, target)
  local surface = game.surfaces[lib.SURFACE]
  if not (target and player.character and player.surface == surface) then
    clear_marks(P)
    return
  end
  -- the map pin
  if P.tag_step ~= step.id or not (P.tag and P.tag.valid) then
    if P.tag and P.tag.valid then P.tag.destroy() end
    P.tag = nil
    -- a pin needs charted ground: chart a small patch round the place (it shows next second)
    pcall(player.force.chart, surface, {{target.x - 16, target.y - 16}, {target.x + 16, target.y + 16}})
    pcall(function()
      -- a chart tag's text is a plain string, not localised: the pin is an icon only
      P.tag = player.force.add_chart_tag(surface, {position = target, icon = {type = "virtual", name = "signal-check"}})
    end)
    P.tag_step = step.id
  elseif P.tag.position.x ~= target.x or P.tag.position.y ~= target.y then
    pcall(function() P.tag.position = target end)
  end
  -- the arrow beside the player
  local p = player.position
  local dx, dy = target.x - p.x, target.y - p.y
  local d = math.sqrt(dx * dx + dy * dy)
  if d < ARROW_FROM then
    if P.arrow then lib.destroy_render(P.arrow) P.arrow = nil end
    return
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
  return d
end

local function show(player, P, step_n)
  local f = frame(player)
  local step = G.STEPS[step_n]
  if not step then
    f.inner.body.caption = {"toc-guide." .. G.END}
    f.inner.where.caption = ""
    f.head.count.caption = ""
    clear_marks(P)
    return
  end
  f.inner.body.caption = {"toc-guide." .. step.id}
  f.head.count.caption = {"toc-guide.count", step_n, #G.STEPS}
  local d = point(player, P, step, step.target and step.target(player))
  if d then
    f.inner.where.caption = {"toc-guide.distance", math.floor(d)}
  elseif step.target and step.target(player) then
    f.inner.where.caption = {"toc-guide.here"}
  else
    f.inner.where.caption = ""
  end
end

-- Once a second from control.lua.
function G.tick()
  if not storage.world_built then return end
  local S = state()
  -- steps already done (an old save, or a player ahead of the guide) are skipped
  while G.STEPS[S.step] and G.STEPS[S.step].done() do
    S.history = S.history or {}
    S.history[#S.history + 1] = {id = G.STEPS[S.step].id, tick = game.tick}
    S.step = S.step + 1
    S.step_tick = game.tick
    local next_step = G.STEPS[S.step]
    if next_step and next_step.reveal then lib.reveal(next_step.reveal) end
    for _, player in pairs(game.connected_players) do
      lib.sound(player, {"utility/new_objective", "utility/console_message"})
    end
  end
  if G.STEPS[S.step] and G.STEPS[S.step].reveal and not S.revealed then
    S.revealed = true
    lib.reveal(G.STEPS[S.step].reveal)
  end
  local over = not G.STEPS[S.step] and game.tick - (S.step_tick or 0) > END_SECONDS * 60
  for _, player in pairs(game.players) do
    local P = S.players[player.index] or {}
    S.players[player.index] = P
    if over or not player.connected or not wanted(player) then
      hide(player, P)
    else
      show(player, P, S.step)
    end
  end
end

function G.on_built(e)
  if e.name == "steam-engine" then state().engine = true end
end

function G.current()
  local S = state()
  local step = G.STEPS[S.step]
  return step and step.id or G.END, S.step
end

return G
