# Bike kit: dirt/wood ramps + BMX/MTB bikes, Blender 5.x -> FBX (1 unit = 1 stud).
# Usage inside Blender (MCP / Python console):
#   ROOT = r"C:\Projects\Roblox\Bike"; exec(open(ROOT + r"\tools\blender\bike_kit_build.py").read())
#   new_scene(); make_atlas(); build_all(); setup_render(); render_all(); export_all(); save_blends()
# Axes: Blender Z up, FRONT = +Y (ramp launch direction / bike nose).
# Export axis_forward="Z", axis_up="Y" (lesson from Snowboard 3d_import.md: with "-Z" Roblox showed the model
#   rotated 180 deg). Expected Roblox mapping: (x, y, z)_blender -> (x, z, -y)_roblox, front = LookVector (-Z).
# Origin of every asset root: ramps = bottom centre of footprint, bikes = ground point midway between axles.
# Bike parts have origins on their rotation points (axles, steering axis, bottom bracket, pedal spindles).
# Empties do NOT survive Roblox FBX import -> all points are also written to <set>_meta.json in Roblox coords.
# One shared texture kit_palette.png (32 colour columns, vertical gradient dark bottom -> light top).
import bpy, bmesh, math, os, json
from mathutils import Vector, Matrix, Euler

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Bike")
MODELS = os.path.join(ROOT, "assets", "models")
OUT = {"ramps": os.path.join(MODELS, "ramps"), "bikes": os.path.join(MODELS, "bikes")}
SHOTS = os.path.join(ROOT, "docs", "reports", "3d_ramps_bikes")
ATLAS = os.path.join(MODELS, "kit_palette.png")

PAL = [  # key, bottom, top (sRGB)
    ("dirt_top", "#8E6A47", "#B88E62"), ("dirt", "#7A5A3C", "#A47C53"), ("dirt_side", "#5E432C", "#8A6545"),
    ("dirt_dk", "#3F2D1E", "#5A412B"), ("dirt_track", "#84613F", "#AA8258"), ("grass", "#3E5A26", "#6B8C3A"),
    ("wood", "#8C5E34", "#C08A55"), ("wood_b", "#74492A", "#A06F42"), ("wood_lt", "#A47448", "#D2A06B"),
    ("wood_dk", "#4A3020", "#6A4630"), ("metal", "#8E95A4", "#C9CED8"), ("metal_dk", "#2E323A", "#4A4F5B"),
    ("rubber", "#1B1C20", "#2A2C33"), ("tire_wall", "#3A332C", "#4E463D"), ("teal", "#138E94", "#2FC4C4"),
    ("orange", "#D9601A", "#FF8A33"), ("purple", "#5B36B8", "#8A62EE"), ("gold", "#B7862A", "#E8B850"),
    ("coal", "#1F2228", "#30343C"), ("white", "#D9DDE4", "#F6F7FA"), ("grey", "#8D93A0", "#B9BEC9"),
    ("red", "#B83232", "#E65252"), ("skin", "#C99A6E", "#E2B78C"),
]
CI = {k: i for i, (k, _, _) in enumerate(PAL)}
NCOL = 32
SMOOTH_KEYS = {"dirt_top", "dirt_track", "rubber", "tire_wall"}
STATS = {}


def _h(h):
    h = h.lstrip("#"); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def lin(h):
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in _h(h)] + [1.0]


# ------------------------------------------------------------------ scene / atlas / materials
def new_scene():
    bpy.ops.wm.read_homefile(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"; sc.unit_settings.scale_length = 1.0


def make_atlas():
    os.makedirs(MODELS, exist_ok=True)
    W, H = NCOL * 32, 256
    img = bpy.data.images.get("kit_palette.png")
    if img: bpy.data.images.remove(img)
    img = bpy.data.images.new("kit_palette.png", W, H, alpha=False)
    px = [0.0] * (W * H * 4)
    cols = [(_h(PAL[i][1]), _h(PAL[i][2])) if i < len(PAL) else ([1, 0, 1], [1, 0, 1]) for i in range(NCOL)]
    for y in range(H):
        t = y / (H - 1); t = t * t * (3 - 2 * t) * 0.6 + t * 0.4
        for i in range(NCOL):
            b, tp = cols[i]
            c = [b[k] + (tp[k] - b[k]) * t for k in range(3)]
            for x in range(i * 32, i * 32 + 32):
                o = (y * W + x) * 4
                px[o] = c[0]; px[o + 1] = c[1]; px[o + 2] = c[2]; px[o + 3] = 1.0
    img.pixels = px
    img.filepath_raw = ATLAS; img.file_format = "PNG"; img.save(); img.filepath = ATLAS
    return ATLAS


def mat_kit():
    m = bpy.data.materials.get("M_Kit")
    if m: return m
    m = bpy.data.materials.new("M_Kit"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.get("kit_palette.png") or bpy.data.images.load(ATLAS); tex.interpolation = "Linear"
    nt.links.new(tex.outputs["Color"], bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = 0.7
    nt.links.new(bs.outputs[0], out.inputs[0])
    return m


def mat_col():
    m = bpy.data.materials.get("M_Col")
    if m: return m
    m = bpy.data.materials.new("M_Col"); m.diffuse_color = (1, 0, 1, 0.3)
    return m


# ------------------------------------------------------------------ geometry builder
class Obj:
    def __init__(s): s.v = []; s.f = []; s.c = []; s.sm = []

    def add_bm(s, bm, col, M=None, smooth=False, weld=False):
        M = M or Matrix()
        if weld:
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
            bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=bm.edges)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        lay = bm.faces.layers.int.get("c")
        base = len(s.v)
        bm.verts.index_update()
        for v in bm.verts: s.v.append(M @ v.co)
        for f in bm.faces:
            if len(f.verts) < 3 or f.calc_area() < 1e-7: continue
            s.f.append([base + v.index for v in f.verts])
            k = col
            if lay is not None and f[lay] > 0: k = PAL[f[lay] - 1][0]
            s.c.append(k); s.sm.append(smooth)
        bm.free()


def XF(c=(0, 0, 0), r=(0, 0, 0), sc=None):
    M = Matrix.Translation(Vector(c)) @ Euler(r).to_matrix().to_4x4()
    if sc: M = M @ Matrix.Diagonal(Vector((sc[0], sc[1], sc[2], 1.0)))
    return M


def box(o, col, c, size, bev=0.0, r=(0, 0, 0), M=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    if bev > 0:
        try:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bev, min(size) * 0.45), offset_type="OFFSET",
                            profile_type="SUPERELLIPSE", segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
        except Exception as e: print("bevel", e)
    o.add_bm(bm, col, (M or Matrix()) @ XF(c, r))


def tube(o, col, p0, p1, r, n=8, r1=None, smooth=True):
    p0 = Vector(p0); p1 = Vector(p1); d = p1 - p0; L = d.length
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=n, radius1=r,
                          radius2=r if r1 is None else r1, depth=L)
    bmesh.ops.translate(bm, vec=(0, 0, L / 2), verts=bm.verts)
    q = d.normalized().to_track_quat("Z", "Y")
    o.add_bm(bm, col, Matrix.Translation(p0) @ q.to_matrix().to_4x4(), smooth)


def disc_x(o, col, c, r, w, n=16, smooth=False):
    """cylinder along X centred at c"""
    c = Vector(c); tube(o, col, c - Vector((w / 2, 0, 0)), c + Vector((w / 2, 0, 0)), r, n, smooth=smooth)


def raw(o, col, verts, faces, M=None, smooth=False, cols=None, weld=False):
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in verts]
    lay = bm.faces.layers.int.new("c")
    for i, f in enumerate(faces):
        try:
            ff = bm.faces.new([vs[j] for j in f])
            if cols: ff[lay] = CI[cols[i]] + 1
        except ValueError: pass
    o.add_bm(bm, col, M, smooth, weld)


