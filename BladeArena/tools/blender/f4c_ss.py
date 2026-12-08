# v4 final C — Royal Stiletto (base H v4): Ice Queen, Cupid, Wishing Star, Poison Apple. exec() after f4c_tw (via f4c_run).
# Pre-shift coords: blade 0.050..0.230 (+Y = tip), grip -0.070..0.014 (centre -0.020), guard 0.014..0.050. Screen up = -X (P(sy, up)).
# Fingers: nothing from the guard comes back below y ~0.012 off-axis (FP hand on the upper grip).
import bpy, math
from mathutils import Vector, Matrix

GLOW_COL.update({"icecyan": ("#5AE4FF", "#F0FFFF"), "icepink": ("#FF5AB4", "#FFE6F4"),
                 "cupidpink": ("#FF3A8A", "#FFE2F0"), "heartred": ("#FF1E3C", "#FFD6DC"),
                 "stargold": ("#FFCC2E", "#FFFBE2"), "starwhite": ("#8ED4FF", "#F6FCFF"),
                 "toxic2": ("#66FF2A", "#F0FFE0"), "applegem": ("#B44AFF", "#F2E2FF")})
SKINS.update({
 "icequeen": dict(glow="icecyan", gem="icepink", rim="#E0F6FF", pal={
    "BLUE": ("#062A80", "#2080F0", "#7AD0FF", "#E8FCFF"), "WHITE": ("#8AA0D0", "#E6F2FF", "#FFFFFF", "#FFFFFF"),
    "STEEL": ("#5A6A9A", "#C4D2F0", "#F6FAFF", "#FFFFFF"), "RED": ("#7A0A48", "#F0408A", "#FF90C0", "#FFE6F2"),
    "NAVY": ("#081A4A", "#1A4AA0", "#4A8EE8", "#C0E6FF"), "GUN": ("#0A1030", "#1E2A60", "#3E54A0", "#A8BEF0"),
    "WRAP": ("#6A80B8", "#C8D8F8", "#F0F6FF", "#FFFFFF"), "BRASS": ("#5A5A8A", "#B8B8E0", "#F0F0FF", "#FFFFFF")}),
 "cupid": dict(glow="cupidpink", gem="heartred", rim="#FFE0EA", pal={
    "RED": ("#6A0018", "#E8143A", "#FF5A6A", "#FFD6DA"), "PEACH": ("#8A1A4A", "#FF5AA0", "#FF9AC8", "#FFE8F2"),
    "WHITE": ("#A098C0", "#F6F2FF", "#FFFFFF", "#FFFFFF"), "BRASS": ("#7A4000", "#F0AA1E", "#FFE070", "#FFFCE6"),
    "STEEL": ("#8A5A10", "#F8D070", "#FFF2C0", "#FFFFFF"), "NAVY": ("#7A1040", "#E04A8A", "#FF9AC0", "#FFE8F0"),
    "GUN": ("#5A3A4A", "#C8A8B8", "#F4E8EE", "#FFFFFF"), "WRAP": ("#8A7A9A", "#F0E8F4", "#FFFFFF", "#FFFFFF")}),
 "wishstar": dict(glow="stargold", gem="starwhite", rim="#FFF0C8", pal={
    "NAVY": ("#04083A", "#1430B8", "#3A6CFF", "#B0C8FF"), "BRASS": ("#7A3000", "#F09A00", "#FFD040", "#FFF4C0"),
    "WHITE": ("#8A94C8", "#EEF2FF", "#FFFFFF", "#FFFFFF"), "BLUE": ("#0A5A8A", "#2AB8F0", "#8AE6FF", "#E8FCFF"),
    "PEACH": ("#8A1A5A", "#FF5AB0", "#FFA0D8", "#FFEAF6"), "VIOL": ("#10083A", "#261A7A", "#4A3AC0", "#B8B0FF"),
    "STEEL": ("#8A5A10", "#F8D070", "#FFF2C0", "#FFFFFF"), "GUN": ("#0A0A30", "#1C1E5A", "#38409A", "#A8B0F0"),
    "WRAP": ("#0E1450", "#2238A0", "#4468E0", "#B8C8FF")}),
 "apple": dict(glow="toxic2", gem="applegem", rim="#E0FFD0", pal={
    "RED": ("#4A0420", "#C8103A", "#FF4A5A", "#FFD0D0"), "VIOL": ("#2A0640", "#6A1A9A", "#A84AE0", "#E8C8FF"),
    "MINT": ("#0A4A10", "#3AD020", "#9AFF5A", "#E8FFD0"), "GUN": ("#06040A", "#18101E", "#342440", "#8A78A0"),
    "NAVY": ("#0A0214", "#240A40", "#481E7A", "#A880D8"), "WRAP": ("#2A1408", "#5A3418", "#8A5A30", "#D0A878"),
    "WHITE": ("#8A7A50", "#F2E8C8", "#FFFCEE", "#FFFFFF"), "STEEL": ("#2A6A10", "#7AF040", "#C8FF8A", "#F4FFE8"),
    "BRASS": ("#3A2A50", "#8A7AA8", "#D0C4E8", "#FFFFFF")}),
})

