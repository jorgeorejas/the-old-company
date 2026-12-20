# The Company's signs (apuesta, 19 dic 2026, Claude; docs/arte.md «Texto en el mundo»): blockouts
# rendered in Factorio's 3/4 view (studio.py), no AI, no repaint.
#
#   board W   a site's name board: a dark enamel board with a minio red rim, on two iron posts,
#             0.9 tiles of face, W tiles wide (3 to 10)
#   plate W   a small name or a notice: the same enamel on two short posts, 0.75 tiles of face
#             (fourth pass: one lettering size on every sign, so the plate's face is as tall as
#             the letters need), W tiles wide (2 to 10)
#   plaque W  a story clue: a dark bronze plate with a verdigris rim on two short posts, its
#             title on the face, W tiles wide (2 to 10)
#   plaque 1  a Company record plate: a small bronze plaque on one post, the chain's item on it
#
# The game letters the name on the face (lib.world_text, Alt-mode) and draws the sign's icon on
# its left (icon_draw_specification). A board or a plate with an icon has a cream enamel roundel
# there (roundel=1), so a dark icon (coal) reads on the dark enamel; nothing else is painted.
#
# usage (bpy by pip, Python 3.11):
#   python3.11 art/blender/sign.py <kind> <width> <out.png> [samples] [roundel 0/1]
# writes out.png and out-shadow.png (camera: see FRAME below; make_signs.py stretches them).
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *
import bpy

kind, W, OUT = sys.argv[1], float(sys.argv[2]), sys.argv[3]
SAMPLES = int(sys.argv[4]) if len(sys.argv) > 4 else 48
ROUNDEL = len(sys.argv) > 5 and sys.argv[5] == '1'
sc = reset()
sc.cycles.samples = SAMPLES

# sRGB to the linear values Blender wants
def lin(r, g, b):
    f = lambda c: (c / 255) ** 2.2
    return (f(r), f(g), f(b))

enamel = mat('enamel', lin(30, 34, 38), 0.28, 0.0)
minio = mat('minio', lin(205, 66, 40), 0.35, 0.0)
iron = mat('iron', lin(52, 50, 47), 0.55, 0.6, kind='noise', c2=lin(78, 52, 36), scale=14, bump=0.15)
rivet = mat('rivet', lin(190, 180, 160), 0.3, 0.8)
stone = mat('stone', lin(96, 90, 80), 0.9, kind='noise', c2=lin(70, 66, 60), scale=18, bump=0.4)
bronze = mat('bronze', lin(140, 98, 48), 0.4, 0.85, kind='noise', c2=lin(92, 74, 46), scale=10, bump=0.1)
cream = mat('cream', lin(214, 202, 176), 0.35, 0.0)
verdigris = mat('verdigris', lin(70, 110, 92), 0.7, 0.2)
dark_bronze = mat('dark_bronze', lin(74, 54, 30), 0.45, 0.7, kind='noise', c2=lin(58, 46, 30), scale=10, bump=0.08)

FRONT = -0.05          # the face stands a little south of the posts (towards the camera)


def post(x, h, side=0.13):
    box(x, 0.04, 0.0, side, side, h, iron, 0.01)
    box(x, 0.04, 0.0, side + 0.12, side + 0.12, 0.06, stone, 0.015)     # its footing
    box(x, 0.04, h, side + 0.03, side + 0.03, 0.03, iron, 0.005)        # its cap


def roundel(x, zc, r=0.25):
    # a cream enamel disc with a dark ring, in the face, where the game draws the sign's icon
    rot = (math.radians(90), 0, 0)
    cyl(x, FRONT - 0.045, zc, r + 0.025, 0.01, enamel_ring, 40, rot=rot, smooth=False)
    cyl(x, FRONT - 0.05, zc, r, 0.01, roundel_cream, 40, rot=rot, smooth=False)


