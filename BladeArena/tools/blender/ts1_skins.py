# 5 skins for Tactical v3. Anchors as Knife_B v3: blade y 0.026..0.178 (Tip x 0.0018), edge +X, spine -X,
# Grip (0,-0.032), Trail y -0.110. Sawback teeth of the base are NOT repeated. exec() after ts1_lib.py
import bpy, math
from mathutils import Vector, Matrix
TH = 0.0040; FZ = TH + 0.0002          # flat blade face z for t < 0.6

def diamond(cx, cy, dx, dy): return ccw([(cx, cy - dy), (cx + dx, cy), (cx, cy + dy), (cx - dx, cy)])
def lerp_pts(P):
    def f(t):
        for (t0, v0), (t1, v1) in zip(P, P[1:]):
            if t <= t1: return v0 + (v1 - v0) * (t - t0) / max(1e-9, t1 - t0)
        return P[-1][1]
    return f
def groove(k, pts, w_rim, w_glow, rim=GUN, z=FZ):
    k.plate(band(pts, w_rim), z, 0.0004, 0.0003, rim)
    k.plate(band(pts, w_glow), z + 0.0004, 0.0005, 0.0, rim, ink=False, glow=True)
def stdfx(ue, extra):
    fx = {"Aura": (0, -0.020), "EdgeA": (ue(0.05), Yt(0.05)), "EdgeB": TIP_T, "Spark": TIP_T, "Cell": (0, -0.036, 0.0125)}
    fx.update(extra); return fx
def sphere_prof(yc, r, k=7):
    return [(yc + r * math.cos(math.pi * i / k), max(0.0004, r * math.sin(math.pi * i / k))) for i in range(k + 1)]

