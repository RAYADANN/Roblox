# Bike rider gear (36 items: Head 12, Face 8, Neck 6, Back 7, Hands 3) -> assets/models/gear/<Id>/ (fbx, blend, baked 1024 maps)
# + assets/models/gear/gear_meta.json. Catalog: docs/gear_catalog.md. Pipeline = bikes (bike_batch1: smart UV, bake Color with
# Metallic=0 / Metalness / Roughness / Emissive, one baked material) + EmissiveMask for glowing items.
# Fit = STANDARD R15 (default dynamic head: rounded cylinder r=0.578 h=1.182, eyes +0.245 over head centre; R15 attachment points
# from Studio, see Snowboard 3d_v3). Roblox AddAccessory rescales rigid accessories by a constant per body part
# (head (0.9689,0.9826,0.9689), torso (0.9716,1.0613,1.0040), Roblox axes) -> meshes are pre-divided around the attachment.
# Space: Blender 1 unit = 1 stud, Z up, FRONT = +Y (as bikes), HumanoidRootPart at origin. Roblox = (x, z, -y).
# Usage (MCP):  G = {"ROOT": r"C:\Projects\Roblox\Bike"}; exec(open(G["ROOT"] + r"\tools\blender\gear_build.py", encoding="utf-8").read(), G)
#               G["make"]("Helmet_DHRedline")   |  G["make_many"]([...])  |  G["fit_shots"]()
import bpy, bmesh, math, os, json
from mathutils.bvhtree import BVHTree
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
exec(open(os.path.join(ROOT, "tools", "blender", "bike_batch1.py"), encoding="utf-8").read(), globals())
OUTG = os.path.join(ROOT, "assets", "models", "gear")
GMETA = os.path.join(OUTG, "gear_meta.json")
SHOTS_G = os.path.join(ROOT, "docs", "reports", "3d_gear")
TEX = 1024


def box_uv(ob):
    """box projection by dominant face normal (6 groups); connected faces of one group = one island (no overlaps)"""
    bm = bmesh.new(); bm.from_mesh(ob.data)
    uvl = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal; ax = max(range(3), key=lambda i: abs(n[i])); sg = 1 if n[ax] >= 0 else -1
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        for l in f.loops:
            co = l.vert.co; l[uvl].uv = (co[a] * sg + 10.0 * (2 * ax + (sg > 0)), co[b])
    bm.to_mesh(ob.data); bm.free()


