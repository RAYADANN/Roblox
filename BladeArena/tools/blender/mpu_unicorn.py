# BladeArena — masterpiece skin «Unicorn / Единорог» (concept S3 -> final) on the Royal Stiletto (H v4) base.
# Idea: the stiletto IS a twisted unicorn horn (iridescent pearl, two gold spiral grooves, neon line); the guard IS the unicorn
# head in a gold bridle with a crown-jewel at the horn base; a rainbow mane streams back over the handle.
# Moving parts: Mane (Sway), Sparkles (Orbit around the horn), Crystal (Pulse, jewel at the horn base).
# Units m, +Y = towards tip, +X = bottom in the side view, Z = thickness (x FAT in finishT). Anchors as Royal Stiletto v4:
# Grip (0,-0.020) pre-shift -> (0,0,0); Trail y -0.124 -> TrailA/B (+-0.007,-0.104); Tip = horn point.
# exec() in Blender:  exec(kn2_run.py); exec(mpu_unicorn.py); u_build(); u_wip("v1") ...   (background: mpu_job.py)
import bpy, math, json
from mathutils import Vector, Matrix
OUT_IMG = ROOT + r"\docs\references\weapons\masterpiece\unicorn"
MOD = ROOT + r"\assets\models\masterpiece\unicorn"
OUT_TEX = MOD
TAG = "Unicorn"
GRIP_U, TRAIL_U = (0.0, -0.020), -0.124
GY = -GRIP_U[1]
for _s in ("MINT", "VIOL", "PEACH"):
    if _s not in SLOTS: SLOTS.append(_s)
MINT, VIOL, PEACH = SLOTS.index("MINT"), SLOTS.index("VIOL"), SLOTS.index("PEACH")
_PAL0.setdefault("MINT", ("#035A48", "#14C89A", "#5CF5C8", "#E0FFF4")); PAL.setdefault("MINT", _PAL0["MINT"])
_PAL0.setdefault("VIOL", ("#3A0E8A", "#8A3CF0", "#BE8AFF", "#F2E6FF")); PAL.setdefault("VIOL", _PAL0["VIOL"])
_PAL0.setdefault("PEACH", ("#8A3A00", "#FF8A1E", "#FFC060", "#FFF2D8")); PAL.setdefault("PEACH", _PAL0["PEACH"])
GLOW_COL.update({"unisparkle": ("#4AEEFF", "#F2FFFF"), "unijewel": ("#FF2EC0", "#FFE6F8")})
P = dict(TIP=0.246, HY0=0.060, HR=0.0105, TURNS=2.5, LOBE=0.22, NR=36, HEAD_H=0.0062, mane=1.0, PAL=None)
PAL_U = {
    "STEEL": ("#6A5AB0", "#E6DEFF", "#FFFFFF", "#FFFFFF"),   # horn pearl (iridescent ramp on top)
    "WHITE": ("#7E6CC0", "#ECE6FF", "#FFFFFF", "#FFFFFF"),   # head pearl
    "BRASS": ("#8A4400", "#F0B020", "#FFE470", "#FFFBE0"),   # gold
    "NAVY":  ("#0C0628", "#24126A", "#4A2CB4", "#B4A0FF"),   # handle core, deep indigo
    "WRAP":  ("#1C0636", "#4C1286", "#8A3AD8", "#E2C2FF"),   # violet leather wraps
    "RED":   ("#6A0040", "#E0157F", "#FF5AB4", "#FFD6EE"),   # hot pink
    "BLUE":  ("#02307A", "#1286E8", "#4CC8FF", "#D8F6FF"),   # sky
    "GUN":   ("#100626", "#28144E", "#48307E", "#A898D8"),   # eye / nostril dark violet
    "MINT":  ("#024A3A", "#0CB886", "#3EEDB8", "#D8FFF0"), "VIOL": ("#2A0870", "#7428E6", "#A870FF", "#EEE0FF"),
    "PEACH": ("#7A2C00", "#FF7410", "#FFAE40", "#FFEED0")}
SKINS["unicorn_mp"] = dict(glow="unisparkle", gem="unijewel", rim="#FFE2FF", pal=PAL_U)

def to_gem(k, objs):
    objs = objs if isinstance(objs, (list, tuple)) else [objs]
    for o in objs:
        for lst in (k.glow, k.parts, k.hull):
            if o in lst: lst.remove(o)
        k.gems.append(o)

