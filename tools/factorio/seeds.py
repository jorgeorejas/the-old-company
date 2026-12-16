"""Try map seeds for the Valley and rank them, without generating a single chunk.

For each seed it asks the game for the elevation and cliffiness the map generator would
use (LuaSurface.calculate_tile_properties, on a temporary surface with the Valley's
map_gen_settings and that seed), every STEP tiles, then checks:

  * dry:      every ruin, the capsule, the village and every ore centre are on land
  * rail:     the old line is on land outside the strait
  * apart:    Ermita Head (the capsule) and Cwm Doran (Grindle Row) are different islands
  * strait:   the narrowest sea across the strait, in tiles (must be >= 48)

and writes a preview PNG per seed (sea, coast, land by height, cliffs, what is built)
plus seeds.json, under .factorio-test/seeds/. The best ones are listed last.

    python -m tools.factorio.seeds                   # seeds 1..30
    python -m tools.factorio.seeds 634273 544168     # just these
    python -m tools.factorio.seeds --range 100 160 --keep

Nearby seeds often give the same noise (0..100 are all one map), so try seeds spread far
apart, e.g. 400000 + k * 6007.
"""
import json
import math
import struct
import sys
import zlib
from pathlib import Path

from .server import Factorio, FactorioError, data_dir

STEP = 8
W, H = 4000, 2500
NX, NY = W // STEP, H // STEP
ROWS = 16  # rows per RCON call


SAMPLE = """
local S, J0, J1, STEP, NX = %d, %d, %d, %d, %d
local name = 'toc-seed-' .. S
local s = game.surfaces[name]
if not s then
  local mgs = game.surfaces['toc-valley'].map_gen_settings
  mgs.seed = S
  -- the toc_try_* expressions use map_seed; toc_valley_* have the chosen seed written in
  mgs.property_expression_names = mgs.property_expression_names or {}
  mgs.property_expression_names.elevation = 'toc_try_elevation'
  mgs.property_expression_names.cliff_elevation = 'toc_try_elevation'
  mgs.property_expression_names.cliffiness = 'toc_try_cliffiness'
  s = game.create_surface(name, mgs)
end
local pos = {}
for j = J0, J1 - 1 do
  for i = 0, NX - 1 do pos[#pos + 1] = {-2000 + (i + 0.5) * STEP, -1250 + (j + 0.5) * STEP} end
end
local p = s.calculate_tile_properties({'elevation', 'cliffiness'}, pos)
local e, c, out = p.elevation, p.cliffiness, {}
for k = 1, #pos do
  local v = math.floor(e[k] + 0.5)
  if v < -63 then v = -63 elseif v > 63 then v = 63 end
  v = v + 64
  if c[k] and c[k] >= 0.5 then v = v + 128 end
  out[k] = string.format('%%02x', v)
end
rcon.print(table.concat(out))
"""

# Where things are, straight from the mod (layout tables) and terrain.lua's strait.
LAYOUT = """
local L1 = package.loaded['__the-old-company__/layout.lua'] or require('__the-old-company__/layout')
local L2 = package.loaded['__the-old-company__/layout-act2.lua'] or require('__the-old-company__/layout-act2')
local T = package.loaded['__the-old-company__/terrain.lua'] or require('__the-old-company__/terrain')
local out = {ruins = {}, ores = {}, rail = {}, strait = T.STRAIT, seed = T.SEED,
  capsule = {L1.capsule.x, L1.capsule.y}, village = {L2.village.x, L2.village.y}}
for _, L in pairs({L1, L2}) do
  for _, r in pairs(L.ruins) do out.ruins[#out.ruins + 1] = {r.id, r.x, r.y, r.w, r.h} end
  for _, r in pairs(L.resources) do out.ores[#out.ores + 1] = {r.name, r.x, r.y, r.radius} end
  out.rail[#out.rail + 1] = L.old_rail
end
rcon.print(helpers.table_to_json(out))
"""


