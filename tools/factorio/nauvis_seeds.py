"""Look for a plain Nauvis map the Valley fits on, the way Story Missions does it: the terrain is
the game's own (vanilla elevation, water and cliffs), and we only choose the seed and the water
settings. Nothing is forced under the ruins.

For each (seed, water size, water frequency) it samples the elevation every STEP tiles and checks:

  * dry:      every ruin corner, the capsule, the village and every ore centre are on land
  * apart:    Ermita Head (the capsule) and Cwm Doran (Grindle Row) are on different landmasses
  * crossing: the old line (acts I and II joined) crosses water exactly once, and that gap is
              between MIN_GAP and MAX_GAP tiles long: that is where the causeway goes

Writes a preview PNG per candidate and nauvis.json under .factorio-test/seeds/.

    python -m tools.factorio.nauvis_seeds --range 1000 1400 --water 2 0.5
    python -m tools.factorio.nauvis_seeds 1234 5678 --water 3 0.4 --keep
"""
import json
import math
import sys

from .server import Factorio, FactorioError, data_dir
from . import seeds as S

MIN_GAP, MAX_GAP = 32, 320
LATER = ("hollowcross", "maestro")

SAMPLE = """
local SEED, J0, J1, STEP, NX, WS, WF = %d, %d, %d, %d, %d, %s, %s
local name = 'toc-nauvis-' .. SEED
local s = game.surfaces[name]
if not s then
  local mgs = game.surfaces['toc-valley'].map_gen_settings
  mgs.seed = SEED
  mgs.property_expression_names = {}
  mgs.autoplace_controls = mgs.autoplace_controls or {}
  mgs.autoplace_controls.water = {size = WS, frequency = WF, richness = 1}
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


# The layout with each thing tagged by act (1 = Ermita Head, 2 = Cwm Doran).
LAYOUT_ACTS = """
local L1 = package.loaded['__the-old-company__/layout.lua'] or require('__the-old-company__/layout')
local L2 = package.loaded['__the-old-company__/layout-act2.lua'] or require('__the-old-company__/layout-act2')
local out = {ruins = {}, ores = {}, rail = {L1.old_rail, L2.old_rail},
  capsule = {L1.capsule.x, L1.capsule.y}, village = {L2.village.x, L2.village.y}}
