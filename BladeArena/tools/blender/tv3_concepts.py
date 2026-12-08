# BladeArena — Tanto v3 STAGE 1: 10 "object -> knife" concept blockouts on the Tanto grip (flat colour, no bake).
# Background only:  blender --background assets/models/tanto_v3_concepts/BladeArena_tanto_v3_concepts.blend --python tools/blender/tv3_concepts.py
# Side-view coords: u = along knife (+u to tip, grip at u in [-0.075,0]), v = image-up. world = (x=-v, y=u, z).
import bpy, bmesh, math, json, time, traceback, sys
from mathutils import Vector, Matrix
ROOT = r"C:\Projects\Roblox\BladeArena"
W = ROOT + r"\docs\references\weapons\tanto_v3_concepts\_wip"
LOG = {}
ONLY = None
for a in sys.argv:
    if a.startswith("ONLY="): ONLY = [int(x) for x in a[5:].split(",")]

def lin(h):
    h = h.lstrip("#"); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)
_M = {}
def M(h):
    if h not in _M:
        m = bpy.data.materials.new("TV3_" + h.lstrip("#")); m.diffuse_color = (*lin(h), 1); m.roughness = 0.45; m.metallic = 0.0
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

# ============================================================ 10 concepts
INFO = {}

def c1_pumpkin():   # Halloween: jack-o'-lantern torch
    ORG, ORGD, WOOD, WRAP, GREEN, FL, FLC, FACE = "#FF7A12", "#C24A06", "#6B3A1E", "#4A1A6A", "#2E9A3A", "#5CFF5A", "#E8FFB0", "#FFE040"
    cyl_u(-0.100, -0.084, 0.006, 0.011, "#2A1A12"); cyl_u(-0.086, -0.002, 0.0105, 0.0125, WOOD); wraps(-0.080, -0.010, 0.0128, WRAP, 4, 0.006)
    # pumpkin: 3 lobes
    for dv, s in ((0.0, 1.0), (0.014, 0.82), (-0.014, 0.82)):
        sphere(0.028, dv * 0.0, 0.033 * s, ORG if dv == 0 else ORGD, z=-0.002 if dv else 0, s=(0.85, 1.0 if dv == 0 else 1.0, 0.85))
    sphere(0.028, 0.0, 0.031, ORG, z=0.0, s=(1.05, 0.95, 0.9))
    tube([(0.022, 0.030), (0.026, 0.040), (0.034, 0.045)], 0.004, GREEN)
    poly([(0.034, 0.041), (0.048, 0.050), (0.040, 0.038)], GREEN, 0.003)
    for eu in (0.018, 0.038):
        poly([(eu - 0.006, 0.006), (eu + 0.006, 0.006), (eu, 0.016)], FACE, 0.004, z=0.029)
    poly([(0.012, -0.006), (0.019, -0.010), (0.024, -0.006), (0.029, -0.011), (0.034, -0.006), (0.041, -0.010), (0.044, -0.005), (0.038, -0.018), (0.018, -0.018)], FACE, 0.004, z=0.029)
    # flame blade (leans up), wavy but smooth
    def f(u):
        t = (u - 0.050) / 0.215; c = 0.030 * t * t; w = 0.030 * max(0.0, 1 - t) ** 0.85 * min(1.0, t * 5 + 0.25) * (1 + 0.16 * math.sin(t * 15.0))
        return c + w, c - w * 0.85
    poly(outline_from(f, 0.050, 0.265), FL, 0.010)
    def g(u):
        t = (u - 0.060) / 0.160; c = 0.030 * ((u - 0.05) / 0.215) ** 2; w = 0.014 * max(0.0, 1 - t) ** 0.9 * min(1.0, t * 5 + 0.3)
        return c + w, c - w
    poly(outline_from(g, 0.060, 0.220), FLC, 0.004, z=0.006)
    return dict(name="Jack-o'-Torch", ru="Тыква-факел", img="тыква Джека на факеле, клинок — зелёное ведьмино пламя", move="пламя-клинок трепещет, лицо тыквы пульсирует светом", col="оранжевый (+ ядовито-зелёное пламя)")

