# Factorio-style render studio: orthographic camera at 45 deg, then stretch
# vertically by sqrt(2) so the ground grid is square (64 px per tile at HR).
import bpy, math, sys, os, random
from mathutils import Vector

PX = 64  # px per tile (HR, scale 0.5)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    sc.render.film_transparent = True
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    w = bpy.data.worlds.new('w'); sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (0.55, 0.58, 0.62, 1)
    bg.inputs[1].default_value = 0.35
    return sc

def camera(sc, width_t, bottom, top):
    """width_t tiles wide; vertical screen range in final tiles (y+z), bottom..top."""
    cam_d = bpy.data.cameras.new('cam'); cam_d.type = 'ORTHO'
    cam = bpy.data.objects.new('cam', cam_d); sc.collection.objects.link(cam)
    sc.camera = cam
    h_final = top - bottom
    h_cam = h_final / math.sqrt(2)
    cam_d.ortho_scale = max(width_t, h_cam)
    sc.render.resolution_x = int(round(width_t * PX))
    sc.render.resolution_y = int(round(h_cam * PX))
    if h_cam > width_t:
        cam_d.sensor_fit = 'VERTICAL'
    else:
        cam_d.sensor_fit = 'HORIZONTAL'
    c = (top + bottom) / 2
    q = Vector((0, c, 0))
    d = Vector((0, -math.cos(math.radians(45)), math.sin(math.radians(45))))
    cam.location = q + d * 30
    cam.rotation_euler = (math.radians(45), 0, 0)
    sc.render.resolution_percentage = 100
    return cam, c

def sun(sc, strength=4.5, frm=(-1.0, 0.55, 1.15)):
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = strength; l.angle = math.radians(2)
    o = bpy.data.objects.new('sun', l); sc.collection.objects.link(o)
    # light comes from the west, a little north, high: shadows fall east and slightly south
    o.rotation_euler = Vector(frm).to_track_quat('Z', 'Y').to_euler()
    return o

# ---- materials -----------------------------------------------------------
def mat(name, color, rough=0.8, metal=0.0, kind=None, c2=None, scale=6.0, mortar=None, bump=0.3, wall=True):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    bsdf = N['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = rough
    bsdf.inputs['Metallic'].default_value = metal
    tc = N.new('ShaderNodeTexCoord')
    if kind == 'brick':
        b = N.new('ShaderNodeTexBrick')
        b.inputs['Color1'].default_value = (*color, 1)
        b.inputs['Color2'].default_value = (*(c2 or color), 1)
        b.inputs['Mortar'].default_value = (*(mortar or (0.42, 0.4, 0.36)), 1)
        b.inputs['Scale'].default_value = scale
        b.inputs['Mortar Size'].default_value = 0.018
        b.inputs['Brick Width'].default_value = 0.5
        b.inputs['Row Height'].default_value = 0.22
        b.offset = 0.5
        sep = N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'], sep.inputs[0])
        add = N.new('ShaderNodeMath'); add.operation = 'ADD'
        com = N.new('ShaderNodeCombineXYZ')
        if wall:
            L.new(sep.outputs[0], add.inputs[0]); L.new(sep.outputs[1], add.inputs[1])
            L.new(add.outputs[0], com.inputs[0]); L.new(sep.outputs[2], com.inputs[1])
        else:
            L.new(sep.outputs[1], add.inputs[0]); L.new(sep.outputs[2], add.inputs[1])
            L.new(sep.outputs[0], com.inputs[0]); L.new(add.outputs[0], com.inputs[1])
        L.new(com.outputs[0], b.inputs['Vector'])
        L.new(b.outputs['Color'], bsdf.inputs['Base Color'])
        bm = N.new('ShaderNodeBump'); bm.inputs['Strength'].default_value = bump
        L.new(b.outputs['Fac'], bm.inputs['Height'])
        L.new(bm.outputs['Normal'], bsdf.inputs['Normal'])
    elif kind == 'noise':
        n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = scale
        n.inputs['Detail'].default_value = 6
        r = N.new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].color = (*color, 1)
        r.color_ramp.elements[1].color = (*(c2 or color), 1)
        r.color_ramp.elements[0].position = 0.4; r.color_ramp.elements[1].position = 0.7
        L.new(tc.outputs['Object'], n.inputs['Vector'])
        L.new(n.outputs['Fac'], r.inputs['Fac'])
        L.new(r.outputs['Color'], bsdf.inputs['Base Color'])
        bm = N.new('ShaderNodeBump'); bm.inputs['Strength'].default_value = bump
        L.new(n.outputs['Fac'], bm.inputs['Height'])
        L.new(bm.outputs['Normal'], bsdf.inputs['Normal'])
    elif kind == 'planks':
        w = N.new('ShaderNodeTexWave'); w.inputs['Scale'].default_value = scale
        w.wave_type = 'BANDS'; w.bands_direction = 'Z'
        w.inputs['Distortion'].default_value = 4
        r = N.new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].color = (*color, 1)
        r.color_ramp.elements[1].color = (*(c2 or color), 1)
        L.new(tc.outputs['Object'], w.inputs['Vector'])
        L.new(w.outputs['Fac'], r.inputs['Fac'])
        L.new(r.outputs['Color'], bsdf.inputs['Base Color'])
    else:
        bsdf.inputs['Base Color'].default_value = (*color, 1)
    return m

