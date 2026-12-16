"""The character, without a game window.

A headless server has no player, but a character can still exist on its own
(surface.create_entity{name = "character"}) and be walked by script through its
walking_state, the same input a player's keys give it. This checks:

1. walking on grass for one second covers what the game's running speed says
   (character prototype running_speed x 60, with the tile's speed modifier);
2. walking on the ruin's stone path is faster than on grass;
3. walking into a wall of the Brookhead Smithy (minor1) stops at the wall;
4. walking into the sea stops at the shore.

    python -m tools.factorio.e2e_player          # starts and stops its own server
    python -m tools.factorio.e2e_player --keep

The character's walking_state is re-set every tick (as a player's keys would be),
one RCON call per tick, so each walk takes a couple of seconds of real time.
"""
import json
import sys
import time

from .server import Factorio

MOD = '__the-old-company__ '

SETUP = """
local s = game.surfaces['toc-valley'] or game.surfaces[1]
if storage.toc_test_char and storage.toc_test_char.valid then storage.toc_test_char.destroy() end
local p = s.find_non_colliding_position('character', {%f, %f}, 30, 0.5)
local c = s.create_entity{name = 'character', position = p, force = 'player'}
storage.toc_test_char = c
local proto = prototypes.entity['character']
local tile = s.get_tile(p.x, p.y)
rcon.print(helpers.table_to_json({x = c.position.x, y = c.position.y, speed = proto.running_speed,
  tile = tile.name, tile_mod = tile.prototype.walking_speed_modifier}))
"""


def place(f, x, y):
    return json.loads(f.lua(SETUP % (x, y), mod=True))


def pos(f):
    return json.loads(f.lua("local c = storage.toc_test_char; rcon.print(helpers.table_to_json({x = c.position.x, "
                            "y = c.position.y, tile = c.surface.get_tile(c.position.x, c.position.y).name}))", mod=True))


def walk(f, direction, ticks):
    """Hold a direction for `ticks` ticks, as a player holding a key would."""
    f.lua("game.speed = 1; game.tick_paused = true")
    for _ in range(ticks):
        t = f.tick()
        f.lua(f"storage.toc_test_char.walking_state = {{walking = true, direction = defines.direction.{direction}}};"
              " game.ticks_to_run = 1", mod=True)
        deadline = time.time() + 5
        while f.tick() <= t and time.time() < deadline:
            time.sleep(0.005)
    f.lua("storage.toc_test_char.walking_state = {walking = false, direction = defines.direction.north}", mod=True)
    time.sleep(0.1)
    return pos(f)


def find(f, code):
    return json.loads(f.lua(code, mod=True))


