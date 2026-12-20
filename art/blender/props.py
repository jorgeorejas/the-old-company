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
#   ship collier    the collier at the ore staithe (10 x 40 tiles, bow north; fifth pass): a lofted
#                   hull with sheer, forecastle and poop, riveted plating with rust streaks, four
#                   open holds with their hatch boards stacked beside them, two masts with cargo
#                   derricks, the bridge, funnel (soot, the Company's band), boats and vents aft;
#                   writes <out>-wake.png too, the foam lapping round it at the waterline
#   ship tanker     the tanker at Saint Orrin (9 x 28 tiles, bow north): the same hull with a
#                   bridge island amidships, a raised catwalk fore and aft, the pipe manifold,
#                   tank lids and vents, the engine casing and funnel aft (and its foam)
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
threads()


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
ore = mat('ore', lin(84, 96, 112), 0.8, 0.4, kind='noise', c2=lin(56, 64, 78), scale=12, bump=0.6)
oredark = mat('oredark', lin(46, 52, 62), 0.7, 0.4)
paint = mat('paint', lin(206, 198, 178), 0.55, 0.0, kind='noise', c2=lin(176, 164, 140), scale=5, bump=0.05)
canvas = mat('canvas', lin(140, 136, 122), 0.9, 0.0)
capm = mat('cap', lin(112, 88, 60), 0.7, 0.0)
boards = mat('boards', lin(104, 86, 64), 0.85, 0.0, kind='noise', c2=lin(76, 64, 50), scale=11, bump=0.2)
wire = glow(mat('wire', lin(190, 40, 30), 0.5, 0.0), lin(190, 40, 30), 0.15)

ROT_Y = (math.radians(90), 0, 0)    # a disc facing south (towards the camera)


def fin(o, m):
    o.data.materials.append(m)
    return o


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


# ---- the Company's ships (fifth pass, 19 dic 2026, Claude; docs/arte.md «Barcos») -------------
# A hull lofted from stations (y, half-width) from the stern to the stem: sheer (the deck rises
# towards the bow and the stern), a raised forecastle and poop (and, on the tanker, a bridge island
# amidships), a cruiser stern and a fine bow. The hull starts at the waterline (z = 0): nothing of
# it shows under the water, and a foam ring (its own sprite) laps round it there.

def ship_plan(style, L, B):
    P = {'FB': 0.85, 'bow': min(0.2 * L, 0.8 * B), 'stern': 0.42 * B, 'fc': 0.13 * L,
         'poop': (0.2 if style == 'collier' else 0.17) * L, 'L': L, 'B': B}
    P['islands'] = [(L / 2 - P['fc'], L / 2 + 1), (-L / 2 - 1, -L / 2 + P['poop'])]
    if style == 'tanker':
        P['islands'].append((-0.06 * L, 0.06 * L))       # the bridge island amidships
    return P


def half_width(P, y):
    L, B = P['L'], P['B']
    ys, yb = -L / 2 + P['stern'], L / 2 - P['bow']
    if y < ys:
        t = min(1.0, (ys - y) / P['stern'])
        return B / 2 * max(0.0, 1 - t ** 2.4) ** 0.5
    if y > yb:
        t = min(1.0, (y - yb) / P['bow'])
        return max(0.03, B / 2 * max(0.0, math.cos(t * math.pi / 2)) ** 0.75)
    return B / 2


def deck_z(P, y, raised=True):
    L = P['L']
    u = y / (L / 2)
    if u > 0.25:
        s = 0.6 * ((u - 0.25) / 0.75) ** 2
    elif u < -0.25:
        s = 0.35 * ((-u - 0.25) / 0.75) ** 2
    else:
        s = 0.0
    z = P['FB'] + s
    if raised and any(a < y < b for a, b in P['islands']):
        z += 0.65
    return z


def stations(P):
    """[(y, w, z)] from the stern to the stem; a break (a raised deck's end) is two stations at the
    same y, so the deck and the bulwark step up there"""
    L = P['L']
    ys = []
    y0, yS, yB = -L / 2, -L / 2 + P['stern'], L / 2 - P['bow']
    for i in range(12):
        t = 0.995 * (1 - i / 12)
        ys.append(yS - t * P['stern'])
    k = int(math.ceil(yB - yS))
    ys += [yS + (yB - yS) * i / k for i in range(k)]
    ys += [yB + P['bow'] * i / 16 for i in range(17)]
    breaks = []
    for a, b in P['islands']:
        for e in (a, b):
            if -L / 2 < e < L / 2:
                breaks.append(e)
    ys = sorted(set(round(y, 4) for y in ys if all(abs(y - e) > 0.05 for e in breaks)))
    out = []
    for y in sorted(ys + breaks):
        w = half_width(P, y)
        if y in breaks:
            out.append((y, w, deck_z(P, y - 1e-4)))
            out.append((y, w, deck_z(P, y + 1e-4)))
        else:
            out.append((y, w, deck_z(P, y)))
    return out


def solid(verts, faces, mats, idx, name):
    """a mesh with a material per face (idx), normals made consistent"""
    import bmesh
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    for m in mats:
        me.materials.append(m)
    for p, i in zip(me.polygons, idx):
        p.material_index = i
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    return o


