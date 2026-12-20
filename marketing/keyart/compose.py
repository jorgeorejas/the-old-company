"""Key-art compositing for the scenario picture and the mod thumbnail (marketing/keyart/finalise.py).

grade, vignette and plate (the Company's board, drawn in the sign style of docs/arte.md). Pillow only,
fonts from macOS (DIN Condensed Bold, the marketing kit's sign face)."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance, ImageChops

PANEL = (22, 25, 28)       # enamel, #16191c (docs/arte.md)
MINIO = (217, 71, 43)      # minium red, #d9472b
LETTER = (217, 204, 179)   # lib.LETTER {0.85, 0.8, 0.7}
SUP = "/System/Library/Fonts/Supplemental/"

def din(size):
    return ImageFont.truetype(SUP + "DIN Condensed Bold.ttf", size)

def grade(im, sat=0.86, bright=0.95, contrast=1.05, warm=0.0, cool_water=0.0):
    im = im.convert("RGB")
    if cool_water:
        # tame Factorio's saturated teal water: desaturate pixels where blue/green dominate red
        r, g, b = im.split()
        mask = ImageChops.subtract(b, r).point(lambda v: min(255, int(v * 2.2 * cool_water)))
        mask = mask.filter(ImageFilter.GaussianBlur(2))
        muted = ImageEnhance.Brightness(ImageEnhance.Color(im).enhance(0.55)).enhance(0.82)
        im = Image.composite(muted, im, mask)
    im = ImageEnhance.Color(im).enhance(sat)
    im = ImageEnhance.Contrast(im).enhance(contrast)
    im = ImageEnhance.Brightness(im).enhance(bright)
    if warm:
        tint = Image.new("RGB", im.size, (255, 222, 186))
        im = Image.blend(im, ImageChops.multiply(im, tint), warm)
    return im

def vignette(im, strength=0.45, inner=0.55, center=(0.5, 0.5)):
    w, h = im.size
    s = 4
    m = Image.new("L", (w // s, h // s), 0)
    px = m.load()
    cx, cy = center[0] * (w // s), center[1] * (h // s)
    rx, ry = (w // s) * 0.75, (h // s) * 0.75
    for y in range(h // s):
        for x in range(w // s):
            d = (((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2) ** 0.5
            t = max(0.0, min(1.0, (d - inner) / (1.0 - inner + 0.35)))
            px[x, y] = int(255 * strength * t * t * (3 - 2 * t))
    m = m.resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(8))
    return Image.composite(Image.new("RGB", (w, h), (10, 9, 8)), im, m)

def tracked_len(d, text, f, tr):
    return sum(d.textlength(c, font=f) for c in text) + tr * (len(text) - 1)

def tracked(d, xy, text, f, fill, tr):
    x, y = xy
    for c in text:
        d.text((x, y), c, font=f, fill=fill)
        x += d.textlength(c, font=f) + tr

def plate(im, text="THE OLD COMPANY", height=96, corner="bl", margin=(64, 64), shadow=True):
    """The Company's board: dark enamel face, minium-red edge, parchment letters, two posts' bolts."""
    S = 3
    H = height * S
    f = din(int(H * 0.62))
    d0 = ImageDraw.Draw(Image.new("RGB", (8, 8)))
    tr = int(H * 0.035)
    tw = tracked_len(d0, text, f, tr)
    padx = int(H * 0.42)
    W = int(tw + 2 * padx)
    board = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(board)
    r = int(H * 0.06)
    d.rounded_rectangle((0, 0, W - 1, H - 1), r, fill=PANEL + (240,))
    e = max(2, int(H * 0.045))
    i = int(H * 0.07)
    d.rounded_rectangle((i, i, W - 1 - i, H - 1 - i), r, outline=MINIO + (255,), width=e)
    # bolts in the corners of the edge
    br = int(H * 0.028)
    for bx, by in ((i * 0.5, i * 0.5), (W - i * 0.5, i * 0.5), (i * 0.5, H - i * 0.5), (W - i * 0.5, H - i * 0.5)):
        d.ellipse((bx - br, by - br, bx + br, by + br), fill=(120, 112, 100, 255))
    # letters, optically centred (DIN caps sit high in their box)
    bbox = d.textbbox((0, 0), "H", font=f)
    capt, caph = bbox[1], bbox[3] - bbox[1]
    ty = (H - caph) / 2 - capt
    tracked(d, (padx, ty), text, f, LETTER + (255,), tr)
    board = board.resize((W // S, H // S), Image.LANCZOS)
    bw, bh = board.size
    out = im.convert("RGBA")
    mx, my = margin
    x = mx if corner[1] == "l" else out.width - mx - bw
    y = my if corner[0] == "t" else out.height - my - bh
    if shadow:
        sh = Image.new("RGBA", out.size, (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle((x + 6, y + 8, x + bw + 6, y + bh + 8), 6, fill=(0, 0, 0, 150))
        out = Image.alpha_composite(out, sh.filter(ImageFilter.GaussianBlur(10)))
    out.alpha_composite(board, (x, y))
    return out.convert("RGB")

def save(im, path):
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    im.convert("RGB").save(path, optimize=True)
    print(path, im.size)
