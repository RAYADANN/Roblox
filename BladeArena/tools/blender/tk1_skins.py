# 5 skins for K Tanto v5. Units m, +Y = towards tip, X = width (+X = edge = bottom in side view, -X = spine = top), Z = thickness (x FAT in finishT).
# Anchors as Knife_K v5: blade y 0.036..0.206, Grip (0,-0.052), Tip (-0.010,0.206), Trail y -0.125. exec() after tk1_lib.py
import bpy, math
from mathutils import Vector, Matrix

def ell(cx, cy, rx, ry, ang=0.0, n=12):
    ca, sa = math.cos(ang), math.sin(ang); pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * ca - y * sa, cy + x * sa + y * ca))
    return pts
# ---- per-skin blade profiles (Daniil: the blade shape must change too). Tip stays at (TIPK, 0.206); no serrations.
def sm(x): x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)
def kiss(ue0, us0, tk=TKK):
    """wrap body profiles ue0/us0 (t<tk) with the tanto kissaki: straight cut from (ue0(tk), us0(tk)) to the tip."""
    def ue(t):
        if t < tk: return ue0(t)
        return ue0(tk) + (TIPK - ue0(tk)) * (t - tk) / (1 - tk)
    def us(t):
        if t < tk: return us0(t)
        return us0(tk) + (TIPK - us0(tk)) * ((t - tk) / (1 - tk)) ** 3
    return ue, us
# Lantern: edge swells into a round lantern belly
ue_lan, us_lan = kiss(lambda t: 0.0125 + 0.0052 * math.sin(math.pi * min(1.0, t / 0.84)) ** 1.4, lambda t: -0.0115)
# Ink: a brush stroke — wide loaded root, sweeping and thinning to the tip, spine arcs like a flick of the brush
ue_ink, us_ink = kiss(lambda t: 0.0170 - 0.0070 * t ** 0.8, lambda t: -0.0118 - 0.0034 * math.sin(math.pi * t / 0.84) ** 1.2 + 0.0010 * t)
# Bamboo: three stepped bamboo segments (no teeth — two smooth steps), each narrower toward the tip
def _step(t, a, b, c):
    return a + (b - a) * sm((t - 0.29) / 0.025) + (c - b) * sm((t - 0.59) / 0.025)
ue_pan, us_pan = kiss(lambda t: _step(t, 0.0150, 0.0132, 0.0116), lambda t: _step(t, -0.0128, -0.0117, -0.0106))
TS_PAN = [0, .06, .14, .22, .285, .29, .315, .34, .44, .54, .585, .59, .615, .64, .72, .79, .835, .845, .88, .92, .96, .985, 1]
# Furin: slim glass blade bent by the wind (sori), slightly flared at the bell
_o = lambda t: 0.0040 * math.sin(math.pi * min(1.0, t / 0.84))
ue_fur, us_fur = kiss(lambda t: 0.0112 + 0.0030 * (1 - sm(t / 0.25)) + _o(t), lambda t: -0.0108 + _o(t))
# Sensu: reverse taper — narrow at the root, opening wide toward the kissaki like a fan
ue_sen, us_sen = kiss(lambda t: 0.0098 + 0.0060 * sm(t / 0.84), lambda t: -0.0100 - 0.0040 * sm(t / 0.84))
TS_FINE = [0, .06, .12, .18, .24, .30, .36, .42, .48, .54, .60, .66, .72, .78, .835, .845, .88, .92, .96, .985, 1]

def tanto_kissaki(k, b, mat=WHITE, line=BRASS):
    p, zf = b.path, b.zf
    k.strip(p, [0.846, 0.87, 0.9, 0.93, 0.955], b.lo, b.hi, zf, mat=mat, h=0.0003)
    k.strip(p, [0.832, 0.846], lambda t: b.lo(0.83) - 0.0002, lambda t: b.hi(0.83) + 0.0002, zf, mat=line, h=0.0005)

# ===================== 1. LANTERN — summer lantern festival: red ribbed chochin guard with a lit window and a wooden yoke
# with tassels, string of glowing lanterns along the blade over a night-sky band, cord-wrapped wooden pole grip,
# small lantern pommel; ANIM: swinging tassel, two sky lanterns floating above the blade =====================
def mini_lantern(k, x, y, s, z):
    k.plate(ell(x, y, s * 1.25, s, 0.0, 10), z, 0.0004, 0.0003, RED)
    k.plate(ell(x, y, s * 0.80, s * 0.62, 0.0, 8), z + 0.0004, 0.0003, 0.0, NAVY, ink=False, glow=True)
    for dx in (-1.25, 1.25):
        k.plate(band([(x + dx * s, y - s * 0.55), (x + dx * s, y + s * 0.55)], s * 0.45), z + 0.0001, 0.0004, 0.0, GUN, ink=False)
