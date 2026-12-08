# BladeArena — 5 skins for L Twin Fang v5 (double-ended knife). The theme rebuilds guards/grip/centre AND the shape of BOTH blades.
# Reuses the kunai v2 skin pipeline (kn2_lib -> fs1_lib -> hs1_lib -> ts1_lib -> ks1_lib -> kv4 -> kv3 -> kv2): hand-painted bake 2048,
# inverted-hull outline, ink seams, Neon glow + gem meshes, animated sub-parts (k.begin/end -> <tag>_Anim_<Name>).
# Anchors = Knife_L v5 (pre-grip-shift coords): Grip (0,-0.007), front tip (0,0.192) -> Tip (0,0.199), rear tip (0,-0.166) -> FX_Spark2,
# Trail y -0.1495 -> TrailA/B (+-0.007,-0.1425). exec() in Blender.
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\kn2_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\twinfang_skins"
GLOW_COL.update({"chessgold": ("#FFC83A", "#FFF6D8"), "ruby": ("#FF2A48", "#FFE0E6"),
                 "pondteal": ("#2EF0D8", "#E0FFFA"), "koieye": ("#FF9A1E", "#FFF2D8"),
                 "turq": ("#22FFE0", "#E0FFFA"), "aztecred": ("#FF3A2E", "#FFE0D8"),
                 "crimson": ("#FF1E46", "#FFE0E6"), "smoke": ("#B44AFF", "#F4E4FF"),
                 "neonpink": ("#FF2ED0", "#FFE0F8"), "neoncyan": ("#22EEFF", "#E0FFFF")})
