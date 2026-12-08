# python render.py <variant A|B|C> <shot hero|spawn|test> <out.png> [samples] [res]
# Dark moody render: purple neon emission + point lights + thin volumetric haze, bloom added in post (PIL).
import sys, os, math, json, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'lib'))
import bpy
from mathutils import Vector
import common as C
from lib6 import SC

var, shot, outp = sys.argv[1], sys.argv[2], sys.argv[3]
samples = int(sys.argv[4]) if len(sys.argv) > 4 else 48
res = sys.argv[5] if len(sys.argv) > 5 else '1280x800'
mod = importlib.import_module('variant_' + var.lower())
parts = mod.build()
obs, tot = C.realize(parts)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = True
sc.cycles.max_bounces = 4; sc.cycles.volume_bounces = 0
sc.render.resolution_x, sc.render.resolution_y = map(int, res.split('x'))
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Punchy'
L = os.path.join(HERE, 'lib')
simg = bpy.data.images.load(os.path.join(L, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(L, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
cache = {}


def lin(col):
    return (*[c ** 2.2 for c in col], 1)


def mat(name, col, neon=False, emit=10.0, metal=0.35, rough=0.42):
    key = (name, tuple(col), neon, emit)
    if key in cache: return cache[key]
    m = bpy.data.materials.new('M_' + name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = rough
    if neon:
        b.inputs['Base Color'].default_value = lin(col)
        b.inputs['Emission Color'].default_value = lin(col); b.inputs['Emission Strength'].default_value = emit
    else:
        b.inputs['Metallic'].default_value = metal
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin(col)
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    cache[key] = m; return m


EMIT = {C.GL: 12.0, C.EY: 18.0, C.RG: 9.0, C.SH: 12.0, 'Heart': 26.0}
for o in obs:
    k = o['kind']
    o.data.materials.clear()
    o.data.materials.append(mat(k, C.COLORS[k], k in C.NEON, EMIT.get(k, 8.0), metal=0.15 if k in (C.RK, C.RD) else 0.4))

# ---- ground (dark basalt studs)
bpy.ops.mesh.primitive_plane_add(size=2400 * SC); pl = bpy.context.active_object
me = pl.data; uv = me.uv_layers.active
for l in me.loops:
    v = me.vertices[l.vertex_index].co
    uv.data[l.index].uv = (v.x / SC, v.y / SC)
pl.data.materials.append(mat('Ground', (0.10, 0.095, 0.115), metal=0.0, rough=0.7))

# ---- 5-stud Roblox-sized reference figure
fig = getattr(mod, 'FIGURE', (5.0, 0.0, 31.0))


def box(x0, x1, y0, y1, z0, z1, col):
    bpy.ops.mesh.primitive_cube_add(size=1)
    c = bpy.context.active_object
    c.location = (((x0 + x1) / 2) * SC, -((z0 + z1) / 2) * SC, ((y0 + y1) / 2) * SC)
    c.scale = ((x1 - x0) * SC, (z1 - z0) * SC, (y1 - y0) * SC)
    c.data.materials.append(mat('fig%.2f' % col[0], col, metal=0.0, rough=0.5))


fx_, fy, fz = fig
skin, shirt, pants = (0.96, 0.80, 0.25), (0.15, 0.45, 0.95), (0.25, 0.75, 0.30)
box(fx_ - 1.0, fx_, fy, fy + 2.0, fz - 0.5, fz + 0.5, pants)
box(fx_, fx_ + 1.0, fy, fy + 2.0, fz - 0.5, fz + 0.5, pants)
box(fx_ - 1.0, fx_ + 1.0, fy + 2.0, fy + 4.0, fz - 0.5, fz + 0.5, shirt)
box(fx_ - 2.0, fx_ - 1.0, fy + 2.0, fy + 4.0, fz - 0.5, fz + 0.5, skin)
box(fx_ + 1.0, fx_ + 2.0, fy + 2.0, fy + 4.0, fz - 0.5, fz + 0.5, skin)
box(fx_ - 0.6, fx_ + 0.6, fy + 4.0, fy + 5.0, fz - 0.6, fz + 0.6, skin)

# ---- world + lights
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes['Background']
bg.inputs[0].default_value = (0.012, 0.007, 0.03, 1); bg.inputs[1].default_value = 1.0
if os.environ.get('DEBUG'): bg.inputs[0].default_value = (0.6, 0.6, 0.65, 1); bg.inputs[1].default_value = 1.2


def sun(energy, col, rx, rz, ang=0.15):
    Ls = bpy.data.lights.new('sun', 'SUN'); Ls.energy = energy; Ls.color = col; Ls.angle = ang
    so = bpy.data.objects.new('sun', Ls); sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(rx), 0, math.radians(rz))


sun(3.2, (0.62, 0.42, 1.0), 35, 150)     # cold violet rim from behind
sun(0.45, (0.62, 0.62, 0.80), 50, -35)   # faint front fill so the armour reads


def plight(p, col, power, radius=1.0):
    Lp = bpy.data.lights.new('pt', 'POINT'); Lp.energy = power; Lp.color = col; Lp.shadow_soft_size = radius
    o = bpy.data.objects.new('pt', Lp); sc.collection.objects.link(o)
    o.location = (p[0] * SC, -p[2] * SC, p[1] * SC)


for l in C.LIGHTS:
    plight(l['pos'], l['color'], 900 * l['brightness'] * (l['range'] / 20.0) ** 2, 1.5)

# ---- thin purple haze
bpy.ops.mesh.primitive_cube_add(size=1)
vb = bpy.context.active_object; vb.scale = (260 * SC, 260 * SC, 140 * SC); vb.location = (0, 0, 70 * SC)
vm = bpy.data.materials.new('haze'); vm.use_nodes = True; nt = vm.node_tree
nt.nodes.remove(nt.nodes['Principled BSDF'])
pv = nt.nodes.new('ShaderNodeVolumePrincipled')
pv.inputs['Density'].default_value = float(os.environ.get('HAZE', getattr(mod, 'HAZE', 0.0009)))
pv.inputs['Color'].default_value = (0.75, 0.65, 1.0, 1)
nt.links.new(pv.outputs[0], nt.nodes['Material Output'].inputs['Volume'])
vb.data.materials.append(vm)
sc.cycles.volume_step_rate = 4.0

# ---- camera
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
shots = getattr(mod, 'SHOTS', {})
default = {'hero': ((95, 40, 120), (0, 42, 0), 32), 'spawn': ((9, 7, 46), (0, 40, 0), None),
           'test': ((0, 45, 150), (0, 42, 0), 35), 'side': ((150, 40, 0), (0, 42, 0), 35), 'top': ((60, 160, 60), (0, 20, 0), 30), 'back': ((-90, 40, -110), (0, 42, 0), 32)}
cpos, look, lens = shots.get(shot, default[shot])
if lens: cam.lens = lens
else:
    cam.sensor_fit = 'VERTICAL'; cam.angle_y = math.radians(70)   # Roblox default FieldOfView
co.location = (cpos[0] * SC, -cpos[2] * SC, cpos[1] * SC)
co.rotation_euler = (Vector((look[0] * SC, -look[2] * SC, look[1] * SC)) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp
bpy.ops.render.render(write_still=True)

# ---- bloom (post)
from PIL import Image, ImageFilter
import numpy as np
im = Image.open(outp).convert('RGB')
a = np.asarray(im).astype(np.float32) / 255.0
lum = a.max(axis=2, keepdims=True)
br = np.clip((lum - 0.55) / 0.45, 0, 1) * a
bi = Image.fromarray((br * 255).astype(np.uint8))
W = im.size[0]
b1 = np.asarray(bi.filter(ImageFilter.GaussianBlur(W / 200))).astype(np.float32) / 255.0
b2 = np.asarray(bi.filter(ImageFilter.GaussianBlur(W / 55))).astype(np.float32) / 255.0
b3 = np.asarray(bi.filter(ImageFilter.GaussianBlur(W / 18))).astype(np.float32) / 255.0
o = 1 - (1 - a) * (1 - np.clip(b1 * 0.6 + b2 * 0.7 + b3 * 0.6, 0, 1))
Image.fromarray((np.clip(o, 0, 1) * 255).astype(np.uint8)).save(outp)
print('RENDERED', outp, 'tris', tot)
