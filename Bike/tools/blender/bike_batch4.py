# Bike catalog batch 4 (last 10 bikes) -> assets/models/bikes/<Id>/ ; pipeline = bike_batch3.py one-to-one (kit parts/axes/points, <=12k tris,
# baked 1024 Color/Metalness/Roughness/Emissive, Color bake with Metallic=0, flat stand-off decals, glow only on inserts, big fantasy add-ons).
# Mix: A Thunderbolt, RallyRed, CrewRider | C GoldenWeek | C+ MechaCore, VikingLongride, BoneRider, StormBringer, PrismSeraph, TigerClaw.
# EmissiveMask (<Id>_EmissiveMask.png, max channel of Emissive normalised to 255) is written after the bake by bike_mask.py (outside Blender).
# Usage (MCP):  G = {"ROOT": r"C:\Projects\Roblox\Bike"}; exec(open(G["ROOT"] + r"\tools\blender\bike_batch4.py", encoding="utf-8").read(), G)
#               G["make"]("Thunderbolt")
import bpy, math, os
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
exec(open(os.path.join(ROOT, "tools", "blender", "bike_batch3.py"), encoding="utf-8").read(), globals())
SHOTS_B = os.path.join(ROOT, "docs", "reports", "3d_bikes_batch4")

# ---------------------------------------------------------------- procedural paint fx batch 4 (wood = longship planks, tiger = stripes)
_mk_b3 = mk_mat


def mk_mat(name, spec):
    fx = spec.get("fx")
    if fx not in ("wood", "tiger"): return _mk_b3(name, spec)
    m = _mk_b3(name, {k: v for k, v in spec.items() if k != "fx"})
    N, L = m.node_tree.nodes, m.node_tree.links; bs = N["Principled BSDF"]
    obj = N.new("ShaderNodeTexCoord").outputs["Object"]
    def mix(fac, a, b):
        mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; L.new(fac, mx.inputs["Factor"])
        for sock, v in ((6, a), (7, b)):
            if isinstance(v, str): mx.inputs[sock].default_value = lin(v)
            else: L.new(v, mx.inputs[sock])
        return mx.outputs[2]
    def mrange(src, a, b):
        mr = N.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = a; mr.inputs["From Max"].default_value = b
        L.new(src, mr.inputs["Value"]); return mr.outputs[0]
    def wave(ax, sc, dist, det=2.0):
        wv = N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.bands_direction = ax; wv.inputs["Scale"].default_value = sc
        wv.inputs["Distortion"].default_value = dist; wv.inputs["Detail"].default_value = det; L.new(obj, wv.inputs["Vector"]); return wv.outputs["Fac"]
    if fx == "wood":
        grain = wave("Z", spec.get("ws", 7.0), 3.0)
        col = mix(grain, spec["w1"], spec["w2"])
        seam = mrange(wave("Z", spec.get("ss", 1.5), 0.0, 0.0), 0.94, 0.975)
        L.new(mix(seam, col, spec["seam"]), bs.inputs["Base Color"])
    else:
        st = mrange(wave("Y", spec.get("ts_", 2.6), 7.0, 3.0), 0.74, 0.8)
        cr = N.new("ShaderNodeSeparateXYZ"); L.new(N.new("ShaderNodeTexCoord").outputs["Generated"], cr.inputs[0])
        base = mix(cr.outputs["Z"], spec["base"][0], spec["base"][1])
        L.new(mix(st, base, spec["stripe"]), bs.inputs["Base Color"])
    return m


# ---------------------------------------------------------------- helpers
def flat(o, mat, outline, c, t, nrm, th):
    """flat plate: outline (a along t, b across) lying on a surface with normal nrm"""
    t = V(t).normalized(); nrm = V(nrm); nrm = (nrm - t * nrm.dot(t)).normalized(); ay = nrm.cross(t)
    prism(o, mat, outline, V(c), t, ay, th)


def top_up(t):
    up = V((0, -t.z, t.y))
    return -up if up.z < 0 else up


def zat(poly, y):
    """piecewise-linear z(y) along a (y, z) polyline"""
    for (y0, z0), (y1, z1) in zip(poly, poly[1:]):
        if min(y0, y1) <= y <= max(y0, y1): return z0 + (z1 - z0) * (y - y0) / (y1 - y0)
    return poly[0][1] if abs(y - poly[0][0]) < abs(y - poly[-1][0]) else poly[-1][1]


SPINE = [(1.26, 2.96), (1.05, 2.86), (0.1, 2.58), (-0.75, 2.3), (-1.25, 2.12)]       # MTB blade spine (C)
DBEAM = [(1.49, 2.52), (1.05, 1.95), (0.35, 1.32), (-0.5, 1.17)]                     # MTB blade down beam (C)


def bolt_outline(L, w):
    return [(-0.5 * L, 0.15 * w), (0.08 * L, 0.5 * w), (0.0, 0.1 * w), (0.5 * L, -0.15 * w), (-0.08 * L, -0.5 * w), (0.0, -0.1 * w)]


def leaf_outline(L, W):
    return [(-0.5 * L, 0.0), (-0.25 * L, 0.35 * W), (0.2 * L, 0.45 * W), (0.5 * L, 0.0), (0.2 * L, -0.45 * W), (-0.25 * L, -0.35 * W)]


def branch(o, mat, a, b, nrm, n=6, ll=0.13, lw=0.055, ang=35):
    """laurel branch: thin stem a->b + alternating leaves, lying flat on a surface with normal nrm"""
    a, b = V(a), V(b); t = (b - a).normalized(); nrm = V(nrm); side = nrm.cross(t).normalized()
    sweep(o, mat, [a, b], [0.016, 0.008], 5)
    ca, sa = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    for i in range(n):
        q = (i + 0.5) / n; p = a.lerp(b, q)
        for s in ((-1, 1) if i == n - 1 else ((-1,) if i % 2 else (1,))):
            ld = (t * ca + side * s * sa).normalized()
            flat(o, mat, leaf_outline(ll, lw), p + ld * ll * 0.5, ld, nrm, 0.016)
    flat(o, mat, leaf_outline(ll, lw), b + t * ll * 0.45, t, nrm, 0.016)


