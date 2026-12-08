# 5 skins for M Dragon v5, batch v2: Sugar Rush (lollipop), Surprise (gift box), Toxic (zombie cleaver), Frost Demon (horns + ice), Boo (ghost).
# Units m, +Y = tip, +X = bottom in the side view (screen up = -X), Z = thickness (x FAT in finishT). exec() after ds2_lib.py
import bpy, math
from mathutils import Vector, Matrix

def face_z(W, T, u):
    """surface height of a dsec/cblade face at across-offset u (for decals)."""
    g = min(min(0.0050, W * 0.30), W * 0.32); iw = min(0.0007, W * 0.05); r = min(min(0.0050, W * 0.26), W * 0.30)
    a = W - g - iw; Tg = T * 0.5; u = abs(u)
    if u <= r: return T + 0.0005
    return Tg + (T - Tg) * max(0.0, a - u) / max(1e-6, a - r - iw)
def rnd(i, s=0.0): return (math.sin(i * 12.9898 + s * 78.233) * 43758.5453) % 1.0
def clip_half(poly, a, b, c):
    """keep a*x + b*y + c >= 0 (Sutherland-Hodgman)."""
    out = []; n = len(poly)
    for i in range(n):
        P, Q = poly[i], poly[(i + 1) % n]; fp = a * P[0] + b * P[1] + c; fq = a * Q[0] + b * Q[1] + c
        if fp >= 0: out.append(P)
        if (fp >= 0) != (fq >= 0):
            t = fp / (fp - fq); out.append((P[0] + (Q[0] - P[0]) * t, P[1] + (Q[1] - P[1]) * t))
    return out
def lobe(cx, cy, ang, L, W, n=12, pw=0.7):
    """teardrop/bow loop pinched at (cx,cy), pointing at angle ang (model XY), length L, half-angle from W."""
    phi = math.atan2(W * 0.5, L * 0.55); pts = [(cx, cy)]
    for i in range(1, n):
        th = -phi + 2 * phi * i / n; r = L * math.cos(0.5 * math.pi * th / phi) ** pw
        pts.append((cx + r * math.cos(ang + th * 1.6), cy + r * math.sin(ang + th * 1.6)))
    return ccw(pts)
def rect(x0, y0, x1, y1): return ccw([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])

