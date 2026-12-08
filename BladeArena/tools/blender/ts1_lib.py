# BladeArena — 5 skins for Tactical v3 (base Knife_B v3). Reuses the kunai-skin pipeline (ks1_lib -> kv4 -> kv3 -> kv2):
# hand-painted bake, inverted-hull outline, ink seams, separate Neon glow + gem meshes, per-skin palettes.
# NEW here: animated sub-parts. k.begin("Gear", anim=..., pivot=...) ... k.end() -> those parts become their own
# objects <tag>_Anim_<Name> (+ _Glow/_Gem/_Outline children), origin = pivot, parented to <tag>_Body.
# Painted parts are baked together with the body (one texture) and split off after the bake (split_anim).
# Anchors identical to Tactical v3: grip (0,-0.032), tip (0.0018,0.178), trail y -0.110 (pre-grip-shift coords).
import bpy, bmesh, math, json
from mathutils import Vector, Matrix
_D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(_D + r"\ks1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"\assets\models\tactical_skins"
GLOW_COL.update({"venom": ("#FF2E9A", "#FFE0F0"), "viper_eye": ("#FFE21E", "#FFFFE4"), "frost": ("#8CEBFF", "#F4FFFF"),
                 "icecore": ("#4AA8FF", "#EAF6FF"), "steam": ("#2EF5C8", "#E0FFF6"), "volt": ("#FFE81E", "#FFFFF0"),
                 "spark": ("#6ED2FF", "#F0FCFF"), "feral": ("#FF7A1A", "#FFF0D8"), "jade": ("#28F07A", "#E0FFE8")})
SKINS.update({
 "viper": dict(glow="venom", gem="viper_eye", rim="#B8FFD8", pal={
    "GUN": ("#03120C", "#0A3422", "#1A6440", "#78D8A0"), "BLUE": ("#03402A", "#0C9A58", "#3EE08A", "#CCFFE2"),
    "BRASS": ("#7A4A04", "#E0A21C", "#FFE060", "#FFFBD0"), "RED": ("#4A0428", "#C0186A", "#FF5AA8", "#FFD0EA"),
    "WHITE": ("#8A7A5A", "#E6DCC0", "#FFF8E8", "#FFFFFF"), "STEEL": ("#4A6A60", "#B0D8C8", "#F0FFF8", "#FFFFFF"),
    "NAVY": ("#5A6418", "#C4CE52", "#F0F49C", "#FFFFE0"), "WRAP": ("#080C08", "#1A261C", "#344638", "#86A08C")}),
 "frost": dict(glow="frost", gem="icecore", rim="#D8F6FF", pal={
    "STEEL": ("#5A86B4", "#BEE4FF", "#F4FCFF", "#FFFFFF"), "WHITE": ("#8EA6D2", "#E4F0FF", "#FFFFFF", "#FFFFFF"),
    "BLUE": ("#0C3A8E", "#2A84D8", "#7CD2FF", "#E8FFFF"), "NAVY": ("#081438", "#163070", "#3466C0", "#A8CCFF"),
    "GUN": ("#141C34", "#2C3A62", "#56689C", "#B4C8F0"), "BRASS": ("#4A5A80", "#A8B8DC", "#E8F0FF", "#FFFFFF"),
    "WRAP": ("#0A0E22", "#1A2448", "#34447A", "#8AA0D0"), "RED": ("#2A1460", "#6A48C8", "#A890FF", "#E8E0FF")}),
 "clock": dict(glow="steam", gem="amber", rim="#FFE2B0", pal={
    "BRASS": ("#6A3204", "#D08A1C", "#FFD25A", "#FFF6D0"), "RED": ("#4A1606", "#B24A1E", "#F08A50", "#FFD8B8"),
    "WRAP": ("#1E0E06", "#4A2610", "#7A4420", "#C08A5A"), "GUN": ("#14100E", "#322A26", "#5E524A", "#BCAE9E"),
    "STEEL": ("#5A6070", "#B8C0CC", "#F4F6FA", "#FFFFFF"), "WHITE": ("#8C7C5C", "#E8DCBE", "#FFF8E6", "#FFFFFF"),
    "NAVY": ("#06302C", "#12706A", "#30B8A8", "#B8FFF0"), "BLUE": ("#08384A", "#1A8AA8", "#5CD8EE", "#E0FFFF")}),
 "storm": dict(glow="volt", gem="spark", rim="#C8D0FF", pal={
    "GUN": ("#0C0C24", "#22224C", "#44468A", "#A0A4E6"), "NAVY": ("#140A40", "#34209A", "#6650E8", "#C8BCFF"),
    "STEEL": ("#5A6290", "#B8C2EC", "#F4F6FF", "#FFFFFF"), "BRASS": ("#8A5A00", "#F0C000", "#FFF050", "#FFFFD8"),
    "RED": ("#4A1A06", "#C0581E", "#FF9A50", "#FFE0C0"), "WHITE": ("#4A4E8A", "#9AA2DA", "#D8DEFF", "#FFFFFF"),
    "BLUE": ("#0A2A9E", "#1C6CFF", "#5CB4FF", "#D6F2FF"), "WRAP": ("#0A0A18", "#1C1C34", "#3A3A5E", "#8A8AB8")}),
 "prowl": dict(glow="feral", gem="jade", rim="#FFD8A8", pal={
    "RED": ("#7A2604", "#E8701A", "#FFB04A", "#FFE8C0"), "GUN": ("#08060A", "#1C1618", "#3A3034", "#8A7C7C"),
    "WHITE": ("#7E6A48", "#DCC8A0", "#FFF4DA", "#FFFFFF"), "WRAP": ("#1A0C06", "#40220E", "#6E4020", "#B88458"),
    "STEEL": ("#5A5E6E", "#BCC2CE", "#F6F8FC", "#FFFFFF"), "BRASS": ("#5A3006", "#B8761E", "#F0B850", "#FFF0C8"),
    "NAVY": ("#062010", "#145030", "#2A8A50", "#A0E8B0"), "BLUE": ("#8A6A3A", "#E8CFA0", "#FFF0D0", "#FFFFFF")}),
})
GRIP_T, TIP_T, TRAIL_T = (0.0, -0.032), (0.0018, 0.178), -0.110
Y0T, LT = 0.026, 0.152
TS_T = [0, .05, .12, .2, .3, .4, .5, .58, .65, .72, .79, .86, .92, .97, 1.0]

class KitT(KitS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"TS1_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}
    def _mk(self, verts, faces, fmats, hull, glow, smooth_angle=40):
        ob = Kit._mk(self, verts, faces, fmats, hull, glow, smooth_angle)
        ob["grp"] = self.grp
        return ob
    def begin(self, name, **meta):
        self.grp = name; self.groups[name] = meta
    def end(self): self.grp = ""
    def ringz(self, cx, cy, rof, ri, h, zc=0.0, ch=0.0006, mat=BRASS, inner=None, n=32, hull=True, glow=False, ink=True):
        """ring/gear around Z at depth zc; outer radius rof(a); ink chamfer on the outer rim only (ink=False: plain 4-pt section)."""
        inner = mat if inner is None else inner; rings = []
        for i in range(n):
            a = 2 * math.pi * i / n; ro = rof(a)
            sec = ([(ro - ch, h, INK), (ro, h - ch, mat), (ro, -h + ch, INK), (ro - ch, -h, mat), (ri, -h, inner), (ri, h, mat)] if ink
                   else [(ro, h, INK), (ro, -h, mat), (ri, -h, inner), (ri, h, mat)])
            rings.append([(cx + r * math.cos(a), cy + r * math.sin(a), zc + z) for (r, z, m) in sec])
        mats = [m for (r, z, m) in sec]
        return self.loft(rings, lambda i: mats[i], closed=True, hull=hull, glow=glow)
    def helix(self, y0, y1, turns, Rx, Rz, r, a0=0.0, mats=None, n=6, spt=14, taper=None, hull=True):
        N = int(turns * spt) + 1; P = []; TH = []
        for i in range(N):
            f = i / (N - 1); th = a0 + 2 * math.pi * turns * f
            P.append(Vector((Rx * math.cos(th), y0 + (y1 - y0) * f, Rz * math.sin(th)))); TH.append(th)
        rings = []
        for i, p in enumerate(P):
            tg = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)]).normalized()
            rad = Vector((math.cos(TH[i]), 0, math.sin(TH[i])))
            b1 = (rad - tg * rad.dot(tg)).normalized(); b2 = tg.cross(b1)
            rr = r * (taper(i / (N - 1)) if taper else 1.0)
            rings.append([tuple(p + b1 * rr * math.cos(2 * math.pi * q / n) + b2 * rr * math.sin(2 * math.pi * q / n)) for q in range(n)])
        mats = mats or [BLUE] * n
        return self.loft(rings, lambda i: mats[i], cap0=mats[0], cap1=mats[0], hull=hull)
    def xtube(self, x0, x1, yc, r, mat=BRASS, n=8, ch=0.0005, zc=0.0, **kw):
        """tube along X (built along Y then rotated)."""
        ob = self.tube(x0, x1, r, r * 0.75, mat, n=n, ch=ch, **kw)
        ob.data.transform(Matrix.Translation((0, yc, zc)) @ Matrix.Rotation(-math.pi / 2, 4, 'Z'))
        return ob

