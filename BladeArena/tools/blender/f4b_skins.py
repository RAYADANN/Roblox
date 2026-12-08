# v4 final batch B — 8 skins. Units m, pre-shift coords: +Y = tip, +X = edge = DOWN in the side view (screen up = -X), Z = thickness.
# Fingers (FP): grip top third = y -0.025..0.000 -> nothing of a guard goes below y ~ +0.002 off the grip axis (|x| > grip radius).
import bpy, math
from mathutils import Vector, Matrix

def pblade(k, path, ts, ue, us, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0066, Th=0.0042, taper=0.78, tip_from=0.55):
    """single-edge blade along any 2D path; ue(t) > 0 edge side (+X of path normal), us(t) < 0 spine side."""
    b = BL(); b.path = path
    b.Tt = lambda t: Th * (1 - taper * ease((t - tip_from) / (1 - tip_from))) + 0.0002
    k.blade(path, ts, lambda t: ssec(ue(t), us(t), b.Tt(t), g=G, face=face, spine=spine, sedge=sedge, edge=edge), cap0=GUN)
    b.lo = lambda t: face_rng(ue(t), us(t), G)[0]; b.hi = lambda t: face_rng(ue(t), us(t), G)[1]
    b.zf = b.Tt; b.ue = ue; b.us = us; b.Th = Th
    return b
def helix_ribbon(k, y0, y1, turns, rxf, rzf, w, mat, a0=0.0, spt=16, flat=0.22, n=6, glow=False, hull=True):
    """flat ribbon spiralling around a blade/grip whose half-width rxf(f) / half-thickness rzf(f) vary along it (f = 0..1)."""
    N = int(turns * spt) + 1; P = []; TH = []
    for i in range(N):
        f = i / (N - 1); th = a0 + 2 * math.pi * turns * f
        P.append(Vector((rxf(f) * math.cos(th), y0 + (y1 - y0) * f, rzf(f) * math.sin(th)))); TH.append(th)
    rings = []
    for i, p in enumerate(P):
        tg = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)]).normalized()
        rad = Vector((math.cos(TH[i]) / max(1e-6, rxf(i / (N - 1))), 0, math.sin(TH[i]) / max(1e-6, rzf(i / (N - 1))))).normalized()
        b1 = (rad - tg * rad.dot(tg)).normalized(); b2 = tg.cross(b1)
        ww = w(i / (N - 1)) if callable(w) else w
        rings.append([tuple(p + b1 * ww * flat * math.cos(2 * math.pi * q / n) + b2 * ww * math.sin(2 * math.pi * q / n)) for q in range(n)])
    return k.loft(rings, mat, cap0=mat, cap1=mat, hull=hull, glow=glow)
def zball(k, x, y, z, r, mat=WHITE, glow=False, gem=False, n=8, rings=4):
    ob = sphere(k, y, r, n=n, rings=rings, cx=x, glow=glow, gem=gem, mat=mat)
    ob.data.transform(Matrix.Translation((0, 0, z))); return ob
def face_z(W, T, u):
    g = min(min(0.0050, W * 0.30), W * 0.32); iw = min(0.0007, W * 0.05); r = min(min(0.0050, W * 0.26), W * 0.30)
    a = W - g - iw; Tg = T * 0.5; u = abs(u)
    if u <= r: return T + 0.0005
    return Tg + (T - Tg) * max(0.0, a - u) / max(1e-6, a - r - iw)
def sleigh_bell(k, cx, cy, r, mat=BRASS, slit=GUN, bandm=RED, n=12, rings=7, glint=False):
    """round jingle (sleigh) bell: gold ball, coloured equator band, dark slit with two holes, top loop."""
    sphere(k, cy, r, n=n, rings=rings, cx=cx, mat=mat, rzk=0.80)
    zt = 0.80 * r
    sd = 1 if cx >= 0 else -1                                  # slit on the outer side; every decal stays on the ball surface
    k.plate(ccw(stadium(cx + sd * r * 0.30, cy - r * 0.34, cx + sd * r * 0.30, cy + r * 0.34, r * 0.075, n=4)), zt * 0.875, 0.0005, 0.0003, slit)
    for s in (-1, 1): k.plate(circle(cx + sd * r * 0.30, cy + s * r * 0.40, r * 0.13, 8), zt * 0.84, 0.0005, 0.0003, slit)
    k.lathe([(cy - r * 0.10, r * 0.985), (cy - r * 0.07, r * 1.035), (cy + r * 0.07, r * 1.035), (cy + r * 0.10, r * 0.985)], [INK, bandm, INK], n=n, rzk=0.80, cx=cx)

# ===================== F1. CANDY CANE — Christmas peppermint knife: blade = peppermint candy in red / white / mint diagonal stripes with a
# glowing mint edge; guard = big red bow with holly and berries, a gold jingle bell hangs below; grip = white candy stick with red + mint
# spiral; pommel = the candy-cane crook (red/white). =====================
GLOW_COL.update({"mint": ("#22FFC0", "#E6FFF8"), "berry": ("#FF1E3C", "#FFD0D8")})
SKINS.update({"f4_candy": dict(glow="mint", gem="berry", rim="#FFE0E6", pal={
    "NAVY":  ("#B8A8B8", "#F4EEF4", "#FFFFFF", "#FFFFFF"),       # blade face (white, stripes multiplied in)
    "STEEL": ("#3AA890", "#B8FFEC", "#F0FFFA", "#FFFFFF"),       # mint-white edge bevel
    "RED":   ("#5A0010", "#D8102A", "#FF4A50", "#FFD0C8"),       # candy red
    "WHITE": ("#A898A8", "#F2ECF2", "#FFFFFF", "#FFFFFF"),       # candy white
    "BRASS": ("#7A3C00", "#E8A014", "#FFDC50", "#FFFADC"),       # gold
    "MINT":  ("#033A1C", "#0E8A3C", "#3ED46E", "#D0FFDC"),       # holly
    "GUN":   ("#2A0008", "#6A0418", "#A8142A", "#F08090"),       # dark red (spine edge / slit)
    "WRAP":  ("#5A0010", "#D8102A", "#FF4A50", "#FFD0C8")})})
FCP = dict(TIP=0.214)
def build_candy():
    k = KitF4("Fang_CandyCane", "f4_candy")
    TIP = (0.0030, FCP["TIP"]); y0, y1 = 0.030, TIP[1]
    path = lambda t: (0.0, y0 + (y1 - y0) * t)
    def ue(t):
        if t < 0.62: return 0.0150 + 0.0026 * math.sin(0.5 * math.pi * t / 0.62)
        u = (t - 0.62) / 0.38; return 0.0176 + (TIP[0] - 0.0176) * u ** 1.5
    def us(t):
        if t < 0.55: return -0.0136 + 0.0006 * math.sin(math.pi * t / 0.55)
        u = (t - 0.55) / 0.45; return -0.0136 + (TIP[0] + 0.0136) * u ** 1.15
    ts = [0, .08, .18, .3, .42, .52, .6, .68, .76, .83, .89, .94, .975, 1]
    b = pblade(k, path, ts, ue, us, face=NAVY, spine=RED, edge=STEEL, sedge=GUN, G=0.0060, Th=0.0046)
    zf = b.zf
    k.strip(path, [0.02, .1, .2, .3, .42, .52, .62, .7, .78, .84], lambda t: b.hi(t) - 0.0020, lambda t: b.hi(t) - 0.0007, zf, mat=STEEL, h=0.0003, glow=True)
    k.strip(path, [0.04, .15, .3, .45, .55], lambda t: b.lo(t) + 0.0005, lambda t: b.lo(t) + 0.0013, zf, mat=WHITE, h=0.0003)
    # ---- guard core: gold collar + red cuff
    k.tube(0.000, 0.012, 0.0118, 0.0106, BRASS, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0124, 0.0112, RED, n=14, ch=0.0004, hull=False)
    KC = (-0.0215, 0.0335)
    # holly leaves fanning forward (behind the bow)
    for (tx, ty, bend) in ((-0.046, 0.058, 0.10), (-0.012, 0.064, -0.10), (-0.034, 0.072, 0.05)):
        lp, mid = leaf_poly((KC[0] + 0.002, KC[1] + 0.006), (tx, ty), 0.0150, bend=bend, n=7)
        k.slab(lp, 0.0030, 0.0006, MINT, zc=-0.0012)
        k.ribbon(mid[1:-1], 0.0008, 0.0018, 0.0002, INK)
    # big red bow above the blade root: two loops (back-up / forward-up), two tails down to the collar
    for s_ in (-1, 1):
        L_ = lambda u, v: (KC[0] - 1.3 * v, KC[1] + s_ * 1.3 * u)
        loop = smooth_closed([L_(0.003, 0.002), L_(0.012, 0.012), L_(0.020, 0.018), L_(0.024, 0.010), L_(0.022, -0.002), L_(0.014, -0.006), L_(0.004, -0.003)], 2)
        puff(k, loop, 0.0062, RED, side=RED, d=(0.0020, 0.0007))
        k.plate(smooth_closed([L_(0.009, 0.004), L_(0.016, 0.011), L_(0.019, 0.006), L_(0.015, 0.000)], 1), 0.0062, 0.0004, 0.0003, GUN)
    for (ex, ey) in ((-0.004, 0.008), (-0.002, 0.034)):
        tail = smooth_open([(KC[0] + 0.004, KC[1] + (ey - KC[1]) * 0.15), (KC[0] * 0.5 + ex * 0.5, KC[1] + (ey - KC[1]) * 0.6), (ex, ey)], 1)
        k.bandslab(tail, [0.0064, 0.0062, 0.0060, 0.0058, 0.0056, 0.0054, 0.0052][:len(tail)], 0.0040, 0.0006, RED)
    puff(k, circle(KC[0], KC[1], 0.0084, 14), 0.0074, RED, side=RED, d=(0.0026, 0.0009))
    # berries (glowing red) on the knot
    for (bx, by, br) in ((KC[0] + 0.0020, KC[1] - 0.0030, 0.0028), (KC[0] - 0.0030, KC[1] + 0.0020, 0.0026), (KC[0] + 0.0030, KC[1] + 0.0036, 0.0024)):
        k.gem(bx, by, br, 0.0072, h=0.0018, n=8, bezel=None)
    # ---- gold jingle bell hangs below (sways)
    k.begin("Bell", anim="Sway", axis="Z", amp=16, freq=1.2, pivot=(0.0100, 0.0200, 0.0),
            note="gold jingle bell swings under the bow: about local Z (blade-face normal) +-16 deg, 1.2 Hz; jingle on equip / throw")
    k.slab(ccw(stadium(0.0100, 0.0200, 0.0160, 0.0200, 0.0018, n=3)), 0.0016, 0.0004, BRASS)
    sleigh_bell(k, 0.0280, 0.0200, 0.0130, BRASS, GUN, BRASS)
    k.end()
    # ---- grip: white candy stick, red + mint spiral
    k.tube(-0.0880, 0.0010, 0.0090, 0.0081, WHITE, n=12, ink=False)
    k.helix(-0.0870, -0.0010, 3.0, 0.0090, 0.0081, 0.0028, a0=0.0, mats=[RED] * 6, n=6, spt=8)
    k.helix(-0.0870, -0.0010, 3.0, 0.0090, 0.0081, 0.0014, a0=math.pi, mats=[MINT] * 6, n=5, spt=8, hull=False)
    k.tube(-0.0445, -0.0425, 0.0098, 0.0089, n=12, ink=False, glow=True, hull=False)
    # ---- pommel: candy-cane crook, curling UP (-X) and back toward the hand side, red/white segments
    C = (-0.0175, -0.1040); R = 0.0175
    pts = [(0.0, -0.0860), (0.0, -0.0910), (0.0, -0.0960), (0.0, -0.1010)] + [(C[0] + R * math.cos(a), C[1] + R * math.sin(a)) for a in [math.radians(-10 - 10 * i) for i in range(19)]]
    pts += [(C[0] - R - 0.0004, C[1] + 0.0045), (C[0] - R - 0.0008, C[1] + 0.009)]
    segtube(k, pts, 0.0080, [RED, WHITE], n=12, rzk=0.86, per=2)
    zball(k, pts[-1][0], pts[-1][1] + 0.0002, 0.0, 0.0072, WHITE, n=10, rings=5)
    # ---- snowflakes orbit the blade root
    k.begin("Flakes", anim="Orbit", axis="Y", speed=90, pivot=(0.0, 0.080, 0.0),
            note="3 mint snowflakes circle the blade about local Y (knife axis) 90 deg/s; burst on kill")
    for i, (a, yy, s_) in enumerate(((0.3, 0.072, 0.0060), (2.4, 0.090, 0.0050), (4.4, 0.106, 0.0055))):
        s0 = snap(k)
        k.plate(star_poly(0.0, yy, [s_] * 6, s_ * 0.30, a0=0.2), 0.0006, 0.0004, 0.0, STEEL, ink=False, glow=True)
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), a) @ Matrix.Translation((-0.030, 0.0, 0.0)))
    k.end()
    fx = ffx(TIP, 0.020, extra={"Bow": (KC[0], KC[1], 0.008), "Bell": (0.028, 0.020), "Crook": (C[0] - R, C[1]), "Berries": (-0.004, 0.021, 0.008)})
    body = finishF(k, fx, TIP)
    stripe_tweak("f4_candy", "NAVY", 52, 0.030, ["#FFFFFF", "#E0102A", "#FFFFFF", "#20D898"], gy=0.038)
    return body