def build_lantern():
    k = KitTK("Tanto_Lantern", "lantern")
    b = kblade(k, ue=ue_lan, us=us_lan, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN, ts=TS_FINE)
    p, zf, c = b.path, b.zf, ctr(b)
    tanto_kissaki(k, b, mat=BRASS, line=RED)
    k.stadstrip(p, 0.04, 0.80, lambda t: b.lo(t) + 0.0042, 0.0036, zf, mat=NAVY, h=0.0003, n=7, cap=0.05)
    # string of lights: sagging cord + three hanging lanterns
    spans = [(0.06, 0.30), (0.30, 0.54), (0.54, 0.78)]
    def sag(t):
        for a_, b_ in spans:
            if a_ <= t <= b_: return b.lo(t) + 0.0016 + 0.0026 * math.sin(math.pi * (t - a_) / (b_ - a_))
        return b.lo(t) + 0.0016
    kseg(k, b, [(sag(t), t) for t in dense(0.06, 0.78, 8)], 0.0006, GUN, lift=0.0003)
    for (a_, b_) in spans:
        t = 0.5 * (a_ + b_); mini_lantern(k, sag(t) + 0.0030, Yk(t), 0.0021, zf(t) + 0.0003)
    # warm hamon glow near the edge
    k.stadstrip(p, 0.05, 0.81, lambda t: b.hi(t) - 0.0016, 0.0012, zf, mat=RED, h=0.0004, n=7, cap=0.06)
    k.stadstrip(p, 0.06, 0.80, lambda t: b.hi(t) - 0.0016, 0.0005, lambda t: zf(t) + 0.0004, h=0.0006, glow=True, ink=False, n=7, cap=0.06)
    # chochin lantern guard: ribbed red paper body between black caps
    R = lambda y: 0.0062 + 0.0178 * math.sqrt(max(0.0, 1 - ((y - 0.0190) / 0.0240) ** 2))
    prof = [(-0.0078, 0.0082), (-0.0058, 0.0112), (-0.0040, 0.0116)]; mats = [GUN, INK]
    ys = []
    for i in range(7):
        ya = -0.0026 + i * 0.0062; ys += [ya, ya + 0.0055]
    for i, y in enumerate(ys):
        prof.append((y, R(y))); mats.append(INK if i == 0 else (RED if i % 2 == 1 else INK))
    prof += [(0.0418, 0.0116), (0.0438, 0.0112), (0.0466, 0.0082)]; mats += [INK, GUN, INK]
    k.lathe(prof, mats[:len(prof) - 1], n=14, rzk=0.80)
    zL = 0.80 * R(0.019)
    k.disc(0.0, 0.0190, 0.0094, zL - 0.0012, 0.0008, 0.0003, WHITE, n=12)
    k.disc(0.0, 0.0190, 0.0074, zL - 0.0004, 0.0004, 0.0, NAVY, n=12, ink=False, glow=True)
    k.gem(0.0, 0.0190, 0.0034, zL + 0.0002, h=0.0018, n=8, bezel=RED, bezel_w=0.0010)
    # wooden yoke through the lantern top with brass caps and red tassels hanging toward the grip
    YY = 0.0490
    k.xtube(-0.0420, 0.0420, YY, 0.0030, WRAP, n=8)
    for s in (1, -1):
        k.xtube(s * 0.0420 - (0.0036 if s > 0 else 0.0), s * 0.0420 + (0.0 if s > 0 else 0.0036), YY, 0.0038, BRASS, n=8)
        x = s * 0.0365
        k.bandslab([(x, YY - 0.0020), (x, YY - 0.0100)], 0.0018, 0.0012, 0.0004, RED)
        k.slab(circle(x, YY - 0.0112, 0.0032, 8), 0.0024, 0.0006, BRASS)
        k.slab(ccw([(x - 0.0026, YY - 0.0140), (x + 0.0026, YY - 0.0140), (x + 0.0046, YY - 0.0290), (x - 0.0046, YY - 0.0290)]), 0.0020, 0.0006, RED)
        for dx in (-0.0020, 0.0020):
            k.ribbon([(x + dx * 0.6, YY - 0.0150), (x + dx * 1.4, YY - 0.0280)], 0.0006, 0.0020, 0.0002, GUN)
    # wooden pole grip with red cord wrap, brass ferrules, glow ring
    k.tube(-0.1080, -0.0030, 0.0094, 0.0070, WRAP, n=10, ch=0.0007)
    k.helix(-0.1020, -0.0110, 4.5, 0.0093, 0.0069, 0.0017, a0=0.0, mats=[RED] * 4, n=4, spt=6)
    for (y0_, y1_) in ((-0.1110, -0.1030), (-0.0090, -0.0020)):
        k.tube(y0_, y1_, 0.0106, 0.0079, BRASS, n=10, ch=0.0007)
    k.tube(-0.0570, -0.0545, 0.0104, 0.0078, n=10, ink=False, glow=True, hull=False)
    # small lantern pommel
    k.lathe([(-0.1105, 0.0078), (-0.1125, 0.0100), (-0.1150, 0.0120), (-0.1185, 0.0130), (-0.1220, 0.0124), (-0.1248, 0.0104), (-0.1268, 0.0078), (-0.1285, 0.0050)],
            [GUN, INK, RED, INK, RED, INK, GUN], n=14, rzk=0.80)
    k.tube(-0.1190, -0.1180, 0.0132, 0.0106, n=14, ink=False, glow=True, hull=False)
    # ---- ANIM 1: tassel swings under the pommel lantern
    TP = (0.0, -0.1285)
    k.begin("Tassel", anim="Sway", axis="Z", amp=14, freq=0.9, pivot=(TP[0], TP[1], 0.0),
            note="red tassel: sine +-14 deg about local Z, 0.9 Hz; optional: kick +25 deg on throw")
    k.bandslab([(0.0, TP[1]), (0.0, TP[1] - 0.0060)], 0.0016, 0.0012, 0.0004, RED)
    k.slab(circle(0.0, TP[1] - 0.0068, 0.0026, 8), 0.0022, 0.0006, BRASS)
    k.slab(ccw([(-0.0022, TP[1] - 0.0090), (0.0022, TP[1] - 0.0090), (0.0036, TP[1] - 0.0180), (-0.0036, TP[1] - 0.0180)]), 0.0018, 0.0006, RED)
    for dx in (-0.0018, 0.0, 0.0018):
        k.ribbon([(dx * 0.6, TP[1] - 0.0096), (dx * 1.4, TP[1] - 0.0176)], 0.0005, 0.0018, 0.0002, GUN)
    k.end()
    # ---- ANIM 2: two paper sky lanterns float above the spine
    SL = [(-0.0360, 0.1000, 1.7), (-0.0300, 0.1620, 1.3)]
    k.begin("SkyLanterns", anim="Float", axis="X", amp=0.0030, freq=0.5, pivot=(-0.0280, 0.1320, 0.0),
            note="two sky lanterns bob up/down (local X = up/down in side view): sine +-3 mm, 0.5 Hz; optional: the two out of phase")
    for (x, y, s) in SL:
        poly = ccw([(x - 0.0052 * s, y - 0.0036 * s), (x - 0.0052 * s, y + 0.0036 * s), (x + 0.0046 * s, y + 0.0027 * s), (x + 0.0046 * s, y - 0.0027 * s)])
        k.slab(poly, 0.0030 * s, 0.0006, WHITE)
        k.plate(inset(poly, 0.0011 * s), 0.0030 * s, 0.0003, 0.0, BLUE, ink=False, glow=True)
        for dy in (-0.0012, 0.0012):
            k.ribbon([(x - 0.0050 * s, y + dy * s), (x + 0.0044 * s, y + dy * s * 0.8)], 0.0005, 0.0030 * s + 0.0003, 0.0002, WRAP)
        k.plate(band([(x + 0.0046 * s, y - 0.0028 * s), (x + 0.0046 * s, y + 0.0028 * s)], 0.0010), 0.0030 * s, 0.0004, 0.0, GUN, ink=False)
        k.disc(x + 0.0056 * s, y, 0.0013 * s, 0.0010, 0.0006, 0.0, NAVY, n=6, ink=False, glow=True)
    k.end()
    return finishTK(k, kfx(b, extra={"Lantern": (0.0, 0.0190, zL), "Pommel": (0.0, -0.1190, 0.0), "Tassel": (0.0, -0.1420, 0.0),
                                    "SkyA": (SL[0][0], SL[0][1], 0.0), "SkyB": (SL[1][0], SL[1][1], 0.0), "YokeA": (0.0420, 0.0490, 0.0), "YokeB": (-0.0420, 0.0490, 0.0)}))

