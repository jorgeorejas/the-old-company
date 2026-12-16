"""Honest-player progression audit of the real scenario (The Old Company, not act-1-debug).

The other e2e tests put items straight into the ruins. This one asks whether a player
who starts the real scenario with nothing but the freeplay start can get there:

- reach: a character can walk from the capsule to every ore patch, ruin and village
  it needs, before the incline (the strait is a wadeable shoal), using the game's
  own pathfinder with the character's collision box;
- make: at each step (start, incline awake = railway key, Maestro found = circuit key,
  villages' patents open), every item the next goal asks for can be made from the ores
  and water a player can reach, with the recipes and technologies the force can
  actually unlock (keys respected, research triggers and science packs included);
- start: the player gets no debug kit.

    python -m tools.factorio.e2e_progress          # starts and stops its own server
    python -m tools.factorio.e2e_progress --keep
"""
import json
import sys
import time

from .server import Factorio, FactorioError

# What each goal needs from the player's hands, in order of the story.
GOALS = [
    ("washery", "start", ["toc-coal-washery", "coal"]),
    ("pumphouse", "start", ["pump", "toc-washed-coal"]),
    ("limekilns", "start", ["burner-mining-drill", "stone-furnace", "transport-belt"]),
    ("incline", "start", ["stone"]),
    ("Grindle Row stage 1-2", "start", ["coal", "stone-brick"]),
    ("Maestro shifts", "start", ["coal", "small-lamp", "wooden-chest"]),
    ("research at all", "start", ["lab", "automation-science-pack", "logistic-science-pack", "offshore-pump", "steam-engine"]),
    ("trains after the incline", "railway", ["rail", "locomotive", "cargo-wagon", "rail-signal"]),
    ("Maestro wiring (circuit key)", "circuit", ["constant-combinator", "decider-combinator"]),
    ("bread and tins (village patents)", "patents", ["toc-farm", "toc-grain", "toc-bread", "toc-tins"]),
    ("Hollow Cross (elevated rail after)", "railway", ["rail-chain-signal"]),
]

# Places a walking player must reach (x, y), all before the incline: the shoal is wadeable.
PLACES = [
    ("capsule", -910, -310),
    ("iron ore", -810, -130), ("copper ore", -1050, -170), ("coal", -950, -90), ("stone", -1270, -250),
    ("washery", -710, -230), ("pumphouse", -1200, -70), ("limestone quarry", -480, -590),
    ("limekilns", -470, -530), ("incline", -250, -115), ("Brookhead Smithy", -1330, -610),
    ("Gatekeeper's Lodge", -350, 30),
    ("causeway west", 330, -40), ("causeway east", 476, -62),
    ("Grindle Row", 690, 8), ("Maestro Pit", 860, 390), ("Hollow Cross", 1140, 500),
    ("Low Kessick", 1060, 770), ("Samar copper", 1170, 930),
    ("Emsbach bridge west", 1290, 840), ("Emsbach bridge east", 1430, 840), ("Emsbach", 1500, 880),
]

CLOSURE = r"""
local function cats_of(r)
  local ok, c = pcall(function() return r.categories end)
  if ok and c then local t = {} for k, v in pairs(c) do t[type(k) == 'number' and v or k] = true end return t end
  return {[r.category] = true}
end
local function closure(extra_techs)
  local f = game.forces.player
  local have = {['iron-ore']=true, ['copper-ore']=true, coal=true, stone=true, wood=true, water=true}
  local cats = {}
  for c in pairs(prototypes.entity.character.crafting_categories) do cats[c] = true end
  local techs, recipes = {}, {}
  for n, r in pairs(f.recipes) do if r.enabled then recipes[n] = true end end
  local changed = true
  while changed do
    changed = false
    -- machines we can make give their categories
    for n, e in pairs(prototypes.entity) do
      if e.crafting_categories and e.items_to_place_this then
        for _, it in pairs(e.items_to_place_this) do
          if have[it.name] then for c in pairs(e.crafting_categories) do if not cats[c] then cats[c] = true changed = true end end end
        end
      end
    end
    for n, t in pairs(f.technologies) do
      if not techs[n] then
        local ok = t.researched or (t.enabled or extra_techs[n]) and true or false
        if ok and not t.researched then
          for p in pairs(t.prerequisites) do if not techs[p] then ok = false end end
          local tp = t.prototype
          local trig = tp.research_trigger
          if ok and trig then
            if trig.type == 'craft-item' then ok = have[trig.item and (trig.item.name or trig.item)] or false
            elseif trig.type == 'mine-entity' then ok = have[trig.entity and (trig.entity.name or trig.entity)] or false
            elseif trig.type == 'build-entity' then
              local en = trig.entity and (trig.entity.name or trig.entity)
              local ep = prototypes.entity[en]; ok = false
              if ep and ep.items_to_place_this then for _, it in pairs(ep.items_to_place_this) do if have[it.name] then ok = true end end end
            else ok = false end
          elseif ok then
            for _, ing in pairs(t.research_unit_ingredients) do if not have[ing.name] then ok = false end end
            if ok and not have['lab'] then ok = false end
          end
        end
        if ok then
          techs[n] = true changed = true
          for _, ef in pairs(t.prototype.effects) do if ef.type == 'unlock-recipe' then recipes[ef.recipe] = true end end
        end
      end
    end
    for n in pairs(recipes) do
      local r = prototypes.recipe[n]
      if r then
        local ok = false
        for c in pairs(cats_of(r)) do if cats[c] then ok = true end end
        if ok then for _, ing in pairs(r.ingredients) do if not have[ing.name] then ok = false end end end
        if ok then for _, p in pairs(r.products) do if not have[p.name] then have[p.name] = true changed = true end end end
      end
    end
  end
  return have, techs
end
TOC_AUDIT = {closure = closure}
rcon.print('ok')
"""

