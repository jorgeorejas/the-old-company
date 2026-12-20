-- The coast of acts III and IV on an older save (scripts/act3/terrain.lua, scripts/act4/terrain.lua).
local mapgen = require("scripts.mapgen")
local TERRAIN = require("terrain")
local act3_terrain = require("scripts.act3.terrain")
local act4_terrain = require("scripts.act4.terrain")

-- The coast of acts III and IV (0.10.2): the map grows east and south to T.BOUNDS
-- (terrain.lua). On an older save the map was 4000 x 2500 and every chunk past its edge was
-- made as the void: widen the map, let those chunks be made again (only where the player
-- built nothing: nothing can stand on the void), and shape the coast's chunks it already has.
local C = {VERSION = 1}

function C.upgrade(surface)
  local mgs = surface.map_gen_settings
  if (mgs.width or 0) < TERRAIN.MAP_SIZE.width or (mgs.height or 0) < TERRAIN.MAP_SIZE.height then
    mgs.width = math.max(mgs.width or 0, TERRAIN.MAP_SIZE.width)
    mgs.height = math.max(mgs.height or 0, TERRAIN.MAP_SIZE.height)
    surface.map_gen_settings = mgs
  end
  local B, void = TERRAIN.BOUNDS, {}
  for chunk in surface.get_chunks() do
    if surface.is_chunk_generated(chunk) then
      local a = chunk.area
      local inner = {{math.max(a.left_top.x, B.x1), math.max(a.left_top.y, B.y1)},
        {math.min(a.right_bottom.x, B.x2), math.min(a.right_bottom.y, B.y2)}}
      if inner[1][1] < inner[2][1] and inner[1][2] < inner[2][2]
        and surface.count_tiles_filtered{area = inner, name = "out-of-map", limit = 1} > 0
        and not mapgen.player_built(surface, a) then
        void[#void + 1] = {x = chunk.x, y = chunk.y}
      end
    end
  end
  for _, c in pairs(void) do surface.delete_chunk(c) end
  act3_terrain.prepare(surface)
  act4_terrain.prepare(surface)
  storage.coast_terrain = C.VERSION
  return #void
end


return C
