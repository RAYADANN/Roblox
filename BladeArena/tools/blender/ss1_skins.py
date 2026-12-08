# 5 skins for H Royal Stiletto v4. Units m, +Y = towards tip, X = width (+X = bottom in side view), Z = thickness (x FAT in finishT).
# Anchors as Knife_H v4: blade y 0.050..0.230, Grip (0,-0.020), Trail y -0.124. exec() after ss1_lib.py
import bpy, math
from mathutils import Vector, Matrix

def circ_cut(a, r1, b, r2):
    """intersection (x>0) of circles centred (0,a) r1 and (0,b) r2."""
    y = (a + b) / 2 + (r1 * r1 - r2 * r2) / (2 * (b - a)); x = math.sqrt(max(0.0, r1 * r1 - (y - a) ** 2)); return x, y
def scl_about(c, f, fz=None):
    c = Vector((c[0], c[1], 0.0)); fz = f if fz is None else fz
    return Matrix.Translation(c) @ Matrix.Diagonal((f, f, fz, 1.0)) @ Matrix.Translation(-c)
def strip(k, P, N, W, h, ch=0.0007, mat=BRASS, hull=True):
    """quad-only curved slab: centres P, unit across-vectors N, widths W (0 allowed at the ends) -> no concave n-gons."""
    rings = []
    for p, nv, w in zip(P, N, W):
        hw = max(w / 2, 0.00012); c = min(ch, hw * 0.45)
        sec = [(hw, h - c), (hw, -h + c), (hw - c, -h), (-hw + c, -h), (-hw, -h + c), (-hw, h - c), (-hw + c, h), (hw - c, h)]
        rings.append([(p[0] + nv[0] * u, p[1] + nv[1] * u, z) for (u, z) in sec])
    mats = [mat, INK, mat, INK, mat, INK, mat, INK]
    return k.loft(rings, lambda i: mats[i], cap0=mat, cap1=mat, hull=hull)
def arc(cy, r, a0, a1, n): return [(r * math.cos(a0 + (a1 - a0) * i / (n - 1)), cy + r * math.sin(a0 + (a1 - a0) * i / (n - 1))) for i in range(n)]

# ===================== 1. BLOODMOON — vampire count: blood-moon crescent guard, gothic shield, bats orbit the blade =====================
BAT = [(-0.30, 0.30), (-0.12, 0.30), (-0.17, 0.52), (-0.05, 0.36), (0.05, 0.36), (0.17, 0.52), (0.12, 0.30), (0.30, 0.30), (0.60, 0.46),
       (1.00, 0.42), (0.80, 0.06), (0.66, 0.13), (0.52, -0.08), (0.38, 0.02), (0.20, -0.20), (0.0, -0.42), (-0.20, -0.20), (-0.38, 0.02),
       (-0.52, -0.08), (-0.66, 0.13), (-0.80, 0.06), (-1.00, 0.42), (-0.60, 0.46)]
def bat(k, cx, cy, s, h=0.0016):
    P = lambda u, v: (cx + v * s, cy + u * s)
    k.slab(ccw([P(u, v) for (u, v) in BAT]), h, 0.0005, GUN)
    k.plate(ccw([P(0.30 * math.cos(2 * math.pi * i / 10), 0.04 + 0.30 * math.sin(2 * math.pi * i / 10)) for i in range(10)]), h, 0.0004, 0.0003, NAVY)
    for (u, v) in ((0.42, 0.08), (0.62, 0.20), (-0.42, 0.08), (-0.62, 0.20)):
        k.ribbon([P(0.22 * (1 if u > 0 else -1), 0.20), P(u, v)], 0.0005, h, 0.0003, BLUE)
    for u in (-0.07, 0.07):
        k.plate(circle(*P(u, 0.24), 0.0008, 4), h + 0.0003, 0.0003, 0.0, RED, ink=False, glow=True)

