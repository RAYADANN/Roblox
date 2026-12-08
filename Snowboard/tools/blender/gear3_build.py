# Gear v3 (Blender 5.x): head-fix of v1 head/face/neck items + 14 fantasy items + 12 extra board graphics.
#   ROOT=r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT+r"\tools\blender\gear3_build.py").read()); build_all(); export_all(); save_blend()
# Textures first (VM): python3 tools/blender/gear3_textures.py
# Head fit = standard R15 head (dynamic default head 123480233606534: rounded cylinder r=0.578, h=1.182, eyes at +0.245 above
# head centre, measured in Studio 10.11). Roblox AddAccessory scales rigid accessories by a constant per body part
# (head (0.9689,0.9826,0.9689), torso (0.9716,1.0613,1.0040), Roblox axes) -> meshes are pre-divided by it around the attachment.
import bpy, bmesh, math, os, sys, importlib, json
from mathutils import Vector

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
OUT1 = os.path.join(ROOT, "assets", "models", "gear")
OUT3 = os.path.join(ROOT, "assets", "models", "gear3"); OUTB3 = os.path.join(OUT3, "boardparts")
SHOTS3 = os.path.join(ROOT, "docs", "reports", "shots", "gear3")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import gear_spec as G; importlib.reload(G)
import gear3_spec as G3; importlib.reload(G3)
import boards_spec as S; importlib.reload(S)

src = open(os.path.join(TOOLS, "gear_build.py")).read()
src = src.replace("1.50 + 0.10 * (1 - math.cos(a)) / 2", "it.get('zt0', 1.38) + 0.08 * (1 - math.cos(a)) / 2")
src = src.replace("(sx * 0.18, -0.575, 1.66), (0.09, 0.02, 0.17)", "(sx * 0.17, -0.575, 1.831), (0.085, 0.02, 0.16)")
GB = {"ROOT": ROOT, "__name__": "gb3"}
exec(src, GB)
GM, slab, tube, box, loft, rrect, grid_quads, cap, earclip, ring_ribbon = (GB[k] for k in
    ("GM", "slab", "tube", "box", "loft", "rrect", "grid_quads", "cap", "earclip", "ring_ribbon"))
ATT = GB["ATT"]

# ---------------------------------------------------------------- head fit (standard R15 head)
E = 0.45
GB["HC"] = Vector((0, 0.0, 1.60)); GB["HA"] = 0.67; GB["HB"] = 0.69; GB["HCZ"] = 0.70
GB["GZ"] = 1.586 + 0.235; GB["GR_"] = 0.62


def helmet_pt(th, ph, r_add=0.0, it=None):
    HC, HA, HB, HCZ = GB["HC"], GB["HA"], GB["HB"], GB["HCZ"]
    rf = math.sin(ph) ** E if ph < math.pi / 2 else 1.0
    x = (HA + r_add) * rf * math.sin(th); y = -(HB + r_add) * rf * math.cos(th)
    z = HC.z + (HCZ + r_add) * max(0.0, math.cos(ph)) ** E if ph < math.pi / 2 else HC.z - (ph - math.pi / 2) * 0.75
    return Vector((x, y + HC.y, z))


def dome_z(y):
    HC, HB, HCZ = GB["HC"], GB["HB"], GB["HCZ"]
    t = min(1.0, abs((y - HC.y) / HB)) ** (2 / E)
    return HC.z + HCZ * max(0.0, 1 - t) ** (E / 2)


def phi_bottom(th):
    c = math.cos(th)
    return math.radians(116 - 41 * max(0, c) ** 1.6 - 6 * max(0, -c) ** 2)


GB["helmet_pt"] = helmet_pt; GB["dome_z"] = dome_z; GB["phi_bottom"] = phi_bottom

KH = (0.9689, 0.9826, 0.9689); KT = (0.9716, 1.0613, 1.0040)   # Roblox axes x, y(up), z
HEAD_ATT = ("HatAttachment", "FaceFrontAttachment", "HairAttachment")


def prescale(gm, att_name):
    k = KH if att_name in HEAD_ATT else KT
    s = Vector((1 / k[0], 1 / k[2], 1 / k[1]))   # Blender x, y(=Roblox z), z(=Roblox y)
    a = ATT[att_name]
    gm.v = [tuple(a + Vector(((p[0] - a.x) * s.x, (p[1] - a.y) * s.y, (p[2] - a.z) * s.z))) for p in gm.v]


