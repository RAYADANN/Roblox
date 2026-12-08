# BladeArena — Tactical v2 masterpiece finals: Mummy / Мумия, RoboClaw / Робо-клешня, Kraken / Щупальце кракена
# (Hunter/Tactical concepts TC_01, TC_06, TC_08 -> final). Pipeline = Ripper (kn2_run -> mp1 -> mp2 -> mpr_ripper -> this file):
# hand-painted bake 2048, inverted-hull outline, ink seams, Neon glow + gem meshes, anim groups -> <Tag>_Anim_<Name>.
# Anchors = Tactical v3 (pre-shift grip (0,-0.032), trail y -0.110 -> Grip (0,0,0), TrailA/B (+-0.007,-0.078)); Tip = real point.
# Units m, +Y = tip, +X = DOWN in the side view (edge side), Z = thickness (x FAT=1.4 in finishT).
# cloud: python3 tv2_cloud.py "tv_build('Mummy');tv_wip('Mummy','v1')" log
import bpy, math, json
from mathutils import Vector, Matrix
OUT_IMG = ROOT + r"/docs/references/weapons/tactical_v2"
MOD = ROOT + r"/assets/models/tactical_v2"
OUT_TEX = MOD
TV = {}            # per-tag params (iterations)
PROBE = {}

GLOW_COL.update({"mumglow": ("#3CFF4A", "#F0FFE4"), "mumeye": ("#B4FF1E", "#FFFFE8"),
                 "clawplasma": ("#1EE6FF", "#F0FFFF"), "clawhot": ("#8EF4FF", "#FFFFFF"),
                 "krakbio": ("#18F2D8", "#E8FFFB"), "krakeye": ("#FFC81E", "#FFFFE6")})
SKINS["mummy_mp"] = dict(glow="mumglow", gem="mumeye", rim="#D8FFC8", pal={
    "WHITE": ("#6E5A3A", "#E2D2AC", "#FFF4D8", "#FFFFF4"),   # fresh bandage
    "WRAP":  ("#4E3C26", "#B49A70", "#E4CCA0", "#FFF0D0"),   # old bandage
    "BRASS": ("#7A3E00", "#E8A418", "#FFDC58", "#FFFBD8"),   # pharaoh gold
    "NAVY":  ("#060E48", "#1838B4", "#4A7CF4", "#C8DAFF"),   # lapis
    "GUN":   ("#0A0612", "#1E1228", "#3C2C4A", "#8C7CA0"),   # dark slit / core
    "STEEL": ("#04120E", "#123A2E", "#2E7C60", "#B4FFDC"),   # cursed obsidian-green steel
    "RED":   ("#0A4A12", "#24B02E", "#6CFF5A", "#E0FFD0"),   # painted curse green
    "BLUE":  ("#0A4A12", "#24B02E", "#6CFF5A", "#E0FFD0"),
    "CHAIN": ("#10051C", "#2C1246", "#5A2C86", "#B08ADC")})  # dark violet skull / cloth shadow
SKINS["claw_mp"] = dict(glow="clawplasma", gem="clawhot", rim="#BCEEFF", pal={
    "WHITE": ("#6C7AA6", "#DDE4F6", "#FFFFFF", "#FFFFFF"),   # armour white
    "RED":   ("#5A0616", "#DE1630", "#FF5A52", "#FFD2C4"),   # mecha red
    "NAVY":  ("#06164E", "#1840C4", "#4A84FF", "#CCE0FF"),   # mecha blue
    "GUN":   ("#0C101C", "#222A40", "#46527A", "#A6B4DA"),   # joints / frame
    "STEEL": ("#4E5A80", "#B4C0DC", "#F4F8FF", "#FFFFFF"),   # chrome
    "BRASS": ("#8A5600", "#F2BE00", "#FFEA4E", "#FFFFD8"),   # hazard yellow
    "WRAP":  ("#05070C", "#151A26", "#2E354A", "#7C86A4"),   # rubber
    "BLUE":  ("#04507A", "#10B8F0", "#5AE8FF", "#E0FFFF"),
    "CHAIN": ("#04304A", "#0C7AA8", "#30C8F0", "#D8F8FF")})  # cyan-tinted dark glass
SKINS["kraken_mp"] = dict(glow="krakbio", gem="krakeye", rim="#FFC8F0", pal={
    "NAVY":  ("#14022A", "#440A8E", "#7426D2", "#C89CFF"),   # tentacle purple
    "RED":   ("#5A0434", "#D82C7C", "#FF70B0", "#FFDCEE"),   # underside pink
    "WHITE": ("#9A3E74", "#FFB8DC", "#FFEAF6", "#FFFFFF"),   # suckers
    "WRAP":  ("#023A40", "#08A0A0", "#2EE6D4", "#C8FFF6"),   # teal grip
    "BRASS": ("#7A3E00", "#E8A418", "#FFDC58", "#FFFBD8"),   # pirate gold
    "GUN":   ("#0E041C", "#26103E", "#46246C", "#A088CC"),   # dark
    "STEEL": ("#7A6AA0", "#E8E0FA", "#FFFFFF", "#FFFFFF"),   # pearl
    "BLUE":  ("#023A40", "#08A0A0", "#2EE6D4", "#C8FFF6"),
    "CHAIN": ("#3A0A5A", "#8A2AC8", "#C070FF", "#F4E0FF")})

# ------------------------------------------------------------------ helpers (puff/sphere/glow_line copied from ds1_lib)
def puff(k, poly, h, mat, side=None, d=(0.0018, 0.0006), zc=0.0, hull=True):
    """rounded ('pillow') slab."""
    side = mat if side is None else side
    i1 = inset(poly, d[1]); i2 = inset(poly, d[0])
    rings = [[(x, y, zc - h) for x, y in i2], [(x, y, zc - h * 0.82) for x, y in i1], [(x, y, zc - h * 0.42) for x, y in poly],
             [(x, y, zc + h * 0.42) for x, y in poly], [(x, y, zc + h * 0.82) for x, y in i1], [(x, y, zc + h) for x, y in i2]]
    segs = [mat, INK, side, INK, mat]
    n = len(poly); verts = []; faces = []; fm = []
    for r in rings: verts += r
    for kk in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((kk * n + i, kk * n + j, (kk + 1) * n + j, (kk + 1) * n + i)); fm.append(segs[kk])
    faces.append(tuple(reversed(range(n)))); fm.append(mat)
    faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n))); fm.append(mat)
    return k._mk(verts, faces, fm, hull, False)

