# BladeArena — masterpiece skin «Ripper / Риппер» (Tactical concept T1 -> final). Base anchors = Tactical v3.
# Idea: the blade IS a chainsaw bar with a running chain; guard = hazard-orange 2-stroke engine with a big spinning
# drive sprocket; the bar ends in a chrome spear-cap (real point) that hides the chain turn and carries a spinning nose sprocket.
# Rule (Daniil): NO serrations — the bar edge is smooth (hot glowing edge line); chain links are decor ON the bar faces.
# Moving parts: Chain (Scroll +Y, spine-side run), ChainB (Scroll -Y, edge-side run), Drive (Spin Z), Nose (Spin Z).
# Units m, +Y = tip, +X = DOWN in the side view (edge side), Z = thickness (x FAT in finishT).
# exec(): kn2_run.py -> mp1_concepts.py -> mp2_concepts.py -> mpr_ripper.py ; r_build(); r_wip("v1"); r_final()
import bpy, math, json
from mathutils import Vector, Matrix
OUT_IMG = ROOT + r"\docs\references\weapons\masterpiece\ripper"
MOD = ROOT + r"\assets\models\masterpiece\ripper"
OUT_TEX = MOD
TAG = "Ripper"
if "CHAIN" not in SLOTS: SLOTS.append("CHAIN")
CHAIN = SLOTS.index("CHAIN")
_PAL0.setdefault("CHAIN", ("#1A1E26", "#5E6878", "#AEB8C8", "#F4F8FF")); PAL.setdefault("CHAIN", _PAL0["CHAIN"])
GLOW_COL.update({"riphot": ("#FF6A10", "#FFF2D8"), "ripcore": ("#FFD040", "#FFFFF0")})
SKINS["ripperx"] = dict(glow="riphot", gem="ripcore", rim="#FFE2C0", pal={
    "BRASS": ("#7A2400", "#F26A0C", "#FFA43A", "#FFE8C0"), "GUN": ("#07070A", "#18181E", "#34343E", "#8C8C9C"),
    "STEEL": ("#4E5868", "#BCC6D4", "#F6F9FD", "#FFFFFF"), "NAVY": ("#06121E", "#10324A", "#22648A", "#8CC8E8"),
    "WRAP": ("#0A0A0C", "#222228", "#424250", "#9898A6"), "RED": ("#6A0A00", "#E8340A", "#FF7A2A", "#FFE0B0"),
    "WHITE": ("#6A5000", "#F2C200", "#FFE84A", "#FFFFD8"), "BLUE": ("#7A2A00", "#FF7A10", "#FFC040", "#FFF6D8"),
    "CHAIN": ("#1A1E26", "#5E6878", "#AEB8C8", "#F4F8FF")})
P = dict(SEAM=0.0006, LL=0.0074, LW=0.0064, TOOTH=0.0030, W=0.0195, YB=0.028, YN=0.183, TIPY=0.2405, BH=0.0020, RX=0.0122, PITCH=0.0080, HH=0.0105,
         DC=(0.0, 0.022), DR=0.0200, NC=(0.0, 0.1950), NR=0.0084, V=0.06, links=True)

def ogive(W, y0, y1, n=7, pw=1.6, grow=0.0):
    """right half (x>=0) from (W,y0) to the point (0,y1)."""
    out = []
    for i in range(n + 1):
        t = i / n; out.append(((W + grow) * (1 - t ** pw) if i < n else 0.0, y0 + (y1 - y0 + grow * 1.5) * t))
    return out

def bar_poly(grow=0.0, y0=None):
    W, YN, TY = P["W"], P["YN"], P["TIPY"]; y0 = P["YB"] if y0 is None else y0
    r = [(W + grow, y0)] + ogive(W, YN, TY, grow=grow)
    return ccw(r + [(-x, y) for (x, y) in r[::-1] if x > 1e-9])

