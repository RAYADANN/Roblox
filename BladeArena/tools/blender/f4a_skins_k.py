# v4 final A — Kunai (base A v3) skins: Gingerbread, Kitsune, Void, Cotton Candy, Holiday Lights.
# Units m, pre-shift coords: +Y = tip, +X = edge = screen DOWN in the side view (screen up = -X), Z = thickness (x FAT at finish).
# Kunai A v3 anchors: Grip (0,-0.037), Trail y -0.146, pommel ring RC (0,-0.124); handle -0.088..0.014, collar 0.0135..0.029.
# FP fingers: nothing off-axis behind y ~ 0.015 except the pommel (all guard parts stay in front of the collar).
import bpy, math
from mathutils import Vector, Matrix

GLOW_COL.update({
  "icing": ("#FFD27A", "#FFFBEA"), "gumred": ("#FF1E3C", "#FFD0D8"), "gumgreen": ("#2EFF5A", "#E0FFE6"),
  "gumyellow": ("#FFD21E", "#FFFBE0"), "gumblue": ("#2E9CFF", "#E0F0FF"), "gumpink": ("#FF3CB4", "#FFE0F4")})
SKINS.update({
 "kginger": dict(glow="icing", gem="gumred", rim="#FFE8C8", pal={
    "PEACH": ("#4A1C06", "#B05A1A", "#E8963E", "#FFD8A0"),    # gingerbread
    "NAVY":  ("#4A1C06", "#9A4A14", "#D8823A", "#FFD0A0"),    # blade ridge (darker bake)
    "WHITE": ("#A898B0", "#FFF6F0", "#FFFFFF", "#FFFFFF"),    # icing
    "STEEL": ("#B8A0A8", "#FFF4F0", "#FFFFFF", "#FFFFFF"),    # icing edge of the blade
    "RED":   ("#5A0410", "#E0142C", "#FF5A5A", "#FFD0C8"),    # candy red
    "BLUE":  ("#8A1A5A", "#FF5AAE", "#FFA0D2", "#FFF0F8"),    # pink donut glaze / cheeks
    "MINT":  ("#04401C", "#10A040", "#48E070", "#D8FFE0"),
    "BRASS": ("#7A4200", "#F0B020", "#FFE060", "#FFFCE0"),
    "VIOL":  ("#3A0E8A", "#8A3CF0", "#BE8AFF", "#F2E6FF"),
    "GUN":   ("#160804", "#3A1A0A", "#643618", "#B07C54"),    # chocolate
    "WRAP":  ("#B8A8B0", "#FFF6F2", "#FFFFFF", "#FFFFFF")}),
})
# ===================== 1. GINGERBREAD — the kunai IS a Christmas gingerbread treat: a gingerbread man hugs the blade root (head up, legs
# down, one arm waving), the blade is a gingerbread cookie with a white icing rim, an icing squiggle and glowing gumdrops; candy-cane grip;
# the pommel ring is a pink-glazed donut with sprinkles. =====================
KG = dict(TIP=0.190, MY=0.052, SC=1.28)
def build_ginger():
    k = KitF("Kunai_Gingerbread", "kginger")
    TIP = (0.0, KG["TIP"]); MY = KG["MY"]
    path, W, T = kun_blade(k, TIP, face=PEACH, edge=STEEL, inlay=NAVY)
    # icing squiggle along the blade face (wavy white line) + icing dots
    y0 = 0.024; Y = lambda t: y0 + (TIP[1] - y0) * t
    c = lambda t: 0.55 * W(t) * math.sin(2 * math.pi * 3.2 * t + 0.4) * min(1.0, (t - 0.20) / 0.1)
    tz = [0.24 + 0.66 * i / 22 for i in range(23)]
    k.strip(path, tz, lambda t: c(t) - 0.0015, lambda t: c(t) + 0.0015, lambda t: face_z(W(t), T(t), c(t)) + 0.0001, mat=WHITE, h=0.0005, ink=False)
    # glowing gumdrops (garland colours) on both faces
    for i, (t, uf, key) in enumerate(((0.40, -0.55, "gumred"), (0.50, 0.50, "gumgreen"), (0.62, -0.45, "gumyellow"), (0.74, 0.40, "gumred"), (0.85, -0.25, "gumgreen"))):
        u = uf * W(t); x, y = path(t)[0] + u, Y(t); r = 0.0044 * (1.0 - 0.30 * max(0.0, t - 0.6) / 0.4)
        k.gc(key); dome(k, x, y, r, face_z(W(t), T(t), u) - 0.0002, r * 0.85, WHITE, n=9, rings=2, glow=True, hull=False); k.gc("")
    # ---- gingerbread man (cookie, one piece) hugging the blade root; head up (-X), legs down (+X)
    body = S_union([S_poly([(-0.0080, 0.0100), (0.0080, 0.0100), (0.0100, -0.0100), (-0.0100, -0.0100)]).buffer(0.0030, 8),
                    S_caps((-0.0055, -0.0100), (-0.0085, -0.0300), 0.0052), S_caps((0.0055, -0.0100), (0.0085, -0.0300), 0.0052),
                    S_caps((-0.0050, 0.0080), (-0.0160, 0.0195), 0.0046), S_circle(0.0, 0.0215, 0.0118)])
    from shapely.affinity import scale as _ssc
    SC = KG["SC"]; body = _ssc(body, SC, SC, origin=(0, 0))
    poly = S_out(UG(0.0, MY, body), 46, smooth=0.0012)
    H = 0.0064
    puff(k, poly, H, PEACH, side=PEACH, d=(0.0026, 0.0009))
    ip = resample(inset(poly, 0.0023), 30); k.ribbon(ip + ip[:2], 0.0010, H - 0.0006, 0.0004, WHITE)
    Uz = lambda u, v: U(0.0, MY, u * SC, v * SC)
    # face: chocolate eyes with sparkle, icing smile, pink cheeks
    for s in (-1, 1):
        ex, ey = Uz(s * 0.0042, 0.0245); k.disc(ex, ey, 0.0019, H - 0.0004, 0.0007, 0.0003, GUN, n=10)
        hx, hy = Uz(s * 0.0042 - 0.0006, 0.0253); k.disc(hx, hy, 0.0006, H + 0.0003, 0.0002, 0.0, WHITE, n=6, ink=False)
        cx_, cy_ = Uz(s * 0.0075, 0.0185); k.disc(cx_, cy_, 0.0018, H - 0.0006, 0.0004, 0.0, BLUE, n=10, ink=False)
    k.ribbon([Uz(0.0055 * math.cos(a), 0.0190 - 0.0042 * math.sin(a)) for a in [math.radians(d) for d in range(20, 161, 20)]], 0.0012, H - 0.0004, 0.0004, WHITE)
    # icing squiggles on the left arm cuff and the legs
    for (a, b) in (((-0.0115, 0.0122), (-0.0145, 0.0160)), ((-0.0120, -0.0230), (-0.0040, -0.0230)), ((0.0040, -0.0230), (0.0120, -0.0230))):
        pts = [Uz(a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f + 0.0011 * math.sin(f * 4 * math.pi)) for f in [i / 8 for i in range(9)]]
        k.ribbon(pts, 0.0010, H - 0.0005, 0.0004, WHITE)
    # gumdrop buttons (gems = the knife's main gem colour) + a red bow tie
    for i, v in enumerate((0.0045, -0.0020)):
        bx, by = Uz(0.0, v); k.gc(("gumgreen", "gumred")[i]); dome(k, bx, by, 0.0026, H - 0.0005, 0.0024, WHITE, n=9, rings=2, glow=True, hull=False); k.gc("")
    for s in (-1, 1):
        k.plate(ccw([Uz(0.0, 0.0105), Uz(s * 0.0060, 0.0135), Uz(s * 0.0062, 0.0078)]), H - 0.0003, 0.0008, 0.0004, RED)
    bx, by = Uz(0.0, 0.0106); k.disc(bx, by, 0.0016, H + 0.0002, 0.0006, 0.0003, RED, n=8)
    # waving right arm (anim)
    sx, sy = Uz(0.0050, 0.0080)
    k.begin("Arm", anim="Sway", axis="Z", amp=14, freq=1.6, pivot=(sx, sy, 0.0),
            note="gingerbread man waves his arm: rotate about local Z (knife face normal) +-14 deg, 1.6 Hz; on kill a fast triple wave")
    arm = S_out(UG(0.0, MY, _ssc(S_caps((0.0050, 0.0080), (0.0170, 0.0200), 0.0047), SC, SC, origin=(0, 0))), 26)
    puff(k, arm, H * 0.92, PEACH, side=PEACH, d=(0.0022, 0.0008), zc=0.0)
    pts = [Uz(0.0128 + 0.0030 * f, 0.0130 + 0.0040 * f + 0.0010 * math.sin(f * 4 * math.pi)) for f in [i / 8 for i in range(9)]]
    k.ribbon(pts, 0.0010, H * 0.92 - 0.0005, 0.0004, WHITE)
    k.end()
    # ---- collar (red with icing band) + candy-cane grip
    k.tube(0.0135, 0.0290, 0.0146, 0.0138, RED, n=12, ch=0.0008)
    k.tube(0.0185, 0.0235, 0.0152, 0.0144, WHITE, n=12, ch=0.0005, hull=False)
    k.tube(-0.0880, 0.0140, 0.0112, 0.0104, WRAP, n=12, ch=0.0008)
    for a0 in (0.0, math.pi):
        k.helix(-0.0860, 0.0120, 3.2, 0.0110, 0.0102, 0.0032, a0=a0, mats=[RED] * 5, n=5, spt=8, hull=False)
    # ---- pommel: pink-glazed donut with sprinkles
    k.tube(-0.1000, -0.0855, 0.0128, 0.0120, RED, n=12, ch=0.0008)
    k.tube(-0.0955, -0.0925, 0.0134, 0.0126, WHITE, n=12, ch=0.0005, hull=False)
    R, r, RZ = 0.0148, 0.0062, 0.80
    torus(k, 0.0, RC, R, r, PEACH, nu=18, nv=7, rz=RZ)
    alpha = lambda th: math.radians(62 + 16 * math.sin(5 * th + 0.7))
    for s in (1, -1):
        ph = lambda th, s=s: [s * math.pi / 2 + alpha(th) * (2 * j / 6 - 1) for j in range(7)]
        torus(k, 0.0, RC, R, r + 0.0008, BLUE, nu=18, phis=ph, rz=RZ, hull=False)
        cols = [RED, MINT, BRASS, WHITE, VIOL, RED, MINT, WHITE, BRASS, VIOL, MINT, WHITE]
        for i in range(7):
            th = 2 * math.pi * (i + 0.3 * rnd(i, 3)) / 7; ph_ = math.pi / 2 + (rnd(i, 5) - 0.5) * 0.9
            rr = r + 0.0010; rad = R + rr * math.cos(ph_); z = s * RZ * rr * math.sin(ph_)
            p = Vector((rad * math.cos(th), RC + rad * math.sin(th), z)); tng = Vector((-math.sin(th), math.cos(th), 0)).lerp(Vector((math.cos(th), math.sin(th), 0)), rnd(i, 9))
            capsule(k, tuple(p - tng.normalized() * 0.0016), tuple(p + tng.normalized() * 0.0016), 0.00075, cols[i])
    fx = bfx(TIP, MY, (0, 0.090, 0.0046), (0, 0.150, 0.0030), ew=0.026, ey=0.083,
             extra={"Man": (0.0, MY, 0.0064), "Head": (-0.0215, MY, 0.0064), "Donut": (0.0, RC, 0.0050)})
    body = finishA(k, fx, TIP)
    ramp_tweak("kginger", "PEACH", 0.024, TIP[1], [(0.0, "#FFFFFF"), (1.0, "#FFF0E0")], gy=GYA)
    return body
