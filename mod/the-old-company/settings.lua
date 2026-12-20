data:extend({
  {
    type = "int-setting",
    name = "toc-radio-min-gap",
    setting_type = "runtime-global",
    default_value = 10,
    minimum_value = 0,
    maximum_value = 60,
    order = "a",
  },
  {
    type = "bool-setting",
    name = "toc-guide",
    setting_type = "runtime-per-user",
    default_value = true,
    order = "b",
  },
  -- Act goals (scripts/goals.lua): apart from the start guide, so turning the tutorial off
  -- still shows where act II goes
  {
    type = "bool-setting",
    name = "toc-goals",
    setting_type = "runtime-per-user",
    default_value = true,
    order = "c",
  },
})
