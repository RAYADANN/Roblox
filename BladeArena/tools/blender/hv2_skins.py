# Hunter v2 — 5 final skins. Units m, pre-shift coords: +Y = tip, +X = edge = bottom in the side view (screen up = -X), Z = thickness.
# Handle y -0.090..0.008 (fingers: upper third y -0.025..0.008 must stay free -> nothing from the guard goes below y ~0.004 off-axis).
import bpy, math
from mathutils import Vector, Matrix

GLOW_COL.update({
  "blood": ("#FF1438", "#FFD6DC"), "rubyheart": ("#FF1040", "#FF8AA0"),
  "frostcore": ("#38D8FF", "#EAFFFF"), "warmwin": ("#FFC21E", "#FFFBE0"),
  "victory": ("#FFC81E", "#FFFBE6"), "sapphire": ("#2E9CFF", "#E6F4FF"),
  "eyemint": ("#2EFFB4", "#E8FFF6"), "eyeyellow": ("#FFE01E", "#FFFFE8"),
  "beam": ("#86FF2E", "#F2FFE0"), "ufopink": ("#FF3CC8", "#FFE6F8")})
SKINS.update({
 "hv_vamp": dict(glow="blood", gem="rubyheart", rim="#FFC8D0", pal={
    "GUN":   ("#050309", "#140C1E", "#2E2244", "#7A6AA0"),     # black cape (violet sheen)
    "RED":   ("#3E0010", "#A8001E", "#F0203A", "#FFB8C0"),     # crimson lining
    "BRASS": ("#6A3000", "#D88E10", "#FFD448", "#FFF8D0"),     # gold
    "WHITE": ("#8A7A6A", "#EFE6D8", "#FFFFFF", "#FFFFFF"),     # ivory fangs
    "STEEL": ("#5A0814", "#E0263A", "#FF7480", "#FFE6E8"),     # bright blood-red edge
    "NAVY":  ("#0C0108", "#2C0414", "#5E0C26", "#C04868"),     # blade face, crimson-black
    "WRAP":  ("#0A0612", "#22143A", "#44306A", "#9E88CC"),     # black-violet leather wraps
    "VIOL":  ("#14061E", "#34124E", "#5E2C86", "#B890E0"),     # dark violet accents
    "BLUE":  ("#14061E", "#34124E", "#5E2C86", "#B890E0")}),
})

def hblade(k, y0, y1, ue, us, ts, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0068, Th=0.0042, taper=0.78, tip_from=0.6):
    """Hunter-style single-edge blade (ssec) from y0 to y1; ue(t) > 0 = edge (+X), us(t) < 0 = spine (-X)."""
    b = BL(); L = y1 - y0; b.path = lambda t: (0.0, y0 + L * t); b.Y = lambda t: y0 + L * t
    b.Tt = lambda t: Th * (1 - taper * ease((t - tip_from) / (1 - tip_from))) + 0.0002
    k.blade(b.path, ts, lambda t: ssec(ue(t), us(t), b.Tt(t), g=G, face=face, spine=spine, sedge=sedge, edge=edge), cap0=GUN)
    b.lo = lambda t: face_rng(ue(t), us(t), G)[0]; b.hi = lambda t: face_rng(ue(t), us(t), G)[1]
    b.zf = b.Tt; b.ue = ue; b.us = us; b.Th = Th
    return b

def bat_poly(cx, cy, span, ang=0.0):
    """small bat silhouette (wings spread along the local 'v' axis), upright in the side view."""
    s = span / 2; pts = [(0.0, 0.0045), (0.0012, 0.0030), (0.0030, 0.0040), (0.0034, 0.0060), (0.0062, 0.0100),
                         (0.0060, 0.0140), (0.0040, 0.0120), (0.0026, 0.0140), (0.0014, 0.0118)]
    sc = s / 0.0140
    up = [(u * sc, v * sc) for (u, v) in pts]                     # half wing, v >= 0 (screen up)
    lo = [(u, -v) for (u, v) in reversed(up)]
    body = [(-0.0030 * sc, 0.0012 * sc), (-0.0046 * sc, 0.0030 * sc), (-0.0040 * sc, 0.0), (-0.0046 * sc, -0.0030 * sc), (-0.0030 * sc, -0.0012 * sc)]
    full = up + lo[1:] + body
    full = [rot2(p, (0, 0), ang) for p in full]
    return ccw([U(cx, cy, u, v) for (u, v) in full])

# ===================== 1. VAMPIRE — the knife IS Count Dracula's dagger: tall black cape-collar with crimson lining stands up and down
# around a gold BAT medallion whose body is a beating ruby heart; blood-red gothic blade with a glowing blood channel; a crimson gum with
# two big ivory fangs (blood drop) under the blade root; crimson-wrapped grip; gold-framed coffin pommel. Two bats circle the blade. =====================
VP = dict(TIP=0.214, CX=0.062)
def bat2(cx, cy, span, ang=0.0):
    """classic Halloween bat, upright in the side view (wings spread along the screen-horizontal = model Y)."""
    half = [(0.0, 0.0020), (0.0010, 0.0044), (0.0021, 0.0024), (0.0046, 0.0032), (0.0090, 0.0062), (0.0140, 0.0052),
            (0.0122, 0.0012), (0.0103, -0.0004), (0.0084, 0.0012), (0.0064, -0.0010), (0.0044, 0.0006), (0.0022, -0.0030), (0.0, -0.0042)]
    sc = span / 0.028
    pts = [(u * sc, v * sc) for (u, v) in half] + [(-u * sc, v * sc) for (u, v) in reversed(half[1:-1])]
    pts = [rot2(p, (0, 0), ang) for p in pts]
    return ccw([U(cx, cy, u, v) for (u, v) in pts])