BUILDERS["Kunai_Gingerbread"] = build_ginger; NAMES["Kunai_Gingerbread"] = "k1_gingerbread"

GLOW_COL.update({"foxfire": ("#2ED8FF", "#E8FFFF"), "foxeye": ("#FFC21E", "#FFFBE0")})
SKINS.update({
 "kkitsune": dict(glow="foxfire", gem="foxeye", rim="#D8F4FF", pal={
    "WHITE": ("#8A90B8", "#F2F4FF", "#FFFFFF", "#FFFFFF"),    # mask / tails
    "RED":   ("#4A0410", "#C8102A", "#FF4448", "#FFC8C0"),    # lacquer red
    "BRASS": ("#7A4200", "#EAA818", "#FFDC58", "#FFFBD8"),
    "NAVY":  ("#030820", "#0A1E5A", "#1C44A8", "#8AB4FF"),    # blade face (night steel)
    "STEEL": ("#0A4A8A", "#28B4FF", "#9AF0FF", "#FFFFFF"),    # bright cyan edge
    "BLUE":  ("#0A3A8A", "#2A8CF0", "#80D4FF", "#E8FFFF"),    # ridge / foxfire paint
    "GUN":   ("#06070C", "#151826", "#2C3248", "#8A94B8"),
    "WRAP":  ("#8A90B8", "#EEF0FF", "#FFFFFF", "#FFFFFF"),
    "VIOL":  ("#14061E", "#34124E", "#5E2C86", "#B890E0")}),
})
# ===================== 2. KITSUNE — the kunai IS a fox spirit's blade: a big white kitsune mask is the guard (muzzle toward the tip, ears up
# and down, red lacquer markings, glowing golden eyes); the night-steel blade burns with blue fox-fire; red & white tsuka grip; from the
# pommel ring fan out NINE white tails with blue fox-fire tips; fox-fire wisps circle the blade. =====================
KK = dict(TIP=0.192, MY=0.040)
def tail_poly(cx, cy, phi, L, wb=0.0064, wm=0.0108, bend=0.25, n=11):
    """one fox tail in upright picture coords (u right, v up) from (cx,cy) along angle phi, curling by bend."""
    pts_l, pts_r = [], []
    for i in range(n):
        f = i / (n - 1); a = phi + bend * f * f
        w = (wb + (wm - wb) * math.sin(math.pi * min(1.0, f / 0.62) * 0.5)) * (1 - max(0.0, (f - 0.62) / 0.38) ** 1.4) + 0.0004
        c = Vector((cx, cy)) + Vector((math.cos(phi), math.sin(phi))) * L * f + Vector((-math.sin(phi), math.cos(phi))) * bend * L * 0.35 * f * f
        nn = Vector((-math.sin(a), math.cos(a)))
        pts_l.append(c + nn * w / 2); pts_r.append(c - nn * w / 2)
    return [tuple(p) for p in pts_r] + [tuple(p) for p in reversed(pts_l[1:-1])], tuple(c)