# ===================== 2. INK — sumi-e calligraphy: rice-paper blade with one bold dry-brush stroke along the spine, ink-dipped tip,
# vermilion hanko seal, ink-splash guard with flying droplets, black-lacquer brush handle, brush-tuft pommel;
# ANIM: swelling ink drop on the tuft, ink droplets floating around the splash =====================
def build_ink():
    k = KitTK("Tanto_Ink", "ink")
    b = kblade(k, ue=ue_ink, us=us_ink, face=WHITE, spine=GUN, edge=STEEL, sedge=GUN, ts=TS_FINE)
    p, zf, c = b.path, b.zf, ctr(b)
    k.strip(p, [0.846, 0.87, 0.9, 0.93, 0.96, 0.985, 1.0], b.lo, b.hi, zf, mat=GUN, h=0.0003)
    k.strip(p, [0.80, 0.815, 0.832, 0.846], b.lo, lambda t: b.lo(t) + (b.hi(t) - b.lo(t)) * (0.35 + 6.0 * (t - 0.80)), zf, mat=GUN, h=0.0003)
    # bold brush stroke along the spine: wide at the root, thinning, wobbling
    ws = lambda t: (0.0082 * (1 - 0.70 * t) + 0.0006 * math.sin(17 * t)) * min(1.0, 0.45 + 12 * t)
    ts = dense(0.0, 0.70, 18)
    k.strip(p, ts, lambda t: b.lo(t) - 0.0002, lambda t: b.lo(t) + ws(t), zf, mat=GUN, h=0.0004)
    for dx, t1 in ((0.0006, 0.86), (0.0022, 0.80), (0.0036, 0.76)):
        kseg(k, b, [(b.lo(0.66) + dx, 0.66), (b.lo(0.73) + dx * 0.9, 0.73), (b.lo(t1) + dx * 0.7, t1)], 0.0009, GUN, lift=0.0004)
    for (t, dx, r) in ((0.26, 0.0062, 0.0009), (0.33, 0.0051, 0.0006), (0.47, 0.0046, 0.0010), (0.55, 0.0068, 0.0005), (0.12, 0.0098, 0.0007)):
        k.disc(b.lo(t) + dx, Yk(t), r, zf(t) + 0.0001, 0.0003, 0.0, GUN, n=7, ink=False)
    # vermilion hanko seal with pale glyph strokes
    sx, sy = b.hi(0.16) - 0.0036, Yk(0.16)
    k.plate(ccw([(sx - 0.0032, sy - 0.0036), (sx + 0.0032, sy - 0.0036), (sx + 0.0032, sy + 0.0036), (sx - 0.0032, sy + 0.0036)]), zf(0.16), 0.0005, 0.0003, RED)
    for pts in (((sx - 0.0016, sy - 0.0018), (sx - 0.0016, sy + 0.0018)), ((sx - 0.0016, sy + 0.0004), (sx + 0.0016, sy + 0.0004)),
                ((sx + 0.0012, sy - 0.0018), (sx + 0.0002, sy - 0.0004), (sx + 0.0014, sy + 0.0018))):
        k.ribbon(list(pts), 0.0006, zf(0.16) + 0.0005, 0.0002, WHITE)
    # vermilion glow line in the edge zone
    k.stadstrip(p, 0.24, 0.80, lambda t: b.hi(t) - 0.0015, 0.0005, lambda t: zf(t) + 0.0002, h=0.0005, glow=True, ink=False, n=6, cap=0.08)
    # ink-splash guard: irregular blob with long splash arms + flying droplets
    C = (0.0, 0.0225)
    blobs = [(0.0, C[1], 0.0140), (0.0150, C[1] + 0.0030, 0.0080), (0.0255, C[1] + 0.0050, 0.0064), (0.0335, C[1] + 0.0066, 0.0048),
             (-0.0150, C[1] - 0.0025, 0.0085), (-0.0265, C[1] - 0.0045, 0.0066), (-0.0350, C[1] - 0.0064, 0.0050),
             (0.0110, C[1] - 0.0110, 0.0068), (-0.0105, C[1] + 0.0115, 0.0066), (0.0060, C[1] + 0.0150, 0.0052), (-0.0050, C[1] - 0.0155, 0.0050)]
    V = cloud_poly(0.0, C[1], blobs, n=44)
    k.slab(V, 0.0052, 0.0008, GUN)
    for pts in (((-0.0150, 0.0300), (-0.0080, 0.0335), (0.0000, 0.0340)), ((0.0060, 0.0110), (0.0140, 0.0125))):
        k.ribbon(list(pts), 0.0012, 0.0052, 0.0002, BLUE)
    for (x, y, r) in ((0.0410, C[1] + 0.0080, 0.0024), (0.0455, C[1] + 0.0100, 0.0014), (-0.0425, C[1] - 0.0080, 0.0026), (-0.0478, C[1] - 0.0098, 0.0015), (0.0230, C[1] - 0.0150, 0.0018)):
        k.slab(circle(x, y, r, 8), 0.0026, 0.0005, GUN)
    k.gem(0.0, C[1], 0.0040, 0.0052, h=0.0020, n=4, a0=math.pi / 4, bezel=RED, bezel_w=0.0014)
    # black-lacquer brush handle with gold bands, gold engraved line
    k.tube(-0.1040, 0.0000, 0.0088, 0.0066, WRAP, n=10, ch=0.0007)
    for (y0_, y1_) in ((-0.0080, -0.0040), (-0.0410, -0.0385), (-0.0980, -0.0940)):
        k.tube(y0_, y1_, 0.0094, 0.0071, BRASS, n=10, ch=0.0005)
    k.tube(-0.0700, -0.0680, 0.0092, 0.0070, n=10, ink=False, glow=True, hull=False)
    k.plate(band([(0.0, -0.0360), (0.0, -0.0080)], 0.0010), 0.0066, 0.0003, 0.0, BRASS, ink=False)
    # brush ferrule + tuft (white base, ink-dipped point)
    k.lathe([(-0.1035, 0.0090), (-0.1045, 0.0100), (-0.1110, 0.0104), (-0.1120, 0.0096)], [INK, BRASS, INK], n=12)
    k.lathe([(-0.1118, 0.0096), (-0.1150, 0.0118), (-0.1180, 0.0126), (-0.1212, 0.0118), (-0.1250, 0.0094), (-0.1290, 0.0060), (-0.1325, 0.0026), (-0.1348, 0.0)],
            [WHITE, WHITE, GUN, GUN, GUN, GUN, GUN], n=12, rzk=0.80)
    for a in (-0.35, 0.35):
        k.ribbon([(0.0086 * math.sin(a) * 1.4, -0.1190), (0.0040 * math.sin(a) * 1.4, -0.1290)], 0.0006, 0.0092 * 0.80, 0.0002, BLUE)
    # ---- ANIM 1: ink drop swelling at the tuft point
    DP = (0.0, -0.1346)
    k.begin("Drop", anim="Pulse", amp=0.15, freq=0.7, pivot=(DP[0], DP[1], 0.0),
            note="ink drop: uniform scale 1.00 -> 1.15 -> 1.00 (sine 0.7 Hz) about its root; optional: on throw scale to 0 and back")
    dd = [(0.0, DP[1] + 0.0004), (0.0016, DP[1] - 0.0022), (0.0026, DP[1] - 0.0052), (0.0018, DP[1] - 0.0074), (0.0, DP[1] - 0.0082),
          (-0.0018, DP[1] - 0.0074), (-0.0026, DP[1] - 0.0052), (-0.0016, DP[1] - 0.0022)]
    k.slab(ccw(dd), 0.0020, 0.0006, GUN)
    k.plate(ccw([(-0.0012, DP[1] - 0.0045), (-0.0004, DP[1] - 0.0040), (-0.0004, DP[1] - 0.0062), (-0.0012, DP[1] - 0.0060)]), 0.0020, 0.0002, 0.0, STEEL, ink=False)
    k.end()
    # ---- ANIM 2: ink droplets floating around the splash
    k.begin("Splatter", anim="Float", axis="Y", amp=0.0025, freq=0.6, pivot=(0.0, 0.0225, 0.0),
            note="4 ink droplets drift along local Y: sine +-2.5 mm, 0.6 Hz; optional: burst outward x1.3 on hit")
    for (x, y, r) in ((-0.0330, 0.0420, 0.0024), (0.0360, 0.0440, 0.0020), (-0.0240, 0.0520, 0.0014), (0.0420, 0.0060, 0.0016)):
        k.slab(circle(x, y, r, 8), 0.0022, 0.0005, GUN)
        k.plate(circle(x - r * 0.35, y + r * 0.35, r * 0.35, 5), 0.0022, 0.0002, 0.0, STEEL, ink=False)
    k.end()
    return finishTK(k, kfx(b, ea=0.24, eb=0.80, ec=lambda t: b.hi(t) - 0.0015, extra={"Splash": (0.0, C[1], 0.0052), "Seal": (sx, sy, zf(0.16)),
                                                                                      "Brush": (0.0, -0.1250, 0.0), "Drop": (0.0, -0.1390, 0.0)}))

