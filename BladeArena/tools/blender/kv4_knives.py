# BladeArena knives v4 — D spike, E classic thrower, F flying dagger (biao), G arrowhead, H royal stiletto.
# Units m, +Y = towards tip, X = width, Z = thickness (scaled by FAT=1.4 in finish3). exec() after kv4_lib.py
import bpy, math
from mathutils import Vector, Matrix

def chevrons(k, ys, hw, z, w=0.0011, mat=BRASS, cx=0.0, up=0.0036):
    for yc in ys:
        k.ribbon([(cx - hw, yc - up * 0.66), (cx, yc + up * 0.34), (cx + hw, yc - up * 0.66)], w, z - 0.0001, 0.0005, mat)

def wraps(k, yb, count, length, gap, rx, rz, mat, glow_at=None, tilt=0.30):
    for i in range(count):
        if i == glow_at:
            k.tube(yb, yb + 0.0090, rx + 0.0006, rz + 0.0006, BRASS, n=12, ch=0.0007)
            k.tube(yb + 0.0030, yb + 0.0060, rx + 0.0010, rz + 0.0010, n=12, ink=False, glow=True, hull=False)
            yb += 0.0090 + gap; continue
        k.tube(yb, yb + length, rx, rz, mat, n=10, ch=0.0009, tilt=tilt, bulge=0.0005)
        yb += length + gap
    return yb

