"""Chapter starts for blind play: a game that begins where an act begins, with the earlier acts
done honestly by script.

    python3 -m tools.factorio.play new GAME --chapter act3     # what a tester types
    python3 -m tools.factorio.chapter act3 [--rebuild]         # build (or rebuild) the save only

Factorio cannot save during a test, so a chapter is built once in a private headless server
(its own folder under the test data, so it never meets another test's server) and saved there;
every blind-play turn then loads that save (`--test-save`) and replays only the turns played
since. The save is kept in <test data>/chapters/, named by a hash of the mod, the test mod and
this file: a change to any of them builds it again (a few minutes), otherwise it is reused.

What "act3" stands for (docs/herramientas.md): acts I and II done the way a player does them,
by acting on the world (what e2e_act1 and e2e_act2 do), not by setting the ruins' states:

- Act I: the washery built and fuelled, the pump at the Pumphouse and washed coal in its bunker,
  burner drills on the limestone by the quarry belt, the incline's top tub loaded three times.
- Act II: Grindle Row and Low Kessick fed through their goods sheds (coal, then bricks) until
  both are at stage 3, bread and tins in Grindle Row's shed, round 7's loop of track by Grindle
  Row with a train that loads at "Doran pickup" and is unloaded at "Grindle Row Halt" (the rail
  goal), Hollow Cross and Tallyman's Crossing solved with their signals (the engine's own
  solution), the Emsbach bridge asked for on its board with the villages' Trust, the Maestro Pit's
  cage wired to its winder and its three shifts sent.
- The shortcuts, said here so nobody mistakes them for play: the ruins are marked as found (a
  player walked past them; a headless server has nobody to walk), vanilla research a player has
  at act III is granted, the goods sent to villages and ruins are put in their chests (a player
  made them), and a working base by the capsule is placed (since v0.11.3: round 9 started act III
  with labs that ran dry in minutes and a boiler with 50 coal, and the blind run tested an empty
  base, not the act). A player arriving at act III has automated red and green science and some
  ore coming in, so the base has: two steam plants on the nearest shore (three engines), each
  boiler fed by a burner inserter from a chest of 1,600 coal; a science block of two lines,
  chest > red science assembler > lab < green science assembler < chest, the chests stocked with
  600 copper plates and gears and 600 inserters and transport belts each (they stand in for the
  player's belts from the smelters: the shortcut), on medium poles; and a row of four electric
  drills on the iron field and four on the copper field nearest the capsule, each into a chest,
  on a pole line from the plant.
  The player's character stands by the Maestro Pit with a believable inventory, and takes over
  when the blind player joins (the mod, blind-play only: storage.chapter).
- Act III is open at the start: the Maestro waking rebuilt the estuary viaduct, and the goals
  window is on act III's chapter with "Cross to Saltmouth" current.

What "act4" adds (v0.12.0), act III done the same way on top of "act3":

- Halfway Loop's signals put right (the engine's own solution); a pumpjack on the Ebbwater
  Wells' footing and light oil cracking on Saint Orrin quay's, each on a solar field of the
  player's (its own power, as the ruins ask); the ore staithe's tide gauge wired to its tipple with
  the last Company pole taken down, its bunkers kept full of ore until three colliers sail full.
  The staithe's waking opens Number One's gate.
- More shortcuts, as above: Saltmouth and Saint Orrin's yard marked as visited (a player walked
  and drove there), the research of a player at act IV granted (oil, plastics, blue science, the
  fluid wagon the quay gives back), and next to the capsule base (which already makes red and
  green science, since v0.11.3) two assemblers making blue science with their inputs stocked, the
  labs stocked with blue packs as well.
- The player's character stands outside Number One's gate with a bigger builder's inventory; the
  goals window is on act IV's chapter with "Go into Number One Works" current.

What "act4-control" adds (v0.12.2), for the decision at the furnace control (slice 12):

- On top of "act4": a player walked in through the gate (m36) and opened the furnace ledger (the
  patent, m37, question 4 left unanswered). The furnace is then lit by the debug wake
  (`furnace.force_wake`: the four stations and the board's lamps lit, as if its line had run a
  minute with the slag mill in the gap). This is the shortcut, said here: the line itself is
  e2e_act4's and e2e_playthrough's, and hours of trains for a blind player.
- The player's character stands at the furnace offices' door, some 85 tiles from the furnace
  control, with act IV's pockets; the goals window is on "Decide at the furnace control".

What "act4-pad" adds (v0.13.0), for the old launch pad and the step up to Upcast (slice 13):

- On top of "act4-control": the decision taken, "Finish the work", by the debug decision
  (`decision.force`; the window and its buttons are e2e_act4's), so the epilogue starts: E1, the
  pad stirring, Upcast Station in orbit. Rocket fuel's prerequisites are researched (a player who
  has run oil and blue science through act IV has them), Rocket fuel itself is not. Since 0.14.3
  the decision opens the pad's drawing office with the Company's rocket fuel patent (red and green
  packs, no power): the goal says so.
- The player's character stands by the furnace control, with act IV's pockets and the chemical
  plants a player running oil carries; the goals window is on "Go to the old launch pad".

What "epilogue" adds (v0.13.1), for the endings in orbit, the flight and the victory (slice 14):

- On top of "act4-pad" ("Finish the work"): Rocket fuel researched, the pad woken by the debug
  wake, a chemical plant on thruster oxidiser in Upcast's gap (as the player who woke it left it)
  and Upcast woken by the debug wake, the rocket ready. E7 has played and the Company's drawing is marked out on the wing tips.
- The player's character stands by the silo with act IV's pockets and what the drawing takes (170
  foundation, 12 solar panels, 4 gun turrets) plus magazines for the rock-breakers: get in the
  rocket, put the pieces into the hub, set a schedule to Nauvis.
"""
import hashlib
import json
import os
import shutil
import sys
import time
from pathlib import Path

from .server import MOD_DIR, TEST_MOD_DIR, Factorio, FactorioError, data_dir

