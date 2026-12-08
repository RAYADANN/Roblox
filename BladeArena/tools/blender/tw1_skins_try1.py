# 5 Twin Fang skins v1 (kid-friendly themes). Builders use screen coords P(sy, up). exec() after tw1_lib.py
Y0F, Y0R = 0.040, -0.054          # blade roots (front / rear)

def lin_(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]
def bump(t, c, w): return math.exp(-((t - c) / w) ** 2)
TSB = [0, .04, .1, .17, .25, .34, .43, .52, .61, .69, .77, .84, .9, .95, .98]

# ===================== 1. PUMPKIN (Halloween): glowing jack-o'-lantern centre + ghost, purple "smile" blades with spider webs
def web(k, o, angs, R, rings, inside, z):
    """spider web from screen point o: radial threads at angles angs (deg), arcs at radii rings; clipped to inside(sy,up)."""
    for a in angs:
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a)); pts = []
        for i in range(0, 11):
            r = R * i / 10; q = (o[0] + r * ca, o[1] + r * sa)
            if i > 0 and not inside(q): break
            pts.append(q)
        if len(pts) > 1: k.ribbon(PL(pts), 0.0009, z, 0.0003, STEEL)
    for rr in rings:
        seg = []
        for a in lin_(angs[0], angs[-1], 6):
            q = (o[0] + rr * math.cos(math.radians(a)), o[1] + rr * math.sin(math.radians(a)))
            if inside(q): seg.append(q)
            else:
                if len(seg) > 1: k.ribbon(PL(seg), 0.0008, z, 0.0003, STEEL)
                seg = []
        if len(seg) > 1: k.ribbon(PL(seg), 0.0008, z, 0.0003, STEEL)