def sgrip_core(k, mat, r0=0.0094, y0=-0.0700, y1=0.0140):
    k.lathe([(y0, r0 - 0.0012), (y0 + 0.0010, r0), (-0.0300, r0 + 0.0008), (y1 - 0.0010, r0 - 0.0004), (y1, r0 - 0.0010)], [INK, mat, mat, INK], n=10)
def scollar(k, ya, yb, r, mat, n=14):
    k.lathe([(ya, r - 0.0011), (ya + 0.0007, r), (yb - 0.0007, r), (yb, r - 0.0011)], [INK, mat, INK], n=n)
def heart_rot(cx, cy, s, ang, n=28):
    """heart_pts rotated by ang about its centre (ang=+pi/2 -> point towards +Y)."""
    pts = heart_pts(cx, cy, s, n); ca, sa = math.cos(ang), math.sin(ang)
    return ccw([(cx + (x - cx) * ca - (y - cy) * sa, cy + (x - cx) * sa + (y - cy) * ca) for (x, y) in pts])
def snowflake(k, cx, cy, R, w, h, mat, side, angs, glow=True, gem=False, z_glow=None):
    for a in angs:
        d = Vector((math.cos(a), math.sin(a))); nn = Vector((-d.y, d.x)); c = Vector((cx, cy))
        arm = [tuple(c + nn * w * 0.5), tuple(c + d * (R - 0.0040) + nn * w * 0.5), tuple(c + d * (R - 0.0020) + nn * w * 0.9), tuple(c + d * R),
               tuple(c + d * (R - 0.0020) - nn * w * 0.9), tuple(c + d * (R - 0.0040) - nn * w * 0.5), tuple(c - nn * w * 0.5)]
        k.slab(ccw(arm), h, 0.0006, mat, side=side)
        for (f, L_) in ((0.46, 0.0095), (0.72, 0.0068)):
            b0 = c + d * (R * f)
            for s in (1, -1):
                e = (d * math.cos(0.95) + nn * s * math.sin(0.95))
                k.slab(ccw(band([tuple(b0 - e * 0.0010), tuple(b0 + e * L_)], [w * 0.78, w * 0.55])), h * 0.92, 0.0005, mat, side=side)
        if glow:
            g = glow_line(k, [tuple(c + d * (R * 0.18)), tuple(c + d * (R * 0.55)), tuple(c + d * (R * 0.86))], [0.0020, 0.0018, 0.0008], (z_glow or h) + 0.0001)
            if gem: to_gem(k, g)

