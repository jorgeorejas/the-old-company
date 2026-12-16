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
})
