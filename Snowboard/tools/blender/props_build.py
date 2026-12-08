# Snowboard environment kit: low-poly props in Blender 5.x -> FBX (1 unit = 1 stud), previews.
# Usage inside Blender (Python console / MCP):
#   ROOT = r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT + r"\tools\blender\props_build.py").read())
#   new_scene(); make_atlas(); stats = build_all(); export_all(); save_blend(); setup_render(); render_all()
# Axes: Blender Z up, model FRONT (signs, window, screen) faces +Y.
# FBX axis_forward=-Z, axis_up=Y  ->  in Roblox the front = LookVector (-Z), SurfaceGui Face=Front.
# Origin: bottom centre of the footprint (LiftChair: the cable grip, see report).
# One shared texture: props_palette.png (32 colour columns, each a vertical gradient: darker bottom -> lighter top).
# UV u = colour column, v = height inside the object  ->  cheap baked "AO" gradient, 1 material, 1 texture.
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix, Euler

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
OUT = os.path.join(ROOT, "assets", "models", "props")
SHOTS = os.path.join(ROOT, "docs", "reports", "shots", "props")
ATLAS = os.path.join(OUT, "props_palette.png")

# key, bottom colour, top colour (sRGB)
PAL = [
    ("snow", "#C3D4EC", "#F8FBFE"),
    ("snow_side", "#AFC4E0", "#E3ECF7"),
    ("pine", "#1E4A33", "#3A7A4F"),
    ("pine_dk", "#163A28", "#24503A"),
    ("pine_lt", "#2A6142", "#4A8D5C"),
    ("trunk", "#3B2617", "#5B3B25"),
    ("wood", "#3A2619", "#573826"),
    ("wood_b", "#452D1E", "#65432C"),
    ("wood_lt", "#7A5234", "#A3764D"),
    ("roof", "#2B2420", "#43382F"),
    ("rock", "#7A372F", "#A8544A"),
    ("rock_b", "#69302A", "#8E463C"),
    ("metal", "#787C96", "#A9ADC4"),
    ("metal_dk", "#383C4A", "#525769"),
    ("stone", "#8A859C", "#B2AEC2"),
    ("red", "#BF3439", "#EA585C"),
    ("blue", "#2A5FC6", "#4C88F0"),
    ("orange", "#DF7420", "#F8A14A"),
    ("coal", "#202229", "#2E3139"),
    ("net", "#C4432C", "#EE6646"),
    ("seat", "#2D5990", "#4A7DBA"),
    ("glass", "#8FB8E0", "#D2E6F7"),
    ("white", "#D5DBE6", "#F5F7FB"),
    ("paper", "#DCCBAA", "#F1E6D0"),
    ("rubber", "#26282F", "#383B45"),
    ("snow_flat", "#E9F0F8", "#F4F8FC"),
]
CI = {k: i for i, (k, _, _) in enumerate(PAL)}
NCOL = 32
NEON = {"StartPad": "#5CF2FF", "StartArch": "#5CF2FF", "FinishArch": "#FF4F7B", "Ramp_Kicker": "#5CF2FF"}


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
    os.makedirs(OUT, exist_ok=True)
    W, H = NCOL * 32, 256
    img = bpy.data.images.get("props_palette.png")
    if img: bpy.data.images.remove(img)
    img = bpy.data.images.new("props_palette.png", W, H, alpha=False)
    px = [0.0] * (W * H * 4)
    cols = []
    for i in range(NCOL):
        if i < len(PAL): cols.append((_h(PAL[i][1]), _h(PAL[i][2])))
        else: cols.append(([1, 0, 1], [1, 0, 1]))
    for y in range(H):
        t = y / (H - 1); t = t * t * (3 - 2 * t) * 0.6 + t * 0.4
        for i in range(NCOL):
            b, tp = cols[i]
            c = [b[k] + (tp[k] - b[k]) * t for k in range(3)]
            for x in range(i * 32, i * 32 + 32):
                o = (y * W + x) * 4
                px[o] = c[0]; px[o + 1] = c[1]; px[o + 2] = c[2]; px[o + 3] = 1.0
    img.pixels = px
    img.filepath_raw = ATLAS; img.file_format = "PNG"; img.save()
    img.filepath = ATLAS
    return ATLAS


def mat_props():
    m = bpy.data.materials.get("M_Props")
    if m: return m
    m = bpy.data.materials.new("M_Props"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    img = bpy.data.images.get("props_palette.png") or bpy.data.images.load(ATLAS)
    tex.image = img; tex.interpolation = "Linear"
    nt.links.new(tex.outputs["Color"], bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = 0.62
    nt.links.new(bs.outputs[0], out.inputs[0])
    return m


def mat_neon(pid):
    name = "M_" + pid + "_Neon"
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = lin(NEON[pid]); em.inputs["Strength"].default_value = 4.0
    nt.links.new(em.outputs[0], out.inputs[0])
    m.diffuse_color = lin(NEON[pid])
    return m


# ------------------------------------------------------------------ geometry builder
class Obj:
    def __init__(s): s.v = []; s.f = []; s.c = []; s.sm = []

    def add_bm(s, bm, col, M=None, smooth=False, colfn=None, recalc=True):
        M = M or Matrix()
        if recalc: bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        lay = bm.faces.layers.int.get("c")
        base = len(s.v)
        bm.verts.index_update()
        for v in bm.verts: s.v.append(M @ v.co)
        R = M.to_3x3()
        for f in bm.faces:
            s.f.append([base + v.index for v in f.verts])
            k = col
            if lay is not None and f[lay] > 0: k = PAL[f[lay] - 1][0]
            if colfn:
                k = colfn(M @ f.calc_center_median(), (R @ f.normal).normalized(), k) or k
            s.c.append(k); s.sm.append(smooth)
        bm.free()

    def tris(s): return sum(len(f) - 2 for f in s.f)


def XF(c=(0, 0, 0), r=(0, 0, 0), sc=None):
    M = Matrix.Translation(Vector(c)) @ Euler(r).to_matrix().to_4x4()
    if sc: M = M @ Matrix.Diagonal(Vector((sc[0], sc[1], sc[2], 1.0)))
    return M


def _bevel(bm, off):
    if off <= 0: return
    try:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=off, offset_type="OFFSET", profile_type="SUPERELLIPSE",
                        segments=1, profile=0.5, affect="EDGES", clamp_overlap=True)
    except Exception as e:
        print("bevel", e)


def box(o, col, c, size, bev=0.0, r=(0, 0, 0), smooth=False, colfn=None):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    _bevel(bm, min(bev, min(size) * 0.45))
    o.add_bm(bm, col, XF(c, r), smooth, colfn)


def cyl(o, col, c, r, h, n=8, r2=None, rot=(0, 0, 0), smooth=False, colfn=None):
    """cylinder/cone with its base at c (local), axis along local Z"""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=n, radius1=r,
                          radius2=r if r2 is None else r2, depth=h)
    bmesh.ops.translate(bm, vec=(0, 0, h / 2), verts=bm.verts)
    o.add_bm(bm, col, XF(c, rot), smooth, colfn)


