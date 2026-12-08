# 5 skins for J Fang v5. Units m, +Y = towards tip, X = width (+X = edge = bottom in side view, -X = spine = top), Z = thickness (x FAT in finishT).
# Anchors as Knife_J v5: blade y 0.032..0.208, Grip (0,-0.038), Tip (0.0095,0.208), Trail y -0.112. exec() after fs1_lib.py
import bpy, math
from mathutils import Vector, Matrix

def rivet(k, x, y, z, r=0.0011, mat=STEEL): k.disc(x, y, r, z, 0.0006, 0.0003, mat, n=8)
def chev(k, cx, y, hw, z, w=0.0011, up=0.0034, mat=BRASS, d=1):
    k.ribbon([(cx - hw, y - d * up * 0.66), (cx, y + d * up * 0.34), (cx + hw, y - d * up * 0.66)], w, z - 0.0001, 0.0005, mat)
def dense(t0, t1, n): return [t0 + (t1 - t0) * i / (n - 1) for i in range(n)]
def ctr(b): return lambda t: 0.5 * (b.lo(t) + b.hi(t))

# ===================== 1. MAGMA — volcanic fang: obsidian blade with a hot molten edge and a glowing lava-crack network,
# guard = erupting volcano (blade rises from the crater, lava runs down the slopes), basalt-column grip over a lava core,
# obsidian claw pommel with a swelling molten drip, three lava bombs orbiting the blade =====================
def lava_rock(k, cx, cy, s, seed, mat=BRASS):
    pts = []
    for i in range(7):
        a = 2 * math.pi * i / 7 + 0.4 * seed; r = s * (0.82 + 0.22 * math.sin(i * 2.3 + seed * 1.7))
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    k.slab(ccw(pts), s * 0.62, 0.0005, mat)
    k.plate(band([(cx - s * 0.55, cy - s * 0.25), (cx - s * 0.05, cy + s * 0.12), (cx + s * 0.5, cy - s * 0.05)], [s * 0.16, s * 0.24, s * 0.12]),
            s * 0.62, 0.0003, 0.0, NAVY, ink=False, glow=True)