BUILDERS["Fang_CandyCane"] = build_candy; NAMES["Fang_CandyCane"] = "1_candycane"

# ===================== D2. JINGLE BELLS (Dragon M) — Christmas sleigh bells: guard = two big gold jingle bells (up and down) on a red bow with
# holly; blade = gold with a glowing red ribbon winding along it; grip = red-white twisted candy; pommel = small jingle bell. =====================
GLOW_COL.update({"ribbon": ("#FF2448", "#FFD6DE"), "bellgold": ("#FFD21E", "#FFFBE0")})
SKINS.update({"f4_jingle": dict(glow="ribbon", gem="bellgold", rim="#FFF0C8", pal={
    "BRASS": ("#5A2200", "#D07A00", "#FFC020", "#FFF2B0"),       # bell gold (deeper)
    "STEEL": ("#7A4000", "#F0A810", "#FFE060", "#FFFBE0"),       # gold edge
    "NAVY":  ("#5A2A00", "#C07A10", "#F0B830", "#FFEAA0"),       # blade face gold (deeper)
    "RED":   ("#480008", "#B00018", "#F02030", "#FFB0A8"),
    "WHITE": ("#A89898", "#F2ECEC", "#FFFFFF", "#FFFFFF"),
    "MINT":  ("#033A1C", "#0E8A3C", "#3ED46E", "#D0FFDC"),
    "GUN":   ("#1A0800", "#3A1A04", "#62340E", "#B88A50"),       # bell slit
    "WRAP":  ("#520010", "#C80C28", "#FF4448", "#FFD0C8"),
    "BLUE":  ("#6A3A06", "#D89A2A", "#FFD870", "#FFF6D0")})})
DJP = dict(TIP=0.214)
def build_jingle():
    k = KitF4("Dragon_JingleBells", "f4_jingle")
    TIP = (0.0, DJP["TIP"]); y0, y1 = 0.040, TIP[1]
    path = lambda t: (0.0, y0 + (y1 - y0) * t)
    W = lambda t: 0.0150 * (1 - t) ** 0.85 + 0.0030 * math.sin(math.pi * t) * (1 - t) + 0.0002
    T = lambda t: 0.0056 * (1 - t) ** 0.5 + 0.0005
    ts = [0, .06, .14, .24, .35, .46, .57, .67, .76, .84, .91, .96, .99, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=NAVY, inlay=BRASS)
    # glowing red ribbon winding along the blade (S-wave on both faces)
    f2t = lambda f: 0.04 + 0.80 * f
    helix_ribbon(k, y0 + (y1 - y0) * 0.04, y0 + (y1 - y0) * 0.84, 1.75, lambda f: W(f2t(f)) * 0.98 + 0.0006, lambda f: T(f2t(f)) + 0.0010,
                 lambda f: 0.0052 * (1 - 0.45 * f), RED, a0=0.6, spt=14, flat=0.25, n=6)
    helix_ribbon(k, y0 + (y1 - y0) * 0.04, y0 + (y1 - y0) * 0.84, 1.75, lambda f: W(f2t(f)) * 0.98 + 0.0012, lambda f: T(f2t(f)) + 0.0018,
                 lambda f: 0.0014 * (1 - 0.45 * f), RED, a0=0.6, spt=14, flat=0.25, n=4, glow=True, hull=False)
    for (sx_, sy_, r_) in ((-0.016, 0.110, 0.0032), (0.014, 0.150, 0.0026), (-0.010, 0.190, 0.0022)):
        k.plate(star_poly(sx_ * 0.4, sy_, [r_] * 4, r_ * 0.32), T((sy_ - y0) / (y1 - y0)) + 0.0004, 0.0004, 0.0, STEEL, ink=False, glow=True)
    # ---- guard: gold collar + crossbar
    k.tube(0.000, 0.012, 0.0118, 0.0108, BRASS, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0124, 0.0114, RED, n=14, ch=0.0004, hull=False)
    GC_ = 0.030
    k.slab(ccw(stadium(-0.022, GC_, 0.022, GC_, 0.0060, n=4)), 0.0050, 0.0008, BRASS)
    k.tube(0.010, 0.042, 0.0090, 0.0080, BRASS, n=12, ch=0.0008)
    # holly leaves fanning forward + berries
    for s in (1, -1):
        for (tx, ty, w) in ((0.016, 0.068, 0.0140), (0.030, 0.058, 0.0120)):
            lp, mid = leaf_poly((s * 0.004, GC_ + 0.004), (s * tx, ty), w, bend=0.10 * s, n=5)
            k.slab(lp, 0.0030, 0.0006, MINT, zc=-0.0004)
            k.ribbon(mid[1:-1], 0.0008, 0.0026, 0.0002, INK)
    # red bow on the centre
    for s in (1, -1):
        lp = smooth_closed([(0.0, GC_), (s * 0.009, GC_ + 0.006), (s * 0.016, GC_ + 0.018), (s * 0.008, GC_ + 0.026), (s * 0.001, GC_ + 0.012)], 1)
        puff(k, lp, 0.0074, RED, side=RED, d=(0.0022, 0.0008))
        k.plate(smooth_closed([(s * 0.004, GC_ + 0.009), (s * 0.011, GC_ + 0.016), (s * 0.007, GC_ + 0.021)], 1), 0.0074, 0.0004, 0.0003, GUN)
    puff(k, circle(0.0, GC_ + 0.002, 0.0080, 14), 0.0086, RED, side=RED, d=(0.0026, 0.0009))
    k.gem(0.0, GC_ + 0.002, 0.0036, 0.0088, h=0.0018, n=8, bezel=BRASS)
    # ---- two big jingle bells (up / down), each swings
    for nm, s in (("BellUp", -1), ("BellDown", 1)):
        k.begin(nm, anim="Sway", axis="Z", amp=12, freq=1.4 if s < 0 else 1.6, pivot=(s * 0.016, GC_, 0.0),
                note=f"big jingle bell ({'top' if s < 0 else 'bottom'}) swings about local Z +-12 deg, opposite phase to the other bell; jingle SFX on equip / throw")
        k.slab(ccw(stadium(s * 0.012, GC_, s * 0.020, GC_, 0.0024, n=3)), 0.0026, 0.0005, BRASS)
        sleigh_bell(k, s * 0.0350, GC_, 0.0160, BRASS, GUN, RED, n=12, rings=7)
        k.end()
    # ---- grip: red + white twisted candy
    k.tube(-0.0880, 0.0010, 0.0092, 0.0084, WHITE, n=12, ink=False)
    k.helix(-0.0870, -0.0010, 3.5, 0.0092, 0.0084, 0.0034, a0=0.0, mats=[RED] * 5, n=5, spt=7)
    k.tube(-0.0915, -0.0870, 0.0108, 0.0100, BRASS, n=12, ch=0.0007)
    # ---- pommel: small jingle bell
    k.tube(-0.1000, -0.0915, 0.0040, 0.0040, BRASS, n=8, ch=0.0004)
    k.begin("Pommel", anim="Sway", axis="Z", amp=10, freq=1.8, pivot=(0.0, -0.0990, 0.0),
            note="small pommel jingle bell wiggles about local Z +-10 deg, 1.8 Hz")
    sleigh_bell(k, 0.0, -0.1130, 0.0115, BRASS, GUN, RED, n=10, rings=6)
    k.end()
    fx = ffx(TIP, GC_, extra={"BellUp": (-0.034, GC_), "BellDown": (0.034, GC_), "Bow": (0.0, GC_ + 0.002, 0.010), "Ribbon": (0.0, 0.110, 0.005),
                               "PommelBell": (0.0, -0.113)})
    body = finishD(k, fx, TIP)
    ramp_tweak("f4_jingle", "NAVY", y0, TIP[1], [(0.0, "#FFFFFF"), (1.0, "#FFF2C0")], scr=("#FFF6D0", 0.30, 0.75), gy=GYD)
    return body
