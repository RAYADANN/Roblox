# Lineup render of generic parts on full robots:  python preview_std.py out.png <yaw> <slot> [solo]
# Each robot = the slot's item + Common std filler for the other 3 built slots (gpu/mb/cpu/ram common).
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
import bpy
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
outp, yaw, slot = args[0], float(args[1]), args[2]
solo = len(args) > 3 and args[3] == 'solo'
FILL = {'legs': 'gpu_common', 'torso': 'motherboard_common', 'head': 'cpu_common', 'arms': 'ram_common'}
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.cycles.use_denoising = True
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

def load(sl):
    od = os.path.join(ROOT, 'out', 'std_' + sl)
    meta = json.load(open(os.path.join(od, 'parts.json')))
    with bpy.data.libraries.load(os.path.join(od, f'theme_std_{sl}.blend')) as (src, dst):
        dst.objects = src.objects
    return meta, {o.name: o for o in dst.objects}

metas = {sl: load(sl) for sl in ('legs', 'torso', 'head', 'arms')}
meta, objs = metas[slot]
ids = list(meta['items'].keys())
sp = 4.0; NC = 7
rows = (len(ids) + NC - 1) // NC
for i, it in enumerate(ids):
    r, cidx = divmod(i, NC)
    x = (cidx - (NC - 1) / 2) * sp
    yoff = (rows - 1 - r) * 17.0
    x -= yoff * math.tan(math.radians(yaw))
    picks = [(slot, it)] + ([] if solo else [(s, FILL[s]) for s in FILL if s != slot])
    for sl, iid in picks:
        m, ob = metas[sl]
        for p in m['parts']:
            if p['item'] != iid: continue
            o = ob[p['name']].copy(); o.data = ob[p['name']].data
            sc.collection.objects.link(o)
            o.data.materials.clear() if o.data.users == 1 else None
            o.material_slots[0].link = 'OBJECT'; o.material_slots[0].material = mat(p['color'], p['kind'])
            o.location.x += x; o.location.y += yoff
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.5; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(45), 0, math.radians(-35 + (180 if abs(yaw) > 90 else 0)))
bpy.ops.mesh.primitive_plane_add(size=200); pl = bpy.context.active_object; pl.data.materials.append(mat((.35, .75, .35), 'Body'))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
n = len(ids)
cam.ortho_scale = NC * sp + 1.5
sc.render.resolution_x = 2400; sc.render.resolution_y = 1500
a = math.radians(yaw); T = Vector((-1.6, 8.5 if rows > 1 else 0, 2.2)); co.location = T + Vector((60 * math.sin(a), -60 * math.cos(a), 60 * 0.36))
co.rotation_euler = (T - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