HERE = Path(__file__).resolve()
SCENARIO = "the-old-company-tests/blind-play"
CHAPTERS = ("act3", "act4", "act4-control", "act4-pad", "epilogue")
MINUTE = 3600

V = "local V = package.loaded['__the-old-company__/scripts/act2/village.lua'] "
W = "local W = package.loaded['__the-old-company__/scripts/act2/works.lua'] "
ENGINE = "local E = package.loaded['__the-old-company__/scripts/signals/engine.lua'] "

# Vanilla research a player has at the start of act III (beyond what the ruins gave back).
RESEARCH = ["automation", "logistics", "electronics", "logistic-science-pack", "steel-processing",
            "fast-inserter", "engine", "fluid-handling", "automation-2", "logistics-2", "lamp",
            "automated-rail-transportation", "rail-signals", "electric-energy-distribution-1",
            "advanced-material-processing", "stone-wall", "toolbelt", "electric-mining-drill"]

# What the player carries at act III: a builder's pockets, not a kit.
INVENTORY = {
    "iron-plate": 400, "copper-plate": 200, "steel-plate": 100, "stone-brick": 200, "coal": 200,
    "iron-gear-wheel": 100, "electronic-circuit": 150, "copper-cable": 100, "pipe": 100,
    "pipe-to-ground": 20, "transport-belt": 200, "underground-belt": 20, "splitter": 10,
    "inserter": 40, "fast-inserter": 20, "long-handed-inserter": 20, "burner-inserter": 10,
    "small-electric-pole": 50, "medium-electric-pole": 30, "iron-chest": 20, "wooden-chest": 20,
    "stone-furnace": 20, "electric-mining-drill": 12, "assembling-machine-2": 6, "lab": 2,
    "offshore-pump": 1, "boiler": 2, "steam-engine": 4, "rail": 200, "train-stop": 4,
    "rail-signal": 20, "rail-chain-signal": 10, "locomotive": 1, "cargo-wagon": 2,
    "constant-combinator": 4, "decider-combinator": 4, "arithmetic-combinator": 4, "small-lamp": 10,
    "automation-science-pack": 100, "logistic-science-pack": 100, "repair-pack": 20,
}


def _hash():
    h = hashlib.sha1()
    for root in (MOD_DIR, TEST_MOD_DIR):
        for p in sorted(root.rglob("*")):
            if p.is_file() and p.suffix in (".lua", ".cfg", ".json"):
                h.update(str(p.relative_to(root)).encode())
                h.update(p.read_bytes())
    for p in (HERE, HERE.parent / "e2e_act1.py", HERE.parent / "e2e_act2.py", HERE.parent / "e2e_act3.py"):
        h.update(p.read_bytes())
    return h.hexdigest()[:12]


def cache_dir():
    return data_dir() / "chapters"


def cached(name):
    """The chapter's save and its facts ({"tick": ...}), built if missing or out of date."""
    if name not in CHAPTERS:
        raise SystemExit(f"no chapter called {name}; there is: {', '.join(CHAPTERS)}")
    key = f"{name}-{_hash()}"
    save, meta = cache_dir() / f"{key}.zip", cache_dir() / f"{key}.json"
    if save.exists() and meta.exists():
        return save, json.loads(meta.read_text())
    return build(name, save, meta)


class _Log:
    def __init__(self, path):
        self.path = path
        self.t0 = time.time()
        path.write_text("")

    def __call__(self, what, detail=""):
        line = f"[{time.time() - self.t0:6.0f} s] {what}" + (f": {detail}" if detail else "")
        with open(self.path, "a") as f:
            f.write(line + "\n")
        print(line, file=sys.stderr, flush=True)


def _late(name):
    """Act IV and after (the epilogue is built on top of act III and act IV too)."""
    return name.startswith("act4") or name == "epilogue"


def build(name, save, meta):
    cache_dir().mkdir(parents=True, exist_ok=True)
    log = _Log(cache_dir() / f"{name}-build.log")
    log(f"building chapter {name} (a few minutes; kept in {cache_dir()})")
    # its own server folder, so it never meets another test's server
    old = os.environ.get("TOC_FACTORIO_DATA")
    os.environ["TOC_FACTORIO_DATA"] = str(cache_dir() / "server")
    f = None
    try:
        running = Factorio.running()
        if running:
            running.stop()
        f = Factorio.start(SCENARIO)
        act1(f, log)
        act2(f, log)
        if _late(name):
            act3(f, log)
        if name in ("act4-control", "act4-pad", "epilogue"):
            act4_control(f, log)
        if name in ("act4-pad", "epilogue"):
            act4_pad(f, log)
        if name == "epilogue":
            epilogue(f, log)
        finish(f, log, name)
        f.lua("game.tick_paused = false game.speed = 1")
        path, _ = f.save(f"chapter-{name}")
        tick = int(f.lua("rcon.print(game.tick)"))
        for _ in range(60):
            if Path(path).exists() and Path(path).stat().st_size > 0:
                break
            time.sleep(0.5)
        time.sleep(2)
        errs = "\n".join(l for l in f.errors().splitlines() if "[toc signals]" not in l)
        if errs.strip():
            log("Lua errors while building", errs[:600])
    finally:
        if f:
            f.stop()
        if old is None:
            os.environ.pop("TOC_FACTORIO_DATA", None)
        else:
            os.environ["TOC_FACTORIO_DATA"] = old
    shutil.copyfile(path, save)
    facts = {"chapter": name, "tick": tick, "built": time.strftime("%Y-%m-%d %H:%M")}
    meta.write_text(json.dumps(facts))
    log("chapter saved", f"{save} at tick {tick}")
    return save, facts


def _wait(f, cond_lua, limit, step=600, mod=True):
    used = 0
    while used < limit:
        if f.lua(cond_lua, mod=mod) == "true":
            return True, used
        f.run_ticks(step, timeout=600)
        used += step
    return f.lua(cond_lua, mod=mod) == "true", used


def _state(rid):
    return f"rcon.print(tostring(storage.ruins['{rid}'] and storage.ruins['{rid}'].state == 'awake'))"


