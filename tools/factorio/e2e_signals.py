"""End-to-end check of the four signal ruins on a private headless server.

It starts the "signal-ruins" scenario of the test-only mod (tools/factorio/test-mod) and checks, for every ruin:

1. it was built with no errors (rails, Company signals); for Tallyman's Crossing (the Valley
   spec, with `dry` corridors), a signal outside its corridors takes no lever;
2. with the Company's signals, a test run FAILS (and says why: collision, a
   train kept waiting too long, or a jam);
3. after the solution (remote.call("toc_signals", "solve", id): what a player
   would do) the ruin WAKES within five game minutes.

Finally, no Lua error in the logs.

A headless server has no player, and test runs only start with a player near a
ruin, so the test turns on the yard's test-only override
(remote.call("toc_signals", "always_run", true)).

    python -m tools.factorio.e2e_signals            # starts and stops its own server
    python -m tools.factorio.e2e_signals --keep     # leave the server running afterwards
    python -m tools.factorio.e2e_signals hollow-cross halfway-loop   # only those ruins
    python -m tools.factorio.e2e_signals --vanilla  # without Space Age (no elevated rails):
                                                    # Hollow Cross builds its ground layout

With Space Age (the default) Hollow Cross must build its bridge ("elevated" layout); without it,
its ground layout. Either way no "could not place" in the log.
"""
import json
import sys
import time

from .server import MOD_NAME, SCENARIOS, TEST_MOD_NAME, Factorio, FactorioError

SCENARIO = SCENARIOS["signals"]
MINUTE = 3600
FAIL_LIMIT = 5 * MINUTE   # the Company version must fail within this
WAKE_LIMIT = 5 * MINUTE   # the solved version must wake within this
STEP = 300


def status(f):
    return {r["id"]: r for r in json.loads(f.lua(
        "rcon.print(helpers.table_to_json(remote.call('toc_signals', 'status')))"))}


def describe_fail(r):
    at = r.get("last_fail_at")
    where = f" at {at['x']},{at['y']}" if at else ""
    return f"{r.get('last_fail')}{where}, {r.get('last_fail_run_s')} s into run {r.get('runs')}"


