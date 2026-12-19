"""The real game played from act I to the victory by a scripted player: `factorio --test-scenario`.

The "playthrough" scenario (test-only mod) runs The Old Company as shipped (no kit, no debug
commands, 10-minute radio gaps) with a real headless player driven by
mod/the-old-company/scripts/playthrough_test.lua. The driver only does what a player can:
moves, builds from the cursor, moves items by hand into entities that open and are in reach,
connects a wire, clicks the works button; it waits for the radio to point at each next ruin.
Materials are put in its inventory as if crafted (e2e_progress proves they can be).

Since 0.14.0 the whole arc runs once for each ending: "playthrough" chooses "Finish the work" at
the furnace control, "playthrough-villages" (the same game, the same steps up to the decision)
"Give it to the villages"; both go on to the victory at Nauvis. The two run side by side, each in
its own folder.

    python -m tools.factorio.e2e_playthrough                 # both endings
    python -m tools.factorio.e2e_playthrough --ending villages
"""
import json
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

from .server import TEST_MOD_NAME, _prepare, binary, data_dir

SCENARIOS = {"finish": "playthrough", "villages": "playthrough-villages"}
TICKS = 60 * 60 * 900


def run(ending, d):
    name = SCENARIOS[ending]
    g = d / f"{name}-test"
    (g / "data").mkdir(parents=True, exist_ok=True)
    (g / "config.ini").write_text(f"[path]\nwrite-data={g / 'data'}\n")
    # its own mods folder (links to the shared one's mods): two games at once must not both write
    # mod-settings.dat in the same place
    mods = g / "mods"
    mods.mkdir(exist_ok=True)
    for src in (d / "mods").iterdir():
        if src.name.startswith("mod-settings"):
            continue
        link = mods / src.name
        if link.is_symlink() or link.exists():
            link.unlink()
        if src.name.endswith(".json"):
            link.write_text(src.read_text())
        else:
            link.symlink_to(src.resolve())
    out = g / "data" / "script-output" / "toc-test" / "playthrough.json"
    if out.exists():
        out.unlink()
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    with open(g / "run.out", "w") as log:
        r = subprocess.run([str(binary()), "--config", str(g / "config.ini"), "--mod-directory", str(mods),
                            "--disable-audio", "--test-scenario", f"{TEST_MOD_NAME}/{name}", "--test-ticks", str(TICKS)],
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
    return rows, r.returncode


def main(argv):
    endings = list(SCENARIOS)
    if "--ending" in argv:
        endings = [argv[argv.index("--ending") + 1]]
    d = data_dir()
    _prepare(d)
    t0 = time.time()
    with ThreadPoolExecutor(len(endings)) as ex:
        done = dict(zip(endings, ex.map(lambda e: run(e, d), endings)))
    total = passed = 0
    ok = True
    for ending in endings:
        rows, code = done[ending]
        w = max(len(r[0]) for r in rows)
        print(f"\n== ending: {ending} ({SCENARIOS[ending]}) ==")
        for name, res, detail in rows:
            print(f"{res}  {name.ljust(w)}  {detail}")
        p = sum(r[1] == "PASS" for r in rows)
        print(f"{p}/{len(rows)} passed (factorio exit {code})")
        total += len(rows)
        passed += p
        ok = ok and p == len(rows) and code == 0
    print(f"\n{passed}/{total} passed in {time.time() - t0:.0f} s, endings: {', '.join(endings)}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
