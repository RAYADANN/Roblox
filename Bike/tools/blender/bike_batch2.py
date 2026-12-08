# Bike catalog batch 2 (10 bikes) -> assets/models/bikes/<Id>/ ; same pipeline as bike_batch1.py (parts, axes, points, baked 1024 maps, <=12k tris, 3/4 showcase).
# Fixes vs batch 1:
#   * decals = FLAT text standing off the tube side (+0.03) instead of wrapped flush on the tube (letters no longer sink into the paint);
#   * glow only on thin inserts (rim_line rings, stripes, eyes, LEDs) - no whole rims/tyre walls/wheel discs emissive;
#   * fantasy add-ons (viper head + fork fangs, glider wings, crown, obsidian spikes) sized to read from the 3/4 camera;
#   * Color bake with Metallic temporarily 0 (batch 1 baked metal parts to black albedo).
# Usage (MCP):  G = {"ROOT": r"C:\Projects\Roblox\Bike"}; exec(open(G["ROOT"] + r"\tools\blender\bike_batch2.py", encoding="utf-8").read(), G)
#               G["make"]("Dusty")
import bpy, math, os
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
exec(open(os.path.join(ROOT, "tools", "blender", "bike_batch1.py"), encoding="utf-8").read(), globals())
SHOTS_B = os.path.join(ROOT, "docs", "reports", "3d_bikes_batch2")
DECAL_OFF = 0.03


# ---------------------------------------------------------------- flat stand-off decal (replaces wrapped tube_decal)
def tube_decal(txt, font, size, a, b, r_lat, r_n, side, col, name, mat, shift=0.0):
    a, b = V(a), V(b); D = (b - a).normalized()
    if side < 0: D = -D
    Nn = X * side; Up = Nn.cross(D).normalized(); c = a.lerp(b, 0.5 + shift)
    def place(x, y): return c + D * x + Up * y + Nn * (r_lat + DECAL_OFF)
    return text_mesh(txt, font, size, col, name, mat, place, maxw=(b - a).length * 0.8)


# ---------------------------------------------------------------- procedural paint fx (baked into Color / Emissive)
_mk_base = mk_mat


