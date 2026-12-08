# Bike catalog batch 1 (10 bikes) -> assets/models/bikes/<Id>/<Id>.fbx + .blend + baked PBR maps; meta -> bikes_meta.json.
# Geometry/materials = bike_variants.py (styles A/B/C); metrics (axles, BB, steer axis, seat, bars, pedals) are NOT changed:
# rs/bws forced to 1.0, points are copied from the kit entries MTB/BMX in bikes_meta.json and checked against the geometry.
# Usage (MCP):  G = {"ROOT": r"C:\Projects\Roblox\Bike"}; exec(open(G["ROOT"] + r"\tools\blender\bike_batch1.py").read(), G)
#               G["make"]("Rookie")      # build + bake + save + export + render one bike
import bpy, bmesh, math, os, json
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
exec(open(os.path.join(ROOT, "tools", "blender", "bike_variants.py"), encoding="utf-8").read(), globals())
OUTB = os.path.join(ROOT, "assets", "models", "bikes")
SHOTS_B = os.path.join(ROOT, "docs", "reports", "3d_bikes_batch1")
META = os.path.join(OUTB, "bikes_meta.json")
TEX = 1024
BUDGET = 12000

# ---------------------------------------------------------------- overrides (hover wheels, no chain/caliper)
_wheel0, _chain0, _caliper0 = wheel, chain, caliper


def wheel(o, c, kind, S, front):
    if not S.get("hover"): return _wheel0(o, c, kind, S, front)
    R = BIKE[kind]["R"]; c = V(c)
    torus(o, "rim", c, X, R - 0.12, 0.1, nu=36, nv=6, sx=1.5)           # outer shroud ring
    torus(o, "neon", c, X, R - 0.12, 0.045, nu=36, nv=6, sx=3.6)        # glow band (sticks out both sides)
    torus(o, "anod", c, X, R * 0.45, 0.05, nu=24, nv=5, sx=1.4)
    gear(o, "glow", c, X, R - 0.24, R * 0.5, 0.02, n=36)                 # energy field between rings
    cyl(o, "hub", c, X, 0.17, 0.46, 14); cyl(o, "anod", c, X, 0.08, 0.66, 10)
    for i in range(3):
        U = 2 * math.pi * i / 3 + (0.5 if front else 0.0); rad = V((0, math.cos(U), math.sin(U)))
        sweep(o, "paint2", [c + rad * 0.14, c + rad * (R - 0.16)], [0.07, 0.045], 6, ell=0.5, hint=X)
    return R, 0.3


def chain(*a, **k):
    S = a[8] if len(a) > 8 else k.get("S", {})
    if S.get("nochain"): return
    return _chain0(*a, **k)


def caliper(o, pos, back_dir, S):
    if S.get("hover"): return
    return _caliper0(o, pos, back_dir, S)


def geo(kind):
    p = BIKE[kind]; R = p["R"]; aF, aB, BB = V((0, p["yF"], R)), V((0, p["yB"], R)), V(p["BB"])
    hd = math.radians(p["head"]); d = V((0, math.cos(hd), -math.sin(hd))); n = V((0, math.sin(hd), math.cos(hd)))
    A = aF - n * p["off"]; on = lambda z: A + d * ((z - A.z) / d.z)
    return dict(p=p, R=R, aF=aF, aB=aB, BB=BB, d=d, n=n, on=on, HB=on(p["hb"]), HT=on(p["ht"]), ST=on(p["ht"] + 0.12), seat=V(p["seat"]))


def shell(o, mat, tri_list, th=0.014):
    """thin two-sided membrane from triangles"""
    for a, b, c in tri_list:
        a, b, c = V(a), V(b), V(c); nn = (b - a).cross(c - a).normalized()
        o.add([a + nn * th, b + nn * th, c + nn * th], [[0, 1, 2]], mat)
        o.add([a - nn * th, b - nn * th, c - nn * th], [[0, 2, 1]], mat)


def spike(o, mat, base, direction, L, r, n=6):
    base = V(base); dd = V(direction).normalized()
    sweep(o, mat, [base, base + dd * L * 0.62, base + dd * L], [r, r * 0.92, 0.004], n, smooth=False)


# ---------------------------------------------------------------- extras (shape add-ons, metrics untouched)
def ex_hover(P, g, S, kind):
    F = P["Frame"]; BB, aB, HB = g["BB"], g["aB"], g["HB"]
    sweep(F, "neon", [BB + V((0, 0.25, -0.2)), BB.lerp(HB, 0.5) + V((0, 0.1, -0.22)), HB + V((0, -0.05, -0.25))], 0.035, 6, k=3)
    for s in (-1, 1):
        t0 = aB + V((s * 0.62, -0.25, 0.55)); t1 = t0 + V((0, -0.85, -0.05))
        sweep(F, "paint2", [t0 + V((0, 0.35, 0)), t0, t1], [0.08, 0.17, 0.2], 12, k=2)
        torus(F, "anod", t1, Y, 0.2, 0.035, nu=16, nv=4)
        gear(F, "neon", t1 - Y * 0.02, Y, 0.16, 0.0, 0.03, n=16)
        sweep(F, "paint", [BB + V((s * 0.2, -0.05, 0.05)), aB.lerp(BB, 0.45) + V((s * 0.5, 0, 0.35)), t0 + V((0, 0.3, 0))], [0.05, 0.06, 0.07], 8, k=3)
        prism(F, "paint2", [(0.0, 0.0), (0.55, -0.05), (0.1, -0.45)], BB.lerp(HB, 0.35) + V((s * 0.13, 0, -0.18)), Y, -Z, 0.04)


