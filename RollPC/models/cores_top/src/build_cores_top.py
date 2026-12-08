# Build the top-tier + core-only cores.  python build_cores_top.py <batch> [names...]
#   batch 'top' -> the 12 top crates (ranks 26..31), 'mid' -> the 13 core-only themes; output ../out/<batch>/
#   cores_<batch>_v<VER>.fbx / .blend / parts.json   (objects named case_<name>_<Kind>, Body2.. -> _Paint2_Body)
# Needs ../../themes/src (tlib, corebase, cores7, lib6) on the path; Python with bpy.
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
TSRC = os.environ.get('THEMES_SRC', os.path.join(ROOT, '..', 'themes', 'src'))
sys.path.insert(0, HERE); sys.path.insert(0, TSRC)
import bpy
from mathutils import Vector
import lib6, corebase
from tlib import Rar, xform
import coretop

VER = int(os.environ.get('CORE_VER', '1'))
MANIFEST = os.environ.get('ROBOT_MANIFEST') or os.path.join(ROOT, '..', '..', 'docs', 'manifest.json')
CORE_SOCKET = (0.0, 4.64, 0.56)        # game studs (RobotBuild.SOCKETS.case 2.9 / 0.35 raw x 1.6)
CHEST_MAX = {'top': 1.85, 'mid': 1.42}   # max chest size (wave-1 cores: 2.7 x 0.5 = 1.35); top tier may be bigger
SPREAD = 8.0                           # game studs between cores in the FBX (Studio template subtracts it)
PAINT = {'Body2': 'Paint2_Body', 'Body3': 'Paint3_Body', 'Body4': 'Paint4_Body'}
TOPRAR = {'waffle': 'bootloop', 'beetle': 'bootloop', 'fiber': 'burnout', 'bigtop': 'burnout', 'toast': 'dataloss',
          'hornet': 'dataloss', 'jester': 'wipeout', 'angler': 'wipeout', 'coolant': 'shutdown', 'griffin': 'flatline',
          'mecha': 'flatline', 'chimera': 'flatline'}


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def item_for(name, man):
    rar = man['rarities']
    it = next((i for i in man['items'] if i['id'] == 'case_' + name), None)
    if it:
        return {'id': it['id'], 'rank': it['rarityRank'], 'rarity': it['rarityLabel'], 'tint': it['tint'], 'new': False}
    r = rar[TOPRAR[name]]
    return {'id': 'case_' + name, 'rank': r['rank'], 'rarity': r['label'], 'tint': r['tint'], 'new': True, 'rarityKey': TOPRAR[name]}


def bbox(part):
    pts = [p for (_, _, pc) in part.pieces for p in pc['pts']]
    mn = [min(p[i] for p in pts) for i in range(3)]; mx = [max(p[i] for p in pts) for i in range(3)]
    return mn, mx


def main(batch, names):
    man = json.load(open(MANIFEST))
    names = names or (coretop.TOP if batch == 'top' else coretop.MID)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats = {}
    info, items = [], {}
    for k, name in enumerate(names):
        fn, colors = coretop.CORES[name]
        it = item_for(name, man)
        R = Rar(it['rank']); L = max(0, it['rank'] - 26)
        p, g = corebase.cg(it['id'])
        fn(g, R, L)
        mn, mx = bbox(p)
        disp = [(mx[i] - mn[i]) / lib6.SC for i in range(3)]          # display studs
        fit = min(0.5, CHEST_MAX['top' if it['new'] else 'mid'] / max(disp))
        # cores are spread along X (SPREAD studs apart) so the importer can recover scale + yaw from far-apart meshes
        off = (CORE_SOCKET[0] + SPREAD * k, CORE_SOCKET[1], CORE_SOCKET[2])
        xform(p, fit, off)
        glow = hexrgb(it['tint'])
        tris = 0
        for o in lib6.realize(p):
            kind = o['kind']
            if kind in PAINT:
                nm = o.name[: -len(kind)] + PAINT[kind]; o.name = nm; o.data.name = nm
            m = mats.get(kind) or bpy.data.materials.new('M_' + kind); mats[kind] = m
            o.data.materials.clear(); o.data.materials.append(m)
            vs = [v.co for v in o.data.vertices]
            a = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
            b = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
            c = (a + b) / 2; s = b - a
            col = hexrgb(it['tint']) if kind == 'Accent' else glow if kind in ('Glow', 'Eyes') else list(colors.get(kind, colors['Body']))
            tris += len(o.data.polygons)
            info.append({'name': o.name, 'item': it['id'], 'theme': name, 'kind': kind, 'c': [c.x, c.z, -c.y], 's': [s.x, s.z, s.y],
                         'tris': len(o.data.polygons), 'color': col})
        assert any(q['item'] == it['id'] and q['kind'] == 'Body' for q in info), name
        items[it['id']] = dict(it, theme=name, fit=round(fit, 4), offsetX=SPREAD * k, display=[round(d, 2) for d in disp], tris=tris,
                               colors={k: list(v) for k, v in colors.items()})
        print(f"{name:8s} {it['rarity']:10s} display={disp[0]:.2f}x{disp[1]:.2f}x{disp[2]:.2f} fit={fit:.3f} tris={tris}")
    od = os.path.join(ROOT, 'out', batch); os.makedirs(od, exist_ok=True)
    base = f'cores_{batch}_v{VER}'
    json.dump({'batch': batch, 'version': VER, 'items': items, 'parts': info}, open(os.path.join(od, 'parts.json'), 'w'), indent=1)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(od, base + '.blend'))
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.fbx(filepath=os.path.join(od, base + '.fbx'), use_selection=True, object_types={'MESH'},
                             mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                             apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                             use_custom_props=False, path_mode='STRIP')
    print('wrote', os.path.join(od, base + '.fbx'), 'objects', len(info))


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
    main(a[0], a[1:])
