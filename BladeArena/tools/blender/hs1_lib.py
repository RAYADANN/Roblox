# BladeArena — 5 skins for I Hunter v5. Reuses the stiletto/tactical skin pipeline (ss1-style: ts1_lib -> ks1_lib -> kv4 -> kv3 -> kv2):
# hand-painted bake 2048, inverted-hull outline, ink seams, separate Neon glow + gem meshes, animated sub-parts
# (k.begin/end -> <tag>_Anim_<Name>, origin = pivot). Anchors identical to Knife_I v5 (pre-grip-shift coords):
# blade y 0.028..0.196, Grip (0,-0.040), Tip (-0.005,0.196), Trail y -0.118 -> after shift Tip (-0.005,0.236), Trail (+-0.007,-0.078).
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\ts1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\hunter_skins"
GLOW_COL.update({"turq": ("#2EE8D2", "#E0FFF8"), "sunset": ("#FF7A2A", "#FFE6CC"), "emerald": ("#22F08A", "#DCFFEA"),
                 "doubloon": ("#FFC81E", "#FFFBE0"), "ember": ("#FF4A1E", "#FFE0C8"), "firecore": ("#FFD24A", "#FFFBE6"),
                 "ghost": ("#4A9CFF", "#E4F0FF"), "moss": ("#B8FF3C", "#F4FFE0"), "honey": ("#FFB41E", "#FFF6D8"),
                 "nectar": ("#FF5A8C", "#FFE4EE")})
SKINS.update({
 "outlaw": dict(glow="turq", gem="sunset", rim="#FFE2B8", pal={
    "WRAP": ("#3A1C08", "#7E4418", "#C07A3A", "#F2C08A"), "STEEL": ("#5E646E", "#BEC4CE", "#F6F8FC", "#FFFFFF"),
    "BRASS": ("#6A3A06", "#C8861E", "#F4C85A", "#FFF4D0"), "BLUE": ("#04504A", "#10A898", "#46E6CC", "#D8FFF6"),
    "NAVY": ("#2A1206", "#4E2610", "#7E4620", "#C08860"), "GUN": ("#16141A", "#34303A", "#5E5866", "#B0A8B8"),
    "RED": ("#5A1804", "#C8501A", "#FF8A40", "#FFDCB8"), "WHITE": ("#8A7050", "#E0C8A0", "#FFF2DA", "#FFFFFF")}),
 "corsair": dict(glow="emerald", gem="doubloon", rim="#FFE6A8", pal={
    "BRASS": ("#7A4200", "#E8A818", "#FFE058", "#FFFCD8"), "WRAP": ("#2A1206", "#5E2E12", "#9A5A2A", "#E0A878"),
    "NAVY": ("#04202E", "#0C4A62", "#1E86A0", "#A8E8F4"), "WHITE": ("#8A6E3E", "#E4CC96", "#FFF0CC", "#FFFFFF"),
    "RED": ("#4A0410", "#B8142C", "#FF4A50", "#FFC8B8"), "GUN": ("#0E0E14", "#24242E", "#46465A", "#A0A0B8"),
    "STEEL": ("#566070", "#B8C4D0", "#F2F8FF", "#FFFFFF"), "BLUE": ("#06402A", "#12925A", "#3EE08E", "#D0FFE4")}),
 "mammoth": dict(glow="ember", gem="firecore", rim="#FFD8B0", pal={
    "WHITE": ("#8A7656", "#E2D2AE", "#FFF6E0", "#FFFFFF"), "WRAP": ("#1E0E06", "#4A2812", "#7E4C26", "#C49064"),
    "GUN": ("#22201E", "#4A4642", "#7E7870", "#CEC6BA"), "STEEL": ("#585C66", "#ACB2BE", "#E8ECF2", "#FFFFFF"),
    "RED": ("#4A0E04", "#A8301A", "#E8643A", "#FFC8A0"), "BRASS": ("#4A2A10", "#946030", "#D6A066", "#FFE6C4"),
    "NAVY": ("#2E1A0E", "#5E3A20", "#946238", "#D8A87A"), "BLUE": ("#3A1A0A", "#7A3A16", "#C06A2E", "#FFC890")}),
 "antler": dict(glow="ghost", gem="moss", rim="#D0E4FF", pal={
    "WHITE": ("#7E7A70", "#DEDAD0", "#FFFCF4", "#FFFFFF"), "BRASS": ("#4A2C14", "#966236", "#D8A46C", "#FFE8C8"),
    "NAVY": ("#06221A", "#104A36", "#227A58", "#A0E0C0"), "GUN": ("#101410", "#262E28", "#4A5650", "#A8B8B0"),
    "STEEL": ("#566476", "#B4C4D6", "#F0F8FF", "#FFFFFF"), "WRAP": ("#0E2A12", "#245A28", "#4A9A44", "#C8F0A8"),
    "RED": ("#3A1A0A", "#7A4220", "#B87440", "#F0C898"), "BLUE": ("#0A1E5A", "#1E4AB0", "#5A90F0", "#D0E4FF")}),
 "honey": dict(glow="honey", gem="nectar", rim="#FFF0B8", pal={
    "BRASS": ("#7A4A00", "#E8A400", "#FFD83A", "#FFFAD0"), "GUN": ("#0A0806", "#1E1A14", "#3C342A", "#9A8E7A"),
    "WRAP": ("#6A4A10", "#C89A3A", "#F0D080", "#FFF6D8"), "WHITE": ("#8A8478", "#E4E0D6", "#FFFFFF", "#FFFFFF"),
    "STEEL": ("#5E6270", "#BCC0CC", "#F6F8FC", "#FFFFFF"), "NAVY": ("#3A2004", "#7A4608", "#C07A14", "#FFD27A"),
    "RED": ("#5A2A00", "#C86A00", "#FFA82A", "#FFE6B0"), "BLUE": ("#AFC8E0", "#DDEBF8", "#FFFFFF", "#FFFFFF")}),
})
Y0I, LI, TIPX = 0.028, 0.168, -0.0050
GRIP_I, TIP_I, TRAIL_I = (0.0, -0.040), (TIPX, Y0I + LI), -0.118
def Yi(t): return Y0I + LI * t