def mk_mat(name, spec):
    m = _mk_base(name, spec); fx = spec.get("fx")
    if not fx: return m
    N, L = m.node_tree.nodes, m.node_tree.links; bs = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord"); obj = tc.outputs["Object"]
    def ramp(src, stops, const=False):
        cr = N.new("ShaderNodeValToRGB"); L.new(src, cr.inputs[0]); el = cr.color_ramp.elements
        if const: cr.color_ramp.interpolation = "CONSTANT"
        for k, (pos, h) in enumerate(stops):
            e = el[k] if k < 2 else el.new(pos); e.position = pos; e.color = lin(h)
        return cr.outputs[0]
    def mix(fac, a, b):
        mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; L.new(fac, mx.inputs["Factor"])
        for sock, v in ((6, a), (7, b)):
            if isinstance(v, str): mx.inputs[sock].default_value = lin(v)
            else: L.new(v, mx.inputs[sock])
        return mx.outputs[2]
    if fx == "scales":
        vr = N.new("ShaderNodeTexVoronoi"); vr.inputs["Scale"].default_value = spec.get("fs", 9.0); L.new(obj, vr.inputs["Vector"])
        L.new(ramp(vr.outputs["Distance"], [(0.0, spec["c2"]), (0.62, spec["c1"])]), bs.inputs["Base Color"])
    elif fx == "splat":
        base, cs = spec["base"], spec["cols"]
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.6; nz.inputs["Detail"].default_value = 2.0; L.new(obj, nz.inputs["Vector"])
        bands = ramp(nz.outputs["Fac"], [(0.0, base), (0.30, cs[3]), (0.33, base), (0.40, cs[0]), (0.44, base), (0.57, cs[1]), (0.62, base), (0.67, cs[2]), (0.70, base)], const=True)
        vr = N.new("ShaderNodeTexVoronoi"); vr.inputs["Scale"].default_value = 11.0; L.new(obj, vr.inputs["Vector"])
        dot = N.new("ShaderNodeMapRange"); dot.inputs["From Min"].default_value = 0.13; dot.inputs["From Max"].default_value = 0.11
        L.new(vr.outputs["Distance"], dot.inputs["Value"])
        sep = N.new("ShaderNodeSeparateColor"); L.new(vr.outputs["Color"], sep.inputs[0])
        dc = ramp(sep.outputs[0], [(0.0, cs[0]), (0.5, cs[1])], const=True)
        L.new(mix(dot.outputs[0], bands, dc), bs.inputs["Base Color"])
    elif fx == "lava":
        masks = []
        for sc_, w in ((2.2, 0.014), (5.0, 0.006)):
            vr = N.new("ShaderNodeTexVoronoi"); vr.feature = "DISTANCE_TO_EDGE"; vr.inputs["Scale"].default_value = sc_; L.new(obj, vr.inputs["Vector"])
            mr = N.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = w; mr.inputs["From Max"].default_value = 0.0
            L.new(vr.outputs["Distance"], mr.inputs["Value"]); masks.append(mr.outputs[0])
        mx = N.new("ShaderNodeMath"); mx.operation = "MAXIMUM"; L.new(masks[0], mx.inputs[0]); L.new(masks[1], mx.inputs[1])
        L.new(mix(mx.outputs[0], spec["base"], spec["crack"]), bs.inputs["Base Color"])
        L.new(mix(mx.outputs[0], "#000000", spec["crack"]), bs.inputs["Emission Color"])
        bs.inputs["Emission Strength"].default_value = 1.0
    elif fx == "aurora":
        wv = N.new("ShaderNodeTexWave"); wv.wave_type = "BANDS"; wv.bands_direction = "Y"; wv.inputs["Scale"].default_value = 0.55
        wv.inputs["Distortion"].default_value = 5.0; wv.inputs["Detail"].default_value = 2.0; L.new(obj, wv.inputs["Vector"])
        au = ramp(wv.outputs["Fac"], [(0.0, "#3CFFB0"), (0.5, "#2EE6FF"), (1.0, "#9A5CFF")])
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.1; L.new(obj, nz.inputs["Vector"])
        mr = N.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = 0.6; mr.inputs["From Max"].default_value = 0.66
        L.new(nz.outputs["Fac"], mr.inputs["Value"])
        L.new(mix(mr.outputs[0], spec["base"], au), bs.inputs["Base Color"])
    return m


# ---------------------------------------------------------------- wheels: thin glowing rim lines instead of glowing rim halves
_wheel1 = wheel


def wheel(o, c, kind, S, front):
    out = _wheel1(o, c, kind, S, front)
    if S.get("rim_line") and not S.get("hover"):
        p = BIKE[kind]; R = p["R"] * S.get("rs", 1.0); tr = p["tr"] * S.get("trs", 1.0); rr = (R - tr) - tr * 0.82
        sxo = 0.085 * S.get("rimS", 1.0) * 1.45 + 0.008
        for s in (-1, 1): torus(o, "neon", V(c) + X * s * sxo, X, rr, 0.018, nu=40, nv=4)
    return out


# ---------------------------------------------------------------- extras batch 2
def ex_studs(P, g, S, kind):
    p = BIKE[kind]; tr = p["tr"] * S.get("trs", 1.0); Rm = p["R"] - tr; sx = 1.12 if kind == "MTB" else 1.0
    for W, c in ((P["WheelFront"], g["aF"]), (P["WheelBack"], g["aB"])):
        for vv, ph in ((0.5, 0.0), (-0.5, 0.5)):
            for i in range(22):
                U = 2 * math.pi * (i + ph) / 22; rad = V((0, math.cos(U), math.sin(U)))
                out = (rad * math.cos(vv) + X * math.sin(vv)).normalized()
                pos = V(c) + rad * (Rm + tr * math.cos(vv)) + X * tr * math.sin(vv) * sx
                spike(W, "stud", pos, out, 0.1, 0.028, 4)


