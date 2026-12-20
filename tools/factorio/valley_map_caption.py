"""The Valley survey map (mod/the-old-company/graphics/gui/valley-map-en.png) in words, for the
blind player (play.py): a blind player may not open files under mod/, so the observation
describes the picture instead of pointing at it.

    python3 -m tools.factorio.valley_map_caption      # rewrites tools/factorio/valley-map-caption.txt

Only what the picture shows: the words written on it, where each mark sits (in tiles, rounded,
read off the picture with the same scale art/map/valley_map.py draws it at), a coarse sketch of
land and sea taken from the picture's own pixels, and a hand-written description. Rerun it after
art/map/valley_map.py redraws the map; check the hand-written part still matches the picture.
"""
import importlib.util
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PNG = ROOT / "mod" / "the-old-company" / "graphics" / "gui" / "valley-map-en.png"
OUT = Path(__file__).resolve().parent / "valley-map-caption.txt"

# Written by looking at the picture. Keep it to what the eye sees there.
DESCRIPTION = """\
An old ink-on-paper survey map, north up (a north arrow at the top right). Title box: "THE VALLEY",
"Survey of the Company's lands · relay 7 copy". It has no grid; the places below are where its marks
sit, in tiles, roughly.
West half: ERMITA HEAD, hilly land with contour lines and a band of cliff hatching that runs from
north of the Limekilns south-west past the Ermita Coal Washery and on down towards the Pumphouse
and the south-west coast. "your pod" is a red ring in the middle of it.
A dashed line (the old Company line) starts at Ermita Halt, runs east past the Coal Washery,
south-east to below Gatekeeper's Lodge, then east-north-east across the water to Grindle Row and on
east beyond it.
Water: a long inlet comes down from the north between Ermita Head and the east, widening into
"Ermita Sound" (written on the water); a big bay fills the south-west below Ermita Head; another
inlet reaches up from the south in the middle; open sea fills the north-east, with a few small
islands.
Middle: CWM DORAN, land beyond Ermita Sound. Grindle Row (a row of small black squares: houses)
sits on its north shore where the dashed line lands; a small inlet bites into it in the middle;
Maestro Pit and Hollow Cross Junction are small squares to the south-east. The land runs on south
from there, long and ragged, to the bottom edge, with more land across a channel to its east.
East: a wide sea with small islands, and beyond it coasts with no names on them: a broad headland
in the south-east with a small round island off its east shore, a promontory reaching out of the
east edge above it, and more land along the north-east corner."""


def _art():
    spec = importlib.util.spec_from_file_location("valley_map", ROOT / "art" / "map" / "valley_map.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def _r(v, step=10):
    return int(round(v / step) * step)


def caption():
    vm = _art()
    p, _rails = vm.places()
    L = vm.locale("en")
    marks = [("capsule", "your pod (a red ring)")]
    for rid in ("minor1", "limekilns", "halt", "washery", "incline", "pumphouse", "minor2", "grindle", "maestro", "hollowcross"):
        key = f"toc-place.{rid}"
        if rid in p and key in L:
            kind = "a row of small black squares" if rid == "grindle" else "the name only" if rid == "halt" else "a small square"
            marks.append((rid, f"{L[key]} ({kind})"))
    lines = [DESCRIPTION, "", "Marks on it, west to east (x grows east, y grows south):"]
    for rid, text in sorted(marks, key=lambda m: p[m[0]][0]):
        x, y = p[rid]
        lines.append(f"  {text}: about [{_r(x)}, {_r(y)}]")
    gx, gy = p["gorge"]
    lines.append(f"  the words \"{L['toc-place.gorge']}\" written on the water: about [{_r(gx)}, {_r(gy - 34 / vm.SCALE)}]")
    lines.append(f"  ERMITA HEAD written large about [-1000, -480]; CWM DORAN about [{_r(p['doran'][0] - 50)}, {_r(p['doran'][1] - 150)}]")
    lines += ["", "A sketch of the picture (~ water, . land; letters are the marks):"]
    lines += sketch(vm, p, marks)
    v = vm.VIEW
    lines.append(f"  (the picture spans x {v[0]} to {v[2]}, y {v[1]} to {v[3]}; each character is about "
                 f"{(v[2] - v[0]) // COLS} tiles wide, {(v[3] - v[1]) // ROWS} tall)")
    return "\n".join(lines) + "\n"


COLS, ROWS = 73, 20
LETTERS = {"capsule": "P", "minor1": "B", "limekilns": "L", "halt": "H", "washery": "W", "incline": "I",
           "pumphouse": "U", "minor2": "G", "grindle": "R", "maestro": "M", "hollowcross": "X"}


def sketch(vm, p, marks):
    a = np.asarray(Image.open(PNG).convert("RGB")).astype(int)[10:-10, 10:-10]  # inside the frame
    h, w = a.shape[:2]
    sea = (np.abs(a - np.array(vm.SEA)).sum(-1) < 40)
    grid = []
    for r in range(ROWS):
        row = []
        for c in range(COLS):
            y0, y1 = r * h // ROWS, (r + 1) * h // ROWS
            x0, x1 = c * w // COLS, (c + 1) * w // COLS
            row.append("~" if sea[y0:y1, x0:x1].mean() > 0.4 else ".")
        grid.append(row)
    legend = []
    for rid, text in marks:
        px, py = vm.tile_to_out(*p[rid])
        c, r = int((px - 10) * COLS / w), int((py - 10) * ROWS / h)
        if 0 <= c < COLS and 0 <= r < ROWS:
            grid[r][c] = LETTERS[rid]
            legend.append(f"{LETTERS[rid]} {text.split(' (')[0]}")
    out = ["  +" + "-" * COLS + "+"] + ["  |" + "".join(row) + "|" for row in grid] + ["  +" + "-" * COLS + "+"]
    out.append("  " + "; ".join(legend))
    return out


def main():
    OUT.write_text(caption(), encoding="utf-8")
    print(OUT)


if __name__ == "__main__":
    main()
