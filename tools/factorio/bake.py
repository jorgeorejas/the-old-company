"""Save the Valley's ground as the map of the mod's scenarios (blueprint.zip), as Story Missions does.

The terrain is still made by the game (terrain.lua: plain Nauvis, fixed seed and water) and shaped by
the mod (scripts/mapgen.lua, scripts/act2/terrain.lua, scripts/act3/terrain.lua, scripts/act4/terrain.lua:
ores, the old lines, the shoals, the marsh, dry ground under the ruins). This bakes the area of acts
I to IV once, so every game starts from the
same tiles whatever Factorio version makes the noise, and it loads faster:

  1. a test server loads the "valley-bake" scenario (test-only mod): the mod makes the Valley's
     surface and nothing else (no ruins, no village, no player);
  2. it generates every chunk around what the layouts place, plus MARGIN tiles, and deletes the
     chunks of every other surface;
  3. it saves the game and the game itself turns the save into a scenario (--map2scenario,
     headless);
  4. the scenario's blueprint.zip goes to the one tracked place, the mod's "the-old-company"
     scenario, and from there (server.place_maps, which every test also runs) a symlink to each
     test-mod scenario that plays in the Valley (act-1-debug among them since 0.15.0). Its script.dat (the bake's
     script state) is not used.

When a new game starts from that map, on_init sees the Valley surface already there: it builds the
ruins, the village and the signal ruins on top (control.lua setup_valley, act2.terrain.mark_shaped).
Chunks outside the baked area are still generated from the same seed, so there is no seam.

Run it again after any change to the terrain or to where things stand (layout*.lua, terrain.lua,
mapgen), then run the e2e tests.

    python -m tools.factorio.bake            # bake into the real scenario, then copy/link to the rest
    python -m tools.factorio.bake --dry-run  # bake into .factorio-test only
"""
import os
import shutil
import subprocess
import sys
import time

from .server import MAP_SOURCE, MOD_DIR, REPO, TEST_MOD_NAME, Factorio, FactorioError, binary, data_dir, place_maps

SCENARIO = f"{TEST_MOD_NAME}/valley-bake"
SAVE = "toc-valley-bake"
MARGIN = 256
# the one tracked copy of the map; the other scenarios get theirs from it (server.place_maps)
TARGET = MOD_DIR.joinpath(*MAP_SOURCE)

AREA = """
local L1 = package.loaded['__the-old-company__/layout.lua']
local L2 = package.loaded['__the-old-company__/layout-act2.lua']
local T = package.loaded['__the-old-company__/terrain.lua']
local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
local function add(x, y, r)
  r = r or 0
  x1, y1, x2, y2 = math.min(x1, x - r), math.min(y1, y - r), math.max(x2, x + r), math.max(y2, y + r)
end
add(L1.capsule.x, L1.capsule.y); add(T.START.x, T.START.y)
for _, L in pairs({L1, L2}) do
  for _, r in pairs(L.ruins) do add(r.x, r.y, math.max(r.w, r.h) / 2) end
  for _, r in pairs(L.resources) do add(r.x, r.y, r.radius * 2) end
  for _, p in pairs(L.old_rail) do add(p[1], p[2]) end
end
for _, b in pairs({L2.box, L2.south and L2.south.box}) do
  add(b.left_top.x, b.left_top.y); add(b.right_bottom.x, b.right_bottom.y)
end
if L2.south then
  for _, r in pairs(L2.south.resources) do add(r.x, r.y, r.radius * 2) end
  for _, p in pairs(L2.south.rail) do add(p[1], p[2]) end
end
-- the coast of acts III and IV (one bake for both, 0.10.2)
for _, name in pairs({'layout-act3', 'layout-act4'}) do
  local L = package.loaded['__the-old-company__/' .. name .. '.lua']
  assert(L, name .. ' not loaded')
  add(L.box.left_top.x, L.box.left_top.y); add(L.box.right_bottom.x, L.box.right_bottom.y)
end
local M = %d
x1, y1 = math.floor((x1 - M) / 32), math.floor((y1 - M) / 32)
x2, y2 = math.ceil((x2 + M) / 32), math.ceil((y2 + M) / 32)
-- never past the Valley's edges (terrain.lua): out there is only the void
local B = T.BOUNDS
x1, y1 = math.max(x1, math.floor(B.x1 / 32)), math.max(y1, math.floor(B.y1 / 32))
x2, y2 = math.min(x2, math.ceil(B.x2 / 32)), math.min(y2, math.ceil(B.y2 / 32))
rcon.print(x1 .. ' ' .. y1 .. ' ' .. x2 .. ' ' .. y2)
"""

