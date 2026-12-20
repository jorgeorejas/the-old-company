"""Marketing visuals for The Old Company, built only from our own material.

    python3 marketing/make_visuals.py

Writes:
  marketing/key-art.jpg                  1920x1080, title + logline over an in-game shot
  marketing/banner.jpg                   1280x720 (16:9) for the mod portal gallery
  mod/the-old-company/thumbnail.png      144x144, the mod list / portal thumbnail
  mod/the-old-company/scenarios/the-old-company/image.png
                                         480x270, the scenario's picture in New game

Sources (no AI art, no Factorio graphics files):
  marketing/source/*.jpg   full-size (1920x1200) shots of the awake Act I ruins, drawn headless by
                           `python3 -m tools.factorio screens --at NAME=X,Y@ZOOM` (see marketing/README.md)
  art/screens/ships/staithe-collier-loaded_z05.jpg   the ore staithe with a loaded collier alongside
                           (act III), drawn the same way (tools/factorio/screens.py)
  mod/the-old-company/graphics/...   our own sprites and icons

Fonts are the ones that ship with macOS (DIN Condensed, Charter, Avenir Next Condensed).
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
MK = ROOT / "marketing"
SRC = MK / "source"
GFX = ROOT / "mod" / "the-old-company" / "graphics"

# palette of the design sketches (docs/arte.md)
PANEL = (22, 25, 28)        # #16191c
MINIO = (217, 71, 43)       # #d9472b
PAPER = (240, 232, 218)
DIM = (196, 188, 174)

SUP = "/System/Library/Fonts/Supplemental/"
SYS = "/System/Library/Fonts/"

TITLE = "THE OLD COMPANY"
KICKER = "A STORY SCENARIO FOR FACTORIO 2.1"
LOGLINE = ("Land in a valley a mining company abandoned thirty years ago, and bring its "
           "ruined works back to life by working out what each one is missing.")
STATUS = "FOUR ACTS AND AN EPILOGUE  ·  PEACEFUL  ·  SPACE AGE OPTIONAL"
QUOTE = "“Don’t trust the maps on the walls; the Company drew them for shareholders.”"
QUOTE_BY = "MORWEN HALE, RELAY SEVEN"


def font(name, size, index=0):
    for base in (SUP, SYS):
        p = Path(base) / name
        if p.exists():
            return ImageFont.truetype(str(p), size, index=index)
    raise SystemExit(f"font not found: {name} (this script expects macOS system fonts)")


def din(size):
    return font("DIN Condensed Bold.ttf", size)


def charter(size, italic=False):
    return font("Charter.ttc", size, index=1 if italic else 0)


def avenir(size, weight="Demi Bold"):
    idx = {"Bold": 0, "Demi Bold": 2, "Medium": 5, "Regular": 7, "Heavy": 8}[weight]
    return font("Avenir Next Condensed.ttc", size, index=idx)


def tracked(draw, xy, text, fnt, fill, tracking=0):
    """Text with letter spacing (Pillow has none)."""
    x, y = xy
    for ch in text:
        draw.text((x, y), ch, font=fnt, fill=fill)
        x += draw.textlength(ch, font=fnt) + tracking
    return x


def tracked_width(draw, text, fnt, tracking=0):
    return sum(draw.textlength(ch, font=fnt) for ch in text) + tracking * (len(text) - 1)


def wrap(draw, text, fnt, width):
    lines, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if draw.textlength(t, font=fnt) <= width:
            cur = t
        else:
            lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def cover(im, size, focus=(0.5, 0.5)):
    """Scale and crop to fill size, keeping the focus point in view."""
    w, h = size
    s = max(w / im.width, h / im.height)
    im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    x = min(max(0, round(im.width * focus[0] - w / 2)), im.width - w)
    y = min(max(0, round(im.height * focus[1] - h / 2)), im.height - h)
    return im.crop((x, y, x + w, y + h))


def shade(im, left=0.9, hold=0.3, stop=0.62, bottom=0.5):
    """Darken in the panel colour: solid-ish up to `hold` of the width, fading out by `stop`
    (room for the text), plus a little at the bottom edge."""
    w, h = im.size
    col = []
    for x in range(w):
        f = x / w
        t = 1.0 if f <= hold else max(0.0, 1 - (f - hold) / (stop - hold))
        col.append(left * t * t * (3 - 2 * t))  # smoothstep
    a = Image.new("L", (w, h), 0)
    px = a.load()
    for y in range(h):
        b = max(0.0, (y / h - 0.75) / 0.25) * bottom
        for x in range(w):
            v = col[x]
            px[x, y] = round(255 * min(1.0, v + b * (1 - v)))
    panel = Image.new("RGB", (w, h), PANEL)
    return Image.composite(panel, im, a)


def grade(im):
    """A slightly cooler, less saturated look so the type reads first."""
    from PIL import ImageEnhance
    im = ImageEnhance.Color(im).enhance(0.82)
    im = ImageEnhance.Contrast(im).enhance(1.06)
    return ImageEnhance.Brightness(im).enhance(0.92)


def key_art():
    W, H = 1920, 1080
    bg = Image.open(SRC / "pumphouse-awake.jpg").convert("RGB")
    im = shade(grade(cover(bg, (W, H), focus=(0.5, 0.4))), left=0.93, hold=0.32, stop=0.58)
    d = ImageDraw.Draw(im)
    x, top = 120, 250
    # kicker with a minio rule
    d.rectangle((x, top, x + 96, top + 6), fill=MINIO)
    tracked(d, (x, top + 34), KICKER, avenir(30, "Demi Bold"), MINIO, tracking=4)
    # title on two lines, DIN condensed like Company signage
    tf = din(196)
    d.text((x - 4, top + 82), "THE OLD", font=tf, fill=PAPER)
    d.text((x - 4, top + 258), "COMPANY", font=tf, fill=PAPER)
    # logline
    lf = charter(40, italic=True)
    y = top + 466
    for line in wrap(d, LOGLINE, lf, 760):
        d.text((x, y), line, font=lf, fill=DIM)
        y += 54
    tracked(d, (x, y + 40), STATUS, avenir(26, "Medium"), (150, 146, 138), tracking=3)
    out = MK / "key-art.jpg"
    im.convert("RGB").save(out, quality=88, optimize=True)
    return out


def banner():
    W, H = 1280, 720
    bg = Image.open(SRC / "limekilns-awake.jpg").convert("RGB")
    im = shade(grade(cover(bg, (W, H), focus=(0.5, 0.62))), left=0.93, hold=0.36, stop=0.62)
    d = ImageDraw.Draw(im)
    x = 80
    d.rectangle((x, 150, x + 64, 154), fill=MINIO)
    tracked(d, (x, 170), KICKER, avenir(21, "Demi Bold"), MINIO, tracking=3)
    tf = din(132)
    d.text((x - 3, 204), "THE OLD", font=tf, fill=PAPER)
    d.text((x - 3, 323), "COMPANY", font=tf, fill=PAPER)
    # the radio: our relay-radio icon and Morwen's first line
    radio = Image.open(GFX / "icons" / "relay-radio.png").convert("RGBA").resize((64, 64), Image.LANCZOS)
    y = 480
    im.paste(radio, (x, y + 2), radio)
    qf = charter(27, italic=True)
    ty = y
    for line in wrap(d, QUOTE, qf, 470):
        d.text((x + 84, ty), line, font=qf, fill=DIM)
        ty += 36
    tracked(d, (x + 84, ty + 8), QUOTE_BY, avenir(18, "Demi Bold"), (150, 146, 138), tracking=2)
    tracked(d, (x, H - 64), STATUS, avenir(19, "Medium"), (150, 146, 138), tracking=2)
    out = MK / "banner.jpg"
    im.convert("RGB").save(out, quality=88, optimize=True)
    return out


def thumbnail():
    """144x144: the coal washery sprite on the dark panel with a minio frame.
    Drawn at 4x and scaled down so the edges stay clean."""
    S = 4
    N = 144 * S
    im = Image.new("RGBA", (N, N), PANEL + (255,))
    # a soft warm glow behind the building
    glow = Image.new("L", (N, N), 0)
    ImageDraw.Draw(glow).ellipse((N * 0.12, N * 0.22, N * 0.88, N * 0.98), fill=90)
    glow = glow.filter(ImageFilter.GaussianBlur(N * 0.09))
    im = Image.composite(Image.new("RGBA", (N, N), (92, 60, 40, 255)), im, glow)
    sprite = Image.open(GFX / "entity" / "coal-washery.png").convert("RGBA")
    sprite = sprite.crop(sprite.getbbox())
    h = round(N * 0.86)
    w = round(sprite.width * h / sprite.height)
    sprite = sprite.resize((w, h), Image.LANCZOS)
    # drop shadow
    sh = Image.new("RGBA", sprite.size, (0, 0, 0, 0))
    sh.putalpha(sprite.getchannel("A").point(lambda a: a * 0.55))
    sh = sh.filter(ImageFilter.GaussianBlur(10))
    px, py = (N - w) // 2, N - h - round(N * 0.06)
    im.alpha_composite(sh, (px + 14, py + 10))
    im.alpha_composite(sprite, (px, py))
    d = ImageDraw.Draw(im)
    b = 4 * S
    d.rectangle((b // 2, b // 2, N - b // 2 - 1, N - b // 2 - 1), outline=MINIO, width=b)
    im = im.resize((144, 144), Image.LANCZOS).convert("RGB")
    out = ROOT / "mod" / "the-old-company" / "thumbnail.png"
    im.save(out, optimize=True)
    return out


def scenario_image():
    """480x270, what New game shows beside the scenario: the ore staithe with a collier alongside
    (an in-game shot, act III) and the title on the dark panel, readable at that size."""
    W, H = 480, 270
    S = 3  # drawn at 3x and scaled down, like the thumbnail
    bg = Image.open(ROOT / "art" / "screens" / "ships" / "staithe-collier-loaded_z05.jpg").convert("RGB")
    im = shade(grade(cover(bg, (W * S, H * S), focus=(0.47, 0.45))), left=0.95, hold=0.30, stop=0.62, bottom=0.0)
    d = ImageDraw.Draw(im)
    x, top = 30 * S, 64 * S
    d.rectangle((x, top, x + 34 * S, top + 2 * S), fill=MINIO)
    tracked(d, (x, top + 12 * S), "A STORY SCENARIO", avenir(11 * S, "Demi Bold"), MINIO, tracking=S)
    tf = din(58 * S)
    d.text((x - S, top + 30 * S), "THE OLD", font=tf, fill=PAPER)
    d.text((x - S, top + 82 * S), "COMPANY", font=tf, fill=PAPER)
    tracked(d, (x, top + 150 * S), "FOUR ACTS  ·  PEACEFUL", avenir(10 * S, "Medium"), DIM, tracking=S)
    im = im.resize((W, H), Image.LANCZOS)
    out = ROOT / "mod" / "the-old-company" / "scenarios" / "the-old-company" / "image.png"
    im.convert("RGB").save(out, optimize=True)
    return out


if __name__ == "__main__":
    import sys
    which = sys.argv[1:] or ["key_art", "banner", "thumbnail", "scenario_image"]
    for p in (globals()[w]() for w in which):
        print(p.relative_to(ROOT), Image.open(p).size)