for a, L in pairs({L1, L2}) do
  for _, r in pairs(L.ruins) do out.ruins[#out.ruins + 1] = {r.id, r.x, r.y, r.w, r.h, a} end
  for _, r in pairs(L.resources) do out.ores[#out.ores + 1] = {r.name, r.x, r.y, r.radius, a} end
end
rcon.print(helpers.table_to_json(out))
"""


def moved(L, best):
    """The seeds.py layout (for pictures) with each act moved by the fit's offsets."""
    o1, o2 = best["act1"], best["act2"]
    act1_ids = {"washery", "pumphouse", "limekilns", "incline", "minor1", "minor2"}

    def mv(x, y, o):
        return x + o[0], y + o[1]
    out = dict(L)
    out["ruins"] = [[r[0], *mv(r[1], r[2], o1 if r[0] in act1_ids else o2), r[3], r[4]] for r in L["ruins"]]
    out["ores"] = [[n, *mv(x, y, o1 if math.dist((x, y), L["capsule"]) < math.dist((x, y), L["village"]) else o2), r] for n, x, y, r in L["ores"]]
    out["capsule"] = list(mv(*L["capsule"], o1))
    out["village"] = list(mv(*L["village"], o2))
    r1 = [list(mv(x, y, o1)) for x, y in L["rail"][0][:6]]
    r2 = [list(mv(x, y, o2)) for x, y in L["rail"][1][1:]]
    out["rail"] = [r1 + r2]
    return out


def sample(f, seed, ws, wf):
    grid = bytearray()
    for j0 in range(0, S.NY, S.ROWS):
        j1 = min(S.NY, j0 + S.ROWS)
        hexs = f.lua(SAMPLE % (seed, j0, j1, S.STEP, S.NX, ws, wf))
        if len(hexs) != 2 * S.NX * (j1 - j0):
            raise FactorioError(f"seed {seed}: bad sample rows {j0}-{j1}: {hexs[:200]}")
        grid += bytes.fromhex(hexs)
    f.lua("game.delete_surface('toc-nauvis-%d')" % seed)
    elev = [(b & 127) - 64 for b in grid]
    cliff = [b >= 128 for b in grid]
    return elev, cliff


def land_steps(elev, start, k=2):
    """Walking distance over land (in tiles, on a grid of k*STEP) from start to every land cell."""
    from collections import deque
    nx, ny = S.NX // k, S.NY // k
    land = [elev[(j * k) * S.NX + i * k] >= 0 for j in range(ny) for i in range(nx)]
    i0 = int((start[0] + S.W / 2) // (S.STEP * k))
    j0 = int((start[1] + S.H / 2) // (S.STEP * k))
    dist = [-1] * (nx * ny)
    if not (0 <= i0 < nx and 0 <= j0 < ny) or not land[j0 * nx + i0]:
        return dist, nx, k
    dist[j0 * nx + i0] = 0
    q = deque([j0 * nx + i0])
    while q:
        c = q.popleft()
        i, j = c % nx, c // nx
        for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if 0 <= a < nx and 0 <= b < ny:
                m = b * nx + a
                if land[m] and dist[m] < 0:
                    dist[m] = dist[c] + 1
                    q.append(m)
    return dist, nx, k


def fit(elev, L, reach=480, step=40, reach2=960):
    """Move act I and act II (each as a whole) so both sit on land, and the old line between them
    crosses one arm of the sea that you cannot simply walk round. Returns the best placement or None."""
    idx = S.idx
    sea, sea_sizes = S.components([-1 - e for e in elev])   # water bodies

    def dry_pts(pts, dx, dy, need=1):
        for x, y in pts:
            x, y = x + dx, y + dy
            if not (-1990 < x < 1990 and -1240 < y < 1240) or elev[idx(x, y)] < need:
                return False
        return True

    def act_points(act):
        pts = []
        for rid, x, y, w, h, a in L["ruins"]:
            if a == act:
                pts += [(x + ex * w / 2, y + ey * h / 2) for ex in (-1, 0, 1) for ey in (-1, 0, 1)]
        pts += [(x, y) for n, x, y, r, a in L["ores"] if a == act]
        pts += [L["capsule"] if act == 1 else L["village"]]
        return pts

    r1, r2 = L["rail"][0], L["rail"][1]
    line1, line2 = r1[:6], r2[1:]          # inland parts of each act's old line
    pts1 = act_points(1) + list(S.seg_points(line1, 16))
    pts2 = act_points(2) + list(S.seg_points(line2, 16))
    ok1 = [(dx, dy) for dx in range(-reach, reach + 1, step) for dy in range(-reach, reach + 1, step)
           if dry_pts(pts1, dx, dy)]
    ok2 = [(dx, dy) for dx in range(-reach2, reach2 + 1, step) for dy in range(-reach2, reach2 + 1, step)
           if dry_pts(pts2, dx, dy)]
    best = None
    for o1 in ok1:
        a = (line1[-1][0] + o1[0], line1[-1][1] + o1[1])
        dist = None
        for o2 in ok2:
            b = (line2[0][0] + o2[0], line2[0][1] + o2[1])
            seg = math.hypot(b[0] - a[0], b[1] - a[1])
            if not 150 <= seg <= 700:
                continue
            ptsab = list(S.seg_points([a, b], 4))
            wet = [elev[idx(x, y)] < 0 for x, y in ptsab]
            runs = sum(1 for k in range(1, len(wet)) if wet[k] and not wet[k - 1])
            gap = 4 * sum(wet)
            if runs != 1 or not MIN_GAP <= gap <= MAX_GAP:
                continue
            mid = ptsab[[k for k, w in enumerate(wet) if w][sum(wet) // 2]]
            body = sea[idx(*mid)]
            if body < 0 or sea_sizes[body] * S.STEP ** 2 < 300000:      # a pond, not an arm of the sea
                continue
            if dist is None:
                dist, nx, k = land_steps(elev, a)
            jb = int((b[1] + S.H / 2) // (S.STEP * k)) * nx + int((b[0] + S.W / 2) // (S.STEP * k))
            walk = dist[jb] * S.STEP * k if 0 <= jb < len(dist) and dist[jb] >= 0 else None
            if walk is not None and walk < 2.5 * seg:
                continue
            score = abs(gap - 110) / 40 + (math.hypot(*o1) + math.hypot(*o2)) / 300 + (0 if walk is None else 1)
            if best is None or score < best["score"]:
                best = {"score": round(score, 2), "act1": list(o1), "act2": list(o2), "gap": gap,
                        "walk_round": walk, "crossing": [list(map(round, a)), list(map(round, b))],
                        "sea_km2": round(sea_sizes[body] * S.STEP ** 2 / 1e6, 2)}
    return best, len(ok1), len(ok2)


def check(elev, L):
    idx = S.idx
    bad = []
    for rid, x, y, w, h in L["ruins"]:
        if any(elev[idx(x + dx, y + dy)] < 1 for dx in (-w / 2, 0, w / 2) for dy in (-h / 2, 0, h / 2)):
            bad.append(rid)
    for name, x, y, r in L["ores"]:
        if elev[idx(x, y)] < 1:
            bad.append(f"{name}@{x},{y}")
    for key in ("capsule", "village"):
        if elev[idx(*L[key])] < 1:
            bad.append(key)
    out = {"dry": sorted(set(bad))}
    # the old line, act I then act II, as one path; wet runs along it
    line = L["rail"][0] + L["rail"][1][1:]
    runs, cur, prev = [], None, None
    for x, y in S.seg_points(line, 4):
        wet = elev[idx(x, y)] < 0
        if wet and cur is None:
            cur = [x, y, 0.0]
        if wet and prev:
            cur[2] += math.hypot(x - prev[0], y - prev[1])
        if not wet and cur is not None:
            runs.append({"x": round(cur[0]), "y": round(cur[1]), "to": [round(x), round(y)], "len": round(cur[2])})
            cur = None
        prev = (x, y)
    if cur is not None:
        runs.append({"x": round(cur[0]), "y": round(cur[1]), "len": round(cur[2])})
    out["rail_runs"] = runs
    comp, sizes = S.components(elev)
    a, b = comp[idx(*L["capsule"])], comp[idx(*L["village"])]
    out["apart"] = a != b and a >= 0 and b >= 0
    out["land_pct"] = round(100 * sum(1 for e in elev if e >= 0) / len(elev))
    out["ermita_km2"] = round(sizes[a] * S.STEP * S.STEP / 1e6, 2) if a >= 0 else 0
    out["doran_km2"] = round(sizes[b] * S.STEP * S.STEP / 1e6, 2) if b >= 0 else 0
    out["ok"] = (not out["dry"] and out["apart"] and len(runs) == 1 and MIN_GAP <= runs[0]["len"] <= MAX_GAP)
    # a softer score for ranking near misses: fewer dry things, one short crossing
    out["score"] = len(out["dry"]) * 3 + abs(len(runs) - 1) * 2 + (0 if out["apart"] else 4)
    return out


def main(argv):
    keep = "--keep" in argv
    argv = [a for a in argv if a != "--keep"]
    ws, wf = "1", "1"
    if "--water" in argv:
        k = argv.index("--water")
        ws, wf = argv[k + 1], argv[k + 2]
        del argv[k:k + 3]
    if argv[:1] == ["--range"]:
        seeds = list(range(int(argv[1]), int(argv[2]) + 1, int(argv[3]) if len(argv) > 3 else 1))
    else:
        seeds = [int(a) for a in argv]
    out_dir = data_dir() / "seeds"
    out_dir.mkdir(parents=True, exist_ok=True)
    f = Factorio.running() or Factorio.start("debug")
    results = []
    try:
        L = json.loads(f.lua(S.LAYOUT, mod=True))
        LA = json.loads(f.lua(LAYOUT_ACTS, mod=True))
        # the two big later-phase ruins of act II are placed afterwards, near Doran
        LA["ruins"] = [r for r in LA["ruins"] if r[0] not in LATER]
        for s in seeds:
            elev, cliff = sample(f, s, ws, wf)
            (out_dir / "grids").mkdir(exist_ok=True)
            (out_dir / "grids" / f"{s}-w{ws}-{wf}.bin").write_bytes(
                bytes(((e + 64) & 127) | (128 if c else 0) for e, c in zip(elev, cliff)))
            best, n1, n2 = fit(elev, LA)
            r = {"seed": s, "water": [float(ws), float(wf)], "land_pct": round(100 * sum(1 for e in elev if e >= 0) / len(elev)),
                 "act1_spots": n1, "act2_spots": n2, "fit": best, "ok": best is not None}
            if best:
                S.picture(out_dir / f"nauvis-{s}-w{ws}-{wf}.png", elev, cliff, moved(L, best))
            results.append(r)
            print(json.dumps(r), flush=True)
    finally:
        if not keep:
            f.stop()
    path = out_dir / f"nauvis-w{ws}-{wf}.json"
    old = json.loads(path.read_text()) if path.exists() else []
    path.write_text(json.dumps(old + results, indent=1))
    ok = [r for r in results if r["ok"]]
    print(f"\n{len(ok)}/{len(results)} pass (water size {ws}, frequency {wf})")
    for r in sorted(ok, key=lambda r: r["fit"]["score"]):
        print(f"  seed {r['seed']}: land {r['land_pct']}%, {r['fit']}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