def star_pts(r, k=5, inner=0.42, rot=math.pi / 2):
    return [(math.cos(rot + math.pi * i / k) * (r if i % 2 == 0 else r * inner), math.sin(rot + math.pi * i / k) * (r if i % 2 == 0 else r * inner)) for i in range(2 * k)]


def wheel_fire(P, g, S, kind, m1, m2):
    p = BIKE[kind]; tr = p["tr"] * S.get("trs", 1.0); Rm = p["R"] - tr; rr = Rm - tr * 0.82
    for W, c in ((P["WheelFront"], g["aF"]), (P["WheelBack"], g["aB"])):
        for s in (-1, 1):
            xo = X * s * (tr * 1.12 + 0.03)
            for i in range(9):
                U = 2 * math.pi * i / 9; rad = V((0, math.cos(U), math.sin(U))); tan = V((0, -math.sin(U), math.cos(U)))
                a = V(c) + rad * (rr - 0.12) + xo
                sweep(W, m1, [a, a + rad * 0.2 + tan * 0.12 + X * s * 0.02, a + rad * 0.34 + tan * 0.32 + X * s * 0.03], [0.06, 0.045, 0.004], 6, k=2)
                b = a + rad * 0.05 + X * s * 0.012
                sweep(W, m2, [b, b + rad * 0.14 + tan * 0.08 + X * s * 0.02, b + rad * 0.22 + tan * 0.2 + X * s * 0.03], [0.03, 0.022, 0.003], 5, k=2)


# ---------------------------------------------------------------- extras batch 4
def ex_thunder(P, g, S, kind):
    """Thunderbolt: lightning bolts on top of the top tube (yellow on black) and the down tube (black on yellow) + fork lowers"""
    F, K = P["Frame"], P["Fork"]; p = g["p"]; d, n = g["d"], g["n"]; BB = g["BB"]; on = g["on"]
    TT0 = g["HT"] + d * 0.05; SJ = V((0, p["seat"][1] + 0.22, p["seat"][2] - 0.5)); TTJ = BB.lerp(SJ, 0.82)
    t = (TTJ - TT0).normalized(); up = top_up(t)
    for q, L in ((0.3, 0.72), (0.72, 0.6)):
        flat(F, "boltY", bolt_outline(L, 0.13), TT0.lerp(TTJ, q) + Z * 0.07 * math.sin(math.pi * q) + up * 0.122, t, up, 0.02)
    DT0 = on(p["hb"] + 0.12); DT1 = BB + V((0, 0.14, 0.1)); t = (DT1 - DT0).normalized(); up = top_up(t)
    for q, L in ((0.28, 0.8), (0.7, 0.66)):
        flat(F, "boltK", bolt_outline(L, 0.15), DT0.lerp(DT1, q) + V((0, 0.05, -0.1)) * math.sin(math.pi * q) + up * 0.185, t, up, 0.02)
    lw = 0.36; zm = g["aF"].z + 0.66
    leg = lambda z: g["aF"] + d * ((z - g["aF"].z) / d.z)
    for s in (-1, 1):
        flat(K, "boltY", bolt_outline(0.62, 0.16), leg(zm - 0.3) + X * s * (lw + 0.152), d, X * s, 0.02)


def ex_rally(P, g, S, kind):
    """Rally Red: race plate with number on the bars + white/red racing stripes on top of the tubes"""
    F, H = P["Frame"], P["Handlebar"]; p = g["p"]; d = g["d"]; BB = g["BB"]; on = g["on"]
    TT0 = g["HT"] + d * 0.05; SJ = V((0, p["seat"][1] + 0.22, p["seat"][2] - 0.5)); TTJ = BB.lerp(SJ, 0.82)
    t = (TTJ - TT0).normalized(); up = top_up(t)
    for q in (0.12, 0.3, 0.48, 0.66, 0.84):
        flat(F, "stripeR", [(-0.1, -0.04), (0.1, -0.04), (0.1, 0.04), (-0.1, 0.04)], TT0.lerp(TTJ, q) + Z * 0.07 * math.sin(math.pi * q) + up * 0.121, t, up, 0.02)
    DT0 = on(p["hb"] + 0.12); DT1 = BB + V((0, 0.14, 0.1)); t = (DT1 - DT0).normalized(); up = top_up(t)
    for q in (0.12, 0.3, 0.48, 0.66, 0.84):
        for s in (-1, 1):
            flat(F, "stripeW", [(-0.11, -0.022), (0.11, -0.022), (0.11, 0.022), (-0.11, 0.022)],
                 DT0.lerp(DT1, q) + V((0, 0.05, -0.1)) * math.sin(math.pi * q) + up * 0.186 + X * s * 0.05, t, up, 0.02)
    C = g["ST"] + V((0, p["stem"], 0.06)); nz = V((0, 1, 0.3)).normalized(); ex = X; ey = nz.cross(ex).normalized() * -1
    if ey.z < 0: ey = -ey
    org = C + V((0, 0.24, 0.42))
    pl = [(-0.4, 0.3), (0.4, 0.3), (0.43, 0.0), (0.38, -0.27), (0.0, -0.33), (-0.38, -0.27), (-0.43, 0.0)]
    prism(H, "plateW", pl, org, ex, ey, 0.04)
    prism(H, "plateR", [(a * 1.06, b * 1.06) for a, b in pl], org - nz * 0.03, ex, ey, 0.02)
    for x0, ch in ((-0.15, "2"), (0.14, "2")): seg_digit(H, "plateR", org + nz * 0.03, -ex, ey, nz, x0, ch, W=0.2, H=0.36)   # -ex: digits read correctly from the front
    for s in (-1, 1): cyl(H, "dark", org - nz * 0.06 + ex * s * 0.3 + ey * 0.2, nz, 0.035, 0.14, 8)


