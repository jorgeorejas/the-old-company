"""Hojas de contacto del arte del mod para docs/proceso/arte.md.

    python3 art/proceso/hojas.py

Solo usa lo nuestro: los gráficos del mod, los archivos de trabajo de art/ y versiones
anteriores sacadas del historial de git (git show <commit>:<ruta>). Nada de Wube.
Escribe en art/proceso/ PNG de 1600 px de ancho como mucho.
"""
import io
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "art" / "proceso"
MOD = ROOT / "mod" / "the-old-company" / "graphics"
ART = ROOT / "art"
MAXW = 1600

BG = (30, 30, 31)          # fondo de la hoja
DIRT = (73, 66, 52)        # el color de tierra de make_sprite.py / repaint.py
SLOT = (49, 48, 49)        # ranura de inventario (como art/icons/options/sheet.py)
INK = (226, 222, 214)
DIM = (150, 146, 140)
MINIO = (217, 71, 43)      # borde rojo minio de los bocetos (docs/arte.md)


def font(size, bold=False):
    for p in (f"/System/Library/Fonts/Supplemental/Arial{' Bold' if bold else ''}.ttf",
              f"/usr/share/fonts/truetype/dejavu/DejaVuSans{'-Bold' if bold else ''}.ttf"):
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


F_TITLE, F_HEAD, F_LAB, F_SMALL = font(26, True), font(17, True), font(14), font(12)


def load(path):
    return Image.open(path).convert("RGBA")


def git_img(commit, path):
    data = subprocess.run(["git", "-C", str(ROOT), "show", f"{commit}:{path}"],
                          capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(data)).convert("RGBA")


def on(color, im, pad=0):
    bg = Image.new("RGBA", (im.width + 2 * pad, im.height + 2 * pad), color + (255,))
    bg.alpha_composite(im, (pad, pad))
    return bg


def composite(main, shadow=None):
    """Sprite como se ve en el juego: sombra debajo, sobre tierra."""
    bg = Image.new("RGBA", main.size, DIRT + (255,))
    if shadow is not None:
        bg.alpha_composite(shadow)
    bg.alpha_composite(main)
    return bg


def slot(icon, s):
    pad = s // 8
    w = s + 2 * pad
    im = Image.new("RGBA", (w, w), SLOT + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, w - 1, w - 1], outline=(20, 20, 20, 255))
    d.line([(1, 1), (w - 2, 1)], fill=(70, 69, 70, 255))
    d.line([(1, 1), (1, w - 2)], fill=(70, 69, 70, 255))
    im.alpha_composite(icon.resize((s, s), Image.NEAREST if s % icon.width == 0 else Image.LANCZOS), (pad, pad))
    return im


def text_h(f):
    return f.getbbox("Ág")[3] + 3


