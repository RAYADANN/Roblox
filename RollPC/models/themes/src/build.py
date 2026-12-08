# Build theme robot parts:  python build.py bunny shark ...   (bpy as a module, Blender 4.x/5.x)
# Output per theme in ../out/<theme>/:  theme_<theme>.fbx  theme_<theme>.blend  parts.json
import sys, os, json, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(HERE, 'themes'))
import bpy
from mathutils import Vector
import lib6, tlib, corebase
from tlib import Rar, make, xform

ROOT = os.path.dirname(HERE)
MANIFEST = os.environ.get('ROBOT_MANIFEST') or next(
    (p for p in (os.path.join(ROOT, 'data', 'manifest.json'), os.path.join(ROOT, '..', '..', 'docs', 'manifest.json'))
     if os.path.exists(p)), os.path.join(ROOT, 'data', 'manifest.json'))
OUT = os.environ.get('ROBOT_OUT', os.path.join(ROOT, 'out'))
SIDE = {'legs': 'Leg', 'arms': 'Arm', 'shoulders': 'Pad', 'wings': 'Wing'}
CORE_FIT = 0.5                        # display core (2.7 studs) -> chest
CORE_SOCKET = (0.0, 4.64, 0.56)       # game studs (= RobotBuild.SOCKETS.case 2.9 / 0.35 raw x 1.6)
PAINT = {'Body2': 'Paint2_Body', 'Body3': 'Paint3_Body', 'Body4': 'Paint4_Body'}
MATKIND = ('Body', 'Body2', 'Body3', 'Body4', 'Dark', 'Accent', 'Glow', 'Eyes', 'Ring1', 'Ring2')


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def build_theme(name, items, rar):
    mod = importlib.import_module(name)
    T = mod.THEME
    mats = {k: bpy.data.materials.get('M_' + k) or bpy.data.materials.new('M_' + k) for k in MATKIND}
    core_item = next(i for i in items if i['slot'] == 'core')
    glow = hexrgb(rar[core_item['rarity']]['tint'])
    info = []
    for it in sorted(items, key=lambda i: i['slot']):
        slot = it['slot']; R = Rar(it['rarityRank'])
        if slot == 'core':
            p, g = corebase.cg(it['id'])
            mod.core(p, g, R)
            xform(p, CORE_FIT, CORE_SOCKET)
        else:
            p, g = make(it['id'], paired=slot in SIDE, sidename=SIDE.get(slot, ''))
            getattr(mod, slot)(p, g, R)
        for o in lib6.realize(p):
            kind = o['kind']
            nm = o.name
            if kind in PAINT:
                nm = nm[: -len(kind)] + PAINT[kind]
                o.name = nm; o.data.name = nm
            o['theme'] = name; o['item'] = it['id']; o['slot'] = slot
            o.data.materials.clear(); o.data.materials.append(mats[kind])
            vs = [v.co for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (mn + mx) / 2; s = mx - mn
            if kind in ('Accent',):
                col = hexrgb(it['tint'])
            elif kind in ('Glow', 'Eyes'):
                col = glow
            else:
                col = list(T['colors'].get(kind, T['colors'].get('Body')))
            info.append({'name': o.name, 'item': it['id'], 'cat': it['category'], 'slot': slot, 'kind': kind,
                         'side': o['side'], 'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'tris': len(o.data.polygons),
                         'color': col, 'rank': it['rarityRank'], 'rarity': it['rarityLabel']})
    # every model needs a Body mesh (PrimaryPart for single parts, pivot host per side for pairs)
    for it in items:
        sides = [''] if it['slot'] not in SIDE else ['L', 'R']
        for sd in sides:
            assert any(p['item'] == it['id'] and p['kind'] == 'Body' and p['side'] == sd for p in info), \
                f"{it['id']} side '{sd}' has no Body mesh"
    return info


def main(themes):
    man = json.load(open(MANIFEST))
    rar = man['rarities']
    for name in themes:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        items = [i for i in man['items'] if i.get('theme') == name and i.get('themeKind') == 'set']
        assert len(items) == 8, (name, len(items))
        info = build_theme(name, items, rar)
        od = os.path.join(OUT, name); os.makedirs(od, exist_ok=True)
        mod = importlib.import_module(name)
        meta = {'theme': name, 'core_concept': mod.THEME['core'], 'colors': mod.THEME['colors'],
                'items': {i['id']: {'cat': i['category'], 'slot': i['slot'], 'rank': i['rarityRank'], 'rarity': i['rarityLabel'],
                                    'tint': i['tint']} for i in items}, 'parts': info}
        json.dump(meta, open(os.path.join(od, 'parts.json'), 'w'), indent=1)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, f'theme_{name}.blend'))
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.export_scene.fbx(filepath=os.path.join(od, f'theme_{name}.fbx'), use_selection=True, object_types={'MESH'},
                                 mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                                 apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                                 use_custom_props=False, path_mode='STRIP')
        per = {}
        for p in info:
            per.setdefault(p['item'], [0, 0]); per[p['item']][0] += p['tris']; per[p['item']][1] += 1
        print(name, 'objects', len(info), {k: v for k, v in sorted(per.items())})


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    main(args)