# ===================== 1. ICE QUEEN — ice princess: a big glowing snowflake turns behind a silver tiara with pink gems and a pink
# heart-cut jewel (pendant drop below); long faceted ICICLE blade (white core, ice-blue glow) with ice crystals at the root;
# frosted silver-white grip; ice-crystal pommel. Snowflakes circle the blade.
def build_icequeen():
    k = KitF("Stiletto_IceQueen", "icequeen")
    w = lambda t: 0.0128 * (1 - t) ** 0.92 + 0.0006 * math.sin(math.pi * t)
    path, T, R = sblade(k, w, face=BLUE, edge=WHITE, inlay=WHITE, glow_ts=(.10, .2, .32, .46, .6, .74, .86))
    for (t, l) in ((0.10, 0.030), (0.22, 0.034), (0.36, 0.026)):     # frost streaks
        for s in (1, -1):
            k.ribbon([(s * w(t) * 0.55, Yh(t)), (s * w(t + 0.10) * 0.35, Yh(t) + l)], 0.0010, T(t) * 0.80, 0.0003, WHITE)
    # ice crystals at the blade root (pointing out and forward, rounded tips)
    for s in (1, -1):
        for (ang, L_, r_) in ((50, 0.0175, 0.0034), (72, 0.0120, 0.0026)):
            a = math.radians(ang)
            sp = k.lathe([(0.0, r_ * 0.8), (0.0030, r_), (L_ * 0.70, r_ * 0.95), (L_, 0.0004)], [BLUE, BLUE, WHITE], n=6, rzk=0.80, rot=0.0)
            xf(sp, Matrix.Translation((s * 0.0085, 0.0700, 0)) @ Matrix.Rotation(-s * (math.pi / 2 - a), 4, 'Z') @ Matrix.Diagonal((1.3, 1.3, 1.3, 1)))
    s_g = snap(k)
    # ---- snowflake (spins) behind the tiara
    GC = 0.038; RF_ = 0.0262
    k.begin("Snowflake", anim="Spin", axis="Z", speed=20, pivot=(0.0, GC, 0.0),
            note="big snowflake turns slowly in the blade plane (local Z) 20 deg/s; frost burst x4 on throw")
    snowflake(k, 0.0, GC, RF_, 0.0056, 0.0032, WHITE, BLUE, [math.radians(30 + 60 * i) for i in range(6)], z_glow=0.0030)
    k.end()
    # ---- tiara hub: silver hexagon + pink heart jewel + crown on top + pendant drop below
    k.slab(hexpoly(0.0, GC, 0.0118, a0=0.0), 0.0060, 0.0008, STEEL)
    k.plate(hexpoly(0.0, GC, 0.0094, a0=0.0), 0.0060, 0.0005, 0.0004, BLUE)
    gemshape(k, heart_pts(0.0008, GC, 0.00046, 20), 0.0062, 0.0030, 0.0026)
    crown = [(-0.0100, -0.0090), (0.0100, -0.0090), (0.0108, -0.0175), (0.0070, -0.0140), (0.0040, -0.0200), (0.0018, -0.0152),
             (0.0, -0.0250), (-0.0018, -0.0152), (-0.0040, -0.0200), (-0.0070, -0.0140), (-0.0108, -0.0175)]
    cr = ccw([(x_ * -1.0 * 0 + v_, GC + x_) for (x_, v_) in crown])
    k.slab(cr, 0.0074, 0.0008, STEEL)
    k.plate(ccw([(v_ * 0.80 - 0.0020, GC + x_ * 0.80) for (x_, v_) in crown]), 0.0074, 0.0004, 0.0004, WHITE)
    for (yy, vv, r_) in ((0.0, -0.0238, 0.0021), (0.0040, -0.0190, 0.0015), (-0.0040, -0.0190, 0.0015), (0.0100, -0.0165, 0.0013), (-0.0100, -0.0165, 0.0013)):
        k.gem(vv, GC + yy, r_, 0.0078, h=0.0012, n=8, bezel=None);
    drop = smooth_closed([(0.0110, GC), (0.0150, GC + 0.0034), (0.0215, GC), (0.0150, GC - 0.0034)], 1)
    k.slab(ccw(band([(0.0088, GC), (0.0120, GC)], 0.0020)), 0.0030, 0.0004, STEEL)
    gemshape(k, drop, 0.0010, 0.0034, 0.0022)
    MG = grow(k, s_g, (0.0, GC), 1.35, 0.010, groups=("Snowflake",)); GC += 0.010
    # ---- grip: frosted white wrap with silver lattice, ice-blue glow ring
    scollar(k, 0.0080, 0.0170, 0.0110, STEEL)
    k.lathe([(-0.0700, 0.0080), (-0.0690, 0.0094), (-0.0300, 0.0102), (0.0050, 0.0094), (0.0090, 0.0088)], [INK, WRAP, WRAP, WRAP], n=10, rot=0.0)
    k.helix(-0.0665, 0.0070, 3.0, 0.0101, 0.0074, 0.0010, a0=0.0, mats=[STEEL] * 4, n=4, spt=10, hull=False)
    k.helix(0.0070, -0.0665, 3.0, 0.0101, 0.0074, 0.0010, a0=0.0, mats=[BLUE] * 4, n=4, spt=10, hull=False)
    k.tube(-0.0315, -0.0245, 0.0116, 0.0088, STEEL, n=12, ch=0.0006)
    k.tube(-0.0298, -0.0262, 0.0120, 0.0092, n=12, ink=False, glow=True, hull=False)
    # ---- pommel: silver cap + hexagonal ice crystal
    scollar(k, -0.0770, -0.0690, 0.0108, STEEL)
    k.lathe([(-0.0770, 0.0070), (-0.0800, 0.0112), (-0.0960, 0.0104), (-0.1150, 0.0004)], [INK, BLUE, WHITE], n=6, rot=0.0, rzk=0.80)
    gl = k.lathe([(-0.0840, 0.0060), (-0.0950, 0.0060), (-0.1080, 0.0002)], [BLUE, BLUE], n=6, rot=0.0, rzk=1.25, hull=False, glow=True)
    # ---- flakes orbit the blade
    piv = (0.0, 0.1150, 0.0)
    k.begin("Flakes", anim="Orbit", axis="Y", speed=70, pivot=piv,
            note="3 small snowflakes circle the blade about local Y 70 deg/s (Neon ice)")
    for ang, dy in ((0.0, 0.0), (2 * math.pi / 3, 0.022), (4 * math.pi / 3, -0.020)):
        s0 = snap(k)
        for a in range(3):
            aa = math.radians(60 * a)
            k.slab(ccw(band([(0.0280 - 0.0060 * math.cos(aa), 0.1150 + dy - 0.0060 * math.sin(aa)), (0.0280 + 0.0060 * math.cos(aa), 0.1150 + dy + 0.0060 * math.sin(aa))], 0.0016)),
                   0.0008, 0.0, BLUE, hull=False, glow=True, ink=False)
        xform_since(k, s0, rotY_about(piv, ang))
    k.end()
    body = finishSS(k, sfx(w, T, ea=0.14, eb=0.80, extra={"Snowflake": (0, GC, 0.004), "Jewel": (0, GC, 0.006), "Crown": (-0.020, GC), "Crystal": (0, -0.098)}))
    ramp_k(k, "BLUE", 0.050, 0.230, [(0.0, "#FFFFFF"), (0.6, "#E8F4FF"), (1.0, "#FFFFFF")], scr=("#F0FFFF", 0.30, 0.75))
    return body