def ex_dragon(P, g, S, kind):
    F, K = P["Frame"], P["Fork"]; on = g["on"]
    # head on the fork (turns with steering), in front of the head tube, above the front tyre
    P0 = on(2.7) + g["n"] * 0.17; fwd = V((0, 1, -0.1)).normalized(); up = X.cross(fwd).normalized()
    prof = [(0.0, 0.24, 0.28), (0.22, 0.29, 0.33), (0.45, 0.25, 0.26), (0.7, 0.19, 0.17), (0.9, 0.15, 0.12), (1.02, 0.08, 0.07)]
    rings = []
    for t, w, h in prof:
        c = P0 + fwd * t - up * (0.04 * t)
        rings.append([c + X * (w * math.cos(2 * math.pi * j / 12)) + up * (h * math.sin(2 * math.pi * j / 12)) for j in range(12)])
    loft(K, "paint", rings)
    for s in (-1, 1):
        e = P0 + fwd * 0.42 + up * 0.13 + X * s * 0.2
        box(K, "neon", e, (0.06, 0.16, 0.07), rot_from(X, up), bev=0.02)
        h0 = P0 + fwd * 0.2 + up * 0.25 + X * s * 0.14
        sweep(K, "horn", [h0, h0 + V((s * 0.1, -0.25, 0.22)), h0 + V((s * 0.16, -0.55, 0.3))], [0.075, 0.045, 0.006], 7, k=3, smooth=True)
        for i in range(5):  # teeth
            tp = P0 + fwd * (0.55 + i * 0.09) - up * 0.11 + X * s * 0.13 * (1 - i * 0.12)
            spike(K, "horn", tp, -up + fwd * 0.2, 0.09, 0.022, 4)
        spike(K, "horn", P0 + fwd * 0.05 + X * s * 0.24, V((s * 1.0, -0.6, 0.1)), 0.32, 0.05, 5)  # cheek frill
    for i in range(4): spike(K, "anod", P0 + fwd * (0.1 + i * 0.15) + up * 0.3, up - fwd * 0.6, 0.18 - i * 0.02, 0.04, 4)
    # crest spikes along the spine (front half only - rider straddles the rear)
    for i, (y, z) in enumerate(((1.0, 3.0), (0.72, 2.92), (0.44, 2.84), (0.16, 2.76))):
        spike(F, "anod", V((0, y, z)), V((0, -0.55, 1)), 0.32 - i * 0.04, 0.06, 4)
    # wings behind the saddle
    for s in (-1, 1):
        R0 = V((s * 0.22, -1.45, 2.2)); E = V((s * 1.05, -1.75, 3.25)); T = V((s * 2.4, -2.2, 3.95))
        f1 = V((s * 2.3, -2.75, 2.95)); f2 = V((s * 1.7, -3.0, 2.45)); f3 = V((s * 0.75, -2.55, 2.1))
        shell(F, "membrane", [(E, T, f1), (E, f1, f2), (E, f2, f3), (E, f3, R0)])
        sweep(F, "paint2", [R0, E, T], [0.07, 0.055, 0.015], 7, k=2)
        for f in (f1, f2, f3): sweep(F, "paint2", [E, f], [0.04, 0.01], 5)
        spike(F, "horn", E, V((s * 0.4, 0.3, 1)), 0.22, 0.04, 5)
    # tail over the rear wheel
    tail = [V((0, -1.6, 2.22)), V((0, -2.2, 2.78)), V((0, -3.1, 2.88)), V((0, -3.85, 2.55))]
    sweep(F, "paint", tail, [0.12, 0.11, 0.07, 0.03], 8, k=4)
    prism(F, "anod", [(0.0, 0.0), (-0.4, 0.22), (-0.55, -0.05), (-0.35, -0.3)], V((0, -3.8, 2.57)), Y, Z, 0.05)
    for i, y in enumerate((-2.4, -2.8, -3.2)):
        spike(F, "anod", V((0, y, 2.86 - i * 0.02 + 0.06)), V((0, -0.4, 1)), 0.2 - i * 0.04, 0.045, 4)


