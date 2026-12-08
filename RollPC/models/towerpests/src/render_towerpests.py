# blender -b --factory-startup -P render_towerpests.py -- <out.png> enemies|bosses
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
from mathutils import Vector, Matrix, Euler
a = sys.argv[sys.argv.index('--') + 1:]
outp, mode = a[0], a[1]
SC = 1 / 1.6
OUT = os.path.normpath(os.path.join(HERE, '..', 'out'))
DATA = os.path.normpath(os.path.join(HERE, '..', '..', 'themes', 'data'))
doc = json.load(open(os.path.join(OUT, 'towerpests_parts.json')))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE'
try: sc.eevee.taa_render_samples = 32
except Exception: pass
sc.view_settings.view_transform = 'AgX'
simg = bpy.data.images.load(os.path.join(DATA, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(DATA, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
NEON = ('Glow', 'Eyes', 'Glow2')
def hexrgb(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def lin(c): return (*[x ** 2.2 for x in c], 1)
cache = {}
def mat(col, glow=False):
    key = (col, glow)
    if key in cache: return cache[key]
    c = hexrgb(col) if isinstance(col, str) else col
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.55
    if glow:
        b.inputs['Base Color'].default_value = lin(c)
        b.inputs['Emission Color'].default_value = lin(c); b.inputs['Emission Strength'].default_value = 3
    else:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin(c)
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    cache[key] = m; return m
def tmat(col, strength=2.0):
    m = bpy.data.materials.new('t'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = lin(col); b.inputs['Emission Color'].default_value = lin(col); b.inputs['Emission Strength'].default_value = strength
    return m

with bpy.data.libraries.load(os.path.join(OUT, 'towerpests.blend')) as (src, dst):
    dst.objects = src.objects
objs = {o.name: o for o in dst.objects}

EL = math.radians(16); YAW = math.radians(32)
camrot = Euler((math.pi / 2 - EL, 0, 0), 'XYZ')
R = camrot.to_matrix()
fwd = R @ Vector((0, 0, -1))
right, up = R @ Vector((1, 0, 0)), R @ Vector((0, 1, 0))
if mode == 'enemies':
    fams = ['botnet', 'cryptojacker', 'ransomware', 'memoryleak', 'surge', 'meltdown', 'rootkit']
    cells = []
    for c, f in enumerate(fams):
        for md in doc['models']:
            if md['family'] == f: cells.append((c, md['variant'] - 1, md))
    for md in doc['models']:
        if md['kind'] == 'hidden': cells.append((7, 0, md))
    NC, NR, CELL, PX = 8, 4, 10.0, 330
    heads = [(c, doc['families'][f]['name']) for c, f in enumerate(fams)] + [(7, 'Hidden ?')]
else:
    cells = [(i % 4, i // 4, md) for i, md in enumerate([m for m in doc['models'] if m['kind'] == 'boss'])]
    NC, NR, CELL, PX = 4, 2, 10.0, 620
    heads = []
HEAD = (0.45 if heads else 0.12) * CELL
sc.render.resolution_x = int(NC * PX); sc.render.resolution_y = int(NR * PX + (HEAD / CELL) * PX)
W_, H_ = NC * CELL, NR * CELL + HEAD
for (c, r, md) in cells:
    lo, hi = Vector(md['bbox']['min']), Vector(md['bbox']['max'])
    dim = max(hi.x - lo.x, hi.y - lo.y, hi.z - lo.z)
    k = CELL * (0.74 if mode == 'enemies' else 0.66) / dim
    off = md['offset']
    cen = Vector((-(lo.x + hi.x) / 2, (lo.y + hi.y) / 2, -(lo.z + hi.z) / 2))  # authoring-space centre (game)
    world_off = Vector((off[0] + cen.x, off[1] + cen.y, off[2] + cen.z))
    T_center = Matrix.Translation(-Vector((world_off.x * SC, -world_off.z * SC, world_off.y * SC)))
    S = Matrix.Scale(k, 4)
    Ry = Matrix.Rotation(YAW, 4, 'Z')
    Rx = Matrix.Rotation(-EL * 0.0, 4, 'X')
    px = -W_ / 2 + (c + 0.5) * CELL; py = H_ / 2 - HEAD - (r + 0.5) * CELL + CELL * 0.06
    P = Matrix.Translation(right * px * SC + up * py * SC)
    M = P @ Ry @ S @ T_center
    for mm in md['meshes']:
        o = objs[mm['mesh']]
        sc.collection.objects.link(o)
        o.data.materials.clear()
        o.data.materials.append(mat(md['colours'][mm['kind']], mm['kind'] in NEON))
        o.data.transform(M)
    lab = md['name'] if md['kind'] != 'boss' else (md['name'] + '\n' + (md['towerName'] or ''))
    if md['kind'] == 'enemy' and len(md['names']) > 1: lab = ' / '.join(md['names'])
    cu = bpy.data.curves.new('lab', 'FONT'); cu.body = lab; cu.align_x = 'CENTER'; cu.size = CELL * (0.075 if mode == 'enemies' else 0.06) * SC
    to = bpy.data.objects.new('lab', cu); sc.collection.objects.link(to)
    to.rotation_euler = camrot
    to.location = right * px * SC + up * (py - CELL * (0.47 if mode == 'enemies' else 0.44)) * SC + fwd * -30
    to.data.materials.append(tmat((0.95, 0.95, 0.95), 1.5))
for (c, txt) in heads:
    px = -W_ / 2 + (c + 0.5) * CELL; py = H_ / 2 - HEAD * 0.55
    cu = bpy.data.curves.new('h', 'FONT'); cu.body = txt; cu.align_x = 'CENTER'; cu.size = CELL * 0.11 * SC
    to = bpy.data.objects.new('h', cu); sc.collection.objects.link(to)
    to.rotation_euler = camrot; to.location = right * px * SC + up * py * SC + fwd * -30
    to.data.materials.append(tmat((1.0, 0.85, 0.35), 2.0))
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = lin((0.16, 0.2, 0.27)); bg.inputs[1].default_value = 1.0
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.2; L.color = (1, 0.94, 0.85); so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(55), 0, math.radians(-30))
L2 = bpy.data.lights.new('rim', 'SUN'); L2.energy = 1.4; L2.color = (0.6, 0.75, 1.0); s2 = bpy.data.objects.new('rim', L2); sc.collection.objects.link(s2)
s2.rotation_euler = (math.radians(-120), 0, math.radians(20))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = W_ * SC
co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
co.rotation_euler = camrot
fwd = R @ Vector((0, 0, -1))
co.location = -fwd * 200
cam.clip_end = 1000
sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
print('RENDERED', outp)