# ===================== 2. CUPID — Cupid's arrow: glowing red heart in a gold ring with white angel wings up and down; the blade is a
# golden arrow shaft with a pink glowing vein ending in a heart-shaped arrowhead; pink fletching pommel. Heart beats, wings flap.
def build_cupid():
    k = KitF("Stiletto_Cupid", "cupid")
    HS = 0.00122
    hp = heart_rot(0.0, 0.0, HS, math.pi / 2, 24); ymax = max(p[1] for p in hp); yc_h = 0.230 - ymax
    hp = [(x, y + yc_h) for (x, y) in hp]
    w = lambda t: 0.0064 * (1 - 0.25 * t) if t < 0.86 else 0.0064 * 0.78 * max(0.0, (1 - t) / 0.14) ** 0.6
    path, T, R = sblade(k, w, face=BRASS, edge=STEEL, inlay=PEACH, glow_ts=(.12, .24, .36, .5, .64, .76), y0=0.050, L=0.160)
    # heart arrowhead
    k.slab(hp, 0.0034, 0.0008, BRASS, side=STEEL)
    ih = inset(hp, 0.0026)
    k.plate(ih, 0.0034, 0.0007, 0.0005, RED)
    k.plate(heart_rot(0.0, yc_h, HS * 0.42, math.pi / 2, 20), 0.0041, 0.0004, 0.0, PEACH, ink=False, glow=True)
    k.plate(ccw(ell(-0.0060, yc_h - 0.0030, 0.0022, 0.0040, 0.5, 10)), 0.0041, 0.0003, 0.0, WHITE, ink=False)
    s_g = snap(k)
    # ---- guard: gold ring + beating heart
    GC = 0.036
    k.ring(0.0, GC, 0.0168, 0.0128, 0.0052, 0.0007, BRASS, n=20)
    k.slab(circle(0.0, GC, 0.0130, 18), 0.0036, 0.0006, PEACH)
    k.begin("Heart", anim="Pulse", amp=0.14, freq=1.2, pivot=(0.0, GC, 0.0),
            note="heart beats: double pulse scale 1 -> 1.14, 1.2 Hz; sends Neon hearts (VFX) on kill")
    gemshape(k, heart_pts(0.0010, GC, 0.00072, 24), 0.0040, 0.0040, 0.0032)
    k.end()
    # ---- wings (white, gold covert band) up and down
    FE = [(62, 0.026, 0.0090), (82, 0.033, 0.0096), (102, 0.031, 0.0094), (120, 0.024, 0.0086)]
    for s, grp in ((-1, "WingU"), (1, "WingD")):
        k.begin(grp, anim="Sway", axis="Y", amp=10 * (-s), freq=1.5, pivot=(s * 0.0120, GC - 0.0010, 0.0),
                note=f"{'upper' if s < 0 else 'lower'} wing flaps about local Y +-10 deg, 1.5 Hz (WingU/WingD mirrored -> both flap the same way)")
        for i, (ang, L_, W_) in enumerate(FE):
            a = math.radians(ang); b = (s * 0.0125, GC + 0.0040 - 0.0030 * i)
            tp = (b[0] + s * L_ * math.sin(a), b[1] + L_ * math.cos(a))
            poly, mid = leaf_poly(b, tp, W_, bend=-s * 0.08, n=6, pw=0.55)
            k.slab(poly, 0.0026 - 0.0002 * i, 0.0006, WHITE)
            k.ribbon(mid[1:-2], 0.0009, 0.0026 - 0.0002 * i, 0.0003, PEACH)
        cov = smooth_closed([(s * 0.0110, GC + 0.0070), (s * 0.0200, GC + 0.0060), (s * 0.0250, GC - 0.0030), (s * 0.0220, GC - 0.0100), (s * 0.0130, GC - 0.0090)], 1)
        k.slab(cov, 0.0032, 0.0007, WHITE)
        k.plate(ccw(band([(s * 0.0125, GC + 0.0050), (s * 0.0190, GC + 0.0042), (s * 0.0232, GC - 0.0020)], 0.0024)), 0.0032, 0.0004, 0.0003, BRASS)
        k.end()
    grow(k, s_g, (0.0, GC), 1.30, 0.008, groups=("Heart", "WingU", "WingD")); GC += 0.008
    # ---- grip: white wrap, gold spiral ribbon, pink glow ring
    scollar(k, 0.0080, 0.0200, 0.0110, BRASS)
    k.lathe([(-0.0700, 0.0080), (-0.0690, 0.0094), (-0.0300, 0.0102), (0.0050, 0.0094), (0.0090, 0.0088)], [INK, WRAP, WRAP, WRAP], n=10, rot=0.0)
    k.helix(-0.0665, 0.0070, 3.0, 0.0101, 0.0074, 0.0012, a0=0.0, mats=[BRASS] * 4, n=4, spt=10, hull=False)
    k.tube(-0.0315, -0.0245, 0.0116, 0.0088, PEACH, n=12, ch=0.0006)
    k.tube(-0.0298, -0.0262, 0.0120, 0.0092, n=12, ink=False, glow=True, hull=False)
    # ---- pommel: gold nock + pink fletching
    scollar(k, -0.0760, -0.0690, 0.0100, BRASS)
    k.lathe([(-0.0760, 0.0060), (-0.0770, 0.0062), (-0.1150, 0.0052), (-0.1165, 0.0040)], [INK, BRASS, INK], n=8)
    k.lathe([(-0.1165, 0.0040), (-0.1180, 0.0060), (-0.1230, 0.0060), (-0.1240, 0.0040)], [INK, BRASS, INK], n=8)
    for s in (1, -1):
        vane = [(s * 0.0050, -0.0760), (s * 0.0150, -0.0830), (s * 0.0185, -0.1080), (s * 0.0150, -0.1160), (s * 0.0050, -0.1110)]
        k.slab(ccw(smooth_open(vane, 1)), 0.0022, 0.0006, PEACH)
        for j in range(3):
            yy = -0.0870 - j * 0.0085
            k.plate(ccw(band([(s * 0.0060, yy + 0.0020), (s * 0.0160, yy - 0.0030)], 0.0026)), 0.0022, 0.0004, 0.0003, WHITE)
    tip = (0.0, 0.230)
    body = finishSS(k, sfx(w, T, ea=0.14, eb=0.70, y0=0.050, L=0.160, extra={"Heart": (0, GC, 0.006), "Arrowhead": (0, yc_h, 0.004),
                                                                          "WingU": (-0.040, GC), "WingD": (0.040, GC), "Fletch": (0, -0.100)}), tip=tip)
    return body