def ex_crystal(P, g, S, kind):
    F, K = P["Frame"], P["Fork"]; aB = g["aB"]
    cl = [((0, 0.75, 3.02), [((0, 0.3, 1), 0.55, 0.09), ((0.5, 0.0, 1), 0.38, 0.065), ((-0.5, 0.0, 1), 0.34, 0.06), ((0, -0.4, 1), 0.28, 0.05)]),
          ((0, 0.05, 2.72), [((0.3, -0.1, 1), 0.3, 0.055), ((-0.35, 0.1, 1), 0.24, 0.05)]),
          ((0, 0.65, 1.55), [((0, 0.5, -1), 0.42, 0.075), ((0.6, 0.2, -1), 0.3, 0.055), ((-0.6, 0.3, -1), 0.28, 0.05)])]
    for base, arr in cl:
        for dd, L, r in arr: spike(F, "crystal", V(base), V(dd), L * 1.6, r * 1.35)
    for s in (-1, 1):
        b = aB + V((s * 0.36, 0.55, 0.45))
        for dd, L, r in (((s, -0.6, 0.6), 0.42, 0.07), ((s, 0.0, 1), 0.3, 0.05), ((s, -0.8, -0.1), 0.26, 0.045)): spike(F, "crystal", b, V(dd), L, r)
        zc = g["p"]["hb"] - 0.1; leg = lambda z: g["aF"] + g["d"] * ((z - g["aF"].z) / g["d"].z)
        b2 = leg(zc) + X * s * 0.55
        for dd, L, r in (((s, 0.3, 0.7), 0.36, 0.06), ((s, 0.6, 0.1), 0.24, 0.045)): spike(K, "crystal", b2, V(dd), L, r)


def ex_shark(P, g, S, kind):
    F = P["Frame"]; on = g["on"]; BB = g["BB"]; ts = S["ts"]
    # dorsal fin on the front of the top tube
    prism(F, "paint", [(1.05, 2.78), (0.62, 3.0), (0.18, 3.18), (0.3, 2.98), (0.32, 2.62), (1.0, 2.62)], V((0, 0, 0)), Y, Z, 0.07, smooth=False)
    # mouth + teeth + eye + gills on the down tube sides
    DT0 = on(g["p"]["hb"] + 0.12); DT1 = BB + V((0, 0.14, 0.1)); t = (DT1 - DT0).normalized(); nU = V((0, -t.z, t.y))
    if nU.z < 0: nU = -nU
    rl = 0.2 * ts * 1.15 + 0.012
    for s in (-1, 1):
        c = DT0.lerp(DT1, 0.3) + X * s * rl
        prism(F, "mouth", [(-0.42, 0.0), (-0.2, 0.12), (0.2, 0.13), (0.42, 0.02), (0.2, -0.1), (-0.2, -0.1)], c, t, nU, 0.03)
        for i in range(7):
            a = -0.33 + i * 0.11
            for row, sg in ((0.115, -1), (-0.085, 1)):
                prism(F, "teeth", [(a - 0.045, row), (a + 0.045, row), (a, row + sg * 0.09)], c + X * s * 0.012, t, nU, 0.025)
        e = DT0.lerp(DT1, 0.07) + nU * 0.1 + X * s * (rl - 0.02)
        cyl(F, "eye", e, X, 0.075, 0.04, 12); cyl(F, "teeth", e + nU * 0.025 + t * -0.02 + X * s * 0.02, X, 0.022, 0.02, 6)
        for k in range(3):
            q = DT0.lerp(DT1, 0.58 + k * 0.06) + X * s * (rl - 0.005)
            box(F, "eye", q, (0.03, 0.035, 0.2), rot_from(X, nU), bev=0.01)
    # pectoral fins under the down tube
        prism(F, "paint2", [(0.0, 0.0), (0.42, -0.08), (0.12, -0.36)], DT0.lerp(DT1, 0.55) + X * s * 0.15 - nU * 0.18, t, V((s, 0, -0.8)).normalized(), 0.04)


