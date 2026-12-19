"""Render every Company sign (art/blender/sign.py) and turn each into its Factorio sprite pair.

usage: python3 art/blender/make_signs.py [path to a Python with bpy] [samples]
Writes mod/the-old-company/graphics/entity/signs/<kind>-<W>[-i].png and -shadow.png (stretched x sqrt 2,
64 px a tile, shift (0, -0.375) in data.lua; -i: with the icon's cream roundel) and a contact sheet
art/sign/preview.png. The widths here and the loops in data.lua (toc-sign-board-3..10[-i],
toc-sign-plate-2..10[-i], toc-sign-plaque-2..10) are the same. Pass kinds to render only those
(board, plate, plaque)."""
import math, os, subprocess, sys
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "mod", "the-old-company", "graphics", "entity", "signs")
PY = sys.argv[1] if len(sys.argv) > 1 else "python3.11"
SAMPLES = sys.argv[2] if len(sys.argv) > 2 else "48"
KINDS = ([("board", w, r) for w in range(3, 11) for r in (0, 1)] + [("plate", w, r) for w in range(2, 11) for r in (0, 1)]
         + [("plaque", w, 0) for w in range(2, 11)] + [("plaque", 1, 0)])
ONLY = sys.argv[3:]


def stretch(i):
    return i.resize((i.width, round(i.height * math.sqrt(2))), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.join(OUT, "_render.png")
    sheet = []
    for kind, w, r in KINDS:
        if ONLY and kind not in ONLY: continue
        subprocess.run([PY, os.path.join(HERE, "sign.py"), kind, str(w), tmp, SAMPLES, str(r)], check=True,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        m = stretch(Image.open(tmp).convert("RGBA"))
        s = stretch(Image.open(tmp.replace(".png", "-shadow.png")).convert("RGBA"))
        sh = Image.new("RGBA", s.size, (0, 0, 0, 0))
        sh.putalpha(s.split()[-1].point(lambda v: int(v * 0.6)))
        name = f"{kind}-{w}" + ("-i" if r else "")
        m.save(os.path.join(OUT, name + ".png"), optimize=True)
        sh.save(os.path.join(OUT, name + "-shadow.png"), optimize=True)
        bg = Image.new("RGBA", m.size, (73, 66, 52, 255))
        bg.alpha_composite(sh); bg.alpha_composite(m)
        sheet.append(bg)
        print(name, m.size, flush=True)
    for f in (tmp, tmp.replace(".png", "-shadow.png")):
        if os.path.exists(f): os.remove(f)
    W = max(i.width for i in sheet)
    H = sum(i.height for i in sheet)
    out = Image.new("RGBA", (W, H), (73, 66, 52, 255))
    y = 0
    for i in sheet:
        out.alpha_composite(i, (0, y)); y += i.height
    os.makedirs(os.path.join(ROOT, "art", "sign"), exist_ok=True)
    out.save(os.path.join(ROOT, "art", "sign", "preview.png"), optimize=True)


if __name__ == "__main__":
    main()