def build_vampire():
    k = KitHV("Hunter_Vampire", "hv_vamp")
    TIP = (-0.0040, VP["TIP"])
    # ---- blade
    y0, y1 = 0.030, TIP[1]
    def ue(t):
        if t < 0.55: return 0.0158 + 0.0022 * math.sin(0.5 * math.pi * t / 0.55)
        u = (t - 0.55) / 0.45; return 0.0180 + (TIP[0] - 0.0180) * u ** 1.55
    def us(t):
        if t < 0.58: return -0.0132 - 0.0008 * math.sin(math.pi * t / 0.58)
        u = (t - 0.58) / 0.42; return -0.0132 + (TIP[0] + 0.0132) * u ** 1.25
    ts = [0, .08, .2, .33, .46, .56, .64, .72, .80, .87, .93, .97, 1]
    b = hblade(k, y0, y1, ue, us, ts, face=NAVY, spine=BRASS, edge=STEEL, sedge=GUN, G=0.0062, Th=0.0044)
    p, zf = b.path, b.zf
    k.stadstrip(p, 0.12, 0.66, lambda t: 0.0010, 0.0036, zf, mat=GUN, h=0.0004)
    k.stadstrip(p, 0.14, 0.64, lambda t: 0.0010, 0.0017, lambda t: zf(t) + 0.0004, h=0.0008, glow=True)
    k.strip(p, [0.05, 0.2, 0.35, 0.5, 0.62, 0.72], lambda t: b.lo(t) + 0.0006, lambda t: b.lo(t) + 0.0014, zf, mat=BRASS, h=0.0003)
    # ---- crimson gum + two big ivory fangs under the blade root (edge side), blood drop on the rear fang
    gum = smooth_closed([(0.0105, 0.0300), (0.0185, 0.0310), (0.0215, 0.0400), (0.0205, 0.0560), (0.0170, 0.0640), (0.0110, 0.0640)], 1)
    puff(k, gum, 0.0050, RED, side=RED, d=(0.0016, 0.0006))
    for (fy, L, w) in ((0.0390, 0.0200, 0.0084), (0.0545, 0.0165, 0.0072)):
        pts = [(0.0170, fy - w / 2), (0.0170 + L * 0.55, fy - w * 0.38), (0.0170 + L, fy + w * 0.16), (0.0170 + L * 0.62, fy + w * 0.42), (0.0170, fy + w / 2)]
        puff(k, smooth_closed(pts, 1), 0.0034, WHITE, side=WHITE, d=(0.0013, 0.0005))
        k.ribbon([(0.0180, fy - w * 0.15), (0.0170 + L * 0.70, fy + w * 0.10)], 0.0010, 0.0034, 0.0002, WHITE)
    dp = smooth_closed([(0.0318, 0.0392), (0.0362, 0.0376), (0.0418, 0.0396), (0.0362, 0.0416)], 1)
    gemshape(k, dp, 0.0010, 0.0026, 0.0020)
    # ---- Dracula collar: two tall wings (black outside, crimson lining, gold trim) standing up and down
    k.begin("Cape", anim="Sway", axis="Y", amp=5, freq=0.9, pivot=(0.0, 0.016, 0.0),
            note="cape-collar wings flutter: sway about the knife axis (local Y) +-5 deg, 0.9 Hz; on equip a quick flare to +12 deg")
    cx = VP["CX"]
    wing = [(0.0060, 0.0110), (0.0030, 0.0220), (0.0040, 0.0340), (0.0090, 0.0450), (0.0180, 0.0550), (0.0330, cx),
            (0.0275, 0.0520), (0.0240, 0.0420), (0.0230, 0.0320), (0.0250, 0.0220), (0.0285, 0.0140), (0.0290, 0.0110)]
    for s in (-1, 1):
        V = lambda y, x: (s * x, y)
        poly = smooth_closed([V(y, x) for (y, x) in wing], 1)
        puff(k, poly, 0.0038, GUN, side=GUN, d=(0.0016, 0.0005))
        lin_ = band([V(y, x) for (y, x) in [(0.0160, 0.0120), (0.0140, 0.0220), (0.0135, 0.0320), (0.0160, 0.0420), (0.0200, 0.0500), (0.0245, 0.0560), (0.0290, 0.0596)]],
                    [0.0170, 0.0160, 0.0130, 0.0100, 0.0066, 0.0034, 0.0012])
        k.plate(lin_, 0.0038, 0.0005, 0.0004, RED)
        k.ribbon(smooth_open([V(y, x) for (y, x) in [(0.0040, 0.0160), (0.0040, 0.0300), (0.0080, 0.0420), (0.0170, 0.0530), (0.0320, cx - 0.0010)]], 1),
                 0.0014, 0.0038, 0.0003, BRASS, ink=True)
        k.ribbon([V(y, x) for (y, x) in [(0.0120, 0.0170), (0.0130, 0.0320), (0.0190, 0.0450), (0.0280, 0.0560)]], 0.0008, 0.0043, 0.0002, INK)
    k.end()
    # ---- guard core: gold collar ring + gold BAT medallion, its body = ruby heart
    k.tube(0.000, 0.012, 0.0124, 0.0112, BRASS, n=14, ch=0.0008)
    k.tube(0.004, 0.008, 0.0130, 0.0118, VIOL, n=14, ch=0.0004, hull=False)
    MC = (-0.0008, 0.0245)
    k.slab(star_poly(MC[0], MC[1], [0.0262, 0.0214] * 4, 0.0176, a0=0.0), 0.0066, 0.0008, BRASS)
    k.plate(star_poly(MC[0], MC[1], [0.0232, 0.0188] * 4, 0.0156, a0=0.0), 0.0066, 0.0004, 0.0003, VIOL)
    k.slab(circle(MC[0], MC[1], 0.0178, 20), 0.0084, 0.0009, BRASS)
    k.ring(MC[0], MC[1], 0.0174, 0.0144, 0.0086, 0.0004, RED, n=14)
    k.plate(circle(MC[0], MC[1], 0.0146, 16), 0.0084, 0.0005, 0.0003, GUN)
    k.begin("Heart", anim="Pulse", amp=0.12, freq=1.3, pivot=(MC[0], MC[1], 0.0),
            note="ruby heart beats: double pulse (lub-dub) scale 1 -> 1.12, 1.3 Hz; brighter Neon on the peak")
    gemshape(k, heart_pts(MC[0] - 0.0010, MC[1], 0.00080, 16), 0.0088, 0.0036, 0.0036)
    k.end()
    # ---- grip: black core, crimson leather wraps, gold ring with blood glow
    k.tube(-0.0900, 0.0020, 0.0094, 0.0084, GUN, n=10, ink=False)
    k.wraps2(-0.0870, 5, 0.0150, 0.0020, 0.0106, 0.0096, WRAP, ring_at=2, ring_mat=BRASS, tilts=(0.40, -0.40))
    # ---- pommel: gold-framed coffin with a ruby and a small gold bat
    k.tube(-0.1010, -0.0880, 0.0112, 0.0102, BRASS, n=12, ch=0.0008)
    k.tube(-0.0965, -0.0930, 0.0118, 0.0108, VIOL, n=12, ch=0.0004, hull=False)
    cof = ccw([(-0.0105, -0.0990), (-0.0165, -0.1080), (-0.0105, -0.1360), (0.0105, -0.1360), (0.0165, -0.1080), (0.0105, -0.0990)])
    k.slab(cof, 0.0076, 0.0010, BRASS)
    k.plate(inset(cof, 0.0020), 0.0076, 0.0005, 0.0004, GUN)
    cb = bat2(0.0010, -0.1190, 0.020)
    k.plate(cb, 0.0081, 0.0004, 0.0003, BRASS)
    k.gem(-0.0004, -0.1190, 0.0022, 0.0085, h=0.0012, n=8, bezel=None)
    # ---- two bats circle the blade root
    k.begin("Bats", anim="Orbit", axis="Y", speed=120, pivot=(0.0, 0.092, 0.0),
            note="2 bats circle the blade about local Y (knife axis) 120 deg/s; x2.5 on throw")
    for i, (a, yy, sp) in enumerate(((0.25, 0.086, 0.030), (3.4, 0.100, 0.026))):
        s0 = snap(k)
        k.slab(bat2(0.0, yy, sp, ang=0.18), 0.0012, 0.0004, GUN)
        for e in (-1, 1): k.disc(-0.0020 * sp / 0.028, yy + e * 0.0012 * sp / 0.028, 0.0006, 0.0012, 0.0003, 0.0, STEEL, n=5, ink=False)
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), a) @ Matrix.Translation((-0.034, 0.0, 0.0)))
    k.end()
    fx = hfx(TIP, extra={"Heart": (MC[0], MC[1], 0.011), "CapeTop": (-0.050, 0.030), "CapeBot": (0.050, 0.030),
                         "Fang": (0.040, 0.041), "Coffin": (0.0, -0.119), "Channel": (0.0, b.Y(0.40), 0.006)})
    body = finishHV(k, fx, TIP)
    ramp_tweak("hv_vamp", "NAVY", y0, TIP[1], [(0.0, "#FFFFFF"), (0.6, "#FFE0E4"), (1.0, "#FFB0BC")])
    return body
