# pgen_preview.py - renders for the generic plant parts (needs pgen_build output)
#   contact(png): one row per slot, every variant (format, rarity), labelled.   mix(png, plants): assembled plants.
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
if HERE not in sys.path: sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
import ppreview
from ppreview import _mat, DATA

ROWS = [('legs', 'POT  (gpu)'), ('torso', 'STEM  (motherboard)'), ('head', 'BLOOM  (cpu)'), ('arms', 'LEAVES  (ram)'),
        ('shoulders', 'FRUITS  (storage)'), ('reactor', 'FROND  (psu)'), ('wings', 'VINES  (cooling)')]
RL = {0: 'C', 1: 'U', 2: 'R', 3: 'E', 4: 'L'}


def _scene(name='PGEN'):
    old = bpy.data.scenes.get(name)
    if old:
        for o in list(old.objects): bpy.data.objects.remove(o, do_unlink=True)
        bpy.data.scenes.remove(old)
    sc = bpy.data.scenes.new(name); bpy.context.window.scene = sc
    sc.render.engine = 'CYCLES'; sc.cycles.use_denoising = True
    sc.view_settings.view_transform = 'Standard'
    return sc


def _imgs():
    simg = bpy.data.images.load(os.path.join(DATA, 'stud_color.png'), check_existing=True)
    nimg = bpy.data.images.load(os.path.join(DATA, 'stud_normal.png'), check_existing=True); nimg.colorspace_settings.name = 'Non-Color'
    return simg, nimg


def _load(slot, ids=None):
    od = os.path.join(ROOT, 'out', 'generic_' + slot)
    meta = json.load(open(os.path.join(od, 'parts.json')))
    cols = {p['name']: (p['color'], p['kind'], p['item']) for p in meta['parts'] if ids is None or p['item'] in ids}
    with bpy.data.libraries.load(os.path.join(od, f'generic_{slot}.blend')) as (src, dst):
        dst.objects = [n for n in src.objects if n in cols]
    return meta, [(o, cols[o.name.split('.')[0]]) for o in dst.objects if o is not None]