# ---------------- tactical blade (single edge, clip point) ----------------
def mk_ue(w=0.0145, belly=0.0018, tb=0.70, tipx=0.0018):
    def ue(t):
        if t < tb: return w + belly * math.sin(math.pi * t / tb)
        return w + (tipx - w) * ease((t - tb) / (1 - tb)) ** 0.8
    return ue
def mk_us(s=-0.0122, tc=0.58, p=1.6, tipx=0.0018):
    def us(t):
        if t < tc: return s
        return s + (tipx - s) * (1 - max(0.0, 1 - (t - tc) / (1 - tc)) ** p)
    return us
def mk_Tt(Th=0.0040):
    return lambda t: Th * (1 - 0.75 * ease((t - 0.6) / 0.4)) + 0.0002
def tsec(a, b, T, face, spine, sedge, edge):
    av = max(1e-5, a - b)
    g = min(0.0062, av * 0.38); iw = min(0.0007, av * 0.05); sb = min(0.0036, av * 0.2); sw = min(0.0008, av * 0.06)
    top = [(a, 0, edge), (a - g, T * 0.92, INK), (a - g - iw, T, face), (b + sb + iw, T, INK), (b + sb, T + 0.0003, spine),
           (b + sw, T + 0.0003, INK), (b, T - sw, sedge)]
    bot = [(b, -(T - sw), INK)]
    seq = [(b + sw, -(T + 0.0003)), (b + sb, -(T + 0.0003)), (b + sb + iw, -T), (a - g - iw, -T), (a - g, -T * 0.92)]
    bot += [(u, z, m) for (u, z), m in zip(seq, [spine, INK, face, INK, edge])]
    return top + bot
