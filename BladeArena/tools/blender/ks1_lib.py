# BladeArena — 5 Rare+ kunai skins (base = Kunai A v3). Reuses kv3/kv4 painted pipeline
# (hand-painted bake, inverted-hull outline, ink seams, separate Neon glow + gem meshes).
# Adds: per-skin palettes (materials KS1_<skin>_<slot>), per-skin glow/gem colours, ringshape() with
# angle-dependent outer radius (tombstone, gear, nautilus), "upright decal" mapping for skulls/masks. exec() in Blender.
import bpy, bmesh, math
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\kv4_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\kunai_skins"
GLOW_COL.update({"toxic": ("#58FF2A", "#EEFFD8"), "aqua": ("#18F2E0", "#E0FFFA"), "pearl": ("#FF78DC", "#FFF2FC"),
                 "crimson": ("#FF1E3C", "#FFD8CC"), "gold": ("#FFC014", "#FFFCE4"), "violet": ("#A04CFF", "#F0E0FF")})
SKINS = {
 "grave": dict(glow="toxic", gem="toxic", rim="#B8FFD0", pal={
    "BRASS": ("#6A5634", "#CBB98C", "#F6EED2", "#FFFFF4"), "NAVY": ("#262840", "#58607E", "#98A4C2", "#DCE6F8"),
    "STEEL": ("#4A6A64", "#B4D4C8", "#F0FFF6", "#FFFFFF"), "GUN": ("#141C1E", "#2E4040", "#557070", "#A6CCC0"),
    "WHITE": ("#7A7058", "#CEC4A2", "#F2EAD0", "#FFFFF0"), "WRAP": ("#1E0E24", "#4A2650", "#7A4A7E", "#B88AB4"),
    "RED": ("#14500A", "#3EA81A", "#8CF040", "#DAFFAA"), "BLUE": ("#24084A", "#5E22A8", "#9C62EA", "#E0C8FF")}),
 "mecha": dict(glow="cyan", gem="red", rim="#A8F0FF", pal={
    "WHITE": ("#8A96C0", "#DDE4F6", "#FFFFFF", "#FFFFFF"), "BLUE": ("#0A2A9E", "#1C6CFF", "#5CB4FF", "#D6F2FF"),
    "RED": ("#560818", "#D0182C", "#FF5248", "#FFC8A8"), "BRASS": ("#9A4E00", "#F0A800", "#FFE040", "#FFFAD0"),
    "GUN": ("#141828", "#2C3450", "#56628E", "#AEBCEA"), "NAVY": ("#0A1236", "#1E3A98", "#4677E8", "#B4D2FF"),
    "STEEL": ("#56628A", "#B0BEDC", "#F2F7FF", "#FFFFFF"), "WRAP": ("#10141E", "#262C3E", "#454E6A", "#8A96BA")}),
 "abyss": dict(glow="aqua", gem="pearl", rim="#A8FFF0", pal={
    "NAVY": ("#04102E", "#0C2E6E", "#2466BE", "#8ACCFF"), "BLUE": ("#033A48", "#08949C", "#34DCCC", "#C4FFF4"),
    "RED": ("#5A0A2A", "#E0406A", "#FF8696", "#FFD8D4"), "BRASS": ("#5A1450", "#C24C9A", "#FF9ACC", "#FFE4F4"),
    "WHITE": ("#8E80B4", "#E6DEF6", "#FFFFFF", "#FFFFFF"), "STEEL": ("#3A6A8A", "#9ED6E8", "#EAFFFF", "#FFFFFF"),
    "WRAP": ("#03202A", "#0A4450", "#1C7480", "#78C8D0"), "GUN": ("#06101E", "#102238", "#1E3E60", "#6A9AC8")}),
 "oni": dict(glow="crimson", gem="amber", rim="#FFB4A0", pal={
    "GUN": ("#08060E", "#1C1828", "#3C3654", "#8C86AE"), "RED": ("#4A0410", "#C0122A", "#FF4640", "#FFC4A8"),
    "BRASS": ("#8E3204", "#EE9216", "#FFD84A", "#FFFBD0"), "WHITE": ("#7E5E3E", "#DCC29A", "#FFF0D4", "#FFFFFF"),
    "STEEL": ("#3E4462", "#949CC0", "#E6ECFF", "#FFFFFF"), "NAVY": ("#120818", "#381442", "#682A72", "#C08ECA"),
    "WRAP": ("#0A0610", "#221628", "#40304C", "#8A789C")}),
 "celestial": dict(glow="gold", gem="violet", rim="#FFF2BC", pal={
    "WHITE": ("#9AA6D2", "#E6ECFC", "#FFFFFF", "#FFFFFF"), "BRASS": ("#9A5A10", "#F2BE3C", "#FFEE88", "#FFFFE6"),
    "NAVY": ("#24105A", "#5630BC", "#9878FF", "#E2D6FF"), "BLUE": ("#2456BC", "#68A6FF", "#B8E0FF", "#FFFFFF"),
    "STEEL": ("#7682B4", "#C6D2F2", "#FFFFFF", "#FFFFFF"), "GUN": ("#1A1440", "#322A6A", "#5A4EA0", "#A898E0"),
    "WRAP": ("#8C88B0", "#D6D4EE", "#F8F6FF", "#FFFFFF")}),
}
_PAL0 = dict(PAL); _RIM0 = RIM_COL