def build_pumpkin():
    k = KitTW("TwinFang_Pumpkin", "pumpkin")
    tips = {}
    for (y0, d, L, wm) in ((Y0F, 1, 0.155, 0.0150), (Y0R, -1, 0.118, 0.0135)):
        cu = lambda t: 0.011 * t * t
        hw = lambda t, wm=wm: wm * (1 - t) ** 0.6 * (0.9 + 0.55 * t)
        zf, poly = fblade(k, y0, d, L, hw, hw, TSB, cu, edge=STEEL, face=NAVY)
        fpoly = inset(poly, 0.0042)
        inside = lambda q, fp=fpoly: pinpoly(fp, P(*q))
        o = (y0 + d * 0.003, cu(0.02) + hw(0.02) - 0.0035)
        angs = [-8, -30, -55, -80] if d > 0 else [-172, -150, -125, -100]
        web(k, o, angs, 0.045, (0.011, 0.021, 0.031), inside, zf)
        gl = [bpt(y0, d, L, t, cu, -0.0030 * (1 - t)) for t in lin_(0.30, 0.86, 8)]
        glow_line(k, gl, [0.0036 * (1 - 0.7 * i / 8) for i in range(9)], zf + 0.0001)
        tips[d] = P(y0 + d * L, cu(1.0))
        # vine guard: C-shaped green vine hugging the blade root + curl
        gx = y0 - d * 0.004
        vine = [(gx + d * 0.003, -0.016), (gx - d * 0.001, -0.009), (gx - d * 0.002, 0.0), (gx - d * 0.001, 0.009), (gx + d * 0.003, 0.016),
                (gx + d * 0.008, 0.019), (gx + d * 0.010, 0.015), (gx + d * 0.007, 0.0125)]
        k.bandslab(PL(vine), [0.0030, 0.0044, 0.0048, 0.0044, 0.0036, 0.0028, 0.0020, 0.0012], 0.0052, 0.0007, BLUE)
        k.gem(*P(gx + d * 0.003, -0.016), 0.0021, 0.0052, h=0.0012, n=6, bezel=BLUE, bezel_w=0.0006)
    # grip: witch-stocking stripes orange / black
    grip(k, GUN, ((0.016, 0.033, (RED, GUN)), (-0.045, -0.030, (GUN, RED))), n_each=4, gap=0.0006, tilt=0.0)
    ferrule(k, 0.033, 0.037, 0.0112, WRAP); ferrule(k, -0.0505, -0.0455, 0.0112, WRAP)
    # pumpkin (anim: wobbles on its bottom)
    cy = 0.004; S = 1.25
    k.begin("Pumpkin", anim="Sway", axis="Z", amp=5, freq=0.9, pivot=(*P(YC, cy - 0.025), 0.0),
            note="jack-o'-lantern wobbles: rotate about local Z +-5 deg around its bottom")
    pts = []
    for i in range(48):
        a = 2 * math.pi * i / 48; rip = 1 + 0.035 * math.cos(6 * a)
        sy = 0.0330 * math.cos(a) * rip; up = 0.0255 * math.sin(a) * rip
        if math.sin(a) > 0: up -= 0.0050 * math.sin(a) ** 10
        else: up += 0.0025 * (-math.sin(a)) ** 10
        pts.append((YC + sy, cy + up))
    puff(k, PP(pts), 0.0135, RED, d=(0.0040, 0.0014))
    for (s, v0, v1) in ((-0.0255, -0.80, 0.80), (0.0255, -0.80, 0.80), (-0.0100, 0.66, 0.86), (0.0100, 0.66, 0.86)):
        rib = [(YC + s * math.sqrt(max(0.0, 1 - v * v)) ** 0.6, cy + 0.0215 * v) for v in lin_(v0, v1, 6)]
        k.ribbon(PL(rib), 0.0013, 0.0133, 0.0003, INK)
    for (pts_, mat) in ((((-0.0160, 0.0015), (-0.0040, 0.0015), (-0.0100, 0.0120)), None),
                        (((0.0160, 0.0015), (0.0040, 0.0015), (0.0100, 0.0120)), None),
                        (((-0.0026, -0.0024), (0.0026, -0.0024), (0.0, 0.0024)), None),
                        (((-0.0180, -0.0035), (-0.0090, -0.0064), (-0.0074, -0.0064), (-0.0060, -0.0098), (-0.0046, -0.0068), (0.0070, -0.0068),
                          (0.0180, -0.0035), (0.0138, -0.0108), (0.0076, -0.0138), (0.0060, -0.0104), (0.0044, -0.0142), (-0.0040, -0.0148),
                          (-0.0138, -0.0108)), None)):
        poly = PP([(YC + a * S, cy + b * S) for a, b in pts_])
        k.plate(inset(poly, -0.0008), 0.0132, 0.0004, 0.0, GUN, ink=False)
        k.plate(poly, 0.0134, 0.0005, 0.0, NAVY, ink=False, glow=True)
    # witch hat (tilted, curled tip)
    hat = [(-0.0170, 0.0285), (0.0140, 0.0335), (0.0085, 0.0450), (0.0130, 0.0560), (0.0230, 0.0620), (0.0255, 0.0585),
           (0.0185, 0.0570), (0.0115, 0.0520), (0.0040, 0.0500), (-0.0030, 0.0430)]
    k.slab(PP([(YC + a, cy + b) for a, b in hat]), 0.0060, 0.0008, WRAP)
    k.bandslab(PL([(YC - 0.0300, cy + 0.0240), (YC, cy + 0.0290), (YC + 0.0270, cy + 0.0340)]), [0.0042, 0.0050, 0.0042], 0.0072, 0.0008, WRAP)
    hb = PP([(YC - 0.0155, cy + 0.0300), (YC + 0.0128, cy + 0.0346), (YC + 0.0110, cy + 0.0390), (YC - 0.0128, cy + 0.0348)])
    k.plate(hb, 0.0060, 0.0005, 0.0004, RED)
    k.plate(PP([(YC - 0.0020, cy + 0.0312), (YC + 0.0030, cy + 0.0320), (YC + 0.0024, cy + 0.0372), (YC - 0.0026, cy + 0.0364)]), 0.0064, 0.0004, 0.0003, BRASS)
    k.end()
    # ghost (anim: floats up and down)
    gx, gy = YC - 0.041, 0.024; G = 1.2
    k.begin("Ghost", anim="Float", axis="X", amp=0.0022, freq=0.7, pivot=(*P(gx, gy), 0.0),
            note="little ghost bobs up/down along local X (screen up) +-2.2 mm")
    gp = []
    for i in range(13):
        a = math.pi * i / 12; gp.append((0.0086 * math.cos(a), 0.0035 + 0.0086 * math.sin(a)))
    gp += [(-0.0090, -0.0050), (-0.0098, -0.0110)]
    for i in range(1, 12):
        f = i / 12; gp.append((-0.0098 + 0.0196 * f, -0.0110 + 0.0022 * math.sin(3 * math.pi * f) ** 2))
    gp += [(0.0098, -0.0110), (0.0090, -0.0050)]
    gpoly = PP([(gx + a * G, gy + b * G) for a, b in gp])
    puff(k, gpoly, 0.0062, WHITE, d=(0.0026, 0.0010))
    for e in (-0.0040, 0.0040):
        k.plate(ell(*P(gx + e, gy + 0.0034), 0.0029, 0.0019, 0.0, 10), 0.0060, 0.0004, 0.0, GUN, ink=False)
        k.plate(circle(*P(gx + e + 0.0008, gy + 0.0042), 0.0007, 6), 0.0063, 0.0003, 0.0, WHITE, ink=False)
    k.plate(ell(*P(gx, gy - 0.0036), 0.0022, 0.0016, 0.0, 10), 0.0060, 0.0004, 0.0, GUN, ink=False)
    for e in (-0.0074, 0.0074):
        k.plate(ell(*P(gx + e, gy - 0.0012), 0.0012, 0.0019, 0.0, 8), 0.0059, 0.0003, 0.0, RED, ink=False)
    k.end()
    fx = tfx((*bpt(Y0F, 1, 0.155, 0.35, lambda t: 0.011 * t * t), 0.0040), (*bpt(Y0F, 1, 0.155, 0.80, lambda t: 0.011 * t * t), 0.0035),
             tips[1], tips[-1], extra={"Pumpkin": P(YC, cy), "Ghost": P(gx, gy), "Hat": P(YC + 0.020, cy + 0.058)})
    return finishTW(k, fx, tips[1])