def build_magma():
    k = KitFS("Fang_Magma", "magma")
    b = jblade(k, face=GUN, spine=RED, edge=STEEL, sedge=NAVY)
    p, zf, c = b.path, b.zf, ctr(b)
    # lava-crack network: dark crust + glowing core, main crack wanders along the blade, short branches
    off = lambda t: 0.0024 * math.sin(2 * math.pi * 2.6 * t + 0.6) * (1 - 0.55 * t)
    ts = dense(0.03, 0.80, 20)
    wc = lambda t: 0.0020 * (1 - 0.6 * t)
    k.strip(p, ts, lambda t: c(t) + off(t) - wc(t), lambda t: c(t) + off(t) + wc(t), zf, mat=NAVY, h=0.0003)
    wg = lambda t: 0.00085 * (1 - 0.55 * t)
    k.strip(p, ts[1:-1], lambda t: c(t) + off(t) - wg(t), lambda t: c(t) + off(t) + wg(t), lambda t: zf(t) + 0.0003, mat=NAVY, h=0.0004, ink=False, glow=True)
    for (t0, dx, dt) in ((0.14, -0.0060, 0.06), (0.31, 0.0055, 0.05), (0.47, -0.0048, 0.05), (0.62, 0.0040, 0.05)):
        x0 = c(t0) + off(t0); pts = [(x0, t0), (x0 + dx * 0.6, t0 + dt * 0.5), (x0 + dx, t0 + dt)]
        seg_ribbon(k, b, pts, 0.0016, NAVY, lift=0.0002)
        seg_ribbon(k, b, pts[:2], 0.0007, NAVY, lift=0.0005, glow=True)
    # obsidian sheen: two pale conchoidal arcs near the spine
    for t in (0.20, 0.44):
        seg_ribbon(k, b, [(b.lo(t) + 0.0012, t - 0.03), (b.lo(t) + 0.0026, t), (b.lo(t) + 0.0014, t + 0.03)], 0.0007, WHITE, lift=0.0002)
    # volcano guard: the blade rises out of the crater
    def vx(u, side):   # concave volcano flank: u 0 (base) .. 1 (crater rim)
        base, rim = (0.0360, 0.0165) if side > 0 else (-0.0405, -0.0205)
        return rim + (base - rim) * (1 - u) ** 2.2
    right = [(vx(u, 1) + 0.0012 * math.sin(9 * u), 0.0420 * u) for u in (0.0, 0.18, 0.36, 0.55, 0.75, 0.9, 1.0)]
    left = [(vx(u, -1) - 0.0012 * math.sin(8 * u + 1), 0.0420 * u) for u in (1.0, 0.9, 0.75, 0.55, 0.36, 0.18, 0.0)]
    crater = [(0.0110, 0.0395), (0.0040, 0.0375), (-0.0060, 0.0372), (-0.0150, 0.0392)]
    bottom = [(-0.0250, -0.0010), (-0.0020, -0.0025), (0.0200, -0.0010)]
    V = ccw(right + crater + left + bottom)
    k.slab(V, 0.0070, 0.0010, BRASS)
    k.plate(inset(V, 0.0024), 0.0070, 0.0004, 0.0004, WRAP)
    for pts, ws in (([(0.0050, 0.0370), (0.0085, 0.0290), (0.0070, 0.0210), (0.0140, 0.0120), (0.0190, 0.0045)], [0.0040, 0.0036, 0.0032, 0.0026, 0.0012]),
                    ([(-0.0060, 0.0370), (-0.0110, 0.0280), (-0.0175, 0.0185), (-0.0215, 0.0090)], [0.0040, 0.0034, 0.0028, 0.0012]),
                    ([(-0.0010, 0.0360), (0.0000, 0.0300)], [0.0030, 0.0012])):
        ws = [w * 1.3 for w in ws]
        k.plate(band(pts, ws), 0.0074, 0.0004, 0.0003, NAVY)
        k.plate(band(pts, [w * 0.5 for w in ws]), 0.0078, 0.0003, 0.0, NAVY, ink=False, glow=True)
    k.plate(ccw([(-0.0135, 0.0378), (0.0110, 0.0368), (0.0118, 0.0398), (-0.0150, 0.0410)]), 0.0070, 0.0004, 0.0, NAVY, ink=False, glow=True)
    for (x, y, r) in ((0.0220, 0.0080, 0.0022), (-0.0255, 0.0120, 0.0020), (0.0100, 0.0050, 0.0016), (-0.0110, 0.0060, 0.0018)):
        k.plate(circle(x, y, r, 6, a0=0.3), 0.0074, 0.0004, 0.0003, BRASS)
    k.gem(-0.0030, 0.0175, 0.0046, 0.0074, h=0.0024, n=7, bezel=GUN, bezel_w=0.0012)
    # eruption: molten blobs flung out of both sides of the crater
    for (x, y, r) in ((-0.0235, 0.0475, 0.0042), (-0.0300, 0.0545, 0.0031), (-0.0345, 0.0598, 0.0020),
                      (0.0200, 0.0475, 0.0040), (0.0262, 0.0540, 0.0029), (0.0302, 0.0590, 0.0018)):
        k.slab(circle(x, y, r, 8), 0.0030, 0.0005, RED)
        k.plate(circle(x - 0.0003, y + 0.0002, r * 0.55, 6), 0.0030, 0.0003, 0.0, NAVY, ink=False, glow=True)
    # basalt-column grip over a glowing lava core
    k.lathe([(-0.0010, 0.0080), (0.0000, 0.0098), (0.0045, 0.0104), (0.0060, 0.0088)], [INK, GUN, INK], n=10)
    k.tube(-0.0905, 0.0005, 0.0084, 0.0062, n=10, ink=False, glow=True, hull=False)
    for i in range(5):
        y = -0.0895 + i * 0.0180; rx = 0.0106 if i % 2 == 0 else 0.0099
        k.tube(y, y + 0.0158, rx, rx * 0.74, BRASS if i % 2 == 0 else WRAP, n=6, ch=0.0011, rot=(0.0 if i % 2 == 0 else math.pi / 6))
    # obsidian claw pommel with glowing veins
    k.lathe([(-0.0930, 0.0078), (-0.0920, 0.0096), (-0.0880, 0.0100), (-0.0870, 0.0088)], [INK, GUN, INK], n=10)
    cl = [(0.0030, -0.0905), (0.0004, -0.0990), (-0.0042, -0.1068), (-0.0108, -0.1138), (-0.0190, -0.1182), (-0.0275, -0.1196)]
    k.bandslab(cl, [0.0175, 0.0168, 0.0146, 0.0112, 0.0070, 0.0012], 0.0060, 0.0009, GUN)
    k.plate(band(cl[1:5], [0.0090, 0.0074, 0.0052, 0.0028]), 0.0060, 0.0004, 0.0004, NAVY)
    k.plate(band(cl[1:5], [0.0030, 0.0026, 0.0018, 0.0008]), 0.0064, 0.0004, 0.0, NAVY, ink=False, glow=True)
    lava_rock(k, 0.0040, -0.0955, 0.0042, 2, mat=BRASS)
    # ---- ANIM 1: molten drip swelling under the pommel
    DP = (0.0098, -0.1010)
    k.begin("Drip", anim="Pulse", amp=0.14, freq=0.8, pivot=(DP[0], DP[1], 0.0),
            note="molten drip: uniform scale 1.00 -> 1.14 -> 1.00 (sine 0.8 Hz) about its root; optional: on throw scale to 0 and back")
    dd = [(DP[0], DP[1] - 0.0026), (DP[0] + 0.0045, DP[1] - 0.0030), (DP[0] + 0.0085, DP[1] - 0.0022), (DP[0] + 0.0104, DP[1]),
          (DP[0] + 0.0085, DP[1] + 0.0022), (DP[0] + 0.0045, DP[1] + 0.0030), (DP[0], DP[1] + 0.0026)]
    k.slab(ccw(dd), 0.0034, 0.0006, RED)
    k.plate(ccw([(DP[0] + 0.0030, DP[1] - 0.0013), (DP[0] + 0.0082, DP[1] - 0.0010), (DP[0] + 0.0082, DP[1] + 0.0010), (DP[0] + 0.0030, DP[1] + 0.0013)]),
            0.0034, 0.0003, 0.0, NAVY, ink=False, glow=True)
    k.end()
    # ---- ANIM 2: three lava bombs orbit the blade
    piv = (0.0, Yj(0.55), 0.0)
    k.begin("Bombs", anim="Orbit", axis="Y", speed=90, pivot=piv,
            note="whole object spins about local Y (blade axis) 90 deg/s -> 3 glowing lava bombs circle the blade; Neon cracks may flicker 0.6-1.0")
    for ang, dy, s_, sd in ((0.0, 0.0, 0.0064, 1), (2 * math.pi / 3, 0.0190, 0.0052, 3), (4 * math.pi / 3, -0.0170, 0.0058, 5)):
        s0 = snap(k); lava_rock(k, 0.0300, piv[1] + dy, s_, sd, mat=GUN)
        xform_since(k, s0, rotY_about(piv, ang))
    k.end()
    return finishFS(k, jfx(b, ea=0.10, eb=0.70, ec=lambda t: c(t) + off(t), extra={"Crater": (-0.0010, 0.0385, 0.0070), "Core": (-0.0030, 0.0175, 0.0074),
                                                                                "Drip": (DP[0] + 0.0060, DP[1], 0.0), "Bombs": (0, piv[1], 0.0)}))

