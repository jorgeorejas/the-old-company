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
    -- 6,000 Trust since v0.12.0 (apuesta, 19 Dec 2026, Claude: 2,500 was set before round 8's
    -- Trust; by act IV six villages pay about 1,000 a minute, so it is a work, not a toll)
    cost = 6000, board = {x = 2172, y = 560},
    -- rebuilt: an embankment on both legs, and the Company's track on the straight one (y 527)
    -- from the islet to the gate, where the sidings begin; the diagonal leg is the player's to lay
    rail = {y = 527, x1 = 2187, x2 = 2329}},

  -- The wall of the works (one tile thick), its gate (x 2330, y 524-531) and the postern.
  wall = {left_top = {x = 2330, y = 290}, right_bottom = {x = 2490, y = 550}},
  gate = {x = 2330, y1 = 524, y2 = 531},
  postern = {x = 2330, y = 510},

  furnace = {x = 2420.5, y = 440.5},
  launchpad = {x = 2420.5, y = 330.5},

  -- Slice 11 (v0.12.0; apuesta, 19 Dec 2026, Claude, docs/acto4.md «El horno en el juego»): the
  -- works inside the wall. Tile centres (a 3 x 3 or 9 x 9 piece on .5, a 2 x 2 on whole numbers).
  -- The line runs from the sidings by the gate (y 527) north to the furnace: washed coal and ore
  -- come off the trains into the Company's bunkers, gas into its tank; the coke oven, the two
  -- stoves, the furnace and the converter make it steel. The slag leaves the furnace's west face
  -- into the gap, and what the gap makes (stone) goes back into the furnace as flux.
  works = {
    -- the sidings: the Company's track from the gate to its buffer (straight rails on odd tiles)
    rail = {y = 527, x1 = 2331, x2 = 2441, buffer = 2442.5},
    yard = {left_top = {x = 2331, y = 522}, right_bottom = {x = 2447, y = 533}},
    stop = {x = 2437, y = 529},
    -- north of the track: what the trains bring, and the gas tank (the player's pumps between)
    bunkers = {
      {id = "ore", x = 2418, y = 524, item = "iron-ore"},
      {id = "coal", x = 2422, y = 524, item = "toc-washed-coal"},
    },
    tank = {x = 2397.5, y = 522.5},
    -- 1 coke: the oven over the coal bunker; its coke goes north on a belt to the furnace
    coke_oven = {x = 2421.5, y = 520.5},
    -- 2 stoves: gas from the tank by a main on y 517.5, hot blast out on y 513.5, then a pipe
    -- north on x 2397.5 and east on y 436.5 to the furnace's west face
    stoves = {{x = 2394.5, y = 515.5}, {x = 2400.5, y = 515.5}},
    gas_pipe = {{{2397.5, 520.5}, {2397.5, 517.5}}, {{2394.5, 517.5}, {2400.5, 517.5}}},
    blast_pipe = {{{2394.5, 513.5}, {2400.5, 513.5}}, {{2397.5, 512.5}, {2397.5, 436.5}, {2415.5, 436.5}}},
    -- 3 the furnace (centre `furnace` above): ore and coke in on the south face, flux (stone) and
    -- the slag on the west face, pig iron out on the east face
    ore_belt = {x = 2417.5, y1 = 521.5, y2 = 446.5},
    coke_belt = {x = 2421.5, y1 = 517.5, y2 = 446.5},
    inserters = {
      ore_out = {x = 2417.5, y = 522.5}, coal_in = {x = 2421.5, y = 522.5}, coke_out = {x = 2421.5, y = 518.5},
      ore_in = {x = 2417.5, y = 445.5}, coke_in = {x = 2421.5, y = 445.5},
      slag_out = {x = 2415.5, y = 440.5, filter = "toc-slag"}, gap_in = {x = 2410.5, y = 440.5},
      gap_out = {x = 2408.5, y = 442.5}, flux_in = {x = 2415.5, y = 443.5},
      pig_out = {x = 2425.5, y = 440.5, filter = "toc-pig-iron"}, steel_out = {x = 2431.5, y = 440.5},
    },
    slag_belt = {y = 440.5, x1 = 2414.5, x2 = 2411.5},
    stone_belt = {y = 443.5, x1 = 2408.5, x2 = 2414.5},
    flux = 50, -- stone the Company left in the furnace: enough to start, not to keep going
    -- the gap: in from the east (slag), out to the south (stone)
    gap = {x = 2408.5, y = 440.5},
    -- 4 the converter and the steel bunker (open to the player)
    converter = {x = 2428.5, y = 440.5},
    steel = {x = 2433, y = 441},
    -- the old belt west from the gap to the wall (one piece in three gone), and the tip outside
    dump_belt = {y = 440.5, x1 = 2406.5, x2 = 2331.5, skip = {2397.5}},
    slag_tip = {x = 2300, y = 440},
    -- the furnace control, with the station board drawn over it
    control = {x = 2433, y = 451},
    board = {x = 2433, y = 447.5},
    -- the furnace offices (walls round x 2344-2359, y 494-505, a door on the south side) and the ledger
    offices = {left_top = {x = 2344, y = 494}, right_bottom = {x = 2359, y = 505}, door = {2351, 2353}},
    ledger = {x = 2352.5, y = 500.5},
    -- what each station is, for the board and the goal (in order)
    stations = {"coke", "stoves", "furnace", "converter"},
  },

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
