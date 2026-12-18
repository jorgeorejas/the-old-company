"""Imágenes compuestas para docs/ (Pillow, sin IA).

    python3 art/docs/make.py

Solo junta lo que ya hay en art/: los archivos de trabajo de cada sprite (art/<pieza>/),
las capturas de art/screens/ y la vista previa del mapa (art/screens/nauvis/). Los
nombres de los sitios salen de los archivos de idioma del mod y sus posiciones de
mod/the-old-company/layout*.lua (las mismas funciones que art/map/valley_map.py).
No mueve ni cambia nada de art/: solo escribe PNG en art/docs/.

Salida:
  valle-plano.png          plano del Valle (actos I y II) con los sitios rotulados
  valle-evolucion.png      el Valle en tres pasos: río dibujado, semilla 4701609, Nauvis
  tomas-<pieza>.png        maqueta de Blender y tomas de Vertex de cada sprite, en orden
  de-maqueta-a-partida.png maqueta, toma elegida y cómo se ve en la partida
  radio-antes-despues.png  la radio arriba a la derecha (v0.5.9) y a la izquierda (v0.5.10)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art"
SCR = ART / "screens"
OUT = ART / "docs"
sys.path.insert(0, str(ART / "map"))
import valley_map  # noqa: E402  (places() y locale())

BG = (30, 30, 31)
DIRT = (73, 66, 52)
INK = (226, 222, 214)
DIM = (150, 146, 140)
MINIO = (217, 71, 43)


def font(size, bold=False, italic=False):
    style = " ".join(s for s, on in (("Bold", bold), ("Italic", italic)) if on)
    cands = [f"/System/Library/Fonts/Supplemental/Arial{' ' + style if style else ''}.ttf",
             f"/usr/share/fonts/truetype/dejavu/DejaVuSans{'-Bold' if bold else ''}.ttf"]
    for p in cands:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


F_TITLE, F_HEAD, F_LAB, F_SMALL = font(24, True), font(16, True), font(14), font(12)


def th(f):
    return f.getbbox("Ág")[3] + 3


def header(w, title, sub):
    h = 20 + th(F_TITLE) + th(F_SMALL) + 12
    im = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 16), title, font=F_TITLE, fill=INK)
    d.text((20, 16 + th(F_TITLE)), sub, font=F_SMALL, fill=DIM)
    return im


def stack(parts, w):
    h = sum(p.height for p in parts) + 16
    im = Image.new("RGB", (w, h), BG)
    y = 0
    for p in parts:
        im.paste(p, (0, y))
        y += p.height
    return im


def row(cells, pad=20, gap=14):
    """cells: [(imagen, rótulo, nota, elegida)] -> franja con rótulos debajo."""
    h_img = max(c[0].height for c in cells)

    def cw(c):
        return max(c[0].width, F_LAB.getbbox(c[1])[2], F_SMALL.getbbox(c[2] or " ")[2])

    w = pad + sum(cw(c) + gap for c in cells) - gap + pad
    h = h_img + 8 + th(F_LAB) + th(F_SMALL) + 10
    im = Image.new("RGB", (w, h), BG)
    d = ImageDraw.Draw(im)
    x = pad
    for img, lab, note, pick in cells:
        y = h_img - img.height
        im.paste(img.convert("RGB"), (x, y))
        if pick:
            d.rectangle([x - 3, y - 3, x + img.width + 2, y + img.height + 2], outline=MINIO, width=3)
        d.text((x, h_img + 8), lab, font=F_LAB, fill=MINIO if pick else INK)
        if note:
            d.text((x, h_img + 8 + th(F_LAB)), note, font=F_SMALL, fill=DIM)
        x += cw((img, lab, note)) + gap
    return im


def load(p):
    return Image.open(p).convert("RGBA")


def fit(im, maxw, maxh, up=False):
    s = min(maxw / im.width, maxh / im.height)
    if s >= 1 and not up:
        return im
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)


def save(im, name):
    OUT.mkdir(parents=True, exist_ok=True)
    p = OUT / name
    im.convert("RGB").save(p, optimize=True)
    print(p.relative_to(ROOT), im.size)


# ---------------------------------------------------------------- tomas por pieza

PIECES = [
    # carpeta, archivo, título, (toma elegida, nota), [(tomas, rótulo de grupo)], escala, nota de la maqueta
    ("washery", "tomas-lavadero.png", "Lavadero de carbón", 4,
     "Tomas 1–3 sobre la 1.ª maqueta (remate redondo); 4–6 sobre la 2.ª (olla de hierro), con la 2 de referencia.",
     6, 0.75, "2.ª maqueta (21afb48)"),
    ("limekiln", "tomas-horno-cal.png", "Horno de cal", 4,
     "Tomas 1–3 sobre la base cuadrada (1 y 3 la hicieron torre); 4–5 sobre la base redonda, con la 3 de referencia.",
     5, 1, "base redonda (c38d242)"),
    ("boiler", "tomas-caldera.png", "Caldera de la Compañía", 1,
     "Tres tomas sobre la maqueta (468e2bd). Solo hay imagen mirando al norte.", 3, 1, "ef03035"),
    ("shaft", "tomas-pozo.png", "Pozo inundado", 1,
     "Tres tomas (468e2bd). La 2 y la 3 cambiaron la forma y dejaron borde magenta.", 3, 1, "ef03035"),
    ("pithead", "tomas-bocamina.png", "Bocamina", 2,
     "Tres tomas (468e2bd). La 1 y la 3 perdieron el montículo de tierra.", 3, 1.4, "ef03035"),
    ("tub", "tomas-vagoneta.png", "Vagoneta", 2,
     "Tres tomas (468e2bd), a 2×. La 3 giró la vagoneta y dejó borde magenta.", 3, 2, "ef03035"),
    ("spoilheap", "tomas-escombrera.png", "Escombrera", 2,
     "Cinco tomas (468e2bd), a 2×. En todas, Vertex convirtió el tablón en rocas.", 5, 2, "ef03035"),
]


def takes_sheet(folder, name, title, pick, sub, n, scale, mock_note):
    d = ART / folder
    cells = []

    def sc(im):
        return im.resize((round(im.width * scale), round(im.height * scale)), Image.NEAREST if scale >= 2 else Image.LANCZOS)

    cells.append((sc(load(d / "blender-preview.png")), "Maqueta", mock_note, False))
    for k in range(1, n + 1):
        cells.append((sc(load(d / f"vertex-{k}-preview.png")), f"Toma {k}", "en el mod" if k == pick else "", k == pick))
    r = row(cells)
    w = max(r.width, 760)
    hd = header(w, f"{title}: maqueta y tomas, en orden",
                sub + " En rojo, la que lleva el mod.")
    body = Image.new("RGB", (w, r.height), BG)
    body.paste(r, (0, 0))
    save(stack([hd, body], w), name)


# ---------------------------------------------------------------- de la maqueta a la partida

# recortes de capturas de un cliente real (art/screens/act1-ruins, v0.5.11, 15 dic). El lavadero y
# el horno de cal no salen: en ninguna captura se ven enteros (la ventana de la guía tapa los hornos).
INGAME = [
    ("boiler", "Caldera de la Compañía", 1, SCR / "act1-ruins/washery-boiler-close.png", (395, 195, 565, 355),
     "zoom 3, v0.5.11"),
    ("shaft", "Pozo inundado", 1, SCR / "act1-ruins/pumphouse-shaft-close.png", (395, 160, 565, 400),
     "zoom 3, v0.5.11; tapado por el icono de fluido"),
    ("pithead", "Bocamina", 2, SCR / "act1-ruins/washery-pithead-close.png", (410, 190, 540, 340),
     "zoom 3, v0.5.11"),
    ("tub", "Vagoneta", 2, SCR / "act1-ruins/incline-tub-close.png", (430, 240, 530, 320),
     "zoom 3, v0.5.11"),
]


def from_mock_to_game():
    H = 230
    rows = []
    for folder, title, pick, shot, box, note in INGAME:
        d = ART / folder
        mock = fit(load(d / "blender-preview.png"), 260, H, up=True)
        take = fit(load(d / f"vertex-{pick}-preview.png"), 260, H, up=True)
        game = fit(Image.open(shot).convert("RGBA").crop(box), 420, H, up=True)
        r = row([(mock, "Maqueta de Blender", "", False),
                 (take, f"Toma {pick} de Vertex", "la que lleva el mod", True),
                 (game, "En la partida", note, False)])
        lab = Image.new("RGB", (r.width, th(F_HEAD) + 10), BG)
        ImageDraw.Draw(lab).text((20, 6), title, font=F_HEAD, fill=INK)
        rows += [lab, r]
    w = max(r.width for r in rows)
    hd = header(w, "De la maqueta a la partida",
                "Maqueta de Blender, toma elegida y recorte de una captura del juego (cliente real, sin retocar).")
    save(stack([hd] + rows, w), "de-maqueta-a-partida.png")


# ---------------------------------------------------------------- radio antes y después

def radio():
    a = load(SCR / "factorio-screens/radio-panel.png")
    b = load(SCR / "radio-left/radio-panel.png")
    r = row([(a, "Antes: arriba a la derecha", "v0.5.9, 15 dic · mensajes a 0:00", False),
             (b, "Después: arriba a la izquierda", "v0.5.10, 15 dic · hora de cada mensaje", True)])
    hd = header(r.width, "La radio: antes y después",
                "Capturas de un cliente real (art/screens/factorio-screens y radio-left).")
    save(stack([hd, r], r.width), "radio-antes-despues.png")


# ---------------------------------------------------------------- el Valle en tres pasos

def valley_evolution():
    old = Image.open(SCR / "claude-project-thread-lj9jyn/valley-before-after.png").convert("RGBA")
    old = old.crop((0, 830, old.width, old.height))          # solo el panel «después»
    seed = load(SCR / "seeds/seed-4701609.png")
    nauvis = load(SCR / "nauvis/valley-8960000.png")
    W = 380
    cells = [(fit(old, W, 500), "1. Río dibujado", "15 dic, v0.7.4 (esquema)", False),
             (fit(seed, W, 500), "2. Semilla 4701609", "16 dic, v0.8.0 (islas)", False),
             (fit(nauvis, W, 500), "3. Nauvis, semilla 8960000", "16 dic, v0.8.0 · la vigente", True)]
    r = row(cells)
    hd = header(r.width, "El Valle en tres pasos",
                "Del río dibujado a mano al terreno de Nauvis tal cual (docs/mapa.md, «Histórico»).")
    save(stack([hd, r], r.width), "valle-evolucion.png")


# ---------------------------------------------------------------- plano del Valle rotulado

TPP, MW, MH = 4, 4000, 2500             # vista previa: 4 casillas por píxel, centrada en 0, 0
VIEW = (-1520, -800, 1700, 1100)         # casillas: actos I y II, con Samar y Emsbach
S = 1.6                                  # píxeles de salida por píxel de la vista previa
MARKS = [(255, 255, 255), (230, 230, 230), (217, 71, 43), (255, 210, 60)]


def clean_preview(im):
    """Quita las marcas de nauvis_seeds.py (cuadros rojos, puntos blancos y amarillos)."""
    a = np.asarray(im.convert("RGB")).astype(int)
    mask = np.zeros(a.shape[:2], bool)
    for c in MARKS:
        mask |= (np.abs(a - c).sum(axis=2) < 8)
    mask = np.asarray(Image.fromarray((mask * 255).astype("uint8")).filter(ImageFilter.MaxFilter(3))) > 0
    out = a.copy()
    # solo rellena con tierra: el agua y la arena de la costa no entran en la media
    water = np.zeros(mask.shape, bool)
    for c in [(24, 70, 104), (52, 120, 160), (196, 182, 136)]:
        water |= (np.abs(a - c).sum(axis=2) < 8)
    # rellena cada píxel marcado con la media de sus vecinos sin marca, de fuera hacia dentro
    for _ in range(40):
        if not mask.any():
            break
        ok = ~mask & ~water
        s = np.zeros_like(out, float)
        n = np.zeros(mask.shape, float)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                s += np.roll(np.roll(out * ok[..., None], dy, 0), dx, 1)
                n += np.roll(np.roll(ok, dy, 0), dx, 1)
        fill = mask & (n > 0)
        out[fill] = (s[fill] / n[fill][:, None]).astype(int)
        mask = mask & ~fill
    return Image.fromarray(out.astype("uint8"))


def labelled_map():
    L = valley_map.locale("es-ES")
    p, rails = valley_map.places()
    p["tallymans"] = (1520.0, 900.0)
    p["emsbach"] = (1500.0, 900.0)
    p["samar"] = (1060.0, 820.0)
    p["bridge"] = (1360.0, 840.0)
    p["grindle_halt"] = (690.0, -44.0)

    src = clean_preview(Image.open(SCR / "nauvis/valley-8960000.png"))
    x0, y0 = (VIEW[0] + MW / 2) / TPP, (VIEW[1] + MH / 2) / TPP
    x1, y1 = (VIEW[2] + MW / 2) / TPP, (VIEW[3] + MH / 2) / TPP
    crop = src.crop((int(x0), int(y0), int(x1), int(y1)))
    base = crop.resize((round(crop.width * S), round(crop.height * S)), Image.LANCZOS)
    # apagar un poco el color para que se lean los rótulos
    grey = Image.new("RGB", base.size, (60, 62, 58))
    base = Image.blend(base, grey, 0.25)

    def xy(x, y):
        return ((x + MW / 2) / TPP - int(x0)) * S, ((y + MH / 2) / TPP - int(y0)) * S

    d = ImageDraw.Draw(base)
    f_place, f_act, f_sea = font(15, True), font(26, True), font(16, italic=True)

    def text(pos, s, f=f_place, fill=(250, 246, 236), anchor="mm"):
        d.text(pos, s, font=f, fill=fill, anchor=anchor, stroke_width=3, stroke_fill=(28, 26, 22))

    # vía vieja de la Compañía: discontinua
    for line in rails:
        pts = [xy(*q) for q in line]
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            n = max(1, int(((bx - ax) ** 2 + (by - ay) ** 2) ** 0.5 / 7))
            for k in range(0, n, 2):
                t0, t1 = k / n, (k + 1) / n
                d.line([(ax + (bx - ax) * t0, ay + (by - ay) * t0), (ax + (bx - ax) * t1, ay + (by - ay) * t1)],
                       fill=(240, 232, 210), width=3)

    def ruin(key, color=MINIO):
        x, y = xy(*p[key])
        d.rectangle([x - 6, y - 6, x + 6, y + 6], fill=color, outline=(28, 26, 22), width=2)
        return x, y

    def village(key):
        x, y = xy(*p[key])
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(255, 210, 60), outline=(28, 26, 22), width=2)
        return x, y

    def halt(key):
        x, y = xy(*p[key])
        d.rectangle([x - 5, y - 3, x + 5, y + 3], fill=(240, 232, 210), outline=(28, 26, 22), width=1)
        return x, y

    # acto I: ruinas que se despiertan (rojo minio)
    for key, (dx, dy, anchor) in {
        "washery": (12, 14, "lm"), "pumphouse": (0, 18, "mm"), "limekilns": (0, -18, "mm"),
        "incline": (0, -18, "mm"), "minor1": (-8, -18, "lm"), "minor2": (0, 18, "mm"),
    }.items():
        x, y = ruin(key)
        text((x + dx, y + dy), L[f"toc-place.{key}"], anchor=anchor)
    # acto II: ruinas grandes y de señales (azul acero)
    STEEL = (90, 160, 220)
    for key, lab, (dx, dy, anchor) in [
        ("maestro", L["toc-place.maestro"], (0, -18, "mm")),
        ("hollowcross", L["toc-place.hollowcross"], (12, 0, "lm")),
        ("tallymans", L["toc-place.tallymans-crossing"], (-12, 0, "rm")),
    ]:
        x, y = ruin(key, STEEL)
        text((x + dx, y + dy), lab, anchor=anchor)
    # pueblos
    for key, lab, (dx, dy, anchor) in [
        ("grindle", L["toc-place.grindle"], (0, 18, "mm")),
        ("lowkessick", L["toc-place.lowkessick"], (-12, 0, "rm")),
    ]:
        x, y = village(key)
        text((x + dx, y + dy), lab, anchor=anchor)
    # apeaderos
    x, y = halt("halt")
    text((x - 10, y + 2), L["toc-place.halt"], font(13), anchor="rm")
    halt("grindle_halt")
    # puente de Emsbach
    bx, by = xy(*p["bridge"])
    d.line([xy(1296, 840), xy(1424, 840)], fill=(255, 210, 60), width=5)
    text((bx, by - 16), "Puente de Emsbach", font(13))
    # cápsula
    cx, cy = xy(*p["capsule"])
    d.ellipse([cx - 9, cy - 9, cx + 9, cy + 9], outline=(255, 255, 255), width=3)
    text((cx - 12, cy - 14), "tu cápsula", font(14, italic=True), anchor="rm")
    # nombres grandes
    text(xy(-1080, -450), "ERMITA HEAD", f_act, (255, 240, 200))
    text(xy(770, 240), "CWM DORAN", f_act, (255, 240, 200))
    text(xy(1150, 980), "SAMAR", font(20, True), (255, 240, 200))
    text(xy(1500, 1040), "EMSBACH", font(20, True), (255, 240, 200))
    gx, gy = xy(*p["gorge"])
    text((gx, gy - 40), L["toc-place.gorge"], f_sea, (200, 225, 240))

    # leyenda
    w, h = base.size
    lx, ly = 16, h - 150
    d.rectangle([lx, ly, lx + 300, h - 16], fill=(28, 26, 22), outline=(120, 112, 96))
    items = [
        (lambda x, y: d.rectangle([x - 6, y - 6, x + 6, y + 6], fill=MINIO), "ruina del acto I"),
        (lambda x, y: d.rectangle([x - 6, y - 6, x + 6, y + 6], fill=STEEL), "ruina del acto II (Pozo y señales)"),
        (lambda x, y: d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(255, 210, 60)), "pueblo"),
        (lambda x, y: d.line([(x - 10, y), (x - 3, y)], fill=(240, 232, 210), width=3) or
         d.line([(x + 3, y), (x + 10, y)], fill=(240, 232, 210), width=3), "vía vieja de la Compañía"),
        (lambda x, y: d.ellipse([x - 8, y - 8, x + 8, y + 8], outline=(255, 255, 255), width=3), "tu cápsula (inicio)"),
    ]
    for k, (draw, lab) in enumerate(items):
        yy = ly + 18 + k * 24
        draw(lx + 20, yy)
        d.text((lx + 40, yy), lab, font=F_LAB, fill=INK, anchor="lm")

    hd = header(w, "El Valle: actos I y II",
                "Vista previa del mapa (Nauvis, semilla 8960000, 4 casillas por píxel) con los sitios de "
                "layout.lua y layout-act2.lua, v0.10.0. Nombres de los archivos de idioma.")
    save(stack([hd, base], w), "valle-plano.png")


def main():
    for args in PIECES:
        takes_sheet(*args)
    from_mock_to_game()
    radio()
    valley_evolution()
    labelled_map()


if __name__ == "__main__":
    main()