# ---- geometry helpers ------------------------------------------------------
def _fin(o, m, bevel=0.0):
    if m: o.data.materials.append(m)
    if bevel:
        mod = o.modifiers.new('bv', 'BEVEL'); mod.width = bevel; mod.segments = 2
    return o

def box(x, y, z, sx, sy, sz, m, bevel=0.01, rz=0):
    """x,y = centre on the ground, z = bottom; sizes in tiles."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z + sz / 2), rotation=(0, 0, rz))
    o = bpy.context.object; o.scale = (sx, sy, sz)
    bpy.ops.object.transform_apply(scale=True)
    return _fin(o, m, bevel)

def cyl(x, y, z, r, h, m, verts=24, rot=(0, 0, 0), smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, vertices=verts, location=(x, y, z), rotation=rot)
    o = bpy.context.object
    if smooth: bpy.ops.object.shade_smooth_by_angle() if hasattr(bpy.ops.object, 'shade_smooth_by_angle') else bpy.ops.object.shade_smooth()
    return _fin(o, m)

def mesh(verts, faces, m, name='m'):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    return _fin(o, m)

def gable(x, y, z, sx, sy, rise, over, m):
    """Gable roof, ridge along x."""
    hx, hy = sx / 2 + over, sy / 2 + over
    v = [(x-hx, y-hy, z), (x+hx, y-hy, z), (x+hx, y+hy, z), (x-hx, y+hy, z),
         (x-hx, y, z+rise), (x+hx, y, z+rise)]
    # give the roof a little thickness by extruding later via solidify
    f = [(0, 1, 5, 4), (3, 4, 5, 2), (0, 4, 3), (1, 2, 5)]
    o = mesh(v, f, m, 'roof')
    s = o.modifiers.new('s', 'SOLIDIFY'); s.thickness = 0.05
    return o

def heap(x, y, z, rx, ry, h, m, n=160, seed=1):
    random.seed(seed)
    out = []
    for i in range(n):
        a = random.random() * 2 * math.pi; r = math.sqrt(random.random())
        px, py = x + math.cos(a) * r * rx, y + math.sin(a) * r * ry
        hz = z + h * (1 - r * r) * random.uniform(0.7, 1.0)
        s = random.uniform(0.05, 0.11) * (1.2 - 0.5 * r)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=s, location=(px, py, hz),
            rotation=(random.random()*3, random.random()*3, random.random()*3))
        o = bpy.context.object; o.data.materials.append(m); out.append(o)
    # core mound
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=(x, y, z - h*0.15))
    o = bpy.context.object; o.scale = (rx, ry, h); o.data.materials.append(m)
    bpy.ops.object.shade_smooth()
    return out

def render(path):
    sc = bpy.context.scene
    sc.render.filepath = path
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    bpy.ops.render.render(write_still=True)

def objects_except(names):
    return [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.name not in names]

def render_shadow(path, size=40):
    """Second pass: only the cast shadow, on a shadow-catcher ground plane."""
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            o.visible_camera = False
    bpy.ops.mesh.primitive_plane_add(size=size, location=(0, 0, 0.001))
    p = bpy.context.object; p.is_shadow_catcher = True
    render(path)

def contact_ao(sc):
    sc.world.light_settings.ao_factor = 1.0
    sc.world.light_settings.distance = 0.4

# ---- ships (19 dic 2026, Claude) -------------------------------------------
def plate_mat(name, color, seam, rustc, rust=0.5, rough=0.6, metal=0.25, scale=2.2, deck=False, soot=None):
    """Riveted steel plating: long strakes (a brick texture stretched along the hull, the seams
    sunk by bump), rust streaks running down (noise squeezed in z) and, with soot, a dark film
    that thickens upwards (a funnel's top, a house's roof by the funnel). deck=True lays the
    plates flat (x, y) instead of up the sides (x + y, z)."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    bsdf = N['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = rough
    bsdf.inputs['Metallic'].default_value = metal
    tc = N.new('ShaderNodeTexCoord')
    sep = N.new('ShaderNodeSeparateXYZ'); L.new(tc.outputs['Object'], sep.inputs[0])
    com = N.new('ShaderNodeCombineXYZ')
    if deck:
        L.new(sep.outputs[1], com.inputs[0]); L.new(sep.outputs[0], com.inputs[1])
    else:
        add = N.new('ShaderNodeMath'); add.operation = 'ADD'
        L.new(sep.outputs[0], add.inputs[0]); L.new(sep.outputs[1], add.inputs[1])
        L.new(add.outputs[0], com.inputs[0]); L.new(sep.outputs[2], com.inputs[1])
    b = N.new('ShaderNodeTexBrick')
    b.inputs['Color1'].default_value = (*color, 1)
    b.inputs['Color2'].default_value = (*[c * 0.86 for c in color], 1)
    b.inputs['Mortar'].default_value = (*seam, 1)
    b.inputs['Scale'].default_value = scale
    b.inputs['Mortar Size'].default_value = 0.012
    b.inputs['Brick Width'].default_value = 1.6
    b.inputs['Row Height'].default_value = 0.32
    b.offset = 0.5
    L.new(com.outputs[0], b.inputs['Vector'])
    # rust streaks: noise fine across, long down the plate
    mp = N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (7.0, 7.0, 0.7)
    L.new(tc.outputs['Object'], mp.inputs['Vector'])
    n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = 3.0; n.inputs['Detail'].default_value = 8
    L.new(mp.outputs['Vector'], n.inputs['Vector'])
    r = N.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position = 0.62 - 0.18 * rust
    r.color_ramp.elements[0].color = (0, 0, 0, 1)
    r.color_ramp.elements[1].position = 0.78 - 0.12 * rust
    r.color_ramp.elements[1].color = (1, 1, 1, 1)
    L.new(n.outputs['Fac'], r.inputs['Fac'])
    mix = N.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    L.new(r.outputs['Color'], mix.inputs['Factor'])
    L.new(b.outputs['Color'], mix.inputs['A'])
    mix.inputs['B'].default_value = (*rustc, 1)
    out = mix.outputs['Result']
    if soot:
        z0, z1 = soot
        g = N.new('ShaderNodeMapRange')
        g.inputs['From Min'].default_value = z0; g.inputs['From Max'].default_value = z1
        L.new(sep.outputs[2], g.inputs['Value'])
        n2 = N.new('ShaderNodeTexNoise'); n2.inputs['Scale'].default_value = 9.0
        L.new(tc.outputs['Object'], n2.inputs['Vector'])
        mul = N.new('ShaderNodeMath'); mul.operation = 'MULTIPLY'
        L.new(g.outputs['Result'], mul.inputs[0]); L.new(n2.outputs['Fac'], mul.inputs[1])
        mul2 = N.new('ShaderNodeMath'); mul2.operation = 'MULTIPLY'; mul2.use_clamp = True
        L.new(mul.outputs[0], mul2.inputs[0]); mul2.inputs[1].default_value = 2.2
        mix2 = N.new('ShaderNodeMix'); mix2.data_type = 'RGBA'
        L.new(mul2.outputs[0], mix2.inputs['Factor'])
        L.new(out, mix2.inputs['A'])
        mix2.inputs['B'].default_value = (0.012, 0.011, 0.01, 1)
        out = mix2.outputs['Result']
    L.new(out, bsdf.inputs['Base Color'])
    bm = N.new('ShaderNodeBump'); bm.inputs['Strength'].default_value = 0.25
    L.new(b.outputs['Fac'], bm.inputs['Height'])
    L.new(bm.outputs['Normal'], bsdf.inputs['Normal'])
    return m