def link_mesh(k, poly, z0, h, top, s, ins=0.0004, sink=0.0003):
    """cheap raised link on face s (+1/-1): ink side walls + painted top, no bottom/hull."""
    n = len(poly); tp = inset(poly, ins)
    verts = [(x, y, s * (z0 - sink)) for x, y in poly] + [(x, y, s * (z0 + h)) for x, y in tp]
    faces = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n, 2 * n))]
    return k._mk(verts, faces, [INK] * n + [top], False, False)

def dogbone(x, y, L, w, n=4):
    """chain side-link: two round lobes joined by a waist (reads as a link), along Y."""
    r = w / 2; out = []
    for cy, a0 in ((y + L / 2 - r, 0.0), (y - L / 2 + r, math.pi)):
        for j in range(n + 1):
            a = a0 + math.pi * j / n; out.append((x + r * math.cos(a), cy + r * math.sin(a)))
        out.append((x - (r * 0.72 if a0 == 0.0 else -r * 0.72), y))
    return ccw(out)

def rrect(x0, y0, x1, y1, r, n=3):
    out = []
    for (cx, cy, a0) in ((x1 - r, y1 - r, 0.0), (x0 + r, y1 - r, math.pi / 2), (x0 + r, y0 + r, math.pi), (x1 - r, y0 + r, 1.5 * math.pi)):
        for j in range(n + 1):
            a = a0 + (math.pi / 2) * j / n; out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return ccw(out)

def chain_run(k, x, y0, y1, out_sgn, dirn, z0):
    """continuous chrome chain: one rounded side-link per pitch (ink gaps = link seams); every 2nd link carries a
    hot glowing hook tooth leaning along dirn towards out_sgn (inside the bar outline — the edge stays smooth)."""
    p = P["PITCH"]; L = p - P["SEAM"]; w = P["LW"]; i = 0; y = y0
    while y <= y1 + 1e-6:
        if i % 2 == 0:   # wide side plate, overlaps its neighbours, two dark rivets
            Lw = p + 0.0016; ww = w
            base = ccw([(x - ww / 2, y - Lw / 2 + 0.0016), (x - ww / 2 + 0.0016, y - Lw / 2), (x + ww / 2 - 0.0016, y - Lw / 2), (x + ww / 2, y - Lw / 2 + 0.0016),
                        (x + ww / 2, y + Lw / 2 - 0.0016), (x + ww / 2 - 0.0016, y + Lw / 2), (x - ww / 2 + 0.0016, y + Lw / 2), (x - ww / 2, y + Lw / 2 - 0.0016)])
            for s in (1, -1):
                link_mesh(k, base, z0 + 0.0003, 0.0009, CHAIN, s)
                for ry in (y - p / 2, y + p / 2):
                    link_mesh(k, circle(x, ry, 0.0011, 5), z0 + 0.0012, 0.0003, GUN, s, ins=0.0002, sink=0.0002)
        else:            # narrow inner link, lower, between the side plates
            Ln = p - 0.0010; wn = w * 0.62
            base = ccw([(x - wn / 2, y - Ln / 2), (x + wn / 2, y - Ln / 2), (x + wn / 2, y + Ln / 2), (x - wn / 2, y + Ln / 2)])
            for s in (1, -1): link_mesh(k, base, z0, 0.0007, CHAIN, s)
        if i % 2 == 1 and y < 0.189:   # no teeth on the spare links hidden deep under the spear cap
            e = out_sgn; d = dirn; xi = x - e * 0.0006; xo = x + e * w / 2; xt = x + e * (w / 2 + P["TOOTH"])
            tooth = ccw([(xi, y - d * 0.0030), (xo, y - d * 0.0034), (xt, y - d * 0.0006), (xt + e * 0.0003, y + d * 0.0028), (xo - e * 0.0004, y + d * 0.0036),
                         (xi, y + d * 0.0012)])
            for s in (1, -1):
                k.slab(tooth, 0.00045, 0.0, BLUE, zc=s * (z0 + 0.0016), hull=False, glow=True, ink=False)
        i += 1; y += p