def ex_crown(P, g, S, kind):
    F = P["Frame"]; on = g["on"]; d, n = g["d"], g["n"]; ts = S["ts"]
    nrm = (n - d * n.dot(d)).normalized()
    org = on(g["p"]["hb"] + 0.14) + nrm * (0.2 * ts + 0.05)
    out = [(-0.27, 0.0), (0.27, 0.0), (0.31, 0.3), (0.15, 0.14), (0.0, 0.34), (-0.15, 0.14), (-0.31, 0.3)]
    prism(F, "crown3", out, org, X, -d, 0.06)
    for x, y in ((-0.31, 0.3), (0.0, 0.34), (0.31, 0.3)): cyl(F, "gem", org + X * x + (-d) * (y + 0.04) + nrm * 0.0, nrm, 0.045, 0.08, 8)


def ex_viper(P, g, S, kind):
    F, K = P["Frame"], P["Fork"]; on = g["on"]; d, n = g["d"], g["n"]; ts = S["ts"]; p = g["p"]
    # head on the head tube front (fork part -> turns with steering), below the stem, above the tyre
    P0 = on(2.25) + n * 0.22; fwd = V((0, 1, -0.1)).normalized(); up = X.cross(fwd).normalized()
    def head(org, f, u, prof, mat):
        rings = []
        for t, w, h in prof:
            c = org + f * t
            rings.append([c + X * (w * math.cos(2 * math.pi * j / 12)) + u * (h * math.sin(2 * math.pi * j / 12)) for j in range(12)])
        loft(K, mat, rings)
    head(P0 + up * 0.07, fwd, up, [(0.0, 0.2, 0.13), (0.18, 0.33, 0.17), (0.42, 0.37, 0.16), (0.66, 0.29, 0.12), (0.86, 0.18, 0.08), (0.98, 0.07, 0.04)], "paint")
    jf = (fwd * math.cos(math.radians(10)) - up * math.sin(math.radians(10))).normalized(); ju = X.cross(jf).normalized()
    head(P0 - up * 0.08, jf, ju, [(0.05, 0.18, 0.06), (0.3, 0.27, 0.07), (0.55, 0.2, 0.055), (0.66, 0.08, 0.03)], "belly")
    box(K, "mouth", P0 + fwd * 0.3, (0.36, 0.5, 0.12), rot_from(X, up), bev=0.03)                       # open mouth
    for s in (-1, 1):
        e = P0 + up * 0.17 + fwd * 0.4 + X * s * 0.29
        box(K, "neon", e, (0.06, 0.17, 0.08), rot_from(X, up), bev=0.02)                            # glowing eye (insert)
        box(K, "eye", e + X * s * 0.025, (0.03, 0.03, 0.07), rot_from(X, up))                       # slit pupil
        sweep(K, "paint2", [P0 + up * 0.2 + fwd * 0.22 + X * s * 0.2, P0 + up * 0.26 + fwd * 0.45 + X * s * 0.25, P0 + up * 0.2 + fwd * 0.62 + X * s * 0.18], 0.04, 6, k=2)
        f0 = P0 + up * 0.0 + fwd * 0.72 + X * s * 0.13                                              # mouth fangs
        sweep(K, "fang", [f0, f0 - up * 0.1 + fwd * 0.02, f0 - up * 0.2 - fwd * 0.03], [0.04, 0.03, 0.004], 6, k=2)
    t0 = P0 + fwd * 0.55 - up * 0.04; t1 = t0 + fwd * 0.55 - up * 0.04
    sweep(K, "tongue", [t0, t1], 0.025, 5)
    for s in (-1, 1): sweep(K, "tongue", [t1, t1 + fwd * 0.16 + X * s * 0.08 - up * 0.02], [0.025, 0.006], 5)
    # big fangs hanging off the fork crown (outside the tyre)
    lw = 0.3 * max(1.0, S.get("trs", 1.0)); crown = g["aF"] + d * ((p["hb"] - 0.12 - g["aF"].z) / d.z)
    for s in (-1, 1):
        b0 = crown + X * s * (lw + 0.13) + n * 0.04
        sweep(K, "fang", [b0, b0 + d * 0.32 + n * 0.1, b0 + d * 0.6 + n * 0.05], [0.085, 0.062, 0.006], 8, k=3)
        box(K, "paint2", b0 - d * 0.02, (0.2, 0.2, 0.14), rot_from(X, -d), bev=0.04)
    # neon stripes on top of top tube + down tube (thin inserts)
    BB = g["BB"]; SC = V((0, p["seat"][1] + 0.13, p["seat"][2] - 0.22)); TT0 = g["HT"] + d * 0.06
    sweep(F, "neon", [TT0.lerp(SC, t) + Z * (0.1 * ts + 0.006) for t in (0.15, 0.4, 0.65, 0.85)], 0.022, 5, k=2)
    DT0 = on(p["hb"] + 0.1); DT1 = BB + V((0, 0.1, 0.05)); t = (DT1 - DT0).normalized(); nU = V((0, -t.z, t.y))
    if nU.z < 0: nU = -nU
    sweep(F, "neon", [DT0.lerp(DT1, q) + nU * (0.12 * ts + 0.006) for q in (0.15, 0.5, 0.85)], 0.022, 5, k=2)


