# v3 final — 3 skins. Units m, pre-shift coords: +Y = tip, +X = bottom in the side view (screen up = -X), Z = thickness.
# Q(u, v): upright picture coords -> world (x = -v, y = u).
import bpy, math
from mathutils import Vector, Matrix

def Q(u, v): return (-v, u)
def QQ(pts): return ccw([Q(u, v) for (u, v) in pts])
def QL(pts): return [Q(u, v) for (u, v) in pts]
def qbez(a, b, c, n):
    return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t * t * b[1]) for t in lin_(0, 1, n)]
def tube_ring(k, y0, y1, rx, rz, mat, n=10, ch=0.0007, tilt=0.0, hull=True):
    return k.tube(y0, y1, rx, rz, mat, n=n, ch=ch, tilt=tilt, hull=hull)

GLOW_COL.update({
  "fireglow": ("#FF6A12", "#FFF4C8"), "iceglow": ("#2ED8FF", "#F0FFFF"),
  "phoenixfire": ("#FF7A14", "#FFF6CC"), "phoenixsun": ("#5A4CFF", "#EAE6FF"),
  "garglow": ("#FF2A3C", "#FFD8C0"), "gareye": ("#FF1A1A", "#FFF0A0")})

# ===================================================================================================================
# 1. TWIN FANG «FIRE & ICE» — the knife IS a clash of two elements: the front blade is a living flame (3 big back-swept tongues,
#    red -> orange -> yellow layers, white-hot core), the rear blade is a faceted ice crystal (frost vein, ice spurs at its root);
#    they meet in a gold yin-yang medallion of fire and ice on the grip (grip half red, half blue).
#    ANIM: Medallion Spin (Z), Embers Orbit around the flame, Frost shards Orbit around the ice.
# ===================================================================================================================
FP = dict(TIP=0.199, RTIP=-0.170, F0=0.036, I0=-0.050, MR=0.0170, FH=0.0030, ICE_R=0.0172)
SKINS["v3_fireice"] = dict(glow="fireglow", gem="iceglow", rim="#FFE8F0", pal={
    "RED":   ("#5A0012", "#E2162E", "#FF5A3C", "#FFD2B0"),     # outer flame (crimson -> red)
    "PEACH": ("#8A2600", "#FF7010", "#FFAC3C", "#FFF0D0"),     # mid flame (orange)
    "FIREY": ("#9A5200", "#FFCE1A", "#FFF07A", "#FFFFF2"),     # inner flame (yellow)
    "BLUE":  ("#06307A", "#168CF0", "#5CD2FF", "#E2FAFF"),     # ice body (azure)
    "STEEL": ("#1A62B0", "#7CD6FF", "#D8F6FF", "#FFFFFF"),     # ice lit facets (bright cyan)
    "NAVY":  ("#04124A", "#0C3AA8", "#2A78E6", "#A8D8FF"),     # ice deep facets
    "BRASS": ("#6A2A00", "#E08A0A", "#FFC830", "#FFF0A0"),     # gold (saturated)
    "GUN":   ("#0A0614", "#1E1430", "#3C2C58", "#9A88C0"),     # grip core (ramped red <-> blue)
    "WRAP":  ("#4A0008", "#C0122A", "#FF4A3A", "#FFC8B0"),     # fire-half wraps
    "VIOL":  ("#041A5A", "#1250C8", "#3C94FF", "#C8E6FF"),     # ice-half wraps
    "WHITE": ("#C88A40", "#FFF0C8", "#FFFCEE", "#FFFFFF")})     # white-hot flame core (warm)

def tongue(A, T, B, fb=0.20, bb=0.12, n=5):
    """flame tongue (upright coords): front edge A->T bulges outward by fb*|AT|, back edge T->B bows inward by bb*|TB| (crescent), sharp tip T."""
    def ctrl(P0, P1, f):
        mx, my = (P0[0] + P1[0]) / 2, (P0[1] + P1[1]) / 2; dx, dy = P1[0] - P0[0], P1[1] - P0[1]; L = math.hypot(dx, dy)
        nx, ny = dy / L, -dx / L
        return (mx + nx * f * L, my + ny * f * L)
    return qbez(A, T, ctrl(A, T, fb), n)[1:] + qbez(T, B, ctrl(T, B, -bb), n)[1:]
def flame_shape(bot, top_start, licks, top_end, low=None):
    """bot: [(u,v)] root -> tip (cutting edge); low = (A, T, B) root tongue under the blade given in the root->tip travel order (B, T, A);
    top_start: points from the tip backwards; licks: [(A, T, B, fb, bb)]; top_end: points to the root."""
    pts = [bot[0]]
    if low:
        Bq, Tq, Aq = low
        pts += tongue(Bq, Tq, Aq, 0.12, -0.16, 5)
    pts += bot[1:]
    pts += top_start
    for (A, T, B, fb, bb) in licks: pts += [A] + tongue(A, T, B, fb, bb, 5)
    pts += top_end
    out = []
    for q in pts:
        if not out or math.hypot(q[0] - out[-1][0], q[1] - out[-1][1]) > 1e-5: out.append(q)
    if math.hypot(out[0][0] - out[-1][0], out[0][1] - out[-1][1]) < 1e-5: out.pop()
    return out
FIRE_OUT = dict(bot=[(0.036, -0.0130), (0.048, -0.0172), (0.074, -0.0212), (0.100, -0.0205), (0.126, -0.0172), (0.150, -0.0122),
                     (0.171, -0.0070), (0.188, -0.0026), (0.199, 0.0)],
                low=((0.048, -0.0172), (0.036, -0.0440), (0.074, -0.0212)),
                top_start=[(0.187, 0.0036), (0.175, 0.0076)],
                licks=[((0.166, 0.0100), (0.134, 0.0350), (0.140, 0.0162), 0.22, 0.10),
                       ((0.140, 0.0162), (0.092, 0.0470), (0.102, 0.0200), 0.22, 0.10),
                       ((0.102, 0.0200), (0.046, 0.0520), (0.058, 0.0186), 0.22, 0.10)],
                top_end=[(0.046, 0.0158), (0.036, 0.0130)])
