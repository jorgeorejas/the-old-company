# Hoja de comparación: los iconos del mod junto a cuatro oficiales, en ranuras de inventario
# como las de Factorio, a 64 px y a 2x; debajo las tecnologías junto a tres oficiales.
#   python3 sheet.py   (lee ../../referencias/icons, que no se sube)
from PIL import Image, ImageDraw
REF = "../../referencias/icons"
OFF = ["coal", "stone-furnace", "boiler", "iron-chest"]
OURS = ["washed-coal", "coal-washery", "lime-kiln", "incline-tub", "flooded-shaft", "archive-box",
        "company-boiler", "pithead", "coal-bunker", "brick-stack"]
BG = (36, 35, 36, 255); SLOT = (49, 48, 49, 255)
def slot(icon, s):
    pad = s // 8; w = s + 2 * pad
    im = Image.new("RGBA", (w, w), SLOT); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w-1, w-1], outline=(20, 20, 20, 255))
    d.line([(1, 1), (w-2, 1)], fill=(70, 69, 70, 255)); d.line([(1, 1), (1, w-2)], fill=(70, 69, 70, 255))
    d.line([(1, w-2), (w-2, w-2)], fill=(28, 27, 28, 255)); d.line([(w-2, 1), (w-2, w-2)], fill=(28, 27, 28, 255))
    ic = icon.resize((s, s), Image.NEAREST if s > 64 else Image.LANCZOS)
    im.alpha_composite(ic, (pad, pad)); return im
def row(names, s, sep):
    tiles = [slot(Image.open(n).convert("RGBA"), s) for n in names]
    w = tiles[0].width; out = Image.new("RGBA", (len(tiles) * (w + 4) + sep, w), BG)
    x = 0
    for i, t in enumerate(tiles):
        if i == len(OFF): x += sep
        out.alpha_composite(t, (x, 0)); x += w + 4
    return out
files = [f"{REF}/{n}.png" for n in OFF] + [f"{n}.png" for n in OURS]
r1, r2 = row(files, 64, 24), row(files, 128, 48)
tech = [f"{REF}/tech-{n}.png" for n in ["steam-power", "advanced-material-processing", "logistics"]] + \
       ["tech-coal-washing.png", "tech-company-brickwork.png"]
tt = Image.new("RGBA", (len(tech) * 268 + 24, 264), BG)
for i, f in enumerate(tech):
    t = Image.new("RGBA", (264, 264), SLOT); t.alpha_composite(Image.open(f).convert("RGBA"), (4, 4))
    tt.alpha_composite(t, (i * 268 + (24 if i >= 3 else 0), 0))
W = max(r1.width, r2.width, tt.width) + 32
sheet = Image.new("RGBA", (W, r1.height + r2.height + tt.height + 64), BG)
y = 16
for r in (r1, r2, tt): sheet.alpha_composite(r, (16, y)); y += r.height + 16
sheet.save("sheet.png")