def build_blood():
    k = KitSS("Stiletto_Bloodmoon", "blood")
    w = lambda t: 0.0104 * (1 - t) ** 0.82 + 0.0008 * math.sin(math.pi * t) ** 2
    path, T, R = hblade(k, w, face=GUN, edge=STEEL, inlay=RED, glow_ts=(.17, .26, .36, .48, .6, .72, .82))
    # gothic pointed-arch plate on the ricasso with a blood rose-window
    zr = T(0.04) + 0.0004
    archp = ccw([(-0.0084, 0.0500), (0.0084, 0.0500), (0.0084, 0.0610), (0.0052, 0.0700), (0.0, 0.0775), (-0.0052, 0.0700), (-0.0084, 0.0610)])
    k.plate(archp, zr, 0.0007, 0.0005, BRASS)
    k.plate(inset(archp, 0.0017), zr + 0.0007, 0.0004, 0.0004, NAVY)
    k.plate(circle(0, 0.0618, 0.0034, 12), zr + 0.0011, 0.0005, 0.0003, BRASS)
    k.plate(circle(0, 0.0618, 0.0023, 10), zr + 0.0016, 0.0004, 0.0, RED, ink=False, glow=True)
    k.ribbon([(0, 0.0668), (0, 0.0738)], 0.0009, zr + 0.0011, 0.0004, BRASS)
    # crescent blood moon cradling the blade (horns towards the tip)
    a, r1, b, r2 = 0.0400, 0.0318, 0.0478, 0.0276
    xt, yt = circ_cut(a, r1, b, r2)
    A1 = math.atan2(yt - a, xt); B1 = math.atan2(yt - b, xt)
    P, N, W = [], [], []
    for i in range(25):
        th = A1 + (-math.pi - 2 * A1) * i / 24; d = Vector((math.cos(th), math.sin(th))); e = Vector((0.0, a - b))
        tt = -d.dot(e) + math.sqrt(max(0.0, d.dot(e) ** 2 - e.length_squared + r2 * r2)); wv = max(0.0, r1 - tt)
        if i in (0, 24): wv = 0.0
        c = Vector((0.0, a)) + d * (r1 - wv / 2); P.append((c.x, c.y)); N.append((d.x, d.y)); W.append(wv)
    strip(k, P, N, W, 0.0042, 0.0008, RED)
    k.plate(band(arc(b, r2 + 0.0020, -math.pi - B1 + 0.30, B1 - 0.30, 11), 0.0016), 0.0042, 0.0004, 0.0, RED, ink=False, glow=True)
    for (x, y, r) in ((-0.0175, 0.0170, 0.0022), (0.0200, 0.0200, 0.0019), (0.0080, 0.0120, 0.0015), (-0.0270, 0.0330, 0.0014), (0.0275, 0.0360, 0.0013)):
        k.plate(circle(x, y, r, 9), 0.0042, 0.0004, 0.0003, NAVY)
    # gothic shield hub with the moon-gold gem
    hub = ccw([(-0.0110, 0.0260), (0.0, 0.0212), (0.0110, 0.0260), (0.0128, 0.0420), (0.0090, 0.0525), (0.0, 0.0592), (-0.0090, 0.0525), (-0.0128, 0.0420)])
    k.slab(hub, 0.0068, 0.0009, GUN)
    k.plate(inset(hub, 0.0018), 0.0068, 0.0006, 0.0005, BRASS)
    k.plate(inset(hub, 0.0034), 0.0074, 0.0004, 0.0004, NAVY)
    k.gem(0, 0.0410, 0.0050, 0.0078, h=0.0024, n=8, a0=math.pi / 8, bezel=BRASS)
    for s in (1, -1):    # small gothic pinnacles on the shield shoulders
        k.slab(ccw([(s * 0.0100, 0.0470), (s * 0.0150, 0.0560), (s * 0.0072, 0.0520)]), 0.0050, 0.0006, BRASS)
    # grip: black-crimson velvet core + silver lattice (two counter helices) + glow ring
    k.lathe([(0.0130, 0.0080), (0.0140, 0.0104), (0.0215, 0.0108), (0.0225, 0.0090)], [INK, BRASS, INK], n=12)
    k.lathe([(-0.0700, 0.0080), (-0.0690, 0.0092), (-0.0300, 0.0100), (0.0050, 0.0092), (0.0140, 0.0086)], [INK, WRAP, WRAP, WRAP], n=8, rot=0.0)
    k.helix(-0.0665, 0.0115, 3.0, 0.0100, 0.0074, 0.0011, a0=0.0, mats=[BRASS] * 4, n=4, spt=10, hull=False)
    k.helix(0.0115, -0.0665, 3.0, 0.0100, 0.0074, 0.0011, a0=0.0, mats=[BRASS] * 4, n=4, spt=10, hull=False)
    k.tube(-0.0305, -0.0235, 0.0116, 0.0088, BRASS, n=12, ch=0.0006)
    k.tube(-0.0290, -0.0250, 0.0120, 0.0092, n=12, ink=False, glow=True, hull=False)
    # pommel: silver ring, hexagonal gothic lantern with blood windows, side pinnacles, long spire
    k.lathe([(-0.0700, 0.0086), (-0.0708, 0.0100), (-0.0752, 0.0098), (-0.0760, 0.0084)], [INK, BRASS, INK], n=12)
    k.lathe([(-0.0760, 0.0070), (-0.0790, 0.0125), (-0.0960, 0.0125), (-0.1010, 0.0075), (-0.1020, 0.0062)], [GUN, GUN, GUN, INK], n=6, rot=0.0)
    zf = 0.0125 * 0.72 * math.sin(math.pi / 3)
    win = up(0.0, -0.0875, [(-0.0042, -0.0042), (0.0042, -0.0042), (0.0042, 0.0010), (0.0024, 0.0036), (0.0, 0.0052), (-0.0024, 0.0036), (-0.0042, 0.0010)])
    k.plate(win, zf, 0.0004, 0.0004, BRASS)
    k.plate(inset(win, 0.0010), zf + 0.0004, 0.0004, 0.0, RED, ink=False, glow=True)
    for s in (1, -1):
        k.slab(ccw([(s * 0.0110, -0.0820), (s * 0.0225, -0.0745), (s * 0.0125, -0.0905)]), 0.0028, 0.0006, BRASS)
    k.lathe([(-0.1020, 0.0068), (-0.1080, 0.0042), (-0.1200, 0.0016), (-0.1320, 0.0002)], [BRASS, BRASS, BRASS], n=6, rot=0.0)
    # ---- ANIM: three bats orbit the blade
    piv = (0.0, 0.1000, 0.0)
    k.begin("Bats", anim="Orbit", axis="Y", speed=90, pivot=piv,
            note="whole object spins about local Y (blade axis) 90 deg/s -> 3 bats circle the blade; optional wing-flap = scale X 1->0.85 at 6 Hz")
    for ang, dy in ((0.0, 0.0), (2 * math.pi / 3, 0.0100), (4 * math.pi / 3, -0.0100)):
        s0 = snap(k); bat(k, 0.0290, 0.1000 + dy, 0.0150, h=0.0018)
        xform_since(k, s0, rotY_about(piv, ang))
    k.end()
    return finishSS(k, hfx(w, T, ea=0.17, eb=0.82, extra={"Moon": (0, 0.0200, 0.0042), "Lantern": (0, -0.0875, 0.0)}))

# ===================== 2. MASQUERADE — Venetian carnival: two-tone colombina mask guard with glowing eyes, satin bow, spinning Volto pommel =====================
MASK_R = [(0.0, 0.0085), (0.0060, 0.0108), (0.0130, 0.0112), (0.0190, 0.0128), (0.0232, 0.0185), (0.0285, 0.0278), (0.0272, 0.0160),
          (0.0262, 0.0060), (0.0232, -0.0040), (0.0172, -0.0095), (0.0100, -0.0112), (0.0045, -0.0072), (0.0, -0.0025)]
def eye_pts(ch, cv, s=1.0, side=1):
    E = [(-0.0060, 0.0), (-0.0028, 0.0030), (0.0016, 0.0034), (0.0074, 0.0036), (0.0040, -0.0016), (-0.0010, -0.0028)]
    return [(ch + side * u * s, cv + v * s) for (u, v) in E]