# ===================== 1. SUGAR RUSH — the knife is a giant swirl LOLLIPOP: spinning pink/mint/white swirl disc at the guard,
# white lollipop-stick grip with a big pink satin bow, pink hard-candy blade with sprinkles and white icing drips,
# pommel = wrapped bonbon (bow-tie wrapper). =====================
def build_candy():
    k = KitDS("Dragon_Candy", "dcandy")
    LC, LR = 0.040, 0.037; TIP = (0.0, 0.206)
    y0, y1 = 0.058, TIP[1]
    path = lambda t: (0.0, y0 + (y1 - y0) * t)
    W = lambda t: 0.0150 * (1 - t) ** 0.72 + 0.0030 * math.sin(math.pi * t) * (1 - t) + 0.0002
    T = lambda t: 0.0050 * (1 - t) ** 0.5 + 0.0005
    ts = [0, .05, .12, .2, .3, .4, .5, .6, .7, .8, .88, .94, .98, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=RED, inlay=WHITE)
    k.gline(path, [0.30, 0.45, 0.6, 0.75, 0.86], lambda t: 0.0010, lambda t: T(t) + 0.0006)
    # sprinkles (capsules) on both faces
    cols = [BRASS, BLUE, WHITE, NAVY]
    for i in range(9):
        t = 0.30 + 0.50 * rnd(i, 1); y = y0 + (y1 - y0) * t; w = W(t)
        u = (rnd(i, 2) * 2 - 1) * w * 0.60
        if abs(u) < 0.0018: u = 0.0026 if u >= 0 else -0.0026
        a = rnd(i, 3) * math.pi; L = 0.0060 - 0.0016 * t
        p0 = (u - 0.5 * L * math.cos(a), y - 0.5 * L * math.sin(a)); p1 = (u + 0.5 * L * math.cos(a), y + 0.5 * L * math.sin(a))
        k.plate(ccw(stadium(p0[0], p0[1], p1[0], p1[1], 0.0011, n=2)), face_z(w, T(t), u) + 0.0001, 0.0006, 0.0, cols[i % 4], ink=False)
    # white icing collar with round drips running toward the tip
    yb = 0.083; drips = [(-0.010, 0.017), (-0.003, 0.010), (0.004, 0.024), (0.0105, 0.012)]
    Wt = lambda y: W((y - y0) / (y1 - y0))
    xs = lin(Wt(yb) + 0.0012, -Wt(yb) - 0.0012, 18)
    top = []
    for x in xs:
        e = 0.0
        for (dx, L) in drips: e = max(e, L * max(0.0, 1 - ((x - dx) / 0.0030) ** 2) ** 0.5)
        top.append((x, yb + 0.003 + e))
    ic = ccw([(Wt(yb) + 0.0012, yb - 0.006)] + top + [(-Wt(yb) - 0.0012, yb - 0.006)])
    k.slab(ic, 0.0056, 0.0008, WHITE)
    # LOLLIPOP disc (spins)
    k.begin("Lolly", anim="Spin", axis="Z", speed=45, pivot=(0.0, LC, 0.0),
            note="the swirl lollipop turns 45 deg/s about local Z (blade-face normal) -> hypnotic swirl; x4 on throw, sparkle VFX at the rim")
    disc = circle(0.0, LC, LR, 28)
    puff(k, disc, 0.0078, WHITE, side=STEEL, d=(0.0036, 0.0012))
    for (a0, m) in ((0.0, RED), (math.pi, BLUE)):
        sp = spiral_pts(0.0, LC, 0.0040, LR - 0.0040, a0, 1.6, 18)
        k.ribbon(sp, 0.0062, 0.0078, 0.0004, m)
    glow_line(k, spiral_pts(0.0, LC, 0.0060, LR - 0.0046, math.pi / 2, 1.6, 18), 0.0024, 0.0083)
    k.ring(0.0, LC, LR + 0.0008, LR - 0.0014, 0.0050, 0.0005, STEEL, n=28)
    k.ring(0.0, LC, LR - 0.0002, LR - 0.0010, 0.0055, 0.0, BLUE, n=32, ink=False, hull=False, glow=True)
    gemshape(k, star_poly(0.0, LC, [0.0100] * 5, 0.0048, a0=math.pi), 0.0080, 0.0032, 0.0024)
    k.end()
    # stick grip (white), pink rings, big satin bow under the disc
    k.tube(-0.088, 0.010, 0.0092, 0.0084, WHITE, n=12, ch=0.0008)
    k.lathe([(0.0000, 0.0098), (0.0016, 0.0112), (0.0060, 0.0112), (0.0090, 0.0090)], [INK, RED, INK], n=10)   # ferrule into the disc
    for y in (-0.074, -0.050, -0.026): k.tube(y, y + 0.0040, 0.0098, 0.0090, RED, n=12, ch=0.0006)
    for y in (-0.062, -0.038): k.tube(y, y + 0.0030, 0.0093, 0.0085, BLUE, n=12, ink=False, hull=False)
    BY = -0.002
    for s in (1, -1):
        lp = lobe(0.0, BY, math.pi / 2 + s * (math.pi / 2 + 0.60), 0.040, 0.030)
        puff(k, lp, 0.0040, RED, side=WRAP, d=(0.0016, 0.0006))
        k.ribbon([(s * 0.008, BY - 0.003), (s * 0.020, BY - 0.012), (s * 0.028, BY - 0.015)], 0.0018, 0.0040, 0.0003, WHITE)
        tail = [(s * 0.004, BY - 0.002), (s * 0.012, BY - 0.018), (s * 0.017, BY - 0.036)]
        k.bandslab(tail, [0.0060, 0.0064, 0.0070], 0.0026, 0.0006, RED)
    puff(k, ell(0.0, BY, 0.0058, 0.0052, n=14), 0.0054, RED, side=WRAP, d=(0.0018, 0.0006))
    # pommel: wrapped bonbon, wrapper ends fan out to both sides (bow-tie silhouette)
    PY = -0.104
    collar(k, -0.095, -0.087, 0.0092, BRASS, glow=False)
    puff(k, ell(0.0, PY, 0.0118, 0.0110, n=20), 0.0078, BLUE, side=BLUE, d=(0.0030, 0.0010))
    for dx in (-0.006, 0.0, 0.006):
        k.ribbon([(dx - 0.004, PY - 0.009), (dx + 0.004, PY + 0.009)], 0.0024, 0.0078, 0.0003, WHITE)
    for s in (1, -1):
        fan = ccw([(s * 0.0105, PY - 0.0030), (s * 0.0150, PY - 0.0024), (s * 0.0290, PY - 0.0110), (s * 0.0310, PY), (s * 0.0290, PY + 0.0110), (s * 0.0150, PY + 0.0024), (s * 0.0105, PY + 0.0030)])
        k.slab(fan, 0.0034, 0.0007, BRASS)
        for f in (-0.6, 0.0, 0.6):
            k.ribbon([(s * 0.0160, PY + f * 0.002), (s * 0.0285, PY + f * 0.0090)], 0.0006, 0.0034, 0.0002, INK)
        k.tube(PY - 0.0034, PY + 0.0034, 0.0040, 0.0036, BRASS, n=8, ch=0.0005).data.transform(
            Matrix.Translation((s * 0.0120, PY, 0)) @ Matrix.Rotation(math.pi / 2, 4, 'Z') @ Matrix.Translation((0, -PY, 0)))
    fx = dfx((0, 0.080, T(0.15) + 0.0007), (0, 0.186, T(0.86) + 0.0007), ew=W(0.1), ey=0.072,
             extra={"Lolly": (0, LC, 0.0070), "Bow": (0, BY), "Bonbon": (0, PY), "Icing": (0, yb)})
    return finishDS(k, fx, TIP)