def unwrap(obs):   # PC Blender 5.1 smart_project collapses islands into thin slivers -> own box projection + pack
    L = list(obs.values()); c = ctx_view3d()
    for o in L: box_uv(o)
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active = L[0]
    with bpy.context.temp_override(**c, active_object=L[0], selected_objects=L, selected_editable_objects=L):
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(margin=0.004, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")

# ---------------------------------------------------------------- standard R15 (Blender coords, front +Y)
HEAD_C = V((0, 0, 1.586)); EYE_Z = 1.831; HEAD_R = 0.578
ATT = {"HatAttachment": V((0, 0, 2.176)), "FaceFrontAttachment": V((0, 0.581, 1.586)), "NeckAttachment": V((0, 0, 1.049)),
       "BodyBackAttachment": V((0, -0.502, -0.012)), "LeftGripAttachment": V((-1.5, 0, -1.008)), "RightGripAttachment": V((1.5, 0, -1.008))}
ATT_ROT = {"LeftGripAttachment": [-90, 0, 0], "RightGripAttachment": [-90, 0, 0]}
KH = (0.9689, 0.9826, 0.9689); KT = (0.9716, 1.0613, 1.0040)   # Roblox x, y(up), z
SLOT_ATT = {"Head": "HatAttachment", "Face": "FaceFrontAttachment", "Neck": "NeckAttachment", "Back": "BodyBackAttachment"}
SLOT_FOLDER = {"Head": "Helmets", "Face": "Goggles", "Neck": "Neck", "Back": "Backpacks", "Hands": "Gloves"}
SLOT_ACCTYPE = {"Head": "Hat", "Face": "Face", "Neck": "Neck", "Back": "Back", "Hands": "Unknown"}


def rbx(v): return [round(v[0], 4), round(v[2], 4), round(-v[1], 4)]


def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a))); return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- materials (+ procedural fx, baked later)
def gmat(name, spec):
    m = mk_mat(name, spec); fx = spec.get("fx")
    if not fx: return m
    nt = m.node_tree; N = nt.nodes; L = nt.links; bs = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord")
    def C(h): return lin(h) if isinstance(h, str) else h
    def ramp(src, stops, interp="LINEAR"):
        cr = N.new("ShaderNodeValToRGB"); cr.color_ramp.interpolation = interp; el = cr.color_ramp.elements
        el[0].position = stops[0][0]; el[0].color = C(stops[0][1]); el[1].position = stops[-1][0]; el[1].color = C(stops[-1][1])
        for pos, h in stops[1:-1]:
            e = el.new(pos); e.color = C(h)
        L.new(src, cr.inputs[0]); return cr
    def noise(scale, detail=2.0, rough=0.5):
        nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = scale; nz.inputs["Detail"].default_value = detail
        nz.inputs["Roughness"].default_value = rough; L.new(tc.outputs["Object"], nz.inputs["Vector"]); return nz
    def voronoi(scale):
        vo = N.new("ShaderNodeTexVoronoi"); vo.inputs["Scale"].default_value = scale; L.new(tc.outputs["Object"], vo.inputs["Vector"]); return vo
    def math_(op, a, b):
        mn = N.new("ShaderNodeMath"); mn.operation = op
        for k, x in enumerate((a, b)):
            if isinstance(x, (int, float)): mn.inputs[k].default_value = x
            else: L.new(x, mn.inputs[k])
        return mn.outputs[0]
    cols = spec.get("cols", [])
    if fx == "camo":
        r = ramp(noise(spec.get("s", 3.5), 2.0).outputs["Fac"],
                 [(0.0, cols[0]), (0.44, cols[1]), (0.53, cols[2]), (0.62, cols[3])], "CONSTANT")
        L.new(r.outputs[0], bs.inputs["Base Color"])
    elif fx == "checker":
        ck = N.new("ShaderNodeTexChecker"); ck.inputs["Scale"].default_value = spec.get("s", 6.0)
        ck.inputs["Color1"].default_value = C(cols[0]); ck.inputs["Color2"].default_value = C(cols[1])
        L.new(tc.outputs["Object"], ck.inputs["Vector"]); L.new(ck.outputs["Color"], bs.inputs["Base Color"])
    elif fx == "dots":
        vo = voronoi(spec.get("s", 9.0)); r = ramp(vo.outputs["Distance"], [(0.0, cols[1]), (0.16, cols[1]), (0.17, cols[0]), (1.0, cols[0])])
        L.new(r.outputs[0], bs.inputs["Base Color"])
    elif fx == "stripes":
        sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
        ax = math_("ABSOLUTE", sep.outputs[spec.get("axis", "X")], 0.0); base = spec["base"]
        stops = [(0.0, base)]
        for x0, x1, h in spec["bands"]: stops += [(x0, h), (x1, base)]
        stops.append((1.0, base))
        out = ramp(ax, stops, "CONSTANT").outputs[0]
        if "zcut" in spec:
            f = math_("LESS_THAN", sep.outputs["Z"], spec["zcut"])
            mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; L.new(f, mx.inputs[0]); L.new(out, mx.inputs[6])
            mx.inputs[7].default_value = C(spec["zcol"]); out = mx.outputs[2]
        L.new(out, bs.inputs["Base Color"])
    elif fx == "scales":
        vo = voronoi(spec.get("s", 14.0)); vo.feature = "DISTANCE_TO_EDGE"
        r = ramp(vo.outputs["Distance"], [(0.0, cols[2]), (0.05, cols[1]), (0.28, cols[0])])
        L.new(r.outputs[0], bs.inputs["Base Color"])
    elif fx == "iridium":
        sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
        mul = math_("MULTIPLY", sep.outputs[spec.get("axis", "X")], spec.get("k", 1.1)); add = math_("ADD", mul, 0.5)
        n = len(cols); r = ramp(add, [(i / (n - 1), c) for i, c in enumerate(cols)])
        L.new(r.outputs[0], bs.inputs["Base Color"])
    elif fx == "flame":
        sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
        nz = noise(spec.get("s", 3.0), 3.0, 0.55)
        a = math_("MULTIPLY", sep.outputs[spec.get("axis", "Y")], spec.get("k", 0.55))
        b = math_("MULTIPLY", sep.outputs["Z"], spec.get("kz", -0.25))
        c = math_("MULTIPLY", nz.outputs["Fac"], spec.get("d", 0.55))
        v = math_("ADD", math_("ADD", a, b), c); v = math_("ADD", v, spec.get("o", 0.22))
        base, red, ora, yel = cols
        r = ramp(v, [(0.0, base), (0.499, base), (0.5, red), (0.66, ora), (0.86, yel)])
        L.new(r.outputs[0], bs.inputs["Base Color"])
        if spec.get("emit"):
            r2 = ramp(v, [(0.0, "#000000"), (0.80, "#000000"), (0.95, yel)]); L.new(r2.outputs[0], bs.inputs["Emission Color"])
            bs.inputs["Emission Strength"].default_value = spec["emit"]
    elif fx == "galaxy":
        nz = noise(spec.get("s", 2.2), 6.0, 0.6)
        r = ramp(nz.outputs["Fac"], [(0.3, cols[0]), (0.45, cols[1]), (0.58, cols[2]), (0.72, cols[3])])
        L.new(r.outputs[0], bs.inputs["Base Color"])
        vo = voronoi(spec.get("stars", 38.0)); r2 = ramp(vo.outputs["Distance"], [(0.0, "#FFFFFF"), (0.06, "#E8F4FF"), (0.11, "#000000"), (1.0, "#000000")])
        L.new(r2.outputs[0], bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = spec.get("emit", 2.0)
    elif fx == "livery":   # team livery (Volthorn): centre bands over |x| + side slash bands over d = y*ky + z*kz + side logo decal
        sep = N.new("ShaderNodeSeparateXYZ"); L.new(tc.outputs["Object"], sep.inputs[0])
        X, Yc, Zc = sep.outputs["X"], sep.outputs["Y"], sep.outputs["Z"]
        ax = math_("ABSOLUTE", X, 0.0); base = spec["base"]
        def mix(f, a, b):
            mx = N.new("ShaderNodeMix"); mx.data_type = "RGBA"; L.new(f, mx.inputs[0])
            for k_, x in ((6, a), (7, b)):
                if isinstance(x, str): mx.inputs[k_].default_value = C(x)
                else: L.new(x, mx.inputs[k_])
            return mx.outputs[2]
        def mixf(f, a, b):   # float lerp
            return math_("ADD", a, math_("MULTIPLY", f, math_("SUBTRACT", b, a)))
        out = base; rgh = spec.get("rough", 0.5); rgh_o = None
        if spec.get("bands"):
            stops = [(0.0, base)]
            for x0, x1, h in spec["bands"]: stops += [(x0, h), (x1, base)]
            stops.append((1.0, base)); out = ramp(ax, stops, "CONSTANT").outputs[0]
            silv = [(x0, x1) for x0, x1, h in spec["bands"] if h == spec.get("silver")]
            if silv:
                ms = [(0.0, "#000000")]
                for x0, x1 in silv: ms += [(x0, "#FFFFFF"), (x1, "#000000")]
                ms.append((1.0, "#000000")); sm = ramp(ax, ms, "CONSTANT").outputs[0]
                if "ztop" in spec: sm = math_("MULTIPLY", sm, math_("GREATER_THAN", Zc, spec["ztop"]))
                rgh_o = mixf(sm, rgh, spec.get("rough_silver", 0.22))   # silver = light paint, glossier (metal maps can't bake linked Metallic)
            if "ztop" in spec:   # centre bands only on the crown
                out = mix(math_("GREATER_THAN", Zc, spec["ztop"]), base, out)
        if spec.get("slash"):
            ky, kz, side = spec.get("ky", 0.8), spec.get("kz", 0.6), spec.get("side", 0.40)
            dv = math_("ADD", math_("MULTIPLY", math_("ADD", math_("MULTIPLY", Yc, ky), math_("MULTIPLY", Zc, kz)), 0.25), 0.5)
            cs = [(0.0, base)]; ks = [(0.0, "#000000")]
            for d0, d1, h in spec["slash"]:
                cs += [(d0 * 0.25 + 0.5, h), (d1 * 0.25 + 0.5, base)]; ks += [(d0 * 0.25 + 0.5, "#FFFFFF"), (d1 * 0.25 + 0.5, "#000000")]
            cs.append((1.0, base)); ks.append((1.0, "#000000"))
            col_s = ramp(dv, cs, "CONSTANT").outputs[0]; msk = ramp(dv, ks, "CONSTANT").outputs[0]
            f = math_("MULTIPLY", msk, math_("GREATER_THAN", ax, side))
            if "zmax" in spec: f = math_("MULTIPLY", f, math_("LESS_THAN", Zc, spec["zmax"]))
            out = mix(f, out, col_s)
        if spec.get("logo"):   # decal projected along X on both sides, reads left->right from either side
            li = bpy.data.images.load(spec["logo"], check_existing=True)
            tx = N.new("ShaderNodeTexImage"); tx.image = li; tx.extension = "CLIP"; tx.interpolation = "Cubic"
            yc, zc, w, h = spec["logo_at"]
            u = math_("ADD", math_("DIVIDE", math_("MULTIPLY", math_("SIGN", X, 0.0), math_("SUBTRACT", Yc, yc)), w), 0.5)
            v = math_("ADD", math_("DIVIDE", math_("SUBTRACT", Zc, zc), h), 0.5)
            cv = N.new("ShaderNodeCombineXYZ"); L.new(u, cv.inputs[0]); L.new(v, cv.inputs[1]); L.new(cv.outputs[0], tx.inputs["Vector"])
            f = math_("MULTIPLY", tx.outputs["Alpha"], math_("GREATER_THAN", ax, spec.get("logo_side", 0.45)))
            out = mix(f, out, tx.outputs["Color"])
            if rgh_o is not None: rgh_o = mixf(f, rgh_o, 0.3)
        if isinstance(out, str): bs.inputs["Base Color"].default_value = C(out)
        else: L.new(out, bs.inputs["Base Color"])
        if rgh_o is not None: L.new(rgh_o, bs.inputs["Roughness"])
    return m


# ---------------------------------------------------------------- geometry helpers
HC = V((0, 0, 1.60)); HA, HB, HCZ, HE = 0.705, 0.725, 0.765, 0.5   # outer helmet superellipsoid (inner = -0.065 clears the R15 head)


def hpt(a, ph, r=0.0, k=(1, 1, 1)):
    """a: around (0 = front +Y, +pi/2 = +X); ph: 0 top .. pi/2 equator, > pi/2 straight down 0.75 stud/rad"""
    if ph <= math.pi / 2:
        rf = math.sin(ph) ** HE; z = HC.z + (HCZ * k[2] + r) * max(0.0, math.cos(ph)) ** HE
    else:
        rf = 1.0; z = HC.z - (ph - math.pi / 2) * 0.75
    return V(((HA * k[0] + r) * rf * math.sin(a), HC.y + (HB * k[1] + r) * rf * math.cos(a), z))


def dome_z(y, k=(1, 1, 1), r=0.0):
    rf = min(1.0, abs(y - HC.y) / (HB * k[1] + r)); ph = math.asin(rf ** (1 / HE))
    return HC.z + (HCZ * k[2] + r) * math.cos(ph) ** HE


def _deg(d): return math.radians(d)


PHB = {  # bottom edge (extended phi) per cut, by angle a
    "trail": lambda a: _deg(112 - 37 * max(0, math.cos(a)) ** 1.4 + 10 * max(0, -math.cos(a)) ** 2),
    "bmx": lambda a: _deg(106 - 31 * max(0, math.cos(a)) ** 1.4 + 8 * max(0, -math.cos(a)) ** 2),
    "enduro": lambda a: _deg(114 - 39 * max(0, math.cos(a)) ** 1.4 + 16 * max(0, -math.cos(a)) ** 2),
    "ff": lambda a: _deg(134 * (1 - sstep(0.50, 0.80, math.cos(a))) + 75 * sstep(0.50, 0.80, math.cos(a))),
    "astro": lambda a: _deg(136 * (1 - sstep(0.30, 0.66, math.cos(a))) + 64 * sstep(0.30, 0.66, math.cos(a))),
}


def shell(o, phb, matf, nu=28, nv=9, t=0.065, k=(1, 1, 1), bump=None, liner="liner", rim="rim"):
    ts = [j / nv for j in range(1, nv + 1)]
    def P(a, ph, r): return hpt(a, ph, r + (bump(a, ph) if bump else 0.0), k)
    vs, fs, ms = [], [], []
    def surf(r):
        rows = [[0] * nu for _ in ts]
        for j, t_ in enumerate(ts):
            for i in range(nu):
                a = 2 * math.pi * i / nu; rows[j][i] = len(vs); vs.append(P(a, phb(a) * t_, r))
        top = len(vs); vs.append(P(0, 0, r)); return rows, top
    O, to = surf(0.0); I, ti = surf(-t)
    for i in range(nu):
        k2 = (i + 1) % nu; am = 2 * math.pi * (i + 0.5) / nu
        fs.append([to, O[0][i], O[0][k2]]); ms.append(matf(am, phb(am) * ts[0] * 0.5, 0))
        fs.append([ti, I[0][k2], I[0][i]]); ms.append(liner)
    for j in range(nv - 1):
        for i in range(nu):
            k2 = (i + 1) % nu; am = 2 * math.pi * (i + 0.5) / nu; phm = phb(am) * (ts[j] + ts[j + 1]) / 2
            fs.append([O[j][i], O[j][k2], O[j + 1][k2], O[j + 1][i]]); ms.append(matf(am, phm, j + 1))
            fs.append([I[j][i], I[j + 1][i], I[j + 1][k2], I[j][k2]]); ms.append(liner)
    for i in range(nu):
        k2 = (i + 1) % nu; fs.append([O[-1][i], I[-1][i], I[-1][k2], O[-1][k2]]); ms.append(rim)
    o.add(vs, fs, None, True, ms)


def slab_grid(o, S, D, nu, nv, t, matf, back=None, rim=None, cu=False, smooth=True, center=False):
    """closed slab from a parametric surface S(u,v) (u,v in 0..1) offset by D(u,v)*t"""
    U = [i / nu for i in range(nu)] if cu else [i / (nu - 1) for i in range(nu)]
    W = [j / (nv - 1) for j in range(nv)]
    vs, fs, ms = [], [], []; F = [[0] * len(U) for _ in W]; B = [[0] * len(U) for _ in W]
    for j, v in enumerate(W):
        for i, u in enumerate(U):
            p = V(S(u, v)); d = V(D(u, v)).normalized() * t; off = d * 0.5 if center else V((0, 0, 0))
            F[j][i] = len(vs); vs.append(p + off); B[j][i] = len(vs); vs.append(p - d + off)
    ni = len(U); du = 0.5 / (nu if cu else nu - 1)
    for j in range(nv - 1):
        for i in range(ni if cu else ni - 1):
            k = (i + 1) % ni; key = matf(U[i] + du, (W[j] + W[j + 1]) / 2)
            fs.append([F[j][i], F[j][k], F[j + 1][k], F[j + 1][i]]); ms.append(key)
            fs.append([B[j][i], B[j + 1][i], B[j + 1][k], B[j][k]]); ms.append(back or key)
    rk = rim or back or matf(0.5, 0.5)
    for j in (0, nv - 1):
        for i in range(ni if cu else ni - 1):
            k = (i + 1) % ni; fs.append([F[j][i], B[j][i], B[j][k], F[j][k]]); ms.append(rk)
    if not cu:
        for i in (0, ni - 1):
            for j in range(nv - 1): fs.append([F[j][i], B[j][i], B[j + 1][i], F[j + 1][i]]); ms.append(rk)
    o.add(vs, fs, None, smooth, ms)


def radial(p): return V((p[0], p[1] - HC.y, 0)).normalized()


def cone(o, mat, pts, r0, n=8, k=2, hint=None, tip=0.004, mats_fn=None):
    m = len(pts); rs = [r0 + (tip - r0) * (i / (m - 1)) ** 0.9 for i in range(m)]
    sweep(o, mat, pts, rs, n, k=k, hint=hint, mats_fn=mats_fn)


def visor(o, phb, k, L=0.30, span=60, tilt=-0.04, t=0.03, mat="visor", lift=0.0, nu=11):
    def S(u, v):
        a = math.radians(-span + 2 * span * u); base = hpt(a, phb(a) * 0.975, 0.0, k) + Z * lift
        w = 1 - (2 * u - 1) ** 2 * 0.6
        return base + V((math.sin(a), math.cos(a), 0)) * (L * v * w) + Z * (tilt * v * w)
    slab_grid(o, S, lambda u, v: Z, nu, 3, t, lambda u, v: mat)


# ---------------------------------------------------------------- HEAD builders
def vent_f(a, j, nu, rows=(2, 3, 4), every=3):
    i = int((a % (2 * math.pi)) / (2 * math.pi) * nu)
    return j in rows and abs(math.sin(a)) < 0.82 and math.cos(a) > -0.75 and i % every == 1


def b_open(o, P):
    cut = P.get("cut", "trail"); phb = PHB[cut]; k = P.get("k", (1, 1.04, 1)); nv = 9; nu = 28; pat = P.get("pat")
    def matf(a, ph, j):
        p = hpt(a, ph, 0, k)
        if j == nv - 1: return "trim"
        if pat == "crown" and p.z > 2.10: return "velvet"
        if P.get("vents", True) and vent_f(a, j, nu): return "vent"
        return "shell"
    bump = None
    if cut == "enduro":
        bump = lambda a, ph: 0.035 * math.exp(-(math.sin(a) / 0.16) ** 2) * (1 if ph < math.pi / 2 else 0)
    shell(o, phb, matf, nu, nv, k=k, bump=bump)
    if P.get("visor", True):
        vz = {"trail": (0.24, 55, -0.03), "bmx": (0.16, 50, -0.06), "enduro": (0.34, 62, 0.02)}[cut]
        visor(o, phb, k, L=vz[0], span=vz[1], tilt=vz[2], mat=P.get("visor_mat", "visor"))
    return k, phb


def b_fullface(o, P):
    phb = PHB["ff"]; k = P.get("k", (1, 1.04, 1)); nv = 10; nu = 28; pat = P.get("pat")
    def matf(a, ph, j):
        p = hpt(a, ph, 0, k)
        if j == nv - 1: return "trim"
        if P.get("vents", True) and vent_f(a, j, nu, rows=(2, 3)): return "vent"
        return "shell"
    shell(o, phb, matf, nu, nv, k=k)
    # chin bar
    pts = []
    for d in range(-80, 81, 10):
        a = math.radians(d); R = 0.735 + 0.10 * math.cos(a) ** 2
        pts.append(V((R * math.sin(a), R * math.cos(a) + HC.y, 1.33 - 0.04 * math.cos(a) ** 2)))
    def cmat(i, j):
        if pat == "race" and j in (5, 6, 7) and i in (3, 12): return "acc"
        return "chin"
    sweep(o, "chin", pts, 0.07, n=12, ell=3.6, hint=Z, mats_fn=cmat)
    if P.get("grille", True):
        for dz in (-0.07, 0.0, 0.07):
            R = 0.835 + 0.065
            box(o, "vent", V((0, R, 1.29 + dz)), (0.22 - abs(dz) * 0.8, 0.03, 0.035), bev=0.012)
    if P.get("visor", True):
        visor(o, phb, k, L=0.30, span=40, tilt=0.10, mat="visor", lift=0.02)
    return k, phb


def h_mohawk(o, P):
    k, phb = b_open(o, P)
    top = []; base = []; ys = [-0.62 + 1.17 * i / 12 for i in range(13)]
    for i, y in enumerate(ys):
        zt = dome_z(y, k)
        h = 0.20 + 0.10 * math.sin(math.pi * i / 12) + (0.10 if i % 2 else 0.0)
        top.append((y + (0.05 if i % 2 else 0), zt + h)); base.append((y, zt - 0.08))
    prism(o, "crest", top + list(reversed(base)), V((0, 0, 0)), Y, Z, 0.10)


def h_neon(o, P):
    k, phb = b_open(o, P)
    c = [hpt(0, math.radians(d), 0.012, k) for d in range(70, 4, -11)] + [hpt(math.pi, math.radians(d), 0.012, k) for d in range(5, 108, 12)]
    sweep(o, "glow", c, 0.018, n=6)
    for s in (-1, 1):
        sweep(o, "glow", [hpt(s * math.radians(58), math.radians(d), 0.012, k) for d in range(22, 100, 11)], 0.016, n=6)
        sweep(o, "glow", [hpt(s * math.radians(118), math.radians(d), 0.012, k) for d in range(30, 112, 11)], 0.016, n=6)


def h_viking(o, P):
    k, phb = b_open(o, P)
    for s in (-1, 1):
        b = hpt(s * math.pi / 2, math.radians(52), -0.04, k)
        pts = [b, b + V((s * 0.22, 0.05, 0.04)), b + V((s * 0.46, 0.12, 0.22)), b + V((s * 0.58, 0.17, 0.50)), b + V((s * 0.52, 0.22, 0.76))]
        sweep(o, "horn", pts, [0.15, 0.13, 0.10, 0.06, 0.008], 10, k=3, mats_fn=lambda i, j: "horn2" if i >= 8 else "horn")
        torus(o, "acc", b + V((s * 0.07, 0.01, 0.0)), V((s, 0.1, 0.12)), 0.145, 0.03, nu=12, nv=4)
    for d in range(0, 360, 30):   # rivets along the lower band
        a = math.radians(d); p = hpt(a, PHB["trail"](a) * 0.9, 0.01, k)
        box(o, "acc", p, (0.05, 0.05, 0.05), bev=0.015)


def h_crown(o, P):
    k, phb = b_open(o, P)
    zc = 1.98; R = 0.765
    def S(u, v):
        a = 2 * math.pi * u; f = (u * 8) % 1.0; spike = 0.22 * max(0.0, 1 - abs(f - 0.5) * 2) ** 1.2
        return V((R * math.sin(a), R * math.cos(a) * 1.02, zc + (0.16 + spike) * v))
    slab_grid(o, S, lambda u, v: V((math.sin(2 * math.pi * u), math.cos(2 * math.pi * u), 0)), 64, 3, 0.04,
              lambda u, v: "acc" if v < 0.3 else "shell", back="shell", cu=True)
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8; p = V(((R + 0.02) * math.sin(a), (R + 0.02) * math.cos(a) * 1.02, zc + 0.09))
        sweep(o, "gem" if i % 2 == 0 else "gem2", [p - radial(p) * 0.03, p + radial(p) * 0.035], 0.05, n=8)
        tip = V(((R) * math.sin(2 * math.pi * (i + 0.5) / 8), R * math.cos(2 * math.pi * (i + 0.5) / 8) * 1.02, zc + 0.40))
        bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=5, radius=0.045)
        o.add_bm(bm, "shell", Matrix.Translation(tip), True)