def att_name_of(vec):
    for k, v in ATT.items():
        if (v - vec).length < 1e-6: return k
    return None


_orig_finish = GB["_finish"]


def _finish(it_id, gm, ng, mat, coll, neon, att):
    nm = att_name_of(att)
    prescale(gm, nm)
    if ng is not None and ng.v: prescale(ng, nm)
    return _orig_finish(it_id, gm, ng, mat, coll, neon, att)


GB["_finish"] = _finish


# ---------------------------------------------------------------- helpers
def gsweep(gm, path, radii, n, sw, cap0=True, cap1=True, squash=1.0, up=None, closed=False):
    path = [Vector(p) for p in path]; rings = []
    m = len(path)
    for i, p in enumerate(path):
        if closed: d = path[(i + 1) % m] - path[i - 1]
        else: d = path[min(i + 1, m - 1)] - path[max(i - 1, 0)]
        d = d.normalized(); u = Vector(up) if up is not None else (Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0)))
        a = d.cross(u).normalized(); b = a.cross(d).normalized(); r = radii[i]
        if r <= 1e-5: rings.append([gm.vert(p)]); continue
        rings.append([gm.vert(p + a * (r * math.cos(2 * math.pi * k / n)) + b * (r * squash * math.sin(2 * math.pi * k / n))) for k in range(n)])
    pairs = list(range(m - 1)) + ([m - 1] if closed else [])
    for j in pairs:
        A, B = rings[j], rings[(j + 1) % m]
        if len(B) == 1:
            for k in range(n): gm.face([A[k], A[(k + 1) % n], B[0]], sw)
        elif len(A) == 1:
            for k in range(n): gm.face([A[0], B[(k + 1) % n], B[k]], sw)
        else:
            for k in range(n): gm.quad(A[k], A[(k + 1) % n], B[(k + 1) % n], B[k], sw)
    if not closed:
        if cap0 and len(rings[0]) > 1: gm.face(list(reversed(rings[0])), sw)
        if cap1 and len(rings[-1]) > 1: gm.face(rings[-1], sw)


def plate3(gm, poly, origin, ax_u, ax_v, ax_n, t, sw, sw_side=None):
    o, U, V, N = Vector(origin), Vector(ax_u), Vector(ax_v), Vector(ax_n)
    slab(gm, poly, -t / 2, t / 2, sw, xf=lambda a, b, d: tuple(o + U * a + V * b + N * d), sw_side=sw_side)


def harness(gm, sw="strap", buckle="buckle", y0=0.50):
    for sx in (-1, 1):
        pts = [(sx * 0.40, y0 + 0.05, 0.62), (sx * 0.42, 0.30, 1.06), (sx * 0.42, 0.0, 1.12), (sx * 0.42, -0.34, 1.07),
               (sx * 0.42, -0.535, 0.80), (sx * 0.42, -0.545, 0.25), (sx * 0.44, -0.54, -0.05)]
        tube(gm, pts, 0.16, 0.035, sw, up=Vector((sx, 0, 0)))
    tube(gm, [(-0.42, -0.565, 0.56), (0.42, -0.565, 0.56)], 0.07, 0.025, sw, up=Vector((0, 0, 1)))
    box(gm, (0, -0.59, 0.56), (0.14, 0.03, 0.10), buckle)
    box(gm, (0, y0 + 0.08, 0.30), (0.95, 0.10, 0.80), sw, bev=0.06)   # back plate


# ---------------------------------------------------------------- new items
def it_round(it):
    return dict(it, shape="round", pattern=None)


def b_horns(it):
    gm, ng = GB["helmet"](it_round(it))
    gm.names = list(it["pal"].keys())
    for sd in (-1, 1):
        p0 = helmet_pt(sd * math.radians(70), math.radians(42), -0.02)
        path = [p0, p0 + Vector((sd * 0.14, 0.02, 0.10)), p0 + Vector((sd * 0.28, -0.02, 0.28)), p0 + Vector((sd * 0.32, -0.14, 0.48)),
                p0 + Vector((sd * 0.26, -0.28, 0.60))]
        gsweep(gm, path, [0.13, 0.11, 0.08, 0.05, 0.0], 8, "horn")
        ring = [p0 + Vector((sd * 0.03, 0, 0.03)) + Vector((0.15 * math.cos(a), 0.15 * math.sin(a), 0)) for a in [2 * math.pi * k / 10 for k in range(10)]]
        gsweep(ng, ring, [0.03] * 10, 6, "n", closed=True)
    return gm, ng