def sphere(k, cy, r, n=14, rings=7, cx=0.0, glow=False, gem=False, mat=WHITE, rzk=0.72):
    prof = [(cy - r * math.cos(math.pi * i / rings), max(1e-6, r * math.sin(math.pi * i / rings))) for i in range(rings + 1)]
    prof[0] = (cy - r, 0.0); prof[-1] = (cy + r, 0.0)
    ob = k.lathe(prof, [mat] * rings, n=n, rzk=rzk, hull=not (glow or gem), glow=(glow or gem), cx=cx)
    if gem: to_gem(k, ob)
    return ob

def glow_line(k, pts, w, z, both=True):
    out = []
    for s in ((1, -1) if both else (1,)):
        P_ = []; N_ = []
        for i, p in enumerate(pts):
            a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)]); d = (b - a).normalized()
            P_.append(p); N_.append((-d.y, d.x))
        ws = w if isinstance(w, (list, tuple)) else [w] * len(pts)
        rings = [[(p[0] + nv[0] * u * ww / 2, p[1] + nv[1] * u * ww / 2, s * z + dz) for (u, dz) in ((1, 0.00018), (1, -0.00018), (-1, -0.00018), (-1, 0.00018))]
                 for p, nv, ww in zip(P_, N_, ws)]
        out.append(k.loft(rings, BLUE, cap0=BLUE, cap1=BLUE, hull=False, glow=True))
    return out

def ptube(k, pts, rads, mats=None, n=10, rzk=0.72, cap0=True, cap1=True, hull=True, glow=False, rzf=None):
    """tube through (x,y[,z]) points; ring q=0 points to the spine side (-X for a +Y path); mats(q) -> slot."""
    P = [Vector((p[0], p[1], p[2] if len(p) > 2 else 0.0)) for p in pts]; rings = []
    for i, p in enumerate(P):
        a = P[max(0, i - 1)]; b = P[min(len(P) - 1, i + 1)]; t = (b - a); t.z = 0; t.normalize()
        nn = Vector((-t.y, t.x, 0.0)); r = rads[i]; rz = r * (rzf(i) if rzf else rzk)
        rings.append([tuple(p + nn * (r * math.cos(2 * math.pi * q / n)) + Vector((0, 0, rz * math.sin(2 * math.pi * q / n)))) for q in range(n)])
    mf = mats if callable(mats) else (lambda q, m=(BRASS if mats is None else mats): m)
    return k.loft(rings, mf, cap0=mf(0) if cap0 else None, cap1=mf(0) if cap1 else None, hull=hull, glow=glow)

def latheX(k, prof, mats, cx, cy, n=14, rzk=0.72, hull=True, glow=False):
    """surface of revolution around the X axis (head 'vertical' = -X spine side) centred at (cx, cy). prof=[(a, r)], a along +X."""
    ob = k.lathe([(a, r) for (a, r) in prof], mats, n=n, rzk=rzk, hull=hull, glow=glow)
    ob.data.transform(Matrix.Translation((cx, cy, 0)) @ Matrix.Rotation(-math.pi / 2, 4, 'Z'))
    return ob

def clip_convex(subj, clip):
    """Sutherland-Hodgman: subject polygon clipped by a convex CCW polygon."""
    def inside(p, a, b): return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]) >= 0
    def inter(p, q, a, b):
        x1, y1 = p; x2, y2 = q; x3, y3 = a; x4, y4 = b
        d = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4)
        if abs(d) < 1e-12: return q
        t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / d
        return (x1 + t * (x2 - x1), y1 + t * (y2 - y1))
    out = list(subj); clip = ccw(clip)
    for i in range(len(clip)):
        a, b = clip[i], clip[(i + 1) % len(clip)]; inp = out; out = []
        if not inp: break
        s = inp[-1]
        for e in inp:
            if inside(e, a, b):
                if not inside(s, a, b): out.append(inter(s, e, a, b))
                out.append(e)
            elif inside(s, a, b): out.append(inter(s, e, a, b))
            s = e
    clean = []
    for p in out:
        if not clean or abs(p[0] - clean[-1][0]) + abs(p[1] - clean[-1][1]) > 1e-6: clean.append(p)
    if len(clean) > 2 and abs(clean[0][0] - clean[-1][0]) + abs(clean[0][1] - clean[-1][1]) < 1e-6: clean.pop()
    return ccw(clean) if len(clean) >= 3 else []

def slant_band(y0, y1, s, xr=0.06):
    """convex quad between the slanted lines y = y0 + s*x and y = y1 + s*x."""
    return ccw([(-xr, y0 - s * xr), (xr, y0 + s * xr), (xr, y1 + s * xr), (-xr, y1 - s * xr)])

def spiral(c, r0, r1, a0, a1, n):
    return [(c[0] + (r0 + (r1 - r0) * i / (n - 1)) * math.cos(a0 + (a1 - a0) * i / (n - 1)),
             c[1] + (r0 + (r1 - r0) * i / (n - 1)) * math.sin(a0 + (a1 - a0) * i / (n - 1))) for i in range(n)]

def smooth_path(cps, n):
    """Catmull-Rom through control points."""
    P = [Vector(p) for p in cps]; P = [P[0]] + P + [P[-1]]; out = []
    segs = len(cps) - 1
    for i in range(n):
        f = i / (n - 1) * segs; j = min(int(f), segs - 1); t = f - j
        p0, p1, p2, p3 = P[j], P[j + 1], P[j + 2], P[j + 3]
        q = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3)
        out.append(tuple(q))
    return out

def fork_tail(pts, w0, w1):
    """ribbon outline that ends in a torn two-point end (no serration on the long sides)."""
    poly = band(pts, [w0 + (w1 - w0) * i / (len(pts) - 1) for i in range(len(pts))])
    return poly