def main(argv):
    keep = "--keep" in argv
    vanilla = "--vanilla" in argv
    only = [a for a in argv if not a.startswith("--")]
    f = Factorio.running()
    if f:
        f.stop()
    t0 = time.time()
    f = Factorio.start(SCENARIO, mods_on=["base", MOD_NAME, TEST_MOD_NAME] if vanilla else None)
    rows = []

    def row(name, ok, detail):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    try:
        f.lua("remote.call('toc_signals', 'always_run', true)")
        st = status(f)
        ids = [i for i in st if not only or i in only]
        row("ruins placed", len(st) == 4, ", ".join(st))
        if "hollow-cross" in st:
            want = "ground" if vanilla else "elevated"
            row(f"hollow-cross: {want} layout", st["hollow-cross"].get("layout") == want,
                f"layout {st['hollow-cross'].get('layout')}, {'without' if vanilla else 'with'} Space Age")
        for rid in ids:
            r = st[rid]
            row(f"{rid}: built", r["build_errors"] == 0 and r["signals"] <= r["levers"],
                f"build errors: {r['build_errors']}, Company signals {r['signals']} on {r['levers']} levers")

        # -- 0.9.10: with `dry` corridors (Tallyman's, the Valley spec), only signals inside
        # them take a lever: one the player puts in the ruin's box beside the track does not
        if "tallymans-crossing" in ids:
            got = f.lua(
                "local E = package.loaded['__the-old-company__/scripts/signals/engine.lua'] "
                "local R = storage.sig.ruins['tallymans-crossing'] local s = game.surfaces[R.surface] "
                "local before = E.count_signals(R) "
                "local e = s.create_entity{name = 'rail-signal', position = {R.ox - 39.5, R.oy + 40.5}, force = 'player', raise_built = true} "
                "local after = E.count_signals(R) local kept = e and e.valid if kept then e.destroy() end "
                "rcon.print('corridors=' .. #(R.dry or {}) .. ' levers before=' .. before .. ' after=' .. after .. ' kept=' .. tostring(kept))",
                mod=True)
            row("tallymans-crossing: a signal outside the corridors takes no lever",
                "corridors=2" in got and "before=3" in got and "after=3" in got and "kept=true" in got, got)

        # -- the Company's signals: every ruin must fail ------------------
        used, pending = 0, set(ids)
        first_fail = {}
        while pending and used < FAIL_LIMIT:
            f.run_ticks(STEP)
            used += STEP
            st = status(f)
            for rid in list(pending):
                r = st[rid]
                if r["state"] == "awake":
                    first_fail[rid] = None
                    pending.discard(rid)
                elif r["fails"] > 0:
                    first_fail[rid] = (r, used)
                    pending.discard(rid)
        for rid in ids:
            got = first_fail.get(rid)
            if got is None and rid in first_fail:
                row(f"{rid}: Company signals fail", False, "it WOKE with the Company's signals")
            elif got is None:
                r = st[rid]
                row(f"{rid}: Company signals fail", False,
                    f"no failure in {FAIL_LIMIT // 60} s (runs {r['runs']}, run at {r.get('run_s')} s, "
                    f"{r['done']}/{r['total']} trains done)")
            else:
                r, t = got
                row(f"{rid}: Company signals fail", True, f"{describe_fail(r)} (found after {t // 60} s)")

        # -- the signal box tells the failed test in player words (0.9.8) ---
        for rid in ids:
            if not first_fail.get(rid):
                continue
            got = f.lua(
                f"local R = storage.sig.ruins['{rid}'] local l = R.box and R.box.valid and R.box.custom_status "
                "and R.box.custom_status.label local keys = {} "
                "local function walk(t) if type(t) ~= 'table' then return end "
                "if type(t[1]) == 'string' and t[1] ~= '' then keys[#keys + 1] = t[1] end "
                "for k = 2, #t do walk(t[k]) end end walk(l) rcon.print(table.concat(keys, ' '))", mod=True)
            keys = got.split()
            ok = ("toc-sig.report" in keys and "toc-sig.hover-levers" in keys
                  and any(k.startswith("toc-sig-place.") for k in keys)
                  and ("toc-sig.train" in keys or "toc-sig.a-train" in keys)
                  # 0.9.10: Tallyman's box also says which signals it admits
                  and (rid != "tallymans-crossing" or "toc-sig.hover-admits" in keys))
            row(f"{rid}: signal box says what went wrong", ok, " ".join(k for k in keys if k.startswith("toc-sig")))

        # -- 0.11.3: Halfway Loop with every lever signal taken away (round 9 did that, and the end
        # signals ran the line one train at a time): the test must fail, "no two trains passed"
        if "halfway-loop" in ids:
            E = "local E = package.loaded['__the-old-company__/scripts/signals/engine.lua'] local R = storage.sig.ruins['halfway-loop'] "
            got = f.lua(E + "storage.toc_e2e_kept = {} for _, e in ipairs(E.lever_signals(R)) do "
                        "storage.toc_e2e_kept[#storage.toc_e2e_kept + 1] = {name = e.name, position = e.position, direction = e.direction} e.destroy{raise_destroy = true} end "
                        "rcon.print(#storage.toc_e2e_kept .. ' ' .. R.fails)", mod=True).split()
            taken, fails0 = int(got[0]), int(got[1])
            used, r = 0, None
            while used < FAIL_LIMIT:
                f.run_ticks(STEP)
                used += STEP
                r = status(f)["halfway-loop"]
                if r["fails"] > fails0 or r["state"] == "awake":
                    break
            row("halfway-loop: with no signals in the middle (one train at a time) the test fails: no two trains passed",
                r is not None and r["state"] != "awake" and r["fails"] > fails0 and r.get("last_fail") == "alone",
                f"took {taken} signals away; state={r and r['state']} fails={r and r['fails']} last={r and r.get('last_fail')} after {used // 60} s")
            # put the Company's signals back, for the solution below
            f.lua(E + "local s = game.surfaces[R.surface] for _, k in ipairs(storage.toc_e2e_kept or {}) do "
                  "s.create_entity{name = k.name, position = k.position, direction = k.direction, force = 'player', raise_built = true} end "
                  "storage.toc_e2e_kept = nil rcon.print('ok')", mod=True)

        # -- the solution: every ruin must wake ---------------------------
        solved = {}
        for rid in ids:
            solved[rid] = f.lua(f"rcon.print(tostring(remote.call('toc_signals', 'solve', '{rid}')))") == "true"
        st = status(f)
        for rid in ids:
            r = st[rid]
            row(f"{rid}: solution fits the levers", solved[rid] and r["signals"] <= r["levers"],
                f"{r['signals']} signals on {r['levers']} levers" + ("" if solved[rid] else "; a solution signal did not attach"))
        start = {rid: f.tick() for rid in ids}
        used, pending, woke = 0, set(ids), {}
        fails_before = {rid: status(f)[rid]["fails"] for rid in ids}
        while pending and used < WAKE_LIMIT:
            f.run_ticks(STEP)
            used += STEP
            st = status(f)
            for rid in list(pending):
                if st[rid]["state"] == "awake":
                    woke[rid] = st[rid]["awake_tick"] - start[rid]
                    pending.discard(rid)
        for rid in ids:
            r = st[rid]
            extra = r["fails"] - fails_before[rid]
            if rid in woke:
                note = f"woke {woke[rid] // 60} s after the fix" + (f", after {extra} failed run(s)" if extra else ", first run clean")
                if extra:
                    note += f"; last fail {describe_fail(r)}"
                row(f"{rid}: solution wakes", solved[rid], note + ("" if solved[rid] else "; a solution signal did not attach"))
            else:
                detail = f"still {r['state']} after {WAKE_LIMIT // 60} s, {extra} failed run(s)"
                if extra:
                    detail += f"; last fail {describe_fail(r)}"
                row(f"{rid}: solution wakes", False, detail)

        # the engine's own "[toc signals]" log lines (a failed run, a piece that
        # could not be placed) are reported above, not Lua errors
        errs = "\n".join(l for l in f.errors().splitlines() if "[toc signals]" not in l)
        row("no Lua errors", not errs.strip(), errs.strip()[:400] or "none in the logs")
        unplaced = f.tail(100000, grep="could not place")
        row("no piece the ruins could not place", not unplaced.strip(), unplaced.strip()[:400] or "none in the log")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nSignal ruins end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