# ===================== 2. SWEET TOOTH — candy fang: sugar-glass blade with pink frosting dripping from the spine + sprinkles,
# wrapped peppermint bonbon guard, candy-cane grip, spinning swirl lollipop pommel =====================
def build_sweet():
    k = KitFS("Fang_SweetTooth", "sweet")
    b = jblade(k, face=STEEL, spine=BRASS, edge=STEEL, sedge=RED)
    p, zf, c = b.path, b.zf, ctr(b)
    def drip(t):
        s = 0.0
        for (tc, L_, w) in ((0.075, 0.0052, 0.020), (0.165, 0.0098, 0.019), (0.270, 0.0046, 0.020), (0.365, 0.0082, 0.018), (0.455, 0.0040, 0.017)):
            s += L_ * math.exp(-((t - tc) / w) ** 2)
        return s
    ts = dense(0.0, 0.54, 30)
    base = lambda t: 0.0030 * (1 - ease((t - 0.42) / 0.12)) + 0.0004
    top = [(b.us(t) + 0.0003, Yj(t)) for t in ts]
    bot = [(b.lo(t) + base(t) + drip(t), Yj(t)) for t in reversed(ts)]
    k.plate(ccw(top + bot), zf(0.0), 0.0006, 0.0003, BRASS)
    # sprinkles on the frosting
    cols = [RED, BLUE, WRAP, WHITE]
    for i, (t, dx, a) in enumerate(((0.04, 0.0016, 0.6), (0.10, 0.0024, -0.5), (0.15, 0.0014, 1.2), (0.21, 0.0026, 0.2), (0.26, 0.0015, -1.0),
                                   (0.32, 0.0022, 0.9), (0.38, 0.0014, -0.3), (0.43, 0.0020, 1.4))):
        x = b.us(t) + 0.0012 + dx; y = Yj(t); d = Vector((math.sin(a), math.cos(a))) * 0.0016
        k.plate(stadium(x - d.x, y - d.y, x + d.x, y + d.y, 0.0005, 3), zf(0.0) + 0.0006, 0.0003, 0.0, cols[i % 4], ink=True)
    # bubblegum glaze line on the lower face + candy-stripe ring near the tip
    k.stadstrip(p, 0.14, 0.70, lambda t: b.hi(t) - 0.0024, 0.0018, zf, mat=WHITE, h=0.0003, n=7)
    k.stadstrip(p, 0.16, 0.68, lambda t: b.hi(t) - 0.0024, 0.0008, lambda t: zf(t) + 0.0003, h=0.0005, glow=True, ink=False, n=7)
    for t in (0.74, 0.79):
        k.strip(p, [t, t + 0.025], lambda t_: b.lo(t_) + 0.0003, lambda t_: b.hi(t_) - 0.0003, zf, mat=RED, h=0.0003)
    # wrapped peppermint bonbon guard
    CB = (-0.0025, 0.0225); R = 0.0128
    for s in (1, -1):
        x0 = CB[0] + s * 0.0115
        k.slab(ccw([(x0, CB[1] - 0.0034), (x0 + s * 0.0050, CB[1] - 0.0022), (x0 + s * 0.0050, CB[1] + 0.0022), (x0, CB[1] + 0.0034)]), 0.0046, 0.0007, BRASS)
        xa = x0 + s * 0.0045
        fl = [(xa, CB[1] - 0.0020), (xa + s * 0.0100, CB[1] - 0.0080), (xa + s * 0.0200, CB[1] - 0.0135), (xa + s * 0.0215, CB[1] - 0.0090),
              (xa + s * 0.0185, CB[1] - 0.0045), (xa + s * 0.0222, CB[1]), (xa + s * 0.0185, CB[1] + 0.0045), (xa + s * 0.0215, CB[1] + 0.0090),
              (xa + s * 0.0200, CB[1] + 0.0135), (xa + s * 0.0100, CB[1] + 0.0080), (xa, CB[1] + 0.0020)]
        k.slab(ccw(fl), 0.0040, 0.0007, BRASS)
        for dy in (-0.0075, 0.0, 0.0075):
            k.ribbon([(xa + s * 0.0030, CB[1] + dy * 0.25), (xa + s * 0.0175, CB[1] + dy)], 0.0007, 0.0040, 0.0003, WHITE)
    k.slab(circle(CB[0], CB[1], R, 20), 0.0064, 0.0009, WHITE)
    for i in range(0, 8, 2):
        a0 = 2 * math.pi * i / 8; a1 = a0 + 2 * math.pi / 8; tw = 0.9
        e1 = [(CB[0] + r * math.cos(a0 + tw * r / R), CB[1] + r * math.sin(a0 + tw * r / R)) for r in (0.0028, 0.0060, 0.0090, R - 0.0016)]
        e2 = [(CB[0] + r * math.cos(a1 + tw * r / R), CB[1] + r * math.sin(a1 + tw * r / R)) for r in (R - 0.0016, 0.0090, 0.0060, 0.0028)]
        k.plate(ccw(e1 + e2), 0.0064, 0.0004, 0.0003, RED)
    k.gem(CB[0], CB[1], 0.0030, 0.0068, h=0.0020, n=8, bezel=WHITE, bezel_w=0.0008)
    # candy-cane grip with mint stripe, frosting collars, glow ring
    k.tube(-0.0880, 0.0040, 0.0094, 0.0068, WHITE, n=12, ch=0.0008)
    k.helix(-0.0860, 0.0020, 3.5, 0.0093, 0.0067, 0.0019, a0=0.0, mats=[RED] * 4, n=4, spt=9)
    k.helix(-0.0860, 0.0020, 3.5, 0.0093, 0.0067, 0.0011, a0=math.pi, mats=[BLUE] * 4, n=4, spt=9)
    for (y0_, y1_) in ((-0.0905, -0.0840), (-0.0005, 0.0060)):
        k.tube(y0_, y1_, 0.0108, 0.0080, BRASS, n=12, ch=0.0008, bulge=0.0005)
    k.tube(-0.0440, -0.0418, 0.0106, 0.0078, n=12, ink=False, glow=True, hull=False)
    # lollipop stick
    k.tube(-0.1060, -0.0900, 0.0027, 0.0020, WHITE, n=8, ch=0.0004)
    # ---- ANIM: swirl lollipop spins in the blade plane
    LC = (0.0, -0.1165); RL = 0.0140
    k.begin("Lollipop", anim="Spin", axis="Z", speed=120, pivot=(LC[0], LC[1], 0.0),
            note="swirl lollipop spins about local Z (blade-face normal) 120 deg/s; show-off: 360 deg whip in 0.3 s on equip")
    k.slab(circle(LC[0], LC[1], RL, 24), 0.0036, 0.0009, WHITE)
    for a0, m, w in ((0.0, RED, 0.0030), (math.pi, BRASS, 0.0024)):
        pts = []
        for i in range(17):
            th = 2 * math.pi * 1.9 * i / 16; r = 0.0016 + (RL - 0.0034) * i / 16
            pts.append((LC[0] + r * math.cos(th + a0), LC[1] + r * math.sin(th + a0)))
        k.ribbon(pts, w, 0.0036, 0.0004, m, ink=True)
    k.ring(LC[0], LC[1], RL + 0.0004, RL - 0.0010, 0.0024, n=24, ink=False, glow=True, hull=False)
    k.end()
    return finishFS(k, jfx(b, ea=0.16, eb=0.68, ec=lambda t: b.hi(t) - 0.0024, extra={"Bonbon": (CB[0], CB[1], 0.0068), "Lollipop": (LC[0], LC[1], 0.0)}))