def shell_strip(k, c, R, rzk, uv_pts, w, mat, lift=0.0010, n=10, both=True, hull=False, sink=0.0008):
    """bandage strip lying ON an ellipsoid head (centre c, radius R in XY, R*rzk in Z), both faces.
    uv_pts in face coords (u = +Y right, v = up = -X), clamped to the rim."""
    pts = smooth_path([(c[0] - v, c[1] + u) for (u, v) in uv_pts], n)
    def onS(x, y, off):
        dx, dy = x - c[0], y - c[1]; d = math.hypot(dx, dy)
        if d > R * 0.985: dx, dy = dx * R * 0.985 / d, dy * R * 0.985 / d
        zs = rzk * math.sqrt(max(R * R - dx * dx - dy * dy, 0.0))
        nv = Vector((dx, dy, zs / (rzk * rzk))).normalized()
        return Vector((c[0] + dx, c[1] + dy, zs)) + nv * off
    out = []
    for sgn in ((1, -1) if both else (1,)):
        rings = []
        for i, p in enumerate(pts):
            a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(len(pts) - 1, i + 1)]); d = (b - a).normalized(); nn = Vector((-d.y, d.x))
            L = Vector(p) + nn * (w / 2); Rr = Vector(p) - nn * (w / 2); M = Vector(p)
            ring = [onS(L.x, L.y, -sink), onS(L.x, L.y, lift), onS(M.x, M.y, lift * 1.25), onS(Rr.x, Rr.y, lift), onS(Rr.x, Rr.y, -sink)]
            rings.append([(q.x, q.y, sgn * q.z) for q in ring])
        mats = [INK, mat, mat, INK, INK]
        out.append(k.loft(rings, lambda i: mats[i], cap0=mat, cap1=mat, hull=hull))
    return out

def on_head(c, R, rzk, u, v, off=0.0):
    x, y = c[0] - v, c[1] + u; dx, dy = x - c[0], y - c[1]
    return x, y, rzk * math.sqrt(max(R * R - dx * dx - dy * dy, 0.0)) + off

GRIP_TV, TRAIL_TV = (0.0, -0.032), -0.110

# ================================================================== MUMMY
TV["Mummy"] = dict(R=0.0320, HC=(0.0, 0.006), TIPY=0.236, BH=0.0032, bands=7, slant=0.62, BW=0.0135, GAP=0.0050, YEND=0.156, tails=True,
                  EYES=[(-0.36, 0.06, 0.0090, 0.0072), (0.40, 0.04, 0.0064, 0.0052)])
def mummy_blade_poly(P):
    TY = P["TIPY"]
    sp = [(-0.0135, 0.020), (-0.0135, 0.150)] + [(-0.0135 + 0.0135 * f ** 1.15, 0.150 + (TY - 0.150) * f) for f in (0.25, 0.5, 0.75, 1.0)]
    ed = [(0.0170, 0.020), (0.0182, 0.070), (0.0182, 0.120), (0.0168, 0.160), (0.0130, 0.190), (0.0072, 0.215), (0.0020, TY - 0.002)]
    return ccw(ed + sp[::-1])

