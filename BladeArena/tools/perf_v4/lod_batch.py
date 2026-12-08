# perf v4: LOD скинов ножей с подбором бюджета по картинке.
# Для каждого FBX: рендер оригинала плиткой 150 px; бюджеты TARGETS по очереди — децимация (lod_make.build) +
# рендер того же кадра; берём первый бюджет, где отличие от оригинала ниже порога. Экспорт FBX + картинки сравнения.
import bpy, bmesh, sys, os, json, mathutils, statistics
import numpy as np
from PIL import Image
args = sys.argv[sys.argv.index('--')+1:]
OUT = args[0]; files = args[1:]
TARGETS = [1500, 2000, 2500, 3000, 3500, 4000]
PX = 150
KEEP = 120
THRESH = float(os.environ.get('LOD_THRESH', '0.05'))

def load(src):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=src)
def ntris(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)
def wbox(objs):
    mn = mathutils.Vector((1e9,)*3); mx = -mn
    for o in objs:
        for c in o.bound_box:
            w = o.matrix_world @ mathutils.Vector(c); mn = mathutils.Vector(map(min, mn, w)); mx = mathutils.Vector(map(max, mx, w))
    return mn, mx
def split_uv_islands(o):
    if not o.data.uv_layers: return
    bm = bmesh.new(); bm.from_mesh(o.data); uv = bm.loops.layers.uv.active; seam = []
    for e in bm.edges:
        if len(e.link_faces) != 2: continue
        f1, f2 = e.link_faces
        a = {l.vert.index: l[uv].uv.copy() for l in f1.loops if l.vert in e.verts}
        b = {l.vert.index: l[uv].uv.copy() for l in f2.loops if l.vert in e.verts}
        if any((a[k] - b[k]).length > 1e-5 for k in a): seam.append(e)
    bmesh.ops.split_edges(bm, edges=seam); bm.to_mesh(o.data); bm.free()
def weld(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); bm.to_mesh(o.data); bm.free()
def decimate(o, r):
    split_uv_islands(o)
    mod = o.modifiers.new('LOD', 'DECIMATE'); mod.decimate_type = 'COLLAPSE'; mod.ratio = r; mod.use_collapse_triangulate = True
    with bpy.context.temp_override(object=o, active_object=o):
        bpy.ops.object.modifier_apply(modifier='LOD')
    weld(o)

def build(target):
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    before = {o.name: ntris(o) for o in meshes}
    outlines = {o for o in meshes if 'Outline' in o.name and o.parent and o.parent.type == 'MESH'}
    base_of = {o: o.parent for o in outlines}
    has_ol = set(base_of.values())
    thick = {}
    for ol, p in base_of.items():
        a0, a1 = wbox([ol]); b0, b1 = wbox([p])
        d = [((a1[k] - a0[k]) - (b1[k] - b0[k])) / 2 for k in range(3)]
        thick[ol.name] = max(statistics.median(d), 0.0002)
    small = big = 0
    for o in meshes:
        if o in outlines: continue
        c = before[o.name] * (2 if o in has_ol else 1)
        if before[o.name] <= KEEP: small += c
        else: big += c
    ratio = 1.0 if big == 0 else max(0.05, min(1.0, (target - small) / big))
    for o in meshes:
        if o in outlines: continue
        if before[o.name] > KEEP and ratio < 1:
            decimate(o, max(ratio, 40 / before[o.name]))
    for ol, p in base_of.items():
        if ratio >= 1 or (before[p.name] <= KEEP): continue
        t = thick[ol.name]
        bm = bmesh.new(); bm.from_mesh(p.data)
        bm.transform(ol.matrix_world.inverted() @ p.matrix_world); bm.normal_update()
        sc = ol.matrix_world.to_scale(); s = (abs(sc.x) + abs(sc.y) + abs(sc.z)) / 3
        for v in bm.verts: v.co += v.normal * (t / s)
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
        me = bpy.data.meshes.new(ol.data.name + '_lod'); bm.to_mesh(me); bm.free()
        while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
        me.materials.clear()
        for mat in ol.data.materials: me.materials.append(mat)
        for poly in me.polygons: poly.material_index = 0
        d0 = ol.dimensions.copy(); orig = ol.data
        ol.data = me
        bpy.context.view_layer.update()
        # обводка покрывает только часть детали (PlasmaStaff, корона Chandelier) — новая оболочка не подходит:
        # возвращаем исходную и децимируем её саму
        if (d0.normalized() - ol.dimensions.normalized()).length > 0.08:
            ol.data = orig
            if before[ol.name] > KEEP: decimate(ol, max(ratio, 40 / before[ol.name]))
    after = {o.name: ntris(o) for o in meshes}
    return sum(before.values()), sum(after.values()), ratio, {k: [before[k], after[k]] for k in before}

