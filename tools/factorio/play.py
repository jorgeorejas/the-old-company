"""Blind play: the real game of The Old Company, played turn by turn by someone who sees only
what a player would see (an AI agent, usually).

    python3 -m tools.factorio.play new GAME            # a fresh game; prints the first observation
    python3 -m tools.factorio.play new GAME --chapter act3   # starts at act III (acts I-II done by script)
    python3 -m tools.factorio.play new GAME --chapter act4   # starts at act IV (acts I-III done by script)
    python3 -m tools.factorio.play new GAME --chapter act4-control   # at the furnace offices, the furnace lit
    python3 -m tools.factorio.play new GAME --chapter act4-pad   # by the furnace control, decided: the old launch pad next
    python3 -m tools.factorio.play new GAME --chapter epilogue   # by the ready rocket, Upcast awake: the endings in orbit next
    python3 -m tools.factorio.play act GAME 'ACTIONS'  # ACTIONS: a JSON list (see `help`)
    python3 -m tools.factorio.play look GAME           # the last observation again
    python3 -m tools.factorio.play undo GAME           # forget the last turn
    python3 -m tools.factorio.play help                # the actions, for the player

Each turn runs Factorio headless with a real player (`--test-scenario`, scenario "blind-play" of
the test-only mod), muted, in the game's own folder (.factorio-test/blind/GAME/), so several
games can run side by side. The driver (test mod, blind_play.lua) acts only through the player:
it walks with the keys along the game's pathfinder route, mines by holding the button, crafts,
builds from the cursor, moves items by hand into what opens and is in reach, clicks the mod's
buttons through the mod's own click handler, and waits. Factorio cannot save during a test, so
every turn replays all earlier turns from the start (the game is deterministic); each turn's end
is checked against what it was when first played. Every turn is kept (turns/NNNN.json) and
logged in journal.md; undo drops the last one.
"""
import base64
import json
import os
import re
import shutil
import subprocess
import sys
import time
import zlib
from pathlib import Path

from .server import MOD_DIR, MOD_NAME, MODS_ON, TEST_MOD_DIR, TEST_MOD_NAME, binary, data_dir, place_maps

SCENARIO = f"{TEST_MOD_NAME}/blind-play"
CAP_SECONDS = 600          # one turn: at most 10 minutes of game time
FIRST_TURN = [{"do": "wait", "seconds": 2}]

