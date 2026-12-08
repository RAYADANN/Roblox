# 5 Twin Fang skins v1 — every skin turns the WHOLE knife into one recognizable object (skin_rules.md, anti-"incubator"):
# 1 Witch Broom (Halloween), 2 Photon (neon double saber), 3 Angel & Demon wings, 4 Rainbow Crystal (double-terminated), 5 Pirate (cutlass + hook).
# Builders use screen coords P(sy, up). exec() after tw1_lib.py. (First attempt with Pumpkin/UFO/Diamond kept in tw1_skins_try1.py.)
Y0F, Y0R = 0.040, -0.054

def lin_(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]
def bump(t, c, w): return math.exp(-((t - c) / w) ** 2)
TSB = [0, .04, .1, .17, .25, .34, .43, .52, .61, .69, .77, .84, .9, .95, .98]
def qbez(a, b, c, n):
    return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t * t * b[1]) for t in lin_(0, 1, n)]

# ===================== 1. WITCH BROOM (Halloween): crooked wooden handle with a magic crystal point, straw bristle bundle
# as the rear blade, hanging jack-o'-lantern. ANIM: lantern swings.
JACK_FACE = (((-0.0160, 0.0015), (-0.0040, 0.0015), (-0.0100, 0.0120)), ((0.0160, 0.0015), (0.0040, 0.0015), (0.0100, 0.0120)),
             ((-0.0026, -0.0024), (0.0026, -0.0024), (0.0, 0.0024)),
             ((-0.0180, -0.0035), (-0.0090, -0.0064), (-0.0074, -0.0064), (-0.0060, -0.0098), (-0.0046, -0.0068), (0.0070, -0.0068),
              (0.0180, -0.0035), (0.0138, -0.0108), (0.0076, -0.0138), (0.0060, -0.0104), (0.0044, -0.0142), (-0.0040, -0.0148), (-0.0138, -0.0108)))
def jack(k, cx, cy, rx, ry, h):
    pts = []
    for i in range(32):
        a = 2 * math.pi * i / 32; rip = 1 + 0.04 * math.cos(6 * a)
        up = ry * math.sin(a) * rip
        if math.sin(a) > 0: up -= 0.18 * ry * math.sin(a) ** 10
        pts.append((cx + rx * math.cos(a) * rip, cy + up))
    puff(k, PP(pts), h, RED, d=(0.0026, 0.0010))
    for sx_ in (-0.62, 0.62):
        k.ribbon(PL([(cx + sx_ * rx * math.sqrt(max(0.0, 1 - v * v)) ** 0.6, cy + 0.8 * ry * v) for v in lin_(-0.8, 0.8, 5)]), 0.0010, h - 0.0001, 0.0003, INK)
    s = rx / 0.0265
    for f in JACK_FACE:
        poly = PP([(cx + a * s, cy + b * s * (ry / rx) * 1.25) for a, b in f])
        k.plate(inset(poly, -0.0006), h - 0.0003, 0.0004, 0.0, GUN, ink=False)
        k.plate(poly, h - 0.0001, 0.0005, 0.0, NAVY, ink=False, glow=True)
    stem = [(-0.0022, 0.0), (0.0022, 0.0), (0.0030, 0.0055), (0.0055, 0.0090), (0.0030, 0.0100), (-0.0018, 0.0060)]
    k.slab(PP([(cx + a, cy + ry * 0.82 + b) for a, b in stem]), 0.0034, 0.0006, BLUE)

