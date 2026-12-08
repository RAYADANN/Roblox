# Bike catalog batch 3 (10 bikes) -> assets/models/bikes/<Id>/ ; pipeline = bike_batch2.py (flat stand-off decals, glow only on inserts,
# Color bake with Metallic=0). Metrics (axles, BB, steer axis, seat, bars, pedals, points) are the kit's - unchanged.
# Mix: A Asphalt, Switchback, Oilslick, StealthCarbon, GateRush | B PolarLight, RetroWave | C RocketRider, Phantom, Celestial.
# Usage (MCP):  G = {"ROOT": r"C:\Projects\Roblox\Bike"}; exec(open(G["ROOT"] + r"\tools\blender\bike_batch3.py", encoding="utf-8").read(), G)
#               G["make"]("Asphalt")
import bpy, math, os
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
exec(open(os.path.join(ROOT, "tools", "blender", "bike_batch2.py"), encoding="utf-8").read(), globals())
SHOTS_B = os.path.join(ROOT, "docs", "reports", "3d_bikes_batch3")

# ---------------------------------------------------------------- procedural paint fx batch 3 (grid = synthwave neon grid, stars = star map + nebula)
_mk_b2 = mk_mat


def mk_mat(name, spec):
    fx = spec.get("fx")
    if fx not in ("grid", "stars"): return _mk_b2(name, spec)
    m = _mk_b2(name, {k: v for k, v in spec.items() if k != "fx"})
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
    if fx == "grid":
        lines = []
        for ax in ("Y", "Z"):
            wv = N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.bands_direction = ax; wv.inputs["Scale"].default_value = spec.get("gs", 2.2)
            wv.inputs["Distortion"].default_value = 0.0; L.new(obj, wv.inputs["Vector"]); lines.append(mrange(wv.outputs["Fac"], 0.9, 0.985))
        mx = N.new("ShaderNodeMath"); mx.operation = "MAXIMUM"; L.new(lines[0], mx.inputs[0]); L.new(lines[1], mx.inputs[1])
        sep = N.new("ShaderNodeSeparateXYZ"); L.new(N.new("ShaderNodeTexCoord").outputs["Generated"], sep.inputs[0])
        cr = N.new("ShaderNodeValToRGB"); L.new(sep.outputs["Z"], cr.inputs[0]); el = cr.color_ramp.elements
        el[0].position, el[0].color = 0.0, lin(spec["base"][0]); el[1].position, el[1].color = 1.0, lin(spec["base"][1])
        L.new(mix(mx.outputs[0], cr.outputs[0], spec["line"]), bs.inputs["Base Color"])
        L.new(mix(mx.outputs[0], "#000000", spec["line"]), bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = 1.0
    else:  # stars
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.3; nz.inputs["Detail"].default_value = 4.0; L.new(obj, nz.inputs["Vector"])
        cr = N.new("ShaderNodeValToRGB"); L.new(nz.outputs["Fac"], cr.inputs[0]); el = cr.color_ramp.elements
        for k, (pos, h) in enumerate(((0.3, "#060A1E"), (0.5, "#1A1452"), (0.62, "#5B2A93"), (0.72, "#1D8FB0"), (0.8, "#E66AB8"))):
            e = el[k] if k < 2 else el.new(pos); e.position = pos; e.color = lin(h)
        vr = N.new("ShaderNodeTexVoronoi"); vr.inputs["Scale"].default_value = 26.0; L.new(obj, vr.inputs["Vector"])
        dot = mrange(vr.outputs["Distance"], 0.085, 0.045)
        sep = N.new("ShaderNodeSeparateColor"); L.new(vr.outputs["Color"], sep.inputs[0])
        keep = mrange(sep.outputs[0], 0.55, 0.56)
        st = N.new("ShaderNodeMath"); st.operation = "MULTIPLY"; L.new(dot, st.inputs[0]); L.new(keep, st.inputs[1])
        L.new(mix(st.outputs[0], cr.outputs[0], "#FFF6DC"), bs.inputs["Base Color"])
        L.new(mix(st.outputs[0], "#000000", "#FFF6DC"), bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = 1.0
    return m


# ---------------------------------------------------------------- helpers
def ellipsoid(o, mat, c, ax, r, rx, nu=16, nv=9):
    c, ax = V(c), V(ax).normalized(); u, w = basis(ax); rings = []
    for i in range(nv + 1):
        t = -math.cos(math.pi * i / nv); rr = max(0.004, r * math.sqrt(max(0.0, 1 - t * t)))
        rings.append([c + ax * rx * t + (u * math.cos(2 * math.pi * j / nu) + w * math.sin(2 * math.pi * j / nu)) * rr for j in range(nu)])
    loft(o, mat, rings)


def flat_box(o, mat, org, ex, ey, nz, cx, cy, w, h, ang, th):
    """box lying in plane (ex, ey) at local 2D (cx, cy), rotated by ang inside the plane"""
    xa = ex * math.cos(ang) + ey * math.sin(ang)
    box(o, mat, org + ex * cx + ey * cy, (w, h, th), rot_from(xa, nz), bev=min(w, h) * 0.2)


SEG = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcfgd"}


def seg_digit(o, mat, org, ex, ey, nz, x0, ch, W=0.2, H=0.36, t=0.065, th=0.03):
    hw, hh = W / 2, H / 2
    seg = {"a": (0, hh, W, t), "g": (0, 0, W, t), "d": (0, -hh, W, t),
           "f": (-hw, hh / 2, t, hh + t), "b": (hw, hh / 2, t, hh + t), "e": (-hw, -hh / 2, t, hh + t), "c": (hw, -hh / 2, t, hh + t)}
    for k in SEG[ch]:
        cx, cy, w, h = seg[k]; flat_box(o, mat, org, ex, ey, nz, x0 + cx, cy, w, h, 0.0, th)


# ---------------------------------------------------------------- extras batch 3
def ex_roadline(P, g, S, kind):
    """Asphalt: yellow dashed road marking along the top of the top tube and the down tube (+ fork legs)"""
    F, K = P["Frame"], P["Fork"]; p = g["p"]; ts = S["ts"]; on = g["on"]; d = g["d"]
    SC = V((0, p["seat"][1] + 0.13, p["seat"][2] - 0.22)); TT0 = g["HT"] + d * 0.06
    t = (SC - TT0).normalized(); up = V((0, -t.z, t.y))
    if up.z < 0: up = -up
    for q in (0.16, 0.38, 0.6, 0.82):
        box(F, "lane", TT0.lerp(SC, q) + up * (0.1 * ts + 0.004), (0.06, 0.2, 0.022), rot_from(X, up), bev=0.008)
    DT0 = on(p["hb"] + 0.1); DT1 = g["BB"] + V((0, 0.1, 0.05)); t = (DT1 - DT0).normalized(); up = V((0, -t.z, t.y))
    if up.z < 0: up = -up
    for q in (0.14, 0.36, 0.58, 0.8):
        box(F, "lane", DT0.lerp(DT1, q) + up * (0.12 * ts + 0.004), (0.065, 0.22, 0.022), rot_from(X, up), bev=0.008)
    lw = 0.3; crown = g["aF"] + d * ((p["hb"] - 0.12 - g["aF"].z) / d.z); n = g["n"]
    for s in (-1, 1):
        for q in (0.25, 0.6):
            c = crown.lerp(g["aF"], q) + X * s * lw + n * (0.088 * ts + 0.004)
            box(K, "lane", c, (0.05, 0.16, 0.02), rot_from(X, n), bev=0.006)


def ex_plate(P, g, S, kind):
    """Gate Rush: race number plate on the bars (Handlebar part -> turns with steering)"""
    H = P["Handlebar"]; p = g["p"]; C = g["ST"] + V((0, p["stem"], 0.06))
    nz = V((0, 1, 0.3)).normalized(); ex = X; ey = nz.cross(ex).normalized() * -1
    if ey.z < 0: ey = -ey
    org = C + V((0, 0.2, 0.36))
    pl = [(-0.4, 0.3), (0.4, 0.3), (0.43, 0.0), (0.38, -0.27), (0.0, -0.33), (-0.38, -0.27), (-0.43, 0.0)]
    prism(H, "plate", pl, org, ex, ey, 0.04)
    prism(H, "plate2", [(a * 1.06, b * 1.06) for a, b in pl], org - nz * 0.03, ex, ey, 0.02)
    for x0, ch in ((-0.15, "1"), (0.14, "7")): seg_digit(H, "plate2", org + nz * 0.03, ex, ey, nz, x0, ch, W=0.2, H=0.36)
    for s in (-1, 1): cyl(H, "dark", org - nz * 0.06 + ex * s * 0.3 + ey * 0.2, nz, 0.035, 0.14, 8)   # zip-tie mounts


def ex_rocket(P, g, S, kind):
    """Rocket Rider: two boosters beside/behind the saddle, nozzle flames (inserts)"""
    F = P["Frame"]
    for s in (-1, 1):
        nose = V((s * 0.6, -0.82, 2.2)); ax = -Y; L = 1.25
        prof = [(0.0, 0.015), (0.08, 0.09), (0.2, 0.16), (0.34, 0.2), (0.9, 0.2), (L, 0.18)]
        u, w = X, Z; rings = []
        for t_, r_ in prof: rings.append([nose + ax * t_ + (u * math.cos(2 * math.pi * j / 14) + w * math.sin(2 * math.pi * j / 14)) * r_ for j in range(14)])
        loft(F, "rocketW", rings, mats_fn=lambda i, j: "rocketR" if i < 2 else "rocketW")
        torus(F, "rocketR", nose + ax * 0.55, Y, 0.2, 0.03, nu=14, nv=4)
        torus(F, "anod", nose + ax * 0.9, Y, 0.2, 0.025, nu=14, nv=4)
        tail = nose + ax * L
        bell = [[tail + ax * t_ + (u * math.cos(2 * math.pi * j / 14) + w * math.sin(2 * math.pi * j / 14)) * r_ for j in range(14)] for t_, r_ in ((0.0, 0.12), (0.12, 0.15), (0.24, 0.19))]
        loft(F, "nozzle", bell, caps=False)
        gear(F, "neon", tail + ax * 0.2, Y, 0.15, 0.0, 0.02, n=14)                                         # hot nozzle core
        for ang in (90, 0, -60):                                                                          # fins: up / outward / down-outward (clear of the tyre)
            U = math.radians(ang); rad = V((s * math.cos(U), 0, math.sin(U)))
            prism(F, "rocketR", [(0.0, -0.02), (0.3, -0.1), (0.33, 0.04), (0.0, 0.46)], tail + Y * 0.04 + rad * 0.18, rad, Y, 0.035)
        fl = [[tail + ax * (0.24 + t_) + (u * math.cos(2 * math.pi * j / 10) + w * math.sin(2 * math.pi * j / 10)) * r_ for j in range(10)]
              for t_, r_ in ((0.0, 0.15), (0.2, 0.19), (0.6, 0.13), (1.0, 0.06), (1.25, 0.006))]
        loft(F, "flame", fl)
        fc = [[tail + ax * (0.22 + t_) + (u * math.cos(2 * math.pi * j / 8) + w * math.sin(2 * math.pi * j / 8)) * r_ for j in range(8)]
              for t_, r_ in ((0.0, 0.1), (0.25, 0.11), (0.6, 0.004))]
        loft(F, "flame2", fc)
        # mounts to the seat post / top-tube tail
        sweep(F, "anod", [nose + ax * 0.45 + X * -s * 0.12, V((s * 0.2, -1.12, 2.3)), V((0, -1.05, 2.3))], 0.04, 6, k=2)
        sweep(F, "anod", [nose + ax * 0.95 + X * -s * 0.12 - Z * 0.05, V((s * 0.22, -1.55, 2.12)), V((s * 0.06, -1.45, 2.24))], 0.035, 6, k=2)


def ex_ghost(P, g, S, kind):
    """Phantom: blue fire tongues on both tyre sidewalls (stay inside the wheel radius) + ghost wisps trailing off the saddle"""
    p = BIKE[kind]; tr = p["tr"] * S.get("trs", 1.0); Rm = p["R"] - tr; rr = Rm - tr * 0.82
    for W, c in ((P["WheelFront"], g["aF"]), (P["WheelBack"], g["aB"])):
        for s in (-1, 1):
            xo = X * s * (tr * 1.12 + 0.03)
            for i in range(9):
                U = 2 * math.pi * i / 9; rad = V((0, math.cos(U), math.sin(U))); tan = V((0, -math.sin(U), math.cos(U)))
                a = V(c) + rad * (rr - 0.12) + xo
                sweep(W, "bfire", [a, a + rad * 0.2 + tan * 0.12 + X * s * 0.02, a + rad * 0.34 + tan * 0.32 + X * s * 0.03], [0.06, 0.045, 0.004], 6, k=2)
                b = a + rad * 0.05 + X * s * 0.012
                sweep(W, "bfire2", [b, b + rad * 0.14 + tan * 0.08 + X * s * 0.02, b + rad * 0.22 + tan * 0.2 + X * s * 0.03], [0.03, 0.022, 0.003], 5, k=2)
    F = P["Frame"]; sb = V(p["seat"]) + V((0, -0.42, 0.0))
    for s, dz, L in ((-1, 0.0, 1.0), (1, 0.06, 0.85), (0, 0.14, 1.15)):
        sweep(F, "paint", [sb + X * s * 0.12, sb + V((s * 0.3, -0.5 * L, 0.18 + dz)), sb + V((s * 0.42, -1.05 * L, 0.0 + dz)), sb + V((s * 0.5, -1.55 * L, 0.3 + dz))],
              [0.09, 0.075, 0.045, 0.004], 8, k=3)


def ex_celestial(P, g, S, kind):
    """Celestial: planet hubs with tilted rings, planetary ring bands in the wheel plane, gold stars on the spine"""
    rr = BIKE[kind]["R"] - BIKE[kind]["tr"] * 1.82
    for W, c, col in ((P["WheelFront"], g["aF"], "planetA"), (P["WheelBack"], g["aB"], "planetB")):
        c = V(c); ellipsoid(W, col, c, X, 0.27, 0.09)
        tilt = (X * math.cos(math.radians(10)) + Z * math.sin(math.radians(10))).normalized()
        torus(W, "starg", c, tilt, 0.38, 0.022, nu=28, nv=4)
        for R_, m_ in ((rr - 0.42, "ringA"), (rr - 0.3, "ringB"), (rr - 0.2, "ringA")):
            torus(W, m_, c, X, R_, 0.026, nu=36, nv=4, sx=1.6)
    F = P["Frame"]
    def star(c, r, th):
        pts = []
        for i in range(8):
            a = math.pi / 2 + math.pi * i / 4; rad = r if i % 2 == 0 else r * 0.32
            pts.append((math.cos(a) * rad, math.sin(a) * rad))
        prism(F, "starg", pts, c, Y, Z, th)
    for (y, z), r in (((1.0, 3.18), 0.24), ((0.42, 3.0), 0.17), ((-0.1, 2.85), 0.12)):
        star(V((0, y, z)), r, 0.05); sweep(F, "starg", [V((0, y, z - r * 0.9)), V((0, y, z - r * 1.6))], 0.02, 5)


EXTRAS.update({"roadline": ex_roadline, "plate": ex_plate, "rocket": ex_rocket, "ghost": ex_ghost, "celestial": ex_celestial})
EXTRA_MATS.update({
    "lane": dict(c="#FFD21A", rough=0.45), "plate": dict(c="#FFD400", rough=0.4, coat=0.5), "plate2": dict(c="#121317", rough=0.4),
    "rocketW": dict(c="#F2F3F5", rough=0.25, coat=1.0), "rocketR": dict(c="#E8322A", rough=0.25, coat=1.0), "nozzle": dict(c="#3A3D45", met=1.0, rough=0.3),
    "flame": dict(c=["#FF3A0A", "#FFB21A"], axis="Y", emit=1.0, ec="#FF6A12", rough=0.5), "flame2": dict(c="#FFF2B0", emit=1.0, ec="#FFE08A", rough=0.5),
    "bfire": dict(c="#2A6CFF", emit=1.0, ec="#1450E0", rough=0.5), "bfire2": dict(c="#7FC4FF", emit=1.0, ec="#4FA0FF", rough=0.5),
    "planetA": dict(c="#FF8A4A", rough=0.4, coat=0.6), "planetB": dict(c="#4FD1C5", rough=0.4, coat=0.6),
    "ringA": dict(c="#F2D49A", met=0.6, rough=0.3), "ringB": dict(c="#9A7BFF", emit=1.0, ec="#9A7BFF", rough=0.3),
    "starg": dict(c="#FFE08A", met=0.6, rough=0.2, emit=1.0, ec="#FFC84A"),
})

# ---------------------------------------------------------------- catalog batch 3
BIKES = {
    "Asphalt": dict(kind="BMX", style="A", rarity="Uncommon", name="Asphalt", brand=("VELTRA", "ASPHALT"), extra="roadline",
                    mats={"paint": dict(c="#0E0F12", rough=0.12, coat=1.0), "paint2": dict(c="#0E0F12", rough=0.12, coat=1.0),
                          "anod": dict(c="#FFD21A", met=0.7, rough=0.3), "anod2": dict(c="#FFD21A", met=0.7, rough=0.3), "peg": dict(c="#FFD21A", met=0.7, rough=0.3),
                          "rim": dict(c="#FFD21A", met=0.6, rough=0.3), "ring": dict(c="#FFD21A", met=0.7, rough=0.3), "grip": dict(c="#FFD21A", rough=0.75, noise=300),
                          "skin": dict(c="#2A2A2E", rough=0.8), "saddle2": dict(c="#FFD21A", rough=0.5),
                          "decal": dict(c="#F4F4F6", rough=0.35), "decal2": dict(c="#FFD21A", rough=0.35)}),
    "Switchback": dict(kind="MTB", style="A", rarity="Uncommon", name="Switchback", brand=("VELTRA", "SWITCHBACK"), mats={}),   # = A MTB reference livery
    "Oilslick": dict(kind="BMX", style="A", rarity="Uncommon", name="Oilslick", brand=("VELTRA", "OILSLICK PRO"),     # = A BMX reference livery, metal 0.55 so the rainbow reads in the bake
                     mats={"paint": dict(c=["#4B1D7A", "#1F6F9C", "#2FA36B", "#D9B23A", "#C2402A", "#7A1D6E"], axis="Y", diag=True, met=0.55, rough=0.14, coat=1.0)}),
    "StealthCarbon": dict(kind="MTB", style="A", rarity="Rare", name="Stealth Carbon", brand=("VELTRA", "STEALTH"),
                          mats={"paint": dict(c="#141518", carbon=True, rough=0.6), "paint2": dict(c="#141518", carbon=True, rough=0.6),
                                "anod": dict(c="#26282E", met=1.0, rough=0.3), "anod2": dict(c="#26282E", met=1.0, rough=0.3), "stanch": dict(c="#2E3036", met=1.0, rough=0.12),
                                "spring": dict(c="#1A1B1F", rough=0.25, coat=1.0), "lower": dict(c="#101113", rough=0.6), "crown": dict(c="#101113", met=0.4, rough=0.5),
                                "rim": dict(c="#121316", met=0.4, rough=0.45), "tire": dict(c="#151618", rough=0.85, noise=180), "skin": dict(c="#1C1D20", rough=0.8, noise=180),
                                "badge": dict(c="#3A3D45", met=1.0, rough=0.1), "decal": dict(c="#34373F", rough=0.04, coat=1.0), "decal2": dict(c="#A9AFB9", met=0.9, rough=0.12)}),
    "GateRush": dict(kind="BMX", style="A", rarity="Rare", name="Gate Rush", brand=("VELTRA", "GATE RUSH"), extra="plate",
                     mats={"paint": dict(c="#F4F5F7", rough=0.22, coat=1.0), "paint2": dict(c="#F4F5F7", rough=0.22, coat=1.0),
                           "anod": dict(c="#E3262E", met=0.8, rough=0.28), "anod2": dict(c="#E3262E", met=0.8, rough=0.28), "peg": dict(c="#1E2026", met=0.6, rough=0.35),
                           "rim": dict(c="#1E2026", met=0.6, rough=0.3), "ring": dict(c="#E3262E", met=0.8, rough=0.28), "grip": dict(c="#1E2026", rough=0.75, noise=300),
                           "skin": dict(c="#C9A272", rough=0.8, noise=180), "saddle2": dict(c="#E3262E", rough=0.5),
                           "decal": dict(c="#E3262E", rough=0.3), "decal2": dict(c="#1E2026", rough=0.3)}),
    "PolarLight": dict(kind="MTB", style="B", rarity="Epic", name="Polar Light", brand=("RIDGEPOP", "POLAR LIGHT"),
                       mats={"paint": dict(fx="aurora", c="#F2F6FA", base="#F2F6FA", rough=0.22, coat=1.0), "paint2": dict(fx="aurora", c="#D8E6F2", base="#D8E6F2", rough=0.22, coat=1.0),
                             "anod": dict(c="#3CFFB0", met=0.3, rough=0.3), "anod2": dict(c="#3CFFB0", met=0.3, rough=0.3), "stanch": dict(c="#9A5CFF", met=0.5, rough=0.25),
                             "spring": dict(c="#3CFFB0", rough=0.3), "rim": dict(c="#E9F0F6", rough=0.3), "rim2": dict(c="#9A5CFF", rough=0.3), "spoke": dict(c="#3CFFB0", rough=0.35),
                             "tire": dict(c="#2A3140", rough=0.8), "grip": dict(c="#9A5CFF", rough=0.7), "saddle2": dict(c="#3CFFB0", rough=0.5),
                             "decal": dict(c="#5A3CC8", rough=0.4), "decal2": dict(c="#1E2A3C", rough=0.4)}),
    "RetroWave": dict(kind="BMX", style="B", rarity="Epic", name="Retro Wave", brand=("RIDGEPOP", "RETRO WAVE"),
                      mats={"paint": dict(fx="grid", c="#2A0F5C", base=["#1A0B3A", "#5A1A7A"], line="#2EE6FF", gs=2.2, rough=0.3, coat=0.8),
                            "paint2": dict(c="#FF2E9A", rough=0.25, coat=1.0),
                            "anod": dict(c="#2EE6FF", met=0.3, rough=0.3), "anod2": dict(c="#2EE6FF", met=0.3, rough=0.3), "peg": dict(c="#FF2E9A", rough=0.3, coat=0.6),
                            "rim": dict(c="#2A0F5C", rough=0.3), "rim2": dict(c="#2EE6FF", rough=0.3), "spoke": dict(c="#FF2E9A", rough=0.35), "ring": dict(c="#2EE6FF", rough=0.3),
                            "grip": dict(c="#FF2E9A", rough=0.7), "saddle2": dict(c="#2EE6FF", rough=0.5), "tire": dict(c="#1A1024", rough=0.8),
                            "decal": dict(c="#FFD84A", rough=0.4), "decal2": dict(c="#FFFFFF", rough=0.4)}),
    "RocketRider": dict(kind="BMX", style="C", rarity="Legendary", name="Rocket Rider", brand=("NOVAFORGE", "ROCKET"), extra="rocket", S=dict(rim_neon=False, rim_line=True),
                        mats={"paint": dict(c=["#0B1430", "#1D3F8A", "#3E7BFF", "#BFE0FF"], axis="Y", diag=True, met=0.6, rough=0.15, coat=1.0),
                              "paint2": dict(c="#0B1022", met=0.6, rough=0.2, coat=1.0), "neon": dict(c="#FF8A1A", emit=3.5),
                              "anod": dict(c="#DDE2EA", met=1.0, rough=0.15), "anod2": dict(c="#DDE2EA", met=1.0, rough=0.15), "peg": dict(c="#E8322A", rough=0.25, coat=1.0),
                              "ring": dict(c="#E8322A", rough=0.25, coat=1.0), "rim": dict(c="#0B1022", met=0.6, rough=0.2),
                              "badge": dict(c="#FF8A1A", emit=4.0), "decal": dict(c="#FFB23A", emit=2.5), "decal2": dict(c="#FFFFFF", rough=0.3)}),
    "Phantom": dict(kind="MTB", style="C", rarity="Mythic", name="Phantom", brand=("NOVAFORGE", "PHANTOM"), extra="ghost", S=dict(rim_neon=False, rim_line=True),
                    mats={"paint": dict(c=["#8FA8D8", "#CFE0FF", "#F2F7FF"], axis="Z", rough=0.15, coat=1.0, emit=1.0, ec="#22386E"),
                          "paint2": dict(c="#B9CCEE", rough=0.18, coat=1.0, emit=1.0, ec="#1C2E5C"), "neon": dict(c="#4FA8FF", emit=3.0),
                          "anod": dict(c="#DCE8FF", met=1.0, rough=0.15), "anod2": dict(c="#DCE8FF", met=1.0, rough=0.15), "stanch": dict(c="#DCE8FF", met=1.0, rough=0.12),
                          "rim": dict(c="#1A2440", met=0.6, rough=0.2), "ring": dict(c="#DCE8FF", met=1.0, rough=0.15), "crank": dict(c="#1A2440", met=0.6, rough=0.2),
                          "tire": dict(c="#20283A", rough=0.8, noise=180), "carbon": dict(c="#C6D6F2", rough=0.15, coat=1.0),
                          "badge": dict(c="#4FA8FF", emit=4.0), "decal": dict(c="#2E7BFF", emit=2.5), "decal2": dict(c="#1A2440", rough=0.3)}),
    "Celestial": dict(kind="MTB", style="C", rarity="Mythic", name="Celestial", brand=("NOVAFORGE", "CELESTIAL"), extra="celestial", S=dict(rim_neon=False, rim_line=True),
                      mats={"paint": dict(fx="stars", c="#0A0E26", rough=0.15, coat=1.0, met=0.2), "paint2": dict(c="#0A0E26", met=0.5, rough=0.2, coat=1.0),
                            "neon": dict(c="#FFD36A", emit=3.0), "anod": dict(c="#F2D49A", met=1.0, rough=0.18), "anod2": dict(c="#F2D49A", met=1.0, rough=0.18),
                            "stanch": dict(c="#F2D49A", met=1.0, rough=0.15), "rim": dict(c="#0A0E26", met=0.6, rough=0.2), "ring": dict(c="#F2D49A", met=1.0, rough=0.18),
                            "crank": dict(c="#0A0E26", met=0.6, rough=0.2), "tire": dict(c="#141628", rough=0.85, noise=180), "carbon": dict(c="#1A1452", rough=0.15, coat=1.0),
                            "badge": dict(c="#FFD36A", emit=4.0), "decal": dict(c="#FFE08A", emit=2.0), "decal2": dict(c="#F2D49A", met=1.0, rough=0.2)}),
}
B_EMIT.update({"RetroWave": 2.2, "RocketRider": 2.6, "Phantom": 2.2, "Celestial": 2.2})
WIDE = {"Phantom"}
_render_b2 = render_show


def render_show(bid, root, kind):
    if bid != "RocketRider": return _render_b2(bid, root, kind)
    g = globals(); c0 = g["cam"]
    def cam_rr(cp, tg, lens): return c0(V((8.2, 6.4, 3.9)), V((0, -0.55, 1.75)), 38)    # pull back a bit: flames trail behind the rear wheel
    g["cam"] = cam_rr
    try: return _render_b2(bid, root, kind)
    finally: g["cam"] = c0
