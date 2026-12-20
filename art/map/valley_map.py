"""The Valley as an old Company survey map, for the start screen (scripts/valley_map.lua).

Reads the preview that tools/factorio/valley_preview.py makes of the scenario's saved map
(art/screens/nauvis/valley-8960000-coast.png, 4 tiles a pixel, from the Valley's north-west
corner at -2000, -1250), redraws it as ink on paper and writes the names in English and Spanish (from the mod's
locale files) into mod/the-old-company/graphics/gui/valley-map-{en,es}.png.

    python3 art/map/valley_map.py [preview.png]
"""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
MOD = ROOT / "mod" / "the-old-company"
OUT = MOD / "graphics" / "gui"
SRC = ROOT / "art" / "screens" / "nauvis" / "valley-8960000-coast.png"

TPP = 4                                  # tiles per preview pixel
ORIGIN = (-2000, -1250)                  # the preview's top-left tile (terrain.lua, T.BOUNDS)
# tiles shown: acts I and II, and since 0.10.2 the coast of acts III and IV, still unnamed
# (apuesta, 18 Dec 2026, Claude: their names go on the plan with their acts)
VIEW = (-1500, -820, 2800, 1300)
SCALE = 0.4                              # output pixels per tile
PAPER = np.array([233, 222, 190], float)
SEA = np.array([196, 210, 203], float)
INK = (62, 48, 36)
SEA_INK = (92, 116, 120)
FONT = "/usr/share/fonts/truetype/liberation/LiberationSerif-{}.ttf"
# Times New Roman has the same metrics as Liberation Serif (macOS)
FONT_MAC = "/System/Library/Fonts/Supplemental/Times New Roman{}.ttf"
MAC_STYLE = {"Regular": "", "Bold": " Bold", "Italic": " Italic", "BoldItalic": " Bold Italic"}


def font(style, size):
    for path in (FONT.format(style), FONT_MAC.format(MAC_STYLE.get(style, ""))):
        try:
            return ImageFont.truetype(path, size)
        except OSError:
            pass
    return ImageFont.load_default()


def locale(lang):
    out = {}
    for f in (MOD / "locale" / lang).glob("*.cfg"):
        sec = ""
        for line in f.read_text(encoding="utf-8").splitlines():
            m = re.match(r"\[(.+)\]", line)
            if m:
                sec = m.group(1)
            elif "=" in line:
                k, v = line.split("=", 1)
                out[f"{sec}.{k}"] = v
    return out


def lua_num(text, pat):
    m = re.search(pat, text)
    return float(m.group(1)), float(m.group(2))


def places():
    l1 = (MOD / "layout.lua").read_text(encoding="utf-8")
    l2 = (MOD / "layout-act2.lua").read_text(encoding="utf-8")
    p = {}
    for t in (l1, l2):
        for m in re.finditer(r'id = "(\w+)",[^}]*?x = (-?\d+), y = (-?\d+)', t):
            p[m.group(1)] = (float(m.group(2)), float(m.group(3)))
    p["capsule"] = lua_num(l1, r"capsule = \{x = (-?\d+), y = (-?\d+)")
    p["halt"] = lua_num(l1, r"halt = \{x = (-?\d+), y = (-?\d+)")
    p["gorge"] = lua_num(l1, r"label = \{x = (-?\d+), y = (-?\d+)")
    p["doran"] = lua_num(l2, r"doran = \{x = (-?\d+), y = (-?\d+)")
    rails = []
    for t in (l1, l2):
        m = re.search(r"old_rail = \{(.*?)\},? *(--|\n)", t)
        rails.append([(float(a), float(b)) for a, b in re.findall(r"\{(-?\d+), (-?\d+)\}", m.group(1))])
    return p, rails


