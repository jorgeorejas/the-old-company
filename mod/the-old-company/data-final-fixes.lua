-- Every burner that takes coal also takes washed coal (except the Company boiler,
-- which only takes washed coal already).
local function patch(es)
  if type(es) ~= "table" or es.type ~= "burner" then return end
  local cats = es.fuel_categories
  if not cats then
    cats = {es.fuel_category or "chemical"}
  end
  local has_chem, has_washed = false, false
  for _, c in pairs(cats) do
    if c == "chemical" then has_chem = true end
    if c == "toc-washed" then has_washed = true end
  end
  if has_chem and not has_washed then
    local out = {}
    for _, c in pairs(cats) do out[#out + 1] = c end
    out[#out + 1] = "toc-washed"
    es.fuel_categories = out
    es.fuel_category = nil
  end
end

for _, group in pairs(data.raw) do
  for _, proto in pairs(group) do
    if type(proto) == "table" then
      patch(proto.energy_source)
      patch(proto.burner)
    end
  end
end

-- The toc_slope layer (slopes, the shoal, the sea between acts) blocks rails, rail supports
-- and floor tiles (landfill included), not people or belts.
local cmu = require("collision-mask-util")
local util = require("util")
for _, t in pairs({"straight-rail", "curved-rail-a", "curved-rail-b", "half-diagonal-rail", "rail-ramp",
  "rail-support", "legacy-straight-rail", "legacy-curved-rail"}) do
  for _, p in pairs(data.raw[t] or {}) do
    local m = util.table.deepcopy(cmu.get_mask(p))
    m.layers = m.layers or {}
    m.layers.toc_slope = true
    p.collision_mask = m
  end
end
for _, group in pairs(data.raw) do
  for _, p in pairs(group) do
    if type(p) == "table" and type(p.place_as_tile) == "table" then
      local c = p.place_as_tile.condition or {layers = {}}
      c.layers = c.layers or {}
      c.layers.toc_slope = true
      p.place_as_tile.condition = c
    end
  end
end
