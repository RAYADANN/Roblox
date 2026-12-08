# SKI batch 1 skis + poles in Blender 5.x (3d-skis1, 15.11.2026).
#   G = {"ROOT": r"C:\Projects\Roblox\SKI"}; exec(open(G["ROOT"] + r"\tools\blender\skis1_build.py").read(), G)
#   G["build_all"](); G["export_all"](); G["save_blend"]()
# Textures first (VM): python3 tools/blender/skis1_textures.py assets/models/skis1
# Axes: Blender Z up, ski NOSE = -X (Roblox nose = -X, GDD 3.3), Roblox = (x, z, -y).
# SkiL sits at Blender y = -0.5 (= Roblox +Z = rider's left when facing -X), SkiR at y = +0.5.
import bpy, bmesh, math, os, sys, json, importlib
from mathutils import Vector, Matrix

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\SKI")
TOOLS = os.path.join(ROOT, "tools", "blender")
OUT = os.path.join(ROOT, "assets", "models", "skis1")
def out_dir(pid): return os.path.join(ROOT, "assets", "models", "skis%d" % S.BATCH[pid])
SHOTS = os.path.join(ROOT, "docs", "reports", "shots", "skis1")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import skis1_spec as S; importlib.reload(S)
BW = S.W_SCALE  # binding widths follow the ski width (21:03 Daniil)

SKI_Y = {"L": -0.5, "R": 0.5}
POLE_Y = {"L": -0.6, "R": 0.6}
# per-pair pole basket style: (sides, lobe_k, lobe_n) -> r *= 1 + lobe_k*cos(lobe_n*theta)
BASKET = {"Ski01": (16, 0, 0), "Ski02": (16, 0, 0), "Ski03": (6, 0, 0), "Ski04": (18, 0.22, 6), "Ski05": (4, 0, 0),
          "Ski06": (18, 0.25, 3), "Ski07": (16, 0.12, 8), "Ski08": (18, 0.35, 3),
          "Ski09": (18, 0.3, 5), "Ski10": (16, 0.18, 4), "Ski11": (16, 0.15, 5), "Ski12": (3, 0, 0), "Ski13": (8, 0, 0), "Ski14": (4, 0, 0),
          "Ski15": (12, 0, 0), "Ski16": (16, 0, 0), "Ski17": (6, 0, 0), "Ski18": (15, 0.3, 5), "Ski19": (16, 0, 0)}


class MB:
    def __init__(self): self.v, self.f, self.uv = [], [], []
    def vert(self, p): self.v.append(tuple(p)); return len(self.v) - 1
    def face(self, idx, uvs): self.f.append(list(idx)); self.uv.append(list(uvs))
    def to_object(self, name, mat, coll):
        me = bpy.data.meshes.get(name)
        if me: bpy.data.meshes.remove(me)
        me = bpy.data.meshes.new(name); me.from_pydata(self.v, [], self.f); me.update()
        uvl = me.uv_layers.new(name="UVMap")
        k = 0
        for poly, uvs in zip(me.polygons, self.uv):
            for li, uv in zip(poly.loop_indices, uvs): uvl.data[li].uv = uv
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        me.materials.append(mat)
        try:
            me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(38))
        except Exception as e: print("smooth", e)
        ob = bpy.data.objects.get(name)
        if ob: bpy.data.objects.remove(ob, do_unlink=True)
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob); ob["skis1"] = 1
        return ob


def sw(name): return S.swatch_uv(name)