# ---------------------------------------------------------------- catalog batch 1
EXTRA_MATS = {
    "glow": dict(c="#2EF9FF", emit=1.5, rough=0.3), "eye": dict(c="#0C0D10", rough=0.2), "teeth": dict(c="#F4F2EC", rough=0.35),
    "mouth": dict(c="#B3212E", rough=0.45), "membrane": dict(c="#5A0C0C", rough=0.6), "horn": dict(c="#E8DCC0", rough=0.45),
    "crystal": dict(c=["#1E8FE8", "#9AF0FF"], axis="Z", rough=0.06, coat=1.0, emit=1.2, ec="#5FDCFF"),
}
BIKES = {
    "Rookie": dict(kind="BMX", style="A", rarity="Common", name="Rookie", brand=("VELTRA", "ROOKIE 20"),
                   mats={"paint": dict(c="#30353D", met=0.35, rough=0.48, coat=0.2), "paint2": dict(c="#30353D", met=0.35, rough=0.48),
                         "anod": dict(c="#FF7A1A", met=0.8, rough=0.3), "anod2": dict(c="#FF7A1A", met=0.8, rough=0.3), "peg": dict(c="#FF7A1A", met=0.8, rough=0.3),
                         "grip": dict(c="#FF7A1A", rough=0.75, noise=300), "chain": dict(c="#9EA3AB", met=1.0, rough=0.3), "chain2": dict(c="#4A4E57", met=1.0, rough=0.35),
                         "skin": dict(c="#3A3B40", rough=0.8), "decal": dict(c="#F4F4F6", rough=0.35), "decal2": dict(c="#FF7A1A", rough=0.35)}),
    "Sandstorm": dict(kind="MTB", style="A", rarity="Uncommon", name="Sandstorm", brand=("VELTRA", "SANDSTORM FAT"), S=dict(trs=1.7, knob=1.25),
                      mats={"paint": dict(c=["#7A3A1C", "#C4682F", "#E6B57A", "#F5E6C8"], axis="Z", met=0.3, rough=0.3, coat=0.8),
                            "paint2": dict(c="#5A2C16", met=0.3, rough=0.3, coat=0.8), "anod": dict(c="#1E8A8A", met=1.0, rough=0.3), "anod2": dict(c="#1E8A8A", met=1.0, rough=0.3),
                            "skin": dict(c="#B88A55", rough=0.8, noise=180), "decal": dict(c="#FFF6E6", rough=0.3), "decal2": dict(c="#1E8A8A", rough=0.3)}),
    "Gravity": dict(kind="MTB", style="A", rarity="Rare", name="Gravity", brand=("VELTRA", "GRAVITY DH"), S=dict(ts=1.08, rotS=1.12, knob=1.1),
                    mats={"paint": dict(c=["#12070A", "#5A0E12", "#C21F1F", "#FF5A3A"], axis="Y", diag=True, met=0.5, rough=0.2, coat=1.0),
                          "paint2": dict(c="#16171B", met=0.4, rough=0.25, coat=1.0), "anod": dict(c="#D9A43A", met=1.0, rough=0.22), "anod2": dict(c="#D9A43A", met=1.0, rough=0.22),
                          "stanch": dict(c="#D9A43A", met=1.0, rough=0.18), "spring": dict(c="#F2F2F2", rough=0.3, coat=0.8),
                          "decal": dict(c="#FFFFFF", rough=0.3), "decal2": dict(c="#D9A43A", met=0.8, rough=0.3)}),
    "ChromeClassic": dict(kind="BMX", style="A", rarity="Rare", name="Chrome Classic", brand=("VELTRA", "CLASSIC 82"),
                          mats={"paint": dict(c="#E6EAF0", met=1.0, rough=0.07), "paint2": dict(c="#E6EAF0", met=1.0, rough=0.07),
                                "anod": dict(c="#D62828", met=0.9, rough=0.25), "anod2": dict(c="#D62828", met=0.9, rough=0.25), "peg": dict(c="#E6EAF0", met=1.0, rough=0.08),
                                "tire": dict(c="#B01E1E", rough=0.8, noise=180), "skin": dict(c="#F2F0EA", rough=0.75), "rim": dict(c="#E6EAF0", met=1.0, rough=0.08),
                                "saddle": dict(c="#F2EFE8", rough=0.55, noise=250), "saddle2": dict(c="#D62828", rough=0.5), "grip": dict(c="#F2EFE8", rough=0.7),
                                "bar": dict(c="#E6EAF0", met=1.0, rough=0.08), "crank": dict(c="#E6EAF0", met=1.0, rough=0.1),
                                "decal": dict(c="#D62828", rough=0.3), "decal2": dict(c="#1E2026", rough=0.3)}),
    "NeonRush": dict(kind="BMX", style="B", rarity="Epic", name="Neon Rush", brand=("RIDGEPOP", "NEON RUSH"), S=dict(tire_neon=True, rim_neon=True, rim_stripe=False),
                     mats={"paint": dict(c="#62F01E", rough=0.3, coat=0.5), "paint2": dict(c="#7B2FF7", rough=0.3, coat=0.5), "neon": dict(c="#B6FF3A", emit=4.0),
                           "anod": dict(c="#7B2FF7", met=0.4, rough=0.3), "anod2": dict(c="#7B2FF7", met=0.4, rough=0.3), "peg": dict(c="#7B2FF7", met=0.4, rough=0.3),
                           "rim": dict(c="#1B1530", rough=0.35), "spoke": dict(c="#B6FF3A", rough=0.35), "ring": dict(c="#7B2FF7", met=0.3, rough=0.3),
                           "grip": dict(c="#7B2FF7", rough=0.7), "saddle2": dict(c="#62F01E", rough=0.5), "decal": dict(c="#1B1530", rough=0.4), "decal2": dict(c="#FFFFFF", rough=0.4)}),
    "Mudzilla": dict(kind="MTB", style="B", rarity="Epic", name="Mudzilla", brand=("RIDGEPOP", "MUDZILLA"), S=dict(trs=1.55, knob=1.9),
                     mats={"paint": dict(c=["#2E1C10", "#5A3A1E", "#C8642C", "#FFA53C"], axis="Z", rough=0.4, coat=0.4), "paint2": dict(c="#2A1A10", rough=0.45),
                           "anod": dict(c="#FFC21A", met=0.4, rough=0.3), "anod2": dict(c="#FFC21A", met=0.4, rough=0.3), "stanch": dict(c="#FFC21A", met=0.5, rough=0.25),
                           "spring": dict(c="#FFC21A", rough=0.35), "rim": dict(c="#2A1A10", rough=0.4), "rim2": dict(c="#FFC21A", rough=0.35), "spoke": dict(c="#FFC21A", rough=0.35),
                           "tire": dict(c="#211A15", rough=0.9, noise=120), "grip": dict(c="#FFC21A", rough=0.7), "saddle2": dict(c="#C8642C", rough=0.5),
                           "decal": dict(c="#FFF2D6", rough=0.4), "decal2": dict(c="#2A1A10", rough=0.4)}),
    "SharkBite": dict(kind="MTB", style="B", rarity="Epic", name="Shark Bite", brand=("RIDGEPOP", "SHARK BITE"), extra="shark", S=dict(two_tone=False),
                      mats={"paint": dict(c=["#F2F5F7", "#F2F5F7", "#7F95AA", "#3C5268"], axis="Z", rough=0.3, coat=0.6), "paint2": dict(c="#3C5268", rough=0.3, coat=0.6),
                            "anod": dict(c="#FF5A36", met=0.3, rough=0.35), "anod2": dict(c="#FF5A36", met=0.3, rough=0.35), "stanch": dict(c="#E9EEF2", met=0.6, rough=0.2),
                            "spring": dict(c="#FF5A36", rough=0.35), "rim": dict(c="#3C5268", rough=0.35), "rim2": dict(c="#F2F5F7", rough=0.35), "spoke": dict(c="#F2F5F7", rough=0.35),
                            "grip": dict(c="#3C5268", rough=0.7), "saddle2": dict(c="#FF5A36", rough=0.5), "decal": dict(c="#FFFFFF", rough=0.4), "decal2": dict(c="#1B2430", rough=0.4)}),
    "Hoverbike": dict(kind="BMX", style="C", rarity="Legendary", name="Hoverbike", brand=("NOVAFORGE", "HOVER X"), extra="hover", S=dict(hover=True, nochain=True),
                      mats={"paint": dict(c=["#07040F", "#1B2C6B", "#2E7FD1", "#9CF4FF"], axis="Y", diag=True, met=0.7, rough=0.16, coat=1.0),
                            "paint2": dict(c="#0B0F1E", met=0.6, rough=0.2, coat=1.0), "neon": dict(c="#2EF9FF", emit=5.0), "glow": dict(c="#6FD8FF", emit=1.2, rough=0.3),
                            "anod": dict(c="#F72585", met=0.8, rough=0.25), "anod2": dict(c="#F72585", met=0.8, rough=0.25), "rim": dict(c="#0B0F1E", met=0.7, rough=0.2),
                            "hub": dict(c="#C9D3E6", met=1.0, rough=0.2), "peg": dict(c="#F72585", met=0.8, rough=0.25), "ring": dict(c="#F72585", met=0.8, rough=0.25),
                            "badge": dict(c="#2EF9FF", emit=6.0), "decal": dict(c="#2EF9FF", emit=4.0), "decal2": dict(c="#F72585", emit=3.0)}),
    "FrostCrystal": dict(kind="MTB", style="C", rarity="Mythic", name="Frost Crystal", brand=("NOVAFORGE", "FROST"), extra="crystal", S=dict(knob=1.5),
                         mats={"paint": dict(c=["#0A1E3A", "#1F5FA8", "#7CCBFF", "#EAFBFF"], axis="Y", diag=True, met=0.4, rough=0.1, coat=1.0),
                               "paint2": dict(c="#0E2A4E", met=0.5, rough=0.15, coat=1.0), "neon": dict(c="#9CF4FF", emit=4.0),
                               "anod": dict(c="#DDEBFF", met=1.0, rough=0.15), "anod2": dict(c="#DDEBFF", met=1.0, rough=0.15), "stanch": dict(c="#DDEBFF", met=1.0, rough=0.12),
                               "rim": dict(c="#0E2A4E", met=0.6, rough=0.2), "ring": dict(c="#DDEBFF", met=1.0, rough=0.15), "crank": dict(c="#0E2A4E", met=0.6, rough=0.2),
                               "tire": dict(c="#8FA9C2", rough=0.55, noise=180), "carbon": dict(c="#BFE9FF", rough=0.1, coat=1.0),
                               "badge": dict(c="#9CF4FF", emit=6.0), "decal": dict(c="#EAFBFF", emit=3.0), "decal2": dict(c="#DDEBFF", met=1.0, rough=0.15)}),
    "Dragon": dict(kind="MTB", style="C", rarity="Mythic", name="Dragon", brand=("NOVAFORGE", "DRAGON"), extra="dragon", S=dict(knob=1.5),
                   mats={"paint": dict(c=["#1A0505", "#5A0A0A", "#B3161B", "#E8471E"], axis="Y", diag=True, met=0.6, rough=0.2, coat=1.0),
                         "paint2": dict(c="#2A0808", met=0.5, rough=0.25, coat=1.0), "neon": dict(c="#FF8A1A", emit=4.5),
                         "anod": dict(c="#E8B04A", met=1.0, rough=0.2), "anod2": dict(c="#E8B04A", met=1.0, rough=0.2), "stanch": dict(c="#E8B04A", met=1.0, rough=0.15),
                         "rim": dict(c="#1A0505", met=0.6, rough=0.2), "ring": dict(c="#E8B04A", met=1.0, rough=0.2), "crank": dict(c="#1A0505", met=0.6, rough=0.2),
                         "membrane": dict(c=["#7A1410", "#E04A1A"], axis="Z", rough=0.5), "horn": dict(c="#EADCB8", rough=0.4),
                         "badge": dict(c="#FF8A1A", emit=6.0), "decal": dict(c="#FFB23A", emit=3.5), "decal2": dict(c="#E8B04A", met=1.0, rough=0.2)}),
}
EXTRAS = {"hover": ex_hover, "dragon": ex_dragon, "crystal": ex_crystal, "shark": ex_shark}
RARITY = {"Common": ("#15181D", "#5A6270", "#B9C2CF"), "Uncommon": ("#0D1912", "#2E6B3E", "#5BE37A"), "Rare": ("#0A1324", "#2A5C9E", "#4FA6FF"),
          "Epic": ("#130A24", "#5B2FA0", "#B26BFF"), "Legendary": ("#1C1307", "#9A6510", "#FFC233"), "Mythic": ("#1E0911", "#9E2449", "#FF4F7E"),
          "Secret": ("#08080A", "#3A3A44", "#FFFFFF")}