def ball(o, col, c, r, u=10, v=7, sc=(1, 1, 1), smooth=True, colfn=None):
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=r)
    o.add_bm(bm, col, XF(c, (0, 0, 0), sc), smooth, colfn)


def raw(o, col, verts, faces, M=None, smooth=False, colfn=None, cols=None):
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in verts]
    lay = bm.faces.layers.int.new("c")
    for i, f in enumerate(faces):
        try:
            ff = bm.faces.new([vs[j] for j in f])
            if cols: ff[lay] = CI[cols[i]] + 1
        except ValueError: pass
    o.add_bm(bm, col, M, smooth, colfn)


def prism(o, col, pts2d, y0, y1, M=None, colfn=None):
    """extrude a convex XZ polygon from y0 to y1"""
    n = len(pts2d)
    vs = [(x, y0, z) for x, z in pts2d] + [(x, y1, z) for x, z in pts2d]
    fs = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n; fs.append([i, j, n + j, n + i])
    raw(o, col, vs, fs, M, colfn=colfn)


def dome(o, cx, cy, rx, ry, h, seed, seg=12, col="snow", z0=0.0, smooth=True):
    """soft snow mound, buried skirt, closed bottom"""
    rnd = random.Random(seed)
    prof = [(1.06, -0.35), (1.0, 0.0), (0.86, 0.42), (0.62, 0.78), (0.32, 0.96)]
    noise = [1 + rnd.uniform(-0.09, 0.09) for _ in range(seg)]
    vs = []
    for rf, zf in prof:
        for k in range(seg):
            a = 2 * math.pi * k / seg
            vs.append((cx + math.cos(a) * rx * rf * noise[k], cy + math.sin(a) * ry * rf * noise[k], z0 + zf * h))
    top = len(vs); vs.append((cx, cy, z0 + h)); bot = len(vs); vs.append((cx, cy, z0 - 0.35 * h))
    fs = []
    for r in range(len(prof) - 1):
        for k in range(seg):
            a, b = r * seg + k, r * seg + (k + 1) % seg
            fs.append([a, b, b + seg, a + seg])
    L = (len(prof) - 1) * seg
    for k in range(seg):
        fs.append([L + k, L + (k + 1) % seg, top]); fs.append([(k + 1) % seg, k, bot])
    raw(o, col, vs, fs, smooth=smooth)


def snow_top(thr=0.55):
    def f(cen, nrm, k):
        return "snow" if nrm.z > thr else None
    return f


# ------------------------------------------------------------------ props
def pine_tier(o, z0, th, r, rot, snow, spikes=7, droop=0.12):
    """one chunky cone tier: jagged skirt (tips droop), solid body, cap.
    Snow version: whole upper surface white, green only the skirt rim and the underside."""
    n = spikes * 2
    def ring(rf, zf, inner=0.84, tipdrop=0.0):
        pts = []
        for k in range(n):
            a = rot + math.pi * k / spikes
            tip = k % 2 == 0
            rr = r * rf * (1.0 if tip else inner)
            pts.append((math.cos(a) * rr, math.sin(a) * rr, z0 + zf * th - (tipdrop * th if tip else 0.0)))
        return pts
    outer = ring(1.0, 0.0, tipdrop=droop)
    rim = ring(0.80, 0.16, 0.86, tipdrop=droop * 0.4)
    mid = ring(0.36, 0.55, 0.92)
    vs = outer + rim + mid + [(0, 0, z0 + th), (0, 0, z0 + 0.12 * th)]
    ap, uc = 3 * n, 3 * n + 1
    fs, cs = [], []
    top = "snow" if snow else "pine_lt"
    for k in range(n):
        j = (k + 1) % n
        fs.append([uc, j, k]); cs.append("pine_dk")
        fs.append([k, j, n + j, n + k]); cs.append("pine")
        fs.append([n + k, n + j, 2 * n + j, 2 * n + k]); cs.append(top if snow else "pine")
        fs.append([2 * n + k, 2 * n + j, ap]); cs.append(top)
    raw(o, "pine", vs, fs, cols=cs)


PINES = {  # H, tiers, base radius, top radius frac, trunk h, trunk r, droop, seed
    "Pine_S": (8.0, 3, 3.2, 0.42, 1.0, 0.45, 0.16, 11),
    "Pine_M": (14.0, 4, 4.2, 0.36, 1.4, 0.60, 0.13, 22),
    "Pine_L": (22.0, 5, 4.8, 0.30, 2.0, 0.75, 0.10, 33),
}


def build_pine(o, pid, snow):
    H, tiers, rb, rtf, trh, trr, droop, seed = PINES[pid]
    rnd = random.Random(seed)
    cyl(o, "trunk", (0, 0, -0.3), trr, trh + 1.2, n=6, r2=trr * 0.75)
    canopy = H - trh
    th = canopy / (tiers * 0.72)
    if tiers == 1: th = canopy
    for i in range(tiers):
        t = i / (tiers - 1)
        r = rb * (1 - t * (1 - rtf))
        z0 = trh + i * (canopy - th) / (tiers - 1)
        pine_tier(o, z0, th, r, rnd.random() * math.pi, snow, droop=droop)
    if snow:  # little snow mound hides the trunk/ground joint
        dome(o, 0, 0, trr * 2.4, trr * 2.4, 0.55, seed, seg=8, col="snow")