# ------------------------------------------------------------------ primitives
def box(mb, cx, cy, z0, lx, ly, lz, swn, bev=0.02):
    u = sw(swn); b = min(bev, lx / 3, ly / 3, lz / 2)
    hx, hy = lx / 2, ly / 2
    ring = lambda z, i: [mb.vert((cx + sx * (hx - i), cy + sy * (hy - i), z)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    r0 = ring(z0, 0); r1 = ring(z0 + lz - b, 0); r2 = ring(z0 + lz, b)
    mb.face(r0[::-1], [u] * 4); mb.face(r2, [u] * 4)
    for a, c in ((r0, r1), (r1, r2)):
        for k in range(4): mb.face([a[k], a[(k + 1) % 4], c[(k + 1) % 4], c[k]], [u] * 4)


def lathe(mb, prof, n, cx, cy, swn=None, uvf=None, mod=None, cap0=True, cap1=True):
    """prof = [(z, r)], revolve around vertical axis at (cx, cy). uvf(z, a) for strip mapping."""
    rings = []
    for z, r in prof:
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n; rr = r * (mod(a) if mod else 1)
            ring.append(mb.vert((cx + rr * math.cos(a), cy + rr * math.sin(a), z)))
        rings.append(ring)
    u = sw(swn) if swn else None
    for i in range(len(prof) - 1):
        for k in range(n):
            k2 = (k + 1) % n; a0 = 2 * math.pi * k / n; a1 = 2 * math.pi * (k + 1) / n
            uvs = [uvf(prof[i][0], a0), uvf(prof[i][0], a1), uvf(prof[i + 1][0], a1), uvf(prof[i + 1][0], a0)] if uvf else [u] * 4
            mb.face([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]], uvs)
    cu = u or sw("black")
    if cap0 and prof[0][1] > 1e-4: mb.face(rings[0][::-1], [cu] * n)
    if cap1 and prof[-1][1] > 1e-4: mb.face(rings[-1], [cu] * n)


def sweep(mb, path, rx, ry, n, swn, cap=True):
    path = [Vector(p) for p in path]; rings = []
    for i, p in enumerate(path):
        t = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        ref = Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0))
        a = t.cross(ref).normalized(); bvec = t.cross(a).normalized()
        rings.append([mb.vert(p + a * rx * math.cos(2 * math.pi * k / n) + bvec * ry * math.sin(2 * math.pi * k / n)) for k in range(n)])
    u = sw(swn)
    for i in range(len(rings) - 1):
        for k in range(n): mb.face([rings[i][k], rings[i][(k + 1) % n], rings[i + 1][(k + 1) % n], rings[i + 1][k]], [u] * 4)
    if cap: mb.face(rings[0][::-1], [u] * n); mb.face(rings[-1], [u] * n)


