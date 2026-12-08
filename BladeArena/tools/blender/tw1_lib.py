# BladeArena — Twin Fang skins batch v1 (tw1). Base = L Twin Fang v5 (double-ended). Kid-friendly themes (skin_rules.md 21.11 15:08):
# Pumpkin (Halloween), Photon (neon double saber), Angel & Demon, UFO, Rainbow Diamond.
# Reuses the dragon/kunai skin pipeline (ds1_lib -> kn2_lib -> ... -> kv2): hand-painted bake 2048, inverted-hull outline,
# ink seams, Neon glow + gem meshes, animated sub-parts (k.begin/end -> <tag>_Anim_<Name>).
# Anchors = Knife_L v5 (pre-grip-shift): Grip (0,-0.007), Trail y -0.1495 -> TrailA/B (+-0.007,-0.1425); Tip = front point.
# Screen convention (side view): P(sy, up) -> world (x=-up, y=sy). exec() in Blender.
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\ds1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\twinfang_skins_v1"
GLOW_COL.update({
  "pumpkinglow": ("#FF8A12", "#FFF0C0"), "ghostlime": ("#8CFF2E", "#F0FFE0"),
  "photoncyan": ("#22E6FF", "#E8FFFF"), "photonmag": ("#FF2ED8", "#FFE6FA"),
  "angelgold": ("#FFD23A", "#FFFCE8"), "demonred": ("#FF1E32", "#FFD8DC"),
  "ufolime": ("#6CFF1E", "#B8FF7A"), "ufoyellow": ("#FFE02E", "#FFFCE0"),
  "sparkpink": ("#FF4AD8", "#FFE6FA"), "diamond": ("#9AF2FF", "#FFFFFF")})
