-- The Old Company · Act I layout (Ermita Head)
-- Absolute tile coordinates. Map is 4000 x 2500, centred on (0, 0).
-- The ground itself (sea, coasts, cliffs) comes from the map generator: see terrain.lua.
return {
  capsule = {x = -910, y = -310, clear_radius = 40},
  -- A pond near the capsule: the nearest natural water is 420 tiles away, and the first
  -- steam engine needs an offshore pump (apuesta, 16 Dec 2026).
  pond = {x = -840, y = -300, rx = 9, ry = 5},
  resources = {
    {name = "iron-ore", x = -810, y = -130, radius = 44, amount = 700000}, -- Iron ore
    {name = "copper-ore", x = -1050, y = -170, radius = 36, amount = 450000}, -- Copper ore
    {name = "coal", x = -950, y = -90, radius = 34, amount = 350000}, -- Coal
    {name = "stone", x = -1270, y = -250, radius = 24, amount = 120000}, -- Stone
    {name = "stone", x = -480, y = -610, radius = 22, amount = 80000}, -- Limestone (stone)
  },
  ruins = {
    {id = "washery", name = "Ermita Coal Washery", x = -710, y = -230, w = 48, h = 30},
    {id = "pumphouse", name = "Ermita Pumphouse", x = -1200, y = -70, w = 20, h = 14},
    {id = "limekilns", name = "The Limekilns", x = -470, y = -530, w = 36, h = 24},
    {id = "incline", name = "Ermita Incline", x = -250, y = -115, w = 70, h = 24},
    {id = "minor1", name = "Brookhead Smithy", x = -1330, y = -610, w = 16, h = 12},
    {id = "minor2", name = "Gatekeeper’s Lodge", x = -350, y = 30, w = 16, h = 12},
  },
  old_rail = {{-1070, -240}, {-910, -230}, {-710, -198}, {-490, -110}, {-290, -10}, {-170, 55}, {500, -68}}, -- ruined, restored per act
  halt = {x = -970, y = -236},
  -- The causeway across the strait to Cwm Doran: broken (a shoal you can wade) until
  -- the incline wakes, then rebuilt for trains. Label sits over the strait.
  causeway = {half_width = 6, label = {x = 403, y = -95},
    -- where the old line meets water on each side of the strait (terrain.lua)
    from = {x = 338, y = -38}, to = {x = 468, y = -62}},
}