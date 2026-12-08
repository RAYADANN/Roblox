# 5 skins for L Twin Fang v5: each theme rebuilds BOTH blades (profile/width/curve/tip/windows) + guards + grip + centre.
# Units m, +Y = front tip, +X = bottom in the side view, Z = thickness (x FAT in finishT). exec() after tf1_lib.py
import bpy, math
from mathutils import Vector, Matrix

# ===================== 1. GAMBIT (chess): white front half / black rear half. Blades = bishop-mitre ogive with the
# diagonal bishop cut (open notch) + gold-framed chessboard; knight head (top) + rook tower (bottom) on each guard,
# checker grip, king's crown medallion. ANIM: both knights rear up (Sway) =====================
def gam_w(t, wm):
    if t < 0.55: return wm * (0.60 + 0.40 * math.sin(0.5 * math.pi * t / 0.55))
    s = (t - 0.55) / 0.45; return wm * max(0.0, 1 - s ** 1.6) ** 0.85
def gam_poly(y0, L, d, wm):
    ts = [0, .08, .16, .24, .32, .38, .52, .58, .64, .70, .76, .82, .88, .93, .97, 1.0]
    Y = lambda t: y0 + d * L * t; R = []
    for t in ts:
        R.append((gam_w(t, wm), Y(t)))
        if t == .38: R.append((0.24 * wm, Y(0.405)))
    Lf = [(-gam_w(t, wm), Y(t)) for t in ts[:-1]]
    return ccw(R + Lf[::-1])
KNIGHT = [(-0.010, 0.013), (0.007, 0.013), (0.009, 0.019), (0.016, 0.024), (0.022, 0.027), (0.0245, 0.032), (0.021, 0.036), (0.013, 0.037),
          (0.010, 0.043), (0.0065, 0.0495), (0.0035, 0.0455), (0.000, 0.048), (-0.005, 0.044), (-0.010, 0.037), (-0.0125, 0.028), (-0.0115, 0.019)]
ROOK = [(-0.0085, -0.010), (0.0085, -0.010), (0.007, -0.014), (0.007, -0.025), (0.0085, -0.027), (0.0085, -0.034), (0.0045, -0.034),
        (0.0045, -0.030), (0.0015, -0.030), (0.0015, -0.034), (-0.0015, -0.034), (-0.0015, -0.030), (-0.0045, -0.030), (-0.0045, -0.034),
        (-0.0085, -0.034), (-0.0085, -0.027), (-0.007, -0.025), (-0.007, -0.014)]
