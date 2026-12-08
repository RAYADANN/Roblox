# 5 skins for I Hunter v5. Units m, +Y = towards tip, X = width (+X = edge = bottom in side view), Z = thickness (x FAT in finishT).
# Anchors as Knife_I v5: blade y 0.028..0.196, Grip (0,-0.040), Tip (-0.005,0.196), Trail y -0.118. exec() after hs1_lib.py
import bpy, math
from mathutils import Vector, Matrix

def rivet(k, x, y, z, r=0.0011, mat=STEEL): k.disc(x, y, r, z, 0.0006, 0.0003, mat, n=8)

# ===================== 1. OUTLAW — Wild-West Bowie: clip-point blade, lucky horseshoe guard, tooled leather + conchos, spinning revolver-cylinder pommel =====================
def ue_bowie(t):
    if t < 0.62: return 0.0158 + 0.0024 * math.sin(0.5 * math.pi * t / 0.62)
    u = (t - 0.62) / 0.38; return 0.0182 + (TIPX - 0.0182) * u ** 1.6
def us_bowie(t):
    if t < 0.50: return -0.0134
    u = (t - 0.50) / 0.50; return -0.0134 + (TIPX + 0.0134) * (1 - (1 - u) ** 2.2)
def build_outlaw():
    k = KitHS("Hunter_Outlaw", "outlaw")
    ts = [0, .1, .25, .4, .5, .56, .62, .69, .76, .83, .89, .94, .975, 1]
    b = iblade(k, ue_bowie, us_bowie, face=STEEL, spine=BRASS, ts=ts)
    p, zf = b.path, b.zf
    # dark fuller with turquoise glow line + silver false-edge line on the clip
    k.stadstrip(p, 0.10, 0.52, lambda t: 0.0004, 0.0040, zf, mat=NAVY, h=0.0004)
    k.stadstrip(p, 0.12, 0.50, lambda t: 0.0004, 0.0019, lambda t: zf(t) + 0.0004, h=0.0008, glow=True)
    k.strip(p, [0.54, 0.62, 0.70, 0.78, 0.86, 0.92], lambda t: b.lo(t) + 0.0004, lambda t: b.lo(t) + 0.0011, zf, mat=BRASS, h=0.0003, ink=True)
    # three turquoise stones in silver bezels along the spine panel (Navajo silverwork)
    for t in (0.14, 0.27, 0.40):
        x = b.lo(t) + 0.0040; y = Yi(t)
        k.plate(circle(x, y, 0.0030, 10, sx=0.8), zf(t), 0.0005, 0.0004, STEEL)
        k.plate(circle(x, y, 0.0019, 8, sx=0.8), zf(t) + 0.0005, 0.0005, 0.0004, BLUE)
    for t in (0.20, 0.335):
        k.ribbon([(b.lo(t) + 0.0028, Yi(t) - 0.004), (b.lo(t) + 0.0046, Yi(t)), (b.lo(t) + 0.0028, Yi(t) + 0.004)], 0.0008, zf(t), 0.0003, STEEL)
    # lucky horseshoe guard (U opening towards the tip): round heel at the grip side, straight branches, nail holes, calkins
    HC = (0.0, 0.0180); RH = 0.0215; P = []
    for i in range(9):
        a = math.radians(180 + 180 * i / 8); P.append((HC[0] + RH * math.cos(a), HC[1] + RH * math.sin(a)))
    P = [(-0.0200, 0.0480), (-0.0207, 0.0400), (-0.0212, 0.0320), (-0.0215, 0.0250)] + P + [(0.0215, 0.0250), (0.0212, 0.0320), (0.0207, 0.0400), (0.0200, 0.0480)]
    n = len(P)
    W = [0.0084] + [0.0098] * (n - 2) + [0.0084]
    W = [w * (1.0 + 0.15 * math.sin(math.pi * i / (n - 1))) for i, w in enumerate(W)]
    curve_strip(k, P, W, 0.0044, 0.0008, STEEL)
    k.plate(band(P[1:-1], 0.0020), 0.0044, 0.0003, 0.0, GUN, ink=True)
    for i in (2, 4, 6, 10, 12, 14):
        x, y = P[i]; k.plate(ccw([(x - 0.0011, y - 0.0008), (x + 0.0011, y - 0.0008), (x + 0.0011, y + 0.0008), (x - 0.0011, y + 0.0008)]), 0.0047, 0.0003, 0.0, BRASS, ink=True)
    for s_ in (1, -1):    # calkins: little blocks turned outward at the branch ends
        k.slab(ccw([(s_ * 0.0150, 0.0462), (s_ * 0.0285, 0.0462), (s_ * 0.0285, 0.0518), (s_ * 0.0150, 0.0518)]), 0.0046, 0.0007, STEEL)
        k.plate(ccw([(s_ * 0.0170, 0.0478), (s_ * 0.0265, 0.0478), (s_ * 0.0265, 0.0502), (s_ * 0.0170, 0.0502)]), 0.0046, 0.0003, 0.0, GUN, ink=True)
    k.plate(circle(0.0, -0.0022, 0.0022, 8), 0.0047, 0.0005, 0.0004, BRASS)
    k.plate(circle(0.0, -0.0022, 0.0011, 6), 0.0052, 0.0004, 0.0, BLUE, ink=False, glow=True)
    # tooled-leather hub joining horseshoe, blade root and grip; silver concho with the sunset gem
    hub = ccw([(-0.0128, 0.0090), (0.0128, 0.0090), (0.0150, 0.0160), (0.0150, 0.0300), (-0.0150, 0.0300), (-0.0150, 0.0160)])
    k.slab(hub, 0.0058, 0.0008, WRAP)
    k.plate(inset(hub, 0.0016), 0.0058, 0.0004, 0.0004, NAVY)
    k.plate(circle(0.0, 0.0215, 0.0078, 16), 0.0062, 0.0006, 0.0005, STEEL)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8; k.plate(circle(0.0064 * math.cos(a), 0.0215 + 0.0064 * math.sin(a), 0.0009, 5), 0.0068, 0.0003, 0.0, GUN, ink=False)
    k.gem(0.0, 0.0215, 0.0040, 0.0068, h=0.0022, n=8, bezel=BRASS, bezel_w=0.0008)
    # grip: tan tooled leather, silver conchos with turquoise, rawhide lacing, turquoise glow band
    k.lathe([(0.0070, 0.0084), (0.0078, 0.0100), (0.0094, 0.0102)], [INK, STEEL], n=12)
    prof = [(-0.0880, 0.0086), (-0.0860, 0.0098), (-0.0600, 0.0104), (-0.0300, 0.0100), (-0.0050, 0.0096), (0.0094, 0.0094)]
    k.lathe(prof, [INK, WRAP, WRAP, WRAP, WRAP], n=10)
    for y in (-0.0180, -0.0640):
        k.plate(circle(0.0, y, 0.0058, 12), 0.0070, 0.0006, 0.0005, STEEL)
        k.plate(circle(0.0, y, 0.0030, 8), 0.0076, 0.0005, 0.0004, BLUE)
        for i in range(6):
            a = 2 * math.pi * i / 6; k.plate(circle(0.0045 * math.cos(a), y + 0.0045 * math.sin(a), 0.0007, 4), 0.0076, 0.0002, 0.0, GUN, ink=False)
    for yb_ in (-0.0855, -0.0090):     # rawhide lacing bands at both ends of the grip
        k.wraps2(yb_, 2, 0.0026, 0.0008, 0.0104, 0.0076, WHITE, tilts=(0.25,), bulge=0.0)
    for y in (-0.0300, -0.0500):        # stamped diamonds between the conchos
        k.plate(ccw([(0.0, y - 0.0040), (0.0030, y), (0.0, y + 0.0040), (-0.0030, y)]), 0.0071, 0.0004, 0.0003, BRASS)
        k.plate(ccw([(0.0, y - 0.0018), (0.0013, y), (0.0, y + 0.0018), (-0.0013, y)]), 0.0075, 0.0003, 0.0, NAVY, ink=False)
    k.tube(-0.0425, -0.0385, 0.0110, 0.0080, n=12, ink=False, glow=True, hull=False)
    k.tube(-0.0440, -0.0425, 0.0108, 0.0078, STEEL, n=12, ch=0.0004)
    k.tube(-0.0385, -0.0370, 0.0108, 0.0078, STEEL, n=12, ch=0.0004)
    # silver ferrule + frame arm holding the cylinder axle
    k.lathe([(-0.0930, 0.0040), (-0.0905, 0.0084), (-0.0880, 0.0100), (-0.0870, 0.0094)], [STEEL, STEEL, INK], n=12)
    k.tube(-0.1255, -0.0920, 0.0020, 0.0016, STEEL, n=8, ch=0.0003)
    # ---- ANIM: revolver cylinder spins on its axle
    CY = -0.1080
    k.begin("Cylinder", anim="Spin", axis="Y", speed=180, pivot=(0.0, CY, 0.0),
            note="revolver cylinder spins about local Y (handle axis) 180 deg/s; show-off: 60 deg click-steps every 0.25 s")
    RC = 0.0128; RZ = RC / FAT
    k.tube(CY - 0.0110, CY + 0.0110, RC, RZ, STEEL, n=16, ch=0.0012)
    k.tube(CY + 0.0090, CY + 0.0112, RC + 0.0005, RZ + 0.0004, BRASS, n=16, ch=0.0005)
    k.tube(CY + 0.0058, CY + 0.0080, RC + 0.0003, RZ + 0.0002, n=16, ink=False, glow=True, hull=False)
    for i in range(6):
        s0 = snap(k)
        fl = ccw([(RC - 0.0010, CY - 0.0090), (RC + 0.0003, CY - 0.0090), (RC + 0.0003, CY + 0.0048), (RC - 0.0010, CY + 0.0048)])
        k.slab(fl, 0.0017, 0.0, GUN, hull=False, ink=False)
        xform_since(k, s0, rotY_about((0, CY, 0), 2 * math.pi * (i + 0.5) / 6))
    k.lathe([(CY - 0.0110, 0.0080), (CY - 0.0118, 0.0074), (CY - 0.0150, 0.0046), (CY - 0.0172, 0.0002)], [BRASS, BRASS, BRASS], n=10, rzk=1 / FAT)
    k.end()
    return finishHS(k, ifx(b, ea=0.12, eb=0.50, ec=0.0004, extra={"Concho": (0, 0.0215, 0.0068), "Cylinder": (0, CY, 0.0)}))


