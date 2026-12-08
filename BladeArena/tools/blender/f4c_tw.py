# v4 final C — Twin Fang (base L v5): Sun & Moon, Bat Wings, Ocean Wave, Plasma Staff. exec() after f4c_lib (via f4c_run).
# Screen coords P(sy, up): sy along the knife (+ = front blade), up = screen up in the side view. Hand = grip -0.046..0.034 (centre YC).
import bpy, math
from mathutils import Vector, Matrix

GLOW_COL.update({"sungold": ("#FFB41E", "#FFF8D8"), "moonice": ("#86C4FF", "#F2F8FF"),
                 "batred": ("#FF1E56", "#FFD8E4"), "bateye": ("#FFD81E", "#FFFCE0"),
                 "foam": ("#5AF0FF", "#F0FFFF"), "pearl": ("#FFB8EC", "#FFF8FE"),
                 "plcyan": ("#10D8FF", "#A8F6FF"), "plmag": ("#FF20C8", "#FFA8EE")})
SKINS.update({
 "sunmoon": dict(glow="sungold", gem="moonice", rim="#FFF0D0", pal={
    "BRASS": ("#7A3E00", "#F0A818", "#FFE266", "#FFFCE6"), "PEACH": ("#9A2600", "#FF7012", "#FFB840", "#FFF2C8"),
    "RED": ("#7A1000", "#E84010", "#FF8A30", "#FFE0B0"), "STEEL": ("#4A5280", "#BCC6EA", "#F4F6FF", "#FFFFFF"),
    "WHITE": ("#8C94C8", "#E8ECFF", "#FFFFFF", "#FFFFFF"), "NAVY": ("#080A34", "#1C2280", "#4250D0", "#B4BEFF"),
    "VIOL": ("#100630", "#2C1672", "#5A3CC4", "#C8BAFF"), "GUN": ("#0A0820", "#1E1A44", "#3E3876", "#A8A2E0"),
    "WRAP": ("#3A1E04", "#8A5A14", "#D09A3A", "#FFE6A8"), "BLUE": ("#123A9A", "#3C86F0", "#9CCAFF", "#F0F8FF")}),
 "batwing": dict(glow="batred", gem="bateye", rim="#FFC8DA", pal={
    "GUN": ("#020104", "#08040E", "#160C26", "#4A3A66"), "RED": ("#2A0010", "#A00A32", "#E8284E", "#FFB0C0"),
    "PEACH": ("#7A0A3A", "#FF3A80", "#FF8AB8", "#FFE6F0"), "VIOL": ("#0E0420", "#24104A", "#44227A", "#9A7AD0"),
    "WHITE": ("#8A8098", "#F0ECF4", "#FFFFFF", "#FFFFFF"), "BRASS": ("#5A3404", "#C08A1E", "#F2CC5A", "#FFF4CC"),
    "STEEL": ("#6A2A4A", "#E07AA0", "#FFC0D8", "#FFFFFF"), "NAVY": ("#10061E", "#2A1040", "#4A2470", "#B090E0"),
    "WRAP": ("#0A0614", "#22143A", "#44306A", "#9E88CC"), "BLUE": ("#4A0420", "#D0184A", "#FF5A82", "#FFD4E0")}),
 "ocean": dict(glow="foam", gem="pearl", rim="#D8FFFF", pal={
    "NAVY": ("#020C30", "#082C80", "#1E66D8", "#9CCEFF"), "BLUE": ("#023A48", "#06A0AE", "#38E6DA", "#D4FFF8"),
    "WHITE": ("#7EA8CC", "#E6F6FF", "#FFFFFF", "#FFFFFF"), "BRASS": ("#7A4000", "#ECA41E", "#FFE070", "#FFFCE6"),
    "PEACH": ("#8A3A4A", "#FF9AAE", "#FFD0D8", "#FFF4F6"), "GUN": ("#04102A", "#0C2650", "#1E4A88", "#8AB8F0"),
    "WRAP": ("#03282E", "#0A5560", "#1A8A90", "#90E0E0"), "STEEL": ("#3A6A88", "#A8DCEC", "#EEFFFF", "#FFFFFF"),
    "MINT": ("#035A48", "#14C89A", "#5CF5C8", "#E0FFF4")}),
 "plasma": dict(glow="plcyan", gem="plmag", rim="#E0F0FF", pal={
    "STEEL": ("#3A4058", "#B4BED6", "#F4F8FF", "#FFFFFF"), "WHITE": ("#C8E8FF", "#F4FCFF", "#FFFFFF", "#FFFFFF"),
    "GUN": ("#05060C", "#141828", "#2C3250", "#8C96C0"), "WRAP": ("#0A0C14", "#1C2030", "#383E58", "#9AA2C4"),
    "BLUE": ("#04506A", "#10B8E0", "#5AE8FF", "#E0FFFF"), "RED": ("#5A0640", "#E01AA0", "#FF6AD8", "#FFE0F6"),
    "BRASS": ("#2A2E40", "#6A7290", "#B8C0DA", "#F2F4FF"), "NAVY": ("#0A1036", "#1E2A78", "#3E54C0", "#B0C0FF")}),
})

