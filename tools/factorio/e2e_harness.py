"""Check of the blind-play harness's rails (tools/factorio/play.py, blind_play.lua): train stops and
signals on each side of a track, the real reason when one doesn't fit, a branch off the middle of
a track, a join onto the middle of another, and the radio window folded to its new messages (that one
on two screens written by hand: play._unchanged).

Since v0.11.3 (round 9: a veteran could not place train stops on the side their trains needed,
was told "it must stand beside a rail" with a curve in the way, and the planner laid a second
track beside the one he meant to branch off, saying nothing). Each run is a fresh game with the
kit "rail-geometry" (blind_play.lua, KITS): 600 rail, 12 stops, 12 signals, the rail research.

    python -m tools.factorio.e2e_harness
"""
import json
import re
import sys
import time

from . import play

# a clear spot near the start (Grass, no trees on the lines): an east-west line on y = -299 and a
# north-south one on x = -939
TURN = [
    {"do": "rail", "from": [-925, -299], "to": [-895, -299]},
    {"do": "rail", "from": [-939, -310], "to": [-939, -280]},
    # each way of travel on its own side (docs/rail-geometry-2.1.md f)
    {"do": "build", "item": "train-stop", "at": [-909, -297], "dir": "east", "stop_on_fail": False},
    {"do": "build", "item": "train-stop", "at": [-905, -301], "dir": "west", "stop_on_fail": False},
    {"do": "build", "item": "train-stop", "at": [-937, -295], "dir": "north", "stop_on_fail": False},
    {"do": "build", "item": "train-stop", "at": [-941, -287], "dir": "south", "stop_on_fail": False},
    # the wrong side, and on the rail itself
    {"do": "build", "item": "train-stop", "at": [-915, -301], "dir": "east", "stop_on_fail": False},
    {"do": "build", "item": "train-stop", "at": [-918, -299], "dir": "east", "stop_on_fail": False},
    # signals both ways
    {"do": "build", "item": "rail-signal", "at": [-899.5, -297.5], "dir": "east", "stop_on_fail": False},
    {"do": "build", "item": "rail-signal", "at": [-899.5, -300.5], "dir": "west", "stop_on_fail": False},
    {"do": "build", "item": "rail-signal", "at": [-901.5, -300.5], "dir": "east", "stop_on_fail": False},
    # no dir: the game's turn for that side
    {"do": "build", "item": "train-stop", "at": [-921, -301], "stop_on_fail": False},
    # a branch off the middle of the east-west line, and a track that joins the north-south one
    {"do": "rail", "from": [-913, -299], "to": [-900, -330], "stop_on_fail": False},
    {"do": "rail", "from": [-880, -320], "to": [-939, -295], "stop_on_fail": False},
]

MACHINES = [
    {"do": "build", "item": "assembling-machine-2", "at": [-924.5, -305.5], "dir": "south", "stop_on_fail": False},
    {"do": "build", "item": "assembling-machine-2", "at": [-918.5, -305.5], "dir": "south", "recipe": "iron-gear-wheel",
     "stop_on_fail": False},
    {"do": "build", "item": "chemical-plant", "at": [-906.5, -305.5], "recipe": "iron-gear-wheel", "stop_on_fail": False},
    {"do": "build", "item": "chemical-plant", "at": [-912.5, -305.5], "dir": "south", "recipe": "solid-fuel-from-petroleum-gas",
     "stop_on_fail": False},
]