HELP = """\
THE OLD COMPANY: BLIND PLAY
You are the player. You see what is on your screen, one turn at a time; each turn you give a
list of actions and the game plays them out in real game time, then shows you the screen again.

You start as a person would: the game just began, the start guide and Morwen's radio talk to you
on the screen, an arrow by your character and pins on your map point the way. You start with
what Factorio's own crash site gives every new game (a burner mining drill, a stone furnace, a
few iron plates and some wood: see your inventory); nothing else is given to you. The commands
(whoever runs you types these):
  python3 -m tools.factorio.play new GAME | act GAME 'ACTIONS' | look GAME | undo GAME | help

Coordinates are tiles: x grows to the east, y grows to the SOUTH (north is -y).
Actions are a JSON list. They run in order; if one fails, the rest of the turn is skipped (what
comes after usually needed it) and you are told why ("FAIL") and which actions were not played.
To go on after a failure, add "stop_on_fail": false to the action that may fail: its failure is
reported and the next action runs (a "wait" after a "build" that may not fit, say). Lines marked
"note" are things you notice that don't stop the turn (taking from something empty, say). A turn
stops after 10 minutes of game time.

  {"do": "walk", "to": [x, y]}                 walk there (finds a way round trees, buildings, forests
       and cliffs, heading part of the way first when it must; takes real time). If the spot is
       water you walk to the nearest land. Caught in a pocket (between trees or buildings), you go
       back the way you came to a spot with room and find another way. If you can't get there you
       are told where you got to. Aboard a space platform your character waits in the hub: walk
       moves your view straight there instead.
  {"do": "mine", "at": [x, y], "seconds": 20}  walk up and mine by hand what is there: ore, stone,
                                               coal, a tree, a rock, or one of your own buildings.
       or "count": 10 instead of seconds (stop after that many items). Ore with neither: 10 s.
       You walk close enough to reach it (ore: within your ore reach, shown under "You are at").
  {"do": "recipes"}                            open the crafting menu (E): every recipe you know and
       can make by hand, by group, with what goes in, how long it takes and how many you can make
       now (* = you lack ingredients); then the ones only a machine makes, with the machines
       (bread: made in a stone furnace...). Every screen also lists recipes you learnt since last
       turn, with the machines for those you can't make by hand.
  {"do": "craft", "recipe": "stone-furnace", "count": 2}      queue a hand craft (it takes time;
       crafting goes on while you do other things). Add "wait": true to wait until these are done
       (the queue is crafted in order, so whatever you queued before them comes first). "count"
       is crafts: a craft of transport belts makes 2. Add "front": true to craft these first: like
       a player, you cancel what is queued, queue these, and queue the rest again in order (what was
       half made starts over). Every screen shows the queue: what, how many, and how long until each
       is done.
  {"do": "cancel-craft", "recipe": "iron-gear-wheel", "count": 10}   take crafts out of your
       queue, the last ones first (no recipe: everything; no count: all of that recipe); the
       ingredients come back to you.
  {"do": "build", "item": "stone-furnace", "at": [x, y], "dir": "north"}   walk up and build from
       your hand (stepping aside first if you stand on the spot). dir: north (default), east,
       south, west. An offshore pump's dir is the side the water is on: the screen lists the
       shore ("Shore") and where a pump fits; if it doesn't fit, you are told the nearest place.
       An inserter's dir is the side it takes FROM: dir north takes from the tile north of it
       (y - 1) and drops on the tile south (y + 1); dir east takes from x + 1, drops on x - 1.
       Building one (and hovering it) always says which side and tile it takes from and drops
       into, and what is there. A mining drill's dir is the side it drops what it mines on: the
       build and its info box say the tile and what is there (a furnace, a belt, or the ground).
       An electric pole's build says which poles its wire joined (or the nearest one, if none)
       and its network; its info box lists its wires, and anything electric says which network
       it is on and whether power flows in it. A pump's dir is the way it pumps: it lets fluid
       out on that side. An assembling machine or chemical plant takes "recipe": NAME too (chosen
       in its window right after building, then turned to dir): one without a recipe doesn't turn.
       While you still ride a cargo pod, every action but looking, waiting, the mod's buttons
       and research holds until it lands, and says so. A question of Morwen's asked during a
       turn stops the turn, so you can answer it.
       Rails: "item": "rail" lays a straight rail (dir north = a north-south rail, east = east-west,
       northeast / southeast = diagonal); add "piece": "curved-rail-a" | "curved-rail-b" |
       "half-diagonal-rail" (and a dir) to lay a bend piece by piece (3, 3 and 2 rail). A
       locomotive or a wagon goes on the rails (dir: the way it faces). A rail signal, chain signal
       or train stop stands beside a rail, on the right-hand side of the way the trains it is for
       travel: its "dir" is that way of travel (dir north beside a north-south rail = on its east
       side); leave dir out and the game turns it to the side you put it on, and the build says
       which way of travel it is for. If it doesn't fit you are told why (what is in the way, or
       the side it belongs on) and where it fits for that way of travel. A train stop's centre
       stands 2 tiles from the rail's centre line, a signal's 1.5.
  {"do": "rail", "from": [x, y], "to": [x, y]}  drag the rail planner from one spot to another,
       as in the game: it plans the track (straight where it can, round bends with curved and
       half-diagonal pieces where it must, round water, cliffs and buildings), then you walk
       along it laying each piece within your reach and mining the trees and rocks in its way,
       in real time. It takes the rail from your inventory (bends cost more: 3 a curve, 2 a
       half-diagonal), and is refused with the reason if you have too few, or if there is no way
       through. "from" by the free end of a track carries that track on ("from" left out: where
       you stand); "to" by the free end of another joins them. "from" or "to" on the middle of a
       track (within 3 tiles of it) branches off it or joins it there with a switch. If the track
       laid does not join a track by "from" or "to", you are told so, with where it ends and
       where the nearest rail of that track is. Where "to" itself can't be reached
       (water), the track goes as near as it can and says so. A long line: lay it in legs of a
       few hundred tiles (a turn is at most 10 minutes).
  {"do": "rotate", "at": [x, y]}               turn a building (add "reverse": true for the other way)
  {"do": "insert", "item": "coal", "count": 5, "into": [x, y]}  put items into a building by hand
       (into the slot the game picks; or say "slot": "fuel" | "input"). No count: all you have.
       If only some fit, or the slot is full, what fits goes in and you get a note.
  {"do": "take", "from": [x, y], "item": "iron-plate", "count": 50}  take items out by hand
       (no item: everything in its output; no count: all of it). Nothing there, or your
       inventory being full, is only a note.
  {"do": "set-recipe", "at": [x, y], "recipe": "engine-unit"}   choose what an assembling
       machine (or a chemical plant) makes, in its window: a recipe you know that the machine
       can make ("none" clears it; what the old recipe left in it comes back to you). Opening a
       machine with no recipe lists what it can make. A furnace has no recipe to choose: it
       smelts what you put in. Then insert the ingredients (or feed it with inserters) and take
       the products out.
  {"do": "open", "at": [x, y]}                 open a building's window (you then see what is in it:
       a machine's recipe, what goes in and out, how far it is, its slots; a pipe, boiler, engine
       or pump's fluid and its connection points: the tile each one joins, and what is joined
       there or "NOT CONNECTED"). Something with no window shows its info box instead.
  {"do": "hover", "at": [x, y]}                point the mouse at something on the screen: you see
       its info box (name, state, recipe with what goes in and what comes out, contents, fluid
       and connection points, where an inserter takes from and drops into). The
       mouse rests on it for a tick; every info box you hover in a turn is shown, in order.
  {"do": "close"}                              close the open window, and the mod's windows (radio,
       map) as their "x" would
  {"do": "research", "tech": "automation"}     choose research: it goes at the end of the research
       queue (labs with science packs work on the first), with whatever it needs that isn't
       researched or queued yet going in before it, as the research screen does. Add "front": true
       to put it (or move it, if it is queued already) at the front of the queue. Nothing else adds
       to the queue; the screen shows it every turn. Technologies "done by itself" (steel axe:
       make 50 steel plates) need no labs and finish when you do what they ask, whatever the labs
       are on.
  {"do": "cancel-research", "tech": "lamp"}    take it out of the queue (and what needs it)
       "tech" takes the name the game shows too ("Company bakery").
  {"do": "research-list"}                      show the research list in full this turn, each
       technology with its name for "tech"
  {"do": "click", "button": "NAME"}            click a button on the screen, by the name shown
       as (button: NAME) in the observation. Add "right": true for a right click.

  Circuit network (red and green wires come with the circuit network research; they cost nothing):
  {"do": "wire", "from": [x, y], "to": [x, y], "color": "red"}   join two things with a wire, as
       with the wire in your hand: you walk up to (within reach of) the first, then the second. The
       wire only stretches so far (each thing's wire reach; put a pole in between). "color": red,
       green, or copper (a copper cable between two electric poles: it uses 1 copper cable). A
       decider or arithmetic combinator has an input side and an output side: add "from_side" /
       "to_side": "input" or "output". {"do": "unwire", ...} cuts it (no color: every wire there).
       Hovering shows every wire (what is at its other end) and the signals on each network.
  {"do": "set-condition", "at": [x, y], "condition": {"signal": "coal", "op": ">", "value": 100}}
       what its window lets you set once a red or green wire is connected to it: an inserter,
       belt, pump, lamp, train stop, rail signal, mining drill... works (is lit, is open...) only
       while the condition holds. op: > < = >= <= !=; "signal2": NAME instead of a value compares
       two signals; signals are items, fluids or virtual signals (signal-A, or just A).
       "condition": false stops it reading one.
  {"do": "set-signals", "at": [x, y], "signals": [{"signal": "coal", "count": 50}]}   what a
       constant combinator sends ("on": false switches it off).
  {"do": "set-combinator", "at": [x, y], "conditions": [{"signal": "coal", "op": ">", "value": 50}],
       "outputs": [{"signal": "signal-A", "value": 1}]}   a decider combinator (an output can
       take "copy_count": true: the count on its input; a second condition with "and": true must
       hold too). An arithmetic combinator: "left": SIGNAL or N, "op": "*", "right": SIGNAL or N,
       "output": SIGNAL.

  Trains:
  {"do": "rename", "at": [x, y], "name": "Coal pickup"}   name a train stop
  {"do": "schedule", "at": [x, y], "stops": [{"station": "A", "wait": [{"type": "full"}]},
       {"station": "B", "wait": [{"type": "time", "seconds": 30}]}]}   a train's schedule, in its
       locomotive's window (in reach). Wait types: time and inactivity ("seconds"), full, empty,
       item_count / fluid_count / circuit (with "signal", "op", "value"), passenger_present,
       passenger_not_present; "and": true joins a condition to the one before it.
       "at" a space platform's hub: the platform's schedule, as its hub window sets it; the stops
       are planets (e.g. {"station": "nauvis"}).
  {"do": "auto", "at": [x, y]} / {"do": "manual", "at": [x, y]}   set the train going on its
       schedule (it needs fuel in a locomotive: "insert" coal), or stop it taking orders.
  {"do": "ride", "at": [x, y]}  get on (a locomotive: you drive; a wagon: a passenger; a rocket silo
       with its rocket ready: you get in and press Launch in its window, to your space platform);
  {"do": "drive", "seconds": 5, "dir": "forward" | "reverse" | "brake", "turn": "left" | "right"}
       drive the train you are driving in manual mode ("forward" is the way the locomotive you sit
       in faces, as W in the game; "reverse" backwards from it); {"do": "leave"} get off. While you
       ride you can't walk; a train on its schedule takes you with it ("wait").
  {"do": "land"}   aboard a space platform in orbit: Drop to a planet (the game's button in the
       remote view's surfaces list); a pod takes you down to the planet below (the Valley: beside the
       old launch pad). Back up is a rocket:
       "ride" by a silo with its rocket ready.
       The screen lists the trains in view: what each is doing, its schedule, cargo and fuel.

  {"do": "map"}                                look at the map (M): named places, ore fields,
       pins. "radius": 400 by default (tiles around you). (The Company's survey map, the picture
       in the radio's "Map" window, is told in words whenever that window is on the screen.)
  {"do": "wait", "seconds": 60}                let time pass
  {"do": "look"}                               do nothing, just look

On the screen, a building says when a fluid connection of it may be a mistake (with the tile
something has to be on): a fluid box with nothing joined to it at all, or, on a machine, a box
its recipe needs a fluid in that is empty. A pipe joined on one side or none is a loose pipe end.

Things you will want: names are the game's internal ones (iron-plate, stone-furnace, coal...),
shown next to every item and building in the observation and in the crafting menu ("recipes").
Hand mining, crafting, smelting and walking take the same time as for a person at the keyboard.

Example turn:
  [{"do": "mine", "at": [-890, -300], "count": 10},
   {"do": "craft", "recipe": "stone-furnace", "count": 1, "wait": true},
   {"do": "build", "item": "stone-furnace", "at": [-886, -300]},
   {"do": "insert", "item": "coal", "count": 5, "into": [-886, -300]}]
"""

# ---------------------------------------------------------------------------
# Locale: LocalisedStrings into English, from the game's and the mods' .cfg files
# ---------------------------------------------------------------------------
_LOCALE = None


def _game_data():
    return binary().parents[1] / "data"


def _load_cfg(path, table):
    section = ""
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith(("#", ";")):
            continue
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
            continue
        if "=" in line:
            k, v = line.split("=", 1)
            table[f"{section}.{k}" if section else k] = v


def locale():
    global _LOCALE
    if _LOCALE is None:
        t = {}
        gd = _game_data()
        for sub in ["core", "base", "elevated-rails", "quality", "space-age", "recycler"]:
            for f in sorted((gd / sub / "locale" / "en").glob("*.cfg")):
                _load_cfg(f, t)
        for f in sorted((MOD_DIR / "locale" / "en").glob("*.cfg")):
            _load_cfg(f, t)
        for f in sorted((TEST_MOD_DIR / "locale" / "en").glob("*.cfg")) if (TEST_MOD_DIR / "locale").exists() else []:
            _load_cfg(f, t)
        _LOCALE = t
    return _LOCALE


def _name_of(kind, name):
    L = locale()
    for k in ([f"{kind}-name.{name}"] + ([f"entity-name.{name}", f"equipment-name.{name}", f"fluid-name.{name}"] if kind == "item" else [])):
        if k in L:
            return resolve(L[k])
    return name.replace("-", " ").capitalize()


def _plural(text, params):
    def rep(m):
        n = m.group(1)
        try:
            v = int(float(params[int(n) - 1]))
        except (ValueError, IndexError):
            v = 0
        for opt in m.group(2).split("|"):
            cond, _, out = opt.partition("=")
            conds = cond.split(",")
            for c in conds:
                c = c.strip()
                if c == "rest" or (c.isdigit() and int(c) == v) or (c.startswith("ends in ") and str(v).endswith(c[8:])):
                    return out
        return ""
    return re.sub(r"__plural_for_parameter__(\d+)__\{(.*?)\}__", rep, text)