def c2_reaper():    # Halloween: mini reaper scythe
    BLK, BONE, BL, EDGE, SOUL, CL = "#1E1428", "#EDE6D0", "#9C86E8", "#6CFF9A", "#7CFFB0", "#5A2A8A"
    cyl_u(-0.098, 0.222, 0.0065, 0.0072, BLK, segs=18)
    for u in (-0.090, -0.060, -0.030, 0.205): cyl_u(u, u + 0.006, 0.0095, 0.0095, BONE)
    sphere(-0.100, 0, 0.009, BONE)
    # tattered hood cloth at guard
    poly([(0.000, 0.006), (0.030, 0.010), (0.024, -0.010), (0.034, -0.030), (0.018, -0.022), (0.014, -0.040), (0.004, -0.024), (-0.004, -0.032), (-0.002, -0.006)], CL, 0.005)
    sphere(0.008, 0.002, 0.009, SOUL)
    # crescent scythe blade: from staff top sweeping back over the hand
    poly([(0.196, 0.004), (0.222, 0.004), (0.226, 0.020), (0.200, 0.022)], "#3A2A50", 0.012)
    crescent((0.148, -0.006), 0.082, 4, 174, 0.046, 0.0, BL, 0.008, wpow=0.6)
    crescent((0.148, -0.006), 0.082, 4, 174, 0.008, 0.0, EDGE, 0.010, wpow=0.6)
    sphere(0.212, 0.014, 0.008, SOUL, z=0.004)
    # front spike = Tip
    lathe([(0.222, 0.0075), (0.232, 0.0095), (0.262, 0.0)], "#C8C0E8", segs=4, zs=0.6)
    for k, (u, v) in enumerate([(0.13, 0.098), (0.085, 0.090), (0.19, 0.088)]): sphere(u, v, 0.0055 - k * 0.001, SOUL)
    return dict(name="Grim Scythe", ru="Мини-коса жнеца", img="коса смерти в миниатюре: чёрное древко с костяными кольцами, огромный полумесяц клинка", move="зелёные души-огоньки кружат над косой, лоскут плаща колышется", col="фиолетовый + чёрный (зелёный неон)")

def c3_tree():      # New Year: Christmas tree
    GRN, GRN2, TRUNK, RED, GOLD, BLUE, WHITE = "#1FA84A", "#13803A", "#7A4A22", "#E02030", "#FFD23A", "#2A8AFF", "#FFFFFF"
    box(-0.112, -0.078, -0.018, 0.018, RED, 0.030); box(-0.112, -0.078, -0.004, 0.004, GOLD, 0.032); box(-0.098, -0.092, -0.019, 0.019, GOLD, 0.032)
    poly([(-0.112, 0.0), (-0.122, 0.012), (-0.118, -0.002)], GOLD, 0.01); poly([(-0.112, 0.0), (-0.122, -0.012), (-0.118, 0.002)], GOLD, 0.01)
    cyl_u(-0.078, 0.004, 0.0095, 0.011, TRUNK); wraps(-0.070, -0.008, 0.0115, GOLD, 3, 0.003)
    tiers = [(0.000, 0.050, 0.095), (0.058, 0.041, 0.080), (0.112, 0.032, 0.070), (0.160, 0.023, 0.082)]
    for k, (ub, w, h) in enumerate(tiers):
        poly([(ub, w), (ub + 0.008, 0.0), (ub, -w), (ub + h, 0.0)][::-1] if False else [(ub, -w), (ub + h, 0.0), (ub, w), (ub + 0.010, 0.0)], GRN if k % 2 == 0 else GRN2, 0.014 - k * 0.001)
    for u, v, c in [(0.018, 0.030, RED), (0.030, -0.026, GOLD), (0.074, 0.020, BLUE), (0.080, -0.024, RED), (0.125, 0.016, GOLD), (0.132, -0.014, BLUE), (0.178, 0.010, RED), (0.050, 0.004, WHITE)]:
        sphere(u, v, 0.0058, c, z=0.008)
    tube([(0.006, 0.040, 0.008), (0.040, 0.008, 0.009), (0.066, -0.032, 0.008)], 0.0018, GOLD)
    tube([(0.064, 0.034, 0.008), (0.096, 0.004, 0.009), (0.118, -0.024, 0.008)], 0.0018, GOLD)
    star(0.252, 0.0, 0.020, 0.009, 5, GOLD, 0.008, rot=0.0)
    return dict(name="Yolka", ru="Ёлка", img="новогодняя ёлка: клинок из 4 ярусов хвои, звезда на острие, рукоять-ствол, навершие-подарок", move="звезда на острие крутится, шарики/гирлянда мигают", col="ёлочный зелёный (+ красный, золото)")

