# blender -b --factory-startup -P render_gear.py -- <tag>  -> RollPC/renders/gardengear/gardengear_sheet_<tag>.png
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
import bpy
from mathutils import Vector, Matrix
tag = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'v1'
OUT = os.path.normpath(os.path.join(HERE, '..', 'out'))
REN = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'renders', 'gardengear')); os.makedirs(REN, exist_ok=True)
GEAR = os.path.normpath(os.path.join(HERE, '..', '..', 'gear', 'src'))
meta = json.load(open(os.path.join(OUT, 'gardengear_parts.json')))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
with bpy.data.libraries.load(os.path.join(OUT, 'gardengear.blend')) as (src, dst):
    dst.objects = src.objects
for o in dst.objects: sc.collection.objects.link(o)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 40; sc.cycles.use_denoising = True
sc.view_settings.view_transform = 'Standard'
simg = bpy.data.images.load(os.path.join(GEAR, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(GEAR, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
def lin(c): return tuple(x ** 2.2 for x in c)
def stud_mat(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.55
    ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = 'Col'; base = ca.outputs['Color']
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    nt.links.new(base, mix.inputs[6]); nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
    nt.links.new(mix.outputs[2], b.inputs['Base Color'])
    tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
    nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
    nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    return m
def emis(hexc, s=4.0):
    c = tuple(int(hexc[i:i + 2], 16) / 255 for i in (1, 3, 5))
    m = bpy.data.materials.new('n' + hexc); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*lin(c), 1)
    b.inputs['Emission Color'].default_value = (*lin(c), 1); b.inputs['Emission Strength'].default_value = s
    return m
VC = stud_mat('vc')
recs = {r['obj']: r for r in meta['meshes']}
byobj = {}
for o in list(sc.objects):
    r = recs.get(o.name)
    if not r: continue
    o.data.materials.clear()
    o.data.materials.append(emis(r['couleur']) if r['neon'] else VC)
    byobj.setdefault(r['objet'], []).append(o)
bpy.context.view_layer.update()
RAR = {'common': '#B8B8B8', 'uncommon': '#4BE37A', 'rare': '#3AA8FF', 'epic': '#B05CFF', 'legendary': '#FFB21C',
       'mythic': '#FF3C5A', 'secret': '#FF5CF0'}
BACK = {'katanaExe', 'singularityWings', 'cableCape'}
COLS, CELL = 5, 4.0
order = list(meta['objets'].keys())
rows = (len(order) + COLS - 1) // COLS
def text(body, loc, size, hexc, s=1.2):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = body; cu.align_x = 'CENTER'; cu.size = size
    t = bpy.data.objects.new('t', cu); sc.collection.objects.link(t)
    t.location = loc; t.rotation_euler = (math.radians(90), 0, 0); cu.materials.append(emis(hexc, s))
for i, ob in enumerate(order):
    objs = byobj[ob]; m = meta['objets'][ob]
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    c = (mn + mx) / 2; size = max((mx - mn).x, (mx - mn).y, (mx - mn).z)
    k = 3.0 / size
    cx = (i % COLS - (COLS - 1) / 2) * CELL; cz = -(i // COLS - (rows - 1) / 2) * (CELL + 0.2) + 0.3
    yaw = math.radians((180 if ob in BACK else 0) + 28)
    M = Matrix.Translation((cx, 0, cz)) @ Matrix.Rotation(yaw, 4, 'Z') @ Matrix.Rotation(math.radians(18), 4, 'X') \
        @ Matrix.Scale(k, 4) @ Matrix.Translation(-c)
    for o in objs: o.matrix_world = M @ o.matrix_world
    text(m['label'], (cx, -3, cz - 1.82), 0.27, RAR[m['rarity']], 2.0)
    text(m['set'] + ' set  ·  ' + m['rarity'] + '  ·  ' + ob, (cx, -3, cz - 2.14), 0.17, '#C8CCD8', 1.0)
text('Roll A Plant! - gardener gear (19), same slots/ids as the robot gear', (0, -3, rows / 2 * (CELL + 0.2) + 0.55), 0.34, '#FFFFFF', 1.5)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (0.035, 0.04, 0.055, 1); bg.inputs[1].default_value = 1.0
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.6
L2 = bpy.data.lights.new('fill', 'SUN'); L2.energy = 1.6
so2 = bpy.data.objects.new('fill', L2); sc.collection.objects.link(so2); so2.rotation_euler = (math.radians(75), 0, math.radians(160))
so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(55), math.radians(12), math.radians(-30))
cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'
co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
W = COLS * CELL + 0.6; Hh = rows * (CELL + 0.2) + 1.4
cam.ortho_scale = max(W, Hh)
co.location = (0, -30, 0.1); co.rotation_euler = (math.radians(90), 0, 0)
sc.render.resolution_x = 2000; sc.render.resolution_y = int(2000 * Hh / W)
sc.render.filepath = os.path.join(REN, 'gardengear_sheet_%s.png' % tag)
bpy.ops.render.render(write_still=True)
print('SHEET', sc.render.filepath)