# ===================== 2. PHOTON (neon double saber): two energy blades cyan / magenta in an S-curve, chrome hilt, reactor core
def energy_blade(k, y0, d, L, cu, w, Tz, gem):
    path = lambda t: P(y0 + d * L * t, cu(t))
    def sec(t):
        ww = max(w(t), 2e-5); tz = max(Tz * min(1.0, ww / 0.0050), 2e-5)
        return [(ww, 0, BLUE), (0.55 * ww, tz, BLUE), (-0.55 * ww, tz, BLUE), (-ww, 0, BLUE), (-0.55 * ww, -tz, BLUE), (0.55 * ww, -tz, BLUE)]
    ob = k.blade(path, lin_(0, 1, 16), sec, hull=False, glow=True, cap0=BLUE)
    if gem: to_gem(k, ob)
    def core(t):
        ww = max(0.36 * w(t), 2e-5); tz = max(1.10 * Tz * min(1.0, w(t) / 0.0050), 2e-5)
        return [(ww, 0, WHITE), (0.5 * ww, tz, WHITE), (-0.5 * ww, tz, WHITE), (-ww, 0, WHITE), (-0.5 * ww, -tz, WHITE), (0.5 * ww, -tz, WHITE)]
    k.blade(path, lin_(0.0, 0.96, 14), core, hull=False, cap0=WHITE)