KNIGHT = [(u * 1.22, 0.012 + (v - 0.012) * 1.22) for (u, v) in KNIGHT]
ROOK = [(u * 1.15, -0.010 + (v + 0.010) * 1.15) for (u, v) in ROOK]
def build_gambit():
    k = KitTF("TwinFang_Gambit", "gambit")
    for (yg, d, y0, L, wm, dark) in ((0.036, 1, 0.038, 0.154, 0.0185, False), (-0.050, -1, -0.046, 0.120, 0.0150, True)):
        edge, face, pc = (BLUE, GUN, GUN) if dark else (STEEL, WHITE, WHITE)
        Y = lambda t: y0 + d * L * t
        poly = gam_poly(y0, L, d, wm)
        k.slab(poly, 0.0030, 0.0009, edge)
        k.plate(inset(poly, 0.0030), 0.0030, 0.0007, 0.0005, face)
        k.plate(band([(0, Y(0.30)), (0, Y(0.86))], 0.0034), 0.0037, 0.0004, 0.0003, BRASS)
        k.plate(band([(0, Y(0.33)), (0, Y(0.80))], 0.0012), 0.0041, 0.0003, 0.0, NAVY, ink=False, glow=True)
        s = 0.0042; yb = Y(0.05)
        k.plate(rect(-s - 0.0008, min(yb, yb + d * (3 * s + 0.0016)), s + 0.0008, max(yb, yb + d * (3 * s + 0.0016))), 0.0037, 0.0004, 0.0003, BRASS)
        for i in range(3):
            for j in range(2):
                ya = yb + d * (0.0008 + i * s); yb2 = ya + d * s; xa = -s + j * s
                k.plate(rect(xa + 0.0002, min(ya, yb2) + 0.0002, xa + s - 0.0002, max(ya, yb2) - 0.0002), 0.0041, 0.0004, 0.0002,
                        GUN if (i + j) % 2 == 0 else WHITE, ink=False)
        f = Mp(yg, d)
        cb = mpoly(f, [(-0.004, -0.015), (0.004, -0.015), (0.004, 0.015), (-0.004, 0.015)])
        k.slab(cb, 0.0058, 0.0008, BRASS)
        k.plate(inset(cb, 0.0016), 0.0058, 0.0005, 0.0004, RED)
        # rook tower (bottom, static)
        rk = mpoly(f, ROOK)
        k.slab(rk, 0.0052, 0.0008, pc)
        k.plate(mpoly(f, [(-0.0098, -0.0298), (0.0098, -0.0298), (0.0098, -0.0264), (-0.0098, -0.0264)]), 0.0052, 0.0004, 0.0003, BRASS)
        k.plate(mpoly(f, [(-0.0014, -0.0235), (0.0014, -0.0235), (0.0014, -0.0160), (-0.0014, -0.0160)]), 0.0052, 0.0004, 0.0, INK, ink=False)
        k.slab(mpoly(f, [(-0.012, 0.009), (0.010, 0.009), (0.010, 0.0155), (-0.012, 0.0155)]), 0.0060, 0.0008, BRASS)
        # knight head (top, animated)
        nm = "KnightF" if d > 0 else "KnightR"; pv = f(-0.001, 0.014)
        k.begin(nm, anim="Sway", axis="Z", amp=8 * d, freq=0.8, pivot=(pv[0], pv[1], 0.0),
                note="chess knight rears up and settles: rotate about local Z +-8 deg at its base; front and rear knights mirror each other")
        k.slab(mpoly(f, KNIGHT), 0.0052, 0.0009, pc)
        k.plate(band(mpts(f, [(-0.005, 0.0545), (-0.0105, 0.0455), (-0.0130, 0.0330), (-0.0115, 0.0200)]), 0.0042), 0.0052, 0.0005, 0.0004, BRASS)
        k.plate(band(mpts(f, [(0.0183, 0.0412), (0.0238, 0.0303)]), 0.0019), 0.0052, 0.0004, 0.0003, RED)
        k.plate(band(mpts(f, [(0.0050, 0.0350), (0.0183, 0.0350)]), 0.0016), 0.0052, 0.0004, 0.0003, RED)
        k.gem(*f(0.0104, 0.0420), 0.0026, 0.0052, h=0.0012, n=8, bezel=BRASS, bezel_w=0.0008)
        k.plate(ell(*f(0.0262, 0.0360), 0.0012, 0.0012, 0.0, 8), 0.0052, 0.0003, 0.0, INK, ink=False)
        k.plate(band(mpts(f, [(0.0049, 0.0535), (0.0024, 0.0490)]), 0.0011), 0.0052, 0.0003, 0.0, INK, ink=False)
        k.end()
    # checker grip: square blocks, each with a half-square of the opposite colour (2-column board)
    k.tube(-0.046, 0.034, 0.0070, 0.0055, GUN, n=10, ink=False)
    for (ya0, ya1, start) in ((0.0095, 0.0320, 0), (-0.0440, -0.0235, 1)):
        n = 3; seg = (ya1 - ya0) / n
        for i in range(n):
            a, b = ya0 + i * seg + 0.0003, ya0 + (i + 1) * seg - 0.0003
            c1, c2 = (WHITE, GUN) if (i + start) % 2 == 0 else (GUN, WHITE)
            k.tube(a, b, 0.0125, 0.0095, c1, n=4, ch=0.0007)
            k.plate(rect(0.0002, a + 0.0008, 0.0080, b - 0.0008), 0.0067, 0.0004, 0.0003, c2)
    ferrule(k, 0.0300, 0.0335, 0.0110); ferrule(k, -0.0455, -0.0420, 0.0110)
    # king's crown medallion (static)
    CR = [(-0.013, -0.011), (0.013, -0.011), (0.013, -0.004), (0.0165, 0.010), (0.0105, 0.003), (0.007, 0.015), (0.0035, 0.005), (0, 0.018),
          (-0.0035, 0.005), (-0.007, 0.015), (-0.0105, 0.003), (-0.0165, 0.010), (-0.013, -0.004)]
    cf = lambda yr, v: (-v, YC + yr)
    crown = ccw([cf(a, b) for a, b in CR])
    k.slab(crown, 0.0078, 0.0009, BRASS)
    k.plate(inset(crown, 0.0024), 0.0078, 0.0005, 0.0004, RED)
    k.plate(ccw([cf(a, b) for a, b in [(-0.012, -0.0095), (0.012, -0.0095), (0.012, -0.0045), (-0.012, -0.0045)]]), 0.0083, 0.0005, 0.0004, BRASS)
    k.gem(*cf(0.0, -0.0070), 0.0026, 0.0088, h=0.0014, n=8, bezel=WHITE, bezel_w=0.0009)
    for yr in (-0.0075, 0.0075): k.gem(*cf(yr, -0.0070), 0.0016, 0.0088, h=0.0010, n=6, bezel=None)
    k.plate(ccw([cf(a, b) for a, b in [(-0.0016, -0.0010), (0.0016, -0.0010), (0.0016, 0.0060), (-0.0016, 0.0060)]]), 0.0083, 0.0004, 0.0, NAVY, ink=False, glow=True)
    for (yr, v) in ((-0.0165, 0.010), (0.0165, 0.010), (-0.007, 0.015), (0.007, 0.015)):
        k.slab(circle(*cf(yr, v), 0.0021, 8), 0.0052, 0.0006, WHITE)
    CROSS = [(-0.0014, 0.016), (0.0014, 0.016), (0.0014, 0.0212), (0.0045, 0.0212), (0.0045, 0.0238), (0.0014, 0.0238), (0.0014, 0.028),
             (-0.0014, 0.028), (-0.0014, 0.0238), (-0.0045, 0.0238), (-0.0045, 0.0212), (-0.0014, 0.0212)]
    k.slab(ccw([cf(a, b) for a, b in CROSS]), 0.0052, 0.0007, BRASS)
    fx = tfx((0, 0.038 + 0.154 * 0.33, 0.0044), (0, 0.038 + 0.154 * 0.80, 0.0044), ew=0.017, ey=0.100,
             extra={"KnightF": (-0.030, 0.040), "KnightR": (-0.030, -0.054), "Crown": (-0.010, YC)})
    return finishTF(k, fx)

