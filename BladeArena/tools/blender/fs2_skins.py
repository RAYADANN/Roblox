# 5 skins v2 for J Fang v5. Units m, +Y = towards tip, X = width (+X = edge = bottom in side view, -X = spine = top), Z = thickness (x FAT in finishT).
# Each skin has its own blade profile (ue = edge line, us = spine line; both reach x=0.0095 at t=1 -> Tip stays put). exec() after fs2_lib.py
import bpy, math
from mathutils import Vector, Matrix
def dense(t0, t1, n): return [t0 + (t1 - t0) * i / (n - 1) for i in range(n)]
def ctr(b): return lambda t: 0.5 * (b.lo(t) + b.hi(t))
def collar(k, y, mat=BRASS, r=0.0098):
    k.lathe([(y - 0.0035, r * 0.82), (y - 0.0025, r), (y + 0.0025, r * 1.04), (y + 0.0035, r * 0.88)], [INK, mat, INK], n=12)

# ===================== 1. JADE — jade emperor: carved jade dao-fang (blade swells towards the tip) with gold cloud-scroll fittings,
# ruyi cloud-scroll crossguard with jade lobes, crimson silk-wrapped grip, ruyi-head pommel; ANIM: big crimson silk tassel sways =====================
def jd_ue(t): return 0.0110 - 0.0015 * t + 0.0075 * math.sin(math.pi * t ** 1.6)
def jd_us(t): return -0.0160 + 0.0255 * t ** 2.0
def scroll(k, cx, cy, s, r=0.0085, a0=-0.5, turn=1.55, w0=0.0062, w1=0.0022, h=0.0058):
    """gold ruyi cloud-scroll: spiral arm curling around (cx, cy); s = mirror sign."""
    n = 9; pts = []; ws = []
    for i in range(n):
        f = i / (n - 1); a = a0 + turn * math.pi * f; rr = r * (1 - 0.55 * f)
        pts.append((cx + s * rr * math.cos(a), cy + rr * math.sin(a))); ws.append(w0 + (w1 - w0) * f)
    k.bandslab(pts, ws, h, 0.0008, BRASS)
