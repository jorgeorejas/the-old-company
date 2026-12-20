-- Test-only (tools/factorio/e2e_cargo_ships.py): Cargo Ships' first technology, by its name, as the
-- real mod has it for the purpose of the test (enabled, no prerequisite but the red pack).
data:extend({{
  type = "technology", name = "water_transport",
  icon = "__base__/graphics/technology/logistics-1.png", icon_size = 256,
  effects = {},
  unit = {count = 10, ingredients = {{"automation-science-pack", 1}}, time = 5},
}})