def act1(f, log):
    from . import e2e_act1 as A1
    # the crash-site items are not the chapter player's: the stand-in carries its own
    f.lua("pcall(remote.call, 'freeplay', 'set_created_items', {}) pcall(remote.call, 'freeplay', 'set_respawn_items', {})")
    # every ruin found: a player walked past each (a headless server has nobody to walk)
    f.lua("for id, R in pairs(storage.ruins) do R.discovered_tick = R.discovered_tick or game.tick end", mod=True)
    for rid, act in (("washery", A1.act_washery), ("pumphouse", A1.act_pumphouse), ("limekilns", A1.act_limekilns)):
        note = act(f)
        ok, used = _wait(f, _state(rid), 6 * MINUTE)
        log(f"act I: {rid} {'awake' if ok else 'NOT AWAKE'}", f"{note}; {used // 60} s")
        if not ok:
            raise FactorioError(f"chapter: the {rid} did not wake")
    for _ in range(6):
        if f.lua(_state("incline"), mod=True) == "true":
            break
        A1.load_incline(f)
        f.run_ticks(12 * 60)
    ok = f.lua(_state("incline"), mod=True) == "true"
    log(f"act I: incline {'awake' if ok else 'NOT AWAKE'}")
    if not ok:
        raise FactorioError("chapter: the incline did not wake")
    f.run_ticks(MINUTE)


def _feed(f, goods):
    """Fill a village's goods shed: goods = {village id: {item: count}}."""
    parts = []
    for vid, items in goods.items():
        for item, n in items.items():
            parts.append(f"do local v = V.state('{vid}') local i = v.depot.get_inventory(defines.inventory.chest) "
                         f"local need = {n} - i.get_item_count('{item}') if need > 0 then i.insert{{name = '{item}', count = need}} end end")
    f.lua(V + " ".join(parts) + " rcon.print('ok')", mod=True)


def _stages(f):
    return f.lua(V + "rcon.print(V.state('grindle').stage .. ' ' .. V.state('lowkessick').stage)", mod=True)


def act2(f, log):
    from . import e2e_act2 as A2
    # both villages to stage 2 on coal, then to stage 3 on bricks (what a player carries in)
    for want, goods in (("2 2", {"coal": 700}), ("3 3", {"coal": 700, "stone-brick": 700})):
        used = 0
        while _stages(f) != want and used < 60 * MINUTE:
            _feed(f, {"grindle": goods, "lowkessick": goods})
            f.run_ticks(5 * MINUTE, timeout=900)
            used += 5 * MINUTE
        log("act II: villages at stage " + _stages(f), f"{used // MINUTE} min")
    # the patents the villages found, researched (with the packs a player has by then)
    f.lua("""
local t = game.forces.player.technologies
for _, n in pairs({'toc-company-bakery', 'toc-company-cannery'}) do if t[n] then t[n].enabled = true t[n].researched = true end end
rcon.print('ok')""")
    _feed(f, {"grindle": {"coal": 600, "stone-brick": 400, "toc-bread": 60, "toc-tins": 30},
              "lowkessick": {"coal": 600, "stone-brick": 400, "toc-bread": 60, "toc-tins": 30}})
    f.run_ticks(2 * MINUTE)
    # the rail goal: round 7's loop by Grindle Row, its train loads at Doran pickup and is unloaded
    built = f.lua(A2.LOOP, mod=True)
    f.lua("""
local t = storage.toc_test_wagon.train
t.schedule = {current = 1, records = {
  {station = 'Doran pickup', wait_conditions = {{type = 'time', compare_type = 'or', ticks = 120}}},
  {station = 'Grindle Row Halt', wait_conditions = {{type = 'time', compare_type = 'or', ticks = 20 * 60}}}}}
t.manual_mode = false
rcon.print('ok')""", mod=True)
    ok, used = _wait(f, V + "rcon.print(tostring(V.rail_total() >= V.RAIL_GOAL))", 4 * MINUTE, step=300)
    log(f"act II: rail goal {'done' if ok else 'NOT DONE'}", built)
    # the player leaves it standing at the Halt (a loop with nothing to load would only raise alerts)
    f.lua("local w = storage.toc_test_wagon if w and w.valid then w.train.manual_mode = true end "
          "storage.toc_test_wagon = nil rcon.print('ok')", mod=True)
    # Hollow Cross and Tallyman's: the signals put right (the engine's own solution)
    f.lua("storage.sig.always_run = true", mod=True)
    for rid in ("hollow-cross", "tallymans-crossing"):
        placed = f.lua(ENGINE + f"rcon.print(tostring(E.apply_solution('{rid}')))", mod=True)
        ok, used = _wait(f, f"local R = storage.sig.ruins['{rid}'] rcon.print(tostring(R and R.state == 'awake'))",
                         8 * MINUTE)
        log(f"act II: {rid} {'awake' if ok else 'NOT AWAKE'}", f"solution placed={placed}; {used // 60} s")
        if not ok:
            raise FactorioError(f"chapter: {rid} did not wake")
    f.lua("storage.sig.always_run = nil", mod=True)
    # the villages earn the bridge's Trust, kept stocked as a player keeps them
    cost = int(f.lua("rcon.print(package.loaded['__the-old-company__/layout-act2.lua'].south.bridge.cost)", mod=True))
    used = 0
    while int(float(f.lua("rcon.print(storage.act2.trust)", mod=True))) < cost and used < 120 * MINUTE:
        _feed(f, {"grindle": {"coal": 600, "stone-brick": 400, "toc-bread": 100, "toc-tins": 50},
                  "lowkessick": {"coal": 600, "stone-brick": 400, "toc-bread": 100, "toc-tins": 50}})
        f.run_ticks(5 * MINUTE, timeout=900)
        used += 5 * MINUTE
    trust = f.lua("rcon.print(math.floor(storage.act2.trust))", mod=True)
    asked = f.lua(W + "rcon.print(tostring(W.ask('emsbach-bridge')))", mod=True)
    f.run_ticks(65 * 60)
    st = f.lua(W + "rcon.print(W.state('emsbach-bridge').state)", mod=True)
    log(f"act II: Emsbach bridge {st}", f"Trust {trust} of {cost} after {used // MINUTE} more min; asked={asked}")
    # the Maestro Pit: the cage wired to the winder, then each shift's load in the cage
    f.lua("""
local S = storage.ruins.maestro
local red = defines.wire_connector_id.circuit_red
S.cage.get_wire_connector(red, true).connect_to(S.winder.get_wire_connector(red, true), false)
rcon.print('ok')""", mod=True)
    for load in ("{name = 'coal', count = 50}", "{name = 'small-lamp', count = 5}", "{name = 'coal', count = 50}"):
        f.lua(f"""
local S = storage.ruins.maestro
local inv = S.cage.get_inventory(defines.inventory.chest)
inv.clear() inv.insert{load}
rcon.print('ok')""", mod=True)
        f.run_ticks(15 * 60)
    ok = f.lua(_state("maestro"), mod=True) == "true"
    log(f"act II: Maestro {'awake' if ok else 'NOT AWAKE'}")
    if not ok:
        raise FactorioError("chapter: the Maestro Pit did not wake")

