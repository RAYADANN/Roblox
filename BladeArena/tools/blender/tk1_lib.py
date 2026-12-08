# BladeArena — 5 skins for K Tanto v5. Reuses the fang/hunter skin pipeline (fs1_lib -> hs1_lib -> ts1_lib -> ks1_lib -> kv4 -> kv3 -> kv2):
# hand-painted bake 2048, inverted-hull outline, ink seams, separate Neon glow + gem meshes, animated sub-parts
# (k.begin/end -> <tag>_Anim_<Name>, origin = pivot). Anchors identical to Knife_K v5 (pre-grip-shift coords):
# blade y 0.036..0.206, Grip (0,-0.052), Tip (-0.010,0.206), Trail y -0.125 -> after shift Tip (-0.010,0.258), Trail (+-0.007,-0.073).
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\fs1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\tanto_skins"
GLOW_COL.update({"lanternglow": ("#FFA42A", "#FFF2D0"), "festival": ("#FF3A4A", "#FFE0E4"),
                 "vermilion": ("#FF3B2F", "#FFE2DC"), "inkgold": ("#FFD23C", "#FFFBE0"),
                 "jadeglow": ("#3CFF8A", "#E4FFEE"), "pandapink": ("#FF6AB4", "#FFE6F2"),
                 "summer": ("#3AE6FF", "#E6FFFF"), "sunred": ("#FF5A3C", "#FFE6DC"),
                 "wavegold": ("#FFC83A", "#FFF8DC"), "tealwave": ("#2EF0D0", "#E0FFF8")})
SKINS.update({
 "lantern": dict(glow="lanternglow", gem="festival", rim="#FFE0B0", pal={
    "RED": ("#4A0408", "#C8141E", "#FF5A3A", "#FFD0B0"), "BRASS": ("#6A3E04", "#D89A1E", "#FFD860", "#FFF8D8"),
    "GUN": ("#0C0608", "#24161A", "#463036", "#A08890"), "WRAP": ("#2A1408", "#5E3216", "#9A5E2E", "#E0A878"),
    "WHITE": ("#8A6A44", "#EED8B0", "#FFF6E0", "#FFFFFF"), "STEEL": ("#5E5A66", "#C4BEC8", "#F8F4F6", "#FFFFFF"),
    "NAVY": ("#120A2A", "#2A1A52", "#4A3486", "#B0A0E0"), "BLUE": ("#7A3A00", "#F08A10", "#FFC040", "#FFF0C0")}),
 "ink": dict(glow="vermilion", gem="inkgold", rim="#F0F0F0", pal={
    "WHITE": ("#9A9284", "#ECE6D8", "#FFFDF6", "#FFFFFF"), "GUN": ("#040406", "#121218", "#2E2E3A", "#8A8A9C"),
    "RED": ("#4A0604", "#C8201A", "#FF5A40", "#FFD0C0"), "BRASS": ("#6A4A10", "#C89A3A", "#F0D27A", "#FFF8E0"),
    "WRAP": ("#140404", "#3A0E0A", "#6A2018", "#B86A58"), "STEEL": ("#6A6A72", "#C8C8D0", "#F6F6FA", "#FFFFFF"),
    "NAVY": ("#0A0C14", "#22283A", "#46506A", "#A0A8C0"), "BLUE": ("#6A6E7A", "#B8BCC8", "#E8EAF0", "#FFFFFF")}),
 "panda": dict(glow="jadeglow", gem="pandapink", rim="#E0FFE8", pal={
    "BLUE": ("#1E4A0A", "#4A9A1E", "#8ADA4A", "#E0FFC8"), "NAVY": ("#06200C", "#10461C", "#227A34", "#A0E0A8"),
    "WHITE": ("#8A9090", "#E6ECEA", "#FFFFFF", "#FFFFFF"), "GUN": ("#060608", "#16161C", "#34343E", "#8E8E9E"),
    "BRASS": ("#2A5A30", "#5EB86A", "#A8F0B0", "#F0FFF0"), "WRAP": ("#5A4416", "#B8964A", "#E8D08A", "#FFF8DC"),
    "RED": ("#6A1A3A", "#E85A92", "#FFA0C8", "#FFE8F2"), "STEEL": ("#566A60", "#B8D0C4", "#F0FFF8", "#FFFFFF")}),
 "furin": dict(glow="summer", gem="sunred", rim="#D8FFFF", pal={
    "WHITE": ("#7AA0B4", "#D8F0FA", "#FFFFFF", "#FFFFFF"), "BLUE": ("#04406A", "#1A9ADC", "#6AE0FF", "#E0FFFF"),
    "NAVY": ("#081A4A", "#14348A", "#2E62C8", "#A8C8FF"), "RED": ("#5A0610", "#E0242E", "#FF6A5A", "#FFD8C8"),
    "BRASS": ("#6A4A04", "#D8A41E", "#FFE070", "#FFFCE0"), "WRAP": ("#7A5A00", "#F0C81E", "#FFEC7A", "#FFFDE0"),
    "GUN": ("#0C1220", "#1E2A40", "#3E5070", "#A0B4D0"), "STEEL": ("#5A7A8A", "#BCE0EC", "#F4FEFF", "#FFFFFF")}),
 "sensu": dict(glow="tealwave", gem="wavegold", rim="#FFE8C0", pal={
    "NAVY": ("#0A0A30", "#1A1E66", "#3240A8", "#A8B4F0"), "BRASS": ("#6A4004", "#E0A81E", "#FFE070", "#FFFCE0"),
    "RED": ("#4A0418", "#C0143A", "#FF4A60", "#FFC8D0"), "WHITE": ("#8A7E6A", "#EEE4CE", "#FFFAEE", "#FFFFFF"),
    "BLUE": ("#043E4A", "#0E8A96", "#3ED8D0", "#D0FFF8"), "WRAP": ("#060408", "#18121C", "#36283C", "#907A98"),
    "GUN": ("#0A0A10", "#20202A", "#40404E", "#9A9AAE"), "STEEL": ("#5A6070", "#BCC4D2", "#F4F8FF", "#FFFFFF")}),
})
Y0K, LK, TIPK, TKK = 0.036, 0.170, -0.0100, 0.84
GRIP_K, TIP_K, TRAIL_K = (0.0, -0.052), (TIPK, Y0K + LK), -0.125
def Yk(t): return Y0K + LK * t
def mk_ueK(w=0.0125, tk=TKK):
    def ue(t):
        if t < tk: return w
        return w + (TIPK - w) * (t - tk) / (1 - tk)
    return ue