# ======================= D: THROWING SPIKE (dart) =======================
def build_D():
    k = Kit4("Knife_D", gem="emerald")
    y0, L = 0.034, 0.172
    path = lambda t: (0.0, y0 + L * t)
    def w(t):
        if t < 0.60: return 0.0098 + 0.0010 * math.sin(math.pi * t / 0.60)
        u = (t - 0.60) / 0.40
        if u < 0.36: return 0.0098 + 0.0042 * ease(u / 0.36)
        return 0.0140 * (1 - (u - 0.36) / 0.64) ** 0.85
    T = lambda t: 0.0050 * (1 - t) ** 0.35 + 0.0004
    R = lambda t: min(0.0034 * (1 - t) ** 0.5, w(t) * 0.28)
    def sec(t):
        W = w(t); ew = 0.0006 * (1 - ease((t - 0.5) / 0.15)) if t > 0.03 else 0.0
        return dsec(W, T(t), min(0.0048, W * 0.34), R(t), ew=ew, lift=0.0005 * (1 - t), edge=STEEL, face=BRASS, inlay=NAVY)
    ts = [0, .05, .12, .2, .3, .4, .5, .6, .65, .7, .745, .79, .84, .89, .94, .975, 1.0]
    k.blade(path, ts, sec, cap0=BRASS)
    k.gline(path, [0.10, .2, .3, .4, .5, .58], lambda t: R(t) * 0.56, lambda t: T(t) + 0.0005 * (1 - t))
    chevrons(k, [y0 + L * t for t in (0.035, 0.065)], 0.0024, T(0.05) + 0.0005, up=0.0028)
    # leaf tip: navy diamond plate with a cyan "pulse node"
    yl = y0 + L * 0.73; zl = T(0.73) + 0.0003
    k.plate(ccw([(0, yl - 0.0085), (0.0042, yl), (0, yl + 0.0085), (-0.0042, yl)]), zl, 0.0006, 0.0004, NAVY)
    k.plate(ccw([(0, yl - 0.0050), (0.0022, yl), (0, yl + 0.0050), (-0.0022, yl)]), zl + 0.0006, 0.0006, 0.0, NAVY, ink=False, glow=True)
    # socket collar
    k.lathe([(0.0140, 0.0088), (0.0150, 0.0100), (0.0190, 0.0104), (0.0196, 0.0110), (0.0262, 0.0110), (0.0268, 0.0104),
             (0.0320, 0.0114), (0.0360, 0.0112), (0.0378, 0.0096), (0.0420, 0.0058)],
            [INK, BRASS, INK, NAVY, INK, BRASS, BRASS, INK, BRASS], n=12)
    k.tube(0.0205, 0.0250, 0.0116, 0.0082, n=12, ink=False, glow=True, hull=False)
    # grip: navy core + bright blue cord wraps + brass glow ring
    k.tube(-0.076, 0.0145, 0.0080, 0.0060, NAVY, n=10, ink=False)
    wraps(k, -0.0730, 6, 0.0118, 0.0021, 0.0095, 0.0072, BLUE, glow_at=3)
    # tail block (brass hex + navy plate + emerald gem)
    k.tube(-0.0840, -0.0745, 0.0102, 0.0076, BRASS, n=12, ch=0.0007)
    hexp = [(-0.0060, -0.1080), (0.0060, -0.1080), (0.0112, -0.0990), (0.0112, -0.0890), (0.0062, -0.0820), (-0.0062, -0.0820), (-0.0112, -0.0890), (-0.0112, -0.0990)]
    k.slab(hexp, 0.0060, 0.0009, BRASS)
    k.plate(inset(hexp, 0.0024), 0.0060, 0.0006, 0.0005, NAVY)
    k.gem(0, -0.0945, 0.0042, 0.0066, h=0.0022, n=8, a0=math.pi / 8)
    for (x, y) in ((-0.0076, -0.0880), (0.0076, -0.0880), (-0.0076, -0.1005), (0.0076, -0.1005)):
        k.disc(x, y, 0.0010, 0.0066, 0.0006, 0.0003, BRASS, n=8)
    # tail cone + end ring (lanyard / finger pull)
    k.lathe([(-0.1070, 0.0070), (-0.1078, 0.0078), (-0.1180, 0.0068), (-0.1188, 0.0060), (-0.1260, 0.0048)], [INK, NAVY, INK, BRASS], n=10)
    rc = -0.1355
    k.ring(0, rc, 0.0112, 0.0064, 0.0036, 0.0008, BRASS, inner=NAVY, n=16)
    k.ring(0, rc, 0.0068, 0.0058, 0.0024, 0.0, n=16, ink=False, glow=True, hull=False)
    # stabiliser fins (dart flights): two big in the blade plane, two small across
    for s in (1, -1):
        fin_ = ccw([(s * 0.0080, -0.0860), (s * 0.0118, -0.0905), (s * 0.0250, -0.1150), (s * 0.0272, -0.1390), (s * 0.0160, -0.1255), (s * 0.0080, -0.1180)])
        k.slab(fin_, 0.0017, 0.0007, BRASS)
        k.plate(ccw([(s * 0.0118, -0.0960), (s * 0.0215, -0.1160), (s * 0.0232, -0.1300), (s * 0.0160, -0.1205), (s * 0.0110, -0.1150)]), 0.0017, 0.0005, 0.0004, NAVY)
        k.plate(band([(s * 0.0135, -0.1000), (s * 0.0212, -0.1165), (s * 0.0222, -0.1270)], 0.0012), 0.0022, 0.0005, 0.0, NAVY, ink=False, glow=True)
        sf = k.slab(ccw([(0.0050, -0.0900), (0.0150, -0.1100), (0.0165, -0.1240), (0.0090, -0.1160), (0.0050, -0.1140)]), 0.0014, 0.0006, NAVY)
        k.rot_y(sf, sx=s / 1.4)
    fx = {"Aura": (0, -0.030), "EdgeA": (w(0.05), y0 + L * 0.05), "EdgeB": (w(0.75), y0 + L * 0.75), "EdgeC": (0, y0 + L),
          "EnergyA": (0, y0 + L * 0.10, T(0.1) + 0.0005), "EnergyB": (0, y0 + L * 0.58, T(0.58) + 0.0002), "Spark": (0, y0 + L), "Ring": (0, rc)}
    return finish4(k, grip=(0, -0.031), tip=(0, y0 + L), trail_y=rc - 0.011, fx=fx)

