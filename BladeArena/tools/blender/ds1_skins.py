# 5 skins for M Dragon v5 (batch v1): Dragonheart, Dragon Egg, Dragonfire, Flaming Pearl, Dragon Rune.
# Units m, +Y = tip, +X = bottom in the side view, Z = thickness (x FAT in finishT). exec() after ds1_lib.py
import bpy, math
from mathutils import Vector, Matrix

# ===================== 1. DRAGONHEART: a big faceted ruby heart (beats) in a gold frame with crimson/gold horns-quillons;
# black blade armoured with crimson dragon scales and a glowing gold vein. =====================
def build_heart():
    k = KitDS("Dragon_Heart", "dheart")
    y0, y1 = 0.044, 0.200
    wf = lambda t: 0.0158 * (1 - t) ** 0.82 + 0.0040 * math.sin(math.pi * min(1.0, t / 0.9)) ** 2 * (1 - t)
    ts = [0, .05, .12, .2, .3, .4, .5, .6, .7, .78, .85, .91, .96, 1.0]
    poly = sympoly(wf, y0, y1, ts)
    zf = flat_blade(k, poly, h=0.0030, edge=STEEL, face=GUN, bev=0.0030)
    Y = lambda t: y0 + (y1 - y0) * t
    # crimson scales (rounded edge toward the grip), staggered rows, clear of the central vein
    inner = inset(poly, 0.0018)
    for j in range(16):
        yc = 0.062 + j * 0.0072
        if yc > 0.146: break
        t = (yc - y0) / (y1 - y0); ww = wf(t); rs = min(0.0034, 0.30 * ww)
        for xc in (-0.56 * ww, 0.56 * ww):
            sc = ccw([(xc + rs * math.cos(a), yc - 1.05 * rs * math.sin(a)) for a in lin(0, math.pi, 6)] +
                     [(xc - rs, yc + 0.0016), (xc, yc + 0.0028), (xc + rs, yc + 0.0016)])
            if all(pinpoly(inner, p) for p in sc):
                k.plate(sc, zf, 0.0005, 0.0004, RED)
    # gold vein along the ridge + glowing core and side branches
    k.plate(band([(0, Y(0.02)), (0, Y(0.55)), (0, Y(0.86))], [0.0042, 0.0032, 0.0012]), zf, 0.0006, 0.0004, BRASS)
    glow_line(k, [(0, Y(0.03)), (0, Y(0.45)), (0, Y(0.82))], [0.0018, 0.0014, 0.0004], zf + 0.0007)
    for t in (0.26, 0.44, 0.60):
        for s in (1, -1):
            glow_line(k, [(0, Y(t)), (s * wf(t) * 0.35, Y(t) + 0.006), (s * wf(t) * 0.62, Y(t) + 0.014)], [0.0012, 0.0009, 0.0003], zf + 0.0003)
    # guard: gold heart frame + horn quillons (crimson inlay, glow seam) + black back spurs
    Ho = heart_pts(0.0, GC, 0.00172)
    k.slab(Ho, 0.0058, 0.0010, BRASS)
    k.plate(inset(Ho, 0.0012), 0.0058, 0.0004, 0.0003, RED)
    for s in (1, -1):
        q = [(s * 0.0190, GC + 0.006), (s * 0.0290, GC + 0.013), (s * 0.0365, GC + 0.025), (s * 0.0395, GC + 0.040)]
        k.bandslab(q, [0.0096, 0.0080, 0.0054, 0.0012], 0.0046, 0.0008, BRASS)
        k.plate(band(q[:3], [0.0046, 0.0038, 0.0020]), 0.0046, 0.0005, 0.0004, RED)
        k.plate(band(q[:3], [0.0016, 0.0013, 0.0006]), 0.0051, 0.0004, 0.0, NAVY, ink=False, glow=True)
        sp = [(s * 0.0180, GC - 0.008), (s * 0.0255, GC - 0.017), (s * 0.0285, GC - 0.029)]
        k.bandslab(sp, [0.0070, 0.0050, 0.0010], 0.0040, 0.0007, GUN)
    k.begin("Heart", anim="Pulse", axis="Y", amp=0.08, freq=1.2, pivot=(0.0, GC, 0.0),
            note="ruby dragon heart beats: uniform scale 1.0 -> 1.08 -> 1.0 as a double beat (lub-dub) at 1.2 Hz; Neon brightness/aura pulse in sync; x2 speed on throw")
    gemshape(k, inset(Ho, 0.0034), 0.0052, 0.0046, 0.0052)
    k.end()
    # grip
    collar(k, 0.004, 0.013, 0.0094, BRASS)
    grip_std(k, -0.086, 0.005, GUN, WRAP, BRASS)
    chev_grip(k, [-0.018 - 0.0125 * i for i in range(6)], BRASS, z=0.0106)
    # pommel: gold cage with prongs holding a ruby teardrop + gold spike
    collar(k, -0.095, -0.086, 0.0102, BRASS, glow=False)
    k.lathe([(-0.0950, 0.0086), (-0.0990, 0.0104), (-0.1030, 0.0096), (-0.1050, 0.0070)], [BRASS, BRASS, INK], n=12)
    g = k.lathe([(-0.1000, 0.0), (-0.1020, 0.0060), (-0.1080, 0.0072), (-0.1160, 0.0052), (-0.1250, 0.0)], [BLUE] * 4, n=10, hull=False, glow=True)
    to_gem(k, g)
    for s in (1, -1):
        taper_strip(k, [(s * 0.0090, -0.1010), (s * 0.0094, -0.1090), (s * 0.0060, -0.1160)], 0.0028, 0.0010, 0.0030, BRASS)
    k.lathe([(-0.1235, 0.0022), (-0.1330, 0.0)], [BRASS], n=8)
    fx = dfx((0, Y(0.03), zf + 0.0007), (0, Y(0.82), zf + 0.0007), ew=wf(0.08), ey=Y(0.08),
             extra={"Heart": (0, GC, 0.0098), "QuillonA": (0.0395, GC + 0.040), "QuillonB": (-0.0395, GC + 0.040), "Pommel": (0, -0.112)})
    return finishDS(k, fx)

