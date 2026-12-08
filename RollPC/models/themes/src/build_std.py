# Build the generic "Standard Issue" parts, one FBX per robot slot:  python build_std.py legs torso head arms [--tag v1]
# Output: ../out/std_<slot>/theme_std_<slot>.fbx (+ .blend, parts.json). Reads ../data/manifest.json.
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'themes'))
import bpy
from mathutils import Vector
import lib6
from tlib import make
import std

ROOT = os.path.dirname(HERE)
MANIFEST = os.path.join(ROOT, 'data', 'manifest.json')
OUT = os.path.join(ROOT, 'out')
SIDE = {'legs': 'Leg', 'arms': 'Arm', 'shoulders': 'Pad', 'wings': 'Wing'}
PAINT = {'Body2': 'Paint2_Body', 'Body3': 'Paint3_Body', 'Body4': 'Paint4_Body'}
MATKIND = ('Body', 'Body2', 'Body3', 'Body4', 'Dark', 'Accent', 'Glow', 'Eyes')
GLOW = [0.25, 0.85, 1.0]


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def build_slot(slot, items, tag):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {k: bpy.data.materials.new('M_' + k) for k in MATKIND}
    info = []
    for it in items:
        R = std.SR(it['rarityRank'])
        p, g = make(it['id'], paired=slot in SIDE, sidename=SIDE.get(slot, ''))
        std.FORMAT_FN[(slot, it['format'])](p, g, R)
        for o in lib6.realize(p):
            kind = o['kind']
            if kind in PAINT:
                nm = o.name[: -len(kind)] + PAINT[kind]; o.name = nm; o.data.name = nm
            o.data.materials.clear(); o.data.materials.append(mats[kind])
            vs = [v.co for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (mn + mx) / 2; s = mx - mn
            col = hexrgb(it['tint']) if kind == 'Accent' else (GLOW if kind in ('Glow', 'Eyes') else list(std.THEME['colors'][kind]))
            info.append({'name': o.name, 'item': it['id'], 'cat': it['category'], 'slot': slot, 'kind': kind,
                         'side': o['side'], 'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'tris': len(o.data.polygons),
                         'color': col, 'rank': it['rarityRank'], 'rarity': it['rarityLabel'], 'format': it['format']})
    for it in items:
        for sd in ([''] if slot not in SIDE else ['L', 'R']):
            assert any(p['item'] == it['id'] and p['kind'] == 'Body' and p['side'] == sd for p in info), (it['id'], sd)
    name = 'std_' + slot
    od = os.path.join(OUT, name); os.makedirs(od, exist_ok=True)
    meta = {'theme': name, 'colors': std.THEME['colors'],
            'items': {i['id']: {'cat': i['category'], 'slot': slot, 'rank': i['rarityRank'], 'rarity': i['rarityLabel'],
                                'tint': i['tint'], 'format': i['format']} for i in items}, 'parts': info}
    json.dump(meta, open(os.path.join(od, 'parts.json'), 'w'), indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, f'theme_{name}.blend'))
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.fbx(filepath=os.path.join(od, f'theme_{name}{tag}.fbx'), use_selection=True, object_types={'MESH'},
                             mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                             apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                             use_custom_props=False, path_mode='STRIP')
    per = {}
    for p in info:
        per.setdefault(p['item'], 0); per[p['item']] += p['tris']
    print(name, 'objects', len(info), 'max tris', max(per.values()), {k: v for k, v in sorted(per.items())})


def main(args):
    tag = ''
    if '--tag' in args:
        i = args.index('--tag'); tag = '_' + args[i + 1]; args = args[:i] + args[i + 2:]
    man = json.load(open(MANIFEST))
    for slot in args:
        items = [i for i in man['items'] if i['slot'] == slot and i.get('themeKind') == 'generic']
        items.sort(key=lambda i: (i['format'] != 'std', i['format'], i['rarityRank']))
        build_slot(slot, items, tag)


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:])