def build_mummy():
    P = TV["Mummy"]; k = KitK2("Mummy", "mummy_mp")
    BH, R = P["BH"], P["R"]; hx, hy = P["HC"]; TY = P["TIPY"]; TIP = (0.0, TY)
    bp = mummy_blade_poly(P)
    # ---------- blade: cursed steel, glowing core visible between the bandages, steel tip with a green edge
    k.slab(bp, BH, 0.0008, STEEL, side=STEEL)
    yend = P["YEND"]
    k.plate(ccw([(-0.0080, 0.026), (0.0100, 0.026), (0.0100, yend), (-0.0080, yend)]), BH, 0.0003, 0.0003, GUN)
    core = ccw([(-0.0040, 0.030), (0.0060, 0.030), (0.0062, yend - 0.004), (0.0010, yend + 0.010), (-0.0042, yend - 0.004)])
    k.slab(core, BH + 0.0007, 0.0, BLUE, hull=False, glow=True, ink=False)
    edge = [(0.0166, 0.160), (0.0130, 0.190), (0.0072, 0.215), (0.0016, TY - 0.003)]
    glow_line(k, edge, 0.0018, BH + 0.0001)
    glow_line(k, [(-0.0126, 0.158), (-0.0090, 0.190), (-0.0040, 0.215), (-0.0008, TY - 0.004)], 0.0012, BH + 0.0001)
    # bandages: slanted wraps clipped to the blade outline (silhouette stays smooth), alternating fresh / old cloth
    y = 0.030; i = 0
    while i < P["bands"]:
        w = P['BW'] - 0.0004 * i
        poly = clip_convex(bp, slant_band(y, y + w, P["slant"]))
        if poly:
            k.slab(poly, BH + 0.0010, 0.0005, WHITE if i % 2 == 0 else WRAP, side=WRAP)
            mid = clip_convex(bp, slant_band(y + w * 0.44, y + w * 0.56, P["slant"]))
            if mid: k.plate(mid, BH + 0.0010, 0.0002, 0.0, CHAIN, ink=False)
        y += w + P['GAP'] + 0.0004 * i; i += 1
    # ---------- guard: big round mummy head — dark violet skull under criss-cross bandage strips, gold diadem, glowing eyes
    hc = (hx, hy); RZ = 0.70
    sphere(k, hy, R, n=18, rings=9, cx=hx, mat=CHAIN, rzk=RZ)
    S = [((-1.2, 0.74), (0.0, 0.74), (1.2, 0.64), 0.0098, BRASS),
         ((-1.2, 0.46), (0.0, 0.50), (1.2, 0.44), 0.0100, WHITE),
         ((-1.2, -0.38), (0.0, -0.36), (1.2, -0.44), 0.0095, WRAP),
         ((-1.2, -0.72), (0.0, -0.58), (1.2, -0.40), 0.0100, WHITE),
         ((-1.2, -0.92), (0.0, -0.98), (1.2, -0.86), 0.0090, WRAP),
         ((0.20, 1.15), (0.62, 0.62), (1.10, 0.05), 0.0085, WRAP),
         ((-1.10, 0.02), (-0.86, -0.40), (-0.55, -1.05), 0.0080, WHITE)]
    for (p0, p1, p2, w, m) in S:
        shell_strip(k, hc, R, RZ, [(p0[0] * R, p0[1] * R), (p1[0] * R, p1[1] * R), (p2[0] * R, p2[1] * R)], w, m, lift=0.0011, n=12)
    gx_, gy_, gz_ = on_head(hc, R, RZ, 0.0, 0.74 * R, 0.0016)
    k.gem(gx_, gy_, 0.0044, gz_, h=0.0018, n=8, bezel=NAVY, bezel_w=0.0016)
    zf = lambda a: math.sqrt(max(R * R - a * a, 0.0)) * RZ
    k.begin("Eyes", anim="Pulse", amp=0.16, freq=1.4, pivot=(hx, hy, 0.0),
            note="cursed eyes in the bandage gap glow-pulse x1.16 at 1.4 Hz (Neon brightness 0.5<->1.0); flash + x1.3 on kill")
    E = P["EYES"]
    for (u, v, rx_, ry_) in E:
        x_, y_, _z = on_head(hc, R, RZ, u * R, v * R, 0.0)
        z_ = on_head(hc, R, RZ, (u * R - math.copysign(rx_, u)) if abs(u * R) > rx_ else 0.0, (v * R - math.copysign(ry_, v)) if abs(v * R) > ry_ else 0.0)[2] + 0.0003
        k.plate(ell(x_, y_, ry_, rx_, 0.0, 14), z_ - 0.0004, 0.0012, 0.0, BLUE, ink=False, glow=True)
        to_gem(k, k.plate(ell(x_, y_ + rx_ * 0.10, ry_ * 0.50, rx_ * 0.44, 0.0, 10), z_ + 0.0008, 0.0008, 0.0, BLUE, ink=False, glow=True))
    k.end()
    ex, ey, z0 = on_head(hc, R, RZ, E[0][0] * R, E[0][1] * R)
    for (y0_, y1_, m_, r_) in ((hy + R * 0.80, hy + R * 0.80 + 0.0060, BRASS, 0.0150), (hy + R * 0.80 + 0.0018, hy + R * 0.80 + 0.0042, NAVY, 0.0158)):
        k.tube(y0_, y1_, r_, r_ * 0.62, m_, n=14)
    # ---------- bandage tails streaming back (animated Sway), spine side
    if P["tails"]:
        for nm, root, cps, w0, w1, amp, fq, ph in (
            ("TailA", (hx - R * 0.70, hy - R * 0.45), [(hx - R * 0.70, hy - R * 0.45), (-0.034, -0.030), (-0.030, -0.058), (-0.042, -0.082), (-0.050, -0.094)], 0.0128, 0.0084, 7, 0.9, 0.0),
            ("TailB", (hx - R * 0.30, hy - R * 0.85), [(hx - R * 0.30, hy - R * 0.85), (-0.020, -0.034), (-0.023, -0.050), (-0.031, -0.064)], 0.0108, 0.0072, 9, 1.1, 0.35)):
            k.begin(nm, anim="Sway", axis="Z", amp=amp, freq=fq, phase=ph, pivot=(root[0], root[1], 0.0),
                    note=f"loose bandage streams back from the head and flutters +-{amp} deg at {fq} Hz (phase {ph}); straightens back on throw")
            pts = smooth_path(cps, 12)
            body = band(pts, [w0 + (w1 - w0) * (i / 11) for i in range(12)])
            k.slab(body, 0.0011, 0.0004, WHITE if nm == "TailA" else WRAP)
            # torn end: two short flaps (rounded, not teeth)
            e = Vector(pts[-1]); d = (Vector(pts[-1]) - Vector(pts[-2])).normalized(); nn = Vector((-d.y, d.x))
            for sg, L in ((1, 0.0085), (-1, 0.0060)):
                a = e + nn * (sg * w1 * 0.25); b = a + d * L + nn * (sg * 0.0018)
                k.slab(band([tuple(a - d * 0.002), tuple((a + b) / 2), tuple(b)], [w1 * 0.48, w1 * 0.42, w1 * 0.20]), 0.0010, 0.0003, WHITE if nm == "TailA" else WRAP)
            k.plate(band(pts[1:-2], 0.0016), 0.0011, 0.0002, 0.0, WRAP if nm == 'TailA' else WHITE, ink=False)
            k.end()
    # ---------- grip: bandage-wrapped handle, gold/lapis rings
    k.tube(-0.110, -0.004, 0.0108, 0.0096, GUN, n=10, ink=False)
    yb = -0.1065
    for i in range(7):
        L = 0.0118; k.tube(yb, yb + L, 0.0124, 0.0112, WHITE if i % 2 == 0 else WRAP, n=8, ch=0.0008, tilt=0.34, bulge=0.0006)
        yb += L + 0.0022
    for (y0, y1, m) in ((-0.1185, -0.1095, BRASS), (-0.1110, -0.1080, NAVY), (-0.0060, 0.0005, BRASS)):
        k.tube(y0, y1, 0.0134, 0.0122, m, n=12)
    # ---------- pommel: golden ankh with a glowing gem
    ay = -0.1185
    k.slab(rrect(-0.0110, ay - 0.0042, 0.0110, ay - 0.0002, 0.0012), 0.0046, 0.0006, BRASS)
    k.slab(rrect(-0.0034, ay - 0.0080, 0.0034, ay - 0.0035, 0.0008), 0.0040, 0.0006, BRASS)
    lc = (0.0, ay - 0.0140)
    k.ring(lc[0], lc[1], 0.0078, 0.0040, 0.0040, 0.0006, BRASS, n=16, sx=0.82)
    k.gem(lc[0], lc[1], 0.0034, 0.0016, h=0.0014, n=8, bezel=None, sx=0.82)
    k.plate(ccw([(-0.0010, ay - 0.0070), (0.0010, ay - 0.0070), (0.0012, ay - 0.0040), (-0.0012, ay - 0.0040)]), 0.0040, 0.0004, 0.0, NAVY, ink=False)
    fx = {"Aura": (0, 0.006), "EdgeA": (0.018, 0.110), "EdgeB": TIP, "EdgeC": (-0.0135, 0.110), "Spark": TIP,
          "EnergyA": (0.001, 0.080, BH), "EnergyB": (0.001, 0.160, BH), "Eye": (ex, ey, z0), "Head": (hx, hy, 0.0),
          "Ankh": (lc[0], lc[1], 0.0), "TailA": (-0.050, -0.094, 0.0), "Dust": (hx - R, hy, 0.0)}
    PROBE["Mummy"] = {"tip_pre": list(TIP)}
    return finishT(k, fx, grip=GRIP_TV, tip=TIP, trail_y=TRAIL_TV)