def hull(P, st, side, deckm, wood, hb=0.4):
    raised = lambda z, y: z - deck_z(P, y, raised=False) > 0.3
    V, F, I = [], [], []
    n = len(st)
    for y, w, z in st:
        V += [(w * 0.97, y, 0.0), (w, y, z), (-w, y, z), (-w * 0.97, y, 0.0)]
    for i in range(n - 1):
        a, b = 4 * i, 4 * (i + 1)
        F.append((a, b, b + 1, a + 1)); I.append(0)                       # starboard side
        F.append((b + 3, a + 3, a + 2, b + 2)); I.append(0)               # port side
        F.append((a + 2, a + 1, b + 1, b + 2))                             # deck (a break: its bulkhead)
        y1, y2 = st[i][0], st[i + 1][0]
        if abs(y1 - y2) < 1e-6:
            I.append(0)
        else:
            I.append(2 if raised(st[i][2], y1) and raised(st[i + 1][2], y2) else 1)
        F.append((a, a + 3, b + 3, b)); I.append(0)                       # bottom, at the waterline
    F.append((3, 0, 1, 2)); I.append(0)                                   # the stern's end
    solid(V, F, [side, deckm, wood], I, 'hull')
    # the painted sheer line along the top strake
    V, F = [], []
    for y, w, z in st:
        V += [(w + 0.006, y, z - 0.2), (w + 0.006, y, z - 0.11), (-w - 0.006, y, z - 0.11), (-w - 0.006, y, z - 0.2)]
    for i in range(n - 1):
        a, b = 4 * i, 4 * (i + 1)
        F += [(a, b, b + 1, a + 1), (b + 3, a + 3, a + 2, b + 2)]
    y, w, z = st[0]
    V += [(-w, y - 0.006, z - 0.2), (w, y - 0.006, z - 0.2), (w, y - 0.006, z - 0.11), (-w, y - 0.006, z - 0.11)]
    m = len(V)
    F.append((m - 4, m - 3, m - 2, m - 1))
    mesh(V, F, paint, 'sheerline')
    # the bulwark, a hand's width thick, round the whole deck
    V, F, I = [], [], []
    for y, w, z in st:
        wi = max(0.0, w - 0.12)
        V += [(w, y, z - 0.02), (w, y, z + hb), (wi, y, z + hb), (wi, y, z - 0.02)]
        V += [(-w, y, z - 0.02), (-w, y, z + hb), (-wi, y, z + hb), (-wi, y, z - 0.02)]
    for i in range(n - 1):
        for s in (0, 4):
            a, b = 8 * i + s, 8 * (i + 1) + s
            F += [(a, b, b + 1, a + 1), (a + 1, b + 1, b + 2, a + 2), (a + 2, b + 2, b + 3, a + 3)]
            I += [0, 1, 0]
    F.append((4, 0, 1, 5)); I.append(0)                                   # across the stern
    F.append((5, 1, 2, 6)); I.append(1)
    solid(V, F, [side, capm], I, "bulwark")


def waterline(st):
    """the hull's outline at the water, counter-clockwise from above"""
    pts, seen = [], set()
    for y, w, z in st:
        if y in seen: continue
        seen.add(y); pts.append((w * 0.97, y))
    return pts + [(-x, y) for x, y in reversed(pts)]


def offset(poly, d):
    n = len(poly)
    out = []
    for i in range(n):
        (x0, y0), (x1, y1), (x2, y2) = poly[i - 1], poly[i], poly[(i + 1) % n]
        nx, ny = 0.0, 0.0
        for (ax, ay), (bx, by) in (((x0, y0), (x1, y1)), ((x1, y1), (x2, y2))):
            dx, dy = bx - ax, by - ay
            l = math.hypot(dx, dy) or 1
            nx += dy / l; ny += -dx / l
        l = math.hypot(nx, ny) or 1
        out.append((x1 + nx / l * d, y1 + ny / l * d))
    return out


def foam(st):
    """the white water round the hull: rings fading outwards (their own render pass)"""
    wl = waterline(st)
    objs = []
    # a ship alongside, still: a thin lap at the plates, not a ring that reads as an outline (sixth pass)
    ds = [-0.05, 0.06, 0.16, 0.3, 0.5]
    al = [0.85, 0.5, 0.22, 0.07]
    for k in range(4):
        a, b = offset(wl, ds[k]), offset(wl, ds[k + 1])
        n = len(a)
        V = [(x, y, 0.004 + 0.001 * k) for x, y in a] + [(x, y, 0.004 + 0.001 * k) for x, y in b]
        F = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        o = mesh(V, F, foam_mat('foam%d' % k, al[k], seed=k * 3.1), 'foam')
        o.visible_shadow = False
        objs.append(o)
    return objs


def vent(x, y, z, h, r=0.13, face=-1):
    """a cowl ventilator, its mouth to the south (face -1, towards us) or the north"""
    rod((x, y, z), (x, y, z + h), r, paint, 12)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r * 1.7, location=(x, y + face * 0.05, z + h), segments=16, ring_count=8)
    o = bpy.context.object; o.scale = (1, 1, 0.85); fin(o, paint)
    cyl(x, y + face * r * 1.6, z + h, r * 1.25, 0.05, minio, 16, rot=ROT_Y)


