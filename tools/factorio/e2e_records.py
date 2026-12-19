"""End-to-end check of the Company records (docs/records-impl.md, section 9) on a private headless server.

Checks: the Ermita Halt wall stands with its two plates covered; waking the washery uncovers
coal-1, iron-1 and copper-1, each within 6 tiles of its nominal spot and on land, with a hover
text that says the Company's figure and the player's; the calibration (four stone furnaces on
iron ore for 12 minutes read as 75/min ± 5 % by records.rate); iron-1 beaten by the furnaces
(technology toc-record-iron-1 researched, iron plate productivity +10 %, m12 queued); copper-1
beaten by production injected with LuaFlowStatistics.on_flow without a second m12; the Emsbach
plate (coal-2) and rail-1 waiting past m18 for Tallyman's Crossing, appearing once it wakes,
beaten by 1,300 coal a minute (m23 queued, the uncommon
washery recipe on); and no Lua error.

    python -m tools.factorio.e2e_records            # starts and stops its own server
    python -m tools.factorio.e2e_records --keep     # leave the server running afterwards
"""
import re
import sys
import time

from .server import Factorio, FactorioError

MINUTE = 3600
REC = "local R = package.loaded['__the-old-company__/scripts/records.lua'] "


def plates(f, ids):
    """state, distance from the nominal spot, dry ground and hover key of each plate"""
    return f.lua(REC + """
local s = game.surfaces['toc-valley']
local out = {}
for _, id in ipairs({%s}) do
  local r, p = R.BY_ID[id], R.plate(id)
  local d, dry, hover = -1, '?', '-'
  if p.entity and p.entity.valid then
    local e = p.entity
    d = math.sqrt((e.position.x - r.pos[1]) ^ 2 + (e.position.y - r.pos[2]) ^ 2)
    dry = tostring(not s.get_tile(e.position.x, e.position.y).collides_with('water_tile'))
    local cs = e.custom_status
    hover = cs and cs.label and cs.label[1] or '-'
  end
  out[#out + 1] = id .. '=' .. p.state .. ' d=' .. string.format('%%.1f', d) .. ' dry=' .. dry .. ' hover=' .. hover
end
rcon.print(table.concat(out, '; '))""" % ", ".join(f"'{i}'" for i in ids), mod=True)


def ok_plates(text, ids, state, hover=None):
    for part in text.split("; "):
        pid = part.split("=")[0]
        if pid not in ids:
            continue
        if f"{pid}={state}" not in part or "dry=true" not in part:
            return False
        d = float(part.split(" d=")[1].split()[0])
        if not 0 <= d < 6:
            return False
        if hover and f"hover={hover}" not in part:
            return False
    return True


