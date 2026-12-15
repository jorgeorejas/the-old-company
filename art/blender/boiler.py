# Company boiler: an old Lancashire-type boiler in a brick setting. 3x2 (north).
# Matches the vanilla boiler's connections: water at the west and east ends of the
# south row, steam out of the north middle.
import sys, math; sys.path.insert(0, '/tmp/toc/blend')
from studio import *
import bpy
sc = reset()
SAMPLES = int(sys.argv[-2]) if len(sys.argv) > 2 else 32
OUT = sys.argv[-1]
sc.cycles.samples = SAMPLES

brick = mat('brick', (0.30, 0.12, 0.08), 0.85, kind='brick', c2=(0.24, 0.10, 0.07), scale=7, bump=0.4)
brick_dark = mat('brickd', (0.20, 0.09, 0.06), 0.9, kind='brick', c2=(0.16, 0.07, 0.05), scale=9)
stone = mat('stone', (0.06, 0.056, 0.05), 0.9, kind='noise', c2=(0.035, 0.033, 0.03), scale=14)
shell = mat('shell', (0.10, 0.11, 0.10), 0.6, 0.6, kind='noise', c2=(0.22, 0.12, 0.06), scale=5, bump=0.15)
iron = mat('iron', (0.16, 0.15, 0.14), 0.55, 0.7, kind='noise', c2=(0.33, 0.16, 0.07), scale=18, bump=0.2)
rust = mat('rust', (0.40, 0.17, 0.07), 0.8, 0.2, kind='noise', c2=(0.22, 0.10, 0.05), scale=20)
red = mat('minio', (0.55, 0.13, 0.06), 0.6, 0.1)
soot = mat('soot', (0.04, 0.035, 0.03), 0.95, kind='noise', c2=(0.09, 0.08, 0.07), scale=16)
brass = mat('brass', (0.45, 0.36, 0.16), 0.4, 0.9)

# footprint x -1.5..1.5, y -1..1 (north = +y)
box(0, 0, 0, 2.95, 1.95, 0.06, stone, 0.02)                       # apron
box(0, 0.05, 0.06, 2.7, 1.5, 0.58, brick, 0.015)                   # brick setting
box(0, 0.05, 0.62, 2.78, 1.58, 0.06, stone, 0.01)                  # coping
# the shell, lying east-west, half sunk in the setting
cyl(0, 0.1, 0.78, 0.56, 2.6, shell, 40, rot=(0, math.radians(90), 0))
for x in (-1.3, -0.65, 0.0, 0.65, 1.3):                            # riveted seams
    cyl(x, 0.1, 0.78, 0.575, 0.05, iron, 40, rot=(0, math.radians(90), 0))
for s in (-1, 1):                                                  # dished end plates
    cyl(s * 1.31, 0.1, 0.78, 0.5, 0.04, iron, 40, rot=(0, math.radians(90), 0))
# firebox front on the south: two round fire doors in an iron plate
box(0, -0.72, 0.06, 1.4, 0.08, 0.5, iron, 0.01)
for x in (-0.35, 0.35):
    cyl(x, -0.77, 0.32, 0.16, 0.04, red, 24, rot=(math.radians(90), 0, 0))
    cyl(x, -0.795, 0.32, 0.08, 0.02, soot, 16, rot=(math.radians(90), 0, 0))
box(0, -0.76, 0.1, 1.2, 0.06, 0.08, soot, 0.0)                     # ash pit slot
# steam dome and the main steam pipe out to the north
cyl(0, 0.25, 1.45, 0.2, 0.3, shell, 28)
cyl(0, 0.25, 1.61, 0.23, 0.04, iron, 28)
cyl(0, 0.62, 1.55, 0.08, 0.75, iron, 14, rot=(math.radians(90), 0, 0))
cyl(0, 0.98, 1.0, 0.08, 1.1, iron, 14)
cyl(0, 0.98, 1.4, 0.1, 0.07, red, 14)
# safety valve and gauge glass
cyl(-0.55, 0.1, 1.42, 0.06, 0.22, brass, 12)
box(-0.55, 0.1, 1.53, 0.5, 0.03, 0.03, iron, 0.003)
cyl(0.55, -0.42, 0.95, 0.07, 0.03, brass, 12, rot=(math.radians(90), 0, 0))
# water feed stubs: west and east ends, south row
for s in (-1, 1):
    cyl(s * 1.32, -0.5, 0.3, 0.09, 0.36, iron, 14, rot=(0, math.radians(90), 0))
    cyl(s * 1.46, -0.5, 0.3, 0.12, 0.06, rust, 14, rot=(0, math.radians(90), 0))
# short iron chimney at the back east corner
box(1.05, 0.62, 0.48, 0.42, 0.42, 0.25, brick_dark, 0.01)
cyl(1.05, 0.62, 1.55, 0.14, 2.1, iron, 20)
cyl(1.05, 0.62, 2.62, 0.17, 0.08, rust, 20)
cyl(1.05, 0.62, 2.66, 0.11, 0.005, soot, 20)

sun(sc)
cam, c = camera(sc, 3.6, -1.4, 3.9)
render(OUT)
if len(sys.argv) > 3 and sys.argv[-3] == "shadow":
    render_shadow(OUT.replace(".png", "-shadow.png"))
print('CENTER_Y', c)
