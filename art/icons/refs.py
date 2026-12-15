# Prepara las referencias en grande sobre magenta: iconos 64 -> 512 (x8 vecino), tech 256 -> 512.
import sys, os
from PIL import Image
R = "../../referencias/icons"; OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
for f in [f for f in os.listdir(R) if f.endswith(".png")]:
    im = Image.open(f"{R}/{f}").convert("RGBA")
    im = im.resize((512, 512), Image.NEAREST if im.width == 64 else Image.LANCZOS)
    bg = Image.new("RGBA", im.size, (255, 0, 255, 255)); bg.alpha_composite(im)
    bg.convert("RGB").save(f"{OUT}/{f}")
w = Image.open("../washery/vertex-2.png").convert("RGBA")
w = w.crop(w.getbbox()); s = 512 / max(w.size); w = w.resize((int(w.width*s), int(w.height*s)), Image.LANCZOS)
bg = Image.new("RGBA", (512, 512), (255, 0, 255, 255)); bg.alpha_composite(w, ((512-w.width)//2, (512-w.height)//2))
bg.convert("RGB").save(f"{OUT}/washery-sprite.png")
