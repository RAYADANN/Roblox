# 5 kunai skins v2 on the Kunai A v3 base: the theme rebuilds the BLADE SHAPE too (Daniil 20.11).
# Units m, +Y = towards tip, +X = bottom in the side view, Z = thickness (x FAT in finishT). exec() after kn2_lib.py
import bpy, math
from mathutils import Vector, Matrix
def sm(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
def ell(cx, cy, rx, ry, ang=0.0, n=12):
    ca, sa = math.cos(ang), math.sin(ang); pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return ccw(pts)

# ===================== 1. PIXEL (8-bit): stepped pixel-staircase blade with 2-tone pixel shading, blocky crossguard,
# square handle blocks, pixel ring pommel; ANIM: pixel coin hanging under the ring, flipping (Spin Y) =====================
PSTEPS = [(0.036, 0.048, 0.012), (0.048, 0.060, 0.024), (0.060, 0.102, 0.030), (0.102, 0.120, 0.024),
          (0.120, 0.138, 0.018), (0.138, 0.156, 0.012), (0.156, 0.170, 0.006)]
PTIP = (0.0, 0.188)
def steps_poly(steps, tip_y, d=0.0, x0=None):
    R = []
    for (y0, y1, hw) in steps:
        if hw - d > 0.0008: R += [(hw - d, y0 + (d if y0 == steps[0][0] else 0.0)), (hw - d, y1)]
    if x0 is not None:
        return ccw([(x0, R[0][1])] + R + [(x0, R[-1][1])])
    L = [(-x, y) for (x, y) in R]
    return ccw(R + [(0.0, tip_y - 2.2 * d)] + L[::-1])
def build_pixel():
    k = KitK2("Kunai_Pixel", "pixel")
    k.slab(steps_poly(PSTEPS, PTIP[1]), 0.0036, 0.0009, STEEL)
    k.plate(steps_poly(PSTEPS, PTIP[1], d=0.0042), 0.0036, 0.0005, 0.0004, BLUE)
    k.plate(steps_poly(PSTEPS[:-1], PTIP[1], d=0.0046, x0=0.0018), 0.0041, 0.0004, 0.0003, NAVY)
    # highlight pixels (upper-left), centre pixel line: white / glowing squares
    for (x, y) in ((-0.0186, 0.066), (-0.0186, 0.078), (-0.0126, 0.090), (-0.0126, 0.102), (-0.0066, 0.114)):
        k.plate(rect(x - 0.0026, y - 0.0052, x + 0.0026, y + 0.0052), 0.0041, 0.0004, 0.0003, WHITE)
    for i, y in enumerate([0.050, 0.062, 0.074, 0.086, 0.098, 0.110, 0.122, 0.134, 0.146, 0.158]):
        k.plate(rect(-0.0020, y - 0.0048, 0.0020, y + 0.0048), 0.0043, 0.0004, 0.0, WHITE if i % 3 == 2 else NAVY, ink=False, glow=(i % 3 != 2))
    # blocky crossguard + red end blocks + square heart gem
    k.slab(rect(-0.036, 0.024, 0.036, 0.036), 0.0062, 0.0008, BRASS)
    for s in (1, -1):
        k.slab(rect(min(s * 0.030, s * 0.042), 0.020, max(s * 0.030, s * 0.042), 0.042), 0.0068, 0.0008, RED)
        k.slab(rect(min(s * 0.042, s * 0.048), 0.026, max(s * 0.042, s * 0.048), 0.036), 0.0060, 0.0008, BRASS)
        k.plate(rect(min(s * 0.033, s * 0.039), 0.034, max(s * 0.033, s * 0.039), 0.039), 0.0068, 0.0004, 0.0003, WHITE)
    k.gem(0, 0.030, 0.0060, 0.0062, h=0.0020, n=4, a0=math.pi / 4, bezel=GUN, bezel_w=0.0012)
    k.tube(0.010, 0.024, 0.0148, 0.0140, GUN, n=4, ch=0.0008)
    # square handle: core + alternating white / red blocks, glowing block in the middle
    k.tube(-0.090, 0.012, 0.0105, 0.0098, NAVY, n=4, ink=False)
    yb = -0.0860
    for i in range(7):
        if i == 3:
            k.tube(yb, yb + 0.0100, 0.0128, 0.0120, BRASS, n=4, ch=0.0007)
            k.tube(yb + 0.0030, yb + 0.0070, 0.0132, 0.0124, n=4, ink=False, glow=True, hull=False)
            yb += 0.0125; continue
        k.tube(yb, yb + 0.0105, 0.0126, 0.0118, WHITE if i % 2 == 0 else RED, n=4, ch=0.0008)
        yb += 0.0128
    pommel_neck(k, GUN, BRASS, n=4)
    # pixel ring (two stepped halves) + glowing pixels
    for poly in pixcircle(0.0, RC, 0.0210, 0.0110, 0.0042): k.slab(poly, 0.0050, 0.0008, BRASS)
    for (x, y) in ((0.0147, RC), (-0.0147, RC), (0.0, RC + 0.0147), (0.0, RC - 0.0147)):
        k.plate(rect(x - 0.0020, y - 0.0020, x + 0.0020, y + 0.0020), 0.0050, 0.0004, 0.0, NAVY, ink=False, glow=True)
    k.slab(rect(-0.0022, -0.1500, 0.0022, -0.1430), 0.0024, 0.0005, GUN)
    CP = (0.0, -0.1610)
    k.begin("Coin", anim="Spin", axis="Y", speed=180, pivot=(CP[0], CP[1], 0.0),
            note="pixel coin flips around the knife axis (local Y) 180 deg/s, like a game pickup coin")
    pc = pixcircle(CP[0], CP[1], 0.0110, 0.0, 0.0037)
    for poly in pc: k.slab(poly, 0.0020, 0.0006, BRASS)
    k.plate(rect(-0.0060, CP[1] - 0.0018, 0.0060, CP[1] + 0.0018), 0.0020, 0.0004, 0.0003, WRAP)
    k.plate(rect(-0.0080, CP[1] + 0.0036, -0.0044, CP[1] + 0.0072), 0.0020, 0.0004, 0.0, WHITE, ink=False)
    k.end()
    fx = kfx2(PTIP, (0, 0.062, 0.0047), (0, 0.146, 0.0047), ew=0.030)
    return finishK2(k, fx, PTIP)

# ===================== 2. GEODE (amethyst): blade = long faceted hex crystal + fused twin crystal along the edge + side
# crystals at the root (asymmetric), cut-geode rock bolster with citrine, rock ring lined with crystal teeth;
# ANIM: two crystal shards floating beside the blade =====================
GTIP = (0.0, 0.186)
def crystal(k, base, ang, prof, mats, rzk=0.30, glow=False):
    s = snap(k)
    k.lathe(prof, mats, n=6, rzk=rzk, rot=0.0, glow=glow)
    xform_since(k, s, Matrix.Translation((base[0], base[1], 0.0)) @ Matrix.Rotation(ang, 4, 'Z'))
def build_geode():
    k = KitK2("Kunai_Geode", "geode")
    # main crystal: hex section lofted along the axis (3 tonal facets + ink facet seams), slight taper, long faceted point
    def hsec(r, h, top=BLUE, up=NAVY, lo=RED):
        T_ = [(r, 0.0, lo), (0.48 * r, h, INK), (0.44 * r, h, top), (-0.44 * r, h, INK), (-0.48 * r, h, up), (-r, 0.0, up)]
        B_ = [(-0.48 * r, -h, INK), (-0.44 * r, -h, top), (0.44 * r, -h, INK), (0.48 * r, -h, lo)]
        return T_ + B_
    gr = lambda t: 0.0090 + 0.0145 * sm(t / 0.16) - 0.0035 * sm((t - 0.16) / 0.50) if t <= 0.66 else (0.0200 * (1 - (t - 0.66) / 0.34) + 0.00015)
    gh = lambda t: 0.30 * 0.866 * gr(t) + 0.0004
    gpath = lambda t: (0.0, 0.030 + (GTIP[1] - 0.030) * t)
    k.blade(gpath, [0, .05, .1, .16, .3, .45, .6, .655, .665, .75, .84, .92, .97, 1], lambda t: hsec(gr(t), gh(t), top=BLUE, up=RED, lo=NAVY), cap0=RED)
    k.blade(gpath, [.655, .665], lambda t: hsec(gr(t) + 0.0006, gh(t) + 0.0004, INK, INK, INK), cap0=INK, hull=False)
    for t0, t1 in ((0.14, 0.26), (0.26, 0.38), (0.38, 0.50), (0.50, 0.60)):
        k.plate(rect(-0.0016, gpath(t0)[1], 0.0016, gpath(t1)[1]), min(gh(t0), gh(t1)) + 0.0002, 0.0003, 0.0, NAVY, ink=False, glow=True)
    for (t0, t1, x0, x1) in ((0.36, 0.42, -0.0110, 0.0110), (0.58, 0.62, -0.0100, 0.0100), (0.24, 0.27, 0.004, 0.0120)):
        k.plate(band([(x0, gpath(t0)[1]), (x1, gpath(t1)[1])], 0.0011), min(gh(t0), gh(t1)) + 0.0001, 0.0003, 0.0, INK, ink=False)
    # crystal cluster growing forward out of both edges (asymmetric, no teeth)
    crystal(k, (0.014, 0.052), math.radians(-24), [(0.0, 0.0040), (0.008, 0.0100), (0.034, 0.0110), (0.036, 0.0104), (0.062, 0.0)],
            [BLUE, BLUE, INK, WHITE], rzk=0.30)
    crystal(k, (0.016, 0.098), math.radians(-30), [(0.0, 0.0030), (0.006, 0.0070), (0.018, 0.0076), (0.034, 0.0)], [RED, RED, BLUE], rzk=0.30)
    crystal(k, (-0.013, 0.046), math.radians(30), [(0.0, 0.0034), (0.006, 0.0084), (0.024, 0.0092), (0.026, 0.0088), (0.046, 0.0)],
            [RED, RED, INK, BLUE], rzk=0.32)
    crystal(k, (-0.016, 0.034), math.radians(62), [(0.0, 0.0024), (0.005, 0.0060), (0.014, 0.0066), (0.028, 0.0)], [BLUE, BLUE, WHITE], rzk=0.34)
    # cut-geode rock bolster
    rock = ccw([(0.025, 0.031), (0.021, 0.021), (0.010, 0.016), (-0.006, 0.017), (-0.019, 0.020), (-0.026, 0.028), (-0.023, 0.037),
                (-0.012, 0.042), (0.004, 0.041), (0.016, 0.040), (0.023, 0.036)])
    k.slab(rock, 0.0070, 0.0009, GUN)
    k.plate(inset(rock, 0.0036), 0.0070, 0.0005, 0.0004, RED)
    k.gem(0.0, 0.0290, 0.0052, 0.0075, h=0.0022, n=6, bezel=BRASS)
    for (x, y) in ((-0.016, 0.027), (0.015, 0.025), (-0.006, 0.037), (0.010, 0.035)):
        k.plate(star_poly(x, y, [0.0026] * 4, 0.0011, math.pi / 4), 0.0075, 0.0003, 0.0, BLUE, ink=False)
    base_collar(k, GUN, BRASS)
    base_handle(k, NAVY, WRAP, BRASS, tilts=(0.30, -0.30))
    pommel_neck(k, GUN, BRASS)
    # rock ring lined with amethyst teeth + crystal spike out of the bottom
    k.ringshape(0, RC, lambda a: 0.0212 + 0.0016 * math.sin(5 * a) + 0.0010 * math.sin(11 * a + 1.0), 0.0142, 0.0054, 0.0008, GUN, inner=GUN, n=40)
    k.ringshape(0, RC, lambda a: 0.0128 + 0.0026 * abs(((a * 12 / (2 * math.pi)) % 1.0) - 0.5) * 2, 0.0098, 0.0046, 0.0006, RED, inner=BLUE, n=48)
    k.ring(0, RC, 0.0104, 0.0094, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    crystal(k, (0.004, RC - 0.017), math.radians(160), [(0.0, 0.0030), (0.005, 0.0068), (0.016, 0.0074), (0.030, 0.0)], [RED, RED, BLUE], rzk=0.34)
    crystal(k, (-0.012, RC - 0.013), math.radians(215), [(0.0, 0.0024), (0.004, 0.0054), (0.010, 0.0058), (0.020, 0.0)], [BLUE, BLUE, WHITE], rzk=0.34)
    for nm, sx in (("ShardTop", -1), ("ShardBot", 1)):
        c = (sx * 0.040, 0.100 + (0.012 if sx > 0 else 0.0))
        k.begin(nm, anim="Float", axis="X", amp=0.0025, freq=0.6 if sx < 0 else 0.75, pivot=(c[0], c[1], 0.0),
                note="floating amethyst shard bobbing +-2.5 mm (local X) next to the blade; phases differ")
        s = snap(k)
        k.lathe([(-0.011, 0.0), (-0.002, 0.0058), (0.001, 0.0058), (0.012, 0.0)], [BLUE, INK, RED], n=4, rzk=0.9, rot=0.0)
        xform_since(k, s, Matrix.Translation((c[0], c[1], 0.0)) @ Matrix.Rotation(math.radians(-20 * sx), 4, 'Z'))
        k.end()
    fx = kfx2(GTIP, (0, 0.060, 0.0080), (0, 0.118, 0.0080), ew=0.030, ey=0.090)
    return finishK2(k, fx, GTIP)

# ===================== 3. RAPTOR (dino): blade = curved sickle claw (asymmetric, stepped keratin sheath, dark tip) held in
# the jaws of a raptor skull guard, scaly grip with dorsal spikes, amber ring gripped by three toe claws;
# ANIM: lower jaw snaps (Sway) =====================
RL, RY0 = 0.150, 0.040
RTIP = (-0.020, RY0 + RL)
def build_raptor():
    k = KitK2("Kunai_Raptor", "raptor")
    path = lambda t: (-0.020 * t ** 2.0, RY0 + RL * t)
    stp = lambda t: 1.0 - 0.09 * sm((t - 0.150) / 0.012) - 0.08 * sm((t - 0.320) / 0.012)
    wr = lambda t: (0.0205 * (1 - t) ** 0.85 + 0.0003) * stp(t)
    wl = lambda t: (0.0125 * (1 - t) ** 1.05 + 0.0002) * stp(t)
    T = lambda t: 0.0050 * (1 - t) ** 0.6 + 0.0004
    ts1 = [0, .05, .1, .148, .152, .164, .2, .26, .318, .322, .334, .4, .48, .56, .64, .70]
    ts2 = [.70, .76, .82, .88, .93, .97, 1.0]
    cblade(k, path, ts1, wl, wr, T, edge=STEEL, face=WHITE, inlay=RED)
    cblade(k, path, ts2, wl, wr, T, edge=WHITE, face=GUN, inlay=RED)
    k.gline(path, [0.20, .28, .36, .44, .52, .60, .66], lambda t: 0.0013, lambda t: T(t) + 0.0006 * (1 - t))
    # skull guard (upper head) — snout towards the tip, claw in its mouth
    U = ccw([(-0.004, 0.003), (-0.015, 0.000), (-0.025, 0.006), (-0.031, 0.017), (-0.030, 0.030), (-0.025, 0.042), (-0.019, 0.052),
             (-0.011, 0.059), (-0.005, 0.057), (-0.0035, 0.046), (-0.003, 0.030), (-0.003, 0.014)])
    k.slab(U, 0.0072, 0.0009, BLUE)
    k.plate(ccw([(-0.027, 0.012), (-0.030, 0.022), (-0.027, 0.028), (-0.022, 0.016)]), 0.0072, 0.0005, 0.0004, NAVY)
    for y in (0.032, 0.040):
        k.plate(band([(-0.029, y - 0.004), (-0.021, y + 0.002)], 0.0030), 0.0072, 0.0005, 0.0004, BRASS)
    k.plate(ell(-0.019, 0.022, 0.0058, 0.0050, 0.0, 10), 0.0072, 0.0005, 0.0004, GUN)
    k.gem(-0.019, 0.022, 0.0034, 0.0076, h=0.0016, n=8, bezel=None)
    k.plate(band([(-0.026, 0.016), (-0.021, 0.029)], 0.0022), 0.0076, 0.0004, 0.0003, GUN)   # brow
    k.plate(ell(-0.010, 0.053, 0.0018, 0.0012, 0.4, 8), 0.0072, 0.0004, 0.0, INK, ink=False)  # nostril
    for y in (0.024, 0.032, 0.040, 0.048):
        k.slab(ccw([(-0.0045, y - 0.0028), (-0.0045, y + 0.0028), (0.0030, y + 0.0004)]), 0.0050, 0.0005, WHITE)
    k.tube(-0.002, 0.012, 0.0150, 0.0142, NAVY, n=12, ch=0.0008)
    k.tube(0.002, 0.006, 0.0156, 0.0148, BRASS, n=12, ch=0.0005, hull=False)
    # scaly grip + dorsal spikes
    base_handle(k, NAVY, BLUE, BRASS, tilts=(0.28, 0.0, 0.28, 0.0, 0.28, 0.0), wr=(0.0130, 0.0120))
    for y in (-0.076, -0.060, -0.044, -0.026, -0.010):
        k.slab(ccw([(-0.0110, y - 0.0055), (-0.0110, y + 0.0055), (-0.0215, y + 0.0040), (-0.0190, y - 0.0010)]), 0.0030, 0.0006, BRASS)
    pommel_neck(k, GUN, BRASS)
    k.ring(0, RC, 0.0200, 0.0125, 0.0050, 0.0009, RED, inner=WRAP, n=20)
    k.ring(0, RC, 0.0170, 0.0150, 0.0055, 0.0004, BRASS, n=20, hull=False)
    k.ring(0, RC, 0.0129, 0.0113, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    k.plate(ell(-0.0158, RC + 0.0040, 0.0024, 0.0010, 0.5, 8), 0.0055, 0.0004, 0.0, INK, ink=False)   # fossil bug
    for (dx, dy) in ((-0.0012, 0.0026), (0.0010, 0.0022)):
        k.ribbon([(-0.0158, RC + 0.0040), (-0.0158 + dx * 2, RC + 0.0040 + dy)], 0.0005, 0.0055, 0.0003, INK)
    # three toe claws gripping the ring from below
    for ang, bend in ((205, 1), (270, 0), (335, -1)):
        a = math.radians(ang); d = Vector((math.cos(a), math.sin(a))); nn = Vector((-d.y, d.x)); c = Vector((0, RC))
        pts = [tuple(c + d * r + nn * (bend * 0.0) + (nn * (0.0030 * (r - 0.016) / 0.016) * (1 if ang != 270 else 0))) for r in (0.016, 0.022, 0.028, 0.033)]
        k.slab(ell(*(c + d * 0.0175), 0.0042, 0.0042, 0.0, 10), 0.0046, 0.0007, BLUE)
        k.bandslab(pts, [0.0060, 0.0050, 0.0032, 0.0008], 0.0040, 0.0007, WHITE)
    # lower jaw (animated)
    JP = (0.004, 0.010)
    k.begin("Jaw", anim="Sway", axis="Z", amp=10, freq=0.8, pivot=(JP[0], JP[1], 0.0),
            note="lower jaw snaps open/shut: rotate about local Z (face normal) +-10 deg at the hinge, 0.8 Hz")
    J = ccw([(0.003, 0.008), (0.011, 0.006), (0.018, 0.015), (0.021, 0.030), (0.018, 0.044), (0.011, 0.052), (0.005, 0.050), (0.0035, 0.036), (0.003, 0.022)])
    k.slab(J, 0.0066, 0.0009, BLUE)
    k.plate(band([(0.017, 0.018), (0.016, 0.040)], 0.0032), 0.0066, 0.0005, 0.0004, NAVY)
    for y in (0.020, 0.028, 0.036, 0.044):
        k.slab(ccw([(0.0045, y - 0.0026), (0.0045, y + 0.0026), (-0.0025, y - 0.0004)]), 0.0048, 0.0005, WHITE)
    k.end()
    fx = kfx2(RTIP, (-0.003, 0.070, 0.0060), (-0.010, 0.128, 0.0045), ew=0.022, ey=0.070,
              extra={"EdgeA": (0.020, 0.070), "EdgeC": (-0.013, 0.070)})
    return finishK2(k, fx, RTIP)

# ===================== 4. STAG (beetle): blade = two mandible prongs (forked double blade, open window between them,
# one smooth inner tine each) meeting at one point, pronotum head guard with eyes + antennae, elytra shell over the grip,
# legs, segmented abdomen ring; ANIM: both elytra open/close (Sway) =====================
SY0, SL = 0.036, 0.152
STIP = (0.0, SY0 + SL)
def build_stag():
    k = KitK2("Kunai_Stag", "stag")
    xo = lambda t: 0.012 * (1 - t) + 0.017 * math.sin(math.pi * t) ** 0.8 * (1 - t) ** 0.3
    w = lambda t: 0.0074 * (1 - t) ** 0.7 + 0.0003
    bump = lambda t: 0.0042 * math.exp(-((t - 0.50) / 0.08) ** 2)
    T = lambda t: 0.0040 * (1 - t) ** 0.5 + 0.0004
    ts = [0, .08, .18, .3, .4, .46, .5, .54, .6, .72, .84, .93, 1]
    for s in (1, -1):
        path = (lambda t, s=s: (s * xo(t), SY0 + SL * t))
        wl = (lambda t: w(t) + bump(t)) if s > 0 else w
        wr = w if s > 0 else (lambda t: w(t) + bump(t))
        cblade(k, path, ts, wl, wr, T, edge=STEEL, face=BLUE, inlay=NAVY)
        k.gline(path, [0.10, .25, .4, .55, .7, .8], lambda t: 0.0010, lambda t: T(t) + 0.0006 * (1 - t))
    # pronotum head guard
    hd = ell(0, 0.030, 0.0285, 0.0160, 0.0, 16)
    k.slab(hd, 0.0070, 0.0009, NAVY)
    k.plate(inset(hd, 0.0034), 0.0070, 0.0005, 0.0004, BLUE)
    k.ribbon([(0, 0.016), (0, 0.044)], 0.0012, 0.0075, 0.0003, INK)
    k.slab(rect(-0.014, 0.040, 0.014, 0.050), 0.0060, 0.0008, GUN)
    for s in (1, -1):
        k.gem(s * 0.0185, 0.0360, 0.0036, 0.0075, h=0.0016, n=8, bezel=GUN)
        k.plate(ell(s * 0.012, 0.022, 0.0050, 0.0030, 0.3 * s, 8), 0.0075, 0.0004, 0.0003, RED)
        ant = [(s * 0.012, 0.046), (s * 0.024, 0.052), (s * 0.033, 0.058), (s * 0.037, 0.070), (s * 0.039, 0.082)]
        k.bandslab(ant, [0.0030, 0.0026, 0.0024, 0.0022, 0.0020], 0.0028, 0.0006, GUN)
        k.slab(ell(s * 0.0395, 0.0870, 0.0040, 0.0060, 0.0, 10), 0.0034, 0.0007, BRASS)
        for y in (-0.016, -0.046):
            k.bandslab([(s * 0.016, y), (s * 0.028, y - 0.006), (s * 0.034, y - 0.018), (s * 0.033, y - 0.026)], [0.0034, 0.0030, 0.0024, 0.0016], 0.0030, 0.0006, GUN)
    base_collar(k, GUN, BRASS)
    k.tube(-0.088, 0.014, 0.0105, 0.0098, GUN, n=10, ink=False)
    pommel_neck(k, GUN, BRASS)
    k.ring(0, RC, 0.0198, 0.0125, 0.0050, 0.0009, BRASS, inner=NAVY, n=20)
    for a in range(0, 360, 45):
        ar = math.radians(a)
        k.ribbon([(0.0135 * math.cos(ar), RC + 0.0135 * math.sin(ar)), (0.0190 * math.cos(ar), RC + 0.0190 * math.sin(ar))], 0.0009, 0.0050, 0.0004, INK)
    k.ring(0, RC, 0.0129, 0.0113, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    for nm, s in (("ElytraTop", -1), ("ElytraBot", 1)):
        P = (s * 0.003, 0.010)
        k.begin(nm, anim="Sway", axis="Z", amp=7, freq=0.7, pivot=(P[0], P[1], 0.0),
                note="wing-case opens outward and closes: rotate about local Z +-7 deg at the front hinge; the two cases mirror each other")
        el = ccw([(0.0, 0.012), (s * 0.011, 0.010), (s * 0.018, 0.000), (s * 0.0205, -0.020), (s * 0.0205, -0.050), (s * 0.0165, -0.068), (s * 0.008, -0.079), (0.0, -0.081)])
        k.slab(el, 0.0136, 0.0010, BLUE)
        k.plate(band([(s * 0.0105, 0.004), (s * 0.0125, -0.035), (s * 0.0095, -0.070)], 0.0016), 0.0136, 0.0004, 0.0, INK, ink=False)
        for (x, y, r) in ((0.0150, -0.012, 0.0034), (0.0140, -0.046, 0.0040), (0.0060, -0.028, 0.0028)):
            k.plate(ell(s * x, y, r, r * 1.2, 0.0, 10), 0.0136, 0.0005, 0.0004, RED)
        k.end()
    fx = kfx2(STIP, (0.019, 0.090, 0.0040), (-0.019, 0.090, 0.0040), ew=0.028, ey=0.100)
    return finishK2(k, fx, STIP)

# ===================== 5. GALAXY: blade = 8-point star with an open window (glowing core) + long thin needle, orbit-ring
# guard, cosmic grip, planet ring pommel with orbit; ANIM: core star pulses, moon orbits the planet (around the axis) =====================
GTP = (0.0, 0.190); SCY = 0.072
def build_galaxy():
    k = KitK2("Kunai_Galaxy", "galaxy")
    star = star_poly(0, SCY, [0.045, 0.021, 0.034, 0.021, 0.045, 0.021, 0.028, 0.021], 0.0110)
    k.ringshape(0, SCY, lambda a: polar_r(star, 0, SCY, a), 0.0084, 0.0044, 0.0008, NAVY, inner=GUN, n=48)
    for i in range(8):
        a = 2 * math.pi * i / 8; R = [0.045, 0.021, 0.034, 0.021, 0.045, 0.021, 0.028, 0.021][i]
        d = Vector((math.cos(a), math.sin(a))); nn = Vector((-d.y, d.x)); c = Vector((0, SCY))
        kite = [tuple(c + d * 0.0118), tuple(c + d * (0.0165) + nn * (0.0030 if R > 0.02 else 0.0018)), tuple(c + d * (R - 0.0045)),
                tuple(c + d * 0.0165 - nn * (0.0030 if R > 0.02 else 0.0018))]
        k.plate(ccw(kite), 0.0044, 0.0005, 0.0004, BLUE if R > 0.02 else BRASS)
    k.ring(0, SCY, 0.0092, 0.0082, 0.0046, 0.0, n=20, ink=False, glow=True, hull=False)
    path = lambda t: (0.0, 0.084 + (GTP[1] - 0.084) * t)
    W = lambda t: 0.0110 * (1 - t) ** 0.85 + 0.0002
    T = lambda t: 0.0040 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [0, .1, .25, .45, .65, .82, .93, 1], W, W, T, edge=STEEL, face=RED, inlay=NAVY)
    k.gline(path, [0.06, .16, .28, .4, .52, .62, .7], lambda t: 0.0011, lambda t: T(t) + 0.0006 * (1 - t))
    rp = lambda t: (0.0, 0.030 + 0.034 * t)
    cblade(k, rp, [0, 1], lambda t: 0.0090, lambda t: 0.0090, lambda t: 0.0038, edge=STEEL, face=RED, inlay=NAVY)
    for (x, y, r) in ((0.0, 0.118, 0.0042), (0.0, 0.146, 0.0032)):
        k.plate(star_poly(x, y, [r] * 4, r * 0.32, math.pi / 2), 0.0048, 0.0004, 0.0, BRASS, ink=False)
    # orbit-ring guard (tilted ellipse) around the collar
    s = snap(k)
    k.ring(0, 0.022, 0.0140, 0.0104, 0.0040, 0.0007, BLUE, n=20, sx=2.6)
    k.ring(0, 0.022, 0.0125, 0.0119, 0.0044, 0.0, n=20, ink=False, glow=True, hull=False, sx=2.6)
    xform_since(k, s, rotZ_about((0, 0.022, 0), math.radians(-14)))
    base_collar(k, GUN, BLUE, glow=False)
    base_handle(k, NAVY, WRAP, BRASS, tilts=(0.30,))
    pommel_neck(k, GUN, BLUE)
    # planet pommel: banded ring + tilted orbit
    k.ring(0, RC, 0.0190, 0.0120, 0.0052, 0.0009, BLUE, inner=NAVY, n=20)
    k.ring(0, RC, 0.0162, 0.0146, 0.0058, 0.0003, RED, n=20, hull=False)
    k.ring(0, RC, 0.0126, 0.0112, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    s = snap(k)
    k.ring(0, RC, 0.0108, 0.0090, 0.0026, 0.0005, BRASS, n=20, sx=2.9)
    xform_since(k, s, rotZ_about((0, RC, 0), math.radians(18)))
    k.begin("Core", anim="Pulse", amp=0.18, freq=0.9, pivot=(0.0, SCY, 0.0), note="glowing star in the blade window pulses: scale 1.00<->1.18, 0.9 Hz")
    k.slab(star_poly(0, SCY, [0.0066] * 4, 0.0022, math.pi / 2), 0.0018, 0.0, NAVY, ink=False, glow=True, hull=False)
    k.end()
    k.begin("Moon", anim="Orbit", axis="Y", speed=100, pivot=(0.0, RC, 0.0),
            note="moon orbits the planet pommel around the knife axis (local Y) 100 deg/s; radius 30 mm keeps it clear of the ring")
    mc = (0.030, RC)
    k.slab(circle(mc[0], mc[1], 0.0055, 12), 0.0034, 0.0007, WHITE)
    k.plate(circle(mc[0] + 0.0015, mc[1] + 0.0012, 0.0016, 8), 0.0034, 0.0004, 0.0003, STEEL)
    k.plate(circle(mc[0] - 0.0018, mc[1] - 0.0015, 0.0011, 8), 0.0034, 0.0004, 0.0003, STEEL)
    k.end()
    fx = kfx2(GTP, (0, SCY, 0.0050), (0, 0.150, 0.0040), ew=0.034, ey=SCY)
    return finishK2(k, fx, GTP)

BUILDERS = {"Kunai_Pixel": build_pixel, "Kunai_Geode": build_geode, "Kunai_Raptor": build_raptor, "Kunai_Stag": build_stag, "Kunai_Galaxy": build_galaxy}
NAMES = {"Kunai_Pixel": "1_pixel", "Kunai_Geode": "2_geode", "Kunai_Raptor": "3_raptor", "Kunai_Stag": "4_stag", "Kunai_Galaxy": "5_galaxy"}