def ex_glider(P, g, S, kind):
    F = P["Frame"]
    H = V((0, -1.62, 2.66))
    sweep(F, "carbon", [V((0, -1.22, 2.42)), V((0, -1.45, 2.56)), H], 0.06, 8, k=2)                 # mast from the seat post
    box(F, "anod", V((0, -1.25, 2.43)), (0.2, 0.16, 0.14), bev=0.04)
    for s in (-1, 1):
        A = V((s * 0.28, -1.5, 2.75)); T = V((s * 2.6, -2.0, 3.95)); Rr = V((s * 0.32, -2.85, 2.78)); U = V((s * 2.45, -2.75, 3.75))
        LE, TE = [], []
        for i in range(6):
            q = i / 5; LE.append(A.lerp(T, q) + Z * 0.1 * math.sin(math.pi * q)); TE.append(Rr.lerp(U, q) + Z * 0.06 * math.sin(math.pi * q) + V((0, 0.06 * math.sin(math.pi * q * 2.5), 0)))
        tris_ = []
        for i in range(5): tris_ += [(LE[i], LE[i + 1], TE[i + 1]), (LE[i], TE[i + 1], TE[i])]
        W0 = T + V((0, -0.25, 0.5)); tris_ += [(T, U, W0)]                                          # winglet
        shell(F, "fabric", tris_, 0.012)
        sweep(F, "carbon", [H + X * s * 0.05] + LE + [T + V((0, -0.12, 0.25)), W0], [0.06, 0.06, 0.055, 0.05, 0.04, 0.035, 0.03, 0.025, 0.015], 8, k=2)
        for i in range(1, 5): sweep(F, "carbon", [LE[i], TE[i]], 0.022, 5)
        sweep(F, "carbon", [H, Rr], 0.04, 6)
        sweep(F, "neon", [T + V((0, -0.05, 0.03)) + X * s * 0.03, U + X * s * 0.04, W0 + V((0, -0.02, -0.02))], 0.02, 5)   # tip LED (insert)
    # tail boom + fin
    tb = V((0, -3.2, 2.84)); sweep(F, "carbon", [H, tb], [0.05, 0.035], 8)
    shell(F, "fabric", [(V((0, -2.55, 2.8)), tb, V((0, -3.05, 3.45)))], 0.012)
    sweep(F, "neon", [V((0, -3.05, 3.45)), tb], 0.018, 5)


def ex_lava(P, g, S, kind):
    F = P["Frame"]
    for (y, z), L, r in (((0.95, 2.95), 0.42, 0.08), ((0.6, 2.86), 0.36, 0.07), ((0.25, 2.76), 0.3, 0.06), ((-0.1, 2.66), 0.24, 0.05)):
        for s, dx in ((0, 0.0), (1, 0.35), (-1, -0.35)):
            ll = L if s == 0 else L * 0.55
            spike(F, "obsid", V((0, y, z)), V((dx, -0.45, 1)), ll, r if s == 0 else r * 0.7, 5)