# ===================== 2. SURPRISE — the knife bursts out of an opened GIFT BOX: red polka-dot box with gold ribbon at the guard,
# the lid with its bow floats up the blade and golden light pours out of the gap; green "wrapping paper" blade with gold stars
# and a red ribbon stripe; pommel = big gold bow. (experiment: opening box / floating lid) =====================
def build_gift():
    k = KitDS("Dragon_Gift", "dgift")
    TIP = (0.0, 0.206)
    BX, BZ, B0, B1 = 0.0235, 0.0130, 0.006, 0.050
    # box
    box = rect(-BX, B0, BX, B1)
    k.slab(box, BZ, 0.0012, RED)
    for (x, y) in ((-0.014, 0.014), (0.014, 0.014), (-0.014, 0.042), (0.014, 0.042), (-0.017, 0.028), (0.017, 0.028), (0.0, 0.020), (0.0, 0.036)):
        if abs(x) > 0.006 and abs(y - 0.028) > 0.005 or (abs(x) < 0.001 and False):
            k.disc(x, y, 0.0026, BZ, 0.0004, 0.0, WHITE, n=10, ink=False)
    k.slab(rect(-BX - 0.0006, 0.0245, BX + 0.0006, 0.0315), BZ + 0.0007, 0.0005, BRASS)      # ribbon around the box
    k.slab(rect(-0.0040, B0 - 0.0006, 0.0040, B1 + 0.0006), BZ + 0.0007, 0.0005, BRASS)
    k.disc(0.0, 0.028, 0.0052, BZ + 0.0007, 0.0006, 0.0003, BRASS, n=12)
    k.gem(0.0, 0.028, 0.0034, BZ + 0.0010, h=0.0016, n=8, bezel=None)
    # golden light inside the box: glowing slab in the gap + light rays
    LY0, LY1 = 0.066, 0.076
    k.slab(rect(-BX + 0.0020, B1 - 0.004, BX - 0.0020, LY0 + 0.002), BZ - 0.0016, 0.0, BLUE, hull=False, glow=True, ink=False)
    for s in (1, -1):
        for (a, L, w) in ((0.12, 0.024, 0.0060), (0.50, 0.032, 0.0070), (0.90, 0.030, 0.0064), (1.30, 0.022, 0.0050)):
            b = (s * (BX - 0.007), 0.058); d = (s * math.cos(a), math.sin(a))
            dd = Vector(d).normalized(); nn = Vector((-dd.y, dd.x))
            tp = (b[0] + dd.x * L, b[1] + dd.y * L)
            ray = ccw([(b[0] + nn.x * w * 0.5, b[1] + nn.y * w * 0.5), tp, (b[0] - nn.x * w * 0.5, b[1] - nn.y * w * 0.5)])
            k.slab(ray, 0.0010, 0.0, BLUE, hull=False, glow=True, ink=False)
    # blade
    y0, y1 = 0.044, TIP[1]
    path = lambda t: (0.0, y0 + (y1 - y0) * t)
    W = lambda t: 0.0132 * (1 - t) ** 0.62 * (1 - 0.3 * t) + 0.0014 * (1 - t) + 0.0002
    T = lambda t: 0.0048 * (1 - t) ** 0.5 + 0.0005
    ts = [0, .05, .12, .2, .3, .4, .5, .6, .7, .8, .88, .94, .98, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=NAVY, inlay=RED)
    for i, t in enumerate((0.20, 0.36, 0.52, 0.67)):
        y = y0 + (y1 - y0) * t; w = W(t); u = (0.55 if i % 2 == 0 else -0.55) * w
        rr = 0.0036 - 0.0006 * i
        k.plate(star_poly(u, y, [rr] * 5, rr * 0.45, a0=math.pi), face_z(w, T(t), u), 0.0005, 0.0002, BRASS)
    for i, t in enumerate((0.28, 0.44, 0.60)):
        y = y0 + (y1 - y0) * t; w = W(t); u = (-0.55 if i % 2 == 0 else 0.55) * w
        k.disc(u, y, 0.0012, face_z(w, T(t), u), 0.0004, 0.0, WHITE, n=8, ink=False)
    # LID + BOW (floats up the blade)
    k.begin("Lid", anim="Float", axis="Y", amp=0.0030, freq=0.9, pivot=(0.0, 0.5 * (LY0 + LY1), 0.0),
            note="gift lid with its bow hovers up the blade and back: translate along local Y (knife axis), sine 0..+0.003 m at 0.9 Hz -> the box keeps 'opening'; pop it up x3 on throw")
    k.slab(rect(-BX - 0.0018, LY0, BX + 0.0018, LY1), BZ + 0.0016, 0.0010, RED)
    k.slab(rect(-0.0040, LY0 - 0.0006, 0.0040, LY1 + 0.0006), BZ + 0.0023, 0.0005, BRASS)
    for x in (-0.014, 0.014): k.disc(x, 0.5 * (LY0 + LY1), 0.0022, BZ + 0.0016, 0.0004, 0.0, WHITE, n=10, ink=False)
    for s in (1, -1):
        lp = lobe(s * 0.0030, LY1 + 0.0010, math.pi / 2 - s * 0.95, 0.034, 0.026, pw=0.5)
        puff(k, lp, 0.0044, BRASS, side=BRASS, d=(0.0018, 0.0006))
        k.ribbon([(s * 0.0060, LY1 + 0.004), (s * 0.0150, LY1 + 0.012), (s * 0.0200, LY1 + 0.015)], 0.0014, 0.0044, 0.0003, STEEL)
    puff(k, ell(0.0, LY1 + 0.0020, 0.0060, 0.0048, n=14), 0.0056, BRASS, d=(0.0018, 0.0006))
    k.end()
    # grip: green with gold ribbon rings
    collar(k, 0.000, 0.007, 0.0098, BRASS)
    grip_std(k, -0.086, 0.001, GUN, WRAP, BRASS, tilts=(0.30,))
    # pommel: big gold bow with tails
    PY = -0.096
    collar(k, -0.096, -0.086, 0.0096, BRASS, glow=False)
    for s in (1, -1):
        puff(k, lobe(0.0, PY - 0.004, -math.pi / 2 + s * 1.10, 0.034, 0.028, pw=0.5), 0.0046, RED, side=RED, d=(0.0018, 0.0006))
        k.ribbon([(s * 0.0050, PY - 0.008), (s * 0.0170, PY - 0.015), (s * 0.0250, PY - 0.016)], 0.0016, 0.0046, 0.0003, BRASS)
        k.bandslab([(s * 0.003, PY - 0.006), (s * 0.007, PY - 0.020), (s * 0.006, PY - 0.034)], [0.0060, 0.0068, 0.0076], 0.0028, 0.0006, RED)
    puff(k, ell(0.0, PY - 0.0045, 0.0068, 0.0058, n=14), 0.0060, BRASS, d=(0.0020, 0.0006))  # gold knot
    k.gem(0.0, PY - 0.0045, 0.0030, 0.0062, h=0.0014, n=8, bezel=None)
    fx = dfx((0, 0.068, T(0.12) + 0.0007), (0, 0.186, T(0.86) + 0.0007), ew=W(0.1), ey=0.064,
             extra={"Box": (0, 0.028, BZ), "Light": (0, 0.058), "Lid": (0, 0.071), "Bow": (0, PY - 0.004)})
    return finishDS(k, fx, TIP)

