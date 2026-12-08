# BladeArena knife v2 — three variants (A kunai, B tactical, C karambit). exec() after kv2_lib.py
import bpy, math
from mathutils import Vector, Matrix

def ease(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)

FAT = 1.3   # RA-style chunky proportions: every part is thickened in Z (blade-face normal) before the outline is built

def finish(k, grip_y, tip, pommel_y, hull_t=0.0011):
    tag = k.tag; c = k.c
    for o in k.parts + k.glow: o.data.transform(Matrix.Diagonal((1, 1, FAT, 1)))
    hull = make_hull(k.hull, f"{tag}_Outline", hull_t, c, outline_mat())
    body = join(k.parts, f"{tag}_Body", c)
    glow = join(k.glow, f"{tag}_Glow", c)
    glow.data.materials.clear(); glow.data.materials.append(glow_mat())
    for p in glow.data.polygons: p.material_index = 0
    T = Matrix.Translation((0, -grip_y, 0))
    for o in (body, glow, hull): o.data.transform(T)
    glow.parent = body; hull.parent = body
    def emp(n, loc):
        e = bpy.data.objects.get(n)
        if e: bpy.data.objects.remove(e, do_unlink=True)
        e = bpy.data.objects.new(n, None); c.objects.link(e)
        e.empty_display_type = 'ARROWS'; e.empty_display_size = 0.01; e.location = loc; e.parent = body
        return e
    emp(f"{tag}_Grip", (0, 0, 0)); emp(f"{tag}_Tip", (tip[0], tip[1] - grip_y, 0))
    emp(f"{tag}_TrailA", (0.007, pommel_y - grip_y, 0)); emp(f"{tag}_TrailB", (-0.007, pommel_y - grip_y, 0))
    return body, glow, hull

