# pseed_build.py - build the 47 extra SEEDS (pseed.py / pseed_top.py) in the theme seed export format.
#   import pseed_build; pseed_build.main(['generic', 'special', 'top'])   (clears the open file's objects first!)
#   -> out/seeds_<group>/seeds_<group>.fbx, .blend, parts.json   (object names <itemId>_<Kind>, Body2..4 -> Paint2_Body..)
#   pseed_build.contact(group, png) -> labelled contact sheet of one group at display size.
# parts.json = theme format (theme/core_concept/plant/colors/items/parts) + per item 'colors' (Body..Dark, Ring1/2),
# 'glow', 'style', 'inManifest' (top ids are new). Seeds are placed in SEED_SOCKET (x SEED_FIT) exactly like theme seeds.
import sys, os, json, importlib, math
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path: sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
import pbase, pbuild, pgen
import lib6
from pbase import make, X, check_env, xform, SEED_FIT, SEED_SOCKET

ROOT = os.path.dirname(HERE); OUT = os.path.join(ROOT, 'out')
PAINT, MATKIND = pbuild.PAINT, pbuild.MATKIND
TOP = [('case_waffle', 'bootloop'), ('case_beetle', 'bootloop'), ('case_fiber', 'burnout'), ('case_bigtop', 'burnout'),
       ('case_toast', 'dataloss'), ('case_hornet', 'dataloss'), ('case_jester', 'wipeout'), ('case_angler', 'wipeout'),
       ('case_coolant', 'shutdown'), ('case_griffin', 'flatline'), ('case_mecha', 'flatline'), ('case_chimera', 'flatline')]


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def mods():
    import pseed; importlib.reload(pbase); importlib.reload(pgen); importlib.reload(pseed)
    try:
        import pseed_top; importlib.reload(pseed_top)
    except ImportError:
        pseed_top = None
    return pseed, pseed_top


def items(group, man):
    ps, pt = mods(); rar = man['rarities']
    if group == 'generic':
        its = sorted([i for i in man['items'] if i.get('themeKind') == 'generic_case'], key=lambda i: (i['rarityRank'], i['id']))
        return [dict(id=i['id'], rank=i['rarityRank'], rarity=i['rarityLabel'], tint=i['tint'], fn=ps.GEN[i['id']],
                     pal=ps.gpal(i['rarityRank']), glow=list(pgen.GLOWC[i['rarityRank']]), inman=True, kind=i['themeKind']) for i in its]
    if group == 'special':
        its = sorted([i for i in man['items'] if i.get('themeKind') in ('case_only_event', 'case_only_tower')], key=lambda i: (i['themeKind'], i['id']))
        return [dict(id=i['id'], rank=i['rarityRank'], rarity=i['rarityLabel'], tint=i['tint'], fn=ps.SPEC[i['id']][0],
                     pal=ps.SPEC[i['id']][1], glow=hexrgb(i['tint']), inman=True, kind=i['themeKind']) for i in its]
    out = []
    for iid, rk in TOP:
        r = rar[rk]
        out.append(dict(id=iid, rank=r['rank'], rarity=r['label'], tint=r['tint'], fn=pt.TOP[iid][0], pal=pt.TOP[iid][1],
                        glow=hexrgb(r['tint']), inman=False, kind='case_top'))
    return out


def build(group, man, log):
    pbuild.clear_scene()
    mats = {k: bpy.data.materials.get('M_' + k) or bpy.data.materials.new('M_' + k) for k in MATKIND}
    its = items(group, man); info = []; name = 'seeds_' + group
    for it in its:
        p, g = make(it['id'], paired=False, sidename='')
        it['fn'](X(g))
        bad = check_env(p, 'core')
        if bad: log.append('%s outside envelope: %s' % (it['id'], ', '.join(bad)))
        xform(p, SEED_FIT, SEED_SOCKET)
        for o in lib6.realize(p):
            kind = o['kind']; nm = o.name
            if kind in PAINT:
                nm = nm[: -len(kind)] + PAINT[kind]; o.name = nm; o.data.name = nm
            o['theme'] = name; o['item'] = it['id']; o['slot'] = 'core'
            o.data.materials.clear(); o.data.materials.append(mats[kind])
            vs = [v.co for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (mn + mx) / 2; s = mx - mn
            if kind == 'Accent': col = hexrgb(it['tint'])
            elif kind in ('Glow', 'Eyes'): col = it['glow']
            else: col = list(it['pal'].get(kind, it['pal']['Body']))
            info.append({'name': o.name, 'item': it['id'], 'cat': 'case', 'slot': 'core', 'kind': kind, 'side': o['side'],
                         'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'tris': len(o.data.polygons), 'color': col,
                         'rank': it['rank'], 'rarity': it['rarity']})
    for it in its: assert any(q['item'] == it['id'] and q['kind'] == 'Body' for q in info), it['id']
    od = os.path.join(OUT, name); os.makedirs(od, exist_ok=True)
    meta = {'theme': name, 'group': group, 'core_concept': 'seed', 'plant': True, 'colors': its[0]['pal'],
            'items': {i['id']: {'cat': 'case', 'slot': 'core', 'plant': 'seed', 'rank': i['rank'], 'rarity': i['rarity'],
                                'tint': i['tint'], 'colors': {k: list(v) for k, v in i['pal'].items()}, 'glow': i['glow'],
                                'style': i['fn'].__name__, 'themeKind': i['kind'], 'inManifest': i['inman']} for i in its},
            'parts': info}
    json.dump(meta, open(os.path.join(od, 'parts.json'), 'w'), indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, name + '.blend'), copy=True)
    for o in bpy.data.objects: o.select_set(o.get('theme') == name)
    bpy.ops.export_scene.fbx(filepath=os.path.join(od, name + '.fbx'), use_selection=True, object_types={'MESH'},
                             mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                             apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                             use_custom_props=False, path_mode='STRIP')
    per = {}
    for q in info: per[q['item']] = per.get(q['item'], 0) + q['tris']
    return {'items': len(its), 'objects': len(info), 'max_tris': max(per.values()), 'tris': per, 'warnings': log}


