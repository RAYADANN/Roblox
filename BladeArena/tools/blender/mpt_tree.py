# BladeArena — Tanto v3 masterpiece «Yolka / Ёлка» (concept 3 -> final). exec() after tk2_run.py + mpt_lib.py.
# Idea: the blade IS a Christmas tree — 4 soft rounded fir tiers with snow caps, hanging baubles, a candy cane and a two-colour
# glowing garland; a big glowing gold star is the point; the guard is a big red bauble with a spinning glowing star emblem
# between holly leaves and berries; grip = trunk wrapped in red ribbon; pommel = a gift box with a gold bow.
# Moving parts: Star (Spin about the blade axis), Core (bauble emblem Spin Z), GarlandA / GarlandB (Pulse, alternating = running lights).
# Units m, +Y = tip, +X = bottom in the side view, Z = thickness (x FAT=1.4 in finishT).
import bpy, math, json
from mathutils import Vector, Matrix
TAG = "Tree"; SK = "tree_mp"
GLOW_COL.update({"treegold": ("#FFC83A", "#FFFBE0"), "treered": ("#FF2440", "#FFE0E4")})
SKINS[SK] = dict(glow="treegold", gem="treered", rim="#E8FFE0", pal={
    "NAVY":  ("#011E0C", "#045426", "#0C8C36", "#7CE08C"),   # fir dark
    "WRAP":  ("#03401A", "#0E9634", "#36D056", "#C0FFB8"),   # fir light
    "WHITE": ("#6A84C8", "#DCEAFF", "#FFFFFF", "#FFFFFF"),   # snow
    "RED":   ("#5A0412", "#E0142E", "#FF5A5A", "#FFD8D0"),   # red baubles, gift, ribbon
    "BRASS": ("#7A3E00", "#E8A418", "#FFDC58", "#FFFBD8"),   # gold
    "BLUE":  ("#062A8A", "#1A6AF0", "#5AB4FF", "#E0F4FF"),   # blue baubles
    "STEEL": ("#3A0A7A", "#9A30F0", "#C880FF", "#F4E8FF"),   # violet baubles
    "GUN":   ("#1C0A04", "#4C220E", "#82441C", "#D8A878")})  # trunk bark
MP = dict(GC=0.0180, BR=0.0190, SC=0.1920, SR=0.0235, TIERS=[(0.034, 0.100, 0.0335), (0.071, 0.132, 0.0275), (0.105, 0.162, 0.0215), (0.137, 0.188, 0.0158)],
          HT=[0.0056, 0.0061, 0.0066, 0.0071], RC=0.0095, snow=True, BRR=0.0205)
PROBE = {}

def tier_outline(yb, ya, w, rc):
    """rounded fir tier: soft convex flank -> big drooping round lobe -> scalloped skirt back to the axis (no tooth corners)."""
    R = bez((0.0, ya), (w * 0.28, ya - (ya - yb) * 0.25), (w * 0.86, yb + (ya - yb) * 0.30), (w, yb + 0.0020), 5)
    C = arc(w - rc, yb + 0.0020, rc, 0.0, -math.radians(115), 4)[1:]
    e = C[-1]
    B = bez(e, (w * 0.42, yb - 0.0010), (w * 0.16, yb + 0.0100), (0.0, yb + 0.0140), 4)[1:-1]
    right = R + C + B
    left = [(-x, y) for (x, y) in right[::-1]][:-1]
    return ccw(right + [(0.0, yb + 0.0140)] + left), (R, C)

def dome(k, x, y, z, r, mat, n=8, rings=4, rzk=0.85):
    s0 = snap(k); sphere(k, y, r, n=n, rings=3, cx=x, mat=mat, rzk=rzk)
    for o in k.parts[s0[0]:]:
        if o in k.hull: k.hull.remove(o)
    xform_since(k, s0, Matrix.Translation((0, 0, z)))