# ======================= A: KUNAI Mk2 =======================
def build_A():
    k = Kit("Knife_A")
    y0, L = 0.036, 0.134
    path = lambda t: (0.0, y0 + L * t)
    def w(t):
        if t < 0.3: return 0.0115 + 0.0145 * math.sin(math.pi / 2 * t / 0.3)
        u = (t - 0.3) / 0.7; return 0.026 * (1 - u) ** 0.92
    def T(t): return 0.0040 * (1 - t) ** 0.5 + 0.0004
    def sec(t):
        W = max(w(t), 1e-5); Th = T(t); Tg = Th * 0.5
        g = min(0.0046, W * 0.32); iw = min(0.0007, W * 0.05)
        r = min(0.0046 * (1 - t) ** 0.7, W * 0.30); lift = 0.0005 * (1 - t)
        a = w(t) - g - iw; f = 0.5 * (a + r + iw)          # engraved line position on brass flat
        ew = 0.0006 * (1 - ease((t - 0.45) / 0.2)) * (1 - ease((0.04 - t) / 0.04)) if W > 0.004 else 0.0
        zf = lambda u: Tg + (Th - Tg) * (a - u) / max(1e-6, a - r - iw)
        top = [(W, 0, STEEL), (W - g, Tg, INK), (a, Tg + 0.00005, BRASS), (f + ew / 2, zf(f + ew / 2), INK), (f - ew / 2, zf(f - ew / 2), BRASS),
               (r + iw, Th, INK), (r, Th + lift, NAVY), (-r, Th + lift, INK), (-r - iw, Th, BRASS),
               (-f + ew / 2, zf(f - ew / 2), INK), (-f - ew / 2, zf(f + ew / 2), BRASS),
               (-a, Tg + 0.00005, INK), (-(W - g), Tg, STEEL)]
        bot = [(-W, 0, STEEL)]
        mats_top = [m for (_, _, m) in top]
        # mirror: walk back along the bottom; segment material = material of the mirrored top segment
        mir = [(u, -z) for (u, z, _) in reversed(top[1:])]
        mm = list(reversed(mats_top[:-1]))
        bot += [(u, z, m) for (u, z), m in zip(mir, mm)]
        return top + bot
    ts = [0, .06, .14, .23, .3, .4, .52, .64, .76, .88, .96, 1.0]
    k.blade(path, ts, sec, cap0=BRASS)
    # glow line on the navy inlay (both faces)
    for s in (1, -1):
        def gs(t, s=s):
            Th = T(t); r = min(0.0046 * (1 - t) ** 0.7, w(t) * 0.30) * 0.42; z = Th + 0.0005 * (1 - t)
            return [(r, s * (z + 0.00035), 0), (-r, s * (z + 0.00035), 0), (-r, s * (z - 0.0006), 0), (r, s * (z - 0.0006), 0)]
        k.blade(path, [0.20, .28, .36, .45, .55, .63], gs, glow=True, hull=False, cap0=0)
    # brass chevrons engraved on the navy inlay (both faces)
    for tc in (0.075, 0.125, 0.165):
        zc = T(tc) + 0.0005 * (1 - tc); yc = y0 + L * tc; hw = min(0.0046 * (1 - tc) ** 0.7, w(tc) * 0.30) * 0.7
        k.ribbon([(-hw, yc - 0.0022), (0, yc + 0.0012), (hw, yc - 0.0022)], 0.0010, zc - 0.0001, 0.0004, BRASS)
    # bolster block with navy panel, brass bezel and glow gem
    bol = [(-0.0118, 0.026), (0.0118, 0.026), (0.0168, 0.031), (0.0168, 0.0385), (0.0095, 0.0465), (-0.0095, 0.0465), (-0.0168, 0.0385), (-0.0168, 0.031)]
    k.slab(bol, 0.0058, 0.0009, BRASS)
    k.plate(inset(bol, 0.0026), 0.0058, 0.0006, 0.0005, NAVY)
    k.disc(0, 0.0362, 0.0058, 0.0063, 0.0008, 0.0005, BRASS, n=14)
    k.disc(0, 0.0362, 0.0040, 0.0070, 0.0003, 0.0, INK, n=12, ink=False)
    k.disc(0, 0.0362, 0.0034, 0.0072, 0.0007, 0.0, n=12, ink=False, glow=True)
    for x in (-0.0118, 0.0118):
        k.disc(x, 0.0335, 0.0013, 0.0058, 0.0007, 0.0004, BRASS, n=8)
    # collar + glow band
    k.tube(0.0125, 0.0272, 0.0136, 0.0128, BRASS, n=12, ch=0.0008)
    k.tube(0.0170, 0.0225, 0.0143, 0.0135, NAVY, n=12, ch=0.0006, hull=False)
    k.tube(0.0188, 0.0207, 0.0146, 0.0138, n=12, ink=False, glow=True, hull=False)
    # handle: navy core + tilted tan wrap bands + brass mid ring
    k.tube(-0.084, 0.013, 0.0104, 0.0094, NAVY, n=10, ink=False)
    yb = -0.0785
    for i in range(6):
        if i == 3:
            k.tube(yb, yb + 0.0085, 0.0124, 0.0115, BRASS, n=12, ch=0.0007)
            yb += 0.0085 + 0.0022; continue
        k.tube(yb, yb + 0.0118, 0.0120, 0.0110, WRAP, n=10, ch=0.0009, tilt=0.30, bulge=0.0005)
        yb += 0.0118 + 0.0022
    # pommel collar, neck, ring with rivets and glow inner ring
    k.tube(-0.0955, -0.0815, 0.0128, 0.0120, BRASS, n=12, ch=0.0008)
    k.tube(-0.0915, -0.0880, 0.0134, 0.0126, NAVY, n=12, ch=0.0005, hull=False)
    k.slab([(-0.0055, -0.1000), (0.0055, -0.1000), (0.0068, -0.0950), (-0.0068, -0.0950)], 0.0040, 0.0006, BRASS)
    k.ring(0, -0.1150, 0.0178, 0.0106, 0.0044, 0.0009, BRASS, inner=NAVY, n=18)
    k.ring(0, -0.1150, 0.0110, 0.0094, 0.0026, 0.0, n=18, ink=False, glow=True, hull=False)
    for a in (45, 135, 225, 315):
        r = 0.0142; x = r * math.cos(math.radians(a)); y = -0.1150 + r * math.sin(math.radians(a))
        k.disc(x, y, 0.0015, 0.0044, 0.0008, 0.0004, NAVY if a in (45, 225) else BRASS, n=8)
    return finish(k, grip_y=(-0.084 + 0.013) / 2, tip=(0, y0 + L), pommel_y=-0.133)

