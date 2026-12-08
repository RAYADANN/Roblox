# BladeArena knife v3 — A kunai Mk3, B tactical Mk3, C karambit "Mecha-style" (new). exec() after kv3_lib.py
import bpy, bmesh, math
from mathutils import Vector, Matrix

def ease(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
FAT = 1.4

def ccw(p): return p if area(p) > 0 else p[::-1]

def mirror_sec(top):
    """top: [(u,z,mat_of_segment_to_next)] from edge(z=0) over the top face to the spine wall top.
    returns closed section (top + spine wall + mirrored bottom)."""
    topm = [m for (_, _, m) in top]
    u_last, z_last, _ = top[-1]
    out = list(top) + [(u_last, -z_last, INK)]
    rev = [(u, -z) for (u, z, _) in reversed(top[1:-1])]
    mm = list(reversed(topm[:-2]))
    out += [(u, z, m) for (u, z), m in zip(rev, mm)]
    return out

def fin(a, b, tip, hook=0.0):
    """aggressive fin: base a->b, tip; hook bends the trailing side inward (claw)."""
    a, b, tip = Vector(a), Vector(b), Vector(tip)
    m = b.lerp(tip, 0.45); d = (tip - b); nrm = Vector((-d.y, d.x)).normalized()
    m2 = m + nrm * hook
    return ccw([tuple(a), tuple(tip), tuple(m2), tuple(b)])

def finish3(k, grip, tip, trail_y, fx, trail_x=0.0):
    tag = k.tag; c = k.c
    for o in k.parts + k.glow + k.gems: o.data.transform(Matrix.Diagonal((1, 1, FAT, 1)))
    hull = make_hull(k.hull, f"{tag}_Outline", 0.0011, c, outline_mat())
    body = join(k.parts, f"{tag}_Body", c)
    glow = join(k.glow, f"{tag}_Glow", c)
    glow.data.materials.clear(); glow.data.materials.append(glow_mat3("KV3_Glow_cyan", "cyan"))
    gem = join(k.gems, f"{tag}_Gem", c)
    gem.data.materials.clear(); gem.data.materials.append(glow_mat3(f"KV3_Gem_{k.gem_col}", k.gem_col))
    for o in (glow, gem):
        for p in o.data.polygons: p.material_index = 0
    for o in (body, glow, gem, hull):
        bm = bmesh.new(); bm.from_mesh(o.data)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method='BEAUTY', ngon_method='BEAUTY')
        bm.to_mesh(o.data); bm.free()
    gx, gy = grip
    T = Matrix.Translation((-gx, -gy, 0))
    for o in (body, glow, gem, hull): o.data.transform(T)
    for o in (glow, gem, hull): o.parent = body
    def emp(n, loc, sz=0.006):
        e = bpy.data.objects.get(n)
        if e: bpy.data.objects.remove(e, do_unlink=True)
        e = bpy.data.objects.new(n, None); c.objects.link(e)
        e.empty_display_type = 'ARROWS' if not n.split('_')[2].startswith('FX') else 'SPHERE'
        e.empty_display_size = sz; e.location = (loc[0] - gx, loc[1] - gy, loc[2] * FAT if len(loc) > 2 else 0); e.parent = body
        return e
    emp(f"{tag}_Grip", (gx, gy)); emp(f"{tag}_Tip", tip)
    emp(f"{tag}_TrailA", (trail_x + 0.007, trail_y)); emp(f"{tag}_TrailB", (trail_x - 0.007, trail_y))
    for n, loc in fx.items(): emp(f"{tag}_FX_{n}", loc if len(loc) > 2 else (loc[0], loc[1], 0.0))
    for i, g in enumerate(k.fx.get("gems", [])):
        emp(f"{tag}_FX_Gem{i + 1}", g)
    return body, glow, gem, hull