class Sheet:
    """Hoja de filas: cada fila es una lista de (imagen, [líneas de etiqueta], marcada)."""

    def __init__(self, title, subtitle=""):
        self.title, self.subtitle, self.rows = title, subtitle, []

    def row(self, head, cells, gap=18):
        self.rows.append((head, cells, gap))

    def save(self, name):
        M = 24
        blocks = []
        for head, cells, gap in self.rows:
            nlab = max(len(c[1]) for c in cells)
            lab_h = nlab * text_h(F_LAB) + 6
            img_h = max(c[0].height for c in cells)
            w = sum(c[0].width for c in cells) + gap * (len(cells) - 1)
            blocks.append((head, cells, gap, img_h, lab_h, w))
        W = min(MAXW, max(b[5] for b in blocks) + 2 * M)
        H = M + text_h(F_TITLE) + (text_h(F_LAB) if self.subtitle else 0) + 10
        for head, cells, gap, img_h, lab_h, w in blocks:
            H += (text_h(F_HEAD) + 6 if head else 0) + img_h + lab_h + 22
        sheet = Image.new("RGBA", (W, H), BG + (255,))
        d = ImageDraw.Draw(sheet)
        y = M
        d.text((M, y), self.title, font=F_TITLE, fill=INK)
        y += text_h(F_TITLE)
        if self.subtitle:
            d.text((M, y), self.subtitle, font=F_LAB, fill=DIM)
            y += text_h(F_LAB)
        y += 10
        for head, cells, gap, img_h, lab_h, w in blocks:
            if head:
                d.text((M, y), head, font=F_HEAD, fill=INK)
                y += text_h(F_HEAD) + 6
            x = M
            for im, labels, mark in cells:
                oy = y + img_h - im.height  # alineadas por abajo, como en el suelo
                sheet.alpha_composite(im, (x, oy))
                if mark:
                    d.rectangle([x - 3, oy - 3, x + im.width + 2, oy + im.height + 2], outline=MINIO, width=3)
                ly = y + img_h + 6
                for i, t in enumerate(labels):
                    d.text((x, ly), t, font=F_LAB if i == 0 else F_SMALL,
                           fill=(MINIO if (mark and i == 0) else INK) if i == 0 else DIM)
                    ly += text_h(F_LAB)
                x += im.width + gap
            y += img_h + lab_h + 22
        assert sheet.width <= MAXW, name
        sheet.convert("RGB").save(OUT / name, optimize=True)
        print(name, sheet.size)


def fit(im, maxw):
    if im.width <= maxw:
        return im
    k = maxw / im.width
    return im.resize((maxw, round(im.height * k)), Image.LANCZOS)


# --- 1. Sprites del mapa, a tamaño real del archivo ---------------------------------------
ENT = [("coal-washery", "Lavadero"), ("lime-kiln", "Horno de cal"), ("company-boiler", "Caldera"),
       ("flooded-shaft", "Pozo inundado"), ("pithead", "Bocamina"), ("incline-tub", "Vagoneta"),
       ("spoil-heap", "Escombrera")]
s = Sheet("Sprites del mapa que lleva el mod",
          "graphics/entity: imagen + sombra sobre tierra, a tamaño del archivo (64 px por casilla)")
cells = []
for f, es in ENT:
    m = load(MOD / "entity" / f"{f}.png")
    sh = load(MOD / "entity" / f"{f}-shadow.png")
    cells.append((composite(m, sh), [es, f"{f}.png", f"{m.width}×{m.height}"], False))
s.row(None, cells, gap=16)
s.save("sprites-sheet.png")

# --- 2. Iconos y tecnologías ----------------------------------------------------------------
ICONS = [("icon-coal-washery", "Lavadero"), ("icon-washed-coal", "Carbón lavado"),
         ("icon-lime-kiln", "Horno de cal"), ("icon-brick-stack", "Ladrillos"),
         ("icon-company-boiler", "Caldera"), ("icon-flooded-shaft", "Pozo inundado"),
         ("icon-pithead", "Bocamina"), ("icon-coal-bunker", "Carbonera"),
         ("icon-incline-tub", "Vagoneta"), ("icon-spoil-heap", "Escombrera"),
         ("icon-archive-box", "Caja de archivo"), ("relay-radio", "Radio"),
         ("icon-notice-board", "Tablón de obras"), ("icon-farm", "Huerto"),
         ("icon-grain", "Grano"), ("icon-bread", "Pan"), ("icon-tins", "Conservas")]
s = Sheet("Iconos del mod", "graphics/icons a 2× (64 px → 128) en ranura de inventario; tecnologías a 256 px")
for i in range(0, len(ICONS), 9):
    s.row("Acto I" if i == 0 else "Acto I (cont.) y acto II",
          [(slot(load(MOD / "icons" / f"{f}.png"), 128), [es, f + ".png"], False) for f, es in ICONS[i:i + 9]],
          gap=14)