# ===================== 3. BAMBOO PANDA — jade bamboo blade with node rings and engraved leaves, panda head guard hugging the blade
# with its paws, bamboo-stalk grip with a sprouting leaf, cut-bamboo pommel; ANIM: bamboo sprout leaves sway =====================
def leaf(k, base, tip, W, z, mat=BLUE, vein=NAVY, slab=False, h=0.0008):
    poly, mid = leaf_poly(base, tip, W, bend=0.08, n=5)
    if slab:
        k.slab(poly, h, 0.0004, mat)
        k.ribbon(mid[1:-1], 0.0005, h, 0.0002, vein)
    else:
        k.plate(poly, z, 0.0004, 0.0003, mat)
        k.ribbon(mid[1:-1], 0.0004, z + 0.0004, 0.0002, vein)
def build_panda():
    k = KitTK("Tanto_Panda", "panda")
    b = kblade(k, ue=ue_pan, us=us_pan, face=BRASS, spine=NAVY, edge=STEEL, sedge=NAVY, ts=TS_PAN)
    p, zf, c = b.path, b.zf, ctr(b)
    tanto_kissaki(k, b, mat=WHITE, line=NAVY)
    for t in (0.30, 0.60):
        k.strip(p, [t - 0.014, t, t + 0.014], lambda t_: b.lo(t_) - 0.0003, lambda t_: b.hi(t_) + 0.0003, zf, mat=NAVY, h=0.0005)
        k.strip(p, [t - 0.003, t + 0.003], lambda t_: b.lo(t_), lambda t_: b.hi(t_), lambda t_: zf(t_) + 0.0005, mat=WHITE, h=0.0002, ink=False)
    for (t0, t1, dx) in ((0.10, 0.22, 0.0020), (0.38, 0.52, 0.0024), (0.66, 0.77, 0.0018)):
        leaf(k, (b.lo(t0) + 0.0012, Yk(t0)), (b.lo(t1) + dx + 0.0010, Yk(t1)), 0.0044, zf(t1) + 0.0001, mat=BLUE, vein=NAVY)
    k.stadstrip(p, 0.05, 0.80, lambda t: b.hi(t) - 0.0016, 0.0012, zf, mat=NAVY, h=0.0004, n=7, cap=0.06)
    k.stadstrip(p, 0.06, 0.79, lambda t: b.hi(t) - 0.0016, 0.0005, lambda t: zf(t) + 0.0004, h=0.0006, glow=True, ink=False, n=7, cap=0.06)
    # panda head guard (head-up = +Y, toward the tip): head, ears, eye patches, eyes, nose, cheeks; paws hug the blade root
    C = (0.0, 0.0140); HR = 0.0225; ZH = 0.0064
    for s in (1, -1):
        ex, ey = C[0] + s * 0.0162, C[1] + 0.0150
        k.slab(circle(ex, ey, 0.0080, 12), 0.0050, 0.0007, GUN)
        k.plate(circle(ex + s * 0.0010, ey + 0.0010, 0.0040, 8), 0.0050, 0.0004, 0.0003, RED)
    k.slab(ell(C[0], C[1], HR * 1.05, HR, 0.0, 20), ZH, 0.0009, WHITE)
    for s in (1, -1):
        k.plate(ell(C[0] + s * 0.0085, C[1] + 0.0014, 0.0050, 0.0068, s * 0.55, 10), ZH, 0.0004, 0.0003, GUN)
        k.disc(C[0] + s * 0.0078, C[1] + 0.0022, 0.0024, ZH + 0.0004, 0.0004, 0.0002, WHITE, n=8)
        k.disc(C[0] + s * 0.0075, C[1] + 0.0020, 0.0015, ZH + 0.0008, 0.0003, 0.0, GUN, n=6, ink=False)
        k.disc(C[0] + s * 0.0070, C[1] + 0.0026, 0.0005, ZH + 0.0011, 0.0002, 0.0, WHITE, n=4, ink=False)
        k.disc(C[0] + s * 0.0148, C[1] - 0.0072, 0.0030, ZH, 0.0003, 0.0, RED, n=6, ink=False)
    k.plate(ccw([(-0.0038, C[1] - 0.0042), (0.0038, C[1] - 0.0042), (0.0, C[1] - 0.0085)]), ZH, 0.0005, 0.0003, GUN)
    k.ribbon([(-0.0042, C[1] - 0.0112), (-0.0020, C[1] - 0.0125), (0.0, C[1] - 0.0100), (0.0020, C[1] - 0.0125), (0.0042, C[1] - 0.0112)], 0.0007, ZH, 0.0002, GUN)
    for s in (1, -1):
        px, py = s * 0.0160, 0.0385
        k.slab(ell(px, py, 0.0060, 0.0074, s * 0.35, 10), 0.0072, 0.0008, GUN)
        k.plate(circle(px - s * 0.0004, py - 0.0008, 0.0024, 6), 0.0072, 0.0004, 0.0, RED, ink=False)
        for j in (-1, 0, 1):
            k.plate(circle(px + s * 0.0015 * j - s * 0.0010, py + 0.0036 - abs(j) * 0.0006, 0.0010, 4), 0.0072, 0.0003, 0.0, RED, ink=False)
    # bamboo-stalk grip: three segments with node rings + a sprouting leaf
    nodes = [-0.1100, -0.0730, -0.0365, 0.0000]
    for y0_, y1_ in zip(nodes[:-1], nodes[1:]):
        k.tube(y0_ + 0.0010, y1_ - 0.0010, 0.0094, 0.0070, BLUE, n=8, ch=0.0008)
        k.plate(band([(-0.0040, y0_ + 0.0050), (-0.0040, y1_ - 0.0050)], 0.0016), 0.0070, 0.0002, 0.0, WHITE, ink=False)
    for yb in nodes:
        k.tube(yb - 0.0018, yb + 0.0018, 0.0104, 0.0078, NAVY, n=8, ch=0.0006, bulge=0.0004)
    k.tube(-0.0560, -0.0540, 0.0097, 0.0073, n=10, ink=False, glow=True, hull=False)
    k.bandslab([(0.0090, -0.0365), (0.0130, -0.0330)], 0.0014, 0.0010, 0.0003, NAVY)
    leaf(k, (0.0125, -0.0335), (0.0330, -0.0170), 0.0075, 0, mat=BLUE, vein=NAVY, slab=True)
    # cut-bamboo pommel with jade gem
    k.tube(-0.1235, -0.1110, 0.0096, 0.0071, BLUE, n=10, ch=0.0007)
    k.lathe([(-0.1233, 0.0094), (-0.1243, 0.0088), (-0.1247, 0.0040), (-0.1248, 0.0)], [INK, WRAP, WRAP], n=10)
    k.gem(0.0, -0.1175, 0.0024, 0.0071, h=0.0016, n=8, bezel=NAVY, bezel_w=0.0009)
    # ---- ANIM: sprout with three leaves sways under the pommel
    SP = (0.0, -0.1245)
    k.begin("Leaves", anim="Sway", axis="Z", amp=12, freq=0.7, pivot=(SP[0], SP[1], 0.0),
            note="bamboo sprout with 3 leaves: sine +-12 deg about local Z, 0.7 Hz (breeze); optional: shake +-20 deg on hit")
    tw = [(SP[0], SP[1]), (-0.0030, SP[1] - 0.0060), (-0.0020, SP[1] - 0.0110)]
    k.bandslab(tw, [0.0022, 0.0018, 0.0012], 0.0012, 0.0004, NAVY)
    leaf(k, (-0.0030, SP[1] - 0.0055), (-0.0190, SP[1] - 0.0135), 0.0058, 0, slab=True)
    leaf(k, (-0.0022, SP[1] - 0.0105), (0.0140, SP[1] - 0.0190), 0.0056, 0, slab=True)
    leaf(k, (-0.0020, SP[1] - 0.0110), (-0.0090, SP[1] - 0.0225), 0.0050, 0, slab=True)
    k.end()
    return finishTK(k, kfx(b, extra={"Head": (0.0, C[1], ZH), "PawA": (0.0160, 0.0385, 0.0072), "PawB": (-0.0160, 0.0385, 0.0072),
                                    "Sprout": (-0.0030, -0.1360, 0.0), "GripLeaf": (0.0200, -0.0270, 0.0)}))