def b_crown(it):
    gm = GM(it["pal"].keys()); ng = GM(); N = 24
    z0, z1 = 1.98, 2.17
    rings = [[(r * math.cos(2 * math.pi * i / N), r * math.sin(2 * math.pi * i / N), z) for i in range(N)] for r, z in ((0.615, z0), (0.635, z1))]
    inner = [[(r * math.cos(2 * math.pi * i / N), r * math.sin(2 * math.pi * i / N), z) for i in range(N)] for r, z in ((0.585, z0), (0.60, z1))]
    oi = [[gm.vert(p) for p in r] for r in rings]; ii = [[gm.vert(p) for p in r] for r in inner]
    grid_quads(gm, oi, True, lambda i, j: "main"); grid_quads(gm, list(reversed(ii)), True, lambda i, j: "main")
    for i in range(N):
        k = (i + 1) % N; gm.quad(oi[1][i], oi[1][k], ii[1][k], ii[1][i], "trim"); gm.quad(ii[0][i], ii[0][k], oi[0][k], oi[0][i], "trim")
    ring_ribbon(gm, [Vector((0.64 * math.cos(2 * math.pi * i / N), 0.64 * math.sin(2 * math.pi * i / N), z0 + 0.03)) for i in range(N)], 0.05, 0.02)
    gm.sw = [("trim" if s == "n" else s) for s in gm.sw]
    for k in range(8):
        a = -math.pi / 2 + 2 * math.pi * k / 8; tall = k % 2 == 0; h = 0.36 if tall else 0.20
        if k == 0: h = 0.46
        c = Vector((0.625 * math.cos(a), 0.625 * math.sin(a), z1 - 0.02)); out = Vector((math.cos(a), math.sin(a), 0))
        tip = c + Vector((0, 0, h)) + out * 0.06
        gsweep(gm, [c, c + (tip - c) * 0.55, tip], [0.075, 0.06, 0.0], 4, "spike")
        if tall:
            g = c + out * 0.05 + Vector((0, 0, -0.08))
            gsweep(ng, [g - out * 0.02, g + out * 0.05, g + out * 0.07], [0.05, 0.05, 0.0], 4, "n", up=Vector((0, 0, 1)))
    return gm, ng


def b_beanie(it):
    gm = GM(it["pal"].keys()); ng = GM(); N = 20
    def zb(a): return 1.80 + 0.17 * max(0.0, -math.sin(a)) ** 2   # a: angle, front = -Y
    ts = [0.0, 0.12, 0.26, 0.45, 0.65, 0.82, 0.93, 1.0]
    def ring(t, inset):
        pts = []
        for i in range(N):
            a = 2 * math.pi * i / N; z0 = zb(a); z = z0 + (2.29 - z0) * t
            r = 0.645 * max(0.0, 1 - (max(0.0, t - 0.35) / 0.65) ** 2.6) ** 0.385 - inset
            if t < 0.26: r = 0.665 - inset
            pts.append((max(r, 0.0) * math.cos(a), max(r, 0.0) * math.sin(a), z))
        return pts
    outer = [[gm.vert(p) for p in ring(t, 0.0)] for t in ts[:-1]]
    inner = [[gm.vert(p) for p in ring(t, 0.05)] for t in ts[:-1]]
    def swf(i, j): return "band" if j < 2 else "main"
    grid_quads(gm, outer, True, swf); grid_quads(gm, list(reversed(inner)), True, lambda i, j: "inner")
    cap(gm, outer[-1], (0, 0, 2.29), "main"); cap(gm, list(reversed(inner[-1])), (0, 0, 2.24), "inner")
    for i in range(N): k = (i + 1) % N; gm.quad(inner[0][i], inner[0][k], outer[0][k], outer[0][i], "band")
    for sd in (-1, 1):
        if it["ears"] == "cat":
            base = Vector((sd * 0.36, 0.02, 2.17)); tip = base + Vector((sd * 0.10, 0.02, 0.32))
            fr = [(-0.15, 0), (0.15, 0), (0.0, 0.33)]
            plate3(gm, fr, base, (1, 0, 0), (sd * 0.30, 0.05, 0.95), (0, 1, 0), 0.10, "ear")
            plate3(gm, [(-0.09, 0.03), (0.09, 0.03), (0.0, 0.24)], base + Vector((0, -0.055, 0.01)), (1, 0, 0), (sd * 0.30, 0.05, 0.95), (0, 1, 0), 0.02, "earin")
        else:
            base = Vector((sd * 0.20, 0.04, 2.22))
            path = [base, base + Vector((sd * 0.05, 0.02, 0.25)), base + Vector((sd * 0.12, 0.05, 0.52)), base + Vector((sd * 0.24, 0.10, 0.72)), base + Vector((sd * 0.36, 0.16, 0.80))]
            gsweep(gm, path, [0.11, 0.12, 0.11, 0.08, 0.0], 8, "ear", squash=0.45, up=Vector((0, -1, 0)))
            inn = [p + Vector((0, -0.04, 0)) for p in path]
            gsweep(gm, inn, [0.06, 0.07, 0.065, 0.045, 0.0], 6, "earin", squash=0.3, up=Vector((0, -1, 0)))
    gsweep(gm, [(0, 0, 2.28), (0, 0, 2.36), (0, 0, 2.42)], [0.10, 0.12, 0.0], 8, "band") if it["ears"] == "none" else None
    return gm, ng