def c4_icecream():  # Sweets: ice-cream cone
    CONE, COND, PINK, MINT, CHOC, VAN, CHER = "#E8A850", "#B0702A", "#FF7AC0", "#7AF0C8", "#7A4228", "#FFF2E6", "#E01830"
    lathe([(-0.108, 0.0), (-0.100, 0.006), (0.004, 0.020)], CONE, segs=24)
    for k in range(5):
        u = -0.090 + k * 0.019; r = 0.006 + (u + 0.100) / 0.104 * 0.014
        cyl_u(u, u + 0.003, r + 0.0008, r + 0.0012, COND)
    for k in range(3):
        a = -0.08 + k * 0.03; tube([(a, -0.006 - k * 0.002, 0.012), (a + 0.03, 0.010, 0.016)], 0.0012, COND)
    sphere(0.018, 0.000, 0.026, PINK, s=(1.0, 1.0, 0.9))
    sphere(0.036, 0.022, 0.019, MINT); sphere(0.036, -0.022, 0.019, CHOC)
    for u, v in [(0.004, -0.024), (0.020, -0.027), (0.046, -0.038)]:
        tube([(u, v + 0.004, 0.012), (u + 0.001, v - 0.008, 0.012)], [0.004, 0.003], PINK if u < 0.04 else CHOC)
    sphere(0.028, 0.044, 0.008, CHER); tube([(0.028, 0.050), (0.024, 0.060), (0.018, 0.064)], 0.0012, "#2E7A2A")
    # soft-serve swirl blade
    lathe([(0.040, 0.020), (0.060, 0.019), (0.200, 0.008), (0.262, 0.0)], VAN, segs=28, zs=0.75)
    helix(0.045, 0.250, 0.019, 0.002, 6.0, [0.0075] * 30, "#FFC8E4", n=29)
    for k, c in enumerate(["#FF3A6A", "#3AC8FF", "#FFE03A", "#7AFF5A", "#B05AFF", "#FF8A2A", "#3AC8FF", "#FF3A6A"]):
        u = 0.065 + k * 0.022; r = 0.018 * (1 - (u - 0.05) / 0.22)
        box(u, u + 0.007, r * 0.3 * (-1) ** k, r * 0.3 * (-1) ** k + 0.0022, c, 0.003, z=r * 0.8 + 0.002)
    return dict(name="Sundae", ru="Мороженое", img="рожок мороженого: рукоять-вафля, гарда — 3 шарика (клубника, мята, шоколад) с вишней, клинок — завиток пломбира", move="вишенка покачивается, посыпка медленно вращается по спирали", col="розовый (+ мята, шоколад, вафля)")

def c5_rocket():    # Space toy: rocket
    WHT, RED, GRY, GLS, FL1, FL2, GOLD = "#F2F4F8", "#E0302A", "#4A4E5A", "#5AD8FF", "#FF8A1A", "#FFE860", "#FFC83A"
    poly([(-0.100, 0.006), (-0.128, 0.014), (-0.122, 0.004), (-0.140, 0.0), (-0.122, -0.004), (-0.128, -0.014), (-0.100, -0.006)], FL1, 0.008)
    poly([(-0.100, 0.004), (-0.120, 0.006), (-0.128, 0.0), (-0.120, -0.006), (-0.100, -0.004)], FL2, 0.010)
    lathe([(-0.104, 0.007), (-0.092, 0.011), (-0.090, 0.0)], GRY)
    lathe([(-0.092, 0.012), (-0.080, 0.0125), (-0.004, 0.0125), (0.004, 0.0)], WHT)
    for u in (-0.086, -0.040, -0.010): cyl_u(u, u + 0.006, 0.0132, 0.0132, RED)
    for s in (1, -1):
        poly([(-0.092, s * 0.010), (-0.098, s * 0.040), (-0.082, s * 0.042), (-0.054, s * 0.010)], RED, 0.006)
    poly([(-0.092, 0.003), (-0.098, 0.0), (-0.054, -0.003), (-0.054, 0.003)], RED, 0.040)
    # fuselage blade (bulge) + nose cone
    lathe([(0.000, 0.016), (0.030, 0.024), (0.070, 0.025), (0.130, 0.021), (0.170, 0.016), (0.172, 0.0)], WHT, zs=0.7)
    lathe([(0.168, 0.0165), (0.200, 0.013), (0.235, 0.0065), (0.250, 0.0)], RED, zs=0.7)
    cyl_u(0.168, 0.174, 0.0172, 0.0172, GOLD, zs=0.7)
    ring(0.060, 0.0, 0.016, 0.004, GOLD, 0.006, z=0.017); disc(0.060, 0.0, 0.0125, GLS, 0.004, z=0.017)
    for s in (1, -1): poly([(0.095, s * 0.020), (0.105, s * 0.034), (0.140, s * 0.036), (0.135, s * 0.017)], RED, 0.005)
    return dict(name="Rocket", ru="Ракета", img="игрушечная космическая ракета: стабилизаторы у навершия, иллюминатор-гарда, клинок-фюзеляж с красным носом-остриём", move="пламя дюз из навершия, иллюминатор мигает", col="белый + красный (оранжевое пламя)")