def lin_(a, b, n): return [a + (b - a) * i / n for i in range(n + 1)]
def qbz(a, c, b, n):
    return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * c[0] + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * c[1] + t * t * b[1]) for t in lin_(0, 1, n)]
def scallop(p, q, toward, sag, n=6):
    """concave arc p->q (screen coords) bulging towards point 'toward' by sag."""
    m = Vector(((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)); d = (Vector(toward) - m).normalized()
    c = m + d * (2 * sag)
    return qbz(p, tuple(c), q, n)
def crescent_poly(cx, cy, R1, dx, R2, rot=0.0, n=20):
    """crescent = circle(c, R1) minus circle(c + dx along angle rot, R2). returns ccw poly (world xy)."""
    x = (R1 * R1 - R2 * R2 + dx * dx) / (2 * dx); y = math.sqrt(max(1e-12, R1 * R1 - x * x))
    ta = math.atan2(y, x); pa = math.atan2(y, x - dx)
    outer = [(R1 * math.cos(a), R1 * math.sin(a)) for a in lin_(ta, 2 * math.pi - ta, n)]
    inner = [(dx + R2 * math.cos(a), R2 * math.sin(a)) for a in lin_(2 * math.pi - pa, pa, n)][1:-1]
    ca, sa = math.cos(rot), math.sin(rot)
    return ccw([(cx + u * ca - v * sa, cy + u * sa + v * ca) for (u, v) in outer + inner])
def mapTW(fn):
    return lambda pts: [fn(p) for p in pts]
def collarTW(k, ya, yb, r, mat):
    k.lathe([(ya, r - 0.0011), (ya + 0.0007, r), (yb - 0.0007, r), (yb, r - 0.0011)], [INK, mat, INK], n=14, rzk=0.80)

# ===================== 1. SUN & MOON — day and night in one knife: front = golden sun-ray blade out of a smiling sun with a spinning
# corona; rear = silver crescent-moon blade (indigo night face with stars) out of a night disc cradled by a sleeping crescent moon.
# Gold / orange vs silver / indigo; the grip is half gold (day), half silver (night) with an "eclipse" bead in the palm.
SMP = dict(SC=0.070, SR=0.0235, MC=-0.075, MR=0.0210)
def build_sunmoon():
    k = KitF("TwinFang_SunMoon", "sunmoon")
    SC, SR, MC, MR = SMP["SC"], SMP["SR"], SMP["MC"], SMP["MR"]
    # ---- front: sun-ray blade (broad gold leaf, orange->pale gold face, glowing central ray)
    hw = lambda t: 0.0150 * max(0.0, 1 - t ** 1.6) ** 0.85 + 0.0030 * math.sin(math.pi * t) * (1 - t)
    ts = [0, .06, .14, .24, .34, .44, .54, .63, .72, .80, .87, .93, .97, 1]
    zf, _ = fblade(k, 0.044, 1, 0.151, hw, hw, ts, edge=BRASS, face=PEACH, h=0.0030, bev=0.0026)
    glow_line(k, PL([(0.080, 0.0), (0.110, 0.0), (0.140, 0.0), (0.168, 0.0), (0.182, 0.0)]), [0.0030, 0.0028, 0.0022, 0.0014, 0.0006], zf + 0.0002)
    for s in (1, -1):
        k.ribbon(PL([(0.084, s * 0.0062), (0.120, s * 0.0052), (0.156, s * 0.0030), (0.178, s * 0.0012)]), 0.0010, zf, 0.0003, BRASS)
    tipF = P(0.195, 0.0)
    # ---- sun disc with a happy face
    k.slab(circle(*P(SC, 0), SR, 22), 0.0074, 0.0009, BRASS)
    k.plate(circle(*P(SC, 0), SR - 0.0030, 20), 0.0074, 0.0006, 0.0004, PEACH)
    k.ring(*P(SC, 0), SR + 0.0012, SR - 0.0004, 0.0050, 0.0004, n=22, hull=False, glow=True, ink=False)
    zF = 0.0080; f = SR / 0.0185
    for e in (-1, 1):   # closed happy eyes (arcs), rosy cheeks
        ex = SC + e * 0.0058 * f
        k.ribbon(PL([(ex - 0.0030 * f, 0.0040 * f), (ex - 0.0016 * f, 0.0058 * f), (ex, 0.0064 * f), (ex + 0.0016 * f, 0.0058 * f), (ex + 0.0030 * f, 0.0040 * f)]), 0.0016, zF, 0.0004, INK)
        k.disc(*P(SC + e * 0.0092 * f, -0.0012 * f), 0.0030, zF, 0.0003, 0.0, RED, n=10, ink=False)
    k.ribbon(PL([(SC - 0.0050 * f, -0.0040 * f), (SC - 0.0025 * f, -0.0068 * f), (SC, -0.0076 * f), (SC + 0.0025 * f, -0.0068 * f), (SC + 0.0050 * f, -0.0040 * f)]), 0.0017, zF, 0.0004, INK)
    k.begin("Rays", anim="Spin", axis="Z", speed=35, pivot=(*P(SC, 0), 0.0),
            note="sun corona (12 rays) turns in the blade plane (local Z) 35 deg/s; x3 for 0.3 s on throw")
    for i in range(12):
        a = 2 * math.pi * i / 12 + math.pi / 12; L_ = 0.0385 if i % 2 == 0 else 0.0325
        c = Vector(P(SC, 0)); d = Vector((math.cos(a), math.sin(a))); nn = Vector((-d.y, d.x))
        b0 = c + d * (SR - 0.0030); tp = c + d * L_
        w0 = 0.0058 if i % 2 == 0 else 0.0048
        poly = [tuple(b0 + nn * w0), tuple(c + d * (SR + 0.0040) + nn * w0 * 0.70), tuple(tp - d * 0.0016 + nn * 0.0010), tuple(tp),
                tuple(tp - d * 0.0016 - nn * 0.0010), tuple(c + d * (SR + 0.0040) - nn * w0 * 0.70), tuple(b0 - nn * w0)]
        k.slab(ccw(poly), 0.0046, 0.0007, BRASS if i % 2 == 0 else PEACH)
    k.end()
    # ---- rear: crescent-moon blade curving up (silver edge, indigo night face with stars, ice-blue glow on the inner rim)
    cuR = lambda t: 0.040 * t ** 1.8
    hU = lambda t: 0.0125 * (1 - t) ** 0.85 + 0.0004
    hL = lambda t: 0.0165 * (1 - t) ** 0.70 + 0.0004
    tsR = [0, .06, .14, .24, .34, .44, .54, .63, .72, .80, .87, .93, .97, 1]
    zr, _ = fblade(k, -0.054, -1, 0.118, hU, hL, tsR, cu=cuR, edge=STEEL, face=NAVY, h=0.0030, bev=0.0026)
    gl = glow_line(k, [bpt(-0.054, -1, 0.118, t, cuR, hU(t) - 0.0034) for t in (0.22, 0.36, 0.5, 0.64, 0.76, 0.86)], 0.0012, zr + 0.0002)
    to_gem(k, gl)
    for (t, off, r) in ((0.30, -0.0040, 0.0034), (0.48, 0.0004, 0.0026), (0.64, -0.0028, 0.0022), (0.40, 0.0050, 0.0016), (0.78, 0.0, 0.0016)):
        p = bpt(-0.054, -1, 0.118, t, cuR, off)
        g = k.plate(star4(p[0], p[1], r, a0=math.pi / 4), zr, 0.0004, 0.0, WHITE, ink=False, glow=True); to_gem(k, g)
    tipR = P(-0.172, cuR(1))
    # ---- night disc + sleeping crescent moon
    k.slab(circle(*P(MC, 0), MR, 20), 0.0068, 0.0009, VIOL)
    k.plate(circle(*P(MC, 0), MR - 0.0026, 18), 0.0068, 0.0005, 0.0004, NAVY)
    for (dy, du, r) in ((0.0075, 0.0100, 0.0016), (-0.0025, 0.0135, 0.0012), (0.0110, -0.0025, 0.0011)):
        g = k.plate(star4(*P(MC + dy, du), r * 1.8, a0=math.pi / 4), 0.0073, 0.0003, 0.0, WHITE, ink=False, glow=True); to_gem(k, g)
    cres = crescent_poly(*P(MC + 0.0010, 0), 0.0250, 0.0110, 0.0212, rot=math.atan2(-0.6, -0.8))
    puff(k, cres, 0.0082, WHITE, side=STEEL, d=(0.0016, 0.0006))
    mc = Vector(P(MC + 0.0010, 0)) + Vector((math.cos(math.atan2(-0.6, -0.8) + math.pi), math.sin(math.atan2(-0.6, -0.8) + math.pi))) * 0.0170
    k.ribbon([(mc.x - 0.0016, mc.y - 0.0022), (mc.x + 0.0004, mc.y), (mc.x - 0.0016, mc.y + 0.0022)], 0.0011, 0.0082, 0.0004, INK)
    k.begin("Stars", anim="Spin", axis="Z", speed=45, pivot=(*P(MC, 0), 0.0),
            note="3 twinkling stars circle the night disc in the blade plane (local Z) 45 deg/s; Neon flicker optional")
    for a in (0.6, 2.7, 4.7):
        p = Vector(P(MC, 0)) + Vector((math.cos(a), math.sin(a))) * 0.0330
        k.slab(star4(p.x, p.y, 0.0064, 0.0020), 0.0022, 0.0005, WHITE, hull=False, glow=True, ink=False); to_gem(k, k.glow[-1])
    k.end()
    # ---- grip: day half gold, night half silver, eclipse bead in the palm
    grip(k, GUN, ((0.0040, 0.0330, (BRASS, WRAP)), (-0.0450, -0.0180, (STEEL, NAVY))), n_each=4, gap=0.0008)
    collarTW(k, 0.0330, 0.0470, 0.0124, BRASS); collarTW(k, -0.0560, -0.0450, 0.0124, STEEL)
    k.tube(YC - 0.0110, YC, 0.0138, 0.0118, STEEL, n=16, ch=0.0008)
    k.tube(YC, YC + 0.0110, 0.0138, 0.0118, BRASS, n=16, ch=0.0008)
    k.tube(YC - 0.0012, YC + 0.0012, 0.0142, 0.0122, n=16, ink=False, glow=True, hull=False)
    fx = tfx((*P(0.090, 0.0), zf), (*P(0.165, 0.0), zf), tipF, tipR,
             extra={"Sun": P(SC, 0), "Moon": P(MC, 0), "Eclipse": P(YC, 0)})
    body = finishTW(k, fx, tipF)
    ramp_k(k, "PEACH", 0.044, 0.195, [(0.0, "#FF9A60"), (0.5, "#FFFFFF"), (1.0, "#FFFFFF")], scr=("#FFF2B0", 0.65, 0.35))
    return body

# ===================== 2. BAT WINGS (Halloween) — both blades are membrane wings with black finger bones and a glowing crimson
# membrane (front up-forward, rear down-back); front guard = cute bat head (ears, yellow eyes, fangs), rear = bat body with a ruby heart.
def wing_shape(sy0):
    W = (0.104, 0.0270)
    lead = [(0.044, 0.0090), (0.066, 0.0190), (0.088, 0.0262), W, (0.140, 0.0250), (0.172, 0.0165), (0.196, 0.0060)]
    tips = [(0.196, 0.0060), (0.166, -0.0110), (0.132, -0.0190), (0.096, -0.0175), (0.050, -0.0100)]
    trail = []
    for i in range(len(tips) - 1):
        seg = scallop(tips[i], tips[i + 1], W, (0.0058, 0.0060, 0.0050, 0.0026)[i], n=6)
        trail += seg[1:] if i else seg[1:]
    return W, lead, tips, trail
def build_bat():
    k = KitF("TwinFang_BatWings", "batwing")
    W, lead, tips, trail = wing_shape(0.044)
    rmap = lambda p: (-0.058 - (p[0] - 0.044) * 0.75, -p[1] * 0.86)
    for side, mp, grp, piv in ((1, lambda p: p, "WingF", (0.0, 0.044, 0.0)), (-1, rmap, "WingR", (0.0, -0.058, 0.0))):
        k.begin(grp, anim="Sway", axis="Y", amp=7 * side, freq=1.6, pivot=piv,
                note=f"{'front' if side > 0 else 'rear'} wing flaps about the knife axis (local Y) +-7 deg, 1.6 Hz, wings in counter-phase; big flap on throw")
        poly = PP([mp(p) for p in lead + trail])
        k.slab(poly, 0.0021, 0.0007, RED, side=PEACH)
        # glowing veins between the finger bones
        for (a, b) in ((0.30, 0.0), (0.0, 0.0)):
            pass
        Wm = mp(W)
        for tp in tips[1:4]:
            q = mp(tp); mid = ((Wm[0] + q[0]) / 2, (Wm[1] + q[1]) / 2)
        for i in range(3):
            q1 = mp(tips[i]); q2 = mp(tips[i + 1])
            c = ((q1[0] + q2[0]) / 2 * 0.62 + Wm[0] * 0.38, (q1[1] + q2[1]) / 2 * 0.62 + Wm[1] * 0.38)
            glow_line(k, PL(qbz((Wm[0] * 0.8 + c[0] * 0.2, Wm[1] * 0.8 + c[1] * 0.2), c, (c[0] * 0.5 + (q1[0] + q2[0]) / 4, c[1] * 0.5 + (q1[1] + q2[1]) / 4), 5)),
                      [0.0008, 0.0012, 0.0013, 0.0011, 0.0008, 0.0005], 0.0021 + 0.0003)
        # bones: arm + fingers (black)
        arm = [mp(p) for p in lead[:4]]
        tubeXY(k, [(*P(*p), 0.0) for p in arm], [0.0046, 0.0042, 0.0038, 0.0036], GUN, n=8, rzk=0.95)
        for j, tp in enumerate(tips[:4]):
            path = [mp(W)] + ([mp(p) for p in lead[4:]] if j == 0 else [mp(((W[0] + tp[0]) / 2 + 0.002, (W[1] + tp[1]) / 2 + 0.002)), mp(tp)])
            rr = [0.0034] + [max(0.0014, 0.0032 - 0.0006 * i) for i in range(1, len(path))]
            tubeXY(k, [(*P(*p), 0.0) for p in path], rr, GUN, n=8, rzk=0.95)
        wq = P(*mp(W)); k.lathe([(wq[1] - 0.0034, 0.0001), (wq[1] - 0.0020, 0.0034), (wq[1] + 0.0020, 0.0034), (wq[1] + 0.0034, 0.0001)],
                               [GUN, GUN, GUN], n=8, rzk=0.95, cx=wq[0])
        # thumb claw (small, rounded, points away from the hand)
        th = [mp((0.100, 0.0285)), mp((0.098, 0.0345)), mp((0.104, 0.0385))]
        tubeXY(k, [(*P(*p), 0.0) for p in th], [0.0022, 0.0016, 0.0007], VIOL, n=6, rzk=0.95)
        k.end()
    tipF, tipR = P(0.196, 0.0060), P(*rmap((0.196, 0.0060)))
    # ---- bat head (front guard)
    HC = 0.040; s_head = snap(k)
    for e in (-1, 1):   # pointed ears, up
        ear = smooth_closed([(HC + e * 0.0030, 0.0060), (HC + e * 0.0130, 0.0100), (HC + e * 0.0120, 0.0240), (HC + e * 0.0080, 0.0210), (HC + e * 0.0020, 0.0110)], 1)
        puff(k, PP(ear), 0.0050, GUN, d=(0.0014, 0.0005))
        inner = smooth_closed([(HC + e * 0.0060, 0.0110), (HC + e * 0.0108, 0.0128), (HC + e * 0.0108, 0.0200), (HC + e * 0.0072, 0.0150)], 1)
        k.plate(PP(inner), 0.0050, 0.0004, 0.0003, PEACH)
    puff(k, PP(smooth_closed([(HC - 0.0130, 0.0020), (HC - 0.0100, 0.0105), (HC, 0.0130), (HC + 0.0100, 0.0105), (HC + 0.0130, 0.0020),
                               (HC + 0.0100, -0.0090), (HC, -0.0125), (HC - 0.0100, -0.0090)], 1)), 0.0085, GUN, side=VIOL, d=(0.0022, 0.0008))
    zH = 0.0085
    k.begin("Eyes", anim="Pulse", amp=0.15, freq=0.5, pivot=(*P(HC - 0.0012, 0.0039), 0.0),
            note="yellow eyes blink: quick squash (scale 1 -> 1.15 -> 0.2 -> 1) every 2 s")
    for e in (-1, 1):
        gemshape(k, PP([(HC + e * 0.0050 + 0.0034 * math.cos(a), 0.0030 + 0.0040 * math.sin(a)) for a in lin_(0, 2 * math.pi, 12)[:-1]]), zH - 0.0006, 0.0018, 0.0014)
        k.disc(*P(HC + e * 0.0046, 0.0024), 0.0013, zH + 0.0012, 0.0004, 0.0, GUN, n=8, ink=False)
    k.end()
    k.disc(*P(HC, -0.0034), 0.0017, zH, 0.0004, 0.0003, PEACH, n=8)
    for e in (-1, 1):   # little fangs
        k.plate(PP([(HC + e * 0.0042, -0.0062), (HC + e * 0.0012, -0.0062), (HC + e * 0.0028, -0.0110)]), zH - 0.0020, 0.0006, 0.0003, WHITE)
    k.ribbon(PL([(HC - 0.0060, -0.0058), (HC - 0.0030, -0.0068), (HC, -0.0062), (HC + 0.0030, -0.0068), (HC + 0.0060, -0.0058)]), 0.0011, zH - 0.0016, 0.0004, INK)
    xform_since(k, s_head, scl_about(P(HC + 0.004, 0.0), 1.30))
    # ---- bat body (rear guard) with a ruby heart
    BC = -0.058
    puff(k, PP(smooth_closed([(BC + 0.0100, 0.0), (BC + 0.0070, 0.0110), (BC - 0.0020, 0.0130), (BC - 0.0110, 0.0080), (BC - 0.0130, 0.0),
                               (BC - 0.0110, -0.0080), (BC - 0.0020, -0.0130), (BC + 0.0070, -0.0110)], 1)), 0.0078, GUN, side=VIOL, d=(0.0020, 0.0008))
    k.plate(PP(smooth_closed([(BC + 0.0060, 0.0), (BC + 0.0030, 0.0070), (BC - 0.0050, 0.0072), (BC - 0.0080, 0.0), (BC - 0.0050, -0.0072), (BC + 0.0030, -0.0070)], 1)),
            0.0078, 0.0004, 0.0004, VIOL)
    hp = heart_pts(*P(BC - 0.0004, 0.0), 0.00030, n=20)
    k.plate(hp, 0.0082, 0.0012, 0.0, RED, ink=False, glow=True)
    # ---- grip
    grip(k, GUN, ((0.0040, 0.0290, (WRAP, RED)), (-0.0440, -0.0190, (RED, WRAP))), n_each=4, gap=0.0008)
    collarTW(k, 0.0280, 0.0330, 0.0122, BRASS); collarTW(k, -0.0490, -0.0440, 0.0122, BRASS)
    k.tube(YC - 0.0045, YC + 0.0045, 0.0128, 0.0112, BRASS, n=14, ch=0.0007)
    k.tube(YC - 0.0016, YC + 0.0016, 0.0133, 0.0117, n=14, ink=False, glow=True, hull=False)
    fx = tfx((*P(0.090, 0.0), 0.0024), (*P(0.160, 0.0), 0.0024), tipF, tipR,
             extra={"Head": P(HC, 0.003), "Heart": P(BC, 0), "WingF": P(0.120, 0.004), "WingR": P(-0.120, -0.004)})
    body = finishTW(k, fx, tipF)
    ramp_k(k, "RED", 0.016, -0.030, [(0.0, "#FFD0DC"), (0.35, "#FFFFFF"), (0.75, "#B04060"), (1.0, "#602040")], axis="X")
    return body

# ===================== 3. OCEAN WAVE — two curling waves (deep blue -> turquoise -> foam) with glowing white crests that curl over at
# the top; golden scallop shells with glowing pearls at both roots; spray droplets hop above the crests.
WAVE_TOP = [(0.042, 0.0110), (0.066, 0.0150), (0.090, 0.0220), (0.110, 0.0300), (0.124, 0.0360), (0.136, 0.0385), (0.146, 0.0360),
            (0.152, 0.0300), (0.149, 0.0250), (0.143, 0.0245), (0.137, 0.0228), (0.135, 0.0190), (0.142, 0.0150), (0.160, 0.0104),
            (0.178, 0.0054)]
WAVE_BOT = [(0.042, -0.0110), (0.080, -0.0115), (0.120, -0.0100), (0.160, -0.0066), (0.182, -0.0032)]
def wave_poly(mp):
    top = smooth_open(WAVE_TOP, 1)
    pts = WAVE_BOT + [(0.197, 0.0)] + top[::-1]
    return ccw(PP([mp(p) for p in pts]))
def build_ocean():
    k = KitF("TwinFang_OceanWave", "ocean")
    rmap = lambda p: (-0.056 - (p[0] - 0.042) * 0.755, p[1] * 0.92)
    for side, mp in ((1, lambda p: p), (-1, rmap)):
        poly = wave_poly(mp)
        k.slab(poly, 0.0030, 0.0008, BLUE, side=WHITE)
        z = 0.0030
        # bright cutting edge along the bottom
        k.plate(band(PL([mp(p) for p in WAVE_BOT[1:] + [(0.193, -0.0004)]]), [0.0024, 0.0026, 0.0024, 0.0018, 0.0008, 0.0003]), z, 0.0004, 0.0003, STEEL)
        # flowing water lines
        for off, w in ((-0.0030, 0.0012), (0.0040, 0.0010)):
            k.ribbon(PL(smooth_open([mp((0.060, off + 0.002)), mp((0.090, off + 0.004)), mp((0.120, off + 0.005)), mp((0.150, off + 0.002)), mp((0.172, off * 0.3))], 1)),
                     w, z, 0.0003, NAVY)
        # foam crest (white band + glow) along the top, curling into the lip
        top = smooth_open(WAVE_TOP[2:10], 1)
        crest = [mp((p[0], p[1] - 0.0018)) for p in top]
        k.plate(band(PL(crest), [0.0030] * (len(crest) - 3) + [0.0026, 0.0020, 0.0012]), z, 0.0006, 0.0004, WHITE)
        glow_line(k, PL([mp((p[0], p[1] - 0.0018)) for p in top[1:-2]]), 0.0011, z + 0.0006)
        sw = [mp((0.141 + 0.0045 * math.cos(a), 0.0300 + 0.0045 * math.sin(a))) for a in lin_(-0.6, 3.6, 8)]
        k.ribbon(PL(sw), 0.0010, z, 0.0003, WHITE)
    tipF, tipR = P(0.197, 0.0), P(*rmap((0.197, 0.0)))
    # ---- spray droplets (anim) above both crests
    k.begin("Spray", anim="Float", axis="X", amp=0.0022, freq=1.4, pivot=(0.0, 0.0, 0.0),
            note="foam droplets hop above the crests: translate along local X (screen up/down) +-2.2 mm, 1.4 Hz")
    for mp in (lambda p: p, rmap):
        for (sy, u, r) in ((0.130, 0.0470, 0.0021), (0.142, 0.0490, 0.0016), (0.120, 0.0440, 0.0014)):
            c = P(*mp((sy, u)))
            sphere(k, c[1], r, n=6, rings=4, cx=c[0], glow=True, rzk=0.9)
    k.end()
    # ---- golden scallop shells + pearls at both roots
    for (H, d, grp) in ((0.031, 1, "PearlF"), (-0.045, -1, "PearlR")):
        fan = []
        for a in lin_(-1.25, 1.25, 20):
            lob = 0.0012 * (0.5 + 0.5 * math.cos(9 * a))
            fan.append((H + d * (0.0250 + lob) * math.cos(a), (0.0250 + lob) * math.sin(a)))
        fan += [(H + d * 0.0030, -0.0060), (H - d * 0.0010, 0.0), (H + d * 0.0030, 0.0060)]
        sh = ccw(PP(fan))
        puff(k, sh, 0.0060, BRASS, d=(0.0018, 0.0006))
        for a in lin_(-1.05, 1.05, 8):
            k.ribbon(PL([(H + d * 0.0060 * math.cos(a), 0.0060 * math.sin(a)), (H + d * 0.0225 * math.cos(a), 0.0225 * math.sin(a))]), 0.0011, 0.0060, 0.0004, PEACH)
        for s in (1, -1):   # hinge ears
            k.slab(PP([(H - d * 0.0020, s * 0.0040), (H + d * 0.0060, s * 0.0040), (H + d * 0.0040, s * 0.0110), (H - d * 0.0010, s * 0.0090)]), 0.0040, 0.0006, BRASS)
        k.begin(grp, anim="Pulse", amp=0.10, freq=1.0, pivot=(*P(H + d * 0.0110, 0), 0.0),
                note="pearl shimmers: scale pulse 1 -> 1.10, 1 Hz (front/rear half a period apart)")
        k.disc(*P(H + d * 0.0110, 0), 0.0082, 0.0058, 0.0006, 0.0004, PEACH, n=14)
        dome(k, *P(H + d * 0.0110, 0), 0.0070, 0.0062, 0.0058, BRASS, n=14, rings=4, gem=True)
        k.end()
    # ---- grip: navy + teal wraps, gold ring with a pink starfish in the palm
    grip(k, GUN, ((0.0040, 0.0275, (WRAP, BLUE)), (-0.0430, -0.0190, (BLUE, WRAP))), n_each=4, gap=0.0008)
    collarTW(k, 0.0270, 0.0330, 0.0122, BRASS); collarTW(k, -0.0480, -0.0430, 0.0122, BRASS)
    k.tube(YC - 0.0070, YC + 0.0070, 0.0130, 0.0112, BRASS, n=16, ch=0.0008)
    k.tube(YC - 0.0022, YC + 0.0022, 0.0135, 0.0117, n=16, ink=False, glow=True, hull=False)
    fx = tfx((*P(0.090, 0.0), 0.0030), (*P(0.160, 0.0), 0.0030), tipF, tipR,
             extra={"CrestF": P(0.136, 0.040), "CrestR": P(*rmap((0.136, 0.040))), "PearlF": P(0.042, 0), "PearlR": P(-0.056, 0)})
    body = finishTW(k, fx, tipF)
    ramp_k(k, "BLUE", 0.012, -0.036, [(0.0, "#1A2A80"), (0.30, "#4A78D0"), (0.62, "#E0F4FF"), (1.0, "#FFFFFF")],
           scr=("#E8FFFF", 0.55, 0.78), axis="X")
    return body

# ===================== 4. PLASMA STAFF — double plasma staff: two straight hexagonal plasma bars with chevron points (cyan front,
# magenta rear, white-hot core) held by chrome claw emitters; black grip with chrome rings and running lights; energy rings float.
def beam(k, y0, d, L, w, Tz, gem):
    hw = lambda t: w if t < 0.86 else max(2e-5, w * (1 - t) / 0.14)
    path = lambda t: P(y0 + d * L * t, 0.0)
    ts = [0, 0.2, 0.4, 0.6, 0.8, 0.86, 0.93, 1.0]
    def sec(t):
        ww = hw(t); tz = max(Tz * min(1.0, ww / w), 2e-5)
        return [(ww, 0, BLUE), (0.55 * ww, tz, BLUE), (-0.55 * ww, tz, BLUE), (-ww, 0, BLUE), (-0.55 * ww, -tz, BLUE), (0.55 * ww, -tz, BLUE)]
    ob = k.blade(path, ts, sec, hull=False, glow=True, cap0=BLUE)
    if gem: to_gem(k, ob)
    def core(t):
        ww = max(0.20 * hw(t), 2e-5); tz = max(1.05 * Tz * min(1.0, hw(t) / w), 2e-5)
        return [(ww, 0, WHITE), (0.5 * ww, tz, WHITE), (-0.5 * ww, tz, WHITE), (-ww, 0, WHITE), (-0.5 * ww, -tz, WHITE), (0.5 * ww, -tz, WHITE)]
    k.blade(path, [0, 0.2, 0.4, 0.6, 0.8, 0.86, 0.93, 0.975], core, hull=False, cap0=WHITE)
    return P(y0 + d * L, 0.0)
def build_plasma():
    k = KitF("TwinFang_PlasmaStaff", "plasma")
    tipF = beam(k, 0.050, 1, 0.145, 0.0100, 0.0040, False)
    tipR = beam(k, -0.064, -1, 0.108, 0.0100, 0.0040, True)
    for d in (1, -1):
        m = (lambda y: y) if d > 0 else (lambda y: 2 * YC - y)
        ACC = BLUE if d > 0 else RED
        prof = [(0.0300, 0.0122), (0.0320, 0.0144), (0.0390, 0.0144), (0.0400, 0.0162), (0.0500, 0.0162), (0.0530, 0.0128)]
        pr = [(m(y), r) for y, r in prof]
        if d < 0: pr = pr[::-1]
        k.lathe(pr, [INK, STEEL, INK, STEEL, INK] if d > 0 else [INK, STEEL, INK, STEEL, INK], n=16, rzk=0.80)
        a, b = sorted((m(0.0342), m(0.0368)))
        k.tube(a, b, 0.0148, 0.0118, n=16, ink=False, glow=True, hull=False)
        if d < 0: to_gem(k, k.glow[-1])
        for i in range(3):      # vents on the emitter
            yv = m(0.0418 + 0.0018 * i)
            for s in (1, -1):
                k.plate(PP([(yv - 0.0006, s * 0.0040), (yv + 0.0006, s * 0.0040), (yv + 0.0006, s * 0.0100), (yv - 0.0006, s * 0.0100)]), 0.0112, 0.0003, 0.0, GUN, ink=False)
        for s in (1, -1):       # claw prongs holding the plasma
            claw = [(m(0.0400), s * 0.0140), (m(0.0520), s * 0.0225), (m(0.0690), s * 0.0200), (m(0.0770), s * 0.0128), (m(0.0720), s * 0.0116), (m(0.0610), s * 0.0150), (m(0.0470), s * 0.0108)]
            k.slab(ccw(PP(smooth_open(claw, 1))), 0.0044, 0.0008, STEEL)
            k.plate(band(PL([(m(0.0500), s * 0.0175), (m(0.0660), s * 0.0168)]), 0.0026), 0.0044, 0.0004, 0.0003, ACC)
    # ---- grip: black ribs, chrome rings, running lights strip
    k.tube(-0.0460, 0.0310, 0.0110, 0.0090, GUN, n=12, ink=False)
    for (a, b) in ((0.0060, 0.0300), (-0.0440, -0.0200)):
        for i in range(5):
            ya = a + i * (b - a) / 5
            k.tube(ya + 0.0005, ya + (b - a) / 5 - 0.0005, 0.0124, 0.0100, WRAP, n=10, ch=0.0007)
    k.lathe([(YC - 0.0110, 0.0118), (YC - 0.0100, 0.0150), (YC - 0.0060, 0.0172), (YC + 0.0060, 0.0172), (YC + 0.0100, 0.0150), (YC + 0.0110, 0.0118)],
            [INK, STEEL, STEEL, STEEL, INK], n=16, rzk=0.80)
    for s in (1, -1):    # power-cell windows: cyan front half, magenta rear half
        g1 = k.plate(PP([(YC + 0.0008, s * 0.0030), (YC + 0.0068, s * 0.0030), (YC + 0.0068, s * 0.0080), (YC + 0.0008, s * 0.0080)]), 0.0124, 0.0006, 0.0, BLUE, ink=False, glow=True)
        g2 = k.plate(PP([(YC - 0.0068, s * 0.0030), (YC - 0.0008, s * 0.0030), (YC - 0.0008, s * 0.0080), (YC - 0.0068, s * 0.0080)]), 0.0124, 0.0006, 0.0, BLUE, ink=False, glow=True); to_gem(k, g2)
    for (a, b) in ((0.0060, 0.0300), (-0.0440, -0.0200)):
        k.slab(PP([(a + 0.0010, 0.0086), (b - 0.0010, 0.0086), (b - 0.0010, 0.0128), (a + 0.0010, 0.0128)]), 0.0028, 0.0006, GUN)
        for i in range(4):
            yy = a + 0.0040 + i * (b - a - 0.0080) / 3
            g = k.disc(*P(yy, 0.0107), 0.0011, 0.0028, 0.0005, 0.0, BLUE, n=8, ink=False, glow=True)
            if a < 0: to_gem(k, g)
    # ---- floating energy rings (anim)
    for (yc, grp, gem) in ((0.118, "RingF", False), (-0.118, "RingR", True)):
        k.begin(grp, anim="Float", axis="Y", amp=0.0070 * (1 if yc > 0 else -1), freq=0.8, pivot=(0.0, yc, 0.0),
                note=f"energy ring slides along the {'front' if yc > 0 else 'rear'} beam (local Y) +-7 mm, 0.8 Hz; rings in counter-phase")
        ob = k.ringz(0.0, yc, lambda a: 0.0165, 0.0136, 0.0016, mat=BLUE, n=24, hull=False, glow=True, ink=False)
        ob.data.transform(Matrix.Translation((0, yc, 0)) @ Matrix.Diagonal((1, 1, 1 / FAT, 1)) @ Matrix.Rotation(math.pi / 2, 4, 'X') @ Matrix.Translation((0, -yc, 0)))
        if gem: to_gem(k, ob)
        k.end()
    fx = tfx((*P(0.090, 0.0), 0.0040), (*P(0.160, 0.0), 0.0040), tipF, tipR,
             extra={"EmitterF": P(0.046, 0), "EmitterR": P(-0.060, 0), "Core": P(YC, 0)})
    return finishTW(k, fx, tipF)

BUILDERS.update({"TwinFang_SunMoon": build_sunmoon, "TwinFang_BatWings": build_bat, "TwinFang_OceanWave": build_ocean, "TwinFang_PlasmaStaff": build_plasma})
NAMES.update({"TwinFang_SunMoon": "1_sunmoon", "TwinFang_BatWings": "2_batwings", "TwinFang_OceanWave": "3_oceanwave", "TwinFang_PlasmaStaff": "4_plasmastaff"})