def rock_part(o, c, size, seed, subdiv=2, jitter=0.2, snow_t=0.35):
    """faceted boulder: jittered icosphere, flat buried base, snow cap = upward faces pushed out"""
    rnd = random.Random(seed)
    sx, sy, sz = size
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    # coarse facets: merge jitter per vertex, then squash
    for v in bm.verts:
        k = 1 + rnd.uniform(-jitter, jitter)
        v.co *= k
        v.co.x *= sx / 2; v.co.y *= sy / 2; v.co.z *= sz / 2
        v.co.z = max(v.co.z, -0.3 * sz) + 0.3 * sz
    bm.normal_update()
    lay = bm.faces.layers.int.new("c")
    snowv = set()
    for i, f in enumerate(bm.faces):
        n = f.normal
        if n.z > 0.5 and f.calc_center_median().z > 0.42 * sz:
            f[lay] = CI["snow"] + 1; snowv.update(f.verts)
        else:
            f[lay] = CI["rock" if (i * 7 + seed) % 3 else "rock_b"] + 1
    cx = Vector((0, 0, 0))
    for v in snowv:  # thicken the cap so it reads as a separate soft layer
        d = Vector((v.co.x, v.co.y, 0)) * 0.05
        v.co += d + Vector((0, 0, snow_t))
    o.add_bm(bm, "rock", XF(c))


def build_rock(o, pid):
    if pid == "Rock_A":
        rock_part(o, (0, 0, 0), (4.2, 3.6, 3.0), 5, jitter=0.16, snow_t=0.32)
    elif pid == "Rock_B":
        rock_part(o, (-0.6, 0, 0), (5.4, 4.4, 3.6), 9, jitter=0.18, snow_t=0.38)
        rock_part(o, (2.6, 1.3, 0), (2.4, 2.2, 1.7), 13, jitter=0.2, snow_t=0.24)
        rock_part(o, (1.8, -1.9, 0), (1.5, 1.4, 1.1), 17, jitter=0.2, snow_t=0.18)
    else:  # tall crag
        rock_part(o, (0, 0, 0), (4.6, 4.0, 7.6), 21, jitter=0.22, snow_t=0.45)
        rock_part(o, (2.3, 0.8, 0), (2.6, 2.4, 3.0), 27, jitter=0.2, snow_t=0.28)


def build_drift(o, pid):
    if pid == "Drift_A":
        dome(o, 0, 0, 6.0, 3.0, 2.4, 3, seg=14)
        dome(o, 3.6, 0.8, 2.6, 1.9, 1.5, 4, seg=10)
    else:
        dome(o, -3.0, 0, 6.5, 3.6, 3.4, 7, seg=14)
        dome(o, 4.0, -0.4, 5.0, 3.0, 2.6, 8, seg=14)
        dome(o, 8.6, 0.6, 2.4, 1.8, 1.3, 9, seg=10)


def build_snowman(o):
    ball(o, "snow", (0, 0, 1.45), 1.65, u=12, v=8, sc=(1, 1, 0.94))
    ball(o, "snow", (0, 0, 3.75), 1.2, u=12, v=8, sc=(1, 1, 0.95))
    ball(o, "snow", (0, 0, 5.45), 0.88, u=12, v=8)
    cyl(o, "orange", (0, 0.8, 5.42), 0.17, 0.95, n=6, r2=0.02, rot=(-math.pi / 2, 0, 0))
    for x in (-0.32, 0.32): box(o, "coal", (x, 0.78, 5.72), (0.2, 0.12, 0.2), bev=0.04)
    for z in (3.35, 3.85, 4.3): box(o, "coal", (0, 1.15 - (abs(z - 3.8) * 0.12), z), (0.22, 0.14, 0.22), bev=0.04)
    # scarf + tail
    cyl(o, "red", (0, 0, 4.55), 0.98, 0.38, n=10)
    box(o, "red", (0.55, 0.78, 4.05), (0.38, 0.14, 1.0), bev=0.04, r=(0.15, 0, -0.25))
    # beanie + pompom
    cyl(o, "red", (0, 0, 5.85), 0.84, 0.55, n=10, r2=0.62)
    cyl(o, "white", (0, 0, 5.78), 0.9, 0.22, n=10)
    ball(o, "white", (0, 0, 6.6), 0.24, u=6, v=4, smooth=False)
    # twig arms
    for s in (-1, 1):
        box(o, "trunk", (s * 1.75, 0, 4.25), (1.6, 0.14, 0.14), r=(0, s * -0.45, 0))
        box(o, "trunk", (s * 2.45, 0.05, 4.75), (0.5, 0.11, 0.11), r=(0, s * -1.1, 0.2))
    dome(o, 0, 0, 2.1, 2.1, 0.45, 2, seg=10)


def build_fence(o):
    # 8-stud segment: posts at x=-4 and x=0, rails span -4..+4 -> tile every 8 studs (add one extra post at the end of a run)
    for x in (-4.0, 0.0):
        box(o, "wood", (x, 0, 1.75), (0.62, 0.62, 3.5), bev=0.07)
        box(o, "snow", (x, 0, 3.6), (0.76, 0.76, 0.3), bev=0.1)
    for z, t in ((1.25, "wood_b"), (2.6, "wood_b")):
        box(o, t, (0, 0.38, z), (8.0, 0.22, 0.55), bev=0.04)
    box(o, "snow", (0, 0.38, 2.94), (7.9, 0.34, 0.16), bev=0.06)
    box(o, "snow", (0, 0.38, 1.59), (7.9, 0.32, 0.12), bev=0.05)


def build_flag(o, col):
    cyl(o, col, (0, 0, -0.4), 0.11, 6.4, n=6)
    cyl(o, "white", (0, 0, 5.75), 0.13, 0.4, n=6)
    # banner in two angled halves (flutter)
    box(o, col, (0.52, 0.03, 4.7), (0.9, 0.07, 1.35), bev=0.02, r=(0, 0, -0.12))
    box(o, col, (1.38, 0.17, 4.62), (0.86, 0.07, 1.25), bev=0.02, r=(0, 0, 0.18))
    box(o, "white", (0.95, 0.12, 4.7), (1.75, 0.09, 0.22), bev=0.02, r=(0, 0, 0.02))
    dome(o, 0, 0, 0.7, 0.7, 0.35, 1, seg=8)


