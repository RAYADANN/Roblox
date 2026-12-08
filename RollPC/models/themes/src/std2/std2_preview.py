# Cycles preview for std2 groups.
#   python std2_preview.py out.png grid <grp> <yaw> [cols] [Lonly]          items of a group in a grid (centred)
#   python std2_preview.py out.png robots <yaw> id1,id2,..;id1,..;...        mannequins wearing the listed items
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
import bpy
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
outp, mode = args[0], args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.cycles.use_denoising = True
sc.view_settings.view_transform = 'Standard'
simg = bpy.data.images.load(os.path.join(ROOT, 'data', 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(ROOT, 'data', 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
cache = {}
GRPS = ('shoulders', 'reactor', 'wings', 'core')
META = {}
for gname in GRPS:
    pj = os.path.join(ROOT, 'out', f'std2_{gname}', 'parts.json')
    if os.path.exists(pj): META[gname] = json.load(open(pj))
COL = {p['name']: (p['color'], p['kind']) for m in META.values() for p in m['parts']}
MQCOL = {'Body': (0.55, 0.57, 0.60), 'Dark': (0.20, 0.21, 0.23), 'Accent': (0.45, 0.47, 0.50), 'Glow': (0.43, 0.9, 1.0), 'Eyes': (0.43, 0.9, 1.0)}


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


def load(blend):
    with bpy.data.libraries.load(blend) as (src, dst):
        dst.objects = src.objects
    return list(dst.objects)


def place(objs, off, mq=False):
    for o in objs:
        sc.collection.objects.link(o)
        if mq:
            col, kind = MQCOL.get(o['kind'], MQCOL['Body']), o['kind']
        else:
            col, kind = COL[o.name.split('.')[0]]
        o.data.materials.clear(); o.data.materials.append(mat(col, kind))
        o.location += Vector(off)


def bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])


placed = []
if mode == 'grid':
    grp, yaw = args[2], float(args[3]); cols = int(args[4]) if len(args) > 4 else 7
    lonly = len(args) > 5 and args[5] == 'L'
    meta = META[grp]
    order = sorted(meta['items'], key=lambda i: (meta['items'][i]['format'], meta['items'][i]['rank']))
    objs = load(os.path.join(ROOT, 'out', f'std2_{grp}', f'std2_{grp}.blend'))
    byit = {}
    for o in objs:
        if lonly and o['side'] == 'R': continue
        byit.setdefault(o['item'], []).append(o)
    sz = [bounds(byit[i]) for i in order]
    cw = max((b - a).x for a, b in sz) * 1.35; ch = max((b - a).z for a, b in sz) * 1.35
    for n, it in enumerate(order):
        a, b = bounds(byit[it]); c = (a + b) / 2
        r, k = divmod(n, cols)
        off = Vector(((k - (cols - 1) / 2) * cw - c.x, -c.y + r * cw * 1.6, -a.z))
        place(byit[it], off); placed += byit[it]
else:
    yaw = float(args[2]); robots = [r.split(',') for r in args[3].split(';')]
    sp = 4.6
    for k, ids in enumerate(robots):
        off = ((k - (len(robots) - 1) / 2) * sp, 0, 0)
        mq = load(os.path.join(ROOT, 'out', 'mq', 'mq.blend')); place(mq, off, mq=True); placed += mq
        for gname in GRPS:
            gi = [i for i in ids if i in META.get(gname, {}).get('items', {})]
            if not gi: continue
            objs = [o for o in load(os.path.join(ROOT, 'out', f'std2_{gname}', f'std2_{gname}.blend')) if o['item'] in gi]
            junk = [o for o in bpy.data.objects if o.users == 0]
            place(objs, off); placed += objs
bpy.context.view_layer.update()
a, b = bounds(placed); c = (a + b) / 2; ext = b - a
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.5; so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(45), 0, math.radians(-35 + (180 if abs(yaw) > 90 else 0)))
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, a.z - 0.01)); pl = bpy.context.active_object
pl.data.materials.append(mat((.35, .75, .35), 'Body'))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
ay = math.radians(yaw); el = math.radians(22)
d = Vector((math.sin(ay) * math.cos(el), -math.cos(ay) * math.cos(el), math.sin(el)))
co.location = c + d * 60
co.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
bpy.context.view_layer.update()
iv = co.matrix_world.inverted()
pts = [iv @ (o.matrix_world @ Vector(q)) for o in placed for q in o.bound_box]
w_ = max(p.x for p in pts) - min(p.x for p in pts); h_ = max(p.y for p in pts) - min(p.y for p in pts)
cx_ = (max(p.x for p in pts) + min(p.x for p in pts)) / 2; cy_ = (max(p.y for p in pts) + min(p.y for p in pts)) / 2
co.location = co.matrix_world @ Vector((cx_, cy_, 0))
aspect = max(1.0, min(2.4, w_ / max(h_, 0.1)))
sc.render.resolution_x, sc.render.resolution_y = int(1000 * aspect), 1000
cam.ortho_scale = max(w_, h_ * aspect) * 1.08
sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