# ===================== 3. CATALYST — lab serum fang: the whole knife is a control syringe. Blade with a graduated serum vial
# and an injection channel to the tip, finger-ring flange guard with a hazard-gem hex hub, glowing graduated barrel grip,
# pumping plunger with a thumb ring, bubbles drifting in the serum =====================
def build_catalyst():
    k = KitFS("Fang_Catalyst", "catalyst")
    b = jblade(k, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN)
    p, zf, c = b.path, b.zf, ctr(b)
    cv = lambda t: c(t) - 0.0004
    # serum vial window: glass rim, dark empty part, glowing liquid up to t=0.48, graduation ticks
    k.stadstrip(p, 0.09, 0.62, cv, 0.0040, zf, mat=WHITE, h=0.0004, n=7)
    k.stadstrip(p, 0.10, 0.61, cv, 0.0027, lambda t: zf(t) + 0.0004, mat=NAVY, h=0.0003, n=7)
    k.stadstrip(p, 0.11, 0.48, cv, 0.0020, lambda t: zf(t) + 0.0007, mat=NAVY, h=0.0004, ink=False, glow=True, n=6, cap=0.08)
    for i, t in enumerate(dense(0.15, 0.57, 8)):
        L_ = 0.0026 if i % 2 == 0 else 0.0014
        x0 = cv(t) - 0.0040
        seg_ribbon(k, b, [(x0 - 0.0002, t), (x0 + L_, t)], 0.0006, GUN, lift=0.0006)
    # injection channel: dark groove + glow thread to the tip
    k.stadstrip(p, 0.64, 0.93, cv, lambda t: 0.0011 * (1 - 0.5 * (t - 0.64) / 0.29), zf, mat=NAVY, h=0.0003, n=5)
    k.stadstrip(p, 0.65, 0.92, cv, lambda t: 0.0005 * (1 - 0.4 * (t - 0.65) / 0.27), lambda t: zf(t) + 0.0003, h=0.0004, glow=True, ink=False, n=5)
    # hazard band at the blade root
    k.strip(p, [0.0, 0.03, 0.055], lambda t: b.lo(t) + 0.0004, lambda t: b.hi(t) - 0.0004, zf, mat=WRAP, h=0.0005)
    for j in range(4):
        x = b.lo(0.0) + 0.0015 + 0.0052 * j
        k.plate(band([(x, Yj(0.004)), (x + 0.0040, Yj(0.050))], 0.0017), zf(0.0) + 0.0005, 0.0003, 0.0, GUN, ink=False)
    # finger flange with two finger rings + hex hub with the hazard gem
    FY = 0.0200
    k.slab(stadium(-0.0250, FY, 0.0215, FY, 0.0052, 5), 0.0058, 0.0009, BRASS)
    k.plate(stadium(-0.0230, FY, 0.0195, FY, 0.0026, 4), 0.0058, 0.0004, 0.0004, GUN)
    for cx in (-0.0345, 0.0310):
        k.ring(cx, FY, 0.0118, 0.0074, 0.0044, n=20, mat=BRASS)
        k.ring(cx, FY, 0.0086, 0.0074, 0.0048, n=20, ink=False, glow=True, hull=False)
    k.slab(hexpoly(-0.0025, FY, 0.0094, a0=math.pi / 6), 0.0068, 0.0009, BRASS)
    k.plate(hexpoly(-0.0025, FY, 0.0070, a0=math.pi / 6), 0.0068, 0.0004, 0.0004, GUN)
    k.gem(-0.0025, FY, 0.0042, 0.0072, h=0.0024, n=6, bezel=WRAP, bezel_w=0.0010)
    # barrel: glass tube, glowing serum in the front part, black graduation rings, chrome end caps
    k.tube(0.0000, 0.0085, 0.0076, 0.0056, BRASS, n=12, ch=0.0006)
    k.tube(-0.0840, 0.0020, 0.0096, 0.0070, WHITE, n=12, ch=0.0008)
    k.tube(-0.0560, 0.0005, 0.0099, 0.0073, n=12, ink=False, glow=True, hull=False)
    for i in range(7):
        y = -0.0500 + i * 0.0072; r_ = 0.0102 if i % 2 == 0 else 0.0100
        k.tube(y, y + 0.0008, r_, r_ * 0.735, GUN, n=12, ink=False, hull=False)
    k.tube(-0.0890, -0.0835, 0.0110, 0.0082, BRASS, n=12, ch=0.0008)
    k.tube(0.0010, 0.0045, 0.0108, 0.0080, BRASS, n=12, ch=0.0007)
    # ---- ANIM 1: plunger pumps (rod + rubber seal + thumb ring)
    k.begin("Plunger", anim="Float", axis="Y", amp=0.0030, freq=0.8, pivot=(0.0, -0.1000, 0.0),
            note="plunger slides along local Y: sine +-3 mm, 0.8 Hz (pumping the serum); on throw: push +4 mm in 0.1 s")
    k.tube(-0.1040, -0.0560, 0.0032, 0.0024, STEEL, n=8, ch=0.0005)
    k.tube(-0.0600, -0.0550, 0.0097, 0.0071, GUN, n=12, ch=0.0008)
    k.ring(0.0, -0.1150, 0.0115, 0.0070, 0.0042, n=20, mat=BRASS)
    k.ring(0.0, -0.1150, 0.0083, 0.0070, 0.0046, n=20, ink=False, glow=True, hull=False)
    k.end()
    # ---- ANIM 2: bubbles drift up and down inside the serum
    k.begin("Bubbles", anim="Float", axis="Y", amp=0.0035, freq=0.55, pivot=(0.0, -0.0300, 0.0),
            note="4 bubbles in the serum: sine +-3.5 mm along local Y, 0.55 Hz; optional: each bubble scale 1->1.2 out of phase")
    for (x, y, r_) in ((0.0030, -0.0470, 0.0017), (-0.0035, -0.0350, 0.0013), (0.0028, -0.0215, 0.0015), (-0.0030, -0.0090, 0.0012)):
        zs = 0.0073 * math.sqrt(max(0.0, 1 - (x / 0.0099) ** 2))
        k.disc(x, y, r_ * 1.3, zs + 0.0001, 0.0010, 0.0004, WHITE, n=8)
    k.end()
    return finishFS(k, jfx(b, ea=0.12, eb=0.80, ec=cv, extra={"Vial": (cv(0.3), Yj(0.3), 0.0050), "Hub": (-0.0025, FY, 0.0072),
                                                              "RingA": (-0.0345, FY, 0.0), "RingB": (0.0310, FY, 0.0), "Thumb": (0.0, -0.1150, 0.0)}))