BUILDERS["Dragon_JingleBells"] = build_jingle; NAMES["Dragon_JingleBells"] = "8_jinglebells"

# ===================== F2. MEDUSA — the Gorgon's dagger: guard = Medusa's green face with a gold diadem and glowing yellow eyes, six snakes of
# hair rise up and down and forward; blade = serpent-curved (S) petrified stone with glowing emerald cracks, the point already turned to gold;
# grip wound with a gold snake; pommel = gold snake head with a forked tongue. =====================
GLOW_COL.update({"gorgon": ("#2EFF8A", "#E6FFF0"), "gorgoneye": ("#FFE01E", "#FFFFE0")})
SKINS.update({"f4_medusa": dict(glow="gorgon", gem="gorgoneye", rim="#E0FFE8", pal={
    "NAVY":  ("#2E3A36", "#7A8C84", "#B8C8BE", "#EEF6F0"),       # petrified stone face (green-grey)
    "STEEL": ("#4A5058", "#A8B0B8", "#E4EAEE", "#FFFFFF"),       # stone edge
    "MINT":  ("#063A1A", "#14903E", "#4CDA6A", "#D8FFD8"),       # snake / face green
    "BRASS": ("#6E3000", "#E8980E", "#FFDC44", "#FFFCE0"),       # gold
    "GUN":   ("#0A1A10", "#183A24", "#2E6440", "#90C8A0"),       # dark green
    "RED":   ("#5A0010", "#D0142C", "#FF4E4E", "#FFD0C0"),       # tongues
    "WHITE": ("#7A8A80", "#DCE8E0", "#FFFFFF", "#FFFFFF"),
    "WRAP":  ("#063A1A", "#14903E", "#4CDA6A", "#D8FFD8"),
    "VIOL":  ("#14301C", "#2C6A3C", "#58A868", "#C8F0D0")})})
FMP = dict(TIP=0.212)
def build_medusa():
    k = KitF4("Fang_Medusa", "f4_medusa")
    y0, y1 = 0.034, FMP["TIP"]
    path = lambda t: (0.0060 * math.sin(math.pi * 1.5 * t) * (1 - 0.35 * t) - 0.0010 * t, y0 + (y1 - y0) * t)
    TIP = path(1.0)
    ue = lambda t: (0.0148 + 0.0010 * math.sin(math.pi * t)) * (1 - ease((t - 0.62) / 0.38)) + 0.00005 if t < 1 else 0.0
    us = lambda t: -(0.0128 + 0.0004 * math.sin(math.pi * t)) * (1 - ease((t - 0.50) / 0.50) ** 0.85) - 0.00005 if t < 1 else 0.0
    ts = [0, .06, .14, .22, .30, .38, .46, .54, .62, .70, .77, .84, .90, .95, .98, 1]
    b = pblade(k, path, ts, ue, us, face=NAVY, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0060, Th=0.0046, tip_from=0.5)
    # emerald cracks (glow) lying on the stone face, a few branches
    def onface(t, f): return (b.lo(t) + (b.hi(t) - b.lo(t)) * f)
    def P(t, f):
        c = Vector(path(t)); d = (Vector(path(min(1, t + 1e-4))) - Vector(path(max(0, t - 1e-4)))).normalized(); n = Vector((d.y, -d.x))
        u = onface(t, f); return (c.x + n.x * u, c.y + n.y * u)
    crack = [(0.06, 0.45), (0.14, 0.62), (0.21, 0.40), (0.30, 0.58), (0.38, 0.35), (0.47, 0.55), (0.55, 0.42), (0.63, 0.55)]
    glow_line(k, [P(t, f) for t, f in crack], [0.0022 - 0.0014 * i / 7 for i in range(8)], b.Th + 0.0004)
    for (t0, f0, t1, f1) in ((0.21, 0.40, 0.25, 0.10), (0.30, 0.58, 0.36, 0.85), (0.47, 0.55, 0.52, 0.18)):
        glow_line(k, [P(t0, f0), P(t1, f1)], [0.0014, 0.0005], b.Th + 0.0003)
    # gold band where stone turns to gold
    k.strip(path, [0.70, 0.71, 0.72, 0.73], lambda t: b.lo(t) - 0.0002, lambda t: b.hi(t) + 0.0002, b.zf, mat=BRASS, h=0.0004)
    # ---- guard core: gold collar
    k.tube(0.000, 0.012, 0.0118, 0.0106, BRASS, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0124, 0.0112, MINT, n=14, ch=0.0004, hull=False)
    FC = (0.0, 0.0250); FR = 0.0205
    # snakes of hair (behind the face): 3 rise up, 3 go down, all forward; each ends in a head with glowing eyes
    def snake(sgn, ang, L, A, ph):
        th = math.radians(ang); d = Vector((sgn * math.cos(th), math.sin(th))); pp = Vector((-d.y, d.x))
        base = Vector(FC) + d * (FR * 0.55); pts = []
        for i in range(9):
            f = i / 8; q = base + d * (L * f) + pp * (A * math.sin(2 * math.pi * 0.85 * f + ph) * min(1.0, f * 3))
            pts.append((q.x, q.y))
        tubeXY(k, pts, [0.0056 - 0.0020 * i / 8 for i in range(9)], MINT, n=6, rzk=0.85)
        hx, hy = pts[-1]; dx, dy = pts[-1][0] - pts[-2][0], pts[-1][1] - pts[-2][1]; dn = math.hypot(dx, dy); dx, dy = dx / dn, dy / dn
        S_ = 1.45
        head = [(hx - dy * 0.0040 * S_, hy + dx * 0.0040 * S_), (hx + dx * 0.0060 * S_ - dy * 0.0034 * S_, hy + dy * 0.0060 * S_ + dx * 0.0034 * S_), (hx + dx * 0.0100 * S_, hy + dy * 0.0100 * S_),
                (hx + dx * 0.0060 * S_ + dy * 0.0034 * S_, hy + dy * 0.0060 * S_ - dx * 0.0034 * S_), (hx + dy * 0.0040 * S_, hy - dx * 0.0040 * S_), (hx - dx * 0.0020 * S_, hy - dy * 0.0020 * S_)]
        puff(k, smooth_closed(ccw(head), 1), 0.0050, MINT, side=MINT, d=(0.0018, 0.0006))
        ex, ey = hx + dx * 0.0056 * S_ - dy * 0.0012 * S_ * sgn, hy + dy * 0.0056 * S_ + dx * 0.0012 * S_ * sgn
        k.gem(ex, ey, 0.0015, 0.0048, h=0.0010, n=6, bezel=None)
        t0 = (hx + dx * 0.0098 * S_, hy + dy * 0.0098 * S_); t1 = (t0[0] + dx * 0.0040, t0[1] + dy * 0.0040)
        k.ribbon([t0, t1], 0.0010, 0.0008, 0.0008, RED)
        for e_ in (-1, 1): k.ribbon([t1, (t1[0] + dx * 0.0022 - dy * 0.0014 * e_, t1[1] + dy * 0.0022 + dx * 0.0014 * e_)], 0.0008, 0.0008, 0.0008, RED)
    for nm, sgn in (("SnakesUp", -1), ("SnakesDown", 1)):
        k.begin(nm, anim="Sway", axis="Z", amp=8, freq=0.9 if sgn < 0 else 1.1, pivot=(FC[0], FC[1], 0.0),
                note=f"Medusa's snakes ({'upper' if sgn < 0 else 'lower'} 3) writhe: sway about local Z +-8 deg, opposite phase to the other group; hiss on equip")
        for (ang, L, A, ph) in ((-12, 0.026, 0.0045, 0.0), (28, 0.030, 0.0050, 2.2), (62, 0.026, 0.0045, 4.0)):
            snake(sgn, ang, L, A, ph)
        k.end()
    # the face: green disc, gold diadem, eyebrows, glowing eyes, mouth
    puff(k, circle(FC[0], FC[1], FR, 20), 0.0092, MINT, side=GUN, d=(0.0040, 0.0014))
    zt = 0.0092
    sc_ = FR / 0.0168
    Uf = lambda cx, cy, u, v: U(cx, cy, u * sc_, v * sc_)
    dia = band([Uf(FC[0], FC[1], u, -v) for (u, v) in [(-0.0130, 0.0060), (-0.0070, 0.0110), (0.0, 0.0124), (0.0070, 0.0110), (0.0130, 0.0060)]], 0.0048)
    k.plate(dia, zt - 0.0004, 0.0008, 0.0004, BRASS)
    gx_, gy_ = Uf(FC[0], FC[1], 0.0, 0.0124); k.gem(gx_, gy_, 0.0024, zt + 0.0002, h=0.0012, n=6, bezel=BRASS)
    k.begin("Eyes", anim="Pulse", amp=0.15, freq=0.7, pivot=(FC[0], FC[1], 0.0),
            note="Medusa's eyes flare (stone gaze): scale 1 -> 1.15 + Neon brightness x2, 0.7 Hz; big flash on throw")
    for s_ in (-1, 1):
        ex, ey = Uf(FC[0], FC[1], s_ * 0.0058, 0.0020)
        gemshape(k, ell(ex, ey, 0.0030, 0.0046, 0.0, 10), zt + 0.0002, 0.0012, 0.0010)
    k.end()
    for s_ in (-1, 1):
        k.ribbon([Uf(FC[0], FC[1], s_ * 0.0020, 0.0055), Uf(FC[0], FC[1], s_ * 0.0062, 0.0070), Uf(FC[0], FC[1], s_ * 0.0098, 0.0058)], 0.0014, zt + 0.0001, 0.0004, GUN)
    k.ribbon([Uf(FC[0], FC[1], -0.0045, -0.0064), Uf(FC[0], FC[1], 0.0, -0.0070), Uf(FC[0], FC[1], 0.0045, -0.0062)], 0.0014, zt, 0.0004, GUN)
    k.ribbon([Uf(FC[0], FC[1], 0.0, 0.0010), Uf(FC[0], FC[1], 0.0, -0.0030)], 0.0016, zt + 0.0001, 0.0004, VIOL)
    # ---- grip: green, a gold snake winds around it
    k.tube(-0.0880, 0.0010, 0.0090, 0.0081, GUN, n=12, ink=False)
    k.helix(-0.0860, -0.0010, 2.5, 0.0092, 0.0083, 0.0034, a0=0.0, mats=[BRASS] * 6, n=6, spt=9, taper=lambda f: 0.65 + 0.35 * math.sin(math.pi * f) ** 0.4)
    k.tube(-0.0920, -0.0870, 0.0106, 0.0098, BRASS, n=12, ch=0.0007)
    # ---- pommel: gold snake head (upright, looking back / down the knife), forked tongue
    k.tube(-0.1010, -0.0900, 0.0092, 0.0084, BRASS, n=12, ch=0.0007)
    hp = Upoly(0.0, -0.1080, [(0.0175, -0.0080), (0.0175, 0.0060), (0.0100, 0.0090), (0.0000, 0.0090), (-0.0120, 0.0070), (-0.0200, 0.0010), (-0.0150, -0.0055),
                               (0.0000, -0.0090), (0.0110, -0.0100)])
    hp = smooth_closed(hp, 1)
    puff(k, hp, 0.0070, BRASS, side=BRASS, d=(0.0026, 0.0009))
    ex, ey = U(0.0, -0.1080, -0.0080, 0.0030)
    k.gem(ex, ey, 0.0022, 0.0066, h=0.0012, n=6, bezel=None)
    k.ribbon([U(0.0, -0.1080, -0.0185, -0.0010), U(0.0, -0.1080, -0.0060, -0.0026)], 0.0010, 0.0070, 0.0003, INK)
    tg = [U(0.0, -0.1080, -0.0190, -0.0004), U(0.0, -0.1080, -0.0250, -0.0004)]
    k.ribbon(tg, 0.0014, 0.0012, 0.0010, RED)
    for s_ in (-1, 1): k.ribbon([tg[1], U(0.0, -0.1080, -0.0290, -0.0004 + s_ * 0.0030)], 0.0011, 0.0012, 0.0010, RED)
    k.plate(Upoly(0.0, -0.1080, [(0.0000, 0.0050), (0.0080, 0.0040), (0.0100, 0.0010), (0.0020, 0.0020)]), 0.0068, 0.0004, 0.0003, MINT)
    fx = ffx(TIP, 0.024, extra={"Face": (FC[0], FC[1], 0.010), "EyeL": (U(FC[0], FC[1], -0.0058, 0.002)[0], U(FC[0], FC[1], -0.0058, 0.002)[1], 0.010),
                                 "EyeR": (U(FC[0], FC[1], 0.0058, 0.002)[0], U(FC[0], FC[1], 0.0058, 0.002)[1], 0.010), "GoldTip": path(0.85),
                                 "SnakeHead": (0.0, -0.108)})
    body = finishF(k, fx, TIP)
    noise_tweak("f4_medusa", "NAVY", 180.0, "#7A8A80", "#FFFFFF", 0.35, 0.65)
    ramp_tweak("f4_medusa", "NAVY", y0, y1, [(0.0, "#FFFFFF"), (0.68, "#F0FFF4"), (1.0, "#FFFFFF")], scr=("#FFC830", 0.95, 0.66), gy=GYF)
    ramp_tweak("f4_medusa", "STEEL", y0, y1, [(0.0, "#FFFFFF"), (1.0, "#FFFFFF")], scr=("#FFD448", 0.95, 0.72), gy=GYF)
    return body