# ===================== 1. VIPER — blade held in a snake's open jaws, coiled body = grip, rattle pommel =====================
def build_viper():
    k = KitT("Tactical_Viper", "viper")
    ue, us, Tt = mk_ue(belly=0.0026), mk_us(), mk_Tt(TH)
    tblade(k, ue, us, Tt, face=BLUE, spine=BRASS, sedge=GUN, edge=STEEL)
    # dark diamond scales on the spine half, two staggered rows
    for i in range(7):
        for row, (uo, dt) in enumerate(((-0.0060, 0.0), (-0.0012, 0.0295))):
            t = 0.115 + i * 0.059 + dt
            if t > 0.52: continue
            k.plate(diamond(uo, Yt(t), 0.0024, 0.0040), FZ, 0.0004, 0.0003, GUN)
    # S-curved venom groove (glow) on the edge half
    vp = [(0.0040 + 0.0016 * math.sin(i * 1.05), Yt(0.06 + 0.044 * i)) for i in range(12)]
    groove(k, vp, 0.0042, 0.0018)
    # ---- snake head = guard: upper jaw on the spine side, lower jaw on the edge side, blade in the mouth
    head = [(-0.0090, 0.0540), (-0.0150, 0.0490), (-0.0215, 0.0390), (-0.0275, 0.0230), (-0.0335, 0.0060), (-0.0280, -0.0015),
            (-0.0140, -0.0120), (0.0, -0.0140), (0.0130, -0.0120), (0.0270, -0.0015), (0.0325, 0.0060), (0.0270, 0.0200),
            (0.0210, 0.0330), (0.0162, 0.0440), (0.0134, 0.0360), (0.0136, 0.0200), (0.0080, 0.0120), (0.0, 0.0110),
            (-0.0080, 0.0120), (-0.0114, 0.0220), (-0.0112, 0.0380), (-0.0090, 0.0495)]
    HZ = 0.0068
    k.slab(ccw(head), HZ, 0.0010, GUN)
    k.slab(ccw([(-0.0115, 0.0105), (0.0140, 0.0105), (0.0140, 0.0300), (-0.0115, 0.0300)]), 0.0048, 0.0006, RED)   # mouth
    k.plate(ccw([(-0.0102, 0.0478), (-0.0150, 0.0445), (-0.0205, 0.0365), (-0.0262, 0.0220), (-0.0302, 0.0070), (-0.0262, 0.0008),
                 (-0.0140, -0.0092), (-0.0050, -0.0108), (-0.0050, 0.0060), (-0.0090, 0.0140), (-0.0128, 0.0230), (-0.0128, 0.0390)]), HZ, 0.0004, 0.0004, BLUE)
    k.plate(ccw([(0.0155, 0.0385), (0.0198, 0.0320), (0.0248, 0.0200), (0.0292, 0.0070), (0.0255, 0.0008), (0.0130, -0.0092),
                 (0.0040, -0.0108), (0.0040, 0.0040), (0.0100, 0.0110), (0.0152, 0.0190)]), HZ, 0.0004, 0.0004, BLUE)
    bl = [(0.0050, -0.0060), (0.0115, 0.0050), (0.0168, 0.0180), (0.0178, 0.0330)]
    k.plate(band(bl, [0.0034, 0.0042, 0.0040, 0.0030]), HZ + 0.0004, 0.0003, 0.0002, NAVY)
    for (x, y) in ((0.0080, -0.0010), (0.0128, 0.0090), (0.0160, 0.0190), (0.0172, 0.0280)):
        k.ribbon([(x - 0.0016, y + 0.0012), (x + 0.0016, y - 0.0012)], 0.0005, HZ + 0.0007, 0.0002, INK)
    for (cx, cy) in ((-0.0245, 0.0080), (-0.0180, -0.0020), (-0.0100, -0.0065), (-0.0165, 0.0350), (0.0180, 0.0000), (0.0235, 0.0120)):
        k.plate(diamond(cx, cy, 0.0022, 0.0030), HZ + 0.0004, 0.0003, 0.0002, GUN)
    # brow horns + cheek spikes (horned-viper silhouette)
    for pts, ws, h in (([(-0.0225, 0.0255), (-0.0300, 0.0205), (-0.0375, 0.0150)], [0.0064, 0.0036, 0.0006], 0.0060),
                       ([(-0.0285, 0.0060), (-0.0345, 0.0015), (-0.0395, -0.0030)], [0.0054, 0.0030, 0.0006], 0.0052),
                       ([(0.0280, 0.0060), (0.0340, 0.0015), (0.0390, -0.0030)], [0.0054, 0.0030, 0.0006], 0.0052)):
        k.bandslab(pts, ws, h, 0.0007, BRASS)
    k.gem(-0.0192, 0.0215, 0.0036, HZ + 0.0004, h=0.0018, n=10, bezel=GUN, bezel_w=0.0009)
    ez = HZ + 0.0004 + 0.0018 * 1.15
    k.plate(ccw([(-0.0222, 0.0215), (-0.0192, 0.0222), (-0.0162, 0.0215), (-0.0192, 0.0208)]), ez, 0.0003, 0.0, INK, ink=False)
    k.disc(-0.0112, 0.0472, 0.0007, HZ, 0.0003, 0.0, INK, n=6)
    # fangs (ivory) biting the blade + a venom drop on the big fang
    for pts, ws in (([(-0.0110, 0.0465), (-0.0068, 0.0445), (-0.0024, 0.0398)], [0.0054, 0.0034, 0.0006]),
                    ([(0.0134, 0.0385), (0.0094, 0.0362), (0.0054, 0.0322)], [0.0048, 0.0030, 0.0006]),
                    ([(-0.0112, 0.0310), (-0.0086, 0.0300), (-0.0064, 0.0286)], [0.0028, 0.0018, 0.0005]),
                    ([(0.0134, 0.0245), (0.0110, 0.0238), (0.0090, 0.0228)], [0.0026, 0.0016, 0.0005])):
        k.bandslab(pts, ws, 0.0052, 0.0006, WHITE)
    k.slab(circle(-0.0018, 0.0378, 0.0014, 8), 0.0030, 0.0, RED, ink=False, glow=True, hull=False)
    # ---- grip: dark core + coiled snake body (3 turns), tail runs into the rattle
    k.tube(-0.078, -0.004, 0.0090, 0.0068, WRAP, n=10, ink=False)
    k.helix(-0.008, -0.0735, 2.5, 0.0106, 0.0082, 0.0049, a0=math.pi / 2, mats=[BLUE, GUN, NAVY, NAVY, GUN, BLUE], n=6, spt=14,
            taper=lambda f: 1.0 if f < 0.8 else 1.0 - 0.35 * (f - 0.8) / 0.2)
    k.tube(-0.0835, -0.0745, 0.0112, 0.0090, BRASS, n=10, ch=0.0007)
    k.tube(-0.0805, -0.0775, 0.0116, 0.0094, n=10, ink=False, glow=True, hull=False)
    # ---- ANIM: rattle (4 segments) shakes side to side
    k.begin("Rattle", anim="Sway", axis="Z", amp=10, freq=7.0, pivot=(0.0, -0.0858, 0.0),
            note="rattle shake: sin wave +-10 deg about local Z, 7 Hz, play 0.6 s bursts every ~2.5 s (or constant 3 Hz idle)")
    y = -0.0862
    for i in range(4):
        r = 0.0078 - i * 0.0010; ln = 0.0058 - i * 0.0004
        k.lathe([(y, r * 0.55), (y - 0.0010, r), (y - ln + 0.0010, r * 0.92), (y - ln, r * 0.45)],
                [INK, BRASS if i % 2 == 0 else GUN, INK], n=10, rzk=0.72)
        y -= ln + 0.0003
    k.lathe([(y, 0.0030), (y - 0.0040, 0.0006)], [BRASS], n=8, rzk=0.72)
    k.end()
    return finishT(k, stdfx(ue, {"EnergyA": (vp[0][0], vp[0][1], FZ + 0.0010), "EnergyB": (vp[-1][0], vp[-1][1], FZ + 0.0010),
                                 "Venom": (-0.0018, 0.0378, 0.0030)}))

