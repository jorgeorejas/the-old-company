"""Performance on a big player base: what The Old Company costs on top of it.

e2e_soak measures the mod's own world. This builds a big synthetic base by script (the test-only
mod the-old-company-perf: 24,000 machines on express belts with 48,000 inserters, 50 trains, 500
logistic robots, 80 labs, 10 boilers; about 150 UPS on the test machine in plain freeplay) in the
void west of the Valley, the same base in every configuration, and benchmarks the same map
headless (factorio --benchmark --benchmark-verbose):

    vanilla        freeplay, base game only (the base on Nauvis, no enemies, as the Valley)
    vanilla-sa     freeplay with Space Age
    toc-act1       the real scenario at the start of act I (the base in the Valley)
    toc-awake      act-1-debug with every ruin of acts I-IV woken and the villages fed, as e2e_soak
    toc-act1-sa    the real scenario with Space Age
    toc-awake-sa   act-1-debug with Space Age, also the old launch pad and Upcast Station awake
    toc-alone-sa   toc-awake-sa without the base: the mod's world alone

Reported per configuration: ms per tick (average and 99th percentile of wholeUpdate) and the
scripts' time per tick (scriptUpdate: every mod's on_tick and on_nth_tick handlers; in vanilla it
is freeplay's and the builder's, next to nothing). Then, in toc-awake-sa, the game's profiler
around each of the mod's handlers (tick, upkeep and event handlers of every module) for 10 min of
game: which ones cost most. First, the reminders (scripts/reminders.lua), whose search of the
surface this test led to spreading over the minute, still see what they saw.

Thresholds (docs/rendimiento.md), in each configuration with the mod and the base: the mod's
scripts under BUDGET_MS per tick on average, under PEAK_MS at the 99th percentile and never over
MAX_MS in one tick; and, loosely, the whole tick all awake within OVERHEAD of vanilla's.

    python -m tools.factorio.e2e_perf                  # everything (about 15 min)
    python -m tools.factorio.e2e_perf --only vanilla,toc-awake --machines 6000 --ticks 1800
    python -m tools.factorio.e2e_perf --no-profile --no-reminders
"""
import argparse
import json
import os
import re
import statistics
import subprocess
import sys
import time
from pathlib import Path

from . import server
from .server import MOD_NAME, Factorio, FactorioError, binary

PERF_MOD = (f"{MOD_NAME}-perf", Path(__file__).resolve().parent / "test-mod" / f"{MOD_NAME}-perf")
SA = ["elevated-rails", "quality", "space-age", "recycler"]
# where the base goes: the void west of the Valley (x < -2000; the map is 5,760 wide), the same
# corner on Nauvis for the vanilla runs
AT = {"x": -2880, "y": -1300}

# Budget, from the measurements of 19 Dec 2026 (docs/rendimiento.md): all awake, the mod's scripts
# took 0.03 ms per tick on average on the big base. 0.5 ms is fifteen times that and 8 % of the
# base's 6.5 ms tick, so a real regression (a search of the whole surface every second, say) fails
# it while the noise of the machine does not.
BUDGET_MS = 0.5
PEAK_MS = 2.0  # p99 of the scripts' time per tick: the once-a-second work (the villages, 1 ms)
MAX_MS = 20.0  # the worst tick of scripts: the reminders' search of the surface was 120 ms
# Whole tick, all awake (base + the mod's world + its scripts) vs vanilla: the same save varies
# by up to 20 % from one benchmark to the next on the test machine, so this only catches a gross
# regression; the mod's world itself is measured by e2e_soak (2,000 UPS)
OVERHEAD = 0.50

WAKE = ["/toc-wake all", "/toc-wake maestro", "/toc-wake halfway", "/toc-wake wells", "/toc-wake quay",
        "/toc-wake staithe", "/toc-wake causeway", "/toc-wake furnace", "/toc-wake nocauseway"]
WAKE_SA = ["/toc-decide villages", "/toc-wake launchpad", "/toc-wake upcast"]