def _rich(text):
    text = re.sub(r"\[(item|entity|technology|recipe|fluid|tile)=([^\],]+)[^\]]*\]",
                  lambda m: _name_of(m.group(1), m.group(2)), text)
    text = re.sub(r"\[/?(color|font)[^\]]*\]", "", text)
    # a map link (a gps tag, clicked in the chat): its place, as the game's tooltip shows it (v0.14.1)
    text = re.sub(r"\[gps=(-?[\d.]+),(-?[\d.]+)(?:,[^\]]*)?\]", lambda m: f"[{m.group(1)}, {m.group(2)}]", text)
    text = re.sub(r"\[(img|virtual-signal|special-item|gps)=[^\]]*\]", "", text)
    return text


def resolve(ls):
    """A LocalisedString (as JSON from the game) into English."""
    if ls is None:
        return ""
    if isinstance(ls, (int, float)):
        return str(ls) if not float(ls).is_integer() else str(int(ls))
    if isinstance(ls, str):
        return _rich(_macros(ls))
    if isinstance(ls, dict):  # an empty table comes back as {}
        return ""
    if not ls:
        return ""
    key, params = ls[0], ls[1:]
    if key == "":
        return "".join(resolve(p) for p in params)
    if key == "?":
        for p in params:
            r = resolve(p)
            if r and not r.startswith("Unknown key"):
                return r
        return ""
    L = locale()
    if key not in L:
        return f"Unknown key: \"{key}\""
    vals = [resolve(p) for p in params]
    if key == "toc-ui.ask-you" and vals and not vals[0].strip():
        vals[0] = "You"  # the player's name: a headless test player has none
    text = _plural(L[key], vals)
    for i, v in enumerate(vals, 1):
        text = text.replace(f"__{i}__", v)
    return _rich(_macros(text)).replace("\\n", "\n")


def _macros(text):
    text = re.sub(r"__(ENTITY|ITEM|TILE|FLUID|TECHNOLOGY|RECIPE)__([a-z0-9_-]+)__",
                  lambda m: _name_of(m.group(1).lower(), m.group(2)), text)
    text = re.sub(r"__(ALT_)?CONTROL(_MOVE)?__([a-z0-9_-]+)__", lambda m: f"[{m.group(3)}]", text)
    text = re.sub(r"__CONTROL_STYLE_(BEGIN|END)__", "", text)
    return text


# ---------------------------------------------------------------------------
# Rendering the observation
# ---------------------------------------------------------------------------
def _clock(tick):
    s = tick // 60
    return f"{s // 3600}:{s // 60 % 60:02d}:{s % 60:02d}"


def _p(pos):
    x, y = pos
    f = lambda v: str(int(v)) if float(v).is_integer() else f"{v:.1f}"
    return f"[{f(x)}, {f(y)}]"


def tech_ids(actions):
    """"tech" by the name the game shows ("Company bakery") becomes its internal name
    (toc-company-bakery), as the research screen would find it (round 7 had to guess)."""
    L = locale()
    names = {}
    for k, v in L.items():
        if k.startswith("technology-name."):
            names.setdefault(resolve(v).strip().casefold(), k[len("technology-name."):])
    for a in actions or []:
        if isinstance(a, dict) and a.get("do") in ("research", "cancel-research", "research-cancel") and isinstance(a.get("tech"), str):
            t = a["tech"]
            if not re.fullmatch(r"[a-z0-9_-]+", t) or t.casefold() in names:
                hit = names.get(t.strip().casefold())
                if hit:
                    a["tech"] = hit
    return actions


def render(o, prev=None, full_research=False):
    """The observation in words. prev: the text of the turn before, so that what stands unchanged
    on the screen turn after turn (the radio's earlier messages, the research list) is said once,
    not again every turn."""
    names = o.get("names") or {}

    def nm(kind, name):
        ls = names.get(f"{kind}:{name}")
        r = resolve(ls) if ls is not None else _name_of(kind, name)
        if r.startswith("Unknown key"):
            r = _name_of(kind, name)
        return f"{r} ({name})"

    out = []
    w = out.append

    def part(label, f):
        # one part of the screen that can't be shown doesn't take the rest with it
        try:
            f()
        except Exception as e:  # noqa: BLE001 - a harness bug must not cost the player the turn
            w(f"  (could not show {label}: {type(e).__name__}: {e})")

    w(f"=== Turn {o['turn'] - 1} · game time {_clock(o['tick'])} ===")
    if o.get("kit"):
        w(f"(harness check: this game started with the kit \"{o['kit']}\"; it is not an honest game)")
    if o["turn"] > 1:
        w("")
        w("What happened:")
        for r in o.get("results") or []:
            w(("  note  " if r.get("warn") else "  ok    " if r["ok"] else "  FAIL  ") + r["text"])
        if not o.get("results"):
            w("  (nothing)")
        if o.get("stopped"):
            w(f"  The turn stopped: {o['stopped']}.")
    if o.get("unreadable"):
        w("")
        for u in o["unreadable"]:
            w(f"(could not read {u['what']}: {u['err']})")
    pl = o.get("player") or {}
    if pl:
        w("")
        tile = (o.get("view") or {}).get("tile")
        # riding, the tile is the one under the vehicle (a train on the viaduct is over water): v0.14.1
        if pl.get("riding"):
            where = f", riding the {nm('entity', pl['riding'])}" + (f" (over {nm('tile', tile)})" if tile else "")
        else:
            where = f", standing on {nm('tile', tile)}" if tile else ""
        # aboard a platform (no character, the hub's view) the game's reach is unbounded: v0.14.1
        reach = "" if pl['reach'] > 1e6 else f". Reach {pl['reach']:g} tiles (ore {pl['resource_reach']:g})"
        w(f"You are at {_p(pl['pos'])}" + where + reach + ".")
    said = set()  # what the chat said this turn: the radio window shows the same words again

    def chat():
        heard = o.get("heard") or []
        ev = o.get("events") or []
        if heard or ev:
            w("")
            w("New in the chat:")
            seen = set()
            for h in sorted(heard + ev, key=lambda h: h["tick"]):
                text = resolve(h["msg"])
                if (h["tick"], text) in seen:
                    continue  # one line, one time
                seen.add((h["tick"], text))
                said.add(_bare(text))
                w(f"  [{_clock(h['tick'])}] " + text.replace("\n", "\n      "))

    part("the chat", chat)

    def victory():
        # the victory screen (v0.14.4): the game's own window over everything, the turn it comes
        v = o.get("ending")
        if v:
            info = v.get("info") or {}
            w("")
            w(f"THE VICTORY SCREEN, over everything, at {_clock(v['tick'])}:")
            if info.get("title") is not None:
                w(f"  {resolve(info['title'])}")
            if info.get("message") is not None:
                w("  " + resolve(info["message"]).replace("\n", "\n  "))
            for b in info.get("bullet_points") or []:
                w(f"    - {resolve(b)}")
            if info.get("final_message") is not None:
                w("  " + resolve(info["final_message"]))
            w("  Buttons: \"Continue\" (you play on, in free play)." if v.get("ok") is not False
              else "  (the game could not show it: see the log)")
        elif o.get("won"):
            w("")
            w(f"(You won at {_clock(o['won']['tick'])}: the victory screen came then; you are playing on.)")

    part("the victory screen", victory)

    def screen():
        # screen GUI
        w("")
        w("On the screen:")
        any_gui = False
        for root in o.get("gui") or []:
            for el in root["children"]:
                any_gui = True
                w(f"  ({el.get('name') or el['type']}, {root['root']})")
                _gui(el, 2, w, said)
        if not any_gui:
            w("  (no windows)")
        if o.get("arrow"):
            a = o["arrow"]
            w(f"  An arrow next to your character points {a['compass']} ({a['degrees']}° clockwise from north).")
        if o.get("opened"):
            _opened(o["opened"], w, nm, "Open window")
        hv = o.get("hovered") or []
        if isinstance(hv, dict):
            hv = [hv]
        shown = []
        if o.get("opened"):
            shown.append(_hover_key(o["opened"]))
        last = {}  # the lines last shown for each building hovered this turn
        for h in hv:
            k = _hover_key(h)
            if shown and shown[-1] == k:
                continue  # the same info box again (hovered twice, or the open window itself): shown once
            shown.append(k)
            title = f"Under your mouse at {_clock(h['tick'])}" if h.get("tick") else "Under your mouse"
            lines = []
            _opened(h, lines.append, nm, title)
            who = (h.get("name"), json.dumps(h.get("pos")))
            before = last.get(who)
            last[who] = lines
            if before is None:
                out.extend(lines)
                continue
            # the same building hovered again this turn (v0.14.4, round 12: on Upcast the thrusters'
            # info box came out twice): only what changed since, under one line
            changed = [l for l in lines[2:] if l not in before[2:]]
            # the first line holds the facing and the status ("— working"): a change there is shown too
            head = lines[1].split(": ", 1)[-1] if len(lines) > 1 else ""
            if head != (before[1].split(": ", 1)[-1] if len(before) > 1 else ""):
                changed.insert(0, f"  now: {head}")
            w("")
            w(f"{title}: the same {nm('entity', h['name'])} at {_p(h['pos'])} again"
              + (", and only this changed:" if changed else ", unchanged."))
            out.extend(changed)

    part("the windows on the screen", screen)

    def inventory():
        # inventory
        w("")
        inv = o.get("inventory") or []
        if "inventory" in o:
            w("Inventory: " + (", ".join(f"{i['count']} {nm('item', i['name'])}" for i in inv) if inv else "empty"))
        if o.get("cursor"):
            w(f"In your hand: {o['cursor']['count']} {nm('item', o['cursor']['name'])}")
        _crafting(o.get("crafting"), w, nm)
        new = o.get("new_recipes") or []
        if new:
            w("")
            w("New recipes you know now: " + ", ".join(nm("recipe", r["name"]) + ("" if r.get("hand") else
                " [not by hand: made in " + (", ".join(nm("entity", m) for m in r.get("machines") or []) or "a machine") + "]")
                                                      for r in new))
        if o.get("recipes") is not None:
            _recipes(o["recipes"], w, nm)
            _machine_recipes(o.get("machine_recipes") or [], w, nm)

    part("your inventory", inventory)

    def research():
        # research
        if "research" not in o:
            return  # (said above: could not read it)
        R = o.get("research") or {}
        w("")
        q = R.get("queue") or []
        if R.get("current"):
            w(f"Research: {nm('technology', R['current']['name'])}, {R['current']['progress']}% done"
              + (f"; queued after it: {', '.join(nm('technology', n) for n in q[1:])}" if len(q) > 1 else "; nothing queued after it"))
        else:
            w("Research: none chosen (the research queue is empty; labs stand idle).")
        if any(t.get("trigger") for t in R.get("available") or []):
            w("  (Only what you choose goes in the queue. Technologies marked \"done by itself\" below finish without labs"
              " when you do what they ask.)")
        av = R.get("available") or []

        def tname(n):
            shown = nm("technology", n)
            return f"{shown} (\"tech\": \"{n}\")" if full_research and shown != n else shown
        if av:
            w("  You can research now:")
            for t in av:
                if t.get("trigger"):
                    what = t.get("trigger_item") or t.get("trigger_entity") or ""
                    cnt = f"{t['trigger_count']} " if t.get("trigger_count") else ""
                    k = "item" if t.get("trigger_item") else "entity"
                    verb = {"craft-item": "make", "mine-entity": "mine", "build-entity": "build", "craft-fluid": "make",
                        "capture-spawner": "capture", "send-item-to-orbit": "launch", "create-space-platform": "create a space platform",
                        "scripted": "do what the story asks"}.get(t["trigger"], t["trigger"].replace("-", " "))
                    w(f"    {tname(t['name'])}: done by itself when you {verb}"
                      + (f" {cnt}{nm(k, what)}" if what else ""))
                else:
                    ing = " + ".join(f"{i['amount']} {nm('item', i['name'])}" for i in t.get("ingredients", []))
                    w(f"    {tname(t['name'])}: {t['units']} × ({ing}), {t['seconds']:g} s each")
        if R.get("locked"):
            w("  Locked (shown greyed out): " + ", ".join(nm("technology", n) for n in sorted(R["locked"])))

    part("the research", research)

    def pins():
        # pins and alerts
        tags = o.get("tags") or []
        if tags:
            w("")
            w("Pins on your map:")
            for t in tags:
                icon = f" icon {t['icon']}" if t.get("icon") else ""
                text = f" \"{t['text']}\"" if t.get("text") else ""
                w(f"  at {_p(t['pos'])}{text}{icon}: {t['distance']} tiles {t['compass']} of you")
        if o.get("corpses"):
            w("")
            w("Your corpses (what you carried when you died; open one to take it back):")
            for c in o["corpses"]:
                where = (f"{c['distance']} tiles {c['compass']} of you" if c.get("distance") is not None
                         else f"on {c['surface']}")
                w(f"  at {_p(c['pos'])}: {c['items']} items, {where}")
        if o.get("alerts"):
            w("")
            w("Alerts:")
            for a in o["alerts"]:
                w(f"  {a['type']}" + (f": {nm('entity', a['entity'])} at {_p(a['pos'])}" if a.get("entity") else "")
                  + (f" — {resolve(a['message'])}" if a.get("message") else ""))

    part("the pins and alerts", pins)
    part("what is around you", lambda: _view(o.get("view") or {}, w, nm))
    if o.get("map"):
        part("the map", lambda: _map(o["map"], w, nm))
    if prev:
        out = _unchanged(out, prev, keep_research=full_research)
    return "\n".join(out)


