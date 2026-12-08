# pbuild.py - build Make a Plant theme parts (7 parts + seed = 8 models) exactly in the robot export format.
#   CLI:          blender -b -P pbuild.py -- sprout shroom
#   interactive:  import sys; sys.path.insert(0, r'<...>/PlantAssets/src'); import pbuild; pbuild.main(['sprout'])
# Output: ../out/<theme>/theme_<theme>.fbx, theme_<theme>.blend, parts.json (same fields/naming as models/themes/src/build.py)
# WARNING (interactive): main() clears all objects/meshes of the open file first (like build.py's factory reset).
import sys, os, json, importlib
HERE = os.path.dirname(os.path.abspath(__file__))
for _d in (HERE, os.path.join(HERE, 'themes')):
    if _d not in sys.path: sys.path.insert(0, _d)
import bpy
from mathutils import Vector
import pbase
importlib.reload(pbase)
import lib6
from pbase import Rar, make, xform, X, check_env, SEED_FIT, SEED_SOCKET

ROOT = os.path.dirname(HERE)
MANIFEST = os.environ.get('ROBOT_MANIFEST') or os.path.normpath(os.path.join(ROOT, '..', 'docs', 'manifest.json'))
OUT = os.environ.get('PLANT_OUT', os.path.join(ROOT, 'out'))
SIDE = {'legs': 'Leg', 'arms': 'Arm', 'shoulders': 'Pad', 'wings': 'Wing'}     # keep robot side names (Studio Assemble)
PAINT = {'Body2': 'Paint2_Body', 'Body3': 'Paint3_Body', 'Body4': 'Paint4_Body'}
MATKIND = ('Body', 'Body2', 'Body3', 'Body4', 'Dark', 'Accent', 'Glow', 'Eyes', 'Ring1', 'Ring2')
PLANT = {'legs': 'pot', 'torso': 'stem', 'head': 'bloom', 'arms': 'leaves', 'shoulders': 'fruits',
         'reactor': 'frond', 'wings': 'vines', 'core': 'seed'}
# wave 9: plant joint pivots for the pair slots, in the SAME units/axes as robot studio_lua.PIVOT / AssembleModule PIVOT
# (raw = game studs / 1.6, Roblox axes, LEFT side +X; R = mirrored x). Robot PIVOT puts arms at x 0.95 / shoulders at x 1.0
# (robot shoulder joints) = the middle of a plant leaf / fruit; plants hinge at the stem: LEAF_ROOT, FRUIT_ROOT, vine knot.
# Exported as parts.json 'pivots' (+ items[id]['pivot']); Assemble should prefer DATA.pivots[slot] over its robot PIVOT.
PIVOT_ROBOT = {'legs': (0.4, 1.8, 0.0), 'arms': (0.95, 3.45, 0.0), 'shoulders': (1.0, 3.62, 0.0), 'wings': (0.18, 3.5, -0.86)}
PIVOT_PLANT = {'legs': (0.4, 1.8, 0.0),                       # pot half: same as the robot hip (rim height, fine for a pot)
               'arms': (0.125, 3.375, 0.0),                   # LEAF_ROOT (0.20, 5.40, 0) game
               'shoulders': (0.125, 3.719, 0.0),              # FRUIT_ROOT (0.20, 5.95, 0) game
               'wings': (0.41, 3.59, -0.6)}                   # vine_root knot (0.66, 5.74, -0.96) game


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def colour(T, slot, kind):
    sc = T.get('slot_colors', {}).get(slot, {})
    return list(sc.get(kind) or T['colors'].get(kind) or T['colors']['Body'])


def clear_scene():
    pv = bpy.data.scenes.get('PPREV')                       # drop the ppreview scene, go back to the main scene
    if pv and len(bpy.data.scenes) > 1:
        if bpy.context.window and bpy.context.window.scene == pv:
            bpy.context.window.scene = next(s for s in bpy.data.scenes if s != pv)
        bpy.data.scenes.remove(pv)
    for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes): bpy.data.meshes.remove(m)
    for m in list(bpy.data.materials):
        if m.users == 0: bpy.data.materials.remove(m)
    for lib in list(bpy.data.libraries): bpy.data.libraries.remove(lib)


