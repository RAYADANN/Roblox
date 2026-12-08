# pgen_build.py - build the 92 GENERIC plant parts (pgen.py), one FBX per robot slot, mirroring the robot generic line
# (models/themes/src/std1v2/build_v2.py, std2/std2v2_build.py):
#   out/generic_<slot>/generic_<slot>.fbx (+ generic_<slot>.blend, parts.json)   slot = legs torso head arms shoulders reactor wings
# Object names `<itemId>_[LegL_|ArmL_|PadL_|WingL_]<Kind>` (Body2..4 -> Paint2_Body..), parts.json fields as themes + per item
# 'format', 'style', 'colors' (rarity family palette, Body colours are NOT the runtime tint) and plant 'pivot' (wave 9 key).
#   interactive:  import pgen_build; pgen_build.main()   (clears the open file's objects first!)
import sys, os, json, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path: sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
import pbase, pbuild, pgen
importlib.reload(pbase); importlib.reload(pgen)
import lib6
from pbase import make, X, check_env

ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, 'out')
SLOTS = ('legs', 'torso', 'head', 'arms', 'shoulders', 'reactor', 'wings')
SIDE, PAINT, MATKIND, PLANT, PIVOT_PLANT = pbuild.SIDE, pbuild.PAINT, pbuild.MATKIND, pbuild.PLANT, pbuild.PIVOT_PLANT


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def items_for(slot, man):
    it = [i for i in man['items'] if i.get('themeKind') == 'generic' and i['slot'] == slot]
    return sorted(it, key=lambda i: (i['format'] != 'std', i['format'], i['rarityRank']))


def build_slot(slot, items, log):
    pbuild.clear_scene()
    mats = {k: bpy.data.materials.get('M_' + k) or bpy.data.materials.new('M_' + k) for k in MATKIND}
    info = []
    for it in items:
        R = pgen.GR(it['rarityRank']); fn = pgen.FN[(slot, it['format'])]
        p, g = make(it['id'], paired=slot in SIDE, sidename=SIDE.get(slot, ''))
        fn(X(g), R)
        bad = check_env(p, slot)
        if bad: log.append('%s outside envelope: %s' % (it['id'], ', '.join(bad)))
        pal = pgen.palette(it['rarityRank'], slot)
        for o in lib6.realize(p):
            kind = o['kind']; nm = o.name
            if kind in PAINT:
                nm = nm[: -len(kind)] + PAINT[kind]; o.name = nm; o.data.name = nm
            o['theme'] = 'generic'; o['item'] = it['id']; o['slot'] = slot
            o.data.materials.clear(); o.data.materials.append(mats[kind])
            vs = [v.co for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (mn + mx) / 2; s = mx - mn
            if kind == 'Accent': col = hexrgb(it['tint'])
            elif kind in ('Glow', 'Eyes'): col = list(pgen.GLOWC[min(4, it['rarityRank'])])
            else: col = list(pal.get(kind, pal['Body']))
            info.append({'name': o.name, 'item': it['id'], 'cat': it['category'], 'slot': slot, 'kind': kind,
                         'side': o['side'], 'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'tris': len(o.data.polygons),
                         'color': col, 'rank': it['rarityRank'], 'rarity': it['rarityLabel'], 'format': it['format'],
                         'style': fn.__name__})
    for it in items:
        for sd in ([''] if slot not in SIDE else ['L', 'R']):
            assert any(q['item'] == it['id'] and q['kind'] == 'Body' and q['side'] == sd for q in info), (it['id'], sd)
    name = 'generic_' + slot
    od = os.path.join(OUT, name); os.makedirs(od, exist_ok=True)
    meta = {'theme': 'generic', 'group': slot, 'plant': True, 'colors': pgen.palette(0, slot),
            'items': {i['id']: {'cat': i['category'], 'slot': slot, 'plant': PLANT[slot], 'rank': i['rarityRank'],
                                'rarity': i['rarityLabel'], 'tint': i['tint'], 'format': i['format'],
                                'style': pgen.FN[(slot, i['format'])].__name__,
                                'colors': pgen.palette(i['rarityRank'], slot),
                                'glow': list(pgen.GLOWC[min(4, i['rarityRank'])])} for i in items}, 'parts': info}
    meta['pivots'] = {k: list(v) for k, v in PIVOT_PLANT.items()}
    for i in items:
        pv = PIVOT_PLANT.get(slot)
        if pv: meta['items'][i['id']]['pivot'] = {'L': list(pv), 'R': [-pv[0], pv[1], pv[2]]}
    json.dump(meta, open(os.path.join(od, 'parts.json'), 'w'), indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, f'{name}.blend'), copy=True)
    for o in bpy.data.objects: o.select_set(o.get('theme') == 'generic')
    bpy.ops.export_scene.fbx(filepath=os.path.join(od, f'{name}.fbx'), use_selection=True, object_types={'MESH'},
                             mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                             apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                             use_custom_props=False, path_mode='STRIP')
    per = {}
    for q in info:
        if q['side'] == 'R': continue
        per[q['item']] = per.get(q['item'], 0) + q['tris']
    return {'items': len(items), 'objects': len(info), 'max_tris': max(per.values()), 'tris': per}


def main(slots=SLOTS):
    man = json.load(open(pbuild.MANIFEST, encoding='utf-8'))
    rep = {}
    for slot in slots:
        log = []
        r = build_slot(slot, items_for(slot, man), log)
        r['warnings'] = log; rep[slot] = r
    return rep