def build_broom():
    k = KitTW("TwinFang_Broom", "broom")
    k.tube(-0.058, 0.046, 0.0092, 0.0078, WRAP, n=10, ink=False)
    k.helix(-0.050, 0.044, 3.0, 0.0090, 0.0076, 0.0017, a0=0.0, mats=[GUN] * 6, n=6, spt=12)
    k.tube(0.0330, 0.0390, 0.0110, 0.0094, NAVY, n=10, ch=0.0006); k.tube(0.0390, 0.0435, 0.0104, 0.0088, BRASS, n=10, ch=0.0006)
    # front: crooked stake + glowing magic crystal point
    y0, L = 0.042, 0.153; cu = lambda t: 0.012 * t * t
    hw = lambda t: 0.0088 * (1 - t) ** 0.5 * (1 + 0.12 * math.sin(2 * math.pi * t))
    zf, poly = fblade(k, y0, 1, L, hw, hw, TSB, cu, edge=GUN, face=WRAP)
    for off in (-0.0034, 0.0, 0.0034):
        k.ribbon([bpt(y0, 1, L, t, cu, off * (1 - t)) for t in lin_(0.03, 0.62, 6)], 0.0008, zf, 0.0003, GUN)
    t0 = 0.60
    kw = lambda t: (0.0062 + 0.0095 * t / 0.28) if t < 0.28 else 0.0157 * ((1 - t) / 0.72) ** 0.9
    tp = bpoly(y0 + L * t0, 1, L * (1 - t0), kw, kw, [0, .14, .28, .45, .62, .78, .9], lambda t: cu(t0 + (1 - t0) * t))
    g = k.slab(tp, 0.0042, 0.0, BLUE, hull=False, glow=True, ink=False); to_gem(k, g)
    k.slab(band([bpt(y0, 1, L, t0, cu, hw(t0) + 0.0022), bpt(y0, 1, L, t0, cu, -hw(t0) - 0.0022)], 0.0034), 0.0046, 0.0006, BRASS)
    tf = (0.080 - y0) / L; ub = cu(tf) + hw(tf) - 0.0010
    k.bandslab(PL([(0.080, ub), (0.087, ub + 0.008), (0.091, ub + 0.0135)]), [0.0034, 0.0022, 0.0012], 0.0026, 0.0006, WRAP)
    lp, mid = leaf_poly(P(0.091, ub + 0.013), P(0.104, ub + 0.021), 0.0075, bend=0.05, n=6)
    k.slab(lp, 0.0018, 0.0005, BLUE)
    tipF = P(y0 + L, cu(1))
    # rear: straw bristle bundle (the rear blade)
    top = [(-0.054, 0.0095), (-0.075, 0.0135), (-0.100, 0.0190), (-0.125, 0.0240), (-0.146, 0.0262)]
    end = []
    for i in range(1, 12):
        th = math.radians(90 - 180 * i / 12); m = 1 + 0.06 * math.cos(6 * th)
        end.append((-0.148 - 0.022 * math.cos(th) * m, 0.003 + 0.0235 * math.sin(th) * m))
    bot = [(-0.146, -0.0195), (-0.125, -0.0180), (-0.100, -0.0145), (-0.075, -0.0115), (-0.054, -0.0095)]
    puff(k, PP(top + end + bot), 0.0062, BRASS, d=(0.0032, 0.0012))
    for j, f in enumerate(lin_(-0.72, 0.72, 6)):
        pts = []
        for sy in lin_(-0.060, -0.158, 6):
            q = (-0.054 - sy) / 0.100; upr = 0.0095 + 0.0167 * q ** 0.9; lwr = -(0.0095 + 0.0100 * q)
            pts.append((sy, 0.5 * (upr + lwr) + f * 0.5 * (upr - lwr)))
        k.ribbon(PL(pts), 0.0011, 0.0062, 0.0003, RED if j % 2 else STEEL)
    k.tube(-0.0610, -0.0560, 0.0118, 0.0076, RED, n=10, ch=0.0006); k.tube(-0.0665, -0.0625, 0.0126, 0.0078, NAVY, n=10, ch=0.0006)
    tipR = P(-0.1713, 0.003)
    # hanging jack-o'-lantern (anim)
    lx, ly = -0.075, -0.047
    k.begin("Lantern", anim="Sway", axis="Z", amp=8, freq=0.8, pivot=(*P(-0.0640, -0.0110), 0.0),
            note="jack-o'-lantern hanging from the broom binding swings about local Z +-8 deg at the string top")
    k.bandslab(PL([(-0.0640, -0.0110), (-0.0690, -0.0210), (lx, ly + 0.0150)]), [0.0012, 0.0012, 0.0012], 0.0010, 0.0, GUN)
    jack(k, lx, ly, 0.0195, 0.0160, 0.0105)
    k.end()
    fx = tfx((*bpt(y0, 1, L, 0.35, cu), 0.004), (*bpt(y0, 1, L, 0.82, cu), 0.004), tipF, tipR,
             extra={"MagicTip": bpt(y0, 1, L, 0.85, cu), "Bristles": P(-0.120, 0.003), "Lantern": P(lx, ly)})
    return finishTW(k, fx, tipF)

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

