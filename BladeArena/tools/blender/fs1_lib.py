# BladeArena — 5 skins for J Fang v5. Reuses the hunter/stiletto/tactical skin pipeline (hs1_lib -> ts1_lib -> ks1_lib -> kv4 -> kv3 -> kv2):
# hand-painted bake 2048, inverted-hull outline, ink seams, separate Neon glow + gem meshes, animated sub-parts
# (k.begin/end -> <tag>_Anim_<Name>, origin = pivot). Anchors identical to Knife_J v5 (pre-grip-shift coords):
# blade y 0.032..0.208, Grip (0,-0.038), Tip (0.0095,0.208), Trail y -0.112 -> after shift Tip (0.0095,0.246), Trail (+-0.007,-0.074).
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\hs1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\fang_skins"
GLOW_COL.update({"lava": ("#FF5A14", "#FFE6C8"), "magmacore": ("#FFD23C", "#FFFCE6"),
                 "bubblegum": ("#FF4ACB", "#FFE6F8"), "mintgem": ("#2EF5C0", "#E6FFF8"),
                 "serum": ("#B040FF", "#F4E4FF"), "hazard": ("#FFD21E", "#FFFBE0"),
                 "thrust": ("#FF8A1E", "#FFF2D0"), "porthole": ("#3AD8FF", "#E8FFFF"),
                 "amp": ("#FF2E62", "#FFE0E8"), "goldtone": ("#FFC81E", "#FFFBE0")})