SKINS.update({
 "gambit": dict(glow="chessgold", gem="ruby", rim="#FFF4DC", pal={
    "WHITE": ("#9A8A70", "#EDE4D0", "#FFFBF0", "#FFFFFF"), "STEEL": ("#7A8496", "#D8E0EE", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#07060C", "#1A1822", "#3A3646", "#9A94B0"), "BLUE": ("#2A2E3A", "#6A7082", "#B4BACA", "#F0F4FF"),
    "BRASS": ("#7A4A00", "#E8AA20", "#FFE070", "#FFFCE0"), "RED": ("#4A0010", "#B0102E", "#F04060", "#FFD0D8"),
    "NAVY": ("#14081E", "#341648", "#5E2E7A", "#C0A0E0"), "WRAP": ("#2A0008", "#6A0A1C", "#A82036", "#F09AA8")}),
 "koi": dict(glow="pondteal", gem="koieye", rim="#E0FFF8", pal={
    "WHITE": ("#8A9AA8", "#EEF2F6", "#FFFFFF", "#FFFFFF"), "RED": ("#7A1000", "#F03A10", "#FF8A4A", "#FFE0C8"),
    "BLUE": ("#0A2A6A", "#2A6AD0", "#7AB8FF", "#E0F0FF"), "BRASS": ("#7A4A00", "#E8A820", "#FFE070", "#FFFCE0"),
    "NAVY": ("#032A30", "#0A6A70", "#22B0B0", "#B0F0EA"), "STEEL": ("#6A8A96", "#D0EEF4", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#0A0C14", "#1E2230", "#3E4458", "#A0A8C0"), "WRAP": ("#6A2A00", "#E87010", "#FFB040", "#FFF0D0")}),
 "obsidian": dict(glow="turq", gem="aztecred", rim="#D8FFF4", pal={
    "NAVY": ("#06040E", "#1C1434", "#40306C", "#B0A0E8"), "STEEL": ("#3A2E66", "#8E7CD0", "#DCD2FF", "#FFFFFF"),
    "BLUE": ("#04504A", "#10B0A0", "#5AF0D8", "#E0FFF8"), "BRASS": ("#7A4200", "#F0A818", "#FFDC5A", "#FFFAD8"),
    "RED": ("#5A0A06", "#D02A1A", "#FF6A40", "#FFD8C0"), "WHITE": ("#8A7E66", "#EDE4CC", "#FFFBEE", "#FFFFFF"),
    "GUN": ("#0A0806", "#241C14", "#4A3A28", "#A89070"), "WRAP": ("#06381A", "#14903A", "#5AE070", "#E0FFD0")}),
 "shinobi": dict(glow="crimson", gem="smoke", rim="#FFD8E0", pal={
    "GUN": ("#04040A", "#14141F", "#2E2E46", "#9090B8"), "NAVY": ("#0A0A2A", "#1E1E5A", "#3E3E9A", "#B8B8F0"),
    "STEEL": ("#5A6070", "#C8D0E0", "#FFFFFF", "#FFFFFF"), "RED": ("#4A0010", "#C8102E", "#FF4A5E", "#FFD8DC"),
    "WRAP": ("#2A0008", "#7A0A1E", "#C02038", "#FFA0AC"), "BRASS": ("#3A2408", "#8A5A1E", "#C8904A", "#F8E0B0"),
    "WHITE": ("#8A8AA0", "#E8E8F4", "#FFFFFF", "#FFFFFF"), "BLUE": ("#2A0A4A", "#6A20B0", "#A860F0", "#EED8FF")}),
 "outrun": dict(glow="neonpink", gem="neoncyan", rim="#E0E8FF", pal={
    "STEEL": ("#3A4A8A", "#A8C8FF", "#F0F8FF", "#FFFFFF"), "WHITE": ("#6A6AA0", "#DCDCFA", "#FFFFFF", "#FFFFFF"),
    "NAVY": ("#120632", "#2E1270", "#5A2CC0", "#C8B0FF"), "BLUE": ("#5A0640", "#E01A9A", "#FF6AD0", "#FFE0F6"),
    "RED": ("#6A1A00", "#F05A10", "#FF9A3A", "#FFE8C8"), "BRASS": ("#8A5A00", "#FFC21A", "#FFEC6A", "#FFFFE0"),
    "GUN": ("#08041A", "#1A0E3A", "#36226A", "#9A8AD0"), "WRAP": ("#04406A", "#10A0E0", "#5AE0FF", "#E0FFFF")}),
})
GRIP_L, TRAIL_L = (0.0, -0.007), -0.1495
YC = -0.007
TIPF, TIPR = (0.0, 0.192), (0.0, -0.166)

class KitTF(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"TF1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def finishTF(k, fx, tip=TIPF):
    return finishT(k, fx, grip=GRIP_L, tip=tip, trail_y=TRAIL_L)

def tfx(ea, eb, ew=0.016, ey=0.100, tip=TIPF, tip2=TIPR, extra=None):
    fx = {"Aura": (0, YC), "EdgeA": (ew, ey), "EdgeB": tip, "EdgeC": (-ew, ey), "EnergyA": ea, "EnergyB": eb,
          "Spark": tip, "Spark2": tip2}
    if extra: fx.update(extra)
    return fx

def sm(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
def ell(cx, cy, rx, ry, ang=0.0, n=12):
    ca, sa = math.cos(ang), math.sin(ang); pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return ccw(pts)
def Mp(yg, d):
    """local frame of one end: u along the blade direction d (+1 front / -1 rear), v = 'up' in the side view (-X)."""
    return lambda u, v: (-v, yg + d * u)
def mpoly(f, pts): return ccw([f(u, v) for (u, v) in pts])
def mpts(f, pts): return [f(u, v) for (u, v) in pts]
def symv(half): return half + [(u, -v) for (u, v) in reversed(half[1:-1])]
def lin(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]
def tsband(a, b, step, extra=()):
    n = max(1, int(round((b - a) / step))); ts = set(round(x, 5) for x in lin(a, b, n))
    for e in extra:
        if a < e < b: ts.add(e)
    return sorted(ts)
def ferrule(k, ya, yb, r, mat=BRASS, n=12):
    k.lathe([(ya, r - 0.0010), (ya + 0.0006, r), (yb - 0.0006, r), (yb, r - 0.0010)], [INK, mat, INK], n=n)
def zsurf(W, Th, u):
    """approximate face height of asec/dsec at |u| (for decals lying on a blade face)."""
    g = min(min(0.0050, W * 0.30), W * 0.32); r = min(min(0.0050, W * 0.26), W * 0.30); a = W - g - 0.0007; Tg = 0.5 * Th; u = abs(u)
    if u <= r: return Th
    if u <= a: return Tg + (Th - Tg) * (a - u) / max(1e-6, a - r)
    return Tg * max(0.0, (W - u) / max(1e-6, W - a))

def dsecL(W, Th, g, r, lift=0.0005, edge=STEEL, face=BRASS, inlay=NAVY, tg=0.5):
    """light dsec (no engraved-line points): 18 verts instead of 26, same look for plain faces."""
    W = max(W, 1e-5); Tg = Th * tg
    g = min(g, W * 0.32); iw = min(0.0007, W * 0.05); r = min(r, W * 0.30); a = W - g - iw
    top = [(W, 0, edge), (W - g, Tg, INK), (a, Tg + 0.00005, face), (r + iw, Th, INK), (r, Th + lift, inlay), (-r, Th + lift, INK),
           (-r - iw, Th, face), (-a, Tg + 0.00005, INK), (-(W - g), Tg, edge)]
    mats_top = [m for (_, _, m) in top]
    mir = [(u, -z) for (u, z, _) in reversed(top[1:])]
    mm = list(reversed(mats_top[:-1]))
    return top + [(-W, 0, edge)] + [(u, z, m) for (u, z), m in zip(mir, mm)]

def asec(wl, wr, T, edge=STEEL, face=BRASS, inlay=NAVY, lift=0.0005):
    wl, wr = max(wl, 2e-5), max(wr, 2e-5); W = max(wl, wr)
    s = dsecL(W, T, min(0.0050, W * 0.30), min(0.0050, W * 0.26), lift=lift, edge=edge, face=face, inlay=inlay)
    return [(u * (wr / W) if u > 0 else u * (wl / W), z, m) for (u, z, m) in s]