# ===================== 4. FURIN — summer glass wind chime: aqua glass blade with painted water ripples, glass bell guard (blade from the
# bell's knob, grip hangs out of it like the clapper), painted red sun, cord-wrapped grip; ANIM: tanzaku paper strip swings =====================
def build_furin():
    k = KitTK("Tanto_Furin", "furin")
    b = kblade(k, ue=ue_fur, us=us_fur, face=STEEL, spine=BLUE, edge=STEEL, sedge=NAVY, ts=TS_FINE)
    p, zf, c = b.path, b.zf, ctr(b)
    tanto_kissaki(k, b, mat=WHITE, line=RED)
    k.strip(p, dense(0.03, 0.82, 6), lambda t: b.lo(t) + 0.0004, lambda t: b.lo(t) + 0.0014, zf, mat=RED, h=0.0003)
    for (x0, ph, t0, t1) in ((0.0048, 0.0, 0.06, 0.62), (0.0024, 1.6, 0.16, 0.74), (0.0000, 3.0, 0.08, 0.50)):
        wv = lambda t, x0=x0, ph=ph: b.lo(t) + x0 + 0.0014 * math.sin(2 * math.pi * 5.0 * t + ph)
        kseg(k, b, [(wv(t), t) for t in dense(t0, t1, 12)], 0.0008, BLUE, lift=0.0002)
    wg = lambda t: b.hi(t) - 0.0020 + 0.0008 * math.sin(2 * math.pi * 4.0 * t)
    kseg(k, b, [(wg(t), t) for t in dense(0.10, 0.80, 14)], 0.0007, NAVY, lift=0.0004, glow=True)
    # glass bell guard: dome around Y, knob at the blade root, open rim toward the grip
    prof = [(0.0500, 0.0001), (0.0495, 0.0034), (0.0478, 0.0052), (0.0464, 0.0072), (0.0440, 0.0136), (0.0400, 0.0190), (0.0345, 0.0232),
            (0.0300, 0.0250), (0.0255, 0.0262), (0.0185, 0.0276), (0.0125, 0.0284), (0.0085, 0.0294), (0.0068, 0.0292), (0.0064, 0.0256)]
    mats = [BRASS, BRASS, INK, WHITE, WHITE, WHITE, RED, WHITE, BLUE, WHITE, WHITE, INK, NAVY]
    k.lathe(prof, mats, n=18, rzk=0.86)
    k.tube(0.0070, 0.0082, 0.0296, 0.0256, n=18, ink=False, glow=True, hull=False)
    zS = 0.86 * 0.0258
    k.gem(0.0, 0.0255, 0.0044, zS - 0.0002, h=0.0018, n=10, bezel=BRASS, bezel_w=0.0008)
    for a in range(8):
        an = 2 * math.pi * a / 8
        k.ribbon([(0.0060 * math.cos(an), 0.0255 + 0.0060 * math.sin(an)), (0.0084 * math.cos(an), 0.0255 + 0.0084 * math.sin(an))], 0.0009, zS - 0.0006, 0.0003, RED)
    # cord-wrapped grip (navy core, aqua cord), brass collar inside the bell, glow ring
    k.tube(-0.1080, 0.0100, 0.0090, 0.0068, NAVY, n=10, ch=0.0007)
    k.helix(-0.1030, -0.0040, 5.0, 0.0090, 0.0068, 0.0016, a0=0.0, mats=[BLUE] * 4, n=4, spt=8)
    k.helix(-0.1030, -0.0040, 5.0, 0.0090, 0.0068, 0.0010, a0=math.pi, mats=[WHITE] * 4, n=4, spt=8)
    k.tube(-0.0570, -0.0550, 0.0100, 0.0076, n=10, ink=False, glow=True, hull=False)
    # brass pommel cap + hanging ring
    k.lathe([(-0.1075, 0.0094), (-0.1085, 0.0104), (-0.1150, 0.0106), (-0.1180, 0.0090), (-0.1195, 0.0050)], [INK, BRASS, BRASS, BRASS], n=12)
    k.ring(0.0, -0.1220, 0.0034, 0.0018, 0.0020, 0.0004, BRASS, n=10)
    # ---- ANIM: tanzaku paper strip on a cord swings in the breeze
    TP = (0.0, -0.1250)
    k.begin("Tanzaku", anim="Sway", axis="Z", amp=16, freq=0.9, pivot=(TP[0], TP[1], 0.0),
            note="tanzaku paper strip: sine +-16 deg about local Z, 0.9 Hz (wind chime breeze); optional: flutter faster (2 Hz) while flying")
    k.bandslab([(0.0, TP[1]), (0.0, TP[1] - 0.0055)], 0.0010, 0.0008, 0.0003, RED)
    TS = [(-0.0062, TP[1] - 0.0055), (0.0062, TP[1] - 0.0055), (0.0068, TP[1] - 0.0250), (-0.0056, TP[1] - 0.0250)]
    k.slab(ccw(TS), 0.0009, 0.0004, WRAP)
    k.plate(ccw([(-0.0062, TP[1] - 0.0055), (0.0062, TP[1] - 0.0055), (0.0062, TP[1] - 0.0085), (-0.0062, TP[1] - 0.0085)]), 0.0009, 0.0003, 0.0, RED, ink=False)
    k.plate(band([(0.0, TP[1] - 0.0105), (0.0003, TP[1] - 0.0230)], 0.0015), 0.0009, 0.0003, 0.0, NAVY, ink=False, glow=True)
    k.end()
    return finishTK(k, kfx(b, ec=wg, extra={"Bell": (0.0, 0.0300, 0.0), "Rim": (0.0, 0.0108, 0.0), "Sun": (0.0, 0.0255, zS), "Tanzaku": (0.0, -0.1400, 0.0)}))

