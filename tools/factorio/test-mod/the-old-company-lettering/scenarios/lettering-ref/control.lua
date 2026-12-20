-- The game's own lettering on a plain map, the reference the mod's signs are judged against
-- (tools/factorio/lettering_ref.py, docs/arte.md «Texto en el mundo»). Built once at the start;
-- remote.call("lettering", "build") rebuilds it. Nothing here is the mod's but one toc-sign,
-- set up as the vanilla panel is, for a side-by-side.
local W = 48  -- half width of the strip

local function flat(s)
  local tiles = {}
  for x = -W - 8, W + 8 do
    for y = -24, 24 do tiles[#tiles + 1] = {name = "grass-1", position = {x, y}} end
  end
  s.set_tiles(tiles)
  for _, e in pairs(s.find_entities_filtered{area = {{-W - 8, -24}, {W + 8, 24}}}) do
    if e.type ~= "character" then e.destroy() end
  end
  s.destroy_decoratives{area = {{-W - 8, -24}, {W + 8, 24}}}
end

local function make(s, t)
  t.force = t.force or "player"
  local e = s.create_entity(t)
  if not e then error("could not place " .. t.name .. " at " .. serpent.line(t.position)) end
  return e
end

local function panel(s, name, pos, text, icon, chart)
  local e = make(s, {name = name, position = pos})
  e.display_panel_text = text
  if icon then e.display_panel_icon = {type = "item", name = icon} end
  e.display_panel_always_show = true
  e.display_panel_show_in_chart = chart ~= false
  return e
end

local placed = {}

local function build()
  local s = game.surfaces.nauvis
  s.request_to_generate_chunks({0, 0}, 4)
  s.force_generate_chunk_requests()
  flat(s)
  s.always_day = true
  placed = {}
  -- Row 1, y = -8: a straight line of rail with two named stops (the vanilla place name).
  for x = -W, W, 2 do make(s, {name = "straight-rail", position = {x, -9}, direction = defines.direction.east}) end
  local stop1 = make(s, {name = "train-stop", position = {-20, -11}, direction = defines.direction.west})
  stop1.backer_name = "Halfway Loop"
  local stop2 = make(s, {name = "train-stop", position = {12, -11}, direction = defines.direction.west})
  stop2.backer_name = "Grindle Village"
  placed.stops = {stop1.position, stop2.position}
  -- Row 2, y = -2: vanilla display panels, Alt caption on, map caption on.
  placed.panels = {
    panel(s, "display-panel", {-24, -2}, "Halfway Loop", nil).position,
    panel(s, "display-panel", {-16, -2}, "Halfway Loop", "iron-plate").position,
    panel(s, "display-panel", {-8, -2}, "Number One Pit", "coal").position,
  }
  if prototypes.entity["toc-lettering-panel-2x1"] then
    placed.panels[#placed.panels + 1] = panel(s, "toc-lettering-panel-2x1", {2, -2}, "Halfway Loop", nil).position
    placed.panels[#placed.panels + 1] = panel(s, "toc-lettering-panel-3x1", {12, -2}, "Halfway Loop", nil).position
  end
  if prototypes.entity["toc-sign"] then
    placed.sign = panel(s, "toc-sign", {24, -2}, "Halfway Loop", nil).position
  end
  -- Row 3, y = 6: machines with their Alt-mode icons (recipe, fluid, filters, no power).
  local a1 = make(s, {name = "assembling-machine-2", position = {-24, 6}})
  a1.set_recipe("iron-gear-wheel")
  local a2 = make(s, {name = "assembling-machine-2", position = {-18, 6}})
  a2.set_recipe("copper-cable")
  local cp = make(s, {name = "chemical-plant", position = {-12, 6}})
  cp.set_recipe("plastic-bar")
  local f = make(s, {name = "stone-furnace", position = {-6, 6}})
  f.insert({name = "coal", count = 10})
  f.insert({name = "iron-ore", count = 50})
  local ins = make(s, {name = "fast-inserter", position = {-2, 6}})
  ins.use_filters = true
  ins.set_filter(1, "iron-plate")
  make(s, {name = "transport-belt", position = {1, 6}})
  local sp = make(s, {name = "splitter", position = {4, 6}, direction = defines.direction.north})
  sp.splitter_filter = {name = "copper-plate"}
  sp.splitter_output_priority = "left"
  local tank = make(s, {name = "storage-tank", position = {10, 6}})
  tank.insert_fluid({name = "water", amount = 20000})
  make(s, {name = "small-lamp", position = {15, 6}})
  placed.machines = {-24, 6}
end

remote.add_interface("lettering", {
  build = build,
  where = function() rcon.print(helpers.table_to_json(placed)) end,
})

script.on_init(function()
  build()
end)
