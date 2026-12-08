import bpy, bmesh, math
from mathutils import Vector

def P(x, y, z):  # roblox (x left, y up, z front) -> blender
    return Vector((x, -z, y))

class Part:
    def __init__(self, name, paired=False, sidename=''):
        self.name, self.paired, self.sidename = name, paired, sidename
        self.pieces = []
    def add(self, kind, pc, side=None):
        if isinstance(pc, list) and pc and isinstance(pc[0], dict):
            for q in pc: self.add(kind, q, side)
            return
        if not isinstance(pc, dict): pc = H(pc)
        self.pieces.append((side, kind, pc))
    def sym(self, kind, pc):
        if isinstance(pc, list) and pc and isinstance(pc[0], dict):
            for q in pc: self.sym(kind, q)
            return
        if not isinstance(pc, dict): pc = H(pc)
        self.add(kind, pc); self.add(kind, mirror(pc))

def H(pts, bw=0.016, ops=None, ang=20, seg=2):
    return {'pts': [tuple(p) for p in pts], 'ops': ops or [], 'bw': bw, 'ang': ang, 'seg': seg}
def R(verts, faces, bw=0.0, ang=40, seg=2, ops=None):
    return {'raw': ([tuple(v) for v in verts], [tuple(f) for f in faces]), 'ops': ops or [], 'bw': bw, 'ang': ang, 'seg': seg}

def mirror(pc):
    q = dict(pc)
    if 'pts' in pc:
        q['pts'] = [(-p[0], p[1], p[2]) for p in pc['pts']]
    else:
        v, f = pc['raw']
        q['raw'] = ([(-p[0], p[1], p[2]) for p in v], [tuple(reversed(ff)) for ff in f])
    q['ops'] = [(o[0], (-o[1][0], o[1][1], o[1][2])) + tuple(o[2:]) for o in pc['ops']]
    return q

# ---------------- generators (roblox coords) ----------------
def bx(x0, x1, y0, y1, z0, z1):
    return [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]

def tb(y0, y1, bot, top):
    return [(x, y, z) for (y, r) in ((y0, bot), (y1, top)) for x in r[:2] for z in r[2:]]

def _oct(x0, x1, z0, z1, c):
    return [(x0 + c, z0), (x1 - c, z0), (x1, z0 + c), (x1, z1 - c), (x1 - c, z1), (x0 + c, z1), (x0, z1 - c), (x0, z0 + c)]

def ob(y0, y1, bot, top, c=0.06, ct=None):
    ct = c if ct is None else ct
    return [(x, y0, z) for (x, z) in _oct(*bot, c)] + [(x, y1, z) for (x, z) in _oct(*top, ct)]

def _inset(poly, d):
    if not d: return list(poly)
    cx = sum(p[0] for p in poly) / len(poly); cy = sum(p[1] for p in poly) / len(poly)
    out = []
    for (u, v) in poly:
        du, dv = u - cx, v - cy; L = math.hypot(du, dv) or 1
        out.append((u - du / L * d, v - dv / L * d))
    return out

def _f(z, u, v):
    return z(u, v) if callable(z) else z

def slz(poly, zb, zf, ins=0.0):
    """2D poly (x,y) extruded along z from zb (back) to zf (front, inset)"""
    return [(u, v, _f(zb, u, v)) for (u, v) in poly] + [(u, v, _f(zf, u, v)) for (u, v) in _inset(poly, ins)]

def slx(poly, xi, xo, ins=0.0):
    """2D poly (z,y) extruded along x from xi (inner) to xo (outer, inset)"""
    return [(_f(xi, u, v), v, u) for (u, v) in poly] + [(_f(xo, u, v), v, u) for (u, v) in _inset(poly, ins)]

def sly(poly, yb, yt, ins=0.0):
    """2D poly (x,z) extruded along y from yb to yt (top inset)"""
    return [(u, _f(yb, u, v), v) for (u, v) in poly] + [(u, _f(yt, u, v), v) for (u, v) in _inset(poly, ins)]

