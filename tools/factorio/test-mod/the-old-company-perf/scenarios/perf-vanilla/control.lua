-- Plain freeplay for the performance test (tools/factorio/e2e_perf.py): the same big base as in
-- the mod's scenarios, built by remote.call("toc_perf", "build", "nauvis", ...), without The Old
-- Company. Peaceful and without enemies, as the Valley is (control.lua of the mod: no_enemies_mode
-- and peaceful_mode), so the two differ only by the mod.
require('__base__/script/freeplay/control.lua')
local handler = require("event_handler")
handler.add_lib({on_init = function()
  local s = game.surfaces.nauvis
  local mgs = s.map_gen_settings
  mgs.no_enemies_mode = true
  s.map_gen_settings = mgs
  s.peaceful_mode = true
  for _, e in pairs(s.find_entities_filtered{force = "enemy"}) do e.destroy() end
end})