def ex_crew(P, g, S, kind):
    """Crew Rider: big round group badge mounted inside the main triangle (both faces)"""
    F = P["Frame"]; c = V((0, 0.2, 1.88))
    gear(F, "badgeW", c, X, 0.34, 0.0, 0.04, n=32)
    torus(F, "badgeC", c, X, 0.34, 0.03, nu=32, nv=4, sx=1.6)
    for s in (-1, 1):
        gear(F, "badgeN", c + X * s * 0.026, X, 0.275, 0.0, 0.012, n=32)
        prism(F, "badgeC", star_pts(0.19), c + X * s * 0.036 + Z * 0.02, Y, Z, 0.012)
        prism(F, "badgeW", [(-0.17, -0.2), (0.17, -0.2), (0.12, -0.25), (-0.12, -0.25)], c + X * s * 0.036, Y, Z, 0.012)
    for zz, yy in ((2.2, 0.2), (1.56, 0.2)): box(F, "dark", V((0, yy, zz)), (0.08, 0.1, 0.06), bev=0.02)   # mount clamps


def ex_mecha(P, g, S, kind):
    """Mecha Core: reactor core in the frame, armour shell on the spine, head visor (fork), shin armour on the fork, hydraulic pistons"""
    F, K = P["Frame"], P["Fork"]; on = g["on"]; d, n = g["d"], g["n"]; p = g["p"]
    c = V((0, 0.62, 2.28))
    cyl(F, "armor2", c, X, 0.36, 0.34, 20)
    cyl(F, "core", c, X, 0.24, 0.4, 20)
    for s in (-1, 1):
        torus(F, "anod", c + X * s * 0.18, X, 0.33, 0.035, nu=20, nv=4)
        for i in range(6):
            U = 2 * math.pi * i / 6; cyl(F, "piston", c + X * s * 0.19 + V((0, math.cos(U), math.sin(U))) * 0.3, X, 0.03, 0.05, 6)
        a = V((s * 0.27, 1.15, 2.25)); b = V((s * 0.27, 0.85, 2.64))
        cyl(F, "armor2", a.lerp(b, 0.3), b - a, 0.06, 0.32, 10); cyl(F, "piston", a.lerp(b, 0.72), b - a, 0.034, 0.3, 8)
        for q in (a, b): cyl(F, "anod", q, X, 0.06, 0.08, 10)
    sp0, sp1 = V((0, 1.05, 2.86)), V((0, 0.1, 2.58)); t = (sp1 - sp0).normalized(); up = top_up(t)
    flat(F, "armor", [(-0.46, -0.16), (-0.3, -0.23), (0.4, -0.2), (0.5, 0.0), (0.4, 0.2), (-0.3, 0.23), (-0.46, 0.16)], sp0.lerp(sp1, 0.5) + up * 0.215, t, up, 0.05)
    for q in (-0.15, 0.15): flat(F, "core", [(-0.03, -0.12), (0.03, -0.12), (0.03, 0.12), (-0.03, 0.12)], sp0.lerp(sp1, 0.5 + q) + up * 0.245, t, up, 0.02)
    vc = on(2.72) + n * 0.27
    flat(K, "armor", [(-0.34, 0.24), (0.34, 0.24), (0.38, -0.04), (0.13, -0.27), (-0.13, -0.27), (-0.38, -0.04)], vc, X, n, 0.06)
    flat(K, "core", [(-0.24, -0.035), (0.24, -0.035), (0.2, 0.035), (-0.2, 0.035)], vc + n * 0.035 + d * -0.06, X, n, 0.02)
    lw = 0.36; zm = g["aF"].z + 0.66; leg = lambda z: g["aF"] + d * ((z - g["aF"].z) / d.z)
    for s in (-1, 1):
        sc = leg(zm - 0.28) + X * s * (lw + 0.2)
        flat(K, "armor", [(-0.42, -0.1), (-0.28, -0.18), (0.36, -0.15), (0.46, 0.0), (0.36, 0.15), (-0.28, 0.18), (-0.42, 0.1)], sc, d, X * s, 0.05)
        flat(K, "core", [(-0.25, -0.025), (0.25, -0.025), (0.25, 0.025), (-0.25, 0.025)], sc + X * s * 0.03, d, X * s, 0.015)
        box(K, "armor2", leg(zm - 0.28) + X * s * (lw + 0.13), (0.1, 0.14, 0.16), rot_from(X, -d), bev=0.03)