def build_photon():
    k = KitTW("TwinFang_Photon", "photon")
    yF0, yR0 = 0.045, -0.059
    LF, LR = 0.150, 0.113
    w = lambda t: 0.0068 * min(1.0, (1 - t) / 0.20) ** 0.6 + 0.0016 * bump(t, 0.0, 0.07)
    cuF = lambda t: 0.012 * t * t; cuR = lambda t: -0.012 * t * t
    energy_blade(k, yF0 - 0.002, 1, LF + 0.002, cuF, w, 0.0030, False)
    energy_blade(k, yR0 + 0.002, -1, LR + 0.002, cuR, w, 0.0030, True)
    tipF, tipR = P(yF0 + LF, cuF(1)), P(yR0 - LR, cuR(1))
    # emitters (front at +y, rear mirrored about YC)
    for d in (1, -1):
        m = (lambda y: y) if d > 0 else (lambda y: 2 * YC - y)
        prof = [(0.025, 0.0102), (0.0275, 0.0120), (0.0345, 0.0120), (0.0365, 0.0138), (0.0440, 0.0152), (0.0450, 0.0118)]
        pr = [(m(y), r) for y, r in prof]
        if d < 0: pr = pr[::-1]
        mats = [INK, STEEL, INK, WHITE, INK] if d > 0 else [INK, WHITE, INK, STEEL, INK]
        k.lathe(pr, mats, n=14, rzk=0.80)
        a, b = sorted((m(0.0390), m(0.0410)))
        k.tube(a, b, 0.0156, 0.0126, n=14, ink=False, glow=True, hull=False)
        if d < 0: to_gem(k, k.glow[-1])
        a, b = sorted((m(0.0290), m(0.0330)))
        k.tube(a, b, 0.0124, 0.0100, RED if d < 0 else BLUE, n=12, ch=0.0005, hull=False)
        s = 1 if d > 0 else -1
        fin = [(m(0.0300), s * 0.0105), (m(0.0430), s * 0.0125), (m(0.0470), s * 0.0215), (m(0.0420), s * 0.0225), (m(0.0330), s * 0.0150)]
        fp = PP(fin); k.slab(fp, 0.0030, 0.0007, STEEL)
        k.plate(band(PL([(m(0.0350), s * 0.0140), (m(0.0435), s * 0.0200)]), 0.0018), 0.0030, 0.0004, 0.0003, RED if d < 0 else BLUE)
    # grip: black ribs
    k.tube(-0.040, 0.026, 0.0100, 0.0080, GUN, n=10, ink=False)
    for (a, b) in ((0.0120, 0.0250), (-0.0390, -0.0260)):
        for i in range(4):
            ya = a + i * (b - a) / 4
            k.tube(ya + 0.0004, ya + (b - a) / 4 - 0.0004, 0.0112, 0.0090, WRAP, n=8, ch=0.0007)
    # reactor ring + split core
    k.ring(0.0, YC, 0.0250, 0.0152, 0.0092, 0.0008, STEEL, inner=GUN, n=28)
    half = lambda s: ccw([(0.0, YC)] + [(0.0130 * math.cos(a), YC + s * 0.0130 * math.sin(a)) for a in lin_(-math.pi / 2, math.pi / 2, 10)][::1])
    hF = ccw([P(YC, 0)] + [P(YC + 0.0154 * math.cos(a), 0.0154 * math.sin(a)) for a in lin_(-math.pi / 2, math.pi / 2, 10)])
    hR = ccw([P(YC, 0)] + [P(YC - 0.0154 * math.cos(a), 0.0154 * math.sin(a)) for a in lin_(-math.pi / 2, math.pi / 2, 10)])
    k.slab(hF, 0.0076, 0.0, BLUE, hull=False, glow=True, ink=False)
    gR = k.slab(hR, 0.0076, 0.0, BLUE, hull=False, glow=True, ink=False); to_gem(k, gR)
    k.slab(PP([(YC - 0.0010, -0.0156), (YC + 0.0010, -0.0156), (YC + 0.0010, 0.0156), (YC - 0.0010, 0.0156)]), 0.0080, 0.0004, WHITE)
    k.disc(*P(YC, 0), 0.0030, 0.0080, 0.0005, 0.0003, WHITE, n=10)
    # stabiliser fins top / bottom
    for s in (1, -1):
        fin = [(YC - 0.0120, s * 0.0220), (YC + 0.0120, s * 0.0220), (YC + 0.0050, s * 0.0360), (YC - 0.0050, s * 0.0360)]
        k.slab(PP(fin), 0.0050, 0.0007, STEEL)
        k.plate(PP([(YC - 0.0062, s * 0.0262), (YC + 0.0062, s * 0.0262), (YC + 0.0034, s * 0.0322), (YC - 0.0034, s * 0.0322)]),
                0.0050, 0.0004, 0.0003, BLUE if s > 0 else RED)
    k.begin("Rotor", anim="Spin", axis="Z", speed=160, pivot=(0.0, YC, 0.0),
            note="reactor rotor turns in the blade plane (local Z) 160 deg/s")
    for zc in (0.0094, -0.0094):
        k.ringz(0.0, YC, lambda a: 0.0222 + (0.0024 if math.cos(3 * a) > 0.8 else 0.0), 0.0180, 0.0006, zc=zc, mat=WHITE, n=36)
    k.end()
    fx = tfx((*P(yF0 + LF * 0.3, cuF(0.3)), 0.0), (*P(yF0 + LF * 0.8, cuF(0.8)), 0.0), tipF, tipR, ew=0.008,
             extra={"Core": P(YC, 0), "EmitterF": P(0.045, 0), "EmitterR": P(-0.059, 0)})
    return finishTW(k, fx, tipF)

