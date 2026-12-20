-- The Old Company · Act III layout: the Saltmouth coast (docs/acto3.md).
-- Absolute tile coordinates, same frame as layout.lua and layout-act2.lua. The ground is the map
-- generator's (terrain.lua: plain Nauvis, seed 8960000); every place below was measured on its
-- tiles in a headless game (18 Dec 2026), not only on its elevation.
--
-- Slice 7 of docs/prototipo.md lays the ground only: the viaduct, the estuary, the Ebbwater
-- marsh and its crude oil, the old lines, the bar, the Thornfell causeway, and clear dry ground
-- under every site. The ruins, the villages and the signal ruin come in later slices; their
-- places are reserved here so nothing else is built on them (tools/factorio/e2e_act3.py).
return {
  -- Everything act III touches. Overlaps act II's south box only at Marrow Bank (Emsbach).
  box = {left_top = {x = 1520, y = 620}, right_bottom = {x = 2300, y = 1260}},

  -- The old line from Emsbach to the viaduct: it leaves the east end of Tallyman's Crossing's
  -- weighbridge line (y = 901) and meets the viaduct at the estuary. Halfway Loop's own track
  -- (a signal ruin, slice 8) carries it on east from x 1694. A ruined trackbed, like act I's.
  old_rail = {{1621, 901}, {1634, 878}, {1646, 856}, {1694, 856}},

  -- The broken viaduct across the estuary: within `band` tiles of its span, water on the line
  -- is a shoal you can wade, until the Maestro Pit wakes (act II) and it is rebuilt.
  viaduct = {id = "viaduct", from = {x = 1646, y = 856}, to = {x = 1694, y = 856}, band = 12,
    label = {x = 1670, y = 846}},
  -- The estuary between Emsbach and Saltmouth: every water tile here takes no landfill and no
  -- rail supports (a look-alike of the game's water), so trains cross only on the viaduct.
  estuary = {left_top = {x = 1626, y = 770}, right_bottom = {x = 1722, y = 980}},

  -- The old branch to Saint Orrin, off Halfway Loop: a ruined trackbed the player can build on.
  orrin_branch = {{1960, 858}, {1975, 950}, {2010, 1020}, {2040, 1036}},

  -- The bar: the old line from Saltmouth's north shore out to works-gate, where act IV's
  -- causeway starts. Under water it is a shoal you can wade (the staithe's pier stands on it).
  bar = {{2084, 842}, {2102, 800}, {2106, 700}, {2100, 645}},

  -- The Thornfell causeway: sunk, a shoal you can wade; the villages rebuild it with their
  -- Trust (works board on the Saint Orrin side). 6,000 since 0.11.3 (apuesta, 19 Dec 2026, Claude:
  -- round 9 reached the coast with 4,815 Trust and found the 1,000 trivial; the Emsbach bridge
  -- costs 4,000 since round 8, and this one should take the coast's villages a while).
  thornfell_causeway = {id = "thornfell-causeway", from = {x = 2104, y = 1132}, to = {x = 2206, y = 1132},
    band = 6, cost = 6000, board = {x = 2096, y = 1126}},

  -- The Ebbwater marsh: the low lobe north-west of Saltmouth. Pumpjacks cannot stand on
  -- shallow water or mud in Factorio 2.1, so the marsh is wet ground with pools (apuesta,
  -- 18 Dec 2026, Claude: the fallback docs/acto3.md named). An ellipse with a ragged edge.
  -- Inside the Ebbwater Wells' box there are no pools (the ruin stands there).
  marsh = {x = 1758, y = 720, rx = 64, ry = 84, ground = {"grass-4", "dirt-6"}, pool = "water-mud",
    edge = "water-shallow", keep_dry = 5},

  -- Crude oil, the only ore of the coast (amount: 300 000 is 100 %).
  resources = {
    -- the four wells of the Ebbwater Wells ruin (the fourth is the gap)
    {name = "crude-oil", x = 1735, y = 705, amount = 165000},
    {name = "crude-oil", x = 1765, y = 715, amount = 165000},
    {name = "crude-oil", x = 1740, y = 745, amount = 165000},
    {name = "crude-oil", x = 1772, y = 752, amount = 165000},
    -- the player's, in the marsh
    {name = "crude-oil", x = 1730, y = 665, amount = 600000},
    {name = "crude-oil", x = 1758, y = 660, amount = 600000},
    {name = "crude-oil", x = 1786, y = 672, amount = 600000},
    {name = "crude-oil", x = 1798, y = 705, amount = 600000},
    {name = "crude-oil", x = 1808, y = 732, amount = 600000},
    -- the low strip along the north shore (on land: the shore is at y ~826 here)
    {name = "crude-oil", x = 1962, y = 836, amount = 600000},
    {name = "crude-oil", x = 1996, y = 834, amount = 600000},
  },

  -- Reserved sites (later slices build them). `land`: must be dry ground, cleared of trees,
  -- rocks and cliffs; `made`: the Company's made ground (the water in it is filled, as a
  -- staithe or a quay is built out into the sea); `water`: must stay water (ships moor there;
  -- with `dredge`, any land in it becomes water);
  -- `at`: a single tile that must be dry (`wade`: walkable, a shoal will do).
  sites = {
    {id = "marrow", land = {left_top = {x = 1540, y = 815}, right_bottom = {x = 1622, y = 850}}},
    -- beside the old line, on its embankment (the coast here is at x ~1634)
    {id = "marrow-halt", at = {x = 1638, y = 866}},
    {id = "ebbwater-wells", land = {left_top = {x = 1712, y = 680}, right_bottom = {x = 1800, y = 815}}},
    {id = "ebbwater", land = {left_top = {x = 1785, y = 815}, right_bottom = {x = 1880, y = 842}}},
    {id = "ebbwater-halt", at = {x = 1830, y = 858}},
    {id = "halfway-loop", land = {left_top = {x = 1700, y = 845}, right_bottom = {x = 2094, y = 857}}, made = true},
    -- the colliers' berth: a sandbank in it was dredged by the Company (`dredge`)
    {id = "staithe", land = {left_top = {x = 2000, y = 815}, right_bottom = {x = 2104, y = 846}}, made = true,
      water = {left_top = {x = 2114, y = 650}, right_bottom = {x = 2134, y = 700}}, dredge = true},
    {id = "orrin", land = {left_top = {x = 1990, y = 1040}, right_bottom = {x = 2095, y = 1100}}},
    {id = "orrin-halt", at = {x = 2040, y = 1036}},
    {id = "orrin-quay", land = {left_top = {x = 2100, y = 1008}, right_bottom = {x = 2168, y = 1072}}, made = true,
      water = {left_top = {x = 2174, y = 1000}, right_bottom = {x = 2194, y = 1064}}},
    {id = "thornfell-board", at = {x = 2096, y = 1126}},
    -- the islet is x ~2200-2272 at y 1150 and narrows to the south
    {id = "thornfell", land = {left_top = {x = 2204, y = 1150}, right_bottom = {x = 2256, y = 1212}}},
    {id = "works-gate", at = {x = 2100, y = 645}, wade = true},
  },

  -- Slice 8 (act III entry, v0.11.0; apuesta, 18 Dec 2026, Claude, docs/acto3.md) ------------
  -- m27 fires east of this x inside the box, once act III is open (the far end of the viaduct).
  entry_x = 1695,
  -- The rebuilt viaduct (act3.open, when the Maestro Pit wakes): an embankment over the shoal and
  -- straight track on y = 853, the line Halfway Loop runs on, from x 1641 to its buffer at 1688.
  -- The 6 tiles to the loop's first rail (x 1694) come when Halfway Loop wakes, so no train of
  -- the player's runs onto the single line while the Company's ghost trains still test it.
  viaduct_rail = {y = 853, x1 = 1641, x2 = 1687, gap = {1689, 1693}},
  -- Halfway Loop (signal ruin 4, scripts/signals/ruins.lua halfway_loop_valley): main line y 853
  -- from x 1695 to 2093, loop and spurs 4 tiles north. Origin even (rails on a 2-tile grid).
  halfway = {id = "halfway-loop", origin = {x = 1894, y = 852}},

  -- The coast's villages of this slice (scripts/act2/village.lua). Same goods shed, demand board
  -- and terrace houses (7 x 5) as act II, inside their reserved `land` sites. `act = 3`: their
  -- boards say "Waiting for the line" and they use nothing until act III opens.
  villages = {
    -- Marrow Bank, Emsbach side of the estuary. Its habit: it keeps the books. The Trust it earns
    -- is written in its ledger and paid every 20 minutes, with 10 % more.
    {id = "marrow", act = 3, x = 1585, y = 832,
      halt = {x = 1638, y = 866},
      depot = {x = 1612, y = 845},
      signal = {x = 1618, y = 845},
      rows = {
        {y = 820, x = {1550, 1562, 1574, 1586, 1598}},
        {y = 829, x = {1550, 1562, 1574, 1586, 1598}},
        {y = 838, x = {1550, 1562, 1574, 1586, 1598}},
        {y = 847, x = {1550, 1562, 1574, 1586, 1598}},
      },
      yard = {left_top = {x = 1540, y = 815}, right_bottom = {x = 1622, y = 850}},
      books = {every_min = 20, bonus = 0.1}},
    -- Saint Orrin, the harbour. Its habit: the fleet. Every 40 minutes the fleet comes in, and
    -- for 10 minutes the town uses three times everything; a full 30-minute reserve just holds.
    {id = "orrin", act = 3, x = 2050, y = 1075,
      halt = {x = 2040, y = 1036},
      depot = {x = 2040, y = 1046},
      signal = {x = 2046, y = 1046},
      rows = {
        {y = 1058, x = {2000, 2012, 2024, 2036, 2048, 2060, 2072, 2084}},
        {y = 1070, x = {2000, 2012, 2024, 2036, 2048, 2060, 2072, 2084}},
        {y = 1082, x = {2000, 2012, 2024, 2036, 2048, 2060, 2072, 2084}},
        {y = 1094, x = {2000, 2012, 2024, 2036, 2048, 2060, 2072, 2084}},
      },
      yard = {left_top = {x = 1990, y = 1040}, right_bottom = {x = 2095, y = 1100}},
      fleet = {every_min = 40, stay_min = 10, factor = 3}},
    -- Ebbwater, on the marsh by the wells (slice 9, v0.11.1). Its habit: it won't burn Company
    -- coal, not since the marsh fire. `fuel` takes the place of coal at every stage: solid fuel,
    -- 10 a minute, 3 Trust each (20 a minute at 1.5 from stage 3, as coal; since 0.11.3); it grows
    -- to stage 2 after `fuel_grow` of it.
    {id = "ebbwater", act = 3, x = 1830, y = 830,
      halt = {x = 1830, y = 858},
      depot = {x = 1864, y = 839},
      signal = {x = 1870, y = 839},
      rows = {
        {y = 820, x = {1798, 1810, 1822, 1834, 1846}},
        {y = 829, x = {1798, 1810, 1822, 1834, 1846}},
        {y = 838, x = {1798, 1810, 1822, 1834, 1846}},
        {y = 829, x = {1858, 1870}},
      },
      yard = {left_top = {x = 1785, y = 815}, right_bottom = {x = 1880, y = 842}},
      fuel = "solid-fuel", fuel_rate = 10, fuel_grow = 300},
    -- Thornfell, the empty village on the islet (slice 10, v0.11.2; apuesta, 18 Dec 2026, Claude,
    -- docs/acto3.md «El cierre en el juego»). Nobody lives there until the villages rebuild the
    -- causeway (`work`). All four rows of houses stand from the start, dark (`all_rows`); each
    -- stage lights one. Its habit: it remembers the winter. It grows only after `keep_min` minutes
    -- in a row with something of everything it wants in the shed (`keep_min` replaces the 600
    -- used); coal 20 a minute at stages 1 and 2 (`coal_rate`).
    {id = "thornfell", act = 3, x = 2232, y = 1160,
      halt = {x = 2214, y = 1153},
      depot = {x = 2232, y = 1205},
      signal = {x = 2238, y = 1205},
      rows = {
        {y = 1164, x = {2212, 2224, 2236, 2248}},
        {y = 1174, x = {2212, 2224, 2236, 2248}},
        {y = 1184, x = {2212, 2224, 2236, 2248}},
        {y = 1194, x = {2212, 2224, 2236, 2248}},
      },
      yard = {left_top = {x = 2204, y = 1150}, right_bottom = {x = 2256, y = 1212}},
      work = "thornfell-causeway", all_rows = true, keep_min = 30, coal_rate = 20},
  },

  -- Slice 9 (act III oil, v0.11.1; apuesta, 18 Dec 2026, Claude, docs/acto3.md) --------------
  -- The Ebbwater Wells (ruin 1): three Company wells (scenery; the script pumps their crude into
  -- the still), the fourth footing empty with a ring of Company pipe round it, a trunk pipe down
  -- to the still's crude inlet, the still (facing south: crude in on the north side, gas out on
  -- the south) and the gas holder straight on its gas outlet. Ebbwater burns the holder's gas;
  -- its street has the gas lamps.
  wells = {
    id = "ebbwater-wells",
    centre = {x = 1752, y = 760},
    decor = {{x = 1735.5, y = 705.5}, {x = 1765.5, y = 715.5}, {x = 1740.5, y = 745.5}},
    gap = {x = 1772.5, y = 752.5},
    -- the ring round the empty footing (any way a machine there faces, its outlet meets it)
    ring = {x1 = 1770.5, y1 = 750.5, x2 = 1774.5, y2 = 754.5},
    trunk = {{1770.5, 755.5}, {1770.5, 797.5}, {1751.5, 797.5}, {1751.5, 799.5}},
    still = {x = 1752.5, y = 802.5},
    holder = {x = 1751.5, y = 806.5},
    lamps = {{x = 1804.5, y = 824.5}, {x = 1828.5, y = 824.5}, {x = 1852.5, y = 824.5}},
    feed = 16.5,   -- crude a second from the three Company wells (5.5 each)
    burn = 10,     -- gas a second Ebbwater burns from the holder
    wake_rate = 11.4, -- still cycles a minute, over the last 60 s (95 % of 12)
    label = {x = 1752, y = 690},
  },
  -- Saint Orrin quay (ruin 2): the coast refinery (advanced oil processing) stopped because its
  -- light oil tank is full. Crude tank on its crude inlet, a water main on its water inlet, heavy
  -- oil by pipe to the heavy tank (the Company tanker takes it), light oil to the light tank and
  -- on to the empty footing north of it (a second water main beside it), gas up to the gas main
  -- that runs along the quay to Saint Orrin's town main, which burns it.
  quay = {
    id = "orrin-quay",
    centre = {x = 2128, y = 1040},
    refinery = {x = 2130.5, y = 1046.5},
    crude = {x = 2132.5, y = 1050.5, amount = 20000},
    water = {x = 2129.5, y = 1049.5},
    heavy = {x = 2124.5, y = 1042.5},
    heavy_pipe = {{2128.5, 1043.5}, {2126.5, 1043.5}},
    light = {x = 2129.5, y = 1041.5},
    light_pipe = {{2130.5, 1043.5}},
    stub = {x = 2128.5, y = 1039.5},
    gap = {x = 2129.5, y = 1037.5},
    gap_water = {x = 2130.5, y = 1039.5},
    gas_pipe = {{2132.5, 1043.5}, {2132.5, 1035.5}, {2103.5, 1035.5}},
    main = {x = 2101.5, y = 1034.5},
    main_burn = 20,         -- gas a second Saint Orrin burns (1,200 a minute)
    -- the tanker at the jetty, bow north, its port side a tile off the jetty head (x 2173) and its
    -- manifold on the jetty's pipe line (y 1044.5). Since 0.14.10 (apuesta, 20 Dec 2026, Claude,
    -- docs/arte.md «Pantalán»); it floated 9 tiles off the quay, x 2177-2186, y 1012-1040.
    tanker = {every_s = 240, stay_s = 60, takes = 2000,
      hull = {left_top = {x = 2174, y = 1033.5}, right_bottom = {x = 2183, y = 1061.5}}},
    -- the jetty out to it: a trestle from the quay edge (x 2168) to a concrete head, the heavy oil
    -- line along it to the loading arm (a prop at `at`). The Company's pipe from the heavy tank's
    -- south connection: a pipe on it, then an underground pipe from `under[1]` to `under[2]` at the
    -- quay edge, where the jetty's pipe comes up.
    jetty = {at = {x = 2170, y = 1044.5}, tank_pipe = {x = 2125.5, y = 1044.5},
      under = {{x = 2126.5, y = 1044.5}, {x = 2167.5, y = 1044.5}}},
    wake_rate = 10.8,       -- refinery cycles a minute, over the last 60 s (90 % of 12)
    label = {x = 2128, y = 1028},
  },

  -- Slice 10 (act III close, v0.11.2; apuesta, 18 Dec 2026, Claude, docs/acto3.md) -----------
  -- The Saltmouth ore staithe (ruin 4, the act's close). Iron ore goes into the two bunkers in the
  -- yard; the tipple at the end of the pier tips it into the collier alongside whenever what it
  -- reads on its wires (red and green summed) says T >= 60. The Company wired it to its clock (the
  -- red wire along the telegraph poles of the pier); the tide gauge beside the tipple has the real
  -- tide, and its wire was never run. A collier comes in on each high tide (T >= 60) and sails on
  -- the ebb; tipped with no collier alongside, the ore goes into the sea.
  staithe = {
    id = "staithe",
    centre = {x = 2084, y = 830},  -- found within 45 tiles of the yard
    bunkers = {{x = 2062.5, y = 836.5}, {x = 2072.5, y = 836.5}},
    sheds = {x = 2030, y = 821},   -- the ore loader sheds (a name on the ground; the plates stand by them)
    clock = {x = 2101.5, y = 843.5},
    poles = {x = 2104.5, y1 = 843.5, y2 = 683.5, every = 8}, -- the Company telegraph, the clock's wire
    tipple = {x = 2107, y = 680},
    gauge = {x = 2111.5, y = 676.5},
    -- the pier deck over the bar, and its head round the tipple and the gauge
    deck = {left_top = {x = 2103, y = 684}, right_bottom = {x = 2111, y = 847}},
    head = {left_top = {x = 2103, y = 672}, right_bottom = {x = 2114, y = 688}},
    -- the collier alongside, bow north: 10 x 40 tiles since 0.14.7 (it was 16 wide, a barge's
    -- proportions), its port side a tile off the pier head (x 2114)
    hull = {left_top = {x = 2115, y = 656}, right_bottom = {x = 2125, y = 696}},
    tide = {period = 300, clock_period = 240, high = 60},
    tip = 8,          -- ore a second the tipple tips
    hold = 1000,      -- a collier's hold
    wake_ships = 3,   -- colliers in a row sailing full with nothing spilled
    -- the reward: the Company's line along the bar, from the yard to works-gate (west of the pier)
    bar_rail = {x = 2091, y1 = 647, y2 = 845},
    label = {x = 2070, y = 812},
  },

  -- Where the epilogue's pods land for each village ("Give it to the villages").
  drops = {
    orrin = {x = 2020, y = 1090}, marrow = {x = 1560, y = 840},
    ebbwater = {x = 1860, y = 828}, thornfell = {x = 2240, y = 1195},
  },
}