FIRE_MID = dict(bot=[(0.040, -0.0100), (0.060, -0.0150), (0.090, -0.0160), (0.120, -0.0130), (0.148, -0.0085), (0.168, -0.0040), (0.184, 0.0003)],
                low=((0.054, -0.0132), (0.046, -0.0300), (0.074, -0.0158)),
                top_start=[(0.170, 0.0040)],
                licks=[((0.158, 0.0072), (0.130, 0.0250), (0.134, 0.0118), 0.22, 0.10),
                       ((0.134, 0.0118), (0.094, 0.0340), (0.100, 0.0150), 0.22, 0.10),
                       ((0.100, 0.0150), (0.058, 0.0380), (0.066, 0.0140), 0.22, 0.10)],
                top_end=[(0.052, 0.0118), (0.040, 0.0100)])
FIRE_IN = dict(bot=[(0.044, -0.0066), (0.064, -0.0094), (0.094, -0.0098), (0.124, -0.0070), (0.150, -0.0032), (0.168, 0.0006)],
               top_start=[(0.152, 0.0042)],
               licks=[((0.138, 0.0068), (0.112, 0.0190), (0.116, 0.0090), 0.20, 0.10),
                      ((0.110, 0.0094), (0.072, 0.0250), (0.078, 0.0100), 0.20, 0.10)],
               top_end=[(0.056, 0.0080), (0.044, 0.0066)])

