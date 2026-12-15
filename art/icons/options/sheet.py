# Hojas de las opciones en ranuras de inventario, a 64 px y a 2x.
#   python3 art/icons/options/sheet.py
#   -> options/sheet.png: solo lo nuestro (se sube)
#   -> options/sheet-vs-official.png: junto a iconos oficiales (arte de Wube: no se sube)
import os
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
REF = os.path.join(HERE, "../../../referencias/icons")
OURS = ["coal-washery-a", "coal-washery-b", "pithead-a", "pithead-b", "pithead-c"]
OLD = ["../coal-washery.png", "../pithead.png", "../coal-bunker.png"]
OFF = ["boiler", "steam-engine", "iron-chest", "wooden-chest", "steel-chest"]
BG = (36, 35, 36, 255); SLOT = (49, 48, 49, 255)
def slot(path, s):
    pad = s // 8; w = s + 2 * pad
    im = Image.new("RGBA", (w, w), SLOT); d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w-1, w-1], outline=(20, 20, 20, 255))
    d.line([(1, 1), (w-2, 1)], fill=(70, 69, 70, 255)); d.line([(1, 1), (1, w-2)], fill=(70, 69, 70, 255))
    d.line([(1, w-2), (w-2, w-2)], fill=(28, 27, 28, 255)); d.line([(w-2, 1), (w-2, w-2)], fill=(28, 27, 28, 255))
    ic = Image.open(path).convert("RGBA").crop((0, 0, 64, 64))
    im.alpha_composite(ic.resize((s, s), Image.NEAREST), (pad, pad)); return im
def build(groups, out):
    rows = []
    for s in (64, 128):
        tiles = []
        for g in groups:
            tiles += [slot(p, s) for p in g] + [None]
        w = s + 2 * (s // 8); gap = s // 3
        row = Image.new("RGBA", (sum(w + 4 if t else gap for t in tiles), w), BG); x = 0
        for t in tiles:
            if t is None: x += gap; continue
            row.alpha_composite(t, (x, 0)); x += w + 4
        rows.append(row)
    sh = Image.new("RGBA", (max(r.width for r in rows) + 32, sum(r.height for r in rows) + 48), BG); y = 16
    for r in rows: sh.alpha_composite(r, (16, y)); y += r.height + 16
    sh.save(os.path.join(HERE, out))
ours = [os.path.join(HERE, f"{n}.png") for n in OURS]
old = [os.path.join(HERE, p) for p in OLD]
build([ours, old], "sheet.png")
build([[f"{REF}/{n}.png" for n in OFF], ours, old], "sheet-vs-official.png")
