# v4 final A — Dragon (base M v5) skins: Sakura, Firework, Zombie Hand.
# Units m, pre-shift coords: +Y = tip, +X = edge = screen DOWN in the side view (screen up = -X), Z = thickness (x FAT at finish).
# Dragon M v5 anchors: Grip (0,-0.030), Trail y -0.140, Tip (0,0.200); handle -0.088..0.004, collar 0.002..0.010, guard centre ~0.034.
# FP fingers: off-axis guard parts stay in front of y ~ 0.014.
import bpy, math
from mathutils import Vector, Matrix
from shapely.affinity import rotate as _srot, translate as _str

def petal_geom(L=0.030, W=0.0105, notch=0.0040):
    g = S_union([S_poly([(0.0, 0.0024), (0.012, W * 0.95), (0.012, -W * 0.95), (0.0, -0.0024)]), S_circle(L - W, 0.0, W)])
    nt = S_poly([(L + 0.002, notch * 0.9), (L - notch, 0.0), (L + 0.002, -notch * 0.9)])
    return g.difference(nt)
def flower_geom(R=0.030, W=0.0105, rot=18.0, notch=0.0040):
    return S_union([_srot(petal_geom(R, W, notch), rot + 72 * i, origin=(0, 0)) for i in range(5)])

GLOW_COL.update({"sakuraglow": ("#FF5AB0", "#FFF0F8"), "pollen": ("#FFD23A", "#FFFDE6")})
SKINS.update({
 "dsakura": dict(glow="sakuraglow", gem="pollen", rim="#FFE6F2", pal={
    "RED":   ("#B03A70", "#FF7EB6", "#FFBEDC", "#FFF2F8"),    # petals
    "WHITE": ("#C8A6BC", "#FFF6FA", "#FFFFFF", "#FFFFFF"),
    "BRASS": ("#8A5200", "#F4B820", "#FFE468", "#FFFDE4"),
    "GUN":   ("#1E0C06", "#4A2614", "#7A4628", "#C09070"),    # branch wood
    "WRAP":  ("#2A140A", "#5E3420", "#8E5C3C", "#D4A484"),    # bark
    "NAVY":  ("#C04A88", "#FF9CCA", "#FFD2E8", "#FFFFFF"),    # blade face, ramped pink -> white
    "STEEL": ("#D088B0", "#FFEEF8", "#FFFFFF", "#FFFFFF"),
    "BLUE":  ("#A0105A", "#FF3C9A", "#FF8AC4", "#FFE0F0"),    # hot-pink ridge / petal hearts
    "MINT":  ("#0A4A1A", "#2A9A3A", "#6AD870", "#E0FFE0")}),
})
# ===================== 1. SAKURA — spring cherry-blossom dagger: a huge five-petal sakura flower is the guard (glowing golden heart,
# hot-pink petal hearts), the blade fades pink -> white with a glowing edge and glowing petal inlays, the grip is a cherry branch with
# buds, the pommel is a small bouquet; loose petals drift around the blade. For girls (and everyone). =====================
DS = dict(TIP=0.202, FY=0.050)
def build_sakura():
    k = KitF("Dragon_Sakura", "dsakura")
    TIP = (0.0, DS["TIP"]); FY = DS["FY"]
    path, W, T = dag_blade(k, TIP, face=NAVY, edge=STEEL, inlay=BLUE, y0=0.020, w0=0.0140, wmid=0.0125)
    face_decal(k, path, [0.24 + 0.74 * i / 8 for i in range(9)], W, T, lambda t: W(t) * 0.70, lambda t: W(t) * 0.80, n=2, glow=True)
    face_decal(k, path, [0.24 + 0.74 * i / 8 for i in range(9)], W, T, lambda t: -W(t) * 0.80, lambda t: -W(t) * 0.70, n=2, glow=True)
    for i, t in enumerate((0.36, 0.52, 0.67, 0.80)):
        x, y = 0.0, path(t)[1]; L = 0.0150 * (1 - 0.3 * t)
        pg = S_out(_str(_srot(petal_geom(L, L * 0.30, L * 0.14), 90, origin=(0, 0)), 0.0, y - L * 0.5), 12)
        pg = ccw([(-p[0] * 0.0 + p[0], p[1]) for p in pg])
        k.plate(pg, T(t) + 0.0003, 0.0004, 0.0, WHITE, ink=False, glow=True)
    # ---- sakura flower guard
    k.begin("Flower", anim="Pulse", amp=0.07, freq=0.6, pivot=(0.0, FY, 0.0),
            note="the blossom 'breathes' open / closed: scale 1 -> 1.07, 0.6 Hz; golden heart Neon brightens on kill")
    fl = flower_geom(0.035, 0.0126, 18.0, 0.0046)
    poly = S_out(UG(0.0, FY, fl), 50, smooth=0.0006)
    H = 0.0060
    puff(k, poly, H, RED, side=RED, d=(0.0024, 0.0009))
    for i in range(5):
        a = math.radians(18 + 72 * i)
        hrt = S_out(UG(0.0, FY, _srot(petal_geom(0.018, 0.0066, 0.0), 18 + 72 * i, origin=(0, 0))), 10, smooth=0.0004)
        k.plate(hrt, H - 0.0002, 0.0005, 0.0003, BLUE)
        k.ribbon([U(0.0, FY, 0.012 * math.cos(a), 0.012 * math.sin(a)), U(0.0, FY, 0.028 * math.cos(a), 0.028 * math.sin(a))], 0.0008, H - 0.0003, 0.0004, WHITE)
        for j in (-1, 1):
            b = a + j * 0.22
            k.ribbon([U(0.0, FY, 0.006 * math.cos(b), 0.006 * math.sin(b)), U(0.0, FY, 0.0115 * math.cos(b), 0.0115 * math.sin(b))], 0.0006, H + 0.0002, 0.0003, BRASS)
            bx, by = U(0.0, FY, 0.0122 * math.cos(b), 0.0122 * math.sin(b)); k.disc(bx, by, 0.0008, H + 0.0003, 0.0004, 0.0, BRASS, n=6, ink=False)
    k.disc(0.0, FY, 0.0062, H - 0.0002, 0.0006, 0.0003, BRASS, n=12)
    gemshape(k, circle(0.0, FY, 0.0048, 12), H + 0.0002, 0.0018, 0.0020)
    k.end()
    # ---- collar + cherry-branch grip with buds
    collar(k, 0.000, 0.012, 0.0112, GUN, glow=False)
    k.lathe([(0.010, 0.0100), (0.016, 0.0090), (0.024, 0.0070), (0.030, 0.0064)], [GUN, GUN, GUN], n=10, rzk=0.9)
    prof = [(-0.0900, 0.0102), (-0.0780, 0.0108), (-0.0620, 0.0100), (-0.0450, 0.0110), (-0.0300, 0.0104), (-0.0150, 0.0112), (0.0020, 0.0106)]
    k.lathe(prof, [WRAP] * 6, n=10, rzk=0.88)
    for (y, ph) in ((-0.0800, 0.3), (-0.0560, 1.9), (-0.0330, 0.9), (-0.0100, 2.6)):
        k.tube(y - 0.0012, y + 0.0012, 0.0114, 0.0102, GUN, n=10, ch=0.0004, hull=False, tilt=0.25 * math.sin(ph))
    for (y, s, r) in ((-0.0700, -1, 0.0030), (-0.0840, 1, 0.0028)):
        k.tube(y - 0.0026, y + 0.0026, 0.0026, 0.0022, GUN, n=8, ch=0.0004, cx=s * 0.0108)
        zball(k, s * 0.0132, y, 0.0, r, RED, n=8, rings=4)
    # ---- pommel: bouquet of three small blossoms with leaves
    collar(k, -0.0960, -0.0880, 0.0110, GUN, glow=False)
    for (lx, ly, a) in ((-0.0110, -0.1000, -2.3), (0.0110, -0.1005, -0.85)):
        lf = S_out(_str(_srot(S_poly([(0.0, 0.0), (0.007, 0.0045), (0.016, 0.0), (0.007, -0.0045)]).buffer(0.0012, 4), math.degrees(a), origin=(0, 0)), lx, ly), 12)
        k.slab(lf, 0.0026, 0.0006, MINT)
        k.ribbon([(lx, ly), (lx + 0.010 * math.cos(a), ly + 0.010 * math.sin(a))], 0.0007, 0.0026, 0.0003, GUN)
    BY_ = -0.1085
    g = _str(flower_geom(0.0150, 0.0058, 0.0, 0.0022), 0.0, BY_)
    puff(k, S_out(g, 28, smooth=0.0003), 0.0050, RED, side=RED, d=(0.0018, 0.0006))
    k.disc(0.0, BY_, 0.0042, 0.0049, 0.0006, 0.0003, BRASS, n=10)
    gemshape(k, circle(0.0, BY_, 0.0030, 8), 0.0053, 0.0010, 0.0012)
    for (x, y) in ((-0.0105, -0.0925), (0.0105, -0.0930)):
        zball(k, x, y, 0.0, 0.0036, RED, n=8, rings=4)
    # ---- drifting petals
    k.begin("Petals", anim="Orbit", axis="Y", speed=60, pivot=(0.0, 0.110, 0.0),
            note="4 loose petals drift around the blade about local Y 60 deg/s (add a slow tumble); a petal burst on kill")
    for i, (a, yy, sc) in enumerate(((0.6, 0.090, 1.0), (2.2, 0.120, 0.85), (3.8, 0.150, 0.95), (5.3, 0.104, 0.8))):
        s0 = snap(k)
        pg = S_out(_str(_srot(petal_geom(0.0100 * sc, 0.0040 * sc, 0.0016 * sc), 70 + 40 * i, origin=(0, 0)), 0.0, yy), 9)
        k.slab(pg, 0.0011, 0.0004, RED)
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), a) @ Matrix.Translation((-0.033, 0.0, 0.0)))
    k.end()
    fx = bfx(TIP, FY, (0, 0.080, 0.0044), (0, 0.170, 0.0030), ew=0.013, ey=0.110,
             extra={"Flower": (0.0, FY, 0.0062), "Bouquet": (0.0, -0.106, 0.005)})
    body = finishM(k, fx, TIP)
    ramp_tweak("dsakura", "NAVY", 0.040, TIP[1], [(0.0, "#FFFFFF"), (0.65, "#FFE8F2"), (1.0, "#FFF8FC")], gy=GYM,
               scr=("#FFFFFF", 0.65, 0.35))
    return body
