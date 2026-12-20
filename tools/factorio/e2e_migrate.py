"""Saves from older versions loaded with this one: the arc's save migration (0.14.0, slice 15).

For each older version (a git ref), the mod and the test mod as they were are taken out of git
into a private folder, and two games are played with them and saved:

  * "real": the real scenario (The Old Company), 20 minutes untouched;
  * "debug": act-1-debug with everything that version could wake woken (/toc-wake ... for each
    ruin it knew; the ones it did not know just print their usage), the villages fed, 10 minutes.

Then each save is loaded with the mod in this checkout (a copy: the old save is never written
over): no Lua errors on loading, the ruins keep their state, 10 more minutes run clean; and play
goes on: in the debug game what came after that version is woken too (act III, act IV, the
decision, the old launch pad, Upcast Station), 5 more minutes; in the real game 20 more minutes.

Everything runs in its own folder under $TOC_FACTORIO_DATA (migrate/), so a test running in the
main folder at the same time is not touched.

    python -m tools.factorio.e2e_migrate                     # 0.10.0, 0.11.2, 0.12.1, 0.14.1, 0.14.3
    python -m tools.factorio.e2e_migrate act3                # one ref
"""
import os
import shutil
import subprocess
import sys
import tarfile
import io
import time
from pathlib import Path

from . import server
from .server import Factorio, FactorioError

MINUTE = 3600
# the versions the arc's saves come from: polish7 (0.10.0, records), act3 (0.11.2, act III
# done), the merge of polish9 into act4 (0.12.1, act IV's furnace), polish10 (0.14.1, the whole arc:
# its debug game is also decided, "Finish the work", so the old launch pad is stirring when it loads,
# from before the pad's drawing office of 0.14.3), polish11 (0.14.3, a pin per Company plate on the
# map, before 0.14.4's one per site; also decided)
REFS = [("0.10.0", "origin/polish7"), ("0.11.2", "act3"), ("0.12.1", "c1da624"), ("0.14.1", "d63d316"),
        ("0.14.3", "e23b956")]
# what an old debug game also does before it is saved, by version
OLD_EXTRA = {"0.14.1": ["/toc-feed act4", "/toc-decide finish"], "0.14.3": ["/toc-feed act4", "/toc-decide finish"]}
OLD_WAKE = ["all", "maestro", "halfway", "wells", "quay", "staithe", "causeway", "furnace", "nocauseway"]
NEW_WAKE = ["all", "maestro", "halfway", "wells", "quay", "staithe", "causeway", "furnace", "nocauseway"]

SNAP = """
local ids = {}
for id in pairs(storage.ruins or {}) do ids[#ids + 1] = id end
table.sort(ids)
local t = {}
for _, id in ipairs(ids) do t[#t + 1] = id .. '=' .. tostring(storage.ruins[id].state) end
local a = storage.act2
if a and a.village then t[#t + 1] = 'grindle=' .. tostring(a.village.stage) end
local n = 0 for _ in pairs(storage.radio and storage.radio.sent or {}) do n = n + 1 end
t[#t + 1] = 'radio=' .. n
rcon.print(table.concat(t, ' '))
"""

OFFICE = """
local R = storage.ruins and storage.ruins.launchpad or {}
local t = game.forces.player.technologies['toc-company-rocket-fuel']
-- the gap's "not researched yet" drawn by the old game named vanilla's Rocket fuel: now the patent
local text = '-'
pcall(function() if R.research_text and R.research_text.valid then text = serpent.line(R.research_text.text) end end)
rcon.print('pad=' .. tostring(R.state) .. ' office=' .. tostring(R.office ~= nil and R.office.valid) .. ' patent=' .. tostring(t ~= nil and t.enabled)
  .. ' names=' .. (text:find('toc-company-rocket-fuel', 1, true) and 'patent' or text))
"""

