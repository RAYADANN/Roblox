# blender -b --factory-startup -P build_pests.py -- <tag>  -> out/pests_<tag>.fbx, pests.blend, parts.json, pest_palette.png, pest_emissive.png
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
sys.path.insert(1, os.path.normpath(os.path.join(HERE, '..', '..', 'themes', 'src')))
import bpy
from mathutils import Vector
import lib6
from tlib import make
import pests
OUT = os.path.join(HERE, '..', 'out'); os.makedirs(OUT, exist_ok=True)
SC = lib6.SC
BOSS_SP, MIN_Z = 44.0, 30.0
FI = {f: i for i, f in enumerate(pests.ORDER)}
# palette 128x64, 8x4 cells of 16 px
def cell(kind, fam):
    if kind == 'Body': return (0, 0)
    if kind == 'Glow': return (1, 0)
    if kind == 'Dark': return (2, 0)
    if kind == 'Glow2': return (3, 0)
    return (FI[fam], {'Body2': 1, 'Body3': 2, 'Eyes': 3}[kind])

bpy.ops.wm.read_factory_settings(use_empty=True)
info = []

def stats(o):
    vs = [v.co for v in o.data.vertices]
    mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    c = (mn + mx) / 2; s = mx - mn
    return [c.x / SC, c.z / SC, -c.y / SC], [s.x / SC, s.z / SC, s.y / SC]

def place(o, off):
    o.location = Vector((off[0] * SC, -off[2] * SC, off[1] * SC))
    bpy.context.view_layer.update()
    me = o.data; me.transform(o.matrix_basis); o.matrix_basis.identity()

summary = {}
for i, fam in enumerate(pests.ORDER):
    p, g = make(f'PB_{fam}_boss')
    pests.BOSS[fam](g)
    objs = lib6.realize(p)
    tri = sum(len(o.data.polygons) for o in objs)
    for o in objs:
        c, s = stats(o)
        info.append({'name': o.name, 'fam': fam, 'model': 'boss', 'kind': o['kind'], 'c': c, 's': s, 'tris': len(o.data.polygons)})
        place(o, (i * BOSS_SP, 0, 0))
    summary[fam] = {'boss_faces': tri, 'parts': len(objs)}
    p, g = make(f'PM_{fam}_minion')
    pests.MINION[fam](g)
    objs = lib6.realize(p)
    for o in objs:
        cu, cv = cell(o['kind'], fam)
        uv = o.data.uv_layers[0]
        for l in uv.data:
            l.uv = ((cu + 0.5) / 8, 1 - (cv + 0.5) / 4)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    m = bpy.context.view_layer.objects.active
    m.name = f'PM_{fam}_minion'; m.data.name = m.name
    c, s = stats(m)
    info.append({'name': m.name, 'fam': fam, 'model': 'minion', 'kind': 'Palette', 'c': c, 's': s, 'tris': len(m.data.polygons)})
    summary[fam]['minion_faces'] = len(m.data.polygons); summary[fam]['minion_size'] = [round(x, 2) for x in s]
    place(m, (i * BOSS_SP, 0, MIN_Z))
for fam in pests.ORDER:
    r = 0
    for q in info:
        if q['fam'] == fam and q['model'] == 'boss':
            c, s = Vector(q['c']), Vector(q['s'])
            for sx in (-1, 1):
                for sy in (-1, 1):
                    for sz in (-1, 1):
                        r = max(r, (c + Vector((sx * s.x, sy * s.y, sz * s.z)) / 2).length)
    summary[fam]['boss_radius'] = round(r, 2)
print('SUMMARY', json.dumps(summary))
json.dump({'parts': info, 'boss_sp': BOSS_SP, 'min_z': MIN_Z, 'summary': summary}, open(os.path.join(OUT, 'parts.json'), 'w'), indent=1)
W_, H_, C = 128, 64, 16
col = [0.0] * (W_ * H_ * 4); em = [0.0] * (W_ * H_ * 4)
def fill(buf, cx, cy, rgba):
    for yy in range(cy * C, cy * C + C):
        row = H_ - 1 - yy
        for xx in range(cx * C, cx * C + C):
            k = (row * W_ + xx) * 4
            buf[k:k + 4] = rgba
for x in range(8):
    for y in range(4):
        fill(col, x, y, (0.16, 0.16, 0.18, 1)); fill(em, x, y, (0, 0, 0, 1))
fill(col, 0, 0, (1, 1, 1, 0)); fill(col, 1, 0, (1, 1, 1, 0)); fill(em, 1, 0, (1, 1, 1, 1))
fill(col, 2, 0, (*pests.DARK, 1)); fill(col, 3, 0, (1, 1, 1, 1)); fill(em, 3, 0, (1, 1, 1, 1))
for fam, i in FI.items():
    b2, b3, ey = (pests.hexrgb(h) for h in pests.PAL[fam])
    fill(col, i, 1, (*b2, 1)); fill(col, i, 2, (*b3, 1)); fill(col, i, 3, (*ey, 1)); fill(em, i, 3, (1, 1, 1, 1))
for name, buf in (('pest_palette', col), ('pest_emissive', em)):
    im = bpy.data.images.new(name, W_, H_, alpha=True)
    im.colorspace_settings.name = 'Non-Color'
    im.pixels.foreach_set(buf)
    im.filepath_raw = os.path.join(OUT, name + '.png'); im.file_format = 'PNG'; im.save()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'pests.blend'))
bpy.ops.object.select_all(action='SELECT')
tag = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'v1'
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, f'pests_{tag}.fbx'), use_selection=True, object_types={'MESH'},
                         mesh_smooth_type='OFF', use_mesh_modifiers=False, axis_forward='-Z', axis_up='Y',
                         apply_scale_options='FBX_SCALE_NONE', bake_space_transform=False, add_leaf_bones=False,
                         use_custom_props=False, path_mode='STRIP')
print('DONE')