BUILDERS["Hunter_Vampire"] = build_vampire; NAMES["Hunter_Vampire"] = "1_vampire"

def face_z(W, T, u):
    """surface height of a cblade/dsec face at across-offset u (for decals)."""
    g = min(min(0.0050, W * 0.30), W * 0.32); iw = min(0.0007, W * 0.05); r = min(min(0.0050, W * 0.26), W * 0.30)
    a = W - g - iw; Tg = T * 0.5; u = abs(u)
    if u <= r: return T + 0.0005
    return Tg + (T - Tg) * max(0.0, a - u) / max(1e-6, a - r - iw)
def zball(k, x, y, z, r, mat=WHITE, glow=False, gem=False, n=8, rings=4):
    """small sphere at (x, y, z_pre) (z_pre = world z / FAT)."""
    ob = sphere(k, y, r, n=n, rings=rings, cx=x, glow=glow, gem=gem, mat=mat)
    ob.data.transform(Matrix.Translation((0, 0, z))); return ob

SKINS.update({
 "hv_globe": dict(glow="frostcore", gem="warmwin", rim="#D8F4FF", pal={
    "BLUE":  ("#062C80", "#1A78E0", "#6CC8FF", "#E6F8FF"),     # icicle face
    "STEEL": ("#2E6EB4", "#8CD4FF", "#E0F8FF", "#FFFFFF"),     # ice edge / glass side
    "WHITE": ("#7E94C4", "#E4F0FF", "#FFFFFF", "#FFFFFF"),     # snow
    "NAVY":  ("#081A5A", "#1E4AB0", "#4E8CEA", "#C8E4FF"),     # night sky inside the globe
    "RED":   ("#5A0412", "#D0142C", "#FF4E4E", "#FFD0C0"),     # red pedestal / roof
    "BRASS": ("#7A3C00", "#E8A014", "#FFDC50", "#FFFADC"),     # gold
    "MINT":  ("#033A1C", "#0E8A3C", "#3ED46E", "#D0FFDC"),     # fir / holly
    "PEACH": ("#6A2A06", "#D8782E", "#FFB466", "#FFF0DA"),     # house walls (gingerbread)
    "WRAP":  ("#4A0410", "#B0102A", "#F0404A", "#FFC4C0"),     # red velvet grip
    "GUN":   ("#1A0E0A", "#3A2218", "#62402E", "#B89078"),     # door / trunk
    "VIOL":  ("#2A1460", "#5A3AC8", "#9A88FF", "#E6E0FF")}),
})
# ===================== 2. SNOW GLOBE — the knife IS a musical snow globe: glass globe with a snowy night scene (gingerbread house with
# warm glowing windows, fir tree with a star, swirling snow) on a red-and-gold music-box pedestal with holly; the blade is a faceted
# icicle growing out of the globe; red velvet grip with snow-white bands; the pommel is the music-box wind-up key that turns. =====================
GP = dict(TIP=0.220, R=0.0375, GC=0.0580, H=0.0170, SC=1.08)
def build_globe():
    k = KitHV("Hunter_Globe", "hv_globe")
    TIP = (-0.0030, GP["TIP"]); R, GCy, H = GP["R"], GP["GC"], GP["H"]
    # ---- icicle blade (faceted crystal) from inside the globe
    y0 = GCy + R * 0.55; y1 = TIP[1]
    path = lambda t: (TIP[0] * t ** 2, y0 + (y1 - y0) * t)
    W = lambda t: 0.0158 * (1 - t) ** 0.80 + 0.0012 * math.sin(math.pi * t) * (1 - t) + 0.0002
    T = lambda t: 0.0060 * (1 - t) ** 0.55 + 0.0006
    ts = [0, .05, .12, .2, .3, .4, .5, .6, .7, .8, .88, .94, .98, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=BLUE, inlay=WHITE)
    k.gline(path, [0.10, 0.22, 0.36, 0.5, 0.64, 0.78, 0.88], lambda t: 0.0011, lambda t: T(t) + 0.0006)
    for i, (t0, t1, side) in enumerate(((0.18, 0.30, 1), (0.34, 0.48, -1), (0.50, 0.62, 1), (0.64, 0.76, -1))):
        a = (side * W(t0) * 0.80, y0 + (y1 - y0) * t0); bb = (side * W(t1) * 0.25, y0 + (y1 - y0) * t1)
        k.ribbon([a, bb], 0.0007, face_z(W(t0), T(t0), W(t0) * 0.5) + 0.0001, 0.0002, WHITE)
    # snow cap where the icicle leaves the globe (lumpy, round)
    sc = smooth_closed([(-0.0185, GCy + R - 0.006), (-0.0120, GCy + R + 0.004), (-0.0030, GCy + R + 0.0075), (0.0060, GCy + R + 0.0055),
                        (0.0150, GCy + R + 0.0040), (0.0200, GCy + R - 0.004), (0.0120, GCy + R - 0.008), (-0.0100, GCy + R - 0.008)], 1)
    puff(k, sc, 0.0094, WHITE, side=WHITE, d=(0.0032, 0.0012))
    # ---- the globe: glass ball with a snowy night scene on both faces
    puff(k, circle(0.0, GCy, R, 28), H, NAVY, side=NAVY, d=(0.0120, 0.0046))
    zt = H; SC = GP["SC"]; S = lambda u, v: U(0.0, GCy, u * SC, v * SC)
    UP = lambda pts: ccw([S(u, v) for (u, v) in pts])
    rf = (R - 0.0122) / SC
    hill = [S(rf * math.cos(math.radians(a)), rf * math.sin(math.radians(a))) for a in range(196, 345, 12)]
    hill += [S(u, -0.0060 + 0.0020 * math.sin(u * 260 + 0.6)) for u in [0.0225 - 0.0050 * i for i in range(10)]]
    k.plate(ccw(hill), zt, 0.0006, 0.0003, WHITE)
    # gingerbread house
    k.plate(UP([(-0.0172, -0.0072), (-0.0030, -0.0072), (-0.0030, 0.0035), (-0.0172, 0.0035)]), zt + 0.0004, 0.0007, 0.0004, PEACH)
    roof = UP([(-0.0192, 0.0030), (-0.0010, 0.0030), (-0.0101, 0.0128)])
    k.plate(roof, zt + 0.0009, 0.0007, 0.0004, RED)
    k.ribbon([S(-0.0196, 0.0028), S(-0.0101, 0.0130), S(-0.0006, 0.0028)], 0.0018, zt + 0.0014, 0.0004, WHITE)
    k.plate(UP([(-0.0058, 0.0060), (-0.0040, 0.0060), (-0.0040, 0.0125), (-0.0058, 0.0125)]), zt + 0.0004, 0.0007, 0.0003, RED)
    gemshape(k, UP([(-0.0160, -0.0030), (-0.0124, -0.0030), (-0.0124, 0.0006), (-0.0160, 0.0006)]), zt + 0.0011, 0.0007, 0.0006)
    gemshape(k, UP([(-0.0080, -0.0030), (-0.0044, -0.0030), (-0.0044, 0.0006), (-0.0080, 0.0006)]), zt + 0.0011, 0.0007, 0.0006)
    k.plate(UP([(-0.0118, -0.0072), (-0.0088, -0.0072), (-0.0088, -0.0020), (-0.0118, -0.0020)]), zt + 0.0011, 0.0004, 0.0002, GUN)
    # fir tree with a star
    for (vb, vt, w) in ((-0.0070, 0.0030, 0.0090), (-0.0010, 0.0080, 0.0072), (0.0045, 0.0128, 0.0054)):
        k.plate(smooth_closed(UP([(0.0110 - w, vb), (0.0110 + w, vb), (0.0110, vt)]), 1), zt + 0.0004, 0.0007, 0.0004, MINT)
    k.plate(UP([(0.0098, -0.0086), (0.0122, -0.0086), (0.0122, -0.0068), (0.0098, -0.0068)]), zt + 0.0003, 0.0005, 0.0002, GUN)
    k.begin("Star", anim="Pulse", amp=0.18, freq=1.6, pivot=(S(0.0110, 0.0150)[0], S(0.0110, 0.0150)[1], 0.0),
            note="the tree-top star twinkles: scale 1 -> 1.18, 1.6 Hz")
    sx, sy = S(0.0110, 0.0150)
    gemshape(k, star_poly(sx, sy, [0.0040] * 5, 0.0017, a0=math.pi), zt + 0.0011, 0.0008, 0.0010)
    k.end()
    # glass glint
    k.ribbon([S(0.0218 * math.cos(math.radians(a)), 0.0218 * math.sin(math.radians(a))) for a in range(108, 170, 10)], 0.0024, zt, 0.0003, WHITE)
    k.plate(ccw([S(*p) for p in [(0.0175, 0.0200), (0.0150, 0.0185), (0.0140, 0.0160), (0.0150, 0.0135), (0.0172, 0.0122), (0.0158, 0.0150), (0.0163, 0.0178)]]), zt + 0.0003, 0.0005, 0.0003, BRASS)
    # swirling snow (glow flakes) — Spin about the globe normal
    k.begin("Snow", anim="Spin", axis="Z", speed=40, pivot=(0.0, GCy, 0.0),
            note="snow inside the globe swirls: spin about local Z (globe-face normal) 40 deg/s; shake on equip -> x6 for 0.6 s")
    for i, (u, v) in enumerate(((-0.0190, 0.0080), (-0.0150, 0.0170), (-0.0040, 0.0185), (0.0035, 0.0105), (0.0190, 0.0070),
                                (0.0080, -0.0020), (-0.0215, -0.0005))):
        x, y = S(u, v); s_ = (0.0018 + 0.0008 * rnd(i, 7)) * SC
        k.plate(star_poly(x, y, [s_] * 4, s_ * 0.36, a0=rnd(i, 8)), zt + 0.0018, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.end()
    # ---- pedestal: red music box with gold trims + holly
    prof = [(0.0000, 0.0112), (0.0020, 0.0136), (0.0060, 0.0140), (0.0072, 0.0158), (0.0150, 0.0196), (0.0178, 0.0210), (0.0200, 0.0204), (0.0250, 0.0170)]
    k.lathe(prof, [INK, BRASS, INK, RED, INK, BRASS, BRASS], n=16)
    for s in (1, -1):
        for (bx, by, tx, ty) in ((0.016, 0.012, 0.040, 0.016), (0.015, 0.016, 0.034, 0.034)):
            lp, mid = leaf_poly((s * bx, by), (s * tx, ty), 0.0118, bend=0.10 * s, n=6)
            k.slab(lp, 0.0024, 0.0006, MINT)
            k.ribbon(mid[1:-1], 0.0007, 0.0024, 0.0002, INK)
        for (bx, by) in ((0.0205, 0.0215), (0.0240, 0.0250)):
            zball(k, s * bx, by, 0.0, 0.0036, RED, n=8, rings=4)
    # ---- grip: red velvet, snow-white bands, gold ring with ice glow
    k.tube(-0.0900, 0.0010, 0.0094, 0.0084, WRAP, n=10, ink=False)
    k.wraps2(-0.0860, 5, 0.0150, 0.0024, 0.0104, 0.0094, WHITE, ring_at=2, ring_mat=BRASS, tilts=(0.30,))
    # ---- pommel: gold music-box wind-up key (turns)
    k.tube(-0.1000, -0.0880, 0.0112, 0.0102, BRASS, n=12, ch=0.0008)
    k.tube(-0.0965, -0.0925, 0.0118, 0.0108, RED, n=12, ch=0.0004, hull=False)
    k.begin("Key", anim="Spin", axis="Y", speed=90, pivot=(0.0, -0.1000, 0.0),
            note="music-box wind-up key turns about local Y (knife axis) 90 deg/s, 2 short winds when equipped")
    k.tube(-0.1110, -0.0990, 0.0032, 0.0032, BRASS, n=8, ch=0.0004)
    k.slab(ccw(stadium(0.0, -0.1130, 0.0, -0.1105, 0.0050, n=5)), 0.0030, 0.0006, BRASS)
    for s in (1, -1):
        k.ring(s * 0.0108, -0.1240, 0.0098, 0.0044, 0.0030, 0.0006, BRASS, n=12)
        k.plate(circle(s * 0.0108, -0.1240, 0.0026, 8), 0.0030, 0.0004, 0.0, RED)
    k.slab(ccw(stadium(-0.0050, -0.1210, 0.0050, -0.1210, 0.0042, n=4)), 0.0030, 0.0006, BRASS)
    k.end()
    fx = hfx(TIP, extra={"Globe": (0.0, GCy, H), "Snow": (0.0, GCy - 0.008, H), "Star": (sx, sy, H), "Windows": (S(-0.010, -0.001)[0], S(-0.010, -0.001)[1], H),
                         "Key": (0.0, -0.124), "SnowCap": (0.0, GCy + R)})
    body = finishHV(k, fx, path(1.0))
    ramp_tweak("hv_globe", "BLUE", y0, TIP[1], [(0.0, "#FFFFFF"), (1.0, "#FFFFFF")], scr=("#F0FAFF", 0.40, 0.62))
    ramp_tweak("hv_globe", "NAVY", -R + 0.002, R - 0.002, [(0.0, "#5C70D0"), (0.55, "#FFFFFF"), (1.0, "#FFFFFF")], axis="X")
    return body
BUILDERS["Hunter_Globe"] = build_globe; NAMES["Hunter_Globe"] = "2_globe"

SKINS.update({
 "hv_champ": dict(glow="sapphire", gem="victory", rim="#FFF0C0", pal={
    "BRASS": ("#6E3000", "#E8980E", "#FFDC44", "#FFFCE0"),     # trophy gold
    "STEEL": ("#8A5200", "#FFC830", "#FFF3A0", "#FFFFFF"),     # bright gold edge
    "RED":   ("#520010", "#C80C28", "#FF4448", "#FFD0C8"),     # ribbon red
    "BLUE":  ("#06208A", "#1660E8", "#58B0FF", "#DAF2FF"),     # royal blue enamel
    "GUN":   ("#05050C", "#141428", "#2C2C50", "#8484BC"),     # black marble
    "WHITE": ("#9AA6D2", "#E8EEFC", "#FFFFFF", "#FFFFFF"),
    "MINT":  ("#0A4010", "#259A2A", "#66DA48", "#E2FFC8"),     # laurel green
    "NAVY":  ("#2A1400", "#6A3A06", "#A86A14", "#F0C060"),     # dark gold (veins/shadow)
    "WRAP":  ("#520010", "#C80C28", "#FF4448", "#FFD0C8")}),
})
# ===================== 3. CHAMPION — the knife IS a gold champion's trophy: the guard is the cup with two big loop handles, a blue
# enamel badge with a spinning star in a green laurel wreath; the stem is the grip wound with a red victory ribbon; the pommel is the
# black marble pedestal with a gold "1" plate; the blade is a giant golden laurel leaf. Confetti circles the blade. =====================
CP = dict(TIP=0.226, CUP=1.0)
def build_champion():
    k = KitHV("Hunter_Champion", "hv_champ")
    TIP = (0.0, CP["TIP"])
    # ---- laurel-leaf blade
    y0, y1 = 0.050, TIP[1]
    path = lambda t: (0.0, y0 + (y1 - y0) * t)
    W = lambda t: 0.0208 * max(0.0, math.sin(math.pi * (0.16 + 0.84 * t))) ** 0.78 + 0.0002
    T = lambda t: 0.0050 * (1 - t) ** 0.5 + 0.0005
    ts = [0, .07, .17, .29, .41, .53, .65, .76, .86, .93, .98, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=BRASS, inlay=BLUE)
    k.gline(path, [0.08, 0.2, 0.33, 0.46, 0.6, 0.72, 0.82], lambda t: 0.0010, lambda t: T(t) + 0.0006)
    for t in (0.14, 0.27, 0.40, 0.53, 0.66, 0.78):           # leaf veins
        for s in (1, -1):
            yA = y0 + (y1 - y0) * t; yB = y0 + (y1 - y0) * (t + 0.07); w = W(t + 0.07)
            k.ribbon([(s * 0.0042, yA), (s * w * 0.55, yA + (yB - yA) * 0.6), (s * w * 0.82, yB)], 0.0013,
                     face_z(W(t), T(t), w * 0.5) + 0.00005, 0.0002, NAVY)
    # ---- cup (lathe) + band + rim
    prof = [(0.0030, 0.0090), (0.0070, 0.0108), (0.0130, 0.0152), (0.0210, 0.0212), (0.0300, 0.0262), (0.0400, 0.0292),
            (0.0480, 0.0304), (0.0520, 0.0306), (0.0535, 0.0318), (0.0570, 0.0318), (0.0580, 0.0290), (0.0585, 0.0)]
    k.lathe(prof, [BRASS, BRASS, BRASS, BRASS, BRASS, BRASS, BRASS, INK, BRASS, INK, NAVY], n=20)
    k.lathe([(0.0395, 0.0298), (0.0400, 0.0306), (0.0455, 0.0312), (0.0460, 0.0304)], [INK, RED, INK], n=20, hull=False)
    # handles (round loops)
    for s in (1, -1):
        pts = smooth_open([(s * 0.0170, 0.0120), (s * 0.0330, 0.0080), (s * 0.0470, 0.0160), (s * 0.0500, 0.0300), (s * 0.0430, 0.0440), (s * 0.0300, 0.0490)], 1)
        tubeXY(k, pts, [0.0036] * len(pts), BRASS, n=6, rzk=0.72)
        zball(k, s * 0.0505, 0.0290, 0.0, 0.0044, BRASS, n=8, rings=4)
    # badge: blue enamel disc in a gold rim, laurel wreath, spinning star
    BC = (0.0, 0.0310); BR = 0.0178; BZ = 0.0226
    k.slab(circle(BC[0], BC[1], BR + 0.0024, 20), BZ, 0.0010, BRASS)
    k.plate(circle(BC[0], BC[1], BR - 0.0050, 20), BZ, 0.0005, 0.0004, BLUE)
    k.ring(BC[0], BC[1], BR - 0.0050, BR - 0.0064, 0.0004, 0.0, n=24, zc=BZ + 0.0007, ink=False, glow=True, hull=False)
    k.ring(BC[0], BC[1], BR - 0.0050, BR - 0.0064, 0.0004, 0.0, n=24, zc=-(BZ + 0.0007), ink=False, glow=True, hull=False)
    for s in (1, -1):
        for i in range(6):
            a = math.radians(-80 + 27 * i)                      # wreath: two branches from the bottom up both sides
            rr = BR - 0.0018; c = (BC[0] - rr * math.cos(a) * -1 * 0 + rr * math.sin(a) * 0, 0)
            ang = math.radians(250 - 24 * i) if s > 0 else math.radians(-70 + 24 * i)
            cx_, cy_ = BC[0] + rr * math.cos(ang), BC[1] + rr * math.sin(ang)
            tng = (-math.sin(ang) * s, math.cos(ang) * s)
            tng = (math.sin(ang), -math.cos(ang)) if s > 0 else (-math.sin(ang), math.cos(ang))
            lp, mid = leaf_poly((cx_ - tng[0] * 0.0024, cy_ - tng[1] * 0.0024), (cx_ + tng[0] * 0.0044 + (cx_ - BC[0]) * 0.10, cy_ + tng[1] * 0.0044 + (cy_ - BC[1]) * 0.10), 0.0040, n=4)
            k.plate(lp, BZ + 0.0005, 0.0005, 0.0003, MINT)
    k.begin("Star", anim="Spin", axis="Z", speed=60, pivot=(BC[0], BC[1], 0.0),
            note="the champion star spins about local Z (badge normal) 60 deg/s; on kill: 1 fast turn + flash")
    gemshape(k, star_poly(BC[0], BC[1], [0.0112] * 5, 0.0048, a0=math.pi), BZ + 0.0006, 0.0032, 0.0034)
    k.end()
    # ---- stem / grip: gold stem, knobs, red victory ribbon spiral
    k.lathe([(-0.0050, 0.0094), (-0.0030, 0.0122), (0.0010, 0.0126), (0.0040, 0.0094)], [INK, BRASS, INK], n=14)
    k.tube(-0.0900, -0.0040, 0.0090, 0.0082, BRASS, n=12, ink=False)
    k.helix(-0.0860, -0.0080, 3.0, 0.0094, 0.0086, 0.0032, a0=0.0, mats=[RED] * 6, n=6, spt=8)
    for y in (-0.0880, -0.0480, -0.0080):
        k.tube(y - 0.0022, y + 0.0022, 0.0104, 0.0096, BRASS, n=12, ch=0.0005)
    k.tube(-0.0490, -0.0470, 0.0108, 0.0100, n=12, ink=False, glow=True, hull=False)
    # ---- pedestal pommel: black marble block, gold band, "1" plate
    k.tube(-0.0990, -0.0880, 0.0112, 0.0104, BRASS, n=12, ch=0.0008)
    k.slab(rect(-0.0175, -0.1020, 0.0175, -0.0965), 0.0120, 0.0008, BRASS)
    k.slab(rect(-0.0185, -0.1340, 0.0185, -0.1015), 0.0124, 0.0010, GUN)
    k.slab(rect(-0.0200, -0.1370, 0.0200, -0.1330), 0.0132, 0.0008, BRASS)
    k.plate(rect(-0.0130, -0.1290, 0.0130, -0.1060), 0.0124, 0.0005, 0.0004, BRASS)
    one = Upoly(0.0, -0.1175, [(-0.0024, -0.0078), (0.0024, -0.0078), (0.0024, 0.0080), (0.0004, 0.0080), (-0.0050, 0.0045), (-0.0040, 0.0030), (-0.0024, 0.0040)])
    k.plate(one, 0.0129, 0.0005, 0.0003, RED)
    k.plate(Upoly(0.0, -0.1175, [(-0.0058, -0.0090), (0.0058, -0.0090), (0.0058, -0.0072), (-0.0058, -0.0072)]), 0.0129, 0.0005, 0.0003, RED)
    # ---- confetti circling the blade
    k.begin("Confetti", anim="Orbit", axis="Y", speed=100, pivot=(0.0, 0.090, 0.0),
            note="confetti circles the blade root about local Y 100 deg/s (each piece also flutters in VFX); burst on kill")
    cols = [RED, BLUE, MINT, RED]
    for i in range(4):
        s0 = snap(k); yy = 0.076 + 0.012 * (i % 2); rr = 0.037 + 0.004 * rnd(i, 3)
        k.slab(star_poly(0.0, yy, [0.0062] * 5, 0.0027, a0=rnd(i, 9) * 3), 0.0012, 0.0004, cols[i])
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), math.radians(80.6 + 90 * i)) @ Matrix.Translation((-rr, 0.0, 0.0)) @ Matrix.Translation((0, yy, 0)) @ Matrix.Rotation(0.95, 4, 'Y') @ Matrix.Translation((0, -yy, 0)))
    k.end()
    fx = hfx(TIP, extra={"Star": (BC[0], BC[1], BZ + 0.003), "Cup": (0.0, 0.040), "HandleTop": (-0.050, 0.029), "HandleBot": (0.050, 0.029),
                         "Pedestal": (0.0, -0.118), "Rim": (0.0, 0.055)})
    body = finishHV(k, fx, TIP)
    ramp_tweak("hv_champ", "BRASS", -0.040, 0.240, [(0.0, "#FFFFFF"), (0.35, "#FFF6E0"), (0.7, "#FFFFFF"), (1.0, "#FFFFFF")], scr=("#FFF8D0", 0.30, 0.6))
    return body