def build_kitsune():
    k = KitF("Kunai_Kitsune", "kkitsune")
    TIP = (0.0, KK["TIP"]); MY = KK["MY"]
    path, W, T = kun_blade(k, TIP, face=NAVY, edge=STEEL, inlay=BLUE, wmax=0.0285)
    # blue fox-fire burning on both faces (wavy flame band) + white core line
    tsf = [0.20 + 0.78 * i / 10 for i in range(11)]
    fl = lambda t, ph: W(t) * (0.50 + 0.16 * math.sin(2 * math.pi * (4.0 * t + ph))) * (1 - 0.3 * t)
    face_decal(k, path, tsf, W, T, lambda t: -fl(t, 0.0), lambda t: fl(t, 0.5), n=3, glow=True)
    k.gline(path, [0.24, 0.36, 0.5, 0.64, 0.78, 0.9], lambda t: 0.0010, lambda t: T(t) + 0.0006 * (1 - t))
    # ---- kitsune mask (guard): frontal fox mask turned so the muzzle points to the tip, big pointed ears up / down
    face = S_poly([(-0.0150, 0.0130), (-0.0050, 0.0225), (0.0060, 0.0215), (0.0150, 0.0120), (0.0260, 0.0055), (0.0330, 0.0026),
                   (0.0330, -0.0026), (0.0260, -0.0055), (0.0150, -0.0120), (0.0060, -0.0215), (-0.0050, -0.0225), (-0.0150, -0.0130)])
    ears = [S_poly([(-0.0165, s * 0.0080), (-0.0150, s * 0.0460), (-0.0118, s * 0.0462), (0.0060, s * 0.0170)]).buffer(0.0016, 6) for s in (1, -1)]
    mask = S_union([face.buffer(0.0024, 8)] + ears)
    poly = S_out(UG(0.0, MY, mask), 42, smooth=0.0012)
    H = 0.0066; ZD = H - 0.0002
    puff(k, poly, H, WHITE, side=WHITE, d=(0.0024, 0.0009))
    Uz = lambda u, v: U(0.0, MY, u, v)
    muz = S_out(UG(0.0, MY, S_union([S_caps((-0.0120, 0.0), (0.0290, 0.0), 0.0042), S_circle(-0.0080, 0.0, 0.0070)])), 16, smooth=0.0008)
    puff(k, muz, H + 0.0022, WHITE, side=WHITE, d=(0.0026, 0.0010), hull=False)
    for s in (1, -1):
        ear_in = S_out(UG(0.0, MY, S_poly([(-0.0135, s * 0.0130), (-0.0132, s * 0.0400), (-0.0110, s * 0.0400), (0.0010, s * 0.0175)]).buffer(0.0008, 4)), 12)
        k.plate(ear_in, ZD, 0.0006, 0.0004, RED)
        eye = S_out(UG(0.0, MY, S_poly([(-0.0095, s * 0.0040), (0.0015, s * 0.0058), (0.0085, s * 0.0130), (-0.0010, s * 0.0150), (-0.0100, s * 0.0095)]).buffer(0.0012, 4)), 12)
        k.plate(eye, ZD, 0.0007, 0.0004, RED)
        k.ribbon([Uz(0.0030, s * 0.0195), Uz(0.0110, s * 0.0160), Uz(0.0180, s * 0.0100), Uz(0.0245, s * 0.0058)], 0.0020, ZD, 0.0005, RED)
    rim_ = resample(inset(poly, 0.0020), 18); k.ribbon(rim_ + rim_[:2], 0.0013, ZD, 0.0004, RED)
    k.plate(S_out(UG(0.0, MY, S_poly([(-0.0170, 0.0), (-0.0115, 0.0048), (-0.0020, 0.0018), (0.0050, 0.0), (-0.0020, -0.0018), (-0.0115, -0.0048)]).buffer(0.0008, 4)), 12),
            ZD + 0.0022, 0.0007, 0.0004, RED)
    k.plate(S_out(UG(0.0, MY, S_poly([(0.0270, 0.0044), (0.0345, 0.0022), (0.0345, -0.0022), (0.0270, -0.0044)]).buffer(0.0012, 4)), 12), ZD + 0.0010, 0.0012, 0.0004, GUN)
    k.begin("Eyes", anim="Pulse", amp=0.15, freq=0.8, pivot=(0.0, MY, 0.0),
            note="mask eyes flare: Neon brightness/scale pulse 1 -> 1.15 (scale about the mask centre is tiny), 0.8 Hz; on throw a bright flash")
    for s in (1, -1):
        eg = S_out(UG(0.0, MY, S_poly([(-0.0080, s * 0.0055), (0.0010, s * 0.0068), (0.0068, s * 0.0124), (-0.0010, s * 0.0138), (-0.0084, s * 0.0094)]).buffer(0.0004, 4)), 10)
        gemshape(k, eg, ZD + 0.0003, 0.0009, 0.0010)
        pu = S_out(UG(0.0, MY, S_poly([(-0.0040, s * 0.0085), (0.0010, s * 0.0092), (0.0030, s * 0.0110), (-0.0010, s * 0.0112), (-0.0042, s * 0.0100)])), 8)
        k.plate(pu, ZD + 0.0010, 0.0004, 0.0, GUN, ink=False)
    k.end()
    # ---- collar (gold) + red tsuka with white crossing wraps
    k.tube(0.0135, 0.0290, 0.0146, 0.0138, BRASS, n=12, ch=0.0008)
    k.tube(0.0180, 0.0235, 0.0152, 0.0144, RED, n=12, ch=0.0005, hull=False)
    base_handle(k, RED, WRAP, BRASS, tilts=(0.38, -0.38))
    pommel_neck(k, BRASS, RED)
    # ---- pommel ring (red lacquer, gold rim) + NINE tails fanning up and back (anim)
    k.ring(0, RC, 0.0185, 0.0118, 0.0050, 0.0008, RED, inner=GUN, n=14)
    k.ring(0, RC, 0.0162, 0.0144, 0.0056, 0.0003, BRASS, n=12, hull=False)
    k.begin("Tails", anim="Sway", axis="Z", amp=7, freq=0.6, pivot=(0.0, RC, 0.0),
            note="nine tails sway as a fan: rotate about local Z +-7 deg, 0.6 Hz (ease in-out); on equip they flare open (+15 deg) then settle")
    for i in range(9):
        phi = math.radians(96 + i * 12.5); L = 0.050 + 0.006 * math.sin(math.pi * i / 8); bend = 0.60
        spine = []
        for j in range(13):
            f = j / 12; a_ = phi + bend * f * f
            spine.append((sum(math.cos(phi + bend * (q / 12) ** 2) for q in range(j)) * L / 12, sum(math.sin(phi + bend * (q / 12) ** 2) for q in range(j)) * L / 12, f))
        rad = lambda f: 0.0040 + 0.0066 * math.sin(math.pi * min(1.0, f / 0.58) * 0.5) - 0.0098 * max(0.0, (f - 0.58) / 0.42) ** 1.25
        g = S_union([S_circle(x, y, max(0.0008, rad(f))) for (x, y, f) in spine])
        tail = S_out(UG(0.0, RC, g), 11, smooth=0.0010)
        zc = 0.0026 * (i - 4) / 4
        k.slab(tail, 0.0040, 0.0013, WHITE, zc=zc)
        gt = S_union([S_circle(x, y, max(0.0006, rad(f) + 0.0004)) for (x, y, f) in spine if f >= 0.78])
        k.slab(S_out(UG(0.0, RC, gt), 9, smooth=0.0005), 0.0042, 0.0, WHITE, zc=zc, ink=False, glow=True, hull=False)
    k.end()
    # ---- fox-fire wisps circling the blade
    k.begin("Wisps", anim="Orbit", axis="Y", speed=110, pivot=(0.0, 0.110, 0.0),
            note="3 kitsune-bi wisps circle the blade about local Y 110 deg/s; leave a short blue trail; x2 on throw")
    for i, (a, yy) in enumerate(((0.3, 0.096), (2.4, 0.118), (4.4, 0.140))):
        s0 = snap(k)
        fl_ = S_out(S_union([S_circle(0.0, yy - 0.0030, 0.0036), S_poly([(-0.0030, yy - 0.0020), (0.0, yy + 0.0090), (0.0030, yy - 0.0020)])]), 12, smooth=0.0006)
        k.slab(fl_, 0.0020, 0.0, WHITE, ink=False, glow=True, hull=False)
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), a) @ Matrix.Translation((-0.036, 0.0, 0.0)))
    k.end()
    fx = bfx(TIP, MY, (0, 0.090, 0.0046), (0, 0.150, 0.0030), ew=0.026, ey=0.083,
             extra={"Mask": (0.0, MY, 0.0066), "EyeUp": (-0.0095, MY, 0.0066), "EyeDown": (0.0095, MY, 0.0066), "Tails": (-0.028, RC - 0.020), "Ring": (0.0, RC)})
    body = finishA(k, fx, TIP)
    ramp_tweak("kkitsune", "NAVY", 0.024, TIP[1], [(0.0, "#FFFFFF"), (1.0, "#C8E8FF")], gy=GYA)
    return body