CONFIGS = {
    "vanilla": {"mods": ["base"], "scenario": f"{PERF_MOD[0]}/perf-vanilla", "surface": "nauvis"},
    "vanilla-sa": {"mods": ["base"] + SA, "scenario": f"{PERF_MOD[0]}/perf-vanilla", "surface": "nauvis"},
    "toc-act1": {"mods": ["base", MOD_NAME], "scenario": "act1", "surface": "toc-valley"},
    "toc-awake": {"mods": ["base", MOD_NAME], "scenario": "debug", "surface": "toc-valley", "wake": WAKE},
    "toc-act1-sa": {"mods": ["base"] + SA + [MOD_NAME], "scenario": "act1", "surface": "toc-valley"},
    "toc-awake-sa": {"mods": ["base"] + SA + [MOD_NAME], "scenario": "debug", "surface": "toc-valley",
                     "wake": WAKE, "wake_sa": WAKE_SA},
    # the mod's world alone, as in e2e_soak: what of toc-awake-sa is the mod's own entities
    "toc-alone-sa": {"mods": ["base"] + SA + [MOD_NAME], "scenario": "debug", "surface": "toc-valley",
                     "wake": WAKE, "wake_sa": WAKE_SA, "no_base": True},
}

# Wrap each module's tick, upkeep and event functions in a LuaProfiler (inclusive time: a tick
# that calls another wrapped function counts it too), and every event handler of the mod.
PROFILE_ON = r"""
local P = {}
storage_perf_profile = P
local function wrap(name, t, k)
  local f = t[k]
  local p = helpers.create_profiler(true)
  local rec = {name = name, p = p, n = 0}
  P[#P + 1] = rec
  t[k] = function(...)
    rec.n = rec.n + 1
    p.restart()
    local a, b, c = f(...)
    p.stop()
    return a, b, c
  end
end
local seen = {}
for mod, t in pairs(package.loaded) do
  local short = type(mod) == "string" and mod:match("^__the%-old%-company__/scripts/(.+)%.lua$")
  if short and type(t) == "table" and not seen[t] then
    seen[t] = true
    local keys = {}
    for k, v in pairs(t) do
      if type(v) == "function" and type(k) == "string" and (k == "tick" or k == "upkeep" or k:find("^on_")
          or k == "radio_pump" or k == "steer_pods" or k == "watch") then keys[#keys + 1] = k end
    end
    table.sort(keys)
    for _, k in ipairs(keys) do wrap(short .. "." .. k, t, k) end
  end
end
-- the event handlers themselves (all of the mod's work outside on_nth_tick)
local names = {}
for k, v in pairs(defines.events) do names[v] = k end
for id, name in pairs(names) do
  local h = script.get_event_handler(id)
  if h then
    local filter = script.get_event_filter(id)
    local holder = {h = h}
    wrap("event." .. name, holder, "h")
    script.on_event(id, holder.h, filter)
  end
end
rcon.print(#P)
"""
PROFILE_DUMP = r"""
for _, r in ipairs(storage_perf_profile or {}) do
  if r.n > 0 then localised_print({"", "TOC-PROF ", r.name, " ", r.n, " ", r.p}) end
end
rcon.print("ok")
"""