def foam_mat(name, alpha, seed=0.0, color=(0.86, 0.9, 0.9)):
    """White water lapping at the hull: flat (emission), broken by noise, alpha at most `alpha`."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    for nd in list(N):
        N.remove(nd)
    out = N.new('ShaderNodeOutputMaterial')
    em = N.new('ShaderNodeEmission'); em.inputs['Color'].default_value = (*color, 1)
    em.inputs['Strength'].default_value = 1.0
    tr = N.new('ShaderNodeBsdfTransparent')
    mx = N.new('ShaderNodeMixShader')
    tc = N.new('ShaderNodeTexCoord')
    mp = N.new('ShaderNodeMapping'); mp.inputs['Location'].default_value = (seed, seed * 0.7, 0)
    L.new(tc.outputs['Object'], mp.inputs['Vector'])
    n = N.new('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = 7.0; n.inputs['Detail'].default_value = 8
    n.inputs['Roughness'].default_value = 0.65
    L.new(mp.outputs['Vector'], n.inputs['Vector'])
    r = N.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position = 0.42; r.color_ramp.elements[0].color = (0, 0, 0, 1)
    r.color_ramp.elements[1].position = 0.56; r.color_ramp.elements[1].color = (alpha, alpha, alpha, 1)
    L.new(n.outputs['Fac'], r.inputs['Fac'])
    L.new(r.outputs['Color'], mx.inputs['Fac'])
    L.new(tr.outputs[0], mx.inputs[1]); L.new(em.outputs[0], mx.inputs[2])
    L.new(mx.outputs[0], out.inputs['Surface'])
    return m

def rod(p1, p2, r, m, verts=8):
    """a round bar from p1 to p2 (a mast's stay, a derrick, a rail)"""
    a, b = Vector(p1), Vector(p2)
    d = b - a
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d.length, vertices=verts, location=(a + b) / 2)
    o = bpy.context.object
    o.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    return _fin(o, m)

def threads():
    """Cycles' CPU threads from $TOC_BLENDER_THREADS (0 or unset: all), to leave a machine some room"""
    n = int(os.environ.get('TOC_BLENDER_THREADS', '0') or 0)
    if n > 0:
        sc = bpy.context.scene
        sc.render.threads_mode = 'FIXED'; sc.render.threads = n