def b_shark(it):
    gm, ng = GB["helmet"](it_round(it))
    gm.names = list(it["pal"].keys())
    HC = GB["HC"]
    fin = [(-0.30, 0.0), (-0.05, 0.12), (0.18, 0.36), (0.40, 0.52), (0.36, 0.30), (0.42, 0.0)]
    top = Vector((0, 0.05, dome_z(0.05) - 0.06))
    plate3(gm, fin, top, (0, 1, 0), (0, 0, 1), (1, 0, 0), 0.08, "fin")
    for k in range(9):   # teeth along front brim
        th = math.radians(-56 + k * 14); ph = phi_bottom(th) * 0.995
        p = helmet_pt(th, ph, 0.005); out = Vector((p.x, p.y, 0)).normalized()
        a = Vector((math.cos(th), math.sin(th), 0)) * 0.05
        v = [gm.vert(p - a), gm.vert(p + a), gm.vert(p + Vector((0, 0, -0.11)) + out * 0.01), gm.vert(p - out * 0.04)]
        gm.face([v[0], v[1], v[2]], "tooth"); gm.face([v[1], v[0], v[3]], "tooth"); gm.face([v[0], v[2], v[3]], "tooth"); gm.face([v[2], v[1], v[3]], "tooth")
    for sd in (-1, 1):   # eyes
        p = helmet_pt(sd * math.radians(52), math.radians(66), 0.0); out = (p - Vector((0, 0, p.z)) - HC * 0).normalized()
        n = Vector((p.x, p.y - HC.y, 0)).normalized()
        gsweep(gm, [p - n * 0.02, p + n * 0.03], [0.085, 0.085], 10, "belly")
        gsweep(gm, [p + n * 0.025, p + n * 0.045], [0.05, 0.05], 8, "eye")
    return gm, ng


def b_halo(it):
    gm = GM(it["pal"].keys()); ng = GM(); N = 24; z = 2.62; R = 0.44
    ring = [(R * math.cos(2 * math.pi * i / N), R * math.sin(2 * math.pi * i / N), z) for i in range(N)]
    gsweep(gm, ring, [0.035] * N, 8, "main", closed=True)
    ring_ribbon(ng, [Vector((R * math.cos(2 * math.pi * i / N), R * math.sin(2 * math.pi * i / N), z)) for i in range(N)], 0.05, 0.05)
    return gm, ng


