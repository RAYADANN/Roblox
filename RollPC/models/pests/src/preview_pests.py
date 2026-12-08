# blender -b --factory-startup -P preview_pests.py -- out.png boss|minion yaw
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
sys.path.insert(1, os.path.normpath(os.path.join(HERE, '..', '..', 'themes', 'src')))
import bpy
from mathutils import Vector, Matrix
import pests
a = sys.argv[sys.argv.index('--') + 1:]
outp, mode, yaw = a[0], a[1], float(a[2])
SC = 1 / 1.6
OUT = os.path.join(HERE, '..', 'out')
DATA = os.path.normpath(os.path.join(HERE, '..', '..', 'themes', 'data'))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE'
try:
    sc.eevee.taa_render_samples = 32
except Exception: pass
sc.render.resolution_x, sc.render.resolution_y = (2800, 1000)
sc.view_settings.view_transform = 'AgX'
simg = bpy.data.images.load(os.path.join(DATA, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(DATA, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
pal = bpy.data.images.load(os.path.join(OUT, 'pest_palette.png')); pal.colorspace_settings.name = 'sRGB'
emi = bpy.data.images.load(os.path.join(OUT, 'pest_emissive.png')); emi.colorspace_settings.name = 'Non-Color'
def lin(c): return (*[x ** 2.2 for x in c], 1)
def light(c, t): return tuple(x + (1 - x) * t for x in c)
cache = {}
def mat(col, glow=False):
    key = (tuple(round(c, 3) for c in col), glow)
    if key in cache: return cache[key]
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.55
    if glow:
        b.inputs['Base Color'].default_value = lin(col)
        b.inputs['Emission Color'].default_value = lin(col); b.inputs['Emission Strength'].default_value = 4
    else:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin(col)
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    cache[key] = m; return m
def palmat(col):
    m = bpy.data.materials.new('p'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = pal; t.interpolation = 'Closest'
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin(col)
    nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
    nt.links.new(mix.outputs[2], b.inputs['Base Color'])
    e = nt.nodes.new('ShaderNodeTexImage'); e.image = emi; e.interpolation = 'Closest'
    nt.links.new(mix.outputs[2], b.inputs['Emission Color'])
    mul = nt.nodes.new('ShaderNodeMath'); mul.operation = 'MULTIPLY'; mul.inputs[1].default_value = 4
    nt.links.new(e.outputs['Color'], mul.inputs[0]); nt.links.new(mul.outputs[0], b.inputs['Emission Strength'])
    b.inputs['Roughness'].default_value = 0.55
    return m
meta = json.load(open(os.path.join(OUT, 'parts.json')))
kinds = {p['name']: p for p in meta['parts']}
with bpy.data.libraries.load(os.path.join(OUT, 'pests.blend')) as (src, dst):
    dst.objects = src.objects
n = len(pests.ORDER)
for o in dst.objects:
    p = kinds.get(o.name)
    if not p or p['model'] != mode: continue
    fam = p['fam']; col = pests.hexrgb(pests.FAM[fam]); k = p['kind']
    sc.collection.objects.link(o)
    o.data.materials.clear()
    if k == 'Palette':
        o.data.materials.append(palmat(col))
    else:
        b2, b3, ey = (pests.hexrgb(h) for h in pests.PAL[fam])
        c = {'Body': col, 'Glow': light(col, 0.15), 'Body2': b2, 'Body3': b3, 'Dark': pests.DARK, 'Eyes': ey, 'Glow2': (1, 1, 1)}[k]
        o.data.materials.append(mat(c, k in ('Glow', 'Eyes', 'Glow2')))
    i = pests.ORDER.index(fam)
    cen = Vector((i * meta['boss_sp'] * SC, (-meta['min_z'] * SC if mode == 'minion' else 0), 0))
    o.data.transform(Matrix.Translation(-cen))
    sp = 33.0 if mode == 'boss' else 7.0
    o.location = Vector(((i - (n - 1) / 2) * sp * SC, 0, 0))
    o.rotation_euler.z = math.radians(yaw)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.42, 0.55, 0.78, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.0; L.color = (1, 0.93, 0.82); so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(50), 0, math.radians(-25))
gz = (-17 if mode == 'boss' else -2.6) * SC
bpy.ops.mesh.primitive_plane_add(size=600, location=(0, 0, gz)); pl = bpy.context.active_object; pl.data.materials.append(mat((.30, .46, .30)))
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
span = n * (33.0 if mode == 'boss' else 7.0)
dist = span * 1.42 * SC
co.location = (0, -dist, (4 if mode == 'boss' else 1.2) * SC + dist * 0.12)
co.rotation_euler = (Vector((0, 0, 0)) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
print('RENDERED', outp)