def torus_x(o, col, c, R, r, nu=24, nv=8, sx=1.0, smooth=True):
    """ring around the X axis (wheel plane = YZ)"""
    vs, fs = [], []
    for i in range(nu):
        u = 2 * math.pi * i / nu
        for j in range(nv):
            v = 2 * math.pi * j / nv; rr = R + r * math.cos(v)
            vs.append((r * math.sin(v) * sx, rr * math.cos(u), rr * math.sin(u)))
    for i in range(nu):
        for j in range(nv):
            i2, j2 = (i + 1) % nu, (j + 1) % nv
            fs.append([i * nv + j, i2 * nv + j, i2 * nv + j2, i * nv + j2])
    raw(o, col, vs, fs, XF(c), smooth=smooth)


def loft(o, stations, sec_fn, col_fn, dy=0.0):
    """stations: [(y, z)] along the ride direction; sec_fn(y, z) -> closed cross-section [(x, z)];
    col_fn(i, k) -> colour of strip k between station i and i+1 (i=-1: caps). Welded (zero-height stations collapse)."""
    secs = [sec_fn(y, z) for y, z in stations]; m = len(secs[0])
    vs = [(x, y + dy, zz) for (y, _), sec in zip(stations, secs) for x, zz in sec]
    fs, cs = [], []
    for i in range(len(stations) - 1):
        for k in range(m):
            k2 = (k + 1) % m
            fs.append([i * m + k, i * m + k2, (i + 1) * m + k2, (i + 1) * m + k]); cs.append(col_fn(i, k))
    fs.append(list(range(m))[::-1]); cs.append(col_fn(-1, -1))
    n = len(stations) - 1
    fs.append([n * m + k for k in range(m)]); cs.append(col_fn(-1, -1))
    raw(o, "dirt", vs, fs, cols=cs, weld=True)


# ------------------------------------------------------------------ ramps
def kicker_stations(H, theta, crest, back, N, y0=0.0):
    """concave circular transition tangent to the ground, steep lip, short flat crest, straight backside"""
    th = math.radians(theta); R = H / (1 - math.cos(th))
    st = [(y0 + R * math.sin(th * i / N), R * (1 - math.cos(th * i / N))) for i in range(N + 1)]
    yL = st[-1][0]
    st.append((yL + crest, H))
    st.append((yL + crest + 0.35, H - 0.12))                      # rounded crest
    st.append((yL + crest + 0.35 + (H - 0.12) / math.tan(math.radians(back)), 0.0))
    return st, N, yL


def sec_dirt(W, flare, ch=0.5, track=0.16):
    t = W * track
    def f(y, z):
        k = min(1.0, z / 1.5); c = ch * k; fl = flare * z
        return [(-W / 2 - fl, 0.0), (-W / 2, z - c), (-W / 2 + c, z), (-t, z), (t, z), (W / 2 - c, z),
                (W / 2, z - c), (W / 2 + fl, 0.0)]
    return f


def sec_col(W, flare):
    return lambda y, z: [(-W / 2 - flare * z, 0.0), (-W / 2, z), (W / 2, z), (W / 2 + flare * z, 0.0)]


def dirt_cols(n_arc):
    def f(i, k):
        if i < 0: return "dirt_side"
        if k == 7: return "dirt_dk"
        if k in (0, 6): return "dirt_side"
        if k in (1, 5): return "dirt_top" if i <= n_arc else "dirt"
        if i <= n_arc: return "dirt_track" if k == 3 else "dirt_top"   # approach + crest
        return "dirt"                                                  # backside
    return f


RAMPS = {  # id: H, lip angle, top width, side flare (per stud of height), crest, backside angle, arc segments
    "RampS": dict(H=4.0, theta=50, W=6.0, flare=0.55, crest=0.5, back=48, N=10),
    "RampM": dict(H=8.0, theta=55, W=8.0, flare=0.5, crest=0.6, back=52, N=12),
    "RampL": dict(H=14.0, theta=58, W=10.0, flare=0.45, crest=0.8, back=55, N=16),
}


def build_kicker(rid):
    p = RAMPS[rid]
    st, n_arc, yL = kicker_stations(p["H"], p["theta"], p["crest"], p["back"], p["N"])
    ymid = (st[0][0] + st[-1][0]) / 2
    o = Obj(); loft(o, st, sec_dirt(p["W"], p["flare"]), dirt_cols(n_arc), dy=-ymid)
    stc, _, _ = kicker_stations(p["H"], p["theta"], p["crest"], p["back"], max(8, p["N"] - 4))
    col = Obj(); loft(col, stc, sec_col(p["W"], p["flare"]), lambda i, k: "dirt", dy=-ymid)
    pts = {"Lip": (0, yL + p["crest"] / 2 - ymid, p["H"]), "Entry": (0, st[0][0] - ymid, 0)}
    return {rid + "_Mesh": o}, {rid + "_Col": col}, pts, dict(lip_height=p["H"], lip_angle=p["theta"],
                                                              transition_radius=round(p["H"] / (1 - math.cos(math.radians(p["theta"]))), 2))