# ======================= E: CLASSIC THROWER (one-piece, cut-outs) =======================
def build_E():
    k = Kit4("Knife_E", gem="amber")
    y0, L = 0.024, 0.184
    path = lambda t: (0.0, y0 + L * t)
    def w(t):
        if t < 0.28: return 0.0128 + 0.0044 * math.sin(math.pi / 2 * t / 0.28)
        u = (t - 0.28) / 0.72; return 0.0172 * (1 - u) ** 0.80
    T = lambda t: 0.0036 * (1 - t) ** 0.4 + 0.0004
    R = lambda t: min(0.0036 * (1 - t) ** 0.6, w(t) * 0.26)
    def sec(t):
        W = w(t); ew = 0.0006 * (1 - ease((t - 0.55) / 0.15)) if t > 0.03 else 0.0
        return dsec(W, T(t), min(0.0060, W * 0.36), R(t), ew=ew, lift=0.0005 * (1 - t), edge=STEEL, face=STEEL, inlay=NAVY, tg=0.45)
    ts = [0, .06, .14, .22, .28, .36, .46, .56, .66, .75, .83, .9, .95, .98, 1.0]
    k.blade(path, ts, sec, cap0=GUN)
    k.gline(path, [0.07, .16, .26, .36, .46, .56, .64], lambda t: R(t) * 0.56, lambda t: T(t) + 0.0005 * (1 - t))
    chevrons(k, [y0 + L * t for t in (0.70, 0.735, 0.77)], 0.0030, T(0.73) + 0.0002, w=0.0010, up=0.0030)
    # throat block: gunmetal with brass plate, amber gem, rivets
    th = [(-0.0128, 0.0000), (0.0128, 0.0000), (0.0150, 0.0080), (0.0150, 0.0230), (0.0128, 0.0290), (-0.0128, 0.0290), (-0.0150, 0.0230), (-0.0150, 0.0080)]
    k.slab(th, 0.0044, 0.0008, GUN)
    k.plate(inset(th, 0.0022), 0.0044, 0.0007, 0.0005, BRASS)
    k.plate(ccw([(-0.0070, 0.0090), (0.0070, 0.0090), (0.0090, 0.0145), (0.0070, 0.0200), (-0.0070, 0.0200), (-0.0090, 0.0145)]), 0.0051, 0.0005, 0.0004, NAVY)
    k.gem(0, 0.0145, 0.0042, 0.0056, h=0.0020, n=8, a0=math.pi / 8)
    for x in (-0.0108, 0.0108):
        k.disc(x, 0.0145, 0.0012, 0.0051, 0.0006, 0.0003, STEEL, n=8)
    # handle frame: two waisted rails + bridges -> real cut-outs (silhouette)
    H = 0.0032
    yt, yb = 0.0020, -0.1010
    for s in (1, -1):
        ys = [yt - (yt - yb) * i / 8 for i in range(9)]
        outer = [(s * (0.0160 - 0.0020 * math.sin(math.pi * (yt - y) / (yt - yb))), y) for y in ys]
        inner = [(s * (0.0090 - 0.0012 * math.sin(math.pi * (yt - y) / (yt - yb))), y) for y in reversed(ys)]
        rail = ccw(outer + inner)
        k.slab(rail, H, 0.0007, GUN)
        k.plate(stadium(s * 0.0122, -0.0060, s * 0.0122, -0.0950, 0.0022, 4), H, 0.0005, 0.0004, BRASS)
        k.plate(stadium(s * 0.0122, -0.0110, s * 0.0122, -0.0900, 0.0012, 4), H + 0.0005, 0.0006, 0.0, NAVY, ink=False, glow=True)
    mb = ccw([(-0.0110, -0.0560), (0.0110, -0.0560), (0.0110, -0.0450), (0.0060, -0.0430), (-0.0060, -0.0430), (-0.0110, -0.0450)])
    k.slab(mb, H, 0.0007, GUN)
    k.plate(inset(mb, 0.0018), H, 0.0006, 0.0004, NAVY)
    k.disc(0, -0.0498, 0.0022, H + 0.0006, 0.0007, 0.0004, BRASS, n=10)
    k.disc(0, -0.0498, 0.0011, H + 0.0013, 0.0005, 0.0003, STEEL, n=8)
    # fishtail butt with V-notch
    ft = ccw([(-0.0118, -0.0960), (0.0118, -0.0960), (0.0170, -0.1080), (0.0215, -0.1300), (0.0115, -0.1215), (0.0, -0.1150),
              (-0.0115, -0.1215), (-0.0215, -0.1300), (-0.0170, -0.1080)])
    k.slab(ft, 0.0040, 0.0008, BRASS)
    k.plate(ccw([(-0.0090, -0.1000), (0.0090, -0.1000), (0.0125, -0.1085), (0.0150, -0.1200), (0.0100, -0.1160), (0.0, -0.1110),
                 (-0.0100, -0.1160), (-0.0150, -0.1200), (-0.0125, -0.1085)]), 0.0040, 0.0006, 0.0004, NAVY)
    for x in (-0.0060, 0.0060):
        k.disc(x, -0.1045, 0.0012, 0.0046, 0.0006, 0.0003, BRASS, n=8)
    # brass ferrules where the bridges meet the rails
    for y in (0.0010, -0.0505, -0.0960):
        for s in (1, -1):
            k.disc(s * 0.0122, y, 0.0016, H + 0.0004, 0.0007, 0.0004, BRASS, n=8)
    fx = {"Aura": (0, -0.040), "EdgeA": (w(0.28), y0 + L * 0.28), "EdgeB": (0, y0 + L), "EdgeC": (-w(0.28), y0 + L * 0.28),
          "EnergyA": (0, y0 + L * 0.07, T(0.07) + 0.0005), "EnergyB": (0, y0 + L * 0.64, T(0.64) + 0.0002), "Spark": (0, y0 + L)}
    return finish4(k, grip=(0, -0.047), tip=(0, y0 + L), trail_y=-0.130, fx=fx)