def kit_meta():
    with open(META, encoding="utf-8") as f: return json.load(f)


def rb2bl(v): return V((v[0], -v[2], v[1]))


def ctx_view3d():
    w = bpy.context.window_manager.windows[0]
    for a in w.screen.areas:
        if a.type == "VIEW_3D":
            return dict(window=w, screen=w.screen, area=a, region=[r for r in a.regions if r.type == "WINDOW"][0])
    a = w.screen.areas[0]; a.type = "VIEW_3D"
    return dict(window=w, screen=w.screen, area=a, region=[r for r in a.regions if r.type == "WINDOW"][0])


# ---------------------------------------------------------------- build
def build(bid):
    B = BIKES[bid]; kind, style = B["kind"], B["style"]
    base = VARIANTS[style][kind]; S = {k: v for k, v in base.items() if k not in ("mats", "brand", "font")}
    S.update(B.get("S", {})); S.setdefault("ts", 1.0); S["rs"] = 1.0; S["bws"] = 1.0        # metrics lock
    spec = dict(BASE); spec.update(EXTRA_MATS); spec.update(base["mats"]); spec.update(B["mats"])
    mats = {k: mk_mat(f"{bid}_{k}", v) for k, v in spec.items()}
    col = bpy.context.scene.collection
    P, origins, info = build_bike(kind, S)
    g = geo(kind)
    if B.get("extra"): EXTRAS[B["extra"]](P, g, S, kind)
    root = bpy.data.objects.new(bid, None); root.empty_display_type = "PLAIN_AXES"; col.objects.link(root)
    obs = {}
    for k in PARTS:
        ob = finish(P[k], k, col, mats, origins[k]); ob.parent = root; obs[k] = ob
    dec = []
    font = base["font"]
    for side in (1, -1):
        a_, b_, rl, rn = info["dec_dt"]
        dec.append(tube_decal(B["brand"][0], font, rn * 1.3, a_, b_, rl, rn, side, col, f"Dec{side}", mats["decal"], 0.0))
        a_, b_, rl, rn = info["dec_tt"]
        dec.append(tube_decal(B["brand"][1], font, rn * 0.95, a_, b_, rl, rn, side, col, f"Mod{side}", mats["decal2"], 0.0))
    obs["_dec"] = dec  # joined into Frame after fit_budget (decals are never decimated)
    # metrics check vs kit
    km = kit_meta()[kind]; pts = km["points_roblox"]; dmax = 0.0
    calc = {"HandL": info["hands"]["HandL"], "HandR": info["hands"]["HandR"], "FootL": info["feet"]["FootL"], "FootR": info["feet"]["FootR"]}
    for nm, v in calc.items(): dmax = max(dmax, (V(v) - rb2bl(pts[nm]["pos"])).length)
    piv = max((obs[k].location - rb2bl(km["pivots_roblox"][k])).length for k in PARTS)
    return root, obs, dict(points_delta=round(dmax, 3), pivots_delta=round(piv, 4))