def build_quarter(rid="Quarter", H=10.0, theta=80, W=16.0, deck=4.0, N=16):
    th = math.radians(theta); R = H / (1 - math.cos(th))
    def stations(n):
        st = [(R * math.sin(th * i / n), R * (1 - math.cos(th * i / n))) for i in range(n + 1)]
        yL = st[-1][0]; st += [(yL + deck, H), (yL + deck + 0.001, 0.0)]
        return st, yL
    st, yL = stations(N); ymid = (st[0][0] + st[-1][0]) / 2
    sec = lambda y, z: [(-W / 2, 0.0), (-W / 2, z), (W / 2, z), (W / 2, 0.0)]
    def cols(i, k):
        if i < 0 or k in (0, 2): return "wood_dk"
        if k == 3: return "wood_dk"
        if i < N: return "wood" if i % 2 == 0 else "wood_b"            # planks across the transition
        if i == N: return "wood_lt"                                     # deck
        return "wood_dk"                                                # back wall
    o = Obj(); loft(o, st, sec, cols, dy=-ymid)
    # coping pipe at the lip
    tube(o, "metal", (-W / 2 - 0.1, yL - ymid + 0.05, H - 0.1), (W / 2 + 0.1, yL - ymid + 0.05, H - 0.1), 0.26, n=10)
    # side framing posts (follow the profile height) + deck edge trim
    for s in (-1, 1):
        x = s * (W / 2 + 0.15)
        for yy in (0.45, 0.7, 0.88):
            y = yL * yy; z = R * (1 - math.cos(math.asin(min(1.0, y / R))))
            box(o, "wood_b", (x, y - ymid, z / 2), (0.3, 0.45, z))
        box(o, "wood_b", (x, yL - ymid + 0.1, H / 2), (0.3, 0.45, H))
        box(o, "wood_b", (x, yL + deck - ymid - 0.22, H / 2), (0.3, 0.45, H))
        box(o, "wood_b", (x, yL + deck / 2 - ymid, H - 0.2), (0.32, deck, 0.4))
    stc, _ = stations(10)
    col = Obj(); loft(col, stc, sec, lambda i, k: "wood", dy=-ymid)
    pts = {"Lip": (0, yL - ymid, H), "Entry": (0, -ymid, 0)}
    return {rid + "_Mesh": o}, {rid + "_Col": col}, pts, dict(lip_height=H, lip_angle=theta, transition_radius=round(R, 2),
                                                              deck=deck)


def build_step(rid="Step"):
    # takeoff (dirt kicker) -> gap -> higher landing deck (step-up), rollout down the back
    Hk, Hl, gap, deck, Wk, Wl = 5.0, 9.0, 8.0, 10.0, 8.0, 10.0
    st, n_arc, yL = kicker_stations(Hk, 42, 0.5, 45, 10)
    y_kend = st[-1][0]
    fr = Hl / math.tan(math.radians(70))
    y0 = yL + 0.5 + gap - fr                                       # landing front face foot (gap = crest -> landing edge)
    sl = [(y0, 0.0), (y0 + fr - 0.25, Hl - 0.6), (y0 + fr, Hl - 0.12), (y0 + fr + 0.5, Hl),
          (y0 + fr + deck, Hl), (y0 + fr + deck + 0.6, Hl - 0.15)]
    sl.append((sl[-1][0] + (Hl - 0.15) / math.tan(math.radians(22)), 0.0))
    ymid = (st[0][0] + sl[-1][0]) / 2
    o = Obj()
    loft(o, st, sec_dirt(Wk, 0.5), dirt_cols(n_arc), dy=-ymid)
    def lcols(i, k):
        if i < 0: return "dirt_side"
        if k == 7: return "dirt_dk"
        if k in (0, 6): return "dirt_side"
        if k in (1, 5): return "dirt_top" if i >= 2 else "dirt"
        if 2 <= i <= 4: return "dirt_track" if k == 3 else "dirt_top"   # landing deck
        return "dirt" if i < 2 else "dirt_top"
    loft(o, sl, sec_dirt(Wl, 0.45), lcols, dy=-ymid)
    stc, _, _ = kicker_stations(Hk, 42, 0.5, 45, 7)
    ca, cb = Obj(), Obj()
    loft(ca, stc, sec_col(Wk, 0.5), lambda i, k: "dirt", dy=-ymid)
    loft(cb, sl, sec_col(Wl, 0.45), lambda i, k: "dirt", dy=-ymid)
    pts = {"Lip": (0, yL + 0.25 - ymid, Hk), "Entry": (0, -ymid, 0), "Landing": (0, y0 + fr + 0.5 - ymid, Hl)}
    return {rid + "_Mesh": o}, {rid + "_ColKick": ca, rid + "_ColLand": cb}, pts, dict(
        lip_height=Hk, lip_angle=42, landing_height=Hl, gap=gap, deck=deck)


def build_rail(rid="Rail", L=24.0, top=2.6, r=0.32):
    o = Obj(); zc = top - r
    tube(o, "orange", (0, -L / 2, zc), (0, L / 2, zc), r, n=12)
    for y in (-L / 2 + 2.5, L / 2 - 2.5):
        tube(o, "metal_dk", (0, y, 0.25), (0, y, zc), 0.16, n=8)
        box(o, "metal_dk", (0, y, 0.12), (3.0, 0.5, 0.24), bev=0.05)     # skid foot
        for s in (-1, 1):
            tube(o, "metal_dk", (s * 1.2, y, 0.24), (0, y, zc - 0.6), 0.07, n=6)
    col = Obj(); box(col, "metal", (0, 0, top / 2), (2 * r, L, top))
    pts = {"RailStart": (0, -L / 2, top), "RailEnd": (0, L / 2, top)}
    return {rid + "_Mesh": o}, {rid + "_Col": col}, pts, dict(length=L, top=top, radius=r)


COLNOTE = {k: "*_Col: CollisionFidelity=PreciseConvexDecomposition (concave transition, Hull would turn it into a wedge); *_Mesh: CanCollide=false" for k in ("RampS", "RampM", "RampL", "Quarter")}
COLNOTE["Step"] = "Step_ColKick: PreciseConvexDecomposition; Step_ColLand: Hull (convex); Step_Mesh: CanCollide=false"
COLNOTE["Rail"] = "Rail_Col: Box (pipe top = slide surface at points RailStart/RailEnd); Rail_Mesh: CanCollide=false"
RAMP_IDS = ["RampS", "RampM", "RampL", "Quarter", "Step", "Rail"]