# ===================== 2. FROSTBITE — faceted ice blade, crystal-burst guard, orbiting shards, floating pommel crystal =====================
def build_frost():
    k = KitT("Tactical_Frostbite", "frost")
    ue = lerp_pts([(0, 0.0140), (0.35, 0.0170), (0.70, 0.0150), (1.0, 0.0018)])
    us = lerp_pts([(0, -0.0122), (0.55, -0.0122), (0.80, -0.0058), (1.0, 0.0018)])
    Tt = mk_Tt(TH)
    tblade(k, ue, us, Tt, face=BLUE, spine=WHITE, sedge=NAVY, edge=STEEL)
    # facets: lighter frost triangles + ink facet lines
    F = lambda t: tface(ue(t), us(t))
    for (ta, tb, tc_, side) in ((0.10, 0.22, 0.30, 0), (0.30, 0.40, 0.52, 1), (0.40, 0.48, 0.56, 0)):
        lo, hi = F(tb)
        if side == 0: tri = [(lo + 0.0006, Yt(ta)), (hi - 0.0010, Yt(tb)), (lo + 0.0006, Yt(tc_))]
        else: tri = [(hi - 0.0006, Yt(ta)), (lo + 0.0010, Yt(tb)), (hi - 0.0006, Yt(tc_))]
        k.plate(ccw(tri), FZ, 0.0003, 0.0002, WHITE)
    for (ta, tb, ua, ub) in ((0.05, 0.16, 0, 1), (0.16, 0.30, 1, 0), (0.30, 0.44, 0, 1), (0.44, 0.57, 1, 0)):
        la, ha = F(ta); lb, hb = F(tb)
        k.ribbon([((la + 0.0004) if ua == 0 else (ha - 0.0004), Yt(ta)), ((lb + 0.0004) if ub == 0 else (hb - 0.0004), Yt(tb))], 0.0006, FZ, 0.0002, INK)
    # glowing frost crack along the blade
    cp = [(x, Yt(t)) for (x, t) in ((0.0002, 0.06), (0.0030, 0.12), (-0.0010, 0.19), (0.0028, 0.26), (-0.0006, 0.34), (0.0026, 0.42), (0.0000, 0.50), (0.0016, 0.56))]
    groove(k, cp, 0.0034, 0.0014, rim=NAVY)
    # ---- crystal-burst guard (asymmetric clusters) + silver hex hub + ice-core gem
    for base, d, L, W, h in (((-0.0080, 0.0260), (-0.42, 0.91), 0.040, 0.0115, 0.0058), ((-0.0100, 0.0200), (-0.93, 0.37), 0.034, 0.0110, 0.0050),
                             ((-0.0090, 0.0140), (-0.80, -0.60), 0.020, 0.0085, 0.0044), ((0.0100, 0.0240), (0.70, 0.71), 0.032, 0.0105, 0.0054),
                             ((0.0110, 0.0160), (0.96, -0.28), 0.022, 0.0090, 0.0046), ((-0.0060, 0.0270), (-0.12, 0.99), 0.026, 0.0070, 0.0040),
                             ((-0.0100, 0.0170), (-0.99, -0.05), 0.022, 0.0068, 0.0062), ((0.0090, 0.0270), (0.30, 0.95), 0.020, 0.0068, 0.0040),
                             ((0.0110, 0.0110), (0.62, -0.78), 0.016, 0.0062, 0.0058)):
        o, f = crystal_poly(base, d, L, W)
        k.slab(o, h, 0.0007, BLUE); k.plate(f, h, 0.0003, 0.0002, WHITE)
    hub = circle(0.0010, 0.0200, 0.0105, 6, a0=math.pi / 6)
    k.slab(hub, 0.0066, 0.0008, BRASS)
    k.plate(inset(hub, 0.0022), 0.0066, 0.0003, 0.0003, NAVY)
    k.gem(0.0010, 0.0200, 0.0054, 0.0068, h=0.0024, n=6, a0=math.pi / 6, bezel=None)
    # ---- grip: navy leather wraps, silver frost ring, ice growing out of the grip
    k.tube(-0.078, 0.012, 0.0100, 0.0080, GUN, n=10, ink=False)
    k.wraps2(-0.0745, 6, 0.0118, 0.0022, 0.0120, 0.0100, WRAP, ring_at=3, ring_mat=BRASS, tilts=(0.30,))
    k.tube(0.0060, 0.0120, 0.0128, 0.0106, BRASS, n=10, ch=0.0007)
    for base, d, L, W in (((-0.0105, -0.0300), (-0.85, 0.52), 0.015, 0.0065), ((-0.0105, -0.0590), (-0.90, -0.42), 0.011, 0.0055),
                          ((0.0105, -0.0460), (0.92, 0.36), 0.011, 0.0052)):
        o, f = crystal_poly(base, d, L, W); k.slab(o, 0.0040, 0.0006, BLUE); k.plate(f, 0.0040, 0.0003, 0.0002, WHITE)
    k.tube(-0.0820, -0.0745, 0.0118, 0.0098, BRASS, n=10, ch=0.0007)
    # ---- ANIM 1: pommel crystal floats free below the grip and turns slowly
    k.begin("PommelCrystal", anim="Float+Spin", axis="Y", amp=0.0018, freq=0.6, speed=60, pivot=(0.0, -0.1000, 0.0),
            note="bob +-1.8 mm along local Y (sin, 0.6 Hz) + slow spin 60 deg/s about local Y")
    k.lathe([(-0.0852, 0.0012), (-0.0905, 0.0080), (-0.1010, 0.0086), (-0.1190, 0.0010)], [BLUE, WHITE, BLUE], n=6, rot=0.0, rzk=0.714)
    k.tube(-0.0968, -0.0952, 0.0102, 0.0073, n=12, ink=False, glow=True, hull=False)
    k.end()
    # ---- ANIM 2: three ice shards orbit the blade (around the blade axis)
    k.begin("FrostShards", anim="Orbit", axis="Y", speed=120, pivot=(0.0, 0.0800, 0.0),
            note="whole object spins about local Y (blade axis) 120 deg/s -> the 3 shards orbit the blade")
    R = 0.0270
    for i, dy in enumerate((0.0, 0.0040, -0.0035)):
        th = 2 * math.pi * i / 3; yc = 0.0800 + dy
        ob = k.lathe([(yc + 0.0110, 0.0006), (yc + 0.0022, 0.0042), (yc - 0.0022, 0.0042), (yc - 0.0085, 0.0006)], [BLUE, WHITE, BLUE], n=4, rot=0.0, rzk=0.714)
        ob.data.transform(Matrix.Translation((R * math.cos(th), 0, R * math.sin(th) / FAT)))
        g = k.lathe([(yc + 0.0040, 0.0004), (yc, 0.0016), (yc - 0.0032, 0.0004)], [BLUE, BLUE], n=4, rot=math.pi / 4, rzk=0.714, hull=False, glow=True)
        g.data.transform(Matrix.Translation((R * math.cos(th), 0, R * math.sin(th) / FAT)))
    k.end()
    return finishT(k, stdfx(ue, {"EnergyA": (cp[0][0], cp[0][1], FZ + 0.0010), "EnergyB": (cp[-1][0], cp[-1][1], FZ + 0.0010)}))