def b_visor(it):
    gm = GM(it["pal"].keys()); ng = GM(); gxf = GB["gxf"]
    ol = [(-0.66, -0.06), (-0.62, 0.12), (-0.20, 0.16), (0.0, 0.11), (0.20, 0.16), (0.62, 0.12), (0.66, -0.06), (0.30, -0.13), (0.0, -0.07), (-0.30, -0.13)]
    slab(gm, ol, 0.0, 0.07, "frame", xf=lambda a, b, d: gxf(a, b, d))
    il = [(x * 0.94, y * 0.80) for x, y in ol]
    slab(gm, il, 0.07, 0.085, "lens", xf=lambda a, b, d: gxf(a, b, d))
    band = [(-0.98, -0.03), (-0.98, 0.05), (0.98, 0.05), (0.98, -0.03)]
    slab(gm, [(x, y) for x, y in band], -0.01, 0.03, "frame", xf=lambda a, b, d: gxf(a, b, d))
    for sd in (-1, 1):
        u = sd * 0.97; c = Vector(gxf(u, 0.01, 0.03)); n = (Vector(gxf(u, 0.01, 0.1)) - c).normalized()
        gsweep(gm, [c - n * 0.02, c + n * 0.05, c + n * 0.07], [0.11, 0.11, 0.08], 10, "ear")
        gsweep(ng, [c + n * 0.068, c + n * 0.075], [0.06, 0.06], 10, "n")
    GZ = GB["GZ"]; a0 = 0.98 / GB["GR_"]; R = 0.625; m = 14
    pts = [(R * math.sin(a0 + (2 * math.pi - 2 * a0) * k / m), -R * math.cos(a0 + (2 * math.pi - 2 * a0) * k / m), GZ + 0.01) for k in range(m + 1)]
    tube(gm, pts, 0.10, 0.03, "strap", up=Vector((0, 0, 1)))
    line = [gxf(u, 0.02, 0.09) for u in [-0.58 + 1.16 * k / 12 for k in range(13)]]
    tube(ng, line, 0.035, 0.012, "n", up=Vector((0, 0, 1)))
    for sd in (-1, 1): tube(ng, [gxf(sd * 0.60, 0.10, 0.075), gxf(sd * 0.25, 0.135, 0.075)], 0.025, 0.012, "n", up=Vector((0, 0, 1)))
    return gm, ng


def b_fox(it):
    gm = GM(it["pal"].keys()); ng = GM(); gxf = GB["gxf"]
    ol = [(0.0, -0.52), (0.22, -0.46), (0.40, -0.28), (0.47, 0.0), (0.46, 0.22), (0.50, 0.46), (0.42, 0.72), (0.26, 0.44), (0.0, 0.40)]
    ol = ol + [(-x, y) for x, y in reversed(ol[1:-1])]
    slab(gm, ol, 0.02, 0.07, "main", xf=lambda a, b, d: gxf(a, b, d))
    for sd in (-1, 1):   # inner ears red, eye slits, cheek marks
        slab(gm, [(sd * 0.40, 0.48), (sd * 0.30, 0.48), (sd * 0.40, 0.64)][::sd], 0.07, 0.08, "red", xf=lambda a, b, d: gxf(a, b, d))
        slab(gm, [(sd * 0.08, 0.02), (sd * 0.30, 0.08), (sd * 0.30, 0.12), (sd * 0.10, 0.07)][::sd], 0.07, 0.078, "dark", xf=lambda a, b, d: gxf(a, b, d))
        for k in range(2):
            y = -0.10 - k * 0.09
            slab(gm, [(sd * 0.26, y), (sd * 0.43, y + 0.03), (sd * 0.43, y + 0.06), (sd * 0.27, y + 0.04)][::sd], 0.07, 0.078, "red", xf=lambda a, b, d: gxf(a, b, d))
    slab(gm, [(-0.05, 0.22), (0.0, 0.34), (0.05, 0.22), (0.0, 0.15)], 0.07, 0.08, "red", xf=lambda a, b, d: gxf(a, b, d))
    c = Vector(gxf(0, -0.16, 0.06)); n = (Vector(gxf(0, -0.16, 0.2)) - c).normalized()
    gsweep(gm, [c, c + n * 0.10 + Vector((0, 0, -0.02)), c + n * 0.20 + Vector((0, 0, -0.05))], [0.15, 0.10, 0.04], 8, "main", squash=0.7)
    gsweep(gm, [c + n * 0.19 + Vector((0, 0, -0.05)), c + n * 0.23 + Vector((0, 0, -0.06))], [0.045, 0.0], 6, "dark")
    gsweep(gm, [c + n * 0.03 + Vector((0, 0, 0.11)), c + n * 0.10 + Vector((0, 0, 0.06))], [0.02, 0.0], 4, "gold") if False else None
    GZ = GB["GZ"]; a0 = 0.47 / GB["GR_"]; R = 0.625; m = 16
    pts = [(R * math.sin(a0 + (2 * math.pi - 2 * a0) * k / m), -R * math.cos(a0 + (2 * math.pi - 2 * a0) * k / m), GZ) for k in range(m + 1)]
    tube(gm, pts, 0.08, 0.03, "strap", up=Vector((0, 0, 1)))
    return gm, ng