def build_netting(o):
    L, Hn = 12.0, 4.0
    for x in (-6.0, 0.0, 6.0):
        cyl(o, "white", (x, 0, -0.3), 0.16, Hn + 0.7, n=6)
        cyl(o, "net", (x, 0, Hn - 0.1), 0.18, 0.5, n=6)
    for i in range(5):
        z = 0.55 + i * (Hn - 0.7) / 4
        box(o, "net", (0, 0.2, z), (L, 0.07, 0.16 if i in (0, 4) else 0.1))
    for i in range(17):
        x = -L / 2 + 0.35 + i * (L - 0.7) / 16
        box(o, "net", (x, 0.2, 0.55 + (Hn - 0.7) / 2), (0.08, 0.06, Hn - 0.7))
    box(o, "net", (0, 0.2, Hn - 0.05), (L + 0.2, 0.12, 0.3))
    dome(o, -3.0, 0.3, 3.4, 0.9, 0.7, 5, seg=10)
    dome(o, 3.4, 0.3, 3.0, 0.8, 0.55, 6, seg=10)


def build_hut(o):
    W, D = 9.0, 7.0; bh = 0.5; lh = 0.75; n = 7; t = 0.7; ext = 0.45
    box(o, "stone", (0, 0, bh / 2), (W + 0.6, D + 0.6, bh), bev=0.1)
    top = bh + lh * n
    win = (2.6, 2.6)  # front window x half-width extent
    for i in range(n):
        zc = bh + lh * i + lh / 2
        tone = "wood" if i % 2 == 0 else "wood_b"
        # log-cabin corners: even courses -> front/back logs stick out, odd -> side logs stick out
        if i % 2 == 0: lx, ly = W + 2 * ext, D - 2 * t
        else: lx, ly = W - 2 * t, D + 2 * ext
        # front wall (+Y) with counter window on courses 3..5
        yF, yB = D / 2 - t / 2, -D / 2 + t / 2
        if 3 <= i <= 5:
            seg = ((-lx / 2, -win[0]), (win[1], lx / 2))
            for a, b in seg:
                box(o, tone, ((a + b) / 2, yF, zc), (b - a, t, lh * 0.96))
        else:
            box(o, tone, (0, yF, zc), (lx, t, lh * 0.96))
        box(o, tone, (0, yB, zc), (lx, t, lh * 0.96))
        # side walls (+X has a small glass window on courses 3..4)
        xR, xL = W / 2 - t / 2, -W / 2 + t / 2
        if 3 <= i <= 4:
            for a, b in ((-ly / 2, -1.0), (1.0, ly / 2)):
                box(o, tone, (xR, (a + b) / 2, zc), (t, b - a, lh * 0.96))
        else:
            box(o, tone, (xR, 0, zc), (t, ly, lh * 0.96))
        box(o, tone, (xL, 0, zc), (t, ly, lh * 0.96))
    # side window: glass + frame
    zw0, zw1 = bh + lh * 3, bh + lh * 5
    box(o, "glass", (W / 2 - t / 2, 0, (zw0 + zw1) / 2), (0.12, 2.0, zw1 - zw0))
    for y in (-1.05, 1.05): box(o, "wood_lt", (W / 2 + 0.02, y, (zw0 + zw1) / 2), (0.22, 0.2, zw1 - zw0 + 0.3))
    box(o, "wood_lt", (W / 2 + 0.05, 0, zw0 - 0.08), (0.4, 2.5, 0.18))
    box(o, "wood_lt", (W / 2 + 0.02, 0, (zw0 + zw1) / 2), (0.16, 2.0, 0.12))
    box(o, "snow", (W / 2 + 0.12, 0, zw0 + 0.04), (0.42, 2.4, 0.14), bev=0.05)
    # interior floor + back shelf (seen through the counter window)
    box(o, "wood_lt", (0, 0, bh + 0.05), (W - 2 * t, D - 2 * t, 0.1))
    box(o, "wood_lt", (0, -D / 2 + t + 0.4, bh + 2.6), (W - 2 * t - 0.4, 0.8, 0.15))
    # counter + brackets
    zc0 = bh + lh * 3
    box(o, "wood_lt", (0, D / 2 + 0.05, zc0 + 0.12), (5.8, 1.5, 0.24), bev=0.05)
    for x in (-2.2, 2.2): box(o, "wood", (x, D / 2 + 0.35, zc0 - 0.4), (0.25, 0.6, 0.7))
    # open top shutter = awning
    a = math.radians(22); hz = bh + lh * 6
    box(o, "wood_b", (0, D / 2 + 0.85 * math.cos(a), hz - 0.85 * math.sin(a)), (5.8, 1.7, 0.16), r=(-a, 0, 0))
    box(o, "snow", (0, D / 2 + 0.82 * math.cos(a), hz - 0.82 * math.sin(a) + 0.16), (5.6, 1.55, 0.14), bev=0.05, r=(-a, 0, 0))
    # gables
    ra = math.radians(40); peak = top + (W / 2) * math.tan(ra)
    tri = [(-W / 2, top), (W / 2, top), (0, peak)]
    prism(o, "wood", tri, D / 2 - t, D / 2)
    prism(o, "wood", tri, -D / 2, -D / 2 + t)
    # roof slabs + snow
    ov, ovf, thk, sth = 0.9, 0.9, 0.35, 0.55
    L = (W / 2 + ov) / math.cos(ra)
    for s in (1, -1):
        u = Vector((s * math.cos(ra), 0, -math.sin(ra))); nn = Vector((s * math.sin(ra), 0, math.cos(ra)))
        R = Vector((0, 0, peak))
        c = R + u * (L / 2) + nn * (thk / 2)
        box(o, "roof", c, (L, D + 2 * ovf, thk), r=(0, s * ra, 0))
        c2 = R + u * (L / 2 + 0.05) + nn * (thk + sth / 2)
        box(o, "snow", c2, (L + 0.15, D + 2 * ovf + 0.1, sth), bev=0.18, r=(0, s * ra, 0))
    box(o, "snow", (0, 0, peak + thk + 0.25), (0.95, D + 2 * ovf + 0.1, 0.95), bev=0.22, r=(0, math.radians(45), 0))
    # sign board on the front gable (SignPoint)
    box(o, "wood_lt", (0, D / 2 + 0.16, top + 1.55), (4.8, 0.3, 1.5), bev=0.06)
    box(o, "snow", (0, D / 2 + 0.2, top + 2.36), (4.9, 0.42, 0.16), bev=0.06)
    # stove pipe
    cyl(o, "metal_dk", (2.3, -1.6, peak - 2.3 * math.tan(ra) - 0.4), 0.34, 2.4, n=8)
    cyl(o, "metal_dk", (2.3, -1.6, peak - 2.3 * math.tan(ra) + 2.0), 0.5, 0.25, n=8)
    cyl(o, "snow", (2.3, -1.6, peak - 2.3 * math.tan(ra) + 2.25), 0.46, 0.18, n=8)
    # snow piles at the base (no bare wall/ground joints)
    dome(o, -W / 2 - 0.2, D / 2 + 0.6, 1.8, 1.3, 0.9, 1, seg=10)
    dome(o, W / 2 + 0.4, -D / 2 + 0.6, 1.4, 2.6, 1.1, 2, seg=10)
    dome(o, 2.6, D / 2 + 1.0, 1.3, 0.7, 0.45, 3, seg=8)
    return dict(SignPoint=(0, D / 2 + 0.32, top + 1.55))


