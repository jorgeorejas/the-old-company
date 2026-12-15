# Flooded shaft: round brick collar of an old mine shaft full of dark water, a timber
# headframe over it. 3x3, pipe stubs in the middle of each side.
import sys, math; sys.path.insert(0, '/tmp/toc/blend')
from studio import *
import bpy
sc = reset()
SAMPLES = int(sys.argv[-2]) if len(sys.argv) > 2 else 32
OUT = sys.argv[-1]
sc.cycles.samples = SAMPLES

brick = mat('brick', (0.30, 0.12, 0.08), 0.85, kind='brick', c2=(0.24, 0.10, 0.07), scale=7, bump=0.4)
stone = mat('stone', (0.06, 0.056, 0.05), 0.9, kind='noise', c2=(0.035, 0.033, 0.03), scale=14)
iron = mat('iron', (0.16, 0.15, 0.14), 0.55, 0.7, kind='noise', c2=(0.33, 0.16, 0.07), scale=18, bump=0.2)
rust = mat('rust', (0.40, 0.17, 0.07), 0.8, 0.2, kind='noise', c2=(0.22, 0.10, 0.05), scale=20)
wood = mat('wood', (0.24, 0.16, 0.10), 0.9, kind='planks', c2=(0.16, 0.10, 0.06), scale=12)
water = mat('water', (0.01, 0.025, 0.03), 0.05)
scum = mat('scum', (0.035, 0.04, 0.02), 0.9, kind='noise', c2=(0.01, 0.025, 0.03), scale=7)

# footprint x -1.5..1.5, y -1.5..1.5 (north = +y)
box(0, 0, 0, 2.95, 2.95, 0.05, stone, 0.02)
cyl(0, 0, 0.25, 1.25, 0.4, brick, 48)                              # collar
cyl(0, 0, 0.46, 1.28, 0.06, stone, 48)                             # coping
cyl(0, 0, 0.48, 1.0, 0.02, water, 48)                              # still water
cyl(0, 0, 0.49, 0.98, 0.002, scum, 48)
# timber headframe: two A-frames east and west, a crossbeam with a sheave wheel
for s in (-1, 1):
    for dy in (-0.55, 0.55):
        o = box(s * 1.05, dy * 0.5, 0.45, 0.1, 0.1, 1.7, wood, 0.004)
        o.rotation_euler = (math.radians(-dy * 28), 0, 0)
    box(s * 1.05, 0, 1.0, 0.08, 0.55, 0.08, wood, 0.003)
box(0, 0, 2.0, 2.3, 0.14, 0.14, wood, 0.004)                       # crossbeam
cyl(0, 0, 2.32, 0.32, 0.07, rust, 32, rot=(math.radians(90), 0, math.radians(90)))
cyl(0, 0, 2.32, 0.06, 0.12, iron, 12, rot=(math.radians(90), 0, math.radians(90)))
cyl(0.0, 0.0, 1.3, 0.012, 1.6, iron, 6)                           # rope into the water
# pipe stubs in the middle of each side
for (x, y, r) in ((0, 1.3, (math.radians(90), 0, 0)), (0, -1.3, (math.radians(90), 0, 0)),
                  (1.3, 0, (0, math.radians(90), 0)), (-1.3, 0, (0, math.radians(90), 0))):
    cyl(x, y, 0.25, 0.1, 0.4, iron, 14, rot=r)
    cyl(x * 1.12, y * 1.12, 0.25, 0.13, 0.06, rust, 14, rot=r)

sun(sc)
cam, c = camera(sc, 3.6, -1.9, 4.2)
render(OUT)
if len(sys.argv) > 3 and sys.argv[-3] == "shadow":
    render_shadow(OUT.replace(".png", "-shadow.png"))
print('CENTER_Y', c)