def tface(a, b):
    av = max(1e-5, a - b)
    g = min(0.0062, av * 0.38); iw = min(0.0007, av * 0.05); sb = min(0.0036, av * 0.2)
    return b + sb + iw, a - g - iw
def tblade(k, ue, us, Tt, face=GUN, spine=BRASS, sedge=GUN, edge=STEEL, ts=TS_T):
    path = lambda t: (0.0, Y0T + LT * t)
    k.blade(path, ts, lambda t: tsec(ue(t), us(t), Tt(t), face, spine, sedge, edge), cap0=face)
    return path
def Yt(t): return Y0T + LT * t

def bolt_poly(p0, d, L, W):
    """classic lightning-bolt polygon from p0 along unit dir d (length L, width W)."""
    B = [(0.30, 0.0), (0.78, 0.0), (0.56, 0.40), (0.86, 0.40), (0.22, 1.0), (0.40, 0.56), (0.10, 0.56)]
    d = Vector(d).normalized(); nn = Vector((-d.y, d.x)); p0 = Vector(p0)
    return ccw([tuple(p0 + d * (v * L) + nn * ((u - 0.5) * W)) for (u, v) in B])

def cloud_poly(cx, cy, circles, n=30):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; dx, dy = math.cos(a), math.sin(a); best = 0.0
        for (ox, oy, r) in circles:
            px, py = ox - cx, oy - cy; b = px * dx + py * dy; c = px * px + py * py - r * r; disc = b * b - c
            if disc >= 0: best = max(best, b + math.sqrt(disc))
        pts.append((cx + best * dx, cy + best * dy))
    return ccw(pts)

def crystal_poly(base, d, L, W, tip=0.30):
    """elongated hex crystal: base centre, unit dir d, length L, width W; returns (outline, lit facet half)."""
    d = Vector(d).normalized(); nn = Vector((-d.y, d.x)); b = Vector(base)
    P = lambda u, v: tuple(b + d * (u * L) + nn * (v * W))
    out = [P(0, -0.42), P(1 - tip, -0.5), P(1, 0), P(1 - tip, 0.5), P(0, 0.42)]
    fac = [P(0.05, 0.0), P(1 - tip, 0.04), P(0.995, 0.0), P(1 - tip, 0.46), P(0.05, 0.38)]
    return ccw(out), ccw(fac)

