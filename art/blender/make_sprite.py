"""Turn a Blender render pair (main + shadow) into Factorio sprites.
usage: python3 make_sprite.py <render.png> <out_dir> <name>
Writes <name>.png (main, stretched to Factorio's 3/4 view), <name>-shadow.png
(black, alpha only) and <name>-preview.png on a dirt colour."""
import sys, math
from PIL import Image
src, out, name = sys.argv[1], sys.argv[2], sys.argv[3]
def st(i): return i.resize((i.width, round(i.height * math.sqrt(2))), Image.LANCZOS)
m = st(Image.open(src).convert('RGBA'))
s = st(Image.open(src.replace('.png', '-shadow.png')).convert('RGBA'))
a = s.split()[-1].point(lambda v: int(v * 0.6))
sh = Image.new('RGBA', s.size, (0, 0, 0, 0)); sh.putalpha(a)
m.save(f'{out}/{name}.png'); sh.save(f'{out}/{name}-shadow.png')
bg = Image.new('RGBA', m.size, (73, 66, 52, 255)); bg.alpha_composite(sh); bg.alpha_composite(m)
bg.save(f'{out}/{name}-preview.png')
print(m.size)
