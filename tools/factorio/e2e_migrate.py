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

    python -m tools.factorio.e2e_migrate                     # every ref in REFS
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
# done), the merge of polish9 into act4 (0.12.1, act IV's furnace), polish10 (0.14.1, the whole arc,
# the last with words drawn in the air: its debug game is also decided, "Finish the work", so the old
# launch pad is stirring when it loads, from before the pad's drawing office of 0.14.3), the signs
# branch's cuts on 0.14.0 (numbered 0.14.2 there): cfd8e87, the first cut (1-tile plates, readings
# painted on some), 31d203b, the third pass (boards and plates, the instruments still flat shapes:
# world_text 2), 515b97a, the fourth (props, a pin per plate and no map text), polish11 (0.14.3, a pin
# per Company plate on the map; decided) and polish12 (0.14.4, a pin and a label with figures per
# site, the drawing office's name and the gap's patent drawn in the air; decided) and the signs
# branch on top of it (0.14.5, c68a1c0: the fourth pass's ships, the collier 16 wide and no foam;
# its debug game is saved with a collier alongside), and main at 0.14.7 (d6a2608: the fifth pass's
# ships, the tanker 9 tiles off Saint Orrin quay with no jetty; its debug game is saved with the
# tanker in port)
REFS = [("0.10.0", "origin/polish7"), ("0.11.2", "act3"), ("0.12.1", "c1da624"), ("0.14.1", "d63d316"),
        ("0.14.2-cut1", "cfd8e87"), ("0.14.2-cut3", "31d203b"), ("0.14.2-cut4", "515b97a"),
        ("0.14.3", "e23b956"), ("0.14.4", "a33e7c8"), ("0.14.5", "c68a1c0"), ("0.14.7", "d6a2608")]
# what an old debug game also does before it is saved, by version
DECIDE = ["/toc-feed act4", "/toc-decide finish"]
OLD_EXTRA = {"0.14.1": DECIDE, "0.14.3": DECIDE, "0.14.4": DECIDE, "0.14.5": DECIDE}
# versions whose debug game waits for a collier alongside before it is saved
SHIP_ALONGSIDE = {"0.14.5"}
# versions whose debug game waits for the tanker in port at Saint Orrin before it is saved
TANKER_IN_PORT = {"0.14.7"}
ALONGSIDE = """
local S = storage.ruins and storage.ruins.staithe
local Q = storage.ruins and storage.ruins['orrin-quay']
rcon.print('alongside=' .. tostring(S and S.alongside) .. ' hold=' .. math.floor(S and S.hold or 0) .. ' tanker=' .. tostring(Q and Q.tanker_in))
"""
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
-- the gap's "not researched yet" drawn in the air by the old game: now rocket fuel crossed out over
-- the gap, and the gap's hover names the patent (v0.14.5); the office's name on a Company plate
local text = '-'
pcall(function()
  local g = R.gap_entity
  local cs = g and g.valid and g.custom_status
  if cs then text = serpent.line(cs.label) end
end)
local icon = R.research_sign ~= nil and R.research_sign.valid and R.research_text == nil
local plate = false
for _, sg in pairs(storage.signs or {}) do
  if sg.key == '{"toc-place.pad-office"}' and sg.entity and sg.entity.valid then plate = true end
end
rcon.print('pad=' .. tostring(R.state) .. ' office=' .. tostring(R.office ~= nil and R.office.valid) .. ' patent=' .. tostring(t ~= nil and t.enabled)
  .. ' names=' .. (text:find('toc-company-rocket-fuel', 1, true) and 'patent' or text) .. ' icon=' .. tostring(icon) .. ' plate=' .. tostring(plate))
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