def build_ripper():
    k = KitK2(TAG, "ripperx")
    W, BH, RX, HH = P["W"], P["BH"], P["RX"], P["HH"]; TIP = (0.0, P["TIPY"])
    # ---------------- bar (blued steel face, chrome edge band) + hot edge line (smooth, no teeth)
    k.slab(bar_poly(), BH, 0.0007, NAVY, side=STEEL)
    for sx in (1, -1):
        xs = sorted((sx * (W - 0.0002), sx * (W + 0.0017)))
        k.slab(rect(xs[0], 0.052, xs[1], P["YN"]), 0.0013, 0.0, BLUE, hull=False, glow=True, ink=False)
        # chain rails (dark groove under the links)
        xr = sorted((sx * (RX - 0.0046), sx * (RX + 0.0062)))
        k.plate(rect(xr[0], 0.036, xr[1], P["YN"] + 0.004), BH, 0.0004, 0.0003, GUN)
    for i in range(4):   # hazard chevrons -> tip
        y = 0.074 + 0.024 * i
        k.plate(ccw([(-0.0062, y), (0.0, y + 0.0075), (0.0062, y), (0.0062, y + 0.0046), (0.0, y + 0.0121), (-0.0062, y + 0.0046)]), BH, 0.0005, 0.0003, WHITE)
    # ---------------- chain (two runs, scroll in opposite directions)
    z0 = BH + 0.0004
    if P["links"]:
        k.begin("Chain", anim="Scroll", axis="Y", speed=P["V"], amp=P["PITCH"], pivot=(-RX, 0.115, 0.0),
                note="spine-side chain run: sawtooth slide +Y by one link pitch then snap back (seamless, ends hidden under housing/spear cap). x3 on throw")
        chain_run(k, -RX, 0.045, 0.181, -1, 1, z0)
        k.end()
        k.begin("ChainB", anim="Scroll", axis="Y", speed=-P["V"], amp=P["PITCH"], pivot=(RX, 0.115, 0.0),
                note="edge-side chain run: same as Chain but -Y (return run of the loop)")
        chain_run(k, RX, 0.046, 0.198, 1, -1, z0)
        k.end()
    # ---------------- spear cap: chrome armour over the bar nose (real point), hides the chain turn
    cap = ogive(W + 0.0006, P["YN"], P["TIPY"] + 0.0004)
    capp = ccw([(0.0, 0.170), (W + 0.0010, 0.178)] + cap + [(-x, y) for (x, y) in cap[::-1] if x > 1e-9] + [(-(W + 0.0010), 0.178)])
    k.slab(capp, BH + 0.0028, 0.0008, STEEL, side=STEEL)
    ci = ogive(W - 0.0030, P["YN"] + 0.002, P["TIPY"] - 0.0075)
    k.plate(ccw([(0.0, 0.1765), (W - 0.0030, 0.1825)] + ci + [(-x, y) for (x, y) in ci[::-1] if x > 1e-9] + [(-(W - 0.0030), 0.1825)]), BH + 0.0028, 0.0004, 0.0004, NAVY)
    k.plate(ccw([(-0.0060, 0.2085), (0.0, 0.2190), (0.0060, 0.2085), (0.0060, 0.2130), (0.0, 0.2280), (-0.0060, 0.2130)]), BH + 0.0032, 0.0005, 0.0003, RED)
    k.plate(circle(*P["NC"], P["NR"] + 0.0016, 12), BH + 0.0032, 0.0004, 0.0003, GUN)
    k.begin("Nose", anim="Spin", axis="Z", speed=-round(math.degrees(P["V"] / P["NR"])), pivot=(P["NC"][0], P["NC"][1], 0.0),
            note="nose sprocket spins with the chain (clockwise seen from the front face), x3 on throw")
    for s in (1, -1):
        k.slab(star_poly(*P["NC"], [P["NR"]] * 7, P["NR"] - 0.0018, 0.2), 0.0006, 0.0003, STEEL, side=GUN, zc=s * (BH + 0.0044), hull=False)
    k.plate(circle(*P["NC"], 0.0036, 8), BH + 0.0050, 0.0004, 0.0003, BRASS)
    k.gem(P["NC"][0], P["NC"][1], 0.0020, BH + 0.0054, h=0.0010, n=6, bezel=None)
    k.end()
    # ---------------- engine housing = guard (hazard orange shell)
    sh = rrect(-0.037, -0.012, 0.033, 0.057, 0.011, n=3)
    k.slab(sh, HH, 0.0022, BRASS)
    DC, DR = P["DC"], P["DR"]
    k.plate(circle(*DC, DR + 0.0052, 16), HH, 0.0007, 0.0004, GUN)                                  # clutch cover (black)
    k.ring(DC[0], DC[1], DR + 0.0010, DR - 0.0058, 0.0004, 0.0, n=16, zc=HH + 0.0008, ink=False, glow=True, hull=False)
    k.ring(DC[0], DC[1], DR + 0.0010, DR - 0.0058, 0.0004, 0.0, n=16, zc=-(HH + 0.0008), ink=False, glow=True, hull=False)
    k.plate(rrect(0.0262, -0.006, 0.0318, 0.051, 0.0025, n=2), HH, 0.0005, 0.0004, WHITE)                      # hazard band, edge side
    for i in range(5):
        y = -0.004 + 0.0110 * i
        k.plate(ccw([(0.0266, y), (0.0314, y + 0.0040), (0.0314, y + 0.0078), (0.0266, y + 0.0038)]), HH + 0.0005, 0.0003, 0.0002, GUN, ink=False)
    k.plate(stadium(-0.0300, -0.004, -0.0300, 0.018, 0.0042, n=4), HH, 0.0006, 0.0004, GUN)          # fuel window frame
    gm = k.plate(stadium(-0.0300, -0.0015, -0.0300, 0.0155, 0.0026, n=4), HH + 0.0006, 0.0005, 0.0, RED, ink=False, glow=True); to_gem(k, gm)
    for i in range(3):                                                                               # cooling fins, spine top
        y = 0.030 + 0.0065 * i
        k.ribbon([(-0.036, y), (-0.027, y + 0.002)], 0.0026, HH, 0.0006, GUN)
    top = [(-0.031, -0.010), (-0.043, -0.004), (-0.049, 0.012), (-0.049, 0.030), (-0.044, 0.046), (-0.033, 0.054)]
    taper_strip(k, top, 0.0072, 0.0072, 0.0066, WRAP)
    for (a, b) in ((top[1], top[2]), (top[3], top[4])):
        k.ribbon([a, b], 0.0080, 0.0066, 0.0004, BRASS)
    # drive sprocket (big central element) — spins, both faces
    k.begin("Drive", anim="Spin", axis="Z", speed=-round(math.degrees(P["V"] / DR)), pivot=(DC[0], DC[1], 0.0),
            note="drive sprocket in the engine guard spins with the chain (clockwise seen from the front face), x3 on throw")
    for s in (1, -1):
        zc = s * (HH + 0.0015)
        k.slab(star_poly(*DC, [DR] * 8, DR - 0.0045, 0.0), 0.0010, 0.0004, STEEL, side=GUN, zc=zc, hull=False)
    hub = circle(*DC, 0.0112, 12)
    k.plate(hub, HH + 0.0024, 0.0006, 0.0004, BRASS)
    for i in range(5):                                                                                # dark spoke windows
        a = 2 * math.pi * i / 5 + 0.3; a2 = a + 0.75
        win = ccw([(DC[0] + 0.0120 * math.cos(a), DC[1] + 0.0120 * math.sin(a)), (DC[0] + 0.0150 * math.cos(a + 0.12), DC[1] + 0.0150 * math.sin(a + 0.12)),
                   (DC[0] + 0.0150 * math.cos(a2 - 0.12), DC[1] + 0.0150 * math.sin(a2 - 0.12)), (DC[0] + 0.0120 * math.cos(a2), DC[1] + 0.0120 * math.sin(a2))])
        k.plate(win, HH + 0.0024, 0.0004, 0.0, BLUE, ink=False, glow=True)
    k.gem(DC[0], DC[1], 0.0066, HH + 0.0030, h=0.0020, n=8, bezel=STEEL)
    k.end()
    # ---------------- rear handle: black rubber grip, orange wraps, orange D-loop + red throttle
    grip(k, -0.110, -0.006, GUN, WRAP, BRASS, rx=0.0124, rz=0.0110, count=6)
    k.tube(-0.1215, -0.1085, 0.0140, 0.0128, BRASS, n=12)
    loop = []
    for i in range(9):   # smooth D-loop: quadratic bulge towards +X
        t = i / 8; x = 0.022 * (1 - t) + 0.013 * t + 0.016 * math.sin(math.pi * t) ** 0.6
        loop.append((max(x, 0.0145) if 0 < i < 8 else x, -0.010 - 0.098 * t))
    taper_strip(k, loop, 0.0105, 0.0090, 0.0068, BRASS)
    k.slab(ccw([(0.0095, -0.023), (0.0205, -0.026), (0.0215, -0.036), (0.0170, -0.041), (0.0095, -0.039)]), 0.0060, 0.0007, RED)
    fx = {"Aura": (0, 0.040), "EdgeA": (W + 0.001, 0.120), "EdgeB": TIP, "EdgeC": (-(W + 0.001), 0.120), "Spark": TIP,
          "EnergyA": (0, 0.110, 0.003), "EnergyB": (0, 0.160, 0.003), "Drive": (DC[0], DC[1], HH), "Nose": (P["NC"][0], P["NC"][1], 0.004),
          "Exhaust": (-0.030, 0.052, HH), "Fuel": (-0.030, 0.007, HH), "ChainA": (-RX, 0.120, z0), "ChainB": (RX, 0.120, z0)}
    return finishT(k, fx, grip=GRIP_T, tip=TIP, trail_y=TRAIL_T)