# Act IV's research on top of act III's (with every prerequisite)
RESEARCH4 = RESEARCH + ["circuit-network", "oil-gathering", "oil-processing", "advanced-oil-processing", "plastics",
                        "advanced-circuit", "sulfur-processing", "chemical-science-pack", "concrete", "solar-energy",
                        "electric-energy-accumulators", "fluid-wagon", "railway", "electric-energy-distribution-2",
                        "fast-inserter", "logistics-2", "automation-2", "toolbelt"]

INVENTORY4 = dict(INVENTORY, **{
    "steel-plate": 300, "stone-brick": 400, "concrete": 200, "rail": 400, "fluid-wagon": 2, "cargo-wagon": 3,
    "locomotive": 2, "pump": 4, "storage-tank": 4, "pipe": 200, "pipe-to-ground": 40, "plastic-bar": 100,
    "advanced-circuit": 50, "chemical-science-pack": 100, "solar-panel": 10, "accumulator": 5,
    "big-electric-pole": 20,
})

# A solar field of the player's by a footing: blocks of 2 x 2 panels round a medium pole, a pole
# line to the machine. FIELD_AT and TARGET are filled in.
SOLAR_LUA = """
local s = game.surfaces['toc-valley']
local force = game.forces.player
local at, target = FIELD_AT, TARGET
local made = 0
local function put(name, pos)
  if not s.can_place_entity{name = name, position = pos, force = force, build_check_type = defines.build_check_type.manual} then return nil end
  return s.create_entity{name = name, position = pos, force = force, raise_built = true}
end
local poles = {}
-- a block: the pole on tile (cx, cy), the four panels round it, all inside its 7 x 7 supply area
for bx = 0, 2 do for by = 0, 1 do
  local cx, cy = math.floor(at.x) + bx * 8, math.floor(at.y) + by * 8
  local p = put('medium-electric-pole', {cx + 0.5, cy + 0.5})
  if p then
    poles[#poles + 1] = p
    for _, d in pairs({{-1.5, -1.5}, {2.5, -1.5}, {-1.5, 2.5}, {2.5, 2.5}}) do
      if put('solar-panel', {cx + d[1], cy + d[2]}) then made = made + 1 end
    end
  end
end end
-- the pole line to the machine
local from = poles[1] and poles[1].position or at
local n = math.ceil(math.sqrt((target.x - from.x) ^ 2 + (target.y - from.y) ^ 2) / 7)
for i = 1, n do
  local x, y = from.x + (target.x - from.x) * i / n, from.y + (target.y - from.y) * i / n
  local p = put('medium-electric-pole', {x, y}) or put('medium-electric-pole', {x + 1, y}) or put('medium-electric-pole', {x, y + 1})
end
rcon.print(made .. ' panels, ' .. #poles .. ' field poles')
"""


def _solar(f, field, target):
    code = SOLAR_LUA.replace("FIELD_AT", "{x = %s, y = %s}" % field).replace("TARGET", "{x = %s, y = %s}" % target)
    return f.lua(code)


