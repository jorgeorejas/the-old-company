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

def render_shadow(path):
    """Second pass: only the cast shadow, on a shadow-catcher ground plane."""
    for o in bpy.context.scene.objects:
        if o.type == 'MESH':
            o.visible_camera = False
    bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, 0.001))
    p = bpy.context.object; p.is_shadow_catcher = True
    render(path)

def contact_ao(sc):
    sc.world.light_settings.ao_factor = 1.0
    sc.world.light_settings.distance = 0.4
