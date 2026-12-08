# ppreview.py - Cycles preview of built plant themes (needs pbuild output), robot-preview look (sky, sun, green studs).
#   CLI:   blender -b -P ppreview.py -- out.png 30 sprout shroom kunai
#   interactive:  import ppreview; ppreview.render(out_png, ['sprout', {'legs': 'kunai', 'torso': 'sprout', ...}], yaw=30)
#   spec = theme name (whole plant) or dict slot -> theme (mixed plant; missing slots are left empty).
#   seeds=True renders only the seeds, back at display size (x 1/SEED_FIT) on small stands.
# Builds a scene 'PPREV' in the open file (removed and rebuilt on every call). show(path) puts a PNG in the Image Editor.
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
if HERE not in sys.path: sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
from pbase import SEED_SOCKET, SEED_FIT, ROBOT_SRC
DATA = os.path.join(os.path.dirname(ROBOT_SRC), 'data')
SLOTS = ('legs', 'torso', 'head', 'arms', 'shoulders', 'reactor', 'wings', 'core')
SC = 1 / 1.6


def _mat(cache, col, kind, simg, nimg):
    key = (tuple(round(c, 3) for c in col), kind in ('Glow', 'Eyes'))
    if key in cache: return cache[key]
    m = bpy.data.materials.new('pv'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    lin = (*[c ** 2.2 for c in col], 1)
    b.inputs['Roughness'].default_value = 0.55
    if key[1]:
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


def _load(theme, slots):
    od = os.path.join(ROOT, 'out', theme)
    meta = json.load(open(os.path.join(od, 'parts.json')))
    cols = {p['name']: (p['color'], p['kind'], p['slot']) for p in meta['parts']}
    want = [n for n, v in cols.items() if v[2] in slots]
    with bpy.data.libraries.load(os.path.join(od, f'theme_{theme}.blend')) as (src, dst):
        dst.objects = [n for n in src.objects if n in want]
    return [(o, cols[n]) for o, n in zip(dst.objects, want) if o is not None] if False else \
           [(o, cols[o.name.split('.')[0]]) for o in dst.objects if o is not None]


def render(outp, specs, yaw=30.0, seeds=False, res=(1800, 1000), samples=16, spacing=None, cam_h=None, lens=50, dist=None, tgt_h=None):
    old = bpy.data.scenes.get('PPREV')
    if old:
        for o in list(old.objects): bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.scenes.remove(old)
    sc = bpy.data.scenes.new('PPREV'); bpy.context.window.scene = sc
    sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'Standard'
    simg = bpy.data.images.load(os.path.join(DATA, 'stud_color.png'), check_existing=True)
    nimg = bpy.data.images.load(os.path.join(DATA, 'stud_normal.png'), check_existing=True); nimg.colorspace_settings.name = 'Non-Color'
    cache = {}
    n = len(specs); sp = spacing or (3.2 if seeds else 6.2)
    for i, spec in enumerate(specs):
        if isinstance(spec, str): spec = {s: spec for s in SLOTS}
        if seeds: spec = {'core': spec.get('core')}
        by = {}
        for slot, th in spec.items():
            if th: by.setdefault(th, []).append(slot)
        dx = (i - (n - 1) / 2) * sp * SC
        for th, slots in by.items():
            for o, (col, kind, slot) in _load(th, slots):
                sc.collection.objects.link(o)
                o.data.materials.clear(); o.data.materials.append(_mat(cache, col, kind, simg, nimg))
                if seeds:
                    s = 1 / SEED_FIT; S = Vector((SEED_SOCKET[0], -SEED_SOCKET[2], SEED_SOCKET[1])) * SC
                    T = Vector((dx, 0, 1.55 * SC))
                    o.scale = (s, s, s); o.location = T - S * s
                else:
                    o.location.x += dx
    w = bpy.data.worlds.get('pv_w') or bpy.data.worlds.new('pv_w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
    L = bpy.data.lights.new('pv_sun', 'SUN'); L.energy = 3.5; L.angle = math.radians(3)
    so = bpy.data.objects.new('pv_sun', L); sc.collection.objects.link(so)
    so.rotation_euler = (math.radians(45), 0, math.radians(-35 + yaw * 0.5))
    me = bpy.data.meshes.new('pv_ground'); S = 60.0
    me.from_pydata([(-S, -S, 0), (S, -S, 0), (S, S, 0), (-S, S, 0)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new(); k = S * 2 * 1.6 / 2
    for li, (u, v) in zip(range(4), ((-k, -k), (k, -k), (k, k), (-k, k))): uv.data[li].uv = (u, v)
    g = bpy.data.objects.new('pv_ground', me); sc.collection.objects.link(g)
    g.data.materials.append(_mat(cache, (0.35, 0.75, 0.35), 'Body', simg, nimg))
    cam = bpy.data.cameras.new('pv_cam'); cam.lens = lens; co = bpy.data.objects.new('pv_cam', cam)
    sc.collection.objects.link(co); sc.camera = co
    width = (n - 1) * sp * SC + (2.2 if seeds else 4.0)
    d = dist or max(8.0 if seeds else 12.0, width * 1.25)
    a = math.radians(yaw); h = cam_h if cam_h is not None else (2.4 if seeds else 4.6)
    tgt = Vector((0, 0, tgt_h if tgt_h is not None else (1.0 if seeds else 2.6)))   # wave 13: optional tgt_h (Blender units, close-ups)
    co.location = (d * math.sin(a), -d * math.cos(a), h)
    co.rotation_euler = (tgt - co.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = outp
    bpy.ops.render.render(write_still=True)
    return outp


def show(path):
    img = bpy.data.images.load(path, check_existing=True); img.reload()
    for a in bpy.context.window.screen.areas:
        if a.type == 'IMAGE_EDITOR':
            a.spaces.active.image = img
            with bpy.context.temp_override(area=a, region=[r for r in a.regions if r.type == 'WINDOW'][0]):
                bpy.ops.image.view_all(fit_view=True)


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    render(args[0], args[2:], float(args[1]))