BUILDERS["Hunter_Champion"] = build_champion; NAMES["Hunter_Champion"] = "3_champion"

SKINS.update({
 "hv_eye": dict(glow="eyemint", gem="eyeyellow", rim="#E8D8FF", pal={
    "VIOL":  ("#24064E", "#6A1CC0", "#AA62FF", "#EEDCFF"),     # monster flesh
    "NAVY":  ("#0C0320", "#260C4E", "#4A2290", "#B096EE"),     # dark violet (socket, horn base)
    "WHITE": ("#8C80C0", "#EEEAFF", "#FFFFFF", "#FFFFFF"),     # eyeballs
    "MINT":  ("#035A44", "#10C896", "#58F6C8", "#E0FFF6"),     # iris / tentacle
    "GUN":   ("#030108", "#0C0618", "#20163A", "#5E5088"),     # pupils
    "RED":   ("#5A0038", "#D0157A", "#FF5AB2", "#FFD8EE"),     # pink inner lid
    "STEEL": ("#7A3AC0", "#E0B8FF", "#FBEEFF", "#FFFFFF"),     # horn edge (pearly lavender)
    "BRASS": ("#4A1680", "#9A4AE8", "#D49CFF", "#F6E8FF"),
    "BLUE":  ("#035A44", "#10C896", "#58F6C8", "#E0FFF6"),
    "WRAP":  ("#1A0636", "#40107A", "#7438C0", "#C8A4F4")}),
})
# ===================== 4. EYE MONSTER — the knife IS a cute-creepy eye monster: the guard is a huge eyeball (glowing mint iris that looks
# around) in a purple fleshy socket with a heavy lid; four eye-stalks with little yellow-eyed eyeballs wave forward/up/down; the blade is
# the monster's curved horn with three glowing yellow eyes; a mint tentacle wraps the purple grip and curls into the pommel. =====================
EP = dict(TIP=0.222, R=0.0230, EC=0.0390)
def build_eye():
    k = KitHV("Hunter_Eye", "hv_eye")
    R, ECy = EP["R"], EP["EC"]; E = (0.0, ECy)
    # ---- horn blade (curves up at the tip)
    y0, y1 = ECy + 0.010, EP["TIP"]
    xc = lambda t: -0.0120 * t ** 2.2
    path = lambda t: (xc(t), y0 + (y1 - y0) * t)
    W = lambda t: 0.0150 * (1 - t) ** 0.78 + 0.0003
    T = lambda t: 0.0056 * (1 - t) ** 0.55 + 0.0005
    ts = [0, .08, .2, .34, .48, .62, .75, .86, .94, 1]
    cblade(k, path, ts, W, W, T, edge=STEEL, face=VIOL, inlay=NAVY)
    for t in (0.24, 0.50, 0.73):                         # horn growth rings (painted lines)
        c = Vector(path(t)); w = W(t)
        k.ribbon([(c.x - w * 0.95, c.y - 0.0016), (c.x, c.y + 0.0018), (c.x + w * 0.95, c.y - 0.0016)], 0.0009, face_z(w, T(t), w * 0.6), 0.0003, NAVY)
    for t, r in ((0.12, 0.0050), (0.38, 0.0040), (0.62, 0.0031)):      # three glowing eyes on the horn
        c = Vector(path(t)); z = T(t) + 0.0005
        k.plate(ell(c.x, c.y, r * 1.35, r * 1.55, n=10), z, 0.0005, 0.0004, NAVY)
        k.gem(c.x, c.y, r, z + 0.0004, h=0.0012, n=10, bezel=None)
        k.plate(ell(c.x, c.y, r * 0.75, r * 0.22, n=8), z + 0.0018, 0.0003, 0.0, GUN, ink=False)
    # ---- eye stalks (only forward / up / down — nothing reaches back over the fingers)
    stalks = [(-1, 62, 0.034, 0.0015), (-1, 104, 0.030, -0.0030), (1, 66, 0.032, -0.0015), (1, 108, 0.028, 0.0030)]
    for grp, sgn in (("StalksUp", -1), ("StalksDown", 1)):
        k.begin(grp, anim="Sway", axis="Z", amp=9, freq=1.1 if sgn < 0 else 1.25, pivot=(E[0], E[1], 0.0),
                note=f"eye-stalks {'above' if sgn < 0 else 'below'} the eye wave about local Z (blade-face normal) +-9 deg; the two pairs in counter-phase")
        for (s, ang, L, zo) in stalks:
            if s != sgn: continue
            a = math.radians(ang); d = (s * math.sin(a), math.cos(a))          # ang from +Y towards +-X
            b0 = (E[0] + d[0] * (R + 0.0040), E[1] + d[1] * (R + 0.0040), zo * 0.3)
            m1 = (E[0] + d[0] * (R + 0.012) - s * 0.002 * math.cos(a), E[1] + d[1] * (R + 0.012) + 0.004, zo)
            e1 = (E[0] + d[0] * (R + L) , E[1] + d[1] * (R + L) + 0.006, zo)
            pts = smooth_open([b0, m1, e1], 1)
            tubeXY(k, pts, [0.0040 - 0.0014 * i / (len(pts) - 1) for i in range(len(pts))], VIOL, n=6)
            zball(k, e1[0], e1[1], e1[2], 0.0068, WHITE, n=10, rings=5)
            for sz in (1, -1):
                zb = sz * e1[2] + 0.0040
                dome(k, e1[0], e1[1], 0.0040, zb, 0.0016, BLUE, n=10, rings=2, gem=True, sides=(sz,))
                o_ = k.plate(circle(e1[0], e1[1], 0.0016, 8), zb + 0.0012, 0.0004, 0.0, GUN, both=False, ink=False)
                if sz < 0:
                    for oo in o_: oo.data.transform(Matrix.Diagonal((1, 1, -1, 1))); oo.data.flip_normals()
        k.end()
    # ---- socket + lids
    k.ring(E[0], E[1], R + 0.0076, R - 0.0030, 0.0092, 0.0008, VIOL, n=14)
    for (u0, u1) in ((0.0, 1.0),):
        pass
    sphere(k, E[1], R, n=18, rings=9, cx=E[0], mat=WHITE)
    lid = [U(E[0], E[1], (R + 0.0040) * math.cos(math.radians(a)), (R + 0.0040) * math.sin(math.radians(a))) for a in range(20, 161, 20)]
    lid += [U(E[0], E[1], (R - 0.0020) * math.cos(math.radians(a)), R * 0.30 + 0.0035 * math.sin(math.radians(a))) for a in range(160, 19, -28)]
    puff(k, ccw(lid), 0.0168, VIOL, side=VIOL, d=(0.0070, 0.0026))
    k.ribbon([U(E[0], E[1], (R - 0.0024) * math.cos(math.radians(a)), R * 0.30 + 0.0030 * math.sin(math.radians(a))) for a in range(156, 23, -12)], 0.0022, 0.0172, 0.0004, RED)
    lo = [U(E[0], E[1], (R + 0.0036) * math.cos(math.radians(a)), -(R + 0.0036) * math.sin(math.radians(a))) for a in range(160, 19, -20)]
    lo += [U(E[0], E[1], (R - 0.0010) * math.cos(math.radians(a)), -R * 0.62 - 0.0020 * math.sin(math.radians(a))) for a in range(20, 161, 28)]
    puff(k, ccw(lo), 0.0148, VIOL, side=VIOL, d=(0.0062, 0.0022))
    # ---- iris (looks around): mint dome + glow ring + pupil + highlight, both faces
    k.begin("Iris", anim="Float", axis="X", amp=0.0024, freq=0.45, pivot=(E[0], E[1], 0.0),
            note="the big eye looks around: iris group floats +-2.4 mm along local X (up/down), 0.45 Hz; game may aim it at the nearest enemy")
    zi = R * 0.72 * 0.86
    dome(k, E[0] - 0.0010, E[1], 0.0118, zi - 0.0006, 0.0050, MINT, n=20, rings=3)
    dome(k, E[0] - 0.0010, E[1], 0.0060, zi + 0.0034, 0.0026, GUN, n=14, rings=2)
    dome(k, E[0] - 0.0042, E[1] - 0.0030, 0.0020, zi + 0.0050, 0.0012, WHITE, n=8, rings=2)
    glow_line(k, [(E[0] - 0.0010 + 0.0112 * math.cos(2 * math.pi * i / 16), E[1] + 0.0112 * math.sin(2 * math.pi * i / 16)) for i in range(17)], 0.0020, zi + 0.0012)
    k.end()
    # ---- grip: purple core, mint tentacle spiral, violet rings
    k.lathe([(0.0000, 0.0108), (0.0060, 0.0150), (0.0150, 0.0180)], [VIOL, VIOL], n=14)
    k.tube(-0.0900, 0.0020, 0.0094, 0.0084, NAVY, n=10, ink=False)
    k.wraps2(-0.0860, 4, 0.0200, 0.0024, 0.0104, 0.0094, WRAP, ring_at=2, ring_mat=VIOL, tilts=(0.30, -0.30))
    k.helix(-0.0850, -0.0030, 2.6, 0.0110, 0.0100, 0.0034, a0=0.5, mats=[MINT] * 6, n=6, spt=9, taper=lambda f: 0.55 + 0.45 * f)
    # ---- pommel: tentacle curl
    k.tube(-0.0990, -0.0880, 0.0110, 0.0102, VIOL, n=12, ch=0.0008)
    C0 = (-0.0105, -0.1080); cpts = [(0.0, -0.0950)]
    for i in range(10):                                   # curl: starts going down the axis, turns up (screen) and in
        f = i / 9; a = -0.10 * math.pi - 1.55 * math.pi * f; r = 0.0118 * (1 - 0.58 * f)
        cpts.append((C0[0] + r * math.cos(a) * -1, C0[1] + r * math.sin(a)))
    cpts = smooth_open(cpts, 1); nn_ = len(cpts)
    tubeXY(k, cpts, [0.0090 * (1 - 0.72 * i / (nn_ - 1)) for i in range(nn_)], VIOL, n=7)
    for i in (6, 10, 14):
        if i < nn_ - 2:
            p_ = cpts[i]; rr_ = 0.0090 * (1 - 0.72 * i / (nn_ - 1))
            k.disc(p_[0], p_[1], rr_ * 0.42, rr_ * 0.80 * 0.95, 0.0004, 0.0003, MINT, n=8)
    fx = hfx(path(1.0), extra={"Eye": (E[0], E[1], R), "Iris": (E[0], E[1], zi + 0.004), "StalkA": (-0.050, 0.060), "StalkB": (0.050, 0.060),
                               "HornEye1": (path(0.12)[0], path(0.12)[1], 0.006), "Tentacle": (0.0, -0.110)})
    body = finishHV(k, fx, path(1.0))
    ramp_tweak("hv_eye", "VIOL", y0 - 0.02, y1, [(0.0, "#FFFFFF"), (0.5, "#FFE0F6"), (1.0, "#FF9AD8")], scr=("#FF7AD0", 0.55, 0.45))
    return body
