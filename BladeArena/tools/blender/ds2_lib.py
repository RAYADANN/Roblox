# BladeArena — 5 skins for M Dragon v5, batch v2 (after Dragon v1 was rejected and the ANTI-INCUBATOR rule, 21.11):
# every skin turns the WHOLE knife into one recognisable object a kid wants: lollipop, gift box, toxic cleaver, frost-demon horns, ghost.
# Reuses ds1_lib (-> kn2_lib -> ... -> kv2_lib): hand-painted bake 2048, ink outline, Neon glow + gem meshes, anim parts.
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"/ds1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\dragon_skins_v2"
GLOW_COL.update({
  "candypink": ("#FF3FAE", "#FFE6F6"), "mintgem": ("#2CFFC8", "#E8FFF8"),
  "giftgold": ("#FFC21E", "#FFFBE0"), "giftred": ("#FF2A3E", "#FFE0E0"),
  "toxlime": ("#7CFF1E", "#F0FFD8"), "toxpurple": ("#C24CFF", "#F6E6FF"),
  "frostfire": ("#2ED8FF", "#E8FFFF"), "demoneye": ("#C83CFF", "#FBEAFF"),
  "spectre": ("#A86CFF", "#F6EEFF"), "ghostcyan": ("#3CF2FF", "#EAFFFF")})
SKINS.update({
 "dcandy": dict(glow="candypink", gem="mintgem", rim="#FFE0F2", pal={
    "RED": ("#7A0640", "#E0187A", "#FF5AAE", "#FFD0EA"), "WHITE": ("#C49AB0", "#FFF2F8", "#FFFFFF", "#FFFFFF"),
    "BLUE": ("#0A6A5A", "#22D2A8", "#7CF6D8", "#E6FFF8"), "BRASS": ("#9A5A00", "#FFC81E", "#FFEA6A", "#FFFDE0"),
    "NAVY": ("#3A0E6A", "#8A3AE0", "#C08AFF", "#F2E4FF"), "STEEL": ("#C0508E", "#FFB4DA", "#FFEAF6", "#FFFFFF"),
    "GUN": ("#2A1208", "#5A2A14", "#8A4A26", "#D09870"), "WRAP": ("#8A0A4A", "#F02E8E", "#FF7AC0", "#FFE0F0")}),
 "dgift": dict(glow="giftgold", gem="giftred", rim="#FFF0C8", pal={
    "RED": ("#5A0410", "#D0102A", "#FF4A4A", "#FFC8B8"), "BRASS": ("#8A4A00", "#F0B01A", "#FFE264", "#FFFDE0"),
    "NAVY": ("#03281A", "#0A6A3A", "#22B060", "#B8F8CC"), "WHITE": ("#9AA8C8", "#EEF2FC", "#FFFFFF", "#FFFFFF"),
    "STEEL": ("#8A6A30", "#E8D49A", "#FFF8DC", "#FFFFFF"), "GUN": ("#0A1A12", "#163A26", "#2E6444", "#9AD0AE"),
    "WRAP": ("#03281A", "#0A6A3A", "#22B060", "#B8F8CC"), "BLUE": ("#8A4A00", "#FFB81E", "#FFE88A", "#FFFFF0")}),
 "dtoxic": dict(glow="toxlime", gem="toxpurple", rim="#D8FFB8", pal={
    "GUN": ("#100C0A", "#2A2420", "#4E4640", "#A09488"), "STEEL": ("#4A5458", "#A6B2B4", "#E4ECEA", "#FFFFFF"),
    "RED": ("#4A1A06", "#A8481A", "#E08040", "#FFD0A0"), "BLUE": ("#1A6A04", "#5ADC1E", "#AEFF5A", "#F0FFD0"),
    "BRASS": ("#7A5A00", "#F0C414", "#FFE860", "#FFFDE0"), "NAVY": ("#20083A", "#5A1E9A", "#9A5AE0", "#E6D4FF"),
    "WHITE": ("#7A6E54", "#DCD0B0", "#F8F0DC", "#FFFFFF"), "WRAP": ("#5A4E3A", "#B4A684", "#E6DCC0", "#FFF8E6")}),
 "dfrost": dict(glow="frostfire", gem="demoneye", rim="#D0F4FF", pal={
    "GUN": ("#04060E", "#0E1426", "#222E4E", "#7A8AB8"), "NAVY": ("#061A4A", "#0E3EA0", "#2E7AE8", "#A8D4FF"),
    "BLUE": ("#0A4A8A", "#24A8F0", "#7CE4FF", "#E8FFFF"), "STEEL": ("#3A6AA8", "#8CCBFF", "#D8F4FF", "#FFFFFF"),
    "WHITE": ("#4A78B4", "#A8D8FF", "#E8F8FF", "#FFFFFF"), "RED": ("#2A0A5A", "#6A2AD0", "#AE70FF", "#ECDCFF"),
    "BRASS": ("#3E5478", "#9AB4DA", "#E2EEFF", "#FFFFFF"), "WRAP": ("#060A1A", "#141E3E", "#2C3C6E", "#8494C4")}),
 "dghost": dict(glow="spectre", gem="ghostcyan", rim="#EEE6FF", pal={
    "WHITE": ("#8A7AC0", "#E4DEFA", "#FFFFFF", "#FFFFFF"), "NAVY": ("#1A0A3A", "#3E1E7A", "#6E46B8", "#C8B4F0"),
    "GUN": ("#06040E", "#140E26", "#2A2046", "#6A5E96"), "RED": ("#8A1A4A", "#FF5A9A", "#FF9AC4", "#FFE4F0"),
    "BLUE": ("#3A1A8A", "#8A5AF0", "#C4A4FF", "#F6EEFF"), "STEEL": ("#7A6AB0", "#D4CCF4", "#F8F6FF", "#FFFFFF"),
    "BRASS": ("#3A4A6A", "#8AA0C4", "#D8E4F6", "#FFFFFF"), "WRAP": ("#20103E", "#4A2A84", "#7A56C0", "#C8B4F0")}),
})