# v0.14.4: the plates' pins, one per site (an older save had one per plate, and a map label each)
PINS = """
local R = package.loaded['__the-old-company__/scripts/records.lua']
local per_plate, shown = 0, 0
for _, r in ipairs(R.LIST) do
  local p = R.plate(r.id)
  if p.tag ~= nil or p.chart_text ~= nil then per_plate = per_plate + 1 end
  if p.shown then shown = shown + 1 end
end
local sites, pins, labels = 0, 0, 0
for _, site in pairs(R.state().sites or {}) do
  sites = sites + 1
  if site.tag and site.tag.valid then pins = pins + 1 end
  if site.text and site.text.valid then labels = labels + 1 end
end
-- no plate pin left where a plate stands (the old ones were at each plate)
local at_plates = 0
local s = game.surfaces['toc-valley']
for _, r in ipairs(R.LIST) do
  local p = R.plate(r.id)
  if p.at then
    for _, t in pairs(game.forces.player.find_chart_tags(s, {{p.at.x - 0.6, p.at.y - 0.6}, {p.at.x + 0.6, p.at.y + 0.6}})) do
      if t.icon and (t.icon.type == nil or t.icon.type == 'item') and t.icon.name == r.item then at_plates = at_plates + 1 end
    end
  end
end
rcon.print('per_plate=' .. per_plate .. ' shown=' .. shown .. ' sites=' .. sites .. ' pins=' .. pins .. ' labels=' .. labels
  .. ' at_plates=' .. at_plates .. ' ok=' .. tostring(per_plate == 0 and labels == sites and at_plates <= sites and (shown == 0 or sites > 0)))
"""

AFTER = """
local t = {}
for _, id in ipairs({'furnace', 'launchpad', 'upcast'}) do
  local R = storage.ruins and storage.ruins[id]
  t[#t + 1] = id .. '=' .. tostring(R and R.state)
end
t[#t + 1] = 'ending=' .. tostring(storage.act4 and storage.act4.ending)
t[#t + 1] = 'epilogue=' .. tostring(storage.epilogue ~= nil and storage.epilogue.platform ~= nil)
rcon.print(table.concat(t, ' '))
"""


def pairs_of(snap):
    return dict(x.split("=", 1) for x in snap.split() if "=" in x)


def extract(ref, dest):
    """The mod and the test mod at `ref`, out of git."""
    if dest.exists():
        shutil.rmtree(dest)
    dest.mkdir(parents=True)
    data = subprocess.run(["git", "-C", str(server.REPO), "archive", "--format=tar", ref, "mod/the-old-company",
                           "tools/factorio/test-mod"], check=True, capture_output=True).stdout
    with tarfile.open(fileobj=io.BytesIO(data)) as tf:
        tf.extractall(dest)  # our own repo, not a download
    return dest / "mod" / "the-old-company", dest / "tools" / "factorio" / "test-mod" / server.TEST_MOD_NAME


def use_mods(mod_dir, test_dir):
    server.MOD_DIR, server.TEST_MOD_DIR = Path(mod_dir).resolve(), Path(test_dir).resolve()


def clean(errs):
    return "\n".join(l for l in errs.splitlines() if "[toc signals]" not in l).strip()