# ------------------------------------------------------------------ ski
def ski_mesh(P, side):
    mb = MB(); yo = SKI_Y[side]
    xs, ss = S.arc_table(P); secs = []
    for x, s in zip(xs, ss):
        w = max(S.half_width(x, P), 0.012); t = S.thick(x); nx, nz = S.normal(x, P); zb = S.z_bottom(x, P)
        c = min(0.022, w * 0.3); e = min(0.012, t * 0.2)
        cs = [(-w, 0), (w, 0), (w, e), (w, 0.7 * t), (w - c, t), (-w + c, t), (-w, 0.7 * t), (-w, e)]
        secs.append(([mb.vert((x + nx * h, yo + y, zb + nz * h)) for y, h in cs], cs, s))
    kinds = ["base", "steel", "side", "top", "top", "top", "side", "steel"]
    for (ra, ca, sa), (rb, cb, sb) in zip(secs, secs[1:]):
        for k in range(8):
            k2 = (k + 1) % 8; kind = kinds[k]
            if kind == "base": uvs = [S.base_uv(sa, ca[k][0], P), S.base_uv(sa, ca[k2][0], P), S.base_uv(sb, cb[k2][0], P), S.base_uv(sb, cb[k][0], P)]
            elif kind == "top": uvs = [S.top_uv(sa, ca[k][0], P, side), S.top_uv(sa, ca[k2][0], P, side), S.top_uv(sb, cb[k2][0], P, side), S.top_uv(sb, cb[k][0], P, side)]
            else: uvs = [sw(kind)] * 4
            mb.face([ra[k], ra[k2], rb[k2], rb[k]], uvs)
    mb.face(secs[0][0][::-1], [sw("cap")] * 8); mb.face(secs[-1][0], [sw("cap")] * 8)
    # binding (toe -> -X)
    bx = S.BOOT_X; zt = S.thick(bx); zp = zt + S.PLATE_H
    box(mb, bx, yo, zt - 0.005, 1.55, 0.24 * BW, S.PLATE_H + 0.005, "bind_dark", 0.015)
    box(mb, bx - 0.63, yo, zp - 0.005, 0.26, 0.30 * BW, 0.15, "bind_main", 0.04)       # toe body
    box(mb, bx - 0.56, yo, zp + 0.085, 0.14, 0.36 * BW, 0.06, "bind_acc", 0.02)        # toe wings
    box(mb, bx - 0.80, yo, zp - 0.005, 0.10, 0.20 * BW, 0.07, "bind_acc", 0.02)        # toe adjust
    box(mb, bx + 0.66, yo, zp - 0.005, 0.30, 0.28 * BW, 0.22, "bind_main", 0.05)       # heel tower
    box(mb, bx + 0.53, yo, zp + 0.13, 0.14, 0.32 * BW, 0.06, "bind_acc", 0.02)         # heel cup
    box(mb, bx + 0.86, yo, zp + 0.06, 0.18, 0.18 * BW, 0.12, "bind_acc", 0.03)         # heel lever
    for sd in (-1, 1): box(mb, bx + 0.62, yo + sd * 0.19 * BW, zp - 0.02, 0.26, 0.035, 0.05, "bind_dark", 0.01)  # brakes
    pts = dict(Boot=(bx, yo, zp), Tip=S.top_point(xs[0], P), Tail=S.top_point(xs[-1], P))
    pts["Tip"] = (S.XN + 0.02, yo, (S.z_bottom(S.XN, P) + S.top_point(S.XN, P)[1]) / 2)
    pts["Tail"] = (S.XE - 0.02, yo, (S.z_bottom(S.XE, P) + S.top_point(S.XE, P)[1]) / 2)
    xt = 2.25; pts["TrailPoint"] = (xt, yo, S.z_bottom(xt, P) + 0.005)
    if P.get("Fx"): FX[P["Fx"]](mb, P, side, yo)
    return mb, pts


# ------------------------------------------------------------------ pole (vertical, tip at z = 0)
def pole_mesh(pid, side):
    mb = MB(); cy = POLE_Y[side]; cx = 0.0
    lathe(mb, [(0.0, 0.0), (0.02, 0.008), (0.10, 0.022)], 8, cx, cy, "tipmetal", cap0=False, cap1=False)
    lathe(mb, [(0.10, 0.026), (1.6, 0.031), (2.92, 0.036)], 8, cx, cy, uvf=S.pole_uv, cap0=True, cap1=False)
    n, lk, ln = BASKET[pid]
    mod = (lambda a: 1 + lk * math.cos(ln * a)) if lk else None
    lathe(mb, [(0.19, 0.03), (0.20, 0.155), (0.215, 0.168), (0.232, 0.155), (0.24, 0.03)], n, cx, cy, "basket", mod=mod)
    lathe(mb, [(0.17, 0.034), (0.27, 0.042)], 8, cx, cy, "basket2")
    prof = [(2.90, 0.050), (2.935, 0.070), (2.97, 0.058)]
    for i in range(4): z0 = 2.99 + i * 0.085; prof += [(z0 + 0.03, 0.064), (z0 + 0.07, 0.057)]
    prof += [(3.36, 0.066), (3.385, 0.074), (3.40, 0.064), (3.405, 0.03)]
    lathe(mb, prof, 10, cx, cy, "grip")
    lathe(mb, [(2.93, 0.072), (2.965, 0.072)], 10, cx, cy, "grip2", cap0=True, cap1=True)
    loop = []
    for i in range(15):
        t = i / 14; a = math.pi * t
        loop.append((cx + 0.06 + 0.10 * math.sin(a) ** 0.7, cy + 0.065 * math.cos(a), 3.30 - 0.52 * math.sin(a) ** 0.6))
    sweep(mb, loop, 0.022, 0.006, 6, "strap")
    P = S.BY_ID[pid]
    if P.get("Fx"): POLE_FX[P["Fx"]](mb, cx, cy)
    pts = dict(Grip=(cx, cy, 3.16), TipEnd=(cx, cy, 0.0))
    return mb, pts


