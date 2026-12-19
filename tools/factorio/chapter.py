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
  made them), and a modest base by the capsule (power, labs, assemblers, furnaces) is placed.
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
  fluid wagon the quay gives back), and next to the capsule base assemblers making red, green
  and blue science with their inputs stocked, the labs stocked with all three packs.
- The player's character stands outside Number One's gate with a bigger builder's inventory; the
  goals window is on act IV's chapter with "Go into Number One Works" current.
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
CHAPTERS = ("act3", "act4")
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
        if name == "act4":
            act3(f, log)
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


# Assemblers by the capsule base making red, green and blue science, inputs stocked for a while
SCIENCE_LUA = """
local s = game.surfaces['toc-valley']
local force = game.forces.player
local CAP = {x = -880, y = -360}
local out = {}
local stock = {
  ['automation-science-pack'] = {{'copper-plate', 200}, {'iron-gear-wheel', 200}},
  ['logistic-science-pack'] = {{'inserter', 100}, {'transport-belt', 100}},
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
  for _, n in pairs({'automation-science-pack', 'logistic-science-pack', 'chemical-science-pack'}) do li.insert{name = n, count = 100} end
end
rcon.print(#out .. ' science assemblers')
"""


BASE_LUA = """
local s = game.surfaces['toc-valley']
local force = game.forces.player
local CAP = {x = -880, y = -330}
local made = {}
local function put(name, pos, dir, check)
  local e = s.create_entity{name = name, position = pos, direction = dir or defines.direction.north, force = force, raise_built = true}
  if e and check and not check(e) then e.destroy() return nil end
  if e then made[name] = (made[name] or 0) + 1 end
  return e
end
local function near(name, c, r, check)
  for d = 0, r do for dx = -d, d do for dy = -d, d do
    if math.max(math.abs(dx), math.abs(dy)) == d then
      for _, dir in pairs({defines.direction.north, defines.direction.east, defines.direction.south, defines.direction.west}) do
        local pos = {c.x + dx, c.y + dy}
        if s.can_place_entity{name = name, position = pos, direction = dir, force = force, build_check_type = defines.build_check_type.manual} then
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
-- the power plant on the nearest shore
local water = s.find_tiles_filtered{position = CAP, radius = 200, collision_mask = 'water_tile', limit = 3000}
table.sort(water, function(a, b) return (a.position.x - CAP.x) ^ 2 + (a.position.y - CAP.y) ^ 2 < (b.position.x - CAP.x) ^ 2 + (b.position.y - CAP.y) ^ 2 end)
local pump, boiler, engines = nil, nil, {}
for i = 1, math.min(#water, 600), 3 do
  pump = near('offshore-pump', water[i].position, 1)
  if pump then
    boiler = near('boiler', pump.position, 4, function(e) return linked(e, pump) end)
    if boiler then break end
    pump.destroy() pump = nil
  end
end
if not boiler then rcon.print('no power plant') return end
boiler.get_fuel_inventory().insert{name = 'coal', count = 50}
local last = boiler
for k = 1, 2 do
  local e = near('steam-engine', last.position, 6, function(e) return linked(e, last) end)
  if e then engines[#engines + 1] = e last = e end
end
local pole = near('medium-electric-pole', engines[#engines] and engines[#engines].position or boiler.position, 5,
  function(e) return engines[1] and e.electric_network_id == engines[1].electric_network_id end)
-- labs, assemblers and furnaces in a block east of the plant, on medium poles
local net = engines[1] and engines[1].electric_network_id
local origin = pole and pole.position or boiler.position
local x0, y0 = origin.x + 6, origin.y
local placed_poles = {pole}
local function on_net(e) return e.electric_network_id == net end
local last_pole = pole
for i = 1, 6 do
  local p = near('medium-electric-pole', {x = last_pole.position.x + 7, y = last_pole.position.y}, 3, on_net)
  if not p then break end
  last_pole = p
  local lab = near('lab', {x = p.position.x, y = p.position.y + 3}, 3, on_net)
  if lab then lab.get_inventory(defines.inventory.lab_input).insert{name = 'automation-science-pack', count = 50}
    lab.get_inventory(defines.inventory.lab_input).insert{name = 'logistic-science-pack', count = 50} end
  local am = near('assembling-machine-2', {x = p.position.x, y = p.position.y - 4}, 3, on_net)
  if am then pcall(am.set_recipe, ({'iron-gear-wheel', 'electronic-circuit', 'automation-science-pack', 'logistic-science-pack', 'inserter', 'transport-belt'})[i]) end
end
for i = 0, 7 do
  local fu = near('stone-furnace', {x = x0 + i * 3, y = y0 + 10}, 2)
  if fu then fu.get_fuel_inventory().insert{name = 'coal', count = 20}
    fu.get_inventory(defines.inventory.crafter_input).insert{name = i < 5 and 'iron-ore' or 'copper-ore', count = 50} end
end
local chest = near('iron-chest', {x = x0, y = y0 + 14}, 3)
if chest then for _, it in pairs({{'coal', 400}, {'iron-plate', 400}, {'copper-plate', 200}, {'stone-brick', 200}}) do chest.insert{name = it[1], count = it[2]} end end
local o = {}
for k, n in pairs(made) do o[#o + 1] = k .. '=' .. n end
table.sort(o)
rcon.print('pump at ' .. math.floor(pump.position.x) .. ',' .. math.floor(pump.position.y) .. ': ' .. table.concat(o, ' '))
"""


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
    if name == "act4":
        log("the science by the capsule", f.lua(SCIENCE_LUA))
    # the player's character stands by the Maestro Pit (act III) or outside Number One's gate
    # (act IV), with a builder's pockets
    items = ", ".join(f"{{'{k}', {v}}}" for k, v in (INVENTORY4 if name == "act4" else INVENTORY).items())
    where = ("local G = package.loaded['__the-old-company__/layout-act4.lua'].gate "
             "local w = {x = G.x - 14, y = (G.y1 + G.y2) / 2 - 8}") if name == "act4" else \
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
    corner = "{2500, 1300}" if name == "act4" else "{1700, 1100}"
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