class KitDS(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"DS2_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

TIPS = {}
def finishDS(k, fx, tip=TIP_M):
    TIPS[k.tag] = tip
    fx = dict(fx); fx["EdgeB"] = tip; fx["Spark"] = tip
    return finishT(k, fx, grip=GRIP_M, tip=tip, trail_y=TRAIL_M)

def U(cx, cy, u, v):
    """upright picture coords for the side view: u = screen right (+Y), v = screen up (-X)."""
    return (cx - v, cy + u)
def Upoly(cx, cy, pts): return ccw([U(cx, cy, u, v) for (u, v) in pts])
def bow_loop(cx, cy, ang, L, W, n=10):
    """one ribbon-bow loop (teardrop) from (cx,cy) in direction ang (radians, model XY), length L, width W."""
    d = Vector((math.cos(ang), math.sin(ang))); nn = Vector((-d.y, d.x)); c = Vector((cx, cy)); pts = []
    for i in range(n + 1):
        f = i / n; a = math.pi * f
        r = L * (0.5 - 0.5 * math.cos(2 * math.pi * f * 0.5)) if False else None
        pts.append(c + d * (L * math.sin(a) ** 0.8 * (0.55 + 0.45 * math.sin(a))) * 1.0 + nn * (W * 0.5 * math.sin(2 * a) * 0.9))
    return ccw([tuple(p) for p in pts[:-1]])
def spiral_pts(cx, cy, r0, r1, a0, turns, n):
    return [(cx + (r0 + (r1 - r0) * i / (n - 1)) * math.cos(a0 + 2 * math.pi * turns * i / (n - 1)),
             cy + (r0 + (r1 - r0) * i / (n - 1)) * math.sin(a0 + 2 * math.pi * turns * i / (n - 1))) for i in range(n)]