def sample(f, seed):
    grid = bytearray()
    for j0 in range(0, NY, ROWS):
        j1 = min(NY, j0 + ROWS)
        hexs = f.lua(SAMPLE % (seed, j0, j1, STEP, NX))
        if len(hexs) != 2 * NX * (j1 - j0):
            raise FactorioError(f"seed {seed}: bad sample rows {j0}-{j1}: {hexs[:200]}")
        grid += bytes.fromhex(hexs)
    f.lua("game.delete_surface('toc-seed-%d')" % seed)
    elev = [(b & 127) - 64 for b in grid]
    cliff = [b >= 128 for b in grid]
    return elev, cliff


def idx(x, y):
    i = int((x + W / 2) // STEP)
    j = int((y + H / 2) // STEP)
    return max(0, min(NY - 1, j)) * NX + max(0, min(NX - 1, i))


def components(elev):
    comp = [-1] * (NX * NY)
    sizes = []
    for k in range(NX * NY):
        if elev[k] < 0 or comp[k] >= 0:
            continue
        c = len(sizes)
        stack, n = [k], 0
        comp[k] = c
        while stack:
            q = stack.pop()
            n += 1
            i, j = q % NX, q // NX
            for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
                if 0 <= a < NX and 0 <= b < NY:
                    m = b * NX + a
                    if elev[m] >= 0 and comp[m] < 0:
                        comp[m] = c
                        stack.append(m)
        sizes.append(n)
    return comp, sizes


def seg_points(pts, every=STEP):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = max(1, int(((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5 // every))
        for k in range(n + 1):
            yield x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n


def check(elev, cliff, L):
    S = L["strait"]
    def sx(y):
        return S["x0"] + S["tilt"] * y + sum(w["amp"] * math.sin(2 * math.pi * y / w["len"] + w["phase"])
                                              for w in S.get("wind", []))
    out = {}
    bad = []
    for rid, x, y, w, h in L["ruins"]:
        for dx in (-w / 2, 0, w / 2):
            for dy in (-h / 2, 0, h / 2):
                if elev[idx(x + dx, y + dy)] < 1:
                    bad.append(rid)
                    break
            else:
                continue
            break
    for name, x, y, r in L["ores"]:
        if elev[idx(x, y)] < 1:
            bad.append(f"{name}@{x},{y}")
    for key in ("capsule", "village"):
        if elev[idx(*L[key])] < 1:
            bad.append(key)
    out["dry"] = sorted(set(bad))
    wet_rail = 0
    for line in L["rail"]:
        for x, y in seg_points(line):
            if abs(x - sx(y)) > S["half"] and elev[idx(x, y)] < 0:
                wet_rail += 1
    out["rail_wet_samples"] = wet_rail
    comp, sizes = components(elev)
    a, b = comp[idx(*L["capsule"])], comp[idx(*L["village"])]
    out["apart"] = a != b and a >= 0 and b >= 0
    land = sum(1 for e in elev if e >= 0)
    out["land_pct"] = round(100 * land / len(elev))
    big = [s for s in sizes if s * STEP * STEP >= 40000]
    out["islands"] = len(big)
    out["ermita_km2"] = round(sizes[a] * STEP * STEP / 1e6, 2) if a >= 0 else 0
    # narrowest sea across the strait: per row, the deep run that covers the axis
    narrow = 10 ** 9
    # only where the strait is forced (near the crossing); elsewhere `apart` decides
    for j in range(NY):
        y = -H / 2 + (j + 0.5) * STEP
        if abs(y - S.get("yc", 0)) > 0.6 * S.get("reach", 10 ** 9):
            continue
        i0 = idx(sx(y), y) % NX
        if elev[j * NX + i0] >= -2:
            narrow = 0
            break
        l = r = i0
        while l > 0 and elev[j * NX + l - 1] < 0:
            l -= 1
        while r < NX - 1 and elev[j * NX + r + 1] < 0:
            r += 1
        narrow = min(narrow, (r - l + 1) * STEP)
    out["strait_min"] = narrow
    out["cliff_pct"] = round(100 * sum(1 for k in range(len(elev)) if cliff[k] and elev[k] > 0) / max(1, land), 1)
    out["ok"] = not out["dry"] and wet_rail == 0 and out["apart"] and narrow >= 48
    return out


# -- picture -------------------------------------------------------------------
def colour(e):
    if e < -2:
        return (24, 70, 104)
    if e < 0:
        return (52, 120, 160)
    if e < 2:
        return (196, 182, 136)
    t = min(1.0, e / 40)
    return (int(84 + 50 * t), int(108 + 14 * t), int(62 - 14 * t))


def png(path, w, h, px):
    raw = bytearray()
    for j in range(h):
        raw.append(0)
        raw += px[j * w * 3:(j + 1) * w * 3]

    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xffffffff)
    Path(path).write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                           + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def picture(path, elev, cliff, L, scale=2):
    w, h = NX * scale, NY * scale
    px = bytearray(w * h * 3)

    def put(i, j, c):
        if 0 <= i < w and 0 <= j < h:
            k = (j * w + i) * 3
            px[k:k + 3] = bytes(c)
    for j in range(NY):
        for i in range(NX):
            k = j * NX + i
            e = elev[k]
            c = colour(e)
            if e > 2 and cliff[k] and i + 1 < NX and j + 1 < NY:
                lv = lambda v: (v - 12) // 16
                if lv(e) != lv(elev[k + 1]) or lv(e) != lv(elev[k + NX]):
                    c = (58, 40, 30)
            for a in range(scale):
                for b in range(scale):
                    put(i * scale + a, j * scale + b, c)

    def to_px(x, y):
        return int((x + W / 2) / STEP * scale), int((y + H / 2) / STEP * scale)
    for line in L["rail"]:
        for x, y in seg_points(line, 4):
            i, j = to_px(x, y)
            put(i, j, (40, 40, 40))
    for rid, x, y, rw, rh in L["ruins"]:
        i0, j0 = to_px(x - rw / 2, y - rh / 2)
        i1, j1 = to_px(x + rw / 2, y + rh / 2)
        for i in range(i0, i1 + 1):
            for j in range(j0, j1 + 1):
                put(i, j, (217, 71, 43))
    for name, x, y, r in L["ores"]:
        i, j = to_px(x, y)
        for a in range(-2, 3):
            for b in range(-2, 3):
                put(i + a, j + b, (230, 230, 230))
    for key, col in (("capsule", (255, 255, 255)), ("village", (255, 210, 60))):
        i, j = to_px(*L[key])
        for a in range(-4, 5):
            for b in range(-4, 5):
                if abs(a) + abs(b) <= 5:
                    put(i + a, j + b, col)
    png(path, w, h, px)


def main(argv):
    keep = "--keep" in argv
    argv = [a for a in argv if a != "--keep"]
    if argv[:1] == ["--range"]:
        seeds = list(range(int(argv[1]), int(argv[2]) + 1))
    elif argv:
        seeds = [int(a) for a in argv]
    else:
        seeds = list(range(1, 31))
    out_dir = data_dir() / "seeds"
    out_dir.mkdir(parents=True, exist_ok=True)
    f = Factorio.running() or Factorio.start("debug")
    results = []
    try:
        L = json.loads(f.lua(LAYOUT, mod=True))
        print(f"layout: {len(L['ruins'])} ruins, {len(L['ores'])} ores; current seed {L['seed']}")
        for s in seeds:
            elev, cliff = sample(f, s)
            r = check(elev, cliff, L)
            r["seed"] = s
            picture(out_dir / f"seed-{s}.png", elev, cliff, L)
            results.append(r)
            print(json.dumps(r))
    finally:
        if not keep:
            f.stop()
    ok = [r for r in results if r["ok"]]
    ok.sort(key=lambda r: (abs(r["land_pct"] - 55), -min(r["islands"], 8)))
    (out_dir / "seeds.json").write_text(json.dumps({"all": results, "best": ok[:5]}, indent=1))
    print(f"\n{len(ok)}/{len(results)} seeds pass. Best:")
    for r in ok[:5]:
        print(f"  seed {r['seed']}: land {r['land_pct']}%, {r['islands']} islands, strait >= {r['strait_min']} tiles, "
              f"Ermita {r['ermita_km2']} km2, cliffs {r['cliff_pct']}% -> {out_dir / ('seed-%d.png' % r['seed'])}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