# 0.14.2: no words left in the air but in the house style, the names back on Company signs (one
# entity per sign, none lost, each painted), the furnace control's sign if the furnace was lit
# the ships as this version draws them (v0.14.7): every ship sprite an older version drew is gone;
# a collier alongside has its foam and its ship in the 10-tile berth (x 2120) and a hold heaped for
# each quarter loaded; the tanker in port, its foam and its ship
SHIPS = """
local count = {}
local x = '-'
for _, o in pairs(rendering.get_all_objects(script.mod_name)) do
  if o.valid and o.type == 'sprite' and type(o.sprite) == 'string' and o.sprite:find('^toc%-prop%-') then
    count[o.sprite] = (count[o.sprite] or 0) + 1
    if o.sprite == 'toc-prop-ship-collier' then x = o.target.position.x end
  end
end
local S = storage.ruins and storage.ruins.staithe or {}
local Q = storage.ruins and storage.ruins['orrin-quay'] or {}
local L3 = package.loaded['__the-old-company__/layout-act3.lua']
local f = math.max(0, math.min(1, (S.hold or 0) / L3.staithe.hold))
local want = 0
if S.alongside then for i = 1, 4 do if f >= (i - 0.5) / 4 then want = want + 1 end end end
local c, cw = count['toc-prop-ship-collier'] or 0, count['toc-prop-ship-collier-wake'] or 0
local t, tw = count['toc-prop-ship-tanker'] or 0, count['toc-prop-ship-tanker-wake'] or 0
local ore = count['toc-prop-ore-hold'] or 0
local n1, n2 = S.alongside and 1 or 0, Q.tanker_in and 1 or 0
local ok = c == n1 and cw == n1 and t == n2 and tw == n2 and ore == want and (n1 == 0 or x == 2120)
rcon.print('ok=' .. tostring(ok) .. ' alongside=' .. tostring(S.alongside) .. ' collier=' .. c .. '+' .. cw .. ' x=' .. tostring(x)
  .. ' holds=' .. ore .. '/' .. want .. ' tanker=' .. tostring(Q.tanker_in) .. ' ' .. t .. '+' .. tw .. ' art=' .. tostring(storage.ships_art))
"""

# the tanker jetty (v0.14.10): a built quay has the jetty, one loading arm (out with the tanker in
# port, stowed without it), the Company's pipe from the heavy tank (a pipe and two underground
# heads, fluid-connected to the tank) and the tanker, if in port, drawn at the jetty (x 2178.5)
JETTY = """
local Q = storage.ruins and storage.ruins['orrin-quay'] or {}
local n = {}
local tx = '-'
for _, o in pairs(rendering.get_all_objects(script.mod_name)) do
  if o.valid and o.type == 'sprite' and type(o.sprite) == 'string' and o.sprite:find('^toc%-prop%-') then
    n[o.sprite] = (n[o.sprite] or 0) + 1
    if o.sprite == 'toc-prop-ship-tanker' then tx = o.target.position.x end
  end
end
local pipes = 0
for _, e in pairs(Q.jetty_pipes or {}) do if e.valid then pipes = pipes + 1 end end
local function nb(a, b)
  if not (a and a.valid and b and b.valid) then return false end
  for _, list in pairs(a.fluidbox_neighbours or {}) do
    for _, e in pairs(list) do if e == b then return true end end
  end
  return false
end
local JP = Q.jetty_pipes or {}
local linked = nb(Q.heavy, JP[1]) and nb(JP[1], JP[2]) and nb(JP[2], JP[3])
local j, out, st = n['toc-prop-jetty'] or 0, n['toc-prop-jetty-arm-out'] or 0, n['toc-prop-jetty-arm-stowed'] or 0
local tr = n['toc-prop-pipe-trench'] or 0
local ok
if Q.built and Q.entities then
  ok = j == 1 and tr == 1 and out + st == 1 and (out == 1) == (Q.tanker_in == true) and pipes == 3 and linked
    and (not Q.tanker_in or tx == 2178.5)
else
  ok = j == 0 and tr == 0 and out + st == 0
end
rcon.print('ok=' .. tostring(ok) .. ' built=' .. tostring(Q.built) .. ' jetty=' .. j .. ' arm=' .. out .. '/' .. st .. ' pipes=' .. pipes
  .. ' linked=' .. tostring(linked) .. ' tanker=' .. tostring(Q.tanker_in) .. ' x=' .. tostring(tx) .. ' art=' .. tostring(storage.jetty_art))
"""

