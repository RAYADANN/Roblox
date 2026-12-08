import bpy, bmesh, math
from mathutils import Vector

BV = 0.028  # unified bevel width (studs)

def P(x, y, z):
    # Roblox (x left, y up, z front) -> Blender (X, Y=-z, Z=y)
    return Vector((x, -z, y))

class Part:
    """Collects convex pieces: (group, kind, pts_roblox)."""
    def __init__(self, name, paired=False, sidename=''):
        self.name = name
        self.paired = paired
        self.sidename = sidename
        self.pieces = []
    def side_label(self, side):
        return self.sidename + side + '_'
    def sym(self, kind, pts):
        """add piece and its mirror (for unpaired symmetric parts)"""
        self.add(kind, pts)
        self.add(kind, mirror(pts))
    def add(self, kind, pts, side=None):
        self.pieces.append((side, kind, pts if isinstance(pts, dict) else [tuple(p) for p in pts]))

# ---------- primitive point generators (roblox coords) ----------
def box(x0, x1, y0, y1, z0, z1):
    return [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]

def tbox(y0, y1, bot, top):
    """bot/top = (x0,x1,z0,z1) rectangles at heights y0,y1"""
    pts = []
    for (y, r) in ((y0, bot), (y1, top)):
        for x in (r[0], r[1]):
            for z in (r[2], r[3]):
                pts.append((x, y, z))
    return pts

def zbox(z0, z1, back, front):
    """back/front = (x0,x1,y0,y1) rectangles at depths z0,z1"""
    pts = []
    for (z, r) in ((z0, back), (z1, front)):
        for x in (r[0], r[1]):
            for y in (r[2], r[3]):
                pts.append((x, y, z))
    return pts

def xbox(x0, x1, inner, outer):
    """inner/outer = (y0,y1,z0,z1) rectangles at x0,x1"""
    pts = []
    for (x, r) in ((x0, inner), (x1, outer)):
        for y in (r[0], r[1]):
            for z in (r[2], r[3]):
                pts.append((x, y, z))
    return pts

def cyl(c, axis, r, h, seg=14, r2=None):
    r2 = r if r2 is None else r2
    pts = []
    for i in range(seg):
        a = 2 * math.pi * (i + 0.5) / seg
        ca, sa = math.cos(a), math.sin(a)
        for (t, rr) in ((-h / 2, r), (h / 2, r2)):
            if axis == 'x':
                pts.append((c[0] + t, c[1] + rr * ca, c[2] + rr * sa))
            elif axis == 'y':
                pts.append((c[0] + rr * ca, c[1] + t, c[2] + rr * sa))
            else:
                pts.append((c[0] + rr * ca, c[1] + rr * sa, c[2] + t))
    return pts

def prism(poly, axis, a0, a1):
    """poly: list of 2D pts; axis 'z': poly in (x,y), extruded z a0..a1;
    axis 'x': poly in (z,y) extruded along x; axis 'y': poly in (x,z)"""
    pts = []
    for (u, v) in poly:
        for a in (a0, a1):
            if axis == 'z':
                pts.append((u, v, a))
            elif axis == 'x':
                pts.append((a, v, u))
            else:
                pts.append((u, a, v))
    return pts

def slab(poly3, n, t0, t1):
    """3D polygon offset along normal n by t0..t1 (for fins/plates in any plane)"""
    if n is None:
        a, b, c = Vector(poly3[0]), Vector(poly3[1]), Vector(poly3[2])
        n = (b - a).cross(c - a)
    n = Vector(n).normalized()
    pts = []
    for p in poly3:
        v = Vector(p)
        pts.append(tuple(v + n * t0))
        pts.append(tuple(v + n * t1))
    return pts

def strip(a, b, w, t, up=(0, 1, 0)):
    """thin box from a to b, width w along 'side', thickness t along 'up'-ish normal"""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = Vector(up)
    side = d.cross(u)
    if side.length < 1e-4:
        side = d.cross(Vector((1, 0, 0)))
    side.normalize()
    nrm = side.cross(d).normalized()
    pts = []
    for p in (a, b):
        for s in (-w / 2, w / 2):
            for k in (-t / 2, t / 2):
                pts.append(tuple(p + side * s + nrm * k))
    return pts

def ring(c, axis, rin, rout, d0, d1, seg=8, rot=0.0):
    """ring made of seg convex wedges; returns list of point lists"""
    out = []
    for i in range(seg):
        a0 = 2 * math.pi * i / seg + rot
        a1 = 2 * math.pi * (i + 1) / seg + rot
        pts = []
        for a in (a0, a1):
            for r in (rin, rout):
                for d in (d0, d1):
                    u, v = r * math.cos(a), r * math.sin(a)
                    if axis == 'z':
                        pts.append((c[0] + u, c[1] + v, c[2] + d))
                    elif axis == 'x':
                        pts.append((c[0] + d, c[1] + v, c[2] + u))
                    else:
                        pts.append((c[0] + u, c[1] + d, c[2] + v))
        out.append(pts)
    return out