BUILDERS["Fang_Medusa"] = build_medusa; NAMES["Fang_Medusa"] = "2_medusa"

# ===================== F3. SUNSET — the sky at sunset: blade = a straight double-edged SUN RAY (symmetric beam), gradient night indigo -> purple
# -> pink -> orange -> gold with stars at the root; guard = a glowing sun with spinning rays, half hidden by lilac clouds; grip = indigo with
# gold bands; pommel = a lilac cloud with a crescent moon (night at the bottom, day at the tip). =====================
GLOW_COL.update({"sunray": ("#FFB02E", "#FFF6DC"), "sunwhite": ("#FFE45A", "#FFFFF0")})
SKINS.update({"f4_sunset": dict(glow="sunray", gem="sunwhite", rim="#FFE0F0", pal={
    "BLUE":  ("#C8B0D0", "#F4ECFA", "#FFFFFF", "#FFFFFF"),       # blade face (white, gradient multiplied)
    "STEEL": ("#A06A20", "#FFD070", "#FFF2C8", "#FFFFFF"),       # golden edge
    "NAVY":  ("#140A40", "#2E1A80", "#5A3AC8", "#C8B8FF"),       # indigo
    "VIOL":  ("#3A0E6A", "#8A3CD0", "#C890FF", "#F4E6FF"),       # purple
    "WHITE": ("#7A5AA0", "#D8C0F0", "#F8F0FF", "#FFFFFF"),       # lilac clouds
    "PINK":  ("#8A0A4A", "#F0409A", "#FF9AD0", "#FFF0F8"),
    "BRASS": ("#7A3C00", "#E8A014", "#FFDC50", "#FFFADC"),
    "ORNG":  ("#7A2A00", "#F07010", "#FFB040", "#FFF0C8"),
    "GUN":   ("#0A0620", "#1C1240", "#3A2A70", "#A090D0"),
    "WRAP":  ("#140A40", "#2E1A80", "#5A3AC8", "#C8B8FF")})})
FSP = dict(TIP=0.226, SC=0.0440, SR=0.0195)
def build_sunset():
    k = KitF4("Fang_Sunset", "f4_sunset")
    TIP = (0.0, FSP["TIP"]); SC_ = (0.0, FSP["SC"]); y0, y1 = SC_[1] + 0.006, TIP[1]
    path = lambda t: (0.0, y0 + (y1 - y0) * t)
    W = lambda t: 0.0118 * (1 - t) ** 0.95 + 0.0060 * (1 - t) ** 3 + 0.0002
    T = lambda t: 0.0050 * (1 - t) ** 0.6 + 0.0005
    ts = [0, .04, .10, .18, .28, .40, .52, .64, .75, .85, .93, .98, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=BLUE, inlay=BRASS)
    k.gline(path, [0.04, 0.2, 0.4, 0.6, 0.78, 0.9], lambda t: 0.0009 * (1 - t) + 0.0003, lambda t: T(t) + 0.0006)
    # stars at the (night) root of the ray
    for i, (sx_, tt, r_) in enumerate(((-0.0050, 0.08, 0.0030), (0.0045, 0.16, 0.0024), (-0.0035, 0.26, 0.0020), (0.0030, 0.33, 0.0016))):
        k.plate(star_poly(sx_, y0 + (y1 - y0) * tt, [r_] * 4, r_ * 0.30, a0=0.3), face_z(W(tt), T(tt), sx_) + 0.0002, 0.0004, 0.0, STEEL, ink=False, glow=True)
    # ---- guard core
    k.tube(0.000, 0.012, 0.0118, 0.0106, BRASS, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0124, 0.0112, VIOL, n=14, ch=0.0004, hull=False)
    # ---- the sun: spinning ray crown behind, glowing disc, lilac clouds over the lower half
    k.begin("Rays", anim="Spin", axis="Z", speed=35, pivot=(SC_[0], SC_[1], 0.0),
            note="sun ray crown spins about local Z (blade-face normal) 35 deg/s; flare x3 on kill")
    rays = []
    for i in range(12):
        a = 2 * math.pi * i / 12 + 0.13; Rr = 0.0420 if i % 2 == 0 else 0.0330
        rays += [Rr]
    k.slab(star_poly(SC_[0], SC_[1], rays, 0.0215, a0=0.13), 0.0040, 0.0007, ORNG)
    k.plate(star_poly(SC_[0], SC_[1], [r - 0.0055 for r in rays], 0.0205, a0=0.13), 0.0040, 0.0004, 0.0003, BRASS)
    k.end()
    k.slab(circle(SC_[0], SC_[1], FSP["SR"] + 0.0028, 24), 0.0068, 0.0008, ORNG)
    gemshape(k, circle(SC_[0], SC_[1], FSP["SR"], 24), 0.0066, 0.0022, 0.0036)
    for (cx_, cy_, circ) in ((0.0150, SC_[1] - 0.002, ((0.0130, SC_[1] - 0.014, 0.0090), (0.0165, SC_[1] - 0.002, 0.0115), (0.0140, SC_[1] + 0.012, 0.0095), (0.0200, SC_[1] + 0.022, 0.0070))),
                             (-0.0190, SC_[1] + 0.014, ((-0.0180, SC_[1] + 0.006, 0.0075), (-0.0215, SC_[1] + 0.018, 0.0085), (-0.0165, SC_[1] + 0.028, 0.0062)))):
        cp = cloud_poly(cx_, cy_, circ, n=30)
        puff(k, cp, 0.0098, WHITE, side=WHITE, d=(0.0036, 0.0013))
    # ---- grip: indigo with gold bands and a glow ring
    k.tube(-0.0880, 0.0010, 0.0090, 0.0081, NAVY, n=12, ink=False)
    k.wraps2(-0.0860, 5, 0.0150, 0.0022, 0.0100, 0.0091, VIOL, ring_at=2, ring_mat=BRASS, tilts=(0.25, -0.25))
    # ---- pommel: lilac cloud with a crescent moon
    k.tube(-0.0950, -0.0870, 0.0104, 0.0096, BRASS, n=12, ch=0.0007)
    cp = cloud_poly(0.0, -0.1080, ((-0.0040, -0.1020, 0.0090), (0.0060, -0.1060, 0.0080), (-0.0010, -0.1150, 0.0085), (0.0080, -0.1150, 0.0060), (-0.0100, -0.1110, 0.0060)), n=30)
    puff(k, cp, 0.0090, WHITE, side=WHITE, d=(0.0034, 0.0012))
    k.begin("Moon", anim="Float", axis="X", amp=0.0018, freq=0.6, pivot=(-0.0150, -0.1110, 0.0),
            note="crescent moon bobs on the pommel cloud: float along local X +-1.8 mm, 0.6 Hz")
    moon = [(-0.0170 + 0.0110 * math.cos(a), -0.1110 + 0.0110 * math.sin(a)) for a in [math.radians(100 + 16 * i) for i in range(11)]]
    moon += [(-0.0170 + 0.0055 + 0.0082 * math.cos(a), -0.1110 + 0.0082 * math.sin(a) * 1.05) for a in [math.radians(250 - 14 * i) for i in range(11)]]
    gemshape(k, ccw(moon), 0.0080, 0.0014, 0.0012)
    k.end()
    fx = ffx(TIP, SC_[1], extra={"Sun": (SC_[0], SC_[1], 0.009), "Rays": (-0.030, SC_[1]), "Stars": (0.0, y0 + 0.02, 0.005), "Moon": (-0.015, -0.111)})
    body = finishF(k, fx, TIP)
    ramp_tweak("f4_sunset", "BLUE", y0, y1, [(0.0, "#2E1C8A"), (0.22, "#7A30C8"), (0.45, "#F04AA8"), (0.68, "#FF7A2E"), (0.88, "#FFC838"), (1.0, "#FFF0A0")], gy=GYF)
    ramp_tweak("f4_sunset", "STEEL", y0, y1, [(0.0, "#C8A0FF"), (0.45, "#FFB0D8"), (1.0, "#FFFFFF")], gy=GYF)
    return body