def main(argv):
    keep = "--keep" in argv
    f = Factorio.running()
    if f:
        f.stop()
    t0 = time.time()
    f = Factorio.start("debug")
    rows = []

    def row(name, ok, detail):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    try:
        L = find(f, 'local L = package.loaded["__the-old-company__/layout.lua"]; local o = {capsule = L.capsule}'
                    ' for _, r in pairs(L.ruins) do o[r.id] = r end rcon.print(helpers.table_to_json(o))')

        # 1. a second on grass, away from the capsule's paths
        c = L["capsule"]
        grass = find(f, "local s = game.surfaces['toc-valley']; local t = s.find_tiles_filtered{area = {{%d, %d}, {%d, %d}},"
                        " name = {'grass-1', 'grass-2', 'grass-3', 'grass-4'}, limit = 400}"
                        " for _, t in pairs(t) do local p = t.position; local ok = true"
                        " for dx = 0, 14 do local n = s.get_tile(p.x + dx, p.y).name"
                        " if not n:find('^grass') or s.count_entities_filtered{area = {{p.x + dx - 1, p.y - 1}, {p.x + dx + 1, p.y + 1}}} > 0"
                        " then ok = false; break end end"
                        " if ok then rcon.print(helpers.table_to_json({x = p.x + 0.5, y = p.y + 0.5})); return end end"
                        " rcon.print('null')" % (c["x"] - 120, c["y"] - 80, c["x"] + 120, c["y"] + 80))
        if not grass:
            row("walk on grass", False, "no clear strip of grass near the capsule")
        else:
            a = place(f, grass["x"], grass["y"])
            b = walk(f, "east", 60)
            dist = b["x"] - a["x"]
            expect = a["speed"] * 60 * (a["tile_mod"] or 1)
            row("walk on grass (1 s east)", abs(dist - expect) < 0.15 * expect + 0.2,
                f"{dist:.2f} tiles on {a['tile']} (game speed says {expect:.2f}); y drift {b['y'] - a['y']:.2f}")

        # 2. stone path in the washery ruin is faster than grass
        w = L["washery"]
        sp = find(f, "local s = game.surfaces['toc-valley']; for _, t in pairs(s.find_tiles_filtered{area = {{%d, %d}, {%d, %d}},"
                     " name = 'stone-path'}) do local p = t.position; local ok = true"
                     " for dx = 0, 6 do if s.get_tile(p.x + dx, p.y).name ~= 'stone-path' or"
                     " s.count_entities_filtered{area = {{p.x + dx - 1, p.y - 1}, {p.x + dx + 1, p.y + 1}}} > 0 then ok = false; break end end"
                     " if ok then rcon.print(helpers.table_to_json({x = p.x + 0.5, y = p.y + 0.5})); return end end"
                     " rcon.print('null')" % (w["x"] - 30, w["y"] - 20, w["x"] + 30, w["y"] + 20))
        if not sp:
            row("stone path is faster", False, "no clear stone path in the washery ruin")
        else:
            a = place(f, sp["x"], sp["y"])
            b = walk(f, "east", 20)
            per_tick = (b["x"] - a["x"]) / 20
            row("stone path is faster", a["tile_mod"] > 1 and per_tick > a["speed"] * 1.05,
                f"{per_tick:.3f} tiles/tick on {a['tile']} (modifier {a['tile_mod']}), grass {a['speed']:.3f}")

        # 3. a wall of the Brookhead Smithy stops the character
        m = L["minor1"]
        wall = find(f, "local s = game.surfaces['toc-valley']; local w = s.find_entities_filtered{area = {{%d, %d}, {%d, %d}},"
                       " type = 'wall'}; table.sort(w, function(a, b) return a.position.x < b.position.x end)"
                       " if not w[1] then rcon.print('null') return end"
                       " rcon.print(helpers.table_to_json({x = w[1].position.x, y = w[1].position.y, n = #w}))"
                       % (m["x"] - m["w"], m["y"] - m["h"], m["x"] + m["w"], m["y"] + m["h"]))
        if not wall:
            row("a wall stops the character", False, "no wall found in the smithy")
        else:
            a = place(f, wall["x"] - 4, wall["y"])
            b = walk(f, "east", 90)
            row("a wall stops the character", b["x"] < wall["x"] - 0.4 and abs(a["y"] - wall["y"]) < 1,
                f"started {a['x']:.1f},{a['y']:.1f}; wall at {wall['x']:.1f}; stopped at x {b['x']:.2f}")

        # 4. the sea stops the character
        shore = find(f, "local s = game.surfaces['toc-valley']; local c = {%d, %d}"
                        " for r = 20, 600, 20 do for _, t in pairs(s.find_tiles_filtered{position = c, radius = r,"
                        " name = {'water', 'deepwater'}, limit = 1}) do"
                        " rcon.print(helpers.table_to_json({x = t.position.x + 0.5, y = t.position.y + 0.5})) return end end"
                        " rcon.print('null')" % (c["x"], c["y"]))
        if not shore:
            row("the sea stops the character", False, "no water found within 600 tiles of the capsule")
        else:
            # come at the water from the land side: start 6 tiles from it, walk towards it for 3 s
            a = place(f, shore["x"] - 6, shore["y"])
            dx = shore["x"] - a["x"]
            direction = "east" if dx > 0 else "west"
            b = walk(f, direction, 180)
            t = b["tile"]
            row("the sea stops the character", t not in ("water", "deepwater"),
                f"walked {direction} from {a['x']:.1f},{a['y']:.1f} for 3 s, stopped at {b['x']:.1f},{b['y']:.1f} on {t}")

        errs = f.errors()
        row("no Lua errors", not errs, errs[-300:] if errs else "")
    finally:
        if not keep:
            f.stop()
    w = max(len(r[0]) for r in rows) if rows else 10
    for name, res, detail in rows:
        print(f"{res}  {name.ljust(w)}  {detail}")
    print(f"\n{sum(r[1] == 'PASS' for r in rows)}/{len(rows)} passed in {time.time() - t0:.0f} s")
    return 0 if all(r[1] == "PASS" for r in rows) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