def build_masq():
    k = KitSS("Stiletto_Masquerade", "masq")
    w = lambda t: 0.0102 * (1 - t) ** 0.80 + 0.0006 * math.sin(math.pi * t) ** 2
    path, T, R = hblade(k, w, face=NAVY, edge=STEEL, inlay=BRASS, glow_ts=(.32, .40, .48, .56, .64, .72, .82))
    for yc, m in ((0.0830, GUN), (0.0912, WHITE), (0.0994, RED)):     # harlequin diamonds
        t = (yc - Y0H) / LH; dx = w(t) * 0.42
        k.plate(ccw([(0, yc - 0.0040), (dx, yc), (0, yc + 0.0040), (-dx, yc)]), T(t) + 0.0003, 0.0004, 0.0003, m)
    # colombina mask (upright in the side view): left half black lacquer with gold diamonds, right half porcelain with gold swirls
    MC = (0.0, 0.0400); HZ = 0.0062; sm = snap(k)
    M = MASK_R + [(-h, v) for (h, v) in reversed(MASK_R[1:-1])]
    k.slab(up(MC[0], MC[1], M), HZ, 0.0009, WHITE)
    left = [(0.0, -0.0025)] + [(-h, v) for (h, v) in reversed(MASK_R[1:-1])] + [(0.0, 0.0085)]
    k.plate(inset(up(MC[0], MC[1], left), 0.0010), HZ, 0.0004, 0.0003, GUN)
    trim = [(-h, v - 0.0012) for (h, v) in reversed(MASK_R[1:5])] + [(0.0, 0.0072)] + [(h, v - 0.0012) for (h, v) in MASK_R[1:5]]
    k.ribbon(uppts(MC[0], MC[1], trim), 0.0016, HZ + 0.0003, 0.0004, BRASS, ink=True)
    for side in (1, -1):
        E = eye_pts(side * 0.0118, 0.0012, 1.0, side)
        cxE = sum(p[0] for p in E) / len(E); cyE = sum(p[1] for p in E) / len(E)
        sc = lambda f: [(cxE + (u - cxE) * f, cyE + (v - cyE) * f) for (u, v) in E]
        k.plate(up(MC[0], MC[1], sc(1.40)), HZ, 0.0004, 0.0003, BRASS)
        k.plate(up(MC[0], MC[1], E), HZ + 0.0004, 0.0004, 0.0003, GUN)
        k.plate(up(MC[0], MC[1], sc(0.50)), HZ + 0.0008, 0.0004, 0.0, RED, ink=False, glow=True)
    for pts in ([(0.0075, -0.0058), (0.0125, -0.0078), (0.0168, -0.0055), (0.0162, -0.0030)], [(0.0200, 0.0050), (0.0225, 0.0110), (0.0210, 0.0150)]):
        k.ribbon(uppts(MC[0], MC[1], pts), 0.0009, HZ + 0.0003, 0.0004, BRASS, ink=True)
    for (h, v) in ((-0.0205, 0.0040), (-0.0170, -0.0050), (-0.0235, 0.0130)):
        k.plate(up(MC[0], MC[1], [(h, v - 0.0022), (h + 0.0016, v), (h, v + 0.0022), (h - 0.0016, v)]), HZ, 0.0004, 0.0003, BRASS)
    gx, gy = up(MC[0], MC[1], [(0.0, 0.0046)])[0]
    k.gem(gx, gy, 0.0022, HZ + 0.0004, h=0.0014, n=8, bezel=BRASS, bezel_w=0.0008)
    xform_since(k, sm, scl_about(MC, 1.30, 1.0)); k.fx['gems'][-1] = (gx * 1.3, MC[1] + (gy - MC[1]) * 1.3, k.fx['gems'][-1][2])
    # grip: purple velvet baluster with gold rings, magenta glow band
    k.lathe([(0.0130, 0.0082), (0.0140, 0.0104), (0.0205, 0.0108), (0.0215, 0.0086)], [INK, BRASS, INK], n=12)
    prof = [(-0.0700, 0.0078), (-0.0640, 0.0100), (-0.0520, 0.0104), (-0.0450, 0.0080), (-0.0380, 0.0106), (-0.0230, 0.0108),
            (-0.0160, 0.0082), (-0.0090, 0.0100), (0.0040, 0.0100), (0.0140, 0.0082)]
    k.lathe(prof, [WRAP, NAVY, WRAP, WRAP, NAVY, WRAP, WRAP, NAVY, WRAP], n=10)
    for y in (-0.0470, -0.0180):
        k.tube(y, y + 0.0060, 0.0092, 0.0068, BRASS, n=12, ch=0.0006)
    k.tube(-0.0322, -0.0290, 0.0112, 0.0082, n=12, ink=False, glow=True, hull=False)
    # pommel collar + axle stub
    k.lathe([(-0.0700, 0.0084), (-0.0708, 0.0098), (-0.0770, 0.0092), (-0.0790, 0.0034), (-0.0830, 0.0026)], [INK, BRASS, BRASS, BRASS], n=10)
    # ---- ANIM 1: satin bow under the mask sways
    KX, KY = 0.0150, 0.0400
    k.begin("Bow", anim="Sway", axis="Z", amp=8, freq=1.2, pivot=(KX, KY, 0.0),
            note="satin bow: sine +-8 deg about local Z, 1.2 Hz (gentle flutter); optional kick +15 deg on throw")
    sb = snap(k)
    B = lambda pts: [(KX + v, KY + h) for (h, v) in pts]
    for s in (1, -1):
        k.slab(ccw(B([(0.0, 0.0), (s * 0.0050, -0.0040), (s * 0.0102, -0.0036), (s * 0.0108, 0.0034), (s * 0.0058, 0.0044)])), 0.0036, 0.0006, RED)
    k.bandslab(B([(-0.0010, 0.0020), (-0.0035, 0.0080), (-0.0062, 0.0140), (-0.0045, 0.0200), (-0.0082, 0.0262)]), [0.0040, 0.0044, 0.0046, 0.0044, 0.0036], 0.0026, 0.0005, RED)
    k.bandslab(B([(0.0010, 0.0020), (0.0036, 0.0090), (0.0080, 0.0150), (0.0070, 0.0215), (0.0115, 0.0270)]), [0.0040, 0.0044, 0.0046, 0.0044, 0.0036], 0.0026, 0.0005, RED)
    k.slab(circle(KX, KY, 0.0030, 10), 0.0044, 0.0006, RED)
    k.plate(circle(KX, KY, 0.0018, 8), 0.0044, 0.0005, 0.0003, BRASS)
    xform_since(k, sb, scl_about((KX, KY), 1.35, 1.0))
    k.end()
    # ---- ANIM 2: Volto mask pommel spins on its axle
    PY = -0.0950
    k.begin("Volto", anim="Spin", axis="Y", speed=90, pivot=(0.0, PY, 0.0),
            note="Volto mask spins about local Y (handle axis) 90 deg/s; or 180 deg flip every 2 s (show-off)")
    k.ring(0, PY, 0.0118, 0.0096, 0.0040, 0.0007, BRASS, n=22, sx=1.30)
    k.slab(circle(0, PY, 0.0100, 18, sx=1.30), 0.0050, 0.0008, WHITE)
    for side in (1, -1):
        E = eye_pts(side * 0.0042, 0.0028, 0.55, side)
        k.plate(up(0, PY, E), 0.0050, 0.0004, 0.0003, GUN)
        k.plate(up(0, PY, [(u * 0.5 + side * 0.0021, v * 0.5 + 0.0014) for (u, v) in E]), 0.0054, 0.0004, 0.0, RED, ink=False, glow=True)
    k.ribbon(uppts(0, PY, [(-0.0036, -0.0058), (0.0, -0.0074), (0.0036, -0.0058)]), 0.0009, 0.0050, 0.0004, RED, ink=True)
    k.ribbon(uppts(0, PY, [(-0.0055, 0.0085), (-0.0020, 0.0070), (0.0, 0.0095), (0.0020, 0.0070), (0.0055, 0.0085)]), 0.0008, 0.0050, 0.0004, BRASS, ink=True)
    tx, ty = up(0, PY, [(0.0046, -0.0010)])[0]
    k.gem(tx, ty, 0.0013, 0.0050, h=0.0010, n=6, bezel=None)
    for h in (-0.0042, 0.0, 0.0042):     # little gold crown on the mask frame
        L_ = 0.0060 if h == 0 else 0.0042
        k.slab(up(0, PY, [(h - 0.0018, 0.0140), (h + 0.0018, 0.0140), (h, 0.0140 + L_)]), 0.0026, 0.0005, BRASS)
    k.lathe([(-0.1066, 0.0028), (-0.1095, 0.0040), (-0.1180, 0.0012), (-0.1260, 0.0002)], [BRASS, BRASS, BRASS], n=8)
    k.end()
    return finishSS(k, hfx(w, T, ea=0.32, eb=0.82, extra={"MaskEyeL": (-0.0016, 0.0553, HZ + 0.001), "MaskEyeR": (-0.0016, 0.0247, HZ + 0.001)}))

