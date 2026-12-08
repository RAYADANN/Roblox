# BladeArena — masterpiece step 1: 3 concept renders of ONE legendary skin for Kunai A v3 (Vortex / Reactor / Seal).
# Quick but expressive concepts (silhouette + main colours/glow + key wow detail; blade transformed). NOT final models.
# exec() in Blender after kn2_run.py (reuses KitK2, hand-paint mats, ink outline, render rig).
import bpy, math
from mathutils import Vector, Matrix
OUT_MP = ROOT + r"\docs\references\weapons\masterpiece\_wip"
GLOW_COL.update({"windteal": ("#22FFC8", "#E6FFF8"), "crimsongem": ("#FF2440", "#FFE0E4"),
                 "plasma": ("#FF6A10", "#FFF0C8"), "plasmacore": ("#FFE14A", "#FFFFF4"),
                 "curse": ("#B04AFF", "#F6E6FF"), "curseeye": ("#FF2E78", "#FFE6F0")})
SKINS.update({
 "vortex": dict(glow="windteal", gem="crimsongem", rim="#D8FFF6", pal={
    "STEEL": ("#5A7A88", "#D6EEF2", "#FAFFFF", "#FFFFFF"), "BLUE": ("#03483E", "#0EA88A", "#4CF0CC", "#DAFFF4"),
    "NAVY": ("#06121E", "#0E2A3E", "#1E4C66", "#8AB4C8"), "RED": ("#5A0410", "#C8102E", "#FF4A5A", "#FFD6D6"),
    "BRASS": ("#7A4A00", "#E8B020", "#FFE070", "#FFFCE0"), "GUN": ("#0C1016", "#222A34", "#46525E", "#A4B0BC"),
    "WHITE": ("#8A9AA0", "#E8F2F2", "#FFFFFF", "#FFFFFF"), "WRAP": ("#3A0208", "#8A0A1E", "#D02238", "#FFB8BE")}),
 "reactor": dict(glow="plasma", gem="plasmacore", rim="#FFE8D0", pal={
    "STEEL": ("#6A6E78", "#D8DCE4", "#FAFBFF", "#FFFFFF"), "WHITE": ("#7E828E", "#E4E8EE", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#0A0A0E", "#1E2026", "#3C4048", "#9EA4B0"), "NAVY": ("#060608", "#14151A", "#2A2C34", "#7A7E8A"),
    "BLUE": ("#6A1E00", "#E05A0A", "#FF9A3A", "#FFE6C0"), "RED": ("#7A4A00", "#F0B000", "#FFE04A", "#FFFBD8"),
    "BRASS": ("#6A2A00", "#D0520A", "#FF8A2A", "#FFD8A8"), "WRAP": ("#0E0E12", "#24262E", "#44464F", "#9A9EA8")}),
 "seal": dict(glow="curse", gem="curseeye", rim="#EADAFF", pal={
    "WHITE": ("#8A7656", "#E8D8B4", "#FFF6E0", "#FFFFFF"), "RED": ("#5A0606", "#C81E1E", "#FF5A40", "#FFD8C8"),
    "BRASS": ("#6A3E00", "#D8A020", "#FFDA60", "#FFF8D8"), "NAVY": ("#08060E", "#18141F", "#302838", "#8A80A0"),
    "GUN": ("#0C0A10", "#221E2A", "#423A4E", "#A096B4"), "BLUE": ("#2A0A5A", "#6A28C8", "#A86AFF", "#EEDCFF"),
    "STEEL": ("#5E5A6E", "#C8C4D8", "#F4F2FF", "#FFFFFF"), "WRAP": ("#1A1420", "#3A2E44", "#5E4E6E", "#B4A6C4")}),
})

def to_gem(k, objs):
    objs = objs if isinstance(objs, (list, tuple)) else [objs]
    for o in objs:
        if o in k.glow: k.glow.remove(o)
        if o in k.parts: k.parts.remove(o)
        if o in k.hull: k.hull.remove(o)
        k.gems.append(o)

def ghelix(k, y0, y1, turns, Rx, Rz, r, a0=0.0, n=6, spt=16, taper=None, glow=True, mat=None):
    N = int(turns * spt) + 1; P = []; TH = []
    for i in range(N):
        f = i / (N - 1); th = a0 + 2 * math.pi * turns * f
        P.append(Vector((Rx(f) * math.cos(th), y0 + (y1 - y0) * f, Rz(f) * math.sin(th)))); TH.append(th)
    rings = []
    for i, p in enumerate(P):
        tg = (P[min(i + 1, N - 1)] - P[max(i - 1, 0)]).normalized()
        rad = Vector((math.cos(TH[i]), 0, math.sin(TH[i])))
        b1 = (rad - tg * rad.dot(tg)).normalized(); b2 = tg.cross(b1)
        rr = r * (taper(i / (N - 1)) if taper else 1.0)
        rings.append([tuple(p + b1 * rr * math.cos(2 * math.pi * q / n) + b2 * rr * math.sin(2 * math.pi * q / n)) for q in range(n)])
    m = mat or BLUE
    return k.loft(rings, lambda i: m, cap0=m, cap1=m, hull=not glow, glow=glow)

def pinwheel(cx, cy, R, rin, n=4, a0=math.pi / 4, sweep=0.42, m=10):
    pts = []
    for i in range(n):
        ac = a0 + 2 * math.pi * i / n; av = ac - math.pi / n; at = ac + sweep; an = ac + math.pi / n
        for j in range(m):
            s = j / m; a = av + (at - av) * s; r = rin + (R - rin) * s ** 1.7
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        for j in range(m):
            s = j / m; a = at + (an - at) * s; r = R - (R - rin) * s ** 0.45
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return ccw(pts)

def rot_poly(poly, c, ang):
    ca, sa = math.cos(ang), math.sin(ang)
    return ccw([(c[0] + (x - c[0]) * ca - (y - c[1]) * sa, c[1] + (x - c[0]) * sa + (y - c[1]) * ca) for (x, y) in poly])

def leafW(wmax, t0=0.30, w0=0.55):
    """kunai-like leaf width: w0*wmax at base, wmax at t0, 0 at tip."""
    def W(t):
        if t < t0: return wmax * (w0 + (1 - w0) * sm(t / t0))
        return wmax * (1 - ((t - t0) / (1 - t0)) ** 1.15) + 0.0002
    return W

# ======================= A. VORTEX — «Вихрь Фудзина»: kunai + giant spinning fuma-shuriken guard, wind spiral, ninja scarf
VT = (0.0, 0.200)
def build_vortex():
    k = KitK2("Kunai_MP_Vortex", "vortex")
    path = lambda t: (0.0, 0.030 + (VT[1] - 0.030) * t)
    def W(t):  # double arrowhead: wide swept lobe at the base, pinch, second lobe to the tip
        l1 = 0.0225 * math.sin(math.pi * min(1.0, (t + 0.10) / 0.48)) ** 0.7 if t < 0.38 else 0.0
        l2 = 0.0150 * (1 - ((t - 0.52) / 0.48) ** 1.1) if t >= 0.52 else 0.0150 * sm((t - 0.30) / 0.22) if t > 0.30 else 0.0
        return max(l1, l2, 0.0062 * (1 - t)) + 0.0002
    T = lambda t: 0.0042 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [0, .04, .1, .16, .22, .28, .33, .38, .42, .47, .52, .6, .7, .8, .9, .96, 1], W, W, T, edge=STEEL, face=BLUE, inlay=NAVY)
    k.gline(path, [0.04, .14, .26, .4, .54, .66, .76], lambda t: 0.0012, lambda t: T(t) + 0.0006 * (1 - t))
    # wind spiral: 2 glowing ribbons wrapping the blade with a gap (silhouette = tornado)
    for a0 in (0.0, math.pi):
        ghelix(k, 0.040, 0.196, 1.25, lambda f: 0.034 * (1 - 0.80 * f) + 0.004, lambda f: 0.014 * (1 - 0.6 * f) + 0.003,
               0.0030, a0=a0, taper=lambda f: (1.0 - 0.85 * f) * min(1.0, 4 * f + 0.3))
    # giant fuma shuriken guard (spins)
    k.begin("Shuriken", anim="Spin", axis="Z", speed=420, pivot=(0.0, 0.022, 0.0), note="fuma shuriken guard spins 420 deg/s; x2 on throw")
    k.slab(pinwheel(0, 0.022, 0.050, 0.016, a0=0.0, sweep=0.50), 0.0022, 0.0006, GUN, zc=-0.0040)   # back layer (8-point read)
    pw = pinwheel(0, 0.022, 0.068, 0.015, sweep=0.55)
    k.slab(pw, 0.0034, 0.0007, STEEL)
    k.plate(pinwheel(0, 0.022, 0.056, 0.017, sweep=0.55), 0.0034, 0.0005, 0.0004, RED)
    for i in range(4):
        ac = math.pi / 4 + math.pi / 2 * i + 0.30
        d = Vector((math.cos(ac), math.sin(ac)))
        lp, _ = leaf_poly(tuple(Vector((0, 0.022)) + d * 0.022), tuple(Vector((0, 0.022)) + d * 0.052), 0.0046, bend=-0.10, n=6)
        k.plate(lp, 0.0039, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.ring(0, 0.022, 0.0200, 0.0108, 0.0050, 0.0008, BRASS, inner=GUN, n=24)
    k.ring(0, 0.022, 0.0170, 0.0150, 0.0056, 0.0, n=24, ink=False, glow=True, hull=False)
    g = k.plate(circle(0, 0.022, 0.0068, 8, a0=math.pi / 8), 0.0050, 0.0012, 0.0, RED, ink=False, glow=True); to_gem(k, g)
    k.end()
    base_collar(k, STEEL, RED)
    base_handle(k, NAVY, WRAP, BRASS, tilts=(0.30, -0.30))
    pommel_neck(k, STEEL, BRASS)
    k.ring(0, RC, 0.0185, 0.0115, 0.0048, 0.0008, STEEL, inner=NAVY, n=20)
    k.ring(0, RC, 0.0140, 0.0128, 0.0054, 0.0, n=20, ink=False, glow=True, hull=False)
    # ninja scarf: 2 long crimson tails streaming back from the pommel ring (flutter)
    k.begin("Scarf", anim="Sway", axis="Z", amp=9, freq=1.6, pivot=(0.0, RC - 0.012, 0.0), note="scarf tails flutter +-9 deg 1.6 Hz; stream behind on throw")
    for L, ph, x0, w0 in ((0.110, 0.0, -0.004, 0.0190), (0.085, 1.9, 0.006, 0.0150)):
        pts = []; ws = []
        for i in range(16):
            f = i / 15; y = RC - 0.012 - L * f
            x = x0 - 0.034 * f ** 1.3 + 0.008 * math.sin(2 * math.pi * 1.4 * f + ph) * f
            pts.append((x, y)); ws.append(w0 * (1 - 0.45 * f) * (0.8 + 0.2 * math.cos(2 * math.pi * 2 * f + ph)) + 0.002)
        curve_strip(k, pts, ws, 0.0011, 0.0005, RED)
        k.ribbon(pts[3:14], 0.0024, 0.0012, 0.0002, WRAP)
    k.end()
    k.ring(0, RC - 0.012, 0.0062, 0.0030, 0.0040, 0.0006, RED, n=12)
    fx = kfx2(VT, (0, 0.045, 0.005), (0, 0.170, 0.004), ew=0.030, ey=0.10)
    return finishK2(k, fx, VT)

# ======================= B. REACTOR — «Плазменный реактор»: the blade IS plasma, held by rail-fork + floating containment rings
RT = (0.0, 0.205)
def build_reactor():
    k = KitK2("Kunai_MP_Reactor", "reactor")
    path = lambda t: (0.0, 0.030 + (RT[1] - 0.030) * t)
    W0 = leafW(0.0255, 0.34, 0.40)
    W = lambda t: W0(t) * (1 + 0.10 * math.sin(22 * t + 0.5) * (1 - t))   # flickering plasma edge
    T = lambda t: 0.0030 * (1 - t) ** 0.5 + 0.0006
    ts = [0, .04, .08, .12, .16, .2, .24, .28, .32, .36, .4, .45, .5, .55, .6, .66, .72, .78, .84, .9, .95, 1]
    k.blade(path, ts, lambda t: asec(W(t), W(t), T(t)), hull=False, glow=True)        # plasma (orange)
    core = k.blade(path, ts[:-1] + [0.985], lambda t: asec(W(t) * 0.42, W(t) * 0.42, T(t) + 0.0012), hull=False, glow=True)
    to_gem(k, core)                                                                     # white-hot core
    # rail fork: two graphite prongs either side, white armour caps, orange vents
    for s in (1, -1):
        rail = ccw([(s * 0.0225, 0.024), (s * 0.0330, 0.030), (s * 0.0330, 0.100), (s * 0.0270, 0.128), (s * 0.0235, 0.120), (s * 0.0240, 0.036)])
        k.slab(rail, 0.0040, 0.0008, GUN)
        k.plate(ccw([(s * 0.0225, 0.040), (s * 0.0282, 0.044), (s * 0.0276, 0.082), (s * 0.0228, 0.090)]), 0.0040, 0.0005, 0.0004, WHITE)
        for y in (0.052, 0.062, 0.072):
            k.plate(rect(min(s * 0.0236, s * 0.0268), y, max(s * 0.0236, s * 0.0268), y + 0.0045), 0.0045, 0.0003, 0.0, BLUE, ink=False, glow=True)
    # containment rings floating around the plasma (rotate around the blade axis)
    k.begin("Rings", anim="Spin", axis="Y", speed=240, pivot=(0.0, 0.120, 0.0), note="3 containment rings spin around the blade axis 240 deg/s, opposite phase notches")
    for (y, R, nb) in ((0.068, 0.036, 3), (0.118, 0.031, 3), (0.162, 0.023, 3)):
        s = snap(k)
        k.ringz(0, 0, lambda a, R=R, nb=nb: R + (0.0040 if (math.cos(nb * a) > 0.82) else 0.0), R - 0.0042, 0.0026, mat=WHITE, inner=GUN, n=48)
        k.ringz(0, 0, lambda a, R=R: R - 0.0036, R - 0.0050, 0.0030, n=32, ink=False, glow=True, hull=False)
        xform_since(k, s, Matrix.Translation((0, y, 0)) @ Matrix.Rotation(math.pi / 2, 4, 'X'))
    k.end()
    # reactor guard: armour block with glowing capsule cell + heat vents
    k.slab(ccw([(-0.030, 0.012), (-0.034, 0.020), (-0.030, 0.032), (0.030, 0.032), (0.034, 0.020), (0.030, 0.012)]), 0.0068, 0.0010, WHITE)
    k.plate(ccw([(-0.024, 0.016), (0.024, 0.016), (0.024, 0.028), (-0.024, 0.028)]), 0.0068, 0.0006, 0.0004, GUN)
    k.plate(stadium(-0.021, 0.0185, 0.021, 0.0255, 0.0035), 0.0072, 0.0006, 0.0, BLUE, ink=False, glow=True)
    k.plate(stadium(-0.015, 0.0200, 0.015, 0.0240, 0.0020), 0.0080, 0.0004, 0.0, RED, ink=False)
    for s in (1, -1):
        k.slab(ccw([(s * 0.034, 0.014), (s * 0.044, 0.006), (s * 0.046, 0.010), (s * 0.038, 0.026), (s * 0.034, 0.026)]), 0.0048, 0.0008, GUN)
    k.begin("Core", anim="Pulse", amp=0.15, freq=1.4, pivot=(0.0, 0.022, 0.0), note="reactor cell pulses 1.00<->1.15, 1.4 Hz")
    g = k.plate(stadium(-0.012, 0.0205, 0.012, 0.0235, 0.0015), 0.0084, 0.0006, 0.0, RED, ink=False, glow=True)
    to_gem(k, g)
    k.end()
    base_handle(k, GUN, WHITE, BLUE, tilts=(0.0,))
    k.tube(-0.086, 0.012, 0.0128, 0.0118, GUN, n=12, hull=False, ink=False)
    for y in (-0.074, -0.054, -0.034, -0.014):
        k.tube(y, y + 0.004, 0.0136, 0.0126, n=12, ink=False, glow=True, hull=False)
    pommel_neck(k, GUN, WHITE)
    k.ring(0, RC, 0.0195, 0.0110, 0.0052, 0.0009, WHITE, inner=GUN, n=6)
    k.ring(0, RC, 0.0098, 0.0080, 0.0056, 0.0, n=20, ink=False, glow=True, hull=False)
    for i in range(3):
        a = math.pi / 2 + 2 * math.pi * i / 3 + math.pi / 3
        c = (0.0 + 0.0165 * math.cos(a), RC + 0.0165 * math.sin(a))
        k.plate(circle(c[0], c[1], 0.0024, 8), 0.0052, 0.0004, 0.0, BLUE, ink=False, glow=True)
    fx = kfx2(RT, (0, 0.040, 0.004), (0, 0.180, 0.004), ew=0.034, ey=0.07)
    return finishK2(k, fx, RT)

# ======================= C. SEAL — «Проклятая печать»: blade bound by ofuda paper, demon eye in a lacquer seal, gold chain loop
ST = (0.0, 0.196)
def eye_poly(cx, cy, w, h, n=10):
    up_ = [(cx - h * math.sin(math.pi * i / n) ** 0.8, cy - w / 2 + w * i / n) for i in range(n + 1)]
    lo = [(cx + h * 0.85 * math.sin(math.pi * i / n) ** 0.8, cy - w / 2 + w * i / n) for i in range(n - 1, 0, -1)]
    return ccw(up_ + lo)
def chain(k, pts, z=0.0):
    for i in range(len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1]); c = (a + b) / 2; d = b - a; ang = math.atan2(d.y, d.x)
        s = snap(k)
        if i % 2 == 0: k.ring(c.x, c.y, 0.0036, 0.0020, 0.0013, 0.0004, BRASS, n=12, zc=z, sx=1.55)
        else: k.slab(rect(c.x - 0.0050, c.y - 0.0011, c.x + 0.0050, c.y + 0.0011), 0.0034, 0.0004, BRASS, zc=z)
        xform_since(k, s, rotZ_about((c.x, c.y, 0), ang))
