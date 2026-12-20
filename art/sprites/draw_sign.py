"""The Company sign (apuesta, 19 dic 2026, Claude): an enamel plate on two iron posts.

Drawn with PIL, no AI: a dark field (#16191c) with a minio red border (#d9472b, docs/arte.md),
a white keyline, rivets, two posts. The game writes the sign's text (a display panel) and
draws its icon on the plate (icon_draw_specification in data.lua).

usage: python3 art/sprites/draw_sign.py   (writes into mod/the-old-company/graphics)
"""
import os
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
G = os.path.join(ROOT, "mod", "the-old-company", "graphics")
SS = 4
W = H = 128  # one tile is 64 px at scale 0.5

FIELD = (22, 25, 28, 255)
MINIO = (217, 71, 43, 255)
KEY = (226, 214, 190, 255)
IRON = (46, 44, 42, 255)
IRON_HI = (88, 84, 78, 255)
RIVET = (170, 160, 140, 255)


def canvas():
    im = Image.new("RGBA", (W * SS, H * SS), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def r(d, box, fill, outline=None, width=0, radius=0):
    x0, y0, x1, y1 = [v * SS for v in box]
    d.rounded_rectangle([x0, y0, x1, y1], radius=radius * SS, fill=fill,
                        outline=outline, width=int(width * SS) if outline else 0)


# plate: 80 x 30 px, a station nameboard, centred in x, its middle 13 px above the tile centre
PX0, PY0, PX1, PY1 = 24, 36, 104, 66


def sign():
    im, d = canvas()
    # posts, behind the plate, down to the ground at y 84
    for x in (40, 84):
        r(d, (x - 2.5, 50, x + 2.5, 86), IRON, (18, 17, 16, 255), 0.8)
        r(d, (x - 2.5, 50, x - 1.2, 86), IRON_HI)
        r(d, (x - 4, 84, x + 4, 87), (30, 28, 26, 255))
    # plate: dark iron rim, minio border, field, keyline
    r(d, (PX0 - 1, PY0 - 1, PX1 + 1, PY1 + 2), (14, 13, 12, 255), radius=3)
    r(d, (PX0, PY0, PX1, PY1), MINIO, radius=3)
    r(d, (PX0 + 4, PY0 + 4, PX1 - 4, PY1 - 4), FIELD, radius=1.5)
    r(d, (PX0 + 6, PY0 + 6, PX1 - 6, PY1 - 6), None, KEY, 0.7, radius=1)
    # enamel sheen on the top of the border, chips at two corners
    r(d, (PX0 + 3, PY0 + 1, PX1 - 3, PY0 + 2), (240, 120, 92, 255))
    for (x, y) in ((PX1 - 9, PY1 - 3), (PX0 + 5, PY0 + 2)):
        d.ellipse([(x - 1.6) * SS, (y - 1.1) * SS, (x + 1.6) * SS, (y + 1.1) * SS], fill=(60, 50, 44, 255))
    # rivets
    for (x, y) in ((PX0 + 2.2, PY0 + 2.2), (PX1 - 2.2, PY0 + 2.2), (PX0 + 2.2, PY1 - 2.2), (PX1 - 2.2, PY1 - 2.2)):
        d.ellipse([(x - 1.2) * SS, (y - 1.2) * SS, (x + 1.2) * SS, (y + 1.2) * SS], fill=RIVET)
    return im.resize((W, H), Image.LANCZOS)


def shadow(main):
    # cast to the lower right, as the game's sun does
    a = main.split()[3].point(lambda v: 150 if v > 0 else 0)
    sh = Image.new("RGBA", main.size, (0, 0, 0, 0))
    # the plate's mask, slanted onto the ground to the right of the posts' feet (y 86)
    sk = a.transform(main.size, Image.AFFINE, (1, 0.6, -60, 0, 1.6, -52), Image.BILINEAR)
    sh.putalpha(sk.filter(ImageFilter.GaussianBlur(1.2)))
    return sh


def icon():
    im = Image.new("RGBA", (64 * SS, 64 * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def b(box, **k):
        x0, y0, x1, y1 = [v * SS for v in box]
        d.rounded_rectangle([x0, y0, x1, y1], **k)
    b((28, 34, 36, 62), radius=SS, fill=IRON)
    b((4, 8, 60, 44), radius=3 * SS, fill=MINIO, outline=(14, 13, 12, 255), width=SS)
    b((10, 14, 54, 38), radius=SS, fill=FIELD)
    b((13, 17, 51, 35), radius=SS, outline=KEY, width=SS)
    return im.resize((64, 64), Image.LANCZOS)


if __name__ == "__main__":
    m = sign()
    m.save(os.path.join(G, "entity", "company-sign.png"))
    shadow(m).save(os.path.join(G, "entity", "company-sign-shadow.png"))
    icon().save(os.path.join(G, "icons", "icon-company-sign.png"))
    prev = Image.new("RGBA", (W, H), (73, 66, 52, 255))
    prev.alpha_composite(shadow(m)); prev.alpha_composite(m)
    prev.resize((W * 3, H * 3), Image.NEAREST).save(os.path.join(ROOT, "art", "sign", "preview.png"))
    print("ok")