def lifeboat(x, y, z, l=2.0):
    for s in (-1, 1):                                       # the davits
        rod((x + 0.55 * (1 if x > 0 else -1), y + s * l * 0.38, z), (x + 0.55 * (1 if x > 0 else -1), y + s * l * 0.38, z + 1.05), 0.04, paint)
        rod((x + 0.55 * (1 if x > 0 else -1), y + s * l * 0.38, z + 1.05), (x, y + s * l * 0.38, z + 1.05), 0.04, paint)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=(x, y, z + 0.55), segments=24, ring_count=12)
    o = bpy.context.object; o.scale = (0.42, l / 2, 0.28); fin(o, paint)
    bpy.ops.object.shade_smooth()
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=(x, y, z + 0.62), segments=24, ring_count=12)
    o = bpy.context.object; o.scale = (0.36, l / 2 * 0.92, 0.25); fin(o, canvas)
    bpy.ops.object.shade_smooth()


def bollards(P, y, z, s):
    x = s * (half_width(P, y) - 0.35)
    cyl(x, y - 0.15, z + 0.15, 0.08, 0.3, black, 10)
    cyl(x, y + 0.15, z + 0.15, 0.08, 0.3, black, 10)


def mast(P, y, H, booms, mx=0.0):
    """a mast on its mast house with winches, crosstrees, shrouds and cargo derricks"""
    z = deck_z(P, y)
    box(mx, y, z, 1.3, 1.0, 0.8, paint, 0.02)
    box(mx, y, z + 0.8, 1.4, 1.1, 0.05, roof, 0.0)
    for d in (-1, 1):                                       # the winches, fore and aft of it
        box(mx, y + d * 0.95, z, 0.9, 0.5, 0.35, iron, 0.02)
        cyl(mx, y + d * 0.95, z + 0.5, 0.18, 0.8, black, 14, rot=(0, math.radians(90), 0))
    rod((mx, y, z + 0.8), (mx, y, z + H), 0.15, paint, 12)
    rod((mx, y, z + H), (mx, y, z + H + 1.4), 0.08, paint, 8)
    box(mx, y, z + H - 0.7, 2.4, 0.14, 0.1, black, 0.0)
    cyl(mx, y, z + H + 1.4, 0.1, 0.1, black, 8)
    for s in (-1, 1):                                       # shrouds to the bulwarks
        for dy in (-0.9, 0.7):
            yy = y + dy
            rod((mx + s * 1.1, y, z + H - 0.65), (s * (half_width(P, yy) - 0.1), yy, deck_z(P, yy) + 0.4), 0.025, black, 6)
    for d, a in booms:                                      # derricks, heel at the mast house
        h0 = (mx, y + d * 0.6, z + 1.0)
        tip = (mx + 0.0, y + d * (0.6 + 4.6 * math.cos(a)), z + 1.0 + 4.6 * math.sin(a))
        rod(h0, tip, 0.09, paint, 8)
        rod(tip, (mx, y, z + H - 0.8), 0.025, black, 6)    # the topping lift
        rod(tip, (tip[0], tip[1], z + 0.9), 0.02, black, 6)  # the runner, down to a hold
    return z + H + 1.5


def windlass(P):
    L = P['L']
    y = L / 2 - P['fc'] + 1.6
    z = deck_z(P, y)
    box(0, y, z, 1.6, 0.7, 0.45, iron, 0.03)
    for s in (-1, 1):
        cyl(s * 0.6, y, z + 0.45, 0.28, 0.3, black, 16)
        rod((s * 0.6, y + 0.3, z + 0.2), (s * 0.75, L / 2 - 1.6, deck_z(P, L / 2 - 1.6) + 0.05), 0.07, rust, 8)


