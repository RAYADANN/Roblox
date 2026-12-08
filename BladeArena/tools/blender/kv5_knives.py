# BladeArena knives v5 — I Hunter, J Fang, K Tanto, L Twin Fang, M Dragon (shapes 1, 2, 4, 5, 10 of shapes_v5).
# Units m, +Y = towards tip, +X = edge side (bottom in side view), Z = thickness (x FAT=1.4 in finish3). exec() after kv5_lib.py
import bpy, math
from mathutils import Vector, Matrix

def rivet(k, x, y, z, r=0.0012, mat=STEEL):
    k.disc(x, y, r, z, 0.0006, 0.0003, mat, n=8)

def chev(k, cx, y, hw, z, w=0.0011, up=0.0034, mat=BRASS, d=1):
    k.ribbon([(cx - hw, y - d * up * 0.66), (cx, y + d * up * 0.34), (cx + hw, y - d * up * 0.66)], w, z - 0.0001, 0.0005, mat)

def lens(cx, cy, hx, hy, bend=0.0, n=8):
    """crescent/lens guard outline: tips at x=cx+-hx, half thickness hy, tips bent by `bend` along +Y."""
    top = []; bot = []
    for i in range(n + 1):
        f = -1 + 2 * i / n; x = cx + hx * f; yb = cy + bend * f * f
        th = hy * (1 - f * f) ** 0.6 + 0.0006
        top.append((x, yb + th)); bot.append((x, yb - th))
    return ccw(bot + top[::-1])

# ======================= I: HUNTER =======================
def build_I():
    k = Kit5("Knife_I", gem="amber")
    y0, L = 0.028, 0.168; tipx = -0.0050
    path = lambda t: (0.0, y0 + L * t)
    def ue(t):
        if t < 0.6: return 0.0150 + 0.0016 * math.sin(0.5 * math.pi * t / 0.6)
        u = (t - 0.6) / 0.4; return 0.0166 + (tipx - 0.0166) * u ** 1.7
    def us(t):
        if t < 0.66: return -0.0128
        u = (t - 0.66) / 0.34; return -0.0128 + (tipx + 0.0128) * u ** 1.2
    Th = 0.0040
    Tt = lambda t: Th * (1 - 0.78 * ease((t - 0.6) / 0.4)) + 0.0002
    G = 0.0068
    k.blade(path, [0, .1, .25, .4, .52, .6, .68, .76, .83, .89, .94, .975, 1], lambda t: ssec(ue(t), us(t), Tt(t), g=G), cap0=GUN)
    lo = lambda t: face_rng(ue(t), us(t), G)[0]; hi = lambda t: face_rng(ue(t), us(t), G)[1]
    zf = lambda t: Tt(t)
    # long glowing fuller in a navy surround / ink pocket
    c = lambda t: -0.0010
    k.stadstrip(path, 0.12, 0.58, c, 0.0040, zf, mat=NAVY, h=0.0004)
    k.stadstrip(path, 0.14, 0.56, c, 0.0021, lambda t: zf(t) + 0.0004, h=0.0008, glow=True)
    # spine-side clip panel: brass with navy core, and an engraved line along the edge bevel
    k.stadstrip(path, 0.0, 0.40, lambda t: lo(t) + 0.0016, 0.0016, zf, mat=BRASS, h=0.0005, cap=0.08)
    k.stadstrip(path, 0.02, 0.36, lambda t: lo(t) + 0.0016, 0.0007, lambda t: zf(t) + 0.0005, mat=NAVY, h=0.0003, ink=False, cap=0.1)
    k.strip(path, [0.05, 0.2, 0.35, 0.5, 0.6], lambda t: hi(t) - 0.0016, lambda t: hi(t) - 0.0010, zf, mat=INK, h=0.0002, ink=False)
    for t in (0.62, 0.655):
        chev(k, -0.0010, y0 + L * t, 0.0040, Tt(0.62) + 0.0002, up=0.0030)
    # maker's mark at the blade root
    mk = ccw([(0.0040, y0 + 0.0030), (0.0072, y0 + 0.0075), (0.0040, y0 + 0.0120), (0.0008, y0 + 0.0075)])
    k.plate(mk, Th, 0.0006, 0.0004, BRASS)
    k.plate(inset(mk, 0.0013), Th + 0.0006, 0.0003, 0.0, NAVY, ink=False)
    # guard: centre block + up-swept spine quillon + back-swept edge quillon
    gb = ccw([(-0.0150, 0.0160), (0.0170, 0.0160), (0.0190, 0.0230), (0.0170, 0.0300), (-0.0150, 0.0300), (-0.0170, 0.0230)])
    k.slab(gb, 0.0060, 0.0009, BRASS)
    q1 = [(-0.0140, 0.0235), (-0.0215, 0.0262), (-0.0285, 0.0318), (-0.0330, 0.0400), (-0.0345, 0.0455)]
    q2 = [(0.0160, 0.0225), (0.0235, 0.0190), (0.0295, 0.0130), (0.0330, 0.0050), (0.0338, 0.0010)]
    for q in (q1, q2):
        k.bandslab(q, [0.0120, 0.0104, 0.0086, 0.0056, 0.0016], 0.0050, 0.0008, BRASS)
        k.plate(band(q[0:4], [0.0060, 0.0052, 0.0040, 0.0020]), 0.0050, 0.0005, 0.0004, NAVY)
        k.plate(band(q[1:4], [0.0018, 0.0016, 0.0008]), 0.0055, 0.0005, 0.0, NAVY, ink=False, glow=True)
        rivet(k, q[1][0], q[1][1] + (0.0 if q is q1 else 0.0), 0.0055, 0.0010, BRASS)
    k.plate(inset(gb, 0.0022), 0.0060, 0.0006, 0.0005, NAVY)
    k.gem(0.0010, 0.0230, 0.0042, 0.0066, h=0.0022, n=6, a0=0.0)
    k.ring(0.0010, 0.0230, 0.0064, 0.0054, 0.0068, 0.0, n=12, ink=False, glow=True, hull=False)
    for x in (-0.0110, 0.0130): rivet(k, x, 0.0230, 0.0066)
    # bolster + grip: navy core, blue cord wraps with glow ring, brass bands
    k.lathe([(0.0040, 0.0094), (0.0048, 0.0104), (0.0110, 0.0110), (0.0118, 0.0100), (0.0150, 0.0100), (0.0162, 0.0090)],
            [INK, BRASS, INK, NAVY, INK], n=12)
    k.lathe([(-0.0890, 0.0086), (-0.0700, 0.0094), (-0.0450, 0.0088), (-0.0200, 0.0096), (0.0045, 0.0090)], [NAVY, NAVY, NAVY, NAVY], n=10)
    wraps(k, -0.0640, 4, 0.0100, 0.0022, 0.0104, 0.0076, BLUE, glow_at=2)
    k.tube(-0.0150, -0.0095, 0.0106, 0.0078, BRASS, n=12, ch=0.0007)
    k.tube(-0.0760, -0.0700, 0.0104, 0.0076, BRASS, n=12, ch=0.0007)
    # hex pommel: brass, navy plate, amber gem in a cyan halo, steel rivets, lanyard ring
    k.lathe([(-0.0905, 0.0080), (-0.0898, 0.0092), (-0.0848, 0.0098), (-0.0840, 0.0088)], [INK, BRASS, INK], n=12)
    hx = [(-0.0070, -0.1190), (0.0070, -0.1190), (0.0128, -0.1100), (0.0128, -0.0960), (0.0070, -0.0880), (-0.0070, -0.0880), (-0.0128, -0.0960), (-0.0128, -0.1100)]
    k.slab(hx, 0.0064, 0.0009, BRASS)
    k.plate(inset(hx, 0.0022), 0.0064, 0.0006, 0.0005, NAVY)
    k.gem(0, -0.1035, 0.0042, 0.0070, h=0.0022, n=8, a0=math.pi / 8)
    k.ring(0, -0.1035, 0.0064, 0.0054, 0.0072, 0.0, n=12, ink=False, glow=True, hull=False)
    for (x, y) in ((-0.0085, -0.0945), (0.0085, -0.0945), (-0.0085, -0.1125), (0.0085, -0.1125)): rivet(k, x, y, 0.0070, 0.0010)
    k.ring(0, -0.1240, 0.0050, 0.0028, 0.0030, 0.0005, STEEL, n=12)
    fx = {"Aura": (0, -0.030), "EdgeA": (ue(0.05), y0 + L * 0.05), "EdgeB": (tipx, y0 + L), "EnergyA": (-0.001, y0 + L * 0.14, Th + 0.0012),
          "EnergyB": (-0.001, y0 + L * 0.56, Th + 0.0012), "Spark": (tipx, y0 + L), "Ring": (0, -0.124)}
    return finish5(k, grip=(0, -0.040), tip=(tipx, y0 + L), trail_y=-0.118, fx=fx)