def main(argv):
    name = "e2e-harness-" + time.strftime("%H%M%S")
    checks = []

    def check(what, ok, detail=""):
        checks.append((what, ok))
        print(("PASS " if ok else "FAIL ") + what + (f"  [{detail}]" if detail and not ok else ""), flush=True)

    play.play_turn(name, play.FIRST_TURN, fresh=True, kit="rail-geometry")
    text = play.play_turn(name, TURN)
    happened = text.split("What happened:", 1)[-1].split("You are at", 1)[0]
    lines = [l.strip() for l in happened.splitlines() if l.strip()]

    def line(n):
        return lines[n] if n < len(lines) else ""

    check("the east-west line is laid", line(0).startswith("ok") and "laid the track" in line(0), line(0))
    check("the north-south line is laid", line(1).startswith("ok"), line(1))
    for n, way in ((2, "east"), (3, "west"), (4, "north"), (5, "south")):
        check(f"a stop for trains travelling {way} on its own side",
              line(n).startswith("ok") and f"a stop for trains travelling {way})" in line(n), line(n))
    check("the wrong side says which way it is for there, and where it fits",
          line(6).startswith("FAIL") and "there it is for trains travelling west" in line(6)
          and re.search(r"it fits at \[-91\d\.0, -297\.0\] dir east", line(6)) is not None, line(6))
    check("on the rail itself: the rail is named as what's in the way",
          line(7).startswith("FAIL") and "something is in the way: straight-rail" in line(7)
          and "-297.0] dir east" in line(7), line(7))
    check("a signal for eastbound trains on the south side", line(8).startswith("ok") and "signals trains travelling east" in line(8), line(8))
    check("a signal for westbound trains on the north side", line(9).startswith("ok") and "signals trains travelling west" in line(9), line(9))
    check("an eastbound signal on the north side is refused, with the side it fits",
          line(10).startswith("FAIL") and "there it is for trains travelling west" in line(10) and "-297.5] dir east" in line(10), line(10))
    check("a stop with no dir takes the turn of its side (north of an east-west line: westbound)",
          line(11).startswith("ok") and "a stop for trains travelling west)" in line(11), line(11))
    check("the planner from the middle of a track branches off it with a switch",
          line(12).startswith("ok") and "branching off the track there with a switch" in line(12)
          and "did NOT join" not in happened, line(12))
    check("the planner to the middle of a track joins it with a switch",
          line(13).startswith("ok") and "joined to the track there with a switch" in line(13), line(13))
    # the radio window: the next screen shows only what's new in it (play._unchanged, on two
    # screens as the harness writes them)
    msgs = [f"    Morwen: message number {k}, long enough to be a radio line of its own." for k in range(1, 9)]
    head = ["On the screen:", "  (toc_radio, screen)", "    Relay 7 · Morwen Hale", "    [Earlier] (button: toc_radio_history)"]
    prev = "\n".join(head + msgs + ["", "Inventory: nothing"])
    now = head + msgs + ["    Morwen: a new message, just in.", "", "Inventory: nothing"]
    folded = play._unchanged(now, prev)
    check("the radio window's earlier messages fold into one line on the next screen",
          any("8 lines of earlier messages, as on your last screen" in l for l in folded)
          and "    Morwen: a new message, just in." in folded and not any("message number 3" in l for l in folded),
          " | ".join(folded))
    # v0.14.3 (round 11: "dir" lost on an assembling machine 2 built with no recipe): "recipe" on build,
    # then the turn; without a recipe the build says it doesn't turn
    name2 = name + "-machines"
    play.play_turn(name2, play.FIRST_TURN, fresh=True, kit="machines")
    text = play.play_turn(name2, MACHINES)
    happened = text.split("What happened:", 1)[-1].split("You are at", 1)[0]
    ml = [l.strip() for l in happened.splitlines() if l.strip()]
    m = lambda n: ml[n] if n < len(ml) else ""
    check("an assembling machine with no recipe: built, and the build says it doesn't turn",
          m(0).startswith("ok") and "doesn't turn without a recipe" in m(0) and "\"recipe\"" in m(0), m(0))
    check("an assembling machine built with a recipe: the recipe chosen in its window",
          m(1).startswith("ok") and "it makes iron-gear-wheel" in m(1), m(1))
    check("a recipe the machine can't make is refused before building",
          m(2).startswith("FAIL") and "can't make" in m(2), m(2))
    check("a chemical plant built with a recipe and dir south faces south",
          m(3).startswith("ok") and "facing south" in m(3) and "it makes solid-fuel-from-petroleum-gas" in m(3), m(3))
    # v0.14.4 (round 12): a small group lists where each one is; the same building hovered twice
    # in a turn shows its box once, then only what changed
    chests = [{"do": "build", "item": "iron-chest", "at": [-924.5 + k, -301.5], "stop_on_fail": False} for k in range(7)]
    text = play.play_turn(name2, chests + [{"do": "hover", "at": [-918.5, -305.5]}, {"do": "hover", "at": [-918.5, -305.5]}])
    grp = re.search(r"7 × Iron chest[^\n]*\n\s+at (\[[^\n]*)", text)
    check("a group of 7 iron chests lists every position",
          grp is not None and grp.group(1).count("[") == 7, (grp.group(0) if grp else text[-1500:]))
    boxes = text.count("Under your mouse")
    check("the same machine hovered twice, nothing changed: its box once",
          boxes == 1 or (boxes == 2 and "again, unchanged." in text), f"{boxes} boxes")
    # review of v0.14.4: the second box of the same building also says when its first line changed
    # (the status, "— working"), not only the lines under it; checked on a made-up observation
    h1 = {"kind": "entity", "name": "thruster", "pos": [3, 11.5], "tick": 60, "status": "no_fuel",
          "fluid_boxes": [{"index": 1, "fluid": "thruster-fuel", "amount": 10, "capacity": 1000}]}
    fake = play.render({"turn": 2, "tick": 600, "hovered": [h1, dict(h1, tick=120, status="working")]})
    again = fake.split("again", 1)[-1]
    check("the same building hovered twice, its status changed: the second box says the new status",
          "only this changed" in again and "now: " in again and "working" in again and "fluid box" not in again, fake[-400:])
    bad = [w for w, ok in checks if not ok]
    print(f"\n{len(checks) - len(bad)} of {len(checks)} checks passed (game {name})")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