def ex_viking(P, g, S, kind):
    """Viking Longride: serpent prow on the fork, curled stern post, iron bands, round shields on both wheel faces with glowing runes"""
    F, K = P["Frame"], P["Fork"]; on = g["on"]; d, n = g["d"], g["n"]; p = g["p"]
    b0 = on(2.2) + n * 0.18
    neck = [b0, b0 + V((0, 0.22, 0.3)), b0 + V((0, 0.38, 0.6)), b0 + V((0, 0.5, 0.74))]
    sweep(K, "paint", neck, [0.13, 0.12, 0.11, 0.1], 10, k=3)
    H0 = neck[-1]; fwd = V((0, 1, -0.08)).normalized(); up = X.cross(fwd).normalized()
    rings = []
    for t_, w, h in ((-0.08, 0.12, 0.12), (0.1, 0.17, 0.18), (0.32, 0.16, 0.15), (0.52, 0.11, 0.1), (0.66, 0.06, 0.06)):
        cc = H0 + fwd * t_; rings.append([cc + X * (w * math.cos(2 * math.pi * j / 12)) + up * (h * math.sin(2 * math.pi * j / 12)) for j in range(12)])
    loft(K, "paint", rings)
    for s in (-1, 1):
        box(K, "rune", H0 + fwd * 0.22 + up * 0.08 + X * s * 0.15, (0.05, 0.12, 0.06), rot_from(X, up), bev=0.015)     # glowing eyes
        sweep(K, "paint2", [H0 + fwd * 0.05 + up * 0.12 + X * s * 0.08, H0 - fwd * 0.2 + up * 0.32 + X * s * 0.16, H0 - fwd * 0.42 + up * 0.36 + X * s * 0.2],
              [0.05, 0.035, 0.006], 6, k=2)                                                                                      # back-swept frills
        for i in range(4): spike(K, "iron", H0 + fwd * (0.3 + i * 0.09) - up * 0.1 + X * s * 0.09 * (1 - i * 0.15), -up + fwd * 0.3, 0.08, 0.02, 4)
    for i in range(4): spike(K, "iron", neck[0].lerp(neck[-1], 0.15 + i * 0.25) - fwd * 0.1 + V((0, -0.02, 0.02)), V((0, -1, 0.4)), 0.16, 0.035, 4)
    torus(K, "iron", neck[0].lerp(neck[1], 0.3), neck[1] - neck[0], 0.135, 0.03, nu=14, nv=4)
    stern = [V((0, -1.3, 2.24)), V((0, -1.75, 2.45)), V((0, -2.05, 2.85)), V((0, -1.95, 3.2)), V((0, -1.72, 3.22)), V((0, -1.68, 3.03))]
    sweep(F, "paint", stern, [0.1, 0.1, 0.09, 0.07, 0.05, 0.03], 10, k=3)
    torus(F, "iron", V((0, -1.6, 2.36)), V((0, -1, 0.5)), 0.11, 0.028, nu=14, nv=4)
    TT0 = g["HT"] + d * 0.06; SC = V((0, p["seat"][1] + 0.13, p["seat"][2] - 0.22)); ts = S["ts"]
    for a_, b_, q, r in ((TT0, V((0, 0.75, 2.62)), 0.35, 0.13), (V((0, -0.35, 2.38)), SC, 0.6, 0.12)):
        torus(F, "iron", a_.lerp(b_, q), b_ - a_, r * ts, 0.03, nu=14, nv=4)
    DT0 = on(p["hb"] + 0.1); DT1 = g["BB"] + V((0, 0.1, 0.05))
    for q in (0.12, 0.85): torus(F, "iron", DT0.lerp(DT1, q), DT1 - DT0, 0.125 * ts, 0.03, nu=14, nv=4)
    for W, c in ((P["WheelFront"], g["aF"]), (P["WheelBack"], g["aB"])):
        c = V(c)
        for s in (-1, 1):
            o = c + X * s * 0.1
            gear(W, "shieldA", o, X, 0.64, 0.0, 0.03, n=28)
            torus(W, "iron", o, X, 0.64, 0.035, nu=28, nv=4)
            box(W, "shieldB", o + X * s * 0.018, (0.012, 0.17, 1.24)); box(W, "shieldB", o + X * s * 0.018, (0.012, 1.24, 0.17))
            ellipsoid(W, "iron", o + X * s * 0.02, X, 0.14, 0.08, nu=12, nv=6)
            for i in range(4):
                U = math.pi / 4 + math.pi / 2 * i; rad = V((0, math.cos(U), math.sin(U)))
                box(W, "rune", o + X * s * 0.022 + rad * 0.42, (0.012, 0.05, 0.15), rot_from(X, rad))
            for i in range(10):
                U = 2 * math.pi * (i + 0.5) / 10; cyl(W, "iron", o + X * s * 0.02 + V((0, math.cos(U), math.sin(U))) * 0.55, X, 0.025, 0.02, 6)


def ex_bone(P, g, S, kind):
    """Bone Rider: vertebrae along the spine, ribs, skull headlight with green eyes (fork), green fire on the tyre walls"""
    F, K = P["Frame"], P["Fork"]; on = g["on"]; n = g["n"]
    for y in (1.0, 0.7, 0.4, 0.1, -0.2):
        z = zat(SPINE, y)
        sweep(F, "bone", [V((0, y, z + 0.14)), V((0, y - 0.1, z + 0.32)), V((0, y - 0.2, z + 0.42))], [0.06, 0.05, 0.035], 8, k=2)
        ellipsoid(F, "bone", V((0, y, z + 0.12)), V((0, -1, 0.3)), 0.09, 0.07, nu=10, nv=5)
    for y0 in (0.95, 0.65, 0.35, 0.05):
        zs = zat(SPINE, y0); ze = zat(DBEAM, y0 - 0.22)
        for s in (-1, 1):
            sweep(F, "bone", [V((s * 0.1, y0, zs - 0.14)), V((s * 0.36, y0 - 0.06, zs - 0.3)), V((s * 0.42, y0 - 0.14, (zs + ze) / 2)), V((s * 0.2, y0 - 0.22, ze + 0.2))],
                  [0.05, 0.045, 0.04, 0.035], 7, k=3)
    P0 = on(2.6) + n * 0.4; fwd = V((0, 1, -0.1)).normalized(); up = X.cross(fwd).normalized()
    ellipsoid(K, "bone", P0, fwd, 0.29, 0.32, nu=16, nv=9)
    box(K, "bone", P0 + fwd * 0.16 - up * 0.23, (0.34, 0.24, 0.14), rot_from(X, up), bev=0.04)
    for s in (-1, 1):
        e = P0 + fwd * 0.22 + up * 0.04 + X * s * 0.12
        ellipsoid(K, "socket", e, fwd, 0.09, 0.07, nu=10, nv=5)
        ellipsoid(K, "neon", e + fwd * 0.04, fwd, 0.05, 0.04, nu=8, nv=4)
    prism(K, "socket", [(-0.05, 0.0), (0.05, 0.0), (0.0, 0.08)], P0 + fwd * 0.3 - up * 0.1, X, up, 0.04)
    for i in range(5):
        box(K, "bone", P0 + fwd * 0.28 - up * (0.33) + X * (i - 2) * 0.06, (0.045, 0.04, 0.07), rot_from(X, up), bev=0.01)
    wheel_fire(P, g, S, kind, "gfire", "gfire2")