def h_dragon(o, P):
    k, phb = b_fullface(o, dict(P, visor=False, vents=False))
    visor(o, phb, k, L=0.20, span=46, tilt=-0.07, mat="chin", lift=0.0)   # brow ridge
    for s in (-1, 1):
        b = hpt(s * math.radians(40), math.radians(38), -0.03, k)
        pts = [b, b + V((s * 0.10, -0.22, 0.12)), b + V((s * 0.18, -0.52, 0.22)), b + V((s * 0.22, -0.82, 0.18)), b + V((s * 0.20, -1.02, 0.30))]
        sweep(o, "horn", pts, [0.11, 0.09, 0.07, 0.04, 0.006], 9, k=3, mats_fn=lambda i, j: "horn2" if i >= 8 else "horn")
        e = hpt(s * math.radians(24), math.radians(68), 0.0, k)
        sweep(o, "glow", [e - radial(e) * 0.02, e + radial(e) * 0.02], 0.05, n=8, ell=0.45, hint=Z)
    for i in range(6):   # spikes along the top
        y = 0.25 - 0.17 * i; z = dome_z(y, k); h = 0.20 - 0.015 * i
        prism(o, "horn", [(y + 0.09, z - 0.05), (y - 0.10, z - 0.05), (y - 0.13, z + h)], V((0, 0, 0)), Y, Z, 0.06)
    for d in range(-40, 41, 10):   # teeth on the chin bar
        a = math.radians(d); R = 0.735 + 0.10 * math.cos(a) ** 2 + 0.01
        b = V((R * math.sin(a), R * math.cos(a), 1.33 - 0.04 * math.cos(a) ** 2 + 0.22))
        cone(o, "tooth", [b, b + V((0, -0.02, 0.07)), b + V((0, -0.03, 0.13))], 0.035, n=6, k=1)


def h_astro(o, P):
    phb = PHB["astro"]; k = (1.06, 1.08, 1.03); nv = 10; nu = 28
    def matf(a, ph, j):
        p = hpt(a, ph, 0, k)
        if j == nv - 1: return "trim"
        if abs(p.x) < 0.07 and math.cos(a) < 0.2: return "acc"
        return "shell"
    shell(o, phb, matf, nu, nv, k=k)
    def S(u, v):   # gold visor glass over the opening
        a = math.radians(-74 + 148 * u); z = 1.03 + (2.16 - 1.03) * v
        R = 0.80 + 0.06 * math.cos(a) - 0.10 * ((z - 1.56) / 0.55) ** 2
        return V((R * math.sin(a), R * math.cos(a), z))
    slab_grid(o, S, lambda u, v: V((math.sin(math.radians(-74 + 148 * u)), math.cos(math.radians(-74 + 148 * u)), 0)), 12, 6, 0.03,
              lambda u, v: "glass", rim="trim")
    torus(o, "trim", V((0, 0, 1.02)), Z, 0.76, 0.05, nu=24, nv=6, sx=1.0)
    for s in (-1, 1):
        p = hpt(s * math.pi / 2, math.radians(78), 0.0, k)
        cyl(o, "trim", p + radial(p) * 0.03, radial(p), 0.11, 0.06, n=12)
        cyl(o, "glow", p + radial(p) * 0.065, radial(p), 0.07, 0.02, n=12)
    b = hpt(math.radians(-140), math.radians(40), -0.01, k)
    sweep(o, "trim", [b, b + V((0.0, -0.05, 0.42))], 0.018, n=6)
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=6, radius=0.05)
    o.add_bm(bm, "glow2", Matrix.Translation(b + V((0, -0.05, 0.46))), True)


# ---------------------------------------------------------------- FACE builders
GZ = EYE_Z; GR = 0.585


def gpt(u, w, d, ang=0.95): a = u * ang; R = GR + d; return V((R * math.sin(a), R * math.cos(a), GZ + w))


def goutline(hh=0.165, n=28, e=4.0, nose=0.06, su=1.0, sw=1.0):
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n; c, s = math.cos(t), math.sin(t)
        u = math.copysign(abs(c) ** (2 / e), c) * su; w = hh * math.copysign(abs(s) ** (2 / e), s) * sw
        if w < 0: w += nose * max(0.0, 1 - abs(u) / 0.32) * sw
        pts.append((u, w))
    return pts


def b_goggles(o, P):
    ang = P.get("ang", 0.95); hh = P.get("hh", 0.165)
    ol = goutline(hh); il = goutline(hh, su=0.82, sw=0.70)
    R = lambda pl, d: [gpt(u, w, d, ang) for u, w in pl]
    rings = [R(ol, 0.02), R(ol, 0.13), R(il, 0.13), R(il, 0.10), R(ol, 0.02)]
    loft(o, "frame", rings, caps=False, smooth=True, mats_fn=lambda i, j: "foam" if i == 3 else "frame")
    def S(u, v):
        uu = (2 * u - 1) * 0.85; ww = (2 * v - 1) * hh * 0.76
        if ww < 0: ww += 0.06 * max(0.0, 1 - abs(uu) / 0.32) * 0.7
        return gpt(uu, ww, 0.105, ang)
    slab_grid(o, S, lambda u, v: V((math.sin((2 * u - 1) * 0.85 * ang), math.cos((2 * u - 1) * 0.85 * ang), 0)), 12, 5, 0.02,
              lambda u, v: "lens", back="lens")
    a0 = math.degrees(ang) - 4
    pts = [V((0.607 * math.sin(math.radians(d)), 0.607 * math.cos(math.radians(d)), GZ)) for d in [a0 + (360 - 2 * a0) * i / 16 for i in range(17)]]
    sweep(o, "strap", pts, 0.016, n=6, ell=6.0, hint=Z, caps=True)
    if P.get("neon"):
        c = R(ol, 0.135); sweep(o, "glow", c + [c[0]], 0.016, n=6)


def b_buff(o, P):
    def zt(a): return 1.64 + 0.07 * max(0.0, math.cos(a))
    def S(u, v):
        a = 2 * math.pi * u; z = 0.97 + (zt(a) - 0.97) * v
        nose = 0.06 * max(0.0, math.cos(a)) ** 6 * math.exp(-((z - 1.62) / 0.10) ** 2)
        Rr = 0.605 + 0.05 * (1 - v) ** 2 + nose + 0.010 * math.sin(7 * a) * (1 - v)
        return V((Rr * math.sin(a), Rr * math.cos(a), z))
    slab_grid(o, S, lambda u, v: V((math.sin(2 * math.pi * u), math.cos(2 * math.pi * u), 0)), 28, 7, 0.03,
              lambda u, v: "main", back="main2", cu=True)


def face_R(a, z, P):
    R = 0.635 + 0.10 * math.exp(-(a / 0.17) ** 2) * math.exp(-((z - 1.66) / 0.11) ** 2)
    R += 0.05 * math.exp(-((z - 1.97) / 0.05) ** 2) * math.exp(-(a / 0.9) ** 2)
    for s in (-1, 1): R -= 0.035 * math.exp(-((a - s * 0.33) / 0.14) ** 2 - ((z - 1.83) / 0.075) ** 2)
    R += 0.03 * math.exp(-((abs(a) - 0.62) / 0.2) ** 2 - ((z - 1.55) / 0.1) ** 2)
    R -= 0.05 * max(0.0, (1.25 - z) / 0.25) ** 2 * (abs(a) / 1.3)
    return R


def mask_amax(z):
    return math.radians(78 - 30 * sstep(1.45, 1.02, z) - 16 * sstep(1.98, 2.12, z))


