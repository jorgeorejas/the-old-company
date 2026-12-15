# Quita el magenta, recorta al contenido y encaja en size x size.
#   python3 key.py entrada.png salida.png 64|256
# Un píxel con tono magenta (G muy por debajo de R y B, R≈B) es fondo: su oscuridad se queda
# como sombra negra semitransparente (así el borde mezclado con el fondo da la oclusión oscura
# de los iconos oficiales, y la sombra que pinta el modelo sobre el magenta sale gris, no morada).
import sys
import numpy as np
from PIL import Image, ImageFilter
src, dst, size = sys.argv[1], sys.argv[2], int(sys.argv[3])
r = np.array(Image.open(src).convert("RGB")).astype(float)
R, G, B = r[..., 0], r[..., 1], r[..., 2]
hi = np.maximum(R, B); lo = np.minimum(R, B)
bg = (G < 0.4 * lo) & (np.abs(R - B) < 0.25 * hi + 10)
shadow = 0.7 if size == 256 else 0.9
a = np.where(bg, (1 - hi / 255) * shadow, 1.0)
spill = np.clip(lo - G, 0, None)
k = np.where(bg, 0, 1.0)
r[..., 0] -= spill * k * (spill > 40); r[..., 2] -= spill * k * (spill > 40)
rgb = np.where(bg[..., None], 0, np.clip(r, 0, 255))
img = Image.fromarray(np.dstack([rgb, a * 255]).astype("uint8"), "RGBA")
al = img.split()[3].filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
img.putalpha(Image.fromarray(np.minimum(np.array(al), np.array(img.split()[3]))))
box = img.split()[3].point(lambda v: 255 if v > 40 else 0).getbbox()
img = img.crop(box)
fill = 60 if size == 64 else 244
s = fill / max(img.size)
img = img.convert("RGBa").resize((max(1, round(img.width*s)), max(1, round(img.height*s))), Image.LANCZOS).convert("RGBA")
img = img.filter(ImageFilter.UnsharpMask(radius=0.6 if size == 64 else 1.0, percent=60, threshold=1))
out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
out.alpha_composite(img, ((size - img.width)//2, (size - img.height)//2))
out.save(dst)
