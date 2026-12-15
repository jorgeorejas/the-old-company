import sys, math; sys.path.insert(0, '/tmp/toc/blend')
from studio import *
import bpy
sc = reset()
SAMPLES = int(sys.argv[-2]) if len(sys.argv) > 2 else 32
OUT = sys.argv[-1]
sc.cycles.samples = SAMPLES

brick = mat('brick', (0.30, 0.12, 0.08), 0.85, kind='brick', c2=(0.24, 0.10, 0.07), scale=7, bump=0.4)
brick_dark = mat('brickd', (0.20, 0.09, 0.06), 0.9, kind='brick', c2=(0.16, 0.07, 0.05), scale=9)
slate = mat('slate', (0.07, 0.075, 0.09), 0.7, kind='brick', c2=(0.05, 0.055, 0.07), scale=10, mortar=(0.05, 0.05, 0.06), bump=0.6, wall=False)
stone = mat('stone', (0.22, 0.21, 0.18), 0.9, kind='noise', c2=(0.16, 0.15, 0.13), scale=14)
iron = mat('iron', (0.16, 0.15, 0.14), 0.55, 0.7, kind='noise', c2=(0.33, 0.16, 0.07), scale=18, bump=0.2)
rust = mat('rust', (0.40, 0.17, 0.07), 0.8, 0.2, kind='noise', c2=(0.22, 0.10, 0.05), scale=20)
red = mat('minio', (0.55, 0.13, 0.06), 0.6, 0.1)
wood = mat('wood', (0.24, 0.16, 0.10), 0.9, kind='planks', c2=(0.16, 0.10, 0.06), scale=12)
water = mat('water', (0.03, 0.08, 0.09), 0.08)
coal = mat('coal', (0.03, 0.03, 0.035), 0.55, 0.0, kind='noise', c2=(0.06,0.06,0.07), scale=30, bump=0.8)
glass = mat('glass', (0.05, 0.06, 0.07), 0.2)

# 3x3 footprint: x -1.5..1.5, y -1.5..1.5 (north = +y in Blender)
box(0, 0, 0, 2.9, 2.9, 0.08, stone, 0.02)                      # stone apron
# main house (north-west)
box(-0.45, 0.45, 0.08, 1.9, 1.7, 1.05, brick, 0.015)
box(-0.45, 0.45, 0.08, 1.98, 1.78, 0.12, stone, 0.01)          # plinth course
gable(-0.45, 0.45, 1.13, 1.9, 1.7, 0.75, 0.08, slate)
# windows on the south wall (arched look: dark slot + stone lintel)
for wx in (-1.05, -0.45, 0.15):
    box(wx, -0.41, 0.45, 0.26, 0.04, 0.45, glass, 0.005)
    box(wx, -0.42, 0.9, 0.34, 0.06, 0.06, stone, 0.005)
# door + coal chute
box(-1.2, -0.41, 0.08, 0.3, 0.05, 0.6, wood, 0.005)
# chimney (north-east corner of house)
box(0.55, 1.05, 0.08, 0.36, 0.36, 2.9, brick_dark, 0.01)
box(0.55, 1.05, 2.98, 0.44, 0.44, 0.08, stone, 0.01)
# chimney pot: iron cowl with a red-lead band, open dark top
cyl(0.55, 1.05, 3.2, 0.14, 0.3, iron, 20)
cyl(0.55, 1.05, 3.12, 0.16, 0.06, red, 20)
cyl(0.55, 1.05, 3.351, 0.11, 0.005, coal, 20)
# jig tank (south-east): timber-framed iron trough with dark water
box(0.75, -0.65, 0.08, 1.3, 1.3, 0.1, iron, 0.01)
box(0.75, -0.65, 0.18, 1.2, 1.2, 0.28, water, 0.0)
for (x, y, sx, sy) in ((0.75, -1.27, 1.3, 0.07), (0.75, -0.03, 1.3, 0.07), (0.13, -0.65, 0.07, 1.3), (1.37, -0.65, 0.07, 1.3)):
    box(x, y, 0.08, sx, sy, 0.48, iron, 0.01)
box(0.75, -0.65, 0.08, 0.06, 1.2, 0.44, iron, 0.005)
for px in (0.12, 1.38):
    for py in (-1.28, -0.02):
        box(px, py, 0.08, 0.1, 0.1, 0.62, wood, 0.005)
# rocker beam + crank on the tank
box(0.75, -0.65, 0.95, 1.2, 0.08, 0.08, wood, 0.005, rz=0.3)
box(0.2, -0.65, 0.55, 0.08, 0.08, 0.42, wood)
cyl(1.3, -0.45, 0.85, 0.22, 0.06, rust, 20, rot=(math.radians(90), 0, 0))
# pipes: inlet along the south of the house to the tank, and a stack pipe
cyl(0.0, -0.2, 0.3, 0.07, 1.4, iron, 14, rot=(0, math.radians(90), 0))
cyl(1.45, 0.55, 0.3, 0.07, 1.0, iron, 14, rot=(math.radians(90), 0, 0))
for (x, y) in ((0.6, -0.2), (1.45, 0.1)):
    cyl(x, y, 0.3, 0.09, 0.08, red, 14, rot=(0, math.radians(90), 0))
# coal heap with timber bin (south-west)
box(-0.85, -1.05, 0.08, 1.2, 0.06, 0.32, wood)
box(-1.42, -0.75, 0.08, 0.06, 0.65, 0.32, wood)
heap(-0.85, -0.8, 0.08, 0.55, 0.42, 0.3, coal, n=320)
# washed-coal hopper on the east wall
box(1.25, 0.6, 0.08, 0.45, 0.6, 0.7, wood, 0.01)
heap(1.25, 0.6, 0.78, 0.18, 0.24, 0.1, coal, n=30, seed=4)

sun(sc)
cam, c = camera(sc, 4.5, -2.0, 4.7)
render(OUT)
if len(sys.argv) > 3 and sys.argv[-3] == "shadow":
    render_shadow(OUT.replace(".png", "-shadow.png"))
print('CENTER_Y', c)