# ===================== 3. ANGEL & DEMON: white-gold feather blade + halo  vs  black-red horn blade + horn + tail
def build_angel():
    k = KitTW("TwinFang_AngelDemon", "angel")
    # angel feather blade (front)
    LF = 0.155; cuF = lambda t: 0.006 * t * t
    hU = lambda t: 0.0105 * (1 - t) ** 0.55 * (0.75 + 0.45 * math.sin(math.pi * t))
    hL = lambda t: 0.0160 * (1 - t) ** 0.65 * (0.80 + 0.55 * math.sin(math.pi * t))
    zf, poly = fblade(k, Y0F, 1, LF, hU, hL, TSB, cuF, edge=BRASS, face=WHITE)
    for t in lin_(0.12, 0.78, 7):
        for (s, hh) in ((1, hU), (-1, hL)):
            a = bpt(Y0F, 1, LF, t, cuF, s * 0.0020)
            dt = 0.055
            b = bpt(Y0F, 1, LF, max(0.0, t - dt), cuF, s * max(0.0024, hh(t) - 0.0048))
            k.ribbon([a, b], 0.0013, zf, 0.0003, BLUE)
    q = [bpt(Y0F, 1, LF, t, cuF) for t in lin_(0.0, 0.92, 10)]
    k.plate(band(q, [0.0034 - 0.0024 * i / 10 for i in range(11)]), zf, 0.0004, 0.0003, BRASS)
    glow_line(k, [bpt(Y0F, 1, LF, t, cuF) for t in lin_(0.04, 0.80, 8)], [0.0013 - 0.0007 * i / 8 for i in range(9)], zf + 0.0004)
    tipF = P(Y0F + LF, cuF(1))
    # demon horn blade (rear)
    LR = 0.118; cuR = lambda t: -0.020 * t * t
    hR = lambda t: 0.0135 * (1 - t) ** 0.75
    zr, poly = fblade(k, Y0R, -1, LR, hR, hR, TSB, cuR, edge=RED, face=GUN)
    for t in lin_(0.10, 0.70, 5):
        w_ = hR(t) - 0.0034
        k.ribbon([bpt(Y0R, -1, LR, t + 0.03, cuR, w_), bpt(Y0R, -1, LR, t, cuR, 0.0), bpt(Y0R, -1, LR, t + 0.03, cuR, -w_)], 0.0016, zr, 0.0004, NAVY)
    crack = [(0.05, 0.0), (0.18, 0.0022), (0.30, -0.0016), (0.44, 0.0016), (0.58, -0.0010), (0.74, 0.0006)]
    gl = glow_line(k, [bpt(Y0R, -1, LR, t, cuR, o) for t, o in crack], [0.0018, 0.0016, 0.0014, 0.0012, 0.0010, 0.0007], zr + 0.0004)
    to_gem(k, gl)
    tipR = P(Y0R - LR, cuR(1))
    # guards
    k.slab(PP([(0.0345, -0.0150), (0.0410, -0.0150), (0.0420, 0.0130), (0.0355, 0.0130)]), 0.0060, 0.0008, BRASS)
    for s in (1, -1): k.gem(*P(0.0382, s * 0.0110), 0.0022, 0.0060, h=0.0012, n=6, bezel=WHITE, bezel_w=0.0007)
    k.slab(PP([(-0.0545, -0.0140), (-0.0480, -0.0140), (-0.0470, 0.0140), (-0.0535, 0.0140)]), 0.0060, 0.0008, GUN)
    for s in (1, -1): k.slab(PP([(-0.0545, s * 0.0130), (-0.0470, s * 0.0130), (-0.0560, s * 0.0215)]), 0.0050, 0.0007, RED)
    # grip: white / black halves
    grip(k, GUN, ((0.0140, 0.0335, (WHITE,)), (-0.0465, -0.0270, (WRAP,))), n_each=3)
    ferrule(k, 0.0105, 0.0140, 0.0128, BRASS); ferrule(k, -0.0270, -0.0235, 0.0128, RED)
    # split medallion
    R = 0.0240
    k.slab(circle(*P(YC, 0), R, 28), 0.0105, 0.0008, BRASS)
    hF = ccw([P(YC + 0.0008, 0)] + [P(YC + 0.0008 + 0.0196 * math.cos(a), 0.0196 * math.sin(a)) for a in lin_(-math.pi / 2, math.pi / 2, 12)])
    hB = ccw([P(YC - 0.0008, 0)] + [P(YC - 0.0008 - 0.0196 * math.cos(a), 0.0196 * math.sin(a)) for a in lin_(-math.pi / 2, math.pi / 2, 12)])
    k.plate(hF, 0.0105, 0.0005, 0.0004, WHITE); k.plate(hB, 0.0105, 0.0005, 0.0004, GUN)
    k.plate(star_poly(*P(YC + 0.0092, 0), [0.0115, 0.0075, 0.0115, 0.0075], 0.0032), 0.0110, 0.0006, 0.0, NAVY, ink=False, glow=True)
    fl = [(-0.0001, -0.0080), (0.0042, -0.0030), (0.0040, 0.0030), (0.0012, 0.0080), (0.0004, 0.0035), (-0.0016, 0.0062),
          (-0.0040, 0.0020), (-0.0038, -0.0035)]
    g = k.plate(PP([(YC - 0.0095 + a * 1.3, b * 1.3) for a, b in fl]), 0.0110, 0.0006, 0.0, NAVY, ink=False, glow=True); to_gem(k, g)
    # demon horn on the dark side
    horn = [(YC - 0.0090, 0.0190), (YC - 0.0140, 0.0300), (YC - 0.0235, 0.0385), (YC - 0.0335, 0.0410), (YC - 0.0410, 0.0385)]
    k.bandslab(PL(horn), [0.0105, 0.0086, 0.0062, 0.0036, 0.0008], 0.0064, 0.0008, RED)
    k.plate(band(PL(horn[2:]), [0.0040, 0.0022, 0.0006]), 0.0060, 0.0004, 0.0003, GUN)
    # halo (anim float) above the light side
    hx, hy = YC + 0.0110, 0.0380
    k.begin("Halo", anim="Float", axis="X", amp=0.0018, freq=0.8, pivot=(*P(hx, hy), 0.0),
            note="angel halo bobs along local X (screen up) +-1.8 mm")
    ob = k.ring(0.0, 0.0, 0.0155, 0.0110, 0.0017, 0.0004, BRASS, n=28, glow=True)
    xf(ob, Matrix.Translation((*P(hx, hy), 0.0)) @ Matrix.Rotation(math.radians(62), 4, 'Y'))
    k.end()
    # demon tail (anim sway) under the dark guard
    k.begin("Tail", anim="Sway", axis="Z", amp=10, freq=1.0, pivot=(*P(-0.0400, -0.0105), 0.0),
            note="devil tail swings about local Z +-10 deg at its root under the rear grip")
    tail = [(-0.0400, -0.0105), (-0.0395, -0.0190), (-0.0345, -0.0255), (-0.0270, -0.0270), (-0.0215, -0.0245)]
    k.bandslab(PL(tail), [0.0034, 0.0030, 0.0026, 0.0022, 0.0018], 0.0034, 0.0006, RED)
    sp = [(-0.0230, -0.0250), (-0.0185, -0.0310), (-0.0120, -0.0240), (-0.0175, -0.0225), (-0.0170, -0.0175)]
    k.slab(PP(sp), 0.0036, 0.0007, RED)
    k.end()
    fx = tfx((*bpt(Y0F, 1, LF, 0.35, cuF), 0.004), (*bpt(Y0F, 1, LF, 0.80, cuF), 0.004), tipF, tipR,
             extra={"Halo": P(hx, hy), "Medallion": P(YC, 0), "Horn": P(YC - 0.040, 0.039), "Tail": P(-0.018, -0.026)})
    return finishTW(k, fx, tipF)