def annulus(o, col, r0, r1, z0, z1, n=32, M=None):
    vs = []
    for z in (z0, z1):
        for r in (r0, r1):
            for k in range(n):
                a = 2 * math.pi * k / n; vs.append((math.cos(a) * r, math.sin(a) * r, z))
    fs = []
    for k in range(n):
        j = (k + 1) % n
        bi, bo, ti, to = 0, n, 2 * n, 3 * n
        fs += [[bi + k, bi + j, ti + j, ti + k], [bo + j, bo + k, to + k, to + j],
               [ti + k, ti + j, to + j, to + k], [bi + j, bi + k, bo + k, bo + j]]
    raw(o, col, vs, fs, M)


def build_startpad(o, neon):
    cyl(o, "stone", (0, 0, 0), 6.4, 0.45, n=24, r2=6.2)
    cyl(o, "white", (0, 0, 0.4), 6.0, 0.25, n=24)
    annulus(o, "metal_dk", 4.55, 5.35, 0.6, 0.66, n=32)
    cyl(o, "snow_flat", (0, 0, 0.6), 4.55, 0.08, n=24)
    annulus(neon, "white", 4.7, 5.2, 0.62, 0.78, n=32)
    for k in range(6):
        a = 2 * math.pi * k / 6 + 0.3
        dome(o, math.cos(a) * 6.5, math.sin(a) * 6.5, 1.3, 1.0, 0.35 + 0.1 * (k % 2), 40 + k, seg=8)


def build_arch(o, neon, inner, height, finish):
    hw = inner / 2 + 0.9
    for s in (-1, 1):
        x = s * hw
        box(o, "stone", (x, 0, 0.6), (2.4, 2.4, 1.2), bev=0.12)
        box(o, "wood", (x, 0, 1.2 + (height - 1.2) / 2), (1.7, 1.7, height - 1.2), bev=0.1)
        for z in (3.0, 6.0, 9.0):
            if z < height - 1: box(o, "wood_b", (x, 0, z), (1.85, 1.85, 0.3), bev=0.05)
        box(o, "snow", (x, 0, height + 1.55), (2.0, 2.0, 0.4), bev=0.15)
        # neon strip on the inner faces, front and back
        for yy in (0.62, -0.62):
            box(neon, "white", (x - s * 0.88, yy, 1.4 + (height - 2.6) / 2), (0.14, 0.24, height - 2.6))
        dome(o, x, 0, 2.2, 2.0, 0.6, 50 + s, seg=10)
    # cross beam
    box(o, "wood", (0, 0, height + 0.65), (2 * hw + 2.6, 1.5, 1.3), bev=0.1)
    box(o, "snow", (0, 0, height + 1.42), (2 * hw + 2.5, 1.55, 0.36), bev=0.14)
    # banner (text area)
    bw, bhh = inner - 2.0, 3.4 if finish else 3.0
    zc = height - bhh / 2 - 0.15
    box(o, "wood_lt", (0, 0, zc), (bw, 0.45, bhh), bev=0.08)
    for x in (-bw / 2 + 1.2, bw / 2 - 1.2):  # hangers
        box(o, "metal_dk", (x, 0, height - 0.05), (0.2, 0.2, 0.35))
    if finish:  # checker strips top and bottom, front and back (flat quads, 2 tris each)
        n = int(bw / 0.8); sq = bw / n
        for row, zr in enumerate((zc + bhh / 2 - sq / 2 - 0.08, zc - bhh / 2 + sq / 2 + 0.08)):
            for k in range(n):
                col = "coal" if (k + row) % 2 == 0 else "white"
                x0 = -bw / 2 + sq * k
                for yy in (0.235, -0.235):
                    q = [(x0, yy, zr - sq / 2), (x0 + sq, yy, zr - sq / 2), (x0 + sq, yy, zr + sq / 2), (x0, yy, zr + sq / 2)]
                    if yy < 0: q = q[::-1]
                    raw(o, col, q, [[0, 1, 2, 3]] if yy > 0 else [[0, 1, 2, 3]])
    box(neon, "white", (0, 0.26, zc - bhh / 2 - 0.12), (bw - 0.4, 0.14, 0.14))
    return dict(SignPoint=(0, 0.25, zc))


