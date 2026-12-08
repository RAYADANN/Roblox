# 5 skins for K Tanto v5, batch v2. Units m, +Y = towards tip, X = width (+X = edge = bottom in side view, -X = spine = top),
# Z = thickness (x FAT in finishT). Anchors as Knife_K v5: blade y 0.036..0.206, Grip (0,-0.052), Tip (-0.010,0.206), Trail y -0.125.
# Themes (21.11, Daniil: kids & teens must WANT it): Xmas, Snowflake, Angel&Demon, Neon (cyber), Royal; big glowing centre, transformed blade, contrast, moving centre.
# exec() after tk2_lib.py
import bpy, math
from mathutils import Vector, Matrix

GC = 0.0200          # guard centre y
TSB = [0, .06, .12, .18, .24, .30, .36, .42, .48, .54, .60, .66, .72, .78, .835, .845, .88, .92, .96, .985, 1]

def habaki(k, mat=BRASS, y0=0.0330, y1=0.0440, w0=0.0128, w1=0.0140, h=0.0056):
    k.slab(ccw([(-w0, y0), (w1, y0), (w1 - 0.0003, y1), (-w0 + 0.0003, y1)]), h, 0.0008, mat)

def grip_core(k, core, y0=-0.1080, y1=-0.0030, rx=0.0094, rz=0.0070, n=10):
    k.tube(y0, y1, rx, rz, core, n=n, ch=0.0007)

