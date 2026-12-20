-- Act IV, seen from afar: the wall of Number One Works and its gate, shut (docs/acto4.md; built
-- with the close of act III, slice 10 of docs/prototipo.md, v0.11.2; apuesta, 18 Dec 2026, Claude).
--
-- Act IV itself (the furnace, the offices, the launch pad) is not in this version. What stands is
-- what the player sees from the end of the ore staithe and the bar: the Company's wall round the
-- works, one tile thick, its gate shut (`toc-works-gate`, which says what opens it on hover) and
-- the postern in the west wall, always open, so the inside can be walked into as anywhere in the
-- Valley. The ore staithe waking opens the gate (M.open_gate: its pieces go, m35 "The gate's
-- open"); the old line through it comes with act IV. `entered` is the first time a player is
-- inside with the gate open (the act IV goal of this version).
local lib = require("scripts.lib")
local L = require("layout-act4")

local M = {}

local function st()
  storage.act4 = storage.act4 or {}
  return storage.act4
end
M.state = st

local W, GATE, POSTERN = L.wall, L.gate, L.postern

local function in_gate(x, y) return x == GATE.x and y >= GATE.y1 and y <= GATE.y2 end
local function is_postern(x, y) return x == POSTERN.x and y == POSTERN.y end

-- Every tile of the wall's ring, the gate's and the postern's included.
local function ring()
  local out = {}
  local x1, y1, x2, y2 = W.left_top.x, W.left_top.y, W.right_bottom.x, W.right_bottom.y
  for x = x1, x2 do out[#out + 1] = {x, y1}; out[#out + 1] = {x, y2} end
  for y = y1 + 1, y2 - 1 do out[#out + 1] = {x1, y}; out[#out + 1] = {x2, y} end
  return out
end
M.ring = ring

-- Anything of the player's on the wall's line (an older save is not built over).
function M.players_on(surface)
  local n = 0
  for _, b in ipairs({
    {{W.left_top.x, W.left_top.y}, {W.right_bottom.x + 1, W.left_top.y + 1}},
    {{W.left_top.x, W.right_bottom.y}, {W.right_bottom.x + 1, W.right_bottom.y + 1}},
    {{W.left_top.x, W.left_top.y}, {W.left_top.x + 1, W.right_bottom.y + 1}},
    {{W.right_bottom.x, W.left_top.y}, {W.right_bottom.x + 1, W.right_bottom.y + 1}},
  }) do
    for _, e in pairs(surface.find_entities_filtered{area = b, force = "player"}) do
      if e.valid and e.type ~= "character" then n = n + 1 end
    end
  end
  return n
end

function M.build(surface)
  local S = st()
  if S.wall_built then return S end
  S.wall_built = game.tick
  for _, p in ipairs({{2330, 528}, {2410, 290}, {2410, 550}, {2490, 420}, {2330, 400}}) do
    surface.request_to_generate_chunks({x = p[1], y = p[2]}, 3)
  end
  surface.force_generate_chunk_requests()
  local walls, gate = 0, {}
  for _, p in ipairs(ring()) do
    local x, y = p[1], p[2]
    if not is_postern(x, y) then
      -- trees and rocks on the line go; the wall stands on dry ground (e2e_act3 checks it)
      for _, e in pairs(surface.find_entities_filtered{area = {{x, y}, {x + 1, y + 1}}, type = {"tree", "simple-entity"}}) do
        if e.valid then e.destroy() end
      end
      local e = lib.make(surface, in_gate(x, y) and "toc-works-gate" or "stone-wall", {x + 0.5, y + 0.5})
      if e then
        lib.lock(e)
        if in_gate(x, y) then gate[#gate + 1] = e else walls = walls + 1 end
      end
    end
  end
  S.walls, S.gate = walls, gate
  S.gate_open = false
  lib.sign(surface, {"toc-place.number-one"}, {2410, 420})
  -- the gate's Company sign: its name; shut or open on its hover (the gate itself shows it)
  -- (north of the causeway's track, y 527, which the villages lay up to the gate: v0.14.5, it stood
  -- on it)
  lib.sign(surface, {"toc-act4.gate"}, {GATE.x - 5.5, GATE.y1 - 1.5},
    {id = "n1-gate", state = {"toc-sign.state-shut"}})
  return S
end

-- The ore staithe is awake: the gate's pieces go.
function M.open_gate()
  local S = st()
  if S.gate_open then return end
  for _, g in pairs(S.gate or {}) do if g.valid then g.destroy() end end
  S.gate = {}
  S.gate_open = game.tick
  lib.sign_state("n1-gate", {"toc-sign.state-open"})
end

local function inside(p)
  return p.x > W.left_top.x and p.x < W.right_bottom.x and p.y > W.left_top.y and p.y < W.right_bottom.y
end
M.inside = inside

function M.tick()
  local S = st()
  if not S.gate_open or S.entered then return end
  for _, player in pairs(game.connected_players) do
    if player.surface.name == lib.SURFACE and inside(player.position) then S.entered = game.tick end
  end
end

function M.status()
  local S = st()
  if not S.wall_built then return {"toc-act4.status-none"} end
  local n = 0
  for _, g in pairs(S.gate or {}) do if g.valid then n = n + 1 end end
  return {"toc-act4.status", S.walls or 0, n, tostring(S.gate_open ~= nil and S.gate_open ~= false)}
end

return M
