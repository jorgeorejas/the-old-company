"""The scenario picture and the mod thumbnail, from real in-game shots (20 dic 2026, v0.15.0).

    python3 marketing/keyart/finalise.py            # both
    python3 marketing/keyart/finalise.py preview    # only scenarios/the-old-company/image.png
    python3 marketing/keyart/finalise.py thumbnail  # only thumbnail.png

marketing/make_visuals.py calls these too, so a rerun of the whole kit writes the same pictures.

Writes:
  mod/the-old-company/scenarios/the-old-company/image.png
      1920x1080, what New game shows beside the scenario: the Company tanker berthed at the Saint Orrin
      jetty (act III, zoom 1), graded, a vignette and the "THE OLD COMPANY" board bottom right.
      256-colour PNG (octree + Floyd-Steinberg), ~0.8 MB; the lossless file was 3.4 MB.
  mod/the-old-company/thumbnail.png
      144x144: the collier's bow with a hold full of coal (act III, zoom 1), the same board, minium frame.

Sources (real client screenshots, game.take_screenshot, GUI hidden, Alt off; no AI art, no upscaling):
  tanker: --tanker PATH, else marketing/keyart/src/orrin-quay-tanker_z1.png if it is there (the lossless
      PNG the shipped picture was made from: 4.2 MB, so not in git), else
      art/screens/tanker/orrin-quay-tanker_z1.jpg (the same capture saved as JPEG; the result differs
      only by JPEG noise).
  collier: marketing/keyart/src/staithe-collier-loaded_z1-bow.png, the 512x512 crop (box 864,60,1376,572)
      of the lossless ships-branch shot whose JPEG is art/screens/ships/staithe-collier-loaded_z1.jpg.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from compose import MINIO, PANEL, grade, plate, vignette  # noqa: E402

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
MOD = ROOT / "mod" / "the-old-company"
TANKER_PNG = HERE / "src" / "orrin-quay-tanker_z1.png"
TANKER_JPG = ROOT / "art" / "screens" / "tanker" / "orrin-quay-tanker_z1.jpg"
COLLIER_BOW = HERE / "src" / "staithe-collier-loaded_z1-bow.png"


def preview(tanker=None):
    src = Path(tanker) if tanker else (TANKER_PNG if TANKER_PNG.exists() else TANKER_JPG)
    if src == TANKER_JPG:
        print(f"note: no {TANKER_PNG.relative_to(ROOT)}; building the preview from the JPEG copy, so image.png "
              "will differ from the shipped one by JPEG noise (git checkout it to keep the shipped file)")
    tk = Image.open(src).convert("RGB")
    assert tk.size == (1920, 1080), tk.size
    g = vignette(grade(tk, warm=0.25, cool_water=0.5), 0.5)
    im = plate(g, corner="br", height=92, margin=(70, 64)).convert("RGB")
    out = MOD / "scenarios" / "the-old-company" / "image.png"
    # 256 colours: octree keeps the minium red and the water (median cut turned the red edge brown)
    im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG).save(out, optimize=True)
    return out


def thumbnail():
    t = Image.open(COLLIER_BOW).convert("RGB")
    assert t.size == (512, 512), t.size
    t = vignette(grade(t, warm=0.2, cool_water=0.6, bright=0.95), 0.55, inner=0.4)
    # a bigger board than the preview's, so the name still reads at 144 (letters ~11 px)
    pl = plate(Image.new("RGB", (1400, 400), (0, 0, 0)), height=80, corner="tl", margin=(0, 0), shadow=False)
    board = pl.crop(pl.getbbox())
    if board.width > 452:
        board = board.resize((452, round(board.height * 452 / board.width)), Image.LANCZOS)
    t.paste(board, ((512 - board.width) // 2, 512 - board.height - 20))
    d = ImageDraw.Draw(t)
    for i in range(4):
        d.rectangle((i, i, 511 - i, 511 - i), outline=MINIO if i < 3 else PANEL)
    out = MOD / "thumbnail.png"
    t.resize((144, 144), Image.LANCZOS).save(out, optimize=True)
    return out


if __name__ == "__main__":
    args = sys.argv[1:]
    tanker = None
    if "--tanker" in args:
        i = args.index("--tanker")
        tanker = args[i + 1]
        del args[i:i + 2]
    for name in args or ["preview", "thumbnail"]:
        p = preview(tanker) if name == "preview" else thumbnail()
        print(p.relative_to(ROOT), Image.open(p).size, p.stat().st_size, "bytes")
