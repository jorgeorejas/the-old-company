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
# squat battered tower: stacked, slightly shrinking courses
h = 0.06
for i, (s, t) in enumerate(((1.7, 0.32), (1.62, 0.32), (1.54, 0.32), (1.46, 0.3))):
    box(0, 0.05, h, s, s, t, lime if i % 2 == 0 else lime_dark, 0.02)
    h += t
box(0, 0.05, h, 1.52, 1.52, 0.07, stone, 0.01)                    # coping
top = h + 0.07
# charging hole: iron ring with dark mouth and a crust of quicklime
cyl(0, 0.05, top, 0.42, 0.06, iron, 28)
cyl(0, 0.05, top + 0.061, 0.34, 0.004, soot, 28)
heap(0.25, 0.4, top, 0.25, 0.18, 0.06, quick, n=40, seed=3)
# draw arch on the south face: stone surround, sooty recess, iron door half open
box(0, -0.78, 0.06, 0.78, 0.12, 0.72, stone, 0.01)
box(0, -0.80, 0.06, 0.5, 0.08, 0.5, soot, 0.0)
cyl(0, -0.80, 0.56, 0.25, 0.08, soot, 20, rot=(math.radians(90), 0, 0))
box(0.32, -0.88, 0.08, 0.06, 0.18, 0.46, rust, 0.005, rz=0.6)
# raking-out of lime at the arch
heap(-0.15, -0.98, 0.06, 0.3, 0.12, 0.08, quick, n=50, seed=7)
# iron tie bands round the tower
for z in (0.55, 1.05):
    for (x, y, sx, sy) in ((0, -0.78, 1.66, 0.03), (0, 0.88, 1.66, 0.03), (-0.83, 0.05, 0.03, 1.66), (0.83, 0.05, 0.03, 1.66)):
        if not (y < 0 and z < 0.7):
            box(x, y, z, sx, sy, 0.05, iron, 0.004)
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