# ===================== 3. TOXIC — zombie butcher CLEAVER: wide rusty cleaver with a glowing toxic porthole and lime slime oozing
# from the spine; crossguard = a glowing toxic canister with a turning radiation badge; bandaged grip; pommel = an EYEBALL that
# looks around. =====================
def build_toxic():
    k = KitDS("Dragon_Toxic", "dtoxic")
    TIP = (0.0160, 0.204)
    SP, ED = -0.0270, 0.0160
    spine = [(SP, 0.046), (SP, 0.120), (SP + 0.0006, 0.176), (SP + 0.0030, 0.192)]
    front = [(SP + 0.0090, 0.198), (-0.004, 0.2015), (0.008, 0.2035), TIP]
    edge = [(ED + 0.0012, 0.170), (ED + 0.0018, 0.120), (ED + 0.0012, 0.080), (ED, 0.056), (ED - 0.006, 0.048)]
    poly = ccw(spine + front + edge + [(0.004, 0.044)])
    poly = [(x, 0.039 if abs(y - 0.044) < 1e-6 else (0.043 if abs(y - 0.046) < 1e-6 else y)) for (x, y) in poly]
    k.slab(poly, 0.0028, 0.0009, STEEL)
    face = inset(poly, 0.0040)
    k.plate(face, 0.0028, 0.0007, 0.0005, GUN)
    zf = 0.0035
    for (cx, cy, r) in ((0.004, 0.146, 0.0070), (0.008, 0.112, 0.0058)):
        blob = [(cx + r * (0.8 + 0.35 * rnd(i, cx)) * math.cos(2 * math.pi * i / 9), cy + r * (0.8 + 0.35 * rnd(i, cy)) * math.sin(2 * math.pi * i / 9)) for i in range(9)]
        k.plate(ccw(blob), zf, 0.0003, 0.0002, RED, ink=False)
    # hazard stripes at the heel
    hz = rect(-0.0225, 0.052, 0.0110, 0.064)
    k.plate(hz, zf, 0.0005, 0.0003, BRASS)
    for i in range(5):
        x = -0.0215 + i * 0.0072
        k.plate(ccw([(x, 0.0525), (x + 0.0034, 0.0525), (x + 0.0010, 0.0635), (x - 0.0024, 0.0635)]), zf + 0.0005, 0.0002, 0.0, GUN, ink=False)
    # toxic porthole (window through the blade)
    PX, PYH = -0.0120, 0.1770
    k.ring(PX, PYH, 0.0092, 0.0060, 0.0040, 0.0006, STEEL, n=16)
    k.disc(PX, PYH, 0.0062, 0.0, 0.0030, 0.0, BLUE, n=16, ink=False, glow=True)
    # slime: oozing ridge along the spine + drips running down the face (rounded, glowing)
    sl = [(SP - 0.0010, y) for y in lin(0.082, 0.168, 10)]
    k.bandslab(sl, [0.0050, 0.0074, 0.0060, 0.0080, 0.0062, 0.0076, 0.0058, 0.0072, 0.0054, 0.0036, 0.0016], 0.0040, 0.0007, BLUE)
    k.slab(band(sl[1:-2], 0.0022), 0.0044, 0.0, BLUE, hull=False, glow=True, ink=False)
    for (y, L, w) in ((0.092, 0.012, 0.0042), (0.108, 0.020, 0.0050), (0.126, 0.010, 0.0040), (0.142, 0.016, 0.0046), (0.158, 0.009, 0.0038)):
        dr = ccw(stadium(SP + 0.0010, y, SP + L, y, w * 0.5, n=3))
        k.plate(dr, zf, 0.0006, 0.0004, BLUE)
        k.disc(SP + L + 0.0006, y, w * 0.62, zf, 0.0008, 0.0004, BLUE, n=8)
        k.plate(band([(SP + 0.0020, y), (SP + L - 0.0010, y)], w * 0.50), zf + 0.0006, 0.0003, 0.0, BLUE, ink=False, glow=True)
    # canister crossguard
    GY = 0.034
    k.xtube(-0.036, 0.030, GY, 0.0082, BLUE, n=10, ch=0.0, ink=False, glow=True, hull=False)
    for (x0, x1) in ((-0.040, -0.033), (0.027, 0.034)):
        k.xtube(x0, x1, GY, 0.0098, STEEL, n=10, ch=0.0007)
    k.xtube(-0.043, -0.040, GY, 0.0060, GUN, n=8, ch=0.0005); k.xtube(0.034, 0.037, GY, 0.0060, GUN, n=8, ch=0.0005)
    k.begin("Bubbles", anim="Float", axis="X", amp=-0.0030, freq=1.4, pivot=(0.0, GY, 0.0),
            note="bubbles in the toxic canister rise: translate along local -X (screen up) 0..3 mm and snap back, 1.4 Hz (saw-tooth looks best)")
    for (x, y, r) in ((-0.030, GY - 0.003, 0.0016), (-0.024, GY + 0.003, 0.0011), (0.020, GY - 0.002, 0.0014), (0.024, GY + 0.003, 0.0010)):
        k.disc(x, y, r, 0.0062, 0.0006, 0.0003, WHITE, n=8)
    k.end()
    k.begin("Badge", anim="Spin", axis="Z", speed=50, pivot=(0.0, GY, 0.0),
            note="radiation badge turns 50 deg/s about local Z; x4 on throw")
    k.slab(circle(0.0, GY, 0.0138, 20), 0.0092, 0.0009, BRASS)
    k.ring(0.0, GY, 0.0145, 0.0120, 0.0094, 0.0006, GUN, n=20)
    for i in range(3):
        a = math.pi / 2 + i * 2 * math.pi / 3
        sec = [(0.0, GY)] + [(0.0108 * math.cos(a + d), GY + 0.0108 * math.sin(a + d)) for d in lin(-0.52, 0.52, 6)]
        k.plate(ccw([(0.0035 * math.cos(a + d), GY + 0.0035 * math.sin(a + d)) for d in lin(0.52, -0.52, 4)] + sec[1:]), 0.0092, 0.0005, 0.0003, GUN)
    k.disc(0.0, GY, 0.0024, 0.0092, 0.0006, 0.0002, GUN, n=10)
    k.plate(ccw(circle(0.0, GY, 0.0012, 8)), 0.0098, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.end()
    # grip: dirty bandage wraps + loose bandage tail
    collar(k, 0.002, 0.010, 0.0096, STEEL, glow=False)
    k.lathe([(0.0090, 0.0084), (0.0100, 0.0078), (0.0270, 0.0078), (0.0290, 0.0090)], [INK, GUN, INK], n=10)     # neck into the canister
    k.tube(0.0195, 0.0225, 0.0090, 0.0084, STEEL, n=10, ch=0.0005)
    k.tube(0.0135, 0.0165, 0.0086, 0.0080, n=8, ink=False, glow=True, hull=False)
    k.tube(-0.088, 0.004, 0.0098, 0.0090, GUN, n=10, ink=False)
    yb = -0.086
    for i in range(7):
        L = 0.0108
        k.tube(yb, yb + L, 0.0110, 0.0102, WRAP if i % 3 else WHITE, n=8, ch=0.0008, tilt=(0.16, -0.10, 0.06)[i % 3], bulge=0.0005)
        yb += L + 0.0018
    # pommel: eyeball (iris looks around)
    EY = -0.1080
    collar(k, -0.095, -0.087, 0.0094, STEEL, glow=False)
    eye = circle(0.0, EY, 0.0165, 22)
    puff(k, eye, 0.0098, WHITE, side=WHITE, d=(0.0036, 0.0012))
    for i in range(3):
        a = 0.4 + i * 2.0; r0 = 0.0152; r1 = 0.0092
        pts = [(r0 * math.cos(a), EY + r0 * math.sin(a)), ((r0 + r1) / 2 * math.cos(a + 0.15), EY + (r0 + r1) / 2 * math.sin(a + 0.15)), (r1 * math.cos(a - 0.05), EY + r1 * math.sin(a - 0.05))]
        k.ribbon(pts, 0.0006, 0.0098, 0.0002, RED)
    k.begin("Iris", anim="Float", axis="Y", amp=0.0022, freq=0.5, pivot=(0.0, EY, 0.0),
            note="the eyeball's iris looks around: translate along local Y +-2.2 mm, 0.5 Hz, add random holds; snaps toward the target on throw")
    k.disc(0.0, EY, 0.0078, 0.0098, 0.0008, 0.0004, NAVY, n=16)
    k.plate(ccw(circle(0.0, EY, 0.0066, 16)), 0.0106, 0.0003, 0.0, BLUE, ink=False, glow=True)
    k.disc(0.0, EY, 0.0034, 0.0109, 0.0004, 0.0, GUN, n=12, ink=False)
    k.disc(-0.0026, EY - 0.0022, 0.0013, 0.0113, 0.0003, 0.0, WHITE, n=8, ink=False)
    k.end()
    # toxic glow: glowing edge line + radioactive cracks on the face
    k.plate(band([(ED - 0.0028, 0.060), (ED - 0.0022, 0.120), (ED - 0.0024, 0.170), (ED - 0.0040, 0.196)], [0.0016, 0.0018, 0.0016, 0.0008]), zf, 0.0003, 0.0, BLUE, ink=False, glow=True)
    for pts in ([(-0.004, 0.072), (0.000, 0.084), (-0.002, 0.096), (0.004, 0.106)], [(0.000, 0.084), (0.007, 0.090)],
                [(-0.010, 0.124), (-0.004, 0.132), (-0.006, 0.146), (0.002, 0.156)], [(-0.004, 0.132), (0.006, 0.134)]):
        k.plate(band(pts, 0.0016), zf, 0.0003, 0.0, BLUE, ink=False, glow=True)
    fx = dfx((-0.006, 0.070, zf), (-0.006, 0.170, zf), ew=ED, ey=0.110,
             extra={"Canister": (0, GY), "Badge": (0, GY, 0.0092), "Porthole": (PX, PYH), "Slime": (SP, 0.120), "Eye": (0, EY, 0.0098)})
    return finishDS(k, fx, TIP)

# ===================== 4. FROST DEMON — huge curved ice-demon horns sweep from the guard toward the tip around a black demon crest
# with one big glowing violet eye; the blade is a cracked ice crystal with cyan light in the cracks (experiment: crystal blade);
# two ice shards float beside it; pommel = ice crystal cluster. =====================
def build_frost():
    k = KitDS("Dragon_Frost", "dfrost")
    TIP = (0.0, 0.205)
    R = [(0.0130, 0.046), (0.0172, 0.074), (0.0124, 0.098), (0.0150, 0.128), (0.0090, 0.166)]
    L = [(-0.0130, 0.046), (-0.0162, 0.088), (-0.0104, 0.114), (-0.0128, 0.148), (-0.0060, 0.176)]
    poly = ccw(R + [TIP] + L[::-1])
    k.slab(poly, 0.0036, 0.0010, STEEL)
    core = inset(poly, 0.0030)
    k.plate(core, 0.0036, 0.0002, 0.0, BLUE, ink=False, glow=True)
    # facets: cut the core into shards; gaps between them = glowing cracks
    cuts = [(0.35, 1.0, -0.082), (-0.40, 1.0, -0.106), (0.30, 1.0, -0.138), (-0.25, 1.0, -0.166)]
    pieces = []; rest = core
    for (a, b, c) in cuts:
        lo = clip_half(rest, -a, -b, -c); rest = clip_half(rest, a, b, c)
        if len(lo) >= 3: pieces.append(lo)
    pieces.append(rest)
    for i, pc in enumerate(pieces):
        if len(pc) < 3: continue
        pc = ccw(pc); sh = inset(pc, 0.0015)
        k.plate(sh, 0.0036, 0.0006, 0.0004, WHITE if i % 2 == 0 else BLUE)
        hi = clip_half(sh, -1.0, 0.0, -0.0015)                           # lit half (upper, x<-0.0015)
        if len(hi) >= 3: k.plate(ccw(hi), 0.0042, 0.0003, 0.0002, STEEL, ink=False)
    # crest + demon eye
    GY = 0.030
    crest = ccw([(-0.0210, 0.013), (-0.0255, 0.040), (-0.012, 0.056), (0.0, 0.060), (0.012, 0.056), (0.0255, 0.040), (0.0210, 0.013), (0.0, -0.002)])
    k.slab(crest, 0.0070, 0.0011, GUN, side=NAVY)
    k.plate(inset(crest, 0.0026), 0.0070, 0.0005, 0.0003, RED)
    k.plate(inset(crest, 0.0046), 0.0075, 0.0004, 0.0003, GUN)
    lens = ccw([(0.0160 * math.cos(a), GY + 0.0078 * math.sin(a) * (1 - 0.15 * math.cos(2 * a))) for a in lin(0, 2 * math.pi, 22)[:-1]])
    k.begin("Eye", anim="Pulse", axis="Z", amp=0.10, freq=0.7, pivot=(0.0, GY, 0.0),
            note="demon eye glows and 'breathes': uniform scale 1.0 -> 1.10, 0.7 Hz, Neon brightness in sync; blink (scale Y to 0.1) every ~4 s; flares on throw")
    gemshape(k, lens, 0.0072, 0.0030, 0.0022)
    k.plate(ccw([(-0.0130, GY), (0.0, GY - 0.0024), (0.0130, GY), (0.0, GY + 0.0024)]), 0.0100, 0.0004, 0.0, GUN, ink=False)
    k.end()
    # horns
    for s in (1, -1):
        hp = [(s * 0.0170, 0.026), (s * 0.0300, 0.022), (s * 0.0400, 0.030), (s * 0.0445, 0.044), (s * 0.0470, 0.058), (s * 0.0530, 0.070), (s * 0.0630, 0.077)]
        taper_strip(k, hp, 0.0170, 0.0006, 0.0056, NAVY, pw=1.2)
        for i in range(1, 5):
            p = Vector(hp[i]); q = Vector(hp[i + 1]); d = (q - p).normalized(); nn = Vector((-d.y, d.x))
            w = 0.0170 + (0.0006 - 0.0170) * (i / 6) ** 1.2
            k.ribbon([tuple(p + nn * w * 0.42), tuple(p - nn * w * 0.42)], 0.0012, 0.0056, 0.0003, GUN)
        k.plate(band(hp[3:], [0.0050, 0.0036, 0.0022, 0.0004]), 0.0056, 0.0003, 0.0, BLUE, ink=False, glow=True)
    # floating ice shards
    k.begin("Shards", anim="Float", axis="Y", amp=0.0018, freq=0.8, pivot=(0.0, 0.094, 0.0),
            note="two ice shards hover beside the blade inside the horns: translate along local Y +-1.8 mm, 0.8 Hz; spin out on throw")
    for (b, ang) in (((-0.0270, 0.088), 1.25), ((0.0270, 0.094), 1.90)):
        d = (math.cos(ang), math.sin(ang)); out, fac = crystal_poly(b, d, 0.022, 0.0090)
        k.slab(out, 0.0030, 0.0007, STEEL)
        k.plate(fac, 0.0030, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.end()
    # grip: obsidian core, navy wraps, ice-silver rings
    collar(k, 0.000, 0.008, 0.0098, BRASS)
    grip_std(k, -0.086, 0.001, GUN, NAVY, BRASS, tilts=(0.40,))
    # pommel: ice-crystal cluster
    collar(k, -0.095, -0.086, 0.0098, BRASS, glow=False)
    k.lathe([(-0.0950, 0.0080), (-0.0975, 0.0062), (-0.0990, 0.0040)], [INK, BRASS], n=10)
    for (ang, Lc, Wc) in ((-math.pi / 2, 0.036, 0.0140), (-math.pi / 2 - 0.62, 0.024, 0.0100), (-math.pi / 2 + 0.62, 0.024, 0.0100)):
        out, fac = crystal_poly((0.0, -0.090), (math.cos(ang), math.sin(ang)), Lc, Wc)
        k.slab(out, 0.0040, 0.0008, STEEL)
        k.plate(fac, 0.0040, 0.0004, 0.0, BLUE, ink=False, glow=True)
    fx = dfx((0, 0.060, 0.0038), (0, 0.170, 0.0038), ew=0.016, ey=0.074,
             extra={"Eye": (0, GY, 0.0100), "HornA": (-0.0630, 0.077), "HornB": (0.0630, 0.077), "Shards": (0, 0.094), "Pommel": (0, -0.120)})
    return finishDS(k, fx, TIP)

# ===================== 5. BOO — the knife is a cute GHOST: a big white ghost head with glowing eyes and a "Boo!" mouth sits at the
# guard, its arms up; its wavy spectral tail streams out into the blade (experiment: wavy ectoplasm blade); grip ends in a broken
# ghost chain. =====================
def build_ghost():
    k = KitDS("Dragon_Ghost", "dghost")
    HC, HR = 0.028, 0.0300; TIP = (0.0, 0.204)
    y0, y1 = HC, TIP[1]
    cx = lambda t: 0.0068 * math.sin(2 * math.pi * (t - 0.12) / 0.42) * sm((t - 0.10) / 0.18) * (1 - t) ** 0.6 if t > 0.10 else 0.0
    path = lambda t: (cx(t), y0 + (y1 - y0) * t)
    W = lambda t: 0.0170 * (1 - t) ** 0.85 + 0.0016 * math.sin(math.pi * t) + 0.0002
    T = lambda t: 0.0056 * (1 - t) ** 0.5 + 0.0005
    ts = [i / 17 for i in range(18)]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=WHITE, inlay=BLUE)
    k.gline(path, [0.16, 0.3, 0.45, 0.6, 0.75, 0.88], lambda t: 0.0011, lambda t: T(t) + 0.0006)
    # wispy side streaks (painted lavender) on the tail
    for s in (1, -1):
        for (t0, t1) in ((0.18, 0.40), (0.46, 0.66)):
            pts = []
            for t in lin(t0, t1, 7):
                u = s * W(t) * 0.55; pts.append((cx(t) + u, y0 + (y1 - y0) * t))
            zz = face_z(W(t0), T(t0), W(t0) * 0.55)
            k.ribbon(pts, 0.0016, zz, 0.0003, BLUE)
    # head
    head = circle(0.0, HC, HR, 36)
    puff(k, head, 0.0088, WHITE, side=WHITE, d=(0.0040, 0.0014))
    zf = 0.0088
    for su in (-1, 1):          # eyes: glowing cyan ovals with big dark pupils + highlight; pink cheeks
        ex, ey = U(0.0, HC, su * 0.0092, 0.0046)
        gemshape(k, ell(ex, ey, 0.0086, 0.0058, n=16), zf - 0.0004, 0.0016, 0.0012)
        px, py = U(0.0, HC, su * 0.0092 + su * 0.0008, 0.0036)
        k.plate(ccw(ell(px, py, 0.0056, 0.0040, n=14)), zf + 0.0011, 0.0003, 0.0, GUN, ink=False)
        hx, hy = U(0.0, HC, su * 0.0092 - 0.0018, 0.0080)
        k.plate(ccw(circle(hx, hy, 0.0016, 8)), zf + 0.0014, 0.0003, 0.0, WHITE, ink=False)
        cx_, cy_ = U(0.0, HC, su * 0.0185, -0.0060)
        k.plate(ccw(ell(cx_, cy_, 0.0030, 0.0044, n=12)), zf - 0.0006, 0.0004, 0.0, RED, ink=False)
    mx, my = U(0.0, HC, 0.0, -0.0108)
    mouth = ell(mx, my, 0.0068, 0.0054, n=16)
    k.plate(mouth, zf - 0.0006, 0.0006, 0.0003, GUN)
    tx, ty = U(0.0, HC, 0.0, -0.0140)
    k.plate(ccw(ell(tx, ty, 0.0026, 0.0038, n=10)), zf, 0.0003, 0.0, RED, ink=False)
    # stubby mitten arms out to the sides, raised a bit ("Boo!") — each waves
    for su, nm in ((-1, "ArmL"), (1, "ArmR")):
        sh = U(0.0, HC, su * 0.0200, -0.0180); hd = U(0.0, HC, su * 0.0380, -0.0280)
        k.begin(nm, anim="Sway", axis="Z", amp=12, freq=1.1, pivot=(sh[0], sh[1], 0.0),
                note=("left (grip side)" if su < 0 else "right (blade side)") + " ghost arm waves 'Boo!': rotate about local Z +-12 deg around the shoulder, 1.1 Hz, arms in opposite phase; big wave on throw")
        arm = ccw(stadium(sh[0], sh[1], hd[0], hd[1], 0.0072, n=6))
        puff(k, arm, 0.0072, WHITE, side=WHITE, d=(0.0020, 0.0008))
        k.end()
    # ectoplasm wisps curling off the back of the head (glow)
    for s in (1, -1):
        pts = [(s * 0.0080, HC - HR + 0.002), (s * 0.0140, HC - HR - 0.006), (s * 0.0100, HC - HR - 0.013), (s * 0.0040, HC - HR - 0.012)]
        k.slab(band(pts, [0.0040, 0.0034, 0.0024, 0.0008]), 0.0016, 0.0, BLUE, hull=False, glow=True, ink=False)
    # grip: violet with silver rings
    collar(k, -0.010, -0.002, 0.0094, BRASS)
    grip_std(k, -0.086, -0.008, NAVY, WRAP, BRASS, tilts=(0.30,))
    k.tube(-0.010, 0.004, 0.0090, 0.0084, NAVY, n=10, ch=0.0006)
    # pommel: broken ghost chain (two links, the last one in the cross plane) + spectral flame
    collar(k, -0.094, -0.086, 0.0092, BRASS, glow=False)
    k.lathe([(-0.0940, 0.0084), (-0.0965, 0.0070), (-0.0985, 0.0040)], [INK, BRASS], n=10)       # pommel cap
    k.ring(0.0, -0.1010, 0.0086, 0.0046, 0.0028, 0.0006, BRASS, n=16, sx=0.80)
    s0 = snap(k)
    k.ring(0.0, 0.0, 0.0086, 0.0046, 0.0028, 0.0006, BRASS, n=16, sx=0.80)
    xform_since(k, s0, Matrix.Translation((0, -0.1160, 0)) @ Matrix.Diagonal((1, 1, 1 / FAT, 1)) @ Matrix.Rotation(math.pi / 2, 4, 'Y'))
    k.ring(0.0035, -0.1300, 0.0084, 0.0046, 0.0026, 0.0006, BRASS, n=16, sx=0.80)
    k.slab(clip_half(circle(0.0035, -0.1300, 0.0085, 16), 1.0, 0.0, -0.0040), 0.0030, 0.0, BLUE, hull=False, glow=True, ink=False)
    fx = dfx((cx(0.2), 0.064, T(0.2) + 0.0007), (cx(0.8), 0.170, T(0.8) + 0.0007), ew=W(0.2), ey=0.064,
             extra={"Head": (0, HC, zf), "ArmL": U(0.0, HC, -0.040, -0.030), "ArmR": U(0.0, HC, 0.040, -0.030), "Chain": (0, -0.120)})
    return finishDS(k, fx, TIP)

BUILDERS = {"Dragon_Candy": build_candy, "Dragon_Gift": build_gift, "Dragon_Toxic": build_toxic, "Dragon_Frost": build_frost, "Dragon_Ghost": build_ghost}
NAMES = {"Dragon_Candy": "1_candy", "Dragon_Gift": "2_gift", "Dragon_Toxic": "3_toxic", "Dragon_Frost": "4_frost", "Dragon_Ghost": "5_ghost"}