# ======================= J: FANG =======================
def build_J():
    k = Kit5("Knife_J", gem="orange")
    y0, L = 0.032, 0.176; tipx = 0.0095
    path = lambda t: (0.0, y0 + L * t)
    ue = lambda t: 0.0125 - 0.0030 * t + 0.0034 * math.sin(math.pi * t) ** 0.9
    us = lambda t: -0.0175 + 0.0270 * t ** 1.75
    Tt = lambda t: 0.0040 * (1 - 0.80 * ease((t - 0.45) / 0.55)) + 0.0002
    G = 0.0072
    k.blade(path, [0, .05, .1, .16, .23, .3, .38, .46, .54, .62, .7, .77, .84, .9, .945, .975, 1], lambda t: ssec(ue(t), us(t), Tt(t), g=G), cap0=GUN)
    lo = lambda t: face_rng(ue(t), us(t), G)[0]; hi = lambda t: face_rng(ue(t), us(t), G)[1]
    zf = lambda t: Tt(t)
    # fang groove that follows the curved spine: navy channel + glow + brass hairline
    gc = lambda t: lo(t) + 0.0034
    k.stadstrip(path, 0.13, 0.70, gc, lambda t: 0.0026 * (1 - 0.45 * t), zf, mat=NAVY, h=0.0004, n=8)
    k.stadstrip(path, 0.15, 0.68, gc, lambda t: 0.0012 * (1 - 0.3 * t), lambda t: zf(t) + 0.0004, h=0.0007, glow=True, n=8)
    k.stadstrip(path, 0.16, 0.56, lambda t: gc(t) + 0.0042 - 0.002 * t, 0.00045, zf, mat=BRASS, h=0.0004, ink=False, n=6)
    # fang root plate (brass, navy core, rivets, engraved ticks)
    k.strip(path, [0.0, 0.04, 0.085, 0.10], lambda t: lo(t) + 0.0004, lambda t: hi(t) - 0.0004 - 0.04 * max(0, t - 0.06), zf, mat=BRASS, h=0.0006)
    k.strip(path, [0.012, 0.05, 0.08], lambda t: lo(t) + 0.0020, lambda t: hi(t) - 0.0028, lambda t: zf(t) + 0.0006, mat=NAVY, h=0.0003)
    for x in (lo(0.04) + 0.0012, hi(0.04) - 0.0014): rivet(k, x, y0 + L * 0.045, Tt(0.04) + 0.0009, 0.0010, BRASS)
    dm = ccw([(-0.0008, y0 + 0.0040), (0.0018, y0 + 0.0078), (-0.0008, y0 + 0.0116), (-0.0034, y0 + 0.0078)])
    k.plate(dm, Tt(0.0) + 0.0009, 0.0003, 0.0, NAVY, ink=False, glow=True)
    for t in (0.50, 0.535, 0.57):
        cx = 0.5 * (lo(t) + hi(t)) + 0.0010
        chev(k, cx, y0 + L * t, 0.0030, Tt(t) + 0.0002, w=0.0010, up=0.0028)
    # tall D-guard with a forward fang spike and a back hook
    gd = ccw([(-0.0200, 0.0140), (0.0170, 0.0140), (0.0215, 0.0175), (0.0225, 0.0230), (0.0200, 0.0300), (0.0150, 0.0330),
              (-0.0230, 0.0330), (-0.0285, 0.0290), (-0.0295, 0.0200), (-0.0255, 0.0150)])
    k.slab(gd, 0.0066, 0.0009, BRASS)
    k.bandslab([(-0.0230, 0.0310), (-0.0275, 0.0390), (-0.0282, 0.0480), (-0.0255, 0.0575)], [0.0090, 0.0068, 0.0044, 0.0012], 0.0042, 0.0007, BRASS)
    k.plate(band([(-0.0245, 0.0350), (-0.0272, 0.0410), (-0.0272, 0.0470)], [0.0030, 0.0024, 0.0014]), 0.0042, 0.0004, 0.0003, NAVY)
    k.bandslab([(0.0190, 0.0165), (0.0255, 0.0110), (0.0282, 0.0030)], [0.0076, 0.0054, 0.0012], 0.0042, 0.0007, BRASS)
    gi = inset(gd, 0.0024)
    k.plate(gi, 0.0066, 0.0006, 0.0005, NAVY)
    k.plate(stadium(-0.0215, 0.0175, -0.0215, 0.0290, 0.0012, 4), 0.0072, 0.0005, 0.0, NAVY, ink=False, glow=True)
    k.plate(stadium(0.0160, 0.0185, 0.0160, 0.0285, 0.0012, 4), 0.0072, 0.0005, 0.0, NAVY, ink=False, glow=True)
    k.gem(-0.0025, 0.0235, 0.0048, 0.0072, h=0.0024, n=6, a0=0.0)
    k.ring(-0.0025, 0.0235, 0.0072, 0.0062, 0.0074, 0.0, n=12, ink=False, glow=True, hull=False)
    for y in (0.0170, 0.0300): rivet(k, -0.0025, y, 0.0072, 0.0010, BRASS)
    # collar + ribbed grip
    k.lathe([(0.0035, 0.0094), (0.0043, 0.0104), (0.0090, 0.0110), (0.0098, 0.0102), (0.0130, 0.0102), (0.0142, 0.0092)],
            [INK, BRASS, INK, NAVY, INK], n=12)
    k.tube(-0.0920, 0.0045, 0.0084, 0.0062, NAVY, n=10, ink=False)
    wraps(k, -0.0805, 7, 0.0068, 0.0042, 0.0102, 0.0075, BLUE, glow_at=3, tilt=0.0)
    k.lathe([(-0.0925, 0.0082), (-0.0918, 0.0094), (-0.0850, 0.0102), (-0.0842, 0.0092)], [INK, BRASS, INK], n=12)
    # claw pommel curling back over the spine side
    cl = [(0.0030, -0.0905), (0.0005, -0.0990), (-0.0040, -0.1070), (-0.0105, -0.1140), (-0.0185, -0.1185), (-0.0265, -0.1200)]
    k.bandslab(cl, [0.0170, 0.0160, 0.0138, 0.0108, 0.0070, 0.0014], 0.0058, 0.0009, BRASS)
    k.plate(band(cl[2:5], [0.0070, 0.0056, 0.0034]), 0.0058, 0.0005, 0.0004, NAVY)
    k.plate(band(cl[2:5], [0.0018, 0.0016, 0.0010]), 0.0063, 0.0005, 0.0, NAVY, ink=False, glow=True)
    k.gem(0.0012, -0.0975, 0.0036, 0.0062, h=0.0020, n=8, a0=math.pi / 8)
    fx = {"Aura": (0, -0.030), "EdgeA": (ue(0.05), y0 + L * 0.05), "EdgeB": (tipx, y0 + L), "EnergyA": (gc(0.15), y0 + L * 0.15, Tt(0.15) + 0.0011),
          "EnergyB": (gc(0.68), y0 + L * 0.68, Tt(0.68) + 0.0011), "Spark": (tipx, y0 + L)}
    return finish5(k, grip=(0, -0.038), tip=(tipx, y0 + L), trail_y=-0.112, fx=fx)