def build_jade():
    k = KitFS2("Fang_Jade", "jade")
    b = jblade(k, ue=jd_ue, us=jd_us, face=BLUE, spine=BRASS, edge=WHITE, sedge=NAVY)
    p, zf, c = b.path, b.zf, ctr(b)
    gc = lambda t: b.lo(t) + 0.0034
    k.stadstrip(p, 0.12, 0.74, gc, 0.0016, zf, mat=NAVY, h=0.0003, n=7)
    k.stadstrip(p, 0.13, 0.73, gc, 0.0007, lambda t: zf(t) + 0.0003, h=0.0004, glow=True, ink=False, n=7)
    k.stadstrip(p, 0.30, 0.86, lambda t: b.hi(t) - 0.0026, 0.0009, zf, mat=WHITE, h=0.0003, n=6)
    # carved gold cloud scroll + crimson gem on the blade root
    x0, y0 = c(0.10) + 0.0012, Yj(0.10)
    k.plate(circle(x0, y0, 0.0062, 10), zf(0.10), 0.0005, 0.0004, BRASS)
    k.plate(circle(x0, y0, 0.0042, 8), zf(0.10) + 0.0005, 0.0003, 0.0003, BLUE)
    k.gem(x0, y0, 0.0026, zf(0.10) + 0.0006, h=0.0014, n=8, bezel=None)
    for s in (1, -1):
        pts = [(x0 + s * 0.0045, y0 + 0.0040), (x0 + s * 0.0060, y0 + 0.0110), (x0 + s * 0.0030, y0 + 0.0170), (x0 + s * 0.0005, y0 + 0.0150)]
        k.plate(band(pts, [0.0018, 0.0020, 0.0014, 0.0008]), zf(0.13), 0.0005, 0.0003, BRASS)
    # ruyi crossguard: jade lobes under gold cloud scrolls + hex plaque with the crimson gem
    g0 = snap(k)
    for s in (1, -1):
        k.bandslab([(s * 0.0060, 0.0170), (s * 0.0180, 0.0140), (s * 0.0270, 0.0170)], [0.0090, 0.0070, 0.0060], 0.0054, 0.0008, BRASS)
        k.slab(circle(s * 0.0320, 0.0250, 0.0105, 12), 0.0048, 0.0008, BLUE)
        scroll(k, s * 0.0320, 0.0250, s, r=0.0098, a0=-1.9 if s > 0 else -1.9, turn=1.55)
        k.slab(circle(s * 0.0190, 0.0050, 0.0058, 9), 0.0044, 0.0007, BLUE)
        scroll(k, s * 0.0190, 0.0050, s, r=0.0056, a0=1.6, turn=1.4, w0=0.0040, w1=0.0016, h=0.0050)
        k.bandslab([(s * 0.0095, 0.0280), (s * 0.0120, 0.0380), (s * 0.0090, 0.0460)], [0.0050, 0.0036, 0.0010], 0.0048, 0.0007, BRASS)
    k.slab(hexpoly(-0.0015, 0.0170, 0.0140, a0=math.pi / 6, sx=0.95), 0.0064, 0.0010, BRASS)
    k.plate(hexpoly(-0.0015, 0.0170, 0.0104, a0=math.pi / 6, sx=0.95), 0.0064, 0.0004, 0.0004, BLUE)
    k.gem(-0.0015, 0.0170, 0.0050, 0.0068, h=0.0024, n=8, bezel=BRASS, bezel_w=0.0010)
    GS = 1.25; xform_since(k, g0, scl_about((-0.0015, 0.0120), GS, 1.0))
    # crimson silk grip (diamond wrap) with gold ferrules
    k.tube(-0.0860, 0.0000, 0.0086, 0.0063, NAVY, n=12, ch=0.0008)
    k.wraps2(-0.0845, 6, 0.0118, 0.0020, 0.0094, 0.0069, RED, ring_at=3, ring_mat=BRASS, tilts=(0.32, -0.32))
    collar(k, 0.0010, BRASS, 0.0102)
    collar(k, -0.0880, BRASS, 0.0098)
    # ruyi-head pommel: gold three-lobed cloud with a jade heart
    RC = (0.0, -0.1030)
    for (dx, dy, r_) in ((0.0, -0.0080, 0.0092), (-0.0095, 0.0010, 0.0078), (0.0095, 0.0010, 0.0078)):
        k.slab(circle(RC[0] + dx, RC[1] + dy, r_, 10), 0.0060, 0.0009, BRASS)
    k.slab(circle(RC[0], RC[1] - 0.0020, 0.0080, 10), 0.0062, 0.0008, BRASS)
    k.plate(circle(RC[0], RC[1] - 0.0040, 0.0066, 10), 0.0062, 0.0004, 0.0004, BLUE)
    for s in (1, -1):
        k.plate(circle(RC[0] + s * 0.0098, RC[1] + 0.0012, 0.0036, 10), 0.0060, 0.0004, 0.0003, BLUE)
    k.plate(circle(RC[0], RC[1] - 0.0040, 0.0024, 8), 0.0066, 0.0004, 0.0, NAVY, ink=False, glow=True)
    # ---- ANIM: crimson silk tassel hanging from the pommel
    TP = (0.0, -0.1190)
    k.begin("Tassel", anim="Sway", axis="Z", amp=14, freq=1.0, pivot=(TP[0], TP[1], 0.0),
            note="crimson silk tassel hangs from the ruyi pommel and sways about local Z: sine +-14 deg, 1.0 Hz; optional whip +25 deg on throw")
    k.bandslab([(TP[0], TP[1] + 0.0010), (TP[0] + 0.0030, TP[1] - 0.0060), (TP[0] + 0.0060, TP[1] - 0.0120)], [0.0018, 0.0018, 0.0018], 0.0016, 0.0004, RED)
    KN = (TP[0] + 0.0070, TP[1] - 0.0145)
    k.slab(circle(KN[0], KN[1], 0.0042, 10), 0.0034, 0.0007, BRASS)
    k.plate(circle(KN[0], KN[1], 0.0018, 6), 0.0034, 0.0003, 0.0, NAVY, ink=False, glow=True)
    d = Vector((0.0070, -0.0175)).normalized(); nn = Vector((-d.y, d.x))
    top = Vector((KN[0], KN[1])) + d * 0.0040
    TS = ccw([tuple(top + nn * 0.0034), tuple(top - nn * 0.0034), tuple(top + d * 0.0330 - nn * 0.0080), tuple(top + d * 0.0360), tuple(top + d * 0.0330 + nn * 0.0080)])
    k.slab(TS, 0.0024, 0.0006, RED)
    for f in (-0.55, -0.18, 0.18, 0.55):
        a = top + nn * (0.0026 * f) ; e = top + d * 0.0320 + nn * (0.0068 * f)
        k.ribbon([tuple(a), tuple(e)], 0.0006, 0.0024, 0.0003, WRAP)
    k.ribbon([tuple(top + d * 0.0030 + nn * 0.0036), tuple(top + d * 0.0030 - nn * 0.0036)], 0.0018, 0.0026, 0.0004, BRASS, ink=True)
    k.end()
    return finishFS(k, jfx(b, ea=0.15, eb=0.70, ec=gc, extra={"Plaque": (-0.0015, 0.0120 + 0.0050 * GS, 0.0068), "ScrollA": (-0.0015 - 0.0305 * GS, 0.0120 + 0.0130 * GS, 0.0), "ScrollB": (-0.0015 + 0.0335 * GS, 0.0120 + 0.0130 * GS, 0.0),
                                                             "Pommel": (RC[0], RC[1] - 0.0040, 0.0066), "Tassel": (0.0110, -0.1450, 0.0)}))

