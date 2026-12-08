# BladeArena — 5 skins for K Tanto v5, batch v2 (21.11). Pipeline = tk1 (tanto blade kblade/kfx/finishTK) + ds1 helpers
# (puff, gemshape, sphere, glow_line, taper_strip, collar, to_gem, star_poly). Hand-painted bake 2048, inverted-hull outline,
# ink seams, Neon glow + gem meshes, animated sub-parts (k.begin/end -> <tag>_Anim_<Name>). Anchors = Knife_K v5 (pre-shift):
# blade y 0.036..0.206, Grip (0,-0.052), Tip (-0.010,0.206), Trail y -0.125 -> after shift Tip (-0.010,0.258), Trail (+-0.007,-0.073).
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\ds1_lib.py", encoding="utf-8").read())
_keep = {n: globals()[n] for n in ("to_gem", "puff", "gemshape", "sphere", "glow_line", "taper_strip", "collar", "sympoly", "star_poly", "asec", "cblade", "pinpoly")}
exec(open(_D + r"\tk1_lib.py", encoding="utf-8").read())
globals().update(_keep)
OUT_TEX = ROOT + r"\assets\models\tanto_skins_v2"
GLOW_COL.update({
  "xmasgold": ("#FFC83A", "#FFFBE0"), "xmasred": ("#FF2E3E", "#FFE0E2"),
  "frost": ("#6CE6FF", "#EAFFFF"), "frostviolet": ("#B36CFF", "#F2E6FF"),
  "halo": ("#FFD24A", "#FFFBE6"), "demon": ("#FF1E38", "#FFD8DC"),
  "neonpink": ("#E80AC0", "#FF7AE0"), "neoncore": ("#FFE6FA", "#FFFFFF"),
  "royalgold": ("#FFE08A", "#FFFFF0"), "sapphire": ("#2E7CFF", "#E0ECFF")})
SKINS.update({
 "xmas": dict(glow="xmasgold", gem="xmasred", rim="#FFF0D8", pal={
    "WHITE": ("#A89C98", "#F2ECE8", "#FFFFFF", "#FFFFFF"), "RED": ("#5A0410", "#D0142A", "#FF4A50", "#FFD0C8"),
    "NAVY": ("#021A0C", "#0A4220", "#1E7A3A", "#9CE0A8"), "WRAP": ("#063A12", "#16A034", "#5AE070", "#DCFFD8"),
    "BRASS": ("#7A4600", "#E8A818", "#FFDC58", "#FFFBD8"), "BLUE": ("#081E7A", "#1A50E0", "#5A9AFF", "#E0ECFF"),
    "STEEL": ("#7A8296", "#D8DEEA", "#FAFCFF", "#FFFFFF"), "GUN": ("#030C08", "#0C1E14", "#1E3A28", "#7AA088")}),
 "snow": dict(glow="frost", gem="frostviolet", rim="#E0FAFF", pal={
    "BLUE": ("#062A6A", "#1466D0", "#4CB4FF", "#D8F4FF"), "NAVY": ("#06123E", "#12307E", "#2C5CC8", "#A8C8FF"),
    "WHITE": ("#8EA4C8", "#E6F0FF", "#FFFFFF", "#FFFFFF"), "STEEL": ("#5C80A8", "#C4E2FF", "#F6FCFF", "#FFFFFF"),
    "GUN": ("#060C22", "#121C40", "#283A6E", "#8AA0D0"), "RED": ("#2A0E6A", "#6A34D8", "#A87CFF", "#ECE0FF"),
    "BRASS": ("#6A7AA0", "#C8D6F0", "#F4F8FF", "#FFFFFF"), "WRAP": ("#08164A", "#183A90", "#3470D8", "#B0D0FF")}),
 "angel": dict(glow="halo", gem="demon", rim="#FFF0D0", pal={
    "WHITE": ("#A49C8C", "#F2EEE4", "#FFFFFF", "#FFFFFF"), "GUN": ("#040206", "#120A10", "#2A1A24", "#7A6070"),
    "BRASS": ("#7A4600", "#E8A818", "#FFDC58", "#FFFBD8"), "RED": ("#4A0410", "#C0102A", "#FF3A48", "#FFC8C8"),
    "STEEL": ("#6E7484", "#D0D6E2", "#F8FAFF", "#FFFFFF"), "NAVY": ("#1A0408", "#4A0A16", "#86162A", "#E08A96"),
    "WRAP": ("#060406", "#16101A", "#30243A", "#806C8A"), "BLUE": ("#6A5A3A", "#D8C8A0", "#FFF6DC", "#FFFFFF")}),
 "neon": dict(glow="neonpink", gem="neoncore", rim="#FFD0F4", pal={
    "GUN": ("#040408", "#101018", "#262632", "#707084"), "STEEL": ("#5A606E", "#BCC4D2", "#F4F8FF", "#FFFFFF"),
    "WHITE": ("#7E8494", "#DDE2EC", "#FFFFFF", "#FFFFFF"), "RED": ("#04406A", "#10A8E8", "#5AE4FF", "#E0FFFF"),
    "BRASS": ("#5A606E", "#BCC4D2", "#F4F8FF", "#FFFFFF"), "NAVY": ("#0C0C16", "#222232", "#404054", "#9090AC"),
    "WRAP": ("#08080E", "#1A1A24", "#343444", "#808096"), "BLUE": ("#5A0450", "#C0109E", "#FF4AD8", "#FFD0F4")}),
 "royal": dict(glow="royalgold", gem="sapphire", rim="#FFF0C8", pal={
    "BRASS": ("#7A4200", "#E8A418", "#FFDC58", "#FFFBD8"), "NAVY": ("#1E0646", "#4A1496", "#8448E0", "#E0CCFF"),
    "RED": ("#5A0418", "#C8102E", "#FF4A54", "#FFD0CC"), "WHITE": ("#94886E", "#F2EAD6", "#FFFCF2", "#FFFFFF"),
    "STEEL": ("#7A7060", "#E8E0D0", "#FFFCF4", "#FFFFFF"), "GUN": ("#0A0418", "#1C0E34", "#36225E", "#9080C0"),
    "WRAP": ("#1A0436", "#3E0C7A", "#7030C8", "#D8C0FF"), "BLUE": ("#041A6A", "#0C48D0", "#3C90FF", "#D0E4FF")}),
})

