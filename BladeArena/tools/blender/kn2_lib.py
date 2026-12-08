# BladeArena — kunai skins v2 (base Kunai A v3): theme rebuilds the handle/guard/pommel AND the BLADE SHAPE.
# Reuses the skin pipeline (fs1_lib -> hs1_lib -> ts1_lib -> ks1_lib -> kv4 -> kv3 -> kv2): hand-painted bake 2048,
# inverted-hull outline, ink seams, Neon glow + gem meshes, animated sub-parts (k.begin/end -> <tag>_Anim_<Name>).
# Anchors as Kunai A v3 (pre-grip-shift): Grip (0,-0.037), Trail y -0.146 (-> TrailA/B (+-0.007,-0.109)), pommel ring (0,-0.124);
# Tip = point of each new blade (base 0.184 -> 0.221 from grip; v2 keeps it within +-10%). exec() in Blender.
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\fs1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\kunai_skins_v2"
GLOW_COL.update({"pixlime": ("#6CFF3A", "#ECFFE0"), "pixheart": ("#FF2E5A", "#FFE0E8"),
                 "geoglow": ("#D85CFF", "#F8E6FF"), "citrine": ("#FFB41E", "#FFF6D8"),
                 "jurassic": ("#A8FF2A", "#F2FFE0"), "dinoeye": ("#FF8A1A", "#FFF0D0"),
                 "beetle": ("#2EFFC0", "#E0FFF6"), "beetleeye": ("#FF2E3E", "#FFE0E0"),
                 "nebula": ("#FF4AD8", "#FFE6FA"), "starcyan": ("#3AE8FF", "#E6FFFF")})