def b_mask(o, P):
    kind = P["mask"]
    def az(u, v):
        z = 1.02 + (2.12 - 1.02) * v; return (2 * u - 1) * mask_amax(z), z
    def S(u, v):
        a, z = az(u, v); R = face_R(a, z, P)
        if kind == "skull":
            for s_ in (-1, 1): R -= 0.03 * math.exp(-((a - s_ * 0.33) / 0.15) ** 2 - ((z - 1.83) / 0.09) ** 2)
        return V((R * math.sin(a), R * math.cos(a), z))
    def matf(u, v):
        a, z = az(u, v)
        if any(((a - s * 0.33) / 0.16) ** 2 + ((z - 1.83) / 0.09) ** 2 < 1.0 for s in (-1, 1)): return "dark"
        if kind == "skull":
            if abs(a) < 0.10 * (1 - (z - 1.56) / 0.16) and 1.56 < z < 1.72: return "dark"
            if 1.17 < z < 1.31 and abs(a) < 0.50: return "dark"
        if kind == "oni":
            if 1.12 < z < 1.30 and abs(a) < 0.45: return "dark"
            if 1.90 < z < 2.00 and abs(a) < 0.75: return "acc"
        return "main"
    slab_grid(o, S, lambda u, v: V((math.sin(az(u, v)[0]), math.cos(az(u, v)[0]), 0)), 28, 20, 0.03, matf, back="main2", rim="main2")
    for s in (-1, 1):
        a = s * 0.33; Rr = face_R(a, 1.83, P) - (0.03 if kind == "skull" else 0.0); p = V((Rr * math.sin(a), Rr * math.cos(a), 1.83)); n = radial(p)
        if kind == "skull":
            sweep(o, "glow", [p - n * 0.02, p + n * 0.012], 0.06, n=10, ell=0.85, hint=Z)
        if kind == "oni":
            sweep(o, "acc", [p - n * 0.01, p + n * 0.02], 0.045, n=10, ell=0.6, hint=Z)
            hb = V((math.sin(s * 0.28) * 0.66, math.cos(s * 0.28) * 0.66, 2.02))
            cone(o, "horn", [hb, hb + V((s * 0.05, 0.03, 0.12)), hb + V((s * 0.11, 0.0, 0.26))], 0.07, n=8, k=2)
            fb = V((math.sin(s * 0.22) * 0.66, math.cos(s * 0.22) * 0.66 + 0.01, 1.15))
            cone(o, "tooth", [fb, fb + V((0, 0.02, 0.08)), fb + V((0, 0.01, 0.15))], 0.035, n=6, k=1)
    if kind == "skull":
        for i in range(-4, 5):
            a = i * 0.105; Rr = face_R(a, 1.24, P) + 0.012; p = V((Rr * math.sin(a), Rr * math.cos(a), 1.24))
            box(o, "main", p, (0.07, 0.03, 0.12), M=Matrix.Rotation(-a, 4, "Z"), bev=0.015)


def b_visor(o, P):
    def S(u, v):
        a = math.radians(-82 + 164 * u); z = 1.735 + 0.20 * v; R = 0.63 + 0.03 * math.cos(a)
        return V((R * math.sin(a), R * math.cos(a), z))
    slab_grid(o, S, lambda u, v: V((math.sin(math.radians(-82 + 164 * u)), math.cos(math.radians(-82 + 164 * u)), 0)), 18, 4, 0.025,
              lambda u, v: "glass", back="glass", rim="frame")
    for z in (1.735, 1.935):
        sweep(o, "frame", [V(((0.645 + 0.03 * math.cos(math.radians(d))) * math.sin(math.radians(d)),
                              (0.645 + 0.03 * math.cos(math.radians(d))) * math.cos(math.radians(d)), z)) for d in range(-84, 85, 12)], 0.018, n=6)
    for s in (-1, 1):
        p = V((s * 0.635, 0.06, 1.835)); cyl(o, "frame", p, X, 0.10, 0.07, n=14)
        torus(o, "glow", p + V((s * 0.037, 0, 0)), X, 0.07, 0.012, nu=14, nv=4)
    sweep(o, "frame", [V((0.607 * math.sin(math.radians(d)), 0.607 * math.cos(math.radians(d)), 1.835)) for d in range(88, 273, 15)], 0.014, n=6, ell=4.0, hint=Z)


# ---------------------------------------------------------------- NECK builders
def b_bandana(o, P):
    def S(u, v):
        a = 2 * math.pi * u; z = 0.98 + 0.19 * v; Rr = 0.635 + 0.02 * (1 - v) + 0.008 * math.sin(9 * a)
        return V((Rr * math.sin(a), Rr * math.cos(a), z))
    slab_grid(o, S, lambda u, v: V((math.sin(2 * math.pi * u), math.cos(2 * math.pi * u), 0)), 28, 3, 0.03,
              lambda u, v: "main", back="main2", cu=True)
    tip = V((0.0, 0.60, 0.40))
    def T(u, v):
        a = math.radians(-58 + 116 * u); top = V((0.66 * math.sin(a), 0.66 * math.cos(a), 1.03))
        p = top.lerp(tip, v); p.y = max(p.y, 0.535 + 0.03 * v) + 0.012 * math.sin(6 * u * math.pi) * v
        p.z += 0.03 * math.sin(u * math.pi) * (1 - v)
        return p
    slab_grid(o, T, lambda u, v: Y, 11, 6, 0.025, lambda u, v: "main", back="main2")
    box(o, "main", V((0, -0.67, 1.06)), (0.16, 0.10, 0.14), bev=0.04)
    for s in (-1, 1):
        prism(o, "main", [(0.0, 0.0), (0.06, 0.0), (s * 0.12 + 0.06, -0.30), (s * 0.12, -0.28)], V((s * 0.03, -0.68, 1.04)), X, Z, 0.025)


def b_brace(o, P):
    def S(u, v):
        a = 2 * math.pi * u; Rr = 0.64 + (0.84 - 0.64) * v; z = 1.08 + 0.21 * (1 - v) ** 1.6
        return V((Rr * math.sin(a), Rr * math.cos(a), z))
    def matf(u, v):
        a = 2 * math.pi * u
        if v < 0.25: return "pad"
        if P.get("pat") == "split" and abs(math.sin(a)) < 0.25: return "acc"
        if P.get("pat") == "seg" and int(u * 28) % 4 == 0: return "acc"
        return "main"
    slab_grid(o, S, lambda u, v: Z, 28, 5, 0.07, matf, back="main2", rim="main2", cu=True)
    def plate(ys, z0, z1, w0, w1):
        sg = 1 if ys > 0 else -1
        def Q(u, v):
            z = z0 + (z1 - z0) * v; w = w0 + (w1 - w0) * v; return V(((2 * u - 1) * w, ys + sg * 0.02 * math.sin(math.pi * u), z))
        slab_grid(o, Q, lambda u, v: V((0, sg, 0)), 5, 4, 0.05, lambda u, v: "acc" if v > 0.75 else "main", back="main2")
    plate(0.56, 1.10, 0.55, 0.30, 0.18)
    plate(-0.56, 1.10, 0.30, 0.28, 0.16)
    if P.get("glow"):
        torus(o, "glow", V((0, 0, 1.235)), Z, 0.715, 0.014, nu=36, nv=4)
        for ys in (0.575, -0.575): box(o, "glow", V((0, ys, 0.80)), (0.04, 0.012, 0.40))
        for s in (-1, 1):
            box(o, "acc", V((s * 0.62, 0, 1.16)), (0.28, 0.42, 0.10), bev=0.03)


# ---------------------------------------------------------------- BACK builders
def pack_body(o, mat, cy=-0.70, z0=-0.25, z1=0.85, hw=0.40, hd=0.15, n=16, mats_fn=None):
    rings = []
    for t, s, sd in ((0.0, 0.86, 0.8), (0.06, 0.97, 0.95), (0.25, 1.0, 1.0), (0.75, 1.0, 1.0), (0.93, 0.92, 0.9), (1.0, 0.70, 0.6)):
        z = z0 + (z1 - z0) * t
        rings.append([V((x * s, cy + y * sd, z)) for x, y in rrect(hw, hd, n, 4.0)])
    loft(o, mat, rings, caps=True, smooth=True, mats_fn=mats_fn)


def rrect(hw, hd, n=16, e=4.0):
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a)
        pts.append((hw * math.copysign(abs(c) ** (2 / e), c), hd * math.copysign(abs(s) ** (2 / e), s)))
    return pts


def straps(o, mat, top_y=-0.56, chest=True):
    for s in (-1, 1):
        pts = [V((s * 0.30, top_y, 0.80)), V((s * 0.56, -0.40, 1.08)), V((s * 0.62, 0.0, 1.11)), V((s * 0.58, 0.47, 0.99)),
               V((s * 0.50, 0.555, 0.60)), V((s * 0.48, 0.555, 0.15)), V((s * 0.86, 0.38, -0.02)), V((s * 0.985, 0.0, 0.02)), V((s * 0.88, -0.50, 0.02)), V((s * 0.36, -0.58, 0.0))]
        sweep(o, mat, pts, 0.02, n=6, ell=4.0, k=2, hint=X)
    if chest:
        box(o, mat, V((0, 0.57, 0.62)), (0.98, 0.035, 0.07)); box(o, "acc", V((0, 0.585, 0.62)), (0.14, 0.04, 0.11), bev=0.02)


def k_hydro(o, P):
    pro = P.get("pro")
    hw, hd, z1 = (0.45, 0.19, 0.95) if pro else (0.38, 0.13, 0.80)
    def pm(i, j):
        if P.get("refl") and i == 2 and j in (3, 4, 5): return "acc"
        return "main"
    pack_body(o, "main", cy=-0.52 - hd, z0=-0.30, z1=z1, hw=hw, hd=hd, mats_fn=pm)
    if pro:
        pack_body(o, "main2", cy=-0.52 - 2 * hd - 0.07, z0=-0.20, z1=0.40, hw=0.32, hd=0.08)
        for z in (0.10, 0.62): box(o, "acc", V((0, -0.52 - 2 * hd - 0.005, z)), (0.62, 0.02, 0.05))
    else:
        box(o, "acc", V((0, -0.52 - 2 * hd - 0.005, 0.55)), (0.40, 0.02, 0.05))
    straps(o, "strap", chest=pro)
    hose = [V((0.22, -0.60, z1 - 0.05)), V((0.50, -0.42, 1.13)), V((0.60, 0.0, 1.155)), V((0.56, 0.47, 1.03)), V((0.47, 0.60, 0.70))]
    sweep(o, "hose", hose, 0.028, n=6, k=2)
    cyl(o, "acc", V((0.47, 0.605, 0.66)), Z, 0.04, 0.09, n=8)


def k_turbo(o, P):
    pack_body(o, "main", cy=-0.67, z0=-0.20, z1=0.85, hw=0.38, hd=0.15)
    straps(o, "strap", chest=False)
    c = V((0, -1.02, 0.42))
    torus(o, "acc", c, Y, 0.58, 0.05, nu=32, nv=6)
    torus(o, "acc", c + V((0, 0.06, 0)), Y, 0.58, 0.03, nu=32, nv=4)
    cyl(o, "metal", c, Y, 0.11, 0.16, n=12)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2; d = V((math.cos(a), 0, math.sin(a)))
        sweep(o, "metal", [c + d * 0.08, c + d * 0.62], 0.018, n=5)
        a2 = i * math.pi / 2 + 0.2; d2 = V((math.cos(a2), 0, math.sin(a2)))
        M = rot_from(d2, V((0, 1, 0)).cross(d2) * 0.8 + V((0, 1, 0)) * 0.6)
        box(o, "blade", c + d2 * 0.32 + V((0, -0.02, 0)), (0.46, 0.13, 0.025), M=M, bev=0.01)
    sweep(o, "metal", [V((0, -0.82, 0.42)), c], 0.05, n=8)


def k_rocket(o, P):
    box(o, "metal", V((0, -0.60, 0.35)), (0.52, 0.12, 0.90), bev=0.04)
    straps(o, "strap", top_y=-0.60, chest=False)
    rc = V((0, -0.92, 0.0))
    zs = [-0.30, -0.22, 0.10, 0.70, 0.92, 1.08, 1.17]; rs = [0.20, 0.25, 0.25, 0.25, 0.18, 0.08, 0.01]
    sweep(o, "main", [rc + V((0, 0, z)) for z in zs], rs, n=14, k=1,
          mats_fn=lambda i, j: "acc" if i in (1, 4) else ("main2" if i == 5 else "main"))
    for d in (-60, 60, 180):
        a = math.radians(d); ax = V((math.sin(a), -math.cos(a), 0))
        prism(o, "acc", [(0.20, -0.30), (0.52, -0.42), (0.50, -0.20), (0.22, 0.10)], rc, ax, Z, 0.04)
    sweep(o, "metal", [rc + V((0, 0, -0.30)), rc + V((0, 0, -0.38)), rc + V((0, 0, -0.48))], [0.13, 0.15, 0.19], n=14, caps=False)
    cyl(o, "glow", rc + V((0, 0, -0.44)), Z, 0.16, 0.04, n=14)
    cone(o, "glow2", [rc + V((0, 0, -0.46)), rc + V((0, 0, -0.62)), rc + V((0, 0, -0.80))], 0.14, n=10, k=1)


