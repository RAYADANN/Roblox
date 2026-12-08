# Blender preview of built themes (needs build.py output).  python preview.py <out.png> <yaw_deg> theme1 [theme2 ...]
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
import bpy
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
outp, yaw, themes = args[0], float(args[1]), args[2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 12; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = (1100 if len(themes) == 1 else 1800), 900
sc.view_settings.view_transform = 'Standard'
simg = bpy.data.images.load(os.path.join(ROOT, 'data', 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(ROOT, 'data', 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
cache = {}
def mat(col, kind):
    key = (tuple(round(c, 3) for c in col), kind)
    if key in cache: return cache[key]
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    lin = (*[c ** 2.2 for c in col], 1)
    b.inputs['Roughness'].default_value = 0.55
    if kind in ('Glow', 'Eyes') or (kind.startswith('Ring') and False):
        b.inputs['Base Color'].default_value = lin
        b.inputs['Emission Color'].default_value = lin; b.inputs['Emission Strength'].default_value = 4
    else:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    cache[key] = m; return m
sp = 3.9
for i, th in enumerate(themes):
    od = os.path.join(ROOT, 'out', th)
    meta = json.load(open(os.path.join(od, 'parts.json')))
    cols = {p['name']: (p['color'], p['kind']) for p in meta['parts']}
    with bpy.data.libraries.load(os.path.join(od, f'theme_{th}.blend')) as (src, dst):
        dst.objects = src.objects
    for o in dst.objects:
        sc.collection.objects.link(o)
        col, kind = cols[o.name]
        o.data.materials.clear(); o.data.materials.append(mat(col, kind))
        o.location.x += (i - (len(themes) - 1) / 2) * sp
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.5; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(45), 0, math.radians(-35 + (180 if abs(yaw) > 90 else 0)))
bpy.ops.mesh.primitive_plane_add(size=80); pl = bpy.context.active_object; pl.data.materials.append(mat((.35, .75, .35), 'Body'))
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
dist = 13 if len(themes) == 1 else 7 + 5.2 * len(themes)
a = math.radians(yaw); co.location = (dist * math.sin(a), -dist * math.cos(a), 4.2)
co.rotation_euler = (Vector((0, 0, 2.5)) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