# ===================== 2. DRAGON EGG (experiment: the centre splits open and floats): a scaled emerald egg cracked in two,
# shell halves hover apart and golden yolk-light pours out; the blade hatches out of the light. =====================
EC = 0.036; EA, EB = 0.0330, 0.0250
def egg_pt(th): c, s = math.cos(th), math.sin(th); return (EB * s * (1 - 0.15 * c), EC + EA * c)
def crack(y):
    f = ((y - EC) / EA * 2.25 + 0.25) % 1.0
    return 0.0030 * (4 * abs(f - 0.5) - 1)
def shell_poly(side, g=0.0034):
    # side -1 = upper shell (x<0, top of the side view), +1 = lower
    ths = [math.pi + math.pi * i / 40 for i in range(1, 40)] if side < 0 else [math.pi * i / 40 for i in range(1, 40)]
    pts = [egg_pt(t) for t in ths]
    pts = [p for p in pts if side * (p[0] - crack(p[1])) > g + 0.0006]
    ya, yb = pts[0][1], pts[-1][1]
    zz = [(crack(y) + side * g, y) for y in lin(yb, ya, 18)]
    return ccw(pts + zz)
def build_egg():
    k = KitDS("Dragon_Egg", "degg")
    path = lambda t: (0.0, 0.040 + 0.160 * t)
    W = lambda t: 0.0128 * (1 - t) ** 0.80 + 0.0042 * math.sin(math.pi * t) ** 2 * (1 - t) ** 0.5 + 0.0002
    T = lambda t: 0.0046 * (1 - t) ** 0.5 + 0.0004
    ts = [0, .05, .12, .2, .3, .4, .5, .6, .7, .8, .88, .94, .98, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=NAVY, inlay=BRASS)
    for i in range(6):                                                # gold scale chevrons on the ridge
        y = 0.074 + 0.0155 * i; t = (y - 0.040) / 0.160; w = W(t) * 0.55
        k.ribbon([(-w, y), (0.0, y + 0.0055), (w, y)], 0.0016, T(t) * 0.92, 0.0003, BRASS)
    k.gline(path, [0.15, 0.3, 0.45, 0.6, 0.75, 0.86], lambda t: 0.0010, lambda t: T(t) + 0.0007)
    # glowing yolk core (visible through the crack)
    gemshape(k, ell(0.0, EC, EB * 0.80, EA * 0.86, n=24), 0.0, 0.0078, 0.0030)
    # shells
    for side, nm in ((-1, "ShellTop"), (1, "ShellBot")):
        sp = shell_poly(side); cx = sum(p[0] for p in sp) / len(sp)
        k.begin(nm, anim="Float", axis="X", amp=0.0018 * side, freq=0.8, pivot=(cx, EC, 0.0),
                note=("upper" if side < 0 else "lower") + " egg-shell half hovers away from the crack and back: translate along local X, sine 0..%+.4f m at 0.8 Hz (both halves in phase -> the egg 'breathes' open); burst open x2 on throw" % (0.0018 * side))
        puff(k, sp, 0.0088, NAVY, side=BLUE, d=(0.0030, 0.0010))
        top = 0.0088; inner = inset(sp, 0.0040)
        k.ribbon([(crack(y) + side * 0.0034, y) for y in lin(EC - EA * 0.80, EC + EA * 0.80, 12)], 0.0018, top, 0.0004, BRASS)
        rim = [p for p in inset(sp, 0.0048) if side * (p[0] - crack(p[1])) > 0.0060]      # gold filigree band along the outer rim
        k.ribbon(rim, 0.0016, top, 0.0004, BRASS)
        for yc in (EC - 0.011, EC + 0.011):                                                     # two big gold-rimmed scale plates
            xc = crack(yc) + side * 0.0110
            pl = ccw([(xc - side * 0.0042, yc - 0.0050), (xc + side * 0.0040, yc - 0.0042), (xc + side * 0.0046, yc + 0.0040), (xc - side * 0.0036, yc + 0.0052)])
            if all(pinpoly(inner, p) for p in pl):
                k.plate(pl, top, 0.0005, 0.0004, BRASS); k.plate(inset(pl, 0.0012), top + 0.0005, 0.0003, 0.0002, BLUE)
        k.end()
    # floating shell shards
    for side, nm, shards in ((-1, "ShardsTop", [(-0.0350, EC - 0.012, 0.35), (-0.0360, EC + 0.013, -0.30)]),):
        k.begin(nm, anim="Float", axis="X", amp=0.0012 * side, freq=1.1, pivot=(shards[1][0], EC, 0.0),
                note="loose shell shards hover: translate along local X, sine 0..%+.4f m, 1.1 Hz (half a period behind the shells)" % (0.0012 * side))
        for (x, y, a) in shards:
            sh = ccw([(x - 0.0076, y - 0.0088), (x + 0.0060, y - 0.0094), (x + 0.0064, y + 0.0020), (x - 0.0006, y + 0.0100), (x - 0.0084, y + 0.0034)])
            sh = [(x + (p[0] - x) * math.cos(a) - (p[1] - y) * math.sin(a), y + (p[0] - x) * math.sin(a) + (p[1] - y) * math.cos(a)) for p in sh]
            puff(k, ccw(sh), 0.0048, NAVY, side=BLUE, d=(0.0018, 0.0006))
            k.plate(band([sh[1], sh[2]], 0.0018), 0.0048, 0.0003, 0.0, NAVY, ink=False, glow=True)
        k.end()
    # grip + pommel (small gold egg-cup with a yolk gem)
    collar(k, 0.003, 0.012, 0.0094, BRASS)
    grip_std(k, -0.086, 0.004, GUN, WRAP, BRASS)
    chev_grip(k, [-0.018 - 0.0125 * i for i in range(6)], BRASS, z=0.0106)
    collar(k, -0.094, -0.086, 0.0100, BRASS, glow=False)
    k.lathe([(-0.0940, 0.0080), (-0.0960, 0.0106), (-0.1020, 0.0112), (-0.1060, 0.0100)], [BRASS, BRASS, INK], n=12)
    g = k.lathe([(-0.0990, 0.0), (-0.1000, 0.0074), (-0.1080, 0.0090), (-0.1160, 0.0070), (-0.1220, 0.0)], [BLUE] * 4, n=12, hull=False, glow=True)
    to_gem(k, g)
    k.lathe([(-0.1060, 0.0101), (-0.1068, 0.0108), (-0.1082, 0.0106)], [BRASS, INK], n=12)
    fx = dfx((0, 0.064, T(0.15) + 0.0007), (0, 0.178, T(0.86) + 0.0007), ew=W(0.1), ey=0.056,
             extra={"Core": (0, EC, 0.0078), "Crack": (0, EC), "ShellTop": (-0.014, EC, 0.0088), "ShellBot": (0.014, EC, 0.0088), "Shards": (-0.035, EC), "Pommel": (0, -0.110)})
    return finishDS(k, fx)