# ===================== 2. KOI (yin-yang twin koi): blades = wavy kris (3 smooth luk waves + root flare), kohaku red/white
# front, asagi blue/orange rear; koi heads (dorsal view) with gold barbels hold the blades in their mouths; yin-yang pond
# medallion of two koi. ANIM: pond spins (Spin Z), 4 pectoral fins paddle (Sway) =====================
def build_koi():
    k = KitTF("TwinFang_Koi", "koi")
    for (yg, d, wm, A, fc0, fc1, hc, pc, nm) in ((0.036, 1, 0.0125, 0.0042, WHITE, RED, WHITE, RED, "F"),
                                                 (-0.050, -1, 0.0105, 0.0036, BLUE, WRAP, BLUE, WRAP, "R")):
        y0 = yg + d * 0.010; L = abs((TIPF[1] if d > 0 else TIPR[1]) - y0)
        path = lambda t, y0=y0, L=L, d=d, A=A: (A * math.sin(2 * math.pi * 1.5 * t) * (1 - t) ** 0.5, y0 + d * L * t)
        w = lambda t, wm=wm: wm * (1 - t) ** 0.8 + 0.0003
        flare = lambda t, wm=wm: w(t) + 0.45 * wm * math.exp(-((t - 0.06) / 0.07) ** 2)
        T = lambda t: 0.0044 * (1 - t) ** 0.55 + 0.0004
        for (a, b, fc) in ((0, .30, fc0), (.30, .62, fc1), (.62, 1.0, fc0)):
            cblade(k, path, tsband(a, b, 0.070 if d > 0 else 0.090, (0.97,)), w, flare, T, edge=STEEL, face=fc, inlay=NAVY)
        k.gline(path, lin(0.06, 0.80, 7), lambda t: 0.0010, lambda t: T(t) + 0.0006 * (1 - t))
        f = Mp(yg, d)
        half = [(-0.013, 0.0), (-0.012, 0.0065), (-0.007, 0.0125), (0.001, 0.0150), (0.008, 0.0128), (0.0125, 0.0085), (0.0150, 0.0040), (0.0155, 0.0)]
        hd = mpoly(f, symv([(u, v * 1.15) for (u, v) in half]))
        k.slab(hd, 0.0074, 0.0009, hc)
        if d > 0: k.plate(ell(*f(-0.002, 0.0), 0.0058, 0.0058, 0.0, 14), 0.0074, 0.0005, 0.0004, pc)   # tancho
        else:
            k.plate(ell(*f(0.002, 0.0040), 0.0050, 0.0068, 0.5, 12), 0.0074, 0.0005, 0.0004, pc)
            k.plate(ell(*f(-0.008, -0.0060), 0.0034, 0.0042, -0.4, 10), 0.0074, 0.0005, 0.0004, pc)
        for s in (1, -1):
            k.gem(*f(0.0075, s * 0.0112), 0.0026, 0.0074, h=0.0014, n=6, bezel=GUN, bezel_w=0.0009)
            k.bandslab(mpts(f, [(0.0130, s * 0.0050), (0.0195, s * 0.0130), (0.0150, s * 0.0200)]),
                       [0.0024, 0.0017, 0.0009], 0.0032, 0.0006, BRASS)
        k.slab(ell(*f(0.0150, 0.0), 0.0058, 0.0030, 0.0, 12), 0.0060, 0.0007, RED if d > 0 else WRAP)
        # pectoral fins (animated)
        for i, s in enumerate((1, -1)):
            pv = f(-0.005, s * 0.012)
            k.begin(f"Fin{nm}{i + 1}", anim="Sway", axis="Z", amp=9 * s * d, freq=1.1, pivot=(pv[0], pv[1], 0.0),
                    note="koi pectoral fin paddles: rotate about local Z +-9 deg at the fin root; the pair mirrors")
            fin = mpoly(f, [(u, s * v) for (u, v) in [(-0.003, 0.010), (0.002, 0.0135), (-0.003, 0.024), (-0.011, 0.032), (-0.020, 0.033), (-0.019, 0.025), (-0.011, 0.015)]])
            k.slab(fin, 0.0028, 0.0007, NAVY)
            k.plate(inset(fin, 0.0020), 0.0028, 0.0005, 0.0004, STEEL)
            for tip in ((-0.009, 0.028),):
                k.plate(band(mpts(f, [(-0.0030, s * 0.0130), (tip[0], s * tip[1])]), 0.0008), 0.0033, 0.0003, 0.0, NAVY, ink=False)
            k.end()
    # grip: teal core, wave wraps, gold ferrules
    k.tube(-0.042, 0.028, 0.0078, 0.0058, NAVY, n=10, ink=False)
    k.tube(0.0110, 0.0238, 0.0092, 0.0070, BLUE, n=8, ch=0.0008)
    k.tube(-0.0388, -0.0256, 0.0092, 0.0070, BLUE, n=8, ch=0.0008)
    for y in (0.0174, -0.0322): k.tube(y - 0.0012, y + 0.0012, 0.0096, 0.0074, n=8, ink=False, glow=True, hull=False)
    ferrule(k, 0.0240, 0.0280, 0.0108); ferrule(k, -0.0430, -0.0390, 0.0108)
    k.ring(0, YC, 0.0202, 0.0170, 0.0066, 0.0008, BRASS, inner=NAVY, n=16)
    k.ring(0, YC, 0.0171, 0.0163, 0.0052, 0.0, n=16, ink=False, glow=True, hull=False)
    # yin-yang pond of two koi (animated)
    R = 0.0158
    def yy(rot, n=10):
        pts = []
        for i in range(n + 1): a = math.pi / 2 + math.pi * i / n; pts.append((R * math.cos(a), R * math.sin(a)))
        h = n // 2
        for i in range(1, h + 1): a = -math.pi / 2 + math.pi * i / h; pts.append((0.5 * R * math.cos(a), -0.5 * R + 0.5 * R * math.sin(a)))
        for i in range(1, h): a = -math.pi / 2 - math.pi * i / h; pts.append((0.5 * R * math.cos(a), 0.5 * R + 0.5 * R * math.sin(a)))
        ca, sa = math.cos(rot), math.sin(rot)
        return ccw([(x * ca - y * sa, YC + x * sa + y * ca) for (x, y) in pts])
    k.begin("Pond", anim="Spin", axis="Z", speed=45, pivot=(0.0, YC, 0.0),
            note="yin-yang pond of two koi turns in the blade plane (local Z) 45 deg/s")
    for rot, col in ((0.35, WHITE), (0.35 + math.pi, RED)):
        k.slab(yy(rot), 0.0060, 0.0007, col)
        e = (0.5 * R * math.sin(rot), YC - 0.5 * R * math.cos(rot))
        k.gem(e[0], e[1], 0.0022, 0.0060, h=0.0012, n=6, bezel=BLUE if col is WHITE else WHITE, bezel_w=0.0009)
    k.end()
    fx = tfx((0, 0.058, 0.0050), (0, 0.150, 0.0030), ew=0.016, ey=0.090,
             extra={"Pond": (0, YC, 0.0070), "HeadF": (0, 0.036, 0.0080), "HeadR": (0, -0.050, 0.0080)})
    return finishTF(k, fx)