# ===================== 2. STINGER — scorpion: blade = hooked black chitin stinger with a venom channel, venom-bulb guard in a gold cage,
# segmented tail grip over a glowing venom core, carapace pommel with gold eyes and legs; ANIM: two big pincers snap =====================
def st_ue(t): return 0.0135 - 0.0040 * t + 0.0050 * math.sin(math.pi * t ** 0.7)
def st_us(t): return -0.0200 + 0.0295 * t ** 2.3
def pincer(k, s):
    k.bandslab([(s * 0.0100, 0.0060), (s * 0.0240, 0.0080), (s * 0.0345, 0.0200)], [0.0084, 0.0074, 0.0070], 0.0042, 0.0008, GUN)
    k.plate(circle(s * 0.0240, 0.0080, 0.0030, 8), 0.0042, 0.0004, 0.0003, BRASS)
    H = circle(s * 0.0375, 0.0340, 0.0160, 16, sx=0.66)
    k.slab(H, 0.0052, 0.0010, GUN)
    k.plate(circle(s * 0.0375, 0.0335, 0.0108, 14, sx=0.56), 0.0052, 0.0004, 0.0003, NAVY)
    k.plate(band([(s * 0.0410, 0.0230), (s * 0.0440, 0.0340), (s * 0.0420, 0.0440)], [0.0020, 0.0024, 0.0016]), 0.0056, 0.0004, 0.0, BRASS)
    k.bandslab([(s * 0.0430, 0.0440), (s * 0.0455, 0.0580), (s * 0.0410, 0.0720), (s * 0.0340, 0.0805)], [0.0074, 0.0058, 0.0038, 0.0010], 0.0042, 0.0008, GUN)
    k.bandslab([(s * 0.0405, 0.0725), (s * 0.0340, 0.0805)], [0.0040, 0.0010], 0.0044, 0.0005, BRASS)
    k.bandslab([(s * 0.0315, 0.0440), (s * 0.0290, 0.0580), (s * 0.0305, 0.0680)], [0.0064, 0.0042, 0.0010], 0.0040, 0.0008, GUN)
    k.bandslab([(s * 0.0293, 0.0610), (s * 0.0305, 0.0680)], [0.0034, 0.0010], 0.0042, 0.0005, BRASS)
def build_stinger():
    k = KitFS2("Fang_Stinger", "stinger")
    b = jblade(k, ue=st_ue, us=st_us, face=GUN, spine=BRASS, edge=STEEL, sedge=NAVY)
    p, zf, c = b.path, b.zf, ctr(b)
    for (t0, t1) in ((0.10, 0.14), (0.25, 0.29), (0.40, 0.435)):
        k.strip(p, [t0, 0.5 * (t0 + t1), t1], lambda t: b.lo(t) + 0.0003, lambda t: b.hi(t) - 0.0003, zf, mat=BRASS, h=0.0004)
    vc = lambda t: b.hi(t) - 0.0034 * (1 - 0.55 * t)
    k.stadstrip(p, 0.03, 0.95, vc, lambda t: 0.0022 * (1 - 0.6 * t), zf, mat=NAVY, h=0.0003, n=9, cap=0.06)
    k.stadstrip(p, 0.04, 0.94, vc, lambda t: 0.0010 * (1 - 0.5 * t), lambda t: zf(t) + 0.0003, h=0.0004, glow=True, ink=False, n=9, cap=0.06)
    for t in (0.18, 0.33, 0.50):
        k.plate(stadium(b.lo(t) + 0.0022, Yj(t) - 0.0040, b.lo(t) + 0.0034, Yj(t) + 0.0040, 0.0008, 3), zf(t), 0.0003, 0.0, STEEL, ink=False)
    # venom-bulb guard in a gold cage
    BC = (-0.0030, 0.0160)
    k.slab(circle(BC[0], BC[1], 0.0150, 22, sx=1.13), 0.0076, 0.0010, RED)
    k.ring(BC[0], BC[1], 0.0178, 0.0148, 0.0062, n=24, mat=BRASS, sx=1.13)
    k.plate(circle(BC[0], BC[1], 0.0098, 16, sx=1.13), 0.0076, 0.0004, 0.0, NAVY, ink=False, glow=True)
    for d in (-0.0060, 0.0, 0.0060):
        k.ribbon([(BC[0] + d * 1.6, BC[1] - 0.0145), (BC[0] + d * 2.0, BC[1]), (BC[0] + d * 1.6, BC[1] + 0.0145)], 0.0016, 0.0080, 0.0005, BRASS, ink=True)
    k.ribbon([(BC[0] - 0.0170, BC[1]), (BC[0] + 0.0170, BC[1])], 0.0016, 0.0080, 0.0005, BRASS, ink=True)
    # segmented tail grip over a glowing venom core
    k.tube(-0.0890, 0.0040, 0.0074, 0.0054, n=10, ink=False, glow=True, hull=False)
    for i in range(5):
        y0 = -0.0880 + i * 0.0186
        k.lathe([(y0, 0.0066), (y0 + 0.0022, 0.0092), (y0 + 0.0100, 0.0106), (y0 + 0.0156, 0.0096), (y0 + 0.0172, 0.0070)], [INK, GUN, GUN, INK], n=10)
        k.tube(y0 + 0.0060, y0 + 0.0080, 0.0106, 0.0077, BRASS, n=10, ink=False, hull=False)
    # carapace pommel: gold rim, gold eyes (gems), chelicerae, three legs per side
    collar(k, -0.0905, BRASS, 0.0094)
    CP = ccw([(0.0000, -0.0915), (0.0140, -0.0935), (0.0185, -0.1040), (0.0125, -0.1175), (0.0000, -0.1235), (-0.0125, -0.1175), (-0.0185, -0.1040), (-0.0140, -0.0935)])
    k.slab(CP, 0.0060, 0.0010, GUN)
    k.plate(inset(CP, 0.0028), 0.0060, 0.0004, 0.0003, NAVY)
    k.plate(band([(0.0000, -0.0950), (0.0000, -0.1150)], [0.0026, 0.0018]), 0.0064, 0.0004, 0.0, BRASS)
    for s in (1, -1):
        k.gem(s * 0.0060, -0.1110, 0.0023, 0.0064, h=0.0016, n=8, bezel=BRASS, bezel_w=0.0008)
        k.bandslab([(s * 0.0050, -0.1215), (s * 0.0070, -0.1290), (s * 0.0030, -0.1330)], [0.0034, 0.0026, 0.0008], 0.0026, 0.0006, BRASS)
        for i in range(3):
            y = -0.0960 - 0.0075 * i
            k.bandslab([(s * 0.0160, y), (s * 0.0260, y + 0.0040), (s * 0.0310, y - 0.0050)], [0.0034, 0.0028, 0.0008], 0.0022, 0.0006, GUN)
    # ---- ANIM: two pincers snap (mirrored amplitude)
    for s, nm in ((-1, "ClawA"), (1, "ClawB")):
        k.begin(nm, anim="Sway", axis="Z", amp=-7 * s, freq=1.4, pivot=(s * 0.0110, 0.0060, 0.0),
                note=f"pincer ({'spine' if s < 0 else 'edge'} side) swings about local Z at the shoulder: sine, amp {-7 * s:+d} deg, 1.4 Hz "
                     "(ClawA/ClawB mirrored -> both close towards the blade together); optional fast snap -> +12 deg in 0.08 s on throw")
        pincer(k, s)
        k.end()
    return finishFS(k, jfx(b, ea=0.08, eb=0.80, ec=vc, extra={"Bulb": (BC[0], BC[1], 0.0076), "ClawA": (-0.0375, 0.0340, 0.0), "ClawB": (0.0375, 0.0340, 0.0),
                                                             "Eyes": (0.0, -0.1110, 0.0064)}))