BUILDERS["Fang_Sunset"] = build_sunset; NAMES["Fang_Sunset"] = "3_sunset"

# ===================== F4. SPIDER QUEEN — Halloween spider queen: guard = a black spider with a glowing red hourglass, crown of red eyes and
# 8 legs hugging the blade root (up/down, all forward); blade = dark violet hooked FANG (chelicera curve) with a glowing acid-lime web and edge;
# grip = black with violet wraps; pommel = a glowing web disc that slowly turns. =====================
GLOW_COL.update({"acid": ("#B4FF1E", "#F4FFD8"), "hourglass": ("#FF1E3C", "#FFD0D8")})
SKINS.update({"f4_spider": dict(glow="acid", gem="hourglass", rim="#E8D8FF", pal={
    "NAVY":  ("#14062A", "#36125E", "#6A2EA8", "#D0B0FF"),       # dark violet blade face
    "STEEL": ("#3A5A0A", "#A0E030", "#E4FF9A", "#FFFFFF"),       # acid edge
    "GUN":   ("#030206", "#0E0A16", "#241C34", "#7A6A98"),       # black chitin
    "VIOL":  ("#2A0A4A", "#6A20B0", "#A860F0", "#EED8FF"),
    "BRASS": ("#14061E", "#34124E", "#5E2C86", "#B890E0"),       # violet "metal"
    "RED":   ("#5A0010", "#D0142C", "#FF4E4E", "#FFD0C0"),
    "WHITE": ("#6A6A80", "#C8C8DC", "#F4F4FF", "#FFFFFF"),
    "WRAP":  ("#2A0A4A", "#6A20B0", "#A860F0", "#EED8FF"),
    "LIME":  ("#2A5A00", "#7AD810", "#C8FF4A", "#F4FFD8")})})
FQP = dict(TIP=0.210)
def build_spider():
    k = KitF4("Fang_SpiderQueen", "f4_spider")
    y0, y1 = 0.036, FQP["TIP"]
    path = lambda t: (0.0160 * t ** 2.6, y0 + (y1 - y0) * t)        # hooks towards the edge side like a chelicera fang
    TIP = path(1.0)
    ue = lambda t: (0.0120 + 0.0030 * math.sin(math.pi * min(1, t / 0.7)) * (1 - t)) * (1 - ease((t - 0.55) / 0.45)) + 0.00004 if t < 1 else 0.0
    us = lambda t: -(0.0150 - 0.0020 * t) * (1 - ease((t - 0.35) / 0.65) ** 0.75) - 0.00004 if t < 1 else 0.0
    ts = [0, .06, .14, .22, .30, .38, .46, .54, .62, .70, .77, .84, .90, .95, .98, 1]
    b = pblade(k, path, ts, ue, us, face=NAVY, spine=VIOL, edge=STEEL, sedge=GUN, G=0.0056, Th=0.0044, tip_from=0.45)
    k.strip(path, [0.02, .1, .2, .3, .4, .5, .6, .68, .75], lambda t: b.hi(t) - 0.0016, lambda t: b.hi(t) - 0.0006, b.zf, mat=STEEL, h=0.0003, glow=True)
    # glowing web on the face: radial threads from the root + 3 sagging arcs
    def P(t, f):
        c = Vector(path(t)); d = (Vector(path(min(1, t + 1e-4))) - Vector(path(max(0, t - 1e-4)))).normalized(); n = Vector((d.y, -d.x))
        u = b.lo(t) + (b.hi(t) - b.lo(t)) * f; return (c.x + n.x * u, c.y + n.y * u)
    hub = P(0.02, 0.5)
    for f in (0.10, 0.50, 0.90):
        glow_line(k, [hub, P(0.30, f), P(0.58, 0.25 + f * 0.5)], [0.0011, 0.0009, 0.0006], b.Th + 0.0004)
    for (t0, w) in ((0.14, 0.0010), (0.28, 0.0009), (0.44, 0.0007)):
        glow_line(k, [P(t0, 0.10), P(t0 + 0.035, 0.30), P(t0 + 0.045, 0.5), P(t0 + 0.035, 0.70), P(t0, 0.90)], w, b.Th + 0.0004)
    # venom drops on the face near the edge
    for (tt, f) in ((0.34, 0.86), (0.52, 0.84)):
        x_, y_ = P(tt, f); gemshape(k, smooth_closed([(x_ - 0.0012, y_), (x_ + 0.0010, y_ - 0.0012), (x_ + 0.0030, y_), (x_ + 0.0010, y_ + 0.0012)], 1), b.Th - 0.0003, 0.0010, 0.0008)
    # ---- guard core
    k.tube(0.000, 0.012, 0.0118, 0.0106, GUN, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0124, 0.0112, VIOL, n=14, ch=0.0004, hull=False)
    SC_ = (0.0, 0.0260)
    # 8 legs: 4 up, 4 down; each = thigh up/out then shin forward onto the blade root (never back over the fingers)
    for nm, sgn in (("LegsUp", -1), ("LegsDown", 1)):
        k.begin(nm, anim="Sway", axis="Z", amp=6, freq=1.6 if sgn < 0 else 1.9, pivot=(SC_[0], SC_[1], 0.0),
                note=f"spider legs ({'upper' if sgn < 0 else 'lower'} 4) creep: sway about local Z +-6 deg, quick 'tap' rhythm, opposite phase to the other group")
        for i, (ky, kx, fy, fx_) in enumerate(((0.006, 0.030, 0.002, 0.044), (0.018, 0.038, 0.030, 0.050), (0.032, 0.036, 0.060, 0.040), (0.044, 0.026, 0.084, 0.024))):
            p0 = (SC_[0] + sgn * 0.010, SC_[1] - 0.010 + 0.0070 * i)
            knee = (sgn * kx, SC_[1] + ky - 0.008)
            if i == 0: foot = (sgn * fx_, max(0.004, SC_[1] + fy - 0.020))
            else: foot = (sgn * fx_ * 0.62, SC_[1] + fy - 0.012)
            mid1 = ((p0[0] + knee[0]) / 2 + sgn * 0.004, (p0[1] + knee[1]) / 2 - 0.002)
            mid2 = ((knee[0] + foot[0]) / 2 + sgn * 0.003, (knee[1] + foot[1]) / 2 + 0.002)
            pts = smooth_open([p0, mid1, knee, mid2, foot], 1)
            tubeXY(k, pts, [0.0044 - 0.0030 * (j / (len(pts) - 1)) ** 0.8 for j in range(len(pts))], GUN, n=6, rzk=0.8)
            zball(k, knee[0], knee[1], 0.0, 0.0036, VIOL, n=6, rings=3)
        k.end()
    # body: abdomen (big, black, red hourglass) + head with a crown of glowing eyes
    ab = ell(SC_[0] - 0.0010, SC_[1] + 0.0010, 0.0185, 0.0170, 0.0, 24)
    puff(k, ab, 0.0100, GUN, side=GUN, d=(0.0040, 0.0014))
    hg = Upoly(SC_[0] - 0.0010, SC_[1] + 0.0010, [(-0.0064, 0.0090), (0.0064, 0.0090), (0.0010, 0.0), (0.0064, -0.0090), (-0.0064, -0.0090), (-0.0010, 0.0)])
    gemshape(k, hg, 0.0098, 0.0012, 0.0010)
    k.plate(ccw(band([(SC_[0] - 0.0140, SC_[1] - 0.0090), (SC_[0] - 0.0170, SC_[1] + 0.0010), (SC_[0] - 0.0130, SC_[1] + 0.0100)], 0.0020)), 0.0094, 0.0004, 0.0002, VIOL)
    hd = (SC_[0], SC_[1] + 0.0215)
    puff(k, ell(hd[0], hd[1], 0.0094, 0.0080, 0.0, 16), 0.0080, GUN, side=GUN, d=(0.0028, 0.0010))
    for (u, v, r) in ((-0.0028, 0.0026, 0.0018), (0.0028, 0.0026, 0.0018), (-0.0050, -0.0004, 0.0012), (0.0050, -0.0004, 0.0012), (0.0, 0.0050, 0.0011)):
        ex, ey = hd[0] - u * 1.15, hd[1] + v * 1.15; k.gem(ex, ey, r * 1.2, 0.0078, h=0.0010, n=6, bezel=None)
    for s_ in (-1, 1):
        fang = smooth_closed([(hd[0] + s_ * 0.0030, hd[1] + 0.0060), (hd[0] + s_ * 0.0050, hd[1] + 0.0110), (hd[0] + s_ * 0.0020, hd[1] + 0.0140), (hd[0] + s_ * 0.0008, hd[1] + 0.0080)], 1)
        k.slab(fang, 0.0026, 0.0005, VIOL)
    # ---- grip: black chitin, violet wraps, acid ring
    k.tube(-0.0880, 0.0010, 0.0090, 0.0081, GUN, n=12, ink=False)
    k.wraps2(-0.0860, 5, 0.0150, 0.0022, 0.0100, 0.0091, VIOL, ring_at=2, ring_mat=GUN, tilts=(0.40, -0.40))
    # ---- pommel: glowing web disc (turns)
    k.tube(-0.0950, -0.0870, 0.0104, 0.0096, GUN, n=12, ch=0.0007)
    WC = (0.0, -0.1080); WR = 0.0150
    k.begin("Web", anim="Spin", axis="Z", speed=30, pivot=(WC[0], WC[1], 0.0), note="web disc on the pommel slowly turns about local Z 30 deg/s")
    k.ringz(WC[0], WC[1], lambda a: WR, WR - 0.0030, 0.0034, mat=GUN, n=20)
    k.slab(circle(WC[0], WC[1], WR - 0.0020, 20), 0.0018, 0.0004, NAVY)
    for i in range(6):
        a = math.pi * i / 3; k.ribbon([(WC[0], WC[1]), (WC[0] + (WR - 0.003) * math.cos(a), WC[1] + (WR - 0.003) * math.sin(a))], 0.0009, 0.0018, 0.0004, STEEL)
    for rr in (0.0045, 0.0085):
        k.ring(WC[0], WC[1], rr + 0.0005, rr - 0.0004, 0.0004, 0.0, n=12, zc=0.0021, ink=False, glow=True, hull=False)
        k.ring(WC[0], WC[1], rr + 0.0005, rr - 0.0004, 0.0004, 0.0, n=12, zc=-0.0021, ink=False, glow=True, hull=False)
    k.gem(WC[0], WC[1], 0.0026, 0.0018, h=0.0014, n=6, bezel=None)
    k.end()
    fx = ffx(TIP, SC_[1], extra={"Hourglass": (SC_[0], SC_[1], 0.011), "Eyes": (hd[0], hd[1], 0.009), "Web": (WC[0], WC[1]), "Venom": path(0.5)})
    body = finishF(k, fx, TIP)
    return body