enamel_ring = mat('ring', lin(20, 22, 24), 0.3, 0.0)
# the face stands upright, side-on to the sun: the roundel's enamel glows a little so it reads cream
roundel_cream = mat('roundel', lin(222, 210, 182), 0.35, 0.0)
_b = roundel_cream.node_tree.nodes['Principled BSDF']
_b.inputs['Emission Color'].default_value = (*lin(222, 210, 182), 1)
_b.inputs['Emission Strength'].default_value = 0.55


def board(x1, x2, z1, z2, rim=0.06, face=enamel, edge=minio, depth=0.06):
    w, h = x2 - x1, z2 - z1
    cx = (x1 + x2) / 2
    # the back plate and its edge
    box(cx, FRONT + 0.02, z1, w, depth, h, iron, 0.008)
    # the face, set in the rim
    box(cx, FRONT - depth / 2 + 0.005, z1 + rim, w - 2 * rim, 0.012, h - 2 * rim, face, 0.0)
    # a cream keyline inside the rim, as an enamel board has
    k, kz1, kz2, kx1, kx2 = 0.014, z1 + rim + 0.035, z2 - rim - 0.035, x1 + rim + 0.035, x2 - rim - 0.035
    if face is enamel:
        for (bx, bz, bw, bh) in ((cx, kz1, kx2 - kx1, k), (cx, kz2 - k, kx2 - kx1, k),
                                 (kx1 + k / 2, kz1, k, kz2 - kz1), (kx2 - k / 2, kz1, k, kz2 - kz1)):
            box(bx, FRONT - depth / 2 - 0.001, bz, bw, 0.008, bh, cream, 0.0)
    # the rim: four bars proud of the face
    for (bx, bz, bw, bh) in ((cx, z1, w, rim), (cx, z2 - rim, w, rim),
                             (x1 + rim / 2, z1, rim, h), (x2 - rim / 2, z1, rim, h)):
        box(bx, FRONT - depth / 2 - 0.004, bz, bw, 0.02, bh, edge, 0.004)
    # rivets at the corners and along long boards
    n = max(2, int(w / 1.6) + 1)
    for i in range(n):
        x = x1 + rim / 2 + (w - rim) * i / (n - 1)
        for z in (z1 + rim / 2, z2 - rim / 2):
            cyl(x, FRONT - depth / 2 - 0.02, z, 0.018, 0.02, rivet, 10, rot=(math.radians(90), 0, 0))


# the icon's roundel: its centre 0.6 tiles in from the left end (data.lua icon_draw_specification)
if kind == 'board':
    H, Z1 = 1.55, 0.62
    px = W / 2 - 0.35
    for s in (-1, 1):
        post(s * px, H)
    board(-W / 2 + 0.08, W / 2 - 0.08, Z1, Z1 + 0.9)
    if ROUNDEL: roundel(-W / 2 + 0.6, Z1 + 0.45)
elif kind == 'plate':
    H, Z1 = 1.2, 0.4
    px = W / 2 - 0.28
    for s in (-1, 1):
        post(s * px, H, 0.11)
    board(-W / 2 + 0.06, W / 2 - 0.06, Z1, Z1 + 0.75, rim=0.05, depth=0.05)
    if ROUNDEL: roundel(-W / 2 + 0.6, Z1 + 0.375, 0.24)
elif kind == 'plaque' and W > 1:
    H, Z1 = 1.2, 0.4
    px = W / 2 - 0.3
    for s in (-1, 1):
        post(s * px, H, 0.11)
    board(-W / 2 + 0.06, W / 2 - 0.06, Z1, Z1 + 0.75, rim=0.06, face=dark_bronze, edge=verdigris, depth=0.05)
elif kind == 'plaque':
    H = 1.3
    post(0, H, 0.12)
    board(-0.6, 0.6, 0.5, 1.25, rim=0.06, face=bronze, edge=verdigris, depth=0.05)
else:
    raise SystemExit('kind: board, plate or plaque')

sun(sc)
# FRAME: W + 3.4 tiles wide (the shadow falls east), from 1 tile south of the post to 1.75 up
cam, c = camera(sc, W + 3.4, -1.0, 1.75)
render(OUT)
render_shadow(OUT.replace('.png', '-shadow.png'))
print('CENTER_Y', c)
