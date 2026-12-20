"""The epilogue's pictures: Morwen's three postcards and the two victory screens (v0.13.1).

They are composed here from our own in-game pictures (the headless renders of tools/factorio/render.py
and screenshots under art/screens/), never drawn from nothing: each picture is cropped from a source,
toned a little warm, and framed as a postcard (a cream border, a stamp in the corner) or, for the
victory screen, as a tall plate of 400 x 600 like the game's own victory-space-age.png.

    python3 -m tools.factorio.postcards              # from the sources below
    python3 -m tools.factorio.postcards --list       # which source each picture uses

Sources (relative to the repo; the first that exists is used):
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageOps

REPO = Path(__file__).resolve().parents[2]
OUT = REPO / "mod" / "the-old-company" / "graphics" / "gui"
SHOTS = REPO / "art" / "screens" / "epilogue-0.13.1"

# picture -> (size, [sources, first found wins], focus (0..1, 0..1) of the crop)
PICTURES = {
    # P1, another planet: the station whole (finish) / Saint Orrin's quay and harbour (villages)
    "postcard-1f": ((380, 220), ["upcast-finished.png", "art/screens/act4-0.13.0/upcast.png"], (0.5, 0.5)),
    "postcard-1v": ((380, 220), ["orrin-harbour.png", "art/screens/act3-0.11.2/staithe-awake-tipple.png"], (0.5, 0.5)),
    # P2, a village's deliveries: Grindle Row
    "postcard-2f": ((380, 220), ["grindle.png", "art/screens/valle-nauvis/doran.png"], (0.5, 0.5)),
    "postcard-2v": ((380, 220), ["grindle-hall.png", "grindle.png", "art/screens/valle-nauvis/doran.png"], (0.5, 0.5)),
    # P3, signing off: Relay 7 aboard (finish) / the empty desk and the harbour (villages)
    "postcard-3f": ((380, 220), ["relay-seven.png", "art/screens/act4-0.13.0/upcast-radio.png"], (0.6, 0.45)),
    "postcard-3v": ((380, 220), ["orrin-morwen.png", "orrin-harbour.png", "art/screens/act3-0.11.2/thornfell-causeway.png"], (0.5, 0.5)),
    # the victory screens
    "ending-finish": ((400, 600), ["upcast-finished.png", "art/screens/act4-0.13.0/upcast.png"], (0.5, 0.5)),
    "ending-villages": ((400, 600), ["grindle-hall.png", "upcast-hull.png", "art/screens/act4-0.13.0/upcast.png"], (0.5, 0.5)),
}
__doc__ += "\n".join(f"  {k}: {', '.join(v[1])}" for k, v in PICTURES.items())

CREAM = (236, 226, 204)
INK = (120, 92, 64)


def source(names):
    for n in names:
        for p in (SHOTS / n, REPO / n):
            if p.exists():
                return p
    raise SystemExit(f"none of the sources exists: {names}")


def crop(img, size, focus):
    w, h = size
    scale = max(w / img.width, h / img.height)
    img = img.resize((max(w, round(img.width * scale)), max(h, round(img.height * scale))), Image.LANCZOS)
    fx, fy = focus
    x = min(max(0, round(img.width * fx - w / 2)), img.width - w)
    y = min(max(0, round(img.height * fy - h / 2)), img.height - h)
    return img.crop((x, y, x + w, y + h))


def warm(img):
    img = img.convert("RGB")
    img = ImageEnhance.Color(img).enhance(0.8)
    img = ImageEnhance.Contrast(img).enhance(1.05)
    tone = Image.new("RGB", img.size, (255, 226, 180))
    return Image.blend(img, Image.composite(img, tone, Image.new("L", img.size, 200)), 0.25)


def postcard(img, size):
    w, h = size
    border = 10
    inner = crop(img, (w - 2 * border, h - 2 * border), (0.5, 0.5))
    card = Image.new("RGB", size, CREAM)
    card.paste(warm(inner), (border, border))
    d = ImageDraw.Draw(card)
    d.rectangle((border - 1, border - 1, w - border, h - border), outline=INK, width=1)
    # the stamp, top right: a perforated square with a small relay mast
    sx, sy, s = w - border - 46, border + 6, 40
    d.rectangle((sx, sy, sx + s, sy + s), fill=CREAM, outline=INK, width=2)
    for k in range(0, s + 1, 6):
        for px, py in ((sx + k, sy), (sx + k, sy + s), (sx, sy + k), (sx + s, sy + k)):
            d.ellipse((px - 1.5, py - 1.5, px + 1.5, py + 1.5), fill=INK)
    mx = sx + s // 2
    d.line((mx, sy + 8, mx, sy + s - 8), fill=INK, width=2)
    d.line((mx - 8, sy + s - 8, mx, sy + 14), fill=INK, width=1)
    d.line((mx + 8, sy + s - 8, mx, sy + 14), fill=INK, width=1)
    d.arc((mx - 10, sy + 4, mx + 10, sy + 20), 200, 340, fill=INK, width=1)
    # the postmark rings across the stamp's edge
    d.arc((sx - 30, sy + 6, sx + 10, sy + 46), 300, 60, fill=INK, width=1)
    d.arc((sx - 26, sy + 10, sx + 6, sy + 42), 300, 60, fill=INK, width=1)
    return card


def plate(img, size):
    w, h = size
    pic = warm(crop(img, size, (0.5, 0.5)))
    # a soft vignette, as the game's own victory pictures have
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rectangle((24, 24, w - 24, h - 24), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(28))
    dark = Image.new("RGB", size, (24, 20, 16))
    return Image.composite(pic, dark, mask)


def main(argv):
    if "--list" in argv:
        for k, (size, names, _) in PICTURES.items():
            try:
                print(f"{k}: {source(names).relative_to(REPO)}")
            except SystemExit as e:
                print(f"{k}: {e}")
        return 0
    OUT.mkdir(parents=True, exist_ok=True)
    for k, (size, names, focus) in PICTURES.items():
        src = source(names)
        img = Image.open(src).convert("RGB")
        img = crop(img, (round(size[0] * 1.6), round(size[1] * 1.6)), focus) if k.startswith("postcard") else img
        out = postcard(img, size) if k.startswith("postcard") else plate(img, size)
        out.save(OUT / f"{k}.png", optimize=True)
        print(f"{k}.png <- {src.relative_to(REPO)}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