def build_fireice():
    k = KitV3("TwinFang_FireIce", "v3_fireice")
    F0, T, RT, I0 = FP["F0"], FP["TIP"], FP["RTIP"], FP["I0"]
    h = FP["FH"]
    # ---------------- FIRE blade: layered living flame
    outer = flame_shape(**FIRE_OUT)
    puff(k, QQ(outer), h, RED, side=RED, d=(0.0010, 0.0004))
    k.plate(QQ(flame_shape(**FIRE_MID)), h, 0.0006, 0.0004, PEACH)
    k.plate(QQ(flame_shape(**FIRE_IN)), h + 0.0006, 0.0006, 0.0004, FIREY)
    cpoly, _ = leaf_poly(Q(F0 + 0.010, -0.0010), Q(F0 + 0.120, 0.0012), 0.0110, bend=0.05, n=8, pw=0.9)
    k.plate(cpoly, h + 0.0012, 0.0005, 0.0003, WHITE)
    lpoly, _ = leaf_poly(Q(F0 + 0.016, -0.0008), Q(F0 + 0.104, 0.0010), 0.0040, bend=0.05, n=6, pw=0.9)
    glow_plate(k, lpoly, h + 0.0017, 0.0003)
    # ---------------- ICE blade: faceted crystal along -Y + frost vein + ice spurs at its root
    prof = [(I0, 0.0090), (I0 - 0.005, 0.0130), (I0 - 0.028, 0.0188), (I0 - 0.058, 0.0182), (I0 - 0.086, 0.0118), (I0 - 0.105, 0.0056), (RT, 0.0001)]
    IM = [NAVY, BLUE, STEEL, STEEL, BLUE, NAVY]
    RZ = 0.56
    crystal(k, prof, n=6, rzk=RZ, mats=IM)
    def rI(y):
        for (y0_, r0_), (y1_, r1_) in zip(prof, prof[1:]):
            if y1_ <= y <= y0_: return r0_ + (r1_ - r0_) * (y - y0_) / (y1_ - y0_)
        return 0.0
    vein = [(0.0, y, 0.866 * RZ * rI(y)) for y in lin_(I0 - 0.004, RT + 0.018, 9)]
    zline(k, vein, [0.0024 * (1 - 0.7 * i / 9) for i in range(10)], gem=True)
    for (ya, yb, side) in ((I0 - 0.026, I0 - 0.046, 1), (I0 - 0.052, I0 - 0.072, -1)):
        br = [(side * 0.0034 * f, ya + (yb - ya) * f, 0.866 * RZ * rI(ya + (yb - ya) * f)) for f in lin_(0, 1, 3)]
        zline(k, br, 0.0013, gem=True)
    ya = I0 - 0.018; hw = rI(ya) * 0.42
    k.plate(QQ([(ya, hw), (ya - 0.004, hw), (ya - 0.016, -hw), (ya - 0.012, -hw)]), 0.866 * RZ * rI(ya) + 0.0001, 0.0003, 0.0, STEEL, ink=False)
    # ice spikes: angular crystals leaning TOWARD the centre - the mirror of the back-swept flame tongues (they clash at the medallion)
    spurs = []
    for (adeg, ln, r_, uu, vv) in ((70, 0.044, 0.0070, -0.064, 0.0050), (50, 0.030, 0.0056, -0.094, 0.0040), (-66, 0.036, 0.0064, -0.062, -0.0050)):
        a = math.radians(adeg)
        sp = crystal(k, [(0.0, r_ * 0.75), (0.004, r_), (ln * 0.60, r_ * 1.04), (ln, 0.0001)], n=6, rzk=0.70, mats=IM)
        bx, by = Q(uu, vv); xf(sp, Matrix.Translation((bx, by, 0)) @ Matrix.Rotation(a, 4, 'Z'))
        spurs.append(Q(uu + ln * math.cos(a), vv + ln * math.sin(a)))
    # ---------------- grip: half fire (red wraps), half ice (blue wraps), gold ferrules
    k.tube(-0.0470, 0.0345, 0.0102, 0.0078, GUN, n=10, ink=False)
    for (a, b, mat, tl) in ((0.0100, 0.0335, WRAP, 0.35), (-0.0465, -0.0240, VIOL, -0.35)):
        n_ = 3; gap = 0.0010; L = (b - a - (n_ - 1) * gap) / n_
        for i in range(n_):
            ya = a + i * (L + gap); k.tube(ya, ya + L, 0.0118, 0.0092, mat, n=8, ch=0.0008, tilt=tl)
    k.lathe([(0.0330, 0.0112), (0.0336, 0.0126), (0.0392, 0.0126), (0.0398, 0.0112)], [INK, BRASS, INK], n=12, rzk=0.80)
    k.lathe([(-0.0535, 0.0112), (-0.0529, 0.0126), (-0.0473, 0.0126), (-0.0467, 0.0112)], [INK, BRASS, INK], n=12, rzk=0.80)
    # ---------------- centre: gold yin-yang medallion of fire and ice (spins)
    MR = FP["MR"]
    k.begin("Medallion", anim="Spin", axis="Z", speed=90, pivot=(0.0, YC, 0.0),
            note="yin-yang of fire and ice spins in the knife plane (local Z = medallion normal) 90 deg/s; x3 on throw")
    k.slab(circle(0.0, YC, MR, 28), 0.0088, 0.0008, BRASS, side=PEACH)
    k.ring(0.0, YC, MR - 0.0002, MR - 0.0026, 0.0092, 0.0004, BRASS, n=28, hull=False)
    r = MR - 0.0030; hr = r / 2
    def yin(side):
        """half of the yin-yang in upright coords (u right, v up) centred at 0: side=+1 -> right (fire) half."""
        pts = [(side * r * math.cos(math.radians(a)), r * math.sin(math.radians(a))) for a in lin_(90, -90, 14)]       # big arc top -> bottom
        pts += [(side * -hr * math.sin(math.radians(a)), -hr + hr * math.cos(math.radians(a))) for a in lin_(180, 0, 8)[1:-1]]   # bottom bulge into the other half
        pts += [(0.0, 0.0)]
        pts += [(side * hr * math.sin(math.radians(a)), hr - hr * math.cos(math.radians(a))) for a in lin_(0, 180, 8)[1:-1]]     # top bite
        return pts
    fire = ccw([Q(YC + u, v) for (u, v) in yin(1)]); ice = ccw([Q(YC - u, -v) for (u, v) in yin(1)])
    glow_plate(k, fire, 0.0092, 0.0007)
    glow_plate(k, ice, 0.0092, 0.0007, gem=True)
    glow_plate(k, circle(*Q(YC, hr), 0.0022, 10), 0.0100, 0.0004)              # fire dot in the ice half (top = fire's tail? -> visible both)
    glow_plate(k, circle(*Q(YC, -hr), 0.0022, 10), 0.0100, 0.0004, gem=True)
    k.end()
    # ---------------- embers orbit the flame, frost shards orbit the ice
    k.begin("Embers", anim="Orbit", axis="Y", speed=110, pivot=(0.0, 0.118, 0.0),
            note="3 ember flames circle the fire blade about the knife axis (local Y) 110 deg/s; x2.5 on throw")
    for i, (a, yy_, s) in enumerate(((0.3, 0.104, 1.0), (2.4, 0.128, 0.8), (4.4, 0.146, 0.65))):
        s0 = snap(k)
        fp = flame_poly(Q(yy_ + 0.006 * s, 0.0), (0, -1), 0.022 * s, 0.011 * s, curl=0.18, n=5)
        k.slab(fp, 0.0012, 0.0004, PEACH, hull=True)
        glow_plate(k, flame_poly(Q(yy_ + 0.005 * s, 0.0), (0, -1), 0.013 * s, 0.006 * s, curl=0.18, n=4), 0.0012, 0.0003)
        xform_since(k, s0, rotY_about((0.0, yy_, 0.0), a) @ Matrix.Translation((-0.031, 0.0, 0.0)))
    k.end()
    k.begin("Frost", anim="Orbit", axis="Y", speed=-80, pivot=(0.0, -0.112, 0.0),
            note="3 ice shards circle the ice blade about the knife axis (local Y) -80 deg/s (opposite to the embers)")
    for i, (a, yy_, s) in enumerate(((1.2, -0.096, 1.0), (3.3, -0.118, 0.85), (5.3, -0.136, 0.7))):
        s0 = snap(k)
        sp = crystal(k, [(-0.008 * s, 0.0001), (-0.0025 * s, 0.0040 * s), (0.0025 * s, 0.0040 * s), (0.008 * s, 0.0001)], n=6, rzk=0.72,
                     mats=[STEEL, BLUE, STEEL, WHITE, BLUE, NAVY])
        xf(sp, Matrix.Translation((0.0, yy_, 0.0)) @ Matrix.Rotation(0.5, 4, 'X'))
        xform_since(k, s0, rotY_about((0.0, yy_, 0.0), a) @ Matrix.Translation((-0.029, 0.0, 0.0)))
    k.end()
    tip = (0.0, T); tip2 = (0.0, RT)
    fx = vfx(tip, aura=(0, YC), ew=0.016, ey=0.100,
             ea=(0.0, 0.080, h + 0.0014), eb=(0.0, -0.100, 0.0110),
             extra={"Spark2": tip2, "Medallion": (0.0, YC, 0.0110), "Clash": (0.0, YC), "FireRoot": (0.0, F0 + 0.010),
                    "IceRoot": (0.0, I0 - 0.010), "Lick1": Q(0.051, 0.0465), "Lick2": Q(0.095, 0.0425), "Lick3": Q(0.134, 0.0305),
                    "LickLow": Q(0.040, -0.0410), "IceSpikeA": spurs[0], "IceSpikeB": spurs[1], "IceSpikeC": spurs[2]})
    body = finishV(k, fx, tip, "TW")
    gy = -GRIP_L[1]
    ramp_tweak("v3_fireice", "RED", F0, T, [(0.0, "#FFD0E0"), (0.5, "#FFFFFF"), (1.0, "#FFE8C8")], gy=gy)
    ramp_tweak("v3_fireice", "GUN", -0.046, 0.034, [(0.0, "#3A7AFF"), (0.40, "#8A5AFF"), (0.60, "#FF5AA0"), (1.0, "#FF4A2A")], gy=gy)
    ramp_tweak("v3_fireice", "BLUE", I0, RT, [(0.0, "#FFFFFF"), (1.0, "#C8F4FF")], scr=("#FFFFFF", 0.35, 0.55), gy=gy)
    return body
BUILDERS["TwinFang_FireIce"] = build_fireice; NAMES["TwinFang_FireIce"] = "1_fireice"