# ===================== 3. WISHING STAR — a shooting star: a big gold star with a blue gem turns at the guard, cyan and pink
# comet ribbons swoosh back from it; royal-blue blade with a gold edge and a glowing constellation; small star pommel.
def build_wishstar():
    k = KitF("Stiletto_WishingStar", "wishstar")
    w = lambda t: 0.0120 * (1 - t) ** 0.85 + 0.0016 * math.sin(math.pi * t) * (1 - t)
    path, T, R = sblade(k, w, face=NAVY, edge=BRASS, inlay=BRASS, glow_ts=None)
    pts = [(0.0, 0.18), (0.0030, 0.30), (-0.0025, 0.44), (0.0018, 0.58), (-0.0012, 0.72), (0.0, 0.86)]
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        k.ribbon([(a[0] * (w(a[1]) / 0.010), Yh(a[1])), (b[0] * (w(b[1]) / 0.010), Yh(b[1]))], 0.0008, T(0.5 * (a[1] + b[1])) - 0.0002, 0.0004, WHITE)
    for i, (x, t) in enumerate(pts):
        r = (0.0036, 0.0030, 0.0032, 0.0026, 0.0024, 0.0020)[i]
        g = k.plate(star4(x * (w(t) / 0.010), Yh(t), r, r * 0.30), T(t) + 0.0001, 0.0005, 0.0, WHITE, ink=False, glow=True); to_gem(k, g)
    s_g = snap(k)
    # ---- comet tails (cyan above, pink below), swooshing back from the star
    GC = 0.036
    k.begin("Tails", anim="Sway", axis="Y", amp=6, freq=0.9, pivot=(0.0, GC, 0.0),
            note="comet ribbons flutter about the knife axis (local Y) +-6 deg, 0.9 Hz")
    for s, mat in ((-1, BLUE), (1, PEACH)):
        cpts = [(s * 0.0170, 0.0390), (s * 0.0250, 0.0300), (s * 0.0310, 0.0200), (s * 0.0345, 0.0110), (s * 0.0350, 0.0060)]
        curve_strip(k, smooth_open(cpts, 2), [0.0100, 0.0096, 0.0088, 0.0078, 0.0066, 0.0054, 0.0044, 0.0034, 0.0026, 0.0018, 0.0012, 0.0008, 0.0005, 0.0004][:len(smooth_open(cpts, 2))], 0.0018, 0.0005, mat)
        glow_line(k, smooth_open([(s * 0.0180, 0.0378), (s * 0.0255, 0.0292), (s * 0.0305, 0.0205)], 1), [0.0016, 0.0013, 0.0009, 0.0006, 0.0004, 0.0003], 0.0018)
    k.end()
    # ---- the star (turns slowly)
    k.begin("Star", anim="Spin", axis="Z", speed=25, pivot=(0.0, GC, 0.0),
            note="gold star turns in the blade plane (local Z) 25 deg/s and twinkles (Neon pulse)")
    st = star5(0.0, GC, 0.0270, 0.0120)
    puff(k, smooth_closed(st, 1), 0.0082, BRASS, d=(0.0022, 0.0008))
    k.plate(star5(0.0, GC, 0.0180, 0.0080), 0.0082, 0.0005, 0.0004, STEEL)
    for i in range(5):
        a = math.pi / 2 + 2 * math.pi * i / 5
        k.ribbon([(0.0040 * math.cos(a), GC + 0.0040 * math.sin(a)), (0.0185 * math.cos(a), GC + 0.0185 * math.sin(a))], 0.0010, 0.0087, 0.0003, BRASS)
    k.end()
    k.gem(0.0, GC, 0.0068, 0.0090, h=0.0028, n=10, bezel=BRASS)
    k.ring(0.0, GC, 0.0092, 0.0076, 0.0060, 0.0005, n=20, hull=False, glow=True, ink=False)
    grow(k, s_g, (0.0, GC), 1.30, 0.008, groups=("Tails", "Star")); GC += 0.008
    # ---- grip: royal blue wraps with gold rings, small gold stars
    scollar(k, 0.0080, 0.0170, 0.0110, BRASS)
    k.lathe([(-0.0700, 0.0080), (-0.0690, 0.0094), (-0.0300, 0.0102), (0.0050, 0.0094), (0.0090, 0.0088)], [INK, VIOL, VIOL, VIOL], n=10, rot=0.0)
    for i in range(5):
        y0 = -0.0650 + i * 0.0148
        k.tube(y0, y0 + 0.0100, 0.0106, 0.0082, WRAP, n=10, ch=0.0008, tilt=0.35)
    k.tube(-0.0315, -0.0245, 0.0116, 0.0090, BRASS, n=12, ch=0.0006)
    k.tube(-0.0298, -0.0262, 0.0120, 0.0094, n=12, ink=False, glow=True, hull=False)
    # ---- pommel: gold collar + small star
    scollar(k, -0.0770, -0.0690, 0.0104, BRASS)
    k.lathe([(-0.0770, 0.0060), (-0.0790, 0.0060)], [BRASS], n=10)
    sp = star5(0.0, -0.0880, 0.0132, 0.0060, a0=-math.pi / 2)
    puff(k, smooth_closed(sp, 1), 0.0060, BRASS, d=(0.0016, 0.0006))
    k.gem(0.0, -0.0880, 0.0036, 0.0066, h=0.0016, n=8, bezel=None)
    tip = (0.0, 0.230)
    body = finishSS(k, sfx(w, T, ea=0.18, eb=0.86, extra={"Star": (0, GC, 0.008), "TailU": (-0.045, 0.006), "TailD": (0.045, 0.006), "Pommel": (0, -0.088)}))
    ramp_k(k, "NAVY", 0.050, 0.230, [(0.0, "#A0B0FF"), (0.5, "#FFFFFF"), (1.0, "#FFFFFF")], scr=("#C8E0FF", 0.35, 0.7))
    return body