# ===================== 4. ROCKET — retro space fang: blade = rocket nose cone (red tip, portholes, rivets), round cockpit-hatch guard
# with two strap-on boosters, fuselage grip with a porthole, tail fins + engine bell pommel with a flickering flame, satellite orbiting the blade =====================
def build_rocket():
    k = KitFS("Fang_Rocket", "rocket")
    b = jblade(k, face=WHITE, spine=RED, edge=STEEL, sedge=RED)
    p, zf, c = b.path, b.zf, ctr(b)
    k.strip(p, [0.80, 0.86, 0.92, 0.97, 1.0], lambda t: b.lo(t) - 0.0010, lambda t: b.hi(t) + 0.0010, zf, mat=RED, h=0.0004)
    k.strip(p, [0.0, 0.03, 0.06], lambda t: b.lo(t) + 0.0003, lambda t: b.hi(t) - 0.0003, zf, mat=RED, h=0.0004)
    k.strip(p, [0.06, 0.20, 0.35, 0.50, 0.62, 0.74], lambda t: b.hi(t) - 0.0019, lambda t: b.hi(t) - 0.0009, zf, mat=RED, h=0.0003)
    for i, t in enumerate((0.21, 0.38, 0.55)):
        x = c(t) - 0.0006; y = Yj(t); r_ = 0.0044 - 0.0004 * i
        k.plate(circle(x, y, r_, 12), zf(t), 0.0005, 0.0004, STEEL)
        if i == 1:
            k.gem(x, y, r_ - 0.0014, zf(t) + 0.0005, h=0.0016, n=8, bezel=None)
        else:
            k.plate(circle(x, y, r_ - 0.0013, 10), zf(t) + 0.0005, 0.0004, 0.0003, BLUE)
            k.plate(ccw([(x - 0.0012, y + 0.0004), (x - 0.0004, y + 0.0012), (x - 0.0008, y + 0.0002)]), zf(t) + 0.0009, 0.0002, 0.0, WHITE, ink=False)
        for j in range(4):
            a = math.pi / 4 + j * math.pi / 2
            k.plate(circle(x + (r_ - 0.0007) * math.cos(a), y + (r_ - 0.0007) * math.sin(a), 0.0005, 4), zf(t) + 0.0005, 0.0002, 0.0, GUN, ink=False)
    for t in (0.10, 0.30, 0.47, 0.64):
        k.plate(circle(b.lo(t) + 0.0013, Yj(t), 0.0006, 4), zf(t), 0.0003, 0.0, GUN, ink=False)
    # strap-on boosters at both sides of the guard
    for s in (1, -1):
        bx = -0.0025 + s * 0.0225
        k.slab(stadium(bx, 0.0040, bx, 0.0330, 0.0046, 5), 0.0052, 0.0008, WHITE)
        k.slab(ccw([(bx - 0.0046, 0.0330), (bx + 0.0046, 0.0330), (bx + 0.0030, 0.0400), (bx, 0.0445), (bx - 0.0030, 0.0400)]), 0.0050, 0.0008, RED)
        for y in (0.0120, 0.0250):
            k.plate(stadium(bx - 0.0040, y, bx + 0.0040, y, 0.0010, 3), 0.0052, 0.0004, 0.0003, RED)
        k.slab(ccw([(bx - 0.0036, 0.0040), (bx + 0.0036, 0.0040), (bx + 0.0048, -0.0010), (bx - 0.0048, -0.0010)]), 0.0042, 0.0007, GUN)
        k.plate(stadium(bx - 0.0026, 0.0000, bx + 0.0026, 0.0000, 0.0008, 3), 0.0044, 0.0004, 0.0, NAVY, ink=False, glow=True)
    # round cockpit-hatch guard: steel ring, dark bezel, porthole gem, bolts
    HC = (-0.0025, 0.0195)
    k.slab(circle(HC[0], HC[1], 0.0150, 20), 0.0064, 0.0010, STEEL)
    k.plate(circle(HC[0], HC[1], 0.0112, 18), 0.0064, 0.0004, 0.0004, NAVY)
    k.gem(HC[0], HC[1], 0.0076, 0.0068, h=0.0024, n=10, bezel=None)
    k.plate(ccw([(HC[0] - 0.0050, HC[1] + 0.0010), (HC[0] - 0.0012, HC[1] + 0.0052), (HC[0] - 0.0030, HC[1] + 0.0008)]), 0.0090, 0.0002, 0.0, WHITE, ink=False)
    for j in range(8):
        a = 2 * math.pi * (j + 0.5) / 8
        k.plate(circle(HC[0] + 0.0131 * math.cos(a), HC[1] + 0.0131 * math.sin(a), 0.0009, 5), 0.0064, 0.0003, 0.0, GUN, ink=False)
    # fuselage grip: white tube, red bands, seam rings, little porthole
    k.tube(-0.0860, 0.0040, 0.0098, 0.0071, WHITE, n=12, ch=0.0008)
    for (y0_, y1_) in ((-0.0700, -0.0620), (-0.0150, -0.0070)):
        k.tube(y0_, y1_, 0.0102, 0.0074, RED, n=12, ch=0.0006)
    for y in (-0.0480, -0.0270):
        k.tube(y, y + 0.0008, 0.0101, 0.0073, GUN, n=12, ink=False, hull=False)
    k.plate(circle(0.0, -0.0375, 0.0042, 10), 0.0069, 0.0005, 0.0004, STEEL)
    k.plate(circle(0.0, -0.0375, 0.0027, 8), 0.0074, 0.0004, 0.0003, BLUE)
    k.tube(-0.0010, 0.0060, 0.0104, 0.0078, STEEL, n=12, ch=0.0007)
    # tail fins (2 side fins + a third fin standing out of the blade plane) and the engine bell
    for s in (1, -1):
        fin = ccw([(s * 0.0080, -0.0640), (s * 0.0130, -0.0700), (s * 0.0275, -0.0950), (s * 0.0300, -0.1095), (s * 0.0250, -0.1110), (s * 0.0080, -0.0960)])
        k.slab(fin, 0.0030, 0.0007, RED)
        k.plate(band([(s * 0.0120, -0.0700), (s * 0.0265, -0.0950), (s * 0.0285, -0.1080)], 0.0020), 0.0030, 0.0004, 0.0003, WHITE)
        k.plate(circle(s * 0.0272, -0.1080, 0.0012, 6), 0.0034, 0.0003, 0.0, NAVY, ink=False, glow=True)
    s0 = snap(k)
    fin3 = ccw([(0.0060, -0.0700), (0.0110, -0.0750), (0.0185, -0.0960), (0.0195, -0.1060), (0.0160, -0.1070), (0.0060, -0.0960)])
    k.slab(fin3, 0.0026, 0.0006, RED)
    xform_since(k, s0, Matrix.Rotation(-math.pi / 2, 4, 'Y') @ Matrix.Diagonal((1, 1, 1 / FAT, 1)))
    k.lathe([(-0.0860, 0.0090), (-0.0880, 0.0084), (-0.0920, 0.0076), (-0.0980, 0.0084), (-0.1030, 0.0104), (-0.1065, 0.0122), (-0.1078, 0.0116)],
            [INK, GUN, STEEL, STEEL, STEEL, INK], n=12)
    k.lathe([(-0.1070, 0.0104), (-0.1060, 0.0060)], [GUN], n=12)
    # ---- ANIM 1: engine flame flickers
    k.begin("Flame", anim="Pulse", amp=0.15, freq=4.0, pivot=(0.0, -0.1060, 0.0),
            note="engine flame (Neon only): scale 1.00 <-> 1.15 about the nozzle, 4 Hz flicker (add noise); on throw stretch Y x1.6")
    k.lathe([(-0.1060, 0.0086), (-0.1100, 0.0096), (-0.1160, 0.0080), (-0.1220, 0.0042), (-0.1275, 0.0002)], [GUN] * 4, n=10, glow=True, hull=False)
    k.end()
    # ---- ANIM 2: a little satellite orbits the blade
    piv = (0.0, Yj(0.55), 0.0)
    k.begin("Satellite", anim="Orbit", axis="Y", speed=70, pivot=piv,
            note="whole object spins about local Y (blade axis) 70 deg/s -> satellite circles the nose cone; Neon beacon may blink 1 Hz")
    s0 = snap(k)
    sx, sy = 0.0270, piv[1]
    k.slab(ccw([(sx - 0.0028, sy - 0.0030), (sx + 0.0028, sy - 0.0030), (sx + 0.0028, sy + 0.0030), (sx - 0.0028, sy + 0.0030)]), 0.0026, 0.0006, BRASS)
    for d in (1, -1):
        k.tube(sy + d * 0.0030, sy + d * 0.0050, 0.0006, 0.0006, GUN, n=4, ink=False, cx=sx) if d > 0 else k.tube(sy - 0.0050, sy - 0.0030, 0.0006, 0.0006, GUN, n=4, ink=False, cx=sx)
        pan = ccw([(sx - 0.0030, sy + d * 0.0050), (sx + 0.0030, sy + d * 0.0050), (sx + 0.0030, sy + d * 0.0150), (sx - 0.0030, sy + d * 0.0150)])
        k.slab(pan, 0.0008, 0.0004, BLUE)
        k.ribbon([(sx, sy + d * 0.0052), (sx, sy + d * 0.0148)], 0.0005, 0.0008, 0.0002, GUN)
    k.slab(circle(sx + 0.0040, sy, 0.0026, 8, sx=0.6), 0.0018, 0.0004, STEEL)
    k.plate(circle(sx + 0.0058, sy, 0.0008, 5), 0.0012, 0.0003, 0.0, NAVY, ink=False, glow=True)
    k.end()
    return finishFS(k, jfx(b, ea=0.12, eb=0.60, ec=lambda t: c(t), extra={"Porthole": (HC[0], HC[1], 0.0068), "Nozzle": (0.0, -0.1070, 0.0),
                                                                         "BoosterA": (0.0200, -0.0010, 0.0), "BoosterB": (-0.0250, -0.0010, 0.0)}))

