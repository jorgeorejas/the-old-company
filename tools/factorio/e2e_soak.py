"""Soak test: a long game, a save and a reload, and how fast the mod runs.

1. The real scenario (The Old Company) runs an hour of game time untouched: no Lua errors,
   and the game keeps up (updates per second, measured at full speed).
2. act-1-debug: every ruin woken (/toc-wake all) and both villages fed (/toc-feed), so all of
   act I and act II is ticking at once; since 0.11.0 also act III's entry (open, Halfway Loop
   awake, the coast's villages and their habits), since 0.11.1 the Ebbwater Wells and Saint
   Orrin quay awake (the tanker, the gas burnt), since 0.11.2 the ore staithe awake (its tide,
   clock and colliers), Number One's gate open and the Thornfell causeway rebuilt, since 0.12.0
   Number One's blast furnace awake and its bunkers and gas tank full (/toc-feed act4), the
   Number One causeway rebuilt, since 0.13.0 the decision, the old launch pad and Upcast Station
   awake; 30 more minutes, then UPS again (2,000 or more since 0.14.0).
3. Save, stop, load the save, 10 more minutes: ruin states, radio and villages survive,
   and still no errors (catches state kept outside `storage`).

    python -m tools.factorio.e2e_soak
"""
import re
import sys
import time

from .server import Factorio, FactorioError

MINUTE = 3600
# 0.14.0 (slice 15): the whole arc awake (acts I to IV, the decision, the old launch pad and
# Upcast Station) must keep 2,000 UPS on the test machine, measured at full speed with nothing
# else running; the untouched real scenario too. It was 120 (twice real time) until 0.13.1, when
# everything awake ran at about 2,600.
MIN_UPS = 2000

SNAP = """
local t = {}
for _, id in ipairs({'washery', 'pumphouse', 'limekilns', 'incline', 'maestro'}) do
  local R = storage.ruins[id] t[#t + 1] = id .. '=' .. (R and R.state or 'nil')
end
local n = 0 for _ in pairs(storage.radio.sent) do n = n + 1 end
t[#t + 1] = 'radio=' .. n
local a = storage.act2
if a and a.village then t[#t + 1] = 'grindle=' .. a.village.stage end
if a then t[#t + 1] = 'trust=' .. math.floor(a.trust or 0) end
local a3 = storage.act3
t[#t + 1] = 'act3=' .. tostring(a3 and a3.opened ~= nil)
local hl = storage.sig and storage.sig.ruins and storage.sig.ruins['halfway-loop']
t[#t + 1] = 'halfway=' .. (hl and hl.state or 'nil')
t[#t + 1] = 'live=' .. tostring(storage.radio.live == true)
-- 0.11.1: the oil of the coast
local w, q = storage.ruins['ebbwater-wells'], storage.ruins['orrin-quay']
t[#t + 1] = 'wells=' .. (w and w.state or 'nil') .. ' quay=' .. (q and q.state or 'nil')
-- 0.11.2: the act III close
local st = storage.ruins['staithe']
local cw = storage.act2 and storage.act2.works and storage.act2.works['thornfell-causeway']
t[#t + 1] = 'staithe=' .. (st and st.state or 'nil') .. ' gate=' .. tostring(storage.act4 and storage.act4.gate_open ~= nil and storage.act4.gate_open ~= false)
  .. ' causeway=' .. (cw and cw.state or 'nil')
-- 0.12.0: Number One's furnace
local fu = storage.ruins['furnace']
local nc = storage.act2 and storage.act2.works and storage.act2.works['number-one-causeway']
t[#t + 1] = 'furnace=' .. (fu and fu.state or 'nil') .. ' nocauseway=' .. (nc and nc.state or 'nil')
-- 0.13.0: the old launch pad and Upcast Station (with Space Age)
local lp, up = storage.ruins['launchpad'], storage.ruins['upcast']
t[#t + 1] = 'launchpad=' .. (lp and lp.state or 'nil') .. ' upcast=' .. (up and up.state or 'nil')
rcon.print(table.concat(t, ' '))
"""


def grindle(snap):
    m = re.search(r"grindle=(\d+)", snap)
    return int(m.group(1)) if m else 0


def ups(f, ticks):
    t = time.time()
    f.run_ticks(ticks, speed=1000, timeout=ticks / 30 + 60)
    return ticks / (time.time() - t)


def main(argv):
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = None
    try:
        f = Factorio.start("act1")
        u = ups(f, 60 * MINUTE)
        errs = f.errors()
        row("real scenario: 1 h of game", not errs.strip(), errs.strip()[:300] or "no Lua errors")
        row("real scenario: speed", u >= MIN_UPS, f"{u:.0f} UPS")
        f.stop()

        f = Factorio.start("debug")
        f.command("/toc-wake all")
        f.command("/toc-wake maestro")
        f.command("/toc-wake halfway")
        f.command("/toc-wake wells")
        f.command("/toc-wake quay")
        f.command("/toc-wake staithe")
        f.command("/toc-wake causeway")
        f.command("/toc-wake furnace")
        f.command("/toc-wake nocauseway")
        # 0.13.0: the decision taken, the old launch pad and Upcast Station awake. "Give it to the
        # villages", so the villages still grow (with "Finish the work" they stay at their stage)
        f.command("/toc-decide villages")
        f.command("/toc-wake launchpad")
        f.command("/toc-wake upcast")
        f.run_ticks(5 * MINUTE)
        f.command("/toc-feed 2000")
        f.command("/toc-feed act4")
        u = ups(f, 30 * MINUTE)
        before = f.lua(SNAP, mod=True)
        errs = f.errors()
        row("acts I-III, the act IV furnace, the old launch pad and Upcast awake: 30 min", not errs.strip() and "maestro=awake" in before and grindle(before) >= 2
            and "act3=true" in before and "halfway=awake" in before and "wells=awake quay=awake" in before
            and "staithe=awake gate=true causeway=done" in before and "furnace=awake nocauseway=done" in before
            and "launchpad=awake upcast=awake" in before,
            (errs.strip()[:300] or before))
        row("all awake: speed", u >= MIN_UPS, f"{u:.0f} UPS")
        path, _ = f.save("soak")
        time.sleep(3)
        f.stop()

        f = Factorio.start(save=path)
        after_load = f.lua(SNAP, mod=True)
        row("reload keeps the state", after_load == before, f"before: {before} | after: {after_load}")
        f.run_ticks(10 * MINUTE, speed=1000)
        later = f.lua(SNAP, mod=True)
        errs = f.errors()
        row("10 min after reload", not errs.strip(), errs.strip()[:300] or later)
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if f:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nSoak ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