s.row("Tecnologías", [(on(SLOT, load(MOD / "technology" / f"{f}.png")), [es, f + ".png"], False)
                      for f, es in (("tech-coal-washing", "Lavado del carbón"),
                                    ("tech-company-brickwork", "Ladrillería de la Compañía"))], gap=24)
s.save("icons-sheet.png")

# --- 3. Lavadero: dos maquetas y seis tomas ------------------------------------------------
W = ART / "washery"
old_blockout = git_img("6022413", "art/washery/blender-preview.png")
s = Sheet("Lavadero: maqueta de Blender y tomas de Vertex",
          "Recortadas a la silueta exacta de la maqueta. En rojo, la que lleva el mod.")
s.row("1.ª maqueta (15 dic, 6022413): remate redondo provisional",
      [(old_blockout, ["Maqueta Blender", "blender-preview (git 6022413)"], False)] +
      [(load(W / f"vertex-{n}-preview.png"), [f"Toma {n}", "en el mod v0.3.1" if n == 2 else ""], n == 2)
       for n in (1, 2, 3)], gap=16)
s.row("2.ª maqueta (21afb48): olla de hierro en la chimenea; toma 2 como referencia extra",
      [(load(W / "blender-preview.png"), ["Maqueta Blender", "blender-preview.png"], False)] +
      [(load(W / f"vertex-{n}-preview.png"), [f"Toma {n}", "en el mod (51509fe)" if n == 4 else ""], n == 4)
       for n in (4, 5, 6)], gap=16)
s.save("washery-variants.png")

# --- 4. Horno de cal: base cuadrada, base redonda -------------------------------------------
K = ART / "limekiln"
s = Sheet("Horno de cal: de la base cuadrada a la redonda",
          "Las tomas 1 y 3 hicieron torre redonda; la 2 respetó la base. Luego la base se hizo redonda (c38d242).")
s.row("Base cuadrada (d05d0e4) y tomas 1–3 (09c3e71)",
      [(git_img("d05d0e4", "art/limekiln/blender-preview.png"), ["Maqueta cuadrada", "git d05d0e4"], False)] +
      [(load(K / f"vertex-{n}-preview.png"), [f"Toma {n}", "en el mod 09c3e71" if n == 2 else ""], n == 2)
       for n in (1, 2, 3)], gap=16)
s.row("Base redonda (c38d242) y tomas 4–5 (543c39b), con la 3 como referencia",
      [(load(K / "blender-preview.png"), ["Maqueta redonda", "blender-preview.png"], False)] +
      [(load(K / f"vertex-{n}-preview.png"), [f"Toma {n}", "en el mod" if n == 4 else ""], n == 4)
       for n in (4, 5)], gap=16)
s.save("limekiln-variants.png")

# --- 5. Ruinas del acto I: maqueta y tomas ---------------------------------------------------
PICK = {"boiler": 1, "shaft": 1, "pithead": 2, "tub": 2, "spoilheap": 2}
NAMES = {"boiler": "Caldera de la Compañía", "shaft": "Pozo inundado", "pithead": "Bocamina",
         "tub": "Vagoneta", "spoilheap": "Escombrera"}
s = Sheet("Ruinas del acto I: maqueta de Blender y tomas de Vertex (468e2bd)",
          "repaint.py, recortadas a la silueta de la maqueta. En rojo, la toma que lleva el mod.")
for key in ("boiler", "shaft", "pithead"):
    D = ART / key
    n = len(list(D.glob("vertex-*-preview.png")))
    s.row(NAMES[key], [(load(D / "blender-preview.png"), ["Maqueta"], False)] +
          [(load(D / f"vertex-{i}-preview.png"), [f"Toma {i}"], i == PICK[key]) for i in range(1, n + 1)], gap=14)
s.save("ruins-takes.png")

# Las piezas pequeñas (1×1), a 2× para que se vean
s = Sheet("Ruinas pequeñas del acto I (a 2×)",
          "La escombrera tuvo 5 tomas: Vertex convirtió el tablón en rocas en todas.")