# ===================== 5. SHREDDER — rock-guitar fang: humbucker pickup + glowing sound wave on the blade, Flying-V body guard with gold knobs,
# fretboard grip with pearl inlays and strings, headstock pommel (J-claw curl) with tuning pegs, swinging guitar pick + floating music notes =====================
def note(k, cx, cy, s=1.0):
    hd = [(cx + 0.0034 * s * math.cos(a) * math.cos(0.5) - 0.0024 * s * math.sin(a) * math.sin(0.5),
           cy + 0.0034 * s * math.cos(a) * math.sin(0.5) + 0.0024 * s * math.sin(a) * math.cos(0.5)) for a in [2 * math.pi * i / 10 for i in range(10)]]
    k.slab(ccw(hd), 0.0018, 0.0005, GUN)
    k.plate(inset(ccw(hd), 0.0009), 0.0018, 0.0003, 0.0, NAVY, ink=False, glow=True)
    st = [(cx - 0.0010 * s, cy + 0.0028 * s), (cx - 0.0110 * s, cy + 0.0028 * s)]
    k.bandslab(st, [0.0012 * s, 0.0012 * s], 0.0014, 0.0004, GUN)
    k.bandslab([(cx - 0.0110 * s, cy + 0.0028 * s), (cx - 0.0090 * s, cy + 0.0060 * s), (cx - 0.0058 * s, cy + 0.0072 * s)], [0.0020 * s, 0.0018 * s, 0.0008 * s], 0.0014, 0.0004, GUN)