def tri_count(obs): return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs.values())


def join_decals(obs):
    dec = obs.pop("_dec"); fr = obs["Frame"]
    with bpy.context.temp_override(active_object=fr, selected_editable_objects=[fr] + dec, selected_objects=[fr] + dec):
        bpy.ops.object.join()


def fit_budget(obs):
    dec = obs.pop("_dec"); dt = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in dec)
    try: t0, t1 = _fit(obs, BUDGET - dt)
    finally: obs["_dec"] = dec
    return t0 + dt, t1 + dt


def _fit(obs, BUDGET):
    t0 = tri_count(obs)
    if t0 <= BUDGET: return t0, t0
    r = (BUDGET - 150) / t0
    dg = bpy.context.evaluated_depsgraph_get()
    for k in ("WheelFront", "WheelBack", "Frame", "Fork", "Handlebar"):
        ob = obs[k]; m = ob.modifiers.new("dec", "DECIMATE"); m.decimate_type = "COLLAPSE"; m.ratio = r; m.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    for k in ("WheelFront", "WheelBack", "Frame", "Fork", "Handlebar"):
        ob = obs[k]; me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); old = ob.data
        ob.modifiers.clear(); ob.data = me; bpy.data.meshes.remove(old)
    t1 = tri_count(obs)
    if t1 > BUDGET:  # second pass on wheels only
        r2 = max(0.5, 1 - (t1 - BUDGET + 100) / (tri_count({k: obs[k] for k in ("WheelFront", "WheelBack")})))
        for k in ("WheelFront", "WheelBack"):
            ob = obs[k]; m = ob.modifiers.new("dec", "DECIMATE"); m.ratio = r2
        dg = bpy.context.evaluated_depsgraph_get(); dg.update()
        for k in ("WheelFront", "WheelBack"):
            ob = obs[k]; me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); old = ob.data
            ob.modifiers.clear(); ob.data = me; bpy.data.meshes.remove(old)
        t1 = tri_count(obs)
    return t0, t1