# ===================== 3. LEGION — spartan: bronze leaf blade (xiphos) with a black fuller and a crimson glow, hoplite-shield guard
# with a gold lambda, leather grip with crimson cords, Corinthian-helmet pommel with a huge crimson crest; ANIM: crimson cape sways =====================
def lg_ue(t): return 0.0080 + 0.0015 * t + 0.0090 * math.sin(math.pi * t ** 1.25) ** 1.1
def lg_us(t): return -0.0085 + 0.0180 * t ** 1.4 - 0.0085 * math.sin(math.pi * t ** 1.25) ** 1.1
def build_legion():
    k = KitFS2("Fang_Legion", "legion")
    b = jblade(k, ue=lg_ue, us=lg_us, face=BRASS, spine=STEEL, edge=STEEL, sedge=GUN)
    p, zf, c = b.path, b.zf, ctr(b)
    k.stadstrip(p, 0.05, 0.80, c, lambda t: 0.0034 * (1 - 0.45 * t), zf, mat=NAVY, h=0.0003, n=8, cap=0.08)
    k.stadstrip(p, 0.07, 0.78, c, lambda t: 0.0012 * (1 - 0.4 * t), lambda t: zf(t) + 0.0003, h=0.0004, glow=True, ink=False, n=8, cap=0.08)
    for sd in (-1, 1):
        seg_ribbon(k, b, [(c(t) + sd * (0.0060 * (1 - 0.45 * t)), t) for t in dense(0.10, 0.70, 7)], 0.0007, GUN, lift=0.0002)
    k.strip(p, [0.0, 0.025, 0.05], lambda t: b.lo(t) + 0.0003, lambda t: b.hi(t) - 0.0003, zf, mat=RED, h=0.0004)
    # hoplite shield guard
    g0 = snap(k)
    SC = (-0.0015, 0.0160); R = 0.0255
    k.slab(circle(SC[0], SC[1], R, 28), 0.0062, 0.0010, BRASS)
    k.plate(circle(SC[0], SC[1], R - 0.0042, 26), 0.0062, 0.0004, 0.0004, RED)
    k.ribbon([(SC[0] + 0.0125, SC[1] - 0.0120), (SC[0] - 0.0150, SC[1]), (SC[0] + 0.0125, SC[1] + 0.0120)], 0.0046, 0.0066, 0.0006, BRASS, ink=True)
    for j in range(10):
        a = 2 * math.pi * (j + 0.5) / 10
        k.plate(circle(SC[0] + (R - 0.0021) * math.cos(a), SC[1] + (R - 0.0021) * math.sin(a), 0.0009, 5), 0.0062, 0.0003, 0.0, GUN, ink=False)
    k.gem(SC[0] + 0.0090, SC[1], 0.0026, 0.0066, h=0.0016, n=8, bezel=BRASS, bezel_w=0.0008)
    xform_since(k, g0, scl_about((-0.0015, 0.0160), 1.2, 1.0))
    # leather grip with crimson cords
    collar(k, 0.0010, BRASS, 0.0100)
    k.tube(-0.0870, 0.0000, 0.0092, 0.0067, WRAP, n=12, ch=0.0008)
    k.helix(-0.0850, -0.0030, 3.0, 0.0092, 0.0067, 0.0016, a0=0.0, mats=[RED] * 4, n=4, spt=9)
    k.helix(-0.0850, -0.0030, 3.0, 0.0092, 0.0067, 0.0016, a0=math.pi, mats=[RED] * 4, n=4, spt=9)
    k.tube(-0.0450, -0.0430, 0.0100, 0.0073, n=10, ink=False, glow=True, hull=False)
    # Corinthian helmet pommel, front view (top of the helmet = -X = up in side view) with a tall crimson crest fan
    collar(k, -0.0890, BRASS, 0.0094)
    HCx, HCy = 0.0, -0.1085
    h0 = snap(k)
    L2W = lambda u, v: (HCx - v, HCy + u)
    lw = lambda pts: [L2W(u, v) for (u, v) in pts]
    CR = lw([(-0.0105, 0.0120), (-0.0175, 0.0220), (-0.0165, 0.0330), (-0.0080, 0.0400), (0.0030, 0.0410), (0.0130, 0.0350), (0.0185, 0.0250), (0.0115, 0.0120)])
    k.slab(ccw(CR), 0.0042, 0.0009, RED)
    for (u, v) in ((-0.0150, 0.0250), (-0.0110, 0.0350), (-0.0020, 0.0395), (0.0080, 0.0380), (0.0150, 0.0290)):
        k.ribbon([L2W(0.0005, 0.0150), L2W(u * 0.92, v * 0.96)], 0.0010, 0.0042, 0.0004, NAVY)
    k.bandslab(lw([(-0.0120, 0.0115), (0.0, 0.0175), (0.0125, 0.0115)]), [0.0036, 0.0040, 0.0036], 0.0050, 0.0007, BRASS)
    HM = ccw(lw([(-0.0145, 0.0040), (-0.0135, 0.0105), (-0.0090, 0.0150), (0.0, 0.0165), (0.0090, 0.0150), (0.0135, 0.0105), (0.0145, 0.0040),
                 (0.0145, -0.0080), (0.0125, -0.0170), (0.0040, -0.0200), (0.0030, -0.0060), (-0.0030, -0.0060), (-0.0040, -0.0200), (-0.0125, -0.0170), (-0.0145, -0.0080)]))
    k.slab(HM, 0.0064, 0.0010, BRASS)
    k.plate(band(lw([(-0.0120, 0.0000), (-0.0040, 0.0008), (0.0040, 0.0008), (0.0120, 0.0000)]), [0.0042, 0.0040, 0.0040, 0.0042]), 0.0064, 0.0004, 0.0003, GUN)
    k.plate(band(lw([(-0.0105, 0.0000), (-0.0040, 0.0007), (0.0040, 0.0007), (0.0105, 0.0000)]), [0.0016, 0.0016, 0.0016, 0.0016]), 0.0068, 0.0003, 0.0, NAVY, ink=False, glow=True)
    k.plate(band(lw([(0.0, 0.0060), (0.0, -0.0080)]), [0.0030, 0.0022]), 0.0070, 0.0005, 0.0003, BRASS)
    k.plate(band(lw([(-0.0120, 0.0045), (-0.0060, 0.0100), (0.0, 0.0115), (0.0060, 0.0100), (0.0120, 0.0045)]), 0.0020), 0.0064, 0.0004, 0.0003, STEEL)
    xform_since(k, h0, scl_about((0.0, -0.0960), 1.22, 1.0))
    # ---- ANIM: crimson cape hanging from the shield, sways
    CPV = (0.0120, -0.0020)
    k.begin("Cape", anim="Sway", axis="Z", amp=7, freq=0.9, pivot=(CPV[0], CPV[1], 0.0),
            note="crimson cape pinned under the shield sways about local Z: sine +-7 deg, 0.9 Hz; optional: flare +15 deg on throw")
    CA = ccw([(0.0100, -0.0010), (0.0175, -0.0010), (0.0270, -0.0280), (0.0315, -0.0560), (0.0335, -0.0790), (0.0270, -0.0740),
              (0.0225, -0.0815), (0.0175, -0.0730), (0.0130, -0.0760), (0.0125, -0.0450), (0.0110, -0.0200)])
    k.slab(CA, 0.0015, 0.0005, RED)
    k.plate(band([(0.0140, -0.0060), (0.0200, -0.0300), (0.0230, -0.0560), (0.0230, -0.0700)], [0.0012, 0.0012, 0.0012, 0.0008]), 0.0015, 0.0003, 0.0, NAVY, ink=False)
    k.plate(band([(0.0130, -0.0720), (0.0175, -0.0700), (0.0225, -0.0770), (0.0300, -0.0740)], 0.0014), 0.0015, 0.0003, 0.0, BRASS, ink=True)
    k.disc(0.0140, -0.0020, 0.0028, 0.0016, 0.0012, 0.0004, BRASS, n=8)
    k.end()
    return finishFS(k, jfx(b, ea=0.10, eb=0.70, ec=c, extra={"Shield": (SC[0], SC[1], 0.0066), "Lambda": (SC[0] - 0.0180, SC[1], 0.0066),
                                                            "Visor": (-0.0006, -0.1116, 0.0068), "Crest": (-0.0427, -0.1116, 0.0), "Cape": (0.0300, -0.0600, 0.0)}))

