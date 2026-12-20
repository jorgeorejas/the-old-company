# The Company's instruments and fittings in the world (fourth pass, 19 dic 2026, Claude; docs/arte.md
# «Texto en el mundo»): blockouts rendered in Factorio's 3/4 view (studio.py), no AI, no repaint.
# Each replaces something the script used to draw with flat shapes (a black square, a dark
# rectangle with coloured bars, a dot, a vector ship), which read as a debug overlay.
#
#   dial            the tide gauge and the telegraph clock: a cast-iron pillar with a round dial
#                   (cream face, ticks every 10, a red mark at the Company's high water, T 60);
#                   the needle is drawn by the script over the face
#   lamp            a signal lamp on a short post (the signal box, the furnace control); the lit
#                   glass is drawn by the script over its lens (a tinted glow)
#   stationboard    the furnace's station board: an enamel board on two posts with five lamp
#                   sockets
#   leverframe N    a signal box's lever frame, N slots (1 to 6)
#   lever pulled    a lever pulled over (red, leaning towards the signalman)
#   lever back      a lever back in the frame (grey, leaning away)
#   ship collier    the collier at the ore staithe (16 x 40 tiles, bow north): black hull, four
#                   open holds, the bridge and its funnel aft, two masts
#   ship tanker     the tanker at Saint Orrin (9 x 28 tiles, bow north)
#   ore W H         iron ore heaped in an open hold (W x H tiles), at the hold's floor
#   shaft           the Maestro shaft's mouth: a timber collar round a 3.2-tile hole
#   footing W H     the concrete kerb and anchor bolts of a machine that is gone (a ruin's gap)
#   coil            a cut telegraph wire, coiled on the ground
#   numberplate     a lever's number plate on a stake, by its signal
#
# usage (bpy by pip, Python 3.11):
#   python3.11 art/blender/props.py <out.png> <samples> <kind> [args...]
# writes out.png and out-shadow.png and prints CENTER_Y (the sprite's shift is (0, -CENTER_Y)).
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio import *
import bpy

OUT, SAMPLES, KIND = sys.argv[1], int(sys.argv[2]), sys.argv[3]
ARGS = sys.argv[4:]
sc = reset()
sc.cycles.samples = SAMPLES


def lin(r, g, b):
    f = lambda c: (c / 255) ** 2.2
    return (f(r), f(g), f(b))


def glow(m, rgb, k):
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Emission Color'].default_value = (*rgb, 1)
    b.inputs['Emission Strength'].default_value = k
    return m


iron = mat('iron', lin(52, 50, 47), 0.55, 0.6, kind='noise', c2=lin(78, 52, 36), scale=14, bump=0.15)
black = mat('black', lin(24, 24, 26), 0.35, 0.3)
enamel = mat('enamel', lin(30, 34, 38), 0.28, 0.0)
minio = mat('minio', lin(205, 66, 40), 0.35, 0.0)
cream = glow(mat('cream', lin(222, 210, 182), 0.35, 0.0), lin(222, 210, 182), 0.5)
ink = mat('ink', lin(30, 26, 22), 0.5, 0.0)
red = glow(mat('red', lin(200, 50, 32), 0.4, 0.0), lin(200, 50, 32), 0.2)
brass = mat('brass', lin(176, 140, 70), 0.3, 0.9)
glass = mat('glass', lin(30, 34, 36), 0.08, 0.0)
stone = mat('stone', lin(96, 90, 80), 0.9, kind='noise', c2=lin(70, 66, 60), scale=18, bump=0.4)
concrete = mat('concrete', lin(128, 124, 114), 0.9, kind='noise', c2=lin(98, 94, 86), scale=9, bump=0.5)
rust = mat('rust', lin(110, 62, 34), 0.8, 0.3)
timber = mat('timber', lin(92, 70, 48), 0.85, kind='planks', c2=lin(64, 48, 34), scale=7)
dark = mat('dark', lin(6, 6, 7), 1.0, 0.0)
lining = mat('lining', lin(48, 40, 32), 0.9, kind='planks', c2=lin(30, 26, 22), scale=9)
grey = glow(mat('grey', lin(150, 148, 140), 0.4, 0.3), lin(150, 148, 140), 0.15)
steel = mat('steel', lin(170, 170, 168), 0.25, 0.9)
hullblack = mat('hull', lin(26, 26, 28), 0.5, 0.2, kind='noise', c2=lin(44, 38, 34), scale=3, bump=0.05)
boot = mat('boot', lin(120, 40, 28), 0.6, 0.0)
deck = mat('deck', lin(118, 92, 62), 0.8, kind='planks', c2=lin(92, 72, 50), scale=26)
deckred = mat('deckred', lin(110, 52, 38), 0.8, 0.0)
coaming = mat('coaming', lin(52, 70, 58), 0.5, 0.3)
house = mat('house', lin(214, 204, 182), 0.6, 0.0)
roof = mat('roof', lin(120, 116, 108), 0.7, 0.2)
ore = mat('ore', lin(84, 96, 112), 0.8, 0.4, kind='noise', c2=lin(62, 70, 84), scale=12, bump=0.6)
wire = glow(mat('wire', lin(190, 40, 30), 0.5, 0.0), lin(190, 40, 30), 0.15)