BUILDERS[TAG] = build_ripper; NAMES[TAG] = "ripper"

def r_build(**kw):
    P.update(kw)
    for c in list(bpy.data.collections):
        if c.name == f"KN2_{TAG}":
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    return build([TAG])[TAG]

def pose_r(body, mode):
    if mode == "low":
        body.matrix_world = Matrix.Rotation(math.radians(-38), 4, 'Z') @ Matrix.Rotation(math.radians(-58), 4, 'X') @ Matrix.Rotation(math.radians(-35), 4, 'Y')
        body.location = (0, 0, 0)
    else: pose(body, mode)

def r_render(mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(TAG)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{TAG}_Body"]; keep = body.matrix_world.copy()
    pose_r(body, mode); frame(cam, body, 1.10 if mode == "low" else 1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def r_wip(ver, samples=20, modes=("hero", "side", "low")):
    for m in modes: r_render(m, OUT_IMG + rf"\_wip\{ver}_{m}.png", res=(1200, 750), samples=samples)

def r_anim_pose(ph):
    """ph in [0,1]: Scroll parts slide ph*pitch along their axis, Spin parts turn by the matching angle."""
    keep = []
    for o in bpy.data.objects:
        if not (o.name.startswith(TAG + "_Anim_") and "Anim" in o.keys()): continue
        keep.append((o, o.matrix_basis.copy())); a = o["Anim"]; sp = float(o.get("Speed", 0)); amp = float(o.get("Amp", 0))
        T = Matrix(); R = Matrix()
        if a == "Scroll": T = Matrix.Translation(Vector((0, 1, 0)) * (amp * ph * (1 if sp >= 0 else -1)))
        if a == "Spin": R = Matrix.Rotation(math.radians(sp * (P["PITCH"] / P["V"]) * ph), 4, 'Z')
        o.matrix_basis = Matrix.Translation(o.matrix_basis.to_translation()) @ T @ R
    return keep