# ===================== 4. RIFT — dimensional rift: void blade with a stepped spine, glowing fractures and a detached floating
# shard, the blade emerges from a swirling portal inside a rotating ring, fractured grip, split claw pommel; ANIM: ring spins, shard hovers =====================
def rf_ue(t): return 0.0130 - 0.0035 * t + 0.0030 * math.sin(math.pi * t) ** 0.9
def rf_base(t): return -0.0180 + 0.0230 * t ** 1.7
def rf_us(t): return rf_base(t) + 0.0045 * ease((t - 0.40) / 0.05)
def build_rift():
    k = KitFS2("Fang_Rift", "rift")
    b = jblade(k, ue=rf_ue, us=rf_us, face=NAVY, spine=STEEL, edge=STEEL, sedge=GUN)
    p, zf, c = b.path, b.zf, ctr(b)
    for (t, pts_) in ((0.20, [(-0.30, 0.0), (0.10, 0.030), (-0.05, -0.012), (0.42, 0.022)]), (0.62, [(-0.30, -0.010), (0.05, 0.022), (-0.10, -0.016), (0.40, 0.015)])):
        w = b.hi(t) - b.lo(t); pts = [(c(t) + fx_ * w, t + dt) for (fx_, dt) in pts_]
        seg_ribbon(k, b, pts, 0.0020, GUN, lift=0.0002)
        seg_ribbon(k, b, pts, 0.0008, NAVY, lift=0.0005, glow=True)
    k.stadstrip(p, 0.43, 0.84, lambda t: b.lo(t) + 0.0012, 0.0008, lambda t: zf(t) + 0.0002, h=0.0004, glow=True, ink=False, n=6, cap=0.05)
    k.stadstrip(p, 0.06, 0.36, lambda t: b.hi(t) - 0.0034, 0.0014, zf, mat=STEEL, h=0.0003, n=5)
    # static portal swirl over the blade root (both faces)
    PC = (-0.0020, 0.0150)
    k.plate(circle(PC[0], PC[1], 0.0250, 22), 0.0054, 0.0004, 0.0003, NAVY)
    for a0 in (0.0, math.pi * 2 / 3, math.pi * 4 / 3):
        pts = [(PC[0] + (0.0030 + 0.0200 * i / 10) * math.cos(a0 + 2.2 * i / 10), PC[1] + (0.0030 + 0.0200 * i / 10) * math.sin(a0 + 2.2 * i / 10)) for i in range(11)]
        k.ribbon(pts, 0.0024, 0.0058, 0.0004, RED, ink=True)
        k.ribbon(pts[1:-1], 0.0009, 0.0062, 0.0003, NAVY, ink=False) if False else None
    k.plate(circle(PC[0], PC[1], 0.0046, 10), 0.0058, 0.0005, 0.0, NAVY, ink=False, glow=True)
    # fractured grip over a glowing core
    collar(k, 0.0010, STEEL, 0.0100)
    k.tube(-0.0890, 0.0000, 0.0078, 0.0057, n=10, ink=False, glow=True, hull=False)
    for i, (y0, y1) in enumerate(((-0.0880, -0.0650), (-0.0630, -0.0420), (-0.0400, -0.0200), (-0.0180, -0.0010))):
        k.tube(y0, y1, 0.0098, 0.0071, WRAP if i % 2 == 0 else GUN, n=6, ch=0.0010, tilt=0.18 * (1 if i % 2 else -1), rot=i * 0.5)
    # split claw pommel
    collar(k, -0.0905, STEEL, 0.0094)
    cl = [(0.0030, -0.0920), (0.0004, -0.1000), (-0.0042, -0.1068)]
    cl2 = [(-0.0070, -0.1095), (-0.0120, -0.1140), (-0.0195, -0.1182), (-0.0280, -0.1196)]
    k.bandslab(cl, [0.0175, 0.0165, 0.0140], 0.0058, 0.0009, STEEL)
    k.bandslab(cl2, [0.0128, 0.0108, 0.0074, 0.0014], 0.0058, 0.0009, STEEL)
    k.plate(band(cl, [0.0090, 0.0080, 0.0066]), 0.0058, 0.0004, 0.0003, NAVY)
    k.slab(ccw([(-0.0010, -0.1078), (-0.0068, -0.1040), (-0.0112, -0.1098), (-0.0050, -0.1140)]), 0.0050, 0.0, NAVY, hull=False, glow=True, ink=False)
    # ---- ANIM 1: portal ring spins in the blade plane
    k.begin("Ring", anim="Spin", axis="Z", speed=60, pivot=(PC[0], PC[1], 0.0),
            note="portal ring spins about local Z (blade-face normal) through the portal centre: 60 deg/s; 3 violet nodes show the rotation; optional 360 deg whip on equip")
    k.ring(PC[0], PC[1], 0.0345, 0.0272, 0.0042, n=32, mat=STEEL)
    k.ring(PC[0], PC[1], 0.0290, 0.0266, 0.0046, n=32, ink=False, glow=True, hull=False)
    for j in range(3):
        a = math.pi / 2 + 2 * math.pi * j / 3; x, y = PC[0] + 0.0310 * math.cos(a), PC[1] + 0.0310 * math.sin(a)
        k.slab(circle(x, y, 0.0074, 4, sx=1.0, a0=a), 0.0052, 0.0009, RED)
        k.gem(x, y, 0.0024, 0.0052, h=0.0016, n=4, bezel=None, a0=a)
    k.end()
    # ---- ANIM 2: detached spine shard hovers over the step
    k.begin("Shard", anim="Float", axis="X", amp=0.0012, freq=0.9, pivot=(rf_base(0.62) - 0.0030, Yj(0.62), 0.0),
            note="broken spine shard hovers above the blade step: sine +-1.2 mm along local X (away from / towards the spine), 0.9 Hz; Neon seam under it pulses")
    st = dense(0.45, 0.82, 8)
    lo_ = [(rf_us(t) - 0.0016, Yj(t)) for t in st]
    hi_ = [(rf_base(t) - 0.0034 * (1 - 0.4 * (t - 0.45) / 0.37), Yj(t) - 0.0010) for t in reversed(st)]
    S = ccw(lo_ + hi_)
    k.slab(S, 0.0024, 0.0006, NAVY, side=STEEL)
    k.plate(inset(S, 0.0010), 0.0024, 0.0003, 0.0, STEEL, ink=True)
    k.end()
    return finishFS(k, jfx(b, ea=0.20, eb=0.62, ec=lambda t: c(t), extra={"Portal": (PC[0], PC[1], 0.0058), "Ring": (PC[0], PC[1] + 0.0310, 0.0),
                                                                         "Shard": (rf_base(0.62) - 0.0030, Yj(0.62), 0.0), "Pommel": (-0.0060, -0.1090, 0.0)}))