def unwrap(obs):
    c = ctx_view3d(); L = list(obs.values())
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active = L[0]
    with bpy.context.temp_override(**c, active_object=L[0], selected_objects=L, selected_editable_objects=L):
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.003, area_weight=0.0, scale_to_bounds=False)
        try: bpy.ops.uv.pack_islands(margin=0.003, rotate=True)
        except Exception as e: print("pack", e)
        bpy.ops.object.mode_set(mode="OBJECT")


def bake(bid, obs, folder):
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 4; sc.cycles.use_denoising = False
    try: sc.cycles.device = "GPU"
    except Exception: pass
    sc.render.bake.margin = 4
    L = list(obs.values()); mats = []
    for o in L:
        for m in o.data.materials:
            if m and m not in mats: mats.append(m)
    imgs = {}
    for key, cs in (("Color", "sRGB"), ("Roughness", "Non-Color"), ("Metalness", "Non-Color"), ("Emissive", "sRGB")):
        im = bpy.data.images.get(f"{bid}_{key}")
        if im: bpy.data.images.remove(im)
        im = bpy.data.images.new(f"{bid}_{key}", TEX, TEX, alpha=False); im.colorspace_settings.name = cs; imgs[key] = im
    def set_target(im):
        for m in mats:
            N = m.node_tree.nodes; t = N.get("BAKE") or N.new("ShaderNodeTexImage"); t.name = "BAKE"; t.image = im
            N.active = t; t.select = True
    c = ctx_view3d()
    def run(tp, **kw):
        with bpy.context.temp_override(**c, active_object=L[0], selected_objects=L, selected_editable_objects=L):
            bpy.ops.object.bake(type=tp, use_clear=True, margin=4, **kw)
    met = {m.name: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value for m in mats}
    for m in mats: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.0   # fix: albedo of metal parts (was baked ~black)
    set_target(imgs["Color"]); run("DIFFUSE", pass_filter={"COLOR"})
    for m in mats: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = met[m.name]
    set_target(imgs["Roughness"]); run("ROUGHNESS")
    # metalness + emissive via emission swap
    saved = {}
    for m in mats:
        N, Lk = m.node_tree.nodes, m.node_tree.links; bs = N["Principled BSDF"]; out = N["Material Output"]
        e = N.new("ShaderNodeEmission"); e.name = "TMP_E"; v = bs.inputs["Metallic"].default_value; e.inputs[0].default_value = (v, v, v, 1); e.inputs[1].default_value = 1.0
        Lk.new(e.outputs[0], out.inputs["Surface"]); saved[m.name] = bs
    set_target(imgs["Metalness"]); run("EMIT")
    for m in mats:
        N, Lk = m.node_tree.nodes, m.node_tree.links; bs = saved[m.name]
        Lk.new(bs.outputs[0], N["Material Output"].inputs["Surface"]); N.remove(N["TMP_E"])
        if bs.inputs["Emission Strength"].default_value > 0: bs.inputs["Emission Strength"].default_value = 1.0
    set_target(imgs["Emissive"]); run("EMIT")
    for key, im in imgs.items():
        im.filepath_raw = os.path.join(folder, f"{bid}_{key}.png"); im.file_format = "PNG"; im.save()
        im.filepath = im.filepath_raw
    # one baked material for every part
    M = bpy.data.materials.new(f"M_{bid}"); M.use_nodes = True; N = M.node_tree.nodes; Lk = M.node_tree.links; bs = N["Principled BSDF"]
    def tex(key, inp, ch=False):
        t = N.new("ShaderNodeTexImage"); t.image = imgs[key]; Lk.new(t.outputs["Color"], bs.inputs[inp]); return t
    tex("Color", "Base Color"); tex("Roughness", "Roughness"); tex("Metalness", "Metallic"); tex("Emissive", "Emission Color")
    bs.inputs["Emission Strength"].default_value = B_EMIT.get(bid, 3.0)
    for o in L:
        o.data.materials.clear(); o.data.materials.append(M)
    for m in mats: bpy.data.materials.remove(m)
    return M