def build_tree():
    k = KitTK2(TAG, SK)
    GC, BR, SC, SR = MP["GC"], MP["BR"], MP["SC"], MP["SR"]
    TI, HT, RC = MP["TIERS"], MP["HT"], MP["RC"]
    # ================= TREE TIERS (rounded, puffy, two-tone fir, snow caps)
    outl = []
    for i, ((yb, ya, w), h) in enumerate(zip(TI, HT)):
        poly, right = tier_outline(yb, ya, w, RC); outl.append((poly, right))
        puff(k, poly, h, NAVY, d=(0.0020, 0.0007))
        inner = inset(poly, 0.0036)
        decal(k, inner, h + 0.0002, WRAP)
        if MP["snow"]:
            Rr, Cc = right
            rim = Rr[3:] + Cc
            for sg in (1, -1):
                pts = [(sg * x, y) for (x, y) in rim]
                decal(k, band(pts, [0.0020, 0.0028, 0.0036, 0.0042, 0.0046, 0.0040, 0.0026][:len(pts)] + [0.0024] * max(0, len(pts) - 7)), h + 0.0004, WHITE)
                ex, ey = Cc[1]
                decal(k, ell(sg * (ex - 0.0016), ey + 0.0004, 0.0028, 0.0022, 0.0, 7), h + 0.0005, WHITE)
    # corner baubles on the silhouette (hang below each rounded lobe)
    cols = [RED, BLUE, STEEL, RED, BLUE, RED, STEEL, BLUE]
    j = 0
    for i, (yb, ya, w) in enumerate(TI):
        for s in (1, -1):
            r = 0.0062 - 0.0004 * i
            bx_, by_ = s * (w + r * 0.55), yb - 0.0015
            if i == 0:                                              # golden bells on the lowest tier
                yt = yb + 0.0030; bx_ = s * (w + 0.0030)
                k.lathe([(yt + 0.0012, 0.0001), (yt, 0.0020), (yt - 0.0030, 0.0032), (yt - 0.0062, 0.0044), (yt - 0.0088, 0.0062), (yt - 0.0096, 0.0064)],
                        [BRASS] * 5, n=8, cx=bx_, rzk=0.80)
                sphere(k, yt - 0.0100, 0.0018, n=6, rings=3, cx=bx_, mat=BRASS, rzk=1.0)
            else:
                sphere(k, by_, r, n=8, rings=4, cx=bx_, mat=cols[j % len(cols)], rzk=0.80)
                k.lathe([(by_ + r - 0.0010, 0.0022), (by_ + r + 0.0018, 0.0022)], [BRASS], n=6, cx=bx_, hull=False)
            j += 1
    # ================= GARLAND (gold bead strand; bulbs alternate gold / red and run)
    sw = [((-0.026, 0.039), (-0.006, 0.040), (0.010, 0.054), (0.022, 0.067)),
          ((-0.020, 0.076), (-0.004, 0.080), (0.008, 0.090), (0.017, 0.101)),
          ((-0.015, 0.110), (-0.003, 0.114), (0.005, 0.122), (0.012, 0.131)),
          ((-0.010, 0.142), (-0.002, 0.146), (0.004, 0.152), (0.008, 0.160))]
    bulbs = []
    for i, cps in enumerate(sw):
        pts = bez(*cps, 9)
        k.ribbon(pts, 0.0015, HT[i] + 0.0004, 0.0005, BRASS, ink=True)
        nb = 4 if i < 2 else 3
        for q in range(nb):
            f = (q + 0.5) / nb; p = pts[min(8, int(round(f * 8)))]
            bulbs.append((p[0] + 0.0020, p[1], HT[i] + 0.0008, len(bulbs) % 2))
    for g, nm in ((0, "GarlandA"), (1, "GarlandB")):
        k.begin(nm, anim="Pulse", amp=0.18, freq=2.0, pivot=(0.0, 0.100, 0.0),
                note=("garland bulbs (gold) blink: scale +-18% + Neon brightness 0.35<->1.0, 2 Hz; " if g == 0 else
                      "garland bulbs (red) blink in ANTI-phase to GarlandA (offset 0.25 s) -> lights run along the strand; ") + "x2 speed on kill")
        for (x, y, z, gg) in bulbs:
            if gg != g: continue
            ob = decal(k, ell(x, y, 0.0034, 0.0025, 0.6, 7), z + 0.0004, BLUE, glow=True)
            if g == 1: to_gem(k, ob)
        k.end()
    # ================= STAR on the top (Spin about the blade axis; front point = Tip)
    k.begin("Star", anim="Spin", axis="Y", speed=90, pivot=(0.0, SC, 0.0),
            note="gold star on the treetop turns about the blade axis (local Y) 90 deg/s; front point stays on the axis (= Tip); x4 + flash on kill")
    k.slab(star_poly(0.0, SC, [SR] * 5, SR * 0.46, a0=math.pi / 2), 0.0042, 0.0009, BRASS)
    k.slab(star_poly(0.0, SC, [SR * 0.74] * 5, SR * 0.34, a0=math.pi / 2), 0.0054, 0.0, BLUE, hull=False, glow=True, ink=False)
    to_gem(k, k.slab(circle(0.0, SC, 0.0040, 10), 0.0062, 0.0, BLUE, hull=False, glow=True, ink=False))
    k.end()
    # ================= GUARD: big red bauble + spinning glowing star emblem + holly & berries
    BR = MP['BRR']; sphere(k, GC, BR, n=14, rings=7, mat=RED, rzk=0.72)
    k.lathe([(GC - BR - 0.0050, 0.0062), (GC - BR - 0.0010, 0.0072), (GC - BR + 0.0030, 0.0068), (GC - BR + 0.0045, 0.0040)], [INK, BRASS, INK], n=12)
    k.ring(0.0, GC - BR - 0.0050, 0.0040, 0.0022, 0.0018, 0.0004, BRASS, n=12)
    k.begin("Core", anim="Spin", axis="Z", speed=45, pivot=(0.0, GC, 0.0),
            note="glowing star emblem on the bauble turns 45 deg/s about local Z (both faces); pulse x1.15 on kill")
    k.slab(star_poly(0.0, GC, [0.0140] * 5, 0.0062, a0=math.pi / 2), 0.0156, 0.0009, BRASS)
    k.slab(star_poly(0.0, GC, [0.0106] * 5, 0.0048, a0=math.pi / 2), 0.0166, 0.0, BLUE, hull=False, glow=True, ink=False)
    k.end()
    for s in (1, -1):
        for (b_, t_, W_, bend) in (((s * 0.0160, GC - 0.0010), (s * 0.0420, GC - 0.0090), 0.0105, 0.10), ((s * 0.0150, GC - 0.0060), (s * 0.0320, GC - 0.0250), 0.0095, -0.10)):
            poly, mid = leaf_poly(b_, t_, W_, bend=bend * s, n=5)
            k.slab(poly, 0.0022, 0.0006, WRAP)
            k.ribbon(mid[1:-1], 0.0008, 0.0022, 0.0003, NAVY)
        for (dx, dy) in ((0.0205, 0.0020), (0.0215, -0.0035), (0.0250, 0.0000)):
            sphere(k, GC + dy, 0.0032, n=6, rings=3, cx=s * dx, gem=True, rzk=1.1)
    # ================= TRUNK GRIP + GIFT POMMEL
    grip_core(k, GUN)
    k.helix(-0.1020, -0.0110, 3.0, 0.0094, 0.0070, 0.0022, a0=0.0, mats=[RED] * 4, n=4, spt=7)
    for (y0_, y1_) in ((-0.1110, -0.1040), (-0.0090, -0.0010)):
        k.tube(y0_, y1_, 0.0106, 0.0080, BRASS, n=10, ch=0.0007)
    k.slab(rrect(-0.0128, -0.1335, 0.0128, -0.1110, 0.0016), 0.0092, 0.0009, RED)
    k.plate(rrect(-0.0024, -0.1335, 0.0024, -0.1110, 0.0005), 0.0092, 0.0005, 0.0004, BRASS)
    k.slab(rrect(-0.0132, -0.1236, 0.0132, -0.1208, 0.0005), 0.0097, 0.0005, BRASS)
    for s in (1, -1):
        k.slab(leaf_poly((0.0, -0.1335), (s * 0.0105, -0.1405), 0.0072, n=5)[0], 0.0030, 0.0006, BRASS)
    k.slab(circle(0.0, -0.1345, 0.0028, 8), 0.0036, 0.0006, BRASS)
    tip = (0.0, SC + SR)
    fx = {"Aura": (0, -0.040), "EdgeA": (TI[0][2] * 0.8, 0.060), "EdgeB": tip, "EdgeC": (-TI[0][2] * 0.8, 0.060),
          "EnergyA": (0.0, 0.070, HT[0] + 0.001), "EnergyB": (0.0, 0.150, HT[3] + 0.001), "Spark": tip,
          "Star": (0.0, SC, 0.006), "Bauble": (0.0, GC, 0.014), "Garland": (0.0, 0.100, HT[1] + 0.001), "Gift": (0.0, -0.122, 0.0)}
    body = finishT(k, fx, grip=GRIP_MT, tip=tip, trail_y=TRAIL_MT)
    PROBE["tip_pre"] = list(tip)
    return body

BUILDERS[TAG] = build_tree; NAMES[TAG] = "tree"