def skin_mats(skin):
    sk = SKINS[skin]; out = []
    globals()["RIM_COL"] = sk["rim"]
    for s in SLOTS:
        PAL[s] = sk["pal"].get(s, _PAL0[s])
        nm = f"KS1_{skin}_{s}"
        old = bpy.data.materials.get(nm)
        if old: bpy.data.materials.remove(old)
        tmp = bpy.data.materials.get(f"KV3_Paint_{s}")
        if tmp: tmp.name = tmp.name + "_keep"
        m = paint_mat(s); m.name = nm
        if tmp: tmp.name = f"KV3_Paint_{s}"
        out.append(m)
    PAL.update(_PAL0); globals()["RIM_COL"] = _RIM0
    return out

def polar_r(poly, cx, cy, a):
    dx, dy = math.cos(a), math.sin(a); best = 1e9; n = len(poly)
    for i in range(n):
        x1, y1 = poly[i][0] - cx, poly[i][1] - cy; x2, y2 = poly[(i + 1) % n][0] - cx, poly[(i + 1) % n][1] - cy
        ex, ey = x2 - x1, y2 - y1; den = dx * ey - dy * ex
        if abs(den) < 1e-12: continue
        t = (x1 * ey - y1 * ex) / den; s = (x1 * dy - y1 * dx) / den
        if t > 0 and -1e-9 <= s <= 1 + 1e-9: best = min(best, t)
    return best

def up(cx, cy, pts):
    """decal drawn 'upright' for the side view (screen up = -X, screen right = +Y): (v,u) -> world (x,y)."""
    return ccw([(cx - u, cy + v) for (v, u) in pts])

class KitS(Kit4):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"KS1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
    def ringshape(self, cx, cy, rof, ri, h, ch=0.0007, mat=BRASS, inner=None, n=36, ink=True, hull=True, glow=False):
        inner = mat if inner is None else inner; rings = []
        for i in range(n):
            a = 2 * math.pi * i / n; ro = rof(a)
            if ink:
                sec = [(ro - ch, h, INK), (ro, h - ch, mat), (ro, -h + ch, INK), (ro - ch, -h, mat), (ri + ch, -h, INK),
                       (ri, -h + ch, inner), (ri, h - ch, INK), (ri + ch, h, mat)]
            else:
                sec = [(ro, h, mat), (ro, -h, mat), (ri, -h, inner), (ri, h, mat)]
            rings.append([(cx + r * math.cos(a), cy + r * math.sin(a), z) for (r, z, m) in sec])
        mats = [m for (r, z, m) in sec]
        return self.loft(rings, lambda i: mats[i], closed=True, hull=hull, glow=glow)
    def bone(self, a, b, w=0.0050, knob=0.0038, h=0.0044, mat=BRASS):
        a, b = Vector(a), Vector(b); d = (b - a).normalized(); nn = Vector((-d.y, d.x))
        self.bandslab([tuple(a), tuple(a.lerp(b, 0.5)), tuple(b)], [w, w * 0.8, w], h, 0.0007, mat)
        for e, sg in ((a, -1), (b, 1)):
            for s in (1, -1):
                c = e + d * sg * 0.0008 + nn * s * knob * 0.62
                self.slab(circle(c.x, c.y, knob, 8), h, 0.0007, mat)
    def wraps2(self, yb, count, length, gap, rx, rz, mat, ring_at=None, ring_mat=BRASS, tilts=(0.30,), bulge=0.0005):
        for i in range(count):
            if i == ring_at:
                self.tube(yb, yb + 0.0090, rx + 0.0006, rz + 0.0006, ring_mat, n=12, ch=0.0007)
                self.tube(yb + 0.0030, yb + 0.0060, rx + 0.0010, rz + 0.0010, n=12, ink=False, glow=True, hull=False)
                yb += 0.0090 + gap; continue
            self.tube(yb, yb + length, rx, rz, mat, n=8, ch=0.0009, tilt=tilts[i % len(tilts)], bulge=bulge)
            yb += length + gap
        return yb