# ------------------------------------------------------------------ batch 2 fantasy add-ons (binding zone x -0.85..1.05 untouched)
def lathe_m(mb, prof, n, M, swn, mod=None, cap0=True, cap1=True):
    """prof = [(h, r)] around local +Z, transformed by 4x4 Matrix M (world = M @ local)."""
    rings = []
    for h, r in prof:
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n + math.pi / n; rr = r * (mod(a) if mod else 1)
            ring.append(mb.vert(M @ Vector((rr * math.cos(a), rr * math.sin(a), h))))
        rings.append(ring)
    u = sw(swn)
    for i in range(len(prof) - 1):
        for k in range(n):
            k2 = (k + 1) % n; mb.face([rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]], [u] * 4)
    if cap0 and prof[0][1] > 1e-4: mb.face(rings[0][::-1], [u] * n)
    if cap1 and prof[-1][1] > 1e-4: mb.face(rings[-1], [u] * n)


def top_z(x, P): return S.top_point(x, P)[1]


def T(x, y, z): return Matrix.Translation((x, y, z))


def RY(deg): return Matrix.Rotation(math.radians(deg), 4, "Y")


def RX(deg): return Matrix.Rotation(math.radians(deg), 4, "X")


def RZ(deg): return Matrix.Rotation(math.radians(deg), 4, "Z")


def slope_deg(x, P): return math.degrees(math.atan(S.dz(x, P)))


def fx_crown(mb, P, side, yo):  # Royal Velvet: crowns standing on the shovels (nose and tail)
    for x, sc in ((-2.38, 1.0), (2.42, 0.8)):
        z = top_z(x, P) - 0.01; M = T(x, yo, z) @ RY(slope_deg(x, P) * 0.6) @ Matrix.Scale(sc, 4)
        lathe_m(mb, [(0, 0.15), (0.03, 0.17), (0.09, 0.165), (0.10, 0.15)], 10, M, "spare")
        for k in range(5):  # points with ruby tips
            a = 2 * math.pi * k / 5; px, py = 0.15 * math.cos(a), 0.15 * math.sin(a)
            lathe_m(mb, [(0.09, 0.045), (0.21, 0.0)], 4, M @ T(px, py, 0), "spare", cap1=False)
            lathe_m(mb, [(0.205, 0.0), (0.225, 0.022), (0.245, 0.0)], 4, M @ T(px, py, 0), "logo", cap0=False, cap1=False)
        lathe_m(mb, [(0.02, 0.0), (0.06, 0.05), (0.11, 0.0)], 4, M @ T(0.17, 0, 0.0) @ RY(90), "logo", cap0=False, cap1=False)
    for sd in (-1, 1):  # rubies on the toe wings
        box(mb, S.BOOT_X - 0.56, yo + sd * 0.36 * BW / 2, S.thick(0) + S.PLATE_H + 0.13, 0.08, 0.05, 0.05, "logo", 0.015)


