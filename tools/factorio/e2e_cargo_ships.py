"""Cargo Ships' water_transport: locked in our scenario until act III, as Cargo Ships has it elsewhere.

0.14.7 to 0.15.2 turned water_transport off in data-final-fixes.lua, so in every game with Cargo
Ships, Freeplay too (review of v0.15.2). Since 0.15.3 only our scenario locks it, at runtime
(lib.sea_tech), and a game elsewhere that one of those versions left it off in gets it back once.
The real Cargo Ships is not in the repo: a test-only stub (tools/factorio/test-mod/cargo-ships-stub,
linked as mods/cargo-ships) has the one technology by its name. This checks, on private headless
servers:

1. Freeplay with Cargo Ships: water_transport is on and can be researched;
2. our scenario (the player's one): locked from the start, shown locked;
3. act-1-debug: locked until act III opens (/toc-wake all, maestro), on after;
4. saves from 0.15.2 (commit 52ebca4): a Freeplay game where it was off gets it back on loading
   with this version, and a game of our scenario keeps it locked before act III.

    python3 -m tools.factorio.e2e_cargo_ships           # its own data folder under $TOC_FACTORIO_DATA
"""
import os
import sys
import time

from . import server
from .e2e_migrate import extract, use_mods
from .server import Factorio, FactorioError

STUB = server.REPO / "tools" / "factorio" / "test-mod" / "cargo-ships-stub"
EXTRA = [("cargo-ships", STUB)]
OLD_REF = "52ebca4"  # 0.15.2, the last version that turned it off in the data stage
WAKE = ["/toc-wake all", "/toc-wake maestro"]

STATE = """
local t = game.forces.player.technologies['water_transport']
local p = prototypes.technology['water_transport']
rcon.print(t and ('enabled=' .. tostring(t.enabled) .. ' shown_locked=' .. tostring(t.visible_when_disabled)
  .. ' researched=' .. tostring(t.researched) .. ' proto_enabled=' .. tostring(p.enabled)
  .. ' mods=' .. tostring(script.active_mods['cargo-ships']) .. '/' .. tostring(script.active_mods['the-old-company'])
  .. ' level=' .. tostring(script.level.mod_name) .. '/' .. script.level.level_name) or 'no tech')
"""
RESEARCH = """
local f = game.forces.player
f.cancel_current_research()
local ok = f.add_research('water_transport')
rcon.print('queued=' .. tostring(ok) .. ' current=' .. tostring(f.current_research and f.current_research.name))
f.cancel_current_research()
"""
OPENED = "rcon.print('opened=' .. tostring(storage.act3 ~= nil and storage.act3.opened ~= nil))"


def main(argv):
    base = server.data_dir()
    os.environ["TOC_FACTORIO_DATA"] = str(base / "cargo-ships")
    work = base / "cargo-ships-src"
    new_mod, new_test = server.MOD_DIR, server.TEST_MOD_DIR
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    def errs(f):
        return "\n".join(l for l in f.errors().splitlines() if "[toc signals]" not in l).strip()

    t0 = time.time()
    f = None
    try:
        # 1. Freeplay
        f = Factorio.start("base/freeplay", extra_mods=EXTRA)
        f.run_ticks(120)
        st = f.lua(STATE)
        row("freeplay: water_transport on, as Cargo Ships has it", "enabled=true" in st and "proto_enabled=true" in st
            and "level=base/freeplay" in st, st)
        rs = f.lua(RESEARCH)
        row("freeplay: it can be researched", "queued=true" in rs and "current=water_transport" in rs, rs)
        e = errs(f)
        row("freeplay: no Lua errors", not e, e[:300] or "none")
        f.stop()
        f = None

        # 2. our scenario
        f = Factorio.start("act1", extra_mods=EXTRA)
        f.run_ticks(120)
        st = f.lua(STATE)
        row("our scenario: locked from the start, shown locked", "enabled=false" in st and "shown_locked=true" in st
            and "level=the-old-company/the-old-company" in st, st)
        rs = f.lua(RESEARCH)
        row("our scenario: it cannot be researched", "queued=false" in rs, rs)
        f.stop()
        f = None

        # 3. act-1-debug: until act III opens
        f = Factorio.start("debug", extra_mods=EXTRA)
        f.run_ticks(120)
        before = f.lua(STATE)
        for c in WAKE:
            f.command(c)
        f.run_ticks(600, speed=1000)
        opened, after = f.lua(OPENED, mod=True), f.lua(STATE)
        row("debug: locked before act III", "enabled=false" in before, before)
        row("debug: on once act III opens", "opened=true" in opened and "enabled=true" in after, opened + "; " + after)
        e = errs(f)
        row("debug: no Lua errors", not e, e[:300] or "none")
        f.stop()
        f = None

        # 4. saves from 0.15.2
        old_mod, old_test = extract(OLD_REF, work / "0.15.2")
        use_mods(old_mod, old_test)
        saves = {}
        for kind, scen in [("freeplay", "base/freeplay"), ("scenario", "act1")]:
            f = Factorio.start(scen, extra_mods=EXTRA)
            f.run_ticks(120)
            saves[kind] = (f.save(f"cargo-ships-0_15_2-{kind}")[0], f.lua(STATE))
            time.sleep(2)
            f.stop()
            f = None
        use_mods(new_mod, new_test)
        path, old_st = saves["freeplay"]
        f = Factorio.start(save=path, extra_mods=EXTRA)
        f.run_ticks(60)
        st = f.lua(STATE)
        row("0.15.2 Freeplay save: it was off (the bug)", "enabled=false" in old_st and "/0.15.2 " in old_st, old_st)
        row("0.15.2 Freeplay save loaded: back on, researchable",
            "enabled=true" in st and "/0.15.3 " in st and "queued=true" in f.lua(RESEARCH), st)
        f.stop()
        f = None
        path, old_st = saves["scenario"]
        f = Factorio.start(save=path, extra_mods=EXTRA)
        f.run_ticks(60)
        st = f.lua(STATE)
        row("0.15.2 save of our scenario loaded: still locked before act III",
            "enabled=false" in st and "/0.15.3 " in st and "level=the-old-company/the-old-company" in st,
            f"before {old_st}; after {st}")
        e = errs(f)
        row("old saves: no Lua errors", not e, e[:300] or "none")
    except FactorioError as ex:
        row("run", False, str(ex)[:500])
    finally:
        if f:
            f.stop()
        use_mods(new_mod, new_test)

    w = max(len(r[0]) for r in rows)
    print(f"\nCargo Ships' water_transport ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