def k_twin(o, P):
    box(o, "main2", V((0, -0.63, 0.35)), (0.44, 0.16, 1.05), bev=0.05)
    straps(o, "strap", top_y=-0.62, chest=True)
    for s in (-1, 1):
        c = V((s * 0.36, -0.95, 0.0))
        zs = [-0.20, -0.10, 0.05, 0.65, 0.85, 0.95]; rs = [0.17, 0.21, 0.22, 0.22, 0.19, 0.12]
        sweep(o, "main", [c + V((0, 0, z)) for z in zs], rs, n=16, mats_fn=lambda i, j: "acc" if i in (1, 3) else "main")
        torus(o, "metal", c + V((0, 0, 0.95)), Z, 0.15, 0.03, nu=16, nv=4)
        sweep(o, "metal", [c + V((0, 0, -0.20)), c + V((0, 0, -0.32)), c + V((0, 0, -0.40))], [0.16, 0.18, 0.21], n=16, caps=False)
        torus(o, "glow", c + V((0, 0, -0.38)), Z, 0.19, 0.025, nu=16, nv=4)
        cyl(o, "glow2", c + V((0, 0, -0.36)), Z, 0.17, 0.03, n=16)
        prism(o, "acc", [(0.0, 0.0), (0.30, -0.18), (0.30, 0.05), (0.0, 0.40)], c + V((s * 0.20, 0, 0.30)), V((s, 0, 0)), Z, 0.04)
    sweep(o, "metal", [V((-0.36, -0.95, 0.45)), V((0.36, -0.95, 0.45))], 0.05, n=8)


def k_angel(o, P):
    pack_body(o, "main", cy=-0.66, z0=0.05, z1=0.85, hw=0.30, hd=0.13)
    straps(o, "strap", top_y=-0.60, chest=False)
    sweep(o, "glow", [V((0, -0.795, 0.48)), V((0, -0.82, 0.48))], 0.07, n=10)
    for s in (-1, 1):
        arm = [V((s * 0.22, -0.84, 0.72)), V((s * 0.62, -0.95, 1.22)), V((s * 1.05, -1.02, 1.42)), V((s * 1.48, -1.08, 1.30))]
        sweep(o, "acc", arm, [0.06, 0.055, 0.045, 0.02], n=8, k=3)
        pts = spline(arm, 3)
        nf = 9
        for kf in range(nf):
            t = kf / (nf - 1); base = pts[min(len(pts) - 1, int(t * (len(pts) - 1)))]
            d = V((s * (0.15 + 0.75 * t), -0.08, -(1.0 - 0.45 * t))).normalized()
            ay = d.cross(V((0, -1, 0))).normalized() * s
            Lf = 0.75 + 0.55 * t
            out = [(0.0, -0.06), (Lf * 0.3, -0.13), (Lf * 0.8, -0.10), (Lf, 0.0), (Lf * 0.8, 0.09), (Lf * 0.3, 0.12), (0.0, 0.06)]
            prism(o, "feather" if kf % 2 == 0 else "feather2", out, base + V((0, -0.03 - 0.012 * kf, -0.02)), d, ay, 0.035)
            prism(o, "acc", [(Lf * 0.6, -0.04), (Lf * 0.99, 0.0), (Lf * 0.6, 0.04)], base + V((0, -0.055 - 0.012 * kf, -0.02)), d, ay, 0.015)
        for kf in range(6):   # coverts along the arm
            t = kf / 5; base = pts[min(len(pts) - 1, int(t * (len(pts) - 1)))]
            d = V((s * (0.25 + 0.5 * t), -0.05, -0.9)).normalized(); ay = d.cross(V((0, -1, 0))).normalized() * s
            Lf = 0.42 + 0.12 * t
            prism(o, "feather2", [(0.0, -0.08), (Lf * 0.5, -0.12), (Lf, 0.0), (Lf * 0.5, 0.12), (0.0, 0.08)], base + V((0, -0.16, 0.0)), d, ay, 0.04)


def k_dragon(o, P):
    pack_body(o, "main", cy=-0.64, z0=0.05, z1=0.85, hw=0.30, hd=0.12)
    straps(o, "strap", top_y=-0.58, chest=False)
    for s in (-1, 1):
        r0 = V((s * 0.24, -0.76, 0.70)); el = V((s * 0.82, -0.98, 1.30)); wr = V((s * 1.32, -1.04, 1.12))
        tips = [V((s * 1.78, -1.08, 0.58)), V((s * 1.58, -1.06, 0.06)), V((s * 1.06, -0.96, -0.18)), V((s * 0.55, -0.84, 0.02))]
        sweep(o, "bone", [r0, el, wr], [0.07, 0.06, 0.05], n=8)
        cone(o, "horn", [wr, wr + V((s * 0.06, -0.01, 0.12)), wr + V((s * 0.04, -0.02, 0.24))], 0.05, n=6, k=1)
        for t in tips[:3]: sweep(o, "bone", [wr, (wr + t) / 2 + V((0, -0.02, 0.0)), t], [0.04, 0.03, 0.012], n=6)
        mem = [(el, wr, tips[0]), (r0, el, tips[0]), (r0, tips[0], tips[1]), (r0, tips[1], tips[2]), (r0, tips[2], tips[3])]
        for A, B, Cc in mem:
            nrm = (B - A).cross(Cc - A).normalized()
            def S(u, v, A=A, B=B, Cc=Cc):
                p = A + (B - A) * u * (1 - v) + (Cc - A) * u * v
                return p + V((0, -0.06 * math.sin(math.pi * u) * math.sin(math.pi * v), 0))
            slab_grid(o, S, lambda u, v, nrm=nrm: nrm, 5, 4, 0.02, lambda u, v: "membrane", back="membrane", center=True)
        for t in tips[:3]:
            sweep(o, "glow", [(wr * 0.7 + t * 0.3) + V((0, -0.035, 0)), (wr * 0.25 + t * 0.75) + V((0, -0.035, 0))], 0.012, n=4)
        sweep(o, "glow", [(r0 + el) / 2 + V((0, -0.05, -0.05)), (el + tips[0]) / 2 + V((0, -0.05, -0.2))], 0.012, n=4)


# ---------------------------------------------------------------- HANDS
def glove(o, P, s):
    cx = s * 1.5
    def ring(z, hw, hd): return [V((cx + x, y, z)) for x, y in rrect(hw, hd, 16, 8.0)]
    rings = [ring(-1.05, 0.47, 0.49), ring(-1.035, 0.545, 0.565), ring(-0.95, 0.56, 0.58), ring(-0.86, 0.565, 0.585),
             ring(-0.76, 0.565, 0.585), ring(-0.70, 0.565, 0.585)]
    pts16 = rrect(1, 1, 16, 8.0)
    def gm(i, j):
        x, y = pts16[j]
        if i <= 2 and abs(x) > 0.85 and any(abs(y - q) < 0.13 for q in (-0.5, 0.0, 0.5)): return "seam"
        return "main"
    loft(o, "main", rings, caps=True, smooth=True, mats_fn=gm)
    cuff = [ring(-0.72, 0.585, 0.605), ring(-0.67, 0.595, 0.615), ring(-0.54, 0.595, 0.615), ring(-0.50, 0.58, 0.60)]
    loft(o, "cuff", cuff, caps=True, smooth=True)
    box(o, "acc", V((cx + s * 0.60, 0.0, -0.61)), (0.04, 0.42, 0.10), bev=0.015)
    box(o, "pad", V((cx + s * 0.575, 0.0, -0.83)), (0.07, 0.86, 0.13), bev=0.03)
    box(o, "main", V((cx - s * 0.20, 0.61, -0.86)), (0.22, 0.12, 0.30), bev=0.05)
    if P.get("neon"):
        for y in (-0.36, -0.12, 0.12, 0.36):
            sweep(o, "glow", [V((cx + s * 0.575, y, -1.02)), V((cx + s * 0.58, y, -0.90))], 0.014, n=4)
        box(o, "glow", V((cx, 0.0, -0.60)), (1.20, 1.24, 0.02))
    if P.get("claw"):
        for q in (-0.36, -0.12, 0.12, 0.36):
            b = V((cx + s * 0.22, q, -1.04))
            cone(o, "claw", [b, b + V((s * 0.03, 0.03 + q * 0.06, -0.17)), b + V((s * 0.01, 0.11 + q * 0.1, -0.34))], 0.08, n=8, k=2)
        for kz, z in enumerate((-0.92, -0.80, -0.68)):
            box(o, "acc", V((cx + s * 0.585, 0, z)), (0.06, 0.95 - kz * 0.1, 0.13), bev=0.03)
        sweep(o, "glow", [V((cx + s * 0.61, 0, -0.80)), V((cx + s * 0.68, 0, -0.80))], 0.09, n=10, ell=1.4, hint=Z)


def b_gloves(o_l, o_r, P):
    glove(o_l, P, -1); glove(o_r, P, 1)