# The reminders after their search was spread (v0.14.5, the fix this test led to): on a strip of
# the void west of the Valley, a boiler with a minute's coal and one steam engine feeding ten
# radars (3 MW on 0.9 MW: short of power, the engine flat out), and a burner drill with five coal
# on a patch of iron ore. In mod context; returns where it is up to.
REMIND_BUILD = r"""
local s = game.surfaces["toc-valley"]
local x0, y0 = -2700, 0
s.request_to_generate_chunks({x0 + 40, y0 + 20}, 3)
s.force_generate_chunk_requests()
local t = {}
for x = x0, x0 + 80 do for y = y0, y0 + 40 do t[#t + 1] = {name = y < y0 + 2 and "water" or "refined-concrete", position = {x, y}} end end
s.set_tiles(t)
for _, e in pairs(s.find_entities_filtered{area = {{x0, y0}, {x0 + 80, y0 + 40}}}) do e.destroy() end
local function make(t) t.force = t.force or "player" local e = s.create_entity(t) assert(e, t.name) return e end
local px = x0 + 2.5
make{name = "offshore-pump", position = {px, y0 + 2.5}, direction = defines.direction.north}
local b = make{name = "boiler", position = {px + 0.5, y0 + 4.5}, direction = defines.direction.east}
local g = make{name = "steam-engine", position = {px + 4, y0 + 4.5}, direction = defines.direction.east}
b.insert{name = "coal", count = 60}
for i = 0, 9 do
  make{name = "radar", position = {x0 + 12 + 4 * i, y0 + 10}}
  make{name = "medium-electric-pole", position = {x0 + 10.5 + 4 * i, y0 + 7.5}}
end
make{name = "medium-electric-pole", position = {px + 4.5, y0 + 7.5}}
make{name = "medium-electric-pole", position = {px + 7.5, y0 + 7.5}}
for x = x0 + 20, x0 + 21 do for y = y0 + 20, y0 + 21 do make{name = "iron-ore", position = {x + 0.5, y + 0.5}, amount = 5000, force = "neutral"} end end
local d = make{name = "burner-mining-drill", position = {x0 + 21, y0 + 21}, direction = defines.direction.north}
make{name = "wooden-chest", position = d.drop_position}
d.insert{name = "coal", count = 5}
storage.perf_remind = {boiler = b.unit_number, engine = g.unit_number, drill = d.unit_number}
rcon.print("built")
"""
REMIND_STATE = r"""
local r, R = storage.perf_remind, storage.reminders or {}
local P = R.power or {boilers = {}, engines = {}}
rcon.print(helpers.table_to_json{boiler = tostring(P.boilers[r.boiler]), engine = tostring(P.engines[r.engine]),
  short = P.short == true, drill = tostring((R.fuelled or {})[r.drill])})
"""


def reminders():
    """The reminders still see a boiler and a drill out of fuel and machines short of power."""
    f = Factorio.start("debug", mods_on=CONFIGS["toc-awake-sa"]["mods"])
    try:
        f.lua(REMIND_BUILD, mod=True)
        f.run_ticks(100 * 60, speed=1000)
        mid = json.loads(f.lua(REMIND_STATE, mod=True))
        f.run_ticks(200 * 60, speed=1000)
        end = json.loads(f.lua(REMIND_STATE, mod=True))
        errs = f.errors().strip()
    finally:
        f.stop()
    return mid, end, errs


def bench(save, ticks, log):
    """factorio --benchmark on a save in the private folder: per-tick timings in ms."""
    d = server.data_dir()
    args = [str(binary()), "--config", str(d / "config.ini"), "--mod-directory", str(d / "mods"),
            "--disable-audio", "--benchmark", str(save), "--benchmark-ticks", str(ticks),
            "--benchmark-runs", "1", "--benchmark-verbose", "wholeUpdate,scriptUpdate"]
    with open(log, "w") as out:
        subprocess.run(args, stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
                       timeout=ticks / 10 + 600)
    head, rows = None, []
    for line in Path(log).read_text(errors="replace").splitlines():
        if line.startswith("tick,"):
            head = line.rstrip(",").split(",")
        elif head and re.match(r"t\d+,", line):
            v = line.rstrip(",").split(",")
            rows.append({h: int(x) / 1e6 for h, x in zip(head[1:], v[1:]) if x.lstrip("-").isdigit()})
    if not rows:
        raise FactorioError("benchmark gave no timings:\n" + "\n".join(Path(log).read_text(errors="replace").splitlines()[-20:]))
    return rows


# Without Space Age there are no elevated rails, and Hollow Cross cannot place its viaduct: a
# known fault of the mod without the DLC (docs/rendimiento.md, «Pendiente»), not of this test.
KNOWN_NO_SA = re.compile(r"hollow-cross: could not place (rail-ramp|elevated-)")


def known(errs, cfg):
    if "space-age" in cfg["mods"]:
        return errs
    return "\n".join(l for l in errs.splitlines() if l.strip() and not KNOWN_NO_SA.search(l)).strip()


