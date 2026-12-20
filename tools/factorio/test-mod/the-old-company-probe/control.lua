-- Test-only (tools/factorio/e2e_package.py): what The Old Company did in a Freeplay game.
-- A mod cannot read another mod's chat lines or storage: this writes what it can see of the world.
local MOD = "the-old-company"
local AT = 180

local function gui_of(element, out)
  for _, child in pairs(element.children) do
    if child.get_mod() == MOD then out[#out + 1] = child.name ~= "" and child.name or child.type end
    gui_of(child, out)
  end
end

script.on_nth_tick(AT, function(event)
  if event.tick ~= AT then return end
  local o = {tick = event.tick, level = script.level and script.level.level_name, mods = script.active_mods,
    surfaces = {}, gui = {}, drawings = #rendering.get_all_objects(MOD), entities = 0, techs = {},
    players = #game.players, peaceful = game.surfaces.nauvis.peaceful_mode}
  for _, s in pairs(game.surfaces) do o.surfaces[#o.surfaces + 1] = s.name end
  for _, p in pairs(game.players) do
    for _, root in pairs({p.gui.screen, p.gui.left, p.gui.top, p.gui.center, p.gui.relative, p.gui.goal}) do
      gui_of(root, o.gui)
    end
  end
  for _, s in pairs(game.surfaces) do
    for _, e in pairs(s.find_entities()) do
      if e.name:sub(1, 4) == "toc-" then o.entities = o.entities + 1 end
    end
  end
  for name, t in pairs(game.forces.player.technologies) do
    if name:sub(1, 4) == "toc-" and t.researched then o.techs[#o.techs + 1] = name end
  end
  helpers.write_file("toc-probe/freeplay.json", helpers.table_to_json(o))
end)