BUILDERS["Fang_SpiderQueen"] = build_spider; NAMES["Fang_SpiderQueen"] = "4_spiderqueen"

# ===================== F5. SWEET TEDDY — Valentine dessert teddy: guard = a plush teddy-bear head (round ears, muzzle, heart nose, rosy cheeks);
# blade = a broad rounded CAKE-SERVER blade in pink icing with a white cream wave dripping from the spine, sprinkles and glowing hearts;
# grip = cream swirl; pommel = a big glowing heart. =====================
GLOW_COL.update({"bubblegum": ("#FF4ACB", "#FFE6F8"), "heartpink": ("#FF2E7A", "#FFD8E8")})
SKINS.update({"f4_teddy": dict(glow="bubblegum", gem="heartpink", rim="#FFE0F0", pal={
    "NAVY":  ("#A0306A", "#F47AB8", "#FFC0DE", "#FFF2F8"),       # pink icing face
    "STEEL": ("#B0507A", "#FFB0D4", "#FFE8F4", "#FFFFFF"),       # pink edge
    "WHITE": ("#B89AA8", "#FFF2F4", "#FFFFFF", "#FFFFFF"),       # cream
    "GUN":   ("#3A1A0A", "#7A4220", "#B87040", "#F0C090"),       # teddy brown
    "PEACH": ("#8A5A2A", "#E8B880", "#FFE0B8", "#FFF8EC"),       # muzzle / inner ears
    "RED":   ("#6A0418", "#E81840", "#FF6A80", "#FFD8E0"),
    "BRASS": ("#9A2A6A", "#FF6AB8", "#FFB4DC", "#FFF0F8"),       # pink "metal"
    "MINT":  ("#0A6A5A", "#2ED8B0", "#8AFFE0", "#E8FFF8"),
    "BLUE":  ("#0A3A8A", "#2E80F0", "#80C0FF", "#E0F4FF"),
    "ORNG":  ("#8A6A00", "#FFD21E", "#FFF07A", "#FFFDE0"),
    "WRAP":  ("#B89AA8", "#FFF2F4", "#FFFFFF", "#FFFFFF")})})
FTP = dict(TIP=0.214, HC=0.0330, HR=0.0225)
def build_teddy():
    k = KitF4("Fang_SweetTeddy", "f4_teddy")
    y0, y1 = 0.046, FTP["TIP"]
    TIP = (0.0010, y1)
    path = lambda t: (TIP[0] * t, y0 + (y1 - y0) * t)
    ue = lambda t: 0.0130 + 0.0080 * math.sin(math.pi * min(1.0, t / 0.85)) ** 0.7 * (1 - ease((t - 0.75) / 0.25)) - 0.0128 * ease((t - 0.55) / 0.45) + (0.00005 if t < 1 else -0.0002)
    us = lambda t: -(0.0135 + 0.0015 * math.sin(math.pi * min(1, t / 0.7))) * (1 - ease((t - 0.62) / 0.38) ** 0.9) - (0.00005 if t < 1 else 0.0)
    ts = [0, .05, .12, .20, .28, .36, .44, .52, .60, .68, .75, .82, .88, .93, .97, 1]
    b = pblade(k, path, ts, ue, us, face=NAVY, spine=WHITE, edge=STEEL, sedge=WHITE, G=0.0058, Th=0.0046, tip_from=0.55)
    k.strip(path, [0.02, .1, .2, .3, .4, .5, .6, .7, .78, .84], lambda t: b.hi(t) - 0.0016, lambda t: b.hi(t) - 0.0006, b.zf, mat=STEEL, h=0.0003, glow=True)
    # cream wave dripping from the spine over the face (rounded drips, ON the face — the outline stays smooth)
    def P(t, f):
        c = Vector(path(t)); u = b.lo(t) + (b.hi(t) - b.lo(t)) * f; return (c.x + u, c.y)
    top = [P(t, 0.0) for t in [i / 16 * 0.80 for i in range(17)]]
    bot = []
    for i in range(33):
        t = 0.80 * (1 - i / 32); drip = 0.22 + 0.36 * max(0.0, math.sin(math.pi * 4 * t / 0.80)) ** 2.0 * (1 - 0.5 * t)
        bot.append(P(t, drip))
    cream = ccw(top + bot)
    k.plate(cream, b.Th - 0.0004, 0.0012, 0.0006, WHITE)
    # sprinkles + glowing hearts
    cols = [MINT, BLUE, ORNG, RED, MINT, ORNG, BLUE]
    for i in range(7):
        t = 0.12 + 0.09 * i; f = 0.50 + 0.25 * math.sin(i * 2.1)
        x_, y_ = P(t, f); a = rnd(i, 3) * math.pi
        k.plate(ccw(stadium(x_ - 0.0022 * math.sin(a), y_ - 0.0022 * math.cos(a), x_ + 0.0022 * math.sin(a), y_ + 0.0022 * math.cos(a), 0.0007, n=3)), b.zf(t) + 0.0001, 0.0004, 0.0002, cols[i])
    for (t, f, s) in ((0.22, 0.60, 0.00034), (0.46, 0.58, 0.00028), (0.66, 0.55, 0.00022)):
        x_, y_ = P(t, f); gemshape(k, heart_pts(x_, y_, s, 14), b.zf(t) - 0.0002, 0.0010, 0.0008)
    # ---- guard core
    k.tube(0.000, 0.012, 0.0118, 0.0106, BRASS, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0124, 0.0112, WHITE, n=14, ch=0.0004, hull=False)
    HC = (-0.0030, FTP["HC"]); HR = FTP["HR"]; sc_ = HR / 0.0185
    Uf = lambda cx, cy, u, v: U(cx, cy, u * sc_, v * sc_)
    k.begin("Head", anim="Sway", axis="Z", amp=7, freq=0.8, pivot=(HC[0] + 0.010, HC[1], 0.0),
            note="teddy head nods/tilts: sway about local Z +-7 deg, 0.8 Hz; happy wobble on kill")
    # ears (upper left / upper right in the picture), head, muzzle, cheeks, eyes, heart nose, mouth
    for s_ in (-1, 1):
        ex, ey = Uf(HC[0], HC[1], s_ * 0.0135, 0.0140)
        puff(k, circle(ex, ey, 0.0080 * sc_, 16), 0.0076, GUN, side=GUN, d=(0.0028, 0.0010), zc=-0.0006)
        k.plate(circle(ex, ey, 0.0046 * sc_, 12), 0.0070, 0.0005, 0.0003, PEACH)
    puff(k, circle(HC[0], HC[1], HR, 26), 0.0104, GUN, side=GUN, d=(0.0044, 0.0016))
    zt = 0.0104
    mz = Uf(HC[0], HC[1], 0.0, -0.0060)
    puff(k, ell(mz[0], mz[1], 0.0068 * sc_, 0.0084 * sc_, 0.0, 16), 0.0040, PEACH, side=PEACH, d=(0.0016, 0.0006), zc=zt - 0.0016)
    for s_ in (-1, 1):
        cx_, cy_ = Uf(HC[0], HC[1], s_ * 0.0112, -0.0052); k.plate(ell(cx_, cy_, 0.0028 * sc_, 0.0036 * sc_, 0.0, 10), zt - 0.0008, 0.0005, 0.0003, BRASS)
        ex, ey = Uf(HC[0], HC[1], s_ * 0.0068, 0.0032)
        k.plate(ell(ex, ey, 0.0030 * sc_, 0.0026 * sc_, 0.0, 12), zt - 0.0006, 0.0008, 0.0004, INK)
        gx_, gy_ = Uf(HC[0], HC[1], s_ * 0.0068 - 0.0010, 0.0042); k.plate(circle(gx_, gy_, 0.0011 * sc_, 6), zt + 0.0002, 0.0004, 0.0, WHITE, ink=False)
    nx, ny = Uf(HC[0], HC[1], 0.0, -0.0030)
    gemshape(k, heart_pts(nx, ny, 0.00030 * sc_, 14), zt + 0.0012, 0.0014, 0.0010)
    k.ribbon([Uf(HC[0], HC[1], -0.0036, -0.0098), Uf(HC[0], HC[1], -0.0016, -0.0110), Uf(HC[0], HC[1], 0.0, -0.0098), Uf(HC[0], HC[1], 0.0016, -0.0110), Uf(HC[0], HC[1], 0.0036, -0.0098)],
             0.0010, zt + 0.0006, 0.0004, INK)
    k.end()
    # ---- grip: cream swirl (white with pink spiral)
    k.tube(-0.0880, 0.0010, 0.0090, 0.0081, WHITE, n=12, ink=False)
    k.helix(-0.0870, -0.0010, 3.0, 0.0092, 0.0083, 0.0032, a0=0.0, mats=[NAVY] * 6, n=6, spt=8)
    k.tube(-0.0445, -0.0425, 0.0098, 0.0089, n=12, ink=False, glow=True, hull=False)
    k.tube(-0.0930, -0.0870, 0.0106, 0.0098, BRASS, n=12, ch=0.0007)
    # ---- pommel: big glowing heart in a pink frame (beats)
    PC = (0.0, -0.1090)
    k.slab(heart_pts(PC[0] + 0.0010, PC[1], 0.00090, 24), 0.0060, 0.0008, BRASS)
    k.begin("Heart", anim="Pulse", amp=0.12, freq=1.2, pivot=(PC[0], PC[1], 0.0), note="pommel heart beats: scale 1 -> 1.12 (lub-dub), 1.2 Hz")
    gemshape(k, heart_pts(PC[0] + 0.0010, PC[1], 0.00066, 20), 0.0058, 0.0030, 0.0030)
    k.end()
    fx = ffx(TIP, HC[1], extra={"Head": (HC[0], HC[1], 0.012), "Nose": (nx, ny, 0.011), "Heart": (PC[0], PC[1], 0.008), "Cream": P(0.4, 0.2)})
    body = finishF(k, fx, TIP)
    ramp_tweak("f4_teddy", "NAVY", y0, y1, [(0.0, "#FFFFFF"), (1.0, "#FFE6F2")], gy=GYF)
    return body