def p99(xs):
    xs = sorted(xs)
    return xs[min(len(xs) - 1, int(len(xs) * 0.99))]


def setup(cfg, machines):
    """Start a configuration, wake what it wakes, build the base. Returns the server and what was built."""
    f = Factorio.start(cfg["scenario"], extra_mods=[PERF_MOD], mods_on=cfg["mods"], timeout=300)
    try:
        for c in cfg.get("wake", []):
            f.command(c)
        if cfg.get("wake"):
            f.run_ticks(5 * 3600, speed=1000, timeout=900)
            f.command("/toc-feed 2000")
            f.command("/toc-feed act4")
        for c in cfg.get("wake_sa", []):
            f.command(c)
        if cfg.get("wake_sa"):
            f.run_ticks(5 * 3600, speed=1000, timeout=900)
        if cfg.get("no_base"):
            return f, None
        surface, opts = cfg["surface"], json.dumps(dict(AT, machines=machines))
        def call(fn):
            return f'remote.call("toc_perf", "{fn}", "{surface}", helpers.json_to_table([[{opts}]]))'
        f.lua(call("generate"))
        deadline = time.time() + 900
        while f.lua(f"rcon.print(tostring({call('ready')}))") != "true":
            if time.time() > deadline:
                raise FactorioError("the base's chunks were not generated in 15 min")
            f.run_ticks(60, speed=1000)
        built = json.loads(f.lua(f"rcon.print({call('build')})"))
    except BaseException:
        f.stop()
        raise
    return f, built


def prepare(name, cfg, machines, warm):
    """The base built and run in, saved. Returns the save, what was built, how it is doing, errors."""
    f, built = setup(cfg, machines)
    try:
        f.run_ticks(warm, speed=1000, timeout=warm / 20 + 600)
        check = None if built is None else json.loads(f.lua(f'rcon.print(remote.call("toc_perf", "check", "{cfg["surface"]}"))'))
        errs = f.errors().strip()
        path, _ = f.save(f"perf-{name}")
        time.sleep(5)
    finally:
        f.stop()
    return path, built, check, errs


def profile(cfg, machines, ticks):
    """On the live server with the profiler around each handler: [(name, calls, ms)]."""
    f, _ = setup(cfg, machines)
    try:
        f.run_ticks(1800, speed=1000, timeout=900)
        f.lua(PROFILE_ON, mod=True)
        f.run_ticks(ticks, speed=1000, timeout=ticks / 20 + 600)
        f.lua(PROFILE_DUMP, mod=True)
        time.sleep(1)
        out = []
        for m in re.finditer(r"TOC-PROF (\S+) (\d+) Duration: ([\d.]+)ms", f.tail(2000)):
            out.append((m.group(1), int(m.group(2)), float(m.group(3))))
        errs = f.errors().strip()
    finally:
        f.stop()
    return sorted(out, key=lambda r: -r[2]), errs


