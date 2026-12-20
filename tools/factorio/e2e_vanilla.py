"""The mod without Space Age, end to end, on a private headless server.

Without Space Age (and its elevated-rails mod) the game has no rail-ramp and no elevated rails.
Hollow Cross then builds its ground layout (apuesta, 20 Dec 2026, Claude: docs/ruinas-senales.md).
This starts the debug scenario with only base and the mod, and checks:

1. the Valley is built and Hollow Cross took the ground layout: no build errors, every rail on dry
   ground, no elevated rail or ramp, the Company's two signals on the track;
2. Hollow Cross fails as the Company left it, at the junction, and wakes with the solution; its
   key (elevated rail, not in the game) is marked given and there is no key research to show;
3. every ruin of acts I to IV wakes (/toc-wake, as e2e_perf does) and the world keeps running;
4. no "could not place" (nor "could not be made") in the log, and no Lua error.

    python -m tools.factorio.e2e_vanilla            # starts and stops its own server
    python -m tools.factorio.e2e_vanilla --keep     # leave the server running afterwards
"""
import json
import sys
import time

from .server import MOD_NAME, Factorio, FactorioError

MODS = ["base", MOD_NAME]
MINUTE = 3600
STEP = 300
WAKE = ["/toc-wake all", "/toc-wake maestro", "/toc-wake halfway", "/toc-wake wells", "/toc-wake quay",
        "/toc-wake staithe", "/toc-wake causeway", "/toc-wake furnace", "/toc-wake nocauseway"]
UNPLACED = r"could not (place|be made)"

HC = ("local R = storage.sig and storage.sig.ruins['hollow-cross'] "
      "local E = package.loaded['__the-old-company__/scripts/signals/engine.lua'] ")


def hc(f):
    return json.loads(f.lua(HC + "rcon.print(helpers.table_to_json({state = R.state, fails = R.fails, "
                            "last_fail = R.last_fail, at = R.last_fail_at, layout = R.layout}))", mod=True))