# ===================== 3. OBSIDIAN (Aztec eagle warrior, twin eagles): blades = wide knapped obsidian laurel leaves with
# flake-scar ridges and a turquoise ridge; golden-beaked turquoise eagle heads with red war paint at both ends,
# turquoise / red banded grip, gold sun-stone medallion. ANIM: quetzal plume fans sway (2 parts) =====================
def build_obsidian():
    k = KitTF("TwinFang_Obsidian", "obsidian")
    for (yg, d, wm, nm) in ((0.034, 1, 0.0210, "PlumeF"), (-0.048, -1, 0.0165, "PlumeR")):
        y0 = yg + d * 0.008; L = abs((TIPF[1] if d > 0 else TIPR[1]) - y0)
        path = lambda t, y0=y0, L=L, d=d: (0.0, y0 + d * L * t)
        w = lambda t, wm=wm: wm * math.sin(math.pi * (0.12 + 0.88 * t)) ** 0.75 + 0.0002
        T = lambda t: 0.0044 * (1 - t) ** 0.5 + 0.0004
        cblade(k, path, [0, .06, .15, .26, .38, .50, .62, .74, .84, .92, 1], w, w, T, edge=STEEL, face=NAVY, inlay=BLUE)
        k.gline(path, lin(0.05, 0.80, 6), lambda t: 0.0011, lambda t: T(t) + 0.0006 * (1 - t))
        # flake scars: light ripple ridges running from the edge towards the ridge and the tip
        for t in ((.18, .34, .50, .66) if d > 0 else (.30, .56)):
            W = w(t); y = path(t)[1]
            for s in (1, -1):
                p1 = (s * 0.86 * W, y); p2 = (s * 0.52 * W, y + d * 0.0060); p3 = (s * 0.30 * W, y + d * 0.0110)
                for (pa, pb) in ((p1, p3),):
                    um = 0.5 * (abs(pa[0]) + abs(pb[0])); zt = zsurf(W, T(t), um) + 0.0002
                    k.plate(band([pa, pb], 0.0009), zt, 0.0003, 0.0, STEEL, ink=False)
        f = Mp(yg, d)
        sk = mpoly(f, [(-0.013, -0.009), (0.004, -0.012), (0.010, -0.008), (0.012, 0.004), (0.010, 0.014), (0.002, 0.019), (-0.006, 0.018), (-0.013, 0.010)])
        k.slab(sk, 0.0070, 0.0009, BLUE)
        for (a, b) in (((-0.010, 0.016), (-0.006, -0.010)), ((-0.004, 0.018), (0.000, -0.011))):
            k.plate(band(mpts(f, [a, b]), 0.0008), 0.0075, 0.0003, 0.0, INK, ink=False)
        k.plate(band(mpts(f, [(-0.001, 0.0090), (-0.006, 0.0075), (-0.011, 0.0080)]), 0.0028), 0.0070, 0.0005, 0.0004, RED)
        k.slab(circle(*f(0.0025, 0.0095), 0.0040, 8), 0.0076, 0.0007, BRASS)
        k.gem(*f(0.0025, 0.0095), 0.0024, 0.0076, h=0.0014, n=8, bezel=None)
        ub = mpoly(f, [(0.006, 0.006), (0.009, 0.0150), (0.017, 0.0145), (0.0245, 0.0100), (0.0275, 0.0030), (0.0245, -0.0010), (0.0215, 0.0040), (0.015, 0.0062)])
        k.slab(ub, 0.0064, 0.0008, BRASS)
        k.plate(band(mpts(f, [(0.010, 0.0120), (0.018, 0.0115), (0.0240, 0.0070)]), 0.0016), 0.0064, 0.0004, 0.0003, RED)
        k.plate(ell(*f(0.0135, 0.0098), 0.0010, 0.0010, 0.0, 8), 0.0064, 0.0003, 0.0, INK, ink=False)
        lb = mpoly(f, [(0.007, -0.0025), (0.016, -0.0035), (0.0205, -0.0065), (0.013, -0.0098), (0.006, -0.0090)])
        k.slab(lb, 0.0060, 0.0008, BRASS)
        k.slab(mpoly(f, [(-0.0165, -0.011), (-0.012, -0.011), (-0.012, 0.011), (-0.0165, 0.011)]), 0.0074, 0.0008, BRASS)
        k.plate(mpoly(f, [(-0.0155, -0.0085), (-0.013, -0.0085), (-0.013, 0.0085), (-0.0155, 0.0085)]), 0.0074, 0.0004, 0.0, NAVY, ink=False, glow=True)
        # quetzal plume fan (animated)
        pv = f(-0.009, 0.015)
        k.begin(nm, anim="Sway", axis="Z", amp=8 * d, freq=0.7, pivot=(pv[0], pv[1], 0.0),
                note="quetzal plume fan on the eagle helmet sways: rotate about local Z +-8 deg at its root")
        for (tip, W_, hh) in (((-0.041, 0.030), 0.0090, 0.0026), ((-0.034, 0.043), 0.0096, 0.0030), ((-0.021, 0.049), 0.0082, 0.0022)):
            poly, mid = leaf_poly(pv, f(*tip), W_, bend=0.10 * d, n=6)
            k.slab(poly, hh, 0.0006, WRAP)
            c = mid[4]; k.plate(ell(c[0], c[1], 0.0022, 0.0022, 0.0, 8), hh, 0.0004, 0.0003, BLUE)
            k.plate(band(mid[1:4], 0.0008), hh, 0.0003, 0.0, BRASS, ink=False)
        k.end()
    # banded grip
    k.tube(-0.044, 0.026, 0.0074, 0.0056, GUN, n=10, ink=False)
    for (a, b) in ((0.0098, 0.0230), (-0.0368, -0.0238)):
        segs = [(BLUE, 0.0068), (RED, 0.0060)] if a > 0 else [(RED, 0.0060), (BLUE, 0.0068)]
        y = a
        for (mat, ln) in segs:
            r = 0.0098 if mat is RED else 0.0092
            k.tube(y, y + ln, r, r * 0.76, mat, n=8, ch=0.0006); y += ln + 0.0001
    ferrule(k, 0.0215, 0.0262, 0.0104); ferrule(k, -0.0412, -0.0365, 0.0104)
    # sun-stone medallion
    k.slab(star_poly(0, YC, [0.0200, 0.0172] * 4, 0.0136, math.pi / 8), 0.0072, 0.0008, BRASS)
    k.plate(circle(0, YC, 0.0128, 20), 0.0072, 0.0006, 0.0005, RED)
    k.plate(circle(0, YC, 0.0092, 16), 0.0078, 0.0005, 0.0004, BLUE)
    k.gem(0, YC, 0.0046, 0.0083, h=0.0018, n=8, bezel=BRASS, bezel_w=0.0010)
    k.ring(0, YC, 0.0131, 0.0126, 0.0076, 0.0, n=20, ink=False, glow=True, hull=False)
    fx = tfx((0, 0.050, 0.0050), (0, 0.160, 0.0030), ew=0.021, ey=0.105,
             extra={"Sun": (0, YC, 0.0085), "EyeF": (-0.0095, 0.0365), "EyeR": (-0.0095, -0.0505)})
    return finishTF(k, fx)