def b_icewings(it):
    gm = GM(it["pal"].keys()); ng = GM(); harness(gm, "strap", "buckle")
    gsweep(gm, [(0, 0.60, 0.05), (0, 0.80, 0.30), (0, 0.66, 0.70)], [0.16, 0.20, 0.0], 6, "main")
    for sd in (-1, 1):
        for k, (ang, L, w) in enumerate(((58, 2.30, 0.46), (32, 2.05, 0.42), (8, 1.70, 0.36), (-18, 1.25, 0.30))):
            a = math.radians(ang); o = Vector((sd * 0.20, 0.70 + 0.05 * k, 0.45))
            U = Vector((sd * math.cos(a), 0.22, math.sin(a))).normalized(); V = Vector((0, 1, 0)).cross(U).normalized()
            V = -V if V.z < 0 else V
            poly = [(0, 0), (L * 0.35, w / 2), (L, 0.02), (L * 0.55, -w / 2)]
            plate3(gm, poly, o, U, V, Vector((0, 1, 0)), 0.05, "wing" if k % 2 == 0 else "wing2")
            if k < 2: tube(ng, [o + U * (L * 0.1) + V * (w * 0.28), o + U * (L * 0.35) + V * (w / 2), o + U * L + V * 0.02], 0.03, 0.03, "n", up=Vector((0, 1, 0)))
    return gm, ng


def b_jetpack(it):
    gm = GM(it["pal"].keys()); ng = GM(); harness(gm, "strap", "buckle")
    for sd in (-1, 1):
        x = sd * 0.30; y = 0.86
        gsweep(gm, [(x, y, -0.50), (x, y, 0.40), (x, y, 0.52), (x, y, 0.60)], [0.23, 0.23, 0.18, 0.0], 12, "tank")
        gsweep(gm, [(x, y, -0.46), (x, y, -0.60), (x, y, -0.80)], [0.17, 0.15, 0.20], 12, "nozzle", cap1=False)
        gsweep(gm, [(x, y, -0.78), (x, y, -0.62)], [0.17, 0.05], 10, "dark", cap0=False)
        gsweep(ng, [(x, y, -0.70), (x, y, -0.74)], [0.13, 0.13], 10, "n")
        box(gm, (x, y, 0.15), (0.48, 0.48, 0.07), "dark")
    box(gm, (0, 0.76, 0.0), (0.42, 0.20, 0.90), "main", bev=0.05)
    box(gm, (0, 0.88, 0.20), (0.18, 0.06, 0.20), "buckle")
    return gm, ng


def b_rocket(it):
    gm = GM(it["pal"].keys()); ng = GM(); harness(gm, "strap", "buckle")
    x, y = 0.0, 0.92
    gsweep(gm, [(x, y, -0.55), (x, y, 0.45)], [0.30, 0.30], 14, "main", cap1=False)
    gsweep(gm, [(x, y, 0.45), (x, y, 0.75), (x, y, 0.95), (x, y, 1.05)], [0.30, 0.24, 0.12, 0.0], 14, "red", cap0=False)
    gsweep(gm, [(x, y, -0.52), (x, y, -0.66), (x, y, -0.76)], [0.20, 0.17, 0.22], 12, "dark", cap1=False)
    gsweep(ng, [(x, y, -0.70), (x, y, -0.73)], [0.16, 0.16], 10, "n")
    for k in range(3):
        a = math.radians(90 + 120 * k); d = Vector((math.cos(a), math.sin(a), 0))
        fin = [(0.0, 0.0), (0.30, -0.15), (0.32, -0.42), (0.0, -0.25)]
        plate3(gm, fin, Vector((x, y, -0.20)) + d * 0.28, d, (0, 0, 1), d.cross(Vector((0, 0, 1))), 0.05, "red")
    c = Vector((x, y + 0.29, 0.20))
    gsweep(gm, [c, c + Vector((0, 0.04, 0))], [0.15, 0.15], 12, "dark")
    gsweep(gm, [c + Vector((0, 0.04, 0)), c + Vector((0, 0.055, 0))], [0.11, 0.11], 12, "window")
    return gm, ng