# ======================= K: TANTO =======================
def build_K():
    k = Kit5("Knife_K", gem="emerald")
    y0, L = 0.036, 0.170; tipx = -0.0100; TK = 0.84
    path = lambda t: (0.0, y0 + L * t)
    def ue(t):
        if t < TK: return 0.0125
        return 0.0125 + (tipx - 0.0125) * (t - TK) / (1 - TK)
    def us(t):
        if t < TK: return -0.0115
        return -0.0115 + 0.0015 * (t - TK) / (1 - TK)
    Tt = lambda t: 0.0042 * (1 - 0.70 * ease((t - 0.5) / 0.5)) + 0.0002
    G = 0.0060
    k.blade(path, [0, .06, .14, .24, .34, .44, .54, .64, .72, .79, .835, .845, .88, .92, .96, .985, 1], lambda t: ssec(ue(t), us(t), Tt(t), g=G), cap0=GUN)
    lo = lambda t: face_rng(ue(t), us(t), G)[0]; hi = lambda t: face_rng(ue(t), us(t), G)[1]
    zf = lambda t: Tt(t)
    # kissaki: bright white tip face + brass yokote line
    k.strip(path, [0.846, 0.87, 0.9, 0.93, 0.955], lo, hi, zf, mat=WHITE, h=0.0003)
    k.strip(path, [0.832, 0.846], lambda t: lo(0.83) - 0.0002, lambda t: hi(0.83) + 0.0002, zf, mat=BRASS, h=0.0005)
    # hamon: glowing line along the edge zone over a navy band; bo-hi groove near the spine
    k.stadstrip(path, 0.05, 0.81, lambda t: hi(t) - 0.0016, 0.0013, zf, mat=NAVY, h=0.0004, n=7, cap=0.06)
    k.stadstrip(path, 0.06, 0.80, lambda t: hi(t) - 0.0016, 0.0006, lambda t: zf(t) + 0.0004, h=0.0006, glow=True, n=7, cap=0.06)
    k.stadstrip(path, 0.05, 0.78, lambda t: lo(t) + 0.0021, 0.0017, zf, mat=NAVY, h=0.0004, n=7, cap=0.06)
    k.stadstrip(path, 0.06, 0.77, lambda t: lo(t) + 0.0021, 0.0008, lambda t: zf(t) + 0.0004, mat=INK, h=0.0002, ink=False, n=7, cap=0.06)
    k.stadstrip(path, 0.18, 0.70, lambda t: 0.5 * (lo(t) + hi(t)) + 0.0006, 0.00035, zf, mat=BRASS, h=0.0003, ink=False, n=6, cap=0.06)
    # mon emblem on the blade root: brass disc, navy, glowing core
    zm = Tt(0.12) + 0.0001; xm = 0.5 * (lo(0.12) + hi(0.12)) + 0.0006; ym = y0 + L * 0.115
    k.disc(xm, ym, 0.0030, zm, 0.0006, 0.0004, BRASS, n=10)
    k.disc(xm, ym, 0.0019, zm + 0.0006, 0.0003, 0.0002, NAVY, n=8)
    k.disc(xm, ym, 0.0009, zm + 0.0009, 0.0003, 0.0, NAVY, n=6, ink=False, glow=True)
    # habaki (brass blade collar) with engraved diagonals
    hb = ccw([(-0.0135, 0.0255), (0.0145, 0.0255), (0.0140, 0.0420), (-0.0130, 0.0420)])
    k.slab(hb, 0.0058, 0.0008, BRASS)
    for i in range(4):
        x = -0.0090 + i * 0.0060
        k.ribbon([(x, 0.0290), (x + 0.0040, 0.0385)], 0.0007, 0.0058, 0.0002, INK)
    # tsuba (round guard) with navy band + glow seam, seppa washers
    k.lathe([(0.0170, 0.004), (0.0171, 0.0215), (0.0176, 0.0232), (0.0190, 0.0234), (0.0194, 0.0228), (0.0206, 0.0228), (0.0210, 0.0234),
             (0.0224, 0.0232), (0.0229, 0.0215), (0.0230, 0.004)], [BRASS, INK, BRASS, INK, NAVY, INK, BRASS, INK, BRASS], n=16, rzk=0.80)
    k.tube(0.0197, 0.0203, 0.02305, 0.0185, n=16, ink=False, glow=True, hull=False)
    for (ya, yb) in ((0.0158, 0.0170), (0.0230, 0.0242)):
        k.tube(ya, yb, 0.0128, 0.0100, BRASS, n=12, ch=0.0004)
    # fuchi collar
    k.lathe([(0.0040, 0.0110), (0.0048, 0.0118), (0.0150, 0.0120), (0.0158, 0.0112)], [INK, BRASS, INK], n=12)
    # tsuka: navy core, brass diamonds between crossed blue ito wraps
    hwf = lambda y: 0.0104 - 0.0008 * math.sin(math.pi * (y + 0.112) / 0.118)
    ys = [-0.112 + 0.118 * i / 10 for i in range(11)]
    k.slab(ccw([(hwf(y), y) for y in ys] + [(-hwf(y), y) for y in reversed(ys)]), 0.0062, 0.0012, NAVY)
    ZT = 0.0062
    for i in range(6):
        yc = -0.0990 + i * 0.0158
        k.plate(ccw([(0, yc - 0.0058), (0.0058, yc), (0, yc + 0.0058), (-0.0058, yc)]), ZT + 0.0004, 0.0006, 0.0004, BRASS)
        k.plate(ccw([(0, yc - 0.0020), (0.0020, yc), (0, yc + 0.0020), (-0.0020, yc)]), ZT + 0.0010, 0.0003, 0.0, NAVY, ink=False)
        if i < 5:
            yg = yc + 0.0079
            for d in (1, -1):
                k.ribbon([(-0.0108, yg - d * 0.0074), (0.0108, yg + d * 0.0074)], 0.0036, ZT, 0.0005, BLUE, ink=True)
    # kashira (pommel cap) with emerald + glow ring, cord loop
    k.lathe([(-0.1125, 0.0104), (-0.1133, 0.0112), (-0.1150, 0.0114), (-0.1158, 0.0108), (-0.1172, 0.0108), (-0.1180, 0.0114),
             (-0.1225, 0.0110), (-0.1255, 0.0080), (-0.1265, 0.0040)], [INK, BRASS, INK, NAVY, INK, BRASS, BRASS, BRASS], n=12)
    k.tube(-0.1170, -0.1160, 0.0110, 0.0080, n=12, ink=False, glow=True, hull=False)
    k.gem(0, -0.1210, 0.0032, 0.0074, h=0.0018, n=8, a0=math.pi / 8)
    k.ring(-0.0100, -0.1270, 0.0050, 0.0028, 0.0028, 0.0005, STEEL, n=12)
    fx = {"Aura": (0, -0.040), "EdgeA": (ue(0.05), y0 + L * 0.05), "EdgeB": (ue(TK), y0 + L * TK), "EdgeC": (tipx, y0 + L),
          "EnergyA": (hi(0.06) - 0.0016, y0 + L * 0.06, Tt(0.06) + 0.001), "EnergyB": (hi(0.8) - 0.0016, y0 + L * 0.8, Tt(0.8) + 0.001), "Spark": (tipx, y0 + L)}
    return finish5(k, grip=(0, -0.052), tip=(tipx, y0 + L), trail_y=-0.125, fx=fx)

