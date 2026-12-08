# BladeArena — masterpiece skin «Chandelier / Люстра» (concept S2 -> final) on the Royal Stiletto H v4 base.
# Idea: a palace crystal chandelier IS the guard — gold scroll arms with 4 burning candles, cascading crystal pendants,
# a ruby rosette medallion and a spinning crystal crown-tier around the blade root; the blade is faceted crystal
# (painted refraction streaks + glints), velvet-and-gold grip, crystal-drop pommel.
# Units m, +Y = tip, X = across (side view), Z = thickness (x FAT in finishT). Anchors as H v4: Grip (0,-0.020), Trail y -0.124.
# exec() in Blender: exec kn2_run.py -> exec mpc_chandelier.py -> c_build(); c_wip("v1"); c_final()   (or run mpc_job.py in background)
import bpy, math, json
from mathutils import Vector, Matrix
OUT_IMG = ROOT + r"\docs\references\weapons\masterpiece\chandelier"
MOD = ROOT + r"\assets\models\masterpiece\chandelier"
OUT_TEX = MOD
TAG = "Chandelier"; SK = "chandelier_mp"
if "CRYD" not in SLOTS: SLOTS.append("CRYD")
CRYD = SLOTS.index("CRYD")
_PAL0.setdefault("CRYD", ("#120C46", "#3436A8", "#7A8CF2", "#E4ECFF")); PAL.setdefault("CRYD", _PAL0["CRYD"])
GLOW_COL.update({"candlemp": ("#FF7A12", "#FFF0B0"), "rubymp": ("#FF1A4E", "#FFE2EA")})
SKINS[SK] = dict(glow="candlemp", gem="rubymp", rim="#FFE2C0", pal={
    "BRASS": ("#6E3600", "#E0A21A", "#FFDA5A", "#FFFBE0"), "WHITE": ("#2A2E96", "#86B2FF", "#E4F2FF", "#FFFFFF"),
    "BLUE": ("#2A3C9E", "#6CC4FF", "#D4F6FF", "#FFFFFF"), "CRYD": ("#1A0A5A", "#4A34C8", "#9A8CFF", "#F0E8FF"),
    "NAVY": ("#24030E", "#5A0A26", "#961E44", "#F08EAA"), "WRAP": ("#1A020A", "#48081E", "#82163A", "#E07898"),
    "RED": ("#8A6A44", "#F0DEC0", "#FFF8EA", "#FFFFFF"), "GUN": ("#12040A", "#2E0C18", "#56202E", "#B07A8A"),
    "STEEL": ("#5A78B8", "#CFE6FF", "#FFFFFF", "#FFFFFF")})
GRIP_H, TRAIL_H = (0.0, -0.020), -0.124
P = dict(Y0=0.052, TIP=0.246, C=0.040, HOOP_Y=0.066, HOOP_R=0.0190, hoop_n=8, xo=0.047, xi=0.0315, swag=False, helix=True,
         stars=True, gline=False, bw=0.0046, fl=(0.0225, 0.0118), hull_small=False, pend=(0.0150, 0.0175, 0.0160), pend_w=(0.0098, 0.0110, 0.0094), spin=40)

def bez(p0, p1, p2, p3, n):
    return [tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3))
            for t in [i / (n - 1) for i in range(n)]]

def curve_y(pts, x):
    """y of a polyline at |x| (pts monotonic in |x|)."""
    for a, b in zip(pts, pts[1:]):
        xa, xb = abs(a[0]), abs(b[0])
        if min(xa, xb) <= x <= max(xa, xb) and xa != xb:
            f = (x - xa) / (xb - xa); return a[1] + (b[1] - a[1]) * f
    return pts[-1][1]

def star4(cx, cy, rx, ry, rin):
    pts = []
    for i in range(8):
        a = math.pi / 4 * i
        r = (rx if i % 4 == 0 else ry) if i % 2 == 0 else rin
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return ccw(pts)