def cyl(c, axis, r, h, seg=14, r2=None, rot=0.0):
    r2 = r if r2 is None else r2
    pts = []
    for i in range(seg):
        a = 2 * math.pi * (i + 0.5) / seg + rot
        ca, sa = math.cos(a), math.sin(a)
        for (t, rr) in ((-h / 2, r), (h / 2, r2)):
            if axis == 'x': pts.append((c[0] + t, c[1] + rr * ca, c[2] + rr * sa))
            elif axis == 'y': pts.append((c[0] + rr * ca, c[1] + t, c[2] + rr * sa))
            else: pts.append((c[0] + rr * ca, c[1] + rr * sa, c[2] + t))
    return pts

def C(c, axis, r, h, seg=14, r2=None, bw=0.012, rot=0.0):
    return H(cyl(c, axis, r, h, seg, r2, rot), bw=bw, ang=50)

def cyl_between(a, b, r, seg=10, r2=None):
    a, b = Vector(a), Vector(b); d = (b - a); L = d.length; d.normalize()
    u = d.cross(Vector((0, 1, 0)))
    if u.length < 1e-3: u = d.cross(Vector((1, 0, 0)))
    u.normalize(); w = d.cross(u)
    r2 = r if r2 is None else r2
    pts = []
    for i in range(seg):
        t = 2 * math.pi * (i + .5) / seg
        o = u * math.cos(t) + w * math.sin(t)
        pts.append(tuple(a + o * r)); pts.append(tuple(b + o * r2))
    return pts

def piston(a, b, r, bw=0.008):
    """returns (dark sleeve, body rod) pieces"""
    a, b = Vector(a), Vector(b); m = a.lerp(b, 0.55)
    return H(cyl_between(a, m, r, 10), bw=bw, ang=50), H(cyl_between(m - (b - a) * 0.05, b, r * 0.55, 8), bw=bw * 0.6, ang=50)

def strip(a, b, w, t, up=(0, 1, 0)):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized(); u = Vector(up)
    side = d.cross(u)
    if side.length < 1e-4: side = d.cross(Vector((1, 0, 0)))
    side.normalize(); nrm = side.cross(d).normalized()
    return [tuple(p + side * s + nrm * k) for p in (a, b) for s in (-w / 2, w / 2) for k in (-t / 2, t / 2)]

def plate3(poly3, n, t0, t1, ins=0.0):
    """3D polygon offset along normal n by t0..t1; top face (t1) inset"""
    if n is None:
        a, b, c = Vector(poly3[0]), Vector(poly3[1]), Vector(poly3[2]); n = (b - a).cross(c - a)
    n = Vector(n).normalized()
    cen = sum((Vector(p) for p in poly3), Vector()) / len(poly3)
    out = []
    for p in poly3:
        v = Vector(p); out.append(tuple(v + n * t0))
    for p in poly3:
        v = Vector(p); dd = (cen - v)
        if ins and dd.length > 1e-6: v = v + dd.normalized() * ins
        out.append(tuple(v + n * t1))
    return out

def lathe(c, axis, profile, seg=16, rot=0.0):
    """profile [(r, d)] closed loop; revolve around axis through c"""
    verts, faces = [], []
    n = len(profile)
    for i in range(seg):
        a = 2 * math.pi * i / seg + rot
        ca, sa = math.cos(a), math.sin(a)
        for (r, d) in profile:
            if axis == 'z': verts.append((c[0] + r * ca, c[1] + r * sa, c[2] + d))
            elif axis == 'y': verts.append((c[0] + r * ca, c[1] + d, c[2] + r * sa))
            else: verts.append((c[0] + d, c[1] + r * ca, c[2] + r * sa))
    for i in range(seg):
        j = (i + 1) % seg
        for k in range(n):
            k2 = (k + 1) % n
            faces.append((i * n + k, j * n + k, j * n + k2, i * n + k2))
    return verts, faces

def L(c, axis, profile, seg=16, rot=0.0, bw=0.01, ang=40):
    v, f = lathe(c, axis, profile, seg, rot)
    return R(v, f, bw=bw, ang=ang)

def bolt(c, axis, r=0.022, h=0.025):
    return H(cyl(c, axis, r, h, 6), bw=0.005, ang=50, seg=1)