# ===================== 2. CORSAIR — treasure hunter: the whole handle is a ship's anchor (crown guard + flukes, rope shank, stock + ring),
# treasure-map inlay with a red X, compass in the crown with a spinning needle, gold doubloons swinging from a fluke =====================
def coin(k, cx, cy, r=0.0056, h=0.0012):
    k.slab(circle(cx, cy, r, 10), h, 0.0005, BRASS)
    k.plate(circle(cx, cy, r * 0.68, 10), h, 0.0003, 0.0003, BRASS)
    k.ribbon([(cx - r * 0.38, cy), (cx + r * 0.38, cy)], 0.0009, h + 0.0003, 0.0003, RED, ink=True)
    k.ribbon([(cx, cy - r * 0.38), (cx, cy + r * 0.38)], 0.0009, h + 0.0003, 0.0003, RED, ink=True)
def build_corsair():
    k = KitHS("Hunter_Corsair", "corsair")
    b = iblade(k, face=STEEL, spine=BRASS)
    p, zf = b.path, b.zf
    # treasure-map inlay: parchment strip, dotted route, red X; emerald glow line on the spine panel
    c = lambda t: 0.0010
    k.stadstrip(p, 0.08, 0.60, c, 0.0050, zf, mat=WHITE, h=0.0004)
    route = [(0.0030, 0.12), (-0.0012, 0.18), (0.0026, 0.25), (-0.0020, 0.32), (0.0018, 0.39), (-0.0006, 0.45)]
    for (x, t) in route[:-1]:
        k.plate(circle(x + 0.0010, Yi(t), 0.0011, 6), zf(t) + 0.0004, 0.0003, 0.0, RED, ink=True)
    for (x, t) in ((0.0022, 0.155), (0.0004, 0.215), (0.0008, 0.285), (-0.0004, 0.355), (0.0012, 0.42)):
        k.plate(circle(x + 0.0010, Yi(t), 0.0007, 5), zf(t) + 0.0004, 0.0003, 0.0, GUN, ink=False)
    xt = Yi(0.52)
    for d in (1, -1):
        k.ribbon([(0.0010 - 0.0040, xt - d * 0.0050), (0.0010 + 0.0040, xt + d * 0.0050)], 0.0019, zf(0.52) + 0.0004, 0.0005, RED, ink=True)
    for (x, t) in ((-0.0028, 0.10), (0.0040, 0.30)):     # tiny palm-isle and mountain marks
        k.plate(ccw([(x + 0.0014, Yi(t) - 0.0020), (x + 0.0014, Yi(t) + 0.0020), (x - 0.0012, Yi(t))]), zf(t) + 0.0004, 0.0003, 0.0, NAVY, ink=False)
    k.stadstrip(p, 0.05, 0.62, lambda t: b.lo(t) + 0.0014, 0.0008, lambda t: zf(t) + 0.0002, h=0.0005, glow=True, ink=False)
    # anchor crown (arc bulging to the tip) with arrow flukes at both arm ends
    AC = (0.0, -0.0050); RA = 0.0310
    P = arcpts(AC[0], AC[1], RA, math.radians(-4), math.radians(184), 15)
    W = [0.0070 + 0.0035 * math.sin(math.pi * i / 14) for i in range(15)]
    curve_strip(k, P, W, 0.0046, 0.0008, GUN)
    k.plate(band(P[1:-1], 0.0022), 0.0046, 0.0003, 0.0, BRASS, ink=True)
    for (x, y), a in ((P[0], math.radians(-4)), (P[-1], math.radians(184))):
        tg = Vector((math.sin(a), -math.cos(a))) if x > 0 else Vector((-math.sin(a), math.cos(a)))   # pointing back to the grip
        if tg.y > 0: tg = -tg
        nn = Vector((-tg.y, tg.x)); o = Vector((x, y))
        fl = [tuple(o - tg * 0.0050 + nn * 0.0030), tuple(o + tg * 0.0010 + nn * 0.0105), tuple(o + tg * 0.0150), tuple(o + tg * 0.0010 - nn * 0.0105), tuple(o - tg * 0.0050 - nn * 0.0030)]
        k.slab(ccw(fl), 0.0042, 0.0008, GUN)
        k.plate(inset(ccw(fl), 0.0020), 0.0042, 0.0004, 0.0004, BRASS)
        k.plate(inset(ccw(fl), 0.0042), 0.0046, 0.0003, 0.0, BLUE, ink=False, glow=True)
    # compass in the crown: brass bezel, parchment face with a compass rose
    CC = (0.0, 0.0150); RCm = 0.0132
    k.slab(circle(CC[0], CC[1], RCm, 16), 0.0060, 0.0009, BRASS)
    k.plate(circle(CC[0], CC[1], RCm - 0.0020, 18), 0.0060, 0.0003, 0.0004, WHITE)
    for i in range(8):
        a = math.pi * i / 4; L_ = 0.0094 if i % 2 == 0 else 0.0060
        d = Vector((math.cos(a), math.sin(a))); nn = Vector((-d.y, d.x)); o = Vector(CC)
        k.plate(ccw([tuple(o + nn * 0.0016), tuple(o + d * L_), tuple(o - nn * 0.0016)]), 0.0063, 0.0003, 0.0, NAVY if i % 2 == 0 else GUN, ink=False)
    for i in range(4):
        a = math.pi / 2 * i + math.pi / 4; k.plate(circle(CC[0] + 0.0116 * math.cos(a), CC[1] + 0.0116 * math.sin(a), 0.0009, 6), 0.0060, 0.0003, 0.0, GUN, ink=False)
    # grip = anchor shank: dark iron core with a thick twisted rope
    k.lathe([(-0.0880, 0.0074), (-0.0600, 0.0080), (-0.0300, 0.0082), (0.0040, 0.0084)], [GUN, GUN, GUN], n=10)
    k.helix(-0.0790, 0.0000, 4.0, 0.0090, 0.0066, 0.0026, a0=0.0, mats=[WRAP, WRAP, INK, WRAP, WRAP, INK], n=6, spt=6, hull=False)
    k.helix(-0.0790, 0.0000, 4.0, 0.0090, 0.0066, 0.0026, a0=math.pi, mats=[WRAP, WRAP, INK, WRAP, WRAP, INK], n=6, spt=6, hull=False)
    k.tube(-0.0060, 0.0050, 0.0108, 0.0078, BRASS, n=12, ch=0.0007)
    k.tube(-0.0022, 0.0012, 0.0111, 0.0081, n=12, ink=False, glow=True, hull=False)
    k.tube(-0.0880, -0.0800, 0.0106, 0.0076, BRASS, n=12, ch=0.0007)
    # anchor stock (wooden bar with brass caps) + anchor ring
    k.tube(-0.0960, -0.0880, 0.0062, 0.0046, GUN, n=10, ch=0.0006)
    st = ccw([(-0.0230, -0.0985), (0.0230, -0.0985), (0.0230, -0.0905), (-0.0230, -0.0905)])
    k.slab(st, 0.0052, 0.0008, WRAP)
    for s_ in (1, -1):
        k.slab(ccw([(s_ * 0.0215, -0.0995), (s_ * 0.0285, -0.0995), (s_ * 0.0285, -0.0895), (s_ * 0.0215, -0.0895)]), 0.0058, 0.0008, BRASS)
        rivet(k, s_ * 0.0250, -0.0945, 0.0060, 0.0011, GUN)
        k.plate(ccw([(s_ * 0.0040, -0.0965), (s_ * 0.0190, -0.0965), (s_ * 0.0190, -0.0925), (s_ * 0.0040, -0.0925)]), 0.0052, 0.0003, 0.0003, NAVY)
    k.gem(0.0, -0.0945, 0.0034, 0.0056, h=0.0018, n=8, bezel=BRASS, bezel_w=0.0008)
    k.tube(-0.1040, -0.0985, 0.0034, 0.0026, GUN, n=8, ch=0.0004)
    k.ring(0.0, -0.1135, 0.0098, 0.0062, 0.0030, 0.0006, BRASS, n=18)
    # ---- ANIM 1: compass needle spins
    k.begin("Needle", anim="Spin", axis="Z", speed=120, pivot=(CC[0], CC[1], 0.0),
            note="compass needle spins about local Z (blade-face normal) 120 deg/s; or wobble +-30 deg and 'find north' when the knife is thrown")
    nd = [(CC[0], CC[1] - 0.0016), (CC[0] - 0.0100, CC[1]), (CC[0], CC[1] + 0.0016), (CC[0] + 0.0100, CC[1])]
    k.plate(ccw([nd[0], nd[1], nd[2]]), 0.0066, 0.0005, 0.0, RED, ink=True, glow=False)
    k.plate(ccw([nd[2], nd[3], nd[0]]), 0.0066, 0.0005, 0.0, STEEL, ink=True)
    k.plate(circle(CC[0], CC[1], 0.0016, 8), 0.0071, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.end()
    # ---- ANIM 2: three doubloons swing on a chain from the edge-side fluke
    FP = P[0]
    k.begin("Doubloons", anim="Sway", axis="Z", amp=14, freq=1.3, pivot=(FP[0], FP[1], 0.0),
            note="chain of 3 gold doubloons: sine +-14 deg about local Z, 1.3 Hz; optional jingle kick +25 deg on throw")
    d = Vector((1.0, 0.25)).normalized(); o = Vector(FP) + d * 0.0060
    k.bandslab([tuple(o), tuple(o + d * 0.0300)], 0.0012, 0.0010, 0.0, GUN, ink=False)
    for i, f in enumerate((0.0100, 0.0215, 0.0325)):
        cc = o + d * f + Vector((-d.y, d.x)) * (0.0016 * (1 if i % 2 else -1))
        coin(k, cc.x, cc.y, 0.0068 - 0.0005 * i, 0.0014)
    k.end()
    return finishHS(k, ifx(b, ea=0.05, eb=0.62, ec=b.lo(0.3) + 0.0014, extra={"Compass": (0, CC[1], 0.0070), "TreasureX": (0.0010, xt, zf(0.52) + 0.001),
                                                                           "AnchorRing": (0, -0.1135, 0.0)}))

# ===================== 3. MAMMOTH — Stone-Age mammoth hunt: knapped flint blade with an ochre cave painting, ivory tusks curling back,
# shaggy fur collar, sinew-bound leather grip, firestone pommel with ember cracks, swinging ochre charm =====================
MAMMOTH = [(-9, 2), (-10, 6), (-8, 10), (-4, 12), (0, 13.5), (3, 13), (6, 11.5), (8.5, 9), (9.5, 6), (10, 3), (10.6, -1), (11.4, -6), (12, -9),
           (10.6, -9.4), (9.6, -5), (8.6, -1.5), (7.6, -2.5), (7.2, -8), (4.8, -8), (4.6, -3), (-2.2, -3), (-2.6, -8), (-5, -8), (-5.6, -2), (-8, -0.5)]
def build_mammoth():
    k = KitHS("Hunter_Mammoth", "mammoth")
    b = iblade(k, face=STEEL, spine=BRASS, edge=WHITE, sedge=GUN)
    p, zf = b.path, b.zf
    # conchoidal knapping scallops along the edge (both faces): overlapping arcs
    for t in (0.07, 0.19, 0.31, 0.43, 0.55, 0.67, 0.78):
        r = 0.0060 * (1 - 0.40 * t); x0 = b.ue(t) + 0.0010; y = Yi(t)
        k.ribbon([(x0 + r * math.cos(math.radians(a_)), y + r * math.sin(math.radians(a_))) for a_ in (120, 160, 200, 240)], 0.0007, zf(t), 0.0002, INK)
    # ochre cave painting: a big mammoth with tusk + hand-print dots (upright decal)
    tm = 0.40; s_ = 0.00086; cx, cy = 2 * s_ - 0.0006, Yi(tm)
    k.plate(up(cx, cy, [(v * s_, u * s_) for (v, u) in MAMMOTH]), zf(tm) + 0.0001, 0.0003, 0.0, RED, ink=False)
    k.ribbon(uppts(cx, cy, [(8.2 * s_, 1.5 * s_), (11.5 * s_, -1.8 * s_), (14.5 * s_, 0.6 * s_)]), 0.0012, zf(tm) + 0.0004, 0.0003, WHITE, ink=True)
    k.plate(circle(*uppts(cx, cy, [(6.5 * s_, 8.5 * s_)])[0], 0.0007, 6), zf(tm) + 0.0004, 0.0003, 0.0, GUN, ink=False)
    t2 = 0.66
    for (v, u) in ((0, 0), (-3.2, 2.4), (-1.2, 4.2), (1.4, 4.4), (3.4, 2.8)):
        k.plate(circle(-0.0020 + (-u) * 0.0007, Yi(t2) + v * 0.0007, 0.0013 if (v, u) == (0, 0) else 0.0007, 6), zf(t2) + 0.0001, 0.0003, 0.0, RED, ink=False)
    k.stadstrip(p, 0.04, 0.24, lambda t: b.lo(t) + 0.0018, 0.0010, lambda t: zf(t) + 0.0002, h=0.0005, glow=True, ink=False)
    # ivory tusks curling back towards the grip, leather bindings
    for sg in (1, -1):
        T = [(sg * 0.0090, 0.0270), (sg * 0.0190, 0.0285), (sg * 0.0285, 0.0250), (sg * 0.0345, 0.0170), (sg * 0.0365, 0.0070),
             (sg * 0.0350, -0.0030), (sg * 0.0305, -0.0110), (sg * 0.0245, -0.0155)]
        curve_strip(k, T, [0.0110, 0.0104, 0.0096, 0.0086, 0.0074, 0.0060, 0.0042, 0.0016], 0.0046, 0.0008, WHITE)
        for j in (2, 4):
            k.plate(band([T[j - 1], T[j], T[j + 1]], 0.0028), 0.0046, 0.0003, 0.0, WHITE, ink=True)
        k.plate(band([T[0], T[1]], 0.0118), 0.0050, 0.0005, 0.0004, NAVY)
        for f in (0.35, 0.70):
            q = Vector(T[0]).lerp(Vector(T[1]), f); d = (Vector(T[1]) - Vector(T[0])).normalized(); nn = Vector((-d.y, d.x))
            k.ribbon([tuple(q + nn * 0.0058), tuple(q - nn * 0.0058)], 0.0010, 0.0055, 0.0003, BRASS, ink=True)
    # shaggy fur collar: swept, uneven tufts (not a gear) + painted river-stone boss with an ochre spiral
    fur = []; FC = (0.0, 0.0170)
    for i in range(18):
        a = 2 * math.pi * i / 18
        if i % 2 == 0:
            r = 0.0235 + 0.0045 * math.sin(3 * a + 1.0); a += 0.26
        else: r = 0.0130
        fur.append((FC[0] + r * math.cos(a) * 0.95, FC[1] + r * math.sin(a) * 0.80))
    k.slab(ccw(fur), 0.0054, 0.0008, WRAP)
    k.plate(circle(FC[0], FC[1], 0.0112, 14, sx=0.95), 0.0054, 0.0005, 0.0004, NAVY)
    for i in range(11):
        a = 2 * math.pi * i / 11 + 0.3; r0, r1 = 0.0098, 0.0160
        k.ribbon([(r0 * math.cos(a) * 0.95, FC[1] + r0 * math.sin(a) * 0.8), (r1 * math.cos(a + 0.16) * 0.95, FC[1] + r1 * math.sin(a + 0.16) * 0.8)], 0.0008, 0.0054, 0.0003, BLUE, ink=False)
    k.slab(circle(FC[0], FC[1], 0.0074, 10, sx=0.9), 0.0064, 0.0008, GUN)
    k.plate(circle(FC[0], FC[1], 0.0056, 10, sx=0.9), 0.0064, 0.0004, 0.0003, STEEL)
    k.plate(band([(FC[0] + 0.0040 * math.cos(a) * (1 - a / 13), FC[1] + 0.0040 * math.sin(a) * (1 - a / 11)) for a in [i * 1.25 for i in range(8)]], 0.0010), 0.0068, 0.0003, 0.0, RED, ink=False, glow=True)
    # grip: leather wraps on a dark core, sinew cross-ties, ember band
    k.tube(-0.0880, 0.0060, 0.0082, 0.0059, NAVY, n=10, ink=False)
    k.wraps2(-0.0850, 7, 0.0094, 0.0016, 0.0098, 0.0072, WRAP, ring_at=3, ring_mat=GUN, tilts=(0.30, -0.30))
    for y in (-0.0700, -0.0130):
        k.ribbon([(-0.0050, y - 0.0050), (0.0050, y + 0.0050)], 0.0012, 0.0074, 0.0004, WHITE, ink=True)
        k.ribbon([(0.0050, y - 0.0050), (-0.0050, y + 0.0050)], 0.0012, 0.0074, 0.0004, WHITE, ink=True)
    # firestone pommel: knapped stone with lighter flake facets and glowing ember cracks
    k.tube(-0.0905, -0.0855, 0.0096, 0.0070, WHITE, n=10, ch=0.0006, tilt=0.15)
    stone = [(-0.0118, -0.0890), (0.0030, -0.0872), (0.0142, -0.0920), (0.0172, -0.1040), (0.0120, -0.1170), (-0.0010, -0.1225), (-0.0140, -0.1160), (-0.0178, -0.1020)]
    k.slab(ccw(stone), 0.0074, 0.0010, GUN)
    for (cxx, cyy, rr) in ((-0.0080, -0.0970, 0.0050), (0.0070, -0.0960, 0.0046), (0.0090, -0.1100, 0.0042), (-0.0070, -0.1120, 0.0046)):
        k.plate(circle(cxx, cyy, rr, 7, sx=0.85), 0.0074, 0.0003, 0.0003, STEEL)
    for cr in ([(-0.0150, -0.1020), (-0.0060, -0.1045), (0.0010, -0.1010), (0.0080, -0.1040), (0.0160, -0.1030)],
               [(0.0010, -0.1010), (-0.0005, -0.0930), (0.0030, -0.0885)], [(-0.0060, -0.1045), (-0.0045, -0.1130), (-0.0010, -0.1200)]):
        k.plate(band(cr, 0.0016), 0.0077, 0.0004, 0.0, RED, ink=False, glow=True)
    k.gem(0.0010, -0.1010, 0.0036, 0.0078, h=0.0020, n=7, bezel=GUN, bezel_w=0.0010)
    # ---- ANIM: ochre charm on a thong swings from the stone
    CP = (0.0150, -0.1110)
    k.begin("Charm", anim="Sway", axis="Z", amp=16, freq=1.2, pivot=(CP[0], CP[1], 0.0),
            note="leather thong with 2 bone beads + ochre-painted stone disc: sine +-16 deg about local Z, 1.2 Hz; optional kick +25 deg on throw")
    d = Vector((0.85, -0.53)).normalized(); o = Vector(CP)
    k.bandslab([tuple(o), tuple(o + d * 0.0180)], 0.0011, 0.0010, 0.0, NAVY, ink=False)
    for f, r in ((0.0070, 0.0024), (0.0125, 0.0028)):
        c = o + d * f; k.slab(circle(c.x, c.y, r, 8, sx=0.8), 0.0026, 0.0005, WHITE)
    c = o + d * 0.0225
    c = o + d * 0.0250
    k.slab(circle(c.x, c.y, 0.0084, 12), 0.0018, 0.0006, BRASS)
    k.plate(band([(c.x + 0.0040 * math.cos(a) * (1 - a / 12), c.y + 0.0040 * math.sin(a) * (1 - a / 12)) for a in [i * 0.9 for i in range(11)]], 0.0011), 0.0018, 0.0003, 0.0, RED, ink=False)
    k.end()
    return finishHS(k, ifx(b, ea=0.04, eb=0.24, ec=b.lo(0.14) + 0.0018, extra={"Collar": (0, 0.0170, 0.0068), "Firestone": (0, -0.1040, 0.0077)}))

# ===================== 4. ANTLER — forest-spirit stag: branching antler guard, pine-forest etching, birch-bark grip, acorn pommel, orbiting blue fireflies =====================
def firefly(k, cx, cy, s=1.0):
    # body along +Y (head towards the tip), translucent wings spread across X
    for sg in (1, -1):
        lp, _ = leaf_poly((cx + sg * 0.0008 * s, cy + 0.0010 * s), (cx + sg * 0.0060 * s, cy + 0.0046 * s), 0.0034 * s, bend=0.1 * sg, n=5)
        k.slab(lp, 0.0008, 0.0, WHITE, ink=False, hull=True)
    k.slab(circle(cx, cy + 0.0030 * s, 0.0016 * s, 8), 0.0016, 0.0004, GUN)
    k.slab(circle(cx, cy - 0.0004 * s, 0.0018 * s, 8, sx=0.85), 0.0018, 0.0004, GUN)
    k.slab(circle(cx, cy - 0.0042 * s, 0.0026 * s, 10, sx=0.8), 0.0024, 0.0, BLUE, ink=False, glow=True, hull=True)
def build_antler():
    k = KitHS("Hunter_Antler", "antler")
    b = iblade(k, face=STEEL, spine=BRASS)
    p, zf = b.path, b.zf
    # forest-green spine panel with an etched pine-forest skyline; ghost-blue glow line along the fuller
    k.stadstrip(p, 0.02, 0.56, lambda t: b.lo(t) + 0.0042, 0.0034, zf, mat=NAVY, h=0.0004)
    for j, t in enumerate((0.07, 0.13, 0.19, 0.25, 0.31, 0.37, 0.43, 0.49)):
        hgt = 0.0058 if j % 2 == 0 else 0.0046; xb = b.lo(t) + 0.0070; y = Yi(t)
        k.plate(ccw([(xb - 0.0010, y - 0.0030), (xb - 0.0010, y + 0.0030), (xb - hgt * 0.62, y)]), zf(t) + 0.0004, 0.0003, 0.0, WRAP, ink=True)
        k.plate(ccw([(xb - hgt * 0.45, y - 0.0021), (xb - hgt * 0.45, y + 0.0021), (xb - hgt, y)]), zf(t) + 0.0007, 0.0003, 0.0, WRAP, ink=True)
    k.stadstrip(p, 0.10, 0.62, lambda t: 0.0034, 0.0011, lambda t: zf(t) + 0.0002, h=0.0006, glow=True, ink=False)
    # antlers: main beam sweeping out and forward, brow tine, two outer tines, light tips, burr ring at the base
    for sg in (1, -1):
        beam = [(sg * 0.0110, 0.0230), (sg * 0.0200, 0.0255), (sg * 0.0300, 0.0310), (sg * 0.0385, 0.0400), (sg * 0.0435, 0.0520), (sg * 0.0450, 0.0640)]
        curve_strip(k, beam, [0.0100, 0.0094, 0.0086, 0.0076, 0.0062, 0.0024], 0.0048, 0.0008, BRASS)
        tines = [([(sg * 0.0205, 0.0260), (sg * 0.0215, 0.0350), (sg * 0.0195, 0.0440)], [0.0066, 0.0050, 0.0018]),
                 ([(sg * 0.0300, 0.0310), (sg * 0.0400, 0.0290), (sg * 0.0480, 0.0300)], [0.0064, 0.0048, 0.0016]),
                 ([(sg * 0.0400, 0.0420), (sg * 0.0490, 0.0420), (sg * 0.0565, 0.0465)], [0.0062, 0.0046, 0.0016]),
                 ([(sg * 0.0440, 0.0540), (sg * 0.0520, 0.0570), (sg * 0.0560, 0.0640)], [0.0056, 0.0040, 0.0014])]
        for pts, ws in tines:
            curve_strip(k, pts, ws, 0.0042, 0.0007, BRASS)
            k.plate(band(pts[1:], [w * 0.55 for w in ws[1:]]), 0.0042, 0.0003, 0.0, WHITE, ink=False)
        k.plate(band(beam[-2:], [0.0026, 0.0010]), 0.0046, 0.0003, 0.0, WHITE, ink=False)
        k.plate(band(beam[1:4], 0.0016), 0.0046, 0.0003, 0.0, RED, ink=True)
        burr = [(sg * 0.0110 + 0.0052 * (1 + 0.25 * (i % 2)) * math.cos(2 * math.pi * i / 12), 0.0230 + 0.0052 * (1 + 0.25 * (i % 2)) * math.sin(2 * math.pi * i / 12)) for i in range(12)]
        k.slab(ccw(burr), 0.0052, 0.0007, RED)
    # wooden hub with a moss gem in a ring of tiny leaves... (no rose) -> carved knot rings
    hub = circle(0.0, 0.0200, 0.0110, 14, sx=1.05)
    k.slab(hub, 0.0060, 0.0009, RED)
    k.ring(0.0, 0.0200, 0.0090, 0.0072, 0.0063, 0.0, n=14, ink=True, mat=BRASS, hull=False)
    k.gem(0.0, 0.0200, 0.0048, 0.0064, h=0.0024, n=8, bezel=None)
    k.ring(0.0, 0.0200, 0.0070, 0.0058, 0.0066, 0.0, n=14, ink=False, glow=True, hull=False)
    # grip: birch bark with black lenticels, antler-brown bands, ghost glow band, moss wrap
    k.lathe([(0.0060, 0.0084), (0.0070, 0.0100), (0.0094, 0.0102)], [INK, BRASS], n=12)
    k.lathe([(-0.0860, 0.0088), (-0.0840, 0.0098), (-0.0500, 0.0102), (-0.0200, 0.0098), (0.0070, 0.0094)], [INK, WHITE, WHITE, WHITE], n=10)
    for (y, x, L_) in ((-0.0780, -0.0030, 0.0050), (-0.0700, 0.0040, 0.0036), (-0.0620, -0.0012, 0.0060), (-0.0280, 0.0030, 0.0050),
                       (-0.0200, -0.0040, 0.0040), (-0.0120, 0.0010, 0.0056), (-0.0040, -0.0026, 0.0036), (-0.0540, 0.0046, 0.0030)):
        k.plate(stadium(x, y - L_ / 2, x, y + L_ / 2, 0.0009, n=2), 0.0073, 0.0003, 0.0, GUN, ink=False)
    k.tube(-0.0480, -0.0460, 0.0106, 0.0077, BRASS, n=12, ch=0.0004)
    k.tube(-0.0458, -0.0362, 0.0105, 0.0076, WRAP, n=12, ch=0.0006)
    k.tube(-0.0425, -0.0395, 0.0109, 0.0080, n=12, ink=False, glow=True, hull=False)
    k.tube(-0.0360, -0.0340, 0.0106, 0.0077, BRASS, n=12, ch=0.0004)
    # acorn pommel: scaly cap + glossy nut + stem
    k.lathe([(-0.0860, 0.0060), (-0.0868, 0.0112), (-0.0905, 0.0128), (-0.0945, 0.0124), (-0.0955, 0.0110)], [BRASS, BRASS, BRASS, INK], n=12)
    for (y, rr) in ((-0.0890, 0.0118), (-0.0922, 0.0127)):
        for j in range(5):
            xx = -0.0090 + 0.0045 * j + (0.00225 if y < -0.09 else 0)
            if abs(xx) < rr - 0.0018: k.plate(circle(xx, y, 0.0016, 6), 0.0087, 0.0003, 0.0, RED, ink=True)
    k.lathe([(-0.0955, 0.0104), (-0.1000, 0.0108), (-0.1060, 0.0088), (-0.1110, 0.0046), (-0.1135, 0.0004)], [RED, RED, RED, RED], n=12)
    k.plate(ccw([(-0.0060, -0.1010), (-0.0030, -0.1045), (-0.0042, -0.0990)]), 0.0075, 0.0003, 0.0, WHITE, ink=False)
    k.tube(-0.1170, -0.1130, 0.0014, 0.0011, BRASS, n=6, ch=0.0003)
    # ---- ANIM: three blue-ghost fireflies orbit the blade near the antlers
    piv = (0.0, 0.0930, 0.0)
    k.begin("Fireflies", anim="Orbit", axis="Y", speed=75, pivot=piv,
            note="whole object spins about local Y (blade axis) 75 deg/s -> 3 fireflies circle the blade; Neon abdomens may blink 0.4-1.0 out of phase")
    for ang, dy in ((0.0, 0.0), (2 * math.pi / 3, 0.0140), (4 * math.pi / 3, -0.0120)):
        s0 = snap(k); firefly(k, 0.0320, piv[1] + dy, 1.9)
        xform_since(k, s0, rotY_about(piv, ang))
    k.end()
    return finishHS(k, ifx(b, ea=0.10, eb=0.62, ec=0.0034, extra={"Heart": (0, 0.0200, 0.0064), "Acorn": (0, -0.1040, 0.0)}))

# ===================== 5. HONEYHUNTER — wild-honey hunter: honeycomb guard with glowing honey cells, honey dripping down the blade,
# bee-striped grip, straw skep pommel, bees orbiting the hive + a swelling honey drop =====================
def bee(k, cx, cy, s=1.0):
    for sg in (1, -1):
        lp, _ = leaf_poly((cx + sg * 0.0010 * s, cy + 0.0008 * s), (cx + sg * 0.0066 * s, cy + 0.0040 * s), 0.0040 * s, bend=0.12 * sg, n=5)
        k.slab(lp, 0.0008, 0.0, BLUE, ink=False, hull=False)
    k.slab(circle(cx, cy - 0.0018 * s, 0.0030 * s, 10, sx=0.8), 0.0024, 0.0005, BRASS)
    for dy in (-0.0010, -0.0030):
        k.plate(band([(cx - 0.0024 * s, cy + dy * s), (cx + 0.0024 * s, cy + dy * s)], 0.0010 * s), 0.0024, 0.0003, 0.0, GUN, ink=False)
    k.slab(circle(cx, cy + 0.0024 * s, 0.0018 * s, 8), 0.0020, 0.0004, GUN)
    k.slab(ccw([(cx - 0.0005 * s, cy - 0.0046 * s), (cx + 0.0005 * s, cy - 0.0046 * s), (cx, cy - 0.0062 * s)]), 0.0008, 0.0, GUN, ink=False)
def build_honey():
    k = KitHS("Hunter_Honeyhunter", "honey")
    b = iblade(k, face=STEEL, spine=BRASS)
    p, zf = b.path, b.zf
    # honeycomb etching along the spine panel (two staggered rows of hex cells)
    for j in range(9):
        t = 0.17 + 0.050 * j; row = j % 2; x = b.lo(t) + 0.0034 + 0.0040 * row; y = Yi(t)
        k.plate(hexpoly(x, y, 0.0026, a0=0.0, sx=1.0), zf(t), 0.0003, 0.0004, BRASS)
        if j in (2, 5, 7): k.plate(hexpoly(x, y, 0.0014), zf(t) + 0.0003, 0.0003, 0.0, RED, ink=False, glow=True)
    # honey poured over the blade root: amber sheet with three drips of different length, glowing core
    def drip(x, L_, w):
        return [(x - w, Yi(0.0)), (x - w, Yi(L_) - 0.0030), (x - w * 0.6, Yi(L_)), (x, Yi(L_) + 0.0016), (x + w * 0.6, Yi(L_)), (x + w, Yi(L_) - 0.0030), (x + w, Yi(0.0))]
    sheet = ccw([(b.lo(0.0) + 0.0012, Yi(0.0)), (b.hi(0.0) - 0.0002, Yi(0.0)), (b.hi(0.05) - 0.0004, Yi(0.055)), (0.0020, Yi(0.085)), (-0.0030, Yi(0.06)), (b.lo(0.06) + 0.0012, Yi(0.07))])
    zh = zf(0.0)
    for (x, L_, w) in ((0.0044, 0.30, 0.0022), (-0.0004, 0.20, 0.0020), (-0.0052, 0.12, 0.0022)):
        k.plate(ccw(drip(x, L_, w)), zh, 0.0005, 0.0004, RED)
        k.plate(ccw(drip(x, L_ - 0.02, w * 0.45)), zh + 0.0005, 0.0003, 0.0, RED, ink=False, glow=True)
    k.plate(sheet, zh, 0.0005, 0.0004, RED)
    # honeycomb guard: 11 wax cells, glowing honey cells, capped cells, empty cells; nectar gem in the centre
    r = 0.0074; c0 = 0.0190; cells = []
    for (i_, j_) in ((0, 0), (0, 1), (1, 0.5), (-1, 0.5), (1, -0.5), (-1, -0.5), (2, 0), (-2, 0), (2, 1), (-2, 1), (0, -1)):
        cells.append((i_ * 1.5 * r, c0 + j_ * math.sqrt(3) * r))
    fills = [None, "honey", "cap", "honey", "empty", "cap", "honey", "empty", "cap", "honey", "empty"]
    for (x, y), f in zip(cells, fills):
        hx = hexpoly(x, y, r, a0=0.0)
        k.slab(hx, 0.0050, 0.0008, BRASS)
        if f == "honey":
            k.plate(hexpoly(x, y, r - 0.0020), 0.0050, 0.0003, 0.0004, RED)
            k.plate(hexpoly(x, y, r - 0.0034), 0.0053, 0.0003, 0.0, RED, ink=False, glow=True)
        elif f == "cap":
            k.plate(hexpoly(x, y, r - 0.0020), 0.0050, 0.0006, 0.0005, WRAP)
        elif f == "empty":
            k.plate(hexpoly(x, y, r - 0.0020), 0.0050, 0.0002, 0.0004, NAVY)
    k.gem(cells[0][0], cells[0][1], 0.0042, 0.0052, h=0.0024, n=6, bezel=WRAP, bezel_w=0.0012)
    # grip: segmented bee-stripe grip (black / yellow), glow band
    ys = [-0.0870 + i * 0.0155 for i in range(7)]
    prof = []
    for i in range(6):
        y0_, y1_ = ys[i], ys[i + 1]
        prof += [(y0_, 0.0088), (y0_ + 0.0020, 0.0100), (y1_ - 0.0030, 0.0106)]
    prof.append((ys[-1], 0.0090))
    mats = []
    for i in range(6):
        m = BRASS if i % 2 == 0 else GUN
        mats += [INK, m, m]
    k.lathe(prof, mats[:len(prof) - 1], n=10)
    k.tube(0.0040, 0.0094, 0.0098, 0.0072, BRASS, n=12, ch=0.0006)
    k.tube(-0.0418, -0.0398, 0.0112, 0.0082, n=12, ink=False, glow=True, hull=False)
    # straw skep pommel: stacked rounded coils, dark entrance with glowing honey, honey run
    k.lathe([(-0.0860, 0.0060), (-0.0880, 0.0110), (-0.0900, 0.0100)], [WRAP, INK], n=12)
    sk = [(-0.0895, 0.0138), (-0.0930, 0.0152), (-0.0965, 0.0150), (-0.1000, 0.0140), (-0.1035, 0.0122), (-0.1068, 0.0096), (-0.1096, 0.0064), (-0.1118, 0.0032)]
    prof = []
    for (y, rr) in sk:
        prof += [(y + 0.0004, rr - 0.0012), (y - 0.0014, rr), (y - 0.0032, rr - 0.0012)]
    prof.append((-0.1158, 0.0004))
    mats = []
    for i in range(len(sk)):
        mats += [WRAP, WRAP, INK]
    k.lathe(prof, mats[:len(prof) - 1], n=12)
    k.plate(circle(0.0085, -0.0950, 0.0036, 8, sx=0.8), 0.0100, 0.0004, 0.0003, GUN)
    k.plate(circle(0.0085, -0.0950, 0.0020, 6, sx=0.8), 0.0104, 0.0003, 0.0, RED, ink=False, glow=True)
    k.plate(ccw([(-0.0060, -0.0965), (-0.0020, -0.0965), (-0.0010, -0.1020), (-0.0040, -0.1040), (-0.0065, -0.1010)]), 0.0103, 0.0004, 0.0003, RED)
    # ---- ANIM 1: three bees circle the skep
    piv = (0.0, -0.1010, 0.0)
    k.begin("Bees", anim="Orbit", axis="Y", speed=110, pivot=piv,
            note="whole object spins about local Y (handle axis) 110 deg/s -> 3 bees circle the hive; optional wing buzz = scale X 1->0.7 at 12 Hz")
    for ang, dy in ((0.0, 0.0), (2 * math.pi / 3, 0.0080), (4 * math.pi / 3, -0.0070)):
        s0 = snap(k); bee(k, 0.0290, piv[1] + dy, 1.75)
        xform_since(k, s0, rotY_about(piv, ang))
    k.end()
    # ---- ANIM 2: honey drop swells under the lowest honey cell
    DP = (cells[8][0] + 0.0060, cells[8][1] - 0.0010)
    k.begin("Drop", anim="Pulse", amp=0.12, freq=0.7, pivot=(DP[0], DP[1], 0.0),
            note="honey drop: uniform scale 1.00 -> 1.12 -> 1.00 (sine 0.7 Hz) about its top; optional: on throw scale to 0 and back")
    sd = snap(k)
    dd = [(DP[0], DP[1] - 0.0022), (DP[0] + 0.0040, DP[1] - 0.0030), (DP[0] + 0.0078, DP[1] - 0.0020), (DP[0] + 0.0094, DP[1]),
          (DP[0] + 0.0078, DP[1] + 0.0020), (DP[0] + 0.0040, DP[1] + 0.0030), (DP[0], DP[1] + 0.0022)]
    k.slab(ccw(dd), 0.0030, 0.0006, RED)
    k.plate(ccw([(DP[0] + 0.0030, DP[1] - 0.0012), (DP[0] + 0.0076, DP[1] - 0.0008), (DP[0] + 0.0076, DP[1] + 0.0008), (DP[0] + 0.0030, DP[1] + 0.0012)]), 0.0030, 0.0003, 0.0, RED, ink=False, glow=True)
    xform_since(k, sd, scl_about(DP, 1.4, 1.0))
    k.end()
    return finishHS(k, ifx(b, ea=0.08, eb=0.52, ec=b.lo(0.3) + 0.0034, extra={"Comb": (0, c0, 0.0054), "Hive": (0, -0.1010, 0.0), "Drop": (DP[0] + 0.0060, DP[1], 0.0)}))
BUILDERS = {"Hunter_Outlaw": build_outlaw, "Hunter_Corsair": build_corsair, "Hunter_Mammoth": build_mammoth, "Hunter_Antler": build_antler, "Hunter_Honeyhunter": build_honey}
NAMES = {"Hunter_Outlaw": "1_outlaw", "Hunter_Corsair": "2_corsair", "Hunter_Mammoth": "3_mammoth", "Hunter_Antler": "4_antler", "Hunter_Honeyhunter": "5_honeyhunter"}