def arcpoly(cx, cy, ri, ro, a0, a1, n=8):
    inner = [(cx + ri * math.cos(a0 + (a1 - a0) * i / n), cy + ri * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]
    outer = [(cx + ro * math.cos(a1 + (a0 - a1) * i / n), cy + ro * math.sin(a1 + (a0 - a1) * i / n)) for i in range(n + 1)]
    return ccw(inner + outer)

def gplate(k, poly, z0, h=0.0004, gem=False):
    """flat neon decal on both faces."""
    obs = k.plate(poly, z0, h, 0.0, BLUE, ink=False, glow=True)
    if gem: to_gem(k, obs)
    return obs

def gslab(k, poly, h, gem=False, zc=0.0):
    ob = k.slab(poly, h, 0.0, BLUE, zc=zc, hull=False, glow=True, ink=False)
    if gem: to_gem(k, ob)
    return ob

# ===================== 1. XMAS (New Year / Christmas, season now) — candy-cane blade (white with bold red diagonal stripes),
# fir wreath guard with glowing garland bulbs and a red bow around a BIG glowing gold star, candy-cane grip, gift-box pommel;
# ANIM: the star spins =====================
ue_xm, us_xm = kiss(lambda t: 0.0136, lambda t: -0.0122)
def build_xmas():
    k = KitTK2("Tanto_Xmas", "xmas")
    b = kblade(k, ue=ue_xm, us=us_xm, face=WHITE, spine=RED, edge=STEEL, sedge=RED, ts=TSB)
    p, zf = b.path, b.zf
    tanto_kissaki(k, b, mat=WHITE, line=BRASS)
    # candy-cane stripes: slanted red bands with a thin green pinstripe
    for i in range(9):
        t0 = 0.030 + i * 0.096; w = 0.048; sl = 0.060
        if t0 + w + sl > 0.83: break
        z = zf(t0) + 0.0001
        k.plate(ccw([(b.lo(t0 + sl), Yk(t0 + sl)), (b.lo(t0 + sl + w), Yk(t0 + sl + w)), (b.hi(t0 + w), Yk(t0 + w)), (b.hi(t0), Yk(t0))]), z, 0.0004, 0.0003, RED)
        tg = t0 + w + 0.010
        k.plate(band([(b.hi(tg), Yk(tg)), (b.lo(tg + sl), Yk(tg + sl))], 0.0018), zf(tg) + 0.0001, 0.0003, 0.0, WRAP, ink=False)
    k.stadstrip(p, 0.04, 0.81, lambda t: b.hi(t) - 0.0010, 0.0005, lambda t: zf(t) + 0.0004, h=0.0005, glow=True, ink=False, n=7, cap=0.05)
    habaki(k, BRASS)
    # fir wreath (bumpy outer rim) + garland bulbs (glowing gold / red) + red bow
    k.ringz(0.0, GC, lambda a: 0.0315 + 0.0024 * abs(math.sin(8 * a)), 0.0195, 0.0052, mat=NAVY, inner=NAVY, n=48)
    for i in range(16):
        a = 2 * math.pi * (i + 0.5) / 16; r = 0.0262
        k.plate(leaf_poly((r * math.cos(a) * 0.86, GC + r * math.sin(a) * 0.86), (r * math.cos(a + 0.28) * 1.12, GC + r * math.sin(a + 0.28) * 1.12), 0.0036, n=4)[0],
                0.0052, 0.0003, 0.0, WRAP, ink=False)
    for i in range(10):
        a = 2 * math.pi * i / 10 + 0.15; x, y = 0.0258 * math.cos(a), GC + 0.0258 * math.sin(a)
        if x > 0.016 and abs(y - GC) < 0.012: continue           # leave room for the bow
        ob = k.disc(x, y, 0.0034, 0.0052, 0.0016, 0.0, BLUE, n=10, ink=False, glow=True)
        if i % 2: to_gem(k, ob)
    bx, by = 0.0300, GC
    for s in (1, -1):
        k.slab(ell(bx + 0.0010, by + s * 0.0075, 0.0055, 0.0085, s * 0.5, 12), 0.0062, 0.0007, RED)
        k.bandslab([(bx + 0.0030, by + s * 0.0015), (bx + 0.0130, by + s * 0.0060)], [0.0042, 0.0030], 0.0056, 0.0006, RED)
    k.slab(circle(bx, by, 0.0040, 10), 0.0068, 0.0007, RED)
    k.disc(bx, by, 0.0018, 0.0068, 0.0004, 0.0, BRASS, n=8, ink=False)
    gslab(k, circle(0.0, GC, 0.0198, 28), 0.0016)                  # warm light inside the wreath
    # ---- ANIM: big gold star (gold frame + glowing star) spins in the wreath
    k.begin("Star", anim="Spin", axis="Z", speed=60, pivot=(0.0, GC, 0.0),
            note="gold star spins 60 deg/s about local Z inside the wreath; optional: x5 spin + scale pop 1.2 on kill")
    k.slab(star_poly(0.0, GC, [0.0262] * 5, 0.0112, a0=math.pi), 0.0044, 0.0008, BRASS)
    gslab(k, star_poly(0.0, GC, [0.0205] * 5, 0.0086, a0=math.pi), 0.0062)
    to_gem(k, k.slab(circle(0.0, GC, 0.0040, 10), 0.0072, 0.0, BLUE, hull=False, glow=True, ink=False))
    k.end()
    # candy-cane grip: white core, red + green spirals, gold collars, gold glow ring
    grip_core(k, WHITE)
    k.helix(-0.1030, -0.0100, 4.0, 0.0094, 0.0070, 0.0026, a0=0.0, mats=[RED] * 4, n=4, spt=7)
    k.helix(-0.1030, -0.0100, 4.0, 0.0094, 0.0070, 0.0012, a0=2.2, mats=[WRAP] * 4, n=4, spt=7)
    for (y0_, y1_) in ((-0.1110, -0.1040), (-0.0090, -0.0010)):
        k.tube(y0_, y1_, 0.0106, 0.0080, BRASS, n=10, ch=0.0007)
    # candy-cane hook pommel (red / white segments) with a small gold bell
    HC = (0.0150, -0.1140); HR = 0.0150
    hk = [(0.0, -0.1080)] + [(HC[0] + HR * math.cos(a_), HC[1] + HR * math.sin(a_)) for a_ in [math.pi + 0.34 * i for i in range(0, 10)]]
    for i in range(len(hk) - 1):
        k.bandslab([hk[i], hk[i + 1]], 0.0128, 0.0066, 0.0007, RED if i % 2 == 0 else WHITE)
    sphere(k, hk[-1][1] + 0.0010, 0.0046, n=10, rings=5, cx=hk[-1][0] + 0.0010, mat=BRASS, rzk=1.0)
    return finishTK(k, kfx(b, ea=0.06, eb=0.80, ec=lambda t: b.hi(t) - 0.0010,
                          extra={"Star": (0.0, GC, 0.0060), "Wreath": (0.0, GC + 0.0300, 0.0), "Bow": (bx, by, 0.0068), "Hook": (HC[0], HC[1] - HR, 0.0)}))

# ===================== 2. SNOWFLAKE (winter crystal) — ice-crystal blade with three glowing hexagonal windows holding snowflakes,
# frosty facet lines; GIANT glowing six-arm snowflake guard around a violet ice gem; ANIM: the snowflake turns =====================
ue_sn, us_sn = kiss(lambda t: 0.0138, lambda t: -0.0122)
def flake(k, cx, cy, R, z, glow=False, rot=math.pi / 2, w=0.0018, br=((0.45, 0.42), (0.72, 0.30))):
    """flat snowflake decal (6 arms with 2 branch pairs)."""
    for i in range(6):
        a = rot + i * math.pi / 3; ca, sa = math.cos(a), math.sin(a)
        arm = [(cx, cy), (cx + R * ca, cy + R * sa)]
        if glow: gplate(k, band(arm, w), z, 0.0003)
        else: k.plate(band(arm, w), z, 0.0003, 0.0, WHITE, ink=False)
        for f, L in br:
            px, py = cx + R * f * ca, cy + R * f * sa
            for d in (0.75, -0.75):
                q = [(px, py), (px + R * L * math.cos(a + d), py + R * L * math.sin(a + d))]
                if glow: gplate(k, band(q, w * 0.8), z, 0.0003)
                else: k.plate(band(q, w * 0.8), z, 0.0003, 0.0, WHITE, ink=False)
def build_snow():
    k = KitTK2("Tanto_Snowflake", "snow")
    b = kblade(k, ue=ue_sn, us=us_sn, face=BLUE, spine=WHITE, edge=STEEL, sedge=NAVY, ts=TSB)
    p, zf = b.path, b.zf
    tanto_kissaki(k, b, mat=WHITE, line=RED)
    # frosty facet lines (crystal look)
    for (t0, t1, f0, f1) in ((0.04, 0.20, 0.15, 0.85), (0.30, 0.44, 0.85, 0.15), (0.56, 0.70, 0.15, 0.85), (0.74, 0.82, 0.85, 0.30)):
        k.plate(band([(b.lo(t0) + (b.hi(t0) - b.lo(t0)) * f0, Yk(t0)), (b.lo(t1) + (b.hi(t1) - b.lo(t1)) * f1, Yk(t1))], 0.0010),
                zf(t1) + 0.0001, 0.0003, 0.0, WHITE, ink=False)
    # three hexagonal glowing windows with snowflakes
    for t, R in ((0.24, 0.0086), (0.50, 0.0082), (0.72, 0.0068)):
        cx = 0.5 * (b.lo(t) + b.hi(t)); cy = Yk(t); z = zf(t) + 0.0001
        k.plate(circle(cx, cy, R + 0.0014, 6, a0=0.0), z, 0.0004, 0.0003, NAVY)
        gplate(k, circle(cx, cy, R, 6, a0=0.0), z + 0.0004, 0.0003)
        flake(k, cx, cy, R * 0.82, z + 0.0007, w=0.0013, br=((0.55, 0.40),))
    k.stadstrip(p, 0.04, 0.81, lambda t: b.hi(t) - 0.0010, 0.0005, lambda t: zf(t) + 0.0004, h=0.0005, glow=True, ink=False, n=7, cap=0.05)
    habaki(k, BRASS)
    # glowing ice disc + violet hex gem (static core)
    gslab(k, circle(0.0, GC, 0.0130, 6, a0=math.pi / 6), 0.0030)
    gemshape(k, circle(0.0, GC, 0.0085, 6, a0=0.0), 0.0030, 0.0030, 0.0040)
    k.ring(0.0, GC, 0.0150, 0.0128, 0.0042, 0.0006, BRASS, n=6)
    # ---- ANIM: giant six-arm snowflake (white/silver crystal arms with glowing cores) turns
    k.begin("Flake", anim="Spin", axis="Z", speed=40, pivot=(0.0, GC, 0.0),
            note="giant snowflake turns 40 deg/s about local Z around the violet ice gem; optional: x5 on kill")
    for i in range(6):
        a = math.pi / 2 + i * math.pi / 3; ca, sa = math.cos(a), math.sin(a)
        P = lambda r, d=0.0: (r * math.cos(a + d), GC + r * math.sin(a + d))
        k.bandslab([P(0.0140), P(0.0420)], [0.0078, 0.0044], 0.0036, 0.0007, WHITE)
        k.slab(ccw([P(0.0400, 0.10), P(0.0490), P(0.0400, -0.10), P(0.0365)]), 0.0038, 0.0007, STEEL)
        for d in (0.80, -0.80):
            px, py = P(0.0270); q = (px + 0.0150 * math.cos(a + d), py + 0.0150 * math.sin(a + d))
            k.bandslab([(px, py), q], [0.0050, 0.0030], 0.0032, 0.0006, WHITE)
        gplate(k, band([P(0.0150), P(0.0400)], 0.0022), 0.0036, 0.0003)
    k.end()
    # grip: ice-blue wrap with white cord, silver collars, cyan glow ring
    grip_core(k, WRAP)
    k.helix(-0.1020, -0.0110, 4.5, 0.0093, 0.0069, 0.0017, a0=0.0, mats=[WHITE] * 4, n=4, spt=6)
    for (y0_, y1_) in ((-0.1110, -0.1030), (-0.0090, -0.0010)):
        k.tube(y0_, y1_, 0.0106, 0.0079, BRASS, n=10, ch=0.0007)
    k.tube(-0.0570, -0.0545, 0.0102, 0.0077, n=10, ink=False, glow=True, hull=False)
    # pommel: small snowflake crystal
    PY = -0.1210
    k.slab(circle(0.0, PY, 0.0090, 6, a0=math.pi / 6), 0.0050, 0.0007, WHITE)
    flake(k, 0.0, PY, 0.0080, 0.0050, glow=True, w=0.0012)
    return finishTK(k, kfx(b, ea=0.06, eb=0.80, ec=lambda t: b.hi(t) - 0.0010,
                          extra={"Flake": (0.0, GC, 0.0036), "Gem": (0.0, GC, 0.0060), "WinA": (0.0, Yk(0.24), 0.004), "WinB": (0.0, Yk(0.50), 0.004),
                                 "WinC": (0.0, Yk(0.72), 0.003), "Pommel": (0.0, PY, 0.0)}))

# ===================== 3. ANGEL & DEMON — EXPERIMENT: the blade is split along an S-wave into a white angel half (spine) and a black
# demon half (edge) with a gold light seam; medallion half white / half black in a glowing halo ring, angel wing up, bat wing down; ANIM: wings flap
ue_tai, us_tai = kiss(lambda t: 0.0138, lambda t: -0.0126)
def tai_split(t):
    mid = 0.5 * (ue_tai(t) + us_tai(t)); w = ue_tai(t) - us_tai(t)
    return mid - 0.10 * w + 0.20 * w * math.sin(2 * math.pi * (0.95 * t + 0.05)) * (1 - sm((t - 0.7) / 0.3)) + 0.10 * w * sm((t - 0.7) / 0.3)
def yin_poly(cx, cy, R, rot, n=14):
    """white half of a taiji (CCW), rotated by rot."""
    pts = []
    for i in range(n + 1):                       # big circle, left half: 90 -> 270 deg
        a = math.pi / 2 + math.pi * i / n; pts.append((R * math.cos(a), R * math.sin(a)))
    for i in range(1, n // 2 + 1):                # small lower circle, left side: -90 -> -270 (clockwise)
        a = -math.pi / 2 - math.pi * i / (n // 2); pts.append((0.5 * R * math.cos(a), -0.5 * R + 0.5 * R * math.sin(a)))
    for i in range(1, n // 2):                    # small upper circle, right side: -90 -> 90
        a = -math.pi / 2 + math.pi * i / (n // 2); pts.append((0.5 * R * math.cos(a), 0.5 * R + 0.5 * R * math.sin(a)))
    c, s = math.cos(rot), math.sin(rot)
    return ccw([(cx + x * c - y * s, cy + x * s + y * c) for (x, y) in pts])
def build_angel():
    k = KitTK2("Tanto_AngelDemon", "angel")
    ts = [0, .06, .14, .22, .30, .38, .46, .54, .62, .70, .78, .84, .90, .95, 1.0]
    G = lambda t: 0.0008 * (1 - sm((t - 0.86) / 0.14))
    up = lambda t: max(us_tai(t) + 0.0004 * (1 - t), tai_split(t) - G(t))
    lo = lambda t: min(ue_tai(t) - 0.0004 * (1 - t), tai_split(t) + G(t))
    tb = [t for t in ts if t < 1.0]
    white = ccw([(us_tai(t), Yk(t)) for t in tb] + [(TIPK, Yk(1.0))] + [(up(t), Yk(t)) for t in reversed(tb)])
    black = ccw([(lo(t), Yk(t)) for t in tb] + [(TIPK, Yk(1.0))] + [(ue_tai(t), Yk(t)) for t in reversed(tb)])
    H = 0.0032
    puff(k, white, H, WHITE, d=(0.0016, 0.0005))
    puff(k, black, H, GUN, d=(0.0016, 0.0005))
    # gold light seam in the S-split; angel half: gold spine line; demon half: crimson glowing edge line (gem)
    gslab(k, band([(tai_split(t), Yk(t)) for t in dense(0.0, 0.975, 26)], 0.0018), 0.0024)
    k.plate(band([(us_tai(t) + 0.0011, Yk(t)) for t in dense(0.02, 0.83, 12)], 0.0012), H, 0.0003, 0.0, BRASS, ink=False)
    k.plate(band([(ue_tai(t) - 0.0016, Yk(t)) for t in dense(0.03, 0.82, 12)], 0.0022), H, 0.0003, 0.0, RED, ink=False)
    gplate(k, band([(ue_tai(t) - 0.0016, Yk(t)) for t in dense(0.05, 0.80, 12)], 0.0008), H + 0.0003, 0.0003, gem=True)
    habaki(k, BRASS, w0=0.0132, w1=0.0146)
    # ---- ANIM 1: angel wing (white feathers, gold quills) up / spine side
    k.begin("AngelWing", anim="Sway", axis="Z", amp=8, freq=0.8, pivot=(-0.0080, GC, 0.0),
            note="angel wing flaps: sine +-8 deg about local Z at the medallion, 0.8 Hz; DemonWing runs in opposite phase")
    for i, (L, ang, W) in enumerate(((0.064, 2.00, 0.0160), (0.056, 2.30, 0.0150), (0.047, 2.60, 0.0140), (0.037, 2.90, 0.0125), (0.027, 3.20, 0.0110))):
        base = (-0.0080, GC - 0.0020); tip = (base[0] + L * math.cos(ang) * 1.0, base[1] - L * math.sin(ang - math.pi / 2) * 0.9)
        tip = (base[0] - L * math.sin(ang - 1.2), base[1] - L * math.cos(ang - 1.2))
        k.slab(leaf_poly(base, tip, W, bend=0.10, n=6)[0], 0.0034 - 0.0003 * i, 0.0006, WHITE)
        if i < 3: k.ribbon(leaf_poly(base, tip, W, bend=0.10, n=6)[1][1:-1], 0.0012, 0.0034 - 0.0003 * i, 0.0002, BRASS)
    k.end()
    # ---- ANIM 2: demon bat wing (black membrane, crimson inner skin, bone fingers) down / edge side
    k.begin("DemonWing", anim="Sway", axis="Z", amp=8, freq=0.8, pivot=(0.0080, GC, 0.0),
            note="demon wing flaps: sine +-8 deg about local Z, 0.8 Hz, opposite phase to AngelWing")
    O = (0.0080, GC - 0.0020)
    F = [(0.0640, GC - 0.0200), (0.0580, GC - 0.0430), (0.0420, GC - 0.0580)]
    mem = ccw([O, F[0], (0.0500, GC - 0.0290), F[1], (0.0390, GC - 0.0440), F[2], (0.0190, GC - 0.0420)])
    k.slab(mem, 0.0026, 0.0006, GUN)
    k.plate(inset(mem, 0.0055), 0.0026, 0.0003, 0.0, RED, ink=False)
    for f in F: k.bandslab([O, f], [0.0046, 0.0020], 0.0032, 0.0005, WRAP)
    k.end()
    # medallion: half white / half black disc, glowing gold halo ring, gold star (angel) + crimson eye and horns (demon)
    ringglow(k, 0.0, GC, 0.0232, 0.0186, 0.0042, n=36)
    k.ring(0.0, GC, 0.0188, 0.0160, 0.0058, 0.0007, BRASS, n=36)
    puff(k, ccw(arcpts(0.0, GC, 0.0160, math.pi / 2, 3 * math.pi / 2, 12)), 0.0066, WHITE)
    puff(k, ccw(arcpts(0.0, GC, 0.0160, -math.pi / 2, math.pi / 2, 12)), 0.0066, GUN)
    gplate(k, star_poly(-0.0072, GC, [0.0070] * 4, 0.0022, a0=0.0), 0.0066, 0.0004)
    k.gem(0.0072, GC, 0.0040, 0.0066, h=0.0020, n=8, a0=math.pi / 8, bezel=RED, bezel_w=0.0010)
    for s in (1, -1):
        k.slab(leaf_poly((0.0150, GC + s * 0.0080), (0.0300, GC + s * 0.0200), 0.0068, bend=s * 0.25, n=6)[0], 0.0034, 0.0006, RED)
    # grip: white / black wraps, gold collars
    grip_core(k, GUN)
    segs = [(-0.1030 + i * 0.0160, -0.1030 + i * 0.0160 + 0.0140) for i in range(6)]
    for i, (y0_, y1_) in enumerate(segs):
        k.tube(y0_, y1_, 0.0100, 0.0076, WHITE if i % 2 == 0 else WRAP, n=10, ch=0.0008)
    for (y0_, y1_) in ((-0.1110, -0.1040), (-0.0080, -0.0010)):
        k.tube(y0_, y1_, 0.0106, 0.0080, BRASS, n=10, ch=0.0007)
    # pommel: half white / half black orb in a gold ring with a small halo
    PY = -0.1200
    k.ring(0.0, PY, 0.0098, 0.0080, 0.0038, 0.0006, BRASS, n=20)
    puff(k, ccw(arcpts(0.0, PY, 0.0080, math.pi / 2, 3 * math.pi / 2, 8)), 0.0048, WHITE)
    puff(k, ccw(arcpts(0.0, PY, 0.0080, -math.pi / 2, math.pi / 2, 8)), 0.0048, GUN)
    ringglow(k, 0.0, PY - 0.0118, 0.0052, 0.0036, 0.0020, n=16)
    fx = {"Aura": (0, -0.040), "EdgeA": (ue_tai(0.05), Yk(0.05)), "EdgeB": (ue_tai(TKK), Yk(TKK)), "EdgeC": (TIPK, Yk(1)),
          "EnergyA": (tai_split(0.08), Yk(0.08), H + 0.001), "EnergyB": (tai_split(0.80), Yk(0.80), H + 0.001), "Spark": (TIPK, Yk(1)),
          "Medallion": (0.0, GC, 0.0066), "Halo": (-0.0200, GC, 0.0), "AngelWing": (-0.0560, GC - 0.0300, 0.0), "DemonWing": (0.0560, GC - 0.0300, 0.0),
          "DemonEye": (0.0072, GC, 0.0086), "Seam": (tai_split(0.45), Yk(0.45), H), "Pommel": (0.0, PY, 0.0)}
    return finishTK(k, fx)

# ===================== 4. NEON (cyber ninja) — EXPERIMENT: hard-light energy blade: black-chrome spine rail and chrome kissaki hold a hot-pink
# plasma blade with a white-hot core; reactor guard with a spinning turbine, swept emitter fins, cyan accents; ANIM: rotor spins
ue_pho, us_pho = kiss(lambda t: 0.0136, lambda t: -0.0122)
def build_neon():
    k = KitTK2("Tanto_Neon", "neon")
    ue, us = ue_pho, us_pho
    RW = 0.0046
    tb = dense(0.0, 0.80, 9)
    rail = ccw([(us(t), Yk(t)) for t in tb] + [(us(t) + RW, Yk(t)) for t in reversed(tb)])
    k.slab(rail, 0.0034, 0.0008, GUN, side=STEEL)
    k.plate(band([(us(t) + 0.0022, Yk(t)) for t in dense(0.02, 0.78, 6)], 0.0010), 0.0034, 0.0003, 0.0, RED, ink=False)
    for t in (0.18, 0.40, 0.62):
        k.plate(ccw([(us(t) + 0.0008, Yk(t) - 0.0050), (us(t) + 0.0038, Yk(t) - 0.0050), (us(t) + 0.0038, Yk(t) + 0.0050), (us(t) + 0.0008, Yk(t) + 0.0050)]),
                0.0034, 0.0004, 0.0003, STEEL)
    # chrome kissaki block (the emitter tip) — tip point stays exact
    tk = [0.78, 0.80, 0.84, 0.88, 0.92, 0.96]
    kis = ccw([(ue(t), Yk(t)) for t in tk] + [(TIPK, Yk(1.0))] + [(us(t), Yk(t)) for t in reversed(tk)])
    puff(k, kis, 0.0030, STEEL, side=GUN, d=(0.0014, 0.0005))
    k.plate(band([(ue(0.80) - 0.0004, Yk(0.80)), (us(0.80) + 0.0004, Yk(0.80))], 0.0016), 0.0030, 0.0003, 0.0, RED, ink=False)
    k.plate(ccw([(ue(t) - 0.0016, Yk(t)) for t in (0.85, 0.90, 0.95)] + [(TIPK + 0.0006, Yk(0.985))] + [(us(t) + 0.0040, Yk(t)) for t in (0.95, 0.90, 0.85)]),
            0.0030, 0.0003, 0.0002, GUN)
    # plasma blade: crimson neon slab + white-hot core (gem), edge side is pure light
    tp = dense(0.0, 0.79, 12)
    bel = lambda t: 0.0032 * math.sin(math.pi * min(1.0, t / 0.79)) ** 0.8
    plasma = ccw([(us(t) + RW - 0.0004, Yk(t)) for t in tp] + [(ue(t) + 0.0004 + bel(t), Yk(t)) for t in reversed(tp)])
    gslab(k, plasma, 0.0020)
    tc = dense(0.04, 0.76, 10)
    gslab(k, band([(us(t) + RW + 0.0075 + 0.5 * bel(t), Yk(t)) for t in tc], 0.0016), 0.0026, gem=True)
    gslab(k, band([(us(t) + RW + 0.0020, Yk(t)) for t in tc], 0.0008), 0.0026, gem=True)
    # emitter block at the root (black with red vents)
    k.slab(ccw([(-0.0150, 0.0300), (0.0160, 0.0300), (0.0150, 0.0400), (-0.0140, 0.0400)]), 0.0060, 0.0008, GUN, side=STEEL)
    for x in (-0.0080, 0.0, 0.0080):
        gplate(k, ccw([(x - 0.0018, 0.0330), (x + 0.0018, 0.0330), (x + 0.0018, 0.0372), (x - 0.0018, 0.0372)]), 0.0060, 0.0003)
    # swept emitter fins (crossguard)
    for s in (1, -1):
        fin = ccw([(s * 0.0180, GC - 0.0140), (s * 0.0360, GC - 0.0080), (s * 0.0580, GC + 0.0260), (s * 0.0330, GC + 0.0120), (s * 0.0190, GC + 0.0110)])
        k.slab(fin, 0.0032, 0.0008, GUN, side=STEEL)
        k.plate(band([(s * 0.0230, GC - 0.0050), (s * 0.0350, GC + 0.0010), (s * 0.0520, GC + 0.0210)], 0.0020), 0.0032, 0.0003, 0.0, RED, ink=False)
        gplate(k, band([(s * 0.0240, GC - 0.0030), (s * 0.0350, GC + 0.0030), (s * 0.0500, GC + 0.0200)], 0.0010), 0.0035, 0.0003)
    # reactor: octagonal housing, glowing crimson disc, white core
    k.ring(0.0, GC, 0.0245, 0.0160, 0.0058, 0.0008, GUN, inner=STEEL, n=8)
    k.ring(0.0, GC, 0.0215, 0.0185, 0.0062, 0.0, STEEL, n=8, ink=False, hull=False)
    gslab(k, circle(0.0, GC, 0.0162, 24), 0.0022)
    sphere(k, GC, 0.0070, n=12, rings=6, gem=True, rzk=0.9)
    # ---- ANIM: turbine rotor (3 curved black vanes + chrome hub ring) spins over the glowing disc
    k.begin("Rotor", anim="Spin", axis="Z", speed=240, pivot=(0.0, GC, 0.0),
            note="reactor turbine spins 240 deg/s about local Z; optional: spin-up x3 while charging / on throw")
    for i in range(3):
        a = i * 2 * math.pi / 3
        base = (0.0080 * math.cos(a), GC + 0.0080 * math.sin(a)); tipp = (0.0155 * math.cos(a + 0.9), GC + 0.0155 * math.sin(a + 0.9))
        k.slab(leaf_poly(base, tipp, 0.0060, bend=0.25, n=6)[0], 0.0036, 0.0006, GUN, side=STEEL)
    k.ring(0.0, GC, 0.0090, 0.0074, 0.0040, 0.0005, STEEL, n=16)
    k.end()
    # grip: black core, chrome bands, red light slits on both faces
    grip_core(k, GUN)
    for y in (-0.1000, -0.0790, -0.0580, -0.0370, -0.0160):
        k.tube(y, y + 0.0050, 0.0102, 0.0078, STEEL, n=8, ch=0.0006)
    for (y0_, y1_) in ((-0.0950, -0.0800), (-0.0740, -0.0590), (-0.0530, -0.0380), (-0.0320, -0.0170)):
        gplate(k, ccw([(-0.0018, y0_), (0.0018, y0_), (0.0018, y1_), (-0.0018, y1_)]), 0.0070, 0.0004)
    k.tube(-0.0080, -0.0010, 0.0108, 0.0082, GUN, n=8, ch=0.0007)
    # pommel: chrome cap, red ring, white power cell
    k.lathe([(-0.1080, 0.0094), (-0.1092, 0.0108), (-0.1160, 0.0108), (-0.1190, 0.0090), (-0.1212, 0.0060)], [INK, STEEL, STEEL, GUN], n=8)
    to_gem(k, k.tube(-0.1135, -0.1115, 0.0110, 0.0084, n=8, ink=False, glow=True, hull=False))
    k.tube(-0.1240, -0.1200, 0.0045, 0.0040, GUN, n=8, ch=0.0005)
    gslab(k, circle(0.0, -0.1220, 0.0030, 8), 0.0046)
    fx = {"Aura": (0, -0.040), "EdgeA": (ue(0.05), Yk(0.05)), "EdgeB": (ue(TKK), Yk(TKK)), "EdgeC": (TIPK, Yk(1)),
          "EnergyA": (0.0, Yk(0.08), 0.003), "EnergyB": (0.0, Yk(0.70), 0.003), "Spark": (TIPK, Yk(1)),
          "Reactor": (0.0, GC, 0.006), "Plasma": (0.0, Yk(0.40), 0.0), "FinA": (0.0580, GC + 0.0260), "FinB": (-0.0580, GC + 0.0260), "Pommel": (0.0, -0.1220, 0.0)}
    return finishTK(k, fx)

# ===================== 5. ROYAL (king's treasure) — gold blade with a royal-purple velvet fuller set with a row of glowing diamonds,
# huge sapphire in a gold medallion under a jewelled crown, ring of diamonds orbiting the sapphire, purple velvet grip with gold
# spiral, gold orb pommel; ANIM: the diamond ring orbits =====================
ue_ry, us_ry = kiss(lambda t: 0.0132 + 0.0030 * sm((t - 0.35) / 0.45), lambda t: -0.0120 - 0.0008 * sm((t - 0.35) / 0.45))
def build_royal():
    k = KitTK2("Tanto_Royal", "royal")
    b = kblade(k, ue=ue_ry, us=us_ry, face=BRASS, spine=BRASS, edge=STEEL, sedge=GUN, ts=TSB)
    p, zf = b.path, b.zf
    tanto_kissaki(k, b, mat=STEEL, line=NAVY)
    c = lambda t: 0.5 * (b.lo(t) + b.hi(t)) - 0.0008
    k.stadstrip(p, 0.05, 0.80, c, 0.0042, zf, mat=NAVY, h=0.0003, n=8, cap=0.04)
    for t in (0.14, 0.32, 0.50, 0.68):
        x, y = c(t), Yk(t)
        k.plate(circle(x, y, 0.0040, 4, a0=math.pi / 4 * 0 + math.pi / 2), zf(t) + 0.0001, 0.0005, 0.0003, BRASS)
        gemshape(k, circle(x, y, 0.0029, 4, a0=math.pi / 2), zf(t) + 0.0006, 0.0012, 0.0012)
    for t in (0.23, 0.41, 0.59):
        k.disc(c(t), Yk(t), 0.0012, zf(t) + 0.0003, 0.0004, 0.0002, WHITE, n=8)
    k.stadstrip(p, 0.04, 0.81, lambda t: b.hi(t) - 0.0010, 0.0005, lambda t: zf(t) + 0.0004, h=0.0005, glow=True, ink=False, n=7, cap=0.05)
    habaki(k, BRASS)
    # crown on the spine side (up in side view): band + 5 points with glowing pearls + ruby / sapphire jewels
    CY = GC; X0 = -0.0170
    pts = [(X0, CY - 0.0200), (X0, CY + 0.0200)]
    crown = [(X0, CY + 0.0210)]
    for i, (dy, hgt) in enumerate(((0.0210, 0.024), (0.0105, 0.016), (0.0, 0.030), (-0.0105, 0.016), (-0.0210, 0.024))):
        crown += [(X0 - hgt, CY + dy), (X0 - hgt * 0.55, CY + dy - 0.0052)] if i < 4 else [(X0 - hgt, CY + dy)]
    crown += [(X0, CY - 0.0210)]
    k.slab(ccw(crown), 0.0044, 0.0008, BRASS)
    k.plate(ccw([(X0 + 0.0002, CY - 0.0200), (X0 + 0.0002, CY + 0.0200), (X0 - 0.0060, CY + 0.0200), (X0 - 0.0060, CY - 0.0200)]), 0.0044, 0.0004, 0.0003, NAVY)
    for dy in (-0.0120, 0.0120):
        k.gem(X0 - 0.0030, CY + dy, 0.0022, 0.0048, h=0.0012, n=6, bezel=BRASS, bezel_w=0.0006)
    k.disc(X0 - 0.0030, CY, 0.0024, 0.0048, 0.0010, 0.0003, RED, n=8)
    for (dy, hgt) in ((0.0210, 0.024), (0.0105, 0.016), (0.0, 0.030), (-0.0105, 0.016), (-0.0210, 0.024)):
        sphere(k, CY + dy, 0.0026, n=8, rings=4, cx=X0 - hgt - 0.0012, glow=True, rzk=1.4)
    # gold medallion + huge sapphire
    k.ring(0.0, GC, 0.0215, 0.0150, 0.0060, 0.0008, BRASS, n=32)
    k.ringz(0.0, GC, lambda a: 0.0235 + 0.0018 * abs(math.cos(4 * a)), 0.0212, 0.0040, mat=BRASS, n=48)
    gemshape(k, circle(0.0, GC, 0.0150, 12), 0.0020, 0.0055, 0.0055)
    # gold scroll below (edge side)
    for s in (1, -1):
        k.bandslab([(0.0200, GC + s * 0.0060), (0.0290, GC + s * 0.0140), (0.0260, GC + s * 0.0220), (0.0210, GC + s * 0.0190)], [0.0050, 0.0040, 0.0030, 0.0020], 0.0036, 0.0006, BRASS)
    # ---- ANIM: ring of 8 diamonds orbits the sapphire
    k.begin("Diamonds", anim="Spin", axis="Z", speed=50, pivot=(0.0, GC, 0.0),
            note="8 diamonds orbit the sapphire on the gold medallion, 50 deg/s about local Z; optional: x6 on kill")
    for i in range(8):
        a = i * math.pi / 4; x, y = 0.0182 * math.cos(a), GC + 0.0182 * math.sin(a)
        k.disc(x, y, 0.0028, 0.0060, 0.0006, 0.0003, BRASS, n=8)
        sphere(k, y, 0.0020, n=6, rings=3, cx=x, glow=True, rzk=4.2)
    k.end()
    # grip: purple velvet, gold spiral, gold collars, sapphire glow ring
    grip_core(k, WRAP)
    k.helix(-0.1020, -0.0110, 4.5, 0.0093, 0.0069, 0.0018, a0=0.0, mats=[BRASS] * 4, n=4, spt=6)
    for (y0_, y1_) in ((-0.1110, -0.1030), (-0.0090, -0.0010)):
        k.tube(y0_, y1_, 0.0108, 0.0081, BRASS, n=10, ch=0.0007)
    to_gem(k, k.tube(-0.0570, -0.0545, 0.0102, 0.0077, n=10, ink=False, glow=True, hull=False))
    # pommel: gold orb with a sapphire
    k.lathe([(-0.1105, 0.0090), (-0.1120, 0.0102), (-0.1140, 0.0110)], [INK, BRASS], n=10)
    sphere(k, -0.1215, 0.0098, n=12, rings=6, mat=BRASS, rzk=0.80)
    k.gem(0.0, -0.1215, 0.0040, 0.0074, h=0.0018, n=8, bezel=BRASS, bezel_w=0.0008)
    return finishTK(k, kfx(b, ea=0.06, eb=0.80, ec=lambda t: b.hi(t) - 0.0010,
                          extra={"Sapphire": (0.0, GC, 0.0075), "Crown": (X0 - 0.030, CY, 0.0), "Diamonds": (0.0182, GC, 0.006), "Pommel": (0.0, -0.1215, 0.0)}))

BUILDERS = {"Tanto_Xmas": build_xmas, "Tanto_Snowflake": build_snow, "Tanto_AngelDemon": build_angel, "Tanto_Neon": build_neon, "Tanto_Royal": build_royal}
NAMES = {"Tanto_Xmas": "1_xmas", "Tanto_Snowflake": "2_snowflake", "Tanto_AngelDemon": "3_angeldemon", "Tanto_Neon": "4_neon", "Tanto_Royal": "5_royal"}
