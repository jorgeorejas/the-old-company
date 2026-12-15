import sys, math; sys.path.insert(0, '/tmp/toc/blend')
from studio import *
import bpy
sc = reset()
SAMPLES = int(sys.argv[-2]) if len(sys.argv) > 2 else 32
OUT = sys.argv[-1]
sc.cycles.samples = SAMPLES

lime = mat('lime', (0.52, 0.50, 0.44), 0.92, kind='brick', c2=(0.42, 0.40, 0.35), scale=6, mortar=(0.30, 0.29, 0.26), bump=0.5)
lime_dark = mat('limed', (0.36, 0.34, 0.30), 0.92, kind='brick', c2=(0.28, 0.27, 0.24), scale=8, bump=0.5)
stone = mat('stone', (0.22, 0.21, 0.18), 0.9, kind='noise', c2=(0.16, 0.15, 0.13), scale=14)
soot = mat('soot', (0.04, 0.035, 0.03), 0.95, kind='noise', c2=(0.09, 0.08, 0.07), scale=16)
iron = mat('iron', (0.16, 0.15, 0.14), 0.55, 0.7, kind='noise', c2=(0.33, 0.16, 0.07), scale=18, bump=0.2)
rust = mat('rust', (0.40, 0.17, 0.07), 0.8, 0.2, kind='noise', c2=(0.22, 0.10, 0.05), scale=20)
wood = mat('wood', (0.24, 0.16, 0.10), 0.9, kind='planks', c2=(0.16, 0.10, 0.06), scale=12)
quick = mat('quick', (0.62, 0.61, 0.57), 0.95, kind='noise', c2=(0.50, 0.49, 0.46), scale=30, bump=0.6)

# 2x2 footprint: x -1..1, y -1..1 (north = +y)
box(0, 0, 0, 1.95, 1.95, 0.06, stone, 0.02)                       # apron
# round battered tower, like the repaint: stacked, slightly shrinking drums
h = 0.06
for i, (r, t) in enumerate(((0.86, 0.34), (0.82, 0.34), (0.78, 0.34), (0.74, 0.3))):
    cyl(0, 0.05, h + t / 2, r, t, lime if i % 2 == 0 else lime_dark, 40)
    h += t
top = h
cyl(0, 0.05, top, 0.5, 0.06, iron, 32)
cyl(0, 0.05, top + 0.031, 0.42, 0.004, soot, 32)
# draw arch on the south face
box(0, -0.74, 0.06, 0.62, 0.2, 0.66, stone, 0.01)
box(0, -0.84, 0.06, 0.4, 0.04, 0.44, soot, 0.0)
heap(0, -0.98, 0.06, 0.3, 0.12, 0.08, quick, n=50, seed=7)
# iron bands
for z in (0.6, 1.15):
    cyl(0, 0.05, z, 0.85 - z * 0.06, 0.05, rust, 40)
# timber charging ramp on the east side
box(0.9, 0.35, 0.06, 0.18, 0.9, 0.05, wood, 0.005, rz=0)
for py in (0.0, 0.7):
    box(0.9, py, 0.06, 0.06, 0.06, 0.4 + py * 0.6, wood, 0.003)

sun(sc)
cam, c = camera(sc, 3.0, -1.3, 3.0)
render(OUT)
if len(sys.argv) > 3 and sys.argv[-3] == "shadow":
    render_shadow(OUT.replace(".png", "-shadow.png"))
print('CENTER_Y', c)