# ---------------- finish with animated groups ----------------
def finishT(k, fx, grip=GRIP_T, tip=TIP_T, trail_y=TRAIL_T):
    tag = k.tag; c = k.c; gx, gy = grip
    gnames = [""] + list(k.groups)
    for o in k.parts + k.glow + k.gems: o.data.transform(Matrix.Diagonal((1, 1, FAT, 1)))
    for o in k.parts:
        gi = gnames.index(o.get("grp", ""))
        a = o.data.attributes.new("grp", 'INT', 'FACE'); a.data.foreach_set("value", [gi] * len(o.data.polygons))
    subs = {}
    L = {g: ([o for o in k.hull if o.get("grp", "") == g], [o for o in k.glow if o.get("grp", "") == g],
             [o for o in k.gems if o.get("grp", "") == g]) for g in gnames}
    for g in gnames:
        nm = tag if g == "" else f"{tag}_Anim_{g}"
        hl, gl, gm = L[g]
        objs = []
        if hl: objs.append(make_hull(hl, f"{nm}_Outline", 0.0011, c, outline_mat()))
        if gl:
            o = join(gl, f"{nm}_Glow", c); o.data.materials.clear(); o.data.materials.append(glow_mat3(f"TS1_Glow_{k.glow_key}", k.glow_key)); objs.append(o)
        if gm:
            o = join(gm, f"{nm}_Gem", c); o.data.materials.clear(); o.data.materials.append(glow_mat3(f"TS1_Gem_{k.gem_col}", k.gem_col)); objs.append(o)
        subs[g] = objs
    body = join(k.parts, f"{tag}_Body", c)
    allo = [body] + [o for v in subs.values() for o in v]
    Tm = Matrix.Translation((-gx, -gy, 0))
    for o in allo:
        for p in o.data.polygons:
            if o is not body and not o.name.endswith("_Outline"): p.material_index = 0
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
        bm.to_mesh(o.data); bm.free(); o.data.transform(Tm)
    meta = {}
    for g in gnames:
        piv = Vector((0, 0, 0))
        if g:
            m = dict(k.groups[g]); pv = m["pivot"]; piv = Vector((pv[0] - gx, pv[1] - gy, (pv[2] if len(pv) > 2 else 0.0) * FAT))
            m["pivot"] = [round(v, 5) for v in piv]; meta[g] = m
        for o in subs[g]:
            o.data.transform(Matrix.Translation(-piv)); o.location = piv; o.parent = body
    body["anim"] = json.dumps(meta)
    def emp(n, loc, sz=0.006):
        e = bpy.data.objects.get(n)
        if e: bpy.data.objects.remove(e, do_unlink=True)
        e = bpy.data.objects.new(n, None); c.objects.link(e)
        e.empty_display_type = 'SPHERE' if "_FX_" in n else 'ARROWS'
        e.empty_display_size = sz; e.location = (loc[0] - gx, loc[1] - gy, loc[2] * FAT if len(loc) > 2 else 0); e.parent = body
        return e
    emp(f"{tag}_Grip", (gx, gy)); emp(f"{tag}_Tip", tip)
    emp(f"{tag}_TrailA", (0.007, trail_y)); emp(f"{tag}_TrailB", (-0.007, trail_y))
    for n, loc in fx.items(): emp(f"{tag}_FX_{n}", loc if len(loc) > 2 else (loc[0], loc[1], 0.0))
    for i, g in enumerate(k.fx.get("gems", [])): emp(f"{tag}_FX_Gem{i + 1}", g)
    return body

def split_anim(tag):
    """after the bake: move painted faces of each anim group out of <tag>_Body into <tag>_Anim_<G> (same UVs/texture)."""
    body = bpy.data.objects[f"{tag}_Body"]; meta = json.loads(body.get("anim", "{}")); out = []
    def keep_only(me, gi):
        bm = bmesh.new(); bm.from_mesh(me); lay = bm.faces.layers.int.get("grp")
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[lay] != gi], context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        bm.to_mesh(me); bm.free()
    for gi, (g, m) in enumerate(meta.items(), start=1):
        nm = f"{tag}_Anim_{g}"
        old = bpy.data.objects.get(nm)
        if old: bpy.data.objects.remove(old, do_unlink=True)
        me = body.data.copy(); me.name = nm; keep_only(me, gi)
        piv = Vector(m["pivot"]); me.transform(Matrix.Translation(-piv))
        ob = bpy.data.objects.new(nm, me); body.users_collection[0].objects.link(ob)
        ob.location = piv; ob.parent = body
        for kk in ("anim", "axis", "speed", "amp", "freq", "note"):
            if kk in m: ob[kk.capitalize() if kk != "anim" else "Anim"] = m[kk] if not isinstance(m[kk], (list, tuple)) else str(m[kk])
        for suf in ("_Outline", "_Glow", "_Gem"):
            ch = bpy.data.objects.get(nm + suf)
            if ch: ch.parent = ob; ch.location = (0, 0, 0)
        if not me.polygons:      # neon-only part: the Neon mesh itself becomes the animated object
            kids = [c for c in ob.children]; main = kids[0]; props = {k_: ob[k_] for k_ in ob.keys()}
            bpy.data.objects.remove(ob, do_unlink=True); bpy.data.meshes.remove(me)
            main.parent = body; main.location = piv; main.name = nm
            for k_, v_ in props.items(): main[k_] = v_
            for c in kids[1:]: c.parent = main; c.location = (0, 0, 0)
        out.append(nm)
    keep_only(body.data, 0)
    return out