B_EMIT = {"Hoverbike": 4.0, "FrostCrystal": 3.0, "Dragon": 3.5, "NeonRush": 2.0}


def add_points(bid, obs, kind):
    km = kit_meta()[kind]
    for nm, d in km["points_roblox"].items():
        par = obs[d["part"]]; e = bpy.data.objects.new(nm, None); e.empty_display_type = "SPHERE"; e.empty_display_size = 0.15
        bpy.context.scene.collection.objects.link(e); e.parent = par; e.location = rb2bl(d["pos"]) - par.location
    return km


def export(bid, root, folder):
    desc = [root] + list(root.children_recursive)
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in desc: o.select_set(True)
    bpy.context.view_layer.objects.active = root
    with bpy.context.temp_override(**ctx_view3d(), selected_objects=desc, active_object=root):
        bpy.ops.export_scene.fbx(filepath=os.path.join(folder, bid + ".fbx"), use_selection=True, object_types={"MESH", "EMPTY"},
                                 apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", mesh_smooth_type="FACE",
                                 path_mode="COPY", embed_textures=True, bake_space_transform=False, use_triangles=True)


def bbox_rb(obs):
    pts = [o.matrix_world @ v.co for o in obs.values() for v in o.data.vertices]
    mn = V((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))); mx = V((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return [round(mx.x - mn.x, 2), round(mx.z - mn.z, 2), round(mx.y - mn.y, 2)]


def write_meta(bid, obs, km, extra):
    B = BIKES[bid]; meta = kit_meta()
    meta[bid] = dict(group="bikes", base=B["kind"], style=B["style"], rarity=B["rarity"], name=B["name"],
                     tris={k: sum(len(p.vertices) - 2 for p in o.data.polygons) for k, o in obs.items()},
                     tris_total=tri_count(obs), size_studs_XYZ_roblox=bbox_rb(obs),
                     pivots_roblox=km["pivots_roblox"], points_roblox=km["points_roblox"], info=km["info"],
                     textures={k: f"{bid}/{bid}_{k}.png" for k in ("Color", "Metalness", "Roughness", "Emissive")},
                     emissive_strength=B_EMIT.get(bid, 3.0), check=extra)
    with open(META, "w", encoding="utf-8") as f: json.dump(meta, f, indent=1, ensure_ascii=False)


# ---------------------------------------------------------------- showcase render
def render_show(bid, root, kind):
    B = BIKES[bid]; lo, hi, rc = RARITY[B["rarity"]]
    sc = bpy.context.scene; sc["glare"] = 0.45
    world(lo, hi, 0.35, 0.6, "studio.exr"); render_setup("AgX - Medium High Contrast")
    cp = V((8.6, 6.2, 3.5)) if kind == "MTB" else V((7.4, 5.4, 3.2)); tg = V((0, 0.0 if bid != "Dragon" else -0.4, 1.75 if kind == "MTB" else 1.6))
    if bid == "Dragon": cp = V((9.6, 7.0, 4.2))
    cyclorama("Cyc", lo, hi, (tg - cp).normalized() * V((1, 1, 0)), rough=0.45)
    o = Obj(); cyl(o, "pd", V((0, 0, 0.15)), Z, 3.3, 0.3, 64); torus(o, "pr", V((0, 0, 0.3)), Z, 3.3, 0.035, nu=64, nv=4)
    finish(o, "Podium", coll("Rig"), {"pd": mk_mat("pd", dict(c="#1B1E24", met=0.4, rough=0.35)), "pr": mk_mat("pr", dict(c=rc, emit=4.0))})
    root.location = (0, 0, 0.3)
    warm = (1.0, 0.92, 0.82); rcl = [x for x in lin(rc)[:3]]
    light("Key", "AREA", 900, (6, -3, 7.3), (0, 0, 1.6), warm, 5)
    light("Fill", "AREA", 260, (2, 8, 3.3), (0, 0, 1.6), (0.8, 0.88, 1.0), 6)
    light("Rim", "AREA", 900, (-6, -2, 4.3), (0, 0, 1.8), tuple(0.5 + 0.5 * c for c in rcl), 4)
    light("Top", "AREA", 300, (0, 0, 9.3), (0, 0, 0), (1, 1, 1), 8)
    cam(cp, tg, 40 if bid != "Dragon" else 38)
    os.makedirs(SHOTS_B, exist_ok=True); shot(os.path.join(SHOTS_B, f"{bid}.png"), 1400, 900)


def make(bid):
    reset(); bpy.context.scene.unit_settings.scale_length = 1.0
    folder = os.path.join(OUTB, bid); os.makedirs(folder, exist_ok=True)
    root, obs, chk = build(bid)
    t0, t1 = fit_budget(obs); chk.update(tris_raw=t0); join_decals(obs)
    unwrap(obs); bake(bid, obs, folder)
    km = add_points(bid, obs, BIKES[bid]["kind"])
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, bid + ".blend"))
    export(bid, root, folder)
    write_meta(bid, obs, km, chk)
    render_show(bid, root, BIKES[bid]["kind"])
    return dict(bid=bid, tris=t1, **chk)