def _crafting(cq, w, nm):
    """The crafting queue, every turn: what, how many, how long until each is done."""
    if cq is None:
        return
    q = cq.get("queue") or []
    if not q:
        w("Crafting: nothing (your crafting queue is empty)")
        return
    parts = []
    for c in q:
        if c.get("item"):
            what = f"{c.get('items', c['count']):g} {nm(c.get('item_type') or 'item', c['item'])}"
            if c.get("items", c["count"]) != c["count"]:
                what += f" ({c['count']} crafts)"
        else:
            what = f"{c['count']} {nm('recipe', c['recipe'])}"
        if c.get("seconds") is not None:
            what += f", {c['seconds']:g} s" + (f" (done {c['done_in']:g} s from now)" if len(q) > 1 and c.get("done_in") is not None else "")
        parts.append(what)
    w("Crafting (in this order): " + "; ".join(parts) + (f" — all done in {cq['seconds']:g} s" if cq.get("seconds") is not None and len(q) > 1 else ""))


# Windows whose lines are never folded into "unchanged": what the player is told to do next.
NEVER_FOLD = ("(toc_goals,", "(toc_guide,", "(toc_ledger,")


def _windows(lines):
    """Each window on the screen (a line "  (name, root)") with its lines, by name."""
    out, cur = {}, None
    sec = None
    for l in lines:
        if l and not l.startswith(" "):
            sec = l
            cur = None
            continue
        if sec == "On the screen:" and l.startswith("  (") and not l.startswith("   "):
            cur = l
            out[cur] = []
        elif cur is not None:
            out[cur].append(l)
    return out


def _unchanged(out, prev, keep_research=False):
    """Long runs of screen lines that were on the last screen too, in the same place of the same
    window, become one line saying so. The act goals and the start guide are never folded (round 7
    saw a changed goals line folded away as unchanged)."""
    old = set(prev.splitlines())
    old_win = _windows(prev.splitlines())
    lines = "\n".join(out).split("\n")
    res = []
    i = 0
    section = None
    window, w_start = None, 0
    while i < len(lines):
        l = lines[i]
        if l and not l.startswith(" "):
            section = l
            window = None
        if section == "On the screen:" and l.startswith("  (") and not l.startswith("   "):
            window, w_start = l, i
        # the research list, when it is the same as last turn (unless asked for in full)
        if l == "  You can research now:" and l in old and not keep_research:
            j = i + 1
            while j < len(lines) and lines[j].startswith("    "):
                j += 1
            block = lines[i + 1:j]
            if block and all(b in old for b in block):
                res.append(f"  You can research now: the same {len(block)} as on your last screen")
                i = j
                continue
        if section == "On the screen:" and window and window.strip().startswith(NEVER_FOLD):
            res.append(l)
            i += 1
            continue
        if (section == "On the screen:" and window and window.strip().startswith("(toc_radio,") and window in old_win
                and l != window and l.startswith("    ") and "(button:" not in l):
            # the radio window: only its new messages (round 9 read all twenty-odd on every
            # screen with the window open); the ones from the last screen become one line
            seen = set(old_win[window])
            j = i
            while j < len(lines) and lines[j].startswith("    ") and "(button:" not in lines[j] and lines[j] in seen:
                j += 1
            if j - i >= 2:
                res.append(lines[i][:len(lines[i]) - len(lines[i].lstrip())]
                           + f"(… {j - i} lines of earlier messages, as on your last screen)")
                i = j
                continue
        if section == "On the screen:" and window and window in old_win and l != window:
            # the same line in the same place of the same window, line by line
            j = i
            prev_lines = old_win[window]
            start = i - w_start - 1
            while (j < len(lines) and lines[j].startswith("    ") and "(button:" not in lines[j]
                   and 0 <= start + (j - i) < len(prev_lines) and prev_lines[start + (j - i)] == lines[j]):
                j += 1
            if j - i >= 6:
                res.extend(lines[i:i + 2])
                res.append(lines[i][:len(lines[i]) - len(lines[i].lstrip())]
                           + f"(… and {j - i - 2} more lines as on your last screen, unchanged)")
                i = j
                continue
        res.append(l)
        i += 1
    return res