BUILDERS["Fang_SweetTeddy"] = build_teddy; NAMES["Fang_SweetTeddy"] = "5_sweetteddy"

# ===================== F6. PUMPKIN KING — king of Halloween: guard = a carved jack-o'-lantern with a glowing face wearing a gold crown with gems;
# blade = curved purple SCIMITAR rising up, a glowing yellow-green vine grows along it, point turns gold; grip = purple wound with a green vine;
# pommel = pumpkin stem with a curled leaf. =====================
GLOW_COL.update({"candle": ("#FFB41E", "#FFF8D8"), "crowngem": ("#C040FF", "#F4E0FF")})
SKINS.update({"f4_pumpkin": dict(glow="candle", gem="crowngem", rim="#FFE0B0", pal={
    "NAVY":  ("#1E0838", "#4A1A84", "#8A4AD8", "#E0C8FF"),       # purple blade face
    "STEEL": ("#5A2A8A", "#B070F0", "#E8CCFF", "#FFFFFF"),       # violet edge
    "ORNG":  ("#6A1E00", "#E8640A", "#FFA030", "#FFE8B8"),       # pumpkin
    "BRASS": ("#6E3000", "#E8980E", "#FFDC44", "#FFFCE0"),       # crown gold
    "MINT":  ("#0A3A10", "#2A8A1E", "#6ACC3A", "#E0FFC8"),       # vine / leaf
    "GUN":   ("#0C0618", "#1E1034", "#3A2460", "#9A88C8"),
    "VIOL":  ("#2A0A4A", "#6A20B0", "#A860F0", "#EED8FF"),
    "WRAP":  ("#2A0A4A", "#6A20B0", "#A860F0", "#EED8FF"),
    "RED":   ("#3A1404", "#7A3410", "#B0602A", "#F0B880"),       # stem brown
    "WHITE": ("#8A7A6A", "#EFE6D8", "#FFFFFF", "#FFFFFF")})})
FPP = dict(TIP=0.205, PC=0.0300, PR=0.0215)
def build_pumpkin():
    k = KitF4("Fang_PumpkinKing", "f4_pumpkin")
    y0 = 0.046
    path = lambda t: (-0.0300 * t ** 2.1, y0 + 0.1650 * t - 0.010 * t ** 3)     # rises UP (-X) like a scimitar
    TIP = path(1.0)
    ue = lambda t: (0.0140 + 0.0040 * math.sin(math.pi * min(1, t / 0.8)) ** 0.8) * (1 - ease((t - 0.62) / 0.38)) + (0.00004 if t < 1 else 0.0)
    us = lambda t: -(0.0110 - 0.0010 * t) * (1 - ease((t - 0.30) / 0.70) ** 0.7) - (0.00004 if t < 1 else 0.0)
    ts = [0, .05, .12, .20, .28, .36, .44, .52, .60, .68, .75, .82, .88, .93, .97, 1]
    b = pblade(k, path, ts, ue, us, face=NAVY, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0060, Th=0.0046, tip_from=0.50)
    def P(t, f):
        c = Vector(path(t)); d = (Vector(path(min(1, t + 1e-4))) - Vector(path(max(0, t - 1e-4)))).normalized(); n = Vector((d.y, -d.x))
        u = b.lo(t) + (b.hi(t) - b.lo(t)) * f; return (c.x + n.x * u, c.y + n.y * u)
    vine = [P(0.02 + 0.70 * i / 20, 0.5 + 0.30 * math.sin(i * 0.95)) for i in range(21)]
    glow_line(k, vine, [0.0022 - 0.0013 * i / 20 for i in range(21)], b.Th + 0.0004)
    for i in (3, 7, 11, 15):
        x_, y_ = vine[i]; d_ = 1 if math.sin(i * 0.95) < 0 else -1
        lp, mid = leaf_poly((x_, y_), (x_ + d_ * 0.0040, y_ + 0.0060), 0.0036, bend=0.15, n=5)
        k.plate(lp, b.Th - 0.0002, 0.0006, 0.0003, MINT)
    # ---- guard core
    k.tube(0.000, 0.012, 0.0118, 0.0106, GUN, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0124, 0.0112, ORNG, n=14, ch=0.0004, hull=False)
    PC = (0.0010, FPP["PC"]); PR = FPP["PR"]; sc_ = PR / 0.0175
    Uf = lambda cx, cy, u, v: U(cx, cy, u * sc_, v * sc_)
    Upf = lambda cx, cy, pts: Upoly(cx, cy, [(u * sc_, v * sc_) for (u, v) in pts])
    # pumpkin: lobed body (3 overlapping puffs) with groove lines
    for (du, rx, ry, zc) in ((-0.0090, 0.0120, 0.0150, -0.0010), (0.0090, 0.0120, 0.0150, -0.0010), (0.0, 0.0140, PR, 0.0)):
        cx_, cy_ = Uf(PC[0], PC[1], du, 0.0)
        puff(k, ell(cx_, cy_, ry * sc_, rx * sc_, 0.0, 22), 0.0104 if du == 0 else 0.0090, ORNG, side=ORNG, d=(0.0036, 0.0012), zc=zc)
    zt = 0.0104
    for s_ in (-1, 1):
        k.ribbon([Uf(PC[0], PC[1], s_ * 0.0060, 0.0120), Uf(PC[0], PC[1], s_ * 0.0078, 0.0), Uf(PC[0], PC[1], s_ * 0.0060, -0.0120)], 0.0009, zt - 0.0018, 0.0003, INK)
    # carved face (glow): triangle eyes, nose, toothy grin — the "candle" flickers
    k.begin("Face", anim="Pulse", amp=0.08, freq=3.0, pivot=(PC[0], PC[1], 0.0),
            note="jack-o'-lantern face flickers like a candle: scale 1 -> 1.08 + random Neon brightness 0.7..1.2, ~3 Hz")
    for s_ in (-1, 1):
        glowshape(k, Upf(PC[0], PC[1], [(s_ * 0.0020, 0.0018), (s_ * 0.0090, 0.0018), (s_ * 0.0055, 0.0078)]), zt - 0.0004, 0.0010, 0.0008)
    glowshape(k, Upf(PC[0], PC[1], [(-0.0020, -0.0012), (0.0020, -0.0012), (0.0, 0.0018)]), zt - 0.0004, 0.0010, 0.0006)
    grin = [(-0.0105, -0.0040), (-0.0070, -0.0060), (-0.0050, -0.0052), (-0.0036, -0.0070), (0.0, -0.0066), (0.0036, -0.0070), (0.0050, -0.0052),
            (0.0070, -0.0060), (0.0105, -0.0040), (0.0080, -0.0105), (0.0030, -0.0118), (0.0016, -0.0104), (-0.0016, -0.0104), (-0.0030, -0.0118), (-0.0080, -0.0105)]
    glowshape(k, Upf(PC[0], PC[1], grin), zt - 0.0004, 0.0010, 0.0008)
    k.end()
    # gold crown on top (up = -X), bobbing
    k.begin("Crown", anim="Float", axis="X", amp=0.0012, freq=1.0, pivot=(PC[0] - PR, PC[1], 0.0),
            note="the crown bobs on the pumpkin head: float along local X +-1.2 mm, 1.0 Hz; tilts on kill")
    cr = Upf(PC[0], PC[1], [(-0.0140, 0.0130), (0.0140, 0.0130), (0.0160, 0.0290), (0.0090, 0.0220), (0.0045, 0.0320), (0.0, 0.0230),
                               (-0.0045, 0.0320), (-0.0090, 0.0220), (-0.0160, 0.0290)])
    k.slab(cr, 0.0052, 0.0008, BRASS)
    k.plate(ccw(band([Uf(PC[0], PC[1], -0.0130, 0.0150), Uf(PC[0], PC[1], 0.0130, 0.0150)], 0.0024)), 0.0052, 0.0004, 0.0003, VIOL)
    for (u, v, r) in ((-0.0160, 0.0300, 0.0018), (0.0, 0.0240, 0.0024), (0.0160, 0.0300, 0.0018), (-0.0045, 0.0330, 0.0016), (0.0045, 0.0330, 0.0016)):
        gx_, gy_ = Uf(PC[0], PC[1], u, v); k.gem(gx_, gy_, r, 0.0050, h=0.0012, n=6, bezel=None)
    k.end()
    # ---- grip: purple with a green vine helix
    k.tube(-0.0880, 0.0010, 0.0090, 0.0081, VIOL, n=12, ink=False)
    k.helix(-0.0870, -0.0010, 2.5, 0.0092, 0.0083, 0.0026, a0=0.0, mats=[MINT] * 6, n=6, spt=9)
    k.tube(-0.0445, -0.0425, 0.0098, 0.0089, n=12, ink=False, glow=True, hull=False)
    k.tube(-0.0930, -0.0870, 0.0106, 0.0098, GUN, n=12, ch=0.0007)
    # ---- pommel: pumpkin stem with a curled leaf
    stem = smooth_open([(0.0, -0.0920), (-0.0010, -0.1020), (-0.0050, -0.1100), (-0.0110, -0.1140)], 1)
    tubeXY(k, stem, [0.0072 - 0.0028 * j / (len(stem) - 1) for j in range(len(stem))], RED, n=8, rzk=0.85)
    lp, mid = leaf_poly((-0.0030, -0.1000), (0.0150, -0.1180), 0.0130, bend=0.15, n=7)
    k.slab(lp, 0.0028, 0.0006, MINT)
    k.ribbon(mid[1:-1], 0.0008, 0.0026, 0.0002, INK)
    curl = [(-0.0110 + 0.0040 * math.cos(a), -0.1180 + 0.0040 * math.sin(a)) for a in [math.radians(90 + 40 * i) for i in range(8)]]
    tubeXY(k, smooth_open([(-0.0110, -0.1140)] + curl, 1), 0.0014, MINT, n=6)
    fx = ffx(TIP, PC[1], extra={"Lantern": (PC[0], PC[1], 0.011), "Crown": (PC[0] - PR - 0.010, PC[1]), "Vine": P(0.4, 0.5), "GoldTip": path(0.9), "Stem": (-0.011, -0.114)})
    body = finishF(k, fx, TIP)
    ramp_tweak("f4_pumpkin", "NAVY", y0, TIP[1], [(0.0, "#FFFFFF"), (0.62, "#FFFFFF"), (0.80, "#FFD860"), (1.0, "#FFC020")], scr=("#FFC830", 0.95, 0.66), gy=GYF)
    ramp_tweak("f4_pumpkin", "STEEL", y0, TIP[1], [(0.0, "#FFFFFF"), (0.62, "#FFFFFF"), (0.80, "#FFE070"), (1.0, "#FFC830")], scr=("#FFD448", 0.95, 0.66), gy=GYF)
    return body