# ===================== 4. SHINOBI (shuriken): blades = black spear-points with swept-back shuriken flukes at the root and a
# crimson ridge + clan mon; black tsuba guards, crimson cord grip; big 4-point shuriken on the axle in the centre.
# ANIM: shuriken spins (Spin Z), crimson scarf on the rear guard flutters (Sway) =====================
def build_shinobi():
    k = KitTF("TwinFang_Shinobi", "shinobi")
    for (yg, d, wm) in ((0.037, 1, 0.0152), (-0.051, -1, 0.0126)):
        y0 = yg + d * 0.006; L = abs((TIPF[1] if d > 0 else TIPR[1]) - y0)
        path = lambda t, y0=y0, L=L, d=d: (0.0, y0 + d * L * t)
        w = lambda t, wm=wm: (0.0085 + (wm - 0.0085) * sm(t / 0.22)) if t < 0.22 else wm * (1 - (t - 0.22) / 0.78) ** 0.95 + 0.0002
        T = lambda t: 0.0042 * (1 - t) ** 0.5 + 0.0004
        cblade(k, path, [0, .07, .14, .22, .34, .48, .62, .76, .88, .95, 1], w, w, T, edge=STEEL, face=GUN, inlay=RED)
        k.gline(path, lin(0.20, 0.80, 7), lambda t: 0.0010, lambda t: T(t) + 0.0006 * (1 - t))
        fb = Mp(y0, d)
        for s in (1, -1):
            pts = mpts(fb, [(0.0100, s * 0.0050), (0.0070, s * 0.0160), (0.0000, s * 0.0250), (-0.0110, s * 0.0300)])
            k.bandslab(pts, [0.0095, 0.0075, 0.0045, 0.0008], 0.0036, 0.0007, RED)
            k.plate(band(pts[:3], [0.0030, 0.0024, 0.0012]), 0.0036, 0.0004, 0.0003, GUN)
        c = path(0.12)
        k.plate(circle(c[0], c[1], 0.0044, 14), T(0.12) + 0.0001, 0.0005, 0.0004, RED)
        k.plate(circle(c[0], c[1], 0.0020, 10), T(0.12) + 0.0006, 0.0004, 0.0, GUN, ink=False)
        f = Mp(yg, d)
        ts = mpoly(f, [(-0.0030, -0.0150), (0.0030, -0.0150), (0.0040, -0.0120), (0.0040, 0.0120), (0.0030, 0.0150), (-0.0030, 0.0150), (-0.0040, 0.0120), (-0.0040, -0.0120)])
        k.slab(ts, 0.0062, 0.0008, GUN)
        k.plate(inset(ts, 0.0016), 0.0062, 0.0005, 0.0004, NAVY)
        k.plate(mpoly(f, [(-0.0010, -0.0110), (0.0010, -0.0110), (0.0010, 0.0110), (-0.0010, 0.0110)]), 0.0067, 0.0003, 0.0, NAVY, ink=False, glow=True)
    # axle + crimson cord wraps (criss-cross) + bronze ferrules
    k.tube(-0.047, 0.034, 0.0050, 0.0040, GUN, n=8, ink=False)
    k.wraps2(0.0185, 3, 0.0040, 0.0008, 0.0090, 0.0068, WRAP, tilts=(0.30,))
    k.wraps2(-0.0455, 3, 0.0040, 0.0008, 0.0090, 0.0068, WRAP, tilts=(-0.30,))
    ferrule(k, 0.0160, 0.0185, 0.0098, BRASS); ferrule(k, -0.0320, -0.0295, 0.0098, BRASS)
    ferrule(k, 0.0325, 0.0345, 0.0098, BRASS); ferrule(k, -0.0485, -0.0465, 0.0098, BRASS)
    # scarf on the rear guard (animated)
    f = Mp(-0.051, -1); pv = f(0.0, 0.011)
    k.slab(ell(*f(0.0, 0.0100), 0.0044, 0.0036, 0.0, 10), 0.0060, 0.0007, RED)
    k.begin("Scarf", anim="Sway", axis="Z", amp=8, freq=1.1, pivot=(pv[0], pv[1], 0.0),
            note="crimson scarf tied at the rear guard flutters: rotate about local Z +-8 deg at the knot")
    p1 = mpts(f, [(0.002, 0.012), (0.009, 0.019), (0.020, 0.0225), (0.034, 0.0210), (0.048, 0.0250), (0.062, 0.0300)])
    k.bandslab(p1, [0.0076, 0.0084, 0.0080, 0.0072, 0.0062, 0.0050], 0.0024, 0.0006, RED)
    k.plate(band(p1[1:], [0.0018, 0.0018, 0.0016, 0.0014, 0.0010]), 0.0024, 0.0003, 0.0, WRAP, ink=False)
    p2 = mpts(f, [(0.016, 0.0190), (0.030, 0.0150), (0.044, 0.0160), (0.056, 0.0140)])
    k.bandslab(p2, [0.0060, 0.0056, 0.0046, 0.0030], 0.0018, 0.0006, WRAP)
    k.end()
    # shuriken (animated)
    star = star_poly(0, YC, [0.0300] * 4, 0.0082, math.pi / 4)
    k.begin("Star", anim="Spin", axis="Z", speed=220, pivot=(0.0, YC, 0.0),
            note="4-point shuriken spins in the blade plane (local Z) 220 deg/s; radius 30 mm clears both guards")
    k.ringshape(0, YC, lambda a: polar_r(star, 0, YC, a), 0.0044, 0.0074, 0.0008, STEEL, inner=GUN, n=24)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2; dd = Vector((math.cos(a), math.sin(a))); nn = Vector((-dd.y, dd.x)); c = Vector((0, YC))
        kite = [tuple(c + dd * 0.0090), tuple(c + dd * 0.0130 + nn * 0.0036), tuple(c + dd * 0.0245), tuple(c + dd * 0.0130 - nn * 0.0036)]
        k.plate(ccw(kite), 0.0074, 0.0005, 0.0004, GUN)
        k.plate(band([tuple(c + dd * 0.0140), tuple(c + dd * 0.0210)], 0.0009), 0.0079, 0.0003, 0.0, NAVY, ink=False, glow=True)
    k.ring(0, YC, 0.0080, 0.0044, 0.0080, 0.0007, RED, inner=GUN, n=16)
    k.ring(0, YC, 0.0068, 0.0060, 0.0084, 0.0, n=16, ink=False, glow=True, hull=False)
    k.end()
    k.gem(*Mp(0.037, 1)(-0.002, 0.0), 0.0022, 0.0067, h=0.0012, n=6, bezel=RED, bezel_w=0.0008)
    k.gem(*Mp(-0.051, -1)(-0.002, 0.0), 0.0022, 0.0067, h=0.0012, n=6, bezel=RED, bezel_w=0.0008)
    fx = tfx((0, 0.075, 0.0040), (0, 0.160, 0.0030), ew=0.013, ey=0.090, extra={"Star": (0, YC, 0.0060), "Scarf": (-0.030, -0.110)})
    return finishTF(k, fx)