def main(argv):
    keep = "--keep" in argv
    f = Factorio.running()
    if f:
        f.stop()
    t0 = time.time()
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    f = Factorio.start("debug", mods_on=MODS, timeout=300)
    try:
        mods = f.lua("local m = {} for k in pairs(script.active_mods) do m[#m + 1] = k end table.sort(m) "
                     "rcon.print(table.concat(m, ' ') .. ' | rail-ramp=' .. tostring(prototypes.entity['rail-ramp'] ~= nil))")
        row("no Space Age, no rail-ramp", "space-age" not in mods and "elevated-rails" not in mods
            and "rail-ramp=false" in mods, mods)

        built = f.lua(HC + """
if not R then rcon.print('no ruin') return end
local s = game.surfaces[R.surface]
local fp = E.spec('hollow-cross').footprint
local a = {{R.ox + fp[1][1], R.oy + fp[1][2]}, {R.ox + fp[2][1], R.oy + fp[2][2]}}
local rails = s.count_entities_filtered{area = a, type = {'straight-rail', 'half-diagonal-rail', 'curved-rail-a', 'curved-rail-b'}}
local up = s.count_entities_filtered{area = a, type = {'elevated-straight-rail', 'elevated-half-diagonal-rail',
  'elevated-curved-rail-a', 'elevated-curved-rail-b', 'rail-ramp'}}
local wet = #s.find_tiles_filtered{area = a, collision_mask = 'water_tile'}
local att = 0
for _, e in pairs(R.company_signals) do if e.valid and #e.get_connected_rails() > 0 then att = att + 1 end end
rcon.print('surface=' .. s.name .. ' layout=' .. tostring(R.layout) .. ' build_errors=' .. (R.build_errors or 0)
  .. ' rails=' .. rails .. ' elevated=' .. up .. ' water=' .. wet .. ' signals_attached=' .. att .. '/' .. #R.company_signals)""",
                      mod=True)
        row("Hollow Cross built on the ground", all(k in built for k in (
            "surface=toc-valley", "layout=ground", "build_errors=0", "elevated=0", "water=0", "signals_attached=2/2")),
            built)

        # the Company's signals: a test must fail, at the junction
        # a headless server has no player near the ruin: run the tests anyway (as the yard's always_run)
        f.lua("storage.sig.always_run = true rcon.print('ok')", mod=True)
        used, r = 0, hc(f)
        while used < 5 * MINUTE and r["fails"] == 0 and r["state"] != "awake":
            f.run_ticks(STEP)
            used += STEP
            r = hc(f)
        at = r.get("at") or {}
        row("Hollow Cross fails as the Company left it", r["fails"] > 0 and r["state"] != "awake",
            f"{r.get('last_fail')} at {at.get('x')},{at.get('y')} after {used // 60} s")
        place = f.lua(HC + "local l = R.box and R.box.valid and R.box.custom_status and R.box.custom_status.label "
                      "local keys = {} local function walk(t) if type(t) ~= 'table' then return end "
                      "if type(t[1]) == 'string' then keys[#keys + 1] = t[1] end for k = 2, #t do walk(t[k]) end end "
                      "walk(l) rcon.print(table.concat(keys, ' '))", mod=True)
        row("the signal box names the junction", "toc-sig-place.hollow-cross-junction" in place,
            " ".join(k for k in place.split() if k.startswith("toc-sig-place")))

        solved = f.lua(HC + "rcon.print(tostring(E.apply_solution('hollow-cross')))", mod=True) == "true"
        used, r = 0, hc(f)
        while used < 6 * MINUTE and r["state"] != "awake":
            f.run_ticks(STEP)
            used += STEP
            r = hc(f)
        row("Hollow Cross wakes with the solution", solved and r["state"] == "awake",
            f"solution attached={solved}, {r['state']} after {used // 60} s")
        key = f.lua("local t = game.forces.player.technologies "
                    "rcon.print('granted=' .. tostring(storage.keys and storage.keys.granted['elevated-rail']) "
                    ".. ' key_tech=' .. tostring(t['toc-key-elevated-rail'] ~= nil) .. ' tech=' .. tostring(t['elevated-rail'] ~= nil))",
                    mod=True)
        row("its key is given, with no research to show", "granted=true" in key and "key_tech=false" in key
            and "tech=false" in key, key)

        # the rest of acts I to IV, all awake
        for c in WAKE:
            f.command(c)
            f.run_ticks(60)
        f.run_ticks(2 * MINUTE)
        st = json.loads(f.lua("local o = {} for _, id in ipairs(storage.sig.order) do local R = storage.sig.ruins[id] "
                              "o[#o + 1] = {id = id, state = R.state, build_errors = R.build_errors or 0} end "
                              "rcon.print(helpers.table_to_json(o))", mod=True))
        bad = [f"{s['id']}={s['build_errors']}" for s in st if s["build_errors"]]
        row("every signal ruin built whole", not bad, ", ".join(f"{s['id']} {s['state']}" for s in st)
            + (f"; build errors {', '.join(bad)}" if bad else ""))
        # the old launch pad and Upcast are the epilogue's, which needs Space Age (docs/acto4.md)
        ruins = f.lua("local n, a, asleep = 0, 0, {} for id, r in pairs(storage.ruins or {}) do "
                      "if id ~= 'launchpad' and id ~= 'upcast' then n = n + 1 "
                      "if r.state == 'awake' then a = a + 1 else asleep[#asleep + 1] = id end end end "
                      "rcon.print(a .. '/' .. n .. ' ' .. table.concat(asleep, ','))", mod=True)
        a, n = (int(x) for x in ruins.split()[0].split("/"))
        row("the ruins of acts I to IV wake", n >= 9 and a == n,
            f"{ruins.strip()} awake (washery to the furnace; the epilogue's need Space Age); tick {f.tick()}")

        unplaced = f.tail(100000, grep=UNPLACED)
        row("nothing the mod could not place", not unplaced.strip(), unplaced.strip()[:600] or "none in the log")
        errs = "\n".join(l for l in f.errors().splitlines() if "[toc signals]" not in l)
        row("no Lua errors", not errs.strip(), errs.strip()[:400] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nWithout Space Age, end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