# ---------------------------------------------------------------- catalog (geometry + materials)
DK = dict(c="#1C1E24", rough=0.55); LINER = dict(c="#22242A", rough=0.9, noise=200)
ITEMS = {
    # ---- Head
    "Helmet_TrailRookie": dict(slot="Head", name="Trail Rookie", rarity="Common", b="open", cut="trail",
        mats=dict(shell=dict(c="#C9CDD3", rough=0.45, coat=0.3, fx="stripes", base="#C9CDD3", bands=[(0.13, 0.22, "#F2F3F5")]), acc=dict(c="#F2F3F5", rough=0.4), vent=DK, trim=dict(c="#2A2D33", rough=0.6),
                  liner=LINER, rim=dict(c="#2A2D33", rough=0.6), visor=dict(c="#2A2D33", rough=0.5))),
    "Helmet_BMXClassic": dict(slot="Head", name="BMX Classic", rarity="Common", b="open", cut="bmx", vents=False,
        mats=dict(shell=dict(c="#1F5FD6", rough=0.18, coat=0.8, fx="stripes", base="#1F5FD6", bands=[(0.0, 0.10, "#F4F6F8"), (0.13, 0.16, "#F4F6F8")]), acc=dict(c="#F4F6F8", rough=0.25, coat=0.6), vent=DK, trim=dict(c="#15171C", rough=0.5),
                  liner=LINER, rim=dict(c="#15171C", rough=0.5), visor=dict(c="#15171C", rough=0.35))),
    "Helmet_Enduro": dict(slot="Head", name="Ridge Enduro", rarity="Uncommon", b="open", cut="enduro",
        mats=dict(shell=dict(c="#55603F", rough=0.75, fx="stripes", base="#55603F", bands=[(0.0, 0.05, "#F06A1D"), (0.30, 0.34, "#2B2F25")]), acc=dict(c="#F06A1D", rough=0.5), vent=DK, trim=dict(c="#F06A1D", rough=0.5),
                  liner=LINER, rim=dict(c="#1C1E24", rough=0.6), visor=dict(c="#2B2F25", rough=0.6))),
    "Helmet_DHRedline": dict(slot="Head", name="Redline DH", rarity="Rare", b="ff", pat="race",
        mats=dict(shell=dict(c="#F3F4F6", rough=0.2, coat=0.8, fx="stripes", base="#F3F4F6", bands=[(0.0, 0.085, "#D7192A"), (0.19, 0.25, "#D7192A")],
                             zcut=-0.80, zcol="#16181D"), acc=dict(c="#D7192A", rough=0.2, coat=0.8), acc2=dict(c="#16181D", rough=0.3, coat=0.6),
                  chin=dict(c="#16181D", rough=0.3, coat=0.6), vent=dict(c="#0D0E11", rough=0.7), trim=dict(c="#D7192A", rough=0.3),
                  liner=LINER, rim=dict(c="#16181D", rough=0.5), visor=dict(c="#16181D", rough=0.3, coat=0.5))),
    "Helmet_DHInferno": dict(slot="Head", name="Inferno DH", rarity="Epic", b="ff", emit=2.2,
        mats=dict(shell=dict(c="#0E0F12", rough=0.15, coat=1.0, fx="flame", cols=["#0E0F12", "#B3160F", "#FF5A12", "#FFD23A"], emit=1.0, k=0.62, kz=-0.10, o=0.02, d=0.6, s=3.4),
                  chin=dict(c="#0E0F12", rough=0.15, coat=1.0, fx="flame", cols=["#0E0F12", "#B3160F", "#FF5A12", "#FFD23A"], emit=1.0, k=0.62, kz=-0.10, o=0.02, d=0.6, s=3.4),
                  vent=dict(c="#0A0A0C", rough=0.7), trim=dict(c="#FF5A12", rough=0.3), liner=LINER, rim=dict(c="#0E0F12", rough=0.5),
                  visor=dict(c="#0E0F12", rough=0.2, coat=0.8))),
    "Helmet_DHGalaxy": dict(slot="Head", name="Galaxy DH", rarity="Legendary", b="ff", emit=3.0,
        mats=dict(shell=dict(c="#1A1240", rough=0.18, coat=1.0, fx="galaxy", cols=["#0B0A2A", "#3A1C7A", "#B13CC9", "#2A6BFF"], emit=2.5),
                  chin=dict(c="#1A1240", rough=0.18, coat=1.0, fx="galaxy", cols=["#0B0A2A", "#3A1C7A", "#B13CC9", "#2A6BFF"], emit=2.5),
                  vent=dict(c="#07061A", rough=0.6), trim=dict(c="#45F3FF", emit=4.0), liner=LINER, rim=dict(c="#45F3FF", emit=4.0),
                  visor=dict(c="#0B0A2A", rough=0.2, coat=0.8))),
    # Volthorn = own fictional energy-drink team (Daniil 14.11: "like Red Bull" palette, no real marks): navy matte + silver, red/yellow
    "Helmet_DHVolthorn": dict(slot="Head", name="Volthorn DH", rarity="Epic", b="ff",
        mats=dict(shell=dict(c="#1B2547", rough=0.55, fx="livery", base="#1B2547", silver="#C9CFD8",
                             bands=[(0.0, 0.075, "#C9CFD8"), (0.075, 0.10, "#D7192A"), (0.12, 0.14, "#FFCD1E")],
                             slash=[(-0.84, -0.78, "#FFCD1E"), (-0.74, -0.56, "#D7192A"), (-0.52, -0.48, "#C9CFD8")], ky=0.8, kz=0.6, side=0.40,
                             logo=os.path.join(ROOT, "tools", "blender", "tex", "volthorn_logo.png"), logo_at=(0.0, -0.40, 0.72, 0.18)),
                  chin=dict(c="#1B2547", rough=0.55, fx="livery", base="#1B2547", slash=[(0.02, 0.16, "#D7192A"), (0.20, 0.25, "#FFCD1E")], ky=0.8, kz=0.6, side=-1.0),
                  vent=dict(c="#B9BFC9", met=1.0, rough=0.28), trim=dict(c="#D7192A", rough=0.35, coat=0.5), liner=LINER,
                  rim=dict(c="#141B33", rough=0.6), visor=dict(c="#1B2547", rough=0.3, coat=0.6))),
    "Helmet_Mohawk": dict(slot="Head", name="Punk Mohawk", rarity="Common", b="mohawk", cut="bmx", vents=False, visor=False,
        mats=dict(shell=dict(c="#17181C", rough=0.25, coat=0.6), vent=DK, trim=dict(c="#C8CDD4", met=1.0, rough=0.3), liner=LINER,
                  rim=dict(c="#17181C", rough=0.5), crest=dict(c=["#FF2E88", "#FF2E88", "#FF2E88", "#FFE14A"], axis="Z", rough=0.6, noise=120))),
    "Helmet_NeonPulse": dict(slot="Head", name="Neon Pulse", rarity="Uncommon", b="neon", cut="trail", emit=3.0,
        mats=dict(shell=dict(c="#101216", rough=0.12, coat=1.0), vent=dict(c="#08090B", rough=0.7), trim=dict(c="#101216", rough=0.4), liner=LINER,
                  rim=dict(c="#101216", rough=0.4), visor=dict(c="#101216", rough=0.2, coat=0.8), glow=dict(c="#33F6FF", emit=4.0))),
    "Helmet_Viking": dict(slot="Head", name="Viking Horns", rarity="Rare", b="viking", cut="trail", vents=False, visor=False,
        mats=dict(shell=dict(c="#5B6068", met=1.0, rough=0.45, noise=60, fx="stripes", base="#5B6068", bands=[(0.0, 0.07, "#B87A35")]), acc=dict(c="#B87A35", met=1.0, rough=0.35), trim=dict(c="#B87A35", met=1.0, rough=0.35),
                  liner=dict(c="#4A3424", rough=0.9, noise=200), rim=dict(c="#4A3424", rough=0.9),
                  horn=dict(c="#E9DDC2", rough=0.55), horn2=dict(c="#3A2E24", rough=0.45))),
    "Helmet_Dragon": dict(slot="Head", name="Dragon Skull", rarity="Epic", b="dragon", emit=3.0,
        mats=dict(shell=dict(c="#1F6B3A", rough=0.35, coat=0.4, fx="scales", cols=["#5FD27A", "#1F6B3A", "#0C2A17"], s=16),
                  chin=dict(c="#123D22", rough=0.35, fx="scales", cols=["#3E9B57", "#174D2A", "#08200F"], s=16), vent=DK, trim=dict(c="#0C2A17", rough=0.5),
                  liner=LINER, rim=dict(c="#0C2A17", rough=0.5), horn=dict(c="#E2D3B0", rough=0.5), horn2=dict(c="#2A2018", rough=0.4),
                  tooth=dict(c="#F2EDE0", rough=0.4), glow=dict(c="#FFB21F", emit=5.0))),
    "Helmet_Astro": dict(slot="Head", name="Astro Dome", rarity="Legendary", b="astro", emit=3.0,
        mats=dict(shell=dict(c="#F1F2F5", rough=0.3, coat=0.6), acc=dict(c="#E2582A", rough=0.4), trim=dict(c="#9AA2AE", met=1.0, rough=0.25),
                  liner=LINER, rim=dict(c="#9AA2AE", met=1.0, rough=0.25), glass=dict(c=["#7A4A10", "#F5C04A", "#FFE9A8"], axis="Z", met=1.0, rough=0.06),
                  glow=dict(c="#45F3FF", emit=4.0), glow2=dict(c="#FF3B5C", emit=5.0))),
    "Helmet_Crown": dict(slot="Head", name="Royal Crown", rarity="Legendary", b="crown", cut="bmx", pat="crown", vents=False, visor=False, emit=3.0,
        mats=dict(shell=dict(c="#E7B43A", met=1.0, rough=0.22), velvet=dict(c="#7A0F25", rough=0.9, noise=300), acc=dict(c="#C79424", met=1.0, rough=0.3),
                  trim=dict(c="#C79424", met=1.0, rough=0.3), liner=dict(c="#5A0B1B", rough=0.9), rim=dict(c="#C79424", met=1.0, rough=0.3),
                  gem=dict(c="#FF2A4F", rough=0.1, emit=3.5), gem2=dict(c="#2E7BFF", rough=0.1, emit=3.5))),
    # ---- Face
    "Goggles_MXClear": dict(slot="Face", name="Clear MX Goggles", rarity="Common", b="goggles",
        mats=dict(frame=dict(c="#F2F3F5", rough=0.35), foam=dict(c="#2A2C31", rough=0.95, noise=300), lens=dict(c="#A9D8F2", rough=0.05, coat=1.0),
                  strap=dict(c="#1E5FD6", rough=0.6, noise=200))),
    "Goggles_MXAmber": dict(slot="Face", name="Amber MX Goggles", rarity="Common", b="goggles",
        mats=dict(frame=dict(c="#17181C", rough=0.35), foam=dict(c="#2A2C31", rough=0.95, noise=300), lens=dict(c="#F0A12A", rough=0.05, coat=1.0),
                  strap=dict(c="#17181C", rough=0.6, noise=200))),
    "Buff_Camo": dict(slot="Face", name="Camo Buff", rarity="Uncommon", b="buff",
        mats=dict(main=dict(c="#4C5A33", rough=0.85, noise=250, fx="camo", cols=["#2F3A22", "#4C5A33", "#7A6B45", "#1E2418"], s=4.0),
                  main2=dict(c="#2F3A22", rough=0.9))),
    "Goggles_Iridium": dict(slot="Face", name="Iridium Goggles", rarity="Rare", b="goggles",
        mats=dict(frame=dict(c="#C9162B", rough=0.3, coat=0.6), foam=dict(c="#2A2C31", rough=0.95, noise=300),
                  lens=dict(c="#8040FF", met=1.0, rough=0.06, fx="iridium", cols=["#FF3B30", "#FF9F0A", "#FFE14A", "#30D158", "#40C8FF", "#5E5CE6", "#BF5AF2"], k=1.4),
                  strap=dict(c="#C9162B", rough=0.6, noise=200))),
    "Mask_Skull": dict(slot="Face", name="Skull Mask", rarity="Epic", b="mask", mask="skull", emit=3.5,
        mats=dict(main=dict(c=["#B8AE96", "#EDE6D4", "#F5F0E2"], axis="Z", rough=0.55), main2=dict(c="#9C927B", rough=0.6), dark=dict(c="#141316", rough=0.8),
                  glow=dict(c="#FF2A2A", emit=5.0))),
    "Goggles_Plasma": dict(slot="Face", name="Plasma Goggles", rarity="Legendary", b="goggles", ang=1.05, hh=0.20, neon=True, emit=3.0,
        mats=dict(frame=dict(c="#121318", rough=0.25, coat=0.8), foam=dict(c="#2A2C31", rough=0.95, noise=300),
                  lens=dict(c="#40C8FF", met=1.0, rough=0.05, fx="iridium", cols=["#FF2EDB", "#8A3CFF", "#2EC8FF", "#2EFFC8"], k=1.2),
                  strap=dict(c="#121318", rough=0.6, noise=200), glow=dict(c="#FF2EDB", emit=4.0))),
    "Mask_Oni": dict(slot="Face", name="Oni Mask", rarity="Rare", b="mask", mask="oni",
        mats=dict(main=dict(c=["#7A0A12", "#C8161F", "#E0262C"], axis="Z", rough=0.35, coat=0.6), main2=dict(c="#3A0508", rough=0.6), dark=dict(c="#120A0A", rough=0.8),
                  acc=dict(c="#E2B23F", met=1.0, rough=0.3), horn=dict(c="#E9DDC2", rough=0.45), tooth=dict(c="#F5F1E6", rough=0.35))),
    "Visor_Holo": dict(slot="Face", name="Holo Visor", rarity="Epic", b="visor", emit=2.5,
        mats=dict(glass=dict(c="#1A7C9E", rough=0.05, coat=1.0, emit=1.2, ec="#38E8FF"), frame=dict(c="#1A1C22", met=0.7, rough=0.3), glow=dict(c="#38E8FF", emit=4.0))),
    # ---- Neck
    "Bandana_Red": dict(slot="Neck", name="Red Bandana", rarity="Common", b="bandana",
        mats=dict(main=dict(c="#B3121E", rough=0.85, noise=300, fx="dots", cols=["#B3121E", "#F4EEE6"], s=11), main2=dict(c="#8E0E18", rough=0.9))),
    "Brace_Pro": dict(slot="Neck", name="Pro Neck Brace", rarity="Uncommon", b="brace", pat="split",
        mats=dict(main=dict(c="#1A1C21", rough=0.35, coat=0.4), main2=dict(c="#111216", rough=0.6), acc=dict(c="#F06A1D", rough=0.35, coat=0.4),
                  pad=dict(c="#3A3D45", rough=0.95, noise=250))),
    "Brace_Gold": dict(slot="Neck", name="VIP Gold Brace", rarity="Rare", b="brace", pat="split",
        mats=dict(main=dict(c="#E2AE3A", met=1.0, rough=0.25), main2=dict(c="#141518", rough=0.5, carbon=True), acc=dict(c="#141518", rough=0.4, carbon=True),
                  pad=dict(c="#2A2B30", rough=0.95, noise=250))),
    "Bandana_Checker": dict(slot="Neck", name="Checker Bandana", rarity="Common", b="bandana",
        mats=dict(main=dict(c="#E9E9EC", rough=0.85, noise=300, fx="checker", cols=["#111215", "#EDEDF0"], s=9), main2=dict(c="#2A2B2F", rough=0.9))),
    "Bandana_Flame": dict(slot="Neck", name="Flame Bandana", rarity="Uncommon", b="bandana",
        mats=dict(main=dict(c="#111215", rough=0.85, noise=300, fx="flame", cols=["#111215", "#C2180F", "#FF6A12", "#FFD23A"], axis="Z", k=-0.9, kz=0.0, o=0.10, d=0.6, s=4.0),
                  main2=dict(c="#111215", rough=0.9))),
    "Brace_Mecha": dict(slot="Neck", name="Mecha Collar", rarity="Epic", b="brace", pat="seg", glow=True, emit=3.0,
        mats=dict(main=dict(c="#C9CED6", met=0.8, rough=0.3), main2=dict(c="#2A2D34", met=0.6, rough=0.4), acc=dict(c="#3C4250", met=0.7, rough=0.35),
                  pad=dict(c="#2A2D34", rough=0.8), glow=dict(c="#38E8FF", emit=4.0))),
    # ---- Back
    "Hydro_Basic": dict(slot="Back", name="Hydro Pack", rarity="Common", b="hydro", lens=44,
        mats=dict(main=dict(c="#2E3138", rough=0.75, noise=250), main2=dict(c="#22252B", rough=0.8), acc=dict(c="#2FB5E8", rough=0.5),
                  strap=dict(c="#1B1D22", rough=0.8, noise=300), hose=dict(c="#3A3F48", rough=0.4))),
    "Hydro_Pro": dict(slot="Back", name="Trail Hydro Pro", rarity="Uncommon", b="hydro", pro=True, refl=True, lens=44,
        mats=dict(main=dict(c="#C2401C", rough=0.7, noise=250), main2=dict(c="#2A2D33", rough=0.75, noise=250), acc=dict(c="#DDE3EA", met=0.6, rough=0.2),
                  strap=dict(c="#1B1D22", rough=0.8, noise=300), hose=dict(c="#3A3F48", rough=0.4))),
    "Pack_Turbo": dict(slot="Back", name="Turbo Fan", rarity="Rare", b="turbo", lens=42,
        mats=dict(main=dict(c="#2A6BDF", rough=0.4, coat=0.5), strap=dict(c="#1B1D22", rough=0.8, noise=300), acc=dict(c="#FFC233", rough=0.35),
                  metal=dict(c="#B9BEC7", met=1.0, rough=0.25), blade=dict(c="#E9EDF2", met=0.4, rough=0.3))),
    "Wings_Angel": dict(slot="Back", name="Angel Wings", rarity="Epic", b="angel", emit=3.0, lens=30,
        mats=dict(main=dict(c="#F2EEE6", rough=0.6), strap=dict(c="#C9A24A", met=1.0, rough=0.3), feather=dict(c=["#D9D6CF", "#FFFFFF"], axis="Z", rough=0.6),
                  feather2=dict(c="#ECE8E0", rough=0.65), acc=dict(c="#F2C14E", met=1.0, rough=0.25), glow=dict(c="#FFE7A0", emit=5.0))),
    "Pack_Rocket": dict(slot="Back", name="Rocket Pack", rarity="Rare", b="rocket", emit=3.5, lens=44,
        mats=dict(main=dict(c="#F2F3F5", rough=0.3, coat=0.6), main2=dict(c="#D7192A", rough=0.3, coat=0.6), acc=dict(c="#D7192A", rough=0.3, coat=0.6),
                  metal=dict(c="#8E949E", met=1.0, rough=0.3), strap=dict(c="#1B1D22", rough=0.8, noise=300),
                  glow=dict(c="#FF8A1F", emit=5.0), glow2=dict(c=["#FF3A0A", "#FFB21F", "#FFF1B0"], axis="Z", emit=4.0, ec="#FF8A1F"))),
    "Wings_Dragon": dict(slot="Back", name="Dragon Wings", rarity="Epic", b="dragonw", emit=3.0, lens=30,
        mats=dict(main=dict(c="#3A0E12", rough=0.4, fx="scales", cols=["#B3262E", "#5A1218", "#1E0507"], s=16), strap=dict(c="#1B1D22", rough=0.8, noise=300),
                  bone=dict(c="#2A1A16", rough=0.45), horn=dict(c="#E2D3B0", rough=0.5), membrane=dict(c=["#3A0A0E", "#8A1A20"], axis="Z", rough=0.55),
                  glow=dict(c="#FF6A1F", emit=4.0))),
    "Jetpack_Twin": dict(slot="Back", name="Twin Turbine", rarity="Legendary", b="twin", emit=3.5, lens=44,
        mats=dict(main=dict(c="#DDE2EA", met=1.0, rough=0.12), main2=dict(c="#2A2D34", met=0.6, rough=0.35), acc=dict(c="#F06A1D", rough=0.3, coat=0.7),
                  metal=dict(c="#5A5F69", met=1.0, rough=0.3), strap=dict(c="#1B1D22", rough=0.8, noise=300),
                  glow=dict(c="#38E8FF", emit=5.0), glow2=dict(c="#9AF6FF", emit=4.0))),
    # ---- Hands
    "Gloves_Trail": dict(slot="Hands", name="Trail Gloves", rarity="Common", b="gloves",
        mats=dict(main=dict(c="#5A606B", rough=0.8, noise=300), seam=dict(c="#2A2D33", rough=0.8), cuff=dict(c="#1B1D22", rough=0.8, noise=300),
                  acc=dict(c="#2FB5E8", rough=0.5), pad=dict(c="#1B1D22", rough=0.6))),
    "Gloves_Neon": dict(slot="Hands", name="Neon Gloves", rarity="Uncommon", b="gloves", neon=True, emit=2.5,
        mats=dict(main=dict(c="#121318", rough=0.7, noise=300), seam=dict(c="#08090B", rough=0.8), cuff=dict(c="#121318", rough=0.8, noise=300),
                  acc=dict(c="#9BFF3A", emit=3.0), pad=dict(c="#1E2026", rough=0.5), glow=dict(c="#9BFF3A", emit=4.0))),
    "Gloves_Volthorn": dict(slot="Hands", name="Volthorn Gloves", rarity="Rare", b="gloves",
        mats=dict(main=dict(c="#1B2547", rough=0.6, noise=300), seam=dict(c="#C9CFD8", rough=0.4), cuff=dict(c="#D7192A", rough=0.5, noise=300),
                  acc=dict(c="#FFCD1E", rough=0.4), pad=dict(c="#C9CFD8", rough=0.35, coat=0.4))),
    "Gloves_Claw": dict(slot="Hands", name="Dragon Claws", rarity="Legendary", b="gloves", claw=True, emit=3.5,
        mats=dict(main=dict(c="#2A1846", rough=0.4, fx="scales", cols=["#7A4FD6", "#3A2070", "#140A26"], s=18), seam=dict(c="#140A26", rough=0.6),
                  cuff=dict(c="#C79424", met=1.0, rough=0.3), acc=dict(c="#3A2070", met=0.6, rough=0.3), pad=dict(c="#140A26", rough=0.5),
                  claw=dict(c=["#0E0D10", "#3A3346", "#D9D2E6"], axis="Z", rough=0.15, coat=1.0), glow=dict(c="#C04BFF", emit=5.0))),
}
BUILD = {"open": b_open, "ff": b_fullface, "mohawk": h_mohawk, "neon": h_neon, "viking": h_viking, "crown": h_crown, "dragon": h_dragon,
         "astro": h_astro, "goggles": b_goggles, "buff": b_buff, "mask": b_mask, "visor": b_visor, "bandana": b_bandana, "brace": b_brace,
         "hydro": k_hydro, "turbo": k_turbo, "rocket": k_rocket, "twin": k_twin, "angel": k_angel, "dragonw": k_dragon}