def build_lift_tower(o):
    H = 28.0
    box(o, "stone", (0, 0, 0.6), (3.2, 3.2, 1.6), bev=0.15)
    box(o, "snow", (0, 0, 1.45), (3.3, 3.3, 0.3), bev=0.12)
    cyl(o, "metal", (0, 0, 1.4), 1.25, H - 1.4, n=8, r2=0.85)
    # ladder
    for x in (-0.35, 0.35): box(o, "metal_dk", (x, 1.15, 1.4 + (H - 4) / 2), (0.12, 0.12, H - 4))
    for i in range(9): box(o, "metal_dk", (0, 1.15, 3 + i * 2.5), (0.7, 0.1, 0.1))
    # head
    box(o, "metal", (0, 0, H + 0.3), (2.0, 2.0, 1.0), bev=0.12)
    box(o, "metal_dk", (0, 0, H + 1.1), (12.4, 1.2, 1.1), bev=0.1)
    box(o, "snow", (0, 0, H + 1.75), (12.2, 1.25, 0.26), bev=0.1)
    pts = {}
    for s in (-1, 1):
        x = s * 5.6
        box(o, "metal_dk", (x, 0, H + 0.3), (0.3, 3.6, 0.3))
        for y in (-1.1, 1.1):
            cyl(o, "rubber", (x - 0.15, y, H - 0.2), 0.42, 0.3, n=10, rot=(0, math.pi / 2, 0))
        pts["Cable" + ("L" if s < 0 else "R")] = (x, 0, H + 0.25)
    dome(o, 0, 0, 2.6, 2.6, 0.6, 61, seg=10)
    return pts


def build_lift_chair(o):
    # origin = cable grip, chair hangs down (-Z)
    box(o, "metal_dk", (0, 0, -0.2), (0.5, 1.2, 0.6), bev=0.06)
    box(o, "metal", (0, 0, -3.2), (0.22, 0.22, 5.6))
    box(o, "metal", (0, -0.55, -6.05), (0.22, 1.3, 0.22))
    box(o, "metal", (0, -1.2, -6.0), (4.6, 0.22, 0.22))
    for x in (-2.2, 2.2):
        box(o, "metal", (x, -1.2, -6.7), (0.18, 0.18, 1.4))
        box(o, "metal", (x, -0.3, -7.45), (0.18, 1.9, 0.18))
        box(o, "seat", (x, -0.3, -6.75), (0.25, 1.6, 0.18), bev=0.05)            # armrests
    box(o, "seat", (0, -0.3, -7.2), (4.4, 1.8, 0.32), bev=0.1)
    box(o, "seat", (0, -1.25, -6.35), (4.4, 0.3, 1.6), bev=0.1, r=(-0.18, 0, 0))
    # safety bar raised (resting above the backrest)
    box(o, "metal_dk", (0, -0.9, -5.15), (4.5, 0.14, 0.14))
    for x in (-2.2, 2.2): box(o, "metal_dk", (x, -0.5, -5.15), (0.12, 0.9, 0.12))
    box(o, "snow", (0, -0.25, -7.0), (4.2, 1.5, 0.1), bev=0.04)
    return dict(CablePoint=(0, 0, 0))


def build_ramp(o, neon):
    L, W, Hh = 30.0, 12.0, 6.0
    N = 10
    prof = []
    for i in range(N + 1):
        t = i / N; prof.append((-L / 2 + t * L, Hh * t ** 1.85))
    back = (L / 2 + 3.2, 0.0)
    pts = prof + [back]
    # cross-section: top width W, base flared to W + 2*fl
    fl = 1.4
    vs = []
    for y, z in pts:
        f = fl * min(1.0, z / Hh + 0.05) if z > 0 else 0.0
        vs += [(-W / 2 - f, y, 0.0), (-W / 2, y, z), (W / 2, y, z), (W / 2 + f, y, 0.0)]
    fs, cs = [], []
    m = len(pts)
    for i in range(m - 1):
        a, b = 4 * i, 4 * (i + 1)
        fs.append([a + 1, a + 2, b + 2, b + 1]); cs.append("snow" if i < m - 2 else "snow_side")
        fs.append([a, a + 1, b + 1, b]); cs.append("snow_side")
        fs.append([a + 2, a + 3, b + 3, b + 2]); cs.append("snow_side")
        fs.append([a, b, b + 3, a + 3]); cs.append("snow_side")
    # drop degenerate first quads (z=0 at start): keep, they are zero-area -> remove via cleanup
    raw(o, "snow", vs, fs, cols=cs)
    # wooden lip edge (front face) + neon strip lying on the snow just before the lip
    y_lip, z_lip = prof[-1]
    box(o, "wood_b", (0, y_lip + 0.35, z_lip - 0.45), (W + 0.3, 0.7, 0.9), bev=0.06)
    y2, z2 = prof[-2]
    sl = math.atan2(z_lip - z2, y_lip - y2)
    yc = y_lip - 1.1; zc = z2 + (z_lip - z2) * (yc - y2) / (y_lip - y2)
    box(neon, "white", (0, yc, zc + 0.06), (W - 0.8, 0.8, 0.14), r=(sl, 0, 0))
    # side marker poles at the lip (readable from the approach)
    for x in (-W / 2 - 0.6, W / 2 + 0.6):
        cyl(o, "orange", (x, y_lip - 0.6, -0.3), 0.18, z_lip + 2.6, n=6)
        cyl(o, "white", (x, y_lip - 0.6, z_lip + 1.4), 0.2, 0.45, n=6)
    # snow mounds where the kicker meets the ground
    dome(o, -W / 2 - 1.8, 4.0, 1.6, 4.5, 1.6, 71, seg=10)
    dome(o, W / 2 + 1.8, 2.0, 1.5, 4.0, 1.4, 72, seg=10)