def b_longscarf(it):
    gm, ng = GB["buff"](dict(it, shape="buff", zt0=1.22))
    gm.names = list(it["pal"].keys())
    box(gm, (0.20, -0.62, 1.10), (0.24, 0.14, 0.20), "main", bev=0.05)
    two = "tail2" in it["pal"]
    tails = ([(0.60, 0.20, 1.06), (0.40, 0.62, 1.04), (0.30, 1.05, 1.02), (0.42, 1.50, 1.06), (0.36, 1.95, 1.00), (0.48, 2.40, 1.04), (0.40, 2.80, 0.98)],
             [(-0.50, 0.40, 1.02), (-0.30, 0.75, 0.92), (-0.38, 1.15, 0.86), (-0.26, 1.55, 0.78), (-0.36, 1.95, 0.74)])
    for k, pts in enumerate(tails):
        for j in range(len(pts) - 1):
            tube(gm, [pts[j], pts[j + 1]], 0.34 - 0.06 * k, 0.04, ("tail2" if (two and j % 2) else "tail"), up=Vector((0, 0.15, 1)))
    return gm, ng


def b_cape(it):
    gm = GM(it["pal"].keys()); ng = GM()
    N = 22; rows = []
    zs = [0.98, 0.70, 0.30, -0.10, -0.50, -0.90, -1.25]
    for j, z in enumerate(zs):
        t = j / (len(zs) - 1); hw = 0.80 + 0.40 * t; yb = 0.56 + 0.40 * t ** 1.4
        row = []
        for i in range(N):
            u = -1 + 2 * i / (N - 1); x = hw * u
            y = yb + 0.06 * t * math.sin(u * 7.5) + (0.10 * (1 - t) * (abs(u) ** 2) * -1)
            row.append((x, y, z))
        rows.append(row)
    oi = [[gm.vert(p) for p in r] for r in rows]
    ii = [[gm.vert((p[0], p[1] - 0.035, p[2])) for p in r] for r in rows]
    grid_quads(gm, oi, False, lambda i, j: "main"); grid_quads(gm, [list(reversed(r)) for r in ii], False, lambda i, j: "lining")
    for j in range(len(rows) - 1):
        for side in (0, N - 1):
            a, b = oi[j][side], oi[j + 1][side]; c, d = ii[j + 1][side], ii[j][side]
            gm.quad(a, b, c, d, "trim") if side == 0 else gm.quad(b, a, d, c, "trim")
    tube(gm, [Vector(p) + Vector((0, 0.02, 0.03)) for p in rows[-1]], 0.10, 0.03, "trim", up=Vector((0, 1, 0)))
    tube(ng, [Vector(p) + Vector((0, 0.03, 0.10)) for p in rows[-1]], 0.04, 0.02, "n", up=Vector((0, 1, 0)))
    col = [Vector((0.66 * math.sin(a), -0.62 * math.cos(a), 1.02)) for a in [math.radians(-110 + 220 * k / 14) for k in range(15)]]
    col = [Vector((p.x, -p.y, p.z)) for p in col]
    tube(gm, col, 0.14, 0.04, "trim", up=Vector((0, 0, 1)))
    for sd in (-1, 1):
        c = Vector((sd * 0.40, -0.50, 1.00)); gsweep(gm, [c, c + Vector((0, -0.05, 0))], [0.09, 0.09], 10, "clasp")
        tube(gm, [c, Vector((sd * 0.62, 0.20, 1.02)), Vector((sd * 0.72, 0.56, 0.98))], 0.08, 0.025, "trim", up=Vector((0, 0, 1)))
    return gm, ng