# ======================= L: TWIN FANG (double-ended) =======================
def build_L():
    k = Kit5("Knife_L", gem="violet")
    def dblade(y0, L, wmax, dirn, gl=True):
        path = lambda t: (0.0, y0 + dirn * L * t)
        def w(t):
            if t < 0.35: return wmax * (0.72 + 0.28 * math.sin(0.5 * math.pi * t / 0.35))
            return wmax * max(0.0, 1 - (t - 0.35) / 0.65) ** 0.9
        T = lambda t: 0.0046 * (1 - t) ** 0.45 + 0.0004
        R = lambda t: min(0.0034 * (1 - t) ** 0.6, w(t) * 0.28)
        def sec(t):
            W = w(t); ew = 0.0006 * (1 - ease((t - 0.55) / 0.15)) * ease(t / 0.12)
            return dsec(W, T(t), min(0.0056, W * 0.36), R(t), ew=ew, lift=0.0005 * (1 - t), edge=STEEL, face=STEEL, inlay=NAVY)
        k.blade(path, [0, .08, .2, .35, .5, .64, .76, .86, .93, .975, 1.0], sec, cap0=BRASS)
        if gl: k.gline(path, [0.06, .2, .35, .5, .66], lambda t: R(t) * 0.56, lambda t: T(t) + 0.0005 * (1 - t))
        return path, w, T
    # front blade
    y0f, Lf = 0.044, 0.148
    pf, wf, Tf = dblade(y0f, Lf, 0.0150, 1)
    for t in (0.70, 0.735):
        chev(k, 0, y0f + Lf * t, 0.0030, Tf(0.72) + 0.0002, w=0.0010, up=0.0028)
    # rear blade (shorter, points back)
    y0r, Lr = -0.056, 0.110
    pr, wr, Tr = dblade(y0r, Lr, 0.0110, -1)
    for t in (0.70, 0.74):
        chev(k, 0, y0r - Lr * t, 0.0022, Tr(0.72) + 0.0002, w=0.0009, up=0.0024, d=-1)
    # fang-root plates on both blades (brass leaf + navy)
    for (yb, d, wm, Tb) in ((y0f, 1, 0.0150, Tf), (y0r, -1, 0.0110, Tr)):
        z = Tb(0.03) + 0.0002
        lp = ccw([(0, yb + d * 0.0005), (0.55 * wm, yb + d * 0.0030), (0.42 * wm, yb + d * 0.0110), (0, yb + d * 0.0190), (-0.42 * wm, yb + d * 0.0110), (-0.55 * wm, yb + d * 0.0030)])
        k.plate(lp, z, 0.0007, 0.0005, BRASS)
        k.plate(inset(lp, 0.0016), z + 0.0007, 0.0004, 0.0003, NAVY)
        k.plate(ccw([(0, yb + d * 0.0060), (0.0016, yb + d * 0.0100), (0, yb + d * 0.0145), (-0.0016, yb + d * 0.0100)]), z + 0.0011, 0.0005, 0.0, NAVY, ink=False, glow=True)
    # crescent guards (tips bent towards their blade) with navy + glow inlays and violet finials
    for (yc, d) in ((0.0390, 1), (-0.0510, -1)):
        ln = lens(0, yc, 0.0240, 0.0050, bend=d * 0.0065)
        k.slab(ln, 0.0058, 0.0009, BRASS)
        k.plate(lens(0, yc, 0.0200, 0.0024, bend=d * 0.0054), 0.0058, 0.0005, 0.0004, NAVY)
        k.plate(lens(0, yc, 0.0170, 0.0008, bend=d * 0.0046), 0.0063, 0.0005, 0.0, NAVY, ink=False, glow=True)
        for s in (1, -1):
            k.slab(circle(s * 0.0250, yc + d * 0.0068, 0.0038, 8), 0.0048, 0.0007, BRASS)
            k.gem(s * 0.0250, yc + d * 0.0068, 0.0022, 0.0048, h=0.0016, n=6, bezel=None)
    # centre grip: navy core, ferrules, blue wraps, diamond gem block
    k.tube(-0.0470, 0.0350, 0.0082, 0.0060, NAVY, n=10, ink=False)
    for (ya, yb) in ((0.0305, 0.0345), (-0.0465, -0.0425)):
        k.lathe([(ya, 0.0090), (ya + 0.0006, 0.0100), (yb - 0.0006, 0.0100), (yb, 0.0090)], [INK, BRASS, INK], n=12)
    wraps(k, 0.0098, 2, 0.0090, 0.0022, 0.0098, 0.0072, BLUE, tilt=0.30)
    wraps(k, -0.0415, 2, 0.0090, 0.0022, 0.0098, 0.0072, BLUE, tilt=-0.30)
    db = ccw([(0, -0.0235), (0.0130, -0.0072), (0, 0.0090), (-0.0130, -0.0072)])
    k.slab(db, 0.0070, 0.0009, BRASS)
    k.plate(inset(db, 0.0024), 0.0070, 0.0006, 0.0005, NAVY)
    k.gem(0, -0.0072, 0.0046, 0.0076, h=0.0024, n=8, a0=math.pi / 8)
    k.ring(0, -0.0072, 0.0068, 0.0058, 0.0078, 0.0, n=12, ink=False, glow=True, hull=False)
    for y in (-0.0190, 0.0045): rivet(k, 0, y, 0.0076, 0.0009, BRASS)
    fx = {"Aura": (0, -0.007), "EdgeA": (wf(0.35), y0f + Lf * 0.35), "EdgeB": (0, y0f + Lf), "EdgeC": (-wf(0.35), y0f + Lf * 0.35),
          "EnergyA": (0, y0f + Lf * 0.06, Tf(0.06) + 0.0005), "EnergyB": (0, y0f + Lf * 0.66, Tf(0.66) + 0.0002), "Spark": (0, y0f + Lf),
          "Spark2": (0, y0r - Lr)}
    return finish5(k, grip=(0, -0.007), tip=(0, y0f + Lf), trail_y=y0r - Lr * 0.85, fx=fx)