def ex_storm(P, g, S, kind):
    """Storm Bringer: thunder cloud on top of the spine, lightning bolts under it, zig-zag lightning on both rim faces"""
    F = P["Frame"]
    for y, dx, dz, r in ((1.3, 0.0, 0.5, 0.36), (0.95, 0.2, 0.42, 0.33), (0.95, -0.2, 0.42, 0.32), (0.85, 0.0, 0.72, 0.3), (0.55, 0.0, 0.52, 0.38),
                         (0.25, 0.17, 0.4, 0.28), (0.25, -0.17, 0.4, 0.28), (0.35, 0.0, 0.7, 0.26), (-0.08, 0.0, 0.4, 0.25)):
        ellipsoid(F, "cloud", V((dx, y, zat(SPINE, y) + dz)), Y, r, r * 1.35, nu=12, nv=7)
    for s in (-1, 1):
        for pts in ([(0.95, 2.55), (0.68, 2.33), (0.84, 2.18), (0.52, 1.88)], [(0.25, 2.4), (0.05, 2.2), (0.2, 2.08), (-0.05, 1.82)]):
            sweep(F, "bolt", [V((s * 0.11, y, z)) for y, z in pts], [0.03, 0.026, 0.022, 0.006], 5)
    p = BIKE[kind]; tr = p["tr"] * S.get("trs", 1.0); rr = (p["R"] - tr) - tr * 0.82; sxo = 0.085 * S.get("rimS", 1.0) * 1.45 + 0.008
    for W, c in ((P["WheelFront"], g["aF"]), (P["WheelBack"], g["aB"])):
        for s in (-1, 1):
            pts = []
            for i in range(41):
                U = 2 * math.pi * i / 40; pts.append(V(c) + X * s * sxo + V((0, math.cos(U), math.sin(U))) * (rr + (0.045 if i % 2 else -0.045)))
            sweep(W, "bolt", pts, 0.017, 4, caps=False)


def ex_seraph(P, g, S, kind):
    """Prism Seraph: angel wings of light-prism feathers behind the saddle (glow only on thin feather cores), golden mounts"""
    F = P["Frame"]; Nw = V((0, 1, 0.15)).normalized()
    cols = ["pf0", "pf1", "pf2", "pf3", "pf4", "pf5", "pf6"]
    for s in (-1, 1):
        O = V((s * 0.32, -1.6, 2.4))
        sweep(F, "paint2", [V((s * 0.06, -1.0, 2.18)), V((s * 0.2, -1.35, 2.26)), O], [0.05, 0.05, 0.06], 8, k=2)
        ellipsoid(F, "paint2", O, X, 0.15, 0.12, nu=10, nv=5)
        for k in range(7):
            th = math.radians(-6 + k * 13); dr = V((s * math.cos(th), -0.45, math.sin(th))).normalized()
            L = 1.3 + 1.4 * math.sin(math.pi * (k + 1) / 8); w = 0.34; ay = Nw.cross(dr).normalized()
            org = O + dr * 0.06
            prism(F, cols[k], [(0, 0), (0.12 * L, 0.5 * w), (0.85 * L, 0.4 * w), (L, 0), (0.85 * L, -0.4 * w), (0.12 * L, -0.5 * w)], org, dr, ay, 0.045)
            nz = dr.cross(ay).normalized()
            for sg in (-1, 1): sweep(F, "pline", [org + dr * 0.12 * L + nz * sg * 0.026, org + dr * 0.9 * L + nz * sg * 0.026], [0.02, 0.008], 4)


def ex_tiger(P, g, S, kind):
    """Tiger Claw: three curved claws on each fork leg, two sabre fangs hanging from the bars"""
    K, H = P["Fork"], P["Handlebar"]; d, n = g["d"], g["n"]; p = g["p"]
    lw = 0.36; leg = lambda z: g["aF"] + d * ((z - g["aF"].z) / d.z)
    for s in (-1, 1):
        for z, L in ((2.0, 1.0), (1.76, 0.9), (1.52, 0.8)):
            b = leg(z) + X * s * (lw + 0.1) + n * 0.05
            sweep(K, "claw", [b, b + n * 0.2 * L + X * s * 0.06, b + n * 0.36 * L + d * 0.08 + X * s * 0.07, b + n * 0.4 * L + d * 0.24 * L + X * s * 0.06],
                  [0.065, 0.055, 0.035, 0.004], 8, k=3)
            cyl(K, "paint2", b, X, 0.08, 0.08, 10)
    C = g["ST"] + V((0, p["stem"], 0.06))
    box(H, "paint2", C + V((0, 0.14, -0.02)), (0.46, 0.14, 0.12), bev=0.04)
    for s in (-1, 1):
        b = C + V((s * 0.16, 0.14, -0.04))
        sweep(H, "claw", [b, b + V((s * 0.02, 0.24, -0.2)), b + V((0, 0.33, -0.46))], [0.075, 0.055, 0.005], 9, k=3)


