# 5 Rare+ kunai skins on the Kunai A v3 base. Same axis/anchors as A v3: blade y 0.040..0.184 (Tip),
# Grip (0,-0.037), pommel ring centre (0,-0.124), TrailA/B (+-0.007,-0.146). exec() after ks1_lib.py
import bpy, math
from mathutils import Vector, Matrix
RC = -0.124

def base_handle(k, core, wrap, ring_mat, tilts=(0.30,), core_r=(0.0110, 0.0100), wr=(0.0128, 0.0118)):
    k.tube(-0.088, 0.014, core_r[0], core_r[1], core, n=10, ink=False)
    k.wraps2(-0.0825, 6, 0.0120, 0.0022, wr[0], wr[1], wrap, ring_at=3, ring_mat=ring_mat, tilts=tilts)

def base_collar(k, mat, band, glow=True):
    k.tube(0.0135, 0.0290, 0.0148, 0.0140, mat, n=12, ch=0.0008)
    k.tube(0.0180, 0.0240, 0.0155, 0.0147, band, n=12, ch=0.0006, hull=False)
    if glow: k.tube(0.0198, 0.0222, 0.0158, 0.0150, n=12, ink=False, glow=True, hull=False)

def pommel_neck(k, mat, band):
    k.tube(-0.1000, -0.0855, 0.0138, 0.0130, mat, n=12, ch=0.0008)
    k.tube(-0.0960, -0.0925, 0.0144, 0.0136, band, n=12, ch=0.0005, hull=False)
    k.slab([(-0.0060, -0.1050), (0.0060, -0.1050), (0.0074, -0.0995), (-0.0074, -0.0995)], 0.0044, 0.0006, mat)