# ===================== 3. PHARAOH — crook & flail guard, scarab holding the sun, nemes-striped grip, floating capstone =====================
def build_pharaoh():
    k = KitSS("Stiletto_Pharaoh", "pharaoh")
    w = lambda t: 0.0110 * (1 - t) ** 0.85 + 0.0006 * math.sin(math.pi * t) ** 2
    path, T, R = hblade(k, w, face=NAVY, edge=STEEL, inlay=BLUE, glow_ts=(.24, .33, .43, .53, .63, .73, .82))
    # cartouche with the Eye of Horus on the ricasso
    cc = 0.0780; t0 = (cc - Y0H) / LH; zr = T(t0) + 0.0004
    ca = ccw(stadium(0, cc - 0.0042, 0, cc + 0.0042, 0.0062, n=6))
    k.plate(ca, zr, 0.0006, 0.0005, BRASS)
    k.plate(ccw(inset(ca, 0.0014)), zr + 0.0006, 0.0004, 0.0004, WHITE)
    for pts in ([(-0.0042, 0.0032), (0.0, 0.0042), (0.0046, 0.0030)], [(-0.0040, 0.0004), (-0.0010, 0.0020), (0.0020, 0.0018), (0.0044, 0.0004)],
                [(-0.0040, 0.0004), (0.0, -0.0010), (0.0044, 0.0004)], [(-0.0004, -0.0010), (-0.0008, -0.0044)],
                [(0.0012, -0.0010), (0.0030, -0.0040), (0.0044, -0.0036), (0.0042, -0.0026)]):
        k.ribbon(uppts(0, cc, pts), 0.0007, zr + 0.0010, 0.0004, GUN)
    k.plate(circle(*uppts(0, cc, [(0.0002, 0.0005)])[0], 0.0010, 8), zr + 0.0010, 0.0005, 0.0, BLUE, ink=False, glow=True)
    # crook (spine side) & flail (edge side) crossed behind the scarab
    crook = [(0.0115, 0.0080), (0.0, 0.0240), (-0.0120, 0.0400), (-0.0215, 0.0530), (-0.0245, 0.0600), (-0.0275, 0.0655), (-0.0325, 0.0672),
             (-0.0368, 0.0642), (-0.0372, 0.0585), (-0.0342, 0.0560)]
    flail = [(-0.0115, 0.0080), (0.0, 0.0230), (0.0120, 0.0390), (0.0222, 0.0528)]
    k.bandslab(crook, [0.0046] * 4 + [0.0044, 0.0042, 0.0040, 0.0038, 0.0036, 0.0030], 0.0034, 0.0006, BRASS)
    k.bandslab(flail, 0.0046, 0.0034, 0.0006, BRASS)
    for pts in (crook[:4], flail):
        a_, b_ = Vector(pts[0]), Vector(pts[-1]); d = (b_ - a_).normalized()
        for f in (0.08, 0.30, 0.70, 0.90):
            p = a_.lerp(b_, f)
            k.plate(band([tuple(p - d * 0.0013), tuple(p + d * 0.0013)], 0.0050), 0.0034, 0.0004, 0.0003, NAVY)
    for (x, y) in (crook[0], flail[0]):
        k.slab(circle(x, y, 0.0032, 10), 0.0038, 0.0006, BRASS)
    k.slab(circle(0.0235, 0.0548, 0.0036, 10), 0.0040, 0.0006, BRASS)
    k.plate(circle(0.0235, 0.0548, 0.0018, 8), 0.0040, 0.0004, 0.0003, BLUE)
    # scarab hub: lapis elytra, gold thorax/head, front legs hold the carnelian sun
    el = circle(0, 0.0290, 0.0118, 16, sx=0.92)
    k.slab(el, 0.0068, 0.0009, BRASS)
    for s in (1, -1):
        hp = ccw([(s * 0.0008, 0.0185), (s * 0.0060, 0.0196), (s * 0.0094, 0.0250), (s * 0.0097, 0.0320), (s * 0.0070, 0.0386), (s * 0.0008, 0.0396)])
        k.plate(hp, 0.0068, 0.0005, 0.0004, NAVY)
        k.ribbon([(s * 0.0048, 0.0215), (s * 0.0062, 0.0295), (s * 0.0048, 0.0365)], 0.0014, 0.0073, 0.0003, BLUE)
        for pts in ([(s * 0.0100, 0.0390), (s * 0.0160, 0.0420), (s * 0.0182, 0.0378)], [(s * 0.0100, 0.0240), (s * 0.0158, 0.0222), (s * 0.0172, 0.0168)]):
            k.bandslab(pts, [0.0022, 0.0020, 0.0014], 0.0040, 0.0005, GUN)
        k.bandslab([(s * 0.0050, 0.0480), (s * 0.0092, 0.0535), (s * 0.0076, 0.0600)], [0.0024, 0.0022, 0.0016], 0.0050, 0.0005, BRASS)
    k.slab(circle(0, 0.0440, 0.0066, 12, sx=1.20), 0.0062, 0.0008, BRASS)
    k.plate(circle(0, 0.0440, 0.0044, 12, sx=1.20), 0.0062, 0.0004, 0.0004, NAVY)
    k.slab(circle(0, 0.0505, 0.0044, 10, sx=1.25), 0.0056, 0.0007, BRASS)
    k.ring(0, 0.0585, 0.0080, 0.0062, 0.0044, 0.0006, BRASS, n=18)
    k.gem(0, 0.0585, 0.0052, 0.0060, h=0.0022, n=10, bezel=RED, bezel_w=0.0008)
    # grip: nemes stripes gold / lapis, gold collar with turquoise glow
    ys = [-0.0700 + i * (0.0780 / 12) for i in range(13)]
    k.lathe([(ys[0], 0.0070)] + [(y, 0.0104 - 0.0012 * (y + 0.070) / 0.078) for y in ys] + [(ys[-1], 0.0070)],
            [INK] + [BRASS if i % 2 == 0 else NAVY for i in range(12)] + [INK], n=10)
    k.lathe([(0.0080, 0.0088), (0.0090, 0.0108), (0.0165, 0.0112), (0.0175, 0.0094)], [INK, BRASS, INK], n=12)
    k.tube(0.0112, 0.0134, 0.0116, 0.0086, n=12, ink=False, glow=True, hull=False)
    k.lathe([(-0.0700, 0.0094), (-0.0708, 0.0110), (-0.0745, 0.0112), (-0.0752, 0.0096)], [INK, BRASS, INK], n=12)
    # stepped gold pyramid pommel (square, 3 tiers)
    q = math.pi / 4
    k.lathe([(-0.0752, 0.0070), (-0.0758, 0.0196), (-0.0805, 0.0168), (-0.0810, 0.0158), (-0.0855, 0.0128), (-0.0860, 0.0118),
             (-0.0905, 0.0090), (-0.0910, 0.0080), (-0.0950, 0.0056)], [BRASS, BRASS, INK, BRASS, INK, BRASS, INK, BRASS], n=4, rot=q)
    # ---- ANIM 1: flail strands (beads) sway
    FP = (0.0235, 0.0548)
    k.begin("Flail", anim="Sway", axis="Z", amp=12, freq=1.1, pivot=(FP[0], FP[1], 0.0),
            note="flail bead strands: sine +-12 deg about local Z, 1.1 Hz; optional whip +25 deg on throw")
    for da in (-0.44, 0.0, 0.44):
        d = Vector((math.cos(da), math.sin(da))); p0 = Vector(FP)
        k.bandslab([tuple(p0 + d * 0.0030), tuple(p0 + d * 0.0270)], 0.0010, 0.0012, 0.0, GUN, ink=False)
        for i, m in enumerate((BLUE, BRASS, RED, BLUE)):
            c = p0 + d * (0.0068 + 0.0054 * i)
            k.slab(circle(c.x, c.y, 0.0026, 8), 0.0026, 0.0, m, ink=False)
        c = p0 + d * 0.0300
        k.slab(ccw(leaf_poly(tuple(c - d * 0.0040), tuple(c + d * 0.0044), 0.0060, n=6)[0]), 0.0028, 0.0005, BRASS)
    k.end()
    # ---- ANIM 2: floating capstone (gold band + glowing apex)
    CP = -0.1010
    k.begin("Capstone", anim="Float+Spin", axis="Y", amp=0.0010, freq=0.8, speed=60, pivot=(0.0, CP, 0.0),
            note="capstone hovers: sine along local Y +-1.0 mm at 0.8 Hz + slow spin about Y 60 deg/s; Neon apex may pulse 0.8-1.0")
    k.lathe([(-0.0975, 0.0080), (-0.0985, 0.0084), (-0.1000, 0.0072)], [BRASS, BRASS], n=4, rot=q)
    k.lathe([(-0.1000, 0.0072), (-0.1095, 0.0004)], [BLUE], n=4, rot=q, hull=False, glow=True)
    k.end()
    return finishSS(k, hfx(w, T, ea=0.24, eb=0.82, extra={"Sun": (0, 0.0585, 0.0080), "Apex": (0, -0.1060, 0.0)}))

