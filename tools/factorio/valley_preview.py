"""A preview of the Valley as it is in the scenario's saved map, for art/map/valley_map.py.

The first preview (art/screens/nauvis/valley-8960000.png) came from tools/factorio/nauvis_seeds.py:
the game's elevation only, 4000 x 2500 tiles, with the layout's marks drawn on it. Since the coast
of acts III and IV (0.10.2) the Valley reaches east to the Works and south to Thornfell, and the mod
shapes its ground (the marsh, the made ground of the staithe and the quay, the shoals), so this one
reads the tiles of the saved map where it has them and the elevation elsewhere. Same colours and
scale (4 tiles a pixel), no marks; it spans the Valley's edges (terrain.lua, T.BOUNDS).

    python3 -m tools.factorio.valley_preview      # writes art/screens/nauvis/valley-8960000-coast.png
"""
import sys
from pathlib import Path

from .server import Factorio, FactorioError
from . import seeds as S

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "screens" / "nauvis" / "valley-8960000-coast.png"
STEP = 4
ROWS = 12

BOUNDS = """
local T = package.loaded['__the-old-company__/terrain.lua']
rcon.print(T.BOUNDS.x1 .. ' ' .. T.BOUNDS.y1 .. ' ' .. T.BOUNDS.x2 .. ' ' .. T.BOUNDS.y2)
"""

# one value per sample: elevation (rounded, -60..60) + 64, +128 where cliffs may stand
SAMPLE = """
local s = game.surfaces['toc-valley']
local X0, Y0, NX, J0, J1, ST = %d, %d, %d, %d, %d, %d
local pos = {}
for j = J0, J1 - 1 do for i = 0, NX - 1 do pos[#pos + 1] = {X0 + (i + 0.5) * ST, Y0 + (j + 0.5) * ST} end end
local p = s.calculate_tile_properties({'elevation', 'cliffiness'}, pos)
local deep = {['toc-ermita-deep-water'] = true, deepwater = true}
local out = {}
for k, q in ipairs(pos) do
  local e = p.elevation[k]
  local gen = s.is_chunk_generated({math.floor(q[1] / 32), math.floor(q[2] / 32)})
  if gen then
    local t = s.get_tile(q[1], q[2])
    if t.valid then
      if deep[t.name] then e = math.min(e, -5)
      elseif t.prototype.collision_mask.layers.water_tile then e = -1
      elseif e < 2 then e = 3 end
    end
  end
  local v = math.floor(e + 0.5)
  if v < -60 then v = -60 elseif v > 60 then v = 60 end
  v = v + 64
  if p.cliffiness[k] and p.cliffiness[k] >= 0.5 then v = v + 128 end
  out[k] = string.format('%%02x', v)
end
rcon.print(table.concat(out))
"""


def main(argv):
    f = Factorio.running()
    own = f is None
    if own:
        f = Factorio.start("debug")
    try:
        x1, y1, x2, y2 = map(int, f.lua(BOUNDS, mod=True).split())
        nx, ny = (x2 - x1) // STEP, (y2 - y1) // STEP
        grid = bytearray()
        for j0 in range(0, ny, ROWS):
            j1 = min(ny, j0 + ROWS)
            hexs = f.lua(SAMPLE % (x1, y1, nx, j0, j1, STEP))
            if len(hexs) != 2 * nx * (j1 - j0):
                raise FactorioError(f"bad sample rows {j0}-{j1}: {hexs[:200]}")
            grid += bytes.fromhex(hexs)
    finally:
        if own:
            f.stop()
    elev = [(b & 127) - 64 for b in grid]
    cliff = [b >= 128 for b in grid]
    px = bytearray(nx * ny * 3)
    lv = lambda v: (v - 12) // 16
    for j in range(ny):
        for i in range(nx):
            k = j * nx + i
            e = elev[k]
            c = S.colour(e)
            if e > 2 and cliff[k] and i + 1 < nx and j + 1 < ny and (lv(e) != lv(elev[k + 1]) or lv(e) != lv(elev[k + nx])):
                c = (58, 40, 30)
            px[k * 3:k * 3 + 3] = bytes(c)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    S.png(OUT, nx, ny, px)
    print(f"{OUT} ({nx} x {ny} px, x {x1}..{x2}, y {y1}..{y2}, {STEP} tiles a pixel)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
