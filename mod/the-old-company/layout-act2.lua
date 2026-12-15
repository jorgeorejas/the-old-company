-- The Old Company · Act II layout, first slice: Cwm Doran (the iron basin).
-- Absolute tile coordinates, same frame as layout.lua (map 4000 x 2500 centred on 0, 0).
-- East of the gorge mouth (x = -310) the trunk river and the old line carry on east;
-- Cwm Doran opens to the south of them. Samar and Emsbach come later.
return {
  -- Everything this slice touches; chunks outside it are left to act I.
  box = {left_top = {x = -320, y = -320}, right_bottom = {x = 480, y = 420}},
  -- Where "you reach the three basins" (message 8) and "Cwm Doran" (message 16) fire.
  basins_x = -290,
  doran = {x = 90, y = 120, radius = 170},

  river = {width = 16, -- same tile as act I: no landfill
    points = {{-310, -240}, {-150, -262}, {50, -252}, {250, -222}, {470, -205}}},
  old_rail = {{-310, -200}, {-180, -188}, {-60, -168}, {60, -156}, {200, -146}, {470, -140}},

  resources = {
    {name = "iron-ore", x = 140, y = 130, radius = 52, amount = 1200000}, -- Doran iron
    {name = "coal", x = -130, y = 70, radius = 30, amount = 250000},
    {name = "stone", x = -200, y = -60, radius = 22, amount = 120000},
    {name = "copper-ore", x = 330, y = 40, radius = 26, amount = 150000},
  },

  -- Grindle Row: a terrace at the bottom of the valley, with a halt on the old line.
  village = {
    id = "grindle", x = 10, y = -112,
    halt = {x = 10, y = -164},
    depot = {x = 10, y = -146},   -- 6 x 2 Company goods shed, open to the player
    signal = {x = 16, y = -146},  -- constant combinator: what is missing for 30 min
    -- Each terrace house is 7 x 5. Row 1 stands at the start; row 2 is the new street.
    rows = {
      {y = -112, x = {-38, -26, -14, -2, 10, 22, 34, 46}},
      {y = -94, x = {-26, -14, -2, 10, 22, 34}},
    },
    street2_label = {x = 4, y = -86},
  },

  -- Big ruins of this slice, built in later phases (kept here so terrain clears them).
  hollowcross_origin = {x = 520, y = 24},  -- even: rails sit on a 2-tile grid
  ruins = {
    {id = "maestro", name = "Maestro Pit", x = 180, y = 300, w = 40, h = 30},
    -- signal ruin 1 (scripts/signals): origin {x = 520, y = 25}; track spans x 508..673, y -128..178
    {id = "hollowcross", name = "Hollow Cross Junction", x = 590, y = 25, w = 170, h = 306},
  },
}
