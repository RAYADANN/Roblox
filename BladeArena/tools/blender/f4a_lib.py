# BladeArena — v4 final A: 5 Kunai (A v3) + 3 Dragon (M v5) skins from the approved concepts v4, masterpiece level.
# Pipeline = approved masterpiece/batch pipeline (hs1_lib -> ts1 -> ks1 -> kv4 -> kv3 -> kv2): hand-painted bake 2048, inverted-hull ink
# outline, ink seams/AO in the bake, separate Neon glow + gem meshes, animated sub-parts (k.begin/end -> <tag>_Anim_<Name>).
# Anchors = Knife_I v5 (pre-shift coords): Grip (0,-0.040) -> (0,0,0), Trail y -0.118 -> TrailA/B (+-0.007,-0.078); Tip = actual point.
# Units m, +Y = tip, +X = edge = bottom in the side view (screen up = -X), Z = thickness (x FAT=1.4 in finishT). exec() in bpy.
import bpy, bmesh, math, json, os
from mathutils import Vector, Matrix
_D = r"/home/claude/F4A/tools/blender"
exec(open(_D + r"/ds1_lib.py", encoding="utf-8").read())
OUT_TEX = ROOT + r"/assets/models/v4_final_a"
OUT_IMG = ROOT + r"/docs/references/weapons/v4_final_a"
MOD = OUT_TEX
GY = 0.040            # pre-shift -> object coords offset used by ramp_tweak (object Y = pre + GY after finishT)
for _s in ("MINT", "VIOL", "PEACH"):
    if _s not in SLOTS: SLOTS.append(_s)
MINT, VIOL, PEACH = SLOTS.index("MINT"), SLOTS.index("VIOL"), SLOTS.index("PEACH")
_PAL0.setdefault("MINT", ("#035A48", "#14C89A", "#5CF5C8", "#E0FFF4")); PAL.setdefault("MINT", _PAL0["MINT"])
_PAL0.setdefault("VIOL", ("#3A0E8A", "#8A3CF0", "#BE8AFF", "#F2E6FF")); PAL.setdefault("VIOL", _PAL0["VIOL"])
_PAL0.setdefault("PEACH", ("#8A3A00", "#FF8A1E", "#FFC060", "#FFF2D8")); PAL.setdefault("PEACH", _PAL0["PEACH"])

class KitF(KitHS):
    def __init__(self, tag, skin):
        self.tag = tag; self.parts = []; self.hull = []; self.glow = []; self.gems = []; self.n = 0
        self.c = coll(f"F4A_{tag}"); self.mats = skin_mats(skin); self.skin = skin
        self.gem_col = SKINS[skin]["gem"]; self.glow_key = SKINS[skin]["glow"]; self.fx = {}
        self.grp = ""; self.groups = {}

def ramp_tweak(skin, slot, y0, y1, stops, scr=None, axis="Y", gy=GY):
    """multiply a painted slot by a colour ramp along object axis (pre-shift y0 -> y1); scr=(hex, amt, f_from) screens towards y1."""
    m = bpy.data.materials[f"KS1_{skin}_{slot}"]; nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n for n in N if n.type == 'EMISSION'][0]; src = em.inputs['Color'].links[0].from_socket
    tc = [n for n in N if n.type == 'TEX_COORD'][0]
    sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    off = gy if axis == "Y" else 0.0
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = y0 + off; mr.inputs['From Max'].default_value = y1 + off
    L(sp.outputs[axis], mr.inputs['Value'])
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = stops[0][0]; cr.elements[0].color = (*srgb(stops[0][1]), 1)
    cr.elements[1].position = stops[-1][0]; cr.elements[1].color = (*srgb(stops[-1][1]), 1)
    for p_, c_ in stops[1:-1]:
        e = cr.elements.new(p_); e.color = (*srgb(c_), 1)
    L(mr.outputs['Result'], rp.inputs['Fac'])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7]); out = mul.outputs[2]
    if scr:
        col, amt, ff = scr
        tm = N.new('ShaderNodeMapRange'); tm.inputs['From Min'].default_value = ff; tm.inputs['From Max'].default_value = 1.0
        tm.inputs['To Max'].default_value = amt; L(mr.outputs['Result'], tm.inputs['Value'])
        s_ = N.new('ShaderNodeMix'); s_.data_type = 'RGBA'; s_.blend_type = 'SCREEN'
        L(tm.outputs['Result'], s_.inputs[0]); L(out, s_.inputs[6]); s_.inputs[7].default_value = (*srgb(col), 1); out = s_.outputs[2]
    L(out, em.inputs['Color'])