# ======================= B: TACTICAL =======================
def build_B():
    k = Kit("Knife_B")
    y0, L = 0.022, 0.146
    path = lambda t: (0.0, y0 + L * t)
    def ue(t):
        if t < 0.70: return 0.0128 + 0.0016 * math.sin(math.pi * t / 0.7)
        return 0.0128 + (0.0018 - 0.0128) * ease((t - 0.70) / 0.30) ** 0.8
    def us(t):
        if t < 0.58: return -0.0108
        return -0.0108 + (0.0018 + 0.0108) * (1 - max(0.0, 1 - (t - 0.58) / 0.42) ** 1.6)
    Th = 0.0036
    def sec(t):
        a, b = ue(t), us(t); av = max(1e-5, a - b)
        T_ = Th * (1 - 0.75 * ease((t - 0.6) / 0.4)) + 0.0002
        g = min(0.0058, av * 0.38); iw = min(0.0007, av * 0.05); sb = min(0.0032, av * 0.2); sw = min(0.0008, av * 0.06)
        top = [(a, 0, STEEL), (a - g, T_ * 0.92, INK), (a - g - iw, T_, GUN), (b + sb + iw, T_, INK), (b + sb, T_ + 0.0003, BRASS),
               (b + sw, T_ + 0.0003, INK), (b, T_ - sw, GUN)]
        mats_top = [m for (_, _, m) in top]
        # spine wall then bottom mirrored
        bot = [(b, -(T_ - sw), INK)]
        mir = [(u, -z) for (u, z, _) in reversed(top[1:-1])]
        mm = list(reversed(mats_top[1:-1]))
        # bottom segment materials: walking from spine back to edge
        seq = [(b + sw, -(T_ + 0.0003)), (b + sb, -(T_ + 0.0003)), (b + sb + iw, -T_), (a - g - iw, -T_), (a - g, -T_ * 0.92)]
        smat = [BRASS, INK, GUN, INK, STEEL]
        bot += [(u, z, m) for (u, z), m in zip(seq, smat)]
        return top + bot
    ts = [0, .05, .12, .2, .3, .4, .5, .58, .65, .72, .79, .86, .92, .97, 1.0]
    k.blade(path, ts, sec, cap0=GUN)
    # spine jimping teeth
    for i in range(4):
        y = y0 + 0.010 + i * 0.0068
        k.slab([(-0.0100, y), (-0.0100, y + 0.0058), (-0.0134, y + 0.0029)], 0.0026, 0.0006, GUN)
    # glow fuller slot
    P = lambda t: (0.5 * (ue(t) + us(t)) + 0.0005, y0 + L * t)
    a0, a1 = P(0.10), P(0.50)
    k.plate(stadium(a0[0], a0[1], a1[0], a1[1], 0.0030, 5), Th + 0.0002, 0.0003, 0.0, INK, ink=False)
    k.plate(stadium(a0[0], a0[1], a1[0], a1[1], 0.0019, 5), Th + 0.0002, 0.0007, 0.0, NAVY, ink=False, glow=True)
    # brass chevrons engraving near the tip
    for i in range(3):
        yy = y0 + L * 0.56 + i * 0.0052
        cx = 0.5 * (ue(0.6) + us(0.6)) + 0.001
        k.ribbon([(cx - 0.0042, yy), (cx, yy + 0.0034), (cx + 0.0042, yy)], 0.0011, Th * (1 - 0.75 * ease((0.6 - 0.6) / 0.4)) + 0.0001, 0.0005, BRASS)
    # brass bolster plate on the blade base with rivets and ink serial ticks
    bp = [(-0.0085, y0 - 0.001), (0.0095, y0 - 0.001), (0.0080, y0 + 0.0105), (-0.0040, y0 + 0.0125), (-0.0085, y0 + 0.0090)]
    k.plate(bp, Th, 0.0007, 0.0005, BRASS)
    for (x, y) in ((-0.0055, y0 + 0.0035), (0.0058, y0 + 0.0030)):
        k.disc(x, y, 0.0013, Th + 0.0007, 0.0006, 0.0003, NAVY, n=8)
    for i in range(3):
        k.ribbon([(-0.0025 + i * 0.0026, y0 + 0.0025), (-0.0025 + i * 0.0026, y0 + 0.0075)], 0.0007, Th + 0.0007, 0.0002, INK)
    # guard
    gd = [(-0.0150, 0.0150), (0.0170, 0.0150), (0.0212, 0.0190), (0.0178, 0.0240), (-0.0140, 0.0240), (-0.0172, 0.0195)]
    k.slab(gd, 0.0056, 0.0009, BRASS)
    k.plate(inset(gd, 0.0028), 0.0056, 0.0005, 0.0004, NAVY)
    for x in (-0.0105, 0.0125):
        k.disc(x, 0.0195, 0.0014, 0.0061, 0.0007, 0.0004, BRASS, n=8)
    # tang + scales
    tang = [(-0.0106, 0.0160), (-0.0108, -0.0080), (-0.0100, -0.0280), (-0.0112, -0.0520), (-0.0122, -0.0700), (-0.0095, -0.0800),
            (0.0095, -0.0800), (0.0124, -0.0700), (0.0116, -0.0500), (0.0102, -0.0300), (0.0112, -0.0080), (0.0110, 0.0160)]
    k.slab(tang, 0.0032, 0.0007, GUN)
    sc = [(-0.0090, 0.0140), (-0.0092, -0.0080), (-0.0085, -0.0280), (-0.0096, -0.0520), (-0.0104, -0.0690), (-0.0080, -0.0765),
          (0.0080, -0.0765), (0.0106, -0.0690), (0.0100, -0.0500), (0.0087, -0.0300), (0.0096, -0.0080), (0.0094, 0.0140)]
    for s in (1, -1):
        k.slab(sc, 0.0025, 0.0009, NAVY, zc=s * 0.0055)
    # scale grooves
    for i in range(4):
        y = -0.0135 - i * 0.0055
        k.ribbon([(-0.0060, y - 0.0018), (0.0062, y + 0.0018)], 0.0010, 0.0080, 0.0002, INK)
    for i in range(3):
        y = -0.0565 - i * 0.0050
        k.ribbon([(-0.0060, y + 0.0018), (0.0062, y - 0.0018)], 0.0010, 0.0080, 0.0002, INK)
    # bolts
    for j, by in enumerate((0.0050, -0.0355, -0.0700)):
        k.disc(0, by, 0.0041, 0.0080, 0.0007, 0.0005, BRASS, n=12)
        if j == 1:
            k.disc(0, by, 0.0025, 0.0087, 0.0003, 0.0, INK, n=10, ink=False)
            k.disc(0, by, 0.0020, 0.0089, 0.0007, 0.0, n=10, ink=False, glow=True)
        else:
            k.disc(0, by, 0.0022, 0.0087, 0.0008, 0.0005, STEEL, n=8)
    # pommel breaker + lanyard ring
    pm = [(-0.0105, -0.0790), (0.0105, -0.0790), (0.0090, -0.0880), (0.0030, -0.0950), (-0.0030, -0.0950), (-0.0090, -0.0880)]
    k.slab(pm, 0.0048, 0.0008, BRASS)
    k.plate(inset(pm, 0.0024), 0.0048, 0.0005, 0.0004, NAVY)
    k.ring(0, -0.0862, 0.0034, 0.0018, 0.0058, 0.0005, STEEL, n=12)
    return finish(k, grip_y=-0.032, tip=(0.0018, y0 + L), pommel_y=-0.095)

