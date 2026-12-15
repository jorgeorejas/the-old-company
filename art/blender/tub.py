# Incline tub: a small riveted iron mine tub on a stub of narrow-gauge rail. 1x1.
import sys, math; sys.path.insert(0, '/tmp/toc/blend')
from studio import *
import bpy
sc = reset()
SAMPLES = int(sys.argv[-2]) if len(sys.argv) > 2 else 32
OUT = sys.argv[-1]
sc.cycles.samples = SAMPLES

iron = mat('iron', (0.13, 0.13, 0.12), 0.55, 0.7, kind='noise', c2=(0.30, 0.14, 0.06), scale=9, bump=0.2)
rust = mat('rust', (0.40, 0.17, 0.07), 0.8, 0.2, kind='noise', c2=(0.22, 0.10, 0.05), scale=20)
wood = mat('wood', (0.24, 0.16, 0.10), 0.9, kind='planks', c2=(0.16, 0.10, 0.06), scale=12)
rock = mat('rock', (0.11, 0.10, 0.09), 0.9, kind='noise', c2=(0.07, 0.065, 0.06), scale=20, bump=0.6)

# sleepers and rails along x
for x in (-0.4, 0.0, 0.4):
    box(x, 0, 0, 0.12, 0.62, 0.04, wood, 0.003)
for y in (-0.2, 0.2):
    box(0, y, 0.04, 1.0, 0.035, 0.04, iron, 0.0)
# wheels
for x in (-0.22, 0.22):
    for y in (-0.24, 0.24):
        cyl(x, y, 0.15, 0.1, 0.04, iron, 18, rot=(math.radians(90), 0, 0))
# tub body: slightly flared box
box(0, 0, 0.17, 0.72, 0.5, 0.36, iron, 0.02)
box(0, 0, 0.5, 0.76, 0.54, 0.04, rust, 0.01)
box(0, 0, 0.27, 0.66, 0.44, 0.27, rock, 0.0)
heap(0, 0, 0.5, 0.28, 0.18, 0.08, rock, n=30, seed=5)
# couplings
for s in (-1, 1):
    box(s * 0.42, 0, 0.22, 0.1, 0.06, 0.05, rust, 0.003)

sun(sc)
cam, c = camera(sc, 1.4, -0.65, 1.15)
render(OUT)
if len(sys.argv) > 3 and sys.argv[-3] == "shadow":
    render_shadow(OUT.replace(".png", "-shadow.png"))
print('CENTER_Y', c)