# ================================================================== ROBO CLAW
TV["RoboClaw"] = dict(TIPY=0.238, BH=0.0036, PC=(0.0, 0.004), PR=0.0270, fingers=True, PX=0.0012)
def tcapsule(p0, p1, r0, r1, n=6):
    """tapered capsule p0 (radius r0) -> p1 (radius r1), CCW."""
    a = Vector(p0); b = Vector(p1); d = (b - a).normalized(); ang = math.atan2(d.y, d.x); pts = []
    for k_ in range(n + 1):
        t = ang - math.pi / 2 + math.pi * k_ / n; pts.append((b.x + r1 * math.cos(t), b.y + r1 * math.sin(t)))
    for k_ in range(n + 1):
        t = ang + math.pi / 2 + math.pi * k_ / n; pts.append((a.x + r0 * math.cos(t), a.y + r0 * math.sin(t)))
    return ccw(pts)

def talon(p0, p1, w, bend, n=7):
    """curved pointed claw from base p0 (width w) to the point p1; bend > 0 bows to the left of p0->p1."""
    a = Vector(p0); b = Vector(p1); d = (b - a); L = d.length; d.normalize(); nn = Vector((-d.y, d.x)); Ls = []; Rs = []
    for i in range(n + 1):
        f = i / n; c = a + d * (L * f) + nn * (bend * L * math.sin(math.pi * f) * 0.9)
        hw = 0.5 * w * (1 - f) ** 0.85
        Ls.append(tuple(c + nn * hw)); Rs.append(tuple(c - nn * hw))
    return ccw(Rs + Ls[::-1][1:])

def claw_blade_poly(P):
    TY = P["TIPY"]
    return ccw([(0.0186, 0.022), (0.0192, 0.150), (0.0172, 0.186), (0.0020, TY), (-0.0060, TY - 0.016), (-0.0152, 0.174),
                (-0.0156, 0.060), (-0.0150, 0.022)])