# ------------------------------------------------------------------ bikes
BIKES = {
    "MTB": dict(R=1.25, tr=0.19, yF=2.3, yB=-2.3, BB=(0, -0.62, 1.12), head=63, off=0.15, hb=2.42, ht=2.98,
                bars="riser", rise=0.22, bw=2.4, stem=0.18, seat=(0, -1.22, 2.72), crank=0.55, ring=0.36,
                cog=0.3, knobs=True, rotor=True, pegs=False, frame="teal", fork="dual", spokes=28, hubw=0.3),
    "BMX": dict(R=1.0, tr=0.17, yF=1.8, yB=-1.75, BB=(0, -0.42, 1.12), head=75, off=0.1, hb=2.05, ht=2.5,
                bars="bmx", rise=0.85, bw=2.2, stem=0.16, seat=(0, -1.08, 2.42), crank=0.52, ring=0.4,
                cog=0.16, knobs=False, rotor=False, pegs=True, frame="purple", fork="rigid", spokes=28, hubw=0.28),
}
PARTS = ["Frame", "Fork", "Handlebar", "WheelFront", "WheelBack", "Crank", "PedalL", "PedalR"]


def wheel(o, c, p):
    R, tr, hw = p["R"], p["tr"], p["hubw"]; c = Vector(c)
    torus_x(o, "rubber", c, R - tr, tr, nu=28, nv=8, sx=1.05)
    if p["knobs"]:
        for i in range(28):
            u = 2 * math.pi * (i + 0.5) / 28
            box(o, "rubber", c + Vector((0, math.cos(u), math.sin(u))) * (R - 0.02), (tr * 1.7, 0.14, 0.09),
                r=(u + math.pi / 2, 0, 0))
    else:  # BMX: thin tread ribs
        for i in range(24):
            u = 2 * math.pi * i / 24
            box(o, "tire_wall", c + Vector((0, math.cos(u), math.sin(u))) * (R - 0.03), (tr * 1.2, 0.07, 0.05),
                r=(u + math.pi / 2, 0, 0))
    rim = R - 2 * tr
    torus_x(o, "metal_dk" if p["knobs"] else "metal", c, rim + 0.02, 0.07, nu=28, nv=6, sx=1.3)
    disc_x(o, "metal", c, 0.1, 2 * hw, n=10, smooth=True)                   # hub shell + axle
    disc_x(o, "metal_dk", c, 0.045, 2 * hw + 0.16, n=6)
    for i in range(p["spokes"]):
        u = 2 * math.pi * i / p["spokes"]; s = 1 if i % 2 else -1
        a = c + Vector((s * hw * 0.7, math.cos(u + 0.25 * s) * 0.12, math.sin(u + 0.25 * s) * 0.12))
        b = c + Vector((s * 0.03, math.cos(u) * rim, math.sin(u) * rim))
        tube(o, "metal_dk" if p["knobs"] else "metal", a, b, 0.018, n=3, smooth=False)
    if p["rotor"]:
        disc_x(o, "metal", c - Vector((hw * 0.92, 0, 0)), 0.38, 0.03, n=16)
        disc_x(o, "metal_dk", c - Vector((hw * 0.92, 0, 0)), 0.2, 0.05, n=8)