# ===================== 3. CLOCKWORK — copper blade with portholes, brass housing, spinning face gears, wind-up key =====================
def build_clock():
    k = KitT("Tactical_Clockwork", "clock")
    ue, us, Tt = mk_ue(belly=0.0016), mk_us(tc=0.62, p=1.4), mk_Tt(TH)
    tblade(k, ue, us, Tt, face=RED, spine=BRASS, sedge=GUN, edge=STEEL)
    # portholes through the blade (teal glass + small gear silhouette) joined by a brass pipe
    for (t, ro, ri) in ((0.17, 0.0064, 0.0045), (0.37, 0.0048, 0.0032)):
        cx, cy = -0.0010, Yt(t)
        k.ring(cx, cy, ro, ri, FZ + 0.0006, 0.0006, BRASS, n=12, hull=False, ink=False)
        k.slab(circle(cx, cy, ri + 0.0002, 12), FZ - 0.0001, 0.0, NAVY, ink=False, glow=True, hull=False)
        gr = [(cx + (ri * 0.58 if ((a % 4) < 2) else ri * 0.42) * math.cos(2 * math.pi * a / 24), cy + (ri * 0.58 if ((a % 4) < 2) else ri * 0.42) * math.sin(2 * math.pi * a / 24)) for a in range(24)]
        k.plate(ccw(gr), FZ - 0.0001, 0.0003, 0.0, GUN, ink=False)
    k.plate(band([(-0.0010, Yt(0.17) + 0.0064), (-0.0010, Yt(0.37) - 0.0048)], 0.0022), FZ, 0.0005, 0.0003, BRASS)
    for i in range(8):
        t = 0.44 + i * 0.020; lo, hi = tface(ue(t), us(t))
        k.ribbon([(lo + 0.0002, Yt(t)), (lo + (0.0030 if i % 2 == 0 else 0.0018), Yt(t))], 0.0006, FZ, 0.0002, INK)
    # ---- round brass clock case (guard) + copper pipe quillons ending in valve caps
    gx, gy = 0.0010, 0.0215
    case = circle(gx, gy, 0.0150, 16)
    k.slab(case, 0.0050, 0.0008, BRASS)
    k.plate(circle(gx, gy, 0.0124, 16), 0.0050, 0.0003, 0.0003, GUN)
    k.xtube(0.0150, 0.0330, 0.0300, 0.0032, RED, n=8)
    k.tube(0.0300, 0.0420, 0.0030, 0.0026, RED, n=8, cx=0.0330)
    k.tube(0.0415, 0.0450, 0.0046, 0.0040, BRASS, n=8, cx=0.0330)
    k.xtube(-0.0320, -0.0145, 0.0140, 0.0032, RED, n=8)
    k.tube(0.0040, 0.0140, 0.0030, 0.0026, RED, n=8, cx=-0.0320)
    k.tube(0.0015, 0.0045, 0.0046, 0.0040, BRASS, n=8, cx=-0.0320)
    # ---- grip: walnut, brass bands, teal steam window, clock gauge pod on the edge side
    k.lathe([(0.0018, 0.0094), (-0.0100, 0.0104), (-0.0350, 0.0097), (-0.0600, 0.0110), (-0.0760, 0.0104)], [WRAP] * 4, n=10, rzk=0.80)
    for y in (-0.0050, -0.0360, -0.0170, -0.0740):
        k.tube(y, y + 0.0036, 0.0116, 0.0096, BRASS, n=10, ch=0.0006)
    k.tube(-0.0322, -0.0172, 0.0109, 0.0090, n=10, ink=False, glow=True, hull=False)
    gp = circle(0.0160, -0.0500, 0.0082, 14)
    k.slab(gp, 0.0054, 0.0008, BRASS)
    k.plate(circle(0.0160, -0.0500, 0.0064, 14), 0.0054, 0.0003, 0.0003, WHITE)
    for a in range(0, 360, 30):
        ar = math.radians(a); r0 = 0.0048 if a % 90 else 0.0042
        k.ribbon([(0.0160 + r0 * math.cos(ar), -0.0500 + r0 * math.sin(ar)), (0.0160 + 0.0060 * math.cos(ar), -0.0500 + 0.0060 * math.sin(ar))], 0.0006, 0.0057, 0.0002, INK)
    k.ribbon([(0.0160, -0.0500), (0.0126, -0.0478)], 0.0008, 0.0058, 0.0002, INK)
    k.ribbon([(0.0160, -0.0500), (0.0176, -0.0460)], 0.0006, 0.0058, 0.0002, RED)
    k.disc(0.0160, -0.0500, 0.0009, 0.0059, 0.0003, 0.0002, BRASS, n=6)
    k.lathe([(-0.0760, 0.0112), (-0.0790, 0.0118), (-0.0830, 0.0080), (-0.0846, 0.0040)], [INK, BRASS, BRASS], n=10, rzk=0.80)
    # ---- ANIM 1: big face gears (teeth stick out of the case -> gear silhouette)
    k.begin("Gears", anim="Spin", axis="Z", speed=90, pivot=(gx, gy, 0.0),
            note="steady spin about local Z (face normal) 90 deg/s; both face gears are one object")
    tooth = lambda a: 0.0182 if ((a * 10 / (2 * math.pi)) % 1.0) < 0.5 else 0.0158
    for zc in (0.0064, -0.0064):
        k.ringz(gx, gy, tooth, 0.0118, 0.0008, zc=zc, mat=BRASS, inner=GUN, n=40, ink=False)
        for a in (0, 72, 144, 216, 288):
            ar = math.radians(a + 18); d = Vector((math.cos(ar), math.sin(ar))); nn = Vector((-d.y, d.x))
            p = [Vector((gx, gy)) + d * r + nn * w for (r, w) in ((0.0040, -0.0012), (0.0122, -0.0012), (0.0122, 0.0012), (0.0040, 0.0012))]
            k.slab(ccw([tuple(q) for q in p]), 0.0006, 0.0, BRASS, zc=zc, ink=False)
        k.slab(circle(gx, gy, 0.0046, 10), 0.0009, 0.0004, BRASS, zc=zc)
    k.gem(gx, gy, 0.0028, 0.0064 + 0.0009, h=0.0012, n=8, bezel=None)
    k.end()
    # ---- ANIM 2: small counter-rotating gear meshing with the big one (edge side, over the blade root)
    sx_, sy_ = gx + 0.0245 * math.cos(math.radians(58.5)), gy + 0.0245 * math.sin(math.radians(58.5))
    k.begin("GearSmall", anim="Spin", axis="Z", speed=-150, pivot=(sx_, sy_, 0.0),
            note="spin about local Z -150 deg/s (opposite direction; 10:6 teeth ratio to Gears -> they mesh)")
    tooth2 = lambda a: 0.0080 if ((a * 6 / (2 * math.pi)) % 1.0) < 0.5 else 0.0062
    for zc in (0.0064, -0.0064):
        k.ringz(sx_, sy_, tooth2, 0.0026, 0.0007, zc=zc, mat=BRASS, inner=GUN, n=24, ink=False)
    k.end()
    # ---- ANIM 3: wind-up key turning behind the pommel
    k.begin("WindKey", anim="Spin", axis="Y", speed=180, pivot=(0.0, -0.0920, 0.0),
            note="wind-up key: spin about local Y (handle axis) 180 deg/s, or 90 deg steps every 0.5 s (tick)")
    k.tube(-0.0960, -0.0852, 0.0022, 0.0022, BRASS, n=8, ch=0.0004)
    k.slab(ccw([(-0.0042, -0.0955), (0.0042, -0.0955), (0.0042, -0.1050), (-0.0042, -0.1050)]), 0.0022, 0.0005, BRASS)
    for s in (1, -1):
        k.ring(s * 0.0080, -0.1010, 0.0074, 0.0034, 0.0017, 0.0005, BRASS, inner=GUN, n=12, ink=False)
    k.end()
    return finishT(k, stdfx(ue, {"EnergyA": (-0.0010, Yt(0.17), FZ + 0.0010), "EnergyB": (-0.0010, Yt(0.37), FZ + 0.0010)}))