def build_claw():
    P = TV["RoboClaw"]; k = KitK2("RoboClaw", "claw_mp")
    BH = P["BH"]; TY = P["TIPY"]; TIP = (0.0020, TY); cx, cy = P["PC"]; PR = P["PR"]; PX = P["PX"]
    bp = claw_blade_poly(P)
    # ---------- blade: white armour spine plate + one big cyan plasma edge (white-hot core) + chrome chisel tip
    sp = clip_convex(bp, ccw([(-0.05, 0.0), (-0.0010, 0.0), (-0.0010, 0.30), (-0.05, 0.30)]))
    k.slab(sp, BH, 0.0008, WHITE, side=GUN)
    pl = clip_convex(bp, ccw([(PX, 0.030), (0.06, 0.030), (0.06, 0.30), (PX, 0.30)]))
    k.slab(pl, BH - 0.0012, 0.0, BLUE, hull=True, glow=True, ink=False)
    core = clip_convex(inset(pl, 0.0034), ccw([(0.0, 0.040), (0.06, 0.040), (0.06, 0.300), (0.0, 0.300)]))
    if core: to_gem(k, k.slab(core, BH - 0.0006, 0.0, BLUE, hull=False, glow=True, ink=False))
    k.slab(rect(-0.0016, 0.022, PX + 0.0006, 0.214), BH + 0.0004, 0.0004, GUN)                                  # emitter rail
    for i in range(4):
        yy = 0.050 + 0.040 * i
        k.plate(rect(-0.0014, yy, PX + 0.0004, yy + 0.0060), BH + 0.0004, 0.0004, 0.0, STEEL, ink=False)
    k.plate(ccw([(-0.0126, 0.040), (-0.0040, 0.040), (-0.0040, 0.160), (-0.0080, 0.168), (-0.0126, 0.160)]), BH, 0.0005, 0.0004, NAVY)
    k.plate(rect(-0.0152, 0.040, -0.0134, 0.168), BH, 0.0005, 0.0003, RED)
    for i in range(3):
        yy = 0.070 + 0.030 * i
        k.plate(ccw([(-0.0112, yy), (-0.0083, yy + 0.007), (-0.0054, yy), (-0.0054, yy + 0.0042), (-0.0083, yy + 0.0112), (-0.0112, yy + 0.0042)]),
                BH + 0.0004, 0.0004, 0.0003, BRASS)
    cut = 0.190
    cap = clip_convex(bp, ccw([(-0.05, cut - 0.05 * 0.55), (0.06, cut + 0.06 * 0.55), (0.06, 0.30), (-0.05, 0.30)]))
    k.slab(cap, BH + 0.0008, 0.0007, STEEL, side=GUN)
    capi = clip_convex(inset(cap, 0.0030), rect(-0.05, 0.0, 0.06, 0.30))
    if capi: k.plate(capi, BH + 0.0008, 0.0003, 0.0003, NAVY)
    # ---------- fist housing: red armoured octagon, white brow plate on top, big reactor core
    octo = [(cx + PR * math.cos(math.radians(a_ + 22.5)), cy + PR * 1.02 * math.sin(math.radians(a_ + 22.5))) for a_ in range(0, 360, 45)]
    puff(k, ccw(octo), 0.0118, RED, d=(0.0026, 0.0009))
    brow = ccw([(cx - PR * 0.98, cy - 0.016), (cx - PR * 0.98, cy + 0.016), (cx - PR * 0.70, cy + 0.020), (cx - PR * 0.66, cy - 0.020)])
    k.plate(brow, 0.0118, 0.0010, 0.0006, WHITE)
    k.plate(ccw([(cx + PR * 0.70, cy - 0.014), (cx + PR * 0.95, cy - 0.010), (cx + PR * 0.95, cy + 0.010), (cx + PR * 0.70, cy + 0.014)]), 0.0118, 0.0008, 0.0005, BRASS)
    for i in range(4):
        yy = cy - 0.0105 + 0.0060 * i
        k.plate(ccw([(cx + PR * 0.74, yy), (cx + PR * 0.92, yy + 0.0024), (cx + PR * 0.92, yy + 0.0044), (cx + PR * 0.74, yy + 0.0020)]), 0.0126, 0.0004, 0.0, GUN, ink=False)
    k.plate(circle(cx, cy, 0.0185, 20), 0.0118, 0.0010, 0.0006, GUN)
    for s_ in (1, -1):
        k.ring(cx, cy, 0.0176, 0.0136, 0.0009, 0.0, STEEL, n=20, zc=s_ * 0.0132, hull=False)
        k.ring(cx, cy, 0.0136, 0.0108, 0.0004, 0.0, n=20, zc=s_ * 0.0134, ink=False, glow=True, hull=False)
    for a_ in (0, 90, 180, 270):
        bx, by = cx + 0.0222 * math.cos(math.radians(a_ + 45)), cy + 0.0226 * math.sin(math.radians(a_ + 45))
        k.plate(hexpoly(bx, by, 0.0019), 0.0118, 0.0007, 0.0003, STEEL)
    k.begin("Core", anim="Spin", axis="Z", speed=180, pivot=(cx, cy, 0.0),
            note="reactor turbine in the fist spins 180 deg/s (both faces); x3 + flash on kill / throw")
    for s_ in (1, -1):
        k.slab(pinwheel(cx, cy, 0.0104, 0.0036, n=3, a0=0.3), 0.0008, 0.0003, WHITE, side=GUN, zc=s_ * 0.0140, hull=False)
    k.disc(cx, cy, 0.0046, 0.0148, h=0.0010, ch=0.0004, mat=GUN, n=10)
    k.gem(cx, cy, 0.0033, 0.0158, h=0.0016, n=8, bezel=None)
    k.end()
    # ---------- mechanical claw fingers (animated Sway): 2 armoured segments + chrome talon; clamp over the blade (thicker in Z)
    if P["fingers"]:
        F = (("FingerA", (-0.0215, 0.020), (-0.0350, 0.044), (-0.0315, 0.068), (-0.0150, 0.086), 4, -1),
             ("FingerB", (0.0215, 0.020), (0.0330, 0.042), (0.0290, 0.060), (0.0175, 0.072), -4, 1))
        for nm, kn, j2, j3, tp, amp, sg in F:
            k.begin(nm, anim="Sway", axis="Z", amp=amp, freq=0.8, phase=0.0, pivot=(kn[0], kn[1], 0.0),
                    note=f"robot claw finger clenches {amp:+d} deg about its knuckle at 0.8 Hz (both in sync = the grip pulses); snaps shut x2 on kill")
            k.slab(tcapsule(kn, j2, 0.0068, 0.0060, 4), 0.0078, 0.0008, WHITE, side=GUN)
            k.plate(tcapsule(kn, j2, 0.0028, 0.0024, 2), 0.0078, 0.0006, 0.0004, RED)
            k.slab(tcapsule(j2, j3, 0.0058, 0.0050, 4), 0.0072, 0.0008, WHITE, side=GUN)
            k.plate(tcapsule(j2, j3, 0.0022, 0.0018, 2), 0.0072, 0.0006, 0.0004, NAVY)
            k.slab(talon(j3, tp, 0.0094, 0.16 * sg, 5), 0.0064, 0.0007, STEEL, side=GUN)
            for (jx, jy), r_ in ((kn, 0.0058), (j2, 0.0048), (j3, 0.0040)):
                k.slab(circle(jx, jy, r_, 10), 0.0086, 0.0006, GUN)
                k.plate(circle(jx, jy, r_ * 0.55, 6), 0.0086, 0.0006, 0.0004, STEEL)
            k.gem(j2[0], j2[1], 0.0014, 0.0094, h=0.0010, n=6, bezel=None)
            k.end()
    # ---------- forearm grip: dark frame, white armour sleeves, cyan rings, hydraulic piston on the spine side
    k.tube(-0.110, -0.006, 0.0110, 0.0098, GUN, n=10, ink=False)
    for (y0, y1) in ((-0.104, -0.074), (-0.068, -0.040), (-0.034, -0.012)):
        k.tube(y0, y1, 0.0128, 0.0116, WHITE, n=8, ch=0.0010, bulge=0.0004)
        k.plate(rect(-0.0060, y0 + 0.004, 0.0060, y1 - 0.004), 0.0116 * 0.98, 0.0004, 0.0003, RED, both=False)
    for y0 in (-0.0735, -0.0395):
        k.tube(y0, y0 + 0.0050, 0.0122, 0.0110, n=12, ink=False, glow=True, hull=False)
    k.tube(-0.0115, -0.0045, 0.0138, 0.0126, RED, n=12)
    k.tube(-0.096, -0.044, 0.0032, 0.0032, GUN, n=8, cx=-0.0158)
    k.tube(-0.046, -0.016, 0.0020, 0.0020, STEEL, n=8, cx=-0.0158)
    for yy in (-0.098, -0.014):
        k.slab(rrect(-0.0196, yy - 0.0024, -0.0108, yy + 0.0024, 0.0010), 0.0038, 0.0004, GUN)
    # ---------- elbow pommel: red ball joint with a glowing eye
    k.tube(-0.1190, -0.1090, 0.0128, 0.0116, GUN, n=12)
    sphere(k, -0.1255, 0.0130, n=14, rings=7, mat=RED, rzk=0.72)
    k.ring(0.0, -0.1255, 0.0136, 0.0102, 0.0030, 0.0005, STEEL, n=16)
    k.gem(0.0, -0.1255, 0.0042, 0.0088, h=0.0018, n=8, bezel=GUN)
    fx = {"Aura": (cx, cy), "EdgeA": (0.019, 0.110), "EdgeB": TIP, "EdgeC": (-0.0155, 0.110), "Spark": TIP,
          "EnergyA": (0.010, 0.090, BH), "EnergyB": (0.010, 0.170, BH), "Core": (cx, cy, 0.0158), "FingerA": (-0.0150, 0.086, 0.0),
          "FingerB": (0.0175, 0.072, 0.0), "Plasma": (0.011, 0.130, 0.0), "Elbow": (0.0, -0.1255, 0.0)}
    PROBE["RoboClaw"] = {"tip_pre": list(TIP)}
    return finishT(k, fx, grip=GRIP_TV, tip=TIP, trail_y=TRAIL_TV)

# ================================================================== KRAKEN
TV["Kraken"] = dict(N=26, R0=0.0180, Y0=0.016, LEN=0.214, CURL=0.030, RZK=0.40, HC=(0.0, 0.004), HR=0.0250, suck=10, ER=1.25, CR=0.0098, GOLD=[(0.06, 0.0030)])
def kraken_path(P):
    N = P["N"]; pts = []; rads = []
    for i in range(N):
        t = i / (N - 1)
        x = 0.0060 * math.sin(math.pi * 1.35 * t) * (1 - t)
        y = P["Y0"] + P["LEN"] * t
        if t > 0.74:
            u = (t - 0.74) / 0.26
            x -= P["CURL"] * u ** 2.0
            y -= 0.010 * u ** 3
        pts.append((x, y)); rads.append(P["R0"] * (1 - t) ** 0.80 + 0.0002)
    return pts, rads