def build_bike(bid):
    p = BIKES[bid]; P = {k: Obj() for k in PARTS}
    R = p["R"]; aF = Vector((0, p["yF"], R)); aB = Vector((0, p["yB"], R)); BB = Vector(p["BB"])
    hd = math.radians(p["head"]); d = Vector((0, math.cos(hd), -math.sin(hd)))     # steer axis, pointing down
    n = Vector((0, math.sin(hd), math.cos(hd)))                                     # forward normal (fork offset)
    A = aF - n * p["off"]                                                           # axis point at axle height
    on_axis = lambda z: A + d * ((z - A.z) / d.z)
    HB, HT = on_axis(p["hb"]), on_axis(p["ht"])
    ST = on_axis(p["ht"] + 0.12)                                                   # stem clamp / bar pivot
    fc, ac = p["frame"], "orange" if bid == "MTB" else "metal"
    F = P["Frame"]
    # --- frame
    tube(F, fc, HB + d * 0.05, HT - d * 0.05, 0.16, n=10)                     # head tube
    SJ = Vector((0, p["seat"][1] + 0.2, p["seat"][2] - (0.45 if bid == "MTB" else 0.2)))
    tube(F, fc, HT + d * 0.12, SJ, 0.12 if bid == "MTB" else 0.1, n=8)            # top tube
    tube(F, fc, HB + d * -0.1, BB, 0.17 if bid == "MTB" else 0.11, n=8)            # down tube
    tube(F, fc, BB, SJ + (SJ - BB).normalized() * 0.15, 0.12 if bid == "MTB" else 0.1, n=8)  # seat tube
    disc_x(F, fc, BB, 0.15, 0.62, n=10, smooth=True)                               # BB shell
    hw = p["hubw"]
    for s in (-1, 1):
        tube(F, fc, BB + Vector((s * 0.22, 0, 0)), aB + Vector((s * hw, 0.05, 0)), 0.075, n=6)  # chainstay
        tube(F, fc, aB + Vector((s * hw, 0.05, 0.02)), SJ + Vector((s * 0.1, -0.05, -0.1)), 0.065, n=6)  # seatstay
        box(F, fc, aB + Vector((s * (hw + 0.04), 0.05, 0)), (0.08, 0.32, 0.3), bev=0.03)  # dropout
    if bid == "MTB":
        sh0, sh1 = BB + Vector((0, 0.25, 0.45)), SJ + Vector((0, 0.1, -0.15))
        tube(F, "metal_dk", sh0, sh1, 0.06, n=8)                                    # shock body
        for k in range(6):
            t = 0.2 + 0.12 * k; c = sh0.lerp(sh1, t)
            q = (sh1 - sh0).normalized().to_track_quat("Z", "Y")
            bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=False, segments=10, radius1=0.12, radius2=0.12, depth=0.05)
            F.add_bm(bm, "orange", Matrix.Translation(c) @ q.to_matrix().to_4x4(), True)
        box(F, fc, SJ + Vector((0, 0.05, 0.02)), (0.32, 0.5, 0.22), bev=0.05)       # rocker link
        box(F, "coal", aB + Vector((-hw - 0.08, 0.32, 0.22)), (0.1, 0.32, 0.22), bev=0.03)  # rear caliper
        box(F, "coal", BB + Vector((0.32, 0.0, 0.0)), (0.05, 0.5, 0.5), bev=0.04, r=(0.4, 0, 0))  # chain guide
    else:
        box(F, fc, SJ + Vector((0, -0.08, -0.05)), (0.3, 0.3, 0.2), bev=0.05)       # seat cluster
    # seat
    S = Vector(p["seat"])
    tube(F, "metal_dk", SJ, S + Vector((0, 0.02, -0.08)), 0.075, n=8)
    box(F, "coal", S + Vector((0, 0.02, 0.0)), (0.36, 0.95, 0.16), bev=0.06, r=(math.radians(-6 if bid == "BMX" else 3), 0, 0))
    # chain (right side)
    cx = 0.36; cgx = hw - 0.06
    for s in (1, -1):
        tube(F, "metal_dk", BB + Vector((cx, 0, s * p["ring"])), aB + Vector((cgx, 0, s * p["cog"])), 0.035, n=4, smooth=False)
    if p["pegs"]:
        tube(F, "metal", aB + Vector((-hw - 0.05, 0, 0)), aB + Vector((-hw - 0.5, 0, 0)), 0.12, n=10)
        tube(F, "metal", aB + Vector((hw + 0.05, 0, 0)), aB + Vector((hw + 0.5, 0, 0)), 0.12, n=10)
    # --- fork (rotates about the steer axis)
    K = P["Fork"]
    tube(K, "metal_dk", HB + d * 0.05, ST, 0.09, n=8)                              # steerer
    lw = 0.36 if bid == "MTB" else 0.32
    if p["fork"] == "dual":
        top = on_axis(p["ht"] + 0.05) + n * p["off"]
        for s in (-1, 1):
            leg_top = top + Vector((s * lw, 0, 0)); leg_bot = aF + Vector((s * lw, 0, 0))
            mid = leg_top.lerp(leg_bot, 0.5)
            tube(K, "gold", leg_top, mid, 0.085, n=8)                              # stanchion
            tube(K, "coal", mid + (leg_top - leg_bot).normalized() * 0.15, leg_bot - (leg_top - leg_bot).normalized() * 0.1, 0.125, n=8)
        for z, bw in ((p["ht"] + 0.02, 0.24), (p["hb"] - 0.05, 0.3)):
            box(K, "coal", on_axis(z) + n * p["off"] * 0.6, (2 * lw + 0.3, bw, 0.16), bev=0.04, r=(math.pi / 2 - hd, 0, 0))
        box(K, "coal", aF + Vector((-lw - 0.08, -0.32, 0.22)), (0.1, 0.32, 0.22), bev=0.03)  # front caliper
    else:
        crown = on_axis(p["hb"] - 0.1) + n * p["off"] * 0.5
        box(K, fc, crown, (2 * lw + 0.22, 0.26, 0.2), bev=0.05, r=(math.pi / 2 - hd, 0, 0))
        for s in (-1, 1):
            tube(K, fc, crown + Vector((s * lw, 0, 0)), aF + Vector((s * lw, 0, 0)), 0.085, n=8)
        if p["pegs"]:
            tube(K, "metal", aF + Vector((-lw - 0.08, 0, 0)), aF + Vector((-lw - 0.53, 0, 0)), 0.12, n=10)
            tube(K, "metal", aF + Vector((lw + 0.08, 0, 0)), aF + Vector((lw + 0.53, 0, 0)), 0.12, n=10)
    tube(K, "metal_dk", aF - Vector((lw + 0.05, 0, 0)), aF + Vector((lw + 0.05, 0, 0)), 0.05, n=6)  # front axle
    # --- handlebar (welded to the fork in-game, pivot = steer axis top)
    Hb = P["Handlebar"]; w = p["bw"]
    C = ST + Vector((0, p["stem"], 0.06))
    box(Hb, "coal", ST.lerp(C, 0.5), (0.22, p["stem"] + 0.2, 0.18), bev=0.05)       # stem
    if p["bars"] == "riser":
        pts = [Vector((-w / 2, C.y - 0.08, C.z + p["rise"])), Vector((-0.42, C.y, C.z + 0.04)),
               Vector((0.42, C.y, C.z + 0.04)), Vector((w / 2, C.y - 0.08, C.z + p["rise"]))]
        for a, b in zip(pts, pts[1:]): tube(Hb, "coal", a, b, 0.065, n=8)
        top_z, top_y = C.z + p["rise"], C.y - 0.08
    else:
        top_z, top_y = C.z + p["rise"], C.y - 0.1
        for s in (-1, 1):
            tube(Hb, "metal", Vector((s * 0.22, C.y, C.z)), Vector((s * 0.5, top_y, top_z)), 0.06, n=8)
            tube(Hb, "metal", Vector((s * 0.5, top_y, top_z)), Vector((s * w / 2, top_y, top_z)), 0.06, n=8)
        tube(Hb, "metal", Vector((-0.38, C.y - 0.05, C.z + p["rise"] * 0.55)), Vector((0.38, C.y - 0.05, C.z + p["rise"] * 0.55)), 0.05, n=6)
        tube(Hb, "metal", Vector((-0.22, C.y, C.z)), Vector((0.22, C.y, C.z)), 0.06, n=6)
    for s in (-1, 1):
        tube(Hb, "rubber", Vector((s * (w / 2 - 0.46), top_y, top_z)), Vector((s * (w / 2 + 0.02), top_y, top_z)), 0.1, n=8)
        if bid == "MTB":
            lv = Vector((s * (w / 2 - 0.55), top_y, top_z))
            tube(Hb, "metal", lv, lv + Vector((s * 0.3, 0.32, -0.12)), 0.03, n=4, smooth=False)  # brake lever
    hands = {"HandL": (-(w / 2 - 0.22), top_y, top_z), "HandR": (w / 2 - 0.22, top_y, top_z)}
    # --- wheels
    wheel(P["WheelFront"], aF, p); wheel(P["WheelBack"], aB, p)
    disc_x(P["WheelBack"], "metal_dk", aB + Vector((cgx, 0, 0)), p["cog"], 0.06 if bid == "BMX" else 0.14, n=14)
    # --- crank (right arm forward, left arm back = level pedals)
    Cr = P["Crank"]; cl = p["crank"]; ax = 0.44
    disc_x(Cr, "metal_dk", BB, 0.06, 2 * ax + 0.1, n=6)
    disc_x(Cr, "coal" if bid == "MTB" else "metal", BB + Vector((cx, 0, 0)), p["ring"], 0.04, n=18)
    tube(Cr, "coal", BB + Vector((ax, 0, 0)), BB + Vector((ax, cl, 0)), 0.065, n=6)
    tube(Cr, "coal", BB + Vector((-ax, 0, 0)), BB + Vector((-ax, -cl, 0)), 0.065, n=6)
    pR, pL = BB + Vector((ax + 0.04, cl, 0)), BB + Vector((-ax - 0.04, -cl, 0))
    for nm, piv, s in (("PedalR", pR, 1), ("PedalL", pL, -1)):
        Pd = P[nm]
        disc_x(Pd, "metal_dk", piv + Vector((s * 0.05, 0, 0)), 0.03, 0.1, n=6)
        box(Pd, "coal", piv + Vector((s * 0.33, 0, 0)), (0.48, 0.48, 0.09), bev=0.03)
    feet = {"FootR": tuple(pR + Vector((0.33, 0, 0.05))), "FootL": tuple(pL + Vector((-0.33, 0, 0.05)))}
    origins = {"Frame": BB, "Fork": HB, "Handlebar": ST, "WheelFront": aF, "WheelBack": aB, "Crank": BB,
               "PedalL": pL, "PedalR": pR}
    empties = {  # name: (parent part, location in bike space)
        "HandL": ("Handlebar", hands["HandL"]), "HandR": ("Handlebar", hands["HandR"]),
        "FootL": ("PedalL", feet["FootL"]), "FootR": ("PedalR", feet["FootR"]),
        "Seat": ("Frame", tuple(S + Vector((0, 0, 0.08)))), "TrailPoint": ("Frame", (0, aB.y, 0.0)),
        "AxleFront": ("Fork", tuple(aF)), "AxleBack": ("Frame", tuple(aB)), "BottomBracket": ("Frame", tuple(BB)),
        "SteerTop": ("Frame", tuple(ST)), "SteerBottom": ("Frame", tuple(HB)),
        "PedalAxisL": ("Crank", tuple(pL)), "PedalAxisR": ("Crank", tuple(pR)),
    }
    info = dict(wheel_diameter=2 * R, wheelbase=round(p["yF"] - p["yB"], 2), head_angle=p["head"],
                bar_width=w, bar_height=round(top_z, 2), seat_height=round(S.z + 0.08, 2), bb_height=BB.z,
                steer_axis_up_dir_roblox=rb(tuple(-d)))
    return P, origins, empties, info