def ramp_tweak(skin, slot, y0, y1, stops, scr=None):
    """painted material x colour ramp along object Y (pre-shift y0 -> y1; stops [(f, hex)]); scr=(hex, amt, f_from) screens towards y1."""
    m = bpy.data.materials[f"KS1_{skin}_{slot}"]; nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n for n in N if n.type == 'EMISSION'][0]; src = em.inputs['Color'].links[0].from_socket
    tc = [n for n in N if n.type == 'TEX_COORD'][0]
    sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = y0 + GY; mr.inputs['From Max'].default_value = y1 + GY
    L(sp.outputs['Y'], mr.inputs['Value'])
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = stops[0][0]; cr.elements[0].color = (*srgb(stops[0][1]), 1)
    cr.elements[1].position = stops[-1][0]; cr.elements[1].color = (*srgb(stops[-1][1]), 1)
    for p_, c_ in stops[1:-1]:
        e = cr.elements.new(p_); e.color = (*srgb(c_), 1)
    L(mr.outputs['Result'], rp.inputs['Fac'])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7]); out = mul.outputs[2]
    if scr:
        col, amt, ff = scr
        tm = N.new('ShaderNodeMapRange'); tm.inputs['From Min'].default_value = ff; tm.inputs['From Max'].default_value = 1.0
        tm.inputs['To Max'].default_value = amt; L(mr.outputs['Result'], tm.inputs['Value'])
        s_ = N.new('ShaderNodeMix'); s_.data_type = 'RGBA'; s_.blend_type = 'SCREEN'
        L(tm.outputs['Result'], s_.inputs[0]); L(out, s_.inputs[6]); s_.inputs[7].default_value = (*srgb(col), 1); out = s_.outputs[2]
    L(out, em.inputs['Color'])

def puff(k, poly, h, mat, side=None, d=(0.0018, 0.0006), zc=0.0, hull=True):
    """rounded ('pillow') slab: straight side wall |z|<=0.45h, rounded shoulders inset to the flat top at z=+-h."""
    side = mat if side is None else side
    i1 = inset(poly, d[1]); i2 = inset(poly, d[0])
    rings = [[(x, y, zc - h) for x, y in i2], [(x, y, zc - h * 0.82) for x, y in i1], [(x, y, zc - h * 0.42) for x, y in poly],
             [(x, y, zc + h * 0.42) for x, y in poly], [(x, y, zc + h * 0.82) for x, y in i1], [(x, y, zc + h) for x, y in i2]]
    segs = [mat, mat, side, mat, mat]
    n = len(poly); verts = []; faces = []; fm = []
    for r in rings: verts += r
    for kk in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((kk * n + i, kk * n + j, (kk + 1) * n + j, (kk + 1) * n + i)); fm.append(segs[kk])
    faces.append(tuple(reversed(range(n)))); fm.append(mat)
    faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n))); fm.append(mat)
    return k._mk(verts, faces, fm, hull, False)

def glow_line(k, pts, w, z, both=True):
    """thin flat glowing strip lying at depth z (and -z)."""
    out = []
    for s in ((1, -1) if both else (1,)):
        P_ = []; N_ = []
        for i, p in enumerate(pts):
            a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)]); d = (b - a).normalized()
            P_.append(p); N_.append((-d.y, d.x))
        ws = w if isinstance(w, (list, tuple)) else [w] * len(pts)
        rings = [[(p[0] + nv[0] * u * ww / 2, p[1] + nv[1] * u * ww / 2, s * z + dz) for (u, dz) in ((1, 0.00015), (1, -0.00015), (-1, -0.00015), (-1, 0.00015))]
                 for p, nv, ww in zip(P_, N_, ws)]
        out.append(k.loft(rings, BLUE, cap0=BLUE, cap1=BLUE, hull=False, glow=True))
    return out

def lock(k, pts, wf, tf, zc, mat, sec_n=6):
    """one mane lock: lens-section loft along a 2D path; wf/tf(f) = width / half-thickness."""
    n = len(pts); rings = []
    sec = [(1.0, 0.0), (0.45, 0.9), (-0.45, 0.9), (-1.0, 0.0), (-0.45, -0.9), (0.45, -0.9)]
    for i, p in enumerate(pts):
        f = i / (n - 1); a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(n - 1, i + 1)]); d = (b - a).normalized()
        nn = Vector((-d.y, d.x)); W = wf(f) / 2; T = tf(f)
        rings.append([(p[0] + nn.x * W * u, p[1] + nn.y * W * u, zc + T * v) for (u, v) in sec])
    return k.loft(rings, mat, cap0=mat, cap1=mat, hull=True)

