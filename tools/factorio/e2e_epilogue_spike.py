"""Epilogue risk spike: `factorio --test-scenario` with Space Age (docs/epilogo-spike.md).

Before acts III and IV are built, checks each API the epilogue design leans on
(docs/epilogo-impl.md, docs/acto4.md, docs/records-impl.md) with a real player,
headless and muted:

  A  the Valley planet unhidden, with a route to Nauvis
  B  Upcast Station: created over the Valley, hub, schedule to Nauvis, arrival
  C  a copy of the rocket silo: rocket_parts written by script, the player boards and rides up
  D  a cargo pod from the hub landing at an exact spot in the Valley
  E  the planets key: planet discovery locked by the mod's keys and granted by script
  F  the victory: vanilla victory off, our ending texts, set_game_state, keep playing
  G  fixed output quality on a recipe result; get_flow_count with count=false/true
  H  a player removing and adding wires on locked (not minable, not operable) poles

The scenario lives in the test-only mod (scenarios/epilogue-spike) and the data it
needs (planet unhidden, space connection, boarding technology, silo copy, grade
recipes) in a second test-only mod, the-old-company-spike, which only this script
loads, in its own mods folder: no other test sees it.

    python3 -m tools.factorio.e2e_epilogue_spike
"""
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

from .server import MOD_DIR, MOD_NAME, MODS_ON, TEST_MOD_DIR, TEST_MOD_NAME, binary, data_dir, place_maps

SPIKE_MOD_NAME = f"{MOD_NAME}-spike"
SPIKE_MOD_DIR = Path(__file__).resolve().parent / "test-mod" / SPIKE_MOD_NAME
SCENARIO = f"{TEST_MOD_NAME}/epilogue-spike"
TICKS = 60 * 60 * 40


def _prepare(g):
    place_maps()
    (g / "data").mkdir(parents=True, exist_ok=True)
    mods = g / "mods"
    mods.mkdir(exist_ok=True)
    for name, src in ((MOD_NAME, MOD_DIR), (TEST_MOD_NAME, TEST_MOD_DIR), (SPIKE_MOD_NAME, SPIKE_MOD_DIR)):
        link = mods / name
        if link.is_symlink() and link.resolve() != src:
            link.unlink()
        if not link.exists():
            link.symlink_to(src)
    (mods / "mod-list.json").write_text(json.dumps(
        {"mods": [{"name": m, "enabled": True} for m in MODS_ON + [SPIKE_MOD_NAME]]}, indent=1))
    (g / "config.ini").write_text(f"[path]\nwrite-data={g / 'data'}\n")


def main(argv):
    g = data_dir() / "epilogue-spike"
    _prepare(g)
    out = g / "data" / "script-output" / "toc-test" / "epilogue-spike.json"
    if out.exists():
        out.unlink()
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    t0 = time.time()
    with open(g / "run.out", "w") as log:
        r = subprocess.run([str(binary()), "--config", str(g / "config.ini"), "--mod-directory", str(g / "mods"),
                            "--disable-audio", "--test-scenario", SCENARIO, "--test-ticks", str(TICKS)],
                           stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env, timeout=1800)
    text = (g / "run.out").read_text(errors="replace")
    cur = g / "data" / "factorio-current.log"
    if cur.exists():
        text += "\n" + cur.read_text(errors="replace")
    rows = []
    if out.exists():
        res = json.loads(out.read_text())
        rows = [(x["risk"], x["name"], "PASS" if x["ok"] else "FAIL", x.get("detail", "")) for x in res.get("results", [])]
    else:
        for m in re.finditer(r"TOC-SPIKE (PASS|FAIL) (\S+) (.*)", text):
            rows.append((m.group(2), m.group(3), m.group(1), ""))
    errs = [l for l in text.splitlines() if "TOC-SPIKE" not in l
            and re.search(r"(Error|error while running|__the-old-company[\w-]*__/.*:\d+:)", l)]
    rows.append(("-", "no Lua errors", "PASS" if not errs else "FAIL", "\n".join(errs[-5:])))
    if len(rows) == 1:
        rows.insert(0, ("-", "test ran", "FAIL", "no results; last lines:\n" + "\n".join(text.splitlines()[-25:])))
    w = max(len(r[1]) for r in rows)
    for risk, name, res, detail in rows:
        print(f"{res}  {risk}  {name.ljust(w)}  {detail}")
    passed = sum(r[2] == "PASS" for r in rows)
    print(f"\n{passed}/{len(rows)} passed in {time.time() - t0:.0f} s (factorio exit {r.returncode})")
    return 0 if passed == len(rows) and r.returncode == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