def _bare(text):
    """A chat line without the speaker's name and colours: to know the radio window's words again."""
    return re.sub(r"\s+", " ", text.split(": ", 1)[-1]).strip()


_PROPS = {
    "lamp": "A Company signal lamp", "shaft": "A mine shaft's mouth", "stationboard": "A station board",
    "lever-pulled": "A lever, pulled over", "lever-back": "A lever, back in the frame",
    "numberplate": "A lever number plate on a stake", "footing-3x3": "A concrete footing (3 x 3), its bolts bare",
    "footing-2x1": "A concrete footing (2 x 1), its bolts bare", "coil": "A coil of cable",
    "ship-collier": "A collier (a ship) alongside", "ship-tanker": "A tanker (a ship) alongside",
    "ore-hold": "An ore hold", "dial": "A dial",
}


def _colour(c):
    if not c:
        return "(a colour)"
    r, g, b = c[0], c[1], c[2]
    if g > 0.6 and r < 0.5:
        return "green"
    if r > 0.8 and g < 0.35:
        return "red"
    if r > 0.8 and g >= 0.35:
        return "amber"
    return "a dim colour"


def _prop_words(prop):
    if prop.startswith("leverframe-"):
        return f"A lever frame with {prop.split('-')[1]} levers"
    return _PROPS.get(prop, f"A drawn {prop.replace('-', ' ')}") + " drawn"


def _hover_key(d):
    d = {k: v for k, v in d.items() if k != "tick"}
    return json.dumps(d, sort_keys=True)


def _recipes(lst, w, nm):
    w("")
    w("Crafting menu (E): what you can make by hand, by group as the menu shows it"
      " (\"craft\" takes the name in brackets; * = you lack ingredients for even one):")
    group = None
    for r in lst:
        if r["group"] != group:
            group = r["group"]
            w(f"  {nm('item-group', group)}:")
        ins = " + ".join(f"{i['amount']:g} {nm(i['type'], i['name'])}" for i in r["ingredients"]) or "nothing"
        outs = r.get("products") or []
        out = ""
        if not (len(outs) == 1 and outs[0]["name"] == r["name"] and outs[0]["amount"] == 1):
            out = " → " + " + ".join(f"{i['amount']:g} {nm(i['type'], i['name'])}" for i in outs)
        mark = "*" if not r.get("can") else " "
        can = f"; you can make {r['can']}" if r.get("can") else ("; lacking " + ", ".join(r["lacking"]) if r.get("lacking") else "")
        w(f"   {mark}{nm('recipe', r['name'])}: {ins}{out}, {r['seconds']:g} s{can}")
    if not lst:
        w("  (nothing)")


def _machine_recipes(lst, w, nm):
    if not lst:
        return
    w("")
    w("Recipes you know that only a machine makes (not in the crafting menu; the Factoriopedia shows where each is made):")
    barrels = [r for r in lst if r["name"].endswith("-barrel") and "barrel" in {i["name"] for i in r["ingredients"] + (r.get("products") or [])}]
    if len(barrels) > 3:
        lst = [r for r in lst if r not in barrels]
        names = sorted({r["name"].removeprefix("empty-").removesuffix("-barrel").replace("-", " ") for r in barrels})
        w(f"    Filling and emptying barrels ({len(barrels)} recipes: {', '.join(names)}), 0.2 s; made in "
          + ", ".join(nm("entity", m) for m in barrels[0]["machines"]))
    for r in lst:
        ins = " + ".join(f"{i['amount']:g} {nm(i['type'], i['name'])}" for i in r["ingredients"]) or "nothing"
        outs = " + ".join(f"{i['amount']:g} {nm(i['type'], i['name'])}" for i in r.get("products") or [])
        w(f"    {nm('recipe', r['name'])}: {ins} → {outs}, {r['seconds']:g} s; made in "
          + ", ".join(nm("entity", m) for m in r["machines"]))


def _flat_caps(el):
    """Every caption under a GUI element, in order (labels, progress bars), as one line."""
    out = []
    if el.get("type") == "progressbar":
        out.append(f"{int((el.get('value') or 0) * 100)}%")
    elif el.get("caption") is not None and el.get("type") not in ("button", "sprite-button"):
        c = resolve(el["caption"])
        if c:
            out.append(c)
    for c in el.get("children") or []:
        out.extend(_flat_caps(c))
    return out


def _ledger_table(el, depth, w):
    """The Company Ledger's table, one line per plate: its name, the Company's figure, yours, and
    its button (round 8 asked for the plates and figures in the text view)."""
    pad = "  " * depth
    rows, order = {}, []
    for c in el.get("children") or []:
        m = re.match(r"toc_ledger_(icon|name|fig|you|show)_(.+)$", c.get("name") or "")
        if not m:
            continue
        part, rid = m.group(1), m.group(2)
        if rid not in rows:
            rows[rid] = {}
            order.append(rid)
        rows[rid][part] = c
    for rid in order:
        r = rows[rid]
        bits = []
        if r.get("name"):
            bits.append(" ".join(_flat_caps(r["name"])))
        if r.get("fig"):
            bits.append(" ".join(_flat_caps(r["fig"])))
        if r.get("you"):
            bits.append("you: " + " · ".join(_flat_caps(r["you"])))
        line = pad + "- " + " | ".join(b for b in bits if b)
        if r.get("show"):
            line += f" [{resolve(r['show'].get('caption')) or 'Show'}] (button: {r['show'].get('name')})"
        w(line)


def _gui(el, depth, w, said=()):
    pad = "  " * depth
    t = el["type"]
    if t == "table" and (el.get("name") or "").startswith("toc_ledger_table_"):
        return _ledger_table(el, depth, w)
    bits = []
    cap = resolve(el.get("caption")) if el.get("caption") is not None else ""
    if t in ("frame",) and cap:
        bits.append(f"window \"{cap}\"")
    elif t in ("button", "sprite-button"):
        label = cap or (el.get("sprite") or "").split("/")[-1]
        bits.append(f"[{label}] (button: {el.get('name') or '?'})")
    elif t == "label" and cap:
        if len(cap) > 60 and re.sub(r"\s+", " ", cap).strip() in said:
            bits.append("(the same words as the radio line in \"New in the chat\" above)")
        else:
            bits.append(cap)
    elif t == "sprite" and el.get("sprite"):
        hint = _picture_hint(el["sprite"])
        bits.append(f"picture {el['sprite']}" + (":\n" + hint if hint else ""))
    elif t in ("textfield", "text-box"):
        bits.append(f"text box \"{el.get('text', '')}\"")
    elif t == "progressbar":
        bits.append(f"progress {int((el.get('value') or 0) * 100)}%")
    elif t in ("checkbox", "radiobutton"):
        bits.append(f"[{'x' if el.get('state') else ' '}] {cap}")
    elif cap:
        bits.append(cap)
    if el.get("tooltip") and t in ("button", "sprite-button"):
        bits.append(f"— tooltip: {resolve(el['tooltip'])}")
    if el.get("disabled"):
        bits.append("(greyed out)")
    if bits:
        w(pad + " ".join(bits).replace("\n", "\n" + pad + "    "))
        depth += 1
    for c in el.get("children") or []:
        _gui(c, depth, w, said)


CAPTION = Path(__file__).resolve().parent / "valley-map-caption.txt"


def _picture_hint(sprite):
    """What a picture shows, in words (a blind player may not open the file)."""
    if sprite.startswith("toc-valley-map") and CAPTION.exists():
        return "What the picture shows (the Company's survey map of the Valley):\n" + CAPTION.read_text(encoding="utf-8").rstrip()
    return ""