EXTRAS.update({"studs": ex_studs, "crown": ex_crown, "viper": ex_viper, "glider": ex_glider, "lava": ex_lava})
EXTRA_MATS.update({
    "stud": dict(c="#DCE4EC", met=1.0, rough=0.2), "fang": dict(c="#F6F1E4", rough=0.3, coat=0.6), "tongue": dict(c="#D11A3A", rough=0.4),
    "belly": dict(c="#C9D88A", rough=0.4), "crown3": dict(c="#F2C14E", met=1.0, rough=0.2), "gem": dict(c="#FF2E88", rough=0.1, coat=1.0),
    "obsid": dict(c=["#07060A", "#2A2238"], axis="Z", rough=0.08, coat=1.0, met=0.3),
    "fabric": dict(c=["#FF6A2A", "#F4F7FA", "#F4F7FA", "#F4F7FA", "#FF6A2A"], axis="X", rough=0.55),
})

# ---------------------------------------------------------------- catalog batch 2 (4 A / 3 B / 3 C, catalog order)
BIKES = {
    "Dusty": dict(kind="MTB", style="A", rarity="Common", name="Dusty", brand=("VELTRA", "DUSTY DJ"), S=dict(hardtail=True),
                  mats={"paint": dict(c=["#8A6A45", "#C9A876", "#E3CFA4"], axis="Z", met=0.2, rough=0.35, coat=0.6), "paint2": dict(c="#6B4F33", met=0.2, rough=0.4),
                        "anod": dict(c="#E0662A", met=0.8, rough=0.3), "anod2": dict(c="#E0662A", met=0.8, rough=0.3),
                        "tire": dict(c="#4A3424", rough=0.85, noise=180), "skin": dict(c="#7A5A3A", rough=0.8, noise=180),
                        "decal": dict(c="#2A1E14", rough=0.35), "decal2": dict(c="#B9471A", rough=0.35)}),
    "Parkline": dict(kind="BMX", style="A", rarity="Common", name="Parkline", brand=("VELTRA", "PARKLINE"),
                     mats={"paint": dict(c="#F2F3F5", rough=0.3, coat=0.8), "paint2": dict(c="#F2F3F5", rough=0.3, coat=0.8),
                           "anod": dict(c="#1F6FE0", met=0.8, rough=0.28), "anod2": dict(c="#1F6FE0", met=0.8, rough=0.28), "peg": dict(c="#1F6FE0", met=0.8, rough=0.28),
                           "rim": dict(c="#1F6FE0", met=0.7, rough=0.25), "ring": dict(c="#1F6FE0", met=0.7, rough=0.3), "grip": dict(c="#1F6FE0", rough=0.75, noise=300),
                           "saddle2": dict(c="#1F6FE0", rough=0.5), "chain": dict(c="#9EA3AB", met=1.0, rough=0.3), "chain2": dict(c="#4A4E57", met=1.0, rough=0.35),
                           "skin": dict(c="#3A3B40", rough=0.8), "decal": dict(c="#16315F", rough=0.35), "decal2": dict(c="#1F6FE0", rough=0.35)}),
    "Mossback": dict(kind="MTB", style="A", rarity="Common", name="Mossback", brand=("VELTRA", "MOSSBACK TR"), S=dict(two_tone=True),
                     mats={"paint": dict(c=["#14261B", "#1F3B2A", "#2F5A3C"], axis="Z", met=0.3, rough=0.35, coat=0.7), "paint2": dict(c="#8C8A5A", rough=0.5, coat=0.3),
                           "anod": dict(c="#B8A46A", met=0.9, rough=0.3), "anod2": dict(c="#B8A46A", met=0.9, rough=0.3), "stanch": dict(c="#B8A46A", met=1.0, rough=0.2),
                           "skin": dict(c="#8C8A5A", rough=0.8, noise=180), "decal": dict(c="#E2DCB4", rough=0.35), "decal2": dict(c="#1F3B2A", rough=0.35)}),
    "Frostbite": dict(kind="MTB", style="A", rarity="Uncommon", name="Frostbite", brand=("VELTRA", "FROSTBITE"), extra="studs", S=dict(knob=1.2),
                      mats={"paint": dict(c=["#2A6E9A", "#6FC3E8", "#BFEAFA", "#F2FBFF"], axis="Z", met=0.4, rough=0.2, coat=1.0), "paint2": dict(c="#1E4E73", met=0.4, rough=0.25, coat=1.0),
                            "anod": dict(c="#D7E9F5", met=1.0, rough=0.2), "anod2": dict(c="#D7E9F5", met=1.0, rough=0.2), "stanch": dict(c="#D7E9F5", met=1.0, rough=0.15),
                            "spring": dict(c="#1E4E73", rough=0.3, coat=0.8), "tire": dict(c="#1E2A35", rough=0.85, noise=180), "skin": dict(c="#5C7A90", rough=0.8, noise=180),
                            "decal": dict(c="#0E2A40", rough=0.35), "decal2": dict(c="#1E4E73", rough=0.35)}),
    "Gummy": dict(kind="BMX", style="B", rarity="Epic", name="Gummy", brand=("RIDGEPOP", "GUMMY"),
                  mats={"paint": dict(c="#FF4FA3", rough=0.2, coat=1.0), "paint2": dict(c="#C2185B", rough=0.2, coat=1.0),
                        "anod": dict(c="#7FF0C8", rough=0.3), "anod2": dict(c="#7FF0C8", rough=0.3), "peg": dict(c="#FFE27A", rough=0.3, coat=0.6),
                        "rim": dict(c="#C2185B", rough=0.3, coat=0.6), "rim2": dict(c="#7FF0C8", rough=0.3), "spoke": dict(c="#FFE27A", rough=0.35),
                        "ring": dict(c="#7FF0C8", rough=0.3), "grip": dict(c="#7FF0C8", rough=0.7), "saddle": dict(c="#FFF0F6", rough=0.5), "saddle2": dict(c="#FF4FA3", rough=0.5),
                        "tire": dict(c="#3A1F2E", rough=0.8), "decal": dict(c="#FFFFFF", rough=0.4), "decal2": dict(c="#5A0E33", rough=0.4)}),
    "GraffitiKing": dict(kind="BMX", style="B", rarity="Epic", name="Graffiti King", brand=("KING!", "RIDGEPOP"), extra="crown", font="segoeprb.ttf",
                         mats={"paint": dict(fx="splat", base="#1B1B22", cols=["#B6FF3A", "#FF2E88", "#2EE6FF", "#FFD23F"], rough=0.35, coat=0.6),
                               "paint2": dict(fx="splat", base="#F2F2F2", cols=["#FF2E88", "#B6FF3A", "#2EE6FF", "#FFD23F"], rough=0.35, coat=0.6),
                               "anod": dict(c="#B6FF3A", rough=0.3), "anod2": dict(c="#B6FF3A", rough=0.3), "peg": dict(c="#FF2E88", rough=0.3),
                               "rim": dict(c="#1B1B22", rough=0.3), "rim2": dict(c="#B6FF3A", rough=0.3), "spoke": dict(c="#FF2E88", rough=0.35),
                               "ring": dict(c="#B6FF3A", rough=0.3), "grip": dict(c="#B6FF3A", rough=0.7), "saddle2": dict(c="#FF2E88", rough=0.5),
                               "decal": dict(c="#FFFFFF", rough=0.4), "decal2": dict(c="#B6FF3A", rough=0.4)}),
    "NeonViper": dict(kind="BMX", style="B", rarity="Epic", name="Neon Viper", brand=("RIDGEPOP", "NEON VIPER"), extra="viper",
                      mats={"paint": dict(fx="scales", c1="#0A2614", c2="#2A8A44", fs=9.0, rough=0.3, coat=0.8), "paint2": dict(fx="scales", c1="#050F08", c2="#163F22", fs=12.0, rough=0.3, coat=0.8),
                            "neon": dict(c="#7CFF4A", emit=3.0), "eye": dict(c="#050805", rough=0.2), "mouth": dict(c="#7A0F22", rough=0.5),
                            "anod": dict(c="#C8FF3A", met=0.3, rough=0.3), "anod2": dict(c="#C8FF3A", met=0.3, rough=0.3), "peg": dict(c="#0A1F12", rough=0.35),
                            "rim": dict(c="#0A1F12", rough=0.3), "rim2": dict(c="#9BE31A", rough=0.3), "spoke": dict(c="#9BE31A", rough=0.35), "ring": dict(c="#9BE31A", rough=0.3),
                            "grip": dict(c="#0A1F12", rough=0.7), "saddle2": dict(c="#9BE31A", rough=0.5), "decal": dict(c="#C8FF3A", rough=0.35), "decal2": dict(c="#FFFFFF", rough=0.35)}),
    "SkyGlider": dict(kind="MTB", style="C", rarity="Legendary", name="Sky Glider", brand=("NOVAFORGE", "SKY GLIDER"), extra="glider", S=dict(rim_neon=False, rim_line=True),
                      mats={"paint": dict(c=["#0E2440", "#1F5FA8", "#6FB8F0", "#E8F6FF"], axis="Y", diag=True, met=0.5, rough=0.15, coat=1.0),
                            "paint2": dict(c="#0E2440", met=0.5, rough=0.2, coat=1.0), "neon": dict(c="#FFB23A", emit=3.0),
                            "anod": dict(c="#FF7A2A", met=0.9, rough=0.25), "anod2": dict(c="#FF7A2A", met=0.9, rough=0.25), "stanch": dict(c="#FF7A2A", met=1.0, rough=0.2),
                            "rim": dict(c="#0E2440", met=0.6, rough=0.2), "ring": dict(c="#FF7A2A", met=1.0, rough=0.2), "crank": dict(c="#0E2440", met=0.6, rough=0.2),
                            "badge": dict(c="#FFB23A", emit=4.0), "decal": dict(c="#FFFFFF", rough=0.3), "decal2": dict(c="#FF7A2A", met=0.8, rough=0.25)}),
    "LavaCore": dict(kind="MTB", style="C", rarity="Legendary", name="Lava Core", brand=("NOVAFORGE", "LAVA CORE"), extra="lava", S=dict(rim_neon=False, rim_line=True),
                     mats={"paint": dict(fx="lava", c="#0D0B10", base="#0D0B10", crack="#FF5A0A", emit=1.0, met=0.3, rough=0.12, coat=1.0),
                           "paint2": dict(fx="lava", c="#0D0B10", base="#141018", crack="#FF5A0A", emit=1.0, met=0.3, rough=0.15, coat=1.0),
                           "neon": dict(c="#FF6A1A", emit=3.5), "anod": dict(c="#2A2630", met=1.0, rough=0.25), "anod2": dict(c="#2A2630", met=1.0, rough=0.25),
                           "stanch": dict(c="#C9542A", met=1.0, rough=0.2), "rim": dict(c="#0D0B10", met=0.6, rough=0.2), "ring": dict(c="#C9542A", met=1.0, rough=0.2),
                           "crank": dict(c="#0D0B10", met=0.6, rough=0.2), "tire": dict(c="#16141A", rough=0.85, noise=180), "carbon": dict(c="#16121A", rough=0.15, coat=1.0),
                           "badge": dict(c="#FF6A1A", emit=4.0), "decal": dict(c="#FF8A1A", emit=2.5), "decal2": dict(c="#E8E2DA", rough=0.3)}),
    "GoldenAurora": dict(kind="MTB", style="C", rarity="Legendary", name="Golden Aurora", brand=("NOVAFORGE", "AURORA"), S=dict(rim_neon=False, rim_line=True),
                         mats={"paint": dict(fx="aurora", c="#E8B84A", base="#E8B84A", met=1.0, rough=0.18, coat=1.0),
                               "paint2": dict(c="#C8962E", met=1.0, rough=0.2, coat=1.0), "neon": dict(c="#3CFFB0", emit=3.0),
                               "anod": dict(c="#F4F0E6", met=1.0, rough=0.1), "anod2": dict(c="#F4F0E6", met=1.0, rough=0.1), "stanch": dict(c="#E8B84A", met=1.0, rough=0.15),
                               "rim": dict(c="#1A1410", met=0.7, rough=0.2), "ring": dict(c="#E8B84A", met=1.0, rough=0.15), "crank": dict(c="#1A1410", met=0.7, rough=0.2),
                               "tire": dict(c="#14161A", rough=0.85, noise=180), "carbon": dict(c="#C8962E", met=1.0, rough=0.2),
                               "badge": dict(c="#3CFFB0", emit=4.0), "decal": dict(c="#3CFFB0", emit=2.5), "decal2": dict(c="#FFFFFF", rough=0.3)}),
}
B_EMIT.update({"SkyGlider": 2.2, "LavaCore": 2.4, "GoldenAurora": 2.0, "NeonViper": 2.5})
WIDE = {"SkyGlider"}