def main(argv):
    base = server.data_dir()
    os.environ["TOC_FACTORIO_DATA"] = str(base / "migrate")
    work = base / "migrate-src"
    refs = [r for r in REFS if not argv or r[1] in argv or r[0] in argv]
    new_mod, new_test = server.MOD_DIR, server.TEST_MOD_DIR
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = None
    try:
        for ver, ref in refs:
            old_mod, old_test = extract(ref, work / ver)
            use_mods(old_mod, old_test)
            saves = {}
            # the real scenario, 20 min
            f = Factorio.start("act1")
            f.run_ticks(20 * MINUTE, speed=1000, timeout=600)
            snap = f.lua(SNAP, mod=True)
            path, _ = f.save(f"migrate-{ver.replace('.', '_')}-real")
            time.sleep(2)
            errs = clean(f.errors())
            f.stop()
            f = None
            saves["real"] = (path, snap, errs)
            # act-1-debug with all it knew woken
            f = Factorio.start("debug")
            for w in OLD_WAKE:
                f.command(f"/toc-wake {w}")
            for c in OLD_EXTRA.get(ver, []):
                f.command(c)
            f.run_ticks(2 * MINUTE, speed=1000)
            f.command("/toc-feed 2000")
            f.run_ticks(10 * MINUTE, speed=1000, timeout=600)
            snap = f.lua(SNAP, mod=True)
            path, _ = f.save(f"migrate-{ver.replace('.', '_')}-debug")
            time.sleep(2)
            errs = clean(f.errors())
            f.stop()
            f = None
            saves["debug"] = (path, snap, errs)

            use_mods(new_mod, new_test)
            for kind, (path, before, old_errs) in saves.items():
                tag = f"{ver} ({ref}) {kind}"
                row(f"{tag}: the old game played and saved with its own version", Path(path).exists() and not old_errs,
                    old_errs[:200] or before[:200])
                copy = Path(path).with_name(Path(path).stem + "-copy.zip")
                shutil.copy(path, copy)
                f = Factorio.start(save=copy, timeout=300)
                after = f.lua(SNAP, mod=True)
                b, a = pairs_of(before), pairs_of(after)
                lost = [k for k, v in b.items() if k != "radio" and a.get(k) != v]
                errs = clean(f.errors())
                row(f"{tag}: loads with this version, no errors, the ruins keep their state", not errs and not lost,
                    errs[:300] or (("changed: " + ", ".join(f"{k} {b[k]}>{a.get(k)}" for k in lost)) if lost else after[:200]))
                f.run_ticks(10 * MINUTE, speed=1000, timeout=600)
                errs = clean(f.errors())
                row(f"{tag}: 10 min later, still no errors", not errs, errs[:300] or f.lua(SNAP, mod=True)[:200])
                out = f.lua(PINS, mod=True)
                row(f"{tag}: the Company plates' pins and map labels, one per site (none per plate left)", "ok=true" in out, out)
                if kind == "debug" and ver in OLD_EXTRA:
                    out = f.lua(OFFICE, mod=True)
                    row(f"{tag}: the pad stirring from the old game gets its drawing office and the Company's rocket fuel patent,"
                        " and the gap's text names the patent", "pad=stirring office=true patent=true names=patent" in out, out)
                if kind == "debug":
                    for w in NEW_WAKE:
                        f.command(f"/toc-wake {w}")
                    f.command("/toc-feed act4")
                    f.command("/toc-decide villages")
                    f.command("/toc-wake launchpad")
                    f.command("/toc-wake upcast")
                    f.run_ticks(5 * MINUTE, speed=1000, timeout=600)
                    out = f.lua(AFTER, mod=True)
                    errs = clean(f.errors())
                    row(f"{tag}: play goes on to the end of the arc (act IV's furnace, the decision, the pad, Upcast)",
                        not errs and ("furnace=awake launchpad=awake upcast=awake ending="
                                      + ("finish" if ver in OLD_EXTRA else "villages") + " epilogue=true") in out, errs[:300] or out)
                else:
                    t1 = f.tick()
                    f.run_ticks(20 * MINUTE, speed=1000, timeout=600)
                    errs = clean(f.errors())
                    row(f"{tag}: 20 more minutes of the real game", not errs and f.tick() >= t1 + 20 * MINUTE,
                        errs[:300] or f.lua(SNAP, mod=True)[:200])
                f.stop()
                f = None
    except (FactorioError, subprocess.CalledProcessError) as e:
        row("run", False, str(e)[:400])
    finally:
        if f:
            f.stop()
        use_mods(new_mod, new_test)

    w = max(len(r[0]) for r in rows)
    print(f"\nSave migration ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