def build_theme(name, items, rar, log):
    mod = importlib.import_module(name); importlib.reload(mod)
    T = mod.THEME
    mats = {k: bpy.data.materials.get('M_' + k) or bpy.data.materials.new('M_' + k) for k in MATKIND}
    core_item = next(i for i in items if i['slot'] == 'core')
    glow = hexrgb(rar[core_item['rarity']]['tint'])
    info = []
    for it in sorted(items, key=lambda i: i['slot']):
        slot = it['slot']; R = Rar(it['rarityRank'])
        tu = T.get('tierup')                                # wave 5: optional (min_rank, tier) floor, e.g. (10, 2)
        if tu and it['rarityRank'] >= tu[0]: R.t = max(R.t, tu[1])
        p, g = make(it['id'], paired=slot in SIDE, sidename=SIDE.get(slot, ''))
        getattr(mod, slot)(X(g), R)
        bad = check_env(p, slot)
        if bad: log.append('%s %s outside envelope: %s' % (it['id'], PLANT[slot], ', '.join(bad)))
        if slot == 'core': xform(p, SEED_FIT, SEED_SOCKET)
        for o in lib6.realize(p):
            kind = o['kind']; nm = o.name
            if kind in PAINT:
                nm = nm[: -len(kind)] + PAINT[kind]; o.name = nm; o.data.name = nm
            o['theme'] = name; o['item'] = it['id']; o['slot'] = slot
            o.data.materials.clear(); o.data.materials.append(mats[kind])
            vs = [v.co for v in o.data.vertices]
            mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (mn + mx) / 2; s = mx - mn
            if kind == 'Accent': col = hexrgb(it['tint'])
            elif kind in ('Glow', 'Eyes'): col = glow
            else: col = colour(T, slot, kind)
            info.append({'name': o.name, 'item': it['id'], 'cat': it['category'], 'slot': slot, 'kind': kind,
                         'side': o['side'], 'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y], 'tris': len(o.data.polygons),
                         'color': col, 'rank': it['rarityRank'], 'rarity': it['rarityLabel']})
    for it in items:
        for sd in ([''] if it['slot'] not in SIDE else ['L', 'R']):
            assert any(p['item'] == it['id'] and p['kind'] == 'Body' and p['side'] == sd for p in info), \
                f"{it['id']} side '{sd}' has no Body mesh"
    return info, T


def main(themes):
    man = json.load(open(MANIFEST, encoding='utf-8'))
    rar = man['rarities']; report = {}
    for name in themes:
        clear_scene(); log = []
        items = [i for i in man['items'] if i.get('theme') == name and i.get('themeKind') == 'set']
        assert len(items) == 8, (name, len(items))
        info, T = build_theme(name, items, rar, log)
        od = os.path.join(OUT, name); os.makedirs(od, exist_ok=True)
        meta = {'theme': name, 'core_concept': 'seed', 'plant': True, 'colors': T['colors'],
                'slot_colors': T.get('slot_colors', {}),
                'items': {i['id']: {'cat': i['category'], 'slot': i['slot'], 'plant': PLANT[i['slot']], 'rank': i['rarityRank'],
                                    'rarity': i['rarityLabel'], 'tint': i['tint']} for i in items}, 'parts': info}
        meta['pivots'] = {k: list(v) for k, v in PIVOT_PLANT.items()}          # wave 9 (additive key)
        for i in items:
            pv = PIVOT_PLANT.get(i['slot'])
            if pv: meta['items'][i['id']]['pivot'] = {'L': list(pv), 'R': [-pv[0], pv[1], pv[2]]}
        json.dump(meta, open(os.path.join(od, 'parts.json'), 'w'), indent=1)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, f'theme_{name}.blend'), copy=True)
        for o in bpy.data.objects: o.select_set(o.get('theme') == name)
        bpy.ops.export_scene.fbx(filepath=os.path.join(od, f'theme_{name}.fbx'), use_selection=True, object_types={'MESH'},
                                 mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                                 apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                                 use_custom_props=False, path_mode='STRIP')
        per = {}
        for p in info:
            key = PLANT[p['slot']] + ('' if p['side'] in ('', 'L') else '_R')
            if p['side'] == 'R': continue                       # pairs: budget counts one side
            per[key] = per.get(key, 0) + p['tris']
        report[name] = {'objects': len(info), 'tris': per, 'warnings': log}
        print(name, report[name])
    return report


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    main(args)