# ---------------- build ----------------
def _apply_ops(bm, ops):
    for op in ops:
        kind = op[0]
        d = P(*op[1]).normalized()
        bm.faces.ensure_lookup_table()
        best = max(bm.faces, key=lambda f: (f.normal.dot(d) > 0.9) * f.calc_area() + f.normal.dot(d) * 1e-3)
        if kind == 'inset':  # ('inset', dir, thickness, depth)  depth>0 raises, <0 recesses
            r = bmesh.ops.inset_individual(bm, faces=[best], thickness=op[2], depth=op[3], use_even_offset=True)
        elif kind == 'groove':  # ('groove', dir, margin, width, depth)
            bmesh.ops.inset_individual(bm, faces=[best], thickness=op[2], depth=0, use_even_offset=True)
            bmesh.ops.inset_individual(bm, faces=[best], thickness=op[3] * 0.5, depth=-op[4], use_even_offset=True)
            bmesh.ops.inset_individual(bm, faces=[best], thickness=op[3] * 0.5, depth=op[4], use_even_offset=True)
        elif kind == 'inset2':  # double inset: frame + recess + raised core
            bmesh.ops.inset_individual(bm, faces=[best], thickness=op[2], depth=op[3], use_even_offset=True)
            bmesh.ops.inset_individual(bm, faces=[best], thickness=op[4], depth=op[5], use_even_offset=True)

def piece_mesh(pc, name='tmp'):
    bm = bmesh.new()
    if 'pts' in pc:
        vs = [bm.verts.new(P(*p)) for p in pc['pts']]
        res = bmesh.ops.convex_hull(bm, input=vs)
        rm = [v for v in res.get('geom_interior', []) + res.get('geom_unused', []) if isinstance(v, bmesh.types.BMVert)]
        if rm: bmesh.ops.delete(bm, geom=list(set(rm)), context='VERTS')
    else:
        v, f = pc['raw']
        vv = [bm.verts.new(P(*p)) for p in v]
        for ff in f: bm.faces.new([vv[i] for i in ff])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if 'pts' in pc:
        bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(0.5), verts=bm.verts, edges=bm.edges)
    if pc['bw'] > 0:
        ang = math.radians(pc['ang'])
        edges = [e for e in bm.edges if e.is_manifold and e.calc_face_angle(0) > ang]
        if edges:
            bmesh.ops.bevel(bm, geom=edges, offset=pc['bw'], offset_type='OFFSET', profile_type='SUPERELLIPSE',
                            segments=(1 if pc['bw'] <= 0.0105 else pc['seg']), profile=0.5, affect='EDGES', clamp_overlap=True,
                            miter_outer='ARC', harden_normals=False)
    _apply_ops(bm, pc['ops'])
    for e in bm.edges:
        if e.is_manifold and e.calc_face_angle(0) > math.radians(70): e.smooth = False
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    return me

def build_object(name, pcs, smooth=True):
    bm = bmesh.new()
    for pc in pcs:
        me = piece_mesh(pc)
        bm.from_mesh(me); bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons: p.use_smooth = smooth
    if smooth:
        w = ob.modifiers.new('wn', 'WEIGHTED_NORMAL'); w.keep_sharp = True; w.weight = 100; w.mode = 'FACE_AREA'
    t = ob.modifiers.new('tri', 'TRIANGULATE'); t.keep_custom_normals = True
    dg = bpy.context.evaluated_depsgraph_get()
    me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    ob.modifiers.clear(); old = ob.data; ob.data = me2; bpy.data.meshes.remove(old); me2.name = name
    return ob

def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)

def realize(part):
    groups = {}
    for side, kind, pc in part.pieces:
        if part.paired and side is None:
            for sd in ('L', 'R'):
                groups.setdefault((sd, kind), []).append(pc if sd == 'L' else mirror(pc))
        else:
            groups.setdefault((side, kind), []).append(pc)
    out = []
    for (side, kind), pl in sorted(groups.items(), key=lambda kv: (str(kv[0][0]), kv[0][1])):
        seg = part.name + '_' + (part.sidename + side + '_' if side else '') + kind
        ob = build_object(seg, pl, smooth=kind in ('Body', 'Dark', 'Accent'))
        ob['kind'] = kind; ob['side'] = side or ''; ob['part'] = part.name
        out.append(ob)
    return out
