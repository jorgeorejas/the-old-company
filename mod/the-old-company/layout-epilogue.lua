-- The Old Company · Epilogue layout (docs/epilogo-impl.md, docs/acto4.md «Última ruina»).
-- Slice 13 of docs/prototipo.md (v0.13.0; apuesta, 19 Dec 2026, Claude): the old launch pad behind
-- the furnace house (Valley tiles, same frame as layout-act4.lua) and Upcast Station's plan (tiles
-- of the platform's own surface, the hub at 0, 0, the bow to the north).
--
-- Tile centres: a 3 x 3 or 9 x 9 piece on .5, a 2 x 2 on whole numbers, a 4 x 5 thruster on a whole
-- x and a .5 y. Every pipe below was laid by reading the real connections of each prototype in
-- Factorio 2.1 (fluidbox_prototypes): the chemical plant takes in at (-1, -1) and (1, -1) north and
-- gives out at (-1, 1) and (1, 1) south; the assembling machine 2 takes in at (0, -1) north; a storage
-- tank connects at (-1, -1) north and west and (1, 1) east and south; a thruster takes fuel at
-- (-1.5, -2) west and (1.5, 0) east, oxidiser at (1.5, -2) east and (-1.5, 0) west.
return {
  -- The old launch pad: a Space Age silo half built (30 of 50 parts), the Company's bays, the fuel
  -- house (the gap) with its light oil tank and solid fuel bin, and the pad's own power.
  pad = {
    id = "launchpad",
    silo = {x = 2420.5, y = 330.5},
    box = {left_top = {x = 2400, y = 315}, right_bottom = {x = 2445, y = 345}},
    parts = 30,
    -- bays (Company bunkers, 2 x 2) and the Company inserters that feed the silo from them
    bays = {
      {id = "lds", x = 2414, y = 328, item = "low-density-structure", count = 20,
       ins = {x = 2415.5, y = 328.5, from = {2414.5, 328.5}, to = {2416.5, 328.5}}},
      {id = "processor", x = 2414, y = 333, item = "processing-unit", count = 20,
       ins = {x = 2415.5, y = 332.5, from = {2414.5, 332.5}, to = {2416.5, 332.5}}},
      {id = "fuel", x = 2427, y = 331, item = "rocket-fuel", count = 0,
       ins = {x = 2425.5, y = 330.5, from = {2426.5, 330.5}, to = {2424.5, 330.5}}},
    },
    -- the fuel house: in light oil (pipe, north), solid fuel (inserter, east); out to the fuel bay (west)
    gap = {x = 2430.5, y = 330.5},
    gap_out = {x = 2428.5, y = 330.5, from = {2429.5, 330.5}, to = {2427.5, 330.5}},
    bin = {x = 2434, y = 331, item = "solid-fuel", count = 500},
    bin_ins = {x = 2432.5, y = 330.5, from = {2433.5, 330.5}, to = {2431.5, 330.5}},
    oil_tank = {x = 2430.5, y = 325.5, fluid = "light-oil", amount = 10000},
    -- from the tank's south connection (2431.5, 327.5) to the gap's north input (2430.5, 328.5)
    oil_pipe = {{2431.5, 327.5}, {2430.5, 327.5}, {2430.5, 328.5}},
    -- the pad's own power (the Company's, no fuel): an interface and a pole over the fuel house
    power = {x = 2437, y = 326},
    pole = {x = 2433.5, y = 327.5},
    lamps = {{2412.5, 324.5}, {2428.5, 336.5}, {2412.5, 336.5}},
    label = {x = 2420.5, y = 323.2},
    refill = 6, -- the Company refills the bays, the tank and the bin after each launch, up to this many rockets (both endings since 0.14.1)
  },

  -- Upcast Station (docs/epilogo-impl.md «Plano de Upcast»). 930 of the Company's 1,100 tiles laid;
  -- the wing tips (x -26..-21 and 21..26) are the Company's drawing still to finish (slice 14).
  upcast = {
    id = "upcast",
    name = "Upcast Station",
    -- foundation, by zone: {x1, y1, x2, y2} tile ranges (inclusive of x1/y1, exclusive of x2/y2)
    zones = {
      {-10, -12, 10, 8},   -- core
      {-5, -18, 5, -12},   -- bow
      {-8, 8, 8, 14},      -- stern (its south edge is the thrusters' void)
      {-21, -8, -10, 9},   -- port wing, laid part
      {10, -8, 21, 9},     -- starboard wing, laid part
    },
    relay = {x = 8.5, y = -1.5},
    panels = {
      {-8.5, -10.5}, {-5.5, -10.5}, {-2.5, -10.5}, {0.5, -10.5}, {3.5, -10.5}, {6.5, -10.5},
      {-8.5, -6.5}, {-5.5, -6.5}, {-2.5, -6.5}, {0.5, -6.5}, {3.5, -6.5}, {6.5, -6.5},
    },
    -- poles between the two rows of panels, and down to the oxidiser gap
    poles = {{-9.5, -8.5}, {-3.5, -8.5}, {2.5, -8.5}, {8.5, -8.5}, {-9.5, -2.5}, {-9.5, 2.5}},
    water_tank = {x = -6.5, y = -1.5, amount = 20000},
    -- from the water tank's south connection (-5.5, 0.5) to both north inputs of the gap
    water_pipe = {{-5.5, 0.5}, {-6.5, 1.5}, {-5.5, 1.5}, {-4.5, 1.5}},
    ore_bin = {x = -9, y = 4, item = "iron-ore", count = 400},
    ore_ins = {x = -7.5, y = 3.5, from = {-8.5, 3.5}, to = {-6.5, 3.5}},
    -- the oxidiser plant that stood here: in water (pipe, north), iron ore (inserter, west); out south
    gap = {x = -5.5, y = 3.5},
    -- from both outputs of the gap (-6.5 / -4.5, 5.5): down to the port thruster's west input and
    -- along y 7.5 to the starboard thruster's east input
    oxid_pipe = {{-6.5, 5.5}, {-5.5, 5.5}, {-4.5, 5.5}, {-6.5, 6.5}, {-6.5, 7.5}, {-6.5, 8.5}, {-6.5, 9.5},
      {-6.5, 10.5}, {-6.5, 11.5}, {-5.5, 11.5},
      {-5.5, 7.5}, {-4.5, 7.5}, {-3.5, 7.5}, {-2.5, 7.5}, {-1.5, 7.5}, {-0.5, 7.5}, {0.5, 7.5}, {1.5, 7.5},
      {2.5, 7.5}, {3.5, 7.5}, {4.5, 7.5}, {4.5, 8.5}, {5.5, 8.5}, {5.5, 9.5}},
    fuel_tank = {x = 6.5, y = 6.5, fluid = "thruster-fuel", amount = 20000},
    -- from the fuel tank's south connection (7.5, 8.5) to the starboard thruster's east input; its
    -- fuel box runs through to its west side, and the middle pipes take it on to the port thruster
    fuel_pipe = {{7.5, 8.5}, {7.5, 9.5}, {7.5, 10.5}, {7.5, 11.5}, {6.5, 11.5}, {5.5, 11.5},
      {0.5, 9.5}, {0.5, 10.5}, {-0.5, 10.5}, {-0.5, 11.5}},
    thrusters = {{-3, 11.5}, {3, 11.5}},
    -- the collector's front row hangs over the void, as Space Age asks (one row further in, it says
    -- "no path" and raises an alert on the ground before anyone has been up)
    collector = {x = -0.5, y = -17.5},
    crusher = {x = -3, y = -14.5},

    -- Slice 14 (v0.13.1; apuesta, 19 Dec 2026, Claude): the rest of the Company's plan.
    -- Four rock-breakers, two at the bow and two at the stern, asleep with a hundred magazines
    -- each until Upcast wakes (2 x 2, centres on whole numbers; clear of the collector, the crusher,
    -- the thrusters and their pipes).
    rock_breakers = {{-4, -17}, {4, -17}, {-7, 13}, {7, 13}},
    breaker_ammo = 100,
    -- Ten wing frames, half built (4 x 4), on the laid part of each wing: what "Give it to the
    -- villages" strips and drops in pods, two sections a pod.
    frames = {{-13, 0}, {-18, -6}, {-18, -2}, {-18, 2}, {-18, 6}, {13, 0}, {18, -6}, {18, -2}, {18, 2}, {18, 6}},
    sections_per_pod = 2,
    -- "Finish the work": the Company's drawing, the wing tips still to lay (x -26..-21 and
    -- 21..26, y -8..9: 170 tiles), twelve solar panels and four gun turrets on them.
    drawing = {
      zones = {{-26, -8, -21, 9}, {21, -8, 26, 9}},
      panels = {{-24.5, -6.5}, {-24.5, -0.5}, {-24.5, 5.5}, {-21.5, -6.5}, {-21.5, -0.5}, {-21.5, 5.5},
        {24.5, -6.5}, {24.5, -0.5}, {24.5, 5.5}, {21.5, -6.5}, {21.5, -0.5}, {21.5, 5.5}},
      turrets = {{-25, -3}, {-25, 3}, {25, -3}, {25, 3}},
      -- where the counts are read: both wing tips with their edges
      areas = {{{-26, -8}, {-20, 9}}, {{20, -8}, {26, 9}}},
    },
    -- the "First ship to Nauvis" plate, by the hub
    plate = {x = 3.5, y = 3.5},
  },

  -- "Give it to the villages": where each village's pod lands (Valley tiles; act III's from
  -- layout-act3.lua drops), and Morwen's own pod after the last, at Saint Orrin's harbour.
  drops = {
    grindle = {x = 720, y = -10},
    lowkessick = {x = 1030, y = 752},
  },
  morwen_drop = {x = 2026, y = 1094},
  -- the route to Nauvis (data-epilogue.lua): about two minutes with the two thrusters
  route_km = 6000,
}