# ===================== 3. DRAGONFIRE (experiment: energy blade): the blade is a jet of violet dragon fire around a steel spike
# (blade + grip of the liked «Breath» concept); centre = a white-hot fire core in a two-ring gold gyroscope. =====================
def build_fire():
    k = KitDS("Dragon_Fire", "dfire")
    y0, L = 0.040, 0.160
    path = lambda t: (0.0, y0 + L * t)
    W0 = lambda t: 0.0072 * (1 - t ** 1.2) + 0.0002
    T = lambda t: 0.0036 * (1 - t) ** 0.5 + 0.0004
    cblade(k, path, [0, .08, .2, .35, .5, .65, .8, .9, 1], W0, W0, T, edge=STEEL, face=NAVY, inlay=BRASS)
    Wf = lambda t: (0.0190 * (1 - t ** 1.25) * (0.55 + 0.45 * sm(t / 0.16)) * (0.80 + 0.32 * abs(math.sin(7 * math.pi * t)) ** 2 * (1 - t))) + 0.0003
    ts = [i / 30 for i in range(31)]
    k.blade(path, ts, lambda t: asec(Wf(t), Wf(t), T(t) * 0.55 + 0.0008), hull=False, glow=True)
    for s in (1, -1):
        for (y, Lt, a) in ((0.060, 0.026, 0.75), (0.086, 0.024, 0.70), (0.112, 0.021, 0.65), (0.138, 0.016, 0.6)):
            w = Wf((y - y0) / L)
            b = (s * w * 0.8, y); tp = (s * (w * 0.8 + Lt * math.sin(a)), y - Lt * math.cos(a) * 0.6)
            k.slab(leaf_poly(b, tp, 0.0068, bend=-0.25 * s, n=7)[0], 0.0010, 0.0, BLUE, hull=False, glow=True, ink=False)
    core = k.blade(path, ts[:-3] + [0.92], lambda t: asec(Wf(t) * 0.16 + 0.0005, Wf(t) * 0.16 + 0.0005, T(t) + 0.0004), hull=False, glow=True)
    to_gem(k, core)
    # fire core + gyroscope
    sphere(k, GC, 0.0122, n=14, rings=7, gem=True)
    collar(k, 0.004, 0.024, 0.0062, BRASS)
    k.begin("RingA", anim="Spin", axis="Z", speed=70, pivot=(0.0, GC, 0.0),
            note="outer gold gyro ring in the blade plane turns 70 deg/s about local Z (4 fire nodes show the turn); x4 on throw")
    k.ring(0.0, GC, 0.0236, 0.0198, 0.0020, 0.0006, BRASS, n=36)
    k.ring(0.0, GC, 0.0220, 0.0214, 0.0021, 0.0, NAVY, n=36, ink=False, hull=False)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        k.gem(0.0217 * math.cos(a), GC + 0.0217 * math.sin(a), 0.0015, 0.0020, h=0.0011, n=6, bezel=BRASS, bezel_w=0.0006)
    k.end()
    k.begin("RingB", anim="Spin", axis="Y", speed=110, pivot=(0.0, GC, 0.0),
            note="cross gyro ring (perpendicular to the blade) turns 110 deg/s about local Y (the knife axis); x3 on throw")
    s0 = snap(k)
    k.ring(0.0, 0.0, 0.0276, 0.0246, 0.0019, 0.0006, BRASS, n=36)
    for x in (0.0261, -0.0261): sphere(k, 0.0, 0.0024, n=8, rings=4, cx=x, gem=True, rzk=1.0)
    xform_since(k, s0, Matrix.Translation((0, GC, 0)) @ Matrix.Diagonal((1, 1, 1 / FAT, 1)) @ Matrix.Rotation(math.pi / 2, 4, 'X'))
    k.end()
    # grip (as «Breath»): gunmetal core, violet wraps, gold chevron scales, curled spade tail
    grip_std(k, -0.086, 0.004, GUN, NAVY, BRASS)
    chev_grip(k, [-0.008 - 0.013 * i for i in range(6)], BRASS, hw=0.0110, z=0.0108)
    tail = [(0.0, -0.086), (0.006, -0.100), (0.016, -0.106), (0.024, -0.098)]
    taper_strip(k, tail, 0.0110, 0.0060, 0.0050, GUN)
    k.slab(ccw([(0.020, -0.096), (0.034, -0.090), (0.036, -0.080), (0.026, -0.086), (0.024, -0.076), (0.018, -0.090)]), 0.0042, 0.0007, RED)
    k.plate(ccw([(0.022, -0.094), (0.032, -0.090), (0.026, -0.088)]), 0.0044, 0.0004, 0.0, BLUE, ink=False, glow=True)
    fx = dfx((0, 0.044, 0.0), (0, 0.176, 0.0), ew=Wf(0.1), ey=0.056,
             extra={"Core": (0, GC, 0.0), "Flame": (0, 0.110, 0.0), "Tail": (0.030, -0.088)})
    return finishDS(k, fx)