# ===================== 3. ANGEL & DEMON: the two blades ARE wings — white-gold feathered angel wing vs black-red bat wing;
# split medallion, floating halo, horn, devil tail. ANIM: halo floats, tail swings.
def build_wings():
    k = KitTW("TwinFang_AngelDemon", "angel")
    # --- angel wing (front): 5 primary feathers + covert arm
    FE = [((0.140, 0.0360), -5, 0.056, 0.0150), ((0.121, 0.0310), -22, 0.058, 0.0156), ((0.102, 0.0250), -40, 0.054, 0.0156),
          ((0.083, 0.0170), -58, 0.046, 0.0150), ((0.063, 0.0080), -76, 0.036, 0.0140),
          ((0.112, 0.0270), -31, 0.036, 0.0130), ((0.093, 0.0200), -49, 0.033, 0.0128), ((0.074, 0.0120), -67, 0.029, 0.0122)]
    for i, (b, ang, L_, W) in enumerate(FE):
        a = math.radians(ang); tip = (b[0] + L_ * math.cos(a), b[1] + L_ * math.sin(a))
        poly, mid = leaf_poly(P(*b), P(*tip), W, bend=0.05, n=8, pw=0.42)
        h = (0.0026 - 0.0001 * i) if i < 5 else 0.0029
        k.slab(poly, h, 0.0007, WHITE)
        k.ribbon(mid[1:-1], 0.0011, h, 0.0003, BLUE)
        if i == 0: tipF = P(*tip)
    cov = [(0.034, 0.0125), (0.055, 0.0225), (0.085, 0.0345), (0.118, 0.0430), (0.150, 0.0470), (0.160, 0.0440), (0.146, 0.0330),
           (0.120, 0.0225), (0.092, 0.0130), (0.066, 0.0040), (0.046, -0.0060), (0.034, -0.0110)]
    k.slab(PP(cov), 0.0032, 0.0008, WHITE)
    k.plate(band(PL(cov[:5]), 0.0034), 0.0032, 0.0005, 0.0004, BRASS)
    glow_line(k, PL([(0.040, 0.0150), (0.060, 0.0240), (0.088, 0.0345), (0.118, 0.0420), (0.146, 0.0455)]), 0.0012, 0.0038)
    # --- demon bat wing (rear), front-frame points mapped to the rear end
    mp = lambda p: (-0.050 - (p[0] - 0.036) * 0.78, p[1] * 0.92)
    Wr, T, F2, F3 = (0.108, 0.040), (0.194, 0.036), (0.168, 0.000), (0.126, -0.016)
    def concave(a, b):
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); c = (mid[0] + (Wr[0] - mid[0]) * 0.32, mid[1] + (Wr[1] - mid[1]) * 0.32)
        return qbez(a, b, c, 4)[1:]
    mem = [(0.038, 0.0120), (0.070, 0.0300), (0.108, 0.0460), (0.150, 0.0440), T] + concave(T, F2) + concave(F2, F3) + concave(F3, (0.044, -0.0090))
    memp = PP([mp(p) for p in mem])
    k.slab(memp, 0.0020, 0.0006, GUN)
    k.plate(inset(memp, 0.0030), 0.0020, 0.0004, 0.0003, NAVY)
    for path, ws in (([(0.040, 0.004), (0.075, 0.026), Wr], [0.0058, 0.0046, 0.0050]),
                     ([Wr, (0.150, 0.041), T], [0.0040, 0.0028, 0.0010]), ([Wr, (0.140, 0.020), F2], [0.0036, 0.0026, 0.0010]),
                     ([Wr, (0.117, 0.012), F3], [0.0034, 0.0024, 0.0010]),
                     ([Wr, (0.104, 0.048), (0.098, 0.053)], [0.0032, 0.0020, 0.0006])):
        k.bandslab(PL([mp(p) for p in path]), ws, 0.0034, 0.0007, RED)
    for e in ((0.165, 0.022), (0.146, 0.004), (0.090, 0.004)):
        g = glow_line(k, PL([mp(Wr), mp(((Wr[0] + e[0]) / 2, (Wr[1] + e[1]) / 2 - 0.002)), mp(e)]), [0.0016, 0.0012, 0.0006], 0.0025)
        to_gem(k, g)
    tipR = P(*mp(T))
    # --- grip + split medallion
    grip(k, GUN, ((0.0120, 0.0335, (WHITE,)), (-0.0465, -0.0250, (WRAP,))), n_each=3)
    ferrule(k, 0.0335, 0.0370, 0.0118, BRASS); ferrule(k, -0.0500, -0.0465, 0.0118, RED)
    R = 0.0215
    k.slab(circle(*P(YC, 0), R, 28), 0.0105, 0.0008, BRASS)
    rr = R - 0.0040
    hF = ccw([P(YC + 0.0008, 0)] + [P(YC + 0.0008 + rr * math.cos(a), rr * math.sin(a)) for a in lin_(-math.pi / 2, math.pi / 2, 12)])
    hB = ccw([P(YC - 0.0008, 0)] + [P(YC - 0.0008 - rr * math.cos(a), rr * math.sin(a)) for a in lin_(-math.pi / 2, math.pi / 2, 12)])
    k.plate(hF, 0.0105, 0.0005, 0.0004, WHITE); k.plate(hB, 0.0105, 0.0005, 0.0004, GUN)
    k.plate(star_poly(*P(YC + 0.0080, 0), [0.0100, 0.0066, 0.0100, 0.0066], 0.0028), 0.0110, 0.0006, 0.0, NAVY, ink=False, glow=True)
    fl = [(-0.0001, -0.0080), (0.0042, -0.0030), (0.0040, 0.0030), (0.0012, 0.0080), (0.0004, 0.0035), (-0.0016, 0.0062), (-0.0040, 0.0020), (-0.0038, -0.0035)]
    g = k.plate(PP([(YC - 0.0082 + a * 1.15, b * 1.15) for a, b in fl]), 0.0110, 0.0006, 0.0, NAVY, ink=False, glow=True); to_gem(k, g)
    horn = [(YC - 0.0080, 0.0170), (YC - 0.0115, 0.0250), (YC - 0.0180, 0.0310), (YC - 0.0250, 0.0330), (YC - 0.0300, 0.0315)]
    k.bandslab(PL(horn), [0.0090, 0.0072, 0.0052, 0.0030, 0.0008], 0.0060, 0.0008, RED)
    k.plate(band(PL(horn[2:]), [0.0040, 0.0022, 0.0006]), 0.0060, 0.0004, 0.0003, GUN)
    hx, hy = YC + 0.0095, 0.0345
    k.begin("Halo", anim="Float", axis="X", amp=0.0018, freq=0.8, pivot=(*P(hx, hy), 0.0), note="angel halo bobs along local X (screen up) +-1.8 mm")
    ob = k.ring(0.0, 0.0, 0.0140, 0.0100, 0.0016, 0.0004, BRASS, n=28, glow=True)
    xf(ob, Matrix.Translation((*P(hx, hy), 0.0)) @ Matrix.Rotation(math.radians(62), 4, 'Y'))
    k.end()
    k.begin("Tail", anim="Sway", axis="Z", amp=10, freq=1.0, pivot=(*P(-0.0400, -0.0105), 0.0),
            note="devil tail swings about local Z +-10 deg at its root under the rear grip")
    tail = [(-0.0400, -0.0105), (-0.0395, -0.0190), (-0.0345, -0.0255), (-0.0270, -0.0270), (-0.0215, -0.0245)]
    k.bandslab(PL(tail), [0.0034, 0.0030, 0.0026, 0.0022, 0.0018], 0.0034, 0.0006, RED)
    k.slab(PP([(-0.0230, -0.0250), (-0.0185, -0.0310), (-0.0120, -0.0240), (-0.0175, -0.0225), (-0.0170, -0.0175)]), 0.0036, 0.0007, RED)
    k.end()
    fx = tfx((*P(0.100, 0.030), 0.004), (*P(0.170, 0.030), 0.004), tipF, tipR,
             extra={"Halo": P(hx, hy), "Medallion": P(YC, 0), "AngelWing": P(0.110, 0.020), "DemonWing": P(*mp((0.130, 0.020))), "Tail": P(-0.018, -0.026)})
    return finishTW(k, fx, tipF)