class KitTK2(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"TK2_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def sm(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
def dense(t0, t1, n): return [t0 + (t1 - t0) * i / (n - 1) for i in range(n)]
def ell(cx, cy, rx, ry, ang=0.0, n=12):
    ca, sa = math.cos(ang), math.sin(ang); pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return ccw(pts)
def kiss(ue0, us0, tk=TKK):
    """wrap body profiles ue0/us0 (t<tk) with the tanto kissaki: straight cut from (ue0(tk), us0(tk)) to the tip."""
    def ue(t):
        if t < tk: return ue0(t)
        return ue0(tk) + (TIPK - ue0(tk)) * (t - tk) / (1 - tk)
    def us(t):
        if t < tk: return us0(t)
        return us0(tk) + (TIPK - us0(tk)) * ((t - tk) / (1 - tk)) ** 3
    return ue, us
def outline_pts(ue, us, ts):
    """closed CCW outline of a tanto blade profile in the XY plane (edge +X, spine -X)."""
    R = [(ue(t), Yk(t)) for t in ts if t < 1.0]; L = [(us(t), Yk(t)) for t in ts if t < 1.0]
    return ccw(R + [(TIPK, Yk(1.0))] + L[::-1])
def tanto_kissaki(k, b, mat=WHITE, line=BRASS):
    p, zf = b.path, b.zf
    k.strip(p, [0.846, 0.87, 0.9, 0.93, 0.955], b.lo, b.hi, zf, mat=mat, h=0.0003)
    k.strip(p, [0.832, 0.846], lambda t: b.lo(0.83) - 0.0002, lambda t: b.hi(0.83) + 0.0002, zf, mat=line, h=0.0005)
def ringglow(k, cx, cy, ro, ri, h, n=32, zc=0.0):
    return k.ring(cx, cy, ro, ri, h, 0.0, BLUE, n=n, zc=zc, hull=False, glow=True, ink=False)