# ===================== 5. SENSU — kabuki folding fan: indigo blade with gold wave scallops and a teal glowing wave, OPEN FAN guard
# (gold/cream pleats, teal wave band, lacquer guard sticks, rivet gem), grip = CLOSED FAN (lacquer sticks, gold fold lines, red cords),
# rivet pommel; ANIM: open fan sways (fanning), crimson silk ribbon swings =====================
def build_sensu():
    k = KitTK("Tanto_Sensu", "sensu")
    b = kblade(k, ue=ue_sen, us=us_sen, face=NAVY, spine=BRASS, edge=STEEL, sedge=GUN, ts=TS_FINE)
    p, zf, c = b.path, b.zf, ctr(b)
    tanto_kissaki(k, b, mat=WHITE, line=BRASS)
    for i, t in enumerate(dense(0.10, 0.74, 8)):
        cx, cy = b.hi(t) - 0.0002, Yk(t); r = 0.0034
        k.ribbon(arcpts(cx, cy, r, math.pi * 0.55, math.pi * 1.45, 6), 0.0006, zf(t) + 0.0001, 0.0002, BRASS)
        k.ribbon(arcpts(cx, cy, r * 0.55, math.pi * 0.62, math.pi * 1.38, 4), 0.0005, zf(t) + 0.0001, 0.0002, BRASS)
    wv = lambda t: b.lo(t) + 0.0040 + 0.0010 * math.sin(2 * math.pi * 4.5 * t)
    k.strip(p, dense(0.06, 0.80, 18), lambda t: wv(t) - 0.0013, lambda t: wv(t) + 0.0013, zf, mat=BLUE, h=0.0003)
    k.strip(p, dense(0.08, 0.78, 16), lambda t: wv(t) - 0.0005, lambda t: wv(t) + 0.0005, lambda t: zf(t) + 0.0003, mat=BLUE, h=0.0004, ink=False, glow=True)
    k.slab(ccw([(-0.0125, 0.0330), (0.0135, 0.0330), (0.0132, 0.0420), (-0.0122, 0.0420)]), 0.0056, 0.0008, BRASS)
    # ---- ANIM 1: the open fan guard sways (fanning)
    H = (0.0, 0.0110)
    k.begin("Fan", anim="Sway", axis="Z", amp=9, freq=0.6, pivot=(H[0], H[1], 0.0),
            note="open fan guard: sine +-9 deg about local Z through the rivet, 0.6 Hz (fanning); optional: snap +-20 deg on equip")
    NP = 10; A0, A1 = math.radians(-80), math.radians(80); RI, RO = 0.0115, 0.0430
    dirv = lambda a: (math.sin(a), math.cos(a))
    for i in range(NP):
        a0 = A0 + (A1 - A0) * i / NP; a1 = A0 + (A1 - A0) * (i + 1) / NP
        d0, d1 = dirv(a0), dirv(a1)
        poly = ccw([(H[0] + d0[0] * RI, H[1] + d0[1] * RI), (H[0] + d1[0] * RI, H[1] + d1[1] * RI),
                    (H[0] + d1[0] * RO, H[1] + d1[1] * RO), (H[0] + d0[0] * RO, H[1] + d0[1] * RO)])
        k.slab(poly, 0.0013 + 0.0003 * (i % 2), 0.0004, BRASS if i % 2 == 0 else WHITE)
    arc = lambda r, n=13: [(H[0] + math.sin(A0 + (A1 - A0) * j / (n - 1)) * r, H[1] + math.cos(A0 + (A1 - A0) * j / (n - 1)) * r) for j in range(n)]
    k.plate(band(arc(0.0335), 0.0060), 0.0016, 0.0003, 0.0, BLUE, ink=True)
    k.plate(band(arc(0.0335), 0.0016), 0.0019, 0.0003, 0.0, NAVY, ink=False, glow=True)
    k.plate(band(arc(0.0420), 0.0014), 0.0016, 0.0003, 0.0, RED, ink=False)
    for a in (A0 - math.radians(3), A1 + math.radians(3)):
        d = dirv(a)
        k.bandslab([(H[0] + d[0] * 0.0020, H[1] + d[1] * 0.0020), (H[0] + d[0] * 0.0448, H[1] + d[1] * 0.0448)], [0.0036, 0.0028], 0.0024, 0.0006, WRAP)
    for i in range(1, NP):
        d = dirv(A0 + (A1 - A0) * i / NP)
        k.bandslab([(H[0] + d[0] * 0.0030, H[1] + d[1] * 0.0030), (H[0] + d[0] * RI, H[1] + d[1] * RI)], 0.0014, 0.0016, 0.0004, WRAP)
    k.slab(circle(H[0], H[1], 0.0050, 12), 0.0030, 0.0006, BRASS)
    k.gem(H[0], H[1], 0.0030, 0.0030, h=0.0018, n=8, bezel=None)
    k.end()
    # grip = closed fan: lacquer outer sticks, gold fold lines, two red cord bands, glow ring
    hw = lambda y: 0.0085 + 0.0025 * (y + 0.1100) / 0.1150
    ys = [-0.1100 + 0.1150 * i / 6 for i in range(7)]
    k.slab(ccw([(hw(y), y) for y in ys] + [(-hw(y), y) for y in reversed(ys)]), 0.0064, 0.0010, WRAP)
    for f in (-0.55, 0.0, 0.55):
        k.plate(band([(f * hw(-0.1060), -0.1060), (f * hw(0.0010), 0.0010)], 0.0008), 0.0064, 0.0002, 0.0, BRASS, ink=False)
    for (ya, yb) in ((-0.0200, -0.0150), (-0.0880, -0.0830)):
        k.slab(ccw([(-hw(ya) - 0.0008, ya), (hw(ya) + 0.0008, ya), (hw(yb) + 0.0008, yb), (-hw(yb) - 0.0008, yb)]), 0.0074, 0.0006, RED)
    k.slab(ccw([(-hw(-0.0560) - 0.0005, -0.0570), (hw(-0.0560) + 0.0005, -0.0570), (hw(-0.0550) + 0.0005, -0.0550), (-hw(-0.0550) - 0.0005, -0.0550)]),
           0.0070, 0.0003, NAVY, glow=True, hull=False, ink=False)
    k.tube(0.0040, 0.0100, 0.0070, 0.0052, BRASS, n=10, ch=0.0005)
    # rivet pommel: rounded fan end + brass rivet
    k.slab(ccw(arcpts(0.0, -0.1100, 0.0085, math.pi, 2 * math.pi, 9)), 0.0064, 0.0010, WRAP)
    k.disc(0.0, -0.1120, 0.0042, 0.0064, 0.0008, 0.0004, BRASS, n=10)
    k.disc(0.0, -0.1120, 0.0018, 0.0072, 0.0004, 0.0, GUN, n=8, ink=False)
    # ---- ANIM 2: crimson silk ribbon on a cord swings from the rivet
    RP = (0.0, -0.1185)
    k.begin("Ribbon", anim="Sway", axis="Z", amp=15, freq=0.8, pivot=(RP[0], RP[1], 0.0),
            note="crimson silk ribbon: sine +-15 deg about local Z, 0.8 Hz; optional: phase-lagged second sway on throw")
    rp = [(0.0, RP[1]), (0.0030, RP[1] - 0.0060), (0.0005, RP[1] - 0.0120), (-0.0035, RP[1] - 0.0175), (0.0000, RP[1] - 0.0230)]
    k.bandslab(rp, [0.0020, 0.0044, 0.0054, 0.0046, 0.0014], 0.0010, 0.0004, RED)
    k.plate(band(rp[1:4], [0.0010, 0.0012, 0.0010]), 0.0010, 0.0003, 0.0, BRASS, ink=False)
    k.end()
    return finishTK(k, kfx(b, ea=0.08, eb=0.78, ec=wv, extra={"Fan": (H[0], H[1] + 0.0335, 0.0), "Rivet": (H[0], H[1], 0.0030),
                                                             "FanA": (0.0420, 0.0185, 0.0), "FanB": (-0.0420, 0.0185, 0.0), "Ribbon": (0.0, -0.1360, 0.0)}))

BUILDERS = {"Tanto_Lantern": build_lantern, "Tanto_Ink": build_ink, "Tanto_Panda": build_panda, "Tanto_Furin": build_furin, "Tanto_Sensu": build_sensu}
NAMES = {"Tanto_Lantern": "1_lantern", "Tanto_Ink": "2_ink", "Tanto_Panda": "3_panda", "Tanto_Furin": "4_furin", "Tanto_Sensu": "5_sensu"}
