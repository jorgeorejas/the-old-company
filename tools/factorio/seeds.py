"""Shared pieces for the seed tools: sampling grid, landmasses, the old line, preview PNGs.

The Valley used to be our own noise with a strait cut between the acts (this file's main);
it is now plain Nauvis, searched with tools/factorio/nauvis_seeds.py, which uses these.
Nearby seeds often give the same noise (0..100 are all one map), so try seeds spread far apart.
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


LAYOUT = """
local L1 = package.loaded['__the-old-company__/layout.lua'] or require('__the-old-company__/layout')
local L2 = package.loaded['__the-old-company__/layout-act2.lua'] or require('__the-old-company__/layout-act2')
local T = package.loaded['__the-old-company__/terrain.lua'] or require('__the-old-company__/terrain')
local out = {ruins = {}, ores = {}, rail = {}, seed = T.SEED,
  capsule = {L1.capsule.x, L1.capsule.y}, village = {L2.village.x, L2.village.y}}
for _, L in pairs({L1, L2}) do
  for _, r in pairs(L.ruins) do out.ruins[#out.ruins + 1] = {r.id, r.x, r.y, r.w, r.h} end
  for _, r in pairs(L.resources) do out.ores[#out.ores + 1] = {r.name, r.x, r.y, r.radius} end
  out.rail[#out.rail + 1] = L.old_rail
end
rcon.print(helpers.table_to_json(out))
"""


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
    print("The Valley is plain Nauvis now: use python -m tools.factorio.nauvis_seeds", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