BUILDERS["Hunter_Eye"] = build_eye; NAMES["Hunter_Eye"] = "4_eye"

SKINS.update({
 "hv_ufo": dict(glow="beam", gem="ufopink", rim="#E0FFD8", pal={
    "STEEL": ("#4A5470", "#B0BCD6", "#F0F4FF", "#FFFFFF"),     # silver saucer
    "GUN":   ("#0A0E22", "#1E2648", "#3E4A80", "#A0AEE0"),     # dark rim band / grip core
    "MINT":  ("#0A5A12", "#2EBE3C", "#78FF66", "#E8FFE0"),     # alien green
    "PEACH": ("#1E6A04", "#58D020", "#A8F060", "#F0FFE0"),     # tractor beam
    "BLUE":  ("#0A3A80", "#2A90E0", "#8ADAFF", "#E8FAFF"),     # visor glass
    "VIOL":  ("#24086A", "#6A28E0", "#A870FF", "#EEE0FF"),     # purple grip
    "WHITE": ("#8A96C0", "#E6ECFC", "#FFFFFF", "#FFFFFF"),
    "RED":   ("#6A0048", "#E0189A", "#FF60C8", "#FFDDF2"),     # pink
    "BRASS": ("#7A5200", "#F0C000", "#FFF050", "#FFFFD8"),     # yellow lights
    "NAVY":  ("#04020A", "#0C0818", "#201A36", "#5A5080"),     # alien eyes
    "WRAP":  ("#1A0A4A", "#3A1C8E", "#6A44D0", "#C0A8FF")}),
})
# ===================== 5. UFO — the knife IS a flying saucer firing its tractor beam: the guard is a silver saucer (spins, pink/green
# running lights) with a little green alien in a glass helmet; the blade is the green tractor-beam cone with glowing rings sliding to the
# tip; purple grip with green light rings; the pommel is an antenna with a pink beacon. (experiment: energy blade) =====================
UP_ = dict(TIP=0.222, SR=0.0470)
def build_ufo():
    k = KitHV("Hunter_UFO", "hv_ufo")
    TIP = (0.0, UP_["TIP"]); SR = UP_["SR"]
    # ---- saucer (spins about the knife axis) + running lights
    k.begin("Saucer", anim="Spin", axis="Y", speed=70, pivot=(0.0, 0.0160, 0.0),
            note="the saucer spins about local Y (knife axis) 70 deg/s -> running lights chase; x3 on throw")
    prof = [(0.0030, 0.0098), (0.0060, 0.0190), (0.0100, 0.0330), (0.0138, SR - 0.0010), (0.0150, SR), (0.0182, SR), (0.0194, SR - 0.0010),
            (0.0230, 0.0330), (0.0265, 0.0200), (0.0285, 0.0120)]
    k.lathe(prof, [STEEL, STEEL, STEEL, INK, GUN, INK, STEEL, STEEL, STEEL], n=30, rzk=1.0 / FAT)
    k.lathe([(0.0096, 0.0300), (0.0099, 0.0346), (0.0110, 0.0350), (0.0112, 0.0300)], [INK, VIOL, INK], n=30, rzk=1.0 / FAT, hull=False)
    for i in range(12):
        a = 2 * math.pi * i / 12
        zball(k, (SR + 0.0004) * math.cos(a), 0.0166, (SR + 0.0004) * math.sin(a) / FAT, 0.0036, WHITE, glow=(i % 2 == 0), gem=(i % 2 == 1), n=8, rings=4)
    k.end()
    # ---- alien in a glass helmet (static)
    AC = (0.0, 0.0395); AR = 0.0165
    sphere(k, AC[1], AR, n=18, rings=9, cx=AC[0], mat=MINT, rzk=0.80)
    for sz in (1, -1):
        for (ex, ang) in ((-0.0040, 0.35), (0.0050, -0.35)):
            pass
    zf_ = AR * 0.80                              # face (front of the head) height before FAT
    for su in (-1, 1):                           # two big almond eyes, tilted, glossy
        ex, ey = AC[0] - 0.0030, AC[1] + su * 0.0058
        e = ell(ex, ey, 0.0060, 0.0036, ang=su * 0.75, n=14)
        k.plate(e, zf_ - 0.0030, 0.0030, 0.0008, NAVY)
        k.plate(circle(ex - 0.0022, ey - su * 0.0010, 0.0014, 8), zf_ + 0.0002, 0.0003, 0.0, WHITE, ink=False)
    k.ribbon(smooth_open([(0.0060, AC[1] - 0.0042), (0.0082, AC[1]), (0.0060, AC[1] + 0.0042)], 1), 0.0011, zf_ - 0.0040, 0.0004, NAVY)
    for s in (-1, 1):                       # antennae
        pts = [(-AR * 0.70, AC[1] + s * 0.0040), (-AR - 0.0060, AC[1] + s * 0.0080), (-AR - 0.0110, AC[1] + s * 0.0060)]
        tubeXY(k, smooth_open(pts, 1), 0.0011, MINT, n=6)
        zball(k, -AR - 0.0118, AC[1] + s * 0.0058, 0.0, 0.0026, RED, gem=True, n=8, rings=4)
    k.ring(AC[0], AC[1], AR + 0.0068, AR + 0.0040, 0.0034, 0.0005, BLUE, n=32)
    k.ring(AC[0], AC[1], AR + 0.0044, AR + 0.0030, 0.0036, 0.0, n=32, ink=False, glow=True, hull=False)
    # ---- emitter collar + tractor-beam blade (lathe cone)
    y0, y1 = 0.0520, TIP[1]
    k.lathe([(0.0460, 0.0110), (0.0480, 0.0180), (0.0540, 0.0196), (0.0560, 0.0180)], [INK, STEEL, INK], n=20, rzk=0.62)
    bprof = [(y0 + (y1 - y0) * t, max(0.0, 0.0182 * (1 - t) ** 0.92)) for t in (0, .06, .14, .24, .36, .48, .6, .72, .82, .9, .96, 1)]
    k.lathe(bprof, [PEACH] * (len(bprof) - 1), n=18, rzk=0.55)
    k.gline(lambda t: (0.0, y0 + 0.006 + (y1 - y0 - 0.020) * t), [0, 0.2, 0.4, 0.6, 0.8, 1.0], lambda t: 0.0030 * (1 - t) + 0.0005,
            lambda t: 0.0182 * (1 - (0.006 + (y1 - y0 - 0.020) * t) / (y1 - y0)) ** 0.92 * 0.55 + 0.0001)
    k.begin("Rings", anim="Float", axis="Y", amp=0.0060, freq=0.8, pivot=(0.0, 0.120, 0.0),
            note="tractor-beam rings slide along local Y +-6 mm, 0.8 Hz (VFX: rings spawn at the saucer and run to the tip)")
    for t in (0.12, 0.30, 0.48, 0.66, 0.82):
        y = y0 + (y1 - y0) * t; r = 0.0182 * (1 - t) ** 0.92
        k.lathe([(y - 0.0026, r + 0.0002), (y, r + 0.0020), (y + 0.0026, r - 0.0002)], [BLUE, BLUE], n=18, rzk=0.55, glow=True, hull=False)
    k.end()
    # ---- grip: purple, dark wraps, green light rings
    k.lathe([(-0.0020, 0.0100), (0.0040, 0.0112), (0.0060, 0.0100)], [GUN, GUN], n=14)
    k.tube(-0.0900, 0.0040, 0.0094, 0.0084, VIOL, n=10, ink=False)
    k.wraps2(-0.0860, 6, 0.0118, 0.0024, 0.0104, 0.0094, WRAP, ring_at=3, ring_mat=GUN, tilts=(0.0,))
    for y in (-0.0700, -0.0200):
        k.tube(y - 0.0012, y + 0.0012, 0.0108, 0.0098, n=12, ink=False, glow=True, hull=False)
    # ---- pommel: dome cap + antenna with a pink beacon
    k.lathe([(-0.0880, 0.0100), (-0.0900, 0.0112), (-0.0960, 0.0104), (-0.1010, 0.0070), (-0.1030, 0.0030)], [INK, STEEL, STEEL, STEEL], n=14)
    k.tube(-0.1160, -0.1020, 0.0016, 0.0016, STEEL, n=6, ch=0.0003)
    k.begin("Beacon", anim="Pulse", amp=0.25, freq=1.5, pivot=(0.0, -0.1190, 0.0),
            note="antenna beacon blinks: scale 1 -> 1.25 + Neon brightness, 1.5 Hz")
    sphere(k, -0.1190, 0.0042, n=10, rings=5, gem=True)
    k.end()
    fx = hfx(TIP, extra={"Saucer": (0.0, 0.0166), "Alien": (AC[0], AC[1], AR), "Beam": (0.0, 0.120), "Beacon": (0.0, -0.119)})
    body = finishHV(k, fx, TIP)
    ramp_tweak("hv_ufo", "PEACH", y0, y1, [(0.0, "#FFFFFF"), (1.0, "#FFFFFF")], scr=("#F4FFE8", 0.55, 0.55))
    return body
BUILDERS["Hunter_UFO"] = build_ufo; NAMES["Hunter_UFO"] = "5_ufo"