def ship_hatches(P):
    """the collier's four holds between the poop and the forecastle: centres (Blender y), length,
    width (the script mirrors the centres: Factorio's y runs south)"""
    L, B = P['L'], P['B']
    aft, fore = -L / 2 + P['poop'] + 0.9, L / 2 - P['fc'] - 0.9
    span = (fore - aft) / 4
    return [aft + (i + 0.5) * span for i in range(4)], span * 0.58, B * 0.5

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
    P = ship_plan(style, L, B)
    st = stations(P)
    hullplate = plate_mat('hullplate', lin(30, 30, 33), lin(12, 12, 13), lin(112, 58, 30), rust=0.55)
    if style == 'collier':
        deckm = plate_mat('deckplate', lin(74, 68, 62), lin(40, 36, 32), lin(98, 60, 36), rust=0.4, deck=True, scale=1.4)
    else:
        deckm = plate_mat('deckplate', lin(100, 44, 32), lin(52, 26, 20), lin(70, 40, 26), rust=0.35, deck=True, scale=1.4)
    hull(P, st, hullplate, deckm, deck)
    wake = foam(st)
    PZ = deck_z(P, -L / 2 + 1)                                   # the poop's deck
    top = 0.0
    funnelm = plate_mat('funnel', lin(24, 24, 26), lin(10, 10, 11), lin(90, 50, 30), rust=0.2, soot=(0.0, 1.0))
    if style == 'collier':
        # four open holds between the poop and the forecastle, masts between the 1st and 2nd and the 3rd and 4th
        ys, hl, hw = ship_hatches(P)
        for y in ys:
            z = deck_z(P, y)
            o = [(-hw / 2, y - hl / 2), (hw / 2, y - hl / 2), (hw / 2, y + hl / 2), (-hw / 2, y + hl / 2)]
            ring(o, inset(o, 0.16), z - 0.05, z + 0.55, coaming)
            box(0, y, z - 0.05, hw - 0.3, hl - 0.3, 0.1, dark, 0.0)            # the hold's floor in shadow
            for d in (-1, 1):                                                  # a stiffener at each end
                box(0, y + d * (hl / 2 + 0.06), z, hw, 0.1, 0.45, coaming, 0.0)
            # its hatch boards and beams, stacked to starboard (away from the staithe)
            sx = hw / 2 + 0.95
            for k in range(4):
                box(sx + 0.03 * ((k * 7) % 3 - 1), y + 0.05 * ((k * 5) % 3 - 1), z + k * 0.13, 1.15, hl * 0.9, 0.12, boards, 0.01,
                    rz=math.radians(((k * 3) % 5 - 2) * 0.8))
            for k in range(3):
                box(sx, y - hl * 0.3 + k * hl * 0.3, z + 0.52, 1.35, 0.12, 0.12, iron, 0.005)
            bollards(P, y, z, -1)
        H = 6.6
        a = math.radians(32)
        before = set(bpy.data.objects)
        top = max(top, mast(P, (ys[0] + ys[1]) / 2, H, [(-1, a), (1, a)]))
        top = max(top, mast(P, (ys[2] + ys[3]) / 2, H, [(-1, a), (1, a)]))
        yf = (ys[2] + ys[3]) / 2
        rod((0, yf, deck_z(P, yf) + H + 1.3), (0, L / 2 - 0.4, deck_z(P, L / 2 - 0.4) + 0.4), 0.025, black, 6)   # the forestay
        # the masts, derricks and stays again as a sprite of their own, drawn over the ore: the ore
        # draws above the ship (a layer up) and hid the rigging that crosses the holds (sixth pass)
        extra['_rig'] = [o for o in bpy.data.objects if o not in before]
        extra['hatches'] = [-y for y in ys]
        extra['hatch'] = (hw - 0.3, hl - 0.3)
        extra['hold_z'] = deck_z(P, sum(ys) / 4) + 0.05
        for y in (ys[0] - hl / 2 - 0.7, ys[3] + hl / 2 + 0.7):
            for s in (-1, 1):
                vent(s * 1.6, y, deck_z(P, y), 1.0, face=-1 if y > 0 else 1)
        # the accommodation and bridge on the poop, its funnel and boats
        hy1, hy2 = -L / 2 + 1.5, -L / 2 + P['poop'] - 0.9
        hwid = B * 0.62
    else:
        # the tanker: a raised catwalk fore and aft, the pipe manifold amidships, its tank lids
        b1, b2 = P['islands'][2]
        fwd, aft = L / 2 - P['fc'], -L / 2 + P['poop']
        segs = [(b2, fwd), (aft, b1)]
        for y1, y2 in segs:
            n = max(2, int((y2 - y1) / 1.0))
            pts = [y1 + (y2 - y1) * i / n for i in range(n + 1)]
            V, Fc = [], []
            for y in pts:
                z = deck_z(P, y, raised=False) + 1.25
                V += [(-0.32, y, z), (0.32, y, z), (0.32, y, z + 0.07), (-0.32, y, z + 0.07)]
            for i in range(n):
                a_, b_ = 4 * i, 4 * (i + 1)
                Fc += [(a_ + 3, a_ + 2, b_ + 2, b_ + 3), (a_, b_, b_ + 1, a_ + 1), (a_ + 1, b_ + 1, b_ + 2, a_ + 2),
                       (a_, a_ + 3, b_ + 3, b_)]
            mesh(V, Fc, timber, 'catwalk')
            for i, y in enumerate(pts):
                z = deck_z(P, y, raised=False)
                if i % 2 == 0:
                    for s in (-1, 1):
                        rod((s * 0.26, y, z), (s * 0.26, y, z + 1.25), 0.035, paint, 6)
                if i < n:
                    y2_ = pts[i + 1]
                    z2 = deck_z(P, y2_, raised=False)
                    for s in (-1, 1):
                        rod((s * 0.32, y, z + 1.72), (s * 0.32, y2_, z2 + 1.72), 0.022, paint, 6)
                for s in (-1, 1):
                    rod((s * 0.32, y, z + 1.3), (s * 0.32, y, z + 1.72), 0.018, paint, 6)
            # pipes along the deck under it, on low saddles
            for x in (-0.75, 0.75):
                for i in range(n):
                    y, y2_ = pts[i], pts[i + 1]
                    rod((x, y, deck_z(P, y, raised=False) + 0.25), (x, y2_, deck_z(P, y2_, raised=False) + 0.25), 0.11, steel, 10)
                for i in range(0, n + 1, 2):
                    box(x, pts[i], deck_z(P, pts[i], raised=False), 0.3, 0.12, 0.2, iron, 0.0)
            # the tank lids, a pair to each tank, and their vents
            k = max(1, int((y2 - y1) / 2.6))
            for i in range(k):
                y = y1 + (y2 - y1) * (i + 0.5) / k
                z = deck_z(P, y, raised=False)
                for s in (-1, 1):
                    cyl(s * 2.0, y, z + 0.12, 0.42, 0.24, coaming, 20)
                    cyl(s * 2.0, y, z + 0.27, 0.34, 0.06, iron, 20)
                    rod((s * 3.0, y, z), (s * 3.0, y, z + 0.7), 0.05, paint, 6)
                    rod((s * 3.0, y, z + 0.7), (s * 2.8, y - 0.15, z + 0.55), 0.05, paint, 6)
                    # (tanker pass, v0.14.10) the branch from the cargo line to the lid, its valve
                    # wheel, and a tank-cleaning plate between the lids
                    rod((s * 0.86, y, z + 0.25), (s * 1.62, y, z + 0.25), 0.06, steel, 8)
                    rod((s * 1.62, y, z + 0.25), (s * 1.62, y, z + 0.12), 0.06, steel, 8)
                    rod((s * 1.2, y, z + 0.25), (s * 1.2, y, z + 0.6), 0.02, iron, 6)
                    bpy.ops.mesh.primitive_torus_add(major_radius=0.12, minor_radius=0.02, location=(s * 1.2, y, z + 0.62))
                    fin(bpy.context.object, minio)
                    if i < k - 1:
                        yb = y + (y2 - y1) / k / 2
                        cyl(s * 2.0, yb, z + 0.03, 0.2, 0.05, iron, 16)
                        for a in range(6):
                            t = a * math.pi / 3
                            cyl(s * 2.0 + 0.16 * math.cos(t), yb + 0.16 * math.sin(t), z + 0.07, 0.025, 0.04, black, 6)
                        # expansion trunk and its ullage pipe, outboard of the plate
                        box(s * 3.35, yb, z, 0.42, 0.62, 0.22, coaming, 0.01)
                        cyl(s * 3.35, yb + 0.16, z + 0.32, 0.05, 0.22, iron, 8)
            # the fire main along each side, red, on saddles, a hydrant at every tank
            for s in (-1, 1):
                fx = lambda y: s * (half_width(P, y) - 0.62)
                for i in range(n):
                    y, y2_ = pts[i], pts[i + 1]
                    rod((fx(y), y, deck_z(P, y, raised=False) + 0.16), (fx(y2_), y2_, deck_z(P, y2_, raised=False) + 0.16), 0.05, minio, 8)
                for i in range(0, n + 1, 2):
                    box(fx(pts[i]), pts[i], deck_z(P, pts[i], raised=False), 0.16, 0.08, 0.12, iron, 0.0)
                for i in range(k):
                    y = y1 + (y2 - y1) * (i + 0.5) / k + 0.6
                    z = deck_z(P, y, raised=False)
                    cyl(fx(y) - s * 0.12, y, z + 0.3, 0.06, 0.28, minio, 10)
                    cyl(fx(y) - s * 0.12, y, z + 0.46, 0.08, 0.04, brass, 10)
            # a mooring winch at each end of the tank deck, its drum across the ship
            for ye in ((y2 - 0.7) if y2 > 0 else (y1 + 0.7),):
                z = deck_z(P, ye, raised=False)
                for s in (-1, 1):
                    box(s * 2.4, ye, z, 1.1, 0.55, 0.22, iron, 0.02)
                    cyl(s * 2.4, ye, z + 0.42, 0.2, 0.8, black, 16, rot=(0, math.radians(90), 0))
                    cyl(s * 2.4, ye, z + 0.42, 0.24, 0.06, iron, 16, rot=(0, math.radians(90), 0))
                    box(s * 1.75, ye, z, 0.3, 0.4, 0.5, coaming, 0.01)
        # the manifold: three cargo pipes across the deck, valves and flanges at each side
        ym = b2 + 0.9
        z = deck_z(P, ym, raised=False)
        for j in range(3):
            y = ym + j * 0.38
            rod((-B / 2 + 0.55, y, z + 0.35), (B / 2 - 0.55, y, z + 0.35), 0.1, steel, 10)
            for s in (-1, 1):
                cyl(s * (B / 2 - 0.55), y, z + 0.35, 0.17, 0.1, iron, 14, rot=(0, math.radians(90), 0))
                rod((s * 1.5, y, z + 0.35), (s * 1.5, y, z + 0.8), 0.03, iron, 6)
                bpy.ops.mesh.primitive_torus_add(major_radius=0.16, minor_radius=0.025, location=(s * 1.5, y, z + 0.82))
                fin(bpy.context.object, minio)
            for x in (-0.75, 0.75):
                rod((x, y, z + 0.25), (x, y, z + 0.35), 0.08, steel, 8)
        # the bridge island amidships
        zb = deck_z(P, (b1 + b2) / 2)
        box(0, (b1 + b2) / 2, zb, B * 0.56, b2 - b1 - 0.5, 1.05, paint, 0.03)
        box(0, (b1 + b2) / 2, zb + 1.05, B * 0.64, b2 - b1 - 0.3, 0.06, roof, 0.01)
        box(0, b2 - 0.95, zb + 1.1, B * 0.36, 1.1, 0.85, paint, 0.03)
        box(0, b2 - 0.95, zb + 1.95, B * 0.42, 1.3, 0.06, roof, 0.01)
        box(0, b2 - 0.7, zb + 1.1, B * 0.86, 0.45, 0.06, capm, 0.0)        # the bridge wings
        for k in range(5):
            box(-0.8 + k * 0.4, b2 - 1.51, zb + 1.5, 0.26, 0.02, 0.3, glass, 0.0)
        for s in (-1, 1):
            vent(s * 1.1, b1 - 0.5, deck_z(P, b1 - 0.5, raised=False), 0.9, face=-1)
        H = 5.4
        a = math.radians(40)
        top = max(top, mast(P, fwd - 1.4, H, [(-1, a)]))
        top = max(top, mast(P, aft + 1.4, H, [(1, a)]))
        hy1, hy2 = -L / 2 + 1.3, -L / 2 + P['poop'] - 0.7
        hwid = B * 0.66
    # the house aft: portholes to the stern, the boat deck on top, the wheelhouse (the collier's)
    # or the engine casing (the tanker's), the funnel with the Company's band and its soot
    yc = (hy1 + hy2) / 2
    box(0, yc, PZ, hwid, hy2 - hy1, 1.25, paint, 0.03)
    box(0, yc, PZ + 1.25, hwid + 0.5, hy2 - hy1 + 0.4, 0.06, roof, 0.01)
    for k in range(int(hwid / 0.75)):
        x = -hwid / 2 + 0.45 + k * 0.75
        cyl(x, hy1 - 0.015, PZ + 0.72, 0.11, 0.02, glass, 14, rot=ROT_Y, smooth=False)
        cyl(x, hy1 - 0.012, PZ + 0.72, 0.14, 0.02, brass, 14, rot=ROT_Y, smooth=False)
    box(0, hy1 - 0.2, PZ + 1.31, hwid + 0.5, 0.04, 0.4, capm, 0.0)          # its rail
    if style == 'collier':
        box(0, hy2 - 1.0, PZ + 1.31, B * 0.44, 1.6, 1.0, paint, 0.03)
        box(0, hy2 - 1.0, PZ + 2.31, B * 0.5, 1.9, 0.06, roof, 0.01)
        box(0, hy2 - 0.55, PZ + 1.31, B * 0.94, 0.55, 0.07, capm, 0.0)    # the bridge wings
        for k in range(6):
            box(-1.0 + k * 0.4, hy2 - 1.81, PZ + 1.75, 0.26, 0.02, 0.32, glass, 0.0)
        fy, fr = yc - 0.9, 0.6
        boats = [(s * (hwid / 2 - 0.15), yc + 0.6) for s in (-1, 1)]
    else:
        box(0, yc + 0.4, PZ + 1.31, B * 0.34, hy2 - hy1 - 2.0, 0.7, paint, 0.03)   # the engine casing
        for k in range(4):
            box(-0.6 + k * 0.4, yc + 0.4, PZ + 2.02, 0.22, 0.8, 0.05, glass, 0.0)   # its skylights
        fy, fr = yc - 1.0, 0.5
        boats = [(s * (hwid / 2 - 0.1), yc + 0.3) for s in (-1, 1)]
    fz = PZ + 1.31
    FH = 3.0
    cyl(0, fy, fz + FH / 2, fr, FH, funnelm, 32)
    cyl(0, fy, fz + FH * 0.62, fr + 0.012, 0.42, minio, 32)                  # the Company's band
    cyl(0, fy, fz + FH, fr + 0.03, 0.08, black, 32)                          # its rim
    cyl(0, fy, fz + FH - 0.02, fr - 0.06, 0.02, dark, 32)                     # and its mouth
    rod((0.35, fy + fr, fz), (0.35, fy + fr + 0.02, fz + FH + 0.3), 0.06, steel, 8)   # the steam pipe
    top = max(top, fz + FH)
    for x, y in boats:
        lifeboat(x, y, fz, 2.0 if style == 'collier' else 1.7)
    for s in (-1, 1):
        vent(s * 1.0, hy2 + 0.5, deck_z(P, hy2 + 0.5, raised=False) if style == 'tanker' else PZ, 1.1, face=1)
        bollards(P, -L / 2 + 1.2, PZ, s)
        bollards(P, L / 2 - 2.6, deck_z(P, L / 2 - 2.6), s)
    windlass(P)
    extra['_wake'] = wake
    # wide enough for the masts' shadows to the east (the sun is in the west), down to the stern's
    # foam and up to the stem's
    W = max(B + 5.0, 2 * (0.87 * top + 0.6))
    frame = (round(W), -L / 2 - 1.8, L / 2 + 3.2)
    extra['shadow_size'] = 2 * L