# ===================== 5. OUTRUN (synthwave): blades = chrome chisel-wedges painted as a sunset (yellow -> orange -> pink ->
# purple) with a cyan ridge; striped synthwave sun rising behind each blade root (open gaps between the stripes), chrome
# spoiler fins under it, neon grip, cassette-tape medallion. ANIM: both cassette reels spin (Spin Z) =====================
def build_outrun():
    k = KitTF("TwinFang_Outrun", "outrun")
    for (yg, d, wbm, wtm) in ((0.036, 1, 0.0135, 0.0080), (-0.050, -1, 0.0112, 0.0068)):
        y0 = yg + d * 0.006; L = abs((TIPF[1] if d > 0 else TIPR[1]) - y0)
        path = lambda t, y0=y0, L=L, d=d: (0.0, y0 + d * L * t)
        wb = lambda t, w_=wbm: (w_ if t < 0.55 else w_ * (1 - (t - 0.55) / 0.45)) + 0.0002
        wt = lambda t, w_=wtm: (w_ if t < 0.80 else w_ * (1 - (t - 0.80) / 0.20)) + 0.0002
        wl, wr = (wt, wb) if d > 0 else (wb, wt)
        T = lambda t: 0.0042 * (1 - 0.85 * t) + 0.0003
        for (a, b, fc) in ((0, .25, BRASS), (.25, .5, RED), (.5, .75, BLUE), (.75, 1.0, NAVY)):
            cblade(k, path, tsband(a, b, 0.125, (0.55, 0.80, 0.96)), wl, wr, T, edge=STEEL, face=fc, inlay=WRAP)
        k.gline(path, lin(0.06, 0.82, 8), lambda t: 0.0010, lambda t: T(t) + 0.0006 * (1 - t))
        f = Mp(yg, d)
        Rs = 0.0275
        def chord(v1, v2, n=4):
            ptsR = [(math.sqrt(max(0.0, Rs * Rs - v * v)), v) for v in lin(v1, v2, n)]
            return [(u, v) for (u, v) in ptsR] + [(-u, v) for (u, v) in reversed(ptsR)]
        for (v1, v2, col, n) in ((0.0195, 0.0275, BRASS, 6), (0.0130, 0.0172, BRASS, 3), (0.0074, 0.0108, RED, 2), (0.0024, 0.0054, BLUE, 2)):
            k.slab(mpoly(f, chord(v1, v2, n)), 0.0034, 0.0007, col)
        k.plate(mpoly(f, chord(0.0210, 0.0258, 5)), 0.0034, 0.0004, 0.0003, RED)
        sp = mpoly(f, [(-0.009, -0.004), (0.009, -0.004), (0.005, -0.012), (-0.007, -0.023), (-0.017, -0.028), (-0.014, -0.019)])
        k.slab(sp, 0.0052, 0.0008, STEEL)
        k.plate(band(mpts(f, [(0.005, -0.0070), (-0.004, -0.0140), (-0.0135, -0.0225)]), 0.0024), 0.0052, 0.0004, 0.0003, BLUE)
        k.gem(*f(-0.0050, -0.0100), 0.0020, 0.0056, h=0.0012, n=6, bezel=WHITE, bezel_w=0.0007)
        ferrule(k, *sorted((yg - d * 0.0020, yg + d * 0.0030)), 0.0112, WHITE)
    # neon grip
    k.tube(-0.046, 0.032, 0.0074, 0.0056, NAVY, n=10, ink=False)
    for (a, n_) in ((0.0125, 3), (-0.0435, 3)):
        y = a
        for i in range(n_):
            col = BLUE if i % 2 == 0 else WRAP
            k.tube(y, y + 0.0048, 0.0092, 0.0070, col, n=8, ch=0.0007); y += 0.0052
    for y in (0.0125 + 0.0155, -0.0435 - 0.0030): k.tube(y, y + 0.0020, 0.0096, 0.0074, n=10, ink=False, glow=True, hull=False)
    # cassette medallion
    hw, hy = 0.0120, 0.0180
    cas = ccw([(-hw + 0.002, YC - hy), (hw - 0.002, YC - hy), (hw, YC - hy + 0.002), (hw, YC + hy - 0.002), (hw - 0.002, YC + hy),
               (-hw + 0.002, YC + hy), (-hw, YC + hy - 0.002), (-hw, YC - hy + 0.002)])
    k.slab(cas, 0.0074, 0.0009, GUN)
    k.plate(rect(-0.0105, YC - 0.0160, -0.0030, YC + 0.0160), 0.0074, 0.0005, 0.0004, BLUE)
    k.plate(rect(-0.0098, YC - 0.0150, -0.0080, YC + 0.0150), 0.0079, 0.0003, 0.0, BRASS, ink=False)
    k.plate(rect(-0.0074, YC - 0.0150, -0.0058, YC + 0.0150), 0.0079, 0.0003, 0.0, RED, ink=False)
    k.plate(ccw([(0.0110, YC - 0.0120), (0.0110, YC + 0.0120), (0.0070, YC + 0.0090), (0.0070, YC - 0.0090)]), 0.0074, 0.0005, 0.0004, NAVY)
    WY = (YC - 0.0118, YC + 0.0118)
    k.plate(rect(-0.0020, WY[0], 0.0052, WY[1]), 0.0074, 0.0005, 0.0004, NAVY)
    k.plate(rect(0.0000, YC - 0.0040, 0.0032, YC + 0.0040), 0.0079, 0.0003, 0.0, WRAP, ink=False)
    for (x, y) in ((-0.0098, YC - 0.0165), (-0.0098, YC + 0.0165), (0.0098, YC - 0.0165), (0.0098, YC + 0.0165)):
        k.plate(circle(x, y, 0.0010, 8), 0.0074, 0.0004, 0.0, STEEL)
    for nm, yy in (("ReelA", YC - 0.0072), ("ReelB", YC + 0.0072)):
        k.begin(nm, anim="Spin", axis="Z", speed=180, pivot=(0.0016, yy, 0.0),
                note="cassette reel turns in the blade plane (local Z) 180 deg/s, both reels the same way")
        k.plate(star_poly(0.0016, yy, [0.0040] * 6, 0.0029), 0.0079, 0.0004, 0.0003, WHITE)
        k.plate(circle(0.0016, yy, 0.0015, 8), 0.0083, 0.0003, 0.0, GUN, ink=False)
        k.end()
    fx = tfx((0, 0.060, 0.0045), (0, 0.150, 0.0030), ew=0.014, ey=0.095,
             extra={"SunF": (-0.012, 0.040), "SunR": (-0.012, -0.054), "Cassette": (0, YC, 0.0080)})
    return finishTF(k, fx)

BUILDERS = {"TwinFang_Gambit": build_gambit, "TwinFang_Koi": build_koi, "TwinFang_Obsidian": build_obsidian,
            "TwinFang_Shinobi": build_shinobi, "TwinFang_Outrun": build_outrun}
NAMES = {"TwinFang_Gambit": "1_gambit", "TwinFang_Koi": "2_koi", "TwinFang_Obsidian": "3_obsidian",
         "TwinFang_Shinobi": "4_shinobi", "TwinFang_Outrun": "5_outrun"}