# ===================== 4. ARCANE — archmage: open-scroll guard with rune medallion, glowing runes on the blade, spellbook pommel with orbiting rune stones =====================
RUNES = [[[(-1, 0), (1, 0)], [(-0.2, 0), (0.5, 0.9)], [(0.3, 0), (1.0, 0.7)]],
         [[(-1, -0.4), (1, -0.4)], [(-0.7, -0.4), (0, 0.8), (0.7, -0.4)]],
         [[(-1, 0), (1, 0)], [(-0.5, -0.9), (0.5, 0.9)], [(-0.5, 0.9), (0.5, -0.9)]],
         [[(-1, 0.7), (0, -0.7), (1, 0.7)], [(0, -0.7), (0, 0.9)]],
         [[(-1, 0), (-0.3, 0.8), (0.4, -0.2), (1, 0.6)]]]
def build_arcane():
    k = KitSS("Stiletto_Arcane", "arcane")
    w = lambda t: 0.0100 * (1 - t) ** 0.78 + 0.0007 * math.sin(math.pi * t) ** 2
    path, T, R = hblade(k, w, face=NAVY, edge=STEEL, inlay=BLUE, glow_ts=None)
    for i, rune in enumerate(RUNES):
        t = 0.20 + 0.12 * i; yc = Yh(t); z = T(t) + 0.0005 * (1 - t) + 0.0002; sh, sv = 0.0042 * (1 - 0.3 * t), 0.0022 * (1 - 0.3 * t)
        for stroke in rune:
            pts = [(v * sv, yc + h * sh) for (h, v) in stroke]
            k.plate(band(pts, 0.0008), z, 0.0004, 0.0, NAVY, ink=False, glow=True)
    # small arcane circle on the ricasso
    zr = T(0.07) + 0.0004
    k.plate(circle(0, 0.0640, 0.0052, 14), zr, 0.0006, 0.0005, BRASS)
    k.plate(circle(0, 0.0640, 0.0038, 12), zr + 0.0006, 0.0004, 0.0004, NAVY)
    k.plate(circle(0, 0.0640, 0.0016, 8), zr + 0.0010, 0.0004, 0.0, NAVY, ink=False, glow=True)
    # open scroll guard: parchment sheet between two rolled ends with gold rods and finials
    sheet = ccw([(-0.0255, 0.0330), (-0.0120, 0.0346), (0, 0.0336), (0.0120, 0.0346), (0.0255, 0.0330), (0.0255, 0.0532), (0.0120, 0.0548),
                 (0, 0.0538), (-0.0120, 0.0548), (-0.0255, 0.0532)])
    k.slab(sheet, 0.0026, 0.0005, WHITE)
    for s in (1, -1):
        k.tube(0.0285, 0.0580, 0.0054, 0.0042, WHITE, n=8, ch=0.0006, cx=s * 0.0272)
        k.tube(0.0240, 0.0292, 0.0030, 0.0023, BRASS, n=6, ch=0.0005, cx=s * 0.0272)
        k.tube(0.0573, 0.0625, 0.0030, 0.0023, BRASS, n=6, ch=0.0005, cx=s * 0.0272)
        k.lathe([(0.0625, 0.0024), (0.0640, 0.0032), (0.0720, 0.0003)], [BRASS, BRASS], n=8, cx=s * 0.0272)
        k.lathe([(0.0240, 0.0024), (0.0225, 0.0032), (0.0175, 0.0003)], [BRASS, BRASS], n=8, cx=s * 0.0272)
        for y in (0.0372, 0.0410, 0.0455, 0.0495):     # lines of runic text
            k.ribbon([(s * 0.0128, y), (s * 0.0172, y + 0.0004), (s * 0.0200, y - 0.0002)], 0.0007, 0.0026, 0.0003, INK)
    hx = circle(0, 0.0435, 0.0098, 6, a0=math.pi / 6)
    k.slab(hx, 0.0062, 0.0008, BRASS)
    k.plate(inset(hx, 0.0018), 0.0062, 0.0005, 0.0004, NAVY)
    k.gem(0, 0.0435, 0.0045, 0.0067, h=0.0022, n=6, a0=math.pi / 6, bezel=BRASS)
    k.ring(0, 0.0435, 0.0124, 0.0110, 0.0031, 0.0, n=24, ink=False, glow=True, hull=False)
    # wax seal on ribbons hanging from the lower roll
    for pts in ([(0.0315, 0.0370), (0.0350, 0.0385), (0.0372, 0.0400)], [(0.0315, 0.0440), (0.0350, 0.0420), (0.0372, 0.0405)],
                [(0.0380, 0.0390), (0.0430, 0.0365), (0.0480, 0.0350)], [(0.0380, 0.0415), (0.0432, 0.0440), (0.0478, 0.0462)]):
        k.bandslab(pts, [0.0030, 0.0032, 0.0030], 0.0016, 0.0004, BLUE)
    k.slab(circle(0.0385, 0.0403, 0.0050, 12), 0.0026, 0.0006, RED)
    k.plate(circle(0.0385, 0.0403, 0.0034, 10), 0.0026, 0.0004, 0.0003, RED)
    k.ribbon([(0.0372, 0.0392), (0.0392, 0.0403), (0.0372, 0.0414)], 0.0007, 0.0030, 0.0003, INK)
    # grip: leather wraps on a dark core, gold collar, glow ring
    k.lathe([(0.0200, 0.0080), (0.0210, 0.0100), (0.0300, 0.0104), (0.0310, 0.0082)], [INK, BRASS, INK], n=12)
    k.tube(-0.0700, 0.0205, 0.0088, 0.0066, GUN, n=10, ink=False)
    k.wraps2(-0.0680, 8, 0.0098, 0.0016, 0.0100, 0.0074, WRAP, ring_at=4, ring_mat=BRASS, tilts=(0.26,))
    # spellbook pommel: page block, leather covers, spine with gold bands, corners, clasp, emblem gem
    k.lathe([(-0.0700, 0.0082), (-0.0708, 0.0096), (-0.0760, 0.0092), (-0.0768, 0.0078)], [INK, BRASS, INK], n=10)
    k.slab(ccw([(-0.0128, -0.0782), (0.0136, -0.0782), (0.0136, -0.1038), (-0.0128, -0.1038)]), 0.0060, 0.0005, WHITE)
    cov = ccw([(-0.0140, -0.0770), (0.0146, -0.0770), (0.0146, -0.1050), (-0.0140, -0.1050)])
    k.plate(cov, 0.0060, 0.0013, 0.0005, RED, hull=True)
    k.tube(-0.1050, -0.0770, 0.0032, 0.0074, RED, n=10, ch=0.0006, cx=-0.0140)
    for y in (-0.0830, -0.0910, -0.0990):
        k.tube(y - 0.0012, y + 0.0012, 0.0036, 0.0078, BRASS, n=10, ch=0.0004, cx=-0.0140)
    ZC = 0.0073
    for (cx, cy, sx, sy) in ((0.0146, -0.0770, -1, -1), (0.0146, -0.1050, -1, 1), (-0.0140, -0.0770, 1, -1), (-0.0140, -0.1050, 1, 1)):
        k.plate(ccw([(cx, cy), (cx + sx * 0.0070, cy), (cx, cy + sy * 0.0070)]), ZC, 0.0004, 0.0003, BRASS)
    k.plate(ccw([(0.0080, -0.0945), (0.0156, -0.0945), (0.0156, -0.0875), (0.0080, -0.0875)]), ZC, 0.0005, 0.0003, BRASS)
    k.plate(circle(0, -0.0910, 0.0064, 14), ZC, 0.0004, 0.0003, BRASS)
    k.plate(circle(0, -0.0910, 0.0050, 12), ZC + 0.0004, 0.0003, 0.0003, NAVY)
    k.gem(0, -0.0910, 0.0036, ZC + 0.0007, h=0.0018, n=8, bezel=None)
    # ---- ANIM: three rune stones orbit the spellbook
    piv = (0.0, -0.0910, 0.0)
    k.begin("RuneStones", anim="Orbit", axis="Y", speed=60, pivot=piv,
            note="whole object spins about local Y (handle axis) 60 deg/s -> 3 rune stones circle the book; Neon runes may pulse 0.7-1.0")
    for ang, dy in ((0.0, 0.0), (2 * math.pi / 3, 0.0050), (4 * math.pi / 3, -0.0050)):
        s0 = snap(k); y0 = -0.0910 + dy
        st = ccw([(0.0236, y0 + 0.0046), (0.0318, y0 + 0.0066), (0.0352, y0 - 0.0006), (0.0310, y0 - 0.0070), (0.0234, y0 - 0.0054)])
        k.slab(st, 0.0026, 0.0006, GUN)
        k.plate(band([(0.0270, y0 + 0.0034), (0.0298, y0 + 0.0003), (0.0270, y0 - 0.0034)], 0.0011), 0.0026, 0.0003, 0.0, GUN, ink=False, glow=True)
        k.plate(band([(0.0298, y0 + 0.0003), (0.0328, y0 + 0.0003)], 0.0011), 0.0026, 0.0003, 0.0, GUN, ink=False, glow=True)
        xform_since(k, s0, rotY_about(piv, ang))
    k.end()
    return finishSS(k, hfx(w, T, ea=0.20, eb=0.68, extra={"Seal": (0.0385, 0.0403, 0.0026), "Book": (0, -0.0910, 0.0)}))