def build_leaderboard(o, screen):
    Wb, Hb, z0 = 16.0, 9.6, 3.0
    for x in (-Wb / 2 - 0.4, Wb / 2 + 0.4):
        box(o, "wood", (x, 0, (z0 + Hb + 1.2) / 2), (1.0, 1.0, z0 + Hb + 1.2), bev=0.08)
        dome(o, x, 0, 1.6, 1.4, 0.6, 80 + int(x), seg=8)
    box(o, "wood", (0, 0, z0 + Hb / 2), (Wb, 0.5, Hb))
    # frame planks
    box(o, "wood_b", (0, 0.2, z0 + 0.25), (Wb + 0.3, 0.6, 0.5), bev=0.06)
    box(o, "wood_b", (0, 0.2, z0 + Hb - 0.25), (Wb + 0.3, 0.6, 0.5), bev=0.06)
    for x in (-Wb / 2 + 0.25, Wb / 2 - 0.25): box(o, "wood_b", (x, 0.2, z0 + Hb / 2), (0.5, 0.6, Hb - 0.2), bev=0.06)
    box(o, "snow", (0, 0.2, z0 - 0.02), (Wb + 0.2, 0.5, 0.14), bev=0.05)
    # little roof
    ra = math.radians(18); w2 = Wb / 2 + 1.4; Lr = w2 / math.cos(ra); peak = z0 + Hb + 0.4 + w2 * math.tan(ra)
    for s in (1, -1):
        u = Vector((s * math.cos(ra), 0, -math.sin(ra))); nn = Vector((s * math.sin(ra), 0, math.cos(ra)))
        R = Vector((0, 0, peak))
        box(o, "roof", R + u * (Lr / 2) + nn * 0.15, (Lr, 2.0, 0.3), r=(0, s * ra, 0))
        box(o, "snow", R + u * (Lr / 2) + nn * 0.5, (Lr + 0.1, 2.1, 0.42), bev=0.15, r=(0, s * ra, 0))
    prism(o, "wood", [(-w2 + 1.3, z0 + Hb), (w2 - 1.3, z0 + Hb), (0, peak - 0.05)], -0.25, 0.25)
    # screen plane (SurfaceGui target), thin box so the bounding box is not zero-thick
    box(screen, "paper", (0, 0.275, z0 + Hb / 2), (Wb - 1.0, 0.05, Hb - 1.0))
    return dict()


# ------------------------------------------------------------------ assembly
PROPS = ["Pine_S", "Pine_M", "Pine_L", "Pine_S_Snow", "Pine_M_Snow", "Pine_L_Snow",
         "Rock_A", "Rock_B", "Rock_C", "Drift_A", "Drift_B",
         "Snowman", "Fence", "Flag_Red", "Flag_Blue", "Netting",
         "Hut", "StartPad", "StartArch", "FinishArch", "LiftTower", "LiftChair",
         "Ramp_Kicker", "LeaderBoardFrame"]
STATS = {}


def finish(o, name, coll, parent, mat, zr=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in o.v], [], o.f)
    zs = [v.z for v in o.v]; z0, z1 = (min(zs), max(zs)) if zr is None else zr
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        k = o.c[p.index]; u = (CI[k] + 0.5) / NCOL
        p.use_smooth = o.sm[p.index]
        for li in p.loop_indices:
            z = me.vertices[me.loops[li].vertex_index].co.z
            t = 0.0 if z1 - z0 < 1e-6 else max(0.0, min(1.0, (z - z0) / (z1 - z0)))
            uv.data[li].uv = (u, 0.04 + 0.92 * t)
    me.materials.append(mat)
    me.validate(); me.update()
    ob = bpy.data.objects.new(name, me); coll.objects.link(ob); ob.parent = parent; ob["sb_prop"] = 1
    return ob


def empty(name, loc, parent, coll, size=0.4):
    e = bpy.data.objects.new(name, None); e.empty_display_type = "SPHERE"; e.empty_display_size = size
    e.location = loc; e.parent = parent; coll.objects.link(e); e["sb_prop"] = 1; e["export_name"] = name
    return e


def build_prop(pid):
    coll = bpy.data.collections.new("Prop_" + pid); bpy.context.scene.collection.children.link(coll)
    root = bpy.data.objects.new(pid, None); root.empty_display_type = "PLAIN_AXES"; coll.objects.link(root)
    root["sb_prop"] = 1
    o, neon, scr = Obj(), Obj(), Obj()
    pts = {}
    if pid.startswith("Pine"):
        build_pine(o, pid.replace("_Snow", ""), pid.endswith("_Snow"))
    elif pid.startswith("Rock"): build_rock(o, pid)
    elif pid.startswith("Drift"): build_drift(o, pid)
    elif pid == "Snowman": build_snowman(o)
    elif pid == "Fence": build_fence(o)
    elif pid == "Flag_Red": build_flag(o, "red")
    elif pid == "Flag_Blue": build_flag(o, "blue")
    elif pid == "Netting": build_netting(o)
    elif pid == "Hut": pts = build_hut(o)
    elif pid == "StartPad": build_startpad(o, neon)
    elif pid == "StartArch": pts = build_arch(o, neon, 16.0, 12.0, False)
    elif pid == "FinishArch": pts = build_arch(o, neon, 20.0, 13.0, True)
    elif pid == "LiftTower": pts = build_lift_tower(o)
    elif pid == "LiftChair": pts = build_lift_chair(o)
    elif pid == "Ramp_Kicker": build_ramp(o, neon)
    elif pid == "LeaderBoardFrame": build_leaderboard(o, scr)
    objs = [finish(o, pid + "_Mesh", coll, root, mat_props())]
    if neon.f: objs.append(finish(neon, pid + "_Neon", coll, root, mat_neon(pid)))
    if scr.f: objs.append(finish(scr, "ScreenPlane", coll, root, mat_props(), zr=(-1, 30)))
    for ob in objs:  # weld + clean
        bm = bmesh.new(); bm.from_mesh(ob.data)
        bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=bm.edges)
        bm.to_mesh(ob.data); bm.free()
    for nm, p in pts.items(): empty(nm, p, root, coll)
    tris = {ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in objs}
    xs = [v.co for ob in objs for v in ob.data.vertices]
    mn = Vector((min(v.x for v in xs), min(v.y for v in xs), min(v.z for v in xs)))
    mx = Vector((max(v.x for v in xs), max(v.y for v in xs), max(v.z for v in xs)))
    size = mx - mn
    STATS[pid] = dict(tris=tris, size=[round(size.x, 1), round(size.z, 1), round(size.y, 1)],
                      empties={k: [round(v, 2) for v in p] for k, p in pts.items()})
    return root