def ex_golden(P, g, S, kind):
    """Golden Week: ivory laurel branches on the fork legs and chainstay plates + laurel wreath around the head badge"""
    F, K = P["Frame"], P["Fork"]; d, n = g["d"], g["n"]; p = g["p"]; on = g["on"]; ts = S["ts"]
    lw = 0.3; leg = lambda z: g["aF"] + d * ((z - g["aF"].z) / d.z); crown = leg(p["hb"] - 0.12)
    for s in (-1, 1):
        a = crown + X * s * (lw + 0.11 * ts); b = leg(g["aF"].z + 0.3) + X * s * (lw + 0.09 * ts)
        branch(K, "laurel", a + (b - a) * 0.08, b, X * s, n=5, ll=0.22, lw=0.09, ang=40)
        BB, aB = g["BB"], g["aB"]
        branch(F, "laurel", V((s * 0.272, BB.y - 0.3, BB.z - 0.06)), V((s * 0.272, aB.y + 0.55, aB.z - 0.06)), X * s, n=4, ll=0.17, lw=0.07)
    nrm = (n - d * n.dot(d)).normalized(); bp = on((p["hb"] + p["ht"]) / 2) + nrm * (0.2 * ts + 0.04); up = -d
    for s in (-1, 1):
        for i in range(5):
            th = math.radians(-80 + i * 32); pos = bp + (X * s * math.cos(th) + up * math.sin(th)) * 0.15
            tg = (X * -s * math.sin(th) + up * math.cos(th)).normalized()
            flat(F, "laurel", leaf_outline(0.13, 0.06), pos, tg, nrm, 0.016)


EXTRAS.update({"thunder": ex_thunder, "rally": ex_rally, "crew": ex_crew, "mecha": ex_mecha, "viking": ex_viking,
               "bone": ex_bone, "storm": ex_storm, "seraph": ex_seraph, "tiger": ex_tiger, "golden": ex_golden})
EXTRA_MATS.update({
    "boltY": dict(c="#FFC812", rough=0.3, coat=0.8), "boltK": dict(c="#111216", rough=0.3, coat=0.8),
    "stripeW": dict(c="#F4F5F7", rough=0.3, coat=0.8), "stripeR": dict(c="#D7141E", rough=0.3, coat=0.8),
    "plateW": dict(c="#F4F5F7", rough=0.4, coat=0.5), "plateR": dict(c="#D7141E", rough=0.4),
    "badgeW": dict(c="#F4F6F8", rough=0.3, coat=0.8), "badgeN": dict(c="#14203A", rough=0.3, coat=0.8), "badgeC": dict(c="#2EC4FF", met=0.4, rough=0.25, coat=0.8),
    "armor": dict(c=["#3A3F48", "#6B7380", "#A9B1BD"], axis="Z", met=0.85, rough=0.3), "armor2": dict(c="#1E2228", met=0.7, rough=0.35),
    "piston": dict(c="#DDE2EA", met=1.0, rough=0.1), "core": dict(c="#3CF2FF", emit=1.0, ec="#22D8FF", rough=0.3),
    "iron": dict(c="#4A4038", met=0.9, rough=0.45), "rune": dict(c="#5FE8FF", emit=1.0, ec="#38D6FF", rough=0.4),
    "shieldA": dict(c="#B3261E", rough=0.6), "shieldB": dict(c="#EDE2C8", rough=0.6),
    "bone": dict(c="#EAE0C6", rough=0.45, coat=0.3), "socket": dict(c="#0E0F0C", rough=0.6),
    "gfire": dict(c="#3BFF4F", emit=1.0, ec="#1FD43A", rough=0.5), "gfire2": dict(c="#C6FF9A", emit=1.0, ec="#8CFF6A", rough=0.5),
    "cloud": dict(c=["#3A3F55", "#7A8299", "#C9D0DE"], axis="Z", rough=0.9), "bolt": dict(c="#E8F6FF", emit=1.0, ec="#8AD8FF", rough=0.3),
    "pf0": dict(c="#BFEFFF", met=0.2, rough=0.08, coat=1.0), "pf1": dict(c="#C9D8FF", met=0.2, rough=0.08, coat=1.0),
    "pf2": dict(c="#E2CCFF", met=0.2, rough=0.08, coat=1.0), "pf3": dict(c="#FFD1EC", met=0.2, rough=0.08, coat=1.0),
    "pf4": dict(c="#FFE0C2", met=0.2, rough=0.08, coat=1.0), "pf5": dict(c="#FFF4B8", met=0.2, rough=0.08, coat=1.0),
    "pf6": dict(c="#D2FFE6", met=0.2, rough=0.08, coat=1.0), "pline": dict(c="#FFF6D8", emit=1.0, ec="#FFE7A0", rough=0.3),
    "claw": dict(c="#F1E8D2", rough=0.3, coat=0.6), "laurel": dict(c="#FFF6E2", met=0.3, rough=0.2, coat=1.0),
})