WORDS = """
local texts = 0
for _, o in pairs(rendering.get_all_objects('the-old-company')) do
  -- the house style on a sign (shown with Alt and without, 0.15.1), or a Company plates site's name
  -- on the map (one per site, v0.14.5)
  local site = o.type == 'text' and o.render_mode == 'chart' and type(o.text) == 'table' and o.text[1] == 'toc-records.map-site'
  if o.type == 'text' and not site and not (o.font == 'default-game' and not o.only_in_alt_mode and o.render_mode == 'game') then texts = texts + 1 end
end
local signs, lost, chart, bare, wet, onrail = 0, 0, 0, 0, 0, 0
local wets = ''
for _, s in pairs(storage.signs or {}) do
  if s.entity and s.entity.valid then
    signs = signs + 1; if s.chart then chart = chart + 1 end
    if not (s.letters and s.letters.valid) then bare = bare + 1 end
    -- on dry land, clear of rails: the board's whole footprint
    local e = s.entity
    local w = (s.layout and s.layout.w or 1) / 2
    local area = {{e.position.x - w, e.position.y - 1}, {e.position.x + w, e.position.y + 0.3}}
    local dry = true
    for x = area[1][1] + 0.25, area[2][1], 0.5 do
      for y = area[1][2] + 0.25, area[2][2], 0.5 do
        local t = e.surface.get_tile(x, y)  -- a chunk not made yet has no ground: the sign goes up again once it is made
        if t.valid and t.name ~= 'out-of-map' and t.collides_with('water_tile') then dry = false end
      end
    end
    if not dry then wet = wet + 1; wets = wets .. '|' .. tostring(s.key):gsub(' ', '') end
    if e.surface.count_entities_filtered{area = area, type = {'straight-rail', 'curved-rail-a', 'curved-rail-b',
      'half-diagonal-rail', 'legacy-straight-rail', 'legacy-curved-rail', 'rail-ramp', 'elevated-straight-rail'}} > 0 then onrail = onrail + 1 end
    -- names and notices only: no reading, no state in the words
    if s.readout then bare = bare + 1 end
  else lost = lost + 1 end
end
-- on every surface: a decided game has Upcast's name on its platform too
local n, old = 0, 0
for _, surf in pairs(game.surfaces) do
  for _, e in pairs(surf.find_entities_filtered{type = 'display-panel'}) do
    if e.name == 'toc-sign' or e.name == 'toc-sign-plaque' then old = old + 1 elseif e.name:find('^toc%-sign%-') then n = n + 1 end
  end
end
-- the fourth pass: no flat shape left where a prop is drawn (a gap's white outline, the shaft's
-- black square, a vector ship, a flat lamp or lever frame)
local flat = 0
for _, o in pairs(rendering.get_all_objects('the-old-company')) do
  if o.valid and (o.type == 'polygon' or (o.type == 'circle' and o.radius < 1)) then flat = flat + 1 end
  if o.valid and o.type == 'rectangle' then
    local c = o.color
    if (not o.filled and math.abs(c.r - 0.75) < 0.02) or (o.filled and c.r < 0.1 and c.g < 0.11 and c.b < 0.12) then flat = flat + 1 end
    -- a lit house's window square (review of v0.14.5: the lamps' glow now)
    if o.filled and c.r > 0.65 and c.g > 0.45 and c.g < 0.7 and c.b < 0.3 then flat = flat + 1 end
  end
end
local F = storage.ruins and storage.ruins.furnace
local lamp = (F and F.state == 'awake') and tostring(F.control_sign ~= nil and F.control_sign.valid) or '-'
local villages = 0
for _, k in pairs({'grindle', 'lowkessick'}) do
  for _, s in pairs(storage.signs or {}) do if s.key == '{"toc-place.' .. k .. '"}' and s.entity.valid then villages = villages + 1 end end
end
rcon.print('texts=' .. texts .. ' signs=' .. signs .. ' entities=' .. n .. ' old=' .. old .. ' lost=' .. lost .. ' bare=' .. bare
  .. ' wet=' .. wet .. ' onrail=' .. onrail .. ' chart=' .. chart .. ' flat=' .. flat
  .. ' villages=' .. villages .. ' lamp=' .. lamp .. ' world_text=' .. tostring(storage.world_text) .. (wets ~= '' and (' wet_at=' .. wets) or ''))
"""