# ------------------------------------------------------------------ assembly / export
def finish(o, name, coll, parent, mat, origin=Vector(), zr=None, flat_v=None, exp=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v - origin) for v in o.v], [], o.f)
    zs = [v.z for v in o.v]; z0, z1 = (min(zs), max(zs)) if zr is None else zr
    uv = me.uv_layers.new(name="UVMap")
    for pl in me.polygons:
        k = o.c[pl.index]; u = (CI[k] + 0.5) / NCOL
        pl.use_smooth = o.sm[pl.index] or k in SMOOTH_KEYS
        for li in pl.loop_indices:
            z = me.vertices[me.loops[li].vertex_index].co.z + origin.z
            t = flat_v if flat_v is not None else (0.0 if z1 - z0 < 1e-6 else max(0.0, min(1.0, (z - z0) / (z1 - z0))))
            uv.data[li].uv = (u, 0.04 + 0.92 * t)
    me.materials.append(mat); me.validate(); me.update()
    try: me.set_sharp_from_angle(angle=math.radians(48))  # tube caps / box edges stay crisp
    except Exception as e: print('sharp', e)
    ob = bpy.data.objects.new(name, me); coll.objects.link(ob); ob.parent = parent; ob.location = origin
    ob["kit"] = 1; ob["export_name"] = exp or name; ob["iname"] = name
    return ob


def empty(name, loc, parent, coll, exp):
    e = bpy.data.objects.new(name, None); e.empty_display_type = "SPHERE"; e.empty_display_size = 0.25
    coll.objects.link(e); e.parent = parent
    e.location = Vector(loc) - (parent.location if parent.type == "MESH" else Vector())
    e["kit"] = 1; e["export_name"] = exp; e["iname"] = name
    return e


def rb(v): return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _bbox(objs):
    pts = [ob.location + v.co for ob in objs for v in ob.data.vertices]  # build time: root at origin, no rotation
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return mn, mx


def _new_root(aid, group):
    coll = bpy.data.collections.new("Asset_" + aid); bpy.context.scene.collection.children.link(coll)
    root = bpy.data.objects.new(aid, None); root.empty_display_type = "PLAIN_AXES"; coll.objects.link(root)
    root["kit"] = 1; root["group"] = group
    return coll, root


def build_ramp_asset(rid):
    if rid in RAMPS: meshes, cols, pts, info = build_kicker(rid)
    elif rid == "Quarter": meshes, cols, pts, info = build_quarter()
    elif rid == "Step": meshes, cols, pts, info = build_step()
    else: meshes, cols, pts, info = build_rail()
    coll, root = _new_root(rid, "ramps")
    vis = [finish(o, nm, coll, root, mat_kit()) for nm, o in meshes.items()]
    col = [finish(o, nm, coll, root, mat_col()) for nm, o in cols.items()]
    for c in col: c.display_type = "WIRE"; c.hide_render = True
    for nm, p in pts.items(): empty(rid + "__" + nm, p, root, coll, nm)
    bpy.context.view_layer.update(); mn, mx = _bbox(vis)
    STATS[rid] = dict(group="ramps", tris={ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in vis + col},
                      size_studs_XYZ_roblox=[round(mx.x - mn.x, 2), round(mx.z - mn.z, 2), round(mx.y - mn.y, 2)],
                      points_roblox={k: rb(v) for k, v in pts.items()}, info=info,
                      collision=COLNOTE[rid])
    return root


def build_bike_asset(bid):
    P, origins, empties, info = build_bike(bid)
    coll, root = _new_root(bid, "bikes")
    obs = {}
    for nm in PARTS:
        flat = 0.55 if nm.startswith("Wheel") or nm.startswith("Pedal") or nm == "Crank" else None
        obs[nm] = finish(P[nm], bid + "__" + nm, coll, root, mat_kit(), origin=Vector(origins[nm]), zr=(0.0, 3.6),
                         flat_v=flat, exp=nm)
    for nm, (par, loc) in empties.items(): empty(bid + "__" + nm, loc, obs[par], coll, nm)
    bpy.context.view_layer.update(); mn, mx = _bbox(list(obs.values()))
    STATS[bid] = dict(group="bikes", tris={nm: sum(len(p.vertices) - 2 for p in ob.data.polygons) for nm, ob in obs.items()},
                      size_studs_XYZ_roblox=[round(mx.x - mn.x, 2), round(mx.z - mn.z, 2), round(mx.y - mn.y, 2)],
                      pivots_roblox={nm: rb(v) for nm, v in origins.items()},
                      part_bbox_centre_roblox={nm: rb(sum(_bbox([ob]), Vector()) / 2) for nm, ob in obs.items()},
                      points_roblox={nm: dict(part=par, pos=rb(loc)) for nm, (par, loc) in empties.items()}, info=info)
    return root