def _opened(d, w, nm, title):
    w("")
    if d.get("kind") != "entity":
        w(f"{title}: {d.get('kind')}")
        return
    w(f"{title}: {nm('entity', d['name'])} at {_p(d['pos'])}" + (f", facing {d['dir']}" if d.get("dir") and not d.get("hand") else "") + _status(d))
    desc = resolve(d.get("description")) if d.get("description") else ""
    if desc and not desc.startswith("Unknown key"):
        w("  " + desc.replace("\n", "\n  "))
    if d.get("recipe"):
        w(f"  recipe: {nm('recipe', d['recipe'])}" + (f", {int(d['progress'] * 100)}% through the current one" if d.get("progress") else ""))
        if d.get("ingredients") is not None:
            ins = " + ".join(f"{i['amount']:g} {nm(i['type'], i['name'])}" for i in d["ingredients"]) or "nothing"
            outs = " + ".join(f"{i['amount']:g} {nm(i['type'], i['name'])}" for i in d.get("products") or []) or "nothing"
            w(f"    in: {ins}  →  out: {outs}" + (f"  ({d['recipe_seconds']:g} s)" if d.get("recipe_seconds") else ""))
    if d.get("mining"):
        w(f"  mining: {nm('entity', d['mining'])}")
    if d.get("burner"):
        w(f"  burning: {nm('item', d['burning'])}" if d.get("burning") else "  burning: nothing")
    for iv in d.get("inventories") or []:
        items = ", ".join(f"{i['count']} {nm('item', i['name'])}" for i in iv["items"]) or "empty"
        w(f"  {iv['name'].replace('_', ' ')} ({iv['slots']} slots): {items}")
    for b in d.get("fluid_boxes") or []:
        what = f"{b['amount']:g} {nm('fluid', b['fluid'])}" + (f" at {b['temp']}°C" if b.get("temp") and b["fluid"] == "steam" else "") if b.get("fluid") else "empty"
        cap = f" of {b['capacity']:g}" if b.get("capacity") else ""
        takes = f" (takes {nm('fluid', b['filter'])})" if b.get("filter") and b.get("filter") != b.get("fluid") else ""
        w(f"  fluid box {b['index']}: {what}{cap}{takes}")
        for c in b.get("conns") or []:
            kind = "underground " if c.get("kind") == "underground" else ""
            joined = f"joined to the {nm('entity', c['joined'])} at {_p(c['joined_at'])}" if c.get("joined") else "NOT CONNECTED: nothing joined there"
            w(f"    {kind}connection ({c['flow']}) at {_p(c['at'])} towards {_p(c['to'])}: {joined}")
    if d.get("hand"):
        w("  " + _hand(d["hand"], nm))
    if d.get("drop"):
        w("  " + _drop(d["drop"], nm))
    if "network" in d:
        n = d["network"]
        if not n:
            w("  electricity: on no electric network (no pole's supply area covers it)" if d.get("type") != "electric-pole"
              else "  electricity: joined to no network")
        else:
            kw = n.get("kw")
            w(f"  electricity: electric network #{n['id']}" + ("" if kw is None else
              f", power flowing ({kw} kW now)" if kw > 0 else ", no power flowing in it now"))
    if d.get("type") == "electric-pole":
        wires = d.get("wires") or []
        reach = f"; its wire reaches {d['wire_reach']:g} tiles" if d.get("wire_reach") else ""
        sup = f", it powers what stands within {d['supply']:g} tiles of it" if d.get("supply") else ""
        if wires:
            w("  wired to: " + ", ".join(f"the {nm('entity', x['name'])} at {_p(x['pos'])} ({x['d']:g} tiles)" for x in wires) + reach + sup)
        else:
            w("  wired to: no other pole" + reach + sup)
    if d.get("label"):
        w(f"  name: \"{d['label']}\"")
    if d.get("signal") or d.get("travel"):
        w("  signal: " + ", ".join(x for x in [f"showing {d['signal']}" if d.get("signal") else "",
                                          f"for trains travelling {d['travel']}" if d.get("travel") else ""] if x))
    if d.get("circuit"):
        _circuit(d["circuit"], w, nm)
    if d.get("belt") is not None:
        lanes = d["belt"]
        def lane(i):
            l = lanes[i] if i < len(lanes) and lanes[i] else []
            return ", ".join(f"{x['count']} {nm('item', x['name'])}" for x in l) or "nothing"
        if isinstance(lanes, dict):
            lanes = [lanes.get("1") or [], lanes.get("2") or []]
        w(f"  on the belt: left lane {lane(0)}; right lane {lane(1)}")
    if d.get("train"):
        _train(d["train"], w, nm, "  ")
    if d.get("can_make") is not None:
        lst = d["can_make"]
        w("  no recipe chosen; it can make (\"set-recipe\"): " + (", ".join(nm("recipe", r) for r in lst) if lst else "nothing you know yet"))
    if d.get("power") is not None:
        w(f"  power buffer: {d['power']}%")


def _sig(x, nm):
    return nm(x["kind"], x["name"])


def _cond(c, nm):
    if not c:
        return "no condition"
    rhs = _sig(c["second"], nm) if c.get("second") else f"{c.get('constant', 0):g}"
    return f"{_sig(c['first'], nm)} {c['op']} {rhs}"


def _circuit(C, w, nm):
    wires = C.get("wires") or []
    if wires:
        parts = []
        for x in wires:
            side = f" {x['side']}" if x.get("side") else ""
            other = f" ({x['to_side']})" if x.get("to_side") else ""
            parts.append(f"{x['colour']}{side} to the {nm('entity', x['to'])} at {_p(x['at'])}{other}")
        w("  circuit wires: " + "; ".join(parts))
    else:
        w("  circuit wires: none")
    for n in C.get("networks") or []:
        side = f" ({n['side']})" if n.get("side") else ""
        sigs = ", ".join(f"{_sig(x, nm)} = {x['count']}" for x in n.get("signals") or []) or "no signals"
        w(f"  {n['colour']} network #{n['id']}{side}: {sigs}")
    if C.get("condition"):
        c = C["condition"]
        holds = "" if c.get("fulfilled") is None else (" (it holds now)" if c["fulfilled"] else " (it doesn't hold now)")
        w(f"  enabled when: {_cond(c, nm)}{holds}")
    if C.get("sends") is not None:
        w("  sends: " + (", ".join(f"{_sig(x, nm)} = {x['count']}" for x in C["sends"]) or "nothing")
          + ("" if C.get("on", True) else " (switched off)"))
    if C.get("decider"):
        D = C["decider"]
        conds = []
        for i, c in enumerate(D.get("conditions") or []):
            conds.append((f"{c.get('compare', 'or')} " if i else "") + _cond(c, nm))
        outs = [f"{_sig(o['signal'], nm)} " + ("(its count on the input)" if o.get("copy") else f"= {o.get('constant', 1)}")
                for o in D.get("outputs") or []]
        w(f"  decides: when {' '.join(conds) or 'nothing set'}, outputs {', '.join(outs) or 'nothing'}")
    if C.get("arith"):
        A = C["arith"]
        side = lambda x: _sig(x, nm) if x.get("name") else f"{x.get('constant', 0):g}"
        out = _sig(A["output"], nm) if A.get("output") else "nothing"
        w(f"  computes: {out} = {side(A['left'])} {A.get('op')} {side(A['right'])}")


TRAIN_STATE = {"on_the_path": "running", "path_lost": "lost its path", "no_schedule": "has no schedule",
               "no_path": "finds no path", "arrive_signal": "slowing for a signal", "wait_signal": "waiting at a red signal",
               "arrive_station": "arriving at a station", "wait_station": "waiting at a station",
               "manual_control_stop": "stopped (manual)", "manual_control": "under manual control",
               "destination_full": "waiting: its destination is full"}


def _train(t, w, nm, pad):
    st = TRAIN_STATE.get(t.get("state"), (t.get("state") or "?").replace("_", " "))
    where = f" at \"{t['station']}\"" if t.get("station") else ""
    going = f", heading for \"{t['going_to']}\"" if t.get("going_to") and t.get("going_to") != t.get("station") else ""
    w(f"{pad}train #{t['id']}: {'manual' if t.get('manual') else 'automatic'}, {st}{where}{going}, {t.get('kmh', 0)} km/h")
    sc = t.get("schedule")
    if sc and sc.get("stops"):
        stops = [(f"[{s}]" if i + 1 == sc.get("current") else s) for i, s in enumerate(sc["stops"])]
        w(f"{pad}  schedule: " + " → ".join(stops) + " (in brackets: the stop it is on now)")
    elif t.get("state") != "manual_control_stop":
        w(f"{pad}  schedule: none")
    for c in t.get("cars") or []:
        bits = [f"{nm('entity', c['name'])} at {_p(c['pos'])}, facing {c['facing']}"]
        if c.get("fuel") is not None:
            bits.append("fuel: " + (", ".join(f"{i['count']} {nm('item', i['name'])}" for i in c["fuel"]) or "none"))
        if c.get("cargo") is not None:
            bits.append("cargo: " + (", ".join(f"{i['count']} {nm('item', i['name'])}" for i in c["cargo"]) or "empty"))
        if c.get("you"):
            bits.append(f"you are in it ({c['you']})")
        w(f"{pad}  " + "; ".join(bits))


def _hand(h, nm):
    def side(pos, what, s, ground):
        where = (f"the {s} side, " if s else "") + _p(pos)
        return where + (f" (the {nm('entity', what)})" if what else f" ({ground})")
    return (f"takes from {side(h.get('from'), h.get('from_what'), h.get('from_side'), 'nothing there')}, "
            f"drops into {side(h.get('to'), h.get('to_what'), h.get('to_side'), 'nothing there: on the ground')}")