def horn_pt(t, a, r_scale=1.0):
    r = (P["HR"] * (1 - t) ** 0.9 + 0.0003) * r_scale
    tw = 2 * math.pi * P["TURNS"] * t; rr = r * (1 + P["LOBE"] * math.cos(2 * a))
    y = P["HY0"] + (P["TIP"] - P["HY0"]) * t
    return (rr * math.cos(a + tw), y, rr * math.sin(a + tw) * 0.78)

def build_horn(k):
    n = 12; NR = P["NR"]; rings = []
    for i in range(NR + 1):
        t = (i / NR) ** 0.92
        rings.append([horn_pt(t, 2 * math.pi * j / n) for j in range(n)])
    mats = [BRASS if j in (2, 3, 8, 9) else STEEL for j in range(n)]
    k.loft(rings, lambda i: mats[i], cap0=STEEL, cap1=None)
    # neon line running in one gold groove (the other groove stays plain gold)
    gr = []
    for i in range(NR + 1):
        t = (i / NR) ** 0.92
        if t > 0.93: break
        c = Vector(horn_pt(t, math.pi / 2, 1.0)); cn = Vector(horn_pt(t, math.pi / 2, 1.0)); cn.y = 0
        rad = cn.normalized() if cn.length > 1e-6 else Vector((1, 0, 0))
        c = c + rad * 0.00035; rr = 0.00055 * (1 - 0.6 * t)
        tg = Vector((0, 1, 0)); b2 = tg.cross(rad).normalized()
        gr.append([tuple(c + rad * rr * math.cos(2 * math.pi * q / 4) + b2 * rr * math.sin(2 * math.pi * q / 4)) for q in range(4)])
    k.loft(gr, lambda i: 0, cap0=0, cap1=0, hull=False, glow=True)

HEAD = [(-0.0100, 0.0440), (-0.0062, 0.0515), (-0.0012, 0.0585), (0.0060, 0.0660), (0.0150, 0.0740), (0.0240, 0.0815),
        (0.0310, 0.0870), (0.0362, 0.0896), (0.0402, 0.0880), (0.0418, 0.0838), (0.0405, 0.0790), (0.0378, 0.0762),
        (0.0372, 0.0728), (0.0350, 0.0690), (0.0322, 0.0630), (0.0318, 0.0540), (0.0300, 0.0445), (0.0255, 0.0360),
        (0.0190, 0.0290), (0.0145, 0.0200), (0.0125, 0.0110), (-0.0125, 0.0110), (-0.0138, 0.0220), (-0.0132, 0.0340)]