PATH = r"""
local s = game.surfaces['toc-valley']
TOC_PATHS = {}
local pairs_ = %s
local ch = prototypes.entity.character
for i, p in ipairs(pairs_) do
  local a = s.find_non_colliding_position('character', {p[1], p[2]}, 40, 0.5)
  local b = s.find_non_colliding_position('character', {p[3], p[4]}, 40, 0.5)
  if not a or not b then TOC_PATHS[i] = {done = true, ok = false, why = 'no free spot'}
  else
    local id = s.request_path{bounding_box = ch.collision_box, collision_mask = ch.collision_mask,
      start = a, goal = b, force = 'player', radius = 4, entity_to_ignore = nil,
      pathfind_flags = {cache = false, low_priority = false, allow_paths_through_own_entities = true},
      max_gap_size = 0, path_resolution_modifier = 0}
    TOC_PATHS[i] = {id = id, done = false}
  end
end
rcon.print('ok')
"""

PATH_HANDLER = r"""
TOC_PATHS_BY_ID = {}
script.on_event(defines.events.on_script_path_request_finished, function(e)
  for i, p in pairs(TOC_PATHS or {}) do
    if p.id == e.id then p.done = true p.ok = e.path ~= nil p.len = e.path and #e.path or 0 p.retry = e.try_again_later end
  end
end)
rcon.print('ok')
"""


def lua_list(items):
    return "{" + ",".join(f"'{i}'" for i in sorted(set(items))) + "}"


def main(argv):
    keep = "--keep" in argv
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = Factorio.start("act1")
    try:
        f.run_ticks(120)
        # start: no debug kit, the real scenario
        lvl = f.lua("rcon.print(script.level.level_name .. ' ' .. tostring(storage.kit_given ~= nil))", mod=True)
        row("real scenario, no kit", lvl.startswith("the-old-company") and lvl.endswith("false"), lvl)

        assert f.lua(CLOSURE) == "ok"

        def missing(stage):
            extra = {"patents": "{['toc-company-bakery']=true, ['toc-company-cannery']=true}"}.get(stage, "{}")
            return f.lua(f"""
local have, techs = TOC_AUDIT.closure({extra})
local out = {{}}
for _, g in ipairs({lua_list(i for _, st, items in GOALS if st == stage for i in items)}) do
  if not have[g] then out[#out + 1] = g end
end
local n = 0 for _ in pairs(techs) do n = n + 1 end
rcon.print(table.concat(out, ',') .. '|' .. n)""")

        def stage_rows(stage):
            out = missing(stage)
            miss, ntech = out.split("|")
            miss = set(filter(None, miss.split(",")))
            for name, st, items in GOALS:
                if st == stage:
                    lacking = [i for i in items if i in miss]
                    row(f"make: {name}", not lacking,
                        ("missing " + ", ".join(lacking)) if lacking else f"{', '.join(items)} ({ntech} techs reachable)")

        stage_rows("start")
        stage_rows("patents")
        # stuck hints: every ruin, found 41 minutes ago and still dormant, has queued both its hints
        hints = {"washery": ("m3", "m11"), "pumphouse": ("xP1", "xP2"), "limekilns": ("xL1", "xL2"),
                 "incline": ("m13", "m14"), "maestro": ("m24", "m25")}
        f.lua("for _, id in ipairs({'washery','pumphouse','limekilns','incline','maestro'}) do "
              "local R = storage.ruins[id] if R then R.discovered_tick = game.tick - 41 * 3600 end end rcon.print('ok')", mod=True)
        f.run_ticks(120)
        for ruin, ids in hints.items():
            got = f.lua("local R = storage.radio local t = {} for _, id in ipairs({%s}) do "
                        "t[#t + 1] = id .. '=' .. tostring(R.queued[id] or R.sent[id] or false) end rcon.print(table.concat(t, ' '))"
                        % ",".join(f"'{i}'" for i in ids), mod=True)
            row(f"hints when stuck: {ruin}", "false" not in got, got)

        # railway key: what the incline gives back
        f.lua("local lib = package.loaded['__the-old-company__/scripts/lib.lua'] lib.grant_tech('railway') rcon.print('ok')", mod=True)
        stage_rows("railway")
        f.lua("local lib = package.loaded['__the-old-company__/scripts/lib.lua'] lib.grant_tech('circuit-network') rcon.print('ok')", mod=True)
        stage_rows("circuit")

        # reach: walk the story in order, each leg from the previous place (and back to the capsule for ores)
        legs = []
        for i in range(1, len(PLACES)):
            a = PLACES[0] if i <= 12 else PLACES[i - 1]
            legs.append((a, PLACES[i]))
        assert f.lua(PATH_HANDLER) == "ok"
        for a, b in legs:
            res = None
            for _attempt in range(6):
                assert f.lua(PATH % f"{{{{{a[1]},{a[2]},{b[1]},{b[2]}}}}}") == "ok"
                waited = 0
                while waited < 60 * 60:
                    f.run_ticks(60)
                    waited += 60
                    res = json.loads(f.lua("local p = TOC_PATHS[1] rcon.print(helpers.table_to_json({p.done, p.ok or false, p.len or 0, p.why or (p.retry and 'busy') or ''}))"))
                    if res[0]:
                        break
                if res[0] and res[3] != "busy":
                    break
            done, ok, n, why = res
            row(f"walk: {a[0]} -> {b[0]}", done and ok, f"{n} waypoints" if ok else (why or "no path") if done else "pathfinder did not answer")

        errs = f.errors()
        row("no Lua errors", not errs.strip(), errs.strip()[:300] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nProgression audit, real scenario ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