elif KIND == 'ore':
    W, H = float(ARGS[0]), float(ARGS[1])
    Z = float(ARGS[2]) if len(ARGS) > 2 else 0.0
    # a heap that fills the hold's rectangle (fifth pass: a round mound read as a pie), lumpy,
    # crowned towards the middle where the chute drops it, and loose lumps of ore over it
    import random
    random.seed(3)
    nx, ny = 36, 30
    rx, ry = W / 2 * 0.97, H / 2 * 0.97
    V, F = [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            u, v = -1 + 2 * i / nx, -1 + 2 * j / ny
            r = (abs(u) ** 3 + abs(v) ** 3) ** (1 / 3)
            h = 0.62 * max(0.0, 1 - r) ** 0.6 + 0.04 * math.sin(7 * u + 3) * math.cos(5 * v)
            h += random.uniform(-0.03, 0.03) if 0 < i < nx and 0 < j < ny else 0
            V.append((u * rx, v * ry, Z + max(0.0, h)))
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            F.append((a, a + 1, a + nx + 2, a + nx + 1))
    o = mesh(V, F, ore, 'heap')
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.shade_smooth()
    for k in range(int(W * H * 16)):
        u, v = random.uniform(-0.92, 0.92), random.uniform(-0.92, 0.92)
        r = (abs(u) ** 3 + abs(v) ** 3) ** (1 / 3)
        h = 0.62 * max(0.0, 1 - r) ** 0.6
        s = random.uniform(0.05, 0.11)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=s, location=(u * rx, v * ry, Z + h + s * 0.3),
                                              rotation=(random.random() * 3, random.random() * 3, random.random() * 3))
        fin(bpy.context.object, oredark if k % 6 == 0 else ore)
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
elif KIND == 'jetty':
    # Saint Orrin's tanker jetty (tanker pass, v0.14.10, 20 dic 2026, Claude; docs/arte.md
    # «Pantalán»): origin on the quay's pipe line, 2 tiles west of the quay edge's water; x east.
    # The quay edge is x -2 (land west of it), the ship's port side x 4, its manifold's flange
    # x 4.55 at deck height + 0.35 (1.2). part: base (the jetty, the pipe and the riser), stowed
    # (the loading arm folded up on its riser) or out (the arm swung out onto the manifold).
    part = ARGS[0]
    RX, RZ = 2.3, 2.3                                          # the riser's top
    concrete = mat('quaycrete', lin(108, 104, 96), 0.9, kind='noise', c2=lin(84, 80, 74), scale=9, bump=0.5)
    if part == 'base':
        DZ = 0.3                                               # the trestle's deck
        # the abutment on the quay: a concrete slab and the coping at the edge
        box(-3.1, 0, 0, 2.2, 3.2, 0.06, concrete, 0.01)
        box(-2.08, 0, 0, 0.24, 3.4, 0.3, concrete, 0.02)
        # the trestle: timber piles, braces, stringers, a plank deck and its rails
        for x in (-1.5, -0.3, 0.9):
            for yy in (-0.85, 0.85):
                cyl(x, yy, DZ / 2, 0.11, DZ, timber, 10)
            rod((x, -0.85, 0.02), (x, 0.85, DZ - 0.04), 0.03, iron, 6)
        for yy in (-0.8, 0.8):
            box(-0.5, yy, DZ - 0.12, 3.2, 0.16, 0.12, timber, 0.01)
        import random
        random.seed(11)
        for k in range(16):
            x = -1.95 + k * 0.19
            box(x, random.uniform(-0.03, 0.03), DZ, 0.17, 2.0, 0.05, boards if k % 3 else timber, 0.005)
        for yy in (-0.96, 0.96):
            for x in (-1.9, -0.9, 0.1, 0.95):
                box(x, yy, DZ + 0.05, 0.07, 0.07, 0.75, iron, 0.0)
            box(-0.48, yy, DZ + 0.75, 2.95, 0.06, 0.05, minio, 0.0)
            box(-0.48, yy, DZ + 0.42, 2.95, 0.04, 0.04, iron, 0.0)
        # the head: a concrete block on the water, its fenders and bollards, a little hut
        box(2.3, 0, 0, 2.6, 6.4, 0.42, concrete, 0.03)
        box(2.3, 0, 0, 2.66, 6.46, 0.08, rust, 0.0)                         # the weed line
        for yy in (-2.3, -0.9, 0.9, 2.3):
            box(3.72, yy, 0, 0.22, 0.5, 0.6, timber, 0.02)                 # the fender piles
            cyl(3.72, yy, 0.42, 0.13, 0.48, black, 14, rot=(math.radians(90), 0, 0))
        for x, yy in ((1.4, 2.85), (3.2, 2.85), (1.4, -2.85), (3.2, -2.85)):
            cyl(x, yy, 0.42 + 0.14, 0.11, 0.28, black, 12)
            cyl(x, yy, 0.42 + 0.3, 0.15, 0.05, black, 12)
        box(1.75, -2.0, 0.42, 0.9, 1.0, 0.85, paint, 0.02)                  # the jetty hut
        box(1.75, -2.0, 1.27, 1.04, 1.14, 0.06, roof, 0.01)
        box(1.75, -2.505, 0.62, 0.36, 0.02, 0.5, glass, 0.0)
        box(2.9, 1.9, 0.42, 0.7, 0.5, 0.35, coaming, 0.01)                  # a hose box
        # the pipe: up out of the Company's underground pipe at the quay edge, along the trestle
        # on saddles, a gate valve, across the head to the riser
        PZ = DZ + 0.3
        rod((-2.45, 0, 0.3), (-2.1, 0, 0.3), 0.12, steel, 12)
        rod((-2.1, 0, 0.3), (-1.95, 0, PZ), 0.12, steel, 12)
        rod((-1.95, 0, PZ), (RX, 0, PZ), 0.12, steel, 12)
        for x in (-1.5, -0.3, 0.9, 1.6):
            box(x, 0, DZ if x < 1 else 0.42, 0.14, 0.34, PZ - (DZ if x < 1 else 0.42) - 0.08, iron, 0.0)
        for x in (-1.0, 1.3):
            cyl(x, 0, PZ, 0.17, 0.08, iron, 14, rot=(0, math.radians(90), 0))   # flanges
        cyl(0.3, 0, PZ, 0.2, 0.32, iron, 14, rot=(0, math.radians(90), 0))     # the gate valve
        rod((0.3, 0, PZ), (0.3, 0, PZ + 0.5), 0.03, iron, 6)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.2, minor_radius=0.03, location=(0.3, 0, PZ + 0.52))
        fin(bpy.context.object, minio)
        cyl(RX, 0, 0.42 + 0.05, 0.32, 0.1, iron, 16)                        # the riser's foot
        rod((RX, 0, 0.42), (RX, 0, RZ), 0.14, steel, 14)
        rod((RX - 0.2, 0, PZ), (RX, 0, PZ), 0.12, steel, 12)
        cyl(RX, 0, RZ, 0.22, 0.16, iron, 16)                                 # its swivel
        frame = (10.0, -4.0, 5.6)
    else:
        # the loading arm: an inner arm on the riser's swivel with its counterweight behind, the
        # outer arm from the knuckle, the coupler at its foot
        arm = mat('arm', lin(214, 168, 52), 0.5, 0.2, kind='noise', c2=lin(150, 112, 40), scale=6, bump=0.05)
        if part == 'stowed':
            knee = (RX + 0.1, 0, RZ + 1.5)
            foot = (RX + 0.42, 0, RZ - 0.3)
            back = (RX - 0.55, 0, RZ + 0.3)
        else:
            knee = (RX + 1.0, 0, RZ + 1.2)
            foot = (4.55, 0, 1.85)
            back = (RX - 0.7, 0, RZ - 0.35)
        rod((RX, 0, RZ), knee, 0.12, arm, 12)
        rod((RX, 0, RZ), back, 0.08, arm, 10)
        bx, _, bz = back
        box(bx, 0, bz - 0.25, 0.45, 0.4, 0.5, black, 0.02)                   # the counterweight
        cyl(knee[0], 0, knee[2], 0.17, 0.3, iron, 14, rot=(math.radians(90), 0, 0))
        rod(knee, foot, 0.1, arm, 12)
        cyl(foot[0], 0, foot[2], 0.15, 0.22, iron, 14, rot=(math.radians(90), 0, 0))   # the elbow
        rod(foot, (foot[0], 0, foot[2] - 0.5), 0.1, steel, 12)
        cyl(foot[0], 0, foot[2] - 0.55, 0.17, 0.1, iron, 14)                # the coupler
        rod((RX, 0, RZ + 0.1), (knee[0], 0, knee[2] + 0.25), 0.02, black, 6)   # the hydraulic ram
        frame = (10.0, -4.0, 5.6)
