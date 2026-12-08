# BladeArena — 5 skins for M Dragon v5 (batch v1). Theme = dragon through materials / energy / scales / fire / runes,
# NO animal-head guards (Daniil 21.11). Each skin rebuilds blade + centre + grip + pommel.
# Reuses the kunai v2 skin pipeline (kn2_lib -> fs1 -> hs1 -> ts1 -> ks1 -> kv4 -> kv3 -> kv2): hand-painted bake 2048,
# inverted-hull outline, ink seams, Neon glow + gem meshes, animated sub-parts (k.begin/end -> <tag>_Anim_<Name>).
# Anchors = Knife_M v5 (pre-grip-shift): Grip (0,-0.030), Tip (0,0.200) -> (0,0.230), Trail y -0.140 -> TrailA/B (+-0.007,-0.110).
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\kn2_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\dragon_skins"
GLOW_COL.update({
  "heartgold": ("#FFC21E", "#FFF8DC"), "heartruby": ("#E8102E", "#FF9AA8"),
  "hatchteal": ("#22FFC8", "#E0FFF6"), "yolk": ("#FFB41E", "#FFF8D8"),
  "wyrmfire": ("#8A2BFF", "#EAD8FF"), "firecore": ("#FF9AF0", "#FFFFFF"),
  "pearlflame": ("#FF5A1E", "#FFE6C8"), "pearl": ("#9AEBFF", "#FFFFFF"),
  "runecyan": ("#22E6FF", "#E0FFFF"), "runeviolet": ("#B44CFF", "#F2E2FF")})
SKINS.update({
 "dheart": dict(glow="heartgold", gem="heartruby", rim="#FFD8DC", pal={
    "GUN": ("#06030A", "#170A14", "#341626", "#946078"), "RED": ("#4A0410", "#B8102E", "#F23A50", "#FFC8CE"),
    "BRASS": ("#7A4200", "#EAA818", "#FFDC58", "#FFFBD8"), "STEEL": ("#6A4A58", "#D8B8C4", "#FFF2F6", "#FFFFFF"),
    "NAVY": ("#1A0410", "#4A0A22", "#7E1A3A", "#E08AA0"), "WRAP": ("#3A0410", "#8A0C24", "#C8283E", "#FFA8B2"),
    "WHITE": ("#8A7A66", "#ECE2CE", "#FFFBEE", "#FFFFFF"), "BLUE": ("#5A1A00", "#E0640A", "#FFA040", "#FFE8C8")}),
 "degg": dict(glow="hatchteal", gem="yolk", rim="#D8FFF0", pal={
    "NAVY": ("#020A0C", "#062428", "#0E4646", "#6AC0B0"), "BLUE": ("#03342C", "#0A8A6E", "#3AE0B4", "#D8FFF0"),
    "BRASS": ("#7A4A00", "#EAB020", "#FFE070", "#FFFCE0"), "STEEL": ("#5A7A70", "#CCEEE2", "#F6FFFB", "#FFFFFF"),
    "GUN": ("#040C0C", "#0E2220", "#20423C", "#7AAAA0"), "WRAP": ("#04301E", "#0C7040", "#2EB868", "#C8FFD8"),
    "RED": ("#5A2A00", "#E07A10", "#FFB848", "#FFF0D0"), "WHITE": ("#7E7A5E", "#ECE6CA", "#FFFCEC", "#FFFFFF")}),
 "dfire": dict(glow="wyrmfire", gem="firecore", rim="#EAD0FF", pal={
    "GUN": ("#06040A", "#16101E", "#2E2440", "#8A7AA8"), "NAVY": ("#120628", "#2E1260", "#5428A8", "#B898F0"),
    "BRASS": ("#7A4A00", "#E8B020", "#FFE070", "#FFFCE0"), "WHITE": ("#7E705A", "#E2D6BC", "#FFF8E8", "#FFFFFF"),
    "RED": ("#5A0438", "#C8188A", "#FF5AC8", "#FFE0F4"), "BLUE": ("#2A0A5A", "#7A28E0", "#B070FF", "#F0E0FF"),
    "STEEL": ("#4E4A62", "#B4AECC", "#F2F0FF", "#FFFFFF"), "WRAP": ("#0E0816", "#241838", "#44325E", "#9A88B8")}),
 "dpearl": dict(glow="pearlflame", gem="pearl", rim="#E0F4FF", pal={
    "BLUE": ("#041C6A", "#0C4AD0", "#3C9AFF", "#D0ECFF"), "NAVY": ("#020C36", "#08228A", "#1E52D8", "#A8C8FF"),
    "BRASS": ("#7A4600", "#EEAE1A", "#FFE064", "#FFFCE0"), "STEEL": ("#6A7EA8", "#D8E6FF", "#FAFCFF", "#FFFFFF"),
    "WHITE": ("#8A96B4", "#EEF4FF", "#FFFFFF", "#FFFFFF"), "WRAP": ("#4A040E", "#B0101E", "#EE3A3A", "#FFC8C0"),
    "RED": ("#6A1A00", "#E8500A", "#FF9A3A", "#FFE6C8"), "GUN": ("#060A1C", "#121C3E", "#28386E", "#8A9ACC")}),
 "drune": dict(glow="runecyan", gem="runeviolet", rim="#D0F8FF", pal={
    "GUN": ("#06070C", "#151826", "#2C3248", "#8A94B8"), "NAVY": ("#040A24", "#0C2260", "#1E4AB0", "#90B8FF"),
    "BRASS": ("#5A2C0A", "#B8682A", "#F0A860", "#FFE6C8"), "STEEL": ("#4A5A70", "#B4C8E0", "#EEF6FF", "#FFFFFF"),
    "WHITE": ("#7A8290", "#DCE2EC", "#FFFFFF", "#FFFFFF"), "WRAP": ("#120E14", "#2E2632", "#524658", "#A898B0"),
    "RED": ("#2A0A4A", "#6A20B0", "#A860F0", "#EED8FF"), "BLUE": ("#043A4A", "#0E9AB8", "#4AE4FF", "#E0FFFF")}),
})
GRIP_M, TIP_M, TRAIL_M = (0.0, -0.030), (0.0, 0.200), -0.140
GC = 0.032   # guard centre y

