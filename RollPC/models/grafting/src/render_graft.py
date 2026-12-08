# blender -b --factory-startup -P render_graft.py -- <tag>  -> RollPC/renders/grafting/grafting_sheet_<tag>.png
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__))
import bpy
import numpy as np
from mathutils import Vector
tag = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'v1'
OUT = os.path.normpath(os.path.join(HERE, '..', 'out'))
REN = os.path.normpath(os.path.join(HERE, '..', '..', '..', 'renders', 'grafting')); os.makedirs(REN, exist_ok=True)
GEAR = os.path.normpath(os.path.join(HERE, '..', '..', 'gear', 'src'))
meta = json.load(open(os.path.join(OUT, 'grafting_parts.json')))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
with bpy.data.libraries.load(os.path.join(OUT, 'grafting.blend')) as (src, dst):
    dst.objects = src.objects
for o in dst.objects: sc.collection.objects.link(o)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.use_denoising = True
try:
    sc.cycles.device = 'GPU'
except Exception: pass
sc.view_settings.view_transform = 'Standard'
simg = bpy.data.images.load(os.path.join(GEAR, 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(GEAR, 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
def lin(c): return tuple(x ** 2.2 for x in c)
def stud_mat(name, solid=None, uvscale=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.55
    if solid is None:
        ca = nt.nodes.new('ShaderNodeVertexColor'); ca.layer_name = 'Col'; base = ca.outputs['Color']
    else:
        rgb = nt.nodes.new('ShaderNodeRGB'); rgb.outputs[0].default_value = (*lin(solid), 1); base = rgb.outputs[0]
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    nt.links.new(base, mix.inputs[6]); nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
    nt.links.new(mix.outputs[2], b.inputs['Base Color'])
    tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
    nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
    nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    return m
def neon_mat(hexc, k=1.0):
    c = tuple(int(hexc[i:i + 2], 16) / 255 * k for i in (1, 3, 5))
    m = bpy.data.materials.new('n' + hexc); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*lin(c), 1)
    b.inputs['Emission Color'].default_value = (*lin(c), 1); b.inputs['Emission Strength'].default_value = 4
    return m
VC = stud_mat('vc'); NE = neon_mat('#3BE8FF')
recs = {r['obj']: r for r in meta['meshes']}
for o in list(sc.objects):
    r = recs.get(o.name)
    if not r: continue
    o.data.materials.clear(); o.data.materials.append(NE if r['neon'] else VC)
def obj(nom): return bpy.data.objects['fuseMachine__' + nom]
FACES = ['neutre', 'cligne', 'miam', 'regard', 'effort', 'ravi', 'fache', 'sablier']
for f in FACES[1:]: obj('visage_' + f).hide_render = True
# world + sun
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (0.55, 0.72, 0.95, 1); bg.inputs[1].default_value = 0.9
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.0; L.angle = math.radians(8)
so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(52), math.radians(8), math.radians(-28))
bpy.ops.mesh.primitive_plane_add(size=120, location=(0, 0, -0.01))
pl = bpy.context.active_object; pl.data.materials.append(stud_mat('gr', (0.34, 0.62, 0.28)))
for l in pl.data.uv_layers[0].data: l.uv = (l.uv[0] * 120, l.uv[1] * 120)
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
def G2B(p): return Vector((p[0], -p[2], p[1]))
def look(pos, tgt):
    co.location = G2B(pos); co.rotation_euler = (G2B(tgt) - co.location).to_track_quat('-Z', 'Y').to_euler()
def render(path, w, h):
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
tmp = os.path.join(OUT, '_render_tmp'); os.makedirs(tmp, exist_ok=True)
# A: hero 3/4 front
cam.type = 'PERSP'; cam.lens = 32
look((14.5, 12.5, 26.5), (0.0, 5.8, 1.2)); render(os.path.join(tmp, 'A.png'), 1600, 1200)
look((0.0, 8.0, 31.0), (0.0, 6.6, 0.0)); render(os.path.join(tmp, 'C.png'), 800, 600)
# B: back 3/4
look((-19.0, 15.0, -22.0), (0, 5.5, -1.0)); render(os.path.join(tmp, 'B.png'), 800, 600)
# C: face tiles (only the sign), dark background
pl.hide_render = True
for o in sc.objects:
    if o.type == 'MESH' and o.name not in ('fuseMachine__ecran',): o.hide_render = True
bg.inputs[0].default_value = (0.08, 0.09, 0.12, 1)
cam.type = 'ORTHO'; cam.ortho_scale = 11.0
look((0, 10.5, 20.0), (0, 10.5, -4.2))
tm = bpy.data.materials.new('tm'); tm.use_nodes = True; tb = tm.node_tree.nodes['Principled BSDF']
tb.inputs['Emission Color'].default_value = (1, 1, 1, 1); tb.inputs['Emission Strength'].default_value = 1.5
for f in FACES:
    for g2 in FACES: obj('visage_' + g2).hide_render = (g2 != f)
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = 'visage_' + f; cu.size = 0.6; cu.materials.append(tm)
    t = bpy.data.objects.new('t', cu); sc.collection.objects.link(t)
    t.location = G2B((-5.3, 5.7, 0)); t.rotation_euler = (math.radians(90), 0, 0)
    render(os.path.join(tmp, 'F_' + f + '.png'), 300, 300)
    bpy.data.objects.remove(t)
# compose
def load(p):
    im = bpy.data.images.load(p); a = np.array(im.pixels[:], dtype=np.float32).reshape(im.size[1], im.size[0], 4)
    return a
W, H = 2400, 1500
canvas = np.zeros((H, W, 4), dtype=np.float32); canvas[..., 3] = 1; canvas[..., :3] = 0.1
def paste(a, x, ytop):
    h, w = a.shape[:2]; y0 = H - ytop - h
    canvas[y0:y0 + h, x:x + w] = a
paste(load(os.path.join(tmp, 'A.png')), 0, 0)
paste(load(os.path.join(tmp, 'B.png')), 1600, 0)
paste(load(os.path.join(tmp, 'C.png')), 1600, 600)
for i, f in enumerate(FACES):
    paste(load(os.path.join(tmp, 'F_' + f + '.png')), i * 300, 1200)
img = bpy.data.images.new('sheet', W, H, alpha=True)
img.pixels = canvas.ravel().tolist()
img.filepath_raw = os.path.join(REN, 'grafting_sheet_%s.png' % tag); img.file_format = 'PNG'; img.save()
print('SHEET', img.filepath_raw)