def mk_usK(s=-0.0115, tk=TKK):
    def us(t):
        if t < tk: return s
        return s + 0.0015 * (t - tk) / (1 - tk)
    return us
ue_K = mk_ueK(); us_K = mk_usK()
TS_K = [0, .06, .14, .24, .34, .44, .54, .64, .72, .79, .835, .845, .88, .92, .96, .985, 1]

class KitTK(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"TK1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def kblade(k, ue=ue_K, us=us_K, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0060, Th=0.0042, ts=TS_K):
    """K Tanto v5 straight blade with tanto tip; tip stays at (TIPK, 0.206)."""
    b = BL(); b.path = lambda t: (0.0, Y0K + LK * t)
    b.Tt = lambda t: Th * (1 - 0.70 * ease((t - 0.5) / 0.5)) + 0.0002
    k.blade(b.path, ts, lambda t: ssec(ue(t), us(t), b.Tt(t), g=G, face=face, spine=spine, sedge=sedge, edge=edge), cap0=GUN)
    b.lo = lambda t: face_rng(ue(t), us(t), G)[0]; b.hi = lambda t: face_rng(ue(t), us(t), G)[1]
    b.zf = b.Tt; b.ue = ue; b.us = us; b.Th = Th
    return b

def kfx(b, ea=0.06, eb=0.80, ec=None, extra=None):
    ecf = ec if callable(ec) else (lambda t: (b.hi(t) - 0.0016) if ec is None else ec)
    fx = {"Aura": (0, -0.040), "EdgeA": (b.ue(0.05), Yk(0.05)), "EdgeB": (b.ue(TKK), Yk(TKK)), "EdgeC": (TIPK, Yk(1)),
          "EnergyA": (ecf(ea), Yk(ea), b.Tt(ea) + 0.001), "EnergyB": (ecf(eb), Yk(eb), b.Tt(eb) + 0.001), "Spark": (TIPK, Yk(1))}
    if extra: fx.update(extra)
    return fx

def finishTK(k, fx):
    return finishT(k, fx, grip=GRIP_K, tip=TIP_K, trail_y=TRAIL_K)

def kseg(k, b, pts, w, mat=INK, lift=0.0002, glow=False, h=0.0003):
    for (x0, t0), (x1, t1) in zip(pts[:-1], pts[1:]):
        z = max(b.zf(t0), b.zf(t1)) + lift
        k.plate(band([(x0, Yk(t0)), (x1, Yk(t1))], w), z, h, 0.0, mat, ink=False, glow=glow)
def dense(t0, t1, n): return [t0 + (t1 - t0) * i / (n - 1) for i in range(n)]
def ctr(b): return lambda t: 0.5 * (b.lo(t) + b.hi(t))