def c6_anchor():    # Pirates: anchor
    IRON, IRON2, GOLD, NAVY, ROPE, TEAL = "#3A4656", "#566478", "#E8B23A", "#1E2A4A", "#D8B880", "#2EE8D0"
    torus(-0.098, 0.0, 0.016, 0.0042, GOLD)
    cyl_u(-0.084, 0.0, 0.010, 0.0115, NAVY); helix(-0.080, -0.006, 0.0115, 0.0122, 6, 0.0022, ROPE)
    # stock crossbar near ring
    box(-0.084, -0.076, -0.034, 0.034, IRON2, 0.010)
    sphere(-0.080, 0.036, 0.0065, GOLD); sphere(-0.080, -0.036, 0.0065, GOLD)
    # crown + arms curving back toward the hand, spade flukes
    crescent((-0.012, 0.0), 0.050, -78, 78, 0.013, 0.013, IRON, 0.012, n=40)
    for s in (1, -1):
        a = math.radians(78 * s); p = (-0.012 + 0.0435 * math.cos(a), 0.0435 * math.sin(a))
        poly([(p[0] + 0.010, p[1]), (p[0] - 0.006, p[1] + s * 0.020), (p[0] - 0.022, p[1] + s * 0.004), (p[0] - 0.004, p[1] - s * 0.004)], IRON2, 0.010)
    disc(0.036, 0.0, 0.010, GOLD, 0.016); disc(0.036, 0.0, 0.0055, TEAL, 0.018)
    # shank blade with spade tip
    poly([(0.036, 0.011), (0.190, 0.009), (0.205, 0.022), (0.262, 0.0), (0.205, -0.022), (0.190, -0.009), (0.036, -0.011)], IRON2, 0.009)
    poly([(0.050, 0.0025), (0.185, 0.0025), (0.185, -0.0025), (0.050, -0.0025)], TEAL, 0.011)
    poly([(0.206, 0.012), (0.246, 0.0), (0.206, -0.012), (0.200, 0.0)], TEAL, 0.011)
    tube([(-0.098, -0.016), (-0.070, -0.030), (-0.030, -0.030), (0.000, -0.044)], 0.0022, ROPE)
    return dict(name="Anchor", ru="Якорь", img="пиратский якорь: кольцо-навершие, шток-перекладина, лапы-гарда загнуты к руке, клинок-веретено с наконечником-лопатой", move="кольцо раскачивается, морской бирюзовый свет бежит по жилке", col="тёмное железо + бирюза (золото)")