# ===================== 4. FLAMING PEARL (eastern dragon's pearl): a glowing pearl in a spinning wheel of gold-vermilion flames;
# azure lacquer blade with gold scale chevrons and a fire line, crimson silk grip. =====================
def build_pearl():
    k = KitDS("Dragon_Pearl", "dpearl")
    path = lambda t: (0.0, 0.040 + 0.160 * t)
    W = lambda t: (0.0112 + 0.0040 * sm(t / 0.62)) * (1 - sm((t - 0.66) / 0.34)) ** 0.85 + 0.0002
    T = lambda t: 0.0044 * (1 - t) ** 0.5 + 0.0004
    ts = [0, .06, .14, .24, .36, .48, .58, .66, .74, .82, .89, .95, .985, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=BLUE, inlay=BRASS)
    for i in range(6):
        y = 0.072 + 0.0170 * i; t = (y - 0.040) / 0.160; w = W(t) * 0.62
        k.ribbon([(-w, y - 0.002), (-w * 0.5, y + 0.0035), (0.0, y + 0.0060), (w * 0.5, y + 0.0035), (w, y - 0.002)], 0.0017, T(t) * 0.90, 0.0003, BRASS)
    k.gline(path, [0.12, 0.3, 0.5, 0.7, 0.84], lambda t: 0.0011, lambda t: T(t) + 0.0007)
    # pearl + mount
    sphere(k, GC, 0.0136, n=16, rings=8, gem=True)
    collar(k, 0.003, 0.022, 0.0064, BRASS)
    k.begin("Flames", anim="Spin", axis="Z", speed=40, pivot=(0.0, GC, 0.0),
            note="wheel of 8 vermilion-gold flame tongues around the pearl turns 40 deg/s about local Z (counter-clockwise in the side view); x4 on throw, flames flicker via Neon")
    k.ring(0.0, GC, 0.0174, 0.0139, 0.0034, 0.0007, BRASS, n=32)
    for i in range(8):
        a = i * math.pi / 4 + 0.2
        b = (0.0160 * math.cos(a), GC + 0.0160 * math.sin(a)); tp = (0.0410 * math.cos(a + 0.62), GC + 0.0410 * math.sin(a + 0.62))
        fp, mid = leaf_poly(b, tp, 0.0128, bend=0.20, n=7)
        k.slab(fp, 0.0028, 0.0007, RED, side=BRASS)
        b2 = (0.0172 * math.cos(a + 0.03), GC + 0.0172 * math.sin(a + 0.03)); t2 = (0.0360 * math.cos(a + 0.52), GC + 0.0360 * math.sin(a + 0.52))
        k.plate(leaf_poly(b2, t2, 0.0060, bend=0.20, n=6)[0], 0.0028, 0.0004, 0.0, NAVY, ink=False, glow=True)
    k.end()
    # grip: azure core, crimson silk wraps, gold rings; pommel: gold flame finial with a small pearl
    grip_std(k, -0.086, 0.004, NAVY, WRAP, BRASS)
    for y in (-0.030, -0.058): k.tube(y, y + 0.0030, 0.0116, 0.0104, BRASS, n=12, ch=0.0006)
    collar(k, -0.094, -0.086, 0.0100, BRASS, glow=False)
    for (a, L_) in ((0.0, 0.026), (0.55, 0.019), (-0.55, 0.019)):
        b = (0.0, -0.096); tp = (L_ * math.sin(a), -0.096 - L_ * math.cos(a))
        k.slab(leaf_poly(b, tp, 0.0090, bend=0.22 * (1 if a >= 0 else -1), n=7)[0], 0.0034, 0.0007, BRASS)
    sphere(k, -0.1000, 0.0058, n=12, rings=6, gem=True)
    fx = dfx((0, 0.060, T(0.12) + 0.0007), (0, 0.174, T(0.84) + 0.0007), ew=W(0.1), ey=0.056,
             extra={"Pearl": (0, GC, 0.0136), "FlameRing": (0, GC + 0.041), "Pommel": (0, -0.110)})
    return finishDS(k, fx)

