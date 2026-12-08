# BladeArena — Tanto v3 masterpiece «Mimic / Сундук-мимик» (concept 9 -> final). exec() after tk2_run.py + mpt_lib.py.
# Idea: the guard IS a treasure-chest mimic — wooden chest in gold straps, the barrel lid is the upper jaw with two glowing
# angry eyes, rows of ivory teeth, a mouth full of glowing gold coins and a magenta gem; the blade IS its long purple tongue;
# grip = leather-wrapped dark wood, pommel = a gold padlock with a gem keyhole.
# Moving parts: Jaw (lid + eyes + upper teeth, Sway about the hinge = chomp), Loot (coins + gem, Pulse), Lock (padlock, Sway).
# Units m, +Y = tip, +X = edge side = bottom in the side view, Z = thickness (x FAT=1.4 in finishT).
import bpy, math, json
from mathutils import Vector, Matrix
TAG = "Mimic"; SK = "mimic_mp"
for _s in ("VIOL",):
    if _s not in SLOTS: SLOTS.append(_s)
VIOL = SLOTS.index("VIOL")
_PAL0.setdefault("VIOL", ("#2A0870", "#7428E6", "#A870FF", "#EEE0FF")); PAL.setdefault("VIOL", _PAL0["VIOL"])
GLOW_COL.update({"mimicgold": ("#FFC21E", "#FFF8D0"), "mimicpink": ("#FF2EC8", "#FFE2F6")})
SKINS[SK] = dict(glow="mimicgold", gem="mimicpink", rim="#FFE6C8", pal={
    "WRAP":  ("#3A1004", "#94400E", "#D2701E", "#FFC890"),   # chest wood (warm orange-brown)
    "NAVY":  ("#1E0804", "#4E1C08", "#7E3412", "#D88A58"),   # dark wood (grip core)
    "BRASS": ("#7A3C00", "#E8A010", "#FFD84A", "#FFFBD8"),   # gold
    "WHITE": ("#8A7050", "#F0E2C0", "#FFFBEA", "#FFFFFF"),   # teeth ivory
    "RED":   ("#200008", "#600620", "#A0143A", "#FF7A98"),   # mouth interior
    "STEEL": ("#8A1066", "#FF4AC0", "#FFA0E0", "#FFFFFF"),   # tongue rim pink
    "BLUE":  ("#5A0A6A", "#C02AB0", "#F070D8", "#FFE6F8"),   # tongue face magenta
    "GUN":   ("#12041E", "#2C0C46", "#4E1E78", "#B090E0"),   # deep violet: groove, pupils, brows
    "VIOL":  ("#2A0A5A", "#5E1EB0", "#9A5AEA", "#E8D8FF")})  # leather wraps
MP = dict(OPEN=28.0, AMP=10.0, CY0=0.009, CL=0.058, ZC=0.0175, XB=0.034, LIDH=0.031, TY0=0.036, TIPY=0.220, TW=0.0124, TH=0.0046,
          WAVE=0.0055, EYE=0.0074, teeth=1.0, wall=0.0035)
PROBE = {}

def circ3(p1, p2, p3):
    ax, ay = p1; bx, by = p2; cx, cy = p3
    d = 2 * (ax * (by - cy) + bx * (cy - ay) + cx * (ay - by))
    ux = ((ax * ax + ay * ay) * (by - cy) + (bx * bx + by * by) * (cy - ay) + (cx * cx + cy * cy) * (ay - by)) / d
    uy = ((ax * ax + ay * ay) * (cx - bx) + (bx * bx + by * by) * (ax - cx) + (cx * cx + cy * cy) * (bx - ax)) / d
    return ux, uy, math.hypot(ax - ux, ay - uy)

def tooth(xb, yc, w, h, sgn):
    """rounded tooth standing on x=xb, pointing to x = xb + sgn*h."""
    return ccw([(xb, yc - w / 2), (xb, yc + w / 2), (xb + sgn * h * 0.62, yc + w * 0.30), (xb + sgn * h * 0.92, yc + w * 0.12),
                (xb + sgn * h, yc), (xb + sgn * h * 0.92, yc - w * 0.12), (xb + sgn * h * 0.62, yc - w * 0.30)])