def c7_gamepad():   # Games: gamepad + HP bar blade
    BLK, BLUE, DK, GRN, YEL, RED, CYN, SIL = "#1C1C24", "#2A7BFF", "#0A0A10", "#36F05A", "#FFD23A", "#FF3A4A", "#3AC8FF", "#C8CED8"
    box(-0.108, -0.086, -0.008, 0.008, SIL, 0.006); box(-0.110, -0.104, -0.005, 0.005, BLUE, 0.007)
    cyl_u(-0.088, -0.080, 0.006, 0.010, BLK)
    cyl_u(-0.080, -0.004, 0.0075, 0.0075, BLK); helix(-0.080, -0.006, 0.010, 0.010, 7, 0.0028, "#2A2A36")
    # gamepad body (wide), grips toward the hand
    def gp(s):
        return [(0.036, 0.0), (0.036, s * 0.040), (0.030, s * 0.052), (0.014, s * 0.060), (-0.012, s * 0.062), (-0.032, s * 0.056), (-0.040, s * 0.044), (-0.030, s * 0.030), (-0.006, s * 0.020), (-0.006, 0.0)]
    pts = gp(1) + list(reversed(gp(-1)))[1:-1]
    poly(pts, BLUE, 0.016)
    poly([(0.030, 0.034), (0.030, -0.034), (0.004, -0.034), (0.004, 0.034)], BLK, 0.018)
    for (du, dv), c in zip([(0.010, 0.0), (-0.010, 0.0), (0.0, 0.010), (0.0, -0.010)], [YEL, GRN, RED, CYN]):
        disc(-0.010 + du, 0.044 + dv, 0.0045, c, 0.006, z=0.009)
    box(-0.022, 0.002, -0.0045, 0.0045, DK, 0.006, z=0.009) if False else None
    box(-0.020, -0.000, -0.048, -0.040, DK, 0.004, z=0.010); box(-0.014, -0.006, -0.054, -0.034, DK, 0.004, z=0.010)
    disc(0.018, 0.018, 0.006, DK, 0.010, z=0.008); disc(0.018, -0.018, 0.006, DK, 0.010, z=0.008)
    # HP-bar blade
    poly([(0.034, 0.017), (0.236, 0.017), (0.268, 0.0), (0.236, -0.017), (0.034, -0.017)], DK, 0.010)
    for k in range(8):
        u = 0.040 + k * 0.0245; c = GRN if k < 6 else (YEL if k == 6 else RED)
        box(u, u + 0.0205, -0.012, 0.012, c, 0.012)
    poly([(0.238, 0.011), (0.258, 0.0), (0.238, -0.011)], "#FFFFFF", 0.012)
    return dict(name="Game Over", ru="Геймпад", img="геймпад-гарда с кнопками ABXY и крестовиной, клинок — полоска здоровья из 8 ячеек, рукоять — витой провод, навершие — USB", move="ячейки HP «перетекают» (заполняются/гаснут), кнопки мигают", col="синий + чёрный (зелёные ячейки HP)")

def c8_skate():     # Street sport: skateboard
    YEL, MAG, CYN, BLK, SIL, WHL = "#FFE020", "#FF2AA0", "#2AD8FF", "#16161C", "#C8CED8", "#6CF0D0"
    disc(-0.096, 0.0, 0.012, WHL, 0.012); disc(-0.096, 0.0, 0.004, SIL, 0.014)
    cyl_u(-0.086, 0.0, 0.0105, 0.0105, BLK); wraps(-0.080, -0.006, 0.011, MAG, 4, 0.004)
    # deck (pointed nose kicktail)
    def f(u):
        t = (u - 0.004) / 0.258
        w = 0.024 * min(1.0, (t / 0.06) ** 0.5) * (1.0 if t < 0.72 else max(0.0, 1 - (t - 0.72) / 0.28) ** 0.75)
        return w, -w
    poly(outline_from(f, 0.004, 0.262, 70), YEL, 0.006)
    poly([(0.030, 0.012), (0.090, 0.020), (0.070, 0.006), (0.150, 0.016), (0.120, 0.002), (0.200, 0.006), (0.120, -0.010), (0.080, -0.004), (0.040, -0.014)], MAG, 0.008)
    star(0.165, -0.010, 0.008, 0.0035, 5, CYN, 0.008, rot=90)
    # trucks + 4 wheels sticking out of the outline
    for uc in (0.035, 0.175):
        box(uc - 0.006, uc + 0.006, -0.030, 0.030, SIL, 0.006, z=-0.007)
        for s in (1, -1):
            disc(uc, s * 0.034, 0.010, WHL, 0.012, z=-0.008, ry=0.55)
    return dict(name="Kickflip", ru="Скейтборд", img="скейт: клинок — дека с граффити и заострённым кик-тейлом, 2 подвески с колёсами торчат из силуэта, навершие — колесо", move="все колёса крутятся (и колесо-навершие)", col="жёлтый (+ маджента, мятные колёса)")