def wA(t, wmax=0.0305, tp=0.3, w0=0.0125, pw=0.92):
    if t < tp: return w0 + (wmax - w0) * math.sin(math.pi / 2 * t / tp)
    u = (t - tp) / (1 - tp); return wmax * (1 - u) ** pw
Y0, LB = 0.040, 0.144
def kblade(k, wf=wA, edge=STEEL, face=BRASS, inlay=NAVY, ew=True, glow=True, Tf=None):
    path = lambda t: (0.0, Y0 + LB * t)
    T = Tf or (lambda t: 0.0046 * (1 - t) ** 0.5 + 0.0004)
    R = lambda t: min(0.0052 * (1 - t) ** 0.7, wf(t) * 0.30)
    def sec(t):
        W = max(wf(t), 1e-5)
        e = 0.0007 * (1 - ease((t - 0.55) / 0.2)) * (1 - ease((0.04 - t) / 0.04)) if (ew and W > 0.004) else 0.0
        return dsec(W, T(t), min(0.0050, W * 0.30), R(t), ew=e, lift=0.0006 * (1 - t), edge=edge, face=face, inlay=inlay)
    k.blade(path, [0, .07, .16, .3, .42, .55, .68, .8, .9, .96, 1.0], sec, cap0=face)
    if glow:
        k.gline(path, [0.19, .28, .38, .48, .58, .68, .76], lambda t: R(t) * 0.56, lambda t: T(t) + 0.0006 * (1 - t))
    return path, T, R

def std_fx(wf, rc=-0.124):
    return {"Aura": (0, -0.020), "EdgeA": (wf(0.30), Y0 + LB * 0.30), "EdgeB": (0, Y0 + LB), "EdgeC": (-wf(0.30), Y0 + LB * 0.30),
            "EnergyA": (0, Y0 + LB * 0.19, 0.0055), "EnergyB": (0, Y0 + LB * 0.76, 0.0030), "Spark": (0, Y0 + LB), "Ring": (0, rc)}

def finishS(k, fx, grip=(0, -0.037), tip=(0, Y0 + LB), trail_y=-0.146):
    tag = k.tag; c = k.c
    for o in k.parts + k.glow + k.gems: o.data.transform(Matrix.Diagonal((1, 1, FAT, 1)))
    hull = make_hull(k.hull, f"{tag}_Outline", 0.0011, c, outline_mat())
    body = join(k.parts, f"{tag}_Body", c)
    glow = join(k.glow, f"{tag}_Glow", c)
    glow.data.materials.clear(); glow.data.materials.append(glow_mat3(f"KS1_Glow_{k.glow_key}", k.glow_key))
    gem = join(k.gems, f"{tag}_Gem", c)
    gem.data.materials.clear(); gem.data.materials.append(glow_mat3(f"KS1_Gem_{k.gem_col}", k.gem_col))
    for o in (glow, gem):
        for p in o.data.polygons: p.material_index = 0
    for o in (body, glow, gem, hull):
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
        bm.to_mesh(o.data); bm.free()
    gx, gy = grip; Tm = Matrix.Translation((-gx, -gy, 0))
    for o in (body, glow, gem, hull): o.data.transform(Tm)
    for o in (glow, gem, hull): o.parent = body
    def emp(n, loc, sz=0.006):
        e = bpy.data.objects.get(n)
        if e: bpy.data.objects.remove(e, do_unlink=True)
        e = bpy.data.objects.new(n, None); c.objects.link(e)
        e.empty_display_type = 'ARROWS' if not n.split('_')[2].startswith('FX') else 'SPHERE'
        e.empty_display_size = sz; e.location = (loc[0] - gx, loc[1] - gy, loc[2] * FAT if len(loc) > 2 else 0); e.parent = body
        return e
    emp(f"{tag}_Grip", (gx, gy)); emp(f"{tag}_Tip", tip)
    emp(f"{tag}_TrailA", (0.007, trail_y)); emp(f"{tag}_TrailB", (-0.007, trail_y))
    for n, loc in fx.items(): emp(f"{tag}_FX_{n}", loc if len(loc) > 2 else (loc[0], loc[1], 0.0))
    for i, g in enumerate(k.fx.get("gems", [])): emp(f"{tag}_FX_Gem{i + 1}", g)
    return body, glow, gem, hull

def use_preview(tag, on=True):
    body = bpy.data.objects[f"{tag}_Body"]; im = bpy.data.images[f"T_{tag}_COLOR"]
    body.data.materials[0] = preview_mat(f"M_{tag}_preview", im) if on else final_mat(f"M_{tag}", im)