# ===================== 4. RAINBOW CRYSTAL: the knife is one double-terminated hexagonal crystal (rainbow bands), ice spurs at the roots,
# pink heart-gem, 3 orbiting crystal shards. ANIM: shards orbit around the grip axis.
CR_F = [(0.0, 0.0100), (0.03, 0.0125), (0.18, 0.0150), (0.36, 0.0172), (0.52, 0.0172), (0.60, 0.0164), (0.80, 0.0080), (1.0, 0.0001)]
def cr_r(f, R0):
    for (f0, r0), (f1, r1) in zip(CR_F, CR_F[1:]):
        if f0 <= f <= f1: return (r0 + (r1 - r0) * (f - f0) / (f1 - f0)) * R0 / 0.0172
    return 0.0
def hex_crystal(k, y_base, d, L, rb, rt, mats, glow=False):
    prof = [(y_base + d * L * f, r * rt / 0.0172) for f, r in CR_F]
    if d < 0: prof = prof[::-1]; mats = mats[::-1]
    return k.lathe(prof, mats, n=6, rzk=0.72, rot=0.0, hull=not glow, glow=glow)

def build_crystal():
    k = KitTW("TwinFang_Crystal", "crystal")
    MB = [WHITE, RED, WRAP, BRASS, NAVY, BLUE, GUN]
    tips = {}
    for (y0, d, L, R0) in ((0.038, 1, 0.157, 0.0178), (-0.052, -1, 0.120, 0.0162)):
        hex_crystal(k, y0, d, L, 0.0105, R0, list(MB))
        zf = R0 * 0.866 * 0.72 * 1.01
        for (ta, tb) in ((0.22, 0.27), (0.40, 0.45)):
            zz = cr_r(ta + 0.03, R0) * 0.866 * 0.72 + 0.0001; hh = cr_r(ta + 0.03, R0) * 0.40
            k.plate(ccw([P(y0 + d * L * ta, hh), P(y0 + d * L * (ta + 0.025), hh), P(y0 + d * L * (tb + 0.025), -hh), P(y0 + d * L * tb, -hh)]),
                    zz, 0.0003, 0.0, WHITE, ink=False)
        tips[d] = P(y0 + d * L, 0.0)
        for (a_deg, ln, r_) in ((48, 0.036, 0.0058), (-42, 0.028, 0.0048), (78, 0.022, 0.0042)):
            a = math.radians(a_deg); th = a if d > 0 else math.pi - a
            sp = k.lathe([(0.0, r_ * 0.7), (0.004, r_), (ln * 0.72, r_ * 1.05), (ln, 0.0001)], [BLUE, BLUE, BLUE], n=6, rzk=0.72, rot=0.0, hull=False, glow=True)
            to_gem(k, sp)
            bx, by = P(y0 + d * 0.006, 0.0040 * (1 if a_deg > 0 else -1))
            xf(sp, Matrix.Translation((bx, by, 0)) @ Matrix.Rotation(th, 4, 'Z'))
    grip(k, STEEL, ((0.0120, 0.0335, (WHITE, BRASS)), (-0.0465, -0.0250, (BRASS, WHITE))), n_each=4, gap=0.0007)
    ferrule(k, 0.0335, 0.0380, 0.0118, BRASS); ferrule(k, -0.0520, -0.0465, 0.0118, BRASS)
    k.slab(circle(*P(YC, 0), 0.0150, 24), 0.0100, 0.0008, BRASS)
    hp = heart_pts(*P(YC, -0.0010), 0.00072, n=28)
    g = gemshape(k, hp, 0.0100, 0.0030, 0.0024)
    for o in g: k.gems.remove(o); k.glow.append(o)
    k.begin("Shards", anim="Spin", axis="Y", speed=90, pivot=(0.0, YC, 0.0),
            note="3 small crystal shards orbit around the grip axis (local Y) 90 deg/s")
    for phi, m in ((30, RED), (150, BRASS), (270, BLUE)):
        p = math.radians(phi); x, z = 0.0235 * math.cos(p), 0.0235 * math.sin(p) / 1.4
        sh = k.lathe([(-0.0085, 0.0001), (-0.0030, 0.0042), (0.0030, 0.0042), (0.0085, 0.0001)], [m, WHITE, m], n=6, rzk=0.72, rot=0.0)
        xf(sh, Matrix.Translation((x, YC, z)))
    k.end()
    fx = tfx((*P(0.090, 0.0), 0.010), (*P(0.160, 0.0), 0.008), tips[1], tips[-1],
             extra={"Heart": P(YC, 0), "SpurF": P(0.060, 0.020), "SpurR": P(-0.075, 0.020)})
    return finishTW(k, fx, tips[1])