# one column of 8 chunks a call: the whole coast at once takes longer than RCON waits
GENERATE_COLUMN = """
local s = game.surfaces['toc-valley']
local cx = %d
for cy = %d, %d, 8 do s.request_to_generate_chunks({cx * 32 + 128, cy * 32 + 128}, 4) end
s.force_generate_chunk_requests()
rcon.print('ok')
"""

GENERATE = """
local s = game.surfaces['toc-valley']
local n = 0
for c in s.get_chunks() do if s.is_chunk_generated(c) then n = n + 1 end end
local gone = 0
for _, other in pairs(game.surfaces) do
  if other.name ~= 'toc-valley' then
    for c in other.get_chunks() do other.delete_chunk(c); gone = gone + 1 end
  end
end
rcon.print(n .. ' ' .. gone)
"""


def bake(dry_run=False):
    d = data_dir()
    save = d / "data" / "saves" / f"{SAVE}.zip"
    out = d / "data" / "scenarios" / SAVE
    for p in (save, out):
        if p.is_dir():
            shutil.rmtree(p)
        elif p.exists():
            p.unlink()
    running = Factorio.running()
    if running:
        running.stop()
    t0 = time.time()
    f = Factorio.start(SCENARIO)
    try:
        if f.lua("rcon.print(tostring(game.surfaces['toc-valley'] ~= nil))") != "true":
            raise FactorioError("the bake scenario made no Valley surface")
        x1, y1, x2, y2 = map(int, f.lua(AREA % MARGIN, mod=True).split())
        for cx in range(x1, x2 + 1, 8):
            f.lua(GENERATE_COLUMN % (cx, y1, y2))
        made, gone = map(int, f.lua(GENERATE).split())
        f.run_ticks(60)
        built = f.lua("local s = game.surfaces['toc-valley'] rcon.print(s.count_entities_filtered{force = 'player'} "
                      ".. ' ' .. tostring(storage.world_built))", mod=True)
        if not built.startswith("0 ") or built.endswith("true"):
            raise FactorioError(f"the bake built more than the ground: {built}")
        f.command(f"/server-save {SAVE}")
        for _ in range(240):
            if save.exists() and save.stat().st_size > 0:
                size = save.stat().st_size
                time.sleep(2)
                if save.stat().st_size == size:
                    break
            time.sleep(0.5)
        else:
            raise FactorioError("the save never appeared")
    finally:
        f.stop()
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    r = subprocess.run([str(binary()), "--config", str(d / "config.ini"), "--mod-directory", str(d / "mods"),
                        "--disable-audio", "--map2scenario", SAVE], env=env, capture_output=True, text=True, timeout=600)
    bp = out / "blueprint.zip"
    if r.returncode != 0 or not bp.exists():
        raise FactorioError("--map2scenario failed:\n" + (r.stdout + r.stderr)[-2000:])
    tiles = (x2 - x1) * 32, (y2 - y1) * 32
    print(f"baked {made} chunks of the Valley, chunks x {x1}..{x2} y {y1}..{y2} "
          f"({tiles[0]} x {tiles[1]} tiles); {gone} chunks of other surfaces dropped")
    print(f"save {save.stat().st_size / 1e6:.1f} MB, blueprint.zip {bp.stat().st_size / 1e6:.1f} MB, "
          f"{time.time() - t0:.0f} s")
    if dry_run:
        print(f"dry run: left in {bp}")
        return bp
    shutil.copyfile(bp, TARGET)
    print(f"  -> {TARGET.relative_to(REPO)}")
    for t in place_maps():
        print(f"  -> {t.relative_to(REPO)}" + (" (link)" if t.is_symlink() else ""))
    return bp


def main(argv):
    bake(dry_run="--dry-run" in argv)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