# ===================== 4. POISON APPLE — the evil queen's apple: glossy red->violet apple with a bite (cream flesh), a leaf and a
# glowing toxic-green skull on its side; dark violet blade with a poison-green edge and vein, glowing drops, green-hot point;
# black grip with a green vine; violet crystal pommel. Skull flickers, a poison drop hangs under the apple.
def apple_poly(cx, cy, R=0.0215):
    pts = []
    bite_c = Vector((cx - (R + 0.0020) * math.sin(math.radians(58)), cy + (R + 0.0020) * math.cos(math.radians(58)))); br = 0.0090
    for i in range(40):
        th = 2 * math.pi * i / 40          # angle from screen-up (-X) going towards +Y
        r = R - 0.0055 * math.exp(-((th) / 0.33) ** 2) - 0.0055 * math.exp(-((th - 2 * math.pi) / 0.33) ** 2) \
            - 0.0018 * math.exp(-((th - math.pi) / 0.55) ** 2)
        p = Vector((cx - r * math.cos(th), cy + r * math.sin(th) * 1.05))
        if (p - bite_c).length < br: p = bite_c + (p - bite_c).normalized() * br
        pts.append((p.x, p.y))
    return ccw(smooth_closed(pts, 1)), bite_c, br
def build_apple():
    k = KitF("Stiletto_PoisonApple", "apple")
    w = lambda t: 0.0112 * (1 - t) ** 0.85 + 0.0010 * math.sin(math.pi * t)
    path, T, R = sblade(k, w, face=NAVY, edge=STEEL, inlay=MINT, glow_ts=(.16, .26, .38, .5, .62, .74, .86))
    for (t, s, sz) in ((0.30, 1, 1.0), (0.48, -1, 0.85), (0.64, 1, 0.7)):     # glowing poison drops on the faces
        cx_, cy_ = s * w(t) * 0.45, Yh(t)
        drop = [(cx_ - 0.0018 * sz, cy_), (cx_ + 0.0010 * sz, cy_ - 0.0022 * sz), (cx_ + 0.0040 * sz, cy_), (cx_ + 0.0010 * sz, cy_ + 0.0022 * sz)]
        if s < 0: drop = [(2 * cx_ - x, y) for (x, y) in drop]
        k.plate(ccw(smooth_closed(drop, 1)), T(t) * 0.86, 0.0004, 0.0, MINT, ink=False, glow=True)
    s_g = snap(k)
    # ---- the apple: round 3D apple (surface of revolution about its stem axis = screen up), cream bite, leaf, glowing skull
    AC = 0.0395
    prof = [(-0.0215, 0.0001), (-0.0205, 0.0080), (-0.0170, 0.0165), (-0.0090, 0.0232), (0.0010, 0.0264), (0.0100, 0.0258),
            (0.0160, 0.0226), (0.0195, 0.0150), (0.0190, 0.0070), (0.0150, 0.0001)]
    def rv(v):
        for (a, ra), (b, rb) in zip(prof[:-2], prof[1:-1]):
            if a <= v <= b: return ra + (rb - ra) * (v - a) / (b - a)
        return 0.0
    ZK = 0.72
    def zs(u, v): return ZK * math.sqrt(max(0.0, rv(v) ** 2 - u * u))
    def AP(u, v): return (-v, AC + u)                       # apple-local (u = along knife, v = up) -> world xy
    ap = k.lathe(prof, [RED] * 9, n=16, rzk=ZK, rot=0.0)
    xf(ap, Matrix.Translation((0.0, AC, 0.0)) @ Matrix.Rotation(math.pi / 2, 4, 'Z'))
    # bite (cream flesh with tooth scallops + 2 seeds) on the upper-front shoulder
    bu, bv = 0.0120, 0.0110
    bz = zs(bu, bv)
    fl = [AP(bu + 0.0080 * math.cos(a) * (1 + 0.10 * math.cos(5 * a)), bv + 0.0062 * math.sin(a) * (1 + 0.10 * math.cos(5 * a))) for a in lin_(0, 2 * math.pi, 20)[:-1]]
    k.plate(ccw(fl), bz - 0.0016, 0.0016, 0.0004, WHITE)
    for e in (-1, 1): k.disc(*AP(bu + e * 0.0020, bv - 0.0004), 0.0010, bz + 0.0002, 0.0003, 0.0, WRAP, n=6, ink=False)
    gz = zs(-0.0090, 0.0090)
    k.plate(ccw(ell(*AP(-0.0090, 0.0090), 0.0024, 0.0048, 0.7, 10)), gz - 0.0010, 0.0010, 0.0, WHITE, ink=False)   # gloss
    # stem + leaf on top
    tubeXY(k, [(*AP(0.0, 0.0130), 0.0), (*AP(-0.0008, 0.0215), 0.0), (*AP(-0.0030, 0.0275), 0.0)], [0.0022, 0.0019, 0.0016], WRAP, n=8, rzk=0.9)
    lp, lm = leaf_poly(AP(0.0, 0.0215), AP(0.0185, 0.0300), 0.0120, bend=0.12, n=8, pw=0.6)
    k.slab(lp, 0.0018, 0.0006, MINT)
    k.ribbon(lm[1:-1], 0.0008, 0.0018, 0.0003, WRAP)
    # glowing skull on the apple's side (flickers)
    SK = AP(-0.0010, -0.0020); sz = zs(0.0, -0.0020) - 0.0012
    k.begin("Skull", anim="Pulse", amp=0.08, freq=0.7, pivot=(SK[0], SK[1], 0.0),
            note="toxic skull 'appears': scale 1 -> 1.08 + Neon brightness flicker 0.7 Hz")
    cran = ccw(ell(SK[0] - 0.0018, SK[1], 0.0092, 0.0096, 0.0, 16))
    jaw = ccw([(SK[0] + 0.0050, SK[1] - 0.0052), (SK[0] + 0.0115, SK[1] - 0.0046), (SK[0] + 0.0115, SK[1] + 0.0046), (SK[0] + 0.0050, SK[1] + 0.0052)])
    for poly in (cran, jaw):
        k.plate(poly, sz, 0.0010, 0.0, MINT, ink=False, glow=True)
    for e in (-1, 1):
        k.disc(SK[0] - 0.0016, SK[1] + e * 0.0040, 0.0028, sz + 0.0010, 0.0004, 0.0, GUN, n=10, ink=False)
    k.plate(ccw([(SK[0] + 0.0032, SK[1]), (SK[0] + 0.0054, SK[1] - 0.0014), (SK[0] + 0.0054, SK[1] + 0.0014)]), sz + 0.0010, 0.0004, 0.0, GUN, ink=False)
    for j_ in (-1, 0, 1):
        k.ribbon([(SK[0] + 0.0072, SK[1] + j_ * 0.0028), (SK[0] + 0.0110, SK[1] + j_ * 0.0028)], 0.0009, sz + 0.0010, 0.0003, GUN)
    k.end()
    # poison drop hanging under the apple
    k.begin("Drip", anim="Float", axis="X", amp=0.0020, freq=0.6, pivot=(0.0270, AC + 0.0060, 0.0),
            note="poison drop swells and slides down along local X 2 mm, 0.6 Hz; VFX drop falls on the peak")
    drop = smooth_closed([(0.0195, AC + 0.0060), (0.0262, AC + 0.0098), (0.0310, AC + 0.0060), (0.0262, AC + 0.0022)], 1)
    k.slab(ccw(drop), 0.0034, 0.0, MINT, hull=False, glow=True, ink=False)
    k.end()
    # ---- grip: black with a green vine and two leaves
    scollar(k, 0.0080, 0.0130, 0.0110, BRASS)
    k.lathe([(-0.0700, 0.0080), (-0.0690, 0.0094), (-0.0300, 0.0102), (0.0050, 0.0094), (0.0090, 0.0088)], [INK, GUN, GUN, GUN], n=10, rot=0.0)
    k.helix(-0.0665, 0.0070, 2.5, 0.0102, 0.0076, 0.0016, a0=0.0, mats=[MINT] * 5, n=5, spt=10, hull=False)
    for (y, s) in ((-0.0450, 1), (-0.0150, -1)):
        lp, lm = leaf_poly((s * 0.0090, y), (s * 0.0190, y + 0.0110), 0.0070, bend=0.10, n=6, pw=0.6)
        k.slab(lp, 0.0014, 0.0005, MINT)
    k.tube(-0.0315, -0.0245, 0.0116, 0.0088, VIOL, n=12, ch=0.0006)
    k.tube(-0.0298, -0.0262, 0.0120, 0.0092, n=12, ink=False, glow=True, hull=False)
    # ---- pommel: violet crystal (gem)
    scollar(k, -0.0770, -0.0690, 0.0106, VIOL)
    k.lathe([(-0.0770, 0.0060), (-0.0790, 0.0090), (-0.0810, 0.0060)], [INK, BRASS], n=8)
    g = k.lathe([(-0.0800, 0.0050), (-0.0840, 0.0090), (-0.0960, 0.0082), (-0.1100, 0.0004)], [VIOL, VIOL, VIOL], n=6, rot=0.0, rzk=0.85, hull=False, glow=True)
    to_gem(k, g)
    body = finishSS(k, sfx(w, T, ea=0.16, eb=0.86, extra={"Apple": (0, AC, 0.012), "Skull": (SK[0], SK[1], 0.012), "Drip": (0.028, AC + 0.004),
                                                         "Crystal": (0, -0.095)}))
    ramp_k(k, "RED", 0.022, -0.020, [(0.0, "#FFFFFF"), (0.45, "#FFD0E0"), (1.0, "#8A50E8")], axis="X")
    ramp_k(k, "NAVY", 0.050, 0.230, [(0.0, "#FFFFFF"), (0.7, "#FFFFFF"), (1.0, "#C0FFB0")], scr=("#7CFF40", 0.85, 0.72))
    return body

BUILDERS.update({"Stiletto_IceQueen": build_icequeen, "Stiletto_Cupid": build_cupid, "Stiletto_WishingStar": build_wishstar, "Stiletto_PoisonApple": build_apple})
NAMES.update({"Stiletto_IceQueen": "5_icequeen", "Stiletto_Cupid": "6_cupid", "Stiletto_WishingStar": "7_wishingstar", "Stiletto_PoisonApple": "8_poisonapple"})
