"""What needs a player, without a game window: `factorio --test-scenario`.

Factorio can load a scenario headless *with a player* and run it until a script
calls script.finish_test(passed). The "player-test" scenario (in the test-only
mod, tools/factorio/test-mod) is act-1-debug driven by scripts/player_test.lua, which checks: the player lands in the Valley
at the capsule, the debug kit, the radio button (click opens and closes the
window, right click opens the history, the close button), /toc-goto, walking,
and that the first radio message arrives.

It needs no server and no RCON, and runs in its own write-data folder
(<data>/gui-test), so it can run next to a test server.

    python -m tools.factorio.e2e_gui
"""
import json
import os
import re
import subprocess
import sys
import time

from .server import TEST_MOD_NAME, _prepare, binary, data_dir

SCENARIO = f"{TEST_MOD_NAME}/player-test"
TICKS = 60 * 200


def main(argv):
    d = data_dir()
    _prepare(d)
    g = d / "gui-test"
    (g / "data").mkdir(parents=True, exist_ok=True)
    (g / "config.ini").write_text(f"[path]\nwrite-data={g / 'data'}\n")
    out = g / "data" / "script-output" / "toc-test" / "results.json"
    if out.exists():
        out.unlink()
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    t0 = time.time()
    with open(g / "run.out", "w") as log:
        r = subprocess.run([str(binary()), "--config", str(g / "config.ini"), "--mod-directory", str(d / "mods"),
                            "--disable-audio", "--test-scenario", SCENARIO, "--test-ticks", str(TICKS)],
                           stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env, timeout=600)
    text = (g / "run.out").read_text(errors="replace")
    cur = g / "data" / "factorio-current.log"
    if cur.exists():
        text += "\n" + cur.read_text(errors="replace")
    rows = []
    if out.exists():
        res = json.loads(out.read_text())
        rows = [(x["name"], "PASS" if x["ok"] else "FAIL", x.get("detail", "")) for x in res.get("results", [])]
    else:
        for m in re.finditer(r"TOC-TEST (PASS|FAIL) (.*)", text):
            rows.append((m.group(2), m.group(1), ""))
    errs = [l for l in text.splitlines() if "TOC-TEST" not in l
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