# ===================== 4. UFO: flying saucer with a little green alien, tractor beam onto the grip, retro-fin blades
def build_ufo():
    k = KitTW("TwinFang_UFO", "ufo")
    tips = {}
    for (y0, d, L, wm) in ((Y0F, 1, 0.155, 0.0120), (Y0R, -1, 0.118, 0.0110)):
        cu = lambda t: 0.0
        fin = lambda t, wm=wm: wm * (1 - t) ** 0.7 + 0.0105 * (bump(t, 0.13, 0.09) if t < 0.13 else bump(t, 0.13, 0.06))
        base = lambda t, wm=wm: wm * (1 - t) ** 0.7
        hU, hL = (fin, base) if d > 0 else (base, fin)
        ts = sorted(set(TSB + [0.07, 0.13, 0.20]))
        zf, poly = fblade(k, y0, d, L, hU, hL, ts, cu, edge=STEEL, face=NAVY)
        for off in (0.0024, -0.0024):
            glow_line(k, [bpt(y0, d, L, t, cu, off * (1 - t)) for t in lin_(0.22, 0.86, 6)], [0.0011 - 0.0005 * i / 6 for i in range(7)], zf + 0.0001)
        for t in (0.30, 0.48, 0.64):
            for zz in (zf + 0.0001, -zf - 0.0001):
                k.ring(*bpt(y0, d, L, t, cu), 0.0034 * (1 - t * 0.6), 0.0021 * (1 - t * 0.6), 0.0003, 0.0, BLUE, n=12, zc=zz, ink=False, hull=False, glow=True)
        s = 1 if d > 0 else -1
        k.plate(band([bpt(y0, d, L, t, cu, s * (fin(t) - 0.0045)) for t in lin_(0.06, 0.20, 4)], 0.0030), zf, 0.0004, 0.0003, RED)
        tips[d] = P(y0 + d * L, 0.0)
        # antenna guard: rod with ball tips
        gy_ = y0 - d * 0.0035
        k.slab(PP([(gy_ - 0.0022, -0.0170), (gy_ + 0.0022, -0.0170), (gy_ + 0.0022, 0.0170), (gy_ - 0.0022, 0.0170)]), 0.0050, 0.0007, STEEL)
        for e in (1, -1): sphere(k, P(gy_, e * 0.0190)[1], 0.0030, n=10, rings=5, cx=P(gy_, e * 0.0190)[0], gem=True)
    grip(k, GUN, ((0.010, 0.0335, (WRAP, WHITE)), (-0.0465, -0.0240, (WHITE, WRAP))), n_each=4, gap=0.0008)
    ferrule(k, 0.0335, 0.0370, 0.0112, STEEL); ferrule(k, -0.0500, -0.0465, 0.0112, STEEL)
    k.tube(-0.0230, 0.0090, 0.0114, 0.0090, NAVY, n=12, ch=0.0008)
    # tractor beam (static) from saucer down to the grip
    sh = 0.036; SS = 1.25   # saucer centre height (screen up), saucer scale
    bm = k.lathe([(0.0090, 0.0150), (0.0300, 0.0082)], [BLUE], n=14, rzk=0.80, hull=False, glow=True)
    xf(bm, Matrix.Translation((0, YC, 0)) @ Matrix.Rotation(math.pi / 2, 4, 'Z'))
    for hh, rr in ((0.0230, 0.0112), (0.0150, 0.0138)):
        rg = k.lathe([(hh - 0.0007, rr + 0.0004), (hh + 0.0007, rr + 0.0004)], [BLUE], n=14, rzk=0.80, hull=False, glow=True)
        xf(rg, Matrix.Translation((0, YC, 0)) @ Matrix.Rotation(math.pi / 2, 4, 'Z')); to_gem(k, rg)
    # saucer (anim spin about its vertical axis = local X)
    k.begin("Saucer", anim="Spin", axis="X", speed=120, pivot=(*P(YC, sh), 0.0),
            note="flying saucer spins about its own vertical axis (local X, screen up) 120 deg/s with its rim lights and alien")
    M = Matrix.Translation((*P(YC, sh), 0)) @ Matrix.Rotation(math.pi / 2, 4, 'Z')
    prof = [(-0.0042, 0.0001), (-0.0045, 0.0095), (-0.0022, 0.0238), (-0.0007, 0.0275), (0.0007, 0.0275), (0.0022, 0.0238), (0.0042, 0.0135), (0.0046, 0.0001)]
    xf(k.lathe([(y * SS, r * SS) for y, r in prof], [NAVY, STEEL, INK, RED, INK, STEEL, WHITE], n=22, rzk=0.62), M)
    xf(k.lathe([(y * SS, r * SS) for y, r in [(0.0040, 0.0118), (0.0050, 0.0124), (0.0062, 0.0118), (0.0063, 0.0001)]], [INK, BRASS, INK], n=18, rzk=0.62), M)
    for i in range(8):
        a = 2 * math.pi * i / 8 + math.pi / 8
        o = sphere(k, 0.0, 0.0028, n=8, rings=4, gem=True)
        xf(o, M @ Matrix.Translation((0.0272 * SS * math.cos(a), 0.0, 0.0272 * SS * 0.62 * math.sin(a))))
    # alien head (flat cutout, faces both sides)
    ax, ay = YC, sh + 0.0188; A = 1.3
    head = []
    for i in range(24):
        a = 2 * math.pi * i / 24; c, s_ = math.cos(a), math.sin(a)
        r = 0.0082 if s_ > 0 else 0.0082 * (1 - 0.45 * (-s_) ** 1.4)
        head.append((ax + A * r * c * (1.0 if s_ > 0 else 0.92), ay + A * (0.0010 + (0.0072 * s_ if s_ > 0 else 0.0105 * s_))))
    puff(k, PP(head), 0.0060, BLUE, d=(0.0022, 0.0008))
    for e in (-1, 1):
        eye = ell(*P(ax + e * 0.0052, ay - 0.0003), 0.0034, 0.0052, e * 0.55, 12)
        k.plate(eye, 0.0058, 0.0004, 0.0, GUN, ink=False)
        k.plate(circle(*P(ax + e * 0.0044, ay + 0.0016), 0.0010, 6), 0.0061, 0.0003, 0.0, WHITE, ink=False)
        ant = [(ax + e * 0.0039, ay + 0.0098), (ax + e * 0.0078, ay + 0.0160), (ax + e * 0.0088, ay + 0.0192)]
        k.bandslab(PL(ant), [0.0014, 0.0011, 0.0009], 0.0016, 0.0004, BLUE)
        sphere(k, P(*ant[-1])[1], 0.0022, n=8, rings=4, cx=P(*ant[-1])[0], glow=True)
    k.plate(band(PL([(ax - 0.0024, ay - 0.0076), (ax, ay - 0.0084), (ax + 0.0024, ay - 0.0076)]), 0.0009), 0.0058, 0.0003, 0.0, GUN, ink=False)
    k.end()
    fx = tfx((*bpt(Y0F, 1, 0.155, 0.35, lambda t: 0.0), 0.004), (*bpt(Y0F, 1, 0.155, 0.80, lambda t: 0.0), 0.004), tips[1], tips[-1],
             extra={"Saucer": P(YC, sh), "Beam": P(YC, 0.020), "Alien": P(ax, ay)})
    return finishTW(k, fx, tips[1])