BUILDERS["Dragon_Sakura"] = build_sakura; NAMES["Dragon_Sakura"] = "d1_sakura"

FWK = ("fw1", "fw2", "fw3", "fw4", "fw5", "fw6")
GLOW_COL.update({"sparkgold": ("#FFC83A", "#FFFBE6"), "burstcore": ("#FFF0B0", "#FFFFFF"),
                 "fw1": ("#FF2A4A", "#FFE0E6"), "fw2": ("#FF8A1E", "#FFF0DC"), "fw3": ("#FFE01E", "#FFFDE0"),
                 "fw4": ("#3AFF5A", "#E6FFEA"), "fw5": ("#2EE0FF", "#E0FCFF"), "fw6": ("#FF3CE0", "#FFE6FA")})
SKINS.update({
 "dfirework": dict(glow="sparkgold", gem="burstcore", rim="#FFF0C8", pal={
    "BRASS": ("#7A4200", "#F0B020", "#FFE060", "#FFFCE0"),
    "STEEL": ("#B08A30", "#FFF0B0", "#FFFFF0", "#FFFFFF"),    # sparkler edge
    "NAVY":  ("#7A3000", "#F08A10", "#FFC850", "#FFF4D0"),    # gold-orange blade face
    "RED":   ("#4A0410", "#D0102A", "#FF4448", "#FFC8C0"),    # firecracker
    "WRAP":  ("#5A0A14", "#E0283A", "#FF6060", "#FFD0C8"),
    "BLUE":  ("#08206A", "#1A50D0", "#5A9AFF", "#D8E8FF"),
    "GUN":   ("#140C08", "#3A2A1C", "#6A5040", "#C0A890"),
    "WHITE": ("#A89A80", "#FFF8EC", "#FFFFFF", "#FFFFFF"),
    "VIOL":  ("#2A0A5A", "#6A2AD0", "#AE70FF", "#ECDCFF")}),
})
# ===================== 2. FIREWORK — New-Year firework dagger: the guard is an exploding firework burst (12 rays in 6 Neon colours with
# star sparks), the blade is a golden sparkler with a glowing core, the grip is a red firecracker with gold bands and blue stars, the pommel
# is a lit fuse with a spark; sparks fly around the blade. Ray colours = separate Neon meshes (Glow_fw1..6) for colour waves. =====================
DF = dict(TIP=0.204, BY=0.036)
def build_firework():
    k = KitF("Dragon_Firework", "dfirework")
    TIP = (0.0, DF["TIP"]); BY = DF["BY"]
    path, W, T = dag_blade(k, TIP, face=NAVY, edge=STEEL, inlay=RED, y0=0.020, w0=0.0130, wmid=0.0118)
    k.gline(path, [0.12, 0.25, 0.4, 0.55, 0.7, 0.84, 0.94], lambda t: 0.0012, lambda t: T(t) + 0.0006 * (1 - t))
    for (t, uf, r) in ((0.34, 0.55, 0.0040), (0.50, -0.55, 0.0036), (0.66, 0.50, 0.0030), (0.80, -0.45, 0.0024)):
        x, y = W(t) * uf, path(t)[1]
        k.plate(star_poly(x, y, [r] * 4, r * 0.28, math.pi / 4), face_z(W(t), T(t), x) - 0.0002, 0.0005, 0.0, WHITE, ink=False)
    # ---- firework burst guard
    k.slab(star_poly(0.0, BY, [0.0150, 0.0110] * 4, 0.0080, 0.0), 0.0062, 0.0009, BRASS)
    k.ring(0.0, BY, 0.0108, 0.0082, 0.0066, 0.0006, RED, n=16)
    k.begin("Burst", anim="Pulse", amp=0.10, freq=1.4, pivot=(0.0, BY, 0.0),
            note="burst rays flash outward in waves: scale 1 -> 1.10, 1.4 Hz; code can cycle Glow_fw1..6 brightness for a colour wave; big flash on kill")
    angs = [30, 54, 78, 100, 122, 146]
    for s in (1, -1):
        for i, a in enumerate(angs):
            ar = math.radians(a) * s; L = (0.042 if i % 2 == 0 else 0.032) - (0.005 if a > 130 else 0.0)
            d = Vector((math.cos(ar), math.sin(ar))); n_ = Vector((-d.y, d.x))
            ray = [d * 0.010 + n_ * 0.0032, d * (L - 0.005) + n_ * 0.0017, d * (L - 0.002), d * (L - 0.005) - n_ * 0.0017, d * 0.010 - n_ * 0.0032]
            key = FWK[(i + (0 if s > 0 else 3)) % 6]
            k.gc(key)
            k.slab(ccw([U(0.0, BY, p.x, p.y) for p in ray]), 0.0030, 0.0, WHITE, ink=False, glow=True, hull=False)
            sx, sy = U(0.0, BY, *(d * L)); r = 0.0054 if i % 2 == 0 else 0.0042
            k.slab(star_poly(sx, sy, [r] * 4, r * 0.30, ar), 0.0024, 0.0, WHITE, ink=False, glow=True, hull=False)
            k.gc("")
    for i in range(9):
        ar = math.radians(-120 + i * 30); d = Vector((math.cos(ar), math.sin(ar)))
        if abs(i * 30 - 120) > 125: continue
        pp = [U(0.0, BY, *(d * 0.012 + Vector((-d.y, d.x)) * 0.0016)), U(0.0, BY, *(d * 0.020)), U(0.0, BY, *(d * 0.012 - Vector((-d.y, d.x)) * 0.0016))]
        k.slab(ccw(pp), 0.0036, 0.0, WHITE, ink=False, glow=True, hull=False)
    k.end()
    gemshape(k, circle(0.0, BY, 0.0070, 12), 0.0060, 0.0028, 0.0030)
    # ---- collar + firecracker grip
    collar(k, -0.002, 0.012, 0.0122, BRASS, glow=False)
    k.lathe([(0.010, 0.0100), (0.020, 0.0090), (0.030, 0.0080)], [RED, RED], n=10, rzk=0.9)
    k.tube(-0.0880, 0.0010, 0.0118, 0.0110, RED, n=14, ch=0.0008)
    for y in (-0.0820, -0.0440, -0.0060):
        k.tube(y - 0.0030, y + 0.0030, 0.0124, 0.0116, BRASS, n=14, ch=0.0006)
    for (y, a0) in ((-0.0630, 0.0), (-0.0250, 0.5)):
        k.plate(star_poly(0.0, y, [0.0062] * 5, 0.0026, math.pi + a0), 0.0110, 0.0006, 0.0003, BLUE)
        for s in (1, -1):
            k.plate(star_poly(s * 0.0082, y + 0.008, [0.0028] * 5, 0.0012, math.pi), 0.0080, 0.0005, 0.0002, WHITE, ink=False)
    # ---- pommel: fuse cap + curly lit fuse
    k.tube(-0.0960, -0.0870, 0.0110, 0.0102, BRASS, n=12, ch=0.0008)
    k.disc(0.0, -0.0965, 0.0060, 0.0, 0.0030, 0.0006, GUN, n=10) if False else None
    fz = [(0.0, -0.0950), (-0.0030, -0.1030), (-0.0080, -0.1080), (-0.0100, -0.1150), (-0.0060, -0.1210), (-0.0010, -0.1230)]
    tubeXY(k, smooth_open(fz, 2), 0.0019, GUN, n=6)
    k.begin("Fuse", anim="Pulse", amp=0.30, freq=3.0, pivot=(-0.0010, -0.1260, 0.0),
            note="the lit fuse sparks: scale 0.8 -> 1.3 jitter at 3 Hz (random), spawn spark particles at FX_Fuse")
    k.slab(star_poly(-0.0010, -0.1262, [0.0075, 0.0045] * 4, 0.0020, 0.3), 0.0020, 0.0, WHITE, ink=False, glow=True, hull=False)
    k.end()
    k.begin("Sparks", anim="Orbit", axis="Y", speed=150, pivot=(0.0, 0.120, 0.0),
            note="4 coloured sparks orbit the sparkler blade about local Y 150 deg/s and twinkle")
    for i, (a, yy, r) in enumerate(((0.3, 0.090, 0.0042), (1.9, 0.118, 0.0036), (3.5, 0.144, 0.0040), (5.0, 0.170, 0.0030))):
        s0 = snap(k)
        k.gc(FWK[(i * 2) % 6]); k.slab(star_poly(0.0, yy, [r] * 4, r * 0.28, 0.0), 0.0012, 0.0, WHITE, ink=False, glow=True, hull=False); k.gc("")
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), a) @ Matrix.Translation((-0.030, 0.0, 0.0)))
    k.end()
    fx = bfx(TIP, BY, (0, 0.080, 0.0044), (0, 0.170, 0.0030), ew=0.012, ey=0.110,
             extra={"Burst": (0.0, BY, 0.0064), "Fuse": (-0.0010, -0.1262, 0.0)})
    body = finishM(k, fx, TIP)
    ramp_tweak("dfirework", "NAVY", 0.020, TIP[1], [(0.0, "#FFE8C8"), (1.0, "#FFFFFF")], gy=GYM, scr=("#FFF6C0", 0.5, 0.5))
    return body