def c9_mimic():     # Monster: mimic chest
    WOOD, WOOD2, GOLD, TEETH, TONG, TONG2, EYE, DARK = "#8A4A20", "#6A3414", "#F2C030", "#FFF6E0", "#B040E0", "#7A1AA8", "#FFE040", "#1A0A10"
    # padlock pommel
    box(-0.112, -0.090, -0.012, 0.012, GOLD, 0.012); ring(-0.112, 0.0, 0.009, 0.003, GOLD, 0.006, a0=90, a1=270)
    disc(-0.101, 0.0, 0.003, DARK, 0.014)
    cyl_u(-0.090, -0.004, 0.0105, 0.0115, WOOD2); wraps(-0.084, -0.010, 0.012, GOLD, 3, 0.004)
    # chest base + opened lid (hinge at back-top), teeth
    box(-0.006, 0.044, -0.034, 0.000, WOOD, 0.040)
    for u in (-0.006, 0.038): box(u, u + 0.006, -0.035, 0.001, GOLD, 0.042)
    box(-0.006, 0.044, -0.004, 0.000, GOLD, 0.042)
    ang = math.radians(28); hu, hv = -0.006, 0.000
    def R(p): x, y = p[0] - hu, p[1] - hv; return (hu + x * math.cos(ang) - y * math.sin(ang), hv + x * math.sin(ang) + y * math.cos(ang))
    poly([R(p) for p in [(0.0 - 0.006, 0.0), (0.044, 0.0), (0.044, 0.024), (0.010, 0.030), (-0.006, 0.024)]], WOOD, 0.040)
    poly([R(p) for p in [(0.038, -0.001), (0.045, -0.001), (0.045, 0.025), (0.038, 0.025)]], GOLD, 0.042)
    for k in range(4):
        u = 0.004 + k * 0.010
        poly([(u, 0.000), (u + 0.008, 0.000), (u + 0.004, 0.009)], TEETH, 0.036)
        poly([R(p) for p in [(u, 0.0), (u + 0.008, 0.0), (u + 0.004, -0.009)]], TEETH, 0.036)
    for du in (0.006, 0.024):
        c = R((du, 0.014)); disc(c[0], c[1], 0.005, EYE, 0.004, z=0.021); disc(c[0] + 0.001, c[1], 0.002, DARK, 0.004, z=0.0225)
    # tongue blade from the mouth
    def f(u):
        t = (u - 0.030) / 0.235; c = 0.012 * math.sin(t * math.pi * 1.4) * (1 - t) + 0.004
        w = 0.016 * max(0.0, 1 - t) ** 0.7 * min(1.0, 0.6 + t * 4)
        return c + w, c - w
    poly(outline_from(f, 0.030, 0.265), TONG, 0.010)
    def g(u):
        t = (u - 0.050) / 0.180; c = 0.012 * math.sin(((u - 0.03) / 0.235) * math.pi * 1.4) * (1 - (u - 0.03) / 0.235) + 0.004
        return c + 0.0018, c - 0.0018
    poly(outline_from(g, 0.050, 0.230), TONG2, 0.012)
    return dict(name="Mimic", ru="Сундук-мимик", img="сундук-мимик: гарда — сундук с открытой зубастой пастью и глазами на крышке, клинок — длинный язык, навершие — замок", move="крышка-челюсть «щёлкает», глаза моргают, язык чуть извивается", col="дерево-коричневый + золото (фиолетовый язык)")