SKINS.update({
 "pixel": dict(glow="pixlime", gem="pixheart", rim="#D0F4FF", pal={
    "STEEL": ("#2A6A9A", "#8AD8FF", "#E6FAFF", "#FFFFFF"), "BLUE": ("#0A4AA8", "#18A8F0", "#6AE8FF", "#E0FFFF"),
    "NAVY": ("#081A5A", "#14389E", "#2E68E0", "#A8C8FF"), "WHITE": ("#8AA0C0", "#E8F4FF", "#FFFFFF", "#FFFFFF"),
    "BRASS": ("#8A5200", "#F0B400", "#FFE84A", "#FFFFD8"), "RED": ("#5A0410", "#E01830", "#FF5A5A", "#FFD0C8"),
    "GUN": ("#10121E", "#262A40", "#4A5070", "#A0A8C8"), "WRAP": ("#5A2A06", "#B8601A", "#F09A40", "#FFE0B0")}),
 "geode": dict(glow="geoglow", gem="citrine", rim="#F0D8FF", pal={
    "RED": ("#2E0660", "#7A22D0", "#C070FF", "#F4E0FF"), "BLUE": ("#4A2A9A", "#A07CF0", "#E2D2FF", "#FFFFFF"),
    "GUN": ("#16141E", "#363244", "#5E586E", "#B2AAC4"), "NAVY": ("#120828", "#2C1656", "#4E2E8E", "#B4A0E0"),
    "WRAP": ("#1C0E2A", "#40205E", "#6C3E96", "#C09ADC"), "BRASS": ("#7A4200", "#E8A41A", "#FFDC5A", "#FFFAD8"),
    "STEEL": ("#6A5A9A", "#CABCF2", "#FAF6FF", "#FFFFFF"), "WHITE": ("#8A80A8", "#E6E0F6", "#FFFFFF", "#FFFFFF")}),
 "raptor": dict(glow="jurassic", gem="dinoeye", rim="#E8FFC8", pal={
    "WHITE": ("#8A7450", "#E8D6AE", "#FFF6E0", "#FFFFFF"), "STEEL": ("#8A7A60", "#EDE2C8", "#FFFBF0", "#FFFFFF"),
    "GUN": ("#140C06", "#34200E", "#5E3C1E", "#B08860"), "BLUE": ("#0A3A10", "#1E8A2A", "#5AD04A", "#D8FFB8"),
    "NAVY": ("#06200A", "#104A1A", "#22782C", "#9CD8A0"), "BRASS": ("#7A2A00", "#E8701A", "#FFB040", "#FFF0C8"),
    "RED": ("#6A3000", "#E09000", "#FFD040", "#FFF6D0"), "WRAP": ("#2A1408", "#5E3216", "#94582C", "#D8A070")}),
 "stag": dict(glow="beetle", gem="beetleeye", rim="#D0FFF0", pal={
    "BLUE": ("#03302A", "#0A8A68", "#3AE0B0", "#D0FFF0"), "NAVY": ("#1A0838", "#4A1A8A", "#8A4AE0", "#E0C8FF"),
    "STEEL": ("#6A5010", "#E0C050", "#FFF0A0", "#FFFFF0"), "BRASS": ("#7A4A00", "#E8B020", "#FFE070", "#FFFCE0"),
    "GUN": ("#060C0C", "#14221E", "#2E4640", "#8AB0A6"), "RED": ("#5A1004", "#E0401A", "#FF8A40", "#FFE0C0"),
    "WHITE": ("#7A8A86", "#DCE8E4", "#FFFFFF", "#FFFFFF"), "WRAP": ("#0A0A10", "#1E1E2C", "#3A3A50", "#8A8AA8")}),
 "galaxy": dict(glow="nebula", gem="starcyan", rim="#E8D8FF", pal={
    "NAVY": ("#0A0630", "#24168A", "#4A3AE0", "#C0B8FF"), "BLUE": ("#5A0640", "#E0207A", "#FF70B8", "#FFE0F0"),
    "RED": ("#04306A", "#108AE0", "#50D0FF", "#E0F8FF"), "BRASS": ("#7A4A00", "#F0B820", "#FFE870", "#FFFDE0"),
    "STEEL": ("#6A6AA8", "#D0D0FA", "#FAFAFF", "#FFFFFF"), "WHITE": ("#8A88B0", "#E6E4F8", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#08061A", "#1C1840", "#3A346E", "#9A94D0"), "WRAP": ("#1E0A3A", "#46207A", "#7440B8", "#C8A8F0")}),
})
GRIP_A, TRAIL_A, RC = (0.0, -0.037), -0.146, -0.124

class KitK2(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"KN2_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def asec(wl, wr, T, edge=STEEL, face=BRASS, inlay=NAVY, lift=0.0005):
    """asymmetric diamond section: dsec scaled to wl on -u side, wr on +u side (+u = +X for a path going +Y)."""
    wl, wr = max(wl, 2e-5), max(wr, 2e-5); W = max(wl, wr)
    s = dsec(W, T, min(0.0050, W * 0.30), min(0.0050, W * 0.26), ew=0.0, lift=lift, edge=edge, face=face, inlay=inlay)
    return [(u * (wr / W) if u > 0 else u * (wl / W), z, m) for (u, z, m) in s]

def cblade(k, path, ts, wl, wr, T, edge=STEEL, face=BRASS, inlay=NAVY, cap0=None):
    return k.blade(path, ts, lambda t: asec(wl(t), wr(t), T(t), edge, face, inlay), cap0=face if cap0 is None else cap0)

def finishK2(k, fx, tip):
    return finishT(k, fx, grip=GRIP_A, tip=tip, trail_y=TRAIL_A)

def kfx2(tip, ea, eb, ew=0.026, ey=0.083, extra=None):
    fx = {"Aura": (0, -0.020), "EdgeA": (ew, ey), "EdgeB": tip, "EdgeC": (-ew, ey), "EnergyA": ea, "EnergyB": eb,
          "Spark": tip, "Ring": (0, RC)}
    if extra: fx.update(extra)
    return fx

def base_handle(k, core, wrap, ring_mat, tilts=(0.30,), core_r=(0.0110, 0.0100), wr=(0.0128, 0.0118)):
    k.tube(-0.088, 0.014, core_r[0], core_r[1], core, n=10, ink=False)
    k.wraps2(-0.0825, 6, 0.0120, 0.0022, wr[0], wr[1], wrap, ring_at=3, ring_mat=ring_mat, tilts=tilts)

def base_collar(k, mat, band, glow=True):
    k.tube(0.0135, 0.0290, 0.0148, 0.0140, mat, n=12, ch=0.0008)
    k.tube(0.0180, 0.0240, 0.0155, 0.0147, band, n=12, ch=0.0006, hull=False)
    if glow: k.tube(0.0198, 0.0222, 0.0158, 0.0150, n=12, ink=False, glow=True, hull=False)

def pommel_neck(k, mat, band, n=12, rot=None):
    k.tube(-0.1000, -0.0855, 0.0138, 0.0130, mat, n=n, ch=0.0008, rot=rot)
    k.tube(-0.0960, -0.0925, 0.0144, 0.0136, band, n=n, ch=0.0005, hull=False, rot=rot)

def star_poly(cx, cy, radii, rin, a0=0.0):
    """star: len(radii) points (angles a0 + i*2pi/n), valleys at rin."""
    n = len(radii); pts = []
    for i, r in enumerate(radii):
        a = a0 + 2 * math.pi * i / n; b = a + math.pi / n
        pts += [(cx + r * math.cos(a), cy + r * math.sin(a)), (cx + rin * math.cos(b), cy + rin * math.sin(b))]
    return ccw(pts)

def pixcircle(cx, cy, R, r, p):
    """pixel-art ring split in two halves (x>=0, x<=0); returns list of CCW polys (or one disc poly if r==0, both halves)."""
    n = int(math.ceil(R / p - 1e-6)); rows = []
    for j in range(-n, n):
        yb, yt = cy + j * p, cy + (j + 1) * p; yc = (j + 0.5) * p
        xo = round(math.sqrt(max(0.0, R * R - yc * yc)) / p) * p
        xi = round(math.sqrt(max(0.0, r * r - yc * yc)) / p) * p if abs(yc) < r else 0.0
        if xo > 0: rows.append((yb, yt, xo, xi))
    out = []
    for s in (1, -1):
        pts = []
        for (yb, yt, xo, xi) in rows: pts += [(cx + s * xo, yb), (cx + s * xo, yt)]
        for (yb, yt, xo, xi) in reversed(rows): pts += [(cx + s * xi, yt), (cx + s * xi, yb)]
        cl = []
        for q in pts:
            if not cl or (abs(cl[-1][0] - q[0]) > 1e-7 or abs(cl[-1][1] - q[1]) > 1e-7): cl.append(q)
        # drop collinear points
        res = []
        for i in range(len(cl)):
            a, b, c = Vector(cl[i - 1]), Vector(cl[i]), Vector(cl[(i + 1) % len(cl)])
            if abs((b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)) > 1e-10: res.append(cl[i])
        out.append(ccw(res))
    return out

def rect(x0, y0, x1, y1): return ccw([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