def build_kraken():
    P = TV["Kraken"]; k = KitK2("Kraken", "kraken_mp")
    hx, hy = P["HC"]; HR = P["HR"]; N = P["N"]
    pts, rads = kraken_path(P); TIP = pts[-1]
    n = 12
    under = lambda q: RED if 4 <= q <= 8 else NAVY
    ptube(k, pts, rads, under, n=n, rzk=P["RZK"])
    # suckers on both faces along the underside (inside the outline: smooth silhouette), glowing centres
    for j in range(P["suck"]):
        t = 0.07 + 0.66 * j / (P["suck"] - 1); i = t * (N - 1); i0 = int(i); f = i - i0
        p = Vector(pts[i0]).lerp(Vector(pts[min(i0 + 1, N - 1)]), f); r = rads[i0] * (1 - f) + rads[min(i0 + 1, N - 1)] * f
        d = (Vector(pts[min(i0 + 1, N - 1)]) - Vector(pts[i0])).normalized(); nn = Vector((d.y, -d.x))   # towards +X (underside)
        c = p + nn * (r * 0.42); rs = max(0.0019, r * 0.30)
        z0 = r * P["RZK"] * math.sqrt(max(0.0, 1 - 0.42 ** 2)) * 0.96
        k.plate(circle(c.x, c.y, rs, 10), z0, 0.0010, 0.0005, WHITE)
        k.plate(circle(c.x, c.y, rs * 0.52, 8), z0 + 0.0010, 0.0003, 0.0, BLUE, ink=False, glow=True)
    # bioluminescent spots along the top
    for j in range(6):
        t = 0.10 + 0.13 * j; i = int(t * (N - 1)); p = Vector(pts[i]); r = rads[i]
        d = (Vector(pts[i + 1]) - p).normalized(); nn = Vector((-d.y, d.x))
        c = p + nn * (r * 0.52); z0 = r * P["RZK"] * math.sqrt(1 - 0.52 ** 2) * 0.95
        k.plate(circle(c.x, c.y, max(0.0013, r * 0.17), 6), z0, 0.0005, 0.0, BLUE, ink=False, glow=True)
    # pirate-gold bands on the tentacle (premium accent) near the head
    for (tb, wb) in P["GOLD"]:
        i = int(tb * (N - 1)); pc = pts[i]; r = rads[i]
        k.lathe([(pc[1] - wb, r * 1.06), (pc[1] - wb * 0.4, r * 1.14), (pc[1] + wb * 0.4, r * 1.14), (pc[1] + wb, r * 1.06)], [BRASS, BRASS, BRASS], n=14, rzk=P["RZK"] * 1.05, cx=pc[0])
    # ---------- head / mantle with the giant eye (central element)
    latheX(k, [(-HR, 0.0), (-HR * 0.80, HR * 0.62), (-HR * 0.35, HR * 0.97), (HR * 0.15, HR * 1.02), (HR * 0.60, HR * 0.84), (HR * 0.86, HR * 0.52), (HR * 0.98, 0.0)],
           [NAVY, NAVY, NAVY, NAVY, RED, RED], hx, hy, n=16, rzk=0.70)
    ez = HR * 0.70 * 0.95
    k.plate(ell(hx + 0.001, hy + 0.002, 0.0118 * P['ER'], 0.0130 * P['ER'], 0.0, 16), ez - 0.0012, 0.0012, 0.0005, GUN)          # socket
    k.plate(ell(hx + 0.001, hy + 0.002, 0.0106 * P['ER'], 0.0118 * P['ER'], 0.0, 16), ez - 0.0002, 0.0006, 0.0003, BRASS)
    k.begin("Eye", anim="Pulse", amp=0.12, freq=1.2, pivot=(hx + 0.001, hy + 0.002, 0.0),
            note="kraken eye glows and pulses x1.12 at 1.2 Hz; widens x1.3 + flash on kill")
    k.plate(ell(hx + 0.001, hy + 0.002, 0.0094 * P['ER'], 0.0104 * P['ER'], 0.0, 16), ez + 0.0004, 0.0010, 0.0, BLUE, ink=False, glow=True)
    to_gem(k, k.plate(ell(hx + 0.001, hy + 0.002, 0.0074 * P['ER'], 0.0084 * P['ER'], 0.0, 14), ez + 0.0014, 0.0008, 0.0, BLUE, ink=False, glow=True))
    k.plate(ell(hx + 0.001, hy + 0.002, 0.0074 * P['ER'], 0.0018 * P['ER'], 0.0, 10), ez + 0.0022, 0.0006, 0.0, GUN, ink=False)    # slit pupil (along X)
    k.end()
    # eyelid arc (painted) above the eye
    lid = [(hx - 0.0110 + 0.0004 * abs(i - 6), hy - 0.0110 + 0.0215 * i / 12) for i in range(13)]
    lid = [(hx + 0.001 - 0.0124 * P['ER'] * math.cos(math.radians(a)), hy + 0.002 + 0.0136 * P['ER'] * math.sin(math.radians(a))) for a in range(-62, 63, 8)]
    k.plate(band(lid, 0.0042), ez - 0.0004, 0.0016, 0.0005, NAVY)
    # ---------- curling tentacle quillons (animated Sway)
    for nm, cps, r0, amp, fq, ph in (
        ("CurlA", [(hx - HR * 0.80, hy - 0.004), (-0.032, -0.006), (-0.044, -0.014), (-0.046, -0.026), (-0.038, -0.032), (-0.031, -0.027), (-0.033, -0.020)], P['CR'], 8, 0.7, 0.0),
        ("CurlB", [(hx + HR * 0.80, hy + 0.006), (0.030, 0.018), (0.040, 0.030), (0.040, 0.043), (0.032, 0.047), (0.027, 0.041), (0.031, 0.036)], P['CR'] * 0.95, -8, 0.7, 0.5)):
        k.begin(nm, anim="Sway", axis="Z", amp=amp, freq=fq, phase=ph, pivot=(cps[0][0], cps[0][1], 0.0),
                note=f"curled tentacle quillon squeezes {amp:+d} deg about its root at {fq} Hz (phase {ph})")
        cp = smooth_path(cps, 16); rr = [r0 * (1 - i / 15) ** 0.9 + 0.0006 for i in range(16)]
        ptube(k, cp, rr, lambda q: RED if 4 <= q <= 8 else NAVY, n=10, rzk=0.62)
        k.end()
    # ---------- grip: teal core wrapped by a tentacle, gold rings
    k.tube(-0.110, -0.004, 0.0110, 0.0098, WRAP, n=12, ch=0.0008)
    k.helix(-0.104, -0.012, 2.6, 0.0108, 0.0096, 0.0042, a0=0.4, mats=[NAVY, NAVY, NAVY, RED, RED, NAVY], n=6, spt=12)
    for (y0, y1) in ((-0.1170, -0.1080), (-0.0090, -0.0010)):
        k.tube(y0, y1, 0.0132, 0.0120, BRASS, n=12)
    # ---------- pommel: gold shell cup with a pearl
    k.lathe([(-0.1170, 0.0118), (-0.1205, 0.0130), (-0.1235, 0.0118), (-0.1250, 0.0070)], [BRASS, INK, BRASS], n=12)
    sphere(k, -0.1300, 0.0092, n=14, rings=7, mat=STEEL, rzk=0.72)
    for a_ in (0.0, math.pi):
        k.slab(leaf_poly((0.0105 * math.cos(a_), -0.1230), (0.0080 * math.cos(a_), -0.1335), 0.0040, n=4)[0], 0.0030, 0.0005, BRASS)
    fx = {"Aura": (hx, hy), "EdgeA": (0.016, 0.090), "EdgeB": TIP, "EdgeC": (-0.012, 0.090), "Spark": TIP,
          "EnergyA": (0.0, 0.070, 0.006), "EnergyB": (-0.006, 0.160, 0.004), "Eye": (hx, hy, ez), "Bubbles": (0.0, 0.120, 0.0),
          "CurlA": (-0.038, -0.024, 0.0), "CurlB": (0.034, 0.042, 0.0), "Pearl": (0.0, -0.129, 0.0)}
    PROBE["Kraken"] = {"tip_pre": [round(TIP[0], 4), round(TIP[1], 4)]}
    return finishT(k, fx, grip=GRIP_TV, tip=TIP, trail_y=TRAIL_TV)