ROT_Y = (math.radians(90), 0, 0)    # a disc facing south (towards the camera)


def quad(pts, y, m):
    """a flat quad in the x-z plane at depth y (Blender y: north +), pts = [(x, z) * 4]"""
    return mesh([(x, y, z) for x, z in pts], [(0, 1, 2, 3)], m, 'q')


def tick(cx, cz, y, ang, r1, r2, w, m):
    a = math.radians(ang)
    ux, uz = math.sin(a), math.cos(a)          # along the radius
    px, pz = uz, -ux                           # across it
    p = [(cx + ux * r1 - px * w / 2, cz + uz * r1 - pz * w / 2), (cx + ux * r2 - px * w / 2, cz + uz * r2 - pz * w / 2),
         (cx + ux * r2 + px * w / 2, cz + uz * r2 + pz * w / 2), (cx + ux * r1 + px * w / 2, cz + uz * r1 + pz * w / 2)]
    return quad(p, y, m)


def post(x, y, h, side=0.1, m=iron):
    box(x, y, 0.0, side, side, h, m, 0.01)
    box(x, y, 0.0, side + 0.12, side + 0.12, 0.06, stone, 0.015)


def prism(outline, z1, z2, m, name='p'):
    """an upright prism over a closed outline [(x, y)] from z1 to z2"""
    n = len(outline)
    v = [(x, y, z1) for x, y in outline] + [(x, y, z2) for x, y in outline]
    f = [tuple(range(n - 1, -1, -1)), tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        f.append((i, j, n + j, n + i))
    return mesh(v, f, m, name)


def ring(outer, inner, z1, z2, m):
    """a wall between two outlines with the same number of points"""
    n = len(outer)
    v = ([(x, y, z1) for x, y in outer] + [(x, y, z2) for x, y in outer]
         + [(x, y, z1) for x, y in inner] + [(x, y, z2) for x, y in inner])
    f = []
    for i in range(n):
        j = (i + 1) % n
        f += [(i, j, n + j, n + i), (2 * n + j, 2 * n + i, 3 * n + i, 3 * n + j),
              (n + i, n + j, 3 * n + j, 3 * n + i), (j, i, 2 * n + i, 2 * n + j)]
    return mesh(v, f, m, 'ring')


def inset(outline, d):
    cx = sum(p[0] for p in outline) / len(outline)
    cy = sum(p[1] for p in outline) / len(outline)
    out = []
    for x, y in outline:
        dx, dy = x - cx, y - cy
        L = math.hypot(dx, dy) or 1
        out.append((x - dx / L * d, y - dy / L * d))
    return out


def hull_outline(L, B, bow):
    # stern (south, -y) with rounded quarters, parallel body, a fine bow to a point at +L/2
    pts = []
    r = min(1.2, B * 0.15)
    for i in range(7):
        a = math.radians(180 + 90 * i / 6)
        pts.append((-B / 2 + r + math.cos(a) * r, -L / 2 + r + math.sin(a) * r))
    for i in range(7):
        a = math.radians(270 + 90 * i / 6)
        pts.append((B / 2 - r + math.cos(a) * r, -L / 2 + r + math.sin(a) * r))
    for i in range(9):
        t = i / 8
        y = L / 2 - bow + bow * t
        x = B / 2 * math.cos(t * math.pi / 2) ** 0.8
        pts.append((x, y))
    for i in range(1, 9):
        t = 1 - i / 8
        y = L / 2 - bow + bow * t
        x = -B / 2 * math.cos(t * math.pi / 2) ** 0.8
        pts.append((x, y))
    return pts


def ship_hatches(L, B):
    """the four holds of a collier: centres (Blender y), length, width (the script mirrors this)"""
    bow = min(0.22 * L, 0.6 * B)
    aft, fore = -L / 2 + 0.22 * L, L / 2 - bow - 0.6
    span = (fore - aft) / 4
    return [aft + (i + 0.5) * span for i in range(4)], span * 0.62, B * 0.5


extra = {}
if KIND == 'dial':
    box(0, 0, 0, 0.55, 0.55, 0.12, stone, 0.02)
    cyl(0, 0, 0.12 + 0.55, 0.09, 1.1, iron)
    box(0, 0, 0.12, 0.26, 0.26, 0.18, iron, 0.02)
    cyl(0, 0, 1.5, 0.62, 0.16, black, 48, rot=ROT_Y)
    cyl(0, -0.085, 1.5, 0.54, 0.012, cream, 48, rot=ROT_Y, smooth=False)
    for T in range(0, 101, 10):
        major = T % 25 == 0 or T == 50
        tick(0, 1.5, -0.095, -135 + 270 * T / 100, 0.40 if major else 0.46, 0.52, 0.035 if major else 0.02, ink)
    tick(0, 1.5, -0.097, -135 + 270 * 0.6, 0.27, 0.53, 0.07, red)
    cyl(0, -0.1, 1.5, 0.05, 0.02, brass, 16, rot=ROT_Y)
    cyl(0, 0, 2.17, 0.12, 0.08, iron, 16)
    frame = (2.2, -0.7, 2.3)
elif KIND == 'lamp':
    post(0, 0, 0.62, 0.11)
    box(0, 0, 0.5, 0.6, 0.42, 0.62, black, 0.03)
    box(0, -0.06, 1.12, 0.68, 0.56, 0.06, iron, 0.01)
    cyl(0, 0, 1.24, 0.08, 0.16, iron, 12)
    cyl(0, -0.215, 0.8, 0.24, 0.02, brass, 32, rot=ROT_Y)
    cyl(0, -0.222, 0.8, 0.2, 0.02, glass, 32, rot=ROT_Y)
    box(0, -0.27, 1.02, 0.5, 0.12, 0.04, black, 0.005)      # the hood over the lens
    frame = (1.8, -0.5, 1.6)
    extra['lens'] = (0, 0.222 - 0.8)
elif KIND == 'stationboard':
    for s in (-1, 1):
        post(s * 2.6, 0.04, 3.25, 0.13)
    x1, x2, z1, z2 = -2.95, 2.95, 0.7, 3.2
    box(0, -0.03, z1, x2 - x1, 0.06, z2 - z1, iron, 0.008)
    box(0, -0.065, z1 + 0.08, x2 - x1 - 0.16, 0.012, z2 - z1 - 0.16, enamel, 0.0)
    for (bx, bz, bw, bh) in ((0, z1, x2 - x1, 0.08), (0, z2 - 0.08, x2 - x1, 0.08),
                             (x1 + 0.04, z1, 0.08, z2 - z1), (x2 - 0.04, z1, 0.08, z2 - z1)):
        box(bx, -0.075, bz, bw, 0.02, bh, minio, 0.004)
    box(0, -0.072, z2 - 0.62, x2 - x1 - 0.5, 0.008, 0.015, cream, 0.0)    # under the title
    for i in range(5):
        x = (i - 2) * 1.1
        cyl(x, -0.08, 1.25, 0.31, 0.03, brass, 40, rot=ROT_Y)
        cyl(x, -0.1, 1.25, 0.25, 0.02, glass, 40, rot=ROT_Y)
    frame = (8.6, -0.8, 3.5)
elif KIND == 'leverframe':
    N = int(ARGS[0])
    w = N * 0.7 + 0.3
    box(0, 0, 0, w, 0.55, 0.2, iron, 0.02)
    box(0, -0.3, 0, w, 0.06, 0.26, black, 0.01)              # the front plate
    for i in range(N):
        x = -(N - 1) * 0.35 + i * 0.7
        box(x, 0.0, 0.2, 0.14, 0.42, 0.02, dark, 0.0)          # the lever's slot
        box(x, 0.24, 0.2, 0.22, 0.08, 0.18, iron, 0.01)        # its quadrant
    frame = (w + 1.4, -0.7, 0.9)
elif KIND == 'lever':
    pulled = ARGS[0] == 'pulled'
    tilt = math.radians(-22 if pulled else 12)                # south (towards us) when pulled
    L = 1.0
    rod = red if pulled else grey
    cy, cz = math.sin(tilt) * L / 2, 0.2 + math.cos(tilt) * L / 2
    bpy.ops.mesh.primitive_cylinder_add(radius=0.055, depth=L, vertices=12, location=(0, cy, cz), rotation=(-tilt, 0, 0))
    o = bpy.context.object; o.data.materials.append(rod)
    ty, tz = math.sin(tilt) * L, 0.2 + math.cos(tilt) * L
    bpy.ops.mesh.primitive_cylinder_add(radius=0.035, depth=0.18, vertices=12, location=(0, ty, tz), rotation=(0, math.radians(90), 0))
    o = bpy.context.object; o.data.materials.append(steel)
    box(0, math.sin(tilt) * 0.35, 0.2 + math.cos(tilt) * 0.35, 0.1, 0.03, 0.08, steel, 0.005)   # the catch
    frame = (0.9, -0.6, 1.3)
elif KIND == 'ship':
    style = ARGS[0]
    B, L = float(ARGS[1]), float(ARGS[2])
    bow = min(0.22 * L, 0.6 * B)
    out = hull_outline(L, B, bow)
    FB = 1.1                                                     # freeboard
    prism(inset(out, -0.04), -0.4, 0.14, boot, 'boot')
    prism(out, 0.14, FB, hullblack, 'hull')
    inner = inset(out, 0.18)
    prism(inner, FB, FB + 0.04, deck if style == 'collier' else deckred, 'deck')
    ring(out, inner, FB, FB + 0.3, hullblack)
    # the bridge and accommodation aft, its funnel, a white band on the hull's top strake
    ring(inset(out, -0.01), inset(out, 0.06), FB - 0.18, FB - 0.1, house)
    hy1, hy2 = -L / 2 + 1.1, -L / 2 + 0.17 * L
    box(0, (hy1 + hy2) / 2, FB, B * 0.66, hy2 - hy1, 1.4, house, 0.03)
    box(0, (hy1 + hy2) / 2 + 0.6, FB + 1.4, B * 0.5, (hy2 - hy1) - 1.6, 0.9, house, 0.03)
    box(0, (hy1 + hy2) / 2, FB + 1.4, B * 0.7, hy2 - hy1 + 0.2, 0.07, roof, 0.01)
    box(0, (hy1 + hy2) / 2 + 0.6, FB + 2.3, B * 0.54, (hy2 - hy1) - 1.4, 0.07, roof, 0.01)
    for k in range(int(B * 0.66 / 0.7)):
        x = -B * 0.33 + 0.35 + k * 0.7
        box(x, hy1 - 0.015, FB + 0.75, 0.3, 0.02, 0.3, glass, 0.0)
    fr = max(0.45, B * 0.07)
    fy = (hy1 + hy2) / 2 - 0.3
    cyl(0, fy, FB + 2.3 + 1.2, fr, 2.4, black, 32)
    cyl(0, fy, FB + 2.3 + 1.55, fr + 0.01, 0.45, minio, 32)
    if style == 'collier':
        ys, hl, hw = ship_hatches(L, B)
        for y in ys:
            box(0, y, FB, hw, hl, 0.4, coaming, 0.03)
            box(0, y, FB + 0.38, hw - 0.3, hl - 0.3, 0.03, dark, 0.0)
        for y in ((ys[0] + ys[1]) / 2, (ys[2] + ys[3]) / 2):
            cyl(0, y, FB + 3.0, 0.16, 6.0, black, 16)
            box(0, y, FB + 5.0, B * 0.45, 0.12, 0.12, black, 0.01)
            bpy.ops.mesh.primitive_cylinder_add(radius=0.07, depth=4.2, vertices=8, location=(0, y + 1.6, FB + 2.2),
                                                rotation=(math.radians(-55), 0, 0))
            o = bpy.context.object; o.data.materials.append(black)
        extra['hatches'] = [-y for y in ys]
        extra['hatch'] = (hw - 0.3, hl - 0.3)
        extra['hold_z'] = FB + 0.4
    else:
        cyl(0, 0.6, FB + 0.35, 0.16, L * 0.62, steel, 16, rot=(math.radians(90), 0, 0))
        box(0, 0.6, FB + 0.55, 0.6, L * 0.6, 0.06, iron, 0.01)
        for k in range(6):
            y = -L / 2 + 0.25 * L + k * (L * 0.5 / 5)
            cyl(B * 0.25, y, FB + 0.15, 0.4, 0.3, deckred, 20)
            cyl(-B * 0.25, y, FB + 0.15, 0.4, 0.3, deckred, 20)
        box(0, L / 2 - bow - 1.2, FB, B * 0.4, 1.4, 0.9, house, 0.03)
        cyl(0, L / 2 - bow - 3.0, FB + 2.5, 0.14, 5.0, black, 12)
    frame = (B + 6, -L / 2 - 1.4, L / 2 + (7.5 if style == 'collier' else 5.5))
elif KIND == 'ore':
    W, H = float(ARGS[0]), float(ARGS[1])
    Z = float(ARGS[2]) if len(ARGS) > 2 else 0.0
    heap(0, 0, Z, W / 2 * 0.95, H / 2 * 0.95, 0.55, ore, n=int(W * H * 9), seed=3)
    frame = (W + 1, -H / 2 - 0.5, H / 2 + Z + 1.2)
elif KIND == 'shaft':
    o, i = 2.0, 1.6
    box(0, o - 0.2, 0, 2 * o, 0.4, 0.3, timber, 0.02)
    box(0, -o + 0.2, 0, 2 * o, 0.4, 0.3, timber, 0.02)
    box(o - 0.2, 0, 0, 0.4, 2 * o - 0.8, 0.3, timber, 0.02)
    box(-o + 0.2, 0, 0, 0.4, 2 * o - 0.8, 0.3, timber, 0.02)
    D = 4.0
    box(0, i + 0.05, -D, 2 * i, 0.1, D, lining, 0.0)
    box(i + 0.05, 0, -D, 0.1, 2 * i, D, lining, 0.0)
    box(-i - 0.05, 0, -D, 0.1, 2 * i, D, lining, 0.0)
    box(0, -i - 0.05, -D, 2 * i, 0.1, D, lining, 0.0)
    box(0, 0, -D - 0.1, 2 * i, 2 * i, 0.1, dark, 0.0)
    # the ground round the mouth hides what is under it (a holdout: the hole alone shows)
    G = 12.0
    hole = mesh([(-G, -G, 0.002), (G, -G, 0.002), (G, G, 0.002), (-G, G, 0.002),
                 (-i, -i, 0.002), (i, -i, 0.002), (i, i, 0.002), (-i, i, 0.002)],
                [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)], None, 'ground')
    hole.is_holdout = True
    hole.visible_shadow = False
    for x in (-0.55, 0.55):                                    # the cage's guides, down the shaft
        box(x, i - 0.06, -D, 0.12, 0.12, D + 0.25, timber, 0.0)
    for s in (-1, 1):                                          # a rail along the south edge
        box(s * 1.6, -o + 0.2, 0.3, 0.08, 0.08, 0.7, iron, 0.0)
    box(0, -o + 0.2, 0.95, 3.3, 0.06, 0.06, iron, 0.0)
    frame = (5.4, -2.9, 2.8)