# ---------------------------------------------------------------- bake = batch 1 bake, but the Color pass runs with Metallic=0 (metal parts keep their albedo)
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
    for m in mats: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.0   # albedo of metal parts
    set_target(imgs["Color"]); run("DIFFUSE", pass_filter={"COLOR"})
    for m in mats: m.node_tree.nodes["Principled BSDF"].inputs["Metallic"].default_value = met[m.name]
    set_target(imgs["Roughness"]); run("ROUGHNESS")
    saved = {}
    for m in mats:
        N, Lk = m.node_tree.nodes, m.node_tree.links; bs = N["Principled BSDF"]; out = N["Material Output"]
        e = N.new("ShaderNodeEmission"); e.name = "TMP_E"; v = met[m.name]; e.inputs[0].default_value = (v, v, v, 1); e.inputs[1].default_value = 1.0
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
    M = bpy.data.materials.new(f"M_{bid}"); M.use_nodes = True; N = M.node_tree.nodes; Lk = M.node_tree.links; bs = N["Principled BSDF"]
    for key, inp in (("Color", "Base Color"), ("Roughness", "Roughness"), ("Metalness", "Metallic"), ("Emissive", "Emission Color")):
        t = N.new("ShaderNodeTexImage"); t.image = imgs[key]; Lk.new(t.outputs["Color"], bs.inputs[inp])
    bs.inputs["Emission Strength"].default_value = B_EMIT.get(bid, 3.0)
    for o in L:
        o.data.materials.clear(); o.data.materials.append(M)
    for m in mats: bpy.data.materials.remove(m)
    return M