GOLD = ("#7A4A00", "#E8AA20", "#FFE070", "#FFFCE0")
SKINS.update({
 "pumpkin": dict(glow="pumpkinglow", gem="ghostlime", rim="#FFE0C0", pal={
    "RED": ("#7A2200", "#EE6A0E", "#FFA040", "#FFE6C0"), "WRAP": ("#2A0A4A", "#6A20B0", "#A860F0", "#EED8FF"),
    "GUN": ("#08060E", "#1C1426", "#382A4C", "#9A88B8"), "NAVY": ("#140726", "#3A1470", "#6230B8", "#C8A8F4"),
    "BLUE": ("#0E3A08", "#2E8A1A", "#6AD040", "#E0FFC8"), "BRASS": GOLD,
    "WHITE": ("#8A8AB4", "#ECECFA", "#FFFFFF", "#FFFFFF"), "STEEL": ("#4E4A66", "#BCB4D8", "#F4F0FF", "#FFFFFF")}),
 "photon": dict(glow="photoncyan", gem="photonmag", rim="#E0F0FF", pal={
    "STEEL": ("#4A5468", "#B8C4D8", "#F4F8FF", "#FFFFFF"), "WHITE": ("#8A94B0", "#E6ECF8", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#0A0C14", "#1C2030", "#3A4058", "#9AA4C8"), "WRAP": ("#101420", "#262C40", "#444C68", "#A0A8C8"),
    "BLUE": ("#04506A", "#10B8E0", "#5AE8FF", "#E0FFFF"), "RED": ("#5A0640", "#E01AA0", "#FF6AD8", "#FFE0F6"),
    "BRASS": GOLD, "NAVY": ("#0A1036", "#1E2A78", "#3E54C0", "#B0C0FF")}),
 "angel": dict(glow="angelgold", gem="demonred", rim="#FFF0E0", pal={
    "WHITE": ("#9AA0C0", "#F2F4FF", "#FFFFFF", "#FFFFFF"), "BRASS": GOLD,
    "BLUE": ("#2A5AA8", "#5AA8FF", "#A8DCFF", "#F0FAFF"), "STEEL": ("#7A86A8", "#DCE4F6", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#06040A", "#18101A", "#341E2A", "#8A6070"), "RED": ("#4A0008", "#C8102A", "#FF4050", "#FFD0D4"),
    "NAVY": ("#200208", "#4A0A14", "#7A1824", "#D07A84"), "WRAP": ("#140206", "#34060E", "#5C1018", "#B06070")}),
 "ufo": dict(glow="ufolime", gem="ufoyellow", rim="#E8FFD8", pal={
    "STEEL": ("#4A5470", "#B8C6E0", "#F4F8FF", "#FFFFFF"), "WHITE": ("#8A94B0", "#EEF2FA", "#FFFFFF", "#FFFFFF"),
    "NAVY": ("#1A0A3A", "#3E1A8A", "#6E3ED8", "#D0B8FF"), "GUN": ("#0C0A18", "#201A36", "#3E3460", "#A098C8"),
    "BLUE": ("#16500C", "#3EB020", "#8EEA50", "#E8FFD0"), "RED": ("#5A0640", "#D81A90", "#FF60C8", "#FFE0F4"),
    "BRASS": GOLD, "WRAP": ("#20083A", "#4A1A80", "#7A40C0", "#D8C0FF")}),
 "diamond": dict(glow="sparkpink", gem="diamond", rim="#F0F0FF", pal={
    "RED": ("#6A0418", "#F0203A", "#FF6A6A", "#FFE0E0"), "WRAP": ("#7A2A00", "#FF7A10", "#FFB050", "#FFF0D8"),
    "BRASS": ("#8A5A00", "#FFC81A", "#FFEC6A", "#FFFFE0"), "NAVY": ("#0A5A1A", "#22C040", "#7AF070", "#E8FFE0"),
    "BLUE": ("#0A2AA0", "#2A70FF", "#70B8FF", "#E0F0FF"), "GUN": ("#2A0A6A", "#7A2AE0", "#B070FF", "#F0E0FF"),
    "WHITE": ("#9AA0C8", "#F4F6FF", "#FFFFFF", "#FFFFFF"), "STEEL": ("#6A6A9A", "#C8C8F0", "#F6F6FF", "#FFFFFF")}),
})
GRIP_L, TRAIL_L = (0.0, -0.007), -0.1495
YC = -0.007

class KitTW(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"TW1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def finishTW(k, fx, tip):
    return finishT(k, fx, grip=GRIP_L, tip=tip, trail_y=TRAIL_L)

def P(sy, up): return (-up, sy)
def PP(pts): return ccw([P(a, b) for a, b in pts])
def PL(pts): return [P(a, b) for a, b in pts]
def tfx(ea, eb, tip, tip2, ew=0.016, ey=0.100, extra=None):
    fx = {"Aura": (0, YC), "EdgeA": (ew, ey), "EdgeB": tip, "EdgeC": (-ew, ey), "EnergyA": ea, "EnergyB": eb,
          "Spark": tip, "Spark2": tip2}
    if extra: fx.update(extra)
    return fx
def ferrule(k, ya, yb, r, mat=BRASS, n=12, rzk=0.80):
    k.lathe([(ya, r - 0.0010), (ya + 0.0006, r), (yb - 0.0006, r), (yb, r - 0.0010)], [INK, mat, INK], n=n, rzk=rzk)

def bpoly(y0, d, L, hwU, hwL, ts, cu=lambda t: 0.0):
    """blade outline in screen coords: centre line up=cu(t), upper half-width hwU, lower hwL; point at t=1."""
    U = [P(y0 + d * L * t, cu(t) + hwU(t)) for t in ts if t < 1]
    Lo = [P(y0 + d * L * t, cu(t) - hwL(t)) for t in ts if t < 1]
    return ccw(U + [P(y0 + d * L, cu(1.0))] + Lo[::-1])

def bpt(y0, d, L, t, cu, off=0.0): return P(y0 + d * L * t, cu(t) + off)

def grip(k, core, segs, rx=0.0118, rz=0.0092, y0=-0.046, y1=0.034, n_each=3, gap=0.0012, tilt=0.35):
    """core tube + wrap segments [(a, b, mats)]."""
    k.tube(y0, y1, rx - 0.0016, rz - 0.0016, core, n=10, ink=False)
    for (a, b, mats) in segs:
        L = (b - a - (n_each - 1) * gap) / n_each
        for i in range(n_each):
            ya = a + i * (L + gap)
            k.tube(ya, ya + L, rx, rz, mats[i % len(mats)], n=8, ch=0.0008, tilt=tilt)

def xf(ob, M):
    ob.data.transform(M); return ob

def to_glow(k, objs):
    for o in (objs if isinstance(objs, (list, tuple)) else [objs]):
        for lst in (k.parts, k.hull, k.gems):
            if o in lst: lst.remove(o)
        if o not in k.glow: k.glow.append(o)

def fblade(k, y0, d, L, hU, hL, ts, cu=lambda t: 0.0, edge=STEEL, face=GUN, h=0.0028, bev=0.0030):
    """flat blade: bright bevel slab + face plate built from the same outline (no inset overshoot at the point).
    returns (face top z, outline poly)."""
    poly = bpoly(y0, d, L, hU, hL, ts, cu)
    k.slab(poly, h, 0.0009, edge)
    a0, a1 = 0.6 * bev, L - 2.6 * bev
    m = lambda t: (a0 + (a1 - a0) * t) / L
    fp = bpoly(y0 + d * a0, d, a1 - a0, lambda t: max(0.0003, hU(m(t)) - bev), lambda t: max(0.0003, hL(m(t)) - bev), ts, lambda t: cu(m(t)))
    k.plate(fp, h, 0.0007, 0.0005, face)
    return h + 0.0007, poly

GLOW_COL.update({"broomlime": ("#7CFF2E", "#E8FFD0"), "pirategold": ("#FFC21E", "#FFF6D8"), "ruby": ("#FF2A48", "#FFE0E6"),
                 "crystalpink": ("#FF4AD8", "#FFE6FA"), "crystalice": ("#7AF0FF", "#F0FFFF")})
SKINS.update({
 "broom": dict(glow="pumpkinglow", gem="broomlime", rim="#FFE6C8", pal={
    "WRAP": ("#3A1E0A", "#7A4620", "#B07040", "#F0C8A0"), "GUN": ("#1E1008", "#3E2414", "#6A4428", "#C09A78"),
    "BRASS": ("#7A4A00", "#E8A820", "#FFD860", "#FFF6D0"), "RED": ("#7A2200", "#EE6A0E", "#FFA040", "#FFE6C0"),
    "NAVY": ("#1A0A3A", "#4A1A8A", "#7A40D0", "#D8C0FF"), "BLUE": ("#0E3A08", "#2E8A1A", "#6AD040", "#E0FFC8"),
    "STEEL": ("#8A6A20", "#F0D070", "#FFF0B0", "#FFFFF0"), "WHITE": ("#8A8AB4", "#ECECFA", "#FFFFFF", "#FFFFFF")}),
 "crystal": dict(glow="crystalpink", gem="crystalice", rim="#F0F0FF", pal=dict(SKINS["diamond"]["pal"])),
 "pirate": dict(glow="pirategold", gem="ruby", rim="#FFF0D8", pal={
    "STEEL": ("#5A6478", "#C4CCDA", "#F6F8FF", "#FFFFFF"), "WHITE": ("#8A94A8", "#EEF2FA", "#FFFFFF", "#FFFFFF"),
    "BRASS": ("#7A4200", "#E8A418", "#FFDC5A", "#FFFAD8"), "RED": ("#5A0410", "#C8142A", "#FF4A50", "#FFD0C8"),
    "WRAP": ("#2A1408", "#5E3418", "#90603A", "#E8C8A0"), "GUN": ("#0A0A10", "#1E1E28", "#3A3A48", "#9A9AB0"),
    "NAVY": ("#0A1236", "#1E3A98", "#4677E8", "#B4D2FF"), "BLUE": ("#04504A", "#10A898", "#50E0D0", "#E0FFF8")}),
})
SKINS["crystal"]["pal"] = {
    "RED": ("#8A1A6A", "#FF5AC8", "#FF9AE0", "#FFE6F8"), "WRAP": ("#8A3A1A", "#FF9A6A", "#FFC8A0", "#FFF2E6"),
    "BRASS": ("#8A5A00", "#FFD23A", "#FFEC8A", "#FFFFE6"), "NAVY": ("#0A6A4A", "#3AE0A0", "#9AF8D0", "#E8FFF6"),
    "BLUE": ("#1A4AA8", "#5AA8FF", "#A8D8FF", "#EEF8FF"), "GUN": ("#4A2A9A", "#A070F0", "#D0B0FF", "#F6EEFF"),
    "WHITE": ("#9AA0C8", "#F4F6FF", "#FFFFFF", "#FFFFFF"), "STEEL": ("#6A6A9A", "#C8C8F0", "#F6F6FF", "#FFFFFF")}
SKINS["crystal"]["pal"] = dict(SKINS["diamond"]["pal"])   # pastel version read as washed-out -> back to the vivid rainbow