# ===================== 5. DRAGON RUNE (experiment: floating segmented blade): the blade is three rune-stone shards hovering on a
# cyan energy beam; centre = a hexagonal basalt runestone with the glowing dragon rune, spinning about the knife axis. =====================
RC = 0.030
def rune_P(u, v): return (-v, RC + u)
def build_rune():
    k = KitDS("Dragon_Rune", "drune")
    Wb = lambda y: 0.0142 * (1 - (y - 0.058) / 0.142) ** 0.85 + 0.0010 * math.sin(math.pi * (y - 0.058) / 0.142)
    SL = 0.0060
    segs = [(0.060, 0.100), (0.106, 0.146), (0.152, 0.200)]
    k.slab(band([(0, 0.054), (0, 0.192)], 0.0038), 0.0013, 0.0, glow=True, hull=False, ink=False)     # energy beam (shows in the gaps)
    for i, (ya, yb) in enumerate(segs):
        tip = i == 2
        # slanted cuts: y_cut(x) = yc + SL * (-x / w) / 2  (higher on the -X / top side)
        R = [(Wb(ya), ya - SL / 2)] + [(Wb(y), y) for y in lin(ya, yb, 4)[1:-1]] + ([] if tip else [(Wb(yb), yb - SL / 2)])
        Lf = [(-Wb(ya), ya + SL / 2)] + [(-Wb(y), y) for y in lin(ya, yb, 4)[1:-1]] + ([] if tip else [(-Wb(yb), yb + SL / 2)])
        poly = ccw(R + ([(0.0, 0.200)] if tip else []) + Lf[::-1])
        nm = ["Seg1", "Seg2", None][i]
        if nm:
            k.begin(nm, anim="Float", axis="X", amp=0.0009 * (1 if i == 0 else -1), freq=1.3, pivot=(0.0, 0.5 * (ya + yb), 0.0),
                    note="rune shard hovers across the beam: translate along local X, sine 0..%+.4f m, 1.3 Hz (Seg1 and Seg2 in opposite phase -> rippling blade; tip shard is fixed)" % (0.0009 * (1 if i == 0 else -1)))
        k.slab(poly, 0.0034, 0.0009, STEEL)
        k.plate(inset(poly, 0.0026), 0.0034, 0.0006, 0.0004, NAVY)
        zf = 0.0041; ym = 0.5 * (ya + yb) + (0.004 if tip else 0.0); hh = 0.0105 if not tip else 0.0090; sx = min(0.0038, Wb(ym + hh) * 0.75)
        zz = [(sx, ym - hh), (-sx, ym - hh * 0.25), (sx, ym + hh * 0.25), (-sx, ym + hh)]     # sowilo rune (zigzag)
        k.plate(band(zz, 0.0036), zf, 0.0003, 0.0002, GUN, ink=False)
        glow_line(k, zz, 0.0019, zf + 0.0004)
        if nm: k.end()
    # axle through the runestone + collar
    k.lathe([(0.000, 0.0040), (0.0008, 0.0050), (0.0580, 0.0050), (0.0610, 0.0030)], [INK, BRASS, INK], n=10)
    collar(k, -0.004, 0.0035, 0.0094, BRASS)
    k.begin("Stone", anim="Spin", axis="Y", speed=60, pivot=(0.0, RC, 0.0),
            note="hexagonal runestone turns 60 deg/s about local Y (the knife axis), showing its rune face front/back; x3 on throw")
    hx = hexpoly(0.0, RC, 0.0270)
    k.slab(hx, 0.0060, 0.0011, GUN, side=STEEL)
    k.plate(inset(hx, 0.0030), 0.0060, 0.0006, 0.0004, NAVY)
    for (x, y) in inset(hx, 0.0034):
        if abs(x) > 0.012: k.gem(x, y, 0.0021, 0.0066, h=0.0012, n=6, bezel=BRASS, bezel_w=0.0007)
        else: k.disc(x, y, 0.0016, 0.0066, 0.0006, 0.0003, BRASS, n=8)
    strokes = [[(-0.0105, -0.0130), (-0.0105, 0.0130)], [(0.0105, -0.0130), (0.0105, 0.0130)],
               [(-0.0105, 0.0130), (0.0105, -0.0130)], [(-0.0105, -0.0130), (0.0105, 0.0130)]]
    for st in strokes:
        pts = [rune_P(*p) for p in st]
        k.plate(band(pts, 0.0040), 0.0066, 0.0003, 0.0002, GUN, ink=False)
        glow_line(k, pts, 0.0022, 0.0070)
    k.end()
    # grip: basalt core, dark leather wraps, bronze bands; pommel: small hex runestone with a violet gem
    grip_std(k, -0.086, -0.004, GUN, WRAP, BRASS)
    for y in (-0.020, -0.066): k.tube(y, y + 0.0028, 0.0116, 0.0104, BRASS, n=12, ch=0.0006)
    collar(k, -0.094, -0.086, 0.0098, BRASS, glow=False)
    hp = hexpoly(0.0, -0.104, 0.0120)
    k.slab(hp, 0.0052, 0.0009, GUN, side=STEEL)
    k.plate(inset(hp, 0.0022), 0.0052, 0.0005, 0.0004, NAVY)
    k.gem(0.0, -0.104, 0.0042, 0.0057, h=0.0018, n=8, a0=math.pi / 8)
    fx = dfx((0, 0.056, 0.0), (0, 0.192, 0.0), ew=Wb(0.062), ey=0.062,
             extra={"Stone": (0, RC, 0.0070), "Beam1": (0, 0.103), "Beam2": (0, 0.149), "Pommel": (0, -0.104)})
    return finishDS(k, fx)

BUILDERS = {"Dragon_Heart": build_heart, "Dragon_Egg": build_egg, "Dragon_Fire": build_fire, "Dragon_Pearl": build_pearl, "Dragon_Rune": build_rune}
NAMES = {"Dragon_Heart": "1_heart", "Dragon_Egg": "2_egg", "Dragon_Fire": "3_fire", "Dragon_Pearl": "4_pearl", "Dragon_Rune": "5_rune"}