def render_setup():
    # материалы для превью: обводка — inverted hull (задние грани прозрачные), Glow/Gem — свечение
    for m in bpy.data.materials:
        if 'Outline' in m.name:
            m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
            o = nt.nodes.new('ShaderNodeOutputMaterial'); mix = nt.nodes.new('ShaderNodeMixShader')
            g = nt.nodes.new('ShaderNodeNewGeometry'); tr = nt.nodes.new('ShaderNodeBsdfTransparent'); em = nt.nodes.new('ShaderNodeEmission')
            em.inputs[0].default_value = (0.02, 0.015, 0.04, 1)
            nt.links.new(g.outputs['Backfacing'], mix.inputs[0]); nt.links.new(em.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2])
            nt.links.new(mix.outputs[0], o.inputs[0])
        elif ('Glow' in m.name or 'Gem' in m.name) and not any(n.type == 'TEX_IMAGE' for n in (m.node_tree.nodes if m.use_nodes else [])):
            col = tuple(m.diffuse_color)
            m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
            o = nt.nodes.new('ShaderNodeOutputMaterial'); em = nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = col; em.inputs[1].default_value = 2
            nt.links.new(em.outputs[0], o.inputs[0])

def render(outp, frame=None):
    s = bpy.context.scene
    objs = [o for o in bpy.data.objects if o.type == 'MESH']
    if frame is None:
        mn, mx = wbox(objs); ctr = (mn + mx) / 2; size = mx - mn
        thin = min(range(3), key=lambda k: size[k]); ax = [k for k in range(3) if k != thin]
        la = max(ax, key=lambda k: size[k]); sa = min(ax, key=lambda k: size[k])
        frame = (tuple(ctr), tuple(size), thin, la, sa)
    ctr, size, thin, la, sa = frame
    ctr = mathutils.Vector(ctr)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); s.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    d = mathutils.Vector((0,0,0)); d[thin] = 1
    y = mathutils.Vector((0,0,0)); y[la] = 1; x = y.cross(d)
    cam.matrix_world = mathutils.Matrix(((x[0], y[0], d[0], ctr[0] + d[0]*2), (x[1], y[1], d[1], ctr[1] + d[1]*2), (x[2], y[2], d[2], ctr[2] + d[2]*2), (0,0,0,1)))
    cam.data.ortho_scale = size[la] * 1.06
    s.camera = cam
    if 'sun' not in bpy.data.objects:
        sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sun.data.energy = 3; s.collection.objects.link(sun)
        sun.rotation_euler = (0.6, 0.4, 0.3)
        w = bpy.data.worlds.new('w'); w.use_nodes = True
        w.node_tree.nodes['Background'].inputs[0].default_value = (0.08,0.09,0.13,1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.2
        s.world = w
    s.render.engine = 'CYCLES'; s.cycles.samples = 32; s.cycles.device = 'CPU'; s.cycles.seed = 1; s.cycles.use_denoising = False
    s.render.resolution_y = PX; s.render.resolution_x = max(16, int(PX * size[sa] / size[la] + 0.5) + 8)
    s.render.filepath = outp
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    return frame

def diff(a, b):
    A = np.asarray(Image.open(a).convert('RGB'), dtype=np.float32); B = np.asarray(Image.open(b).convert('RGB'), dtype=np.float32)
    bg = np.array([A[0,0]]); fg = (np.abs(A - bg).sum(-1) > 12) | (np.abs(B - bg).sum(-1) > 12)
    d = np.abs(A - B).max(-1)
    return float((d[fg] > 48).mean()) if fg.any() else 0.0

os.makedirs(OUT, exist_ok=True)
for src in files:
    name = os.path.splitext(os.path.basename(src))[0]
    try:
        load(src); render_setup()
        ref = f'{OUT}/{name}_ref.png'; frame = render(ref)
        chosen = None
        for T in TARGETS:
            load(src)
            b, a, r, parts = build(T)
            render_setup()
            p = f'{OUT}/{name}_{T}.png'; render(p, frame)
            dv = diff(ref, p)
            chosen = (T, b, a, r, parts, dv, p)
            if dv <= THRESH: break
        T, b, a, r, parts, dv, p = chosen
        # снова чистая сцена + выбранный бюджет → экспорт (материалы превью в экспорт не идут: embed=False, без текстур)
        load(src); build(T)
        for o in bpy.data.objects: o.select_set(True)
        bpy.ops.export_scene.fbx(filepath=f'{OUT}/{name}_LOD.fbx', use_selection=True, object_types={'MESH', 'EMPTY'},
            apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
            use_mesh_modifiers=True, path_mode='COPY', embed_textures=False, bake_anim=False,
            use_custom_props=True, axis_forward='-Z', axis_up='Y')
        ims = [Image.open(ref), Image.open(p)]
        c = Image.new('RGB', (ims[0].width * 2 + 6, ims[0].height), (0, 0, 0)); c.paste(ims[0], (0, 0)); c.paste(ims[1], (ims[0].width + 6, 0)); c.save(f'{OUT}/{name}_cmp.png')
        print('LODJSON', json.dumps({'name': name, 'target': T, 'before': b, 'after': a, 'ratio': round(r, 3), 'diff': round(dv, 4), 'parts': parts}), flush=True)
    except Exception as ex:
        import traceback; traceback.print_exc()
        print('LODJSON', json.dumps({'name': name, 'error': str(ex)}), flush=True)