def flame_poly(cx, y0, L, Wd, lean=0.0007, n=7):
    R = []; Lf = []
    for i in range(n + 1):
        f = i / n; y = y0 + L * f
        hw = 0.5 * Wd * (math.sin(0.5 * math.pi * min(1.0, f / 0.30)) ** 0.8 if f < 0.30 else ((1 - f) / 0.70) ** 0.85)
        x = cx + lean * math.sin(math.pi * f)
        R.append((x + hw, y)); Lf.append((x - hw, y))
    return ccw([R[0]] + R[1:-1] + [R[-1]] + Lf[1:-1][::-1])

def flame(k, cx, y0, L, Wd):
    s0 = snap(k)
    k.slab(flame_poly(cx, y0, L, Wd), 0.0010, 0.0, BLUE, hull=False, glow=True, ink=False)
    s1 = snap(k)
    k.slab(flame_poly(cx, y0, L * 0.92, Wd * 0.86), 0.0010, 0.0, BLUE, hull=False, glow=True, ink=False)
    xform_since(k, s1, rotY_about((cx, 0.0, 0.0), math.pi / 2))

def candle(k, xc, yb, wax=0.0105):
    k.lathe([(yb - 0.0018, 0.0024), (yb - 0.0004, 0.0058), (yb + 0.0010, 0.0064), (yb + 0.0018, 0.0036)], [BRASS, INK, BRASS], n=8, cx=xc)
    k.lathe([(yb + 0.0016, 0.0036), (yb + 0.0040, 0.0039), (yb + 0.0046, 0.0033)], [BRASS, INK], n=8, cx=xc, hull=False)
    yt = yb + 0.0040 + wax
    k.lathe([(yb + 0.0040, 0.0029), (yt - 0.0010, 0.0030), (yt, 0.0022), (yt + 0.0001, 0.0002)], [RED, RED, RED], n=8, cx=xc)
    return yt

def pendant(k, xc, ytop, L, Wd, n=6):
    k.lathe([(ytop - 0.0014, 0.0002), (ytop - 0.0032, 0.0022), (ytop - 0.0050, 0.0002)], [WHITE, WHITE], n=4, cx=xc, rot=0.0, hull=P['hull_small'])
    yd = ytop - 0.0052
    k.lathe([(yd, 0.0004), (yd - 0.0014, 0.0018), (yd - 0.36 * L, Wd / 2), (yd - L, 0.0002)], [WHITE, WHITE, WHITE], n=n, cx=xc, rot=0.0)
    return yd - L

def hoop(k, cy, R, r, n=20, mat=BRASS):
    rings = []
    for i in range(n):
        a = 2 * math.pi * i / n; c = Vector((R * math.cos(a), cy, R * math.sin(a) / FAT))
        rad = Vector((math.cos(a), 0, math.sin(a) / FAT)).normalized(); up = Vector((0, 1, 0))
        rings.append([tuple(c + rad * r * math.cos(q * math.pi / 2 + math.pi / 4) + up * r * math.sin(q * math.pi / 2 + math.pi / 4)) for q in range(4)])
    return k.loft(rings, mat, closed=True, hull=True)

def grip_mp(k, y0, y1, core, wrap, ring, rx=0.0108, rz=0.0096, count=5, tilts=(0.4, -0.4), ring_at=2):
    k.tube(y0, y1, rx - 0.0012, rz - 0.0012, core, n=10, ink=False)
    Lw = (y1 - y0 - 0.0090 - (count - 1) * 0.0022) / (count - 1)
    k.wraps2(y0 + 0.0010, count, Lw, 0.0022, rx, rz, wrap, ring_at=ring_at, ring_mat=ring, tilts=tilts)