def box(a, r):
    """Mean over a (2r+1) square, edges clamped (numpy only)."""
    r = max(1, int(round(r)))
    p = np.pad(a.astype(float), r, mode="edge")
    c = np.cumsum(np.cumsum(p, 0), 1)
    c = np.pad(c, ((1, 0), (1, 0)))
    k = 2 * r + 1
    return (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / (k * k)


def blur(a, r):
    for _ in range(3):
        a = box(a, r / 1.7)
    return a


def classify(src):
    a = np.asarray(Image.open(src).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    deep = (r == 24) & (g == 70) & (b == 104)
    shallow = (r == 52) & (g == 120) & (b == 160)
    sand = (r == 196) & (g == 182) & (b == 136)
    cliff = (r == 58) & (g == 40) & (b == 30)
    water = (deep | shallow).astype(float)
    elev = np.clip((r - 84) / 50.0, 0, 1) * 40
    elev[water > 0] = -3
    elev[sand] = 1
    # markers (ruins, ores, capsule, village, rail) and cliffs: take the land under them
    marker = ~(deep | shallow | sand) & ((b > g) | (r > 200) | (r < 70))
    hole = marker | cliff
    # fill the holes from their neighbours (repeated blur, keeping known pixels)
    known = np.where(hole, 0.0, elev)
    weight = (~hole).astype(float)
    for _ in range(12):
        kb = box(known * weight, 2)
        wb = box(weight, 2)
        fill = np.where(wb > 1e-6, kb / np.maximum(wb, 1e-6), 0)
        known = np.where(hole & (weight == 0) & (wb > 1e-6), fill, known)
        weight = np.where(hole & (weight == 0) & (wb > 1e-6), 1.0, weight)
        known = np.where(hole, np.where(weight > 0, known, 0), elev)
    elev = known
    elev[water > 0] = -3
    return water, elev, cliff


def tile_to_out(x, y):
    return (x - VIEW[0]) * SCALE, (y - VIEW[1]) * SCALE


def render(src):
    water, elev, cliff = classify(src)
    # crop the preview to the view (with a margin for smoothing)
    x0, y0 = int((VIEW[0] - ORIGIN[0]) / TPP), int((VIEW[1] - ORIGIN[1]) / TPP)
    x1, y1 = int((VIEW[2] - ORIGIN[0]) / TPP), int((VIEW[3] - ORIGIN[1]) / TPP)
    ow, oh = int((VIEW[2] - VIEW[0]) * SCALE), int((VIEW[3] - VIEW[1]) * SCALE)

    def up(arr, resample=Image.BICUBIC):
        im = Image.fromarray(arr[y0:y1, x0:x1].astype(np.float32), mode="F")
        return np.asarray(im.resize((ow, oh), resample))
    smooth = blur
    sea = smooth(up(water), 2.2) > 0.5
    height = smooth(up(elev), 3)
    cl = up(cliff.astype(float), Image.BILINEAR) > 0.35

    img = np.empty((oh, ow, 3), float)
    shade = np.clip(height / 40.0, 0, 1)[..., None]
    img[:] = PAPER * (1 - 0.10 * shade)
    img[sea] = SEA
    out = Image.fromarray(img.astype(np.uint8), "RGB")

    seamask = Image.fromarray((sea * 255).astype(np.uint8), "L")
    # water lining: a few thin lines that follow the coast out to sea, as on engraved maps
    d = ImageDraw.Draw(out)
    grown = seamask.point(lambda v: 255 - v)  # land
    lines = np.zeros((oh, ow), bool)
    prev = np.asarray(grown) > 127
    for k in range(1, 6):
        grown = grown.filter(ImageFilter.MaxFilter(5 if k == 1 else 7))
        cur = np.asarray(grown) > 127
        edge = cur & ~np.asarray(grown.filter(ImageFilter.MinFilter(3))).astype(bool)
        lines |= edge & sea & (k % 2 == 1 or k < 3)
        prev = cur
    arr = np.asarray(out).copy()
    arr[lines] = (arr[lines] * 0.55 + np.array(SEA_INK) * 0.45).astype(np.uint8)
    # coastline in ink
    land = ~sea
    coast = land & ~np.asarray(Image.fromarray((land * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))).astype(bool)
    arr[coast] = INK
    # contours every 8 of elevation, faint
    lv = (height // 12).astype(int)
    cont = land & ((lv != np.roll(lv, 1, 0)) | (lv != np.roll(lv, 1, 1))) & (height > 4)
    arr[cont] = (arr[cont] * 0.8 + np.array(INK) * 0.2).astype(np.uint8)
    # cliffs: short hachures
    ys, xs = np.nonzero(cl & land)
    out = Image.fromarray(arr, "RGB")
    d = ImageDraw.Draw(out)
    for x, y in zip(xs[::3], ys[::3]):
        d.line([(x, y), (x + 1, y + 2)], fill=INK)
    return out


MARGIN = 14  # labels stay this far inside the picture's edge, clear of the frame drawn over it


def label(d, xy, text, size, style="Regular", fill=INK, anchor="mm", halo=True):
    f = font(style, size)
    # a name that would cross the frame is moved in, for any language (Herreria de Brookhead
    # was cut at the west edge of the Spanish map, 20 Dec 2026)
    w, h = d.im.size
    x0, y0, x1, y1 = d.textbbox(xy, text, font=f, anchor=anchor, stroke_width=3 if halo else 0)
    dx = max(0, MARGIN - x0) - max(0, x1 - (w - MARGIN))
    dy = max(0, MARGIN - y0) - max(0, y1 - (h - MARGIN))
    # and one that would touch a name already written moves up or down until it is clear
    # (the Spanish washery and incline names touched, 20 Dec 2026)
    placed = getattr(d, "toc_labels", None)
    if placed is None:
        placed = d.toc_labels = []
    pad = 2
    for step in [0] + [k * s for k in range(1, 13) for s in (-2, 2)]:
        box = (x0 + dx - pad, y0 + dy + step - pad, x1 + dx + pad, y1 + dy + step + pad)
        if box[1] >= MARGIN - pad and box[3] <= h - MARGIN + pad and not any(
                box[0] < b[2] and b[0] < box[2] and box[1] < b[3] and b[1] < box[3] for b in placed):
            dy += step
            break
    placed.append((x0 + dx, y0 + dy, x1 + dx, y1 + dy))
    xy = (xy[0] + dx, xy[1] + dy)
    if halo:
        d.text(xy, text, font=f, fill=fill, anchor=anchor, stroke_width=3, stroke_fill=(233, 222, 190))
    else:
        d.text(xy, text, font=f, fill=fill, anchor=anchor)


def annotate(base, lang, p, rails):
    L = locale("en" if lang == "en" else "es-ES")
    T = {
        "en": {"title": "THE VALLEY", "sub": "Survey of the Company's lands · relay 7 copy",
               "capsule": "your pod", "act1": "ERMITA HEAD", "act2": "CWM DORAN", "line": "old Company line"},
        "es": {"title": "EL VALLE", "sub": "Plano de las tierras de la Compañía · copia del relé 7",
               "capsule": "tu cápsula", "act1": "ERMITA HEAD", "act2": "CWM DORAN", "line": "vieja línea de la Compañía"},
    }[lang]
    im = base.copy()
    d = ImageDraw.Draw(im)
    # old line: dashed ink
    for line in rails:
        pts = [tile_to_out(*q) for q in line]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            n = max(1, int(((bx - ax) ** 2 + (by - ay) ** 2) ** 0.5 / 6))
            for k in range(n):
                if k % 2 == 0:
                    t0, t1 = k / n, (k + 1) / n
                    d.line([(ax + (bx - ax) * t0, ay + (by - ay) * t0), (ax + (bx - ax) * t1, ay + (by - ay) * t1)],
                           fill=INK, width=2)
    # ruins: small squares; capsule: a ring
    for rid in ("washery", "pumphouse", "limekilns", "incline", "minor1", "minor2", "maestro", "hollowcross"):
        if rid in p:
            x, y = tile_to_out(*p[rid])
            d.rectangle([x - 4, y - 4, x + 4, y + 4], outline=INK, width=2)
    gx, gy = tile_to_out(*p["grindle"])
    for k in range(-2, 3):
        d.rectangle([gx + k * 6 - 2, gy - 3, gx + k * 6 + 2, gy + 3], fill=INK)
    cx, cy = tile_to_out(*p["capsule"])
    d.ellipse([cx - 7, cy - 7, cx + 7, cy + 7], outline=(150, 40, 30), width=3)
    label(d, (cx, cy - 18), T["capsule"], 16, "Italic", fill=(150, 40, 30))

    names = {
        "washery": ("toc-place.washery", (40, 16)), "pumphouse": ("toc-place.pumphouse", (0, 16)),
        "limekilns": ("toc-place.limekilns", (0, -16)), "incline": ("toc-place.incline", (0, -16)),
        "minor1": ("toc-place.minor1", (0, -16)), "minor2": ("toc-place.minor2", (0, 16)),
        "halt": ("toc-place.halt", (-60, 16)), "grindle": ("toc-place.grindle", (0, -16)),
        "maestro": ("toc-place.maestro", (0, -16)), "hollowcross": ("toc-place.hollowcross", (0, -20)),
    }
    for rid, (key, (dx, dy)) in names.items():
        if rid in p and key in L:
            x, y = tile_to_out(*p[rid])
            label(d, (x + dx, y + dy), L[key], 15)
    sx, sy = tile_to_out(*p["gorge"])
    label(d, (sx, sy - 34), L["toc-place.gorge"], 18, "Italic", fill=SEA_INK, halo=False)
    ax, ay = tile_to_out(-1000, -480)
    label(d, (ax, ay), T["act1"], 30, "Bold")
    bx, by = tile_to_out(*p["doran"])
    label(d, (bx - 20, by - 60), T["act2"], 30, "Bold")
    # title cartouche
    w, h = im.size
    bx0 = w - 450
    d.rectangle([bx0, 14, w - 14, 84], fill=(233, 222, 190), outline=INK, width=2)
    d.rectangle([bx0 + 5, 19, w - 19, 79], outline=INK, width=1)
    label(d, ((bx0 + w - 14) / 2, 40), T["title"], 28, "Bold", halo=False)
    label(d, ((bx0 + w - 14) / 2, 66), T["sub"], 14, "Italic", halo=False)
    # frame
    d.rectangle([0, 0, w - 1, h - 1], outline=INK, width=4)
    d.rectangle([7, 7, w - 8, h - 8], outline=INK, width=1)
    # north arrow
    nx, ny = w - 50, 140
    d.polygon([(nx, ny - 30), (nx - 9, ny + 6), (nx, ny), (nx + 9, ny + 6)], fill=INK)
    label(d, (nx, ny + 22), "N", 18, "Bold", halo=False)
    return im


def main(argv):
    src = Path(argv[1]) if len(argv) > 1 else SRC
    p, rails = places()
    base = render(src)
    OUT.mkdir(parents=True, exist_ok=True)
    for lang in ("en", "es"):
        im = annotate(base, lang, p, rails)
        path = OUT / f"valley-map-{lang}.png"
        im.save(path, optimize=True)
        print(path, im.size)


if __name__ == "__main__":
    main(sys.argv)