BUDGET_G = {"Head": 3000, "Face": 3000, "Neck": 3000, "Back": 3000, "Hands": 3000}


# ---------------------------------------------------------------- mannequin (standard R15, blocky body + default head)
R15 = {"UpperTorso": ((0, 0.2, 0), (1.943, 1.698, 1.004)), "LowerTorso": ((0, -0.8, 0), (1.991, 0.401, 1.004)),
       "LeftUpperArm": ((-1.5, 0.369, 0), (1.0, 1.242, 1.0)), "RightUpperArm": ((1.5, 0.369, 0), (1.0, 1.242, 1.0)),
       "LeftLowerArm": ((-1.5, -0.224, 0), (1.0, 1.118, 1.0)), "RightLowerArm": ((1.5, -0.224, 0), (1.0, 1.118, 1.0)),
       "LeftHand": ((-1.5, -0.85, 0), (0.984, 0.316, 1.028)), "RightHand": ((1.5, -0.85, 0), (0.984, 0.316, 1.028)),
       "LeftUpperLeg": ((-0.5, -1.421, 0), (0.993, 1.363, 0.973)), "RightUpperLeg": ((0.5, -1.421, 0), (0.993, 1.363, 0.973)),
       "LeftLowerLeg": ((-0.5, -2.201, 0), (0.993, 1.301, 0.973)), "RightLowerLeg": ((0.5, -2.201, 0), (0.993, 1.301, 0.973)),
       "LeftFoot": ((-0.5, -2.85, 0), (1.009, 0.312, 1.001)), "RightFoot": ((0.5, -2.85, 0), (1.009, 0.312, 1.001))}


def mannequin(off=V((0, 0, 0)), name="MQ"):
    col = coll(name)
    mb = mk_mat("MQ_body", dict(c="#AEB6C2", rough=0.7))
    for nm, (p, s) in R15.items():
        e = 0.04 if any(k in nm for k in ("Lower", "Hand", "Foot")) else 0.01
        o = Obj(); box(o, "body", V((p[0], -p[2], p[1])) + off, (s[0] - e, s[2] - e, s[1] - 0.01))
        ob = finish(o, name + "_" + nm, col, {"body": mb}); ob["mq"] = 1
    o = Obj(); rings = []
    for z, r in ((-0.591, 0.46), (-0.55, 0.555), (-0.45, HEAD_R), (0.45, HEAD_R), (0.55, 0.555), (0.591, 0.46)):
        rings.append([V((r * math.cos(a), r * math.sin(a), HEAD_C.z + z)) + off for a in [2 * math.pi * i / 32 for i in range(32)]])
    loft(o, "head", rings, caps=True, smooth=True)
    for s in (-1, 1):
        box(o, "eye", V((s * 0.17, 0.575, EYE_Z)) + off, (0.085, 0.02, 0.16), bev=0.02)
    box(o, "eye", V((0, 0.575, 1.40)) + off, (0.20, 0.02, 0.03))
    head = finish(o, name + "_Head", col, {"head": mk_mat("MQ_head", dict(c="#C3CAD4", rough=0.6)), "eye": mk_mat("MQ_eye", dict(c="#1E2533", rough=0.4))})
    head["mq"] = 1
    return col, head


