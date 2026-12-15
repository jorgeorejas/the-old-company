# Spoil heap: a pile of washery stone and shale against a low timber board. 1x1.
import sys, math; sys.path.insert(0, '/tmp/toc/blend')
from studio import *
import bpy
sc = reset()
SAMPLES = int(sys.argv[-2]) if len(sys.argv) > 2 else 32
OUT = sys.argv[-1]
sc.cycles.samples = SAMPLES

shale = mat('shale', (0.06, 0.058, 0.056), 0.9, kind='noise', c2=(0.035, 0.034, 0.033), scale=20, bump=0.7)
rock = mat('rock', (0.13, 0.12, 0.10), 0.9, kind='noise', c2=(0.08, 0.075, 0.065), scale=20, bump=0.6)
wood = mat('wood', (0.24, 0.16, 0.10), 0.9, kind='planks', c2=(0.16, 0.10, 0.06), scale=12)

box(0, 0.42, 0, 0.95, 0.06, 0.28, wood, 0.004)
for x in (-0.45, 0.45):
    box(x, 0.42, 0, 0.07, 0.07, 0.36, wood, 0.003)
heap(0, 0.05, 0, 0.48, 0.38, 0.38, shale, n=160, seed=11)
heap(0.05, 0.0, 0.05, 0.38, 0.3, 0.3, rock, n=70, seed=12)

sun(sc)
cam, c = camera(sc, 1.4, -0.7, 1.15)
render(OUT)
if len(sys.argv) > 3 and sys.argv[-3] == "shadow":
    render_shadow(OUT.replace(".png", "-shadow.png"))
print('CENTER_Y', c)