# ======================= M: DRAGON =======================
def build_M():
    k = Kit5("Knife_M", gem="red")
    y0, L = 0.040, 0.160
    path = lambda t: (0.0, y0 + L * t)
    w = lambda t: 0.0130 * (1 - t) ** 0.72 + 0.0018 * math.sin(math.pi * t) ** 2
    T = lambda t: 0.0050 * (1 - t) ** 0.5 + 0.0004
    R = lambda t: min(0.0030 * (1 - t) ** 0.6, w(t) * 0.28)
    def sec(t):
        W = w(t); ew = 0.0007 * (1 - ease((t - 0.6) / 0.15)) * ease(t / 0.12)
        return dsec(W, T(t), min(0.0050, W * 0.34), R(t), ew=ew, lift=0.0005 * (1 - t), edge=STEEL, face=STEEL, inlay=NAVY, tg=0.45)
    k.blade(path, [0, .07, .18, .32, .46, .6, .72, .82, .9, .96, 1.0], sec, cap0=BRASS)
    # red dragon-fire line on the ridge (gem neon) + cyan sparks either side
    k.strip(path, [0.10, .2, .3, .4, .5, .6, .68], lambda t: -R(t) * 0.6, lambda t: R(t) * 0.6, lambda t: T(t) + 0.0005 * (1 - t) - 0.0001, h=0.0005, gem=True)
    for t in (0.73, 0.765):
        chev(k, 0, y0 + L * t, 0.0030, T(0.75) + 0.0002, w=0.0010, up=0.0028)
    # scale plate on the blade root
    z = T(0.03) + 0.0002
    sp = ccw([(-0.0090, y0 + 0.0005), (0.0090, y0 + 0.0005), (0.0070, y0 + 0.0120), (0, y0 + 0.0220), (-0.0070, y0 + 0.0120)])
    k.plate(sp, z, 0.0007, 0.0005, BRASS)
    k.plate(inset(sp, 0.0016), z + 0.0007, 0.0004, 0.0003, NAVY)
    for (cx, cy) in ((-0.0032, y0 + 0.0050), (0.0032, y0 + 0.0050), (0, y0 + 0.0105)):
        k.ribbon([(cx - 0.0024, cy), (cx, cy + 0.0022), (cx + 0.0024, cy)], 0.0007, z + 0.0011, 0.0002, BRASS)
    # guard: dragon wings sweeping forward + back spurs, centre diamond with red gem
    gc_ = ccw([(-0.0135, 0.0300), (0, 0.0255), (0.0135, 0.0300), (0.0120, 0.0390), (0, 0.0430), (-0.0120, 0.0390)])
    k.slab(gc_, 0.0064, 0.0009, BRASS)
    for s in (1, -1):
        wg = [(s * 0.0110, 0.0335), (s * 0.0200, 0.0345), (s * 0.0275, 0.0385), (s * 0.0318, 0.0460), (s * 0.0322, 0.0560)]
        k.bandslab(wg, [0.0120, 0.0110, 0.0090, 0.0060, 0.0014], 0.0052, 0.0008, BRASS)
        k.plate(band(wg[1:4], [0.0056, 0.0046, 0.0030]), 0.0052, 0.0005, 0.0004, NAVY)
        k.plate(band(wg[1:4], [0.0016, 0.0014, 0.0008]), 0.0057, 0.0005, 0.0, NAVY, ink=False, glow=True)
        sp2 = [(s * 0.0120, 0.0300), (s * 0.0195, 0.0255), (s * 0.0240, 0.0190), (s * 0.0250, 0.0130)]
        k.bandslab(sp2, [0.0070, 0.0058, 0.0036, 0.0010], 0.0042, 0.0007, NAVY)
        rivet(k, s * 0.0205, 0.0350, 0.0057, 0.0010, BRASS)
    gd = ccw([(0, 0.0275), (0.0085, 0.0345), (0, 0.0415), (-0.0085, 0.0345)])
    k.plate(gd, 0.0064, 0.0006, 0.0005, NAVY)
    k.gem(0, 0.0345, 0.0042, 0.0070, h=0.0022, n=8, a0=math.pi / 8)
    k.ring(0, 0.0345, 0.0062, 0.0053, 0.0072, 0.0, n=12, ink=False, glow=True, hull=False)
    # grip: gunmetal tang, navy scales with brass belly-scale chevrons (one glowing)
    k.lathe([(0.0230, 0.0090), (0.0238, 0.0100), (0.0290, 0.0104), (0.0298, 0.0094)], [INK, BRASS, INK], n=12)
    tang = ccw([(-0.0098, 0.0250), (-0.0102, -0.0300), (-0.0094, -0.0820), (0.0094, -0.0820), (0.0102, -0.0300), (0.0098, 0.0250)])
    k.slab(tang, 0.0034, 0.0007, GUN)
    scl = ccw([(-0.0084, 0.0215), (-0.0090, -0.0300), (-0.0080, -0.0790), (0.0080, -0.0790), (0.0090, -0.0300), (0.0084, 0.0215)])
    for s in (1, -1): k.slab(scl, 0.0026, 0.0009, NAVY, zc=s * 0.0058)
    ZS = 0.0084
    for i in range(7):
        yy = -0.0730 + i * 0.0130
        pts = [(-0.0068, yy - 0.0046), (0, yy), (0.0068, yy - 0.0046)]
        if i == 3:
            k.plate(band(pts, 0.0024), ZS, 0.0006, 0.0004, BRASS)
            k.plate(band(pts, 0.0010), ZS + 0.0006, 0.0005, 0.0, NAVY, ink=False, glow=True)
        else:
            k.ribbon(pts, 0.0024, ZS, 0.0006, BRASS, ink=True)
    # neck collar with glow band
    k.lathe([(-0.0890, 0.0086), (-0.0882, 0.0098), (-0.0860, 0.0100), (-0.0852, 0.0094), (-0.0838, 0.0094), (-0.0830, 0.0100),
             (-0.0808, 0.0098), (-0.0800, 0.0086)], [INK, BRASS, INK, NAVY, INK, BRASS, INK], n=10)
    k.tube(-0.0850, -0.0840, 0.0097, 0.0071, n=12, ink=False, glow=True, hull=False)
    # ---- dragon head pommel (snout points back, -Y) ----
    n0 = (len(k.parts), len(k.glow), len(k.gems))
    sk = ccw([(-0.0118, -0.0870), (-0.0172, -0.0930), (-0.0185, -0.1010), (-0.0152, -0.1080), (-0.0122, -0.1200), (-0.0106, -0.1330),
              (-0.0086, -0.1408), (-0.0040, -0.1440), (0.0006, -0.1418), (0.0016, -0.1300), (0.0032, -0.1180), (0.0082, -0.1068),
              (0.0126, -0.0990), (0.0130, -0.0900), (0.0110, -0.0870)])
    k.slab(sk, 0.0068, 0.0010, BRASS)
    jw = ccw([(0.0062, -0.1080), (0.0102, -0.1020), (0.0152, -0.1062), (0.0166, -0.1180), (0.0142, -0.1330), (0.0102, -0.1392),
              (0.0076, -0.1372), (0.0080, -0.1240), (0.0062, -0.1150)])
    k.slab(jw, 0.0056, 0.0009, BRASS)
    k.plate(inset(ccw([(0.0100, -0.1080), (0.0148, -0.1100), (0.0156, -0.1190), (0.0134, -0.1320), (0.0104, -0.1360), (0.0094, -0.1240)]), 0.0006),
            0.0056, 0.0005, 0.0004, NAVY)
    # glowing breath inside the open mouth + white fangs
    k.slab(ccw([(0.0008, -0.1405), (0.0028, -0.1180), (0.0074, -0.1095), (0.0088, -0.1240), (0.0080, -0.1375)]), 0.0040, 0.0, glow=True, hull=False, ink=False)
    for tri in ([(0.0012, -0.1365), (0.0016, -0.1328), (0.0052, -0.1352)], [(0.0024, -0.1245), (0.0028, -0.1210), (0.0060, -0.1236)],
                [(0.0080, -0.1305), (0.0081, -0.1268), (0.0044, -0.1292)], [(0.0070, -0.1150), (0.0074, -0.1118), (0.0040, -0.1140)]):
        k.slab(ccw(tri), 0.0046, 0.0003, WHITE)
    # snout scales, nostril, eye socket, brow ridge, red eye gem
    sn = ccw([(-0.0132, -0.1085), (-0.0060, -0.1085), (-0.0028, -0.1250), (-0.0040, -0.1385), (-0.0084, -0.1395), (-0.0102, -0.1300), (-0.0118, -0.1190)])
    k.plate(sn, 0.0068, 0.0006, 0.0005, NAVY)
    for yy in (-0.1150, -0.1225, -0.1300):
        k.ribbon([(-0.0110, yy + 0.0016), (-0.0078, yy - 0.0010), (-0.0042, yy + 0.0016)], 0.0008, 0.0074, 0.0002, BRASS)
    k.disc(-0.0068, -0.1368, 0.0013, 0.0074, 0.0003, 0.0, INK, n=8, ink=False)
    k.disc(-0.0068, -0.1368, 0.0007, 0.0077, 0.0003, 0.0, NAVY, n=8, ink=False, glow=True)
    es = ccw([(-0.0150, -0.0975), (-0.0085, -0.0950), (-0.0030, -0.1010), (-0.0070, -0.1065), (-0.0135, -0.1050)])
    k.plate(es, 0.0068, 0.0006, 0.0005, NAVY)
    k.gem(-0.0088, -0.1008, 0.0030, 0.0074, h=0.0018, n=8, a0=math.pi / 8, sx=1.35, bezel_w=0.0008)
    k.plate(band([(-0.0175, -0.0945), (-0.0120, -0.0952), (-0.0060, -0.0975), (-0.0022, -0.1020)], [0.0026, 0.0032, 0.0026, 0.0010]), 0.0074, 0.0010, 0.0005, BRASS)
    # cheek plate + rivet, mane spikes, brow spines (red), horns (ivory with growth rings)
    k.plate(ccw([(0.0035, -0.0945), (0.0110, -0.0915), (0.0116, -0.0995), (0.0072, -0.1050), (0.0030, -0.1015)]), 0.0068, 0.0006, 0.0005, NAVY)
    rivet(k, 0.0076, -0.0975, 0.0074, 0.0011, BRASS)
    for tri in ([(0.0118, -0.0885), (0.0232, -0.0848), (0.0126, -0.0960)], [(0.0130, -0.0975), (0.0228, -0.0995), (0.0146, -0.1045)],
                [(0.0158, -0.1080), (0.0222, -0.1125), (0.0164, -0.1150)]):
        k.slab(ccw(tri), 0.0040, 0.0007, NAVY)
    for tri in ([(-0.0182, -0.1000), (-0.0262, -0.1018), (-0.0172, -0.1062)], [(-0.0150, -0.1095), (-0.0222, -0.1140), (-0.0138, -0.1160)],
                [(-0.0128, -0.1185), (-0.0185, -0.1240), (-0.0118, -0.1250)]):
        k.slab(ccw(tri), 0.0036, 0.0007, RED)
    h1 = [(-0.0150, -0.0960), (-0.0218, -0.0898), (-0.0272, -0.0815), (-0.0302, -0.0718), (-0.0306, -0.0630)]
    k.bandslab(h1, [0.0072, 0.0062, 0.0048, 0.0030, 0.0010], 0.0050, 0.0008, WHITE)
    h2 = [(-0.0105, -0.0885), (-0.0158, -0.0825), (-0.0186, -0.0760), (-0.0190, -0.0712)]
    k.bandslab(h2, [0.0052, 0.0042, 0.0026, 0.0008], 0.0040, 0.0007, WHITE, zc=0.0)
    for i in (1, 2):
        p, q = Vector(h1[i]), Vector(h1[i + 1]); d = (q - p).normalized(); nn = Vector((-d.y, d.x)); m = p + (q - p) * 0.4
        ww = [0.0062, 0.0048][i - 1] * 0.5
        k.ribbon([tuple(m - nn * ww), tuple(m + nn * ww)], 0.0009, 0.0050, 0.0002, INK)
    # head is drawn at 1:1, then enlarged x1.22 (z x1.12) about the neck so it reads as the hero detail
    HS = Matrix.Translation((0, -0.0870, 0)) @ Matrix.Diagonal((1.22, 1.22, 1.12, 1)) @ Matrix.Translation((0, 0.0870, 0))
    for lst, i0 in ((k.parts, n0[0]), (k.glow, n0[1]), (k.gems, n0[2])):
        for o in lst[i0:]: o.data.transform(HS)
    k.fx["gems"] = [g if g[1] > -0.087 else (g[0] * 1.22, -0.087 + (g[1] + 0.087) * 1.22, g[2] * 1.12) for g in k.fx["gems"]]
    fx = {"Aura": (0, -0.040), "EdgeA": (w(0.05), y0 + L * 0.05), "EdgeB": (0, y0 + L), "EdgeC": (-w(0.05), y0 + L * 0.05),
          "EnergyA": (0, y0 + L * 0.10, T(0.10) + 0.0005), "EnergyB": (0, y0 + L * 0.68, T(0.68) + 0.0002), "Spark": (0, y0 + L),
          "Breath": (0.0055, -0.1380, 0.0)}
    return finish5(k, grip=(0, -0.030), tip=(0, y0 + L), trail_y=-0.140, fx=fx)

BUILDERS = {"Knife_I": build_I, "Knife_J": build_J, "Knife_K": build_K, "Knife_L": build_L, "Knife_M": build_M}