def clear_kit():
    for o in list(bpy.data.objects):
        if o.get("kit"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Asset_"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)


def build_all():
    clear_kit(); STATS.clear()
    x = 0.0
    for rid in RAMP_IDS:
        r = build_ramp_asset(rid); w = STATS[rid]["size_studs_XYZ_roblox"][0]
        r.location = (x + w / 2, 0, 0); x += w + 8
    for i, bid in enumerate(BIKES):
        r = build_bike_asset(bid); r.location = (-12 - 6 * i, 0, 0)
    return {k: dict(tris=sum(v["tris"].values()), size=v["size_studs_XYZ_roblox"]) for k, v in STATS.items()}


def _solo(aid):
    for c in bpy.context.view_layer.layer_collection.children:
        if c.name.startswith("Asset_"): c.exclude = (aid is not None and c.name != "Asset_" + aid)


def export_asset(aid):
    _solo(aid)
    root = bpy.data.objects[aid]; keep = root.location.copy(); root.location = (0, 0, 0)
    desc = [root] + [c for c in root.children_recursive if not c.get("rig")]  # preview riders stay out
    for k in desc[1:]:
        en = k.get("export_name")
        if en and k.name != en:
            other = bpy.data.objects.get(en)
            if other: other.name = en + "_tmp"
            k.name = en
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    for ob in desc: ob.select_set(True)
    bpy.context.view_layer.objects.active = root
    out = OUT[root["group"]]; os.makedirs(out, exist_ok=True)
    win = bpy.context.window_manager.windows[0] if bpy.context.window_manager.windows else None
    ovr = dict(scene=bpy.context.scene, view_layer=bpy.context.view_layer, selected_objects=desc, active_object=root)
    if win: ovr["window"] = win
    with bpy.context.temp_override(**ovr):
      bpy.ops.export_scene.fbx(filepath=os.path.join(out, aid + ".fbx"), use_selection=True,
                             object_types={"MESH", "EMPTY"}, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="Z", axis_up="Y", mesh_smooth_type="FACE", path_mode="COPY",
                             embed_textures=True, bake_space_transform=False, use_triangles=True)
    for k in desc[1:]:  # restore unique internal names
        if k.get("iname") and k.name != k["iname"]: k.name = k["iname"]
    root.location = keep
    return aid


def export_all():
    for aid in RAMP_IDS + list(BIKES): export_asset(aid)
    _solo(None)
    for g in ("ramps", "bikes"):
        meta = {k: v for k, v in STATS.items() if v["group"] == g}
        meta["_notes"] = dict(units="1 Blender unit = 1 stud", axes="FBX axis_forward=Z, axis_up=Y; roblox = (x, z, -y)_blender; front = LookVector (-Z)",
                              empties="FBX empties are not imported by Roblox: recreate as Attachments from points_roblox (model space, origin = asset root)")
        with open(os.path.join(OUT[g], g + "_meta.json"), "w", encoding="utf-8") as f: json.dump(meta, f, indent=1, ensure_ascii=False)


def save_blends():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT["ramps"], "ramps_bikes_kit.blend")); bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT["bikes"], "ramps_bikes_kit.blend"), copy=True)


# ------------------------------------------------------------------ preview render (not exported)
def rider_dummy(bid, coll):
    """grey R15-proportioned block rider (legs 2, torso 2x2x1, arms 2, head 1.2) posed on HandL/R, FootL/R"""
    st = STATS[bid]["points_roblox"]
    g = lambda nm: Vector((st[nm]["pos"][0], -st[nm]["pos"][2], st[nm]["pos"][1]))
    fL, fR, hL, hR, seat = g("FootL"), g("FootR"), g("HandL"), g("HandR"), g("Seat")
    o = Obj()
    def ik(a, b, l1, l2, bend):
        dd = b - a; L = min(dd.length, l1 + l2 - 1e-3); dn = dd.normalized()
        x = (l1 * l1 - l2 * l2 + L * L) / (2 * L); h = math.sqrt(max(0.0, l1 * l1 - x * x))
        side = dn.cross(Vector((1, 0, 0))).normalized() * bend
        return a + dn * x + side * h
    hip_c = Vector((0, (fL.y + fR.y) / 2 - 0.25, fL.z + 1.65))
    for s, f in ((-1, fL), (1, fR)):
        hp = hip_c + Vector((s * 0.5, 0, 0)); kn = ik(hp, f + Vector((0, 0, 0.1)), 1.05, 1.05, -1)
        tube(o, "grey", hp, kn, 0.42, n=4, smooth=False); tube(o, "grey", kn, f + Vector((0, 0, 0.1)), 0.4, n=4, smooth=False)
        box(o, "coal", f + Vector((0, 0.1, 0.1)), (0.8, 0.95, 0.2))
    hm = (hL + hR) / 2
    best = None
    for deg in range(0, 75, 3):
        a = math.radians(deg); sh = hip_c + Vector((0, math.sin(a), math.cos(a))) * 1.95
        err = abs((sh - hm).length - 1.75)
        if best is None or err < best[0]: best = (err, a, sh)
    _, a, sh = best
    tor = hip_c.lerp(sh, 0.5)
    box(o, "red", tor, (2.0, 1.0, 2.0), r=(-a, 0, 0))
    for s, h in ((-1, hL), (1, hR)):
        sp = sh + Vector((s * 1.0, 0, -0.15)); el = ik(sp, h, 1.0, 1.0, 1)
        tube(o, "grey", sp, el, 0.36, n=4, smooth=False); tube(o, "grey", el, h - (h - el).normalized() * 0.2, 0.34, n=4, smooth=False)
        box(o, "skin", h, (0.42, 0.42, 0.42), bev=0.08)
    box(o, "skin", sh + Vector((0, math.sin(a), math.cos(a))) * 0.7, (1.2, 1.2, 1.2), bev=0.2, r=(-a, 0, 0))
    ob = finish(o, "Rider_" + bid, coll, bpy.data.objects[bid], mat_kit()); ob["kit"] = 0; ob["rig"] = 1
    return ob