def crystal_tweak(slot, y0=None, y1=None, base_mul="#FFFFFF", tip_col="#FFFFFF", tip_amt=0.0, streak=0.75, freq=22.0, dirx=1.7,
                  sharp=10.0, thin=0.55, ph2=0.0055, dark=0.0, dark_col="#5A4AC8"):
    """painted crystal: gradient along Y + diagonal refraction streaks (bright band + thin second line), chevron about the axis."""
    m = bpy.data.materials[f"KS1_{SK}_{slot}"]; nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n_ for n_ in N if n_.type == 'EMISSION'][0]; col = em.inputs['Color'].links[0].from_socket
    tc = [n_ for n_ in N if n_.type == 'TEX_COORD'][0]
    sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    def mnode(op, a=None, b=None, va=None, vb=None, clamp=False):
        n_ = N.new('ShaderNodeMath'); n_.operation = op; n_.use_clamp = clamp
        if a is not None: L(a, n_.inputs[0])
        elif va is not None: n_.inputs[0].default_value = va
        if b is not None: L(b, n_.inputs[1])
        elif vb is not None: n_.inputs[1].default_value = vb
        return n_.outputs[0]
    if y0 is not None:
        mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = y0; mr.inputs['From Max'].default_value = y1
        L(sp.outputs['Y'], mr.inputs['Value'])
        rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'EASE'
        cr.elements[0].position = 0.0; cr.elements[0].color = (*srgb(base_mul), 1); cr.elements[1].position = 0.6; cr.elements[1].color = (1, 1, 1, 1)
        L(mr.outputs['Result'], rp.inputs['Fac'])
        mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
        L(col, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7]); col = mul.outputs[2]
        if tip_amt > 0:
            tm = N.new('ShaderNodeMapRange'); tm.inputs['From Min'].default_value = 0.6; tm.inputs['From Max'].default_value = 1.0
            tm.inputs['To Max'].default_value = tip_amt; L(mr.outputs['Result'], tm.inputs['Value'])
            scr = N.new('ShaderNodeMix'); scr.data_type = 'RGBA'; scr.blend_type = 'SCREEN'
            L(tm.outputs['Result'], scr.inputs[0]); L(col, scr.inputs[6]); scr.inputs[7].default_value = (*srgb(tip_col), 1); col = scr.outputs[2]
    if streak > 0:
        ax = mnode('ABSOLUTE', sp.outputs['X'])
        d = mnode('MULTIPLY_ADD', ax, None, vb=dirx); N_ = d.node; L(sp.outputs['Y'], N_.inputs[2])
        def band_(phase, sh):
            ang = mnode('MULTIPLY', mnode('ADD', d, vb=phase), vb=freq * 2 * math.pi)
            s = mnode('SINE', ang); s = mnode('MAXIMUM', s, vb=0.0)
            return mnode('POWER', s, vb=sh)
        b1 = band_(0.0, sharp); b2 = mnode('MULTIPLY', band_(ph2, sharp * 6), vb=thin)
        if dark > 0:
            b3 = mnode('MULTIPLY', band_(-0.010, sharp * 0.7), vb=dark)
            dk = N.new('ShaderNodeMix'); dk.data_type = 'RGBA'; dk.blend_type = 'MULTIPLY'
            L(b3, dk.inputs[0]); L(col, dk.inputs[6]); dk.inputs[7].default_value = (*srgb(dark_col), 1); col = dk.outputs[2]
        f = mnode('MULTIPLY', mnode('ADD', b1, b2, clamp=True), vb=streak)
        scr2 = N.new('ShaderNodeMix'); scr2.data_type = 'RGBA'; scr2.blend_type = 'SCREEN'
        L(f, scr2.inputs[0]); L(col, scr2.inputs[6]); scr2.inputs[7].default_value = (1, 1, 1, 1); col = scr2.outputs[2]
    L(col, em.inputs['Color'])

