-- Minor ruins: small Company buildings with an archive box to open. No puzzle.
local lib = require("scripts.lib")

local M = {}
local LOOT = {
  minor1 = {{name = "iron-gear-wheel", count = 30}, {name = "pipe", count = 20}, {name = "stone-furnace", count = 4}},
  minor2 = {{name = "rail", count = 40}, {name = "small-lamp", count = 6}, {name = "wooden-chest", count = 10}},
}

function M.build(surface)
  for _, r in pairs(lib.layout.ruins) do
    if LOOT[r.id] then
      local box = lib.ruin_box(r, 1)
      lib.clear_floor(surface, box)
      local all = {}
      local x1, x2 = r.x - r.w / 2 + 2.5, r.x + r.w / 2 - 2.5
      local y1, y2 = r.y - r.h / 2 + 2.5, r.y + r.h / 2 - 2.5
      for x = x1, x2 do
        for _, y in pairs({y1, y2}) do
          if math.abs(x - r.x) > 2 or y == y1 then all[#all + 1] = lib.make(surface, "stone-wall", {x, y}) end
        end
      end
      for y = y1 + 1, y2 - 1 do
        all[#all + 1] = lib.make(surface, "stone-wall", {x1, y})
        all[#all + 1] = lib.make(surface, "stone-wall", {x2, y})
      end
      for _, e in pairs(all) do if e then lib.lock(e) end end
      local box_e = lib.make(surface, "toc-archive-box", {r.x + 0.5, r.y + 0.5})
      if box_e then
        for _, s in pairs(LOOT[r.id]) do pcall(box_e.insert, s) end
        lib.set(box_e, "minable_flag", false)
        lib.set(box_e, "destructible", false)
      end
      lib.label(surface, {"toc-place." .. r.id}, {r.x, r.y - r.h / 2 - 1.5}, 2)
    end
  end
end

function M.on_gui_opened(event)
  local e = event.entity
  if e and e.valid and e.name == "toc-archive-box" then lib.enqueue("m6") end
end

return M
