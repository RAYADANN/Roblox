# Build the generic "Standard Issue" part-2 items:  python std2_build.py shoulders reactor wings core [mannequin]
# Output: ../out/std2_<grp>/std2_<grp>_v<N>.fbx, .blend, parts.json   (env STD2_VER = N)
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import bpy
from mathutils import Vector
import lib6, corebase, std2, base, std2v2
from tlib import Rar, make, xform

ROOT = HERE
MAN = os.path.join(ROOT, 'data', 'manifest.json')
OUT = os.path.join(ROOT, 'out')
SIDE = {'legs': 'Leg', 'arms': 'Arm', 'shoulders': 'Pad', 'wings': 'Wing'}
CORE_FIT = 0.5
CORE_SOCKET = (0.0, 4.64, 0.56)
PAINT = {'Body2': 'Paint2_Body', 'Body3': 'Paint3_Body', 'Body4': 'Paint4_Body'}
MATKIND = ('Body', 'Body2', 'Body3', 'Body4', 'Dark', 'Accent', 'Glow', 'Eyes', 'Ring1', 'Ring2')
GLOW = '#6fe6ff'


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def items_for(grp, man):
    kinds = ('generic_case',) if grp == 'core' else ('generic',)
    return [i for i in man['items'] if i['themeKind'] in kinds and i['slot'] == grp]


def realize_item(it, p, info, mats):
    for o in lib6.realize(p):
        kind = o['kind']
        if kind in PAINT:
            nm = o.name[: -len(kind)] + PAINT[kind]; o.name = nm; o.data.name = nm
        o['item'] = it['id']; o['slot'] = it['slot']
        o.data.materials.clear(); o.data.materials.append(mats[kind])
        vs = [v.co for v in o.data.vertices]
        mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
        mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
        c = (mn + mx) / 2; s = mx - mn
        if kind == 'Accent': col = hexrgb(it['tint'])
        elif kind in ('Glow', 'Eyes'): col = hexrgb(GLOW)
        else: col = list(std2v2.palette(it['rarityRank']).get(kind, std2v2.palette(it['rarityRank'])['Body']))
        info.append({'name': o.name, 'item': it['id'], 'cat': it['category'], 'slot': it['slot'], 'kind': kind,
                     'side': o['side'], 'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'tris': len(o.data.polygons),
                     'color': col, 'rank': it['rarityRank'], 'rarity': it['rarityLabel']})


def build(grp, man, ver):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {k: bpy.data.materials.new('M_' + k) for k in MATKIND}
    items = items_for(grp, man)
    info = []
    for it in items:
        if grp == 'core':
            p, g = corebase.cg(it['id'])
            std2v2.build_item(it, p, g)
            xform(p, CORE_FIT, CORE_SOCKET)
        else:
            p, g = make(it['id'], paired=grp in SIDE, sidename=SIDE.get(grp, ''))
            std2v2.build_item(it, p, g)
        realize_item(it, p, info, mats)
    for it in items:
        for sd in ([''] if grp not in SIDE else ['L', 'R']):
            assert any(q['item'] == it['id'] and q['kind'] == 'Body' and q['side'] == sd for q in info), (it['id'], sd)
    name = f'std2v2_{grp}'
    od = os.path.join(OUT, name); os.makedirs(od, exist_ok=True)
    meta = {'theme': 'generic', 'group': grp, 'colors': std2.THEME['colors'], 'glow': hexrgb(GLOW),
            'items': {i['id']: {'cat': i['category'], 'slot': i['slot'], 'rank': i['rarityRank'], 'rarity': i['rarityLabel'],
                                'tint': i['tint'], 'format': i['format'], 'colors': std2v2.palette(i['rarityRank'])} for i in items}, 'parts': info}
    json.dump(meta, open(os.path.join(od, 'parts.json'), 'w'), indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, f'{name}.blend'))
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.fbx(filepath=os.path.join(od, f'{name}_v{ver}.fbx'), use_selection=True, object_types={'MESH'},
                             mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                             apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                             use_custom_props=False, path_mode='STRIP')
    per = {}
    for q in info:
        per.setdefault(q['item'], 0); per[q['item']] += q['tris']
    print(grp, 'items', len(items), 'objects', len(info), 'max tris', max(per.values()))
    for k, v in sorted(per.items()): print('  ', k, v)


def mannequin():
    """neutral chassis (legs/torso/head/arms) for preview only"""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    R = Rar(0)
    for slot in ('legs', 'torso', 'head', 'arms'):
        p, g = make('mq_' + slot, paired=slot in SIDE, sidename=SIDE.get(slot, ''))
        if slot == 'legs': base.legs(g, R)
        elif slot == 'torso': base.torso(g, R)
        elif slot == 'head': base.neck(g, R); base.head_box(g, R)
        else: base.arms(g, R)
        for o in lib6.realize(p):
            o['item'] = 'mq'
    od = os.path.join(OUT, 'mq'); os.makedirs(od, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, 'mq.blend'))


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    man = json.load(open(MAN))
    ver = int(os.environ.get('STD2_VER', '1'))
    for a in args:
        if a == 'mannequin': mannequin()
        else: build(a, man, ver)