def build_chandelier():
    k = KitK2(TAG, SK)
    Y0, TIPY, Cy = P["Y0"], P["TIP"], P["C"]
    # ---------------- crystal blade: faceted diamond section, crystal shoulder, deep sapphire core
    path = lambda t: (0.0, Y0 + (TIPY - Y0) * t)
    W = lambda t: (0.0084 + P['bw'] * sm(t / 0.07)) * (1 - max(0.0, (t - 0.07) / 0.93) ** 1.15) + 0.0003
    T = lambda t: 0.0050 * (1 - t) ** 0.55 + 0.0004
    ts = [0, .07, .15, .26, .38, .5, .62, .74, .84, .92, .97, 1]
    cblade(k, path, ts, W, W, T, edge=WHITE, face=BLUE, inlay=CRYD)
    tY = lambda y: (y - Y0) / (TIPY - Y0)
    if P["gline"]: k.gline(path, [0.18, .3, .45, .6, .74], lambda t: 0.0007, lambda t: T(t) + 0.0004)
    if P["stars"]:
        for (y, rx, ry) in ((0.122, 0.0024, 0.0064), (0.190, 0.0017, 0.0046)):
            k.plate(star4(0.0, y, rx, ry, 0.0007), T(tY(y)) + 0.0002, 0.0004, 0.0, CRYD, ink=False, glow=True)
    # ricasso: gold filigree shield + burgundy enamel + ruby, gold scrolls
    zr = T(tY(0.072)) + 0.0004
    rp = ccw([(-0.0088, 0.0715), (0.0088, 0.0715), (0.0070, 0.0820), (0.0, 0.0950), (-0.0070, 0.0820)])
    k.plate(rp, zr, 0.0007, 0.0005, BRASS)
    k.plate(inset(rp, 0.0018), zr + 0.0007, 0.0004, 0.0004, NAVY)
    k.gem(0, 0.0790, 0.0024, zr + 0.0011, h=0.0014, n=6, bezel=None)
    for s in (1, -1):
        k.ribbon([(s * 0.0010, 0.0860), (s * 0.0042, 0.0838), (s * 0.0050, 0.0790), (s * 0.0032, 0.0752)], 0.0009, zr + 0.0011, 0.0004, BRASS)
    # crown collar around the blade root (the spinning crown-tier rides on it)
    k.lathe([(0.0550, 0.0070), (0.0562, 0.0112), (0.0600, 0.0128), (0.0650, 0.0126), (0.0682, 0.0104), (0.0702, 0.0080)],
            [INK, BRASS, BRASS, BRASS, INK], n=10)
    # ---------------- chandelier medallion: gold rosette, burgundy enamel, big ruby
    k.ringz(0, Cy, lambda a: 0.0178 + 0.0020 * math.cos(8 * a), 0.0, 0.0068, ch=0.0007, mat=BRASS, n=24)
    k.ring(0, Cy, 0.0138, 0.0094, 0.0073, 0.0, NAVY, n=24, ink=False, hull=False)
    k.ring(0, Cy, 0.0098, 0.0087, 0.0077, 0.0, BRASS, n=16, ink=False, hull=False)
    k.gem(0, Cy, 0.0078, 0.0078, h=0.0034, n=8, a0=math.pi / 8, bezel=None)
    # collar between grip and medallion
    k.lathe([(0.0105, 0.0106), (0.0122, 0.0124), (0.0190, 0.0120), (0.0215, 0.0104), (0.0240, 0.0084)], [INK, BRASS, BRASS, INK], n=10)
    # ---------------- arms + candles (static), flames (Pulse)
    xo, xi = P["xo"], P["xi"]; arms = {}
    for s in (1, -1):
        ao = bez((s * 0.0135, Cy - 0.0055), (s * 0.026, Cy - 0.020), (s * (xo - 0.004), Cy - 0.016), (s * xo, Cy + 0.0010), 10)
        curve_strip(k, ao, [0.0054 - 0.0020 * i / 9 for i in range(10)], 0.0034, 0.0007, BRASS)
        ai = bez((s * 0.0130, Cy + 0.0080), (s * 0.022, Cy + 0.0070), (s * xi, Cy + 0.0090), (s * xi, Cy + 0.0160), 8)
        curve_strip(k, ai, [0.0046 - 0.0014 * i / 7 for i in range(8)], 0.0032, 0.0007, BRASS)
        arms[s] = ao
    tops = {}
    for s in (1, -1):
        tops[(s, "o")] = candle(k, s * xo, Cy + 0.0020)
        tops[(s, "i")] = candle(k, s * xi, Cy + 0.0170)
    k.begin("Flames", anim="Pulse", amp=0.08, freq=5.0, pivot=(0.0, Cy + 0.030, 0.0),
            note="4 candle flames flicker: scale +-8% 5 Hz with random phase per flame + Neon brightness / PointLight 2-3 (warm #FFA02A)")
    for (s, w_), yt in tops.items():
        flame(k, s * (xo if w_ == "o" else xi), yt + 0.0003, P['fl'][0], P['fl'][1])
    k.end()
    # ---------------- crystal pendants (Sway)
    k.begin("Prisms", anim="Sway", axis="Z", amp=6, freq=1.2, pivot=(0.0, Cy, 0.0),
            note="crystal pendants swing +-6 deg 1.2 Hz about the medallion; on throw +-14 deg + chime/glint")
    L1, L2, L3 = P["pend"]; W1, W2, W3 = P["pend_w"]
    for s in (1, -1):
        for (x, L_, Wd) in ((0.0230, L1, W1), (0.0350, L2, W2)):
            pendant(k, s * x, curve_y(arms[s], x) - 0.0006, L_, Wd)
        pendant(k, s * xo, Cy + 0.0016, L3, W3)
    k.end()
    # ---------------- crown tier: gold hoop with hanging crystal drops (Spin about the blade axis)
    hy, hr = P["HOOP_Y"], P["HOOP_R"]
    k.begin("Crown", anim="Spin", axis="Y", speed=P["spin"], pivot=(0.0, hy, 0.0),
            note=f"crystal crown-tier turns slowly around the blade axis {P['spin']} deg/s (x4 while flying); rides on the gold collar, no clipping")
    hoop(k, hy, hr, 0.0013, n=16)
    nH = P["hoop_n"]
    for i in range(nH):
        a = 2 * math.pi * (i + 0.5) / nH; x, z = hr * math.cos(a), hr * math.sin(a) / FAT
        s0 = snap(k)
        k.lathe([(hy - 0.0004, 0.0002), (hy - 0.0016, 0.0016), (hy - 0.0028, 0.0002)], [WHITE, WHITE], n=4, rot=0.0, hull=False)
        k.lathe([(hy - 0.0028, 0.0002), (hy - 0.0038, 0.0017), (hy - 0.0062, 0.0025), (hy - 0.0105, 0.0001)], [WHITE, WHITE, WHITE], n=4, rot=0.0, hull=False)
        xform_since(k, s0, Matrix.Translation((x, 0, z)))
    for i in range(4):
        a = 2 * math.pi * i / 4; c, sn = math.cos(a), math.sin(a) / FAT
        rings = []
        for r_ in (0.0133, hr - 0.0008):
            p = Vector((r_ * c, hy, r_ * sn)); t_ = Vector((-math.sin(a), 0, math.cos(a) / FAT)).normalized() * 0.0007
            rings.append([tuple(p + t_ + Vector((0, 0.0007, 0))), tuple(p - t_ + Vector((0, 0.0007, 0))), tuple(p - t_ - Vector((0, 0.0007, 0))), tuple(p + t_ - Vector((0, 0.0007, 0)))])
        k.loft(rings, BRASS, cap0=BRASS, cap1=BRASS, hull=False)
    k.end()
    # ---------------- velvet grip with gold filigree wire
    grip_mp(k, -0.092, 0.012, NAVY, WRAP, BRASS)
    if P["helix"]:
        k.helix(-0.0885, 0.0085, 2.5, 0.0114, 0.0102, 0.0006, mats=[BRASS] * 4, n=4, spt=9, hull=False)
    # ---------------- pommel: gold cap, burgundy bead, faceted crystal drop with ruby + gold prongs
    k.lathe([(-0.0905, 0.0098), (-0.0925, 0.0122), (-0.0985, 0.0128), (-0.1015, 0.0100), (-0.1032, 0.0068)], [BRASS, BRASS, BRASS, INK], n=10)
    k.lathe([(-0.1030, 0.0050), (-0.1040, 0.0068), (-0.1068, 0.0068), (-0.1078, 0.0050)], [INK, NAVY, INK], n=10)
    k.lathe([(-0.1076, 0.0040), (-0.1088, 0.0086), (-0.1140, 0.0120), (-0.1192, 0.0100), (-0.1300, 0.0002)], [WHITE] * 4, n=8, rot=0.0)
    k.gem(0, -0.1142, 0.0034, 0.0120 * 0.72, h=0.0016, n=6, bezel=BRASS, bezel_w=0.0009)
    for s in (1, -1):
        k.slab(leaf_poly((s * 0.0070, -0.1080), (s * 0.0112, -0.1160), 0.0030, n=5)[0], 0.0022, 0.0005, BRASS)
    fx = {"Aura": (0, -0.020), "EdgeA": (W(0.1), Y0 + 0.02), "EdgeB": (0, TIPY), "EdgeC": (-W(0.1), Y0 + 0.02),
          "EnergyA": (0, 0.110, T(tY(0.11)) + 0.0004), "EnergyB": (0, 0.200, T(tY(0.2)) + 0.0004), "Spark": (0, TIPY),
          "Ring": (0, hy), "Prisms": (0, Cy - 0.014), "Pommel": (0, -0.118), "Medallion": (0, Cy, 0.0110)}
    for i, ((s, w_), yt) in enumerate(sorted(tops.items())):
        fx[f"Candle{i + 1}"] = (s * (xo if w_ == "o" else xi), yt + 0.006)
    body = finishT(k, fx, grip=GRIP_H, tip=(0.0, TIPY), trail_y=TRAIL_H)
    sh = -GRIP_H[1]
    crystal_tweak("BLUE", Y0 + sh, TIPY + sh, base_mul="#A888FF", tip_col="#E8FFFF", tip_amt=0.40, streak=1.0, freq=18.0, dirx=1.8, sharp=6.0, dark=0.55)
    crystal_tweak("CRYD", Y0 + sh, TIPY + sh, base_mul="#C080FF", tip_col="#B8E0FF", tip_amt=0.45, streak=0.55, freq=21.0, dirx=1.8, sharp=9.0)
    crystal_tweak("WHITE", streak=0.8, freq=55.0, dirx=1.3, sharp=6.0, dark=0.45)
    return body