# ======================= C: KARAMBIT (premium) =======================
def build_C():
    k = Kit("Knife_C")
    y0 = 0.026
    def path(t): return (-0.060 * t ** 2.1, y0 + 0.120 * t - 0.012 * t ** 3)
    def frame(t):
        d = 1e-4; p0 = Vector(path(max(0, t - d))); p1 = Vector(path(min(1, t + d)))
        T = (p1 - p0).normalized(); return Vector(path(t)), Vector((T.y, -T.x))
    def P(t, u):
        c, n = frame(t); q = c + n * u; return (q.x, q.y)
    ue = lambda t: 0.0135 * max(0.0, 1 - t ** 1.7) + 0.0004      # edge (inner, -u)
    us = lambda t: 0.0110 * max(0.0, 1 - t ** 1.25) + 0.0004     # spine (outer, +u)
    Th = lambda t: 0.0038 * max(0.0, 1 - t) ** 0.45 + 0.0003
    def sec(t):
        a, b = ue(t), us(t); av = a + b; T_ = Th(t)
        g = min(0.0052, av * 0.32); iw = min(0.0007, av * 0.05); sb = min(0.0030, av * 0.18); sw = min(0.0007, av * 0.05)
        rs = min(0.0016, av * 0.08)
        rp = -a + g + iw + 0.45 * (av - g - iw - sb - iw)    # red stripe centre
        top = [(-a, 0, STEEL), (-a + g, T_ * 0.9, INK), (-a + g + iw, T_, NAVY), (rp - rs, T_, INK), (rp - rs + iw * 0.8, T_ + 0.0002, RED),
               (rp + rs - iw * 0.8, T_ + 0.0002, INK), (rp + rs, T_, NAVY), (b - sb - iw, T_, INK), (b - sb, T_ + 0.0003, BRASS),
               (b - sw, T_ + 0.0003, INK), (b, T_ - sw, BRASS)]
        topm = [m for (_, _, m) in top]
        out = list(top)
        out.append((b, -(T_ - sw), INK))
        rev = [(u, -z) for (u, z, _) in reversed(top[1:-1])]
        # materials for bottom segments mirror the top ones in reverse order
        mm = list(reversed(topm[:-2]))
        out += [(u, z, m) for (u, z), m in zip(rev, mm)]
        return out
    ts = [0, .05, .11, .18, .26, .34, .42, .5, .58, .66, .74, .82, .89, .95, 1.0]
    k.blade(path, ts, sec, cap0=NAVY)
    # glow channel along the red stripe? -> separate cyan line near spine trim
    for s in (1, -1):
        def gs(t, s=s):
            a, b = ue(t), us(t); av = a + b; T_ = Th(t); sb = min(0.0030, av * 0.18)
            u0 = b - sb - 0.0026; r = 0.0007
            return [(u0 + r, s * (T_ + 0.0004), 0), (u0 - r, s * (T_ + 0.0004), 0), (u0 - r, s * (T_ - 0.0005), 0), (u0 + r, s * (T_ - 0.0005), 0)]
        k.blade(path, [0.20, .3, .4, .5, .6, .68], gs, glow=True, hull=False, cap0=0)
    # spine scallops (teeth) near the base
    for i in range(3):
        t0 = 0.05 + i * 0.075; t1 = t0 + 0.06
        tri = [P(t0, us(t0) - 0.0006), P(0.5 * (t0 + t1), us(0.5 * (t0 + t1)) + 0.0042), P(t1, us(t1) - 0.0006)]
        if area(tri) < 0: tri = tri[::-1]
        k.slab(tri, 0.0024, 0.0006, BRASS)
    # white armor plate at blade base with red accent + bolt
    T0 = Th(0.0) + 0.0002
    arm = [P(0.0, -ue(0) + 0.0055), P(0.0, us(0) - 0.0035), P(0.13, us(0.13) - 0.0035), P(0.17, 0.0005), P(0.11, -ue(0.11) + 0.0062)]
    if area(arm) < 0: arm = arm[::-1]
    k.plate(arm, T0 - 0.0003, 0.0011, 0.0006, WHITE)
    acc = [P(0.04, -ue(0.04) + 0.0075), P(0.09, -ue(0.09) + 0.0075), P(0.07, -0.0005)]
    if area(acc) < 0: acc = acc[::-1]
    k.plate(acc, T0 + 0.0008, 0.0005, 0.0004, RED)
    bx, by = P(0.06, 0.0040)
    k.disc(bx, by, 0.0030, T0 + 0.0008, 0.0006, 0.0004, BRASS, n=10)
    k.disc(bx, by, 0.0014, T0 + 0.0014, 0.0005, 0.0003, NAVY, n=8)
    # guard with spikes
    gd = [(-0.0145, 0.0185), (0.0145, 0.0185), (0.0185, 0.0225), (0.0222, 0.0315), (0.0140, 0.0275), (-0.0145, 0.0275), (-0.0225, 0.0335), (-0.0178, 0.0230)]
    k.slab(gd, 0.0056, 0.0009, BRASS)
    k.plate(inset([(-0.0135, 0.0195), (0.0135, 0.0195), (0.0135, 0.0265), (-0.0135, 0.0265)], 0.0), 0.0056, 0.0005, 0.0004, NAVY)
    k.disc(0, 0.0230, 0.0026, 0.0061, 0.0003, 0.0, INK, n=10, ink=False)
    k.disc(0, 0.0230, 0.0021, 0.0063, 0.0007, 0.0, n=10, ink=False, glow=True)
    for x in (-0.0105, 0.0105):
        k.disc(x, 0.0230, 0.0012, 0.0061, 0.0007, 0.0004, BRASS, n=8)
    # handle core
    hd = [(-0.0105, 0.0190), (-0.0098, -0.0050), (-0.0112, -0.0300), (-0.0128, -0.0640), (0.0132, -0.0640), (0.0124, -0.0450), (0.0114, -0.0100), (0.0106, 0.0190)]
    k.slab(hd, 0.0058, 0.0009, NAVY)
    # armor plates on handle
    up = [(-0.0082, 0.0165), (-0.0078, -0.0060), (-0.0090, -0.0250), (0.0095, -0.0280), (0.0092, -0.0060), (0.0088, 0.0165)]
    lo = [(-0.0094, -0.0315), (0.0100, -0.0345), (0.0108, -0.0560), (0.0040, -0.0610), (-0.0104, -0.0600)]
    k.plate(up, 0.0058, 0.0012, 0.0006, WHITE)
    k.plate(lo, 0.0058, 0.0012, 0.0006, WHITE)
    # brass vent grill on upper plate
    k.plate([(-0.0050, -0.0120), (0.0055, -0.0120), (0.0055, 0.0010), (-0.0050, 0.0010)], 0.0070, 0.0007, 0.0004, BRASS)
    for i in range(4):
        y = -0.0098 + i * 0.0029
        k.ribbon([(-0.0034, y), (0.0039, y)], 0.0012, 0.0077, 0.0002, INK)
    # red accents and bolts on lower plate
    k.plate([(-0.0080, -0.0360), (-0.0010, -0.0370), (-0.0080, -0.0450)], 0.0070, 0.0005, 0.0004, RED)
    k.plate([(0.0088, -0.0385), (0.0092, -0.0500), (0.0030, -0.0440)], 0.0070, 0.0005, 0.0004, RED)
    for (x, y) in ((0.0010, -0.0500), (0.0006, 0.0115)):
        k.disc(x, y, 0.0017, 0.0070, 0.0008, 0.0004, BRASS, n=8)
    # finger ring
    k.ring(0.0005, -0.0835, 0.0205, 0.0128, 0.0054, 0.0009, BRASS, inner=RED, n=20)
    k.ring(0.0005, -0.0835, 0.0131, 0.0114, 0.0034, 0.0, n=20, ink=False, glow=True, hull=False)
    for a in (30, 150, 210, 330):
        r = 0.0167; x = 0.0005 + r * math.cos(math.radians(a)); y = -0.0835 + r * math.sin(math.radians(a))
        k.disc(x, y, 0.0016, 0.0054, 0.0008, 0.0004, NAVY, n=8)
    tip = path(1.0)
    return finish(k, grip_y=-0.022, tip=tip, pommel_y=-0.104)
