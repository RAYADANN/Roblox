import bpy, bmesh, math, numpy as np
from mathutils import Vector, Euler, Matrix

# ---------- palette (shared rules) ----------
PAL = {
    'body':  (0.66, 0.68, 0.71),
    'body2': (0.50, 0.53, 0.57),
    'graph': (0.030, 0.034, 0.042),
    'graph2':(0.07, 0.075, 0.09),
}
ACC = {'common': (0.02, 0.32, 1.0), 'legend': (1.0, 0.24, 0.015)}

_mats = {}
def mat(name, col=None, rough=0.45, metal=0.0, emit=0.0, ecol=None, coat=0.0):
    if name in _mats: return _mats[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*col, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    if coat: b.inputs['Coat Weight'].default_value = coat; b.inputs['Coat Roughness'].default_value = 0.15
    if emit:
        b.inputs['Emission Color'].default_value = (*(ecol or col), 1)
        b.inputs['Emission Strength'].default_value = emit
    _mats[name] = m
    return m

def palette(rar):
    a = ACC[rar]
    lite = tuple(min(1, c * 0.35 + 0.65) for c in a)
    return {
        'B': mat('body', PAL['body'], 0.42, coat=0.3),
        'B2': mat('body2', PAL['body2'], 0.5),
        'G': mat('graph', PAL['graph'], 0.55, 0.2),
        'G2': mat('graph2', PAL['graph2'], 0.45, 0.3),
        'A': mat('acc_' + rar, tuple(c * 0.8 for c in a), 0.38, coat=0.3),
        'E': mat('glow_' + rar, a, 0.3, emit=7.0, ecol=a),
        'EW': mat('glowhot_' + rar, (1, 1, 1), 0.3, emit=14.0, ecol=lite),
    }

# ---------- primitive spec ----------
class P:
    """oriented, optionally tapered box. size=(sx,sy,sz); taper=(tx,ty) scale of the top (+z local) face;
    shift=(dx,dy) offset of the top face (local units); rot euler degrees."""
    def __init__(s, c, size, m, rot=(0, 0, 0), taper=(1, 1), shift=(0, 0), bevel=None, tag=''):
        s.c = Vector(c); s.size = Vector(size); s.m = m; s.rot = rot
        s.taper = taper; s.shift = shift; s.bevel = bevel; s.tag = tag

def mirror(p):
    c = Vector((-p.c.x, p.c.y, p.c.z))
    r = (p.rot[0], -p.rot[1], -p.rot[2])
    return P(c, p.size, p.m, r, p.taper, (-p.shift[0], p.shift[1]), p.bevel, p.tag)

def M(lst, *a, **k):
    p = P(*a, **k); lst.append(p); lst.append(mirror(p)); return p
def S(lst, *a, **k):
    p = P(*a, **k); lst.append(p); return p

def rotm(p):
    return Euler([math.radians(v) for v in p.rot], 'XYZ').to_matrix()

def prim_verts(p):
    sx, sy, sz = p.size / 2
    out = []
    for z in (-1, 1):
        t = (z + 1) / 2
        tx = 1 + (p.taper[0] - 1) * t; ty = 1 + (p.taper[1] - 1) * t
        dx = p.shift[0] * t; dy = p.shift[1] * t
        for y in (-1, 1):
            for x in (-1, 1):
                out.append(Vector((x * sx * tx + dx, y * sy * ty + dy, z * sz)))
    R = rotm(p)
    return [R @ v + p.c for v in out]

# ---------- mesh build (toy / lowpoly) ----------
def build_mesh(prims, name='robot', default_bevel=0.05, segs=3, flat=False, offset=(0, 0, 0)):
    coll = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(coll)
    off = Vector(offset)
    for i, p in enumerate(prims):
        vs = prim_verts(p)
        me = bpy.data.meshes.new(f'{name}_{i}')
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        me.from_pydata([v + off for v in vs], [], faces); me.update()
        ob = bpy.data.objects.new(f'{name}_{i}', me); coll.objects.link(ob)
        ob.data.materials.append(p.m)
        bw = default_bevel if p.bevel is None else p.bevel
        mn = min(p.size) * min(1, p.taper[0], p.taper[1])
        bw = min(bw, mn * 0.3) if mn > 0 else 0
        if bw > 0.001:
            md = ob.modifiers.new('bev', 'BEVEL'); md.width = bw; md.segments = segs
            md.limit_method = 'ANGLE'; md.harden_normals = not flat
            if segs > 1: md.profile = 0.6
        for poly in me.polygons: poly.use_smooth = not flat
    return coll

# ---------- voxel build ----------
def voxelize(prims, v=0.1, offset=(0, 0, 0), jitter_mats=None, seed=1, gap=0.9, bev=0.18):
    """rasterize prims into a voxel grid; later prims override earlier. returns one object."""
    rng = np.random.default_rng(seed)
    allv = [w for p in prims for w in prim_verts(p)]
    lo = np.array([min(w[i] for w in allv) for i in range(3)]) - v
    hi = np.array([max(w[i] for w in allv) for i in range(3)]) + v
    dims = np.ceil((hi - lo) / v).astype(int)
    grid = np.full(dims, -1, dtype=np.int32)
    mats = []
    for p in prims:
        if p.m not in mats: mats.append(p.m)
        mi = mats.index(p.m)
        vs = np.array([list(w) for w in prim_verts(p)])
        a = np.floor((vs.min(0) - lo) / v).astype(int); b = np.ceil((vs.max(0) - lo) / v).astype(int)
        a = np.clip(a, 0, dims - 1); b = np.clip(b, 0, dims)
        ii, jj, kk = np.meshgrid(*[np.arange(a[d], b[d]) for d in range(3)], indexing='ij')
        pts = lo + (np.stack([ii, jj, kk], -1) + 0.5) * v
        R = np.array(rotm(p)); loc = (pts - np.array(p.c)) @ R  # world->local (R orthonormal)
        sx, sy, sz = np.array(p.size) / 2
        t = np.clip((loc[..., 2] / sz + 1) / 2, 0, 1)
        tx = 1 + (p.taper[0] - 1) * t; ty = 1 + (p.taper[1] - 1) * t
        inside = (np.abs(loc[..., 2]) <= sz) & (np.abs(loc[..., 0] - p.shift[0] * t) <= sx * tx) & \
                 (np.abs(loc[..., 1] - p.shift[1] * t) <= sy * ty)
        sub = grid[a[0]:b[0], a[1]:b[1], a[2]:b[2]]
        sub[inside] = mi
    occ = grid >= 0
    pad = np.pad(occ, 1)
    surf = occ & ~(pad[2:, 1:-1, 1:-1] & pad[:-2, 1:-1, 1:-1] & pad[1:-1, 2:, 1:-1] &
                   pad[1:-1, :-2, 1:-1] & pad[1:-1, 1:-1, 2:] & pad[1:-1, 1:-1, :-2])
    idx = np.argwhere(surf)
    # template bevelled cube
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=v * gap)
    bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=v * gap * bev, segments=1, affect='EDGES')
    tv = np.array([list(x.co) for x in bm.verts]); tf = [[x.index for x in f.verts] for f in bm.faces]; bm.free()
    nv = len(tv)
    centers = lo + (idx + 0.5) * v + np.array(offset)
    verts = (centers[:, None, :] + tv[None]).reshape(-1, 3)
    me = bpy.data.meshes.new('vox')
    faces = [[f + n * nv for f in face] for n in range(len(idx)) for face in tf]
    me.from_pydata(verts.tolist(), [], faces)
    # materials (+ jitter shade variants)
    allm = list(mats)
    jit = {}
    if jitter_mats:
        for m, m2 in jitter_mats.items():
            if m in allm:
                if m2 not in allm: allm.append(m2)
                jit[allm.index(m)] = allm.index(m2)
    for m in allm: me.materials.append(m)
    mids = grid[idx[:, 0], idx[:, 1], idx[:, 2]].copy()
    r = rng.random(len(mids))
    for k, k2 in jit.items():
        mids[(mids == k) & (r < 0.22)] = k2
    fm = np.repeat(mids, len(tf))
    me.polygons.foreach_set('material_index', fm.astype(np.int32))
    me.update()
    ob = bpy.data.objects.new('vox', me); bpy.context.scene.collection.objects.link(ob)
    print('voxels', len(idx))
    return ob