def fx_jets(mb, P, side, yo):  # Afterburner: a jet nozzle on each tail + fin + nose fairing
    zc = S.thick(1.6) + 0.17
    M = T(1.18, yo, zc) @ RY(90)
    lathe_m(mb, [(0, 0.0), (0.12, 0.08), (0.35, 0.135), (0.85, 0.15), (1.05, 0.17), (1.18, 0.185), (1.18, 0.15)], 12, M, "tipmetal", cap1=False)
    lathe_m(mb, [(1.18, 0.15), (1.05, 0.13), (1.0, 0.0)], 12, M, "spare", cap0=False, cap1=False)
    lathe_m(mb, [(0.55, 0.153), (0.7, 0.153)], 12, M, "logo", cap0=False, cap1=False)
    box(mb, 1.55, yo, zc + 0.1, 0.5, 0.03, 0.17, "logo", 0.012)   # fin
    for sd in (-1, 1): box(mb, 1.35, yo + sd * 0.1, S.thick(1.35) - 0.005, 0.5, 0.05, zc - S.thick(1.35), "tipmetal", 0.01)  # pylons
    x = -2.15; M = T(x, yo, top_z(x, P) - 0.01) @ RY(-90 + slope_deg(x, P))
    lathe_m(mb, [(0, 0.12), (0.25, 0.09), (0.45, 0.0)], 8, M @ Matrix.Diagonal((1.0, 1.6, 0.45, 1)), "logo")


def fx_sabers(mb, P, side, yo):  # Twin Sabers: guard ahead of the toe + pommel on the tail
    x = -1.0; z = S.thick(x)
    box(mb, x, yo, z - 0.005, 0.1, 0.62 * BW, 0.07, "spare", 0.02)
    for sd in (-1, 1):
        lathe_m(mb, [(0, 0.04), (0.1, 0.0)], 6, T(x, yo + sd * 0.31 * BW, z + 0.03) @ RX(-90 * sd), "spare", cap1=False)
    lathe_m(mb, [(0, 0.0), (0.04, 0.05), (0.08, 0.0)], 6, T(x - 0.06, yo, z + 0.035) @ RY(-90), "logo", cap0=False, cap1=False)
    for sd in (-1, 1): box(mb, -1.6, yo + sd * 0.12, S.thick(-1.6) - 0.005, 0.55, 0.035, 0.03, "steel", 0.01)  # fuller ridges
    x = 2.45; M = T(x, yo, top_z(x, P) - 0.01) @ RY(slope_deg(x, P))
    lathe_m(mb, [(0, 0.06), (0.05, 0.075), (0.09, 0.06), (0.12, 0.0)], 8, M, "spare", cap1=False)


def fx_crystal(mb, P, side, yo):  # Quartz Spire: crystal clusters growing from the shovels
    rnd = __import__("random").Random(17 + (0 if side == "L" else 1))
    for x0, n, sc in ((-2.35, 4, 1.0), (2.4, 3, 0.75)):
        for i in range(n):
            x = x0 + rnd.uniform(-0.14, 0.14); y = yo + rnd.uniform(-0.12, 0.12); r = rnd.uniform(0.045, 0.07) * sc; h = rnd.uniform(0.16, 0.34) * sc
            tilt = rnd.uniform(-28, 28); lean = rnd.uniform(-22, 22) + (-15 if x0 < 0 else 15)
            M = T(x, y, top_z(x, P) - 0.02) @ RY(lean) @ RX(tilt)
            lathe_m(mb, [(0, r * 0.9), (h, r), (h + r * 1.8, 0.0)], 6, M, "spare" if i % 2 == 0 else "logo", cap1=False)