# ===================== 5. THORNROSE — royal rose: breathing bloom guard, leaf quillons, thorny stems, rosebud pommel, drifting petals =====================
def petal_r(R, n, ph): return lambda a: R * (0.80 + 0.20 * abs(math.cos(n * (a + ph) / 2)) ** 0.6)
def build_rose():
    k = KitSS("Stiletto_Thornrose", "rose")
    w = lambda t: 0.0100 * (1 - t) ** 0.80 + 0.0006 * math.sin(math.pi * t) ** 2
    path, T, R = hblade(k, w, face=WHITE, edge=STEEL, inlay=BRASS, glow_ts=(.16, .26, .38, .50, .62, .74, .82))
    # leaf quillons with veins
    for s in (1, -1):
        lp, mid = leaf_poly((s * 0.0110, 0.0450), (s * 0.0430, 0.0660), 0.0140, bend=0.10 * s)
        k.slab(lp, 0.0030, 0.0006, BLUE)
        k.ribbon(mid[1:-1], 0.0008, 0.0030, 0.0003, GUN)
        for i in (2, 4, 6):
            m0 = Vector(mid[i]); m1 = Vector(mid[i + 1])
            d = (m1 - m0).normalized(); nn = Vector((-d.y, d.x))
            for sg in (1, -1):
                k.ribbon([tuple(m0), tuple(m0 + d * 0.0030 + nn * sg * 0.0035)], 0.0006, 0.0030, 0.0003, GUN)
        # thorny stem curling back towards the grip
        st = [(s * 0.0100, 0.0320), (s * 0.0190, 0.0240), (s * 0.0230, 0.0150), (s * 0.0215, 0.0080), (s * 0.0170, 0.0058)]
        k.bandslab(st, [0.0042, 0.0038, 0.0034, 0.0028, 0.0020], 0.0028, 0.0006, GUN)
        k.slab(ccw([(s * 0.0200, 0.0218), (s * 0.0282, 0.0250), (s * 0.0222, 0.0182)]), 0.0022, 0.0005, GUN)
        k.slab(ccw([(s * 0.0236, 0.0132), (s * 0.0305, 0.0118), (s * 0.0234, 0.0098)]), 0.0020, 0.0005, GUN)
        sl, _ = leaf_poly((s * 0.0175, 0.0060), (s * 0.0105, -0.0020), 0.0050, bend=0.2 * s, n=6)
        k.slab(sl, 0.0020, 0.0005, BLUE)
    # grip: green stem with a dark thorn vine, small leaves, glow ring
    k.lathe([(0.0120, 0.0082), (0.0130, 0.0100), (0.0200, 0.0104), (0.0210, 0.0084)], [INK, BRASS, INK], n=12)
    k.lathe([(-0.0700, 0.0080), (-0.0690, 0.0090), (-0.0300, 0.0096), (0.0050, 0.0090), (0.0130, 0.0084)], [INK, WRAP, WRAP, WRAP], n=8, rot=0.0)
    k.helix(-0.0640, 0.0090, 1.75, 0.0098, 0.0072, 0.0015, a0=0.0, mats=[GUN] * 5, n=5, spt=11, hull=False)
    k.tube(-0.0480, -0.0436, 0.0120, 0.0090, BRASS, n=12, ch=0.0006)
    k.tube(-0.0468, -0.0448, 0.0124, 0.0094, n=12, ink=False, glow=True, hull=False)
    for (b_, t_) in (((0.0095, -0.0300), (0.0215, -0.0205)), ((-0.0095, -0.0100), (-0.0205, -0.0010))):
        lp, mid = leaf_poly(b_, t_, 0.0062, bend=0.12, n=6)
        k.slab(lp, 0.0020, 0.0005, BLUE); k.ribbon(mid[1:-1], 0.0006, 0.0020, 0.0003, GUN)
    # rosebud pommel with sepals
    k.lathe([(-0.0700, 0.0086), (-0.0708, 0.0098), (-0.0752, 0.0096), (-0.0760, 0.0084)], [INK, BRASS, INK], n=12)
    k.lathe([(-0.0760, 0.0052), (-0.0790, 0.0100), (-0.0850, 0.0124), (-0.0920, 0.0110), (-0.0990, 0.0070), (-0.1060, 0.0024), (-0.1090, 0.0004)],
            [RED, RED, RED, NAVY, RED, RED], n=8)
    for s in (1, -1):
        sl, _ = leaf_poly((s * 0.0070, -0.0780), (s * 0.0190, -0.0930), 0.0064, bend=0.15 * s, n=6)
        k.slab(sl, 0.0024, 0.0005, BLUE)
    for pts in ([(-0.0052, -0.0830), (0.0, -0.0880), (0.0046, -0.0965)], [(0.0062, -0.0832), (0.0034, -0.0900)], [(-0.0060, -0.0905), (-0.0022, -0.0985)]):
        k.ribbon(pts, 0.0008, 0.0086, 0.0004, NAVY)
    # ---- ANIM 1: the bloom breathes
    RCY = 0.0440
    k.begin("Bloom", anim="Pulse", amp=0.06, freq=0.5, pivot=(0.0, RCY, 0.0),
            note="breathing rose: uniform scale 1.00 -> 1.06 -> 1.00 (sine 0.5 Hz) about the pivot; Neon heart may pulse with it")
    k.ringz(0, RCY, petal_r(0.0245, 5, 0.0), 0.0020, 0.0046, ch=0.0007, mat=RED, inner=NAVY, n=30)
    k.ringz(0, RCY, petal_r(0.0182, 5, math.pi / 5), 0.0018, 0.0064, ch=0.0007, mat=RED, inner=NAVY, n=30)
    k.ringz(0, RCY, petal_r(0.0122, 4, 0.30), 0.0016, 0.0082, ch=0.0006, mat=NAVY, inner=NAVY, n=24, ink=False, hull=False)
    k.ringz(0, RCY, petal_r(0.0072, 3, 0.70), 0.0012, 0.0096, ch=0.0005, mat=RED, inner=NAVY, n=18, ink=False, hull=False)
    for (r0, r1, z, n, ph) in ((0.0190, 0.0236, 0.0046, 5, 0.0), (0.0130, 0.0174, 0.0064, 5, math.pi / 5)):
        for i in range(n):
            a = 2 * math.pi * (i + 0.5) / n - ph
            k.ribbon([(r0 * math.cos(a), RCY + r0 * math.sin(a)), (r1 * math.cos(a + 0.12), RCY + r1 * math.sin(a + 0.12))], 0.0007, z, 0.0003, NAVY)
    k.gem(0, RCY, 0.0036, 0.0096, h=0.0018, n=8, bezel=None)
    k.end()
    # ---- ANIM 2: three loose petals drift around the blade
    piv = (0.0, 0.1150, 0.0)
    k.begin("Petals", anim="Orbit", axis="Y", speed=45, pivot=piv,
            note="whole object spins about local Y (blade axis) 45 deg/s -> 3 petals drift around the blade; optional bob +-1 mm")
    for ang, dy, tw in ((0.0, 0.0, 0.0), (2 * math.pi / 3, 0.0120, 0.6), (4 * math.pi / 3, -0.0110, -0.5)):
        s0 = snap(k); c = Vector((0.0240, 0.1150 + dy)); d = Vector((math.cos(0.9 + tw), math.sin(0.9 + tw)))
        pp, _ = leaf_poly(tuple(c - d * 0.0068), tuple(c + d * 0.0068), 0.0105, bend=0.18, n=7, pw=0.5)
        k.slab(pp, 0.0013, 0.0004, RED)
        k.ribbon([tuple(c - d * 0.0045), tuple(c + d * 0.0015)], 0.0008, 0.0013, 0.0002, NAVY)
        xform_since(k, s0, rotY_about(piv, ang))
    k.end()
    return finishSS(k, hfx(w, T, ea=0.16, eb=0.82, extra={"Bloom": (0, RCY, 0.0096), "Bud": (0, -0.1090, 0.0)}))

BUILDERS = {"Stiletto_Bloodmoon": build_blood, "Stiletto_Masquerade": build_masq, "Stiletto_Pharaoh": build_pharaoh,
            "Stiletto_Arcane": build_arcane, "Stiletto_Thornrose": build_rose}
NAMES = {"Stiletto_Bloodmoon": "1_bloodmoon", "Stiletto_Masquerade": "2_masquerade", "Stiletto_Pharaoh": "3_pharaoh",
         "Stiletto_Arcane": "4_arcane", "Stiletto_Thornrose": "5_thornrose"}