# ---------- stage ----------
def stage(res=(1600, 1000), samples=40, cam_loc=(5.2, -14.5, 4.6), target=(0, 0, 2.45), lens=50, floor=True):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = True
    sc.cycles.device = 'CPU'
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.render.film_transparent = False
    cam = bpy.data.cameras.new('cam'); cam.lens = lens
    co = bpy.data.objects.new('cam', cam); sc.collection.objects.link(co); sc.camera = co
    co.location = cam_loc
    d = Vector(target) - Vector(cam_loc); co.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    # world
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (0.11, 0.12, 0.14, 1); bg.inputs[1].default_value = 0.35
    if floor:
        # cyclorama: floor + curved back wall
        bm = bmesh.new()
        prof = [(-12, 0)] + [(6 + 4 * math.sin(a), 4 - 4 * math.cos(a)) for a in np.linspace(0, math.pi / 2, 12)] + [(10, 14)]
        W = 24
        rows = []
        for (y, z) in prof:
            rows.append([bm.verts.new((x, y, z)) for x in (-W, W)])
        for r0, r1 in zip(rows, rows[1:]):
            bm.faces.new((r0[0], r0[1], r1[1], r1[0]))
        me = bpy.data.meshes.new('cyc'); bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = True
        ob = bpy.data.objects.new('cyc', me); sc.collection.objects.link(ob)
        ob.data.materials.append(mat('cyc', (0.16, 0.17, 0.19), 0.7))
    def area(name, loc, size, energy, col, tgt=(0, 0, 2.2)):
        L = bpy.data.lights.new(name, 'AREA'); L.size = size; L.energy = energy; L.color = col
        o = bpy.data.objects.new(name, L); sc.collection.objects.link(o); o.location = loc
        o.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    area('key', (-7, -8, 9), 4, 2300, (1.0, 0.93, 0.84))
    area('fill', (9, -7, 3), 6, 380, (0.75, 0.85, 1.0))
    area('rimL', (-6, 7, 6), 3, 1800, (0.7, 0.85, 1.0))
    area('rimR', (7, 6, 5), 3, 1400, (0.8, 0.9, 1.0))
    return co

def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