# ===================================================================================================================
# 2. ROYAL STILETTO «PHOENIX FEATHER» — the knife IS a phoenix quill pen: blade = a long fire feather (crimson -> orange -> gold vane,
#    glowing golden rachis, painted barbs), guard = a pinwheel burst of flame tongues around a white-hot sun gem,
#    handle = ivory quill with a flame-red spiral and gold bands, pommel = a gold pen nib.
#    ANIM: Core Pulse (sun gem), Flare Sway (flame burst flickers), Embers Orbit around the feather.
# ===================================================================================================================
PP_ = dict(TIP=0.240, Y0=0.044, NIB=-0.128, WU=0.0255, WL=0.0195, MC=0.028)
SKINS["v3_phoenix"] = dict(glow="phoenixfire", gem="phoenixsun", rim="#FFE6D0", pal={
    "RED":   ("#4A0030", "#D0103E", "#FF4A5A", "#FFC8D0"),     # vane outer (crimson-magenta)
    "PEACH": ("#8A2400", "#FF6A0E", "#FFA83A", "#FFEED0"),     # vane mid (orange)
    "FIREY": ("#9A5600", "#FFC81A", "#FFEC6A", "#FFFFF0"),     # vane inner (gold-yellow)
    "BRASS": ("#7A3A00", "#E89A14", "#FFD448", "#FFF8D0"),     # gold
    "WHITE": ("#8A4A10", "#F0B460", "#FFE0A8", "#FFF8E8"),     # amber-gold quill / rachis
    "WRAP":  ("#5A0010", "#C8142A", "#FF5040", "#FFD0C0"),     # flame-red spiral on the quill
    "GUN":   ("#2A0606", "#5A1410", "#8A2C1C", "#D07A60"),     # dark ember (nib slit, inner flare)
    "VIOL":  ("#140A5A", "#3E2ED8", "#7E72FF", "#DCD8FF"),     # cold blue-violet accent (inner border, eye, core ring)
    "STEEL": ("#7A3A00", "#E89A14", "#FFD448", "#FFF8D0"), "NAVY": ("#2A0606", "#5A1410", "#8A2C1C", "#D07A60"),
    "BLUE":  ("#7A3A00", "#E89A14", "#FFD448", "#FFF8D0")})

def ph_vane(t):
    """(centre v, upper half-width, lower half-width) of the feather at t in 0..1 (upright coords)."""
    c = -0.0030 * t * t
    env = math.sin(math.pi * min(1.0, 0.16 + 0.84 * t)) ** 0.75 * (1 - t) ** 0.30 if t < 1 else 0.0
    root = 0.42 + 0.58 * min(1.0, t / 0.16)
    return c, PP_["WU"] * env * root, PP_["WL"] * env * root

def flare_tongue(uc, adeg, r0, L, w, curl, n=4):
    """flame tongue radiating from (uc, 0) at angle adeg (upright coords): crescent with a sharp curled tip."""
    A = (r0, -w / 2); T = (L, curl * L); B = (r0, w / 2)
    loc = [A] + tongue(A, T, B, 0.26, 0.10, n) + [(r0 * 0.4, 0.0)]
    ca, sa = math.cos(math.radians(adeg)), math.sin(math.radians(adeg))
    return [(uc + a_ * ca - s_ * sa, a_ * sa + s_ * ca) for (a_, s_) in loc]

