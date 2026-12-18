-- The Old Company · Act II layout, first slice: Cwm Doran (the iron basin).
-- Absolute tile coordinates, same frame as layout.lua (map 4000 x 2500 centred on 0, 0).
-- Across the strait (terrain.lua), on the island to the east, the old line carries on east;
-- Cwm Doran opens to the south of it; Samar is the south of the same island and Emsbach the
-- land east of it, across the Kessick channel. The ground comes from the map generator
-- (plain Nauvis, seed 8960000); every place below was read off art/screens/nauvis/valley-8960000.png.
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
    -- Each terrace house is 7 x 5. Row 1 stands at the start; row 2 is the new street (stage 2),
    -- row 3 comes with bread and tins (stage 3). Rows 2 and 3 stand west of the bay that comes
    -- up to the terrace from the south (land ends at x ~ 664 below y = 20).
    rows = {
      {y = 8, x = {642, 654, 666, 678, 690, 702, 714, 726}},
      {y = 26, x = {598, 610, 622, 634, 646, 658}},
      {y = 44, x = {604, 616, 628, 640, 652}},
    },
    yard = {left_top = {x = 588, y = -29}, right_bottom = {x = 734, y = 50}},
    street2_label = {x = 628, y = 34},
    -- Bread under this freshness only pays half Trust (Grindle Row wants it fresh).
    fresh_bread = 0.75,
    unlocks = "toc-company-bakery",  -- stage 2 (tree decisions, 16 Dec)
  },

  -- Samar (the copper valley) and Emsbach (coal and the Company's books): the south of the
  -- island and the land east of it. Their chunks are shaped apart from Cwm Doran's (terrain.lua).
  south = {
    box = {left_top = {x = 860, y = -40}, right_bottom = {x = 1620, y = 1060}},
    samar = {x = 1060, y = 820, radius = 200},     -- message 17 (Samar and Low Kessick)
    emsbach = {x = 1500, y = 900, radius = 120},   -- message 18
    -- The old line's south branch: leaves the main line east of Grindle Row, runs down the
    -- island between the Maestro and Hollow Cross, through Low Kessick and across the channel
    -- (flat, y = 840, so the villages can lay straight track on it) to Emsbach.
    rail = {{950, -24}, {935, 150}, {960, 330}, {1000, 560}, {1010, 690}, {1060, 740},
      {1180, 760}, {1270, 830}, {1290, 840}, {1430, 840}, {1470, 860}, {1500, 880}},
    -- The broken bridge across the Kessick channel: a shoal you can wade, until the villages
    -- rebuild it with their Trust (scripts/act2/works.lua).
    bridge = {id = "emsbach-bridge", from = {x = 1296, y = 840}, to = {x = 1424, y = 840},
      band = 14, cost = 1500, board = {x = 1282, y = 834}, label = {x = 1360, y = 832}},
    resources = {
      {name = "copper-ore", x = 1170, y = 930, radius = 58, amount = 1400000}, -- Samar copper
      {name = "coal", x = 960, y = 880, radius = 24, amount = 200000},
      {name = "stone", x = 930, y = 990, radius = 18, amount = 80000},
      {name = "coal", x = 1510, y = 950, radius = 48, amount = 1200000},  -- Emsbach coal
      {name = "stone", x = 1460, y = 792, radius = 20, amount = 150000},
    },
  },

  -- Low Kessick, the second village (Samar): a terrace under the line, by its halt.
  -- Its habit: it keeps its lamps lit at night for the ones who didn't come up, and it
  -- pays double Trust for tins.
  low_kessick = {
    id = "lowkessick", x = 1060, y = 770,
    halt = {x = 1060, y = 740},
    depot = {x = 1060, y = 754},
    signal = {x = 1066, y = 754},
    rows = {
      {y = 770, x = {1018, 1030, 1042, 1054, 1066, 1078, 1090, 1102}},
      {y = 788, x = {1024, 1036, 1048, 1060, 1072, 1084}},
      {y = 806, x = {1030, 1042, 1054, 1066, 1078}},
    },
    yard = {left_top = {x = 1008, y = 748}, right_bottom = {x = 1112, y = 812}},
    tins_trust = 2,                  -- x2 Trust for tins
    -- the stone for its bricks (stage 2): Samar's stone, the nearest to the village
    stone = {x = 930, y = 990},
    lamps_lit = true,
    unlocks = "toc-company-cannery", -- stage 2
  },

  -- Big ruins of this slice, built in later phases (kept here so terrain clears them).
  hollowcross_origin = {x = 1070, y = 500},  -- even: rails sit on a 2-tile grid
  -- signal ruin 2 (scripts/signals, since 0.9.10): Emsbach, by the old line's end. Not in
  -- `ruins` below: terrain would dry its whole box; the engine dries only its corridors.
  tallymans = {id = "tallymans-crossing", origin = {x = 1520, y = 900},
    -- the ruin's box (absolute): through line x 1521, y 821-1019; weighbridge line y 901, x 1391-1621
    box = {left_top = {x = 1385, y = 795}, right_bottom = {x = 1625, y = 1025}}},
  ruins = {
    {id = "maestro", name = "Maestro Pit", x = 860, y = 390, w = 40, h = 30},
    -- signal ruin 1 (scripts/signals): origin {x = 1070, y = 500}; track spans x origin -12..153, y origin -152..154
    {id = "hollowcross", name = "Hollow Cross Junction", x = 1140, y = 501, w = 170, h = 306},
  },
}