BUILDERS["Kunai_Kitsune"] = build_kitsune; NAMES["Kunai_Kitsune"] = "k2_kitsune"

GLOW_COL.update({"voidmag": ("#FF2EE0", "#FFE6FA"), "voidcore": ("#F0DCFF", "#FFFFFF")})
SKINS.update({
 "kvoid": dict(glow="voidmag", gem="voidcore", rim="#F0C8FF", pal={
    "GUN":   ("#030108", "#100820", "#26184A", "#8A70C8"),    # obsidian
    "NAVY":  ("#05020C", "#160830", "#34186A", "#B090F0"),    # shard faces
    "STEEL": ("#4A0A6A", "#B040F0", "#F0A0FF", "#FFFFFF"),    # violet-magenta edges
    "VIOL":  ("#1E0838", "#4A1A8A", "#8A4AE0", "#E0C8FF"),
    "BLUE":  ("#6A0A5A", "#E028C8", "#FF80EA", "#FFE6FA"),    # magenta ridge
    "WRAP":  ("#0A0614", "#1E1238", "#3A2668", "#9A88CC"),
    "BRASS": ("#2E2050", "#7A6AB0", "#D0C4F4", "#FFFFFF"),    # violet silver
    "WHITE": ("#8A80B0", "#ECE6FF", "#FFFFFF", "#FFFFFF")}),
})
# ===================== 3. VOID — a blade torn out of the abyss: the obsidian kunai blade is shattered into three shards held together by
# glowing magenta rifts and a violet energy vein; the guard is a black crown of spikes around a white-hot void core; the pommel ring is
# broken into pieces around an energy ring; obsidian splinters orbit the blade. EXPERIMENT: broken / floating blade. =====================
KV = dict(TIP=0.190, CY=0.036)
def build_void():
    k = KitF("Kunai_Void", "kvoid")
    TIP = (0.0, KV["TIP"]); CY = KV["CY"]; y0 = 0.024
    path = lambda t: (0.0, y0 + (TIP[1] - y0) * t)
    def W(t):
        y = path(t)[1]; tt = max(0.0, (y - 0.040) / (TIP[1] - 0.040)); return wA(tt, 0.0300, 0.32, 0.0118, 0.92) + 0.0002
    T = lambda t: 0.0050 * (1 - t) ** 0.5 + 0.0004
    sec = lambda t: asec(W(t), W(t), T(t), STEEL, NAVY, BLUE)
    segs = [([0, .06, .13, .21, .30], 0.0, -0.18), ([.345, .42, .49, .56, .625], 0.16, -0.20), ([.67, .75, .83, .91, .96, .99, 1], 0.18, 0.0)]
    # rift glow between the shards (narrower energy blade inside the cracks)
    for (a, b) in ((0.26, 0.39), (0.58, 0.71)):
        k.blade(path, [a, (a + b) / 2, b], lambda t: asec(W(t) * 0.72, W(t) * 0.72, T(t) * 0.80, 0, 0, 0), glow=True, hull=False, cap0=0)
    k.gline(path, [0.04, 0.2, 0.36, 0.52, 0.68, 0.84, 0.95], lambda t: 0.0010, lambda t: T(t) + 0.0006 * (1 - t))
    names = (None, "ShardMid", "ShardTip")
    for i, (ts, s0, s1) in enumerate(segs):
        if names[i]:
            k.begin(names[i], anim="Float", axis="Y", amp=0.0010 * i, freq=0.7,
                    pivot=(0.0, path(ts[0])[1], 0.0), note=f"shard 'breathes': slides along the knife axis (local Y) 0..{i} mm and back, 0.7 Hz (the rift glow stays)")
        blade_seg(k, path, ts, sec, skew0=s0, skew1=s1)
        if names[i]: k.end()
    # ---- crown of black spikes (none points back toward the fingers) + void core
    spikes = [(90, 0.043), (66, 0.032), (42, 0.025), (18, 0.019), (114, 0.032), (140, 0.022)]
    g = [S_circle(0.0, 0.0, 0.0135)]
    for (a, L) in spikes:
        for s in (1, -1):
            ar = math.radians(a * s); d = Vector((math.cos(ar), math.sin(ar))); n_ = Vector((-d.y, d.x))
            base = 0.0072 if L > 0.03 else 0.0058
            g.append(S_poly([tuple(d * 0.008 + n_ * base), tuple(d * L), tuple(d * 0.008 - n_ * base)]))
    crown = S_union(g).simplify(0.0002)
    cpts = ccw([U(0.0, CY, u, v) for (u, v) in list(crown.exterior.coords)[:-1]])
    k.slab(cpts, 0.0056, 0.0010, GUN)
    inner = S_union([S_circle(0.0, 0.0, 0.0105)] + [S_poly([tuple(Vector((math.cos(math.radians(a * s)), math.sin(math.radians(a * s)))) * L * 0.72 + Vector((-math.sin(math.radians(a * s)), math.cos(math.radians(a * s)))) * 0.0028 * q) for q in (1,)] +
                    [tuple(Vector((math.cos(math.radians(a * s)), math.sin(math.radians(a * s)))) * 0.006 + Vector((-math.sin(math.radians(a * s)), math.cos(math.radians(a * s)))) * 0.0034)] +
                    [tuple(Vector((math.cos(math.radians(a * s)), math.sin(math.radians(a * s)))) * 0.006 - Vector((-math.sin(math.radians(a * s)), math.cos(math.radians(a * s)))) * 0.0034)]) for (a, L) in spikes[:3] for s in (1, -1)])
    for (a, L) in spikes:
        for s in (1, -1):
            ar = math.radians(a * s); d = Vector((math.cos(ar), math.sin(ar))); n_ = Vector((-d.y, d.x))
            st = [tuple(d * 0.010 + n_ * 0.0022), tuple(d * (L - 0.0060)), tuple(d * 0.010 - n_ * 0.0022)]
            k.plate(ccw([U(0.0, CY, u, v) for (u, v) in st]), 0.0056, 0.0005, 0.0003, VIOL)
    k.ring(0.0, CY, 0.0122, 0.0094, 0.0062, 0.0006, VIOL, n=18)
    k.ring(0.0, CY, 0.0104, 0.0080, 0.0068, 0.0, n=18, ink=False, glow=True, hull=False)
    k.begin("Core", anim="Pulse", amp=0.16, freq=1.1, pivot=(0.0, CY, 0.0),
            note="white-hot void core pulses 1 -> 1.16, 1.1 Hz; on kill a big flash")
    gemshape(k, circle(0.0, CY, 0.0080, 12), 0.0050, 0.0030, 0.0030)
    k.end()
    # ---- collar + grip (black leather, violet glow ring)
    k.tube(0.0135, 0.0290, 0.0146, 0.0138, GUN, n=12, ch=0.0008)
    k.tube(0.0180, 0.0235, 0.0152, 0.0144, VIOL, n=12, ch=0.0005, hull=False)
    base_handle(k, GUN, WRAP, VIOL, tilts=(0.30,))
    pommel_neck(k, GUN, VIOL)
    # ---- broken pommel ring: 3 obsidian pieces around a magenta energy ring
    for i, (a0, a1) in enumerate(((100, 200), (215, 330), (345, 445))):
        a0r, a1r = math.radians(a0), math.radians(a1); am = 0.5 * (a0r + a1r); off = 0.0012 * (i - 1)
        cx, cy = 0.0016 * math.cos(am), RC + 0.0016 * math.sin(am)
        k.slab(sector(cx, cy, 0.0190, 0.0128, a0r, a1r, n=8), 0.0052, 0.0008, GUN)
        k.plate(sector(cx, cy, 0.0172, 0.0146, a0r + 0.12, a1r - 0.12, n=7), 0.0052, 0.0004, 0.0003, VIOL)
    k.ring(0.0, RC, 0.0134, 0.0110, 0.0040, 0.0, n=18, ink=False, glow=True, hull=False)
    k.begin("Splinters", anim="Orbit", axis="Y", speed=70, pivot=(0.0, 0.070, 0.0),
            note="4 obsidian splinters orbit the blade root about local Y 70 deg/s; x3 on throw")
    for i, (a, yy, sc) in enumerate(((0.4, 0.060, 1.0), (2.0, 0.082, 0.8), (3.6, 0.064, 0.9), (5.2, 0.088, 0.7))):
        s0 = snap(k)
        sh = ccw([(0.0, yy - 0.0080 * sc), (0.0034 * sc, yy - 0.0010 * sc), (0.0, yy + 0.0080 * sc), (-0.0030 * sc, yy + 0.0012 * sc)])
        k.slab(sh, 0.0022, 0.0006, GUN)
        k.ribbon([(0.0, yy - 0.0060 * sc), (0.0, yy + 0.0060 * sc)], 0.0010, 0.0022, 0.0003, BLUE)
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), a) @ Matrix.Translation((-0.040, 0.0, 0.0)) @ scl_about((0.0, yy, 0.0), 1.35))
    k.end()
    fx = bfx(TIP, CY, (0, 0.070, 0.0050), (0, 0.150, 0.0030), ew=0.026, ey=0.083,
             extra={"Core": (0.0, CY, 0.0080), "RiftA": (0.0, path(0.325)[1]), "RiftB": (0.0, path(0.645)[1]), "Ring": (0.0, RC)})
    body = finishA(k, fx, TIP)
    ramp_tweak("kvoid", "NAVY", 0.024, TIP[1], [(0.0, "#FFFFFF"), (0.5, "#F0D8FF"), (1.0, "#FFC8F4")], gy=GYA)
    return body