BUILDERS.update({"Mummy": build_mummy, "RoboClaw": build_claw, "Kraken": build_kraken})
NAMES.update({"Mummy": "mummy", "RoboClaw": "roboclaw", "Kraken": "kraken"})

# ------------------------------------------------------------------ build / render / final
def tv_build(tag, **kw):
    TV[tag].update(kw)
    for c in list(bpy.data.collections):
        if c.name == f"KN2_{tag}":
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    return build([tag])[tag]

def tv_render(tag, mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(tag)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{tag}_Body"]; keep = body.matrix_world.copy()
    pose_r(body, mode); frame(cam, body, 1.10 if mode == "low" else 1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def tv_wip(tag, ver, samples=20, modes=("hero", "side", "low")):
    st = stats(tag); st["probe"] = PROBE.get(tag, {})
    for m in modes: tv_render(tag, m, OUT_IMG + rf"/_wip/{NAMES[tag]}_{ver}_{m}.png", res=(1200, 750), samples=samples)
    json.dump(st, open(OUT_IMG + rf"/_wip/{NAMES[tag]}_{ver}_stats.json", "w"), indent=1)
    return st

def tv_final(tag, samples=64):
    s = NAMES[tag]
    st = stats(tag); st["probe"] = PROBE.get(tag, {})
    bake_export(tag)
    set_preview(tag, True)
    for m in ("hero", "side", "low"): tv_render(tag, m, OUT_IMG + rf"/{s}_{m}.png", samples=samples)
    for i, ph in enumerate((0.0, 1.0)):
        keep = anim_pose(tag, ph)
        tv_render(tag, "side", OUT_IMG + rf"/_wip/{s}_motion{i}.png", res=(1400, 875), samples=32)
        tv_render(tag, "hero", OUT_IMG + rf"/_wip/{s}_motion_hero{i}.png", res=(1200, 750), samples=32)
        for o, m in keep: o.matrix_basis = m
    set_preview(tag, False)
    bpy.context.view_layer.update(); body = bpy.data.objects[f"{tag}_Body"]
    pts = [o.matrix_world @ Vector(c) for o in all_meshes(body) for c in o.bound_box]
    st["len"] = round(max(p.y for p in pts) - min(p.y for p in pts), 4); st["wid"] = round(max(p.x for p in pts) - min(p.x for p in pts), 4)
    st["anchors"] = {n: [round(v, 4) for v in bpy.data.objects[f"{tag}_{n}"].location] for n in ("Grip", "Tip", "TrailA", "TrailB")}
    meta = json.loads(body.get("anim", "{}"))
    anims = {}
    for o in bpy.data.objects:
        if o.name.startswith(tag + "_Anim_") and "Anim" in o.keys():
            d = {k_: o[k_] for k_ in ("Anim", "Axis", "Speed", "Amp", "Freq", "Note") if k_ in o.keys()}
            g = o.name[len(tag) + 6:]
            if g in meta and "phase" in meta[g]: d["Phase"] = meta[g]["phase"]
            d["pivot_rel_body"] = [round(v, 5) for v in o.location]; d["children"] = sorted(c.name for c in o.children); anims[o.name] = d
    p = MOD + r"/anim_parts.json"
    allp = json.load(open(p, encoding="utf-8")) if os.path.exists(p) else {}
    allp = {k_: v for k_, v in allp.items() if not k_.startswith(tag + "_")}; allp.update(anims)
    json.dump(allp, open(p, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    json.dump(st, open(OUT_IMG + rf"/_wip/{s}_final_stats.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    return st

def tv_joints(tag, samples=24):
    """close-up joint checks: top (spine), bottom (edge), and an underside 3/4 of the guard area."""
    s = NAMES[tag]; out = []
    cam = setup((1000, 700), samples=samples); show_only(tag)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{tag}_Body"]; keep = body.matrix_world.copy()
    views = {"top": Matrix.Rotation(-math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'Y'),
             "bottom": Matrix.Rotation(-math.pi / 2, 4, 'Z') @ Matrix.Rotation(-math.pi / 2, 4, 'Y'),
             "back": Matrix.Rotation(-math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi, 4, 'Y')}
    for nm, M in views.items():
        body.matrix_world = M; bpy.context.view_layer.update(); frame(cam, body, 1.06)
        bpy.context.scene.render.filepath = OUT_IMG + rf"/_wip/{s}_joint_{nm}.png"; bpy.ops.render.render(write_still=True); out.append(nm)
    body.matrix_world = keep
    return out
import os