def act3(f, log):
    """Act III the way a player does it (e2e_act3's player actions), on top of acts I and II."""
    from . import e2e_act3 as A3
    techs = ", ".join(f"'{t}'" for t in RESEARCH4)
    f.lua(f"""
local t = game.forces.player.technologies
local function res(tech)
  if not tech or tech.researched then return end
  for _, pre in pairs(tech.prerequisites) do res(pre) end
  tech.researched = true
end
for _, name in pairs({{{techs}}}) do if t[name] and name ~= 'fluid-wagon' then res(t[name]) end end
rcon.print('ok')""")
    # Saltmouth crossed, Saint Orrin's Halt reached by train (a player drove there)
    f.lua("storage.act3.entered = storage.act3.entered or game.tick "
          "storage.act3.first_orrin_train = storage.act3.first_orrin_train or game.tick "
          "for id, R in pairs(storage.ruins) do R.discovered_tick = R.discovered_tick or game.tick end rcon.print('ok')", mod=True)
    # Halfway Loop: its signals put right
    f.lua("storage.sig.always_run = true", mod=True)
    placed = f.lua(A3.MOD + "rcon.print(tostring(E.apply_solution('halfway-loop')))", mod=True)
    ok, used = _wait(f, "rcon.print(tostring(storage.sig.ruins['halfway-loop'].state == 'awake'))", 10 * MINUTE)
    f.lua("storage.sig.always_run = nil", mod=True)
    log(f"act III: Halfway Loop {'awake' if ok else 'NOT AWAKE'}", f"solution placed={placed}; {used // 60} s")
    if not ok:
        raise FactorioError("chapter: Halfway Loop did not wake")
    # the Ebbwater Wells: a pumpjack on the footing, on a solar field of the player's
    g = f.lua(A3.MOD + "rcon.print(L3.wells.gap.x .. ' ' .. L3.wells.gap.y)", mod=True).split()
    gx, gy = float(g[0]), float(g[1])
    pj = f.lua(A3.MOD + f"local pj = s.create_entity{{name = 'pumpjack', position = {{{gx}, {gy}}}, direction = defines.direction.west, "
               "force = 'player', raise_built = true} rcon.print(tostring(pj ~= nil))", mod=True)
    field = _solar(f, (gx + 8, gy - 12), (gx + 2, gy - 2))
    ok, used = _wait(f, _state("ebbwater-wells"), 8 * MINUTE)
    log(f"act III: Ebbwater Wells {'awake' if ok else 'NOT AWAKE'}", f"pumpjack {pj}, solar: {field}; {used // 60} s")
    if not ok:
        raise FactorioError("chapter: the Ebbwater Wells did not wake")
    # Saint Orrin quay: light oil cracking on the footing, on its own solar field
    q = f.lua(A3.MOD + "rcon.print(L3.quay.gap.x .. ' ' .. L3.quay.gap.y)", mod=True).split()
    qx, qy = float(q[0]), float(q[1])
    cp = f.lua(A3.MOD + f"local cp = s.create_entity{{name = 'chemical-plant', position = {{{qx}, {qy}}}, direction = defines.direction.south, "
               "force = 'player', raise_built = true} local ok = cp and pcall(cp.set_recipe, 'light-oil-cracking') rcon.print(tostring(ok))", mod=True)
    field = _solar(f, (qx - 30, qy - 6), (qx - 2, qy))
    ok, used = _wait(f, _state("orrin-quay"), 10 * MINUTE)
    log(f"act III: Saint Orrin quay {'awake' if ok else 'NOT AWAKE'}", f"cracking {cp}, solar: {field}; {used // 60} s")
    if not ok:
        raise FactorioError("chapter: the quay did not wake")
    # the ore staithe: the gauge wired to the tipple, the last Company pole down, the bunkers kept full
    out = f.lua(A3.CLOSE_REWIRE, mod=True)
    used = 0
    while f.lua(_state("staithe"), mod=True) != "true" and used < 30 * MINUTE:
        f.lua(A3.CLOSE_FILL, mod=True)
        f.run_ticks(MINUTE, timeout=600)
        used += MINUTE
    ok = f.lua(_state("staithe"), mod=True) == "true"
    log(f"act III: ore staithe {'awake' if ok else 'NOT AWAKE'}", f"{out}; {used // MINUTE} min on the tide")
    if not ok:
        raise FactorioError("chapter: the ore staithe did not wake")
    gate = f.lua("rcon.print(tostring(storage.act4 and storage.act4.gate_open))", mod=True)
    log("act III: Number One's gate", gate)


# Assemblers by the capsule base making blue science, inputs stocked for a while (the base's own
# science block already makes red and green: BASE_LUA, since v0.11.3)
SCIENCE_LUA = """
local s = game.surfaces['toc-valley']
local force = game.forces.player
local CAP = {x = -880, y = -360}
local out = {}
local stock = {
  ['chemical-science-pack'] = {{'engine-unit', 60}, {'advanced-circuit', 90}, {'sulfur', 30}},
}
local i = 0
for recipe, items in pairs(stock) do
  for k = 1, 2 do
    i = i + 1
    local pos = s.find_non_colliding_position('assembling-machine-2', {CAP.x + i * 5, CAP.y}, 30, 1)
    local am = pos and s.create_entity{name = 'assembling-machine-2', position = pos, force = force, raise_built = true}
    if am then
      am.set_recipe(recipe)
      for _, it in pairs(items) do am.get_inventory(defines.inventory.crafter_input).insert{name = it[1], count = it[2]} end
      local p = s.find_non_colliding_position('medium-electric-pole', {pos.x + 2, pos.y + 2}, 4, 1)
      if p then s.create_entity{name = 'medium-electric-pole', position = p, force = force} end
      out[#out + 1] = recipe
    end
  end
end
for _, lab in pairs(s.find_entities_filtered{name = 'lab', force = force}) do
  local li = lab.get_inventory(defines.inventory.lab_input)
  li.insert{name = 'chemical-science-pack', count = 100}
end
rcon.print(#out .. ' science assemblers')
"""