def words_ok(out):
    w = pairs_of(out)
    return (w.get("texts") == "0" and w.get("lost") == "0" and w.get("bare") == "0" and w.get("signs") == w.get("entities")
            and w.get("old") == "0" and w.get("wet") == "0" and w.get("onrail") == "0"
            and int(w.get("signs", "0")) >= 8 and w.get("lamp") in ("true", "-") and w.get("world_text") == "3"
            and w.get("flat") == "0")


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
            if ver in SHIP_ALONGSIDE:
                # on with the game until a collier is alongside (one comes on each high tide), with ore
                # in a hold if the tipple tips some by then, so the save has a ship to draw again
                f.lua("local S = storage.ruins.staithe for _, b in pairs(S and S.bunkers or {}) do"
                      " if b.valid then b.insert{name = 'iron-ore', count = 2000} end end rcon.print('ok')", mod=True)
                for _ in range(40):
                    st = f.lua(ALONGSIDE, mod=True)
                    if "alongside=true" in st and "hold=0 " not in st:
                        break
                    f.run_ticks(15 * 60, speed=1000)
            if ver in TANKER_IN_PORT:
                # on until the tanker is in port (a minute in every four), so the save has it to move
                for _ in range(20):
                    if "tanker=true" in f.lua(ALONGSIDE, mod=True):
                        break
                    f.run_ticks(15 * 60, speed=1000)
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
                ships = f.lua(SHIPS, mod=True)
                must = kind == "debug" and ver in SHIP_ALONGSIDE
                row(f"{tag}: the ships as this version draws them, none left from the old drawing"
                    + (" (a collier alongside)" if must else ""),
                    "ok=true" in ships and (not must or "alongside=true" in ships), ships)
                jetty = f.lua(JETTY, mod=True)
                must = kind == "debug" and ver in TANKER_IN_PORT
                row(f"{tag}: the tanker jetty at Saint Orrin quay, its arm and the pipe to the heavy tank"
                    + (" (the tanker in port, at the jetty)" if must else ""),
                    "ok=true" in jetty and (not must or "tanker=true" in jetty), jetty)
                words = f.lua(WORDS, mod=True)
                row(f"{tag}: no words left in the air, the names on Company signs", words_ok(words), words)
                f.run_ticks(10 * MINUTE, speed=1000, timeout=600)
                errs = clean(f.errors())
                row(f"{tag}: 10 min later, still no errors", not errs, errs[:300] or f.lua(SNAP, mod=True)[:200])
                out = f.lua(PINS, mod=True)
                row(f"{tag}: the Company plates' pins and map labels, one per site (none per plate left)", "ok=true" in out, out)
                if kind == "debug" and ver in OLD_EXTRA:
                    out = f.lua(OFFICE, mod=True)
                    row(f"{tag}: the pad stirring from the old game gets its drawing office and the Company's rocket fuel patent,"
                        " rocket fuel crossed out over the gap whose hover names the patent, the office's name on a plate",
                        "pad=stirring office=true patent=true names=patent icon=true plate=true" in out, out)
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