def main(groups=('generic', 'special', 'top')):
    man = json.load(open(pbuild.MANIFEST, encoding='utf-8'))
    return {g: build(g, man, []) for g in groups}


def contact(group, outp, cols=6, res=None, samples=12, yaw=18):
    """all seeds of a group at display size on a dark backdrop, labelled id + rarity"""
    import pgen_preview as pp; from ppreview import _mat
    importlib.reload(pp)
    sc = pp._scene('PSEED'); simg, nimg = pp._imgs(); cache = {}
    name = 'seeds_' + group; od = os.path.join(OUT, name)
    meta = json.load(open(os.path.join(od, 'parts.json')))
    colm = {p['name']: (p['color'], p['kind'], p['item']) for p in meta['parts']}
    with bpy.data.libraries.load(os.path.join(od, name + '.blend')) as (src, dst):
        dst.objects = [n for n in src.objects if n in colm]
    by = {}
    for o in dst.objects:
        if o is None: continue
        col, kind, item = colm[o.name.split('.')[0]]
        sc.collection.objects.link(o); o.data.materials.clear(); o.data.materials.append(_mat(cache, col, kind, simg, nimg))
        by.setdefault(item, []).append(o)
    order = list(meta['items'].keys()); n = len(order); rows = (n + cols - 1) // cols
    CW, RH = 1.0, 1.25; s = 1.0                                     # seeds shrunk x0.5 -> x1.0 here = ~0.84 units in a 1.0 cell
    for idx, item in enumerate(order):
        r, c = divmod(idx, cols); m = min(cols, n - r * cols)
        e = bpy.data.objects.new('e_' + item, None); sc.collection.objects.link(e)
        e.location = ((c - (m - 1) / 2) * CW, 0, -r * RH + 0.05); e.rotation_euler = (0, 0, math.radians(yaw)); e.scale = (s, s, s)
        S = Vector((SEED_SOCKET[0], -SEED_SOCKET[2], SEED_SOCKET[1])) / 1.6
        for o in by[item]:
            o.parent = e; o.location = -S * 1.0
        it = meta['items'][item]
        pp._text(sc, '%s  %s' % (item.split('_')[-1], it['rarity']),
                 ((c - (m - 1) / 2) * CW, -0.6, -r * RH - 0.5), 0.075)
    w = bpy.data.worlds.get('ps_w') or bpy.data.worlds.new('ps_w'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.07, 0.09, 0.13, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.0
    L = bpy.data.lights.new('ps_sun', 'SUN'); L.energy = 3.2; L.angle = math.radians(4)
    so = bpy.data.objects.new('ps_sun', L); sc.collection.objects.link(so); so.rotation_euler = (math.radians(50), 0, math.radians(-30))
    L2 = bpy.data.lights.new('ps_fill', 'SUN'); L2.energy = 1.3
    so2 = bpy.data.objects.new('ps_fill', L2); sc.collection.objects.link(so2); so2.rotation_euler = (math.radians(70), 0, math.radians(150))
    cam = bpy.data.cameras.new('ps_cam'); cam.type = 'ORTHO'; cam.ortho_scale = cols * CW + 0.2
    co = bpy.data.objects.new('ps_cam', cam); sc.collection.objects.link(co); sc.camera = co
    zc = -(rows - 1) * RH / 2 - 0.05
    co.location = (0, -20, zc + 20 * math.tan(math.radians(6))); co.rotation_euler = (math.radians(84), 0, 0)
    W = 2400; H = int(W * (rows * RH + 0.25) / (cols * CW + 0.2))
    sc.render.resolution_x, sc.render.resolution_y = res or (W, H); sc.cycles.samples = samples
    sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
    return outp