def main(argv):
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default=",".join(CONFIGS))
    ap.add_argument("--machines", type=int, default=24000)
    ap.add_argument("--ticks", type=int, default=3600, help="benchmark ticks per configuration")
    ap.add_argument("--warm", type=int, default=3600, help="ticks run after building, before the save")
    ap.add_argument("--profile-ticks", type=int, default=36000)
    ap.add_argument("--profile", default="toc-awake-sa", help="the configuration profiled")
    ap.add_argument("--no-profile", action="store_true")
    ap.add_argument("--no-reminders", action="store_true")
    a = ap.parse_args(argv)
    # its own folder: other mod lists, big saves
    os.environ["TOC_FACTORIO_DATA"] = str(server.data_dir() / "perf")
    t0 = time.time()
    rows, res = [], {}

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    if not a.no_reminders:
        try:
            mid, end, errs = reminders()
            row("reminders: short of power while the boiler burns", mid["short"] and mid["boiler"] == "true",
                errs[:300] or f"at 100 s {mid}")
            row("reminders: boiler and burner drill out of fuel said", end["boiler"] == "said" and end["drill"] == "said"
                and not errs, errs[:300] or f"at 300 s {end}")
        except FactorioError as e:
            row("reminders", False, str(e)[:400])

    for name in [n for n in a.only.split(",") if n]:
        cfg = CONFIGS[name]
        try:
            save, built, check, errs = prepare(name, cfg, a.machines, a.warm)
            t = bench(save, a.ticks, server.data_dir() / f"bench-{name}.out")
        except FactorioError as e:
            row(f"{name}: run", False, str(e)[:400])
            continue
        whole = [r["wholeUpdate"] for r in t]
        script = [r.get("scriptUpdate", 0) for r in t]
        res[name] = {"avg": statistics.mean(whole), "p99": p99(whole), "script": statistics.mean(script),
                     "script_p99": p99(script), "script_max": max(script), "built": built, "check": check}
        errs = known(errs, cfg)
        if built is None:
            row(f"{name}: the mod's world alone", not errs, errs[:300] or "no Lua errors")
            continue
        busy = check.get("bots_busy", 0) > 0 and check.get("research") is not None
        lost = {k: f"{v} of {built['count'].get(k, 0)}" for k, v in check.get("base", {}).items() if v != built["count"].get(k, 0)}
        row(f"{name}: base built and busy", built["machines"] == a.machines and busy and not lost and not errs,
            (f"lost: {lost} " if lost else "") +
            errs[:300] or f"{built['machines']} machines, {built['inserters']} inserters, {built['belts']} belts, "
            f"{built['trains']} trains, {built['robots']} robots, {built['labs']} labs; "
            f"{check['moving']} trains moving, {check['bots_busy']} bots busy, research {check['research']}")

    print(f"\nBig base, {a.machines} machines, {a.ticks} ticks per benchmark\n")
    print(f"{'configuration':14}  {'ms/tick':>8}  {'p99':>7}  {'UPS':>5}  {'script ms':>9}  {'script p99':>10}  {'script max':>10}")
    for name, r in res.items():
        print(f"{name:14}  {r['avg']:8.3f}  {r['p99']:7.3f}  {1000 / r['avg']:5.0f}  {r['script']:9.4f}  "
              f"{r['script_p99']:10.4f}  {r['script_max']:10.3f}")
    print()

    for name, r in res.items():
        if name.startswith("toc-"):
            row(f"{name}: the mod's scripts under {BUDGET_MS} ms/tick", r["script"] < BUDGET_MS, f"{r['script']:.4f} ms")
            row(f"{name}: scripts p99 under {PEAK_MS} ms", r["script_p99"] < PEAK_MS, f"{r['script_p99']:.4f} ms")
            row(f"{name}: no tick of scripts over {MAX_MS} ms", r["script_max"] < MAX_MS, f"worst {r['script_max']:.2f} ms")
    for name, base in (("toc-awake", "vanilla"), ("toc-awake-sa", "vanilla-sa")):
        if name in res and base in res:
            d = res[name]["avg"] / res[base]["avg"] - 1
            row(f"{name}: whole tick within {OVERHEAD:.0%} of {base}", d < OVERHEAD, f"{d:+.1%}")

    if not a.no_profile:
        try:
            prof, errs = profile(CONFIGS[a.profile], a.machines, a.profile_ticks)
            print(f"Handlers, {a.profile}, {a.profile_ticks} ticks (inclusive: ms per tick, calls, ms per call)\n")
            for n, calls, ms in prof[:25]:
                print(f"  {n:44} {ms / a.profile_ticks:9.5f}  {calls:7}  {ms / calls:8.3f}")
            print()
            errs = known(errs, CONFIGS[a.profile])
            row("profile ran", bool(prof) and not errs, errs[:300] or f"{len(prof)} handlers called")
        except FactorioError as e:
            row("profile", False, str(e)[:400])

    (server.data_dir() / "perf.json").write_text(json.dumps(res, indent=1, default=str))
    w = max([len(r[0]) for r in rows] + [1])
    print(f"Performance ({time.time() - t0:.0f} s real time)\n")
    for name, r, detail in rows:
        print(f"{name.ljust(w)}  {r}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
