-- The Old Company · Act II layout, first slice: Cwm Doran (the iron basin).
-- Absolute tile coordinates, same frame as layout.lua (map 4000 x 2500 centred on 0, 0).
-- Across the strait (terrain.lua), on the island to the east, the old line carries on east;
-- Cwm Doran opens to the south of it. Samar and Emsbach come later. The ground comes from the map generator.
return {
  -- Everything this slice touches; chunks outside it are left to act I.
  box = {left_top = {x = 330, y = -200}, right_bottom = {x = 1260, y = 680}},
  -- Where "you reach the three basins" (message 8) and "Cwm Doran" (message 16) fire.
  basins_x = 470, basins_y = -40,
  doran = {x = 770, y = 240, radius = 170},

  old_rail = {{500, -68}, {620, -48}, {740, -36}, {880, -26}, {1150, -20}},

  resources = {
    {name = "iron-ore", x = 820, y = 250, radius = 52, amount = 1200000}, -- Doran iron
    {name = "coal", x = 550, y = 190, radius = 30, amount = 250000},
    {name = "stone", x = 480, y = 60, radius = 22, amount = 120000},
    {name = "copper-ore", x = 1010, y = 160, radius = 26, amount = 150000},
  },

  -- Grindle Row: a terrace at the bottom of the valley, with a halt on the old line.
  village = {
    id = "grindle", x = 690, y = 8,
    halt = {x = 690, y = -44},
    depot = {x = 690, y = -26},   -- 6 x 2 Company goods shed, open to the player
    signal = {x = 696, y = -26},  -- constant combinator: what is missing for 30 min
    -- Each terrace house is 7 x 5. Row 1 stands at the start; row 2 is the new street.
    rows = {
      {y = 8, x = {642, 654, 666, 678, 690, 702, 714, 726}},
      {y = 26, x = {654, 666, 678, 690, 702, 714}},
    },
    street2_label = {x = 684, y = 34},
  },

  -- Big ruins of this slice, built in later phases (kept here so terrain clears them).
  hollowcross_origin = {x = 1070, y = 500},  -- even: rails sit on a 2-tile grid
  ruins = {
    {id = "maestro", name = "Maestro Pit", x = 860, y = 390, w = 40, h = 30},
    -- signal ruin 1 (scripts/signals): origin {x = 1070, y = 500}; track spans x origin -12..153, y origin -152..154
    {id = "hollowcross", name = "Hollow Cross Junction", x = 1140, y = 501, w = 170, h = 306},
  },
}