def _drop(d, nm):
    return (f"drops what it mines on the {d['side']} side, {_p(d['to'])} "
            + (f"(into the {nm('entity', d['what'])})" if d.get("what") else "(nothing there: on the ground)"))


def _open_ends(b):
    ends = b.get("open_fluid") or []
    if not ends:
        return ""
    if b.get("type") == "pipe" or b.get("pipe_joined") is not None:
        j = b.get("pipe_joined") or 0
        return ", a loose pipe end (" + ("joined to nothing" if j == 0 else "joined on one side only") + ")"
    return ", fluid connection not connected towards " + ", ".join(_p(t) for t in ends)


def _status(b):
    bits = []
    if b.get("custom_status"):
        bits.append(resolve(b["custom_status"]))
    elif b.get("status"):
        bits.append(b["status"].replace("_", " "))
    if b.get("force"):
        bits.append(b["force"])
    return (" — " + ", ".join(bits)) if bits else ""


def _view(V, w, nm):
    if not V:
        return
    a, b = V["area"]
    w("")
    w(f"Around you (the screen: x {a[0]:g} to {b[0]:g}, y {a[1]:g} to {b[1]:g}):")
    for r in V.get("resources") or []:
        w(f"  {nm('entity', r['name'])}: {r['tiles']} tiles, {r['amount']} in all, from {_p(r['from'])} to {_p(r['to'])}; "
          f"nearest {_p(r['nearest'])}")
    if V.get("trees"):
        t = V["trees"]
        w(f"  Trees: {t['n']}; nearest at " + ", ".join(_p(p) for p in t["nearest"]))
    if V.get("rocks"):
        w("  Rocks and the like: " + ", ".join(f"{nm('entity', r['name'])} {_p(r['pos'])}" for r in V["rocks"]))
    if V.get("space"):
        w(f"  Empty space around the platform's foundation: {V['space']} tiles (nothing stands there until foundation is laid)")
    if V.get("water"):
        x = V["water"]
        w(f"  Water: {x['tiles']} tiles, from {_p(x['from'])} to {_p(x['to'])}; nearest {_p(x['nearest'])}")
        sh = (x.get("shore") or V.get("shore") or {})
        runs = sh.get("runs") or []
        if runs:
            w("  Shore (land tiles at the water's edge: where a pump fits first, then the nearest; the water is on their \"dir\" side, which is"
              " the dir an offshore pump takes):")
            for r in runs:
                where = _p(r["from"]) if r["n"] == 1 else f"{_p(r['from'])} to {_p(r['to'])}"
                pump = f"; an offshore pump fits at {_p(r['pump'])} dir {r['dir']}" if r.get("pump") else ""
                w(f"    dir {r['dir']}: {where}{pump}")
            if sh.get("total", 0) > len(runs):
                w(f"    … and {sh['total'] - len(runs)} more stretches of shore")
    if V.get("fish"):
        w(f"  Fish in the water: {V['fish']}")
    if V.get("items_on_ground"):
        w(f"  Items lying on the ground: {V['items_on_ground']}")
    for m in V.get("marks") or []:
        if m["type"] == "rectangle":
            w(f"  A marked rectangle on the ground from {_p(m['from'])} to {_p(m['to'])}")
        elif m["type"] == "line":
            w(f"  A line drawn on the ground from {_p(m['from'])} to {_p(m['to'])}")
        elif m.get("pos"):
            if m["type"] == "circle":
                what = f"A circle (radius {m['radius']:g}) drawn"
            elif (m.get("sprite") or "").startswith("toc-prop-"):
                # the Company's fittings (v0.14.5) are drawn objects: what a player sees, not the
                # sprite's name (a lamp's lit glass is said with the lamp)
                prop = m["sprite"][len("toc-prop-"):]
                if prop == "glow":
                    w(f"  The lamp's glass at {_p(m['pos'])} is lit {_colour(m.get('tint'))}")
                    continue
                what = _prop_words(prop)
            elif m.get("sprite"):
                what = f"A sign {m['sprite']} drawn"
            else:
                what = f"A {m['type']} drawn"
            w(f"  {what} at {_p(m['pos'])}")
    for g in V.get("signs") or []:
        what = {"board": "A Company name board", "plaque": "A bronze plaque"}.get(g.get("kind"), "A Company sign")
        w(f"  {what} at {_p(g['pos'])}: \"{resolve(g['text'])}\"")
    for t in V.get("texts") or []:
        if t.get("alt"):
            # the house style's lettering (v0.14.5): on a drawn board, shown in Alt mode
            w(f"  Lettered on it at {_p(t['pos'])} (Alt mode): \"{resolve(t['text'])}\"")
        else:
            w(f"  Written on the ground at {_p(t['pos'])}: \"{resolve(t['text'])}\"")
    things = V.get("things") or []
    groups = V.get("groups") or []
    if things or groups:
        w("  Buildings and objects (nearest first):")
        for b in things[:60]:
            if b.get("unreadable"):
                w(f"    {nm('entity', b['name'])} at {_p(b['pos'])} (could not read it: {b['unreadable']})")
                continue
            d = f", facing {b['dir']}" if b.get("dir") else ""
            lock = ", doesn't open" if b.get("locked") and b.get("type") not in ("wall", "simple-entity-with-owner") else ""
            hand = f"; {_hand(b['hand'], nm)}" if b.get("hand") else ""
            hand += f"; {_drop(b['drop'], nm)}" if b.get("drop") else ""
            if b.get("label"):
                hand += f", named \"{b['label']}\""
            if b.get("signal"):
                hand += f", showing {b['signal']}"
            if b.get("travel"):
                hand += f", for trains travelling {b['travel']}"
            w(f"    {nm('entity', b['name'])} at {_p(b['pos'])}{d}{_status(b)}{lock}{_open_ends(b)}{hand}")
        if len(things) > 60:
            w(f"    … and {len(things) - 60} more")
        for g in groups:
            st = g.get("status") or {}
            parts = []
            for k, v in sorted(st.items(), key=lambda kv: -kv[1]):
                label = resolve(g["custom_status"]) if k == "custom" and g.get("custom_status") else k.replace("_", " ")
                if k != "-":
                    parts.append(f"{v} {label}")
            w(f"    {g['n']} × {nm('entity', g['name'])} from {_p(g['from'])} to {_p(g['to'])}"
              + (f" ({', '.join(parts)})" if parts else ""))
            if g.get("at"):
                w("      at " + ", ".join(_p(a) for a in g["at"]))
            op = g.get("open") or []
            if op:
                loose = [o for o in op if o.get("joined") is not None]
                other = [o for o in op if o.get("joined") is None]
                if loose:
                    w(f"      loose pipe ends at: " + ", ".join(_p(o["at"]) for o in loose[:8]) + (f" … and {len(loose) - 8} more" if len(loose) > 8 else ""))
                for o in other[:8]:
                    w(f"      the one at {_p(o['at'])}: fluid connection not connected towards " + ", ".join(_p(t) for t in o["to"]))
    if V.get("trains"):
        w("  Trains:")
        for t in V["trains"]:
            _train(t, w, nm, "    ")
    if not (things or groups or V.get("resources") or V.get("trees") or V.get("trains") or V.get("signs")):
        w("  nothing but ground")


def _map(M, w, nm):
    w("")
    w(f"The map (charted ground within {M['radius']} tiles):")
    for l in M.get("labels") or []:
        w(f"  Place named \"{resolve(l['text'])}\" at {_p(l['pos'])}")
    for r in M.get("ores") or []:
        w(f"  Ore field: {nm('entity', r['name'])}, about {r['tiles']} tiles, around {_p(r['centre'])}")
    if not (M.get("labels") or M.get("ores")):
        w("  nothing named, no ore fields seen")


# ---------------------------------------------------------------------------
# A game: its folder, its turns
# ---------------------------------------------------------------------------
def game_dir(name):
    if not re.fullmatch(r"[A-Za-z0-9_.-]+", name):
        raise SystemExit("GAME must be letters, digits, - _ or .")
    return data_dir() / "blind" / name


def _prepare_game(g):
    place_maps()
    (g / "data").mkdir(parents=True, exist_ok=True)
    (g / "turns").mkdir(exist_ok=True)
    mods = g / "mods"
    mods.mkdir(exist_ok=True)
    for name, src in ((MOD_NAME, MOD_DIR), (TEST_MOD_NAME, TEST_MOD_DIR)):
        link = mods / name
        if link.is_symlink() and link.resolve() != src:
            link.unlink()
        if not link.exists():
            link.symlink_to(src)
    (mods / "mod-list.json").write_text(json.dumps({"mods": [{"name": m, "enabled": True} for m in MODS_ON]}, indent=1))
    # One update thread: a turn's map is small, and waking the thread pool every tick cost more than
    # it saved (an empty 30 min ran in 11 s with the default threads, 3 s with one). The game is
    # deterministic whatever the thread count, so replays still match.
    (g / "config.ini").write_text(f"[path]\nwrite-data={g / 'data'}\n[other]\nupdate-runner-threads-count=1\n")