def build_phoenix():
    k = KitV3("Stiletto_Phoenix", "v3_phoenix")
    Y0, T, NIB, MC = PP_["Y0"], PP_["TIP"], PP_["NIB"], PP_["MC"]
    L = T - Y0
    ts = [0, .05, .13, .23, .35, .47, .59, .70, .80, .88, .94, .98]
    def U_(t): return Y0 + L * t
    def outline(fu, fl, ts_=ts, tip=True):
        up = [(U_(t), ph_vane(t)[0] + fu * ph_vane(t)[1]) for t in ts_]
        lo = [(U_(t), ph_vane(t)[0] - fl * ph_vane(t)[2]) for t in ts_]
        return lo + ([(T, ph_vane(1)[0])] if tip else []) + up[::-1]
    h = 0.0030
    puff(k, QQ(outline(1, 1)), h, RED, side=RED, d=(0.0012, 0.0005))
    mid_ts = [0.03 + 0.93 * t for t in ts]
    k.plate(QQ([(U_(t), ph_vane(t)[0] + 0.70 * ph_vane(t)[1]) for t in mid_ts][::-1] + [(U_(t), ph_vane(t)[0] - 0.66 * ph_vane(t)[2]) for t in mid_ts]),
            h, 0.0006, 0.0004, PEACH)
    vb_ts = [0.04 + 0.88 * t for t in ts]
    k.plate(QQ([(U_(t), ph_vane(t)[0] + 0.46 * ph_vane(t)[1]) for t in vb_ts][::-1] + [(U_(t), ph_vane(t)[0] - 0.44 * ph_vane(t)[2]) for t in vb_ts]),
            h + 0.0003, 0.0006, 0.0004, VIOL)
    in_ts = [0.05 + 0.85 * t for t in ts]
    k.plate(QQ([(U_(t), ph_vane(t)[0] + 0.36 * ph_vane(t)[1]) for t in in_ts][::-1] + [(U_(t), ph_vane(t)[0] - 0.34 * ph_vane(t)[2]) for t in in_ts]),
            h + 0.0006, 0.0006, 0.0004, FIREY)
    # rachis: raised ivory-gold shaft with a glowing core line
    rts = lin_(0.0, 0.95, 12)
    k.plate(band(QL([(U_(t), ph_vane(t)[0]) for t in rts]), [0.0036 * (1 - 0.75 * t) + 0.0006 for t in rts]), h + 0.0012, 0.0006, 0.0004, WHITE)
    glow_plate(k, band(QL([(U_(t), ph_vane(t)[0]) for t in lin_(0.02, 0.88, 10)]), [0.0016 * (1 - 0.7 * t) + 0.0003 for t in lin_(0.02, 0.88, 10)]), h + 0.0018, 0.0003, gem=True)
    # barbs: painted ink strokes angled toward the tip (inside the outline -> no notches in the silhouette)
    for side, fw in ((1, 1), (-1, 1)):
        for t0 in (0.16, 0.32, 0.48, 0.66, 0.80):
            c, wu, wl = ph_vane(t0); w = wu if side > 0 else wl
            a = (U_(t0), c + side * 0.22 * w); b = (U_(t0) + 0.42 * w + 0.010, c + side * 0.86 * w)
            k.ribbon(QL([a, b]), 0.0009, h + 0.0006, 0.0003, INK)
    # burning edges: neon strip just inside the vane outline (top and bottom), fading toward the tip
    for side in (1, -1):
        ets = lin_(0.06, 0.90, 11)
        pts_ = [(U_(t), ph_vane(t)[0] + side * (ph_vane(t)[1] if side > 0 else ph_vane(t)[2]) * 0.90 - side * 0.0010) for t in ets]
        glow_plate(k, band(QL(pts_), [0.0022 * (1 - 0.55 * i / 11) for i in range(12)]), h, 0.0004)
    # phoenix 'eye' on the feather: ember ring, gold ring, glowing heart
    ex = U_(0.60); ec = ph_vane(0.60)[0]
    k.plate(QQ([(ex + 0.016 * math.cos(a_), ec + 0.0085 * math.sin(a_)) for a_ in lin_(0, 2 * math.pi, 16)[:-1]]), h + 0.0012, 0.0005, 0.0004, VIOL)
    k.plate(QQ([(ex + 0.0115 * math.cos(a_), ec + 0.0060 * math.sin(a_)) for a_ in lin_(0, 2 * math.pi, 14)[:-1]]), h + 0.0017, 0.0005, 0.0003, FIREY)
    glow_plate(k, QQ([(ex + 0.0070 * math.cos(a_), ec + 0.0036 * math.sin(a_)) for a_ in lin_(0, 2 * math.pi, 12)[:-1]]), h + 0.0022, 0.0004, gem=True)
    # ---------------- guard: pinwheel flame burst around a white-hot sun gem
    k.begin("Flare", anim="Sway", axis="Z", amp=6, freq=1.2, pivot=(0.0, MC, 0.0),
            note="flame burst flickers: sway in the knife plane (local Z) +-6 deg, 1.2 Hz; on throw a quick +15 deg whirl")
    tongues = [(90, 0.043, 0.0230), (-90, 0.039, 0.0215), (32, 0.031, 0.0180), (-32, 0.029, 0.0170), (118, 0.024, 0.0160), (-118, 0.022, 0.0150)]
    for (adeg, ln, w) in tongues:
        k.slab(QQ(flare_tongue(MC, adeg, 0.005, ln, w, 0.30, n=3)), 0.0040, 0.0008, RED)
        k.plate(QQ(flare_tongue(MC, adeg, 0.006, ln * 0.66, w * 0.52, 0.30, n=3)), 0.0040, 0.0005, 0.0004, FIREY)
    k.slab(circle(*Q(MC, 0.0), 0.0118, 18), 0.0052, 0.0008, PEACH)
    k.end()
    k.ring(*Q(MC, 0.0), 0.0112, 0.0086, 0.0068, 0.0006, BRASS, n=20)
    k.slab(circle(*Q(MC, 0.0), 0.0092, 18), 0.0064, 0.0006, VIOL, hull=False)
    k.begin("Core", anim="Pulse", amp=0.15, freq=1.4, pivot=(*Q(MC, 0.0), 0.0),
            note="white-hot sun gem breathes: scale 1 -> 1.15, 1.4 Hz; flash on throw")
    gemshape(k, circle(*Q(MC, 0.0), 0.0086, 16), 0.0062, 0.0032, 0.0040)
    k.end()
    # collar between flare and feather root
    k.lathe([(0.012, 0.0100), (0.014, 0.0112), (0.024, 0.0112), (0.026, 0.0100)], [INK, BRASS, INK], n=12, rzk=0.80)
    # ---------------- handle: ivory quill with a flame-red spiral + gold bands
    k.tube(-0.100, 0.014, 0.0094, 0.0086, WHITE, n=12, ch=0.0008)
    k.helix(-0.090, 0.004, 2.25, 0.0094, 0.0086, 0.0030, a0=0.0, mats=[WRAP] * 5, n=5, spt=10)
    for (ya, yb) in ((-0.100, -0.093), (-0.072, -0.068), (-0.048, -0.040), (-0.020, -0.016), (0.005, 0.012)):
        k.lathe([(ya, 0.0098), (ya + 0.0006, 0.0110), (yb - 0.0006, 0.0110), (yb, 0.0098)], [INK, BRASS, INK], n=10, rzk=0.88)
        k.lathe([(0.5 * (ya + yb) - 0.0004, 0.0111), (0.5 * (ya + yb) + 0.0004, 0.0111)], [INK], n=10, rzk=0.88, hull=False)    # engraved groove
    for yc_ in (-0.044,):
        k.plate(ccw([(0.0, yc_ - 0.0042), (0.0034, yc_), (0.0, yc_ + 0.0042), (-0.0034, yc_)]), 0.0088, 0.0006, 0.0004, BRASS)
        gemshape(k, ccw([(0.0, yc_ - 0.0024), (0.0019, yc_), (0.0, yc_ + 0.0024), (-0.0019, yc_)]), 0.0094, 0.0010, 0.0010)
    for yc_ in (-0.084, -0.058, -0.030, -0.004):
        k.plate(ccw([(0.0, yc_ - 0.0050), (0.0026, yc_), (0.0, yc_ + 0.0050), (-0.0026, yc_)]), 0.0086, 0.0005, 0.0003, BRASS)
    # ---------------- pommel: gold pen nib
    nib = smooth_closed([(-0.0078, -0.0995), (0.0078, -0.0995), (0.0074, -0.1080), (0.0040, -0.1180), (0.0006, -0.1265), (-0.0006, -0.1265),
                         (-0.0040, -0.1180), (-0.0074, -0.1080)], 1)
    nib = [(x, y) for (x, y) in nib]
    nib = ccw(nib)
    puff(k, nib, 0.0052, BRASS, d=(0.0014, 0.0005))
    k.ribbon([(0.0, -0.1120), (0.0, -0.1250)], 0.0008, 0.0052, 0.0003, INK)
    k.plate(circle(0.0, -0.1100, 0.0020, 10), 0.0052, 0.0004, 0.0003, GUN)
    glow_plate(k, circle(0.0, -0.1100, 0.0012, 8), 0.0056, 0.0003)
    k.plate(ccw([(-0.0060, -0.1000), (0.0060, -0.1000), (0.0040, -0.1060), (-0.0040, -0.1060)]), 0.0052, 0.0004, 0.0003, FIREY)
    # ---------------- embers orbit the feather
    k.begin("Embers", anim="Orbit", axis="Y", speed=100, pivot=(0.0, 0.150, 0.0),
            note="3 ember sparks circle the feather about the knife axis (local Y) 100 deg/s; x2.5 on throw")
    for (a, yy_, s) in ((0.6, 0.120, 1.0), (2.7, 0.152, 0.8), (4.7, 0.182, 0.65)):
        s0 = snap(k)
        k.slab(flame_poly(Q(yy_ + 0.006 * s, 0.0), (0, -1), 0.020 * s, 0.010 * s, curl=0.2, n=5), 0.0012, 0.0004, PEACH)
        glow_plate(k, flame_poly(Q(yy_ + 0.005 * s, 0.0), (0, -1), 0.012 * s, 0.0055 * s, curl=0.2, n=4), 0.0012, 0.0003)
        xform_since(k, s0, rotY_about((0.0, yy_, 0.0), a) @ Matrix.Translation((-0.036, 0.0, 0.0)))
    k.end()
    tip = Q(T, ph_vane(1)[0])
    fx = vfx(tip, aura=(0, MC), ew=0.020, ey=0.12, ea=(0.0, 0.080, h + 0.002), eb=(0.0, 0.180, h + 0.002),
             extra={"Core": (*Q(MC, 0.0), 0.0100), "FlareTop": Q(MC, 0.034), "FlareBot": Q(MC, -0.031), "Rachis": (0.0, 0.140, h + 0.002),
                    "VaneTop": Q(U_(0.45), ph_vane(0.45)[1]), "VaneBot": Q(U_(0.45), -ph_vane(0.45)[2]), "Nib": (0.0, -0.110)})
    body = finishV(k, fx, tip, "ST")
    gy = -GRIP_H[1]
    ramp_tweak("v3_phoenix", "RED", Y0, T, [(0.0, "#FF90C8"), (0.35, "#FFFFFF"), (1.0, "#FFE4C0")], gy=gy)
    ramp_tweak("v3_phoenix", "PEACH", Y0, T, [(0.0, "#FFFFFF"), (1.0, "#FFE0A0")], gy=gy)
    ramp_tweak("v3_phoenix", "WHITE", -0.100, 0.240, [(0.0, "#FFE8D8"), (1.0, "#FFF4C0")], gy=gy)
    return body
