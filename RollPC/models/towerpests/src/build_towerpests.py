# blender -b --factory-startup -P build_towerpests.py -- v1
#   -> ../out/towerpests_<tag>.fbx, towerpests.blend, towerpests_parts.json, TowerPestAssemble.lua
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
sys.path.insert(1, os.path.normpath(os.path.join(HERE, '..', '..', 'themes', 'src')))
import bpy
from mathutils import Vector
import lib6
import towerpests as TP
OUT = os.path.normpath(os.path.join(HERE, '..', 'out')); os.makedirs(OUT, exist_ok=True)
SC = lib6.SC
SP = 30.0   # grid spacing (studs) in the FBX layout
COLS = 8
tag = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'v1'
bpy.ops.wm.read_factory_settings(use_empty=True)


def stats(o):
    vs = [v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    c = (mn + mx) / 2; s = mx - mn
    return [c.x / SC, c.z / SC, -c.y / SC], [s.x / SC, s.z / SC, s.y / SC], [mn.x / SC, mn.z / SC, -mx.y / SC], [mx.x / SC, mx.z / SC, -mn.y / SC]


def place(o, off):
    o.location = Vector((off[0] * SC, -off[2] * SC, off[1] * SC))
    bpy.context.view_layer.update()
    me = o.data; me.transform(o.matrix_basis); o.matrix_basis.identity()


def rbx(v):   # authoring (+Z face) -> template (face -Z): 180 deg about Y
    return [round(-v[0], 4), round(v[1], 4), round(-v[2], 4)]


def mo_rbx(mo):
    if not mo: return None
    q = {k: v for k, v in mo.items() if k != 'rphase'}
    if q['t'] == 'rot' and q['axis'] in ('X', 'Z'): q['amp'] = -q['amp']
    if q['t'] == 'spin' and q['axis'] in ('X', 'Z'): q['rate'] = -q['rate']
    return q


fam_names = {f: TP.FAMS[f]['nom'] for f in TP.FAMS}
models = []
order = [md for md in TP.MODELS if md['kind'] == 'enemy'] + [md for md in TP.MODELS if md['kind'] == 'hidden'] + [md for md in TP.MODELS if md['kind'] == 'boss']
for idx, md in enumerate(order):
    off = ((idx % COLS) * SP, 0.0, -(idx // COLS) * SP)
    mb = TP.MB(md['id'])
    md['fn'](mb)
    cols = TP.colours(md)
    parts = []; meshes = []; tris = 0
    lo = [1e9] * 3; hi = [-1e9] * 3
    for pd in mb.parts:
        objs = lib6.realize(pd['p'])
        names = []
        for o in objs:
            c, s, mn, mx = stats(o)
            for i in range(3):
                lo[i] = min(lo[i], mn[i]); hi[i] = max(hi[i], mx[i])
            n = len(o.data.polygons); tris += n
            kind = o['kind']
            meshes.append({'mesh': o.name, 'part': pd['name'], 'kind': kind, 'c': rbx(c), 's': [round(x, 4) for x in s],
                           'w': [round(c[0] + off[0], 4), round(c[1] + off[1], 4), round(c[2] + off[2], 4)], 'tris': n})
            names.append(o.name)
            place(o, off)
        parts.append({'name': pd['name'], 'parent': pd['parent'], 'pivot': rbx(pd['pivot']), 'motion': mo_rbx(pd['mo']), 'meshes': names})
    fam = md['family']
    ent = {'id': md['id'], 'kind': md['kind'], 'name': md['name'], 'names': md['names'],
           'family': TP.FAMS[fam]['key'] if fam else None, 'familyName': fam_names.get(fam), 'forme': TP.FAMS[fam]['forme'] if fam else None,
           'variant': md['variant'], 'tower': md['tower'], 'towerName': dict(TP.TOWERS).get(md['tower']),
           'colours': cols, 'bob': {'amp': md['bob'][0], 'freq': md['bob'][1]}, 'offset': list(off), 'tris': tris,
           'bbox': {'min': rbx(hi)[:1] + [round(lo[1], 3)] + rbx(hi)[2:], 'max': rbx(lo)[:1] + [round(hi[1], 3)] + rbx(lo)[2:]},
           'parts': parts, 'meshes': meshes}
    models.append(ent)
    print('MODEL', md['id'], 'tris', tris, 'parts', len(parts), 'meshes', len(meshes))

ref1 = models[0]['meshes'][0]; ref2 = models[-1]['meshes'][0]
doc = {
    'version': tag,
    'about': 'Roll A Plant! tower pests (card duels). Template space = Roblox: +Y up, FACE = -Z, origin = ground under the body. '
             'pivot/motion are in template space. motion.t: rot -> angle(deg) = amp*sin(2*pi*(freq*t+phase)) about local axis at pivot; '
             'spin -> rate deg/s about axis. Child parts (parent != null) move with their parent. bob: root Y offset = amp*sin(2*pi*freq*t). '
             'Kinds: Body/Body2/Body3/Dark/Crown opaque (SmoothPlastic + stud SurfaceAppearance), Glow/Eyes/Glow2 Neon. '
             'Enemy variant per floor: rank-in-sector 1..5 -> variant rankVariant[rank].',
    'rankVariant': TP.RANK_VARIANT,
    'families': {TP.FAMS[f]['key']: {'name': TP.FAMS[f]['nom'], 'forme': TP.FAMS[f]['forme'], 'alias': f} for f in TP.FAM_ORDER},
    'towers': [{'id': t, 'name': n, 'boss': 'boss_' + t} for t, n in TP.TOWERS],
    'refs': [{'mesh': ref1['mesh'], 'w': ref1['w']}, {'mesh': ref2['mesh'], 'w': ref2['w']}],
    'models': models,
}
json.dump(doc, open(os.path.join(OUT, 'towerpests_parts.json'), 'w'), indent=1)

# ---------------------------------------------------------------- Lua assembler (data embedded)
def lv(v):
    if v is None: return 'nil'
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, (int, float)): return repr(round(v, 4)) if isinstance(v, float) else str(v)
    if isinstance(v, str): return '"' + v.replace('"', '') + '"'
    if isinstance(v, list): return '{' + ', '.join(lv(x) for x in v) + '}'
    if isinstance(v, dict): return '{' + ', '.join(f'{k} = {lv(x)}' for k, x in v.items()) + '}'
    raise TypeError(v)

lines = []
for md in models:
    ps = []
    for p in md['parts']:
        ps.append({'name': p['name'], 'parent': p['parent'], 'pivot': p['pivot'], 'motion': p['motion'], 'meshes': p['meshes']})
    meshk = {mm['mesh']: mm['kind'] for mm in md['meshes']}
    lines.append('\t{ id = %s, kind = %s, name = %s, names = %s, family = %s, variant = %s, tower = %s, offset = %s, bob = %s, colours = %s, tris = %d,\n\t\tmeshKind = %s,\n\t\tparts = %s },' % (
        lv(md['id']), lv(md['kind']), lv(md['name']), lv(md['names']), lv(md['family']), lv(md['variant']), lv(md['tower']), lv(md['offset']),
        lv(md['bob']), lv(md['colours']), md['tris'], '{' + ', '.join(f'["{k}"] = "{v}"' for k, v in meshk.items()) + '}', lv(ps)))
tmpl = open(os.path.join(HERE, 'TowerPestAssemble_template.lua'), encoding='utf8').read()
lua = tmpl.replace('--@@VERSION@@', lv(tag)).replace('--@@REFS@@', '{ { %s, Vector3.new(%s) }, { %s, Vector3.new(%s) } }' % (
    lv(ref1['mesh']), ', '.join(str(x) for x in ref1['w']), lv(ref2['mesh']), ', '.join(str(x) for x in ref2['w']))).replace('--@@DATA@@', '\n'.join(lines))
open(os.path.join(OUT, 'TowerPestAssemble.lua'), 'w', encoding='utf8').write(lua)

bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'towerpests.blend'))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f'towerpests_{tag}.fbx'), use_selection=True, object_types={'MESH'},
                         mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                         use_custom_props=False, path_mode='STRIP')
print('TOTAL meshes', sum(len(m['meshes']) for m in models), 'tris', sum(m['tris'] for m in models))
print('DONE')