BUILDERS["Dragon_Firework"] = build_firework; NAMES["Dragon_Firework"] = "d2_firework"

GLOW_COL.update({"slime": ("#7CFF1E", "#F0FFD8"), "slimedrop": ("#B8FF3A", "#FFFFF0")})
SKINS.update({
 "dzombie": dict(glow="slime", gem="slimedrop", rim="#E0FFC8", pal={
    "MINT":  ("#123A0A", "#4E9A30", "#92DA66", "#E6FFD0"),    # zombie skin
    "VIOL":  ("#1A0632", "#46187E", "#8448D6", "#DEC8FF"),    # torn sleeve
    "STEEL": ("#3A4448", "#8A9A9E", "#D0DCDC", "#FFFFFF"),
    "NAVY":  ("#141A1C", "#3E4C50", "#6E8080", "#C0D0CC"),    # dull steel face
    "RED":   ("#4A1A06", "#A8481A", "#E08040", "#FFD0A0"),    # rust
    "BLUE":  ("#1A6A04", "#5ADC1E", "#AEFF5A", "#F0FFD0"),    # slime paint
    "WRAP":  ("#6A5E46", "#C8BC9A", "#EAE0C4", "#FFF8E6"),    # bandage
    "WHITE": ("#7A6E54", "#E0D6BA", "#FAF4E2", "#FFFFFF"),    # bone
    "GUN":   ("#0E0A10", "#2A2230", "#4A3E54", "#9A8EA8"),
    "BRASS": ("#4A3A20", "#8A7A50", "#C8B888", "#F4ECD0")}),
})
# ===================== 3. ZOMBIE HAND — Halloween zombie dagger: a green zombie hand bursts out of a torn purple sleeve and clenches the
# blade root (four fingers over the front face, thumb on the back); the rusty blade is coated with glowing green slime that drips; bandaged
# grip; the pommel is a cartoon bone. =====================
DZ = dict(TIP=0.204, HY=0.040)
def build_zombie():
    k = KitF("Dragon_ZombieHand", "dzombie")
    TIP = (0.0, DZ["TIP"]); HY = DZ["HY"]
    path, W, T = dag_blade(k, TIP, face=NAVY, edge=STEEL, inlay=RED, y0=0.020, w0=0.0136, wmid=0.0122)
    for i, (t, uf, r) in enumerate(((0.40, 0.35, 0.0040), (0.55, -0.20, 0.0034), (0.72, 0.30, 0.0030), (0.62, 0.55, 0.0022))):
        x, y = W(t) * uf, path(t)[1]
        blob = [(x + r * (0.75 + 0.4 * rnd(j, i)) * math.cos(2 * math.pi * j / 9), y + r * 1.4 * (0.75 + 0.4 * rnd(j, i + 7)) * math.sin(2 * math.pi * j / 9)) for j in range(9)]
        k.plate(ccw(blob), face_z(W(t), T(t), x) - 0.0003, 0.0004, 0.0002, RED, ink=False)
    # slime: glowing coat poured over the spine side with round drips running down both faces (one conformal piece per face)
    ts_ = [0.10 + 0.52 * i / 10 for i in range(11)]
    tubeXY(k, [(-W(t) + 0.0006, path(t)[1]) for t in ts_], [0.0026 + 0.0010 * math.sin(9 * t) * (1 - t) for t in ts_], WHITE, n=6, rzk=1.15, hull=False, glow=True)
    lobes = ((0.17, 0.42, 0.030), (0.28, 0.78, 0.032), (0.37, 0.30, 0.022), (0.46, 0.60, 0.028), (0.55, 0.26, 0.020))
    depth = lambda t: W(t) * (0.16 + sum(d * math.exp(-((t - c) / w) ** 2) for (c, d, w) in lobes)) * (1 if t < 0.62 else max(0.0, 1 - (t - 0.62) / 0.04))
    tsd = [0.08 + 0.58 * i / 22 for i in range(23)]
    face_decal(k, path, tsd, W, T, lambda t: -W(t) + 0.0004, lambda t: -W(t) + 0.0004 + max(0.0002, depth(t)), n=3, lift=0.0004, glow=True)
    k.begin("Drip", anim="Float", axis="X", amp=0.0030, freq=0.5, pivot=(W(0.36), path(0.36)[1], 0.0),
            note="slime drop stretches down from the edge and snaps back: translate along local +X (screen down) 0..3 mm, 0.5 Hz saw-tooth; spawn a falling drop particle at FX_Drip")
    y = path(0.36)[1]
    capsule(k, (W(0.36) - 0.0015, y, 0.0), (W(0.36) + 0.0045, y, 0.0), 0.0014, WHITE, n=5, glow=True)
    gemshape(k, ccw([(W(0.36) + 0.0045, y - 0.0028), (W(0.36) + 0.0100, y), (W(0.36) + 0.0045, y + 0.0028), (W(0.36) + 0.0030, y)]), 0.0, 0.0024, 0.0016)
    k.end()
    # ---- torn purple sleeve (cuff flares toward the blade, torn edge), wrist inside
    rings = []; nC = 12
    for (y, r) in ((0.004, 0.0118), (0.012, 0.0128), (0.020, 0.0160), (0.026, 0.0200)):
        rr = []
        for i in range(nC):
            a = 2 * math.pi * i / nC; yy = y + (0.0030 * (0.5 + 0.5 * math.sin(3 * a + 0.5)) if y > 0.025 else 0.0)
            rr.append((r * math.cos(a), yy, 0.86 * r * math.sin(a)))
        rings.append(rr)
    inner = [(0.86 * p[0], p[1] - 0.0008, 0.86 * p[2]) for p in rings[-1]]
    rings.append(inner); rings.append([(0.6 * p[0], p[1] - 0.004, 0.6 * p[2]) for p in rings[-1]])
    k.loft(rings, lambda i: VIOL, cap0=VIOL, cap1=GUN)
    k.ribbon([(-0.0140, 0.0140), (-0.0170, 0.0200)], 0.0012, 0.0118, 0.0004, GUN)
    for i in range(3):
        k.ribbon([(-0.0150 + 0.0025 * i, 0.0150 + 0.0020 * i), (-0.0130 + 0.0025 * i, 0.0160 + 0.0020 * i)], 0.0006, 0.0122, 0.0003, WRAP)
    k.plate(ccw([(0.0060, 0.0100), (0.0140, 0.0110), (0.0150, 0.0190), (0.0070, 0.0185)]), 0.0108, 0.0005, 0.0003, GUN)
    k.tube(0.0150, 0.0300, 0.0098, 0.0088, MINT, n=10, ch=0.0006)
    # ---- the zombie hand (cartoon icon in the knife plane, thick: the blade passes through it): palm on the blade root,
    # thumb up-back, four clawed fingers spread forward over both edges; stitches, veins, dark nails
    HX, HY_ = 0.0, 0.0380; HS = 1.32
    Uh = lambda u, v: U(HX, HY_, u * HS, v * HS)
    def finger(phi, L, r=0.0036, bend=-0.35):
        a0 = math.radians(phi); pts = []
        for j in range(7):
            f = j / 6; a_ = a0 + bend * f * f
            pts.append((0.0080 * math.cos(a0) + L * f * math.cos(a_), 0.0080 * math.sin(a0) + L * f * math.sin(a_)))
        pts = [(x * HS, y * HS) for (x, y) in pts]; r = r * HS
        g = S_union([S_circle(x, y, r * (1.0 - 0.25 * j / 6)) for j, (x, y) in enumerate(pts)] + [S_line(pts, r * 0.80)])
        return g, pts
    palm = S_union([S_poly([(-0.0090 * HS, -0.0085 * HS), (0.0070 * HS, -0.0100 * HS), (0.0070 * HS, 0.0100 * HS), (-0.0090 * HS, 0.0085 * HS)]).buffer(0.0030 * HS, 6), S_caps((-0.0150 * HS, 0.0), (0.0, 0.0), 0.0082 * HS)])
    th, thp = finger(112, 0.0200, 0.0042, bend=0.50)
    H = 0.0076
    puff(k, S_out(UG(HX, HY_, S_union([palm, th])), 40, smooth=0.0012), H, MINT, side=MINT, d=(0.0026, 0.0010))
    k.ribbon(smooth_open([Uh(-0.0080, 0.0060), Uh(-0.0020, 0.0010), Uh(0.0050, -0.0070)], 1), 0.0011, H - 0.0003, 0.0004, GUN)
    for i in range(4):
        f = (i + 0.5) / 4; cu, cv = -0.0080 + 0.0130 * f, 0.0060 - 0.0130 * f
        k.ribbon([Uh(cu - 0.0022, cv - 0.0018), Uh(cu + 0.0022, cv + 0.0018)], 0.0007, H - 0.0002, 0.0004, GUN)
    k.ribbon(smooth_open([Uh(-0.0130, -0.0040), Uh(-0.0060, -0.0060), Uh(0.0000, -0.0045)], 1), 0.0008, H - 0.0004, 0.0003, VIOL)
    tx, ty = thp[-1]; k.plate(S_out(UG(HX, HY_, S_circle(tx, ty, 0.0030)), 10), H - 0.0006, 0.0006, 0.0003, GUN)
    k.begin("Fingers", anim="Sway", axis="Z", amp=5, freq=0.9, pivot=(HX, HY_, 0.0),
            note="clawed fingers twitch / clench: rotate about local Z (face normal) +-5 deg around the palm, 0.9 Hz; on throw they spread open, then grab back")
    for i, (phi, L) in enumerate(((62, 0.0270), (28, 0.0310), (-4, 0.0300), (-36, 0.0255))):
        g, pts = finger(phi, L, 0.0044 - 0.0002 * i, bend=-0.55 if phi > 0 else 0.55)
        puff(k, S_out(UG(HX, HY_, g), 18, smooth=0.0006), H * 0.94, MINT, side=MINT, d=(0.0022, 0.0008), zc=0.0)
        for f in (0.40, 0.72):
            q = pts[int(f * 6)]; qa = pts[min(6, int(f * 6) + 1)]; d_ = Vector(qa) - Vector(q); n_ = Vector((-d_.y, d_.x)).normalized() * 0.0034
            k.ribbon([U(HX, HY_, *(Vector(q) + n_)), U(HX, HY_, *(Vector(q) - n_))], 0.0007, H * 0.94 - 0.0002, 0.0004, VIOL)
        tx, ty = pts[-1]; px, py = pts[-2]; d_ = (Vector((tx, ty)) - Vector((px, py))).normalized()
        claw = [tuple(Vector((tx, ty)) - d_ * 0.0030 + Vector((-d_.y, d_.x)) * 0.0032), tuple(Vector((tx, ty)) + d_ * 0.0058),
                tuple(Vector((tx, ty)) - d_ * 0.0030 - Vector((-d_.y, d_.x)) * 0.0032)]
        k.slab(ccw([U(HX, HY_, *p) for p in claw]), H * 0.55, 0.0005, GUN)
    k.end()
    # ---- bandaged grip
    k.tube(-0.0880, 0.0060, 0.0098, 0.0090, GUN, n=10, ink=False)
    yb = -0.0860
    for i in range(9):
        L = 0.0082
        k.tube(yb, yb + L, 0.0112, 0.0104, WRAP, n=8, ch=0.0008, tilt=(0.35, -0.25, 0.15)[i % 3], bulge=0.0005)
        yb += L + 0.0018
    # ---- bone pommel
    collar(k, -0.0960, -0.0870, 0.0100, GUN, glow=False)
    bone = S_union([S_caps((0.0, -0.0950), (0.0, -0.1090), 0.0050), S_circle(-0.0066, -0.1120, 0.0068), S_circle(0.0066, -0.1120, 0.0068)])
    puff(k, S_out(bone, 26, smooth=0.0012), 0.0062, WHITE, side=WHITE, d=(0.0024, 0.0009))
    k.ribbon([(-0.0020, -0.0990), (0.0020, -0.1010)], 0.0009, 0.0060, 0.0003, BRASS)
    fx = bfx(TIP, HY, (0, 0.090, 0.0044), (0, 0.170, 0.0030), ew=0.013, ey=0.110,
             extra={"Hand": (0.0, 0.036, 0.011), "Slime": (-0.012, 0.090, 0.0), "Drip": (W(0.36) + 0.009, path(0.36)[1], 0.0), "Bone": (0.0, -0.112, 0.006)})
    body = finishM(k, fx, TIP)
    ramp_tweak("dzombie", "NAVY", 0.020, TIP[1], [(0.0, "#C8FFB0"), (0.5, "#FFFFFF"), (1.0, "#FFFFFF")], gy=GYM)
    return body
BUILDERS["Dragon_ZombieHand"] = build_zombie; NAMES["Dragon_ZombieHand"] = "d3_zombie"