BUILDERS["Kunai_Void"] = build_void; NAMES["Kunai_Void"] = "k3_void"

GLOW_COL.update({"candyglow": ("#FF5AC8", "#FFF0FA"), "sparkle": ("#BEEFFF", "#FFFFFF"),
                 "rb1": ("#FF4A8A", "#FFE0EC"), "rb2": ("#FFD24A", "#FFFBE0"), "rb3": ("#3AFFB0", "#E0FFF4"), "rb4": ("#4AB4FF", "#E0F2FF")})
SKINS.update({
 "kcotton": dict(glow="candyglow", gem="sparkle", rim="#FFE6F6", pal={
    "RED":   ("#B04A88", "#FF8AC8", "#FFC4E4", "#FFF2FA"),    # pink fluff
    "BLUE":  ("#4A7ED0", "#86C8FF", "#C4E8FF", "#F2FAFF"),    # baby-blue fluff
    "VIOL":  ("#7A58C8", "#BC9EFF", "#DECEFF", "#F8F4FF"),    # lilac
    "WHITE": ("#B8A8D8", "#FFFAFF", "#FFFFFF", "#FFFFFF"),
    "NAVY":  ("#C060A8", "#FFA6DA", "#FFD8F0", "#FFFFFF"),    # blade face (pastel, ramped pink -> lilac -> blue)
    "STEEL": ("#C890D0", "#FFEAFA", "#FFFFFF", "#FFFFFF"),    # sugar edge
    "WRAP":  ("#B8B0C8", "#FFFDFA", "#FFFFFF", "#FFFFFF"),    # paper stick
    "BRASS": ("#C09A3A", "#FFE27A", "#FFF4B8", "#FFFFF0"),
    "MINT":  ("#3AA88A", "#8AF0D0", "#C8FFF0", "#F4FFFC"),
    "GUN":   ("#6A4A8A", "#9A7AC0", "#C8B0E8", "#F4ECFF")}),
})
# ===================== 4. COTTON CANDY — fair-ground cotton candy: the guard is a big fluffy pink-and-blue sugar cloud with a little glowing
# rainbow on top; the blade is spun sugar in a pastel pink -> lilac -> blue gradient with a glowing core and glitter stars; the grip is the
# paper stick with a pink spiral; the pommel ring is a wreath of small cloud puffs; sparkles float around. =====================
KC = dict(TIP=0.190, CY=0.047, SC=1.25)
def build_cotton():
    k = KitF("Kunai_CottonCandy", "kcotton")
    TIP = (0.0, KC["TIP"]); CY = KC["CY"]
    path, W, T = kun_blade(k, TIP, face=NAVY, edge=STEEL, inlay=VIOL, wmax=0.0290)
    face_decal(k, path, [0.30 + 0.62 * i / 10 for i in range(11)], W, T, lambda t: -W(t) * 0.20, lambda t: W(t) * 0.20, n=3, glow=True)
    for i, (t, uf, r) in enumerate(((0.42, 0.52, 0.0046), (0.58, -0.50, 0.0040), (0.72, 0.42, 0.0032), (0.84, -0.30, 0.0024))):
        x, y = W(t) * uf, path(t)[1]
        k.plate(star_poly(x, y, [r] * 4, r * 0.28, math.pi / 2), face_z(W(t), T(t), W(t) * uf) - 0.0002, 0.0005, 0.0, WHITE, ink=False)
    # ---- sugar cloud guard (one fluffy piece) + coloured puffs + rainbow
    k.begin("Cloud", anim="Pulse", amp=0.05, freq=0.8, pivot=(0.0, CY, 0.0),
            note="the sugar cloud breathes: scale 1 -> 1.05, 0.8 Hz; rainbow Neon may cycle its 4 colours")
    C = [(0.000, 0.000, 0.0150), (-0.003, 0.016, 0.0110), (0.010, 0.017, 0.0100), (-0.003, -0.016, 0.0110), (0.010, -0.017, 0.0100),
         (0.017, 0.004, 0.0098), (0.017, -0.006, 0.0094), (-0.007, 0.027, 0.0074), (-0.007, -0.027, 0.0074), (0.006, 0.029, 0.0064), (0.006, -0.029, 0.0064)]
    C = [(u * KC['SC'], v * KC['SC'], r * KC['SC']) for (u, v, r) in C]
    cloud = S_union([S_circle(u, v, r) for (u, v, r) in C])
    poly = S_out(UG(0.0, CY, cloud), 52, smooth=0.0010)
    H = 0.0074
    puff(k, poly, H, RED, side=RED, d=(0.0030, 0.0011))
    for i, (u, v, r) in enumerate(C[1:9]):
        x, y = U(0.0, CY, u * 1.05, v * 1.05)
        dome(k, x, y, r * 0.72, H - 0.0010, r * 0.34, (BLUE, VIOL, BLUE, WHITE, BLUE, VIOL, WHITE, BLUE)[i], n=10, rings=2)
    x, y = U(0.0, CY, 0.0, 0.0); dome(k, x, y, 0.0100, H - 0.0010, 0.0034, WHITE, n=12, rings=2)
    for j, key in enumerate(("rb1", "rb2", "rb3", "rb4")):
        ro = 0.0215 - j * 0.0032
        k.gc(key); k.slab(ccw([U(0.0, CY, 0.003 + p[1] - CY, -p[0] + 0.030) for p in sector(0.0, CY, ro, ro - 0.0032, 0.0, math.pi, n=12)]), 0.0026, 0.0, WHITE, ink=False, glow=True, hull=False); k.gc("")
    k.end()
    # ---- collar + paper-stick grip with a pink spiral
    k.tube(0.0135, 0.0290, 0.0140, 0.0132, VIOL, n=12, ch=0.0008)
    k.tube(0.0180, 0.0235, 0.0146, 0.0138, WHITE, n=12, ch=0.0005, hull=False)
    k.tube(-0.0880, 0.0140, 0.0100, 0.0094, WRAP, n=12, ch=0.0008)
    k.helix(-0.0860, 0.0120, 3.4, 0.0098, 0.0092, 0.0020, a0=0.0, mats=[RED] * 5, n=5, spt=8, hull=False)
    k.helix(-0.0860, 0.0120, 3.4, 0.0098, 0.0092, 0.0014, a0=math.pi, mats=[BLUE] * 5, n=5, spt=8, hull=False)
    pommel_neck(k, VIOL, WHITE)
    # ---- pommel: wreath of cloud puffs
    k.ringshape(0.0, RC, lambda a: 0.0168 + 0.0034 * abs(math.cos(4 * a)) ** 0.6, 0.0108, 0.0054, 0.0009, RED, inner=VIOL, n=40)
    for i in range(8):
        a = math.pi / 8 + i * math.pi / 4 + math.pi / 8
        a = i * math.pi / 4
        x, y = 0.0158 * math.cos(a), RC + 0.0158 * math.sin(a)
        dome(k, x, y, 0.0040, 0.0050, 0.0024, (BLUE, WHITE, VIOL, WHITE)[i % 4], n=8, rings=2)
    k.ring(0.0, RC, 0.0118, 0.0104, 0.0058, 0.0, n=16, ink=False, glow=True, hull=False)
    # ---- sparkles orbiting the blade
    k.begin("Sparkles", anim="Orbit", axis="Y", speed=90, pivot=(0.0, 0.120, 0.0),
            note="3 glitter stars orbit the blade about local Y 90 deg/s and twinkle (scale 0.6..1.2)")
    for i, (a, yy, r) in enumerate(((0.5, 0.104, 0.0058), (2.6, 0.128, 0.0048), (4.6, 0.150, 0.0040))):
        s0 = snap(k)
        k.slab(star_poly(0.0, yy, [r] * 4, r * 0.26, math.pi / 2), 0.0012, 0.0, WHITE, ink=False, glow=True, hull=False)
        to_gem(k, k.glow[-1])
        xform_since(k, s0, rotY_about((0.0, yy, 0.0), a) @ Matrix.Translation((-0.034, 0.0, 0.0)))
    k.end()
    fx = bfx(TIP, CY, (0, 0.090, 0.0046), (0, 0.150, 0.0030), ew=0.026, ey=0.083,
             extra={"Cloud": (0.0, CY, 0.0074), "Rainbow": (-0.034, CY), "Ring": (0.0, RC)})
    body = finishA(k, fx, TIP)
    ramp_tweak("kcotton", "NAVY", 0.040, TIP[1], [(0.0, "#FFFFFF"), (0.45, "#D8BEFF"), (1.0, "#90C4FF")], gy=GYA)
    return body
