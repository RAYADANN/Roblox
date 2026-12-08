# BladeArena — 5 skins for H Royal Stiletto v4. Reuses the tactical-skin pipeline (ts1_lib -> ks1_lib -> kv4 -> kv3 -> kv2):
# hand-painted bake 2048, inverted-hull outline, ink seams, separate Neon glow + gem meshes, animated sub-parts
# (k.begin/end -> <tag>_Anim_<Name>, origin = pivot). Anchors identical to Knife_H v4 (pre-grip-shift coords):
# blade y 0.050..0.230, Grip (0,-0.020), Tip (0,0.230), Trail y -0.124  ->  after shift Tip (0,0.250), Trail (+-0.007,-0.104).
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\ts1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\stiletto_skins"
GLOW_COL.update({"bloodred": ("#FF1E46", "#FFD6DC"), "moongold": ("#FFD27A", "#FFFBEA"), "masq": ("#FF3CC8", "#FFE0F6"),
                 "goldgem": ("#FFC81E", "#FFFBE0"), "turq": ("#1EF0D2", "#E0FFF8"), "carnelian": ("#FF4E2A", "#FFE0CC"),
                 "arcane": ("#8E5BFF", "#EEE4FF"), "mint": ("#3CFFD8", "#E4FFF8"), "leaf": ("#2CFF8C", "#E0FFEE"),
                 "rosegem": ("#FF4F9E", "#FFE2F0")})
SKINS.update({
 "blood": dict(glow="bloodred", gem="moongold", rim="#FFB8C8", pal={
    "GUN": ("#0A0610", "#1E1428", "#3E2E52", "#9A88B8"), "STEEL": ("#5A5670", "#BAB6D0", "#F4F2FF", "#FFFFFF"),
    "BRASS": ("#3E3A52", "#8E8AAA", "#D6D4EC", "#FFFFFF"), "RED": ("#4A0412", "#B8102E", "#FF3A4A", "#FFC2B8"),
    "NAVY": ("#1E0414", "#4A0C2E", "#80204E", "#D080A8"), "WRAP": ("#100408", "#2C0A16", "#521628", "#A05068"),
    "WHITE": ("#7A6E64", "#D8CCBE", "#FFF6EA", "#FFFFFF"), "BLUE": ("#2A0A3A", "#5A1E7A", "#9A4ACC", "#E0C0FF")}),
 "masq": dict(glow="masq", gem="goldgem", rim="#F0C8FF", pal={
    "NAVY": ("#1A0838", "#46168A", "#7E40D8", "#D8B8FF"), "BRASS": ("#8A4A04", "#E8A41C", "#FFE15A", "#FFFBD8"),
    "WHITE": ("#9C94B4", "#E8E4F4", "#FFFFFF", "#FFFFFF"), "GUN": ("#08060E", "#1A1626", "#3A3450", "#9088B0"),
    "RED": ("#4A0430", "#C0167E", "#FF4AB8", "#FFD0EE"), "STEEL": ("#5E5A80", "#BEBADC", "#F6F4FF", "#FFFFFF"),
    "WRAP": ("#14082A", "#2E1458", "#542C90", "#B090E0"), "BLUE": ("#043A40", "#0C8A90", "#34D6D0", "#C8FFF8")}),
 "pharaoh": dict(glow="turq", gem="carnelian", rim="#FFE6A8", pal={
    "BRASS": ("#7A3E00", "#E8A010", "#FFE04A", "#FFFCD8"), "NAVY": ("#06103E", "#14309E", "#3A64E6", "#B8CCFF"),
    "BLUE": ("#04484A", "#0EA8A0", "#40E8D4", "#D8FFF6"), "STEEL": ("#8A6A2A", "#E8D08A", "#FFF6D2", "#FFFFFF"),
    "RED": ("#5A1004", "#C83A12", "#FF7A3C", "#FFD8B8"), "WHITE": ("#8A7048", "#E2CC9C", "#FFF2D2", "#FFFFFF"),
    "GUN": ("#0A0A14", "#1E1E30", "#3C3C58", "#9A9AC0"), "WRAP": ("#2A1A08", "#5A3A14", "#94682A", "#E0B878")}),
 "arcane": dict(glow="arcane", gem="mint", rim="#C8C0FF", pal={
    "NAVY": ("#0E0A3A", "#2A208A", "#5446D8", "#C4BCFF"), "STEEL": ("#5C5A86", "#BEBCE0", "#F6F4FF", "#FFFFFF"),
    "BLUE": ("#06384A", "#127A96", "#38C2DA", "#D0F8FF"), "WHITE": ("#8A7448", "#E4D2A4", "#FFF6DC", "#FFFFFF"),
    "BRASS": ("#6A3A08", "#C8861E", "#F8CC5A", "#FFF6D0"), "RED": ("#2A0838", "#6A1A7E", "#A848C0", "#EAC0F8"),
    "WRAP": ("#1E0E0A", "#46241A", "#784230", "#C48E70"), "GUN": ("#121420", "#2A2E44", "#525878", "#AAB0D0")}),
 "rose": dict(glow="leaf", gem="rosegem", rim="#FFD0E4", pal={
    "RED": ("#5A0424", "#D01E5A", "#FF6A96", "#FFD6E2"), "NAVY": ("#2A0010", "#70082C", "#B0204C", "#F090B0"),
    "BLUE": ("#063A1A", "#167A3A", "#3EC86A", "#C8FFD8"), "GUN": ("#06140C", "#123020", "#28563A", "#88B898"),
    "BRASS": ("#7A3A28", "#D8886A", "#FFC8A8", "#FFF2E8"), "WHITE": ("#9A8A9E", "#EAE0EC", "#FFFAFE", "#FFFFFF"),
    "STEEL": ("#6A6078", "#C8C0D4", "#F8F4FF", "#FFFFFF"), "WRAP": ("#0A1A10", "#1C3A24", "#36603E", "#8AB894")}),
})
Y0H, LH = 0.050, 0.180
GRIP_H, TIP_H, TRAIL_H = (0.0, -0.020), (0.0, 0.230), -0.124
def Yh(t): return Y0H + LH * t