BUILDERS["Stiletto_Phoenix"] = build_phoenix; NAMES["Stiletto_Phoenix"] = "2_phoenix"

# ===================================================================================================================
# 3. ROYAL STILETTO «GARGOYLE» — the WHOLE knife is one stone gargoyle: its horned head bites the blade root (the blade comes
#    out of its jaws), stone bat wings spread up and down from its shoulders, a glowing crimson gem burns in its chest, its body
#    runs into the handle as a carved stone column wrapped by its tail, and its stone talons clutch a rune orb as the pommel.
#    Blade: dark gothic violet steel with stone diamonds on the ridge and a glowing crimson rune channel.
#    ANIM: WingU / WingD Sway (flap about the knife axis, opposite), Eyes Pulse.
# ===================================================================================================================
GP_ = dict(TIP=0.244, Y0=0.064, ORB=-0.1100, ORB_R=0.0112, HH=0.0088)
SKINS["v3_gargoyle"] = dict(glow="garglow", gem="gareye", rim="#C8C8FF", pal={
    "WHITE":  ("#1E2450", "#6A76C4", "#B0BAF2", "#EEF0FF"),    # stone: blue-violet slate (lighter, more contrast)
    "STONE2": ("#0A0A24", "#2C3070", "#5560B0", "#A8B0EC"),    # dark stone (wings, horns, tail, claws)
    "NAVY":   ("#0A0820", "#221C4A", "#443A86", "#A496E8"),    # blade face: dark violet gothic steel
    "STEEL":  ("#3E4C80", "#AEBEEE", "#EEF4FF", "#FFFFFF"),    # blade edge
    "GUN":    ("#0E0208", "#30061A", "#5A0E2C", "#B04060"),    # maw / blade ridge (dark crimson)
    "BRASS":  ("#5A5A70", "#C8C8DA", "#F4F4FC", "#FFFFFF"),    # fangs (pale stone)
    "RED":    ("#4A0010", "#C0102A", "#FF3A48", "#FFC0C0"),    # crimson accents
    "BLUE":   ("#14142A", "#33345A", "#585C8A", "#A0A4CC"), "WRAP": ("#14142A", "#33345A", "#585C8A", "#A0A4CC")})

WF = ((0.0400, 0.0800), (0.0260, 0.0740), (0.0135, 0.0580)); WR = (0.0410, 0.0470)
def wing_poly(s=1, k_=1.0):
    """upper (s=1) / lower (s=-1) bat wing in upright coords; scallops between three finger tips."""
    F1, F2, F3 = WF
    pts = [(0.016, 0.0130), (0.032, 0.0170), (0.0385, 0.0300), WR, (0.0435, 0.0590), F1]
    pts += qbez(F1, F2, (0.0330, 0.0660), 3)[1:]
    pts += qbez(F2, F3, (0.0215, 0.0590), 3)[1:]
    pts += qbez(F3, (0.0140, 0.0220), (0.0180, 0.0400), 3)[1:]
    return [(u, s * v * k_) for (u, v) in pts]

