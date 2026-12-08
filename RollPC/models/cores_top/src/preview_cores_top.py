# Cycles lineup of built cores at DISPLAY size.  python preview_cores_top.py <out.png> <yaw> <batch> [names...] [--rows N]
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
import bpy
from mathutils import Vector, Matrix
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
outp, yaw, batch = args[0], float(args[1]), args[2]
names = args[3:]
DATA = os.environ.get('STUD_DATA', os.path.join(ROOT, '..', 'themes', 'data'))
meta = json.load(open(os.path.join(ROOT, 'out', batch, 'parts.json')))
items = meta['items']
order = [i for i in items if not names or items[i]['theme'] in names]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.use_denoising = True
cols = min(len(order), int(os.environ.get("COLS", "6"))); rows = math.ceil(len(order) / cols)
sc.render.resolution_x = 1800; sc.render.resolution_y = int(1800 * (rows * 5.2) / (cols * 5.0) + 120)
sc.view_settings.view_transform = 'Standard'
simg = bpy.data.images.load(os.path.join(DATA, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(DATA, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
cache = {}
def mat(col, kind):
    key = (tuple(round(c, 3) for c in col), kind)
    if key in cache: return cache[key]
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    lin = (*[c ** 2.2 for c in col], 1)
    b.inputs['Roughness'].default_value = 0.55
    if kind in ('Glow', 'Eyes'):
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
pinfo = {p['name']: p for p in meta['parts']}
with bpy.data.libraries.load(os.path.join(ROOT, 'out', batch, f"cores_{batch}_v{meta['version']}.blend")) as (src, dst):
    dst.objects = src.objects
SOCK = Vector((0.0, -0.56 / 1.6, 4.64 / 1.6))   # blender coords of the socket (x, -z, y) in model units
sp = 5.0 / 1.6
for o in dst.objects:
    p = pinfo.get(o.name)
    if not p or p['item'] not in order: continue
    k = order.index(p['item']); r, c = divmod(k, cols)
    fit = items[p['item']]['fit']; ox = items[p['item']].get('offsetX', 0) / 1.6
    sc.collection.objects.link(o)
    o.data.materials.clear(); o.data.materials.append(mat(p['color'], p['kind']))
    off = Vector(((c - (cols - 1) / 2) * sp, 0, 3.0 - r * 5.2 / 1.6))
    o.matrix_world = Matrix.Translation(off) @ Matrix.Scale(1 / fit, 4) @ Matrix.Translation(-SOCK - Vector((ox, 0, 0)))
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.30, 0.34, 0.45, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.2; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(50), 0, math.radians(-30))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = cols * sp + 1.0
co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
a = math.radians(yaw); ctr = Vector((0, 0, 3.0 - (rows - 1) * 5.2 / 1.6 / 2))
co.location = ctr + Vector((30 * math.sin(a), -30 * math.cos(a), 6))
co.rotation_euler = (ctr - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
