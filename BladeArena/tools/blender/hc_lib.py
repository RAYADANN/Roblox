import bpy, bmesh, math, json, time, traceback, sys
from mathutils import Vector, Matrix

def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)
_M = {}
def M(h):
    if h not in _M:
        m = bpy.data.materials.new("HC_" + h.lstrip("#")); m.diffuse_color = (*lin(h), 1); m.roughness = 0.45; m.metallic = 0.0
        _M[h] = m
    return _M[h]

COL = None
def newcol(name):
    global COL
    c = bpy.data.collections.get(name)
    if c:
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    else:
        c = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(c)
    COL = c; return c

def W3(u, v, z=0.0): return Vector((-v, u, z))

def obj_from_bm(bm, name, col):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    me.materials.append(M(col))
    for p in me.polygons: p.use_smooth = False
    o = bpy.data.objects.new(name, me); COL.objects.link(o); return o

_n = [0]
def nm(t): _n[0] += 1; return f"{COL.name}_{t}{_n[0]}"

def poly(pts, col, d=0.010, z=0.0, name="poly"):
    """extruded prism from (u,v) outline, thickness d centred at z"""
    bm = bmesh.new(); top = [bm.verts.new(W3(u, v, z + d / 2)) for u, v in pts]; bot = [bm.verts.new(W3(u, v, z - d / 2)) for u, v in pts]
    bm.faces.new(top); bm.faces.new(list(reversed(bot))); n = len(pts)
    for i in range(n):
        j = (i + 1) % n; bm.faces.new([bot[i], bot[j], top[j], top[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(bm, nm(name), col)

def lathe(prof, col, segs=28, zs=1.0, vs=1.0, v0=0.0, z0=0.0, name="lathe"):
    """revolve (u,r) profile around the u axis (at v0,z0)"""
    bm = bmesh.new(); rings = []
    for u, r in prof:
        if r <= 1e-6: rings.append([bm.verts.new(W3(u, v0, z0))]); continue
        rings.append([bm.verts.new(W3(u, v0 + r * vs * math.cos(2 * math.pi * k / segs), z0 + r * zs * math.sin(2 * math.pi * k / segs))) for k in range(segs)])
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1: continue
        if len(a) == 1:
            for k in range(segs): bm.faces.new([a[0], b[k], b[(k + 1) % segs]])
        elif len(b) == 1:
            for k in range(segs): bm.faces.new([a[k], b[0], a[(k + 1) % segs]])
        else:
            for k in range(segs): bm.faces.new([a[k], b[k], b[(k + 1) % segs], a[(k + 1) % segs]])
    if len(rings[0]) > 1: bm.faces.new(rings[0])
    if len(rings[-1]) > 1: bm.faces.new(list(reversed(rings[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(bm, nm(name), col)

def cyl_u(u0, u1, r0, r1, col, v=0.0, z=0.0, segs=24, zs=1.0):
    return lathe([(u0, r0), (u1, r1)], col, segs, zs, 1.0, v, z, "cyl")

def disc(cu, cv, r, col, d=0.004, z=0.0, segs=32, ry=1.0):
    pts = [(cu + r * math.cos(2 * math.pi * k / segs), cv + r * ry * math.sin(2 * math.pi * k / segs)) for k in range(segs)]
    return poly(pts, col, d, z, "disc")

def ring(cu, cv, R, w, col, d=0.006, z=0.0, segs=40, a0=0.0, a1=360.0):
    full = abs(a1 - a0) >= 359.9
    bm = bmesh.new(); n = segs if full else segs + 1; o = []; i = []
    for k in range(n):
        a = math.radians(a0 + (a1 - a0) * k / segs)
        for lst, rr in ((o, R), (i, R - w)):
            p = (cu + rr * math.cos(a), cv + rr * math.sin(a))
            lst.append((bm.verts.new(W3(*p, z + d / 2)), bm.verts.new(W3(*p, z - d / 2))))
    rng = range(n) if full else range(n - 1)
    for k in rng:
        j = (k + 1) % n
        bm.faces.new([o[k][0], o[j][0], i[j][0], i[k][0]]); bm.faces.new([o[k][1], i[k][1], i[j][1], o[j][1]])
        bm.faces.new([o[k][0], o[k][1], o[j][1], o[j][0]]); bm.faces.new([i[k][0], i[j][0], i[j][1], i[k][1]])
    if not full:
        for k in (0, n - 1): bm.faces.new([o[k][0], i[k][0], i[k][1], o[k][1]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(bm, nm("ring"), col)

def torus(cu, cv, R, r, col, z=0.0, axis="z", segs=32, rs=10):
    bm = bmesh.new(); G = []
    for k in range(segs):
        a = 2 * math.pi * k / segs; row = []
        for j in range(rs):
            b = 2 * math.pi * j / rs; rr = R + r * math.cos(b); h = r * math.sin(b)
            if axis == "z": p = W3(cu + rr * math.cos(a), cv + rr * math.sin(a), z + h)
            else: p = W3(cu + rr * math.cos(a), cv + h, z + rr * math.sin(a))  # ring in u-z plane (seen edge-on)
            row.append(bm.verts.new(p))
        G.append(row)
    for k in range(segs):
        for j in range(rs):
            bm.faces.new([G[k][j], G[(k + 1) % segs][j], G[(k + 1) % segs][(j + 1) % rs], G[k][(j + 1) % rs]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(bm, nm("torus"), col)

def sphere(cu, cv, r, col, z=0.0, s=(1, 1, 1)):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=14, radius=r)
    for vt in bm.verts:
        x, y, zz = vt.co; vt.co = W3(cu + y * s[0], cv - x * s[1], z + zz * s[2])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bm(bm, nm("sph"), col)

def box(u0, u1, v0, v1, col, d=0.01, z=0.0): return poly([(u0, v0), (u1, v0), (u1, v1), (u0, v1)], col, d, z, "box")

def tube(pts, rad, col, zs=1.0):
    """smooth tube through (u,v[,z]) points; rad scalar or list"""
    cu = bpy.data.curves.new(nm("tube"), "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = 1.0; cu.bevel_resolution = 3; cu.use_fill_caps = True
    sp = cu.splines.new("BEZIER"); sp.bezier_points.add(len(pts) - 1)
    rads = rad if isinstance(rad, (list, tuple)) else [rad] * len(pts)
    for bp, p, r in zip(sp.bezier_points, pts, rads):
        bp.co = W3(p[0], p[1], p[2] if len(p) > 2 else 0.0); bp.handle_left_type = bp.handle_right_type = "AUTO"; bp.radius = r
    o = bpy.data.objects.new(cu.name, cu); o.data.materials.append(M(col)); COL.objects.link(o)
    if zs != 1.0: o.scale = (1, 1, zs)
    return o

def helix(u0, u1, r0, r1, turns, rad, col, v=0.0, z=0.0, n=120, ph=0.0):
    pts = []
    for k in range(n + 1):
        t = k / n; u = u0 + (u1 - u0) * t; r = r0 + (r1 - r0) * t; a = ph + 2 * math.pi * turns * t
        pts.append((u, v + r * math.cos(a), z + r * math.sin(a)))
    return tube(pts, rad, col)

def star(cu, cv, R, r, n, col, d=0.006, z=0.0, rot=90.0):
    pts = []
    for k in range(2 * n):
        a = math.radians(rot + 180.0 * k / n); rr = R if k % 2 == 0 else r
        pts.append((cu + rr * math.cos(a), cv + rr * math.sin(a)))
    return poly(pts, col, d, z, "star")

def crescent(C, R, a0, a1, w0, w1, col, d=0.008, z=0.0, n=40, wpow=1.0):
    o = []; i = []
    for k in range(n + 1):
        t = k / n; a = math.radians(a0 + (a1 - a0) * t); w = w0 + (w1 - w0) * t ** wpow
        o.append((C[0] + R * math.cos(a), C[1] + R * math.sin(a))); i.append((C[0] + (R - w) * math.cos(a), C[1] + (R - w) * math.sin(a)))
    pts = o + list(reversed(i))
    # drop duplicate tip if w1 == 0
    clean = []
    for p in pts:
        if not clean or (abs(p[0] - clean[-1][0]) + abs(p[1] - clean[-1][1])) > 1e-6: clean.append(p)
    return poly(clean, col, d, z, "cres")

def outline_from(fu, u0, u1, n=60):
    """closed outline from function fu(u)->(v_top, v_bot)"""
    top = []; bot = []
    for k in range(n + 1):
        u = u0 + (u1 - u0) * k / n; a, b = fu(u); top.append((u, a)); bot.append((u, b))
    pts = top + list(reversed(bot)); clean = []
    for p in pts:
        if not clean or (abs(p[0] - clean[-1][0]) + abs(p[1] - clean[-1][1])) > 1e-7: clean.append(p)
    if abs(clean[0][0] - clean[-1][0]) + abs(clean[0][1] - clean[-1][1]) < 1e-7: clean.pop()
    return clean

def wraps(u0, u1, r, col, n=4, w=0.003):
    for k in range(n):
        u = u0 + (u1 - u0) * (k + 0.5) / n; cyl_u(u - w / 2, u + w / 2, r, r, col)