class KitHS(KitT):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"HS1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}
    def strip(self, path, ts, lo, hi, zf, mat=NAVY, h=0.0004, sink=0.0004, ink=True, glow=False, gem=False, both=True):
        out = []
        for s in ((1, -1) if both else (1,)):
            rings = []
            for t in ts:
                d = 1e-4
                p0 = Vector(path(max(0, t - d))); p1 = Vector(path(min(1, t + d)))
                T = (p1 - p0).normalized(); Nn = Vector((T.y, -T.x)); c = Vector(path(t))
                a, b, z = lo(t), hi(t), zf(t)
                if b - a < 0.00008: m = 0.5 * (a + b); a, b = m - 0.00004, m + 0.00004
                rings.append([(c.x + u * Nn.x, c.y + u * Nn.y, s * zz) for (u, zz) in ((b, z - sink), (b, z + h), (a, z + h), (a, z - sink))])
            sm = INK if ink else mat
            mats = [sm, mat, sm, sm]
            ob = self.loft(rings, lambda i: mats[i], cap0=mat, cap1=mat, hull=False, glow=(glow or gem))
            if gem: self.glow.remove(ob); self.gems.append(ob)
            out.append(ob)
        return out
    def stadstrip(self, path, t0, t1, cfun, r, zf, n=6, cap=0.14, **kw):
        ts = [t0 + (t1 - t0) * f for f in ([0, 0.012, 0.04, 0.08, 0.13] + [0.13 + 0.74 * i / n for i in range(1, n)] + [0.87, 0.92, 0.96, 0.988, 1.0])]
        rr = r if callable(r) else (lambda t, r=r: r)
        def hw(t):
            f = (t - t0) / max(1e-6, t1 - t0); d = max(0.0, max(cap - f, f - (1 - cap))) / cap
            return max(0.00004, rr(t) * math.sqrt(max(0.0, 1 - d * d)))
        return self.strip(path, ts, lambda t: cfun(t) - hw(t), lambda t: cfun(t) + hw(t), zf, **kw)

SSP = dict(sb=0.0034)
def _ssp(a, b, g):
    av = max(1e-5, a - b)
    return av, min(g, av * 0.38), min(0.0007, av * 0.05), min(SSP["sb"], av * 0.2), min(0.0008, av * 0.06)
def ssec(a, b, T, g=0.0062, face=STEEL, spine=BRASS, sedge=GUN, edge=STEEL):
    av, g, iw, sb, sw = _ssp(a, b, g)
    top = [(a, 0, edge), (a - g, T * 0.9, INK), (a - g - iw, T, face), (b + sb + iw, T, INK), (b + sb, T + 0.0003, spine),
           (b + sw, T + 0.0003, INK), (b, T - sw, sedge)]
    bot = [(b, -(T - sw), INK)]
    seq = [(b + sw, -(T + 0.0003)), (b + sb, -(T + 0.0003)), (b + sb + iw, -T), (a - g - iw, -T), (a - g, -T * 0.9)]
    bot += [(u, z, m) for (u, z), m in zip(seq, [spine, INK, face, INK, edge])]
    return top + bot
def face_rng(a, b, g=0.0062):
    av, g, iw, sb, sw = _ssp(a, b, g)
    return b + sb + iw, a - g - iw

def ue_I(t):
    if t < 0.6: return 0.0150 + 0.0016 * math.sin(0.5 * math.pi * t / 0.6)
    u = (t - 0.6) / 0.4; return 0.0166 + (TIPX - 0.0166) * u ** 1.7
def us_I(t):
    if t < 0.66: return -0.0128
    u = (t - 0.66) / 0.34; return -0.0128 + (TIPX + 0.0128) * u ** 1.2
TS_I = [0, .1, .25, .4, .52, .6, .68, .76, .83, .89, .94, .975, 1]