BUILDERS[TAG] = build_chandelier; NAMES[TAG] = "chandelier"

def c_build(**kw):
    P.update(kw)
    c = bpy.data.collections.get(f"KN2_{TAG}")
    if c:
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    return build([TAG])[TAG]

def pose_c(body, mode):
    if mode == "low":
        body.matrix_world = Matrix.Rotation(math.radians(-38), 4, 'Z') @ Matrix.Rotation(math.radians(-58), 4, 'X') @ Matrix.Rotation(math.radians(-35), 4, 'Y')
        body.location = (0, 0, 0)
    else: pose(body, mode)

def c_render(mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(TAG)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{TAG}_Body"]; keep = body.matrix_world.copy()
    pose_c(body, mode); frame(cam, body, 1.10 if mode == "low" else 1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def c_wip(ver, samples=16, modes=("hero", "side", "low")):
    for m in modes: c_render(m, OUT_IMG + rf"\_wip\{ver}_{m}.png", res=(1200, 750), samples=samples)

def c_final(samples=64):
    st = stats(TAG)
    bake_export(TAG)
    set_preview(TAG, True)
    for m in ("hero", "side", "low"): c_render(m, OUT_IMG + rf"\chandelier_{m}.png", samples=samples)
    for i, ph in enumerate((0.0, 1.0)):
        keep = anim_pose(TAG, ph)
        c_render("side", OUT_IMG + rf"\_wip\motion{i}.png", res=(1400, 875), samples=32)
        c_render("hero", OUT_IMG + rf"\_wip\motion_hero{i}.png", res=(1200, 750), samples=32)
        for o, m in keep: o.matrix_basis = m
    set_preview(TAG, False)
    bpy.context.view_layer.update(); body = bpy.data.objects[f"{TAG}_Body"]
    pts = [o.matrix_world @ Vector(c) for o in all_meshes(body) for c in o.bound_box]
    st["len"] = round(max(p.y for p in pts) - min(p.y for p in pts), 4); st["wid"] = round(max(p.x for p in pts) - min(p.x for p in pts), 4)
    st["anchors"] = {n: [round(v, 4) for v in bpy.data.objects[f"{TAG}_{n}"].location] for n in ("Grip", "Tip", "TrailA", "TrailB")}
    anims = {}
    for o in bpy.data.objects:
        if o.name.startswith(TAG + "_Anim_") and "Anim" in o.keys():
            d = {k_: o[k_] for k_ in ("Anim", "Axis", "Speed", "Amp", "Freq", "Note") if k_ in o.keys()}
            d["pivot_rel_body"] = [round(v, 5) for v in o.location]; d["children"] = sorted(c.name for c in o.children); anims[o.name] = d
    json.dump(anims, open(MOD + r"\anim_parts.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    json.dump(st, open(OUT_IMG + r"\_wip\_stats.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    return st