def hfx(tip, extra=None):
    fx = {"Aura": (0, 0.020), "EdgeA": (0.014, Yi(0.10)), "EdgeB": tip, "EdgeC": (-0.012, Yi(0.10)),
          "EnergyA": (0, Yi(0.20), 0.006), "EnergyB": (0, Yi(0.70), 0.003), "Spark": tip}
    if extra: fx.update(extra)
    return fx
def finishHV(k, fx, tip):
    TIPS[k.tag] = tip
    return finishT(k, fx, grip=GRIP_I, tip=tip, trail_y=TRAIL_I)
TIPS = {}

def rnd(i, s=0.0): return (math.sin(i * 12.9898 + s * 78.233) * 43758.5453) % 1.0
def rect(x0, y0, x1, y1): return ccw([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
def U(cx, cy, u, v): return (cx - v, cy + u)          # upright picture coords in the side view (u = right/+Y, v = up/-X)
def Upoly(cx, cy, pts): return ccw([U(cx, cy, u, v) for (u, v) in pts])
def rot2(p, c, a):
    x, y = p[0] - c[0], p[1] - c[1]; ca, sa = math.cos(a), math.sin(a); return (c[0] + x * ca - y * sa, c[1] + x * sa + y * ca)
def smooth_closed(pts, it=2):
    """Chaikin corner cutting for a closed polyline (round, no spikes)."""
    for _ in range(it):
        out = []; n = len(pts)
        for i in range(n):
            p, q = Vector(pts[i]), Vector(pts[(i + 1) % n]); out += [tuple(p.lerp(q, 0.25)), tuple(p.lerp(q, 0.75))]
        pts = out
    return ccw(pts)
def smooth_open(pts, it=2):
    for _ in range(it):
        out = [pts[0]]
        for i in range(len(pts) - 1):
            p, q = Vector(pts[i]), Vector(pts[i + 1]); out += [tuple(p.lerp(q, 0.25)), tuple(p.lerp(q, 0.75))]
        out.append(pts[-1]); pts = out
    return pts
def dome(k, cx, cy, r, z0, h, mat, n=16, rings=4, glow=False, gem=False, hull=False, sx=1.0, both=True, sides=None):
    """spherical cap lying on the plane z=z0 (and mirrored), radius r, height h (cap normal = Z). sides=(-1,) -> only the back cap at -z0."""
    out = []
    for s in (sides or ((1, -1) if both else (1,))):
        verts = []; faces = []
        for j in range(rings + 1):
            f = j / rings; rr = r * math.cos(0.5 * math.pi * f); zz = z0 + h * math.sin(0.5 * math.pi * f)
            if j == rings: verts.append((cx, cy, s * (z0 + h))); break
            verts += [(cx + rr * sx * math.cos(2 * math.pi * i / n), cy + rr * math.sin(2 * math.pi * i / n), s * zz) for i in range(n)]
        for j in range(rings - 1):
            for i in range(n):
                a = j * n + i; b = j * n + (i + 1) % n; faces.append((a, b, b + n, a + n))
        top = rings * n
        for i in range(n): faces.append(((rings - 1) * n + i, (rings - 1) * n + (i + 1) % n, top))
        faces.append(tuple(reversed(range(n))))
        if s < 0: faces = [tuple(reversed(f)) for f in faces]
        ob = k._mk(verts, faces, [mat] * len(faces), hull, glow or gem)
        if gem: k.glow.remove(ob); k.gems.append(ob)
        out.append(ob)
    return out
def ball(k, cx, cy, r, mat=WHITE, n=14, rings=7, rzk=0.72, glow=False, gem=False, hull=True):
    """sphere centred at (cx, cy) built along Y (lathe)."""
    return sphere(k, cy, r, n=n, rings=rings, cx=cx, glow=glow, gem=gem, mat=mat, rzk=rzk)
def tubeXY(k, pts, r, mat, n=8, rzk=0.8, hull=True, glow=False, caps=True, taper=None):
    """round tube along a polyline in the XY plane (radius r or per-point list), ring in (N, Z)."""
    rings = []; m = len(pts)
    rs = r if isinstance(r, (list, tuple)) else [r] * m
    for i, p in enumerate(pts):
        a = Vector(pts[max(0, i - 1)][:2]); b = Vector(pts[min(m - 1, i + 1)][:2]); d = (b - a).normalized(); nn = Vector((-d.y, d.x))
        z0 = p[2] if len(p) > 2 else 0.0
        rings.append([(p[0] + nn.x * rs[i] * math.cos(2 * math.pi * q / n), p[1] + nn.y * rs[i] * math.cos(2 * math.pi * q / n),
                       z0 + rzk * rs[i] * math.sin(2 * math.pi * q / n)) for q in range(n)])
    return k.loft(rings, mat, cap0=mat if caps else None, cap1=mat if caps else None, hull=hull, glow=glow)

# ---- per-base finish (anchors as the bases): Kunai A v3 grip (0,-0.037) trail -0.146 ; Dragon M v5 grip (0,-0.030) trail -0.140
GYA, GYM = 0.037, 0.030
def finishA(k, fx, tip):
    TIPS[k.tag] = tip; fx = dict(fx); fx["EdgeB"] = tip; fx["Spark"] = tip
    return finishT(k, fx, grip=GRIP_A, tip=tip, trail_y=TRAIL_A)
def finishM(k, fx, tip):
    TIPS[k.tag] = tip; fx = dict(fx); fx["EdgeB"] = tip; fx["Spark"] = tip
    return finishT(k, fx, grip=GRIP_M, tip=tip, trail_y=TRAIL_M)
def bfx(tip, gc, ea, eb, ew=0.014, ey=0.09, extra=None):
    fx = {"Aura": (0, gc), "EdgeA": (ew, ey), "EdgeB": tip, "EdgeC": (-ew, ey), "EnergyA": ea, "EnergyB": eb, "Spark": tip}
    if extra: fx.update(extra)
    return fx
def bow_loop(cx, cy, ang, L, W, n=10):
    d = Vector((math.cos(ang), math.sin(ang))); nn = Vector((-d.y, d.x)); c = Vector((cx, cy)); pts = []
    for i in range(n + 1):
        f = i / n; a = math.pi * f
        pts.append(c + d * (L * math.sin(a) ** 0.8 * (0.55 + 0.45 * math.sin(a))) + nn * (W * 0.5 * math.sin(2 * a) * 0.9))
    return ccw([tuple(p) for p in pts[:-1]])
def face_z(W, T, u):
    g = min(min(0.0050, W * 0.30), W * 0.32); iw = min(0.0007, W * 0.05); r = min(min(0.0050, W * 0.26), W * 0.30)
    a = W - g - iw; Tg = T * 0.5; u = abs(u)
    if u <= r: return T + 0.0005
    return Tg + (T - Tg) * max(0.0, a - u) / max(1e-6, a - r - iw)
def zball(k, x, y, z, r, mat=WHITE, glow=False, gem=False, n=8, rings=4):
    ob = sphere(k, y, r, n=n, rings=rings, cx=x, glow=glow, gem=gem, mat=mat)
    ob.data.transform(Matrix.Translation((0, 0, z))); return ob

# ---- multi-colour Neon: glow parts made inside k.gc('<GLOW_COL key>') ... k.gc('') go to <nm>_Glow_<key>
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
            _grp = {}
            for o in gl: _grp.setdefault(o.get("gk", ""), []).append(o)
            for kk in sorted(_grp):
                gg = _grp[kk]; key = kk or k.glow_key
                o = join(gg, f"{nm}_Glow" + (f"_{kk}" if kk else ""), c); o.data.materials.clear(); o.data.materials.append(glow_mat3(f"TS1_Glow_{key}", key)); objs.append(o)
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
        for ch in [o for o in bpy.data.objects if o.name.startswith(nm + "_Outline") or o.name.startswith(nm + "_Glow") or o.name.startswith(nm + "_Gem")]:
            ch.parent = ob; ch.location = (0, 0, 0)
        if not me.polygons:      # neon-only part: the Neon mesh itself becomes the animated object
            kids = [c for c in ob.children]; main = kids[0]; props = {k_: ob[k_] for k_ in ob.keys()}
            bpy.data.objects.remove(ob, do_unlink=True); bpy.data.meshes.remove(me)
            main.parent = body; main.location = piv; main.name = nm
            for k_, v_ in props.items(): main[k_] = v_
            for c in kids[1:]: c.parent = main; c.location = (0, 0, 0)
        out.append(nm)
    keep_only(body.data, 0)
    return out

def _kf_mk(self, verts, faces, fmats, hull, glow, smooth_angle=40):
    ob = KitT._mk(self, verts, faces, fmats, hull, glow, smooth_angle)
    if glow: ob["gk"] = getattr(self, "gk", "")
    return ob
KitF._mk = _kf_mk
def _kf_gc(self, key=""): self.gk = key
KitF.gc = _kf_gc

# ---------------- v4 final A helpers ----------------
from shapely.geometry import Point as _Pt, Polygon as _Pg, LineString as _Ls, MultiPolygon as _MPg
from shapely.ops import unary_union as _uu
def S_circle(x, y, r): return _Pt(x, y).buffer(r, 24)
def S_caps(a, b, r): return _Ls([a, b]).buffer(r, 12)
def S_line(pts, r): return _Ls(pts).buffer(r, 12)
def S_poly(pts): return _Pg(pts)
def S_union(gs): return _uu(gs)
def resample(pts, n):
    P = [Vector(p) for p in pts] + [Vector(pts[0])]
    L = [0.0]
    for i in range(1, len(P)): L.append(L[-1] + (P[i] - P[i - 1]).length)
    out = []; j = 0
    for i in range(n):
        s = L[-1] * i / n
        while L[j + 1] < s: j += 1
        f = (s - L[j]) / max(1e-12, L[j + 1] - L[j]); q = P[j].lerp(P[j + 1], f); out.append((q.x, q.y))
    return out
def S_out(g, n, smooth=0.0):
    if smooth: g = g.buffer(smooth, 16).buffer(-smooth, 16)
    if isinstance(g, _MPg): g = max(g.geoms, key=lambda q: q.area)
    return ccw(resample(list(g.exterior.coords)[:-1], n))
def Umap(cx, cy, pts): return [U(cx, cy, u, v) for (u, v) in pts]
def UG(cx, cy, g):
    """shapely geometry drawn in upright (u, v) picture coords -> model XY geometry."""
    from shapely.affinity import affine_transform
    return affine_transform(g, [0, -1, 1, 0, cx, cy])      # x = cx - v ; y = cy + u
def sector(cx, cy, ro, ri, a0, a1, n=10):
    o = [(cx + ro * math.cos(a0 + (a1 - a0) * i / n), cy + ro * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    i_ = [(cx + ri * math.cos(a0 + (a1 - a0) * i / n), cy + ri * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    return ccw(o + i_[::-1])
def torus(k, cx, cy, R, r, mat, nu=20, nv=8, rz=0.8, hull=True, glow=False, phis=None, rfun=None, close=True):
    """torus in the XY plane around (cx,cy). phis: list of section angles (default full circle); rfun(theta) scales minor r."""
    rings = []
    phis = phis or [2 * math.pi * j / nv for j in range(nv)]
    for i in range(nu):
        th = 2 * math.pi * i / nu; rr = r * (rfun(th) if rfun else 1.0)
        ph_ = phis(th) if callable(phis) else phis
        rings.append([(cx + (R + rr * math.cos(p)) * math.cos(th), cy + (R + rr * math.cos(p)) * math.sin(th), rz * rr * math.sin(p)) for p in ph_])
    return k.loft(rings, mat, closed=close, hull=hull, glow=glow)
def capsule(k, a, b, r, mat=WHITE, n=4, glow=False, hull=False):
    """small 3D stick from a=(x,y,z) to b=(x,y,z)."""
    A, B = Vector(a), Vector(b); d = (B - A).normalized()
    t1 = d.orthogonal().normalized(); t2 = d.cross(t1)
    rg = lambda P: [tuple(P + (t1 * math.cos(2 * math.pi * q / n) + t2 * math.sin(2 * math.pi * q / n)) * r) for q in range(n)]
    rings = [rg(A - d * r * 0.5), rg(A + d * r * 0.3), rg(B - d * r * 0.3), rg(B + d * r * 0.5)]
    rings[0] = [tuple(A - d * r * 0.8)] * 0 or [tuple(Vector(p).lerp(A - d * r, 0.6)) for p in rings[0]]
    rings[3] = [tuple(Vector(p).lerp(B + d * r, 0.6)) for p in rings[3]]
    return k.loft(rings, mat, cap0=mat, cap1=mat, hull=hull, glow=glow)
def bulb(k, x, y, z, ang, key, L=0.0072, r=0.0030, sock=None, n=8):
    """Christmas light bulb (Neon, colour key) pointing along angle ang (model XY, radians) with a painted socket. z = pre-FAT."""
    prof = [(0.0, r * 0.55), (L * 0.25, r * 0.95), (L * 0.55, r), (L * 0.85, r * 0.72), (L, 0.0)]
    k.gc(key); ob = k.lathe(prof, [0] * 4, n=n, glow=True, hull=False); k.gc("")
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(ang - math.pi / 2, 4, 'Z')
    ob.data.transform(M)
    if sock is not None:
        s = k.lathe([(-0.0026, r * 0.62), (-0.0024, r * 0.70), (0.0004, r * 0.66), (0.0006, r * 0.5)], [INK, sock, INK], n=6, hull=False)
        s.data.transform(M)
    return ob
def kun_blade(k, tip, face, edge, inlay, y0=0.024, wmax=0.0300, tp=0.32, w0=0.0118, pw=0.92, Th=0.0046, ts=None):
    """kunai leaf blade (base A v3 proportions) from y0 to tip (tip x bends the path)."""
    yb = 0.040
    path = lambda t: (tip[0] * t * t, y0 + (tip[1] - y0) * t)
    def W(t):
        y = y0 + (tip[1] - y0) * t; tt = max(0.0, (y - yb) / (tip[1] - yb))
        return wA(tt, wmax, tp, w0, pw) + 0.0002
    T = lambda t: Th * (1 - t) ** 0.5 + 0.0004
    ts = ts or [0, .06, .12, .2, .28, .36, .45, .55, .65, .75, .84, .91, .96, .99, 1]
    cblade(k, path, ts, W, W, T, edge=edge, face=face, inlay=inlay)
    return path, W, T
def dag_blade(k, tip, face, edge, inlay, y0=0.036, w0=0.0128, wmid=0.0118, Th=0.0044, ts=None, pw=1.0):
    """Dragon M v5 style straight double-edge dagger blade from y0 to tip."""
    path = lambda t: (tip[0] * t * t, y0 + (tip[1] - y0) * t)
    def W(t):
        if t < 0.62: return w0 + (wmid - w0) * t / 0.62
        u = (t - 0.62) / 0.38; return wmid * (1 - u ** 1.6) ** 0.85 + 0.0002
    T = lambda t: Th * (1 - t) ** 0.45 + 0.0004
    ts = ts or [0, .08, .18, .3, .42, .54, .62, .70, .78, .85, .91, .955, .985, 1]
    cblade(k, path, ts, W, W, T, edge=edge, face=face, inlay=inlay)
    return path, W, T
PROF = {}
def prof_parts(k):
    import collections
    out = []
    for o in k.parts + k.glow + k.gems:
        bm_ = bmesh.new(); bm_.from_mesh(o.data); t = sum(len(f.verts) - 2 for f in bm_.faces); bm_.free()
        out.append((t, o.name, "H" if o in k.hull else ""))
    PROF[k.tag] = sorted(out, reverse=True)
_finishT0 = finishT
def finishT(k, fx, **kw):
    prof_parts(k); return _finishT0(k, fx, **kw)
def face_decal(k, path, ts, W, T, lo, hi, n=4, lift=0.00035, sink=0.0006, mat=BLUE, glow=False, gem=False, both=True, hull=False):
    """conformal strip lying ON a cblade face between across-offsets lo(t)..hi(t) (follows the face slope)."""
    out = []
    for s in ((1, -1) if both else (1,)):
        def sec(t, s=s):
            a, b = lo(t), hi(t)
            if b - a < 0.0001: m_ = 0.5 * (a + b); a, b = m_ - 0.00005, m_ + 0.00005
            us = [a + (b - a) * i / (n - 1) for i in range(n)]
            top = [(u, s * (face_z(W(t), T(t), u) + lift), mat) for u in us]
            bot = [(u, s * (face_z(W(t), T(t), u) - sink), mat) for u in reversed(us)]
            return top + bot if s > 0 else list(reversed(top + bot))
        ob = k.blade(path, ts, sec, hull=hull, glow=(glow or gem), cap0=mat)
        if gem: k.glow.remove(ob); k.gems.append(ob)
        out.append(ob)
    return out
def blade_seg(k, path, ts, sec, skew0=0.0, skew1=0.0, hull=True, glow=False, capmat=None):
    """like Kit.blade but capped at BOTH ends; skew0/skew1 slant the end cuts (y += skew * u) -> broken-shard look."""
    rings = []; mats = None
    for i, t in enumerate(ts):
        d = 1e-4
        p0 = Vector(path(max(0, t - d))); p1 = Vector(path(min(1, t + d)))
        Tn = (p1 - p0).normalized(); Nn = Vector((Tn.y, -Tn.x)); c = Vector(path(t)); s = sec(t)
        sk = skew0 if i == 0 else (skew1 if i == len(ts) - 1 else 0.0)
        rings.append([(c.x + u * Nn.x + Tn.x * sk * u, c.y + u * Nn.y + Tn.y * sk * u, z) for (u, z, m) in s])
        if mats is None: mats = [m for (u, z, m) in s]
    cm = capmat if capmat is not None else mats[2]
    return k.loft(rings, lambda i: mats[i], cap0=cm, cap1=cm, hull=hull, glow=glow)