# ============ 1. GRAVE (Tombstone / Coven): skull, crossbones, bandages, gravestone ring ============
def build_grave():
    k = KitS("Kunai_Grave", "grave")
    kblade(k, wA, edge=STEEL, face=GUN, inlay=BLUE)
    # crossbones behind the skull = new guard silhouette
    k.bone((0.042, 0.017), (-0.042, 0.055), w=0.0078, knob=0.0052, h=0.0046)
    k.bone((0.042, 0.055), (-0.042, 0.017), w=0.0078, knob=0.0052, h=0.0042)
    # skull bolster (upright in the side view)
    cx, cy = 0.0, 0.0395
    sk = [(0.0150 * math.cos(math.radians(a)), 0.0035 + 0.0150 * math.sin(math.radians(a))) for a in range(-35, 216, 25)]
    sk += [(-0.0088, -0.0100), (-0.0068, -0.0155), (0.0068, -0.0155), (0.0088, -0.0100)]
    k.slab(up(cx, cy, sk), 0.0070, 0.0009, BRASS)
    for s in (1, -1):
        k.plate(up(cx, cy, [(s * 0.0056 + 0.0042 * math.cos(2 * math.pi * i / 10), 0.0028 + 0.0038 * math.sin(2 * math.pi * i / 10)) for i in range(10)]),
                0.0070, 0.0006, 0.0004, GUN)
        x, y = up(cx, cy, [(s * 0.0056, 0.0028)])[0]
        k.gem(x, y, 0.0024, 0.0074, h=0.0012, n=8, bezel=None)
    k.plate(up(cx, cy, [(0, -0.0050), (0.0022, -0.0012), (-0.0022, -0.0012)]), 0.0070, 0.0005, 0.0003, GUN)
    k.plate(up(cx, cy, [(-0.0066, -0.0088), (0.0066, -0.0088), (0.0056, -0.0142), (-0.0056, -0.0142)]), 0.0070, 0.0005, 0.0003, GUN)
    for i in range(4):
        v = -0.0045 + 0.0030 * i
        k.plate(up(cx, cy, [(v - 0.0011, -0.0092), (v + 0.0011, -0.0092), (v + 0.0010, -0.0128), (v - 0.0010, -0.0128)]), 0.0075, 0.0005, 0.0003, BRASS)
    k.ribbon([up(cx, cy, [p])[0] for p in [(0.0030, 0.0180), (0.0050, 0.0140), (0.0030, 0.0110), (0.0046, 0.0082)]], 0.0007, 0.0071, 0.0004, INK)
    base_collar(k, GUN, RED)
    # handle: rotten wood core, uneven bandage wraps, slime ring, two loose bandage strips hanging out
    base_handle(k, WRAP, WHITE, RED, tilts=(0.34, 0.10, 0.30, 0.0, -0.12, 0.26), wr=(0.0130, 0.0120))
    k.bandslab([(0.008, -0.019), (0.018, -0.024), (0.028, -0.025), (0.038, -0.029), (0.047, -0.033)], [0.0100, 0.0094, 0.0088, 0.0080, 0.0066], 0.0016, 0.0005, WHITE)
    k.bandslab([(0.008, -0.052), (0.017, -0.057), (0.026, -0.058), (0.034, -0.063)], [0.0090, 0.0084, 0.0076, 0.0060], 0.0015, 0.0005, WHITE)
    pommel_neck(k, GUN, RED)
    # gravestone ring: arched slab with a hole, dark plinth, cracks, moss, iron cross on top
    k.slab([(-0.0240, -0.1048), (0.0240, -0.1048), (0.0240, -0.0992), (-0.0240, -0.0992)], 0.0062, 0.0008, GUN)
    stone = [(0.0200, -0.1030), (0.0200, RC)] + [(0.0200 * math.cos(math.radians(a)), RC + 0.0200 * math.sin(math.radians(a))) for a in range(-10, -171, -20)] + [(-0.0200, RC), (-0.0200, -0.1030)]
    k.ringshape(0, RC, lambda a: polar_r(stone, 0, RC, a), 0.0118, 0.0056, 0.0008, NAVY, inner=GUN, n=32)
    k.ring(0, RC, 0.0122, 0.0104, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    for pts in ([(0.0198, -0.1105), (0.0160, -0.1135), (0.0172, -0.1170), (0.0140, -0.1190)],
                [(-0.0110, -0.1405), (-0.0085, -0.1370), (-0.0110, -0.1340)], [(-0.0198, -0.1080), (-0.0160, -0.1110)]):
        k.ribbon(pts, 0.0007, 0.0056, 0.0004, INK)
    k.plate(circle(0.0130, -0.1075, 0.0036, 9, 1.3), 0.0056, 0.0006, 0.0004, RED)
    k.plate(circle(-0.0150, -0.1300, 0.0026, 8), 0.0056, 0.0006, 0.0004, RED)
    k.slab([(-0.0019, -0.1600), (0.0019, -0.1600), (0.0019, -0.1420), (-0.0019, -0.1420)], 0.0030, 0.0006, GUN)
    k.slab([(-0.0068, -0.1528), (0.0068, -0.1528), (0.0068, -0.1494), (-0.0068, -0.1494)], 0.0030, 0.0006, GUN)
    return finishS(k, std_fx(wA))

# ============ 2. MECHA (Mecha / Cyber): armour sleeve on the blade, robot fins, pistons, gear ring ============
def wM(t):
    if t < 0.28: return 0.0130 + (0.0310 - 0.0130) * (t / 0.28)
    return 0.0310 * (1 - (t - 0.28) / 0.72) ** 1.0
def build_mecha():
    k = KitS("Kunai_Mecha", "mecha")
    kblade(k, wM, edge=STEEL, face=RED, inlay=GUN)
    sl = ccw([(0, 0.0840), (-0.0120, 0.0720), (-0.0225, 0.0610), (-0.0345, 0.0560), (-0.0275, 0.0400), (-0.0165, 0.0280),
              (0.0165, 0.0280), (0.0275, 0.0400), (0.0345, 0.0560), (0.0225, 0.0610), (0.0120, 0.0720)])
    k.slab(sl, 0.0064, 0.0009, WHITE)
    k.plate(inset(sl, 0.0032), 0.0064, 0.0007, 0.0005, BLUE)
    k.ribbon([(-0.0090, 0.0600), (0, 0.0700), (0.0090, 0.0600)], 0.0030, 0.0071, 0.0005, RED, ink=True)
    k.ribbon([(-0.0060, 0.0530), (0, 0.0600), (0.0060, 0.0530)], 0.0016, 0.0071, 0.0005, BRASS, ink=True)
    k.gem(0, 0.0425, 0.0054, 0.0071, h=0.0022, n=6, a0=0.0, sx=1.25)
    for s in (1, -1):
        k.disc(s * 0.0225, 0.0470, 0.0013, 0.0071, 0.0007, 0.0004, BRASS, n=8)
        k.disc(s * 0.0130, 0.0335, 0.0011, 0.0071, 0.0007, 0.0004, STEEL, n=8)
        for yy in (0.0330, 0.0355, 0.0380):
            k.ribbon([(s * 0.0175, yy), (s * 0.0240, yy + 0.0008)], 0.0009, 0.0071, 0.0004, GUN)
        # robot fins (guard): dark frame + yellow tip + blue panel; red lower fin
        f1 = ccw([(s * 0.0160, 0.0300), (s * 0.0300, 0.0345), (s * 0.0490, 0.0185), (s * 0.0450, 0.0090), (s * 0.0300, 0.0160), (s * 0.0140, 0.0160)])
        k.slab(f1, 0.0046, 0.0008, GUN)
        k.plate(ccw([(s * 0.0380, 0.0225), (s * 0.0465, 0.0175), (s * 0.0440, 0.0115), (s * 0.0350, 0.0170)]), 0.0046, 0.0006, 0.0004, BRASS)
        k.plate(ccw([(s * 0.0190, 0.0275), (s * 0.0290, 0.0305), (s * 0.0335, 0.0230), (s * 0.0260, 0.0195), (s * 0.0185, 0.0195)]), 0.0046, 0.0006, 0.0004, BLUE)
        k.slab(ccw([(s * 0.0150, 0.0120), (s * 0.0270, 0.0105), (s * 0.0360, -0.0040), (s * 0.0230, 0.0010), (s * 0.0140, 0.0040)]), 0.0040, 0.0008, RED)
        # hydraulic piston rods along the grip
        k.tube(-0.0840, 0.0080, 0.0022, 0.0022, STEEL, n=8, ch=0.0005, cx=s * 0.0128)
        k.tube(-0.0400, -0.0150, 0.0030, 0.0030, BRASS, n=8, ch=0.0005, cx=s * 0.0128)
    k.lathe([(0.0130, 0.0130), (0.0138, 0.0150), (0.0282, 0.0150), (0.0290, 0.0130)], [INK, GUN, INK], n=6, rot=0.0, rzk=0.95)
    k.tube(0.0190, 0.0230, 0.0158, 0.0150, n=6, ink=False, glow=True, hull=False, rot=0.0)
    # segmented armour grip (hex), alternating white / blue, energy cell in the middle
    k.tube(-0.088, 0.014, 0.0100, 0.0092, GUN, n=10, ink=False)
    yb = -0.0840
    for i in range(6):
        if i == 3:
            k.tube(yb, yb + 0.0100, 0.0124, 0.0116, BRASS, n=6, ch=0.0007, rot=0.0)
            k.tube(yb + 0.0025, yb + 0.0075, 0.0128, 0.0120, n=6, ink=False, glow=True, hull=False, rot=0.0)
            yb += 0.0124; continue
        k.lathe([(yb, 0.0108), (yb + 0.0008, 0.0122), (yb + 0.0112, 0.0122), (yb + 0.0120, 0.0108)], [INK, WHITE if i % 2 == 0 else BLUE, INK], n=6, rot=0.0, rzk=0.95)
        yb += 0.0140
    pommel_neck(k, GUN, BLUE)
    # gear ring + hub bolts + yellow thruster fins
    k.ringshape(0, RC, lambda a: 0.0205 if ((a * 8 / (2 * math.pi)) % 1.0) < 0.5 else 0.0170, 0.0120, 0.0050, 0.0008, WHITE, inner=BLUE, n=48)
    k.ring(0, RC, 0.0158, 0.0130, 0.0056, 0.0004, BLUE, n=24, hull=False)
    k.ring(0, RC, 0.0124, 0.0106, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    for a in (45, 135, 225, 315):
        k.disc(0.0144 * math.cos(math.radians(a)), RC + 0.0144 * math.sin(math.radians(a)), 0.0011, 0.0060, 0.0006, 0.0003, BRASS, n=8)
    for s in (1, -1):
        k.slab(ccw([(s * 0.0130, -0.1405), (s * 0.0330, -0.1560), (s * 0.0300, -0.1470), (s * 0.0175, -0.1345)]), 0.0036, 0.0007, BRASS)
        k.plate(ccw([(s * 0.0200, -0.1430), (s * 0.0290, -0.1500), (s * 0.0280, -0.1470), (s * 0.0215, -0.1415)]), 0.0036, 0.0004, 0.0003, RED)
    return finishS(k, std_fx(wM))

# ============ 3. ABYSS (Abyssal): shell bolster + pearl, angler lure, pectoral fins, dorsal fin, nautilus ring, coral ============
def wB(t): return wA(t, wmax=0.0320)
def build_abyss():
    k = KitS("Kunai_Abyss", "abyss")
    path, T, R = kblade(k, wB, edge=STEEL, face=BLUE, inlay=NAVY)
    for tc in (0.07, 0.11):
        zc = T(tc) + 0.0006 * (1 - tc); yc = Y0 + LB * tc; hw = R(tc) * 0.75
        k.ribbon([(-hw, yc - 0.0024), (0, yc + 0.0013), (hw, yc - 0.0024)], 0.0011, zc - 0.0001, 0.0005, WHITE)
    for s in (1, -1):
        fin = ccw([(s * 0.0150, 0.0440), (s * 0.0300, 0.0420), (s * 0.0460, 0.0310), (s * 0.0540, 0.0120), (s * 0.0470, 0.0150), (s * 0.0450, 0.0040),
                   (s * 0.0370, 0.0110), (s * 0.0310, 0.0010), (s * 0.0260, 0.0120), (s * 0.0150, 0.0200)])
        k.slab(fin, 0.0036, 0.0008, NAVY)
        k.plate(inset(fin, 0.0026), 0.0036, 0.0005, 0.0004, BLUE)
        for tip in ((0.0500, 0.0170), (0.0430, 0.0090), (0.0330, 0.0070)):
            k.ribbon([(s * 0.0190, 0.0300), (s * (0.0190 + 0.55 * (tip[0] - 0.0190)), 0.0300 + 0.55 * (tip[1] - 0.0300)), (s * tip[0], tip[1])], 0.0011, 0.0040, 0.0004, BRASS, ink=True)
    # scallop shell bolster (hinge to the handle, fan to the tip) + glowing pearl
    sh = [(0.0080, 0.0215), (0.0080, 0.0275)] + [((0.0220 if i % 2 == 0 else 0.0196) * math.cos(math.radians(a)), 0.0270 + (0.0220 if i % 2 == 0 else 0.0196) * math.sin(math.radians(a))) for i, a in enumerate(range(20, 161, 10))] + [(-0.0080, 0.0275), (-0.0080, 0.0215)]
    sh = ccw(sh)
    k.slab(sh, 0.0068, 0.0009, BRASS)
    for a in (40, 65, 90, 115, 140):
        ar = math.radians(a); k.ribbon([(0.0060 * math.cos(ar), 0.0270 + 0.0060 * math.sin(ar)), (0.0190 * math.cos(ar), 0.0270 + 0.0190 * math.sin(ar))], 0.0008, 0.0068, 0.0004, INK)
    k.gem(0, 0.0370, 0.0046, 0.0072, h=0.0026, n=10, bezel=WHITE)
    # angler lure: stalk out of the shell, glowing orb in front of the blade
    k.bandslab([(-0.0120, 0.0400), (-0.0260, 0.0460), (-0.0380, 0.0600), (-0.0420, 0.0760), (-0.0380, 0.0880)], [0.0034, 0.0030, 0.0026, 0.0022, 0.0018], 0.0018, 0.0005, NAVY)
    k.slab(circle(-0.0372, 0.0918, 0.0052, 12), 0.0026, 0.0006, STEEL)
    k.gem(-0.0372, 0.0918, 0.0040, 0.0026, h=0.0020, n=10, bezel=None)
    k.ring(-0.0372, 0.0918, 0.0068, 0.0058, 0.0022, 0.0, n=16, ink=False, glow=True, hull=False)
    base_collar(k, NAVY, RED)
    # grip: teal leather, navy wraps, coral ring; dorsal fin on top, small ventral fin below
    base_handle(k, WRAP, NAVY, RED, tilts=(0.30,))
    df = ccw([(-0.0090, 0.0040), (-0.0230, -0.0100), (-0.0190, -0.0200), (-0.0320, -0.0300), (-0.0250, -0.0400), (-0.0360, -0.0530),
              (-0.0260, -0.0610), (-0.0200, -0.0740), (-0.0090, -0.0740)])
    k.slab(df, 0.0024, 0.0007, NAVY)
    k.plate(inset(df, 0.0024), 0.0024, 0.0004, 0.0003, BLUE)
    for (a, b) in (((-0.0110, -0.0040), (-0.0210, -0.0110)), ((-0.0110, -0.0220), (-0.0300, -0.0300)), ((-0.0110, -0.0430), (-0.0340, -0.0530)), ((-0.0110, -0.0620), (-0.0220, -0.0700))):
        k.ribbon([a, b], 0.0010, 0.0026, 0.0004, BRASS, ink=True)
    vf = ccw([(0.0090, -0.0300), (0.0200, -0.0420), (0.0230, -0.0560), (0.0160, -0.0520), (0.0090, -0.0560)])
    k.slab(vf, 0.0022, 0.0007, NAVY)
    pommel_neck(k, NAVY, RED)
    # nautilus ring: spiral outer radius (step hidden at the neck), chamber lines, glow
    th0 = math.radians(95)
    k.ringshape(0, RC, lambda a: 0.0150 + 0.0085 * (((a - th0) % (2 * math.pi)) / (2 * math.pi)), 0.0115, 0.0054, 0.0008, BRASS, inner=NAVY, n=32)
    for a in (140, 190, 240, 290, 340, 30):
        ar = math.radians(a); ro = 0.0150 + 0.0085 * (((ar - th0) % (2 * math.pi)) / (2 * math.pi))
        k.ribbon([(0.0122 * math.cos(ar), RC + 0.0122 * math.sin(ar)), ((ro - 0.0012) * math.cos(ar + 0.12), RC + (ro - 0.0012) * math.sin(ar + 0.12))], 0.0008, 0.0054, 0.0004, INK)
    k.ring(0, RC, 0.0118, 0.0100, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    # coral branches out of the pommel neck
    for s, sc in ((1, 1.0), (-1, 0.75)):
        P = lambda x, y: (s * x * sc, -0.0960 + (y + 0.0960) * sc)
        k.bandslab([P(0.0120, -0.0950), P(0.0250, -0.1000), P(0.0350, -0.0960), P(0.0420, -0.0870)], [0.0050, 0.0042, 0.0034, 0.0026], 0.0030, 0.0007, RED)
        k.bandslab([P(0.0250, -0.1000), P(0.0320, -0.1080), P(0.0400, -0.1110)], [0.0038, 0.0030, 0.0022], 0.0028, 0.0007, RED)
        k.bandslab([P(0.0330, -0.0950), P(0.0330, -0.0840)], [0.0030, 0.0020], 0.0026, 0.0006, RED)
    return finishS(k, std_fx(wB))

# ============ 4. ONI (demon mask, no magma): black lacquer blade, ivory horns as guard, oni mask, tassel ============
def wO(t): return wA(t, wmax=0.0295, tp=0.26, pw=1.12)
def build_oni():
    k = KitS("Kunai_Oni", "oni")
    kblade(k, wO, edge=STEEL, face=GUN, inlay=RED)
    for s in (1, -1):
        pts = [(s * 0.0140, 0.0360), (s * 0.0240, 0.0330), (s * 0.0345, 0.0370), (s * 0.0415, 0.0470), (s * 0.0440, 0.0600), (s * 0.0410, 0.0730), (s * 0.0345, 0.0820)]
        k.bandslab(pts, [0.0120, 0.0110, 0.0096, 0.0080, 0.0062, 0.0042, 0.0012], 0.0048, 0.0008, WHITE)
        k.plate(band(pts[1:3], [0.0118, 0.0104]), 0.0048, 0.0006, 0.0004, GUN)
        k.plate(band(pts[3:5], [0.0084, 0.0066]), 0.0048, 0.0006, 0.0004, GUN)
        k.plate(band(pts[5:7], [0.0044, 0.0014]), 0.0048, 0.0006, 0.0004, BRASS)
    cx, cy = 0.0, 0.0400
    mask = [(-0.0090, 0.0145), (0.0090, 0.0145), (0.0152, 0.0080), (0.0162, -0.0020), (0.0122, -0.0110), (0.0050, -0.0162), (-0.0050, -0.0162), (-0.0122, -0.0110), (-0.0162, -0.0020), (-0.0152, 0.0080)]
    k.slab(up(cx, cy, mask), 0.0070, 0.0009, RED)
    for s in (1, -1):
        k.plate(up(cx, cy, [(s * 0.0126, 0.0062), (s * 0.0022, 0.0028), (s * 0.0022, 0.0056), (s * 0.0114, 0.0094)]), 0.0070, 0.0006, 0.0004, GUN)
        x, y = up(cx, cy, [(s * 0.0064, 0.0002)])[0]
        k.gem(x, y, 0.0030, 0.0072, h=0.0014, n=6, bezel=GUN, bezel_w=0.0010)
        k.plate(up(cx, cy, [(s * 0.0150, 0.0010), (s * 0.0120, -0.0030), (s * 0.0150, -0.0060)]), 0.0070, 0.0005, 0.0003, GUN)
    k.plate(up(cx, cy, [(-0.0084, -0.0058), (0.0084, -0.0058), (0.0064, -0.0118), (-0.0064, -0.0118)]), 0.0070, 0.0005, 0.0003, INK)
    for s in (1, -1):
        k.plate(up(cx, cy, [(s * 0.0066, -0.0054), (s * 0.0040, -0.0054), (s * 0.0053, -0.0112)]), 0.0074, 0.0006, 0.0003, WHITE)
        k.plate(up(cx, cy, [(s * 0.0024, -0.0122), (s * 0.0006, -0.0122), (s * 0.0015, -0.0086)]), 0.0074, 0.0006, 0.0003, WHITE)
    k.plate(up(cx, cy, [(0, 0.0124), (0.0026, 0.0098), (0, 0.0072), (-0.0026, 0.0098)]), 0.0070, 0.0006, 0.0004, BRASS)
    base_collar(k, GUN, BRASS)
    base_handle(k, RED, WRAP, BRASS, tilts=(0.34, -0.34))
    pommel_neck(k, GUN, BRASS)
    k.ring(0, RC, 0.0215, 0.0128, 0.0048, 0.0009, GUN, inner=BRASS, n=18)
    k.ring(0, RC, 0.0185, 0.0158, 0.0054, 0.0004, RED, n=18, hull=False)
    k.ring(0, RC, 0.0132, 0.0114, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    for s in (1, -1):
        a0 = math.radians(90 - s * 125)
        p0 = (0.0190 * math.cos(a0), RC + 0.0190 * math.sin(a0))
        k.bandslab([p0, (p0[0] + s * 0.0080, p0[1] - 0.0040), (p0[0] + s * 0.0120, p0[1] - 0.0120), (p0[0] + s * 0.0100, p0[1] - 0.0190)], [0.0070, 0.0056, 0.0036, 0.0010], 0.0040, 0.0007, WHITE)
    # tassel: gold bead + 3 crimson cord strands
    k.slab(circle(0, -0.1490, 0.0042, 10), 0.0046, 0.0007, BRASS)
    k.bandslab([(0, -0.1525), (0, -0.1580)], [0.0050, 0.0062], 0.0036, 0.0006, BRASS)
    for dx, dy in ((-0.0070, 0.0), (0.0, -0.005), (0.0070, 0.0)):
        k.bandslab([(dx * 0.4, -0.1570), (dx * 0.9, -0.1690 + dy * 0.5), (dx * 1.4, -0.1830 + dy)], [0.0050, 0.0050, 0.0036], 0.0022, 0.0006, RED)
    return finishS(k, std_fx(wO))

# ============ 5. CELESTIAL (angel): feather wings as guard, star bolster, halo + sunburst ring ============
def wC(t): return wA(t, wmax=0.0285, tp=0.28, pw=1.0)
def feather(k, root, ang, length, width, h, mat=WHITE, vein=BRASS):
    d = Vector((math.cos(ang), math.sin(ang))); nn = Vector((-d.y, d.x)); r = Vector(root)
    pts = []
    for i in range(7):
        t = i / 6; wv = width * 0.5 * math.sin(math.pi * t ** 0.62) ** 0.55
        p = r + d * (length * t) + nn * wv; pts.append((p.x, p.y))
    for i in range(5, 0, -1):
        t = i / 6; wv = width * 0.5 * math.sin(math.pi * t ** 0.62) ** 0.55
        p = r + d * (length * t) - nn * wv; pts.append((p.x, p.y))
    k.slab(ccw(pts), h, 0.0007, mat)
    a = r + d * length * 0.18; b = r + d * length * 0.80
    k.ribbon([(a.x, a.y), (b.x, b.y)], 0.0010, h, 0.0004, vein, ink=True)
def build_celestial():
    k = KitS("Kunai_Celestial", "celestial")
    kblade(k, wC, edge=STEEL, face=WHITE, inlay=NAVY)
    for s in (1, -1):
        roots = [(0.0150 + 0.0050 * i, 0.0360 - 0.0052 * i) for i in range(5)]
        for i, (ang, ln) in reversed(list(enumerate(((28, 0.030), (4, 0.040), (-22, 0.047), (-46, 0.050), (-70, 0.044))))):
            a = math.radians(ang) if s > 0 else math.pi - math.radians(ang)
            feather(k, (s * roots[i][0], roots[i][1]), a, ln, 0.0150 - 0.0004 * i, 0.0030 + 0.0003 * i,
                    mat=WHITE if i % 2 == 0 else BLUE, vein=BRASS)
        arm = [(s * x, y) for (x, y) in [(0.0120, 0.0400)] + roots + [(roots[-1][0] + 0.0040, roots[-1][1] - 0.0050)]]
        k.bandslab(arm, [0.0110, 0.0100, 0.0094, 0.0088, 0.0080, 0.0070, 0.0040], 0.0050, 0.0008, BRASS)
        k.plate(band(arm[1:6], [0.0042, 0.0040, 0.0036, 0.0032, 0.0028]), 0.0050, 0.0005, 0.0004, NAVY)
        k.disc(s * 0.0200, 0.0308, 0.0012, 0.0055, 0.0006, 0.0003, BRASS, n=8)
    star = ccw([((0.0185 if i % 2 == 0 else 0.0080) * math.cos(math.radians(90 + 45 * i)), 0.0395 + (0.0185 if i % 2 == 0 else 0.0080) * math.sin(math.radians(90 + 45 * i))) for i in range(8)])
    k.slab(star, 0.0068, 0.0009, BRASS)
    k.plate(inset(star, 0.0020), 0.0068, 0.0006, 0.0004, NAVY)
    k.gem(0, 0.0395, 0.0050, 0.0074, h=0.0024, n=8, a0=math.pi / 8)
    k.ring(0, 0.0395, 0.0076, 0.0065, 0.0078, 0.0, n=16, ink=False, glow=True, hull=False)
    base_collar(k, WHITE, BRASS)
    base_handle(k, NAVY, WRAP, BRASS, tilts=(0.30,))
    pommel_neck(k, BRASS, NAVY)
    # halo pommel: gold ring, violet inner, glow, sunburst rays + floating glow halo
    k.ring(0, RC, 0.0200, 0.0130, 0.0048, 0.0009, BRASS, inner=NAVY, n=20)
    k.ring(0, RC, 0.0172, 0.0150, 0.0054, 0.0004, NAVY, n=20, hull=False)
    k.ring(0, RC, 0.0134, 0.0116, 0.0030, 0.0, n=20, ink=False, glow=True, hull=False)
    for a in range(0, 360, 45):
        if a in (90,): continue
        ar = math.radians(a); ca, sa = math.cos(ar), math.sin(ar)
        r1 = 0.0390 if a in (0, 180, 270) else (0.0300 if a in (225, 315) else 0.0260)
        q = [(0.0185, -0.0030), (0.0185 + 0.35 * (r1 - 0.0185), 0.0), (r1, 0.0), (0.0185, 0.0030)]
        q = [(0.0185, -0.0032), (0.0230, -0.0026), (r1, 0.0), (0.0230, 0.0026), (0.0185, 0.0032)]
        k.slab(ccw([(r * ca - w_ * sa, RC + r * sa + w_ * ca) for r, w_ in q]), 0.0036, 0.0007, BRASS if a % 90 == 0 else BLUE)
    k.ring(0, RC, 0.0285, 0.0270, 0.0016, 0.0, n=28, ink=False, glow=True, hull=False)
    return finishS(k, std_fx(wC))

BUILDERS = {"Kunai_Grave": build_grave, "Kunai_Mecha": build_mecha, "Kunai_Abyss": build_abyss, "Kunai_Oni": build_oni, "Kunai_Celestial": build_celestial}
NAMES = {"Kunai_Grave": "1_grave", "Kunai_Mecha": "2_mecha", "Kunai_Abyss": "3_abyss", "Kunai_Oni": "4_oni", "Kunai_Celestial": "5_celestial"}