def _text(sc, s, loc, size, col=(1, 1, 1)):
    cu = bpy.data.curves.new('t', 'FONT'); cu.body = s; cu.size = size; cu.align_x = 'CENTER'
    o = bpy.data.objects.new('t', cu); sc.collection.objects.link(o); o.location = loc; o.rotation_euler = (math.radians(90), 0, 0)
    m = bpy.data.materials.new('txt'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Emission Color'].default_value = (*col, 1); b.inputs['Emission Strength'].default_value = 1.5
    b.inputs['Base Color'].default_value = (*col, 1); cu.materials.append(m)
    return o


def contact(outp, res=(2800, 1900), samples=12, yaw=22):
    sc = _scene(); simg, nimg = _imgs(); cache = {}
    CW, RH, NC = 1.0, 1.25, 14
    for r, (slot, label) in enumerate(ROWS):
        meta, objs = _load(slot)
        if slot in ('arms', 'shoulders', 'wings'):                 # pairs: show the authored side only (readable size)
            keep = [(o, v) for (o, v) in objs if '_' + {'arms': 'Arm', 'shoulders': 'Pad', 'wings': 'Wing'}[slot] + 'L_' in o.name]
            for (o, v) in objs:
                if (o, v) not in keep: bpy.data.objects.remove(o, do_unlink=True)
            objs = keep; label += '  - one side'
        order = sorted(meta['items'], key=lambda i: (meta['items'][i]['format'] != 'std', meta['items'][i]['format'], meta['items'][i]['rank']))
        by = {}
        for o, (col, kind, item) in objs:
            sc.collection.objects.link(o)
            o.data.materials.clear(); o.data.materials.append(_mat(cache, col, kind, simg, nimg)); by.setdefault(item, []).append(o)
        bbs = {}
        for item, os_ in by.items():
            vs = [o.matrix_world @ v.co for o in os_ for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs))); bbs[item] = (mn, mx)
        mw = max(b[1].x - b[0].x for b in bbs.values()); mh = max(b[1].z - b[0].z for b in bbs.values())
        s = min(0.86 * CW / mw, 0.9 * RH * 0.78 / mh)
        ybase = -r * RH
        for c, item in enumerate(order):
            mn, mx = bbs[item]; ctr = (mn + mx) / 2
            e = bpy.data.objects.new('e_' + item, None); sc.collection.objects.link(e)
            e.location = ((c - (NC - 1) / 2) * CW, 0, ybase + 0.2)
            e.rotation_euler = (0, 0, math.radians(yaw)); e.scale = (s, s, s)
            for o in by[item]:
                o.parent = e; o.location = (-ctr.x, -ctr.y, -mn.z)
            it = meta['items'][item]
            _text(sc, '%s %s' % (it['format'], RL[min(4, it['rank'])]), ((c - (NC - 1) / 2) * CW, -0.6, ybase + 0.06), 0.085)
        _text(sc, label, (-(NC - 1) / 2 * CW - 0.45, -0.6, ybase + 1.02), 0.1, (1.0, 0.9, 0.5)).data.align_x = 'LEFT'
    w = bpy.data.worlds.get('pg_w') or bpy.data.worlds.new('pg_w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.09, 0.11, 0.15, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    L = bpy.data.lights.new('pg_sun', 'SUN'); L.energy = 3.2; L.angle = math.radians(4)
    so = bpy.data.objects.new('pg_sun', L); sc.collection.objects.link(so); so.rotation_euler = (math.radians(50), 0, math.radians(-30))
    L2 = bpy.data.lights.new('pg_fill', 'SUN'); L2.energy = 1.2
    so2 = bpy.data.objects.new('pg_fill', L2); sc.collection.objects.link(so2); so2.rotation_euler = (math.radians(70), 0, math.radians(140))
    cam = bpy.data.cameras.new('pg_cam'); cam.type = 'ORTHO'; cam.ortho_scale = NC * CW + 0.3
    co = bpy.data.objects.new('pg_cam', cam); sc.collection.objects.link(co); sc.camera = co
    zc = -(len(ROWS) - 1) * RH / 2 + 0.55
    co.location = (0, -20, zc + 20 * math.tan(math.radians(8))); co.rotation_euler = (math.radians(82), 0, 0)
    sc.render.resolution_x, sc.render.resolution_y = res; sc.cycles.samples = samples
    sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
    return outp


def mix(outp, plants, labels=(), yaw=8, dist=25.5, cam_h=4.6, spacing=7.0, res=(1800, 1000), samples=16):
    sc = _scene(); simg, nimg = _imgs(); cache = {}; SC = 1 / 1.6; n = len(plants)
    for i, spec in enumerate(plants):
        dx = (i - (n - 1) / 2) * spacing * SC
        for slot, item in spec.items():
            _, objs = _load(slot, {item})
            for o, (col, kind, it) in objs:
                sc.collection.objects.link(o); o.data.materials.clear(); o.data.materials.append(_mat(cache, col, kind, simg, nimg))
                o.location.x += dx
        if i < len(labels): _text(sc, labels[i], (dx, -2.2, 0.02), 0.45).rotation_euler = (0, 0, 0)
    w = bpy.data.worlds.get('pv_w') or bpy.data.worlds.new('pv_w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.7, 0.95, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.8
    L = bpy.data.lights.new('pv_sun', 'SUN'); L.energy = 3.5; L.angle = math.radians(3)
    so = bpy.data.objects.new('pv_sun', L); sc.collection.objects.link(so); so.rotation_euler = (math.radians(45), 0, math.radians(-35 + yaw * 0.5))
    me = bpy.data.meshes.new('pv_ground'); S = 60.0
    me.from_pydata([(-S, -S, 0), (S, -S, 0), (S, S, 0), (-S, S, 0)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new(); k = S * 2 * 1.6 / 2
    for li, (u, v) in zip(range(4), ((-k, -k), (k, -k), (k, k), (-k, k))): uv.data[li].uv = (u, v)
    g = bpy.data.objects.new('pv_ground', me); sc.collection.objects.link(g)
    g.data.materials.append(_mat(cache, (0.35, 0.75, 0.35), 'Body', simg, nimg))
    cam = bpy.data.cameras.new('pv_cam'); cam.lens = 50; co = bpy.data.objects.new('pv_cam', cam)
    sc.collection.objects.link(co); sc.camera = co
    a = math.radians(yaw); tgt = Vector((0, 0, 2.6))
    co.location = (dist * math.sin(a) * SC * 1.6 / 1.6, -dist * math.cos(a), cam_h)
    co.rotation_euler = (tgt - co.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.resolution_x, sc.render.resolution_y = res; sc.cycles.samples = samples
    sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
    return outp