def build_head(k):
    h = P["HEAD_H"]
    puff(k, ccw(HEAD), h, WHITE, d=(0.0020, 0.0007))
    # jowl / cheek contour and the muzzle
    k.plate(ell(0.0232, 0.0450, 0.0090, 0.0100, 0.35, 14), h, 0.0005, 0.0005, WHITE)
    mz = ccw([(0.0290, 0.0830), (0.0340, 0.0880), (0.0390, 0.0884), (0.0410, 0.0840), (0.0398, 0.0792), (0.0370, 0.0768),
              (0.0330, 0.0770), (0.0300, 0.0790)])
    k.plate(mz, h, 0.0005, 0.0004, RED)
    k.plate(ell(0.0368, 0.0836, 0.0024, 0.0014, 0.9, 10), h + 0.0005, 0.0004, 0.0, GUN, ink=False)        # nostril
    k.ribbon([(0.0392, 0.0768), (0.0370, 0.0760), (0.0350, 0.0766)], 0.0007, h + 0.0004)               # mouth line
    # eye: big almond, dark violet, sky iris, white glints, lashes
    ex, ey, ea = 0.0128, 0.0505, 0.70
    k.plate(ell(ex, ey, 0.0088, 0.0056, ea, 16), h, 0.0006, 0.0004, GUN)
    k.plate(ell(ex + 0.0012, ey + 0.0006, 0.0046, 0.0044, ea, 12), h + 0.0005, 0.0004, 0.0, BLUE, ink=False)
    k.plate(ell(ex + 0.0016, ey + 0.0008, 0.0020, 0.0020, ea, 8), h + 0.0007, 0.0004, 0.0, GUN, ink=False)
    k.plate(circle(ex - 0.0012, ey + 0.0026, 0.0016, 8), h + 0.0010, 0.0004, 0.0, WHITE, ink=False)
    k.plate(circle(ex + 0.0030, ey - 0.0006, 0.0008, 6), h + 0.0010, 0.0004, 0.0, WHITE, ink=False)
    ca, sa_ = math.cos(ea), math.sin(ea)
    E = lambda u, v: (ex + u * ca - v * sa_, ey + u * sa_ + v * ca)
    k.ribbon([E(-0.0092, 0.0004), E(-0.0040, 0.0058), E(0.0036, 0.0062), E(0.0094, 0.0012)], 0.0011, h + 0.0006)  # upper lid ink
    for (u0, l_, a_) in ((-0.0052, 0.0050, 2.3), (-0.0010, 0.0056, 2.0), (0.0034, 0.0052, 1.7)):        # lashes
        b0 = E(u0, 0.0058); d_ = (math.cos(ea + a_), math.sin(ea + a_))
        k.ribbon([b0, (b0[0] + d_[0] * l_ * 0.55, b0[1] + d_[1] * l_ * 0.55), (b0[0] + d_[0] * l_, b0[1] + d_[1] * l_)], 0.0010, h + 0.0004)
    # ears (near + far): tall, upright, pink inside, in front of the mane
    for (zc, dy, sc_) in ((0.0046, 0.0, 1.0), (-0.0046, -0.0050, 0.92)):
        ep, _ = leaf_poly((-0.0050, 0.0470 + dy), (-0.0050 - 0.0270 * sc_, 0.0440 + dy - 0.003 * sc_), 0.0115 * sc_, bend=0.12, n=6)
        k.slab(ep, 0.0020, 0.0006, WHITE, zc=zc)
        ip, _ = leaf_poly((-0.0070, 0.0465 + dy), (-0.0050 - 0.0225 * sc_, 0.0445 + dy - 0.003 * sc_), 0.0058 * sc_, bend=0.12, n=5)
        if zc > 0: k.plate(ip, zc + 0.0020, 0.0004, 0.0003, RED, both=False)
    # gold bridle: coronet at the horn base, noseband, browband from the ear to the coronet; rosette gem
    k.tube(0.0560, 0.0660, 0.0130, 0.0114, BRASS, n=14, ch=0.0008)
    k.tube(0.0592, 0.0628, 0.0136, 0.0120, n=14, ink=False, glow=True, hull=False)
    hb = h + 0.0006
    curve_strip(k, [(0.0190, 0.0790), (0.0262, 0.0742), (0.0320, 0.0690), (0.0352, 0.0660)], 0.0036, hb, 0.0006, BRASS, hull=False)
    curve_strip(k, [(-0.0052, 0.0505), (-0.0010, 0.0545), (0.0040, 0.0570)], 0.0026, hb, 0.0006, BRASS, hull=False)
    curve_strip(k, [(0.0060, 0.0420), (0.0160, 0.0370), (0.0240, 0.0560), (0.0262, 0.0715)], 0.0024, hb, 0.0006, BRASS, hull=False)
    k.gem(0.0262, 0.0728, 0.0024, hb + 0.0002, h=0.0012, n=8, bezel=BRASS)
    # forelock tuft falling forward over the forehead (static)
    lock(k, [(-0.0110, 0.0450), (-0.0090, 0.0520), (-0.0050, 0.0570), (0.0000, 0.0590), (0.0035, 0.0580)],
         lambda f: 0.0085 * (1 - f) ** 0.7 + 0.0008, lambda f: (h + 0.0010) * (1 - 0.5 * f), 0.0, VIOL)

MANE = [  # root (x,y), length back, lift up, width, zc, mat, phase
    (-0.0100, 0.0420, 0.056, 0.0320, 0.0165, 0.0036, RED, 0.0),
    (-0.0118, 0.0350, 0.064, 0.0325, 0.0170, -0.0030, PEACH, 0.9),
    (-0.0126, 0.0280, 0.066, 0.0285, 0.0165, 0.0028, MINT, 1.8),
    (-0.0128, 0.0210, 0.062, 0.0240, 0.0150, -0.0024, BLUE, 2.7),
    (-0.0124, 0.0145, 0.052, 0.0185, 0.0130, 0.0018, VIOL, 3.6)]

def mane_path(x0, y0, L, H, ph, m=9):
    pts = []
    for i in range(m):
        f = i / (m - 1)
        lift = H * sm(f / 0.62) - 0.12 * H * sm((f - 0.75) / 0.25)          # rise, settle (no hook)
        wave = 0.0040 * math.sin(2 * math.pi * 0.85 * f + ph) * sm(f / 0.35)
        curl = 0.0
        pts.append((x0 - lift - wave - curl, y0 - L * f * P["mane"]))
    return pts