SKINS.update({
 "magma": dict(glow="lava", gem="magmacore", rim="#FFC8A0", pal={
    "GUN": ("#0A0610", "#1E1624", "#40344C", "#A494B8"), "STEEL": ("#7A2604", "#E05E16", "#FFAE3E", "#FFF0C0"),
    "BRASS": ("#1C1614", "#3C322E", "#685A52", "#B8A898"), "NAVY": ("#360804", "#861A08", "#D44418", "#FFB080"),
    "RED": ("#5A1004", "#D23A10", "#FF8A30", "#FFE0B0"), "WRAP": ("#141210", "#2E2A28", "#56504C", "#A49C96"),
    "WHITE": ("#6E625A", "#B8ACA0", "#E8DED4", "#FFFFFF"), "BLUE": ("#7A2400", "#E86A10", "#FFB43A", "#FFF2C8")}),
 "sweet": dict(glow="bubblegum", gem="mintgem", rim="#FFE0F0", pal={
    "WHITE": ("#B88A9E", "#F6E2EC", "#FFFFFF", "#FFFFFF"), "RED": ("#6A0418", "#E81840", "#FF6A80", "#FFD8E0"),
    "BRASS": ("#9A2A6A", "#FF6AB8", "#FFB4DC", "#FFF0F8"), "BLUE": ("#0A6A5A", "#2ED8B0", "#8AFFE0", "#E8FFF8"),
    "NAVY": ("#1E0A04", "#4A2210", "#7A4424", "#C08A64"), "STEEL": ("#A07AA0", "#F2DCF2", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#120604", "#2E140A", "#5A3018", "#A07050"), "WRAP": ("#8A6A00", "#FFD21E", "#FFF07A", "#FFFDE0")}),
 "catalyst": dict(glow="serum", gem="hazard", rim="#E8D8FF", pal={
    "STEEL": ("#566070", "#B8C4D2", "#F2F8FF", "#FFFFFF"), "WHITE": ("#7A8AA0", "#D8E4F0", "#FFFFFF", "#FFFFFF"),
    "BLUE": ("#2A0A6A", "#7A2AE8", "#B880FF", "#F0E0FF"), "WRAP": ("#7A5A00", "#F0C000", "#FFE84A", "#FFFCE0"),
    "GUN": ("#0C0C12", "#22222E", "#44445A", "#9A9AB0"), "NAVY": ("#140630", "#30106A", "#5A2AB0", "#C0A0FF"),
    "RED": ("#5A0420", "#D01850", "#FF5A8A", "#FFD0E0"), "BRASS": ("#4E5666", "#A8B2C2", "#EAF0F8", "#FFFFFF")}),
 "rocket": dict(glow="thrust", gem="porthole", rim="#FFE8D0", pal={
    "RED": ("#5A0610", "#E0242E", "#FF6A5A", "#FFD8C8"), "WHITE": ("#8A94B0", "#E8EEF8", "#FFFFFF", "#FFFFFF"),
    "STEEL": ("#5A6476", "#BCC6D6", "#F4F8FF", "#FFFFFF"), "BRASS": ("#7A4A00", "#F0B020", "#FFE070", "#FFFCE0"),
    "NAVY": ("#0A0A2A", "#1A1A5A", "#3A3A9A", "#A8A8F0"), "BLUE": ("#04406A", "#1A9ADC", "#6AE0FF", "#E0FFFF"),
    "GUN": ("#10121A", "#262A38", "#4A5066", "#A0A8C0"), "WRAP": ("#7A2A00", "#F06A10", "#FFB040", "#FFF0C0")}),
 "riff": dict(glow="amp", gem="goldtone", rim="#FFD0DC", pal={
    "RED": ("#3A0408", "#B8101E", "#FF4A2A", "#FFD0A0"), "WRAP": ("#140804", "#2E140A", "#55301A", "#A07050"),
    "BRASS": ("#6A4A06", "#E0A81E", "#FFE070", "#FFFCE0"), "WHITE": ("#8A8AA0", "#E6E6F2", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#08080C", "#1C1C24", "#3A3A48", "#9090A8"), "STEEL": ("#566070", "#BCC4D2", "#F4F8FF", "#FFFFFF"),
    "NAVY": ("#2A0A1A", "#6A1438", "#B03060", "#FFB0C8"), "BLUE": ("#0A3A8A", "#1E7AE8", "#6AC0FF", "#E0F4FF")}),
})
Y0J, LJ, TIPJ = 0.032, 0.176, 0.0095
GRIP_J, TIP_J, TRAIL_J = (0.0, -0.038), (TIPJ, Y0J + LJ), -0.112
def Yj(t): return Y0J + LJ * t
def ue_J(t): return 0.0125 - 0.0030 * t + 0.0034 * math.sin(math.pi * t) ** 0.9
def us_J(t): return -0.0175 + 0.0270 * t ** 1.75
TS_J = [0, .05, .1, .16, .23, .3, .38, .46, .54, .62, .7, .77, .84, .9, .945, .975, 1]

class KitFS(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"FS1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def jblade(k, ue=ue_J, us=us_J, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0072, Th=0.0040, ts=TS_J):
    """J Fang v5 curved fang blade (custom ue/us allowed); tip stays at (TIPJ, 0.208)."""
    b = BL(); b.path = lambda t: (0.0, Y0J + LJ * t)
    b.Tt = lambda t: Th * (1 - 0.80 * ease((t - 0.45) / 0.55)) + 0.0002
    k.blade(b.path, ts, lambda t: ssec(ue(t), us(t), b.Tt(t), g=G, face=face, spine=spine, sedge=sedge, edge=edge), cap0=GUN)
    b.lo = lambda t: face_rng(ue(t), us(t), G)[0]; b.hi = lambda t: face_rng(ue(t), us(t), G)[1]
    b.zf = b.Tt; b.ue = ue; b.us = us; b.Th = Th
    return b

def jfx(b, ea=0.15, eb=0.68, ec=None, extra=None):
    ecf = ec if callable(ec) else (lambda t: (b.lo(t) + 0.0034) if ec is None else ec)
    fx = {"Aura": (0, -0.030), "EdgeA": (b.ue(0.05), Yj(0.05)), "EdgeB": (TIPJ, Yj(1)), "EnergyA": (ecf(ea), Yj(ea), b.Tt(ea) + 0.0011),
          "EnergyB": (ecf(eb), Yj(eb), b.Tt(eb) + 0.0011), "Spark": (TIPJ, Yj(1))}
    if extra: fx.update(extra)
    return fx

def finishFS(k, fx):
    return finishT(k, fx, grip=GRIP_J, tip=TIP_J, trail_y=TRAIL_J)

def seg_ribbon(k, b, pts, w, mat=INK, lift=0.0002, glow=False, h=0.0003):
    """ribbon lying on the blade face through points (x, t): split into short pieces so it follows the blade thickness."""
    for (x0, t0), (x1, t1) in zip(pts[:-1], pts[1:]):
        z = max(b.zf(t0), b.zf(t1)) + lift
        poly = band([(x0, Yj(t0)), (x1, Yj(t1))], w)
        k.plate(poly, z, h, 0.0, mat, ink=False, glow=glow)