class BL: pass
def iblade(k, ue=ue_I, us=us_I, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0068, Th=0.0040, ts=TS_I):
    """Hunter I v5 single-edge drop point (custom ue/us allowed); tip stays at (TIPX, 0.196)."""
    b = BL(); b.path = lambda t: (0.0, Y0I + LI * t)
    b.Tt = lambda t: Th * (1 - 0.78 * ease((t - 0.6) / 0.4)) + 0.0002
    k.blade(b.path, ts, lambda t: ssec(ue(t), us(t), b.Tt(t), g=G, face=face, spine=spine, sedge=sedge, edge=edge), cap0=GUN)
    b.lo = lambda t: face_rng(ue(t), us(t), G)[0]; b.hi = lambda t: face_rng(ue(t), us(t), G)[1]
    b.zf = b.Tt; b.ue = ue; b.us = us; b.Th = Th
    return b

def ifx(b, ea=0.14, eb=0.56, ec=-0.001, extra=None):
    fx = {"Aura": (0, -0.030), "EdgeA": (b.ue(0.05), Yi(0.05)), "EdgeB": (TIPX, Yi(1)), "EnergyA": (ec, Yi(ea), b.Th + 0.0012),
          "EnergyB": (ec, Yi(eb), b.Th + 0.0012), "Spark": (TIPX, Yi(1))}
    if extra: fx.update(extra)
    return fx

def finishHS(k, fx):
    return finishT(k, fx, grip=GRIP_I, tip=TIP_I, trail_y=TRAIL_I)

# ---- helpers
def snap(k): return (len(k.parts), len(k.glow), len(k.gems))
def xform_since(k, s, M):
    for lst, n in ((k.parts, s[0]), (k.glow, s[1]), (k.gems, s[2])):
        for o in lst[n:]: o.data.transform(M)
_SF = Matrix.Diagonal((1, 1, FAT, 1)); _SFi = Matrix.Diagonal((1, 1, 1 / FAT, 1))
def rotY_about(piv, ang, round_=True):
    """rotation about the Y axis through piv; round_=True: compensated so the orbit is a circle after the FAT z-stretch."""
    piv = Vector(piv); R = Matrix.Rotation(ang, 4, 'Y')
    if round_: R = _SFi @ R @ _SF
    return Matrix.Translation(piv) @ R @ Matrix.Translation(-piv)
def rotZ_about(piv, ang):
    piv = Vector(piv); return Matrix.Translation(piv) @ Matrix.Rotation(ang, 4, 'Z') @ Matrix.Translation(-piv)
def scl_about(c, f, fz=None):
    c = Vector((c[0], c[1], 0.0)); fz = f if fz is None else fz
    return Matrix.Translation(c) @ Matrix.Diagonal((f, f, fz, 1.0)) @ Matrix.Translation(-c)
def cstrip(k, P, N, W, h, ch=0.0007, mat=BRASS, hull=True):
    """quad-only curved slab: centres P, unit across-vectors N, widths W -> no concave n-gons."""
    rings = []
    for p, nv, w in zip(P, N, W):
        hw = max(w / 2, 0.00012); c = min(ch, hw * 0.45)
        sec = [(hw, h - c), (hw, -h + c), (hw - c, -h), (-hw + c, -h), (-hw, -h + c), (-hw, h - c), (-hw + c, h), (hw - c, h)]
        rings.append([(p[0] + nv[0] * u, p[1] + nv[1] * u, z) for (u, z) in sec])
    mats = [mat, INK, mat, INK, mat, INK, mat, INK]
    return k.loft(rings, lambda i: mats[i], cap0=mat, cap1=mat, hull=hull)
def curve_strip(k, pts, ws, h, ch=0.0007, mat=BRASS, hull=True):
    """cstrip along a polyline with per-point widths."""
    P = []; N = []
    for i, p in enumerate(pts):
        a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)]); d = (b - a).normalized()
        P.append(p); N.append((-d.y, d.x))
    ws = ws if isinstance(ws, (list, tuple)) else [ws] * len(pts)
    return cstrip(k, P, N, ws, h, ch, mat, hull)
def arcpts(cx, cy, r, a0, a1, n): return [(cx + r * math.cos(a0 + (a1 - a0) * i / (n - 1)), cy + r * math.sin(a0 + (a1 - a0) * i / (n - 1))) for i in range(n)]
def leaf_poly(base, tip, W, bend=0.0, n=8, pw=0.75):
    b = Vector(base); t = Vector(tip); d = t - b; L = d.length; d.normalize(); nn = Vector((-d.y, d.x))
    Ls, Rs, mid = [], [], []
    for i in range(n + 1):
        f = i / n; c = b + d * (L * f) + nn * (bend * L * math.sin(math.pi * f))
        hw = 0.5 * W * math.sin(math.pi * (0.15 + 0.85 * f) if f > 0 else 0.0) ** pw if 0 < f < 1 else 0.0
        Ls.append(c + nn * hw); Rs.append(c - nn * hw); mid.append((c.x, c.y))
    pts = [tuple(p) for p in Rs] + [tuple(p) for p in Ls[::-1][1:-1]]
    return ccw(pts), mid
def uppts(cx, cy, pts): return [(cx - v, cy + h) for (h, v) in pts]
def hexpoly(cx, cy, r, a0=0.0, sx=1.0): return circle(cx, cy, r, 6, sx, a0)