def main(argv):
    keep = "--keep" in argv
    rows = []

    def row(name, ok, detail=""):
        rows.append((name, "PASS" if ok else "FAIL", detail))

    t0 = time.time()
    f = Factorio.start("debug")
    try:
        f.run_ticks(5 * 60)
        wall = f.lua(REC + """
local s = game.surfaces['toc-valley']
local w = s.count_entities_filtered{area = {{-978, -252}, {-962, -242}}, name = 'stone-wall'}
rcon.print('walls=' .. w .. ' built=' .. tostring(R.state().wall_built))""", mod=True)
        start = plates(f, ["iron-1", "copper-1", "coal-1"])
        row("Ermita Halt wall with two covered plates", "walls=12" in wall
            and ok_plates(start, ["iron-1", "copper-1"], "covered", "toc-records.covered")
            and "coal-1=absent" in start, wall + " | " + start)

        # Calibration: four stone furnaces on iron ore, topped up every minute (records-impl.md, section 9)
        cal = f.lua("""
local s = game.surfaces['toc-valley']
local made = 0
storage.toc_cal = {}
for i = 0, 3 do
  local p = s.find_non_colliding_position('stone-furnace', {-1090 + i * 3, -470}, 40, 1)
  local e = p and s.create_entity{name = 'stone-furnace', position = p, force = 'player'}
  if e then
    e.insert{name = 'coal', count = 50}
    e.insert{name = 'iron-ore', count = 50}
    storage.toc_cal[#storage.toc_cal + 1] = e
    made = made + 1
  end
end
rcon.print('furnaces=' .. made)""", mod=True)
        f.command("/toc-wake washery")
        f.run_ticks(15 * 60)
        woke = plates(f, ["iron-1", "copper-1", "coal-1"])
        row("washery wakes: coal-1, iron-1, copper-1 count, near their spot, on land",
            ok_plates(woke, ["iron-1", "copper-1", "coal-1"], "counting"), woke)
        for _ in range(12):
            f.lua("""
for _, e in pairs(storage.toc_cal or {}) do
  if e.valid then
    local src = e.get_inventory(defines.inventory.crafter_input or defines.inventory.furnace_source)
    src.insert{name = 'iron-ore', count = 50 - src.get_item_count('iron-ore')}
    local fuel = e.get_fuel_inventory()
    fuel.insert{name = 'coal', count = 50 - fuel.get_item_count('coal')}
    e.get_inventory(defines.inventory.crafter_output or defines.inventory.furnace_result).clear()
  end
end
local st = game.forces.player.get_item_production_statistics(game.surfaces['toc-valley'])
st.on_flow('copper-plate', 50)
rcon.print('ok')""", mod=True)
            f.run_ticks(MINUTE)
        rate = f.lua(REC + "rcon.print(string.format('%.2f', R.rate('iron-plate')))", mod=True)
        r = float(rate) if rate.replace(".", "").isdigit() else -1
        row("calibration: 4 stone furnaces read 75/min ± 5 %", 71.25 <= r <= 78.75, cal + f" rate={rate}/min")

        beat = f.lua(REC + """
local force = game.forces.player
local radio = storage.radio
local m12 = 0
for _, l in ipairs(radio.log) do if l.id == 'm12' then m12 = m12 + 1 end end
for _, id in ipairs(radio.queue) do if id == 'm12' then m12 = m12 + 1 end end
local p = R.plate('iron-1')
local cs = p.entity and p.entity.valid and p.entity.custom_status
rcon.print('iron-1=' .. p.state .. ' tech=' .. tostring(force.technologies['toc-record-iron-1'].researched)
  .. ' prod=' .. string.format('%.2f', force.recipes['iron-plate'].productivity_bonus)
  .. ' copper-1=' .. R.plate('copper-1').state .. ' m12=' .. m12
  .. ' hover=' .. tostring(cs and cs.label[1]) .. ' diode=' .. tostring(cs and cs.diode == defines.entity_status_diode.green))""",
                     mod=True)
        row("iron-1 beaten: technology, +10 % productivity, m12", "iron-1=beaten" in beat and "tech=true" in beat
            and "prod=0.10" in beat and "diode=true" in beat, beat)
        row("copper-1 beaten by injected production, m12 only once", "copper-1=beaten" in beat and "m12=1" in beat, beat)

        # Emsbach: the player reaches it (m18 heard); Tallyman's Crossing is in the Valley (since
        # 0.10.0), so its plates wait for it to wake
        f.lua("storage.radio.sent.m18 = true rcon.print('ok')", mod=True)
        f.run_ticks(15 * 60)
        wait = plates(f, ["coal-2", "rail-1"])
        f.lua("local E = package.loaded['__the-old-company__/scripts/signals/engine.lua'] "
              "E.force_wake('tallymans-crossing') rcon.print('ok')", mod=True)
        f.run_ticks(15 * 60)
        ems = plates(f, ["coal-2", "rail-1"])
        row("Emsbach: coal-2 and rail-1 wait for Tallyman's, then appear by it, on land",
            "coal-2=absent" in wait and "rail-1=absent" in wait
            and ok_plates(ems, ["coal-2", "rail-1"], "counting", "toc-records.counting"), wait + " | " + ems)
        for _ in range(11):
            f.lua("game.forces.player.get_item_production_statistics(game.surfaces['toc-valley']).on_flow('coal', 1300) rcon.print('ok')",
                  mod=True)
            f.run_ticks(MINUTE)
        m23 = f.lua(REC + """
local radio = storage.radio
local rec = game.forces.player.recipes['toc-grade-coal']
local q = rec and rec.products[1].quality_min
rcon.print('coal-2=' .. R.plate('coal-2').state .. ' m23=' .. tostring(radio.queued.m23 or radio.sent.m23)
  .. ' grade=' .. tostring(rec and rec.enabled) .. ' quality=' .. tostring(q and (q.name or q)))""", mod=True)
        row("the Emsbach plate beaten: m23, uncommon washery recipe", "coal-2=beaten" in m23 and "m23=true" in m23
            and "grade=true" in m23 and "uncommon" in m23, m23)

        found = f.lua(REC + "local a, b = R.count() rcon.print('found=' .. a .. ' beaten=' .. b)", mod=True)
        row("Ledger count", "found=5" in found, found)

        # v0.14.4 (blind round 12: thirty pins and labels round Number One hid the goal's pin): the
        # fifteen plates of Number One Works make one pin and one map label for the site
        f.lua(REC + "for _, r in ipairs(R.LIST) do if r.at == 'number-one' then R.uncover(r.id) end end rcon.print('ok')", mod=True)
        f.run_ticks(6 * MINUTE)
        pins = f.lua(REC + """
local s = game.surfaces['toc-valley']
local function inside(p) return p.x > 2380 and p.x < 2460 and p.y > 380 and p.y < 450 end
local n1, all = 0, 0
for _, t in pairs(game.forces.player.find_chart_tags(s)) do
  if t.icon and (t.icon.type == nil or t.icon.type == 'item') then
    all = all + 1
    if inside(t.position) then n1 = n1 + 1 end
  end
end
local texts = 0
for _, o in pairs(rendering.get_all_objects('the-old-company')) do
  if o.valid and o.type == 'text' and o.render_mode == 'chart' and type(o.text) == 'table'
    and tostring(o.text[1]):find('^toc%-records%.') then
    local tp = o.target and o.target.position
    if tp and inside(tp) then texts = texts + 1 end
  end
end
local shown = 0
for _, r in ipairs(R.LIST) do if R.plate(r.id).shown then shown = shown + 1 end end
local site = R.state().sites['number-one']
rcon.print('n1_pins=' .. n1 .. ' n1_texts=' .. texts .. ' item_pins=' .. all .. ' shown=' .. shown
  .. ' label=' .. serpent.line(site and site.text and site.text.valid and site.text.text) .. ' serial=' .. tostring(storage.pin_serial))""", mod=True)
        # v0.14.5 (signs): the label is the site's name, no figures (the map carries names)
        row("the 15 plates of Number One Works: one pin and one map label for the site (\"Company plates\", no figures), one pin per site in all",
            "n1_pins=1 n1_texts=1" in pins and re.search(r'label=\{"toc-records\.map-site"\}', pins) is not None, pins)
        # and the label stands clear of every site name the map shows (the signs on the map) and of
        # every other site's label
        clear = f.lua(REC + """
local C = R.LABEL_CLEAR
local names, labels, bad = {}, {}, {}
for id, sg in pairs(storage.signs or {}) do
  if sg.chart and sg.entity and sg.entity.valid then names[#names + 1] = {id = id, p = sg.entity.position} end
end
for at, site in pairs(R.state().sites or {}) do
  if site.text and site.text.valid then labels[#labels + 1] = {id = at, p = site.text.target.position} end
end
local function near(a, b) return math.abs(a.x - b.x) < C.x and math.abs(a.y - b.y) < C.y end
for i, l in ipairs(labels) do
  for _, n in ipairs(names) do if near(l.p, n.p) then bad[#bad + 1] = l.id .. '~' .. n.id end end
  for j = i + 1, #labels do if near(l.p, labels[j].p) then bad[#bad + 1] = l.id .. '~' .. labels[j].id end end
end
rcon.print('labels=' .. #labels .. ' names=' .. #names .. ' overlaps=' .. #bad .. ' ' .. table.concat(bad, ','))""", mod=True)
        row("every site's map label clear of the site names on the map and of the other labels",
            "overlaps=0" in clear and "labels=0" not in clear, clear)
        # review of v0.14.4: a site's pin the player takes off the map stays off (it came back every 10 s)
        gone = f.lua(REC + """local site = R.state().sites['number-one']
local had = site.tag ~= nil and site.tag.valid
if had then site.tag.destroy() end
rcon.print('had=' .. tostring(had))""", mod=True)
        f.run_ticks(30 * 60)
        back = f.lua(REC + """local site = R.state().sites['number-one']
local n = 0
for _, t in pairs(game.forces.player.find_chart_tags(game.surfaces['toc-valley'], {{2380, 380}, {2460, 450}})) do
  if t.icon and (t.icon.type == nil or t.icon.type == 'item') then n = n + 1 end
end
rcon.print('pins=' .. n .. ' seen=' .. tostring(site.seen ~= nil) .. ' label=' .. tostring(site.text and site.text.valid))""", mod=True)
        row("Number One's pin taken off the map stays off, its label stays",
            "had=true" in gone and "pins=0 seen=true label=true" in back, gone + " " + back)

        errs = "\n".join(l for l in f.errors().splitlines() if "[toc signals]" not in l)
        row("no Lua errors", not errs.strip(), errs.strip()[:300] or "none in the logs")
    except FactorioError as e:
        row("run", False, str(e)[:400])
    finally:
        if not keep:
            f.stop()

    w = max(len(r[0]) for r in rows)
    print(f"\nCompany records end to end ({time.time() - t0:.0f} s real time)\n")
    for name, res, detail in rows:
        print(f"{name.ljust(w)}  {res}  {detail}")
    failed = [r for r in rows if r[1] == "FAIL"]
    print(f"\n{len(rows) - len(failed)}/{len(rows)} passed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