def build_seal():
    k = KitK2("Kunai_MP_Seal", "seal")
    path = lambda t: (0.0, 0.034 + (ST[1] - 0.034) * t)
    W = leafW(0.0200, 0.34, 0.52); T = lambda t: 0.0044 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [0, .08, .18, .34, .5, .66, .8, .92, 1], W, W, T, edge=STEEL, face=NAVY, inlay=BLUE)
    # violet curse cracks (zig-zag) leaking out of the black blade
    for zz in ([(0.0, 0.040), (-0.004, 0.052), (0.003, 0.064), (-0.002, 0.076)],
               [(0.0, 0.124), (0.004, 0.136), (-0.003, 0.150), (0.002, 0.164), (0.0, 0.178)],
               [(-0.003, 0.064), (-0.010, 0.070), (-0.013, 0.080)], [(0.004, 0.140), (0.011, 0.130)]):
        k.ribbon(zz, 0.0016, 0.0044 * 0.9, 0.0004, BLUE)
        for o in k.parts[-2:]: k.parts.remove(o); k.glow.append(o)
    # ofuda paper bands binding the blade (diagonal)
    for (y0, tl) in ((0.088, 0.40), (0.100, -0.40), (0.112, 0.40)):
        t = (y0 - 0.034) / (ST[1] - 0.034)
        k.tube(y0, y0 + 0.0070, W(t) + 0.0016, T(t) + 0.0014, WHITE, n=10, tilt=tl, ch=0.0004)
        k.tube(y0 + 0.0028, y0 + 0.0042, W(t) + 0.0019, T(t) + 0.0017, RED, n=10, tilt=tl, hull=False, ch=0.0002)
    # the seal: black lacquer disc, gold rim, red ink ring + ticks, demon eye
    SC = (0.0, 0.020)
    k.ring(SC[0], SC[1], 0.0360, 0.0, 0.0050, 0.0009, NAVY, n=40)
    k.ring(SC[0], SC[1], 0.0372, 0.0330, 0.0058, 0.0007, BRASS, n=40)
    k.ring(SC[0], SC[1], 0.0285, 0.0262, 0.0053, 0.0, RED, n=40, hull=False, ink=False)
    k.ring(SC[0], SC[1], 0.0405, 0.0378, 0.0030, 0.0, n=40, ink=False, glow=True, hull=False)   # curse aura rim
    for i in range(12):
        a = 2 * math.pi * i / 12
        p0 = (SC[0] + 0.0300 * math.cos(a), SC[1] + 0.0300 * math.sin(a)); p1 = (SC[0] + 0.0318 * math.cos(a), SC[1] + 0.0318 * math.sin(a))
        k.ribbon([p0, p1], 0.0014, 0.0050, 0.0004, RED)
    k.plate(eye_poly(SC[0], SC[1], 0.040, 0.0125), 0.0050, 0.0006, 0.0005, WHITE)
    k.plate(eye_poly(SC[0], SC[1], 0.034, 0.0098), 0.0050, 0.0010, 0.0, BLUE, ink=False, glow=True)
    k.begin("Eye", anim="Pulse", amp=0.22, freq=0.7, pivot=(SC[0], SC[1], 0.0), note="demon iris dilates 1.00<->1.22 0.7 Hz; snaps open on throw")
    g = k.plate(circle(SC[0], SC[1], 0.0080, 16), 0.0050, 0.0016, 0.0, RED, ink=False, glow=True); to_gem(k, g)
    k.plate(ell(SC[0], SC[1], 0.0060, 0.0016, math.pi / 2, 10), 0.0050, 0.0020, 0.0, NAVY, ink=False)
    k.end()
    base_handle(k, NAVY, WHITE, BRASS, tilts=(0.25,))
    pommel_neck(k, NAVY, BRASS)
    k.ring(0, RC, 0.0190, 0.0118, 0.0050, 0.0008, BRASS, inner=NAVY, n=20)
    k.ring(0, RC, 0.0138, 0.0126, 0.0056, 0.0, n=20, ink=False, glow=True, hull=False)
    # gold chain: hangs in a heavy loop under the handle, from seal rim to pommel ring
    k.begin("Chain", anim="Sway", axis="Z", amp=6, freq=0.9, pivot=(0.020, -0.050, 0.0), note="chain loop swings +-6 deg 0.9 Hz")
    cp = []
    for i in range(17):
        f = i / 16; y = 0.000 + (RC + 0.016 - 0.000) * f
        cp.append((0.030 + 0.038 * math.sin(math.pi * f) ** 0.9 - 0.012 * f, y))
    chain(k, cp)
    k.end()
    # ofuda talismans hanging from the seal (flutter)
    k.begin("Ofuda", anim="Sway", axis="Z", amp=12, freq=1.3, pivot=(-0.030, 0.010, 0.0), note="3 paper talismans flutter +-12 deg 1.3 Hz")
    for (ang, L, off) in ((-2.40, 0.064, 0.0), (-2.85, 0.054, 0.006), (-1.95, 0.046, -0.006)):
        a0 = Vector((-0.030 + off * 0.3, 0.008 + off))
        d = Vector((math.cos(ang), math.sin(ang)))
        poly = rot_poly(rect(-0.0060, 0.0, 0.0060, L), (0, 0), ang - math.pi / 2)
        poly = ccw([(x + a0.x, y + a0.y) for (x, y) in poly])
        k.slab(poly, 0.0007, 0.0003, WHITE)
        for j, fr in enumerate((0.25, 0.45, 0.62, 0.78)):
            c = a0 + d * (L * fr); nn = Vector((-d.y, d.x))
            ww = 0.0034 if j % 2 == 0 else 0.0022
            k.ribbon([tuple(c - nn * ww), tuple(c + nn * ww)], 0.0018 if j != 1 else 0.0030, 0.0007, 0.0003, RED)
    k.end()
    fx = kfx2(ST, (0, 0.040, 0.005), (0, 0.170, 0.004), ew=0.034, ey=0.08)
    return finishK2(k, fx, ST)

MP_BUILDERS = {"Kunai_MP_Vortex": build_vortex, "Kunai_MP_Reactor": build_reactor, "Kunai_MP_Seal": build_seal}
MP_NAMES = {"Kunai_MP_Vortex": "A_vortex", "Kunai_MP_Reactor": "B_reactor", "Kunai_MP_Seal": "C_seal"}
def mp_build(tags):
    for c in list(bpy.data.collections):
        if c.name.startswith("KN2_") and c.name[4:] in tags:
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    st = {}
    for t in tags:
        MP_BUILDERS[t](); st[t] = stats(t)
    return st
def mp_render(tag, samples=24, res=(1600, 1000), suffix=""):
    for mode in ("hero", "side"):
        render(tag, mode, OUT_MP + rf"\{MP_NAMES[tag]}_{mode}{suffix}.png", res=res, samples=samples)