BUILDERS["Fang_PumpkinKing"] = build_pumpkin; NAMES["Fang_PumpkinKing"] = "6_pumpkinking"

# ===================== D1. NEON JELLYFISH (Dragon M) — glowing deep-sea jellyfish: guard = a translucent pink bell (cup facing the tip) with
# glowing dots and a frilled rim; neon tentacles stream forward along the blade; blade = deep-sea navy dagger with a neon cyan->violet edge and
# a chain of bioluminescent dots; grip = dark navy with neon rings; pommel = a small baby jellyfish bell. =====================
GLOW_COL.update({"jellycyan": ("#2EF0FF", "#E6FFFF"), "jellypink": ("#FF4AE0", "#FFE0FA")})
SKINS.update({"f4_jelly": dict(glow="jellycyan", gem="jellypink", rim="#E0E8FF", pal={
    "NAVY":  ("#020824", "#081E5A", "#1A44A0", "#8AB0FF"),       # deep-sea blade face
    "STEEL": ("#1A5A9A", "#4AD8FF", "#C8F8FF", "#FFFFFF"),       # neon cyan edge
    "PINK":  ("#6A0A6A", "#E040C8", "#FF9AF0", "#FFF0FC"),       # bell
    "VIOL":  ("#2A0A6A", "#7A3AE8", "#B890FF", "#F0E6FF"),
    "BRASS": ("#2A0A6A", "#7A3AE8", "#B890FF", "#F0E6FF"),       # violet "metal"
    "GUN":   ("#02040E", "#0A1028", "#1C2A50", "#7A8AC0"),
    "WHITE": ("#8A7AB0", "#F0E6FF", "#FFFFFF", "#FFFFFF"),
    "WRAP":  ("#081A4A", "#14348A", "#2E60D0", "#B0D0FF"),
    "BLUE":  ("#0A3A8A", "#1E7AE8", "#6AC0FF", "#E0F4FF")})})
DNP = dict(TIP=0.214, BY=0.034)
def build_jelly():
    k = KitF4("Dragon_NeonJellyfish", "f4_jelly")
    TIP = (0.0, DNP["TIP"]); y0, y1 = 0.036, TIP[1]
    path = lambda t: (0.0, y0 + (y1 - y0) * t)
    W = lambda t: 0.0120 * (1 - t) ** 0.85 + 0.0026 * math.sin(math.pi * t) * (1 - t) + 0.0002
    T = lambda t: 0.0052 * (1 - t) ** 0.5 + 0.0005
    ts = [0, .06, .14, .24, .35, .46, .57, .67, .76, .84, .91, .96, .99, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=NAVY, inlay=VIOL)
    for i in range(7):                                   # chain of bioluminescent dots on the ridge
        tt = 0.14 + 0.11 * i; r = 0.0018 * (1 - 0.5 * tt)
        k.gem(0.0, y0 + (y1 - y0) * tt, r, T(tt) + 0.0002, h=0.0010, n=6, bezel=None)
    # ---- guard core
    k.tube(-0.002, 0.008, 0.0112, 0.0102, VIOL, n=14, ch=0.0008)
    BY = DNP["BY"]
    k.begin("Bell", anim="Pulse", amp=0.06, freq=0.8, pivot=(0.0, 0.006, 0.0),
            note="jellyfish bell 'swims': pulse scale 1 -> 1.07 (squeeze), 0.8 Hz, glow dots brighten on the squeeze")
    prof = [(0.004, 0.0110), (0.009, 0.0190), (0.016, 0.0262), (0.024, 0.0310), (0.032, 0.0334), (0.038, 0.0340), (0.0405, 0.0336), (0.0425, 0.0300), (0.0430, 0.0110)]
    k.lathe(prof, [PINK, PINK, PINK, PINK, PINK, INK, WHITE, PINK], n=24, rzk=0.62)
    for (x_, y_, r) in ((-0.0200, 0.022, 0.0026), (-0.0100, 0.016, 0.0021), (0.0, 0.014, 0.0020), (0.0100, 0.016, 0.0021), (0.0200, 0.022, 0.0026),
                        (-0.0150, 0.030, 0.0020), (0.0150, 0.030, 0.0020), (-0.0240, 0.031, 0.0018), (0.0240, 0.031, 0.0018)):
        x_ *= 1.15; y_ *= 1.08; zz = 0.62 * math.sqrt(max(0.0, (0.0330 if y_ > 0.02 else 0.0270) ** 2 - x_ * x_)) + 0.0002
        k.gem(x_, y_, r * 1.15, zz, h=0.0010, n=6, bezel=None)
    k.end()
    # neon tentacles streaming forward along the blade (up and down + over the faces)
    k.begin("Tentacles", anim="Sway", axis="Y", amp=7, freq=0.6, pivot=(0.0, 0.036, 0.0),
            note="neon tentacles drift: sway about local Y (knife axis) +-7 deg, 0.6 Hz, plus a travelling wave in VFX")
    for i, (x0_, amp_, L_, ph) in enumerate(((-0.030, 0.0045, 0.072, 0.0), (-0.019, 0.0035, 0.098, 1.3), (0.019, 0.0035, 0.092, 2.1), (0.030, 0.0045, 0.066, 0.7))):
        pts = []
        for j in range(14):
            f = j / 13; yy = 0.041 + L_ * f; xx = x0_ * (1 - 0.35 * f) + amp_ * math.sin(2 * math.pi * (1.6 * f) + ph)
            pts.append((xx, yy, 0.0))
        rr = [0.0030 * (1 - 0.7 * j / 13) + 0.0005 for j in range(14)]
        tubeXY(k, pts, rr, BLUE, n=6, rzk=0.9, hull=False, glow=True)
    pts = [(0.0050 * math.sin(2 * math.pi * 1.4 * f + 0.5), 0.042 + 0.110 * f) for f in [j / 15 for j in range(16)]]
    glow_line(k, pts, [0.0018 * (1 - 0.6 * j / 15) for j in range(16)], 0.0056)
    k.end()
    # ---- grip: dark navy, neon rings
    k.tube(-0.0880, -0.0010, 0.0092, 0.0084, GUN, n=12, ink=False)
    k.wraps2(-0.0860, 5, 0.0148, 0.0022, 0.0102, 0.0094, WRAP, ring_at=2, ring_mat=VIOL, tilts=(0.0,))
    k.tube(-0.0920, -0.0870, 0.0106, 0.0098, VIOL, n=12, ch=0.0007)
    # ---- pommel: baby jellyfish bell (dome toward the back) with 3 little tentacles
    k.lathe([(-0.0920, 0.0080), (-0.0980, 0.0120), (-0.1060, 0.0130), (-0.1120, 0.0110), (-0.1160, 0.0060), (-0.1175, 0.0001)], [PINK, PINK, PINK, PINK, PINK], n=16, rzk=0.80)
    k.begin("Baby", anim="Pulse", amp=0.08, freq=1.1, pivot=(0.0, -0.1050, 0.0), note="baby jelly dots pulse 1 -> 1.08, 1.1 Hz")
    for (x_, y_) in ((-0.0060, -0.1020), (0.0060, -0.1020), (0.0, -0.1100), (-0.0050, -0.1120), (0.0050, -0.1120)):
        k.gem(x_, y_, 0.0016, 0.0080 * 0.92, h=0.0008, n=6, bezel=None)
    k.end()
    fx = ffx(TIP, BY - 0.010, extra={"Bell": (0.0, 0.022, 0.016), "Tentacles": (0.0, 0.080, 0.006), "Dots": (0.0, 0.120, 0.005), "Baby": (0.0, -0.105)})
    body = finishD(k, fx, TIP)
    ramp_tweak("f4_jelly", "NAVY", y0, TIP[1], [(0.0, "#C8D8FF"), (1.0, "#FFFFFF")], gy=GYD)
    ramp_tweak("f4_jelly", "STEEL", y0, TIP[1], [(0.0, "#FFFFFF"), (0.5, "#E0D0FF"), (1.0, "#F0B0FF")], gy=GYD)
    ramp_tweak("f4_jelly", "PINK", 0.004, 0.040, [(0.0, "#C080FF"), (1.0, "#FFFFFF")], gy=GYD)
    return body
BUILDERS["Dragon_NeonJellyfish"] = build_jelly; NAMES["Dragon_NeonJellyfish"] = "7_neonjellyfish"