def clear_props():
    for o in list(bpy.data.objects):
        if o.get("sb_prop"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Prop_"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)


def build_all():
    clear_props(); STATS.clear()
    x = 0.0
    for pid in PROPS:
        r = build_prop(pid)
        w = STATS[pid]["size"][0]
        r.location = (x + w / 2, 0, 0); x += w + 6
    return STATS


def _solo(pid):
    for p in PROPS:
        lc = bpy.context.view_layer.layer_collection.children.get("Prop_" + p)
        if lc: lc.exclude = (pid is not None and p != pid)


def export_prop(pid):
    _solo(pid)
    root = bpy.data.objects[pid]; keep = root.location.copy(); root.location = (0, 0, 0)
    kids = list(root.children)
    renamed = []
    for k in kids:
        en = k.get("export_name")
        if en and k.name != en:
            other = bpy.data.objects.get(en)
            if other: other.name = en + "_tmp"; renamed.append(other)
            k.name = en
    bpy.ops.object.select_all(action="DESELECT")
    for ob in [root] + kids: ob.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, pid + ".fbx"), use_selection=True,
                             object_types={"MESH", "EMPTY"}, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE",
                             path_mode="COPY", embed_textures=True, bake_space_transform=False,
                             use_triangles=True)
    root.location = keep
    return pid


def export_all():
    for pid in PROPS: export_prop(pid)
    _solo(None)


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "props.blend"))


# ------------------------------------------------------------------ preview render
def scale_dummy(coll):
    """grey R15-sized block figure (5 studs), render only"""
    o = Obj()
    box(o, "metal", (-0.5, 0, 1.0), (0.9, 0.9, 2.0), bev=0.08); box(o, "metal", (0.5, 0, 1.0), (0.9, 0.9, 2.0), bev=0.08)
    box(o, "metal", (0, 0, 2.95), (2.0, 1.0, 1.9), bev=0.1)
    box(o, "metal", (-1.5, 0, 2.95), (0.9, 0.9, 1.9), bev=0.08); box(o, "metal", (1.5, 0, 2.95), (0.9, 0.9, 1.9), bev=0.08)
    box(o, "white", (0, 0, 4.45), (1.15, 1.15, 1.1), bev=0.2)
    ob = finish(o, "ScaleDummy", coll, None, mat_props()); ob["sb_prop"] = 0; ob["sb_rig"] = 1
    return ob


def setup_render():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = 900
    sc.eevee.taa_render_samples = 48
    try: sc.view_settings.view_transform = "Standard"
    except Exception: pass
    w = sc.world or bpy.data.worlds.new("World"); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = lin("#A9C6E8"); bg.inputs[1].default_value = 1.0
    rig = bpy.data.collections.get("RenderRig") or bpy.data.collections.new("RenderRig")
    if rig.name not in sc.collection.children: sc.collection.children.link(rig)
    def light(name, energy, rot, ang, col):
        ob = bpy.data.objects.get(name)
        if not ob:
            d = bpy.data.lights.new(name, "SUN"); ob = bpy.data.objects.new(name, d); rig.objects.link(ob); ob["sb_rig"] = 1
        ob.data.energy = energy; ob.rotation_euler = [math.radians(a) for a in rot]
        ob.data.angle = math.radians(ang); ob.data.color = col
        return ob
    light("Key", 3.4, (48, 0, 150), 6, (1.0, 0.96, 0.9))
    light("Fill", 0.9, (65, 0, -60), 30, (0.82, 0.88, 1.0))
    if not bpy.data.objects.get("Ground"):
        me = bpy.data.meshes.new("Ground"); me.from_pydata([(-400, -400, 0), (400, -400, 0), (400, 400, 0), (-400, 400, 0)], [], [[0, 1, 2, 3]])
        g = bpy.data.objects.new("Ground", me); rig.objects.link(g); g["sb_rig"] = 1
        m = bpy.data.materials.new("M_Ground"); m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = lin("#DCE7F3")
        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
        me.materials.append(m)
    if not bpy.data.objects.get("ScaleDummy"): scale_dummy(rig)
    cam = bpy.data.objects.get("Cam")
    if not cam:
        cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); rig.objects.link(cam); cam["sb_rig"] = 1
    cam.data.lens = 50; sc.camera = cam
    try:
        ng = bpy.data.node_groups.get("SB_Comp")
        if not ng:
            ng = bpy.data.node_groups.new("SB_Comp", "CompositorNodeTree")
            rl = ng.nodes.new("CompositorNodeRLayers"); gl = ng.nodes.new("CompositorNodeGlare")
            ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
            go = ng.nodes.new("NodeGroupOutput")
            ng.links.new(rl.outputs["Image"], gl.inputs["Image"]); ng.links.new(gl.outputs["Image"], go.inputs[0])
            gl.inputs["Type"].default_value = "Bloom"; gl.inputs["Threshold"].default_value = 2.0
            gl.inputs["Strength"].default_value = 0.6; gl.inputs["Size"].default_value = 0.4
        sc.compositing_node_group = ng
    except Exception as e: print("glare", e)


def render_prop(pid, res=900):
    _solo(pid)
    sc = bpy.context.scene; sc.render.resolution_x = sc.render.resolution_y = res
    cam = bpy.data.objects["Cam"]; root = bpy.data.objects[pid]
    keep = root.location.copy(); root.location = (0, 0, 0)
    zoff = 0.0
    if pid == "LiftChair": zoff = 9.0
    root.location = (0, 0, zoff)
    bpy.context.view_layer.update()
    pts = [ob.matrix_world @ v.co for ob in root.children if ob.type == "MESH" for v in ob.data.vertices]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    dm = bpy.data.objects["ScaleDummy"]; dm.location = (mn.x - 2.2, mx.y - 1.0 if mx.y - mn.y > 3 else 0, 0)
    mn.x = min(mn.x, dm.location.x - 1.6); mx.z = max(mx.z, 5.0)
    c = (mn + mx) / 2; rad = (mx - mn).length / 2
    d = Vector((0.62, 1.0, 0.52)).normalized()
    fov = 2 * math.atan(18 / cam.data.lens)
    dist = rad / math.sin(fov / 2) * 0.98
    cam.location = c + d * dist
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    os.makedirs(SHOTS, exist_ok=True)
    sc.render.filepath = os.path.join(SHOTS, pid + ".png"); bpy.ops.render.render(write_still=True)
    root.location = keep
    return pid


def render_all():
    for pid in PROPS: render_prop(pid)
    _solo(None)