# ===================== 4. STORMCALLER — storm-cloud guard, lightning-bolt quillons, tesla coil grip, caged orb + gyro rings =====================
def build_storm():
    k = KitT("Tactical_Stormcaller", "storm")
    ue, us, Tt = mk_ue(belly=0.0020), mk_us(tc=0.55, p=1.8), mk_Tt(TH)
    tblade(k, ue, us, Tt, face=NAVY, spine=BRASS, sedge=GUN, edge=STEEL)
    zz = [(-0.0005, 0.06), (0.0046, 0.12), (-0.0028, 0.20), (0.0042, 0.28), (-0.0030, 0.36), (0.0032, 0.44), (-0.0014, 0.52), (0.0012, 0.58)]
    zp = [(x, Yt(t)) for (x, t) in zz]
    groove(k, zp, 0.0040, 0.0018)
    for i, t in enumerate((0.14, 0.30, 0.46)):
        lo, hi = tface(ue(t), us(t))
        k.plate(ccw([(lo + 0.0004, Yt(t)), (lo + 0.0030, Yt(t) + 0.0040), (lo + 0.0004, Yt(t) + 0.0080)]), FZ, 0.0003, 0.0002, BLUE)
    # ---- storm cloud crest on the spine side, bolts striking down past the edge
    cx, cy = -0.0060, 0.0200
    cl = [(-0.0170, 0.0200, 0.0100), (-0.0240, 0.0090, 0.0072), (-0.0210, 0.0330, 0.0085), (-0.0090, 0.0300, 0.0095),
          (-0.0070, 0.0110, 0.0090), (0.0040, 0.0210, 0.0088), (0.0110, 0.0170, 0.0062), (-0.0300, 0.0210, 0.0060)]
    k.slab(cloud_poly(cx, cy, cl, 40), 0.0062, 0.0009, GUN)
    top = [(-0.0185, 0.0205, 0.0072), (-0.0245, 0.0110, 0.0046), (-0.0222, 0.0320, 0.0058), (-0.0110, 0.0290, 0.0064), (-0.0300, 0.0215, 0.0038)]
    k.plate(cloud_poly(-0.0190, 0.0210, top, 32), 0.0062, 0.0004, 0.0003, WHITE)
    k.plate(cloud_poly(-0.0080, 0.0150, [(-0.0080, 0.0150, 0.0040), (-0.0030, 0.0200, 0.0036), (-0.0120, 0.0110, 0.0028)], 20), 0.0062, 0.0004, 0.0003, NAVY)
    k.gem(0.0025, 0.0205, 0.0046, 0.0066, h=0.0022, n=8, bezel=BRASS)
    for p0, d, L, W, h in (((0.0060, 0.0240), (0.52, 0.85), 0.048, 0.019, 0.0044), ((0.0080, 0.0130), (0.90, -0.20), 0.036, 0.017, 0.0040),
                           ((-0.0270, 0.0300), (-0.55, 0.83), 0.024, 0.011, 0.0034)):
        bp = bolt_poly(p0, d, L, W)
        k.slab(bp, h, 0.0007, BRASS)
    # ---- tesla-coil grip: electric core (2nd neon), copper coils, dark frame rails
    o = k.tube(-0.0740, 0.0080, 0.0080, 0.0062, n=10, ink=False, glow=True, hull=False)
    k.glow.remove(o); k.gems.append(o)
    for i in range(9):
        y = -0.0700 + i * 0.0074
        k.tube(y, y + 0.0040, 0.0108, 0.0088, RED, n=10, ch=0.0006)
    for s in (1, -1):
        k.slab(ccw([(s * 0.0095, -0.0725), (s * 0.0138, -0.0725), (s * 0.0138, 0.0090), (s * 0.0095, 0.0090)]), 0.0045, 0.0007, GUN)
        for y in (-0.050, -0.020):
            k.disc(s * 0.0117, y, 0.0010, 0.0045, 0.0004, 0.0002, BRASS, n=6)
    k.tube(0.0060, 0.0120, 0.0122, 0.0100, GUN, n=10, ch=0.0007)
    k.tube(-0.0790, -0.0720, 0.0122, 0.0100, GUN, n=10, ch=0.0007)
    for s in (1, -1):
        k.bandslab([(s * 0.0100, -0.0780), (s * 0.0168, -0.0880), (s * 0.0152, -0.0990), (s * 0.0080, -0.1060)], [0.0050, 0.0040, 0.0030, 0.0010], 0.0036, 0.0006, BRASS)
    # ---- ANIM 1: storm orb floats in the cage
    k.begin("StormOrb", anim="Float", axis="Y", amp=0.0012, freq=1.2, pivot=(0.0, -0.0915, 0.0),
            note="bob +-1.2 mm along local Y (sin 1.2 Hz); optional: Neon flicker 0.8..1.0 brightness")
    o = k.lathe(sphere_prof(-0.0915, 0.0068, 7), [0] * 7, n=10, rzk=0.714, hull=False, glow=True)
    k.glow.remove(o); k.gems.append(o)
    k.end()
    # ---- ANIM 2: two crossed gyro rings spin around the orb
    k.begin("StormRings", anim="Spin", axis="Y", speed=240, pivot=(0.0, -0.0915, 0.0),
            note="spin about local Y (handle axis) 240 deg/s; rings are tilted +-35 deg so they read as a gyroscope")
    for sgn in (1, -1):
        r = k.ring(0, 0, 0.0124, 0.0110, 0.0008, 0.0, n=24, ink=False, glow=True, hull=False)
        r.data.transform(Matrix.Translation((0, -0.0915, 0)) @ Matrix.Diagonal((1, 1, 1 / FAT, 1)) @ Matrix.Rotation(math.radians(35 * sgn), 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'X'))
    k.end()
    return finishT(k, stdfx(ue, {"EnergyA": (zp[0][0], zp[0][1], FZ + 0.0010), "EnergyB": (zp[-1][0], zp[-1][1], FZ + 0.0010), "Orb": (0, -0.0915)}))