def fx_bone(mb, P, side, yo):  # Wyrmbone: skull with horns on the nose, dorsal spine, tail spikes
    x = -2.45; z = top_z(x, P); sl = slope_deg(x, P)
    M = T(x, yo, z + 0.06) @ RY(-90 + sl * 0.7)
    lathe_m(mb, [(-0.12, 0.0), (-0.08, 0.13), (0.08, 0.15), (0.2, 0.12), (0.34, 0.08), (0.42, 0.0)], 8, M @ Matrix.Diagonal((1.25, 0.9, 1, 1)), "spare", cap0=False, cap1=False)
    for sd in (-1, 1):
        box(mb, x - 0.04, yo + sd * 0.085, z + 0.09, 0.06, 0.06, 0.05, "logo", 0.015)  # glowing eyes
        path = [(x + 0.05 + 0.13 * t, yo + sd * (0.11 + 0.1 * t), z + 0.13 + 0.22 * t - 0.06 * t * t) for t in (0, 0.33, 0.66, 1.0)]
        for i, (a, b_) in enumerate(zip(path, path[1:])):
            r0 = 0.05 * (1 - i / 3); r1 = 0.05 * (1 - (i + 1) / 3) + 0.004
            d = Vector(b_) - Vector(a); M2 = Matrix.Translation(a) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4()
            lathe_m(mb, [(0, r0), (d.length, r1)], 6, M2, "spare", cap0=False, cap1=False)
        box(mb, x - 0.2, yo + sd * 0.06, z + 0.0, 0.05, 0.04, 0.08, "spare", 0.01)  # fangs
    for xs in list(__import__("numpy").arange(-1.95, -1.0, 0.24)) + list(__import__("numpy").arange(1.2, 2.25, 0.24)):
        lathe_m(mb, [(0, 0.05), (0.04, 0.045), (0.13, 0.0)], 5, T(xs, yo, top_z(xs, P) - 0.01) @ RY(18), "spare", cap1=False)
    x = 2.62; M = T(x, yo, top_z(x, P) - 0.01) @ RY(slope_deg(x, P) + 40)
    lathe_m(mb, [(0, 0.06), (0.24, 0.0)], 5, M, "basket2", cap1=False)


FX = dict(crown=fx_crown, jets=fx_jets, sabers=fx_sabers, crystal=fx_crystal, bone=fx_bone)


def pfx_crown(mb, cx, cy):
    M = T(cx, cy, 3.40)
    lathe_m(mb, [(0, 0.06), (0.04, 0.075), (0.06, 0.07)], 8, M, "spare")
    for k in range(5):
        a = 2 * math.pi * k / 5; lathe_m(mb, [(0.05, 0.02), (0.12, 0.0)], 4, M @ T(0.065 * math.cos(a), 0.065 * math.sin(a), 0), "spare", cap1=False)
    lathe_m(mb, [(0.05, 0.0), (0.09, 0.03), (0.13, 0.0)], 4, M, "logo", cap0=False, cap1=False)


def pfx_jets(mb, cx, cy):
    lathe_m(mb, [(0, 0.012), (0.22, 0.008)], 6, T(cx, cy, 3.40), "tipmetal")
    lathe_m(mb, [(0.2, 0.0), (0.24, 0.04), (0.29, 0.04), (0.33, 0.0)], 8, T(cx, cy, 3.40), "spare", cap0=False, cap1=False)


def pfx_sabers(mb, cx, cy):
    lathe_m(mb, [(0, 0.04), (0.01, 0.13), (0.035, 0.13), (0.045, 0.04)], 12, T(cx, cy, 2.86), "spare")
    lathe_m(mb, [(0, 0.0), (0.04, 0.05), (0.09, 0.0)], 6, T(cx, cy, 3.39), "logo", cap0=False, cap1=False)


def pfx_crystal(mb, cx, cy):
    lathe_m(mb, [(0, 0.05), (0.12, 0.06), (0.24, 0.0)], 6, T(cx, cy, 3.39), "spare", cap1=False)
    lathe_m(mb, [(0, 0.03), (0.07, 0.035), (0.13, 0.0)], 6, T(cx + 0.04, cy, 3.40) @ RY(30), "logo", cap1=False)


def pfx_bone(mb, cx, cy):
    for k in range(3):
        a = 2 * math.pi * k / 3 + 0.4
        lathe_m(mb, [(0, 0.03), (0.2, 0.0)], 5, T(cx + 0.05 * math.cos(a), cy + 0.05 * math.sin(a), 0.32) @ RZ(math.degrees(a)) @ RY(150), "basket2", cap1=False)
    lathe_m(mb, [(0, 0.07), (0.05, 0.08), (0.1, 0.0)], 8, T(cx, cy, 3.39), "basket", cap1=False)


POLE_FX = dict(crown=pfx_crown, jets=pfx_jets, sabers=pfx_sabers, crystal=pfx_crystal, bone=pfx_bone)