# ======================= F: FLYING DAGGER (biao + tassel) =======================
def build_F():
    k = Kit4("Knife_F", gem="amber")
    y0, L = 0.036, 0.142
    path = lambda t: (0.0, y0 + L * t)
    def w(t):
        if t < 0.42: return 0.0075 + 0.0145 * math.sin(math.pi / 2 * t / 0.42)
        return 0.0220 * max(0.0, math.cos(math.pi / 2 * (t - 0.42) / 0.58)) ** 0.85
    T = lambda t: 0.0048 * (1 - t) ** 0.45 + 0.0004
    R = lambda t: min(0.0046 * (1 - t) ** 0.6, w(t) * 0.30)
    def sec(t):
        W = w(t); ew = 0.0007 * (1 - ease((t - 0.62) / 0.15)) * ease(t / 0.15)
        return dsec(W, T(t), min(0.0058, W * 0.32), R(t), ew=ew, lift=0.0006 * (1 - t), edge=STEEL, face=BRASS, inlay=NAVY)
    ts = [0, .05, .11, .18, .26, .34, .42, .50, .58, .66, .74, .82, .89, .95, .98, 1.0]
    k.blade(path, ts, sec, cap0=BRASS)
    k.gline(path, [0.22, .3, .4, .5, .6, .7, .76], lambda t: R(t) * 0.56, lambda t: T(t) + 0.0006 * (1 - t))
    # leaf-shaped gem plate on the blade root
    yg = 0.0545; zg = T(0.12) + 0.0006
    lp = ccw([(0, 0.0420), (0.0072, 0.0480), (0.0080, 0.0560), (0, 0.0700), (-0.0080, 0.0560), (-0.0072, 0.0480)])
    k.plate(lp, zg, 0.0008, 0.0005, BRASS)
    k.plate(inset(lp, 0.0018), zg + 0.0008, 0.0004, 0.0004, NAVY)
    k.gem(0, yg, 0.0040, zg + 0.0012, h=0.0020, n=8, a0=math.pi / 8)
    # flared socket with navy band + glow ring
    k.lathe([(0.0060, 0.0076), (0.0070, 0.0086), (0.0160, 0.0110), (0.0168, 0.0118), (0.0240, 0.0126), (0.0248, 0.0118),
             (0.0330, 0.0110), (0.0400, 0.0080), (0.0470, 0.0050)],
            [INK, BRASS, INK, NAVY, INK, BRASS, BRASS, BRASS], n=12)
    k.tube(0.0182, 0.0226, 0.0130, 0.0094, n=12, ink=False, glow=True, hull=False)
    # grip: navy core, tan cord wraps, glow ring
    k.tube(-0.060, 0.0070, 0.0074, 0.0056, NAVY, n=10, ink=False)
    wraps(k, -0.0575, 5, 0.0105, 0.0020, 0.0088, 0.0066, WRAP, glow_at=2)
    # pommel collar + ring
    k.lathe([(-0.0680, 0.0070), (-0.0672, 0.0080), (-0.0612, 0.0090), (-0.0604, 0.0082)], [INK, BRASS, INK], n=12)
    k.slab([(-0.0042, -0.0715), (0.0042, -0.0715), (0.0056, -0.0670), (-0.0056, -0.0670)], 0.0036, 0.0006, BRASS)
    rc = -0.0860
    k.ring(0, rc, 0.0160, 0.0094, 0.0040, 0.0008, BRASS, inner=NAVY, n=18)
    k.ring(0, rc, 0.0136, 0.0116, 0.0046, 0.0004, NAVY, n=18, hull=False)
    k.ring(0, rc, 0.0098, 0.0084, 0.0026, 0.0, n=18, ink=False, glow=True, hull=False)
    for a in (35, 145, 215, 325):
        r = 0.0126; k.disc(r * math.cos(math.radians(a)), rc + r * math.sin(math.radians(a)), 0.0011, 0.0046, 0.0006, 0.0003, BRASS, n=8)
    # tassel: brass bead knot + 3 red streaming strands (+ brass binding)
    k.lathe([(-0.0990, 0.0030), (-0.1000, 0.0052), (-0.1050, 0.0064), (-0.1100, 0.0054), (-0.1115, 0.0040)], [INK, BRASS, BRASS, INK], n=10)
    for (dx, zc, wv, ln) in ((-1.0, -0.0020, 0.6, 0.92), (-0.5, 0.0022, -0.5, 1.0), (0.0, -0.0004, 0.8, 1.06), (0.5, 0.0022, -0.7, 1.0), (1.0, -0.0020, 0.5, 0.90)):
        yy = lambda f: -0.1110 - 0.0640 * ln * f
        pts = [(dx * 0.0030, yy(0)), (dx * 0.0080 + 0.0022 * wv, yy(0.25)), (dx * 0.0125 - 0.0032 * wv, yy(0.5)), (dx * 0.0165 + 0.0036 * wv, yy(0.75)), (dx * 0.0190 + 0.0010 * wv, yy(1.0))]
        k.bandslab(pts, [0.0072, 0.0086, 0.0078, 0.0056, 0.0016], 0.0013, 0.0006, RED, zc=zc)
    k.lathe([(-0.1160, 0.0052), (-0.1166, 0.0060), (-0.1210, 0.0064), (-0.1216, 0.0056)], [INK, BRASS, INK], n=10)
    fx = {"Aura": (0, -0.025), "EdgeA": (w(0.42), y0 + L * 0.42), "EdgeB": (0, y0 + L), "EdgeC": (-w(0.42), y0 + L * 0.42),
          "EnergyA": (0, y0 + L * 0.22, T(0.22) + 0.0005), "EnergyB": (0, y0 + L * 0.76, T(0.76) + 0.0002), "Spark": (0, y0 + L), "Ring": (0, rc)}
    return finish4(k, grip=(0, -0.026), tip=(0, y0 + L), trail_y=-0.165, fx=fx)