class KitDS(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"DS1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def finishDS(k, fx):
    return finishT(k, fx, grip=GRIP_M, tip=TIP_M, trail_y=TRAIL_M)

def dfx(ea, eb, ew=0.012, ey=0.060, extra=None):
    fx = {"Aura": (0, GC), "EdgeA": (ew, ey), "EdgeB": TIP_M, "EdgeC": (-ew, ey), "EnergyA": ea, "EnergyB": eb, "Spark": TIP_M}
    if extra: fx.update(extra)
    return fx

def sm(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
def lin(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]
def ell(cx, cy, rx, ry, ang=0.0, n=12):
    ca, sa = math.cos(ang), math.sin(ang); pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return ccw(pts)

def to_gem(k, objs):
    objs = objs if isinstance(objs, (list, tuple)) else [objs]
    for o in objs:
        for lst in (k.glow, k.parts, k.hull):
            if o in lst: lst.remove(o)
        k.gems.append(o)

def puff(k, poly, h, mat, side=None, d=(0.0018, 0.0006), zc=0.0, hull=True):
    """rounded ('pillow') slab."""
    side = mat if side is None else side
    i1 = inset(poly, d[1]); i2 = inset(poly, d[0])
    rings = [[(x, y, zc - h) for x, y in i2], [(x, y, zc - h * 0.82) for x, y in i1], [(x, y, zc - h * 0.42) for x, y in poly],
             [(x, y, zc + h * 0.42) for x, y in poly], [(x, y, zc + h * 0.82) for x, y in i1], [(x, y, zc + h) for x, y in i2]]
    segs = [mat, INK, side, INK, mat]
    n = len(poly); verts = []; faces = []; fm = []
    for r in rings: verts += r
    for kk in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((kk * n + i, kk * n + j, (kk + 1) * n + j, (kk + 1) * n + i)); fm.append(segs[kk])
    faces.append(tuple(reversed(range(n)))); fm.append(mat)
    faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n))); fm.append(mat)
    return k._mk(verts, faces, fm, hull, False)

def gemshape(k, poly, z0, h, d, both=True):
    """faceted crystal of any outline: base ring at z0, shoulder (inset d/2) at z0+0.7h, table (inset d) at z0+h. Neon gem mesh."""
    out = []
    for s in ((1, -1) if both else (1,)):
        rs = [[(x, y, s * z0) for x, y in poly], [(x, y, s * (z0 + 0.7 * h)) for x, y in inset(poly, d * 0.5)],
              [(x, y, s * (z0 + h)) for x, y in inset(poly, d)]]
        n = len(poly); verts = []; faces = []
        for r in rs: verts += r
        for kk in range(2):
            for i in range(n):
                j = (i + 1) % n; faces.append((kk * n + i, kk * n + j, (kk + 1) * n + j, (kk + 1) * n + i))
        faces.append(tuple(range(2 * n, 3 * n))); faces.append(tuple(reversed(range(n))))
        ob = k._mk(verts, faces, [0] * len(faces), False, True, smooth_angle=5)
        for f in ob.data.polygons: f.use_smooth = False
        to_gem(k, ob); out.append(ob)
    return out