# ------------------------------------------------------------------ materials / build
def mat_for(pid):
    name = "M_" + pid; m = bpy.data.materials.get(name)
    img_path = os.path.join(out_dir(pid), pid + "_color.png")
    img = bpy.data.images.get(pid + "_color.png")
    if img: img.filepath = img_path; img.reload()
    else: img = bpy.data.images.load(img_path)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    bsdf = [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"][0]
    tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.38
    return m


def collection(name, parent=None):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    par = parent or bpy.context.scene.collection
    if c.name not in [x.name for x in par.children]: par.children.link(c)
    return c


def build_pair(pid):
    P = S.BY_ID[pid]; coll = collection("Skis%d_" % S.BATCH[pid] + pid, collection("SKIS%d" % S.BATCH[pid])); m = mat_for(pid)
    info = dict(Id=pid, Name=P["Name"], Rarity=P["Rarity"], parts={})
    for side in ("L", "R"):
        mb, pts = ski_mesh(P, side); ob = mb.to_object(pid + "_Ski" + side, m, coll); info["parts"]["Ski" + side] = (ob.name, pts)
        mb, pts = pole_mesh(pid, side); ob = mb.to_object(pid + "_Pole" + side, m, coll); info["parts"]["Pole" + side] = (ob.name, pts)
    return info


def rbx(v): return (v[0], v[2], -v[1])


def part_data(obname, pts):
    ob = bpy.data.objects[obname]; vs = [ob.matrix_world @ v.co for v in ob.data.vertices]
    mn = [min(v[i] for v in vs) for i in range(3)]; mx = [max(v[i] for v in vs) for i in range(3)]
    c = [(mn[i] + mx[i]) / 2 for i in range(3)]; size = [mx[i] - mn[i] for i in range(3)]
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    att = {k: [round(x, 4) for x in rbx((p[0] - c[0], p[1] - c[1], p[2] - c[2]))] for k, p in pts.items()}
    return dict(Size=[round(abs(x), 4) for x in rbx(size)], Center=[round(x, 4) for x in rbx(c)], Attachments=att, Tris=tris)


INFO = {}


def build_all(ids=None):
    ids = ids or [p["Id"] for p in S.PAIRS]
    for p in ids: INFO[p] = build_pair(p)
    out = {}
    for pid in ids:
        inf = INFO[pid]
        out[pid] = dict(Name=inf["Name"], Rarity=inf["Rarity"], Parts={k: part_data(*v) for k, v in inf["parts"].items()})
    for bn in sorted(set(S.BATCH[p] for p in ids)):
        sub = {k: v for k, v in out.items() if S.BATCH[k] == bn}
        with open(os.path.join(ROOT, "assets", "models", "skis%d" % bn, "skis%d_parts.json" % bn), "w") as f: json.dump(sub, f, indent=1)
    return {pid: {k: v["Tris"] for k, v in d["Parts"].items()} for pid, d in out.items()}


def export_pair(pid):
    sizes = {}
    for kind, names in (("Skis", ("SkiL", "SkiR")), ("Poles", ("PoleL", "PoleR"))):
        obs = [bpy.data.objects[pid + "_" + n] for n in names]
        for o, n in zip(obs, names):
            other = bpy.data.objects.get(n)
            if other: other.name = n + "_tmp"
            o.name = n
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs: o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        p = os.path.join(out_dir(pid), pid + "_" + kind + ".fbx")
        bpy.ops.export_scene.fbx(filepath=p, use_selection=True, object_types={"MESH"}, apply_scale_options="FBX_SCALE_UNITS",
                                 axis_forward="Z", axis_up="Y", mesh_smooth_type="OFF", path_mode="COPY", embed_textures=True,
                                 bake_space_transform=False, use_triangles=True)
        for o, n in zip(obs, names): o.name = pid + "_" + n
        sizes[kind] = os.path.getsize(p)
    return sizes


def export_all(ids=None):
    return {p: export_pair(p) for p in (ids or [p["Id"] for p in S.PAIRS])}


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "skis1.blend"))