# ---------------------------------------------------------------- catalog batch 4 (catalog order)
BIKES = {
    "Thunderbolt": dict(kind="MTB", style="A", rarity="Rare", name="Thunderbolt", brand=("VELTRA", "THUNDERBOLT"), extra="thunder", S=dict(two_tone=True),
                        mats={"paint": dict(c="#FFC812", rough=0.18, coat=1.0), "paint2": dict(c="#111216", rough=0.2, coat=1.0),
                              "anod": dict(c="#FFC812", met=0.8, rough=0.28), "anod2": dict(c="#FFC812", met=0.8, rough=0.28), "stanch": dict(c="#2A2C31", met=1.0, rough=0.12),
                              "spring": dict(c="#FFC812", rough=0.3, coat=0.8), "rim": dict(c="#111216", met=0.5, rough=0.3), "skin": dict(c="#2A2A2E", rough=0.8),
                              "decal": dict(c="#111216", rough=0.3), "decal2": dict(c="#FFC812", rough=0.3)}),
    "RallyRed": dict(kind="MTB", style="A", rarity="Rare", name="Rally Red", brand=("VELTRA", "RALLY RED"), extra="rally", S=dict(two_tone=True),
                     mats={"paint": dict(c="#D7141E", rough=0.16, coat=1.0), "paint2": dict(c="#F4F5F7", rough=0.2, coat=1.0),
                           "anod": dict(c="#1E2026", met=0.7, rough=0.3), "anod2": dict(c="#1E2026", met=0.7, rough=0.3), "stanch": dict(c="#DDE2EA", met=1.0, rough=0.12),
                           "spring": dict(c="#F4F5F7", rough=0.3, coat=0.8), "rim": dict(c="#F4F5F7", met=0.3, rough=0.3), "skin": dict(c="#2A2A2E", rough=0.8),
                           "decal": dict(c="#F4F5F7", rough=0.3), "decal2": dict(c="#D7141E", rough=0.3)}),
    "MechaCore": dict(kind="MTB", style="C", rarity="Legendary", name="Mecha Core", brand=("NOVAFORGE", "MECHA CORE"), extra="mecha", S=dict(rim_neon=False, rim_line=True),
                      mats={"paint": dict(c=["#14171C", "#2B313A", "#55606E", "#8E99A8"], axis="Z", met=0.8, rough=0.3), "paint2": dict(c="#1A1D22", met=0.6, rough=0.35),
                            "neon": dict(c="#3CF2FF", emit=3.0), "anod": dict(c="#FF8A1A", met=0.8, rough=0.3), "anod2": dict(c="#FF8A1A", met=0.8, rough=0.3),
                            "stanch": dict(c="#DDE2EA", met=1.0, rough=0.1), "rim": dict(c="#1A1D22", met=0.6, rough=0.3), "ring": dict(c="#FF8A1A", met=0.8, rough=0.3),
                            "crank": dict(c="#1A1D22", met=0.6, rough=0.3), "carbon": dict(c="#2B313A", met=0.8, rough=0.3),
                            "badge": dict(c="#3CF2FF", emit=4.0), "decal": dict(c="#FF8A1A", rough=0.35), "decal2": dict(c="#3CF2FF", emit=2.0)}),
    "VikingLongride": dict(kind="BMX", style="C", rarity="Legendary", name="Viking Longride", brand=("NOVAFORGE", "LONGRIDE"), extra="viking",
                           S=dict(rim_neon=False, rim_line=False, rotor_neon=False),
                           mats={"paint": dict(fx="wood", c="#6B4423", w1="#5A3519", w2="#8E5E33", seam="#2A170A", ws=7.0, ss=1.5, rough=0.6),
                                 "paint2": dict(fx="wood", c="#3E2614", w1="#3A2312", w2="#5C3B20", seam="#1A0E06", ws=9.0, ss=2.2, rough=0.6),
                                 "neon": dict(c="#B0782E", met=0.9, rough=0.35), "anod": dict(c="#4A4038", met=0.9, rough=0.45), "anod2": dict(c="#4A4038", met=0.9, rough=0.45),
                                 "peg": dict(c="#4A4038", met=0.9, rough=0.45), "ring": dict(c="#4A4038", met=0.9, rough=0.45), "rim": dict(c="#2A2420", met=0.8, rough=0.45),
                                 "rotor": dict(c="#4A4038", met=0.9, rough=0.45), "tire": dict(c="#2A2622", rough=0.85, noise=180), "saddle": dict(c="#5A3A22", rough=0.7, noise=250),
                                 "saddle2": dict(c="#B3261E", rough=0.6), "grip": dict(c="#5A3A22", rough=0.8, noise=300),
                                 "badge": dict(c="#5FE8FF", emit=3.0), "decal": dict(c="#EDE2C8", rough=0.5), "decal2": dict(c="#5FE8FF", emit=1.5)}),
    "BoneRider": dict(kind="MTB", style="C", rarity="Mythic", name="Bone Rider", brand=("NOVAFORGE", "BONE RIDER"), extra="bone", S=dict(rim_neon=False, rim_line=True),
                      mats={"paint": dict(c=["#B8AC8E", "#D9CFB4", "#F2EBD8"], axis="Z", rough=0.4, coat=0.4), "paint2": dict(c="#16170F", rough=0.5),
                            "neon": dict(c="#3BFF4F", emit=3.0), "anod": dict(c="#2A2C24", met=0.8, rough=0.4), "anod2": dict(c="#2A2C24", met=0.8, rough=0.4),
                            "stanch": dict(c="#D9CFB4", met=0.6, rough=0.25), "rim": dict(c="#16170F", met=0.5, rough=0.35), "ring": dict(c="#2A2C24", met=0.8, rough=0.4),
                            "crank": dict(c="#16170F", met=0.5, rough=0.35), "tire": dict(c="#14150F", rough=0.85, noise=180), "carbon": dict(c="#D9CFB4", rough=0.3),
                            "badge": dict(c="#3BFF4F", emit=4.0), "decal": dict(c="#16170F", rough=0.4), "decal2": dict(c="#3BFF4F", emit=2.0)}),
    "StormBringer": dict(kind="MTB", style="C", rarity="Mythic", name="Storm Bringer", brand=("NOVAFORGE", "STORM"), extra="storm", S=dict(rim_neon=False, rim_line=False),
                         mats={"paint": dict(c=["#0E1120", "#1F2742", "#3A4672", "#7E8FC4"], axis="Y", diag=True, met=0.6, rough=0.2, coat=1.0),
                               "paint2": dict(c="#0E1120", met=0.5, rough=0.25, coat=1.0), "neon": dict(c="#8AD8FF", emit=3.0),
                               "anod": dict(c="#C9D3FF", met=1.0, rough=0.15), "anod2": dict(c="#C9D3FF", met=1.0, rough=0.15), "stanch": dict(c="#C9D3FF", met=1.0, rough=0.12),
                               "rim": dict(c="#0E1120", met=0.6, rough=0.2), "ring": dict(c="#C9D3FF", met=1.0, rough=0.15), "crank": dict(c="#0E1120", met=0.6, rough=0.2),
                               "tire": dict(c="#151826", rough=0.85, noise=180), "carbon": dict(c="#1F2742", rough=0.15, coat=1.0),
                               "badge": dict(c="#8AD8FF", emit=4.0), "decal": dict(c="#E8F6FF", emit=2.0), "decal2": dict(c="#C9D3FF", met=1.0, rough=0.2)}),
    "PrismSeraph": dict(kind="BMX", style="C", rarity="Secret", name="Prism Seraph", brand=("NOVAFORGE", "SERAPH"), extra="seraph", S=dict(rim_neon=False, rim_line=True),
                        mats={"paint": dict(c=["#DCE4FF", "#F4F6FF", "#FFE9F6"], axis="Y", diag=True, met=0.3, rough=0.12, coat=1.0),
                              "paint2": dict(c="#E8C46A", met=1.0, rough=0.15), "neon": dict(c="#FFE7A0", emit=3.0),
                              "anod": dict(c="#E8C46A", met=1.0, rough=0.15), "anod2": dict(c="#E8C46A", met=1.0, rough=0.15), "peg": dict(c="#E8C46A", met=1.0, rough=0.15),
                              "ring": dict(c="#E8C46A", met=1.0, rough=0.15), "rim": dict(c="#F4F6FF", met=0.3, rough=0.15), "tire": dict(c="#E6E8F0", rough=0.7, noise=180),
                              "skin": dict(c="#E6E8F0", rough=0.7), "saddle": dict(c="#F4F6FF", rough=0.5, noise=250), "saddle2": dict(c="#E8C46A", met=1.0, rough=0.2),
                              "grip": dict(c="#F4F6FF", rough=0.7), "badge": dict(c="#FFE7A0", emit=4.0), "decal": dict(c="#C9A24A", met=1.0, rough=0.2), "decal2": dict(c="#B98CFF", rough=0.3)}),
    "TigerClaw": dict(kind="MTB", style="C", rarity="Legendary", name="Tiger Claw", brand=("NOVAFORGE", "TIGER CLAW"), extra="tiger", S=dict(rim_neon=False, rim_line=True),
                      mats={"paint": dict(fx="tiger", c="#E86A10", base=["#C9500A", "#FF9A2A"], stripe="#0D0B0A", ts_=2.6, rough=0.2, coat=1.0),
                            "paint2": dict(c="#14110E", met=0.4, rough=0.3, coat=1.0), "neon": dict(c="#FFB23A", emit=3.0),
                            "anod": dict(c="#F1E8D2", met=0.3, rough=0.3), "anod2": dict(c="#F1E8D2", met=0.3, rough=0.3), "stanch": dict(c="#E8B04A", met=1.0, rough=0.15),
                            "rim": dict(c="#14110E", met=0.5, rough=0.3), "ring": dict(c="#E8B04A", met=1.0, rough=0.2), "crank": dict(c="#14110E", met=0.5, rough=0.3),
                            "tire": dict(c="#18140F", rough=0.85, noise=180), "carbon": dict(c="#14110E", rough=0.2, coat=1.0),
                            "badge": dict(c="#FFB23A", emit=4.0), "decal": dict(c="#F6F1E4", rough=0.3), "decal2": dict(c="#FFB23A", emit=2.0)}),
    "CrewRider": dict(kind="BMX", style="A", rarity="Rare", name="Crew Rider", brand=("VELTRA", "CREW"), extra="crew", S=dict(two_tone=True),
                      mats={"paint": dict(c="#14203A", rough=0.2, coat=1.0), "paint2": dict(c="#F4F6F8", rough=0.25, coat=1.0),
                            "anod": dict(c="#2EC4FF", met=0.7, rough=0.28), "anod2": dict(c="#2EC4FF", met=0.7, rough=0.28), "peg": dict(c="#2EC4FF", met=0.7, rough=0.28),
                            "rim": dict(c="#14203A", met=0.5, rough=0.3), "ring": dict(c="#2EC4FF", met=0.7, rough=0.28), "grip": dict(c="#2EC4FF", rough=0.75, noise=300),
                            "chain": dict(c="#9EA3AB", met=1.0, rough=0.3), "chain2": dict(c="#4A4E57", met=1.0, rough=0.35),
                            "skin": dict(c="#2A2A2E", rough=0.8), "saddle2": dict(c="#2EC4FF", rough=0.5),
                            "decal": dict(c="#F4F6F8", rough=0.3), "decal2": dict(c="#14203A", rough=0.3)}),
    "GoldenWeek": dict(kind="BMX", style="C", rarity="Legendary", name="Golden Week", brand=("NOVAFORGE", "GOLDEN WEEK"), extra="golden", S=dict(rim_neon=False, rim_line=True),
                       mats={"paint": dict(c=["#B8862A", "#E8C25A", "#FFE9A8"], axis="Y", diag=True, met=1.0, rough=0.1, coat=1.0),
                             "paint2": dict(c="#C8962E", met=1.0, rough=0.14, coat=1.0), "neon": dict(c="#FFF2C0", emit=3.0),
                             "anod": dict(c="#FFF6E2", met=0.3, rough=0.2, coat=1.0), "anod2": dict(c="#FFF6E2", met=0.3, rough=0.2, coat=1.0),
                             "peg": dict(c="#E8C25A", met=1.0, rough=0.12), "ring": dict(c="#E8C25A", met=1.0, rough=0.12), "rim": dict(c="#E8C25A", met=1.0, rough=0.12),
                             "tire": dict(c="#F2F0EA", rough=0.75, noise=180), "skin": dict(c="#F2F0EA", rough=0.75), "saddle": dict(c="#FFF6E2", rough=0.5, noise=250),
                             "saddle2": dict(c="#E8C25A", met=1.0, rough=0.15), "grip": dict(c="#FFF6E2", rough=0.7),
                             "badge": dict(c="#FFF2C0", emit=4.0), "decal": dict(c="#FFF6E2", rough=0.3), "decal2": dict(c="#FFF2C0", emit=2.0)}),
}
B_EMIT.update({"MechaCore": 2.4, "VikingLongride": 2.5, "BoneRider": 2.4, "StormBringer": 2.4, "PrismSeraph": 2.2, "TigerClaw": 2.2, "GoldenWeek": 2.0})
WIDE = {"PrismSeraph"}