def mirror(pts):
    if isinstance(pts, dict):
        v = [(-p[0], p[1], p[2]) for p in pts['raw'][0]]
        f = [tuple(reversed(ff)) for ff in pts['raw'][1]]
        return {'raw': (v, f)}
    return [(-p[0], p[1], p[2]) for p in pts]

def lathe(c, profile, seg=16, rot=0.0):
    """revolve closed profile [(r, z_offset)...] (ordered CCW in r-z) around axis z through c"""
    verts, faces = [], []
    n = len(profile)
    for i in range(seg):
        a = 2 * math.pi * i / seg + rot
        for (r, d) in profile:
            verts.append((c[0] + r * math.cos(a), c[1] + r * math.sin(a), c[2] + d))
    for i in range(seg):
        j = (i + 1) % seg
        for k in range(n):
            k2 = (k + 1) % n
            faces.append((i * n + k, j * n + k, j * n + k2, i * n + k2))
    return {'raw': (verts, faces)}

# ---------- mesh building ----------
def hull_bm(bm, pts):
    vs = [bm.verts.new(P(*p)) for p in pts]
    res = bmesh.ops.convex_hull(bm, input=vs)
    # remove interior/unused verts
    unused = [v for v in res.get('geom_interior', []) if isinstance(v, bmesh.types.BMVert)]
    unused += [v for v in res.get('geom_unused', []) if isinstance(v, bmesh.types.BMVert)]
    if unused:
        bmesh.ops.delete(bm, geom=list(set(unused)), context='VERTS')

def build_object(name, pts_list, bevel=True, bw=BV):
    bm = bmesh.new()
    for pts in pts_list:
        if isinstance(pts, dict):
            vv = [bm.verts.new(P(*p)) for p in pts['raw'][0]]
            for f in pts['raw'][1]:
                bm.faces.new([vv[i] for i in f])
        else:
            hull_bm(bm, pts)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(1.0), verts=bm.verts, edges=bm.edges)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    if bevel:
        m = ob.modifiers.new('bv', 'BEVEL')
        m.width = bw
        m.segments = 1
        m.limit_method = 'ANGLE'
        m.angle_limit = math.radians(32)
        m.harden_normals = True
        m.use_clamp_overlap = True
        m.miter_outer = 'MITER_ARC'
    t = ob.modifiers.new('tri', 'TRIANGULATE')
    t.keep_custom_normals = True
    # apply
    bpy.context.view_layer.objects.active = ob
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me2 = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    ob.modifiers.clear()
    old = ob.data
    ob.data = me2
    bpy.data.meshes.remove(old)
    me2.name = name
    return ob

def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)

KINDS = ('Body', 'Dark', 'Accent', 'Glow', 'Eyes')

def realize(part):
    """Return list of (object, kind, side)."""
    groups = {}
    for side, kind, pts in part.pieces:
        if part.paired and side is None:
            for sd in ('L', 'R'):
                pp = pts if sd == 'L' else mirror(pts)
                groups.setdefault((sd, kind), []).append(pp)
        else:
            groups.setdefault((side, kind), []).append(pts)
    out = []
    for (side, kind), pl in sorted(groups.items(), key=lambda kv: (str(kv[0][0]), kv[0][1])):
        seg = part.name + '_' + (part.side_label(side) if side else '') + kind
        ob = build_object(seg, pl, bevel=kind in ('Body', 'Dark', 'Accent'))
        ob['kind'] = kind
        ob['side'] = side or ''
        ob['part'] = part.name
        out.append(ob)
    return out

def _oct(x0, x1, z0, z1, c):
    return [(x0 + c, z0), (x1 - c, z0), (x1, z0 + c), (x1, z1 - c), (x1 - c, z1), (x0 + c, z1), (x0, z1 - c), (x0, z0 + c)]

def obox(y0, y1, bot, top, c=0.06, ct=None):
    """chamfered (octagonal) tapered box along y; bot/top=(x0,x1,z0,z1)"""
    ct = c if ct is None else ct
    pts = [(x, y0, z) for (x, z) in _oct(*bot, c)]
    pts += [(x, y1, z) for (x, z) in _oct(*top, ct)]
    return pts

def oboxz(z0, z1, back, front, c=0.06):
    """chamfered box along z; back/front=(x0,x1,y0,y1)"""
    pts = []
    for z, r in ((z0, back), (z1, front)):
        x0, x1, y0, y1 = r
        for (x, y) in [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]:
            pts.append((x, y, z))
    return pts