def c10_key():      # Magic: dream key (keyblade-like)
    SKY, SKY2, GOLD, SIL, PINK, WHT = "#4AB0FF", "#1E6ACF", "#FFD040", "#D8ECFF", "#FF6AC8", "#FFFFFF"
    cyl_u(-0.084, 0.0, 0.0095, 0.0105, SKY2); wraps(-0.078, -0.006, 0.011, GOLD, 3, 0.004)
    sphere(-0.088, 0.0, 0.010, GOLD)
    # D-guard loop around the hand (rounded frame)
    def frame():
        o = []; i = []
        for k in range(41):
            a = math.radians(-90 + 180 * k / 40)
            o.append((-0.040 + 0.046 * math.cos(a) * 0.0 + 0.0, 0)) if False else None
        return None
    crescent((-0.040, 0.0), 0.044, 25, 155, 0.008, 0.008, GOLD, 0.008)
    crescent((-0.040, 0.0), 0.044, -155, -25, 0.008, 0.008, GOLD, 0.008)
    poly([(-0.002, 0.020), (0.008, 0.022), (0.008, -0.022), (-0.002, -0.020)], GOLD, 0.012)
    poly([(-0.082, 0.020), (-0.074, 0.022), (-0.074, -0.022), (-0.082, -0.020)], GOLD, 0.010)
    # heart-crown centre
    star(0.008, 0.0, 0.024, 0.011, 4, GOLD, 0.010, rot=0)
    sphere(0.008, 0.0, 0.010, PINK, z=0.004, s=(1, 1, 0.7))
    # shaft + key bit (top side) + point
    lathe([(0.012, 0.0075), (0.230, 0.0065), (0.262, 0.0)], SIL, segs=16, zs=0.8)
    poly([(0.186, 0.004), (0.186, 0.044), (0.198, 0.044), (0.198, 0.030), (0.210, 0.030), (0.210, 0.046), (0.224, 0.046), (0.224, 0.024), (0.236, 0.024), (0.236, 0.004)], SKY, 0.010)
    star(0.205, 0.016, 0.009, 0.004, 5, WHT, 0.012, rot=90)
    crescent((0.110, 0.0), 0.014, -60, 200, 0.004, 0.004, SKY, 0.010)
    # keychain charm on pommel
    tube([(-0.096, 0.0), (-0.104, -0.010), (-0.106, -0.020)], 0.0014, SIL)
    star(-0.106, -0.028, 0.009, 0.004, 5, PINK, 0.006)
    return dict(name="Dream Key", ru="Ключ мечты", img="волшебный ключ: D-гарда-петля вокруг руки, корона-звезда с розовым камнем, клинок — стержень ключа с бородкой-звездой у острия, брелок на навершии", move="брелок-звёздочка качается, камень в гарде мерцает", col="небесно-голубой + золото (розовый)")

CONCEPTS = [c1_pumpkin, c2_reaper, c3_tree, c4_icecream, c5_rocket, c6_anchor, c7_gamepad, c8_skate, c9_mimic, c10_key]

# ============================================================ render
def setup_render(res=(1200, 560)):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"; sh.color_type = "TEXTURE"; sh.show_object_outline = True; sh.object_outline_color = (0.02, 0.02, 0.05)
    sh.show_cavity = True; sh.cavity_type = "WORLD"; sh.show_specular_highlight = True
    sc.display.render_aa = "16"
    sc.render.film_transparent = True; sc.render.resolution_x, sc.render.resolution_y = res; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    sc.view_settings.view_transform = "Standard"
    cam = bpy.data.objects.get("TV3_Cam")
    if not cam:
        cd = bpy.data.cameras.new("TV3_Cam"); cam = bpy.data.objects.new("TV3_Cam", cd); sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 0.44
    cam.location = (0.0, 0.070, 1.0); cam.rotation_euler = (0, 0, math.radians(90)); sc.camera = cam

def unexclude(name, lc=None):
    lc = lc or bpy.context.view_layer.layer_collection
    for c in lc.children:
        if c.name == name: c.exclude = False; c.hide_viewport = False; c.collection.hide_render = False; return True
        if unexclude(name, c): return True
    return False

def show_only(colnames):
    for n in colnames: unexclude(n)
    for o in bpy.context.scene.objects:
        if o.type in ("CAMERA", "LIGHT"): continue
        o.hide_render = not any(c.name in colnames for c in o.users_collection)
    k = bpy.data.objects.get("Knife_K_Outline")
    if k: k.hide_render = True

def render(colname, path):
    show_only([colname]); bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)

def main():
    t0 = time.time(); setup_render()
    # base Tanto (K v5) tile
    try: render("KV5_Knife_K", W + r"\tile_00_base.png"); LOG["base"] = "ok"
    except Exception: LOG["base"] = traceback.format_exc()[-1500:]
    for i, fn in enumerate(CONCEPTS, 1):
        if ONLY and i not in ONLY: continue
        cn = f"TV3_{i:02d}"
        try:
            newcol(cn); info = fn(); INFO[i] = info
            info["tris"] = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in COL.objects if o.type == "MESH")
            render(cn, W + rf"\tile_{i:02d}.png"); LOG[cn] = "ok"
        except Exception:
            LOG[cn] = traceback.format_exc()[-2500:]
    LOG["_sec"] = round(time.time() - t0, 1)
    try: bpy.ops.wm.save_mainfile()
    except Exception: LOG["save"] = traceback.format_exc()[-600:]
    json.dump(dict(log=LOG, info=INFO), open(W + r"\_log_concepts.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)

main()