# ===================== 5. PROWLER — tiger-striped blade with glowing claw slashes, claw guard + fur ruff, fang charm =====================
def build_prowl():
    k = KitT("Tactical_Prowler", "prowl")
    ue, us, Tt = mk_ue(w=0.0150, belly=0.0040, tb=0.72), mk_us(tc=0.62, p=1.4), mk_Tt(TH)
    tblade(k, ue, us, Tt, face=RED, spine=BRASS, sedge=GUN, edge=STEEL)
    for i, (t, fr) in enumerate(((0.08, 0.80), (0.155, 0.55), (0.23, 0.86), (0.305, 0.50))):
        lo, hi = tface(ue(t), us(t)); y = Yt(t); L = (hi - lo) * fr
        k.plate(ccw([(lo + 0.0003, y - 0.0040), (lo + 0.0003, y + 0.0040), (lo + L * 0.35, y + 0.0062), (lo + L * 0.62, y + 0.0040),
                     (lo + L, y + 0.0078), (lo + L * 0.66, y - 0.0004), (lo + L * 0.30, y - 0.0012)]), FZ, 0.0004, 0.0003, GUN)
        if i % 2 == 1:
            k.plate(ccw([(hi - 0.0003, y + 0.0052), (hi - 0.0003, y + 0.0104), (hi - (hi - lo) * 0.38, y + 0.0100)]), FZ, 0.0004, 0.0003, GUN)
    for j in range(3):          # three glowing claw slashes
        x0 = -0.0074 + j * 0.0050
        sp = [(x0, Yt(0.38) + j * 0.005), (x0 + 0.0040, Yt(0.46) + j * 0.005), (x0 + 0.0068, Yt(0.55) + j * 0.005)]
        k.plate(band(sp, [0.0012, 0.0044, 0.0012]), FZ, 0.0004, 0.0002, GUN)
        k.plate(band(sp, [0.0005, 0.0024, 0.0005]), FZ + 0.0004, 0.0005, 0.0, GUN, ink=False, glow=True)
    # ---- tiger paw gripping the blade root: striped fur, cream pads + jade pad gem, 3 hooked claws; mane tufts on the spine side
    for pts, ws in (([(-0.0110, 0.0300), (-0.0230, 0.0260), (-0.0350, 0.0280)], [0.0110, 0.0066, 0.0008]),
                    ([(-0.0140, 0.0190), (-0.0270, 0.0110), (-0.0380, 0.0080)], [0.0120, 0.0070, 0.0008]),
                    ([(-0.0120, 0.0080), (-0.0220, -0.0030), (-0.0300, -0.0100)], [0.0100, 0.0060, 0.0008])):
        k.bandslab(pts, ws, 0.0050, 0.0007, RED)
        k.plate(band(pts[1:], [ws[1] * 0.9, 0.0008]), 0.0050, 0.0004, 0.0003, GUN)
    paw = cloud_poly(0.0020, 0.0195, [(0.0000, 0.0190, 0.0125), (-0.0090, 0.0130, 0.0090), (-0.0080, 0.0270, 0.0080),
                                     (0.0130, 0.0300, 0.0068), (0.0175, 0.0200, 0.0068), (0.0145, 0.0095, 0.0064)], 40)
    k.slab(paw, 0.0062, 0.0009, RED)
    for (a, b, c) in (((-0.0120, 0.0230), (-0.0040, 0.0250), (-0.0015, 0.0275)), ((-0.0125, 0.0140), (-0.0050, 0.0130), (-0.0020, 0.0110)),
                      ((-0.0060, 0.0300), (0.0000, 0.0320), (0.0040, 0.0340))):
        k.plate(ccw([a, (b[0], b[1] + 0.0016), c, (b[0], b[1] - 0.0016)]), 0.0062, 0.0004, 0.0003, GUN)
    k.plate(circle(0.0030, 0.0185, 0.0066, 14, sx=1.1), 0.0062, 0.0004, 0.0003, BLUE)
    for (x, y) in ((0.0130, 0.0300), (0.0175, 0.0200), (0.0145, 0.0095)):
        k.plate(circle(x, y, 0.0032, 10), 0.0062, 0.0004, 0.0003, BLUE)
    k.gem(0.0030, 0.0185, 0.0044, 0.0066, h=0.0022, n=10, sx=1.1, bezel=None)
    for pts, h in (([(0.0150, 0.0335), (0.0200, 0.0420), (0.0218, 0.0505), (0.0196, 0.0580)], 0.0050),
                   ([(0.0215, 0.0225), (0.0290, 0.0290), (0.0328, 0.0375), (0.0316, 0.0450)], 0.0048),
                   ([(0.0185, 0.0085), (0.0270, 0.0090), (0.0332, 0.0145), (0.0350, 0.0220)], 0.0046)):
        k.bandslab(pts, [0.0080, 0.0062, 0.0036, 0.0006], h, 0.0007, WHITE)
        k.plate(band(pts[:2], [0.0072, 0.0060]), h, 0.0004, 0.0003, GUN)
    # ---- grip: leather core, orange wraps with black tiger bands
    k.tube(-0.0760, 0.0100, 0.0102, 0.0084, WRAP, n=10, ink=False)
    y = -0.0735
    for i in range(6):
        k.tube(y, y + 0.0098, 0.0122, 0.0102, RED, n=8, ch=0.0008, tilt=(0.32 if i % 2 == 0 else -0.26))
        y += 0.0098 + 0.0006
        if i < 5:
            k.tube(y - 0.0010, y + 0.0030, 0.0126, 0.0106, GUN, n=8, ink=False, tilt=(-0.30 if i % 2 == 0 else 0.30))
            y += 0.0030
    k.tube(0.0040, 0.0110, 0.0126, 0.0106, BRASS, n=10, ch=0.0007)
    k.tube(-0.0830, -0.0755, 0.0122, 0.0102, BRASS, n=10, ch=0.0007)
    k.lathe([(-0.0830, 0.0090), (-0.0870, 0.0062), (-0.0930, 0.0012)], [WHITE, WHITE], n=8, rzk=0.72)
    k.bandslab([(-0.0080, -0.0830), (-0.0140, -0.0890), (-0.0160, -0.0960), (-0.0145, -0.1020)], [0.0080, 0.0060, 0.0034, 0.0006], 0.0042, 0.0006, WHITE)
    k.ring(0.0108, -0.0868, 0.0040, 0.0022, 0.0022, 0.0005, BRASS, n=10)
    # ---- ANIM: fang charm swings from the lanyard ring
    k.begin("FangCharm", anim="Sway", axis="Z", amp=14, freq=1.4, pivot=(0.0118, -0.0905, 0.0),
            note="pendulum: +-14 deg about local Z, 1.4 Hz (damped sin); optional extra kick on throw")
    k.bandslab([(0.0118, -0.0912), (0.0127, -0.0985), (0.0134, -0.1045)], [0.0016, 0.0016, 0.0016], 0.0012, 0.0004, WRAP)
    k.slab(circle(0.0134, -0.1062, 0.0028, 10), 0.0026, 0.0005, BRASS)
    k.gem(0.0134, -0.1062, 0.0019, 0.0026, h=0.0010, n=8, bezel=None)
    for pts in ([(0.0134, -0.1088), (0.0139, -0.1150), (0.0131, -0.1225)], [(0.0118, -0.1085), (0.0090, -0.1138), (0.0072, -0.1186)],
                [(0.0150, -0.1085), (0.0180, -0.1138), (0.0200, -0.1186)]):
        k.bandslab(pts, [0.0040, 0.0028, 0.0006], 0.0022, 0.0005, WHITE)
    k.end()
    return finishT(k, stdfx(ue, {"EnergyA": (-0.0050, Yt(0.43), FZ + 0.0010), "EnergyB": (0.0040, Yt(0.55), FZ + 0.0010)}))

BUILDERS = {"Tactical_Viper": build_viper, "Tactical_Frostbite": build_frost, "Tactical_Clockwork": build_clock,
            "Tactical_Stormcaller": build_storm, "Tactical_Prowler": build_prowl}
NAMES = {"Tactical_Viper": "1_viper", "Tactical_Frostbite": "2_frostbite", "Tactical_Clockwork": "3_clockwork",
         "Tactical_Stormcaller": "4_stormcaller", "Tactical_Prowler": "5_prowler"}
