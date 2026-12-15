# Pithead: the mouth of the old drift mine. A stone portal in a bank of earth, facing
# south, timber props, a heap of coal at the mouth. 1x1 footprint, drawn bigger.
import sys, math; sys.path.insert(0, '/tmp/toc/blend')
from studio import *
import bpy
sc = reset()
SAMPLES = int(sys.argv[-2]) if len(sys.argv) > 2 else 32
OUT = sys.argv[-1]
sc.cycles.samples = SAMPLES

stone = mat('stone', (0.12, 0.11, 0.095), 0.9, kind='brick', c2=(0.09, 0.085, 0.07), scale=5, mortar=(0.04, 0.038, 0.034), bump=0.6)
earth = mat('earth', (0.20, 0.15, 0.10), 0.95, kind='noise', c2=(0.13, 0.10, 0.07), scale=6, bump=0.5)
grass = mat('grass', (0.07, 0.06, 0.03), 0.95, kind='noise', c2=(0.09, 0.06, 0.035), scale=8, bump=1.0)
wood = mat('wood', (0.24, 0.16, 0.10), 0.9, kind='planks', c2=(0.16, 0.10, 0.06), scale=12)
black = mat('black', (0.0, 0.0, 0.0), 1.0)
coal = mat('coal', (0.03, 0.03, 0.035), 0.55, 0.0, kind='noise', c2=(0.06, 0.06, 0.07), scale=30, bump=0.8)
iron = mat('iron', (0.16, 0.15, 0.14), 0.55, 0.7, kind='noise', c2=(0.33, 0.16, 0.07), scale=18, bump=0.2)

# bank of earth behind (north)
bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=(0, 0.95, -0.35))
o = bpy.context.object; o.scale = (1.15, 0.85, 1.0); o.data.materials.append(grass); bpy.ops.object.shade_smooth()
bpy.ops.object.modifier_add(type='SUBSURF'); o.modifiers[-1].levels = 3; o.modifiers[-1].render_levels = 3
tx = bpy.data.textures.new('lumps', 'CLOUDS'); tx.noise_scale = 0.35
d = o.modifiers.new('d', 'DISPLACE'); d.texture = tx; d.strength = 0.25
heap(0, 0.9, 0.0, 1.0, 0.6, 0.55, earth, n=90, seed=8)
# stone portal face
box(0, 0.2, 0, 1.4, 0.3, 0.95, stone, 0.01)
box(0, 0.2, 0.95, 1.5, 0.34, 0.1, stone, 0.01)                     # lintel
box(0, 0.06, 0.0, 0.62, 0.04, 0.68, black, 0.0)                     # dark mouth
cyl(0, 0.06, 0.68, 0.31, 0.04, black, 24, rot=(math.radians(90), 0, 0))
# timber props in the mouth
for x in (-0.3, 0.3):
    box(x, 0.02, 0.0, 0.07, 0.07, 0.72, wood, 0.003)
box(0, 0.02, 0.72, 0.7, 0.08, 0.08, wood, 0.003)
# rails coming out and a coal heap at the mouth
for x in (-0.14, 0.14):
    box(x, -0.25, 0.0, 0.03, 0.55, 0.03, iron, 0.0)
heap(0.0, -0.3, 0.0, 0.42, 0.25, 0.22, coal, n=140, seed=3)

sun(sc)
cam, c = camera(sc, 2.4, -0.9, 2.3)
render(OUT)
if len(sys.argv) > 3 and sys.argv[-3] == "shadow":
    render_shadow(OUT.replace(".png", "-shadow.png"))
print('CENTER_Y', c)