for key in ("tub", "spoilheap"):
    D = ART / key
    n = len(list(D.glob("vertex-*-preview.png")))
    x2 = lambda im: im.resize((im.width * 2, im.height * 2), Image.NEAREST)
    s.row(NAMES[key], [(x2(load(D / "blender-preview.png")), ["Maqueta"], False)] +
          [(x2(load(D / f"vertex-{i}-preview.png")), [f"Toma {i}"], i == PICK[key]) for i in range(1, n + 1)], gap=14)
s.save("ruins-small-takes.png")

# --- 6. Antes y después: los primeros dibujos en código de v0.3 frente a lo de ahora ----------
s = Sheet("Antes y después: v0.3 (5cc5efd) frente a lo que lleva el mod",
          "Lavadero v0.3: la imagen isométrica de IA rechazada (PR 1); su icono es la misma imagen encogida. "
          "El resto de v0.3: art/sprites/draw_icons.py.")
pairs = [("icons/icon-coal-washery.png", "Lavadero"), ("icons/icon-washed-coal.png", "Carbón lavado")]
cells = []
for p, es in pairs:
    cells.append((slot(git_img("5cc5efd", f"mod/the-old-company/graphics/{p}"), 128),
                  [es, "v0.3, IA rechazada" if "washery" in p else "v0.3, en código"], False))
    cells.append((slot(load(MOD / p), 128), [es, "ahora"], True))
cells.append((slot(git_img("ef03035", "mod/the-old-company/graphics/icons/icon-spoil-heap.png"), 128),
              ["Escombrera", "maqueta (ef03035)"], False))
cells.append((slot(load(MOD / "icons/icon-spoil-heap.png"), 128), ["Escombrera", "ahora"], True))
s.row("Iconos", cells, gap=14)
tech = []
for p, es in (("technology/tech-coal-washing.png", "Lavado del carbón"),
              ("technology/tech-company-brickwork.png", "Ladrillería")):
    tech.append((on(SLOT, git_img("5cc5efd", f"mod/the-old-company/graphics/{p}").resize((192, 192), Image.LANCZOS)),
                 [es, "v0.3, en código"], False))
    tech.append((on(SLOT, load(MOD / p).resize((192, 192), Image.LANCZOS)), [es, "ahora"], True))
s.row("Tecnologías (a 192 px)", tech, gap=14)
old_w = git_img("5cc5efd", "mod/the-old-company/graphics/entity/coal-washery.png")
s.row("Sprite del lavadero en el mapa", [
    (composite(old_w), ["v0.3", "imagen de IA rechazada, 256×240"], False),
    (composite(load(MOD / "entity/coal-washery.png"), load(MOD / "entity/coal-washery-shadow.png")),
     ["Ahora", "Blender + Vertex, toma 4, 288×429"], True)], gap=24)
s.save("before-after.png")

# --- 7. Opciones de icono: lavadero a/b, bocamina a/b/c ----------------------------------------
O = ART / "icons" / "options"
s = Sheet("Opciones de icono (0a3ea26) y la elegida (6066641)",
          "Hechas tras el estudio de iconos de edificios y contenedores (art/icons/STYLE.md). En rojo, la del mod.")
s.row("Lavadero", [(slot(git_img("7c4f177", "art/icons/coal-washery.png"), 128), ["1.ª tanda", "git 7c4f177"], False)] +
      [(slot(load(O / f"coal-washery-{k}.png"), 128), [f"Opción {k}"], k == "a") for k in "ab"], gap=14)
s.row("Bocamina", [(slot(git_img("7c4f177", "art/icons/pithead.png"), 128), ["1.ª tanda", "git 7c4f177"], False)] +
      [(slot(load(O / f"pithead-{k}.png"), 128), [f"Opción {k}"], k == "c") for k in "abc"], gap=14)
s.save("icon-options.png")