def build_gargoyle():
    k = KitV3("Stiletto_Gargoyle", "v3_gargoyle")
    T, Y0, HH = GP_["TIP"], GP_["Y0"], GP_["HH"]
    L = T - Y0
    path = lambda t: (0.0, Y0 + L * t)
    Wf = lambda t: 0.0124 * (1 - t) ** 0.85 + 0.0001
    Tf = lambda t: 0.0044 * (1 - t) ** 0.55 + 0.0004
    Rf = lambda t: min(0.0040 * (1 - t) ** 0.6, Wf(t) * 0.28)
    def sec(t):
        W = Wf(t); return dsec(W, Tf(t), min(0.0045, W * 0.30), Rf(t), ew=0.0, lift=0.0005 * (1 - t), edge=STEEL, face=NAVY, inlay=GUN)
    ts = [0, .06, .14, .24, .36, .48, .6, .72, .82, .9, .96, 1.0]
    k.blade(path, ts, sec, cap0=NAVY)
    k.gline(path, [0.05, 0.16, 0.28, 0.40, 0.52, 0.64, 0.74, 0.82], lambda t: Rf(t) * 0.55, lambda t: Tf(t) + 0.0005 * (1 - t))
    for (t0, sz) in ((0.17, 0.0070), (0.35, 0.0060), (0.52, 0.0050), (0.67, 0.0040)):
        y_ = Y0 + L * t0; z_ = Tf(t0) + 0.0005 * (1 - t0)
        k.plate(ccw([(0.0, y_ - sz), (sz * 0.55, y_), (0.0, y_ + sz), (-sz * 0.55, y_)]), z_, 0.0009, 0.0004, WHITE)
    # ---------------- head: cranium + upper jaw, lower jaw; the blade comes out of the open maw
    cran = [(0.038, 0.0040), (0.036, 0.0140), (0.041, 0.0240), (0.050, 0.0290), (0.060, 0.0285), (0.068, 0.0250), (0.0715, 0.0200),
            (0.0695, 0.0170), (0.0765, 0.0160), (0.0810, 0.0125), (0.0805, 0.0085), (0.0680, 0.0092), (0.0520, 0.0076)]
    puff(k, QQ(smooth_closed(cran, 1)), HH, WHITE, side=WHITE, d=(0.0020, 0.0007))
    jaw = [(0.039, 0.0010), (0.041, -0.0080), (0.047, -0.0165), (0.056, -0.0220), (0.066, -0.0228), (0.074, -0.0178), (0.0785, -0.0110),
           (0.0775, -0.0082), (0.0640, -0.0088), (0.0520, -0.0050), (0.0460, 0.0010)]
    puff(k, QQ(smooth_closed(jaw, 1)), HH * 0.90, WHITE, side=WHITE, d=(0.0018, 0.0006))
    k.ribbon(QL([(0.054, 0.0080), (0.066, 0.0090), (0.078, 0.0086)]), 0.0010, HH, 0.0003, INK)
    k.ribbon(QL([(0.054, -0.0072), (0.064, -0.0090), (0.0755, -0.0085)]), 0.0010, HH * 0.90, 0.0003, INK)
    for (fu, fv, fl, fw) in ((0.0775, 0.0084, -0.0105, 0.0050), (0.0690, 0.0090, -0.0080, 0.0040), (0.0735, -0.0086, 0.0078, 0.0040)):
        k.slab(QQ([(fu - fw / 2, fv), (fu + fw / 2, fv), (fu + 0.0004, fv + fl)]), 0.0060, 0.0005, BRASS)
    # heavy angry brow, eye socket, big glowing eyes, nostril, swept-back bat ears, horns arching forward
    k.plate(QQ([(0.049, 0.0235), (0.064, 0.0222), (0.0722, 0.0182), (0.0705, 0.0150), (0.0610, 0.0172), (0.0500, 0.0198)]), HH, 0.0012, 0.0004, STONE2)
    EC = (0.0600, 0.0128)
    k.plate(QQ([(EC[0] + 0.0080 * math.cos(a_), EC[1] + 0.0044 * math.sin(a_) - 0.0010 * math.cos(a_)) for a_ in lin_(0, 2 * math.pi, 12)[:-1]]), HH, 0.0005, 0.0004, GUN)
    k.begin("Eyes", anim="Pulse", amp=0.10, freq=0.8, pivot=(*Q(*EC), 0.0),
            note="crimson eyes flare: scale 1 -> 1.10 + Neon brightness up, 0.8 Hz; bright flash on throw")
    gemshape(k, QQ([(EC[0] + 0.0070 * math.cos(a_), EC[1] + 0.0036 * math.sin(a_) - 0.0013 * math.cos(a_)) for a_ in lin_(0, 2 * math.pi, 12)[:-1]]),
             HH + 0.0004, 0.0016, 0.0020)
    k.end()
    k.plate(QQ([(0.0785 + 0.0018 * math.cos(a_), 0.0122 + 0.0010 * math.sin(a_)) for a_ in lin_(0, 2 * math.pi, 8)[:-1]]), HH, 0.0004, 0.0, STONE2, ink=False)
    ear = smooth_closed([(0.0450, 0.0230), (0.0380, 0.0300), (0.0285, 0.0395), (0.0350, 0.0300), (0.0400, 0.0185)], 1)
    k.slab(QQ(ear), 0.0034, 0.0006, WHITE)
    k.plate(QQ(smooth_closed([(0.0420, 0.0225), (0.0360, 0.0290), (0.0315, 0.0345), (0.0375, 0.0270), (0.0400, 0.0210)], 1)), 0.0034, 0.0004, 0.0003, STONE2)
    for zz in (0.0050, -0.0050):
        hp = [Q(u, v) for (u, v) in ((0.0520, 0.0250), (0.0530, 0.0350), (0.0580, 0.0440), (0.0660, 0.0490), (0.0740, 0.0485))]
        tubeXY(k, [(x, y, zz) for (x, y) in hp], [0.0044, 0.0036, 0.0028, 0.0018, 0.0006], STONE2, n=7, rzk=0.85)
    # ---------------- chest + glowing crimson heart gem
    chest = [(0.010, 0.0110), (0.020, 0.0175), (0.034, 0.0185), (0.042, 0.0110), (0.042, -0.0110), (0.034, -0.0185), (0.020, -0.0175), (0.010, -0.0110)]
    puff(k, QQ(smooth_closed(chest, 1)), 0.0080, WHITE, side=WHITE, d=(0.0018, 0.0006))
    k.plate(QQ([(0.028 + 0.0078 * math.cos(a_), 0.0078 * math.sin(a_)) for a_ in lin_(0, 2 * math.pi, 8)[:-1]]), 0.0080, 0.0008, 0.0004, STONE2)
    gemshape(k, QQ([(0.020, 0.0), (0.028, 0.0062), (0.036, 0.0), (0.028, -0.0062)]), 0.0086, 0.0020, 0.0024)
    for o in k.gems[-2:]: k.gems.remove(o); k.glow.append(o)
    for (a0, ln) in ((40, 0.0090), (140, 0.0080), (-35, 0.0085), (-145, 0.0075), (90, 0.0060), (-90, 0.0060)):     # glowing cracks around the heart
        ca, sa = math.cos(math.radians(a0)), math.sin(math.radians(a0))
        p0 = (0.028 + 0.0070 * ca, 0.0070 * sa); p1 = (0.028 + (0.0070 + ln * 0.5) * ca - 0.0012 * sa, (0.0070 + ln * 0.5) * sa + 0.0012 * ca)
        p2 = (0.028 + (0.0070 + ln) * ca, (0.0070 + ln) * sa)
        glow_plate(k, band(QL([p0, p1, p2]), [0.0014, 0.0010, 0.0004]), 0.0080, 0.0003)
    for s in (1, -1):
        k.ribbon(QL([(0.014, s * 0.0130), (0.022, s * 0.0110), (0.030, s * 0.0140), (0.038, s * 0.0100)]), 0.0008, 0.0080, 0.0003, INK)
    # ---------------- wings (stone bat wings, flap)
    for nm, s in (("WingU", 1), ("WingD", -1)):
        k.begin(nm, anim="Sway", axis="Y", amp=16 * s, freq=0.7, pivot=(*Q(0.028, s * 0.0150), 0.0),
                note=f"stone wing flaps: sway about the knife axis direction (local Y through the shoulder) {'+' if s > 0 else '-'}16 deg, 0.7 Hz; wings fold back on throw")
        kk = 1.0 if s > 0 else 0.92
        wp = wing_poly(s, kk)
        puff(k, QQ(wp), 0.0032, STONE2, side=STONE2, d=(0.0012, 0.0005))
        wr = (WR[0], s * WR[1] * kk)
        tubeXY(k, [(*Q(0.029, s * 0.0160), 0.0), (*Q(0.0365, s * 0.0300 * kk), 0.0), (*Q(*wr), 0.0)], [0.0038, 0.0032, 0.0028], WHITE, n=6, rzk=0.95)
        for F in WF:
            Fq = (F[0], s * F[1] * kk)
            k.ribbon(QL([wr, ((wr[0] + Fq[0]) / 2 - 0.0015, (wr[1] + Fq[1]) / 2), Fq]), 0.0020, 0.0032, 0.0005, WHITE, ink=True)
        k.slab(QQ([(0.0400, s * 0.0455 * kk), (0.0490, s * 0.0520 * kk), (0.0450, s * 0.0545 * kk)]), 0.0026, 0.0005, BRASS)    # thumb claw
        for crack in (((0.034, 0.030), (0.030, 0.040), (0.033, 0.050), (0.029, 0.060)), ((0.024, 0.034), (0.021, 0.044), (0.024, 0.052))):
            cq = [(u, s * v * kk) for (u, v) in crack]
            glow_plate(k, band(QL(cq), [0.0013] + [0.0010] * (len(cq) - 2) + [0.0003]), 0.0032, 0.0003)
        k.end()
    # ---------------- handle: carved stone column wrapped by the tail, dark stone rings
    k.tube(-0.0960, 0.0130, 0.0098, 0.0090, WHITE, n=10, ch=0.0008)
    for (ya, yb) in ((-0.0960, -0.0905), (-0.0440, -0.0400), (0.0060, 0.0120)):
        k.lathe([(ya, 0.0100), (ya + 0.0006, 0.0112), (yb - 0.0006, 0.0112), (yb, 0.0100)], [INK, STONE2, INK], n=10, rzk=0.88)
    k.helix(-0.0860, 0.0080, 1.75, 0.0100, 0.0092, 0.0030, a0=math.pi, mats=[STONE2] * 5, n=5, spt=12, taper=lambda f: 0.45 + 0.55 * f)
    k.slab(QQ([(-0.0905, 0.0112), (-0.0855, 0.0170), (-0.0845, 0.0130), (-0.0820, 0.0118)]), 0.0016, 0.0004, STONE2)        # tail spade
    # ---------------- pommel: stone talons clutching a rune orb
    OC, OR = GP_["ORB"], GP_["ORB_R"]
    k.lathe([(-0.0990, 0.0080), (-0.0975, 0.0104), (-0.0955, 0.0104), (-0.0945, 0.0090)], [INK, STONE2, INK], n=10, rzk=0.88)
    sphere(k, OC, OR, n=12, rings=7, mat=STONE2, rzk=1 / 1.4)
    k.lathe([(OC - 0.0013, OR * 0.995 + 0.0003), (OC + 0.0013, OR * 0.995 + 0.0003)], [BLUE], n=14, rzk=1 / 1.4, hull=False, glow=True)
    for i in range(4):
        s0 = snap(k)
        arc = [(-(OR + 0.0013) * math.sin(math.radians(a_)), OC - (OR + 0.0013) * math.cos(math.radians(a_)), 0.0) for a_ in (172, 148, 120, 92, 66)]
        tubeXY(k, arc, [0.0030, 0.0028, 0.0024, 0.0016, 0.0006], STONE2, n=6, rzk=0.85)
        xform_since(k, s0, rotY_about((0.0, OC, 0.0), math.pi / 4 + i * math.pi / 2))
    tip = (0.0, T)
    fx = vfx(tip, aura=(0, 0.030), ew=0.010, ey=0.13, ea=(0.0, 0.100, 0.006), eb=(0.0, 0.190, 0.004),
             extra={"Eyes": (*Q(0.0600, 0.0128), HH + 0.002), "Heart": (*Q(0.028, 0.0), 0.0110), "Maw": Q(0.080, 0.0),
                    "WingTipU": Q(0.040, 0.080), "WingTipD": Q(0.040, -0.0736), "HornA": Q(0.074, 0.0485), "Orb": (0.0, OC),
                    "Rune": (0.0, Y0 + L * 0.40, 0.006)})
    body = finishV(k, fx, tip, "ST")
    stone_tweak("v3_gargoyle", "WHITE", scale=240.0, crack=0.45, mott=0.25, crack_w=0.03)
    stone_tweak("v3_gargoyle", "STONE2", scale=210.0, crack=0.40, mott=0.22, crack_w=0.03)
    return body
BUILDERS["Stiletto_Gargoyle"] = build_gargoyle; NAMES["Stiletto_Gargoyle"] = "3_gargoyle"
