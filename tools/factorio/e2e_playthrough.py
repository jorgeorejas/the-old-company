"""The real game played through acts I and II by a scripted player: `factorio --test-scenario`.

The "playthrough" scenario (test-only mod) runs The Old Company as shipped (no kit, no debug
commands, 10-minute radio gaps) with a real headless player driven by
mod/the-old-company/scripts/playthrough_test.lua. The driver only does what a player can:
moves, builds from the cursor, moves items by hand into entities that open and are in reach,
connects a wire, clicks the works button; it waits for the radio to point at each next ruin.
Materials are put in its inventory as if crafted (e2e_progress proves they can be).

    python -m tools.factorio.e2e_playthrough
"""
import json
import os
import re
import subprocess
import sys
import time

from .server import TEST_MOD_NAME, _prepare, binary, data_dir

SCENARIO = f"{TEST_MOD_NAME}/playthrough"
TICKS = 60 * 60 * 900


def main(argv):
    d = data_dir()
    _prepare(d)
    g = d / "playthrough-test"
    (g / "data").mkdir(parents=True, exist_ok=True)
    (g / "config.ini").write_text(f"[path]\nwrite-data={g / 'data'}\n")
    out = g / "data" / "script-output" / "toc-test" / "playthrough.json"
    if out.exists():
        out.unlink()
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    t0 = time.time()
    with open(g / "run.out", "w") as log:
        r = subprocess.run([str(binary()), "--config", str(g / "config.ini"), "--mod-directory", str(d / "mods"),
                            "--disable-audio", "--test-scenario", SCENARIO, "--test-ticks", str(TICKS)],
                           stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env, timeout=1800)
    text = (g / "run.out").read_text(errors="replace")
    cur = g / "data" / "factorio-current.log"
    if cur.exists():
        text += "\n" + cur.read_text(errors="replace")
    rows = []
    if out.exists():
        res = json.loads(out.read_text())
        rows = [(x["name"], "PASS" if x["ok"] else "FAIL", x.get("detail", "")) for x in res.get("results", [])]
    else:
        for m in re.finditer(r"TOC-PLAY (PASS|FAIL) (.*)", text):
            rows.append((m.group(2), m.group(1), ""))
    errs = [l for l in text.splitlines() if "TOC-PLAY" not in l
            and re.search(r"(Error|error while running|__the-old-company__/.*:\d+:)", l)]
    rows.append(("no Lua errors", "PASS" if not errs else "FAIL", "\n".join(errs[-5:])))
    if len(rows) == 1:
        rows.insert(0, ("test ran", "FAIL", "no results; last lines:\n" + "\n".join(text.splitlines()[-25:])))
    w = max(len(r[0]) for r in rows)
    for name, res, detail in rows:
        print(f"{res}  {name.ljust(w)}  {detail}")
    passed = sum(r[1] == "PASS" for r in rows)
    print(f"\n{passed}/{len(rows)} passed in {time.time() - t0:.0f} s (factorio exit {r.returncode})")
    return 0 if passed == len(rows) and r.returncode == 0 else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