BUILD3 = {"horns": b_horns, "crown": b_crown, "beanie": b_beanie, "shark": b_shark, "halo": b_halo, "visor": b_visor, "fox": b_fox,
          "icewings": b_icewings, "jetpack": b_jetpack, "rocket": b_rocket, "longscarf": b_longscarf, "cape": b_cape}

FIXED_CATS = ("Helmets", "Goggles", "Neck")   # v1 items re-fitted


def build_item3(it):
    coll = GB["_coll"]("Gear_" + it["Id"]); mat = GB["mat_pal"](it["Id"], os.path.join(OUT3, it["Id"] + "_pal.png"))
    gm, ng = BUILD3[it["shape"]](it)
    objs, rec = GB["_finish"](it["Id"], gm, ng, mat, coll, it.get("neon"), ATT[it["Att"]])
    for v in rec.values(): v["att"] = it["Att"]
    GB["META"][it["Id"]] = dict(meta={k: it[k] for k in ("Id", "Name", "Cat", "Rarity")}, neon=it.get("neon"), parts=rec)
    return {k: v["tris"] for k, v in rec.items()}


def build_decks3():
    BB = {"ROOT": ROOT, "__name__": "bbx"}; exec(open(os.path.join(TOOLS, "boards_build.py")).read(), BB)
    coll = GB["_coll"]("BoardParts3"); res = {}
    for bid, gs in G3.GRAPHICS3.items():
        b = S.BY_ID[bid]
        for g in gs:
            nm = "Deck_%s_%s" % (bid, g)
            mb = BB["MB"](); BB["build_deck"](mb, b)
            m = bpy.data.materials.get("M_" + nm) or bpy.data.materials.new("M_" + nm)
            m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
            out = nt.nodes.new("ShaderNodeOutputMaterial"); bs = nt.nodes.new("ShaderNodeBsdfPrincipled"); tx = nt.nodes.new("ShaderNodeTexImage")
            p = os.path.join(OUTB3, nm + ".png"); img = bpy.data.images.get(nm + ".png")
            if img: img.filepath = p; img.reload()
            else: img = bpy.data.images.load(p)
            tx.image = img; nt.links.new(tx.outputs["Color"], bs.inputs["Base Color"]); bs.inputs["Roughness"].default_value = 0.42
            nt.links.new(bs.outputs[0], out.inputs[0])
            o = mb.to_object(nm, m, coll); o["sb_gear"] = 1; GB["_clean"](o); res[nm] = GB["_rec"](o)
    GB["META"]["BoardParts3"] = res
    return {k: v["tris"] for k, v in res.items()}


def build_all():
    GB["clear_gear"](); GB["build_mannequin"](); out = {}
    for it in G.ITEMS:
        if it["Cat"] in FIXED_CATS: out[it["Id"]] = GB["build_item"](it)
    for it in G3.ITEMS3: out[it["Id"]] = build_item3(it)
    out["decks"] = build_decks3()
    with open(os.path.join(OUT3, "gear3_meta.json"), "w") as f: json.dump(GB["META"], f, indent=1)
    return out


CAT3 = {"Helmets": "Gear3_Helmets", "Goggles": "Gear3_Goggles", "Neck": "Gear3_Neck", "Backpacks": "Gear3_Backpacks"}


def _cat_of(o):
    c = o.users_collection[0].name if o.users_collection else ""
    if not c.startswith("Gear_"): return None
    iid = c[5:]; it = G3.BY_ID3.get(iid) or G.BY_ID.get(iid)
    return it and it["Cat"]


def export_all():
    res = {}
    for cat, fn in CAT3.items():
        objs = [o for o in bpy.data.objects if o.get("sb_gear") and _cat_of(o) == cat]
        p = os.path.join(OUT3, fn + ".fbx"); GB["_export"](objs, p); res[fn] = (len(objs), os.path.getsize(p))
    decks = list(bpy.data.collections["BoardParts3"].objects)
    for half, names in (("A", ("Glacier", "Sunset", "Thunder")), ("B", ("Aurora", "Phoenix", "Comet"))):
        objs = [o for o in decks if o.name.split("_")[1] in names]
        p = os.path.join(OUTB3, "BoardParts3_%s.fbx" % half); GB["_export"](objs, p); res["BoardParts3_" + half] = (len(objs), os.path.getsize(p))
    return res


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT3, "gear3.blend"))