def sphere(k, cy, r, n=14, rings=7, cx=0.0, glow=False, gem=False, mat=WHITE, rzk=0.72):
    prof = [(cy - r * math.cos(math.pi * i / rings), max(1e-6, r * math.sin(math.pi * i / rings))) for i in range(rings + 1)]
    prof[0] = (cy - r, 0.0); prof[-1] = (cy + r, 0.0)
    ob = k.lathe(prof, [mat] * rings, n=n, rzk=rzk, hull=not (glow or gem), glow=(glow or gem), cx=cx)
    if gem: to_gem(k, ob)
    return ob

def glow_line(k, pts, w, z, both=True):
    out = []
    for s in ((1, -1) if both else (1,)):
        P_ = []; N_ = []
        for i, p in enumerate(pts):
            a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)]); d = (b - a).normalized()
            P_.append(p); N_.append((-d.y, d.x))
        ws = w if isinstance(w, (list, tuple)) else [w] * len(pts)
        rings = [[(p[0] + nv[0] * u * ww / 2, p[1] + nv[1] * u * ww / 2, s * z + dz) for (u, dz) in ((1, 0.00018), (1, -0.00018), (-1, -0.00018), (-1, 0.00018))]
                 for p, nv, ww in zip(P_, N_, ws)]
        out.append(k.loft(rings, BLUE, cap0=BLUE, cap1=BLUE, hull=False, glow=True))
    return out

def taper_strip(k, pts, w0, w1, h, mat, pw=1.0, ch=0.0006, hull=True):
    n = len(pts); ws = [w0 + (w1 - w0) * (i / (n - 1)) ** pw for i in range(n)]
    return curve_strip(k, pts, ws, h, ch, mat, hull)

def sympoly(wf, y0, y1, ts, tipw=0.0):
    """symmetric blade outline: half-width wf(t) on both sides, y from y0..y1; tip point at t=1 when tipw=0."""
    R = [(wf(t), y0 + (y1 - y0) * t) for t in ts if t < 1.0]
    Lf = [(-x, y) for (x, y) in R]
    return ccw(R + [(0.0, y1)] + Lf[::-1])

def flat_blade(k, poly, h=0.0028, edge=STEEL, face=GUN, bev=0.0030):
    """flat-faced blade: bright bevelled slab + painted face plate on both sides (for decal-rich blades). returns face top z."""
    k.slab(poly, h, 0.0009, edge)
    k.plate(inset(poly, bev), h, 0.0007, 0.0005, face)
    return h + 0.0007

def grip_std(k, y0, y1, core, wrap, ring, rx=0.0110, rz=0.0098, count=7, tilts=(0.45,), ring_at=4):
    k.tube(y0, y1, rx - 0.0012, rz - 0.0012, core, n=10, ink=False)
    L = (y1 - y0 - 0.0090 - (count - 1) * 0.0022) / (count - 1)
    k.wraps2(y0 + 0.0010, count, L, 0.0022, rx, rz, wrap, ring_at=ring_at, ring_mat=ring, tilts=tilts)

def chev_grip(k, ys, mat=BRASS, hw=0.0104, z=0.0104, up=0.0040):
    for y in ys: k.ribbon([(-hw, y), (0.0, y - up), (hw, y)], 0.0018, z, 0.0004, mat)

def collar(k, y0, y1, r, mat=BRASS, band=None, glow=True, n=12):
    k.lathe([(y0, r - 0.0010), (y0 + 0.0008, r), (y1 - 0.0008, r), (y1, r - 0.0010)], [INK, mat, INK], n=n)
    if glow: k.tube(y0 + 0.35 * (y1 - y0), y0 + 0.65 * (y1 - y0), r + 0.0003, (r + 0.0003) * 0.74, n=n, ink=False, glow=True, hull=False)

def heart_pts(cx, cy, s, n=28):
    """upright heart in the side view (screen up = -X, lobes up, point down) centred near (cx, cy); s ~ m per unit."""
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        hx = 16 * math.sin(t) ** 3; hy = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t) + 2.5
        pts.append((cx - hy * s, cy + hx * s))
    return ccw(pts)

def pinpoly(poly, p):
    x, y = p; inside = False; n = len(poly)
    for i in range(n):
        x1, y1 = poly[i]; x2, y2 = poly[(i + 1) % n]
        if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1): inside = not inside
    return inside