elif KIND == 'trench':
    # the cover slabs over the Company's pipe from the heavy tank to the jetty (tanker pass,
    # v0.14.10): N tiles of worn concrete slabs, flush with the ground, along x; a cast-iron
    # inspection cover every 10 tiles with the Company's red band
    import random
    random.seed(5)
    N = int(ARGS[0])
    slab = mat('slab', lin(104, 100, 92), 0.9, kind='noise', c2=lin(78, 74, 68), scale=7, bump=0.6)
    for k in range(N):
        x = -N / 2 + 0.5 + k
        box(x + random.uniform(-0.02, 0.02), random.uniform(-0.03, 0.03), 0, 0.94, 0.86, 0.035 + random.uniform(0, 0.015),
            slab, 0.01, rz=math.radians(random.uniform(-1.2, 1.2)))
        if k % 10 == 5:
            box(x, 0, 0.04, 0.5, 0.5, 0.02, iron, 0.005)
            box(x, 0, 0.06, 0.5, 0.08, 0.004, minio, 0.0)
    frame = (N + 1.0, -1.0, 1.0)
else:
    raise SystemExit('unknown kind ' + KIND)

wake = extra.pop('_wake', [])
shadow_size = extra.pop('shadow_size', 40)
for o in wake:
    o.visible_camera = False
sun(sc)
cam, c = camera(sc, *frame)
render(OUT)
rig = extra.pop('_rig', [])
if rig:
    # the rigging alone, the rest of the ship a holdout (what stands in front of it still hides it)
    for o in bpy.context.scene.objects:
        if o.type == 'MESH' and o not in rig and o not in wake:
            o.is_holdout = True
    render(OUT.replace('.png', '-rig.png'))
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            o.is_holdout = False
if wake:
    # the foam alone, with the same camera: its own sprite, drawn under the ship
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            o.visible_camera = o in wake
    render(OUT.replace('.png', '-wake.png'))
    for o in wake:
        o.visible_camera = False
render_shadow(OUT.replace('.png', '-shadow.png'), shadow_size)
print('CENTER_Y', c)
print('EXTRA', repr(extra))
