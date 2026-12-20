"""Render the Company's instruments and fittings (art/blender/props.py) into Factorio sprites.

usage: python3 art/blender/make_props.py [path to a Python with bpy] [samples] [names...]
Writes mod/the-old-company/graphics/entity/props/<name>.png (stretched x sqrt 2; the shadow laid
under the object in the same image, except for the dial, an entity's sprite with its own shadow
layer), the list mod/the-old-company/prototypes/props_list.lua (file, size, scale, shift and what
the script needs: where the lens, the holds or the plate's face are) and a contact sheet
art/props/preview.png (art/props/ships.png when only the ships are rendered). 64 px a tile (scale
0.5), the ships and their ore too since the fifth pass (they were 32 px). A ship also gets
<name>-wake.png, the foam round its hull at the waterline, the same size and shift, drawn under it;
the collier <name>-rig.png too, its masts and derricks alone, drawn over the ore in its holds.
$TOC_BLENDER_THREADS caps Cycles' threads."""
import ast, math, os, subprocess, sys
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "mod", "the-old-company", "graphics", "entity", "props")
LIST = os.path.join(ROOT, "mod", "the-old-company", "prototypes", "props_list.lua")
PY = sys.argv[1] if len(sys.argv) > 1 else "python3.11"
SAMPLES = sys.argv[2] if len(sys.argv) > 2 else "48"
ONLY = sys.argv[3:]

# name, props.py args, pixels a tile in the mod (64 or 32), shadow apart (an entity's layer)
PROPS = [
    ("dial", ["dial"], 64, True),
    ("lamp", ["lamp"], 64, False),
    ("stationboard", ["stationboard"], 64, False),
] + [(f"leverframe-{n}", ["leverframe", str(n)], 64, False) for n in range(1, 7)] + [
    ("lever-pulled", ["lever", "pulled"], 64, False),
    ("lever-back", ["lever", "back"], 64, False),
    ("ship-collier", ["ship", "collier", "10", "40"], 64, False),
    ("ship-tanker", ["ship", "tanker", "9", "28"], 64, False),
    ("shaft", ["shaft"], 64, False),
    ("footing-3x3", ["footing", "3", "3"], 64, False),
    ("footing-2x1", ["footing", "2", "1"], 64, False),
    ("coil", ["coil"], 64, False),
    ("numberplate", ["numberplate"], 64, False),
    ("jetty", ["jetty", "base"], 64, False),
    ("jetty-arm-stowed", ["jetty", "stowed"], 64, False),
    ("jetty-arm-out", ["jetty", "out"], 64, False),
    ("pipe-trench", ["trench", "40"], 64, False),
]


def stretch(i, k=1.0):
    return i.resize((round(i.width * k), round(i.height * math.sqrt(2) * k)), Image.LANCZOS)


def glow_sprite(path):
    # the lit glass of a lamp: a soft white disc, tinted by the script (no render needed)
    n = 64
    im = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    px = im.load()
    for y in range(n):
        for x in range(n):
            d = math.hypot(x - n / 2 + 0.5, y - n / 2 + 0.5) / (n / 2)
            if d < 1:
                a = 1.0 if d < 0.72 else max(0.0, (1 - d) / 0.28)
                v = int(255 * (1 - 0.25 * d * d))
                px[x, y] = (v, v, v, int(255 * a))
    im.save(path, optimize=True)


def lua(v):
    if isinstance(v, (list, tuple)):
        return "{" + ", ".join(lua(x) for x in v) + "}"
    if isinstance(v, dict):
        return "{" + ", ".join(f"{k} = {lua(x)}" for k, x in v.items()) + "}"
    if isinstance(v, float):
        return f"{v:.4f}".rstrip("0").rstrip(".")
    return str(v)