def build_mane(k):
    k.begin("Mane", anim="Sway", axis="Z", amp=7, freq=1.2, pivot=(-0.0120, 0.0300, 0.0),
            note="rainbow mane ripples +-7 deg 1.2 Hz about the crest (stagger 0.15 s per lock if split); streams straight back on throw")
    for (x0, y0, L, H, w, zc, mat, ph) in MANE:
        pts = mane_path(x0, y0, L, H, ph)
        lock(k, pts, lambda f, w=w: w * (0.60 + 0.40 * sm(f / 0.30)) * (1 - f) ** 0.62 + 0.0007,
             lambda f: 0.0028 * (1 - 0.6 * f) + 0.0004, zc, mat)
        for sg in (1, -1):
            glow_line(k, pts[2:6], [0.0012 * (1 - j / 5) + 0.0004 for j in range(4)], zc + sg * 0.0024, both=False)
    k.end()

def sparkle(k, x, y, z, s):
    st = star_poly(x, y, [s, s * 0.62, s, s * 0.62], s * 0.20, a0=math.pi / 2)
    k.slab(st, 0.0006, 0.0, BLUE, zc=z, hull=False, glow=True, ink=False)
    s0 = snap(k)
    k.slab(star_poly(x, y, [s * 0.8, s * 0.5, s * 0.8, s * 0.5], s * 0.18, a0=math.pi / 2), 0.0004, 0.0, BLUE, zc=z, hull=False, glow=True, ink=False)
    xform_since(k, s0, rotY_about((x, y, z), math.pi / 2))

def build_sparkles(k):
    k.begin("Sparkles", anim="Orbit", axis="Y", speed=110, pivot=(0.0, 0.150, 0.0),
            note="4 star sparkles orbit the horn 110 deg/s (x2.5 while flying) -> read as sparks running up the spiral")
    for i, (y, R, a, s) in enumerate(((0.094, 0.0185, 0.3, 0.0090), (0.137, 0.0160, 1.9, 0.0078),
                                      (0.180, 0.0135, 3.5, 0.0066), (0.216, 0.0110, 5.1, 0.0054))):
        sparkle(k, R * math.cos(a), y, R * math.sin(a) / FAT, s)
    k.end()

def build_crystal(k):
    cy = 0.0610; z0 = 0.0112
    k.plate(ccw([(0.0, cy - 0.0072), (0.0066, cy), (0.0, cy + 0.0072), (-0.0066, cy)]), z0, 0.0010, 0.0005, BRASS)   # gold kite setting
    k.begin("Crystal", anim="Pulse", amp=0.14, freq=1.6, pivot=(0.0, cy, 0.0),
            note="crown jewel at the horn base pulses x1.14 at 1.6 Hz (light flare at the peak); flashes on kill")
    for s in (1, -1):
        rings = [((0.0050, 0.0058), z0 + 0.0008), ((0.0036, 0.0044), z0 + 0.0022), ((0.0012, 0.0016), z0 + 0.0032)]
        verts = []; faces = []
        for (rx, ry), zz in rings:
            verts += [((rx if q == 1 else (-rx if q == 3 else 0.0)), cy + (ry if q == 0 else (-ry if q == 2 else 0.0)), s * zz) for q in range(4)]
        for kk in range(2):
            for i in range(4):
                j = (i + 1) % 4; faces.append((kk * 4 + i, kk * 4 + j, (kk + 1) * 4 + j, (kk + 1) * 4 + i))
        faces.append(tuple(range(8, 12))); faces.append(tuple(reversed(range(4))))
        ob = k._mk(verts, faces, [0] * len(faces), False, True, smooth_angle=5); to_gem(k, ob)
        for f in ob.data.polygons: f.use_smooth = False
    k.ring(0.0, cy, 0.0098, 0.0084, 0.0004, 0.0, n=10, zc=z0 + 0.0004, ink=False, glow=True, hull=False)
    k.ring(0.0, cy, 0.0098, 0.0084, 0.0004, 0.0, n=10, zc=-(z0 + 0.0004), ink=False, glow=True, hull=False)
    k.end()

