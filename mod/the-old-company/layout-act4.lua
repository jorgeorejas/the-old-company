-- The Old Company · Act IV layout: Number One Works (docs/acto4.md).
-- Absolute tile coordinates, same frame as layout.lua. The promontory north-east of Saltmouth,
-- measured on the generated tiles (seed 8960000) in a headless game, 18 Dec 2026.
--
-- Slice 7 of docs/prototipo.md lays the ground only: the broken causeway from the end of the
-- bar to the gate (a shoal you can wade), and clear ground inside the wall, under the slag tip
-- and under the works board. The wall, the furnace and the launch pad come in later slices;
-- their places are reserved here (tools/factorio/e2e_act3.py checks them).
return {
  -- Everything act IV touches, plus the causeway band.
  box = {left_top = {x = 2140, y = 130}, right_bottom = {x = 2760, y = 620}},

  -- The Number One causeway: the old line from works-gate (the end of act III's bar) over the
  -- islet to the gate in the wall. Sunk: a shoal you can wade, until the villages rebuild it
  -- with their Trust (works board on the islet).
  causeway = {id = "number-one-causeway",
    line = {{2100, 645}, {2130, 605}, {2165, 560}, {2186, 528}, {2330, 528}},
    cost = 2500, board = {x = 2172, y = 560}},

  -- The wall of the works (one tile thick), its gate (x 2330, y 524-531) and the postern.
  wall = {left_top = {x = 2330, y = 290}, right_bottom = {x = 2490, y = 550}},
  gate = {x = 2330, y1 = 524, y2 = 531},
  postern = {x = 2330, y = 510},

  furnace = {x = 2420.5, y = 440.5},
  launchpad = {x = 2420.5, y = 330.5},

  -- Reserved sites: `land` must be dry ground, cleared of trees, rocks and cliffs.
  sites = {
    -- inside the wall, all of it (the ruins, the offices, the sidings)
    {id = "works", land = {left_top = {x = 2331, y = 291}, right_bottom = {x = 2490, y = 550}}},
    {id = "offices", land = {left_top = {x = 2344, y = 494}, right_bottom = {x = 2360, y = 506}}},
    {id = "furnace", land = {left_top = {x = 2362, y = 420}, right_bottom = {x = 2460, y = 512}}},
    {id = "plates", land = {left_top = {x = 2403, y = 415}, right_bottom = {x = 2437, y = 417}}},
    {id = "launchpad", land = {left_top = {x = 2400, y = 315}, right_bottom = {x = 2445, y = 345}}},
    {id = "slag-tip", land = {left_top = {x = 2296, y = 437}, right_bottom = {x = 2304, y = 443}}},
    {id = "causeway-board", at = {x = 2172, y = 560}},
    {id = "postern", at = {x = 2328, y = 510}},
  },
}