BASE_LUA = """
local s = game.surfaces['toc-valley']
local force = game.forces.player
local CAP = {x = -880, y = -330}
local D = defines.direction
local made = {}
local function put(name, pos, dir, check)
  local e = s.create_entity{name = name, position = pos, direction = dir or D.north, force = force, raise_built = true}
  if e and check and not check(e) then e.destroy() return nil end
  if e then made[name] = (made[name] or 0) + 1 end
  return e
end
local function fits(name, pos, dir)
  return s.can_place_entity{name = name, position = pos, direction = dir or D.north, force = force, build_check_type = defines.build_check_type.manual}
end
local function near(name, c, r, check)
  for d = 0, r do for dx = -d, d do for dy = -d, d do
    if math.max(math.abs(dx), math.abs(dy)) == d then
      for _, dir in pairs({D.north, D.east, D.south, D.west}) do
        local pos = {c.x + dx, c.y + dy}
        if fits(name, pos, dir) then
          local e = put(name, pos, dir, check)
          if e then return e end
        end
      end
    end
  end end end
end
local function linked(e, other)
  local ok, yes = pcall(function()
    for i = 1, e.fluids_count do
      for _, c in pairs(e.get_fluid_box_pipe_connections(i) or {}) do if c.target == other then return true end end
    end
    return false
  end)
  return ok and yes
end
-- is a spot inside an entity? (drop_target and pickup_target are only set once the game updates)
local function inside(pos, e)
  if not (e and e.valid) then return false end
  local bb = e.bounding_box
  return pos.x >= bb.left_top.x and pos.x <= bb.right_bottom.x and pos.y >= bb.left_top.y and pos.y <= bb.right_bottom.y
end
local function drops(ins, to) return inside(ins.drop_position, to) end
local function takes(ins, from) return inside(ins.pickup_position, from) end
-- an inserter beside `target` that drops into it, and a chest it takes from (stocked); a burner
-- inserter for a boiler (it feeds itself from the coal it carries)
local function feed(target, items, kind)
  kind = kind or 'inserter'
  local bb = target.bounding_box
  local x1, y1 = math.floor(bb.left_top.x), math.floor(bb.left_top.y)
  local x2, y2 = math.ceil(bb.right_bottom.x) - 1, math.ceil(bb.right_bottom.y) - 1
  local spots = {}
  for x = x1, x2 do spots[#spots + 1] = {x, y1 - 1, 0, -1} spots[#spots + 1] = {x, y2 + 1, 0, 1} end
  for y = y1, y2 do spots[#spots + 1] = {x1 - 1, y, -1, 0} spots[#spots + 1] = {x2 + 1, y, 1, 0} end
  for _, sp in ipairs(spots) do
    local ip = {sp[1] + 0.5, sp[2] + 0.5}
    local cp = {sp[1] + 0.5 + sp[3], sp[2] + 0.5 + sp[4]}
    if fits(kind, ip) and fits('iron-chest', cp) then
      local ins = put(kind, ip, D.north)
      for _ = 1, 4 do
        if drops(ins, target) then break end
        ins.rotate()
      end
      if drops(ins, target) then
        local ch = put('iron-chest', cp)
        if ch and takes(ins, ch) then
          for _, it in pairs(items) do ch.insert{name = it[1], count = it[2]} end
          return ins, ch
        end
        if ch then ch.destroy() end
      end
      ins.destroy()
    end
  end
end
local function pole_line(from, to, net)
  -- medium poles from `from` (a pole) towards `to`, 8 tiles apart; returns the last one
  local last = from
  for _ = 1, 80 do
    local dx, dy = to.x - last.position.x, to.y - last.position.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 6 then return last end
    local step = math.min(8, d)
    local c = {x = math.floor(last.position.x + dx / d * step) + 0.5, y = math.floor(last.position.y + dy / d * step) + 0.5}
    local p = near('medium-electric-pole', c, 3, function(e) return e.electric_network_id == net end)
    if not p then return last, 'stuck at ' .. math.floor(last.position.x) .. ',' .. math.floor(last.position.y) end
    last = p
  end
  return last
end

-- the power plant on the nearest shore: a boiler fed with coal from a chest, two steam engines
local water = s.find_tiles_filtered{position = CAP, radius = 200, collision_mask = 'water_tile', limit = 3000}
table.sort(water, function(a, b) return (a.position.x - CAP.x) ^ 2 + (a.position.y - CAP.y) ^ 2 < (b.position.x - CAP.x) ^ 2 + (b.position.y - CAP.y) ^ 2 end)
local plants, engines = 0, {}
local net, plant_pole
local i = 1
while i <= math.min(#water, 1500) and plants < 2 do
  local pump = near('offshore-pump', water[i].position, 1)
  local ok = false
  if pump then
    local boiler = near('boiler', pump.position, 4, function(e) return linked(e, pump) end)
    if boiler then
      local got, last = {}, boiler
      for _ = 1, 2 do
        local e = near('steam-engine', last.position, 6, function(e) return linked(e, last) end)
        if e then got[#got + 1] = e last = e end
      end
      local fd = #got >= 1 and feed(boiler, {{'coal', 1600}}, 'burner-inserter')
      if fd then
        boiler.insert{name = 'coal', count = 50}
        fd.insert{name = 'coal', count = 5}
        ok = true
        plants = plants + 1
        for _, e in ipairs(got) do engines[#engines + 1] = e end
        local pole = near('medium-electric-pole', got[#got].position, 5, function(e)
          return e.electric_network_id == got[1].electric_network_id end)
        if not plant_pole then plant_pole = pole net = got[1].electric_network_id
        elseif pole then
          -- the second plant on the first one's network
          local l = pole_line(pole, plant_pole.position, pole.electric_network_id)
        end
      else
        for _, e in ipairs(got) do e.destroy() end
        boiler.destroy()
      end
    end
    if not ok then pump.destroy() end
  end
  i = i + (ok and 40 or 3)
end
if not plant_pole then rcon.print('no power plant') return end
net = plant_pole.electric_network_id

-- the science block: two lines of chest > red science > lab < green science < chest, on medium
-- poles, fed with what the player's base made (the chests stand in for its belts)
local LINE = {
  {'iron-chest', 0, 0}, {'inserter', 1, 0}, {'assembling-machine-2', 3, 0, 'automation-science-pack'},
  {'inserter', 5, 0}, {'lab', 7, 0}, {'inserter', 9, 0}, {'assembling-machine-2', 11, 0, 'logistic-science-pack'},
  {'inserter', 13, 0}, {'iron-chest', 14, 0},
}
local function block_fits(o)
  for row = 0, 1 do
    for _, it in ipairs(LINE) do
      local cx, cy = o.x + it[2] + 0.5, o.y + row * 4 + 0.5
      if not fits(it[1], {cx, cy}) then return false end
    end
  end
  for _, px in ipairs({1, 7, 13}) do if not fits('medium-electric-pole', {o.x + px + 0.5, o.y + 2.5}) then return false end end
  return true
end
local origin
local P = plant_pole.position
for r = 8, 60, 2 do
  for _, d in ipairs({{1, 0}, {0, 1}, {0, -1}, {-1, 0}, {1, 1}, {1, -1}, {-1, 1}, {-1, -1}}) do
    local o = {x = math.floor(P.x + d[1] * r), y = math.floor(P.y + d[2] * r)}
    if block_fits(o) then origin = o break end
  end
  if origin then break end
end
local labs, sci = 0, 0
if origin then
  local poles = {}
  for _, px in ipairs({1, 7, 13}) do poles[#poles + 1] = put('medium-electric-pole', {origin.x + px + 0.5, origin.y + 2.5}) end
  pole_line(plant_pole, poles[1].position, net)
  for row = 0, 1 do
    local ents = {}
    for k, it in ipairs(LINE) do
      local e = put(it[1], {origin.x + it[2] + 0.5, origin.y + row * 4 + 0.5}, D.north)
      ents[k] = e
      if e and it[4] then e.set_recipe(it[4]) sci = sci + 1 end
      if e and e.type == 'lab' then labs = labs + 1 end
    end
    -- turn each inserter to take from its left or right neighbour, as the line needs
    local function aim(ins, from, to)
      for _ = 1, 4 do
        if takes(ins, from) and drops(ins, to) then return true end
        ins.rotate()
      end
      return false
    end
    aim(ents[2], ents[1], ents[3])
    aim(ents[4], ents[3], ents[5])
    aim(ents[6], ents[7], ents[5])
    aim(ents[8], ents[9], ents[7])
    ents[1].insert{name = 'copper-plate', count = 600} ents[1].insert{name = 'iron-gear-wheel', count = 600}
    ents[9].insert{name = 'inserter', count = 600} ents[9].insert{name = 'transport-belt', count = 600}
    ents[5].get_inventory(defines.inventory.lab_input).insert{name = 'automation-science-pack', count = 20}
    ents[5].get_inventory(defines.inventory.lab_input).insert{name = 'logistic-science-pack', count = 20}
  end
end

-- ore income: a row of electric drills on the iron and the copper field nearest the capsule,
-- each into a chest, poles in the gaps
local function field(ore, c, n)
  local function ore_under(pos)
    return s.count_entities_filtered{area = {{pos[1] - 1.4, pos[2] - 1.4}, {pos[1] + 1.4, pos[2] + 1.4}}, name = ore} >= 6
  end
  for r = 0, 40, 2 do
    for _, d in ipairs({{0, 0}, {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {-1, -1}, {1, -1}, {-1, 1}}) do
      local x0, y0 = math.floor(c.x + d[1] * r) + 0.5, math.floor(c.y + d[2] * r) + 0.5
      local good = true
      for k = 0, n - 1 do
        local pos = {x0 + 4 * k, y0}
        if not (ore_under(pos) and fits('electric-mining-drill', pos, D.south) and fits('iron-chest', {pos[1], pos[2] + 2})
          and fits('small-electric-pole', {pos[1] + 2, pos[2]})) then good = false break end
      end
      if good then
        local got, poles = 0, {}
        for k = 0, n - 1 do
          local pos = {x0 + 4 * k, y0}
          local dr = put('electric-mining-drill', pos, D.south)
          local ch = put('iron-chest', {pos[1], pos[2] + 2})
          if dr and ch and drops(dr, ch) then got = got + 1 end
          if k % 2 == 0 then poles[#poles + 1] = put('medium-electric-pole', {pos[1] + 2, pos[2]}) end
        end
        pole_line(plant_pole, poles[1].position, net)
        local on = 0
        for _, dr in pairs(s.find_entities_filtered{area = {{x0 - 2, y0 - 2}, {x0 + 4 * n, y0 + 2}}, name = 'electric-mining-drill'}) do
          if dr.electric_network_id == net then on = on + 1 end
        end
        return got, on
      end
    end
  end
  return 0, 0
end
local fe, fe_on = field('iron-ore', {x = -816, y = -144}, 4)
local cu, cu_on = field('copper-ore', {x = -1040, y = -176}, 4)
local o = {}
for k, n in pairs(made) do o[#o + 1] = k .. '=' .. n end
table.sort(o)
rcon.print(string.format('%d plants (%d engines); science block %s: %d labs, %d science assemblers; iron drills %d (%s powered), copper drills %d (%s powered): %s',
  plants, #engines, origin and (origin.x .. ',' .. origin.y) or 'NOT PLACED', labs, sci, fe, tostring(fe_on), cu, tostring(cu_on), table.concat(o, ' ')))
"""