# ---------------------------------------------------------------- build / bake / export
def prescale(o, att_name, slot):
    if slot in ("Head", "Face"): k = KH
    elif slot in ("Neck", "Back"): k = KT
    else: return None
    a = ATT[att_name]; s = V((1 / k[0], 1 / k[2], 1 / k[1]))
    o.v = [a + V(((p.x - a.x) * s.x, (p.y - a.y) * s.y, (p.z - a.z) * s.z)) for p in o.v]
    return [round(1 / k[0], 4), round(1 / k[1], 4), round(1 / k[2], 4)]


def build_item(iid):
    P = ITEMS[iid]; slot = P["slot"]; col = coll("Gear_" + iid)
    mats = {k: gmat(f"{iid}_{k}", v) for k, v in P["mats"].items()}
    obs = {}; pres = None
    if slot == "Hands":
        oL, oR = Obj(), Obj(); b_gloves(oL, oR, P)
        for side, o, att in (("Left", oL, "LeftGripAttachment"), ("Right", oR, "RightGripAttachment")):
            obs[side] = finish(o, f"{iid}_{side}", col, mats, origin=ATT[att]); obs[side]["att"] = att
    else:
        o = Obj(); BUILD[P["b"]](o, P); att = SLOT_ATT[slot]; pres = prescale(o, att, slot)
        obs["Handle"] = finish(o, iid, col, mats, origin=ATT[att]); obs["Handle"]["att"] = att
    used = set(m.name for ob in obs.values() for m in ob.data.materials if m)
    for k, m in mats.items():
        if m.name not in used: bpy.data.materials.remove(m)
    return obs, pres


def head_poke(ob):
    """rays from the head axis to the R15 head surface: count head points outside the helmet's inner surface"""
    dg = bpy.context.evaluated_depsgraph_get(); bvh = BVHTree.FromObject(ob, dg); mw = ob.matrix_world; inv = mw.inverted()
    bad = 0; tot = 0
    for z, r in ((0.45, HEAD_R), (0.55, 0.555), (0.591, 0.46), (0.30, HEAD_R), (0.15, HEAD_R)):
        for i in range(24):
            a = 2 * math.pi * i / 24; tgt = V((r * math.cos(a), r * math.sin(a), HEAD_C.z + z))
            if math.sin(a) > 0.55 and z < 0.40: continue   # face opening
            org = V((0, 0, HEAD_C.z + z * 0.5)); d = (tgt - org); L = d.length
            loc, nrm, idx, dist = bvh.ray_cast(inv @ org, (inv.to_3x3() @ d).normalized(), L)
            tot += 1
            if loc is not None: bad += 1
    return bad, tot


def emissive_mask(iid, folder):
    import numpy as np
    im = bpy.data.images.get(f"{iid}_Emissive")
    if not im: return None
    w, h = im.size; a = np.empty(w * h * 4, dtype=np.float32); im.pixels.foreach_get(a); a = a.reshape(-1, 4)
    v = a[:, :3].max(axis=1); mx = float(v.max())
    if mx < 0.02: return None
    g = np.clip(v / mx, 0, 1); out = np.ones((w * h, 4), dtype=np.float32); out[:, 0] = g; out[:, 1] = g; out[:, 2] = g
    m = bpy.data.images.get(f"{iid}_EmissiveMask")
    if m: bpy.data.images.remove(m)
    m = bpy.data.images.new(f"{iid}_EmissiveMask", w, h, alpha=False); m.colorspace_settings.name = "Non-Color"
    m.pixels.foreach_set(out.ravel()); m.filepath_raw = os.path.join(folder, f"{iid}_EmissiveMask.png"); m.file_format = "PNG"; m.save()
    return f"{iid}/{iid}_EmissiveMask.png"


def export_item(iid, obs, folder):
    L = list(obs.values())
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active = L[0]
    with bpy.context.temp_override(**ctx_view3d(), selected_objects=L, active_object=L[0]):
        bpy.ops.export_scene.fbx(filepath=os.path.join(folder, iid + ".fbx"), use_selection=True, object_types={"MESH"},
                                 apply_scale_options="FBX_SCALE_UNITS", axis_forward="Z", axis_up="Y", mesh_smooth_type="FACE",
                                 path_mode="COPY", embed_textures=True, bake_space_transform=False, use_triangles=True)


def part_meta(ob):
    att = ob["att"]; a = ATT[att]
    pts = [ob.matrix_world @ v.co for v in ob.data.vertices]
    mn = V((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))); mx = V((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    c = (mn + mx) / 2; rel = rbx(c - a)
    return dict(mesh=ob.name, tris=tris(ob), attachment=att, attachment_pos_from_HRP_rbx=rbx(a),
                handle_center_from_attachment_rbx=rel, size_rbx=[round(mx.x - mn.x, 4), round(mx.z - mn.z, 4), round(mx.y - mn.y, 4)],
                attachment_in_handle=dict(pos=[-x for x in rel], rot_deg=ATT_ROT.get(att, [0, 0, 0])))


def load_meta():
    if os.path.exists(GMETA):
        with open(GMETA, encoding="utf-8") as f: return json.load(f)
    return {}


def write_meta(iid, obs, pres, tex, chk):
    P = ITEMS[iid]; meta = load_meta()
    meta[iid] = dict(name=P["name"], slot=P["slot"], folder=SLOT_FOLDER[P["slot"]], accessory_type=SLOT_ACCTYPE[P["slot"]], rarity=P["rarity"],
                     parts={k: part_meta(o) for k, o in obs.items()}, rotation_deg=[0, 0, 0], scale=1.0,
                     prescale_baked_in_rbx=pres, textures=tex, emissive_strength=P.get("emit", 0.0) if tex.get("EmissiveMask") else 0.0,
                     tris_total=sum(tris(o) for o in obs.values()), check=chk)
    with open(GMETA, "w", encoding="utf-8") as f: json.dump(meta, f, indent=1, ensure_ascii=False)


CAMS = {"Head": (V((2.5, 3.9, 2.55)), V((0, 0.02, 1.70)), 58), "Face": (V((1.5, 4.4, 2.15)), V((0, 0.1, 1.70)), 72),
        "Neck": (V((2.2, 4.2, 1.95)), V((0, 0.12, 1.10)), 55), "Back": (V((2.7, -4.6, 1.9)), V((0, -0.5, 0.45)), 40),
        "Hands": (V((3.9, 3.4, -0.45)), V((1.42, 0.05, -0.88)), 50)}


def render_tile(iid, obs, path, size=600):
    P = ITEMS[iid]; lo, hi, rc = RARITY[P["rarity"]]; sc = bpy.context.scene; sc["glare"] = 0.5
    world(lo, hi, 0.35, 0.6, "studio.exr"); render_setup("AgX - Medium High Contrast")
    cp, tg, lens = CAMS[P["slot"]]; lens = P.get("lens", lens)
    cyclorama("Cyc", lo, hi, (tg - cp).normalized() * V((1, 1, 0)), rough=0.45)
    warm = (1.0, 0.92, 0.82); rcl = [x for x in lin(rc)[:3]]; back = P["slot"] == "Back"
    sgn = -1 if back else 1
    light("Key", "AREA", 500, (4.5, sgn * 3.5, 5.5), tg, warm, 4)
    light("Fill", "AREA", 160, (-4, sgn * 4.5, 2.5), tg, (0.8, 0.88, 1.0), 5)
    light("Rim", "AREA", 600, (-3.5, -sgn * 4.0, 3.5), tg, tuple(0.5 + 0.5 * c for c in rcl), 3)
    cyc = bpy.data.objects.get("Cyc")
    if cyc: cyc.location.z = -3.01
    cam(cp, tg, lens); shot(path, size, size)


def make(iid, render=True):
    reset(); bpy.context.scene.unit_settings.scale_length = 1.0
    folder = os.path.join(OUTG, iid); os.makedirs(folder, exist_ok=True); os.makedirs(SHOTS_G, exist_ok=True)
    mannequin()
    obs, pres = build_item(iid)
    chk = {}
    t = sum(tris(o) for o in obs.values()); lim = 4000 if ITEMS[iid].get("b") in ("ff", "dragon", "astro") else 3000
    chk["tris_ok"] = t <= lim
    if ITEMS[iid]["slot"] == "Head":
        bad, tot = head_poke(obs["Handle"]); chk["head_poke"] = f"{bad}/{tot}"
    unwrap(obs); M = bake(iid, obs, folder)
    M.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = ITEMS[iid].get("emit", 0.0) or 0.0
    tex = {k: f"{iid}/{iid}_{k}.png" for k in ("Color", "Metalness", "Roughness", "Emissive")}
    em = emissive_mask(iid, folder)
    if em: tex["EmissiveMask"] = em
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(folder, iid + ".blend"))
    export_item(iid, obs, folder)
    write_meta(iid, obs, pres, tex, chk)
    if render: render_tile(iid, obs, os.path.join(SHOTS_G, f"{iid}.png"))
    return dict(id=iid, tris=t, **chk, glow=bool(em))


def make_many(ids):
    out = []
    for i in ids:
        try: out.append(make(i))
        except Exception as e:
            import traceback; out.append(dict(id=i, err=traceback.format_exc()[-900:]))
    return out


# ---------------------------------------------------------------- fit shots (FBX round trip on the standard R15)
FIT_SETS = [["Helmet_DHRedline", "Goggles_MXClear", "Brace_Pro", "Hydro_Pro", "Gloves_Trail"],
            ["Helmet_Enduro", "Buff_Camo", "Bandana_Red", "Hydro_Basic", "Gloves_Neon"],
            ["Helmet_Dragon", "Goggles_Plasma", "Brace_Mecha", "Wings_Dragon", "Gloves_Claw"],
            ["Helmet_Crown", "Mask_Oni", "Bandana_Flame", "Jetpack_Twin", "Gloves_Trail"]]


def fit_shots():
    reset(); sc = bpy.context.scene
    for n, ids in enumerate(FIT_SETS):
        off = V(((n - 1.5) * 4.6, 0, 0)); mannequin(off, f"MQ{n}")
        for iid in ids:
            fp = os.path.join(OUTG, iid, iid + ".fbx")
            if not os.path.exists(fp): continue
            before = set(bpy.data.objects)
            bpy.ops.import_scene.fbx(filepath=fp, axis_forward="Z", axis_up="Y")
            for ob in set(bpy.data.objects) - before:
                ob.location = ob.location + off
                for m in ob.data.materials if ob.type == "MESH" else []:
                    bs = m.node_tree.nodes.get("Principled BSDF")
                    if bs and ITEMS[iid].get("emit") and bs.inputs["Emission Color"].is_linked: bs.inputs["Emission Strength"].default_value = ITEMS[iid]["emit"]
    sc["glare"] = 0.45; world("#1A1E26", "#55606E", 0.35, 0.6, "studio.exr"); render_setup("AgX - Medium High Contrast")
    for side, cp, tg in (("front", V((3.0, 15.5, 2.6)), V((0, 0, 0.2))), ("back", V((-3.0, -15.5, 2.6)), V((0, 0, 0.2)))):
        cyclorama("Cyc", "#1A1E26", "#55606E", (tg - cp).normalized() * V((1, 1, 0)), rough=0.45).location.z = -3.01
        sg = 1 if side == "front" else -1
        light("Key", "AREA", 2500, (6, sg * 8, 9), tg, (1.0, 0.93, 0.85), 8)
        light("Fill", "AREA", 900, (-8, sg * 7, 4), tg, (0.8, 0.88, 1.0), 8)
        light("Rim", "AREA", 1500, (0, -sg * 8, 6), tg, (0.85, 0.9, 1.0), 6)
        cam(cp, tg, 40); shot(os.path.join(SHOTS_G, f"fit_{side}.png"), 1800, 800)
    # close-up of heads (front) for fit
    cam(V((2.2, 9.0, 2.3)), V((0, 0, 1.75)), 50); light("Key", "AREA", 1800, (5, 8, 6), V((0, 0, 1.7)), (1, 0.93, 0.85), 6)
    cyclorama("Cyc", "#1A1E26", "#55606E", V((0, -1, 0)), rough=0.45).location.z = -3.01; shot(os.path.join(SHOTS_G, "fit_heads.png"), 1800, 600)
    return "ok"