# ===================== 5. SOVEREIGN — royal regalia: royal-blue enamel blade with a clip point, gold fleur-de-lis and filigree, ruby inlays,
# jewelled crown guard over an ermine band, velvet grip with gold wire; ANIM: sovereign's orb with a cross spins =====================
def sv_ue(t): return 0.0135 - 0.0040 * t + 0.0045 * math.sin(math.pi * t) ** 0.8
def sv_us(t):
    f = max(0.0, (t - 0.58) / 0.42)
    return -0.0165 + 0.0030 * t + 0.0230 * f ** 0.9
def build_sovereign():
    k = KitFS2("Fang_Sovereign", "sovereign")
    b = jblade(k, ue=sv_ue, us=sv_us, face=BLUE, spine=BRASS, edge=STEEL, sedge=GUN)
    p, zf, c = b.path, b.zf, ctr(b)
    k.stadstrip(p, 0.20, 0.62, lambda t: b.lo(t) + 0.0030, 0.0016, zf, mat=NAVY, h=0.0003, n=6)
    k.stadstrip(p, 0.21, 0.61, lambda t: b.lo(t) + 0.0030, 0.0007, lambda t: zf(t) + 0.0003, h=0.0004, glow=True, ink=False, n=6)
    seg_ribbon(k, b, [(c(t) + 0.0015 + 0.0016 * math.sin(2 * math.pi * 3 * t), t) for t in dense(0.20, 0.80, 16)], 0.0011, BRASS, lift=0.0002)
    for t in (0.36, 0.56):
        k.gem(c(t) + 0.0015, Yj(t), 0.0026, zf(t), h=0.0016, n=8, bezel=BRASS, bezel_w=0.0009)
    # fleur-de-lis at the blade root
    fx0, fy0 = c(0.06) + 0.0010, Yj(0.03)
    pet, _ = leaf_poly((fx0, fy0), (fx0, fy0 + 0.0190), 0.0070)
    k.plate(pet, zf(0.05), 0.0006, 0.0004, BRASS)
    for s in (1, -1):
        k.plate(band([(fx0, fy0 + 0.0030), (fx0 + s * 0.0055, fy0 + 0.0055), (fx0 + s * 0.0075, fy0 + 0.0105), (fx0 + s * 0.0048, fy0 + 0.0130)],
                     [0.0024, 0.0028, 0.0020, 0.0008]), zf(0.05), 0.0006, 0.0004, BRASS)
    k.plate(stadium(fx0 - 0.0060, fy0 + 0.0040, fx0 + 0.0060, fy0 + 0.0040, 0.0012, 3), zf(0.05) + 0.0004, 0.0004, 0.0003, BRASS)
    # jewelled crown guard over an ermine band
    g0 = snap(k)
    CRN = ccw([(-0.0260, 0.0020), (0.0240, 0.0020), (0.0245, 0.0140), (0.0225, 0.0300), (0.0160, 0.0190), (0.0100, 0.0350), (0.0040, 0.0200),
               (-0.0015, 0.0420), (-0.0070, 0.0200), (-0.0130, 0.0350), (-0.0190, 0.0190), (-0.0255, 0.0300), (-0.0275, 0.0140)])
    k.slab(CRN, 0.0066, 0.0010, BRASS)
    k.plate(ccw([(-0.0245, 0.0045), (0.0225, 0.0045), (0.0225, 0.0125), (-0.0255, 0.0125)]), 0.0066, 0.0004, 0.0003, RED)
    k.gem(-0.0015, 0.0085, 0.0040, 0.0070, h=0.0022, n=8, bezel=BRASS, bezel_w=0.0010)
    for x in (-0.0170, 0.0140):
        k.plate(circle(x, 0.0085, 0.0026, 4, a0=math.pi / 4), 0.0070, 0.0005, 0.0003, BLUE)
    for (x, y) in ((-0.0255, 0.0300), (-0.0130, 0.0350), (-0.0015, 0.0420), (0.0100, 0.0350), (0.0225, 0.0300)):
        k.slab(circle(x, y + 0.0020, 0.0030, 10), 0.0046, 0.0006, WHITE)
    ERM = stadium(-0.0250, -0.0030, 0.0230, -0.0030, 0.0046, 5)
    k.slab(ERM, 0.0072, 0.0010, WHITE)
    for x in (-0.0190, -0.0110, -0.0030, 0.0050, 0.0130, 0.0200):
        k.plate(ccw([(x, -0.0050), (x + 0.0012, -0.0030), (x, -0.0008), (x - 0.0012, -0.0030)]), 0.0072, 0.0003, 0.0, GUN, ink=False)
    xform_since(k, g0, scl_about((-0.0015, 0.0060), 1.28, 1.0))
    # velvet grip with gold wire
    k.tube(-0.0860, -0.0060, 0.0092, 0.0067, RED, n=12, ch=0.0008)
    k.helix(-0.0850, -0.0080, 4.0, 0.0092, 0.0067, 0.0011, a0=0.0, mats=[BRASS] * 4, n=4, spt=9)
    k.helix(-0.0850, -0.0080, 4.0, 0.0092, 0.0067, 0.0011, a0=math.pi, mats=[BRASS] * 4, n=4, spt=9)
    collar(k, -0.0880, BRASS, 0.0100)
    # ---- ANIM: sovereign's orb with a cross spins about the knife axis
    OC = (0.0, -0.1040)
    o0 = snap(k)
    k.begin("Orb", anim="Spin", axis="Y", speed=90, pivot=(0.0, OC[1], 0.0),
            note="sovereign's orb + cross spin about local Y (knife axis) 90 deg/s; ruby on the cross catches the light each turn; optional fast spin on equip")
    k.lathe([(-0.0905, 0.0010), (-0.0925, 0.0068), (-0.0965, 0.0110), (-0.1040, 0.0130), (-0.1115, 0.0110), (-0.1155, 0.0068), (-0.1175, 0.0010)], [BLUE] * 6, n=14)
    k.tube(-0.1050, -0.1030, 0.0135, 0.0098, BRASS, n=14, ink=False, hull=False)
    s0 = snap(k)
    k.ring(OC[0], OC[1], 0.0137, 0.0121, 0.0018, n=24, mat=BRASS, hull=False)
    xform_since(k, s0, Matrix.Diagonal((1, 1, 1 / FAT, 1)))
    s0 = snap(k)
    k.ring(OC[0], OC[1], 0.0137, 0.0121, 0.0018, n=24, mat=BRASS, hull=False)
    xform_since(k, s0, rotY_about((0.0, OC[1], 0.0), math.pi / 2))
    k.slab(ccw([(-0.0026, -0.1170), (0.0026, -0.1170), (0.0026, -0.1360), (-0.0026, -0.1360)]), 0.0024, 0.0006, BRASS)
    k.slab(ccw([(-0.0080, -0.1265), (0.0080, -0.1265), (0.0080, -0.1305), (-0.0080, -0.1305)]), 0.0024, 0.0006, BRASS)
    k.gem(0.0, -0.1285, 0.0018, 0.0024, h=0.0012, n=6, bezel=None)
    k.end()
    xform_since(k, o0, scl_about(OC, 1.22, 1.22))
    return finishFS(k, jfx(b, ea=0.22, eb=0.60, ec=lambda t: b.lo(t) + 0.0030, extra={"Crown": (-0.0015, 0.0091, 0.0070), "CrownTop": (-0.0015, 0.0590, 0.0),
                                                                                    "Orb": (0.0, OC[1], 0.0), "Cross": (0.0, -0.1339, 0.0)}))

BUILDERS = {"Fang_Jade": build_jade, "Fang_Stinger": build_stinger, "Fang_Legion": build_legion, "Fang_Rift": build_rift, "Fang_Sovereign": build_sovereign}
NAMES = {"Fang_Jade": "1_jade", "Fang_Stinger": "2_stinger", "Fang_Legion": "3_legion", "Fang_Rift": "4_rift", "Fang_Sovereign": "5_sovereign"}