# act4-control: in through the gate, the ledger opened as a player opens it, the furnace lit by
# the debug wake (the shortcut, in the docstring)
CONTROL_LUA = """
local P = '__the-old-company__/'
local A4 = package.loaded[P .. 'scripts/act4/init.lua']
local F = package.loaded[P .. 'scripts/act4/furnace.lua']
local s = game.surfaces['toc-valley']
storage.act4.entered = storage.act4.entered or game.tick
local ledger = s.find_entities_filtered{name = 'toc-furnace-ledger', limit = 1}[1]
if ledger then A4.on_gui_opened({entity = ledger}) end
-- the handler wants a player who opened it, and the chapter is built with none: read as if opened
if storage.act4.ledger_read == nil then storage.act4.ledger_read = game.tick end
F.force_wake()
local R = storage.ruins.furnace
rcon.print('ledger ' .. tostring(storage.act4.ledger_read ~= nil) .. ', furnace ' .. tostring(R and R.state))
"""


def act4_control(f, log):
    f.run_ticks(120)
    log("act IV: in, the ledger, the furnace lit (debug wake)", f.lua(CONTROL_LUA, mod=True))
    # Morwen's m36, m37 and m38 come ten minutes apart
    f.run_ticks(15 * MINUTE, timeout=900)


# act4-pad: the decision taken by the debug decision, Rocket fuel's prerequisites researched
PAD_LUA = """
local P = '__the-old-company__/'
local D = package.loaded[P .. 'scripts/act4/decision.lua']
D.force('finish')
local t = game.forces.player.technologies
local n = 0
local function res(tech)
  if not tech or tech.researched then return end
  for _, pre in pairs(tech.prerequisites) do res(pre) end
  tech.researched = true
  n = n + 1
end
for _, pre in pairs(t['rocket-fuel'].prerequisites) do res(pre) end
local s = storage.epilogue or {}
rcon.print('ending ' .. tostring(storage.act4.ending) .. ', epilogue ' .. tostring(s.start_tick ~= nil) .. ', pad '
  .. tostring(storage.ruins.launchpad and storage.ruins.launchpad.state) .. ', ' .. n .. ' technologies for Rocket fuel')
"""


def act4_pad(f, log):
    f.run_ticks(120)
    log("act IV: decided (debug), the epilogue started", f.lua(PAD_LUA, mod=True))