elif KIND == 'footing':
    W, H = float(ARGS[0]), float(ARGS[1])
    k = 0.18
    box(0, H / 2 - k / 2, 0, W, k, 0.1, concrete, 0.02)
    box(0, -H / 2 + k / 2, 0, W, k, 0.1, concrete, 0.02)
    box(W / 2 - k / 2, 0, 0, k, H - 2 * k, 0.1, concrete, 0.02)
    box(-W / 2 + k / 2, 0, 0, k, H - 2 * k, 0.1, concrete, 0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (W / 2 - 0.35), sy * (H / 2 - 0.35)
            box(x, y, 0, 0.36, 0.36, 0.06, concrete, 0.02)
            cyl(x - 0.07, y, 0.12, 0.035, 0.14, rust, 10)
            cyl(x + 0.07, y, 0.12, 0.035, 0.14, rust, 10)
    frame = (W + 1.2, -H / 2 - 0.6, H / 2 + 0.7)
elif KIND == 'coil':
    for k in range(3):
        bpy.ops.mesh.primitive_torus_add(major_radius=0.2 - k * 0.02, minor_radius=0.022, location=(k * 0.02, k * 0.015, 0.025 + k * 0.03),
                                         rotation=(0.08 * k, 0.1, 0))
        o = bpy.context.object; o.data.materials.append(wire)
    frame = (1.0, -0.5, 0.6)
elif KIND == 'numberplate':
    box(0, 0, 0, 0.06, 0.06, 0.72, iron, 0.005)
    box(0, -0.04, 0.36, 0.44, 0.03, 0.36, black, 0.005)
    box(0, -0.056, 0.38, 0.4, 0.005, 0.32, enamel, 0.0)
    frame = (1.0, -0.4, 1.0)
    extra['face'] = (0, 0.056 - 0.54)
else:
    raise SystemExit('unknown kind ' + KIND)

sun(sc)
cam, c = camera(sc, *frame)
render(OUT)
render_shadow(OUT.replace('.png', '-shadow.png'))
print('CENTER_Y', c)
print('EXTRA', repr(extra))
