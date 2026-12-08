# Renders. python render.py sheet <outdir> <png>      contact sheet of all gears
#          python render.py worn <outdir> <png> <yaw> objet1 objet2 ...   blocky R6 avatar wearing gears
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
from mathutils import Vector, Matrix

mode, out, png = sys.argv[1], sys.argv[2], sys.argv[3]
meta = json.load(open(os.path.join(out, 'gear_parts.json')))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
with bpy.data.libraries.load(os.path.join(out, 'gear.blend')) as (src, dst):
    dst.objects = src.objects
for o in dst.objects: sc.collection.objects.link(o)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True
sc.view_settings.view_transform = 'Standard'
simg = bpy.data.images.load(os.path.join(HERE, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(HERE, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'


def lin(c): return tuple(x ** 2.2 for x in c)


def stud_mat(name, solid=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.5
    if solid is None:
        ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = 'Col'; base = ca.outputs['Color']
    else:
        rgb = nt.nodes.new('ShaderNodeRGB'); rgb.outputs[0].default_value = (*lin(solid), 1); base = rgb.outputs[0]
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    nt.links.new(base, mix.inputs[6]); nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
    mul = nt.nodes.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1
    nt.links.new(mix.outputs[2], mul.inputs[6]); nt.links.new(base, mul.inputs[7])
    nt.links.new(mul.outputs[2] if False else mix.outputs[2], b.inputs['Base Color'])
    tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
    nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
    nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    return m


def neon_mat(hexc):
    c = tuple(int(hexc[i:i + 2], 16) / 255 for i in (1, 3, 5))
    m = bpy.data.materials.new('n' + hexc); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*lin(c), 1)
    b.inputs['Emission Color'].default_value = (*lin(c), 1); b.inputs['Emission Strength'].default_value = 5
    return m


VC = stud_mat('vc')
recs = {r['obj']: r for r in meta['meshes']}
for o in list(sc.objects):
    r = recs.get(o.name)
    if not r: continue
    o.data.materials.clear()
    o.data.materials.append(neon_mat(r['couleur']) if r['neon'] else VC)
    if r['nom'].startswith('vapeur'):
        o.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Alpha'].default_value = 0.6

bpy.context.view_layer.update()
BACK = {'katanaExe', 'singularityWings', 'cableCape'}
byobj = {}
for o in sc.objects:
    if o.name in recs: byobj.setdefault(recs[o.name]['objet'], []).append(o)


def gear_bbox(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def world_light(strength=0.9, col=(0.62, 0.72, 0.95)):
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (*col, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = strength
    L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.2; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(50), math.radians(10), math.radians(-30))


def text(body, loc, size, col):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = body; cu.align_x = 'CENTER'; cu.size = size
    t = bpy.data.objects.new('t', cu); sc.collection.objects.link(t)
    t.location = loc; t.rotation_euler = (math.radians(90), 0, 0)
    m = bpy.data.materials.new('tm'); m.use_nodes = True; bb = m.node_tree.nodes['Principled BSDF']
    bb.inputs['Base Color'].default_value = (*col, 1); bb.inputs['Emission Color'].default_value = (*col, 1)
    bb.inputs['Emission Strength'].default_value = 1.0
    cu.materials.append(m)


RAR = {'common': '#B8B8B8', 'uncommon': '#4BE37A', 'rare': '#3AA8FF', 'epic': '#B05CFF', 'legendary': '#FFB21C',
       'mythic': '#FF3C5A', 'secret': '#FF5CF0'}

if mode == 'tiles':
    world_light(0.9, (0.55, 0.62, 0.80))
    cam = bpy.data.cameras.new('c'); cam.lens = 70
    co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
    sc.render.resolution_x = sc.render.resolution_y = 480
    sc.render.film_transparent = True
    allobjs = {k: list(v) for k, v in byobj.items()}
    only = sys.argv[4:]
    for ob, objs in allobjs.items():
        if only and ob not in only: continue
        for k2, v2 in allobjs.items():
            for o in v2: o.hide_render = (k2 != ob)
        mn, mx = gear_bbox(objs); c = (mn + mx) / 2
        print('TILE', ob, mn, mx, [o.name for o in objs])
        r = (mx - mn).length / 2
        yaw = math.radians(200 if ob in BACK else 25); el = math.radians(22)
        d = r / math.tan(math.radians(14)) * 1.05
        co.location = c + Vector((math.sin(yaw) * math.cos(el), -math.cos(yaw) * math.cos(el), math.sin(el))) * d
        co.rotation_euler = (c - co.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(png, ob + '.png')
        bpy.ops.render.render(write_still=True)
    sys.exit(0)
else:
    yaw = float(sys.argv[4]); wear = sys.argv[5:]
    for ob, objs in byobj.items():
        if ob not in wear:
            for o in objs: bpy.data.objects.remove(o)
    # blocky R6 avatar (gabarit frame -> blender (x, -z, y)); classic noob-ish robot pilot colours
    def box(name, c, s, col):
        bpy.ops.mesh.primitive_cube_add(size=1, location=(c[0], -c[2], c[1]))
        o = bpy.context.active_object; o.name = name; o.scale = (s[0], s[2], s[1])
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.uv.cube_project(cube_size=0.5); bpy.ops.object.mode_set(mode='OBJECT')
        o.data.materials.append(stud_mat(name, col)); return o
    skin = (0.96, 0.80, 0.25)
    box('head', (0, 4.625, 0), (1.15, 1.2, 1.15), skin)
    box('torso', (0, 3, 0), (2, 2, 1), (0.13, 0.42, 0.75))
    box('armL', (1.5, 3, 0), (1, 2, 1), skin); box('armR', (-1.5, 3, 0), (1, 2, 1), skin)
    box('legL', (0.5, 1, 0), (1, 2, 1), (0.25, 0.55, 0.22)); box('legR', (-0.5, 1, 0), (1, 2, 1), (0.25, 0.55, 0.22))
    # simple face: eyes
    for x in (-0.22, 0.22):
        box('eye', (x, 4.72, 0.58), (0.12, 0.2, 0.04), (0.05, 0.05, 0.05))
    box('mouth', (0, 4.38, 0.58), (0.36, 0.06, 0.04), (0.05, 0.05, 0.05))
    world_light(0.8)
    bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, -0.26))
    pl = bpy.context.active_object; pl.data.materials.append(stud_mat('gr', (0.22, 0.5, 0.25)))
    for l in pl.data.uv_layers[0].data: l.uv = (l.uv[0] * 80, l.uv[1] * 80)
    cam = bpy.data.cameras.new('c'); cam.lens = 60
    co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
    a = math.radians(yaw); d = 15
    co.location = (d * math.sin(a), -d * math.cos(a), 4.4)
    co.rotation_euler = (Vector((0, 0, 2.9)) - co.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x, sc.render.resolution_y = 1100, 1200
sc.render.filepath = png
bpy.ops.render.render(write_still=True)