BUILDERS["Kunai_CottonCandy"] = build_cotton; NAMES["Kunai_CottonCandy"] = "k4_cotton"

GLOW_COL.update({"icelight": ("#7AD8FF", "#F0FFFF"), "starwarm": ("#FFC21E", "#FFFBE0"),
                 "lred": ("#FF2A3A", "#FFD8DC"), "lyellow": ("#FFC81E", "#FFFBE0"), "lgreen": ("#2EFF6A", "#E0FFE8"),
                 "lblue": ("#2E8CFF", "#E0F0FF"), "lpink": ("#FF3CC8", "#FFE0F6")})
SKINS.update({
 "klights": dict(glow="icelight", gem="starwarm", rim="#E0F6FF", pal={
    "BLUE":  ("#2A6AB0", "#86CCFF", "#CDEEFF", "#FFFFFF"),    # ice blade face
    "STEEL": ("#5A9AD0", "#D6F2FF", "#FFFFFF", "#FFFFFF"),    # frosted edge
    "NAVY":  ("#0A2A6A", "#2A60C0", "#6AA8F0", "#D0E8FF"),    # ice ridge
    "WHITE": ("#90A8C8", "#F0F8FF", "#FFFFFF", "#FFFFFF"),
    "MINT":  ("#03301A", "#0A7034", "#26B056", "#B0F4C0"),    # pine
    "GUN":   ("#020E06", "#0A2412", "#1A4426", "#6A9A7A"),    # wire
    "RED":   ("#4A0410", "#C8102A", "#FF4448", "#FFC8C0"),    # bow / velvet
    "WRAP":  ("#4A0410", "#B00E26", "#F03A44", "#FFC0BC"),
    "BRASS": ("#7A4200", "#F0B020", "#FFE060", "#FFFCE0")}),
})
# ===================== 5. HOLIDAY LIGHTS — a Christmas-tree garland kunai: a clear ice blade wrapped by a garland of glowing multicoloured
# bulbs; the guard is a pine wreath with lights and a big red bow; red velvet grip wound with the garland wire; the pommel ring is replaced
# by the golden tree-top star. Bulb colours are separate Neon meshes (Glow_l*) -> code can run a chaser. =====================
KL = dict(TIP=0.190, CY=0.036)
LKEYS = ("lred", "lyellow", "lgreen", "lblue", "lpink")
def build_lights():
    k = KitF("Kunai_HolidayLights", "klights")
    TIP = (0.0, KL["TIP"]); CY = KL["CY"]
    path, W, T = kun_blade(k, TIP, face=BLUE, edge=STEEL, inlay=NAVY, wmax=0.0295)
    k.gline(path, [0.1, 0.24, 0.4, 0.56, 0.72, 0.86, 0.95], lambda t: 0.0009, lambda t: T(t) + 0.0006 * (1 - t))
    # frost glints
    for (t, uf) in ((0.30, 0.55), (0.52, -0.6), (0.78, 0.35)):
        x, y = W(t) * uf, path(t)[1]; r = 0.0036
        k.plate(star_poly(x, y, [r] * 4, r * 0.25, math.pi / 2), face_z(W(t), T(t), x) - 0.0002, 0.0004, 0.0, WHITE, ink=False)
    # garland wire (wave on both faces) + bulbs at the wave
    c = lambda t: W(t) * 0.58 * math.sin(2 * math.pi * 2.1 * (t - 0.12))
    tsw = [0.14 + 0.80 * i / 22 for i in range(23)]
    face_decal(k, path, tsw, W, T, lambda t: c(t) - 0.0008, lambda t: c(t) + 0.0008, n=2, lift=0.0005, mat=GUN)
    for i, t in enumerate((0.20, 0.32, 0.44, 0.56, 0.68, 0.80)):
        u = c(t); x, y = u, path(t)[1]; z = face_z(W(t), T(t), u)
        ang = math.pi / 2 + (0.9 if (i % 2) else -0.9) + (0.0 if u > 0 else 0.0)
        L = 0.0108 * (1 - 0.25 * t)
        for s in (1, -1):
            bulb(k, x, y, s * (z + 0.0016), ang, LKEYS[i % 5], L=L, r=L * 0.42, sock=GUN, n=6)
    # ---- pine wreath guard with bulbs and a big red bow
    k.begin("Wreath", anim="Spin", axis="Z", speed=0, pivot=(0.0, CY, 0.0), note="static (lights chase via Neon colours)") if False else None
    torus(k, 0.0, CY, 0.0205, 0.0064, MINT, nu=20, nv=6, rz=0.85)
    for i in range(10):
        a = 2 * math.pi * (i + 0.5) / 10
        x, y = 0.0205 * math.cos(a), CY + 0.0205 * math.sin(a)
        for s in (1, -1):
            k.plate(star_poly(x, y, [0.0046, 0.0036] * 3, 0.0018, a), s * 0.0058, 0.0006, 0.0003, GUN, both=False) if False else None
        k.plate(ccw([(x + 0.0050 * math.cos(a + 0.9), y + 0.0050 * math.sin(a + 0.9)), (x + 0.0020 * math.cos(a + 2.4), y + 0.0020 * math.sin(a + 2.4)),
                     (x + 0.0050 * math.cos(a - 0.9 + math.pi), y + 0.0050 * math.sin(a - 0.9 + math.pi)), (x + 0.0020 * math.cos(a - 0.6), y + 0.0020 * math.sin(a - 0.6))]),
                0.0052, 0.0005, 0.0003, GUN)
    for i, ad in enumerate((-12, 28, 62, 118, 152, 192)):
        a = math.radians(ad)
        R_ = 0.0205 + 0.0060
        bulb(k, R_ * math.cos(a), CY + R_ * math.sin(a), 0.0, a, LKEYS[(i + 2) % 5], L=0.0112, r=0.0046, sock=GUN, n=6)
    # bow at the bottom (+X)
    BX, BY = 0.0270, CY
    for ang in (math.radians(-35), math.radians(35)):
        lp = bow_loop(BX, BY, ang + (0.0 if ang < 0 else 0.0), 0.0150, 0.0105)
        lp = bow_loop(BX, BY, ang * 2.2, 0.0190, 0.0135)
        puff(k, resample(lp, 16), 0.0046, RED, side=RED, d=(0.0016, 0.0006))
    for sgn in (-1, 1):
        tl = ccw([(BX, BY + sgn * 0.0020), (BX + 0.0190, BY + sgn * 0.0090), (BX + 0.0200, BY + sgn * 0.0040), (BX + 0.0160, BY + sgn * 0.0060), (BX + 0.0010, BY - sgn * 0.0010)])
        k.slab(tl, 0.0030, 0.0007, RED)
    k.slab(circle(BX, BY, 0.0050, 12), 0.0060, 0.0008, RED)
    k.plate(circle(BX, BY, 0.0030, 10), 0.0060, 0.0005, 0.0003, BRASS)
    # ---- collar + red velvet grip wound with the garland wire
    k.tube(0.0135, 0.0290, 0.0146, 0.0138, BRASS, n=12, ch=0.0008)
    k.tube(0.0180, 0.0235, 0.0152, 0.0144, RED, n=12, ch=0.0005, hull=False)
    base_handle(k, GUN, WRAP, BRASS, tilts=(0.30,))
    k.helix(-0.0850, 0.0120, 2.6, 0.0128, 0.0118, 0.0010, a0=0.4, mats=[GUN] * 5, n=4, spt=10, hull=False)
    pommel_neck(k, BRASS, RED)
    k.tube(-0.1080, -0.0980, 0.0090, 0.0082, BRASS, n=10, ch=0.0006)
    # ---- golden tree-top star pommel (twinkles)
    SY = -0.1190
    k.begin("Star", anim="Pulse", amp=0.10, freq=1.2, pivot=(0.0, SY, 0.0), note="tree-top star twinkles: scale 1 -> 1.10, 1.2 Hz; Neon core brightens")
    sp = star_poly(0.0, SY, [0.0215] * 5, 0.0100, -math.pi / 2 - math.pi)
    puff(k, sp, 0.0060, BRASS, side=BRASS, d=(0.0024, 0.0008))
    gemshape(k, star_poly(0.0, SY, [0.0110] * 5, 0.0052, -math.pi / 2 - math.pi), 0.0055, 0.0018, 0.0022)
    k.end()
    fx = bfx(TIP, CY, (0, 0.090, 0.0046), (0, 0.150, 0.0030), ew=0.026, ey=0.083,
             extra={"Wreath": (0.0, CY, 0.0060), "Bow": (BX, BY, 0.0060), "Star": (0.0, SY, 0.0070)})
    body = finishA(k, fx, TIP)
    ramp_tweak("klights", "BLUE", 0.024, TIP[1], [(0.0, "#C8E8FF"), (1.0, "#FFFFFF")], gy=GYA)
    return body
BUILDERS["Kunai_HolidayLights"] = build_lights; NAMES["Kunai_HolidayLights"] = "k5_lights"