# ===================== 5. PIRATE: cutlass with a gold basket guard + knuckle bow, leather grip with gold wire, red sash with a doubloon,
# brass cuff and a captain's HOOK as the rear blade. ANIM: sash tails flap.
def build_pirate():
    k = KitTW("TwinFang_Pirate", "pirate")
    y0, L = 0.044, 0.150; cu = lambda t: -0.010 * t * t
    hU = lambda t: 0.0068 * min(1.0, (1 - t) / 0.10) ** 0.5
    hL = lambda t: (0.0085 + 0.0075 * t) * min(1.0, (1 - t) / 0.20) ** 0.85
    ts = sorted(set(TSB + [0.80, 0.86]))
    zf, poly = fblade(k, y0, 1, L, hU, hL, ts, cu, edge=WHITE, face=STEEL)
    k.plate(band([bpt(y0, 1, L, t, cu, hU(t) - 0.0040) for t in lin_(0.02, 0.84, 8)], 0.0022), zf, 0.0004, 0.0003, BRASS)
    glow_line(k, [bpt(y0, 1, L, t, cu, -0.0010) for t in lin_(0.05, 0.70, 7)], [0.0018 - 0.0008 * i / 7 for i in range(8)], zf + 0.0002)
    tipF = P(y0 + L, cu(1))
    # basket guard + knuckle bow
    sh = [(0.0390 + 0.0068 * math.cos(2 * math.pi * i / 20), -0.0030 + 0.0205 * math.sin(2 * math.pi * i / 20)) for i in range(20)]
    puff(k, PP(sh), 0.0112, BRASS, d=(0.0028, 0.0010))
    for f in (-0.55, -0.2, 0.2, 0.55):
        k.ribbon(PL([(0.0390 + f * 0.003, -0.0200), (0.0390 + f * 0.0075, 0.0130)]), 0.0009, 0.0112, 0.0003, INK)
    k.gem(*P(0.0390, -0.0030), 0.0032, 0.0112, h=0.0016, n=8, bezel=RED, bezel_w=0.0008)
    bow = [(0.0360, -0.0205), (0.0260, -0.0275), (0.0100, -0.0295), (-0.0060, -0.0265), (-0.0160, -0.0195), (-0.0190, -0.0120)]
    k.bandslab(PL(bow), [0.0040, 0.0036, 0.0034, 0.0034, 0.0036, 0.0040], 0.0042, 0.0008, BRASS)
    # grip: leather + gold wire
    grip(k, GUN, ((-0.0440, 0.0330, (WRAP,)),), n_each=5, gap=0.0008, tilt=0.3)
    k.helix(-0.0430, 0.0320, 5.0, 0.0119, 0.0094, 0.0007, mats=[BRASS] * 4, n=4, spt=10)
    # brass cuff + captain's hook (rear)
    k.lathe([(-0.0460, 0.0110), (-0.0480, 0.0128), (-0.0640, 0.0190), (-0.0670, 0.0188), (-0.0685, 0.0150)], [INK, BRASS, INK, BRASS], n=14, rzk=0.80)
    k.lathe([(-0.0545, 0.0154), (-0.0595, 0.0172)], [RED], n=14, rzk=0.82, hull=False)
    k.lathe([(-0.0680, 0.0062), (-0.0960, 0.0048)], [STEEL], n=10, rzk=0.80)
    cx_, cy_, R_ = -0.0960, -0.0205, 0.0205
    hk = [(cx_ + R_ * math.cos(math.radians(a)), cy_ + R_ * math.sin(math.radians(a))) for a in lin_(90, 335, 12)]
    k.bandslab(PL(hk), [0.0094 - 0.0084 * (i / 12) ** 1.3 for i in range(13)], 0.0044, 0.0008, STEEL)
    k.plate(band(PL(hk[1:9]), [0.0024 - 0.0012 * i / 7 for i in range(8)]), 0.0044, 0.0004, 0.0003, WHITE)
    tipR = P(*hk[-1])
    # red sash knot with a doubloon (static) + flapping tails (anim)
    kx, ky = -0.0470, -0.0060
    puff(k, PP([(kx + 0.0075 * math.cos(2 * math.pi * i / 16), ky + 0.0120 * math.sin(2 * math.pi * i / 16)) for i in range(16)]), 0.0128, RED, d=(0.0026, 0.0010))
    k.plate(circle(*P(kx, ky + 0.0010), 0.0102, 16), 0.0128, 0.0010, 0.0006, BRASS)
    for (a, b) in (((-0.0045, -0.0035), (0.0045, 0.0055)), ((-0.0045, 0.0055), (0.0045, -0.0035))):
        k.plate(band(PL([(kx + a[0], ky + a[1]), (kx + b[0], ky + b[1])]), 0.0020), 0.0138, 0.0004, 0.0, RED, ink=False)
    k.begin("Sash", anim="Sway", axis="Z", amp=9, freq=1.2, pivot=(*P(kx, ky - 0.0100), 0.0),
            note="red sash tails flap about local Z +-9 deg at the knot")
    for tl, ws in (([(kx - 0.0010, ky - 0.0100), (kx - 0.0050, ky - 0.0220), (kx - 0.0010, ky - 0.0340), (kx - 0.0060, ky - 0.0450)], [0.0060, 0.0055, 0.0050, 0.0062]),
                   ([(kx + 0.0030, ky - 0.0100), (kx + 0.0090, ky - 0.0200), (kx + 0.0080, ky - 0.0310)], [0.0055, 0.0050, 0.0056])):
        k.bandslab(PL(tl), ws, 0.0020, 0.0006, RED)
    k.end()
    fx = tfx((*bpt(y0, 1, L, 0.35, cu), 0.004), (*bpt(y0, 1, L, 0.80, cu), 0.004), tipF, tipR,
             extra={"Guard": P(0.039, -0.003), "Hook": P(-0.112, -0.020), "Coin": P(kx, ky)})
    return finishTW(k, fx, tipF)

BUILDERS = {"TwinFang_Broom": build_broom, "TwinFang_Photon": build_photon, "TwinFang_AngelDemon": build_wings,
            "TwinFang_Crystal": build_crystal, "TwinFang_Pirate": build_pirate}
NAMES = {"TwinFang_Broom": "1_broom", "TwinFang_Photon": "2_photon", "TwinFang_AngelDemon": "3_angeldemon",
         "TwinFang_Crystal": "4_crystal", "TwinFang_Pirate": "5_pirate"}