# ===================== 5. RAINBOW DIAMOND: giant faceted diamond in a gold setting, rainbow-banded crystal blades, sparkles
def build_diamond():
    k = KitTW("TwinFang_Diamond", "diamond")
    RB = (RED, WRAP, BRASS, NAVY, BLUE, GUN)
    tips = {}
    for (y0, d, L, wm) in ((Y0F, 1, 0.155, 0.0158), (Y0R, -1, 0.118, 0.0142)):
        cu = lambda t: 0.0
        hw = lambda t, wm=wm: wm * (1 - t) ** 0.58 * (0.88 + 0.40 * t)
        zf, poly = fblade(k, y0, d, L, hw, hw, TSB, cu, edge=WHITE, face=STEEL, bev=0.0028)
        hi = lambda t, hw=hw: max(0.0, hw(t) - 0.0034)
        tsb = lin_(0.02, 0.92, 9)
        for i, mat in enumerate(RB):
            f0 = 1 - 2 * i / 6; f1 = 1 - 2 * (i + 1) / 6
            pa = [bpt(y0, d, L, t, cu, f0 * hi(t)) for t in tsb]; pb = [bpt(y0, d, L, t, cu, f1 * hi(t)) for t in tsb]
            k.plate(ccw(pa + pb[::-1]), zf, 0.0003, 0.0, mat, ink=False)
        for (ta, tb) in ((0.16, 0.30), (0.46, 0.56)):
            k.plate(ccw([bpt(y0, d, L, ta, cu, hi(ta)), bpt(y0, d, L, ta + 0.04, cu, hi(ta + 0.04)),
                         bpt(y0, d, L, tb + 0.04, cu, -hi(tb + 0.04)), bpt(y0, d, L, tb, cu, -hi(tb))]), zf + 0.0002, 0.0003, 0.0, WHITE, ink=False)
        tips[d] = P(y0 + d * L, 0.0)
        gy_ = y0 - d * 0.0030
        dia = PP([(gy_, -0.0150), (gy_ + 0.0045, 0.0), (gy_, 0.0150), (gy_ - 0.0045, 0.0)])
        k.slab(dia, 0.0058, 0.0008, BRASS)
        k.gem(*P(gy_, 0.0), 0.0026, 0.0058, h=0.0014, n=8, bezel=WHITE, bezel_w=0.0006)
    grip(k, STEEL, ((0.015, 0.0335, (WHITE, GUN)), (-0.0465, -0.0290, (GUN, WHITE))), n_each=4, gap=0.0007)
    for y in (0.0170, -0.0310): pass
    ferrule(k, 0.0335, 0.0370, 0.0112, BRASS); ferrule(k, -0.0500, -0.0465, 0.0112, BRASS)
    # diamond: gold setting + faceted gem (anim pulse)
    cy = 0.006
    D_ = [(a * 1.2, b * 1.2) for a, b in [(-0.0110, 0.0200), (0.0110, 0.0200), (0.0230, 0.0105), (0.0, -0.0270), (-0.0230, 0.0105)]]
    outer = PP([(YC + a * 1.13, cy + b * 1.13) for a, b in D_])
    k.slab(outer, 0.0086, 0.0009, BRASS)
    for (a, b) in D_:
        k.slab(circle(*P(YC + a * 1.16, cy + b * 1.16), 0.0026, 8), 0.0098, 0.0007, BRASS)
    k.begin("Gem", anim="Pulse", amp=0.06, freq=1.2, pivot=(*P(YC, cy), 0.0),
            note="the big diamond pulses (uniform scale 1.00 -> 1.06) like a heartbeat of light")
    inner = PP([(YC + a, cy + b) for a, b in D_])
    gemshape(k, inner, 0.0082, 0.0042, 0.0084)
    k.end()
    k.begin("Sparkles", anim="Spin", axis="Z", speed=60, pivot=(*P(YC, cy), 0.0),
            note="4 sparkle stars orbit the diamond in the blade plane (local Z) 60 deg/s")
    for i, (rr, sz) in enumerate(((0.0400, 0.0070), (0.0370, 0.0050), (0.0400, 0.0070), (0.0370, 0.0050))):
        a = math.radians(45 + 90 * i)
        c = P(YC + rr * math.cos(a), cy + rr * math.sin(a))
        k.slab(star_poly(c[0], c[1], [sz, sz * 0.75, sz, sz * 0.75], sz * 0.22), 0.0030, 0.0, NAVY, hull=False, glow=True, ink=False)
    k.end()
    fx = tfx((*bpt(Y0F, 1, 0.155, 0.35, lambda t: 0.0), 0.004), (*bpt(Y0F, 1, 0.155, 0.80, lambda t: 0.0), 0.004), tips[1], tips[-1],
             extra={"Diamond": P(YC, cy), "Sparkles": P(YC, cy + 0.040)})
    return finishTW(k, fx, tips[1])

BUILDERS = {"TwinFang_Pumpkin": build_pumpkin, "TwinFang_Photon": build_photon, "TwinFang_AngelDemon": build_angel,
            "TwinFang_UFO": build_ufo, "TwinFang_Diamond": build_diamond}
NAMES = {"TwinFang_Pumpkin": "1_pumpkin", "TwinFang_Photon": "2_photon", "TwinFang_AngelDemon": "3_angeldemon",
         "TwinFang_UFO": "4_ufo", "TwinFang_Diamond": "5_diamond"}