def main():
    os.makedirs(OUT, exist_ok=True)
    tmp = os.path.join(OUT, "_render.png")
    old = {}
    if os.path.exists(LIST) and ONLY:
        # keep the entries not rendered this time
        for line in open(LIST):
            line = line.strip()
            if line.startswith('["'):
                old[line.split('"')[1]] = line
    entries = {}
    sheet = []
    for name, args, ppt, apart in PROPS:
        if ONLY and name not in ONLY:
            continue
        r = subprocess.run([PY, os.path.join(HERE, "props.py"), tmp, SAMPLES] + args, check=True,
                           capture_output=True, text=True)
        c = extra = None
        for line in r.stdout.splitlines():
            if line.startswith("CENTER_Y"):
                c = float(line.split()[1])
            if line.startswith("EXTRA"):
                extra = ast.literal_eval(line[6:])
        k = ppt / 64
        m = stretch(Image.open(tmp).convert("RGBA"), k)
        s = stretch(Image.open(tmp.replace(".png", "-shadow.png")).convert("RGBA"), k)
        sh = Image.new("RGBA", s.size, (0, 0, 0, 0))
        sh.putalpha(s.split()[-1].point(lambda v: int(v * 0.6)))
        e = {"width": m.width, "height": m.height, "scale": 32 / ppt, "shift": (0.0, -c)}
        if apart:
            m.save(os.path.join(OUT, name + ".png"), optimize=True)
            sh.save(os.path.join(OUT, name + "-shadow.png"), optimize=True)
            e["shadow"] = 1
        else:
            out = Image.new("RGBA", m.size, (0, 0, 0, 0))
            out.alpha_composite(sh); out.alpha_composite(m)
            out.save(os.path.join(OUT, name + ".png"), optimize=True)
        for key, v in (extra or {}).items():
            e[key] = v
        entries[name] = e
        wake_png = tmp.replace(".png", "-wake.png")
        bg = Image.new("RGBA", m.size, (73, 66, 52, 255) if not name.startswith("ship-") else (31, 98, 118, 255))
        if os.path.exists(wake_png):
            w = stretch(Image.open(wake_png).convert("RGBA"), k)
            w.save(os.path.join(OUT, name + "-wake.png"), optimize=True)
            entries[name + "-wake"] = {"width": w.width, "height": w.height, "scale": 32 / ppt, "shift": (0.0, -c)}
            os.remove(wake_png)
            bg.alpha_composite(w)
        rig_png = tmp.replace(".png", "-rig.png")
        if os.path.exists(rig_png):
            g = stretch(Image.open(rig_png).convert("RGBA"), k)
            g.save(os.path.join(OUT, name + "-rig.png"), optimize=True)
            entries[name + "-rig"] = {"width": g.width, "height": g.height, "scale": 32 / ppt, "shift": (0.0, -c)}
            os.remove(rig_png)
        bg.alpha_composite(sh); bg.alpha_composite(m)
        sheet.append(bg.resize((max(1, bg.width * 32 // ppt // 2), max(1, bg.height * 32 // ppt // 2))))
        print(name, m.size, "c", c, extra or "", flush=True)
        # the collier's holds: ore heaped in each (the hold fills as the tipple loads it)
        if name == "ship-collier" and extra and "hatch" in extra:
            w, h = extra["hatch"]
            r = subprocess.run([PY, os.path.join(HERE, "props.py"), tmp, SAMPLES, "ore", str(w), str(h), str(extra["hold_z"])],
                               check=True, capture_output=True, text=True)
            c2 = float([l for l in r.stdout.splitlines() if l.startswith("CENTER_Y")][0].split()[1])
            o = stretch(Image.open(tmp).convert("RGBA"), k)
            o.save(os.path.join(OUT, "ore-hold.png"), optimize=True)
            entries["ore-hold"] = {"width": o.width, "height": o.height, "scale": 32 / ppt, "shift": (0.0, -c2)}
            # the contact sheet shows the collier loaded too: ore in every hold
            full = bg.copy()
            for dy in extra["hatches"]:
                at = (full.width // 2 - o.width // 2, round(full.height / 2 + (dy + c - c2) * ppt) - o.height // 2)
                full.alpha_composite(o, at)
            if os.path.exists(os.path.join(OUT, name + "-rig.png")):
                full.alpha_composite(Image.open(os.path.join(OUT, name + "-rig.png")).convert("RGBA"))
            sheet.append(full.resize((max(1, full.width * 32 // ppt // 2), max(1, full.height * 32 // ppt // 2))))
            print("ore-hold", o.size, "c", c2, flush=True)
    for f in (tmp, tmp.replace(".png", "-shadow.png")):
        if os.path.exists(f): os.remove(f)
    glow_sprite(os.path.join(OUT, "glow.png"))
    entries["glow"] = {"width": 64, "height": 64, "scale": 0.5, "shift": (0.0, 0.0)}
    lines = ["-- Generated by art/blender/make_props.py: the props' sprites (file, size, scale, shift) and",
             "-- where on each the script draws (a lamp's lens, the collier's holds, a number plate's face).",
             "return {"]
    for name, e in entries.items():
        old.pop(name, None)
        lines.append(f'  ["{name}"] = {lua(e)},')
    for line in old.values():
        lines.append("  " + line)
    lines.append("}")
    open(LIST, "w").write("\n".join(lines) + "\n")
    if sheet and ONLY and all(n.startswith("ship-") for n in ONLY):
        W = sum(i.width for i in sheet)
        H = max(i.height for i in sheet)
        out = Image.new("RGBA", (W, H), (31, 98, 118, 255))
        x = 0
        for i in sheet:
            out.alpha_composite(i, (x, 0)); x += i.width
    elif sheet:
        W = max(i.width for i in sheet)
        H = sum(i.height for i in sheet)
        out = Image.new("RGBA", (W, H), (73, 66, 52, 255))
        y = 0
        for i in sheet:
            out.alpha_composite(i, (0, y)); y += i.height
    if sheet:
        os.makedirs(os.path.join(ROOT, "art", "props"), exist_ok=True)
        ships = ONLY and all(n.startswith("ship-") for n in ONLY)
        out.save(os.path.join(ROOT, "art", "props", "ships.png" if ships else "preview.png"), optimize=True)


if __name__ == "__main__":
    main()