# ======================= A: KUNAI Mk3 =======================
def build_A():
    k = Kit3("Knife_A", gem="magenta")
    y0, L = 0.040, 0.144
    path = lambda t: (0.0, y0 + L * t)
    def w(t):
        if t < 0.3: return 0.0125 + 0.0180 * math.sin(math.pi / 2 * t / 0.3)
        u = (t - 0.3) / 0.7; return 0.0305 * (1 - u) ** 0.92
    def T(t): return 0.0046 * (1 - t) ** 0.5 + 0.0004
    def sec(t):
        W = max(w(t), 1e-5); Th = T(t); Tg = Th * 0.5
        g = min(0.0050, W * 0.30); iw = min(0.0007, W * 0.05)
        r = min(0.0052 * (1 - t) ** 0.7, W * 0.30); lift = 0.0006 * (1 - t)
        a = w(t) - g - iw; f = 0.5 * (a + r + iw)
        ew = 0.0007 * (1 - ease((t - 0.55) / 0.2)) * (1 - ease((0.04 - t) / 0.04)) if W > 0.004 else 0.0
        zf = lambda u: Tg + (Th - Tg) * (a - u) / max(1e-6, a - r - iw)
        top = [(W, 0, STEEL), (W - g, Tg, INK), (a, Tg + 0.00005, BRASS), (f + ew / 2, zf(f + ew / 2), INK), (f - ew / 2, zf(f - ew / 2), BRASS),
               (r + iw, Th, INK), (r, Th + lift, NAVY), (-r, Th + lift, INK), (-r - iw, Th, BRASS),
               (-f + ew / 2, zf(f - ew / 2), INK), (-f - ew / 2, zf(f + ew / 2), BRASS),
               (-a, Tg + 0.00005, INK), (-(W - g), Tg, STEEL)]
        bot = [(-W, 0, STEEL)]
        mats_top = [m for (_, _, m) in top]
        mir = [(u, -z) for (u, z, _) in reversed(top[1:])]
        mm = list(reversed(mats_top[:-1]))
        bot += [(u, z, m) for (u, z), m in zip(mir, mm)]
        return top + bot
    ts = [0, .06, .14, .23, .3, .4, .52, .64, .76, .86, .93, .975, 1.0]
    k.blade(path, ts, sec, cap0=BRASS)
    # long energy line on the navy inlay, ending in a diamond "pulse node"
    for s in (1, -1):
        def gs(t, s=s):
            Th = T(t); r = min(0.0052 * (1 - t) ** 0.7, w(t) * 0.30) * 0.56; z = Th + 0.0006 * (1 - t)
            return [(r, s * (z + 0.0004), 0), (-r, s * (z + 0.0004), 0), (-r, s * (z - 0.0006), 0), (r, s * (z - 0.0006), 0)]
        k.blade(path, [0.19, .28, .38, .48, .58, .68, .76], gs, glow=True, hull=False, cap0=0)
    # brass chevrons on the inlay base
    for tc in (0.06, 0.10, 0.14):
        zc = T(tc) + 0.0006 * (1 - tc); yc = y0 + L * tc; hw = min(0.0052 * (1 - tc) ** 0.7, w(tc) * 0.30) * 0.75
        k.ribbon([(-hw, yc - 0.0024), (0, yc + 0.0013), (hw, yc - 0.0024)], 0.0011, zc - 0.0001, 0.0005, BRASS)
    # bolster: big brass block, navy panel, magenta gem + 4 rivets
    bol = [(-0.0130, 0.028), (0.0130, 0.028), (0.0190, 0.034), (0.0190, 0.043), (0.0110, 0.0525), (-0.0110, 0.0525), (-0.0190, 0.043), (-0.0190, 0.034)]
    k.slab(bol, 0.0064, 0.0009, BRASS)
    k.plate(inset(bol, 0.0028), 0.0064, 0.0006, 0.0005, NAVY)
    k.gem(0, 0.0402, 0.0058, 0.0070, h=0.0024, n=8, a0=math.pi / 8)
    k.ring(0, 0.0402, 0.0084, 0.0071, 0.0074, 0.0, n=16, ink=False, glow=True, hull=False)   # cyan halo around the gem
    for (x, y) in ((-0.0135, 0.0345), (0.0135, 0.0345), (-0.0118, 0.0450), (0.0118, 0.0450)):
        k.disc(x, y, 0.0013, 0.0070, 0.0007, 0.0004, BRASS, n=8)
    # swept wings (crossguard spurs) — brass with navy plate + brass rivet
    for s in (1, -1):
        wing = ccw([(s * 0.0165, 0.0445), (s * 0.0300, 0.0370), (s * 0.0430, 0.0160), (s * 0.0285, 0.0255), (s * 0.0165, 0.0300)])
        k.slab(wing, 0.0042, 0.0008, BRASS)
        k.plate(ccw([(s * 0.0205, 0.0400), (s * 0.0290, 0.0350), (s * 0.0350, 0.0250), (s * 0.0270, 0.0300), (s * 0.0205, 0.0325)]), 0.0042, 0.0006, 0.0004, NAVY)
        k.disc(s * 0.0225, 0.0360, 0.0012, 0.0048, 0.0006, 0.0003, BRASS, n=8)
    # collar + glow band
    k.tube(0.0135, 0.0290, 0.0148, 0.0140, BRASS, n=12, ch=0.0008)
    k.tube(0.0180, 0.0240, 0.0155, 0.0147, NAVY, n=12, ch=0.0006, hull=False)
    k.tube(0.0198, 0.0222, 0.0158, 0.0150, n=12, ink=False, glow=True, hull=False)
    # handle: navy core + tilted wraps + brass mid ring
    k.tube(-0.088, 0.014, 0.0110, 0.0100, NAVY, n=10, ink=False)
    yb = -0.0825
    for i in range(6):
        if i == 3:
            k.tube(yb, yb + 0.0090, 0.0134, 0.0124, BRASS, n=12, ch=0.0007)
            k.tube(yb + 0.0030, yb + 0.0060, 0.0138, 0.0128, n=12, ink=False, glow=True, hull=False)
            yb += 0.0090 + 0.0022; continue
        k.tube(yb, yb + 0.0120, 0.0128, 0.0118, WRAP, n=10, ch=0.0009, tilt=0.30, bulge=0.0005)
        yb += 0.0120 + 0.0022
    # pommel collar, neck, big ring with spikes, rivets, glow inner ring
    k.tube(-0.1000, -0.0855, 0.0138, 0.0130, BRASS, n=12, ch=0.0008)
    k.tube(-0.0960, -0.0925, 0.0144, 0.0136, NAVY, n=12, ch=0.0005, hull=False)
    k.slab([(-0.0060, -0.1050), (0.0060, -0.1050), (0.0074, -0.0995), (-0.0074, -0.0995)], 0.0044, 0.0006, BRASS)
    rc = -0.1240
    k.ring(0, rc, 0.0215, 0.0128, 0.0048, 0.0009, BRASS, inner=NAVY, n=18)
    k.ring(0, rc, 0.0185, 0.0158, 0.0054, 0.0004, NAVY, n=18, hull=False)
    k.ring(0, rc, 0.0132, 0.0114, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    for a in (-20, -160, -90, 20, 160):
        ar = math.radians(a); da = math.radians(13 if a != -90 else 16)
        r0 = 0.0200; r1 = 0.0330 if a == -90 else 0.0290
        tri = ccw([(r0 * math.cos(ar - da), rc + r0 * math.sin(ar - da)), (r1 * math.cos(ar), rc + r1 * math.sin(ar)), (r0 * math.cos(ar + da), rc + r0 * math.sin(ar + da))])
        k.slab(tri, 0.0034, 0.0007, BRASS)
    for a in (55, 125, 235, 305):
        r = 0.0172; x = r * math.cos(math.radians(a)); y = rc + r * math.sin(math.radians(a))
        k.disc(x, y, 0.0014, 0.0054, 0.0008, 0.0004, BRASS, n=8)
    fx = {"Aura": (0, -0.020), "EdgeA": (w(0.30), y0 + L * 0.30), "EdgeB": (0, y0 + L), "EdgeC": (-w(0.30), y0 + L * 0.30),
          "EnergyA": (0, y0 + L * 0.19, 0.0055), "EnergyB": (0, y0 + L * 0.76, 0.0030), "Spark": (0, y0 + L), "Ring": (0, rc)}
    return finish3(k, grip=(0, -0.037), tip=(0, y0 + L), trail_y=rc - 0.022, fx=fx)

# ======================= B: TACTICAL Mk3 =======================
def build_B():
    k = Kit3("Knife_B", gem="orange")
    y0, L = 0.026, 0.152
    path = lambda t: (0.0, y0 + L * t)
    def ue(t):
        if t < 0.70: return 0.0145 + 0.0018 * math.sin(math.pi * t / 0.7)
        return 0.0145 + (0.0018 - 0.0145) * ease((t - 0.70) / 0.30) ** 0.8
    def us(t):
        if t < 0.58: return -0.0122
        return -0.0122 + (0.0018 + 0.0122) * (1 - max(0.0, 1 - (t - 0.58) / 0.42) ** 1.6)
    Th = 0.0040
    def Tt(t): return Th * (1 - 0.75 * ease((t - 0.6) / 0.4)) + 0.0002
    def sec(t):
        a, b = ue(t), us(t); av = max(1e-5, a - b); T_ = Tt(t)
        g = min(0.0062, av * 0.38); iw = min(0.0007, av * 0.05); sb = min(0.0036, av * 0.2); sw = min(0.0008, av * 0.06)
        top = [(a, 0, STEEL), (a - g, T_ * 0.92, INK), (a - g - iw, T_, GUN), (b + sb + iw, T_, INK), (b + sb, T_ + 0.0003, BRASS),
               (b + sw, T_ + 0.0003, INK), (b, T_ - sw, GUN)]
        bot = [(b, -(T_ - sw), INK)]
        seq = [(b + sw, -(T_ + 0.0003)), (b + sb, -(T_ + 0.0003)), (b + sb + iw, -T_), (a - g - iw, -T_), (a - g, -T_ * 0.92)]
        smat = [BRASS, INK, GUN, INK, STEEL]
        bot += [(u, z, m) for (u, z), m in zip(seq, smat)]
        return top + bot
    ts = [0, .05, .12, .2, .3, .4, .5, .58, .65, .72, .79, .86, .92, .97, 1.0]
    k.blade(path, ts, sec, cap0=GUN)
    # sawback: 6 big brass-capped teeth
    for i in range(6):
        y = y0 + 0.008 + i * 0.0074
        k.slab([(-0.0114, y), (-0.0114, y + 0.0064), (-0.0168, y + 0.0010)], 0.0028, 0.0006, BRASS if i % 2 == 0 else GUN)
    # long glow fuller in a dark pocket + navy surround
    P = lambda t: (0.5 * (ue(t) + us(t)) + 0.0006, y0 + L * t)
    a0, a1 = P(0.07), P(0.56)
    k.plate(stadium(a0[0], a0[1], a1[0], a1[1], 0.0040, 6), Th + 0.0002, 0.0004, 0.0004, NAVY)
    k.plate(stadium(a0[0], a0[1], a1[0], a1[1], 0.0029, 6), Th + 0.0006, 0.0003, 0.0, INK, ink=False)
    k.plate(stadium(a0[0], a0[1], a1[0], a1[1], 0.0020, 6), Th + 0.0006, 0.0008, 0.0, NAVY, ink=False, glow=True)
    # brass chevrons near the tip
    for i in range(3):
        yy = y0 + L * 0.60 + i * 0.0056
        cx = 0.5 * (ue(0.62) + us(0.62)) + 0.001
        k.ribbon([(cx - 0.0046, yy), (cx, yy + 0.0036), (cx + 0.0046, yy)], 0.0012, Tt(0.64) + 0.0001, 0.0005, BRASS)
    # brass bolster plate with rivets + serial ticks
    bp = [(-0.0095, y0 - 0.001), (0.0105, y0 - 0.001), (0.0090, y0 + 0.0115), (-0.0045, y0 + 0.0135), (-0.0095, y0 + 0.0100)]
    k.plate(bp, Th, 0.0008, 0.0005, BRASS)
    for (x, y) in ((-0.0060, y0 + 0.0038), (0.0064, y0 + 0.0033)):
        k.disc(x, y, 0.0014, Th + 0.0008, 0.0006, 0.0003, NAVY, n=8)
    for i in range(3):
        k.ribbon([(-0.0026 + i * 0.0028, y0 + 0.0027), (-0.0026 + i * 0.0028, y0 + 0.0082)], 0.0008, Th + 0.0008, 0.0002, INK)
    # guard with aggressive asymmetric quillons + amber gem
    gd = [(-0.0165, 0.0275), (-0.0205, 0.0220), (-0.0300, 0.0085), (-0.0155, 0.0160), (0.0185, 0.0160), (0.0240, 0.0215), (0.0310, 0.0380), (0.0170, 0.0275)]
    k.slab(ccw(gd), 0.0060, 0.0009, BRASS)
    k.plate([(-0.0140, 0.0175), (0.0160, 0.0175), (0.0160, 0.0262), (-0.0140, 0.0262)], 0.0060, 0.0005, 0.0004, NAVY)
    k.gem(0.0010, 0.0218, 0.0040, 0.0065, h=0.0020, n=8, a0=math.pi / 8)
    for x in (-0.0110, 0.0130):
        k.disc(x, 0.0218, 0.0014, 0.0065, 0.0007, 0.0004, BRASS, n=8)
    # tang + scales (chunkier)
    S = 1.12
    tang = [(-0.0106, 0.0160), (-0.0108, -0.0080), (-0.0100, -0.0280), (-0.0112, -0.0520), (-0.0122, -0.0700), (-0.0095, -0.0800),
            (0.0095, -0.0800), (0.0124, -0.0700), (0.0116, -0.0500), (0.0102, -0.0300), (0.0112, -0.0080), (0.0110, 0.0160)]
    k.slab([(x * S, y) for x, y in tang], 0.0034, 0.0007, GUN)
    sc = [(-0.0090, 0.0140), (-0.0092, -0.0080), (-0.0085, -0.0280), (-0.0096, -0.0520), (-0.0104, -0.0690), (-0.0080, -0.0765),
          (0.0080, -0.0765), (0.0106, -0.0690), (0.0100, -0.0500), (0.0087, -0.0300), (0.0096, -0.0080), (0.0094, 0.0140)]
    sc = [(x * S, y) for x, y in sc]
    for s in (1, -1):
        k.slab(sc, 0.0026, 0.0009, NAVY, zc=s * 0.0060)
    ZS = 0.0086
    # brass frame plate around the power cell
    cell0, cell1 = (0.0002, -0.0225), (0.0002, -0.0500)
    k.plate(stadium(cell0[0], cell0[1], cell1[0], cell1[1], 0.0050, 6), ZS, 0.0008, 0.0005, BRASS)
    k.plate(stadium(cell0[0], cell0[1], cell1[0], cell1[1], 0.0034, 6), ZS + 0.0008, 0.0003, 0.0, INK, ink=False)
    k.plate(stadium(cell0[0], cell0[1], cell1[0], cell1[1], 0.0026, 6), ZS + 0.0008, 0.0008, 0.0, NAVY, ink=False, glow=True)
    for y in (-0.0310, -0.0415):
        k.ribbon([(-0.0040, y), (0.0044, y)], 0.0009, ZS + 0.0016, 0.0003, BRASS)
    for y in (-0.0040, -0.0095, -0.0150):
        k.ribbon([(-0.0066, y - 0.0018), (0.0068, y + 0.0018)], 0.0011, ZS, 0.0002, INK)
    k.ribbon([(-0.0066, -0.0605 + 0.0018), (0.0068, -0.0605 - 0.0018)], 0.0011, ZS, 0.0002, INK)
    for j, by in enumerate((0.0060, -0.0705)):
        k.disc(0, by, 0.0044, ZS, 0.0008, 0.0005, BRASS, n=12)
        k.disc(0, by, 0.0024, ZS + 0.0008, 0.0008, 0.0005, STEEL, n=8)
    # pommel: skull-crusher spike + amber gem + side lanyard ring
    pm = [(-0.0125, -0.0790), (0.0125, -0.0790), (0.0108, -0.0895), (0.0040, -0.1010), (0.0, -0.1105), (-0.0040, -0.1010), (-0.0108, -0.0895)]
    k.slab(pm, 0.0054, 0.0008, BRASS)
    k.plate([(-0.0085, -0.0815), (0.0085, -0.0815), (0.0070, -0.0915), (-0.0070, -0.0915)], 0.0054, 0.0005, 0.0004, NAVY)
    k.gem(0, -0.0865, 0.0034, 0.0059, h=0.0018, n=8, a0=math.pi / 8)
    k.ring(-0.0128, -0.0915, 0.0046, 0.0026, 0.0030, 0.0005, STEEL, n=12)
    fx = {"Aura": (0, -0.020), "EdgeA": (ue(0.05), y0 + L * 0.05), "EdgeB": (0.0018, y0 + L), "EnergyA": (a0[0], a0[1], Th + 0.0012),
          "EnergyB": (a1[0], a1[1], Th + 0.0012), "Cell": (0.0002, -0.036, ZS + 0.0012), "Spark": (0.0018, y0 + L)}
    return finish3(k, grip=(0, -0.032), tip=(0.0018, y0 + L), trail_y=-0.110, fx=fx)

# ======================= C: KARAMBIT "Mecha" (new) =======================
def build_C():
    k = Kit3("Knife_C", gem="red")
    y0 = 0.024
    def path(t): return (-0.080 * t ** 2.0, y0 + 0.124 * t - 0.020 * t ** 3)
    def frame(t):
        d = 1e-4; p0 = Vector(path(max(0, t - d))); p1 = Vector(path(min(1, t + d)))
        Tg = (p1 - p0).normalized(); return Vector(path(t)), Vector((Tg.y, -Tg.x))
    def P(t, u):
        c, n = frame(t); q = c + n * u; return (q.x, q.y)
    ue = lambda t: 0.0200 * max(0.0, 1 - t ** 2.0) + 0.0004     # edge (inner, -u)
    us = lambda t: 0.0160 * max(0.0, 1 - t ** 1.35) + 0.0004     # spine (outer, +u)
    Th = lambda t: 0.0044 * max(0.0, 1 - t) ** 0.45 + 0.0003
    def bands(t):
        a, b = ue(t), us(t); av = a + b
        g = min(0.0052, av * 0.22); iw = min(0.0007, av * 0.05); sb = min(0.0030, av * 0.13); sw = min(0.0007, av * 0.05)
        wb = min(0.0036, av * 0.14)
        return a, b, av, g, iw, sb, sw, wb
    def sec(t):
        a, b, av, g, iw, sb, sw, wb = bands(t); T_ = Th(t)
        w0 = b - sb - iw - wb
        top = [(-a, 0, STEEL), (-a + g, T_ * 0.9, INK), (-a + g + iw, T_, RED), (w0, T_, INK), (w0 + iw, T_ + 0.0002, WHITE),
               (b - sb - iw, T_ + 0.0002, INK), (b - sb, T_ + 0.0003, BRASS), (b - sw, T_ + 0.0003, INK), (b, T_ - sw, BRASS)]
        return mirror_sec(top)
    ts = [0, .05, .11, .18, .25, .32, .40, .48, .56, .64, .72, .80, .87, .93, .97, 1.0]
    k.blade(path, ts, sec, cap0=RED)
    def ured(t):
        a, b, av, g, iw, sb, sw, wb = bands(t); return 0.5 * ((-a + g + iw) + (b - sb - iw - wb))
    # energy line in an ink groove along the red body
    gt = [0.20, .28, .36, .44, .52, .60, .68, .76, .82]
    for s in (1, -1):
        def gg(t, s=s):
            u0 = ured(t); r = 0.0016 * (1 - 0.5 * t); z = Th(t)
            return [(u0 + r, s * (z + 0.00015), INK), (u0 - r, s * (z + 0.00015), INK), (u0 - r, s * (z - 0.0004), INK), (u0 + r, s * (z - 0.0004), INK)]
        k.blade(path, [0.185] + gt[1:-1] + [0.825], gg, hull=False, cap0=INK)
        def gs(t, s=s):
            u0 = ured(t); r = 0.0009 * (1 - 0.5 * t); z = Th(t)
            return [(u0 + r, s * (z + 0.0005), 0), (u0 - r, s * (z + 0.0005), 0), (u0 - r, s * (z - 0.0004), 0), (u0 + r, s * (z - 0.0004), 0)]
        k.blade(path, gt, gs, glow=True, hull=False, cap0=0)
    # brass diamond inlays on the red body near the root
    for tc in (0.10,):
        u0 = ured(tc); T0 = Th(tc) + 0.0001
        dm = ccw([P(tc - 0.035, u0), P(tc, u0 + 0.0042), P(tc + 0.05, u0), P(tc, u0 - 0.0042)])
        k.plate(dm, T0, 0.0006, 0.0004, BRASS)
    # ---- handle chassis (white), curved, with 3 claw teeth on the spine side
    def hcx(y): return -0.017 * (max(0.0, 0.030 - y) / 0.095) ** 2
    def tooth(y):
        if y > 0.036 or y < -0.012: return 0.0
        fr = ((0.036 - y) / 0.016) % 1.0
        if fr < 0.24: return 0.0092 * (fr / 0.24) ** 0.85
        return 0.0092 * (1 - (fr - 0.24) / 0.76) ** 1.25
    spine = []
    yy = 0.040
    while yy > -0.0625:
        tv = tooth(yy)
        spine.append((hcx(yy) + 0.0125 + tv, yy))
        yy -= 0.0013 if -0.013 < yy < 0.037 else 0.006
    edge = []
    for yy in [x * 0.001 for x in range(-62, 44, 6)]:
        belly = 0.0012 * math.sin(math.pi * (yy + 0.062) / 0.106)
        edge.append((hcx(yy) - 0.0118 - belly, yy))
    poly = ccw(spine + [(hcx(-0.064), -0.0650)] + edge + [(-0.0105, 0.0480), (-0.0030, 0.0525)])
    k.slab(poly, 0.0064, 0.0009, WHITE)
    ZC = 0.0064
    H = lambda u, y: (hcx(y) + u, y)
    # panel seams on the white chassis
    for (a_, b_) in (((-0.0108, -0.0122), (0.0100, -0.0112)), ((-0.0108, 0.0072), (0.0050, 0.0080)), ((-0.0108, -0.0400), (0.0060, -0.0420))):
        k.ribbon([H(*a_), H(*b_)], 0.0009, ZC, 0.0002, INK)
    # silhouette fins (slabs): blue blade-root fin, brass under-fin, red finger fin, blue rear claw
    k.slab(fin((-0.0040, 0.0500), (-0.0115, 0.0300), (-0.0330, 0.0240), hook=0.0030), 0.0046, 0.0008, BLUE)
    k.slab(fin((-0.0110, 0.0230), (-0.0120, 0.0060), (-0.0340, -0.0040), hook=0.0028), 0.0042, 0.0008, BRASS)
    k.slab(fin((hcx(-0.020) - 0.0110, -0.0180), (hcx(-0.036) - 0.0110, -0.0360), (hcx(-0.028) - 0.0270, -0.0430), hook=0.0022), 0.0040, 0.0008, RED)
    k.slab(fin(H(0.0090, -0.0360), H(0.0090, -0.0560), H(0.0250, -0.0300), hook=-0.0020), 0.0042, 0.0008, BLUE)
    # surface plates (both faces)
    k.plate(ccw([H(-0.0095, 0.0410), H(0.0010, 0.0490), H(0.0085, 0.0360), H(0.0040, 0.0270), H(-0.0095, 0.0300)]), ZC, 0.0012, 0.0006, BLUE)
    k.plate(ccw([H(-0.0060, 0.0420), H(0.0005, 0.0465), H(0.0030, 0.0400), H(-0.0060, 0.0365)]), ZC + 0.0012, 0.0006, 0.0004, RED)
    # pivot hub: big brass disc, navy ring, red gem
    hx, hy = H(-0.0015, 0.0170)
    k.disc(hx, hy, 0.0078, ZC, 0.0012, 0.0006, BRASS, n=16)
    k.disc(hx, hy, 0.0058, ZC + 0.0012, 0.0004, 0.0003, NAVY, n=14)
    k.gem(hx, hy, 0.0040, ZC + 0.0016, h=0.0024, n=8, bezel=None)
    for a in (0, 90, 180, 270):
        ar = math.radians(a + 45); k.disc(hx + 0.0068 * math.cos(ar), hy + 0.0068 * math.sin(ar), 0.0008, ZC + 0.0012, 0.0005, 0.0, STEEL, n=6, ink=False)
    # brass vent grill
    gx0 = hcx(-0.004)
    k.plate(ccw([(gx0 - 0.0075, 0.0050), (gx0 + 0.0060, 0.0050), (gx0 + 0.0060, -0.0105), (gx0 - 0.0075, -0.0105)]), ZC, 0.0010, 0.0005, BRASS)
    for i in range(4):
        y = 0.0025 - i * 0.0036
        k.ribbon([(gx0 - 0.0055, y), (gx0 + 0.0040, y)], 0.0016, ZC + 0.0010, 0.0002, INK)
    # lower blue armor plate with cyan energy cell + red accent + gem
    k.plate(ccw([H(-0.0100, -0.0150), H(0.0085, -0.0130), H(0.0095, -0.0320), H(0.0010, -0.0420), H(-0.0100, -0.0360)]), ZC, 0.0012, 0.0006, BLUE)
    c0, c1 = H(-0.0040, -0.0185), H(-0.0040, -0.0335)
    k.plate(stadium(c0[0], c0[1], c1[0], c1[1], 0.0026, 5), ZC + 0.0012, 0.0004, 0.0, INK, ink=False)
    k.plate(stadium(c0[0], c0[1], c1[0], c1[1], 0.0018, 5), ZC + 0.0012, 0.0008, 0.0, NAVY, ink=False, glow=True)
    k.plate(ccw([H(0.0025, -0.0170), H(0.0080, -0.0160), H(0.0085, -0.0270), H(0.0030, -0.0230)]), ZC + 0.0012, 0.0006, 0.0004, RED)
    gx1, gy1 = H(0.0042, -0.0315)
    k.gem(gx1, gy1, 0.0022, ZC + 0.0012, h=0.0016, n=6)
    # red end plate near the ring + bolts
    k.plate(ccw([H(-0.0100, -0.0440), H(0.0085, -0.0430), H(0.0080, -0.0560), H(-0.0090, -0.0580)]), ZC, 0.0011, 0.0006, RED)
    for (u, y) in ((-0.0060, -0.0505), (0.0045, -0.0500), (0.0050, 0.0420)):
        bx, by = H(u, y); k.disc(bx, by, 0.0019, ZC + 0.0011, 0.0008, 0.0004, BRASS, n=8)
    # finger ring: white ring, red inner face + raised red band, cyan inner glow, brass clamps, blue rear spike
    rx, ry = hcx(-0.086) - 0.0010, -0.0860
    k.ring(rx, ry, 0.0235, 0.0145, 0.0054, 0.0009, WHITE, inner=RED, n=22)
    k.ring(rx, ry, 0.0208, 0.0168, 0.0062, 0.0005, RED, n=22, hull=False)
    k.ring(rx, ry, 0.0149, 0.0130, 0.0034, 0.0, n=22, ink=False, glow=True, hull=False)
    for a in (-30, 205, 300):
        ar = math.radians(a); ca, sa = math.cos(ar), math.sin(ar)
        r0, r1, hw = 0.0188, 0.0268, 0.0040
        q = [(r0, -hw), (r1, -hw * 0.8), (r1, hw * 0.8), (r0, hw)]
        k.slab(ccw([(rx + r * ca - w_ * sa, ry + r * sa + w_ * ca) for r, w_ in q]), 0.0066, 0.0008, BRASS)
        k.disc(rx + 0.0236 * ca, ry + 0.0236 * sa, 0.0013, 0.0066, 0.0007, 0.0004, STEEL, n=8)
    ar = math.radians(240); da = math.radians(16)
    k.slab(ccw([(rx + 0.021 * math.cos(ar - da), ry + 0.021 * math.sin(ar - da)), (rx + 0.040 * math.cos(ar - 0.10), ry + 0.040 * math.sin(ar - 0.10)),
                (rx + 0.021 * math.cos(ar + da), ry + 0.021 * math.sin(ar + da))]), 0.0040, 0.0008, BLUE)
    tip = path(1.0)
    gx, gy = hcx(-0.020), -0.020
    fx = {"Aura": (gx, gy), "EdgeA": P(0.05, -ue(0.05)), "EdgeB": P(0.55, -ue(0.55)), "EdgeC": tip,
          "EnergyA": (*P(0.20, ured(0.20)), Th(0.2) + 0.0006), "EnergyB": (*P(0.82, ured(0.82)), Th(0.82) + 0.0006),
          "Cell": (c0[0], -0.026, ZC + 0.0020), "Spark": tip, "Ring": (rx, ry)}
    return finish3(k, grip=(gx, gy), tip=tip, trail_y=ry - 0.024, trail_x=rx, fx=fx)