# ======================= G: ARROWHEAD =======================
def build_G():
    k = Kit4("Knife_G", gem="violet")
    y0, L = 0.058, 0.134
    path = lambda t: (0.0, y0 + L * t)
    def w(t):
        return 0.0268 * max(0.0, 1 - t) ** 1.12
    T = lambda t: 0.0054 * (1 - t) ** 0.5 + 0.0004
    R = lambda t: min(0.0056 * (1 - t) ** 0.6, w(t) * 0.30)
    def sec(t):
        W = w(t); ew = 0.0007 * (1 - ease((t - 0.55) / 0.15)) * ease(t / 0.1)
        return dsec(W, T(t), min(0.0080, W * 0.32), R(t), ew=ew, lift=0.0006 * (1 - t), edge=STEEL, face=BRASS, inlay=NAVY)
    ts = [0, .04, .1, .18, .27, .36, .46, .56, .66, .75, .83, .9, .95, .98, 1.0]
    k.blade(path, ts, sec, cap0=BRASS)
    k.gline(path, [0.05, .15, .27, .4, .52, .64, .72], lambda t: R(t) * 0.56, lambda t: T(t) + 0.0006 * (1 - t))
    chevrons(k, [y0 + L * t for t in (0.76, 0.80)], 0.0026, T(0.78) + 0.0002, w=0.0010, up=0.0028)
    # back-swept barbs (wings) — steel with brass + navy inlay, rivet
    for s in (1, -1):
        bb = ccw([(s * 0.0272, y0 + 0.0002), (s * 0.0335, 0.0300), (s * 0.0300, 0.0225), (s * 0.0200, 0.0370), (s * 0.0118, y0 + 0.0002)])
        k.slab(bb, 0.0034, 0.0008, STEEL)
        k.plate(ccw([(s * 0.0242, y0 - 0.0028), (s * 0.0295, 0.0330), (s * 0.0205, 0.0405), (s * 0.0150, y0 - 0.0028)]), 0.0034, 0.0006, 0.0004, BRASS)
        k.plate(ccw([(s * 0.0225, y0 - 0.0060), (s * 0.0262, 0.0370), (s * 0.0212, 0.0420), (s * 0.0178, y0 - 0.0060)]), 0.0040, 0.0004, 0.0004, NAVY)
    # crest block with violet gem
    cb = [(-0.0120, 0.0300), (0.0120, 0.0300), (0.0165, 0.0400), (0.0140, 0.0600), (-0.0140, 0.0600), (-0.0165, 0.0400)]
    k.slab(cb, 0.0066, 0.0009, BRASS)
    k.plate(inset(cb, 0.0025), 0.0066, 0.0006, 0.0005, NAVY)
    k.gem(0, 0.0450, 0.0058, 0.0072, h=0.0024, n=8, a0=math.pi / 8)
    k.ring(0, 0.0450, 0.0082, 0.0070, 0.0076, 0.0, n=16, ink=False, glow=True, hull=False)
    for x in (-0.0118, 0.0118):
        k.disc(x, 0.0400, 0.0012, 0.0072, 0.0006, 0.0003, BRASS, n=8)
    # socket + short grip (gunmetal, navy wraps, glow band)
    k.lathe([(0.0160, 0.0090), (0.0168, 0.0100), (0.0240, 0.0108), (0.0248, 0.0114), (0.0290, 0.0118), (0.0320, 0.0100)],
            [INK, BRASS, INK, BRASS, BRASS], n=12)
    k.tube(0.0185, 0.0222, 0.0112, 0.0082, n=12, ink=False, glow=True, hull=False)
    k.tube(-0.0640, 0.0170, 0.0082, 0.0062, GUN, n=10, ink=False)
    wraps(k, -0.0610, 6, 0.0100, 0.0024, 0.0096, 0.0074, NAVY, glow_at=None, tilt=-0.30)
    # pommel: collar, neck, big ring with brass clamps
    k.lathe([(-0.0730, 0.0076), (-0.0722, 0.0086), (-0.0652, 0.0096), (-0.0644, 0.0088)], [INK, BRASS, INK], n=12)
    k.slab([(-0.0055, -0.0780), (0.0055, -0.0780), (0.0070, -0.0725), (-0.0070, -0.0725)], 0.0040, 0.0006, BRASS)
    rc = -0.0990
    k.ring(0, rc, 0.0225, 0.0135, 0.0046, 0.0009, BRASS, inner=NAVY, n=20)
    k.ring(0, rc, 0.0194, 0.0166, 0.0052, 0.0004, NAVY, n=20, hull=False)
    k.ring(0, rc, 0.0140, 0.0122, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    for a in (-90, 30, 150):
        ar = math.radians(a); ca, sa = math.cos(ar), math.sin(ar)
        q = [(0.0200, -0.0042), (0.0262, -0.0030), (0.0262, 0.0030), (0.0200, 0.0042)]
        k.slab(ccw([(r * ca - w_ * sa, rc + r * sa + w_ * ca) for r, w_ in q]), 0.0058, 0.0008, BRASS)
        k.disc(0.0232 * ca, rc + 0.0232 * sa, 0.0011, 0.0058, 0.0006, 0.0003, STEEL, n=8)
    fx = {"Aura": (0, -0.020), "EdgeA": (w(0.0), y0), "EdgeB": (0, y0 + L), "EdgeC": (-w(0.0), y0),
          "EnergyA": (0, y0 + L * 0.05, T(0.05) + 0.0006), "EnergyB": (0, y0 + L * 0.72, T(0.72) + 0.0002), "Spark": (0, y0 + L), "Ring": (0, rc)}
    return finish4(k, grip=(0, -0.023), tip=(0, y0 + L), trail_y=rc - 0.026, fx=fx)

# ======================= H: ROYAL STILETTO =======================
def build_H():
    k = Kit4("Knife_H", gem="rose")
    y0, L = 0.050, 0.180
    path = lambda t: (0.0, y0 + L * t)
    w = lambda t: 0.0098 * (1 - t) ** 0.78 + 0.0006 * math.sin(math.pi * t) ** 2
    T = lambda t: 0.0048 * (1 - t) ** 0.55 + 0.0004
    R = lambda t: min(0.0026 * (1 - t) ** 0.6, w(t) * 0.28)
    def sec(t):
        W = w(t)
        return dsec(W, T(t), min(0.0040, W * 0.36), R(t), ew=0.0, lift=0.0005 * (1 - t), edge=STEEL, face=BRASS, inlay=NAVY, tg=0.42)
    ts = [0, .05, .12, .2, .3, .4, .5, .6, .7, .78, .85, .91, .95, .98, 1.0]
    k.blade(path, ts, sec, cap0=BRASS)
    k.gline(path, [0.14, .24, .36, .48, .6, .72, .80], lambda t: R(t) * 0.60, lambda t: T(t) + 0.0005 * (1 - t))
    # ricasso filigree plate (brass scroll + navy) on the blade root
    zr = T(0.04) + 0.0004
    rp = ccw([(-0.0080, 0.0500), (0.0080, 0.0500), (0.0060, 0.0640), (0.0, 0.0720), (-0.0060, 0.0640)])
    k.plate(rp, zr, 0.0007, 0.0005, BRASS)
    k.plate(inset(rp, 0.0017), zr + 0.0007, 0.0004, 0.0004, NAVY)
    for s in (1, -1):
        k.ribbon([(s * 0.0010, 0.0555), (s * 0.0038, 0.0590), (s * 0.0040, 0.0625), (s * 0.0018, 0.0640)], 0.0009, zr + 0.0011, 0.0004, BRASS)
    k.plate(ccw([(0, 0.0560), (0.0016, 0.0600), (0, 0.0650), (-0.0016, 0.0600)]), zr + 0.0011, 0.0006, 0.0, NAVY, ink=False, glow=True)
    # crossguard: shield centre + curled quillons with gem finials
    sh = ccw([(-0.0125, 0.0360), (0.0125, 0.0360), (0.0150, 0.0470), (0.0090, 0.0545), (0.0, 0.0570), (-0.0090, 0.0545), (-0.0150, 0.0470)])
    k.slab(sh, 0.0068, 0.0009, BRASS)
    k.plate(inset(sh, 0.0024), 0.0068, 0.0006, 0.0005, NAVY)
    k.gem(0, 0.0462, 0.0050, 0.0074, h=0.0024, n=8, a0=math.pi / 8)
    k.ring(0, 0.0462, 0.0074, 0.0063, 0.0078, 0.0, n=16, ink=False, glow=True, hull=False)
    for s in (1, -1):
        pts = [(s * 0.0120, 0.0450), (s * 0.0190, 0.0440), (s * 0.0255, 0.0455), (s * 0.0310, 0.0495), (s * 0.0340, 0.0550)]
        k.bandslab(pts, [0.0100, 0.0090, 0.0080, 0.0072, 0.0064], 0.0044, 0.0008, BRASS)
        k.plate(band(pts[1:4], [0.0040, 0.0036, 0.0032]), 0.0044, 0.0004, 0.0003, NAVY)
        k.plate(band(pts[1:4], [0.0015, 0.0014, 0.0012]), 0.0048, 0.0005, 0.0, NAVY, ink=False, glow=True)
        k.slab(circle(s * 0.0352, 0.0590, 0.0054, 12), 0.0050, 0.0008, BRASS)
        k.gem(s * 0.0352, 0.0590, 0.0030, 0.0054, h=0.0018, n=8, bezel=None)
        # lower drop quillon
        k.slab(ccw([(s * 0.0110, 0.0380), (s * 0.0180, 0.0330), (s * 0.0190, 0.0230), (s * 0.0140, 0.0300), (s * 0.0095, 0.0345)]), 0.0036, 0.0007, BRASS)
    # grip: faceted navy core + brass spiral wire + glow ring
    k.lathe([(-0.0700, 0.0080), (-0.0690, 0.0088), (-0.0300, 0.0098), (0.0050, 0.0090), (0.0300, 0.0080), (0.0360, 0.0074)],
            [INK, NAVY, NAVY, NAVY, INK], n=8, rot=0.0)
    yy = -0.0650
    for i in range(8):
        r = 0.0098 - 0.0002 * abs(i - 3.5)
        if i == 4:
            k.tube(yy - 0.0012, yy + 0.0060, r + 0.0010, (r + 0.0010) * 0.74, BRASS, n=12, ch=0.0006)
            k.tube(yy + 0.0012, yy + 0.0036, r + 0.0014, (r + 0.0014) * 0.74, n=12, ink=False, glow=True, hull=False)
            yy += 0.0098; continue
        k.tube(yy, yy + 0.0030, r + 0.0006, (r + 0.0006) * 0.74, BRASS, n=10, ch=0.0005, tilt=0.42)
        yy += 0.0098
    k.lathe([(0.0280, 0.0086), (0.0288, 0.0096), (0.0350, 0.0104), (0.0358, 0.0096)], [INK, BRASS, INK], n=12)
    # pommel: faceted brass orb with rose gems, crown spike
    k.lathe([(-0.0700, 0.0084), (-0.0710, 0.0094), (-0.0760, 0.0092), (-0.0768, 0.0084)], [INK, BRASS, INK], n=12)
    k.lathe([(-0.0768, 0.0060), (-0.0780, 0.0096), (-0.0840, 0.0132), (-0.0905, 0.0130), (-0.0960, 0.0094), (-0.0985, 0.0060)],
            [BRASS, BRASS, BRASS, BRASS, BRASS], n=8, rot=0.0)
    k.gem(0, -0.0872, 0.0044, 0.0128 * 0.72 * 0.86, h=0.0020, n=8, a0=math.pi / 8)
    k.lathe([(-0.0985, 0.0064), (-0.0995, 0.0070), (-0.1035, 0.0062), (-0.1043, 0.0054)], [INK, NAVY, INK], n=8, rot=0.0)
    k.lathe([(-0.1043, 0.0054), (-0.1090, 0.0040), (-0.1180, 0.0018), (-0.1260, 0.0003)], [BRASS, BRASS, BRASS], n=8, rot=0.0)
    for s in (1, -1):
        k.slab(ccw([(s * 0.0090, -0.0820), (s * 0.0200, -0.0900), (s * 0.0105, -0.0925)]), 0.0026, 0.0006, BRASS)
    fx = {"Aura": (0, -0.020), "EdgeA": (w(0.05), y0 + L * 0.05), "EdgeB": (0, y0 + L), "EdgeC": (-w(0.05), y0 + L * 0.05),
          "EnergyA": (0, y0 + L * 0.14, T(0.14) + 0.0005), "EnergyB": (0, y0 + L * 0.80, T(0.8) + 0.0002), "Spark": (0, y0 + L)}
    return finish4(k, grip=(0, -0.020), tip=(0, y0 + L), trail_y=-0.124, fx=fx)

BUILDERS = {"Knife_D": build_D, "Knife_E": build_E, "Knife_F": build_F, "Knife_G": build_G, "Knife_H": build_H}