class KitSS(KitT):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"SS1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def hblade(k, w, face, edge=STEEL, inlay=NAVY, glow_ts=(.14, .24, .36, .48, .6, .72, .80), Th=0.0048):
    """H v4 stiletto blade (diamond section) with a custom width law w(t); tip stays at (0, 0.230)."""
    path = lambda t: (0.0, Y0H + LH * t)
    T = lambda t: Th * (1 - t) ** 0.55 + 0.0004
    R = lambda t: min(0.0026 * (1 - t) ** 0.6, w(t) * 0.28)
    def sec(t):
        W = w(t)
        return dsec(W, T(t), min(0.0040, W * 0.36), R(t), ew=0.0, lift=0.0005 * (1 - t), edge=edge, face=face, inlay=inlay, tg=0.42)
    k.blade(path, [0, .05, .12, .2, .3, .4, .5, .6, .7, .78, .85, .91, .95, .98, 1.0], sec, cap0=face)
    if glow_ts:
        k.gline(path, list(glow_ts), lambda t: R(t) * 0.60, lambda t: T(t) + 0.0005 * (1 - t))
    return path, T, R

def hfx(w, T, ea=0.14, eb=0.80, extra=None):
    fx = {"Aura": (0, -0.020), "EdgeA": (w(0.05), Yh(0.05)), "EdgeB": (0, Yh(1)), "EdgeC": (-w(0.05), Yh(0.05)),
          "EnergyA": (0, Yh(ea), T(ea) + 0.0005), "EnergyB": (0, Yh(eb), T(eb) + 0.0002), "Spark": (0, Yh(1))}
    if extra: fx.update(extra)
    return fx

def finishSS(k, fx):
    return finishT(k, fx, grip=GRIP_H, tip=TIP_H, trail_y=TRAIL_H)

# ---- helpers for repeated / orbiting parts
def snap(k): return (len(k.parts), len(k.glow), len(k.gems))
def xform_since(k, s, M):
    for lst, n in ((k.parts, s[0]), (k.glow, s[1]), (k.gems, s[2])):
        for o in lst[n:]: o.data.transform(M)
def rotY_about(piv, ang):
    piv = Vector(piv); return Matrix.Translation(piv) @ Matrix.Rotation(ang, 4, 'Y') @ Matrix.Translation(-piv)
def rotZ_about(piv, ang):
    piv = Vector(piv); return Matrix.Translation(piv) @ Matrix.Rotation(ang, 4, 'Z') @ Matrix.Translation(-piv)

def leaf_poly(base, tip, W, bend=0.0, n=8, pw=0.75):
    """leaf / petal outline from base to tip (pointed both ends), max width W, bend = sideways bow (fraction of length)."""
    b = Vector(base); t = Vector(tip); d = t - b; L = d.length; d.normalize(); nn = Vector((-d.y, d.x))
    Ls, Rs, mid = [], [], []
    for i in range(n + 1):
        f = i / n; c = b + d * (L * f) + nn * (bend * L * math.sin(math.pi * f))
        hw = 0.5 * W * math.sin(math.pi * (0.15 + 0.85 * f) if f > 0 else 0.0) ** pw if 0 < f < 1 else 0.0
        Ls.append(c + nn * hw); Rs.append(c - nn * hw); mid.append((c.x, c.y))
    pts = [tuple(p) for p in Rs] + [tuple(p) for p in Ls[::-1][1:-1]]
    return ccw(pts), mid

def uppts(cx, cy, pts):
    """like up() but keeps point order (for ribbons / polylines)."""
    return [(cx - v, cy + h) for (h, v) in pts]