def _turn_files(g):
    return sorted((g / "turns").glob("*.json"))


def _load_turns(g):
    return [json.loads(f.read_text()) for f in _turn_files(g)]


def _run(g, turns):
    """Run the game through every turn; returns the observation of the last one."""
    payload = {"turns": [t["actions"] for t in turns], "cap_seconds": CAP_SECONDS}
    if (g / "kit").exists():
        payload["kit"] = (g / "kit").read_text().strip()
    arg = base64.b64encode(zlib.compress(json.dumps(payload).encode(), 9)).decode()
    out = g / "data" / "script-output" / "blind" / "obs.json"
    if out.exists():
        out.unlink()
    env = dict(os.environ, SteamAppId="427520", SteamGameId="427520")
    ticks = (len(turns) + 1) * CAP_SECONDS * 60 + 36000
    # a game started at a chapter loads the chapter's save (tools/factorio/chapter.py) and replays
    # its turns from there, not from tick 0
    chapter = g / "chapter.zip"
    if chapter.exists():
        start = ["--test-save", str(chapter)]
        meta = g / "chapter.json"
        if meta.exists():
            ticks += int(json.loads(meta.read_text()).get("tick") or 0)
    else:
        start = ["--test-scenario", SCENARIO]
    t0 = time.time()
    with open(g / "run.out", "w") as log:
        r = subprocess.run([str(binary()), "--config", str(g / "config.ini"), "--mod-directory", str(g / "mods"),
                            "--disable-audio"] + start + ["--test-arg", arg,
                            "--test-ticks", str(ticks)],
                           stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=env, timeout=3600)
    secs = time.time() - t0
    text = (g / "run.out").read_text(errors="replace")
    lines = text.splitlines()
    # every turn replays the earlier ones: only what was logged during the reported turn is new
    mark = max((i for i, l in enumerate(lines) if "TOC-BLIND final turn begins" in l), default=-1)
    errs = [l for l in lines[mark + 1:] if re.search(r"(Error|error while running|__the-old-company[a-z-]*__/.*:\d+:)", l)
            and "TOC-BLIND" not in l]
    if not out.exists():
        tail = "\n".join(text.splitlines()[-25:])
        raise SystemExit(f"the game did not finish the turn (exit {r.returncode}); last lines:\n{tail}")
    o = json.loads(out.read_text())
    o["_wall_seconds"] = round(secs, 1)
    o["_errors"] = errs[-5:]
    return o


def _check_replay(turns, o):
    """Did every earlier turn end the same way as when it was first played?"""
    for i, (t, fp) in enumerate(zip(turns, o.get("fps") or [])):
        old = t.get("fp")
        if old and old != fp:
            return f"turn {i} ended differently on replay: then {old}, now {fp}"
    return None


def _journal(g, title, actions, text):
    with open(g / "journal.md", "a") as j:
        j.write(f"\n## {title}\n\n")
        if actions is not None:
            j.write("```json\n" + json.dumps(actions) + "\n```\n\n")
        j.write("```\n" + text + "\n```\n")


def _lock(g):
    lock = g / "lock"
    try:
        fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
    except FileExistsError:
        pid = lock.read_text().strip() if lock.exists() else "?"
        try:
            os.kill(int(pid), 0)
            raise SystemExit(f"this game is already playing a turn (pid {pid})")
        except (ValueError, OSError):
            lock.unlink(missing_ok=True)
            fd = os.open(lock, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
    os.write(fd, str(os.getpid()).encode())
    os.close(fd)
    return lock


def play_turn(name, actions, fresh=False, kit=None, chapter=None):
    g = game_dir(name)
    if fresh:
        if g.exists() and _turn_files(g):
            raise SystemExit(f"game {name} already exists ({g}); pick another name")
        if kit:
            g.mkdir(parents=True, exist_ok=True)
            (g / "kit").write_text(kit)
        if chapter:
            # the chapter's save (built once and cached: tools/factorio/chapter.py), copied in so
            # a later rebuild never changes a game being played
            from .chapter import cached
            save, facts = cached(chapter)
            g.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(save, g / "chapter.zip")
            (g / "chapter.json").write_text(json.dumps(facts))
    elif not (g.exists() and _turn_files(g)):
        raise SystemExit(f"no game called {name}: start it with  python3 -m tools.factorio.play new {name}")
    _prepare_game(g)
    lock = _lock(g)
    try:
        turns = _load_turns(g)
        actions = tech_ids(actions)
        full_research = any(isinstance(a, dict) and a.get("do") == "research-list" for a in actions or [])
        turns.append({"actions": actions})
        o = _run(g, turns)
        warn = _check_replay(turns[:-1], o)
        fps = o.get("fps") or []
        turns[-1]["fp"] = fps[-1] if fps else None
        # the screen in full is kept, to tell next turn what stood unchanged (the text shown says it once)
        prev = (turns[-2].get("full") or turns[-2].get("text")) if len(turns) > 1 else None
        full = render(o, full_research=full_research)
        text = render(o, prev, full_research=full_research)
        foot = [f"(turn took {o['_wall_seconds']} s of real time)"]
        if warn:
            foot.append("WARNING: " + warn)
        if o["_errors"]:
            foot.append("Game errors:\n  " + "\n  ".join(o["_errors"]))
        text += "\n\n" + "\n".join(foot)
        n = len(turns) - 1
        if n == 0 and (g / "chapter.json").exists():
            ch = json.loads((g / "chapter.json").read_text()).get("chapter")
            text = (f"(This game starts at chapter \"{ch}\": the acts before it were played by a script, as"
                    " a player would play them. Your character stands where that player left off, with what"
                    " they carried; the radio's history (right-click its button) says what was heard."
                    + (" The script did not lay act III's own rail joins: the coast's lines (Marrow Bank Halt,"
                       " the coal line's \"To the coast\", the Emsbach line) stand apart as the Company left them,"
                       " and joining them with the rail planner is yours; Halfway Loop runs both ways."
                       if ch and (ch.startswith("act4") or ch == "epilogue") else "") + ")\n\n" + text)
        turns[-1]["text"] = text
        turns[-1]["full"] = full
        turns[-1]["wall_seconds"] = o["_wall_seconds"]
        (g / "turns" / f"{n:04d}.json").write_text(json.dumps(turns[-1]))
        (g / "last.json").write_text(json.dumps(o))
        _journal(g, f"Turn {n}" if n else "New game", actions if n else None, text)
        return text
    finally:
        lock.unlink(missing_ok=True)


def main(argv):
    if not argv or argv[0] in ("help", "-h", "--help"):
        print(HELP)
        return 0
    cmd = argv[0]
    if cmd == "new" and len(argv) == 2:
        print(play_turn(argv[1], FIRST_TURN, fresh=True))
    elif cmd == "new" and len(argv) == 4 and argv[2] == "--chapter":
        # start where an act begins, the earlier acts done honestly by script (tools/factorio/chapter.py)
        print(play_turn(argv[1], FIRST_TURN, fresh=True, chapter=argv[3]))
    elif cmd == "new" and len(argv) == 4 and argv[2] == "--kit":
        # only to check the harness itself: the game starts with a kit (blind_play.lua, KITS)
        print(play_turn(argv[1], FIRST_TURN, fresh=True, kit=argv[3]))
    elif cmd == "act" and len(argv) == 3:
        try:
            actions = json.loads(argv[2])
        except json.JSONDecodeError as e:
            raise SystemExit(f"ACTIONS is not valid JSON: {e}")
        if isinstance(actions, dict):
            actions = [actions]
        if not isinstance(actions, list) or not all(isinstance(a, dict) for a in actions):
            raise SystemExit("ACTIONS must be a JSON list of {\"do\": ...} objects")
        print(play_turn(argv[1], actions))
    elif cmd == "look" and len(argv) == 2:
        files = _turn_files(game_dir(argv[1]))
        if not files:
            raise SystemExit(f"no game called {argv[1]}")
        print(json.loads(files[-1].read_text())["text"])
    elif cmd == "undo" and len(argv) == 2:
        g = game_dir(argv[1])
        files = _turn_files(g)
        if len(files) < 2:
            raise SystemExit("nothing to undo")
        files[-1].unlink()
        prev = json.loads(files[-2].read_text())
        _journal(g, f"Undo turn {len(files) - 1}", None, "(back to the screen after turn " + str(len(files) - 2) + ")")
        print(f"Turn {len(files) - 1} undone. The screen as it was:\n")
        print(prev["text"])
    else:
        print(HELP)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