def lid_outline():
    CY0, CL, LIDH = MP["CY0"], MP["CL"], MP["LIDH"]
    fr, top, bk = (-0.0100, CY0 + CL), (0.002 - LIDH, CY0 + CL * 0.47), (-0.0120, CY0 + 0.0030)
    ux, uy, r = circ3(fr, top, bk)
    a0 = math.atan2(fr[1] - uy, fr[0] - ux); a1 = math.atan2(bk[1] - uy, bk[0] - ux)
    if a1 < a0: a1 += 2 * math.pi
    if a1 - a0 > math.pi: a0, a1 = a1, a0 + 2 * math.pi
    arcp = [(ux + r * math.cos(a0 + (a1 - a0) * i / 13), uy + r * math.sin(a0 + (a1 - a0) * i / 13)) for i in range(14)]
    if abs(arcp[0][1] - fr[1]) > 1e-4: arcp = arcp[::-1]
    pts = [(0.0020, CY0 + 0.0008), (0.0020, CY0 + CL - 0.0025), (0.0005, CY0 + CL)] + arcp + [(-0.0040, CY0 + 0.0008)]
    return ccw(pts), arcp, (ux, uy, r)

def build_mimic():
    k = KitTK2(TAG, SK)
    CY0, CL, ZC, XB = MP["CY0"], MP["CL"], MP["ZC"], MP["XB"]; CY1 = CY0 + CL; YM = CY0 + CL / 2
    # ================= BASE (lower jaw)
    k.slab(rrect(0.0020, CY0, XB, CY1, 0.0030), ZC, 0.0010, WRAP)
    for (xa, xb_) in ((0.0058, 0.0140), (0.0152, 0.0228), (0.0240, XB - 0.0030)):
        k.plate(rrect(xa, CY0 + 0.0075, xb_, CY1 - 0.0075, 0.0010, n=1), ZC, 0.0005, 0.0004, WRAP)
    for (y0, y1) in ((CY0 + 0.0012, CY0 + 0.0075), (CY1 - 0.0070, CY1 + 0.0004)):
        k.slab(rrect(0.0012, y0, XB + 0.0010, y1, 0.0016, n=1), ZC + 0.0010, 0.0007, BRASS)
        for x in (0.0070, XB - 0.0045):
            k.disc(x, 0.5 * (y0 + y1), 0.0012, ZC + 0.0010, 0.0007, 0.0004, BRASS, n=8)
    k.slab(rrect(0.0008, CY0 + 0.0060, 0.0052, CY1 - 0.0060, 0.0010), ZC + 0.0005, 0.0006, BRASS)       # gold lip
    # back face (faces the player in FP): plank seams, gold corner brackets, keyhole plate
    yb_ = CY0 - 0.00025
    for xs in (0.0130, 0.0230):
        decal_y(k, [(xs - 0.0004, -ZC + 0.002), (xs + 0.0004, -ZC + 0.002), (xs + 0.0004, ZC - 0.002), (xs - 0.0004, ZC - 0.002)], yb_, INK)
    for (xa, za) in ((0.0030, 1), (0.0030, -1), (XB - 0.0010, 1), (XB - 0.0010, -1)):
        sx_ = 1 if xa < 0.01 else -1
        decal_y(k, [(xa, za * (ZC - 0.0004)), (xa + sx_ * 0.0075, za * (ZC - 0.0004)), (xa + sx_ * 0.0075, za * (ZC - 0.0030)), (xa + sx_ * 0.0028, za * (ZC - 0.0030)),
                    (xa + sx_ * 0.0028, za * (ZC - 0.0075)), (xa, za * (ZC - 0.0075))][::(1 if sx_ * za > 0 else -1)], yb_ - 0.0001, BRASS)
    decal_y(k, [(0.0200, -0.0055), (0.0200, 0.0055), (0.0290, 0.0045), (0.0300, 0.0), (0.0290, -0.0045)][::-1], yb_ - 0.0001, BRASS)
    decal_y(k, [(0.0228, -0.0012), (0.0228, 0.0012), (0.0270, 0.0006), (0.0270, -0.0006)][::-1], yb_ - 0.0002, GUN)
    # chest lock emblem with the big magenta gem
    k.plate(ccw([(0.0105, YM - 0.0075), (0.0250, YM - 0.0065), (0.0275, YM), (0.0250, YM + 0.0065), (0.0105, YM + 0.0075)]), ZC + 0.0004, 0.0009, 0.0005, BRASS)
    k.gem(0.0185, YM, 0.0040, ZC + 0.0013, h=0.0018, n=8, bezel=None)
    # lower teeth (outer rows near both faces + front fangs)
    zt = ZC - 0.0030; T_ = MP["teeth"]
    for d, w, h in ((0.013, 0.0060, 0.0040), (0.022, 0.0068, 0.0055), (0.031, 0.0070, 0.0066), (0.040, 0.0072, 0.0074), (0.049, 0.0080, 0.0095)):
        for s in (1, -1): k.slab(tooth(0.0030, CY0 + d, w, h * T_, -1), 0.0021, 0.0, WHITE, zc=s * zt, hull=False, ink=False)
    # ================= LOOT (gold coins + magenta gem inside the mouth): Pulse
    k.begin("Loot", anim="Pulse", amp=0.10, freq=1.3, pivot=(-0.001, CY0 + 0.030, 0.0),
            note="treasure inside the mouth breathes: scale +-10% 1.3 Hz + Neon brightness; on kill: burst of gold coin particles from FX_Mouth")
    for (x, y, z, r) in ((0.0002, CY0 + 0.024, 0.0075, 0.0046), (-0.0018, CY0 + 0.033, 0.0082, 0.0048), (0.0000, CY0 + 0.042, 0.0076, 0.0046),
                         (-0.0015, CY0 + 0.050, 0.0088, 0.0044), (0.0000, CY0 + 0.028, -0.0078, 0.0046), (-0.0016, CY0 + 0.038, -0.0084, 0.0048),
                         (0.0000, CY0 + 0.047, -0.0078, 0.0046), (0.0016, CY0 + CL + 0.0015, 0.0055, 0.0042)):
        k.slab(circle(x, y, r, 8), 0.0011, 0.0, BLUE, zc=z, hull=False, glow=True, ink=False)
    for s in (1, -1):
        decal(k, rrect(-0.0055, CY0 + 0.017, 0.0020, CY0 + 0.053, 0.0025, n=2), MP['wall'] + 0.0002, BLUE, glow=True) if s > 0 else None
        to_gem(k, k.slab(ccw([(-0.0105, CY0 + 0.040), (-0.0050, CY0 + 0.034), (0.0015, CY0 + 0.037), (0.0015, CY0 + 0.044), (-0.0050, CY0 + 0.047)]),
                         0.0016, 0.0, BLUE, zc=s * 0.0098, hull=False, glow=True, ink=False))
    k.end()
    # ================= JAW (lid = upper jaw, eyes, upper teeth, mouth interior): Sway about the hinge
    th = math.radians(MP["OPEN"]); H = (0.0020, CY0)
    k.begin("Jaw", anim="Sway", axis="Z", amp=MP["AMP"], freq=1.4, pivot=(H[0], H[1], 0.0),
            note=f"chest lid = upper jaw chomps: rest open {MP['OPEN']:.0f} deg, swings +-{MP['AMP']:.0f} deg about the back hinge (local Z) 1.4 Hz; "
                 "snap shut + reopen on throw / kill (0.12 s)")
    s0 = snap(k)
    lid, arcp, _c = lid_outline()
    k.slab(lid, ZC, 0.0010, WRAP)
    k.plate(rrect(-0.0085, CY0 + 0.0075, 0.0005, CY1 - 0.0075, 0.0010, n=1), ZC, 0.0005, 0.0004, WRAP)
    dome = [p for p in inset(lid, 0.0016) if p[0] < -0.0105]
    if len(dome) > 3: k.plate(ccw(dome), ZC, 0.0005, 0.0004, WRAP)
    k.plate(band(arcp, 0.0030), ZC, 0.0008, 0.0005, BRASS)                                  # gold trim along the dome
    ux_, uy_, ur_ = _c
    ridge = [(ux_ + (p[0] - ux_) * (ur_ + 0.0008) / ur_, uy_ + (p[1] - uy_) * (ur_ + 0.0008) / ur_) for p in arcp]
    for zr in (0.0105, -0.0105):                                                             # gold hoops over the dome
        s1 = snap(k); curve_strip(k, ridge, 0.0026, 0.0024, 0.0005, BRASS, hull=False); xform_since(k, s1, Matrix.Translation((0, 0, zr)))
    k.slab(rrect(-0.0028, CY0 + 0.0060, 0.0024, CY1 - 0.0060, 0.0010), ZC + 0.0005, 0.0006, BRASS)     # gold lip
    k.slab(rrect(-0.0040, CY1 - 0.0010, 0.0075, CY1 + 0.0032, 0.0012), 0.0045, 0.0006, BRASS)          # hasp
    # mouth interior (dark crimson fan reaching into the base so the mouth never shows a hole)
    fan = [H] + [(H[0] + (CL - 0.0035) * math.sin(-a), H[1] + (CL - 0.0035) * math.cos(-a)) for a in [math.radians(-v) for v in (0, 10, 20, 30, 40, 47)]]
    fan = [H] + [(H[0] + (CL - 0.0035) * math.sin(math.radians(v)), H[1] + (CL - 0.0035) * math.cos(math.radians(v))) for v in (0, 12, 24, 36, 47)]
    k.slab(ccw(fan), MP['wall'], 0.0, RED, hull=False, ink=False)
    # upper teeth
    for d, w, h in ((0.018, 0.0062, 0.0042), (0.027, 0.0068, 0.0056), (0.036, 0.0070, 0.0066), (0.045, 0.0076, 0.0080), (0.0515, 0.0060, 0.0098)):
        for s in (1, -1): k.slab(tooth(0.0010, CY0 + d, w, h * T_, 1), 0.0021, 0.0, WHITE, zc=s * zt, hull=False, ink=False)
    # eyes: gold socket, glowing yellow eye, violet slit pupil, white glint, angry brows
    R = MP["EYE"]; eyes = [(-0.0128, CY0 + 0.0190), (-0.0128, CY0 + 0.0405)]
    for (ex, ey) in eyes:
        k.plate(circle(ex, ey, R + 0.0015, 14), ZC, 0.0009, 0.0005, BRASS)
        k.disc(ex, ey, R, ZC + 0.0009, 0.0007, 0.0, BLUE, n=14, ink=False, glow=True)
        k.plate(ell(ex + 0.0003, ey + 0.0012, 0.0052, 0.0017, 0.0, 10), ZC + 0.0016, 0.0004, 0.0, GUN, ink=False)
        k.plate(circle(ex - 0.0024, ey - 0.0010, 0.0013, 6), ZC + 0.0020, 0.0003, 0.0, WHITE, ink=False)
    for (ex, ey), sg in zip(eyes, (1, -1)):
        k.plate(band([(ex - R - 0.0034, ey - sg * 0.0068), (ex - R - 0.0010, ey + sg * 0.0060)], [0.0030, 0.0022]), ZC + 0.0004, 0.0008, 0.0004, GUN)
    Mo = Matrix.Translation((H[0], H[1], 0)) @ Matrix.Rotation(th, 4, 'Z') @ Matrix.Translation((-H[0], -H[1], 0))
    xform_since(k, s0, Mo)
    # FP probe: how far the jaw reaches back over the grip when fully open
    Mx = Matrix.Translation((H[0], H[1], 0)) @ Matrix.Rotation(math.radians(MP["AMP"]), 4, 'Z') @ Matrix.Translation((-H[0], -H[1], 0))
    vs = [Mx @ v.co for lst, n in ((k.parts, s0[0]), (k.glow, s0[1]), (k.gems, s0[2])) for o in lst[n:] for v in o.data.vertices]
    vmin = min(vs, key=lambda v: v.y)
    PROBE["jaw_min_y_open_max"] = [round(vmin.x, 4), round(vmin.y, 4)]
    PROBE["jaw_top_x_open_max"] = round(min(v.x for v in vs), 4)
    PROBE["grip_top_third_y"] = [-0.038, -0.003]
    k.end()
    # ================= TONGUE BLADE
    TY0, TIPY = MP["TY0"], MP["TIPY"]; A = MP["WAVE"]
    xc = lambda t: -0.0030 - A * math.sin(math.pi * 1.25 * t) * (1 - t) ** 0.7
    path = lambda t: (xc(t), TY0 + (TIPY - TY0) * t)
    W = lambda t: MP["TW"] * max(0.0, 1 - t ** 2.2) ** 0.62 * (0.80 + 0.20 * sm(t / 0.18)) + 0.0002
    T = lambda t: MP["TH"] * (1 - t) ** 0.45 + 0.0005
    ts = [0, .05, .12, .2, .28, .36, .44, .52, .6, .68, .76, .83, .89, .94, .975, 1]
    NA = 14
    def tsec(t):
        w, h = W(t), T(t); out = []
        for i in range(NA):
            a = 2 * math.pi * i / NA; c, sn = math.cos(a), math.sin(a)
            z = h * math.copysign(abs(sn) ** 0.75, sn) * (1 - 0.30 * math.exp(-(c / 0.22) ** 2))
            am = 2 * math.pi * (i + 0.5) / NA; cm = abs(math.cos(am))
            out.append((w * c, z, STEEL if cm > 0.80 else (GUN if cm < 0.13 else BLUE)))
        return out
    k.blade(path, ts, tsec, cap0=BLUE)
    k.stadstrip(path, 0.14, 0.84, lambda t: 0.0, lambda t: 0.0008 * (1 - 0.5 * t), lambda t: T(t) * 0.70 + 0.0004, n=8, cap=0.06, ink=False, gem=True, mat=BLUE)
    for t, side in ((0.22, 1), (0.30, -1), (0.40, 1), (0.48, -1), (0.58, 1), (0.66, -1), (0.27, -0.2), (0.53, 0.3)):
        px, py = path(t); off = side * W(t) * 0.50
        decal(k, circle(px + off, py, 0.0010 + 0.0004 * (1 - t), 6), T(t) * 0.95 + 0.0002, STEEL)
    # ================= GRIP + COLLAR
    k.tube(-0.0085, CY0 + 0.0010, 0.0112, 0.0086, BRASS, n=12, ch=0.0008)
    grip_core(k, NAVY)
    k.wraps2(-0.1035, 5, 0.0162, 0.0016, 0.0102, 0.0078, VIOL, ring_at=None, tilts=(0.38, -0.38))
    k.tube(-0.1115, -0.1040, 0.0108, 0.0082, BRASS, n=12, ch=0.0007)
    # ================= PADLOCK POMMEL: Sway
    k.begin("Lock", anim="Sway", axis="Z", amp=8, freq=1.0, pivot=(0.0, -0.1120, 0.0),
            note="gold padlock swings on its shackle +-8 deg 1.0 Hz (local Z), x2 swing after a throw")
    k.ring(0.0, -0.1190, 0.0075, 0.0048, 0.0024, 0.0006, BRASS, n=12)
    k.slab(rrect(-0.0128, -0.1385, 0.0128, -0.1190, 0.0035), 0.0062, 0.0009, BRASS)
    k.plate(rrect(-0.0100, -0.1360, 0.0100, -0.1215, 0.0025), 0.0062, 0.0005, 0.0004, BRASS)
    k.gem(0.0, -0.1258, 0.0030, 0.0067, h=0.0015, n=8, bezel=None)
    k.plate(ccw([(-0.0012, -0.1290), (0.0012, -0.1290), (0.0020, -0.1340), (-0.0020, -0.1340)]), 0.0067, 0.0004, 0.0, GUN, ink=False)
    k.end()
    tip = path(1.0)
    fx = {"Aura": (0, -0.040), "EdgeA": (xc(0.1) + W(0.1), path(0.1)[1]), "EdgeB": tip, "EdgeC": (xc(0.1) - W(0.1), path(0.1)[1]),
          "EnergyA": (xc(0.3), path(0.3)[1], T(0.3) + 0.001), "EnergyB": (xc(0.75), path(0.75)[1], T(0.75) + 0.001), "Spark": tip,
          "Mouth": (-0.002, CY0 + 0.040, 0.0), "Chest": (0.0185, YM, ZC + 0.003), "Lock": (0.0, -0.1258, 0.0075)}
    body = finishT(k, fx, grip=GRIP_MT, tip=tip, trail_y=TRAIL_MT)
    mt_ramp(SK, "BLUE", MP["TY0"], MP["TIPY"], [(0.0, "#A060FF"), (0.45, "#FFFFFF"), (1.0, "#FFD8EC")], scr=("#FFE0F0", 0.25, 0.75))
    PROBE["tip_pre"] = [round(tip[0], 4), round(tip[1], 4)]
    return body

BUILDERS[TAG] = build_mimic; NAMES[TAG] = "mimic"