# epilogue: the pad and Upcast woken by the debug wake, the rocket ready
EPILOGUE_LUA = """
local P = '__the-old-company__/'
local PAD = package.loaded[P .. 'scripts/act4/pad.lua']
local EP = package.loaded[P .. 'scripts/epilogue/init.lua']
game.forces.player.technologies['rocket-fuel'].researched = true
PAD.force_wake()
-- the oxidiser plant in the gap, as the player who woke Upcast left it (without it the thrusters
-- run dry and Upcast can't leave)
local UL = package.loaded[P .. 'layout-epilogue.lua'].upcast
local plant = EP.upcast.surface().create_entity{name = 'chemical-plant', position = {UL.gap.x, UL.gap.y}, force = 'player',
  raise_built = true}
if plant then plant.set_recipe('thruster-oxidizer') end
EP.upcast.force_wake()
local S = storage.ruins.launchpad
local ok = pcall(function() S.silo.rocket_parts = S.silo.prototype.rocket_parts_required end)
rcon.print('pad ' .. S.state .. ', upcast ' .. storage.ruins.upcast.state .. ', oxidiser plant ' .. tostring(plant ~= nil) .. ', rocket ready ' .. tostring(ok)
  .. ', ending ' .. tostring(storage.epilogue.ending))
"""


def epilogue(f, log):
    log("epilogue: the pad and Upcast awake (debug), the rocket ready", f.lua(EPILOGUE_LUA, mod=True))
    f.run_ticks(5 * 60)


def finish(f, log, name="act3"):
    # vanilla research a player has by act III (with every prerequisite)
    techs = ", ".join(f"'{t}'" for t in RESEARCH)
    got = f.lua(f"""
local t = game.forces.player.technologies
local n = 0
local function res(tech)
  if not tech or tech.researched then return end
  for _, pre in pairs(tech.prerequisites) do res(pre) end
  tech.researched = true
  n = n + 1
end
for _, name in pairs({{{techs}}}) do res(t[name]) end
rcon.print(n .. ' technologies')""")
    log("research granted", got)
    base = f.lua(BASE_LUA)
    log("the base by the capsule", base)
    if _late(name):
        log("the science by the capsule", f.lua(SCIENCE_LUA))
    # the player's character stands by the Maestro Pit (act III) or outside Number One's gate
    # (act IV), with a builder's pockets
    pockets = INVENTORY4 if _late(name) else INVENTORY
    if name == "act4-pad":
        pockets = dict(INVENTORY4, **{"chemical-plant": 4})
    if name == "epilogue":
        # what goes up in the rocket for the Company's drawing
        pockets = dict(INVENTORY4, **{"space-platform-foundation": 170, "solar-panel": 12, "gun-turret": 4,
                                      "firearm-magazine": 100})
    items = ", ".join(f"{{'{k}', {v}}}" for k, v in pockets.items())
    where = ("local G = package.loaded['__the-old-company__/layout-act4.lua'].gate "
             "local w = {x = G.x - 14, y = (G.y1 + G.y2) / 2 - 8}") if name == "act4" else \
        ("local w = {x = 2358, y = 500}") if name == "act4-control" else \
        ("local w = package.loaded['__the-old-company__/layout-act4.lua'].works.control") if name == "act4-pad" else \
        ("local w = storage.ruins.launchpad.silo.position") if name == "epilogue" else \
        "local w = storage.ruins.maestro.winder.position"
    stand = f.lua(f"""
local s = game.surfaces['toc-valley']
{where}
local pos = s.find_non_colliding_position('character', {{w.x - 6, w.y + 8}}, 20, 0.5)
local c = s.create_entity{{name = 'character', position = pos, force = 'player'}}
local inv = c.get_main_inventory()
local missing = {{}}
for _, it in pairs({{{items}}}) do
  local ok, got = pcall(inv.insert, {{name = it[1], count = it[2]}})
  if not ok or got < it[2] then missing[#missing + 1] = it[1] end
end
storage.chapter = {{name = '{name}', stand_in = c, tick = game.tick}}
rcon.print('at ' .. math.floor(pos.x) .. ',' .. math.floor(pos.y) .. (#missing > 0 and (' (not carried: ' .. table.concat(missing, ', ') .. ')') or ''))""",
                  mod=True)
    log("the player's character", stand)
    # what a player who did acts I and II has seen of the island (and, at act IV, the coast)
    corner = "{2500, 1300}" if _late(name) else "{1700, 1100}"
    f.lua("""
local s = game.surfaces['toc-valley']
game.forces.player.chart(s, {{-1500, -900}, CORNER})
rcon.print('ok')""".replace("CORNER", corner))
    # the radio and the goals catch up (Morwen's beats come minutes apart)
    f.run_ticks(20 * MINUTE, timeout=900)
    state = f.lua("""
local o = {}
for id, R in pairs(storage.ruins) do o[#o + 1] = id .. '=' .. R.state end
for id, R in pairs(storage.sig and storage.sig.ruins or {}) do o[#o + 1] = id .. '=' .. R.state end
table.sort(o)
local V = package.loaded['__the-old-company__/scripts/act2/village.lua']
rcon.print(table.concat(o, ' ') .. ' | grindle stage ' .. V.state('grindle').stage .. ', lowkessick stage ' .. V.state('lowkessick').stage
  .. ' | trust ' .. math.floor(storage.act2.trust) .. ' | radio ' .. #storage.radio.log .. ' heard, ' .. #storage.radio.queue .. ' queued'
  .. ' | gate open ' .. tostring(storage.act4 and storage.act4.gate_open ~= nil and storage.act4.gate_open ~= false)
  .. ' | act IV goals ' .. tostring(storage.goals and storage.goals.a3_ended ~= nil))""",
                  mod=True)
    log("at the chapter's start", state)


def main(argv):
    if not argv or argv[0] not in CHAPTERS:
        print(__doc__)
        return 2
    if "--rebuild" in argv:
        for p in cache_dir().glob(f"{argv[0]}-*.zip"):
            p.unlink()
    save, facts = cached(argv[0])
    print(f"{save} (tick {facts['tick']})")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