def scale_dummy(coll):
    o = Obj()
    for s in (-1, 1): box(o, "grey", (s * 0.5, 0, 1.0), (0.95, 0.95, 2.0), bev=0.06)
    box(o, "red", (0, 0, 3.0), (2.0, 1.0, 2.0), bev=0.08)
    for s in (-1, 1): box(o, "grey", (s * 1.5, 0, 3.0), (0.95, 0.95, 2.0), bev=0.06)
    box(o, "skin", (0, 0, 4.6), (1.2, 1.2, 1.2), bev=0.2)
    ob = finish(o, "ScaleDummy", coll, None, mat_kit()); ob["kit"] = 0; ob["rig"] = 1
    return ob


def setup_render():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"; sc.eevee.taa_render_samples = 48
    try: sc.view_settings.view_transform = "AgX"
    except Exception: pass
    w = sc.world or bpy.data.worlds.new("World"); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = lin("#9EC3E4"); bg.inputs[1].default_value = 1.1
    rig = bpy.data.collections.get("RenderRig") or bpy.data.collections.new("RenderRig")
    if rig.name not in [c.name for c in sc.collection.children]: sc.collection.children.link(rig)
    def light(name, energy, rot, ang, col):
        ob = bpy.data.objects.get(name)
        if not ob:
            d = bpy.data.lights.new(name, "SUN"); ob = bpy.data.objects.new(name, d); rig.objects.link(ob)
        ob.data.energy = energy; ob.rotation_euler = [math.radians(a) for a in rot]
        ob.data.angle = math.radians(ang); ob.data.color = col
        return ob
    light("Key", 4.0, (52, 0, 140), 4, (1.0, 0.93, 0.82))
    light("Fill", 0.8, (70, 0, -50), 30, (0.75, 0.85, 1.0))
    if not bpy.data.objects.get("Ground"):
        me = bpy.data.meshes.new("Ground"); me.from_pydata([(-600, -600, 0), (600, -600, 0), (600, 600, 0), (-600, 600, 0)], [], [[0, 1, 2, 3]])
        g = bpy.data.objects.new("Ground", me); rig.objects.link(g)
        m = bpy.data.materials.new("M_Ground"); m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = lin("#5F7A3A")
        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.95
        me.materials.append(m)
    if not bpy.data.objects.get("ScaleDummy"): scale_dummy(rig)
    for bid in BIKES:
        if not bpy.data.objects.get("Rider_" + bid): rider_dummy(bid, rig)
    cam = bpy.data.objects.get("Cam")
    if not cam:
        cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); rig.objects.link(cam)
    sc.camera = cam


def aim(cam, loc, tgt, lens=50):
    cam.location = Vector(loc); cam.data.lens = lens
    cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()


def shot(name, rx=1280, ry=720):
    sc = bpy.context.scene; sc.render.resolution_x = rx; sc.render.resolution_y = ry
    os.makedirs(SHOTS, exist_ok=True)
    sc.render.filepath = os.path.join(SHOTS, name + ".png"); bpy.ops.render.render(write_still=True)


def solo_bikes(show_riders):
    for b in BIKES:
        r = bpy.data.objects.get("Rider_" + b)
        if r: r.hide_render = not show_riders


def render_all():
    """preview shots for Daniil -> docs/reports/3d_ramps_bikes/*.png (assets placed side by side, riders = grey R15 blocks)"""
    _solo(None); cam = bpy.data.objects["Cam"]; dm = bpy.data.objects["ScaleDummy"]
    for b in BIKES: bpy.data.objects[b].location = (0, 2000, 0)
    x = 0.0
    for rid in RAMP_IDS:
        w = STATS[rid]["size_studs_XYZ_roblox"][0]; bpy.data.objects[rid].location = (x + w / 2, 0, 0); x += w + 6
    dm.location = (-4, -8, 0)
    aim(cam, (-40, -75, 38), (55, 0, 3), 35); shot("ramps_lineup", 1600, 900)
    # side profiles S/M/L (launch to the right)
    for rid in RAMP_IDS: bpy.data.objects[rid].location = (0, 3000, 0)
    for rid, x in (("RampS", 0.0), ("RampM", 24.0), ("RampL", 56.0)):   # launch -> +X (to the right)
        ob = bpy.data.objects[rid]; ob.location = (x, 0, 0); ob.rotation_euler = (0, 0, -math.pi / 2)
    dm.location = (-7, -3, 0)
    aim(cam, (30, -110, 9), (30, 0, 5), 45); shot("ramps_profile_SML", 1600, 700)
    for rid in RAMP_IDS: bpy.data.objects[rid].rotation_euler = (0, 0, 0)
    # rider POV on the RampL approach (like MAVRIX ref 01)
    for rid in RAMP_IDS: bpy.data.objects[rid].location = (0, 3000, 0)
    L = bpy.data.objects["RampL"]; L.location = (0, 0, 0)
    M = bpy.data.objects["RampM"]; M.location = (-26, 40, 0)
    ent = STATS["RampL"]["points_roblox"]["Entry"]
    mtb = bpy.data.objects["MTB"]; mtb.location = (0, -ent[2] - 9, 0); solo_bikes(True)
    bpy.data.objects["BMX"].location = (2000, 0, 0)
    dm.location = (0, 3000, 0)
    aim(cam, (3.5, mtb.location.y - 11, 8.5), (0, mtb.location.y + 30, 4.5), 24); shot("rampL_rider_pov", 1280, 720)
    mtb.location = (0, 2000, 0)
    # bikes: side view with riders (fit), 3/4 without riders
    for rid in RAMP_IDS: bpy.data.objects[rid].location = (0, 3000, 0)
    bpy.data.objects["MTB"].location = (0, -4.2, 0); bpy.data.objects["BMX"].location = (0, 4.2, 0)
    dm.location = (0, 10.5, 0)
    aim(cam, (32, 1.5, 3.0), (0, 1.5, 2.6), 50); shot("bikes_side_riders", 1600, 800)
    solo_bikes(False); dm.location = (0, -9.5, 0)
    bpy.data.objects["MTB"].location = (-1.6, -4.0, 0); bpy.data.objects["BMX"].location = (1.6, 3.5, 0)
    aim(cam, (14, -2, 5.5), (0, 0, 1.6), 38); shot("bikes_34", 1600, 900)
    aim(cam, (9, 12, 4.0), (0, 2, 1.7), 40); shot("bikes_34_front", 1600, 900)
    solo_bikes(True)