def build_shredder():
    k = KitFS("Fang_Shredder", "riff")
    b = jblade(k, face=STEEL, spine=BRASS, edge=STEEL, sedge=GUN)
    p, zf, c = b.path, b.zf, ctr(b)
    # humbucker pickup at the blade root: black cover, chrome rim, 2x3 gold pole pieces
    k.strip(p, [0.025, 0.07, 0.125], lambda t: b.lo(t) + 0.0010, lambda t: b.hi(t) - 0.0010, zf, mat=WHITE, h=0.0004)
    k.strip(p, [0.032, 0.07, 0.118], lambda t: b.lo(t) + 0.0020, lambda t: b.hi(t) - 0.0020, lambda t: zf(t) + 0.0004, mat=GUN, h=0.0003)
    for t in (0.055, 0.095):
        for j in range(3):
            x = b.lo(t) + 0.0035 + j * (b.hi(t) - b.lo(t) - 0.0070) / 2
            k.plate(circle(x, Yj(t), 0.0011, 6), zf(t) + 0.0007, 0.0003, 0.0, BRASS, ink=True)
    # glowing sound wave along the blade (dark track + Neon wave)
    A = lambda t: 0.0034 * (1 - 0.70 * (t - 0.15) / 0.65)
    wv = lambda t: c(t) - 0.0004 + A(t) * math.sin(2 * math.pi * 3.5 * (t - 0.15) / 0.65)
    ts = dense(0.15, 0.80, 24)
    k.stadstrip(p, 0.14, 0.81, lambda t: c(t) - 0.0004, lambda t: A(t) + 0.0016, zf, mat=NAVY, h=0.0003, n=8, cap=0.06)
    k.strip(p, ts, lambda t: wv(t) - 0.0006, lambda t: wv(t) + 0.0006, lambda t: zf(t) + 0.0003, mat=NAVY, h=0.0004, ink=False, glow=True)
    for t in (0.84, 0.875):
        chev(k, c(t), Yj(t), 0.0024, zf(t) + 0.0002, w=0.0009, up=0.0024)
    # Flying-V body guard: pearl binding, cherry top, black pickguard, gold knobs, gold gem
    V = ccw([(-0.0025, -0.0020), (0.0120, 0.0040), (0.0365, 0.0450), (0.0345, 0.0525), (0.0270, 0.0535), (0.0085, 0.0300), (-0.0025, 0.0240),
             (-0.0135, 0.0300), (-0.0325, 0.0535), (-0.0400, 0.0525), (-0.0420, 0.0450), (-0.0170, 0.0040)])
    k.slab(V, 0.0066, 0.0010, WHITE)
    k.plate(inset(V, 0.0016), 0.0066, 0.0004, 0.0004, RED)
    pg = ccw([(-0.0060, 0.0040), (-0.0150, 0.0080), (-0.0300, 0.0420), (-0.0240, 0.0440), (-0.0110, 0.0250), (-0.0050, 0.0200)])
    k.plate(pg, 0.0070, 0.0003, 0.0003, GUN)
    for (x, y) in ((0.0200, 0.0270), (0.0265, 0.0380)):
        k.disc(x, y, 0.0024, 0.0070, 0.0012, 0.0005, BRASS, n=10)
        k.plate(circle(x, y, 0.0008, 5), 0.0082, 0.0002, 0.0, GUN, ink=False)
    k.plate(stadium(-0.0070, 0.0150, 0.0020, 0.0150, 0.0016, 4), 0.0074, 0.0004, 0.0, NAVY, ink=False, glow=True)
    k.gem(0.0015, 0.0085, 0.0034, 0.0070, h=0.0022, n=8, bezel=BRASS, bezel_w=0.0009)
    # neck grip: rosewood, gold frets, pearl dots, floating strings
    k.tube(0.0020, 0.0080, 0.0098, 0.0072, RED, n=12, ch=0.0008)
    k.tube(-0.0890, 0.0030, 0.0090, 0.0066, WRAP, n=10, ch=0.0008)
    for i in range(8):
        y = -0.0820 + i * 0.0110
        k.tube(y, y + 0.0009, 0.0093, 0.0069, BRASS, n=10, ink=False, hull=False)
    for i in (1, 3, 5, 6):
        y = -0.0820 + i * 0.0110 + 0.0055
        k.plate(circle(0.0, y, 0.0015, 8), 0.0064, 0.0004, 0.0003, WHITE)
    for x in (-0.0033, -0.0011, 0.0011, 0.0033):
        k.ribbon([(x, -0.0880), (x, 0.0060)], 0.00045, 0.0071, 0.0003, STEEL)
    k.tube(-0.0070, -0.0040, 0.0100, 0.0074, n=10, ink=False, glow=True, hull=False)
    # headstock pommel (J claw curl) with tuning pegs on the edge side
    k.lathe([(-0.0925, 0.0080), (-0.0918, 0.0092), (-0.0885, 0.0098), (-0.0878, 0.0088)], [INK, BRASS, INK], n=10)
    cl = [(0.0025, -0.0900), (0.0000, -0.0990), (-0.0040, -0.1070), (-0.0100, -0.1140), (-0.0180, -0.1185), (-0.0265, -0.1200)]
    k.bandslab(cl, [0.0165, 0.0178, 0.0166, 0.0138, 0.0096, 0.0030], 0.0056, 0.0009, GUN)
    k.plate(band(cl[1:5], [0.0100, 0.0090, 0.0066, 0.0036]), 0.0056, 0.0004, 0.0003, RED)
    for (x, y) in ((-0.0005, -0.0975), (-0.0045, -0.1050), (-0.0100, -0.1110)):
        k.plate(circle(x, y, 0.0016, 8), 0.0060, 0.0005, 0.0003, BRASS)
    for (x0, y) in ((0.0075, -0.0975), (0.0040, -0.1045), (-0.0010, -0.1110)):
        k.slab(ccw([(x0, y - 0.0012), (x0 + 0.0060, y - 0.0012), (x0 + 0.0060, y + 0.0012), (x0, y + 0.0012)]), 0.0014, 0.0004, BRASS)
        k.slab(stadium(x0 + 0.0072, y - 0.0018, x0 + 0.0072, y + 0.0018, 0.0020, 4), 0.0016, 0.0005, BRASS)
    # ---- ANIM 1: guitar pick on a cord swings
    PP = (0.0030, -0.1160)
    k.begin("Pick", anim="Sway", axis="Z", amp=18, freq=1.1, pivot=(PP[0], PP[1], 0.0),
            note="guitar pick on a short cord: sine +-18 deg about local Z, 1.1 Hz; optional strum kick +30 deg on throw")
    k.bandslab([(PP[0], PP[1]), (PP[0] + 0.0045, PP[1] - 0.0040), (PP[0] + 0.0080, PP[1] - 0.0052)], [0.0010, 0.0010, 0.0010], 0.0010, 0.0003, GUN)
    PC = (PP[0] + 0.0135, PP[1] - 0.0060)
    pk = [(PC[0] + 0.0060 * (1 - 0.22 * math.cos(3 * (a - math.pi))) * math.cos(a), PC[1] + 0.0060 * (1 - 0.22 * math.cos(3 * (a - math.pi))) * math.sin(a))
          for a in [math.atan2(-0.0060, -0.0135) + 2 * math.pi * i / 15 for i in range(15)]]
    k.slab(ccw(pk), 0.0013, 0.0005, NAVY)
    k.plate(inset(ccw(pk), 0.0018), 0.0013, 0.0003, 0.0, BRASS, ink=True)
    k.end()
    # ---- ANIM 2: two music notes float above the neck
    k.begin("Notes", anim="Float", axis="Y", amp=0.0030, freq=0.7, pivot=(-0.0240, -0.0420, 0.0),
            note="two Neon music notes bob along local Y: sine +-3 mm, 0.7 Hz; optional: notes alternate (phase 180 deg) and pop scale 1->1.2 on hit")
    note(k, -0.0175, -0.0560, 1.0)
    note(k, -0.0200, -0.0300, 0.85)
    k.end()
    return finishFS(k, jfx(b, ea=0.16, eb=0.78, ec=wv, extra={"Body": (0.0015, 0.0085, 0.0070), "Pickup": (c(0.07), Yj(0.07), 0.0050),
                                                              "Headstock": (-0.0045, -0.1050, 0.0), "Pick": (PC[0], PC[1], 0.0)}))

BUILDERS = {"Fang_Magma": build_magma, "Fang_SweetTooth": build_sweet, "Fang_Catalyst": build_catalyst, "Fang_Rocket": build_rocket, "Fang_Shredder": build_shredder}
NAMES = {"Fang_Magma": "1_magma", "Fang_SweetTooth": "2_sweettooth", "Fang_Catalyst": "3_catalyst", "Fang_Rocket": "4_rocket", "Fang_Shredder": "5_shredder"}