# ---------------------------------------------------------------- showcase render (same rig as batch 1, wide shot for winged bikes)
def render_show(bid, root, kind):
    B = BIKES[bid]; lo, hi, rc = RARITY[B["rarity"]]
    sc = bpy.context.scene; sc["glare"] = 0.45
    world(lo, hi, 0.35, 0.6, "studio.exr"); render_setup("AgX - Medium High Contrast")
    cp = V((8.6, 6.2, 3.5)) if kind == "MTB" else V((7.4, 5.4, 3.2)); tg = V((0, 0.0, 1.75 if kind == "MTB" else 1.6)); lens = 40
    if bid in WIDE: cp = V((9.8, 7.2, 4.6)); tg = V((0, -0.45, 1.95)); lens = 36
    cyclorama("Cyc", lo, hi, (tg - cp).normalized() * V((1, 1, 0)), rough=0.45)
    o = Obj(); cyl(o, "pd", V((0, 0, 0.15)), Z, 3.3, 0.3, 64); torus(o, "pr", V((0, 0, 0.3)), Z, 3.3, 0.035, nu=64, nv=4)
    finish(o, "Podium", coll("Rig"), {"pd": mk_mat("pd", dict(c="#1B1E24", met=0.4, rough=0.35)), "pr": mk_mat("pr", dict(c=rc, emit=4.0))})
    root.location = (0, 0, 0.3)
    warm = (1.0, 0.92, 0.82); rcl = [x for x in lin(rc)[:3]]
    light("Key", "AREA", 900, (6, -3, 7.3), (0, 0, 1.6), warm, 5)
    light("Fill", "AREA", 260, (2, 8, 3.3), (0, 0, 1.6), (0.8, 0.88, 1.0), 6)
    light("Rim", "AREA", 900, (-6, -2, 4.3), (0, 0, 1.8), tuple(0.5 + 0.5 * c for c in rcl), 4)
    light("Top", "AREA", 300, (0, 0, 9.3), (0, 0, 0), (1, 1, 1), 8)
    cam(cp, tg, lens)
    os.makedirs(SHOTS_B, exist_ok=True); shot(os.path.join(SHOTS_B, f"{bid}.png"), 1400, 900)


_make1 = make


def make(bid):
    B = BIKES[bid]; base = VARIANTS[B["style"]][B["kind"]]; f0 = base["font"]
    if B.get("font"): base["font"] = B["font"]
    try: return _make1(bid)
    finally: base["font"] = f0