def build_handle(k):
    k.tube(0.0050, 0.0160, 0.0132, 0.0120, BRASS, n=14, ch=0.0008)                        # neck collar
    k.tube(0.0088, 0.0122, 0.0138, 0.0126, NAVY, n=14, ch=0.0004, hull=False)
    k.tube(-0.0740, 0.0060, 0.0096, 0.0086, NAVY, n=10, ink=False)
    k.wraps2(-0.0712, 6, 0.0112, 0.0022, 0.0108, 0.0098, WRAP, ring_at=3, ring_mat=BRASS, tilts=(0.35, -0.35))
    k.tube(-0.0860, -0.0730, 0.0120, 0.0110, BRASS, n=12, ch=0.0008)                      # pommel neck
    k.tube(-0.0820, -0.0770, 0.0126, 0.0116, NAVY, n=12, ch=0.0004, hull=False)
    k.slab(star_poly(0.0, -0.0990, [0.0138, 0.0088] * 4, 0.0058, a0=-math.pi / 2), 0.0056, 0.0009, BRASS)
    k.plate(circle(0.0, -0.0990, 0.0062, 12), 0.0056, 0.0006, 0.0004, WHITE)
    k.gem(0.0, -0.0990, 0.0034, 0.0062, h=0.0016, n=8, bezel=None)

def build_unicorn():
    k = KitK2(TAG, "unicorn_mp")
    TIP = (0.0, P["TIP"])
    build_horn(k); build_head(k); build_handle(k); build_mane(k); build_sparkles(k); build_crystal(k)
    fx = {"Aura": (0, -0.020), "EdgeA": (0.009, 0.100), "EdgeB": TIP, "EdgeC": (-0.009, 0.100), "EnergyA": (0, 0.110, 0.010),
          "EnergyB": (0, 0.200, 0.004), "Spark": TIP, "Horn": (0, 0.150, 0.0), "Crystal": (0, 0.061, 0.012),
          "Mane": (-0.026, 0.000, 0.0), "Head": (0.020, 0.055, 0.0), "Pommel": (0, -0.099, 0.0)}
    body = finishT(k, fx, grip=GRIP_U, tip=TIP, trail_y=TRAIL_U)
    ramp_tweak("unicorn_mp", "STEEL", P["HY0"], P["TIP"],
               [(0.0, "#FF6ACB"), (0.28, "#C08CFF"), (0.55, "#6CC4FF"), (0.80, "#7CFFD8"), (1.0, "#FFFFFF")], scr=("#FFFFFF", 0.35, 0.80))
    ramp_tweak("unicorn_mp", "WHITE", 0.010, 0.086, [(0.0, "#E8DCFF"), (0.6, "#FFFFFF"), (1.0, "#FFF0FA")])
    for slot in ("RED", "PEACH", "MINT", "BLUE", "VIOL"):
        ramp_tweak("unicorn_mp", slot, 0.040, -0.050, [(0.0, "#FFFFFF"), (1.0, "#FFFFFF")], scr=("#FFFFFF", 0.15, 0.65))
    return body

BUILDERS[TAG] = build_unicorn; NAMES[TAG] = "unicorn"

def u_build(**kw):
    P.update(kw)
    c = bpy.data.collections.get(f"KN2_{TAG}")
    if c:
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    return build([TAG])[TAG]

def pose_u(body, mode):
    if mode == "low":
        body.matrix_world = Matrix.Rotation(math.radians(-38), 4, 'Z') @ Matrix.Rotation(math.radians(-58), 4, 'X') @ Matrix.Rotation(math.radians(-35), 4, 'Y')
        body.location = (0, 0, 0)
    else: pose(body, mode)

def u_render(mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(TAG)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{TAG}_Body"]; keep = body.matrix_world.copy()
    pose_u(body, mode); frame(cam, body, 1.10 if mode == "low" else 1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def u_wip(ver, samples=20, modes=("hero", "side", "low")):
    st = stats(TAG)
    for m in modes: u_render(m, OUT_IMG + rf"\_wip\{ver}_{m}.png", res=(1200, 750), samples=samples)
    json.dump(st, open(OUT_IMG + rf"\_wip\{ver}_stats.json", "w"), indent=1)
    return st

def u_final(samples=64):
    st = stats(TAG)
    bake_export(TAG)
    set_preview(TAG, True)
    for m in ("hero", "side", "low"): u_render(m, OUT_IMG + rf"\unicorn_{m}.png", samples=samples)
    for i, ph in enumerate((0.0, 1.0)):
        keep = anim_pose(TAG, ph)
        u_render("side", OUT_IMG + rf"\_wip\motion{i}.png", res=(1400, 875), samples=32)
        u_render("hero", OUT_IMG + rf"\_wip\motion_hero{i}.png", res=(1200, 750), samples=32)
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
