-- The Old Company · Act I layout (Ermita Head)
-- Absolute tile coordinates. Map is 4000 x 2500, centred on (0, 0).
-- The ground itself (sea, coasts, cliffs) comes from the map generator: see terrain.lua.
return {
  capsule = {x = -1350, y = -630, clear_radius = 40},
  resources = {
    {name = "iron-ore", x = -1250, y = -450, radius = 44, amount = 700000}, -- Iron ore
    {name = "copper-ore", x = -1490, y = -490, radius = 36, amount = 450000}, -- Copper ore
    {name = "coal", x = -1390, y = -410, radius = 34, amount = 350000}, -- Coal
    {name = "stone", x = -1710, y = -570, radius = 24, amount = 120000}, -- Stone
    {name = "stone", x = -920, y = -930, radius = 22, amount = 80000}, -- Limestone (stone)
  },
  ruins = {
    {id = "washery", name = "Ermita Coal Washery", x = -1150, y = -550, w = 48, h = 30},
    {id = "pumphouse", name = "Ermita Pumphouse", x = -1640, y = -390, w = 20, h = 14},
    {id = "limekilns", name = "The Limekilns", x = -910, y = -850, w = 36, h = 24},
    {id = "incline", name = "Ermita Incline", x = -690, y = -435, w = 70, h = 24},
    {id = "minor1", name = "Brookhead Smithy", x = -1770, y = -930, w = 16, h = 12},
    {id = "minor2", name = "Gatekeeper’s Lodge", x = -790, y = -290, w = 16, h = 12},
  },
  old_rail = {{-1510, -560}, {-1350, -550}, {-1150, -518}, {-930, -430}, {-730, -330}, {-610, -265}, {-470, -245}, {-310, -200}}, -- ruined, restored per act
  halt = {x = -1410, y = -556},
  -- The causeway across the strait to Cwm Doran: broken (a shoal you can wade) until
  -- the incline wakes, then rebuilt for trains. Label sits over the strait.
  causeway = {half_width = 6, label = {x = -450, y = -290}},
}