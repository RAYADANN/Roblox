# Snowboard boards: build 8 low-poly boards in Blender 5.x, export FBX, render previews.
# Usage inside Blender (Python console / MCP):
#   ROOT = r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT + r"\tools\blender\boards_build.py").read())
#   build_all(); export_all(); save_blend()          # textures first: python3 tools/blender/boards_textures.py assets/models/boards
#   setup_render(); render_board("Rookie")
# Space: 1 Blender unit = 1 stud. Nose +Y (FBX: axis_forward=-Z, axis_up=Y -> nose looks along -Z / LookVector in Roblox).
import bpy, bmesh, math, os, sys, importlib
from mathutils import Vector, Matrix

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
OUT = os.path.join(ROOT, "assets", "models", "boards")
SHOTS = os.path.join(ROOT, "docs", "reports", "shots", "boards")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import boards_spec as S
importlib.reload(S)

TOPZ = S.T_EDGE + S.T_WALL + S.T_TOP


def hexrgb(h):
    h = h.lstrip("#"); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1.0]


# ------------------------------------------------------------------ materials
def mat_atlas(bid):
    name = "M_" + bid
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); bs = nt.nodes.new("ShaderNodeBsdfPrincipled")
    tex = nt.nodes.new("ShaderNodeTexImage")
    p = os.path.join(OUT, bid + "_color.png")
    img = bpy.data.images.get(bid + "_color.png")
    if img: img.filepath = p; img.reload()
    else: img = bpy.data.images.load(p)
    tex.image = img
    nt.links.new(tex.outputs["Color"], bs.inputs["Base Color"])
    bs.inputs["Roughness"].default_value = 0.42
    try:
        bs.inputs["Coat Weight"].default_value = 0.35; bs.inputs["Coat Roughness"].default_value = 0.15
    except Exception: pass
    nt.links.new(bs.outputs[0], out.inputs[0])
    return m


def mat_neon(bid):
    name = "M_" + bid + "_Neon"
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial"); em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = hexrgb(S.NEON[bid]); em.inputs["Strength"].default_value = 5.0
    nt.links.new(em.outputs[0], out.inputs[0])
    return m


# ------------------------------------------------------------------ helpers
class MB:
    """tiny mesh builder: verts + faces + per-loop uvs"""
    def __init__(self): self.v = []; self.f = []; self.uv = []

    def vert(self, p): self.v.append(tuple(p)); return len(self.v) - 1

    def face(self, idx, uvs): self.f.append(list(idx)); self.uv.append(list(uvs))

    def quad_sw(self, a, b, c, d, sw):
        u = S.swatch_uv(S.SW[sw]); self.face([a, b, c, d], [u] * 4)

    def tri_sw(self, a, b, c, sw):
        u = S.swatch_uv(S.SW[sw]); self.face([a, b, c], [u] * 3)

    def to_object(self, name, mat, coll):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.v, [], self.f)
        uvl = me.uv_layers.new(name="UVMap")
        li = 0
        for poly, uvs in zip(me.polygons, self.uv):
            for k, loop in enumerate(poly.loop_indices):
                uvl.data[loop].uv = uvs[k]
        me.materials.append(mat)
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob)
        return ob


def ring_faces(mb, ra, rb, sw):
    n = len(ra)
    for i in range(n):
        j = (i + 1) % n
        mb.quad_sw(ra[i], ra[j], rb[j], rb[i], sw)


def cap_face(mb, ring2d, ring_idx, uvfun, flip):
    """triangulate the (possibly concave) outline with ear clipping, uv by board xy"""
    pts = ring2d; n = len(pts)
    idx = list(range(n))
    tris = []

    def area(a, b, c): return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    def inside(p, a, b, c):
        return area(a, b, p) >= 0 and area(b, c, p) >= 0 and area(c, a, p) >= 0
    guard = 0
    while len(idx) > 3 and guard < 10000:
        guard += 1; m = len(idx); found = False
        # pick ear with best (largest min-angle-ish) quality: prefer short diagonal
        best = None
        for k in range(m):
            i0, i1, i2 = idx[k - 1], idx[k], idx[(k + 1) % m]
            a, b, c = pts[i0], pts[i1], pts[i2]
            if area(a, b, c) <= 1e-9: continue
            if any(inside(pts[q], a, b, c) for q in idx if q not in (i0, i1, i2)): continue
            d = (a[0] - c[0]) ** 2 + (a[1] - c[1]) ** 2
            if best is None or d < best[0]: best = (d, k)
        if best is None: break
        k = best[1]; i0, i1, i2 = idx[k - 1], idx[k], idx[(k + 1) % m]
        tris.append((i0, i1, i2)); idx.pop(k)
    if len(idx) == 3: tris.append(tuple(idx))
    for (a, b, c) in tris:
        tri = (a, c, b) if flip else (a, b, c)
        mb.face([ring_idx[t] for t in tri], [uvfun(*pts[t]) for t in tri])


def subdivide_outline(poly, step=0.30):
    """add points on long straight rail segments so the bend (kick) deforms smoothly"""
    out = []
    n = len(poly)
    for i in range(n):
        a, b = poly[i], poly[(i + 1) % n]
        out.append(a)
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        k = int(d / step)
        for j in range(1, k + 1):
            t = j / (k + 1); out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


# ------------------------------------------------------------------ board body
def build_deck(mb, b, neon_mb=None):
    f = S.kick_profile(b)
    poly = subdivide_outline(S.outline(b), 0.30)
    inner = S.inset_outline(poly, S.INSET)
    top = S.inset_outline(poly, S.INSET + 0.012)
    Z = lambda x, y, z: (x, y, z + f(y))
    r0 = [mb.vert(Z(x, y, 0.0)) for x, y in poly]
    r1 = [mb.vert(Z(x, y, S.T_EDGE)) for x, y in poly]
    wall_mb = neon_mb if (neon_mb is not None and b["Id"] == "Comet") else mb
    if wall_mb is mb:
        r2 = [mb.vert(Z(x, y, S.T_EDGE + S.T_WALL)) for x, y in poly]
        ring_faces(mb, r0, r1, "edge"); ring_faces(mb, r1, r2, "wall")
    else:  # Comet: glowing sidewall = separate neon mesh, deck keeps a closed shell
        r1n = [wall_mb.vert(Z(x * 1.004, y * 1.0005, S.T_EDGE)) for x, y in poly]
        r2n = [wall_mb.vert(Z(x * 1.004, y * 1.0005, S.T_EDGE + S.T_WALL)) for x, y in poly]
        ring_faces(wall_mb, r1n, r2n, "wall")
        r2 = [mb.vert(Z(x, y, S.T_EDGE + S.T_WALL)) for x, y in poly]
        ring_faces(mb, r0, r1, "edge"); ring_faces(mb, r1, r2, "fin")
    r3 = [mb.vert(Z(x, y, TOPZ)) for x, y in top]
    ring_faces(mb, r2, r3, "rim")
    cap_face(mb, top, r3, S.top_uv, flip=False)
    cap_face(mb, poly, r0, S.base_uv, flip=True)
    return f


# ------------------------------------------------------------------ bindings
def _xf(p, ang, ox, oy, oz):
    c, s = math.cos(ang), math.sin(ang)
    return (ox + p[0] * c - p[1] * s, oy + p[0] * s + p[1] * c, oz + p[2])


def box(mb, cx, cy, cz, sx, sy, sz, sw, xf, bev=0.0):
    """box with chamfered vertical edges (8-gon footprint when bev>0)"""
    hx, hy = sx / 2, sy / 2
    if bev > 0:
        fp = [(hx, hy - bev), (hx - bev, hy), (-hx + bev, hy), (-hx, hy - bev),
              (-hx, -hy + bev), (-hx + bev, -hy), (hx - bev, -hy), (hx, -hy + bev)]
    else:
        fp = [(hx, hy), (-hx, hy), (-hx, -hy), (hx, -hy)]
    lo = [mb.vert(xf((cx + x, cy + y, cz))) for x, y in fp]
    hi = [mb.vert(xf((cx + x, cy + y, cz + sz))) for x, y in fp]
    ring_faces(mb, lo, hi, sw)
    u = S.swatch_uv(S.SW[sw])
    mb.face(hi, [u] * len(hi)); mb.face(list(reversed(lo)), [u] * len(lo))


def arc_shell(mb, cx, r_in, r_out, a0, a1, n, z0, h_fn, sw, xf, cy=0.0):
    """vertical curved wall: arc in XY around (cx,cy), angles a0..a1, height h_fn(t)"""
    ib, ob, it, ot = [], [], [], []
    for i in range(n + 1):
        t = i / n; a = a0 + (a1 - a0) * t; c, s = math.cos(a), math.sin(a); h = h_fn(t)
        lean = h * 0.18  # highback leans backward (-X)
        ib.append(mb.vert(xf((cx + r_in * c, cy + r_in * s, z0))))
        ob.append(mb.vert(xf((cx + r_out * c, cy + r_out * s, z0))))
        it.append(mb.vert(xf((cx + r_in * c - lean, cy + r_in * s, z0 + h))))
        ot.append(mb.vert(xf((cx + r_out * c - lean, cy + r_out * s, z0 + h))))
    for i in range(n):
        mb.quad_sw(ob[i], ob[i + 1], ot[i + 1], ot[i], sw)   # outer
        mb.quad_sw(ib[i + 1], ib[i], it[i], it[i + 1], sw)   # inner
        mb.quad_sw(it[i], ot[i], ot[i + 1], it[i + 1], sw)   # top
    mb.quad_sw(ib[0], ob[0], ot[0], it[0], sw); mb.quad_sw(ob[n], ib[n], it[n], ot[n], sw)


def strap(mb, x, w, half_span, rise, thick, z0, n, sw, xf):
    """arched strap crossing the binding along local Y (over the foot)"""
    rows = []
    for i in range(n + 1):
        t = i / n; y = -half_span + 2 * half_span * t
        zc = z0 + rise * math.sin(math.pi * t) ** 0.6
        nz = 1.0
        rows.append([mb.vert(xf((x - w / 2, y, zc))), mb.vert(xf((x + w / 2, y, zc))),
                     mb.vert(xf((x + w / 2, y, zc + thick))), mb.vert(xf((x - w / 2, y, zc + thick)))])
    for i in range(n):
        a, b = rows[i], rows[i + 1]
        for k in range(4):
            mb.quad_sw(a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k], sw)
    mb.face(list(reversed(rows[0])), [S.swatch_uv(S.SW[sw])] * 4)
    mb.face(rows[-1], [S.swatch_uv(S.SW[sw])] * 4)


def binding(mb, oy, oz, ang_deg, rich):
    # local frame: X = across board (toe side +X), Y = along board. stance angle rotates about Z.
    a = math.radians(ang_deg)
    xf = lambda p: _xf(p, a, 0.0, oy, oz)
    L, Wd = 1.02, 0.44
    box(mb, 0.02, 0, 0, L, Wd, 0.05, "bbase", xf, bev=0.07)              # baseplate
    box(mb, 0.10, 0, 0.05, 0.60, Wd - 0.08, 0.018, "pad", xf, bev=0.05)   # footbed pad
    # heelcup + highback around heel (-X side)
    hc = -0.26
    arc_shell(mb, hc, 0.20, 0.235, math.radians(100), math.radians(260), 7, 0.0,
              lambda t: 0.16, "bbase", xf)
    hb_h = 0.42 if rich else 0.38
    arc_shell(mb, hc - 0.02, 0.215, 0.255, math.radians(118), math.radians(242), 7, 0.10,
              lambda t: hb_h * (0.80 + 0.20 * math.sin(math.pi * t)), "bhigh", xf)
    # straps: ankle (wide, high) + toe (narrow, low), buckles on toe side (+Y)
    strap(mb, -0.06, 0.17, 0.20, 0.25, 0.04, 0.06, 6, "strap", xf)
    strap(mb, 0.36, 0.11, 0.19, 0.14, 0.035, 0.06, 5, "strap", xf)
    box(mb, -0.06, 0.205, 0.12, 0.13, 0.05, 0.09, "buckle", xf, bev=0.015)
    box(mb, 0.36, 0.20, 0.08, 0.09, 0.05, 0.07, "buckle", xf, bev=0.012)
    # disc (mounting plate) visible in the middle of the footbed
    n = 12; ring = []; ring2 = []
    for i in range(n):
        t = 2 * math.pi * i / n
        ring.append(mb.vert(xf((0.10 + 0.13 * math.cos(t), 0.13 * math.sin(t), 0.069))))
    u = S.swatch_uv(S.SW["buckle"]); mb.face(ring, [u] * n)


# ------------------------------------------------------------------ neon ribbons
def ribbon(mb, pts, widths, closed, f, lift=0.004, h=0.010):
    n = len(pts)
    L, R = [], []
    for i in range(n):
        p = pts[i]
        if closed: a, c = pts[i - 1], pts[(i + 1) % n]
        else: a, c = pts[max(0, i - 1)], pts[min(n - 1, i + 1)]
        dx, dy = c[0] - a[0], c[1] - a[1]; l = math.hypot(dx, dy) or 1
        nx, ny = -dy / l, dx / l; w = widths[i] / 2
        z0 = TOPZ + f(p[1]) - 0.004; z1 = TOPZ + f(p[1]) + lift + h
        L.append((mb.vert((p[0] + nx * w, p[1] + ny * w, z0)), mb.vert((p[0] + nx * w, p[1] + ny * w, z1))))
        R.append((mb.vert((p[0] - nx * w, p[1] - ny * w, z0)), mb.vert((p[0] - nx * w, p[1] - ny * w, z1))))
    u = (0.99, 0.01)
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        j = (i + 1) % n
        mb.face([R[i][1], R[j][1], L[j][1], L[i][1]], [u] * 4)
        mb.face([L[i][1], L[j][1], L[j][0], L[i][0]], [u] * 4)
        mb.face([R[j][1], R[i][1], R[i][0], R[j][0]], [u] * 4)
    if not closed:
        mb.face([L[0][0], R[0][0], R[0][1], L[0][1]], [u] * 4)
        mb.face([R[-1][0], L[-1][0], L[-1][1], R[-1][1]], [u] * 4)


def disc(mb, x, y, r, f, n=14, h=0.016):
    z0 = TOPZ + f(y) - 0.004; z1 = TOPZ + f(y) + h
    lo = [mb.vert((x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n), z0)) for i in range(n)]
    hi = [mb.vert((x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n), z1)) for i in range(n)]
    u = (0.99, 0.01)
    for i in range(n):
        j = (i + 1) % n; mb.face([lo[i], lo[j], hi[j], hi[i]], [u] * 4)
    mb.face(hi, [u] * n)


def build_neon(mb, bid, f):
    for pts, w, closed in S.strokes(bid):
        if bid == "Comet" and closed: continue  # Comet rail = glowing sidewall instead
        if w is None:
            widths = [S.streak_width(i, len(pts)) for i in range(len(pts))]
        else:
            widths = [w] * len(pts)
        ribbon(mb, pts, widths, closed, f)
    if bid == "Comet":
        hx, hy, hr = S.COMET_HEAD; disc(mb, hx, hy, hr, f)


# ------------------------------------------------------------------ assemble
def clear_boards():
    for o in list(bpy.data.objects):
        if o.get("sb_board") or o.name in ("Cube",):
            bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Board_"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)


def build_board(bid):
    b = S.BY_ID[bid]
    coll = bpy.data.collections.get("Board_" + bid) or bpy.data.collections.new("Board_" + bid)
    if coll.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(coll)
    root = bpy.data.objects.new(bid, None); root.empty_display_type = "PLAIN_AXES"; root.empty_display_size = 0.3
    coll.objects.link(root); root["sb_board"] = 1
    mb = MB(); nb = MB() if bid in S.NEON else None
    f = build_deck(mb, b, nb)
    rich = S.BOARDS.index(b) >= 4
    zb = lambda y: f(y) + TOPZ - 0.004
    binding(mb, S.FOOT_Y, zb(S.FOOT_Y), S.STANCE[0], rich)
    binding(mb, -S.FOOT_Y, zb(-S.FOOT_Y), S.STANCE[1], rich)
    body = mb.to_object(bid + "_Board", mat_atlas(bid), coll); body.parent = root; body["sb_board"] = 1
    objs = [body]
    if nb is not None:
        build_neon(nb, bid, f)
        neon = nb.to_object(bid + "_Neon", mat_neon(bid), coll); neon.parent = root; neon["sb_board"] = 1
        objs.append(neon)
    for o in objs:
        me = o.data
        bm = bmesh.new(); bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = False
    # markers
    for nm, p in (("FootFront", (0, S.FOOT_Y, zb(S.FOOT_Y) + 0.07)), ("FootBack", (0, -S.FOOT_Y, zb(-S.FOOT_Y) + 0.07)),
                  ("TrailPoint", (0, -S.HL + 0.06, f(-S.HL + 0.06) + 0.02))):
        e = bpy.data.objects.new(nm, None); e.empty_display_type = "SPHERE"; e.empty_display_size = 0.08
        e.location = p; e.parent = root; coll.objects.link(e); e["sb_board"] = 1
        e.name = nm  # second board gets .001 in Blender; FBX export renames below
    tris = sum(len(p.vertices) - 2 for o in objs for p in o.data.polygons)
    return dict(Id=bid, tris=tris, per={o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs})


def build_all():
    clear_boards()
    return [build_board(b["Id"]) for b in S.BOARDS]


def _only(bid):
    for b in S.BOARDS:
        c = bpy.data.collections.get("Board_" + b["Id"])
        if c: c.hide_render = c.hide_viewport = (b["Id"] != bid)
        lc = bpy.context.view_layer.layer_collection.children.get("Board_" + b["Id"])
        if lc: lc.exclude = (b["Id"] != bid)


def export_board(bid):
    _only(bid)
    root = bpy.data.objects[bid]
    kids = list(root.children)
    # marker empties must carry clean names in the FBX
    renamed = []
    for k in kids:
        if k.type == "EMPTY":
            base = k.name.split(".")[0]
            other = bpy.data.objects.get(base)
            if other and other is not k:
                other.name = base + "_tmp"; renamed.append((other, base))
            k.name = base
    bpy.ops.object.select_all(action="DESELECT")
    for o in [root] + kids: o.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, bid + ".fbx"), use_selection=True,
                             object_types={"MESH", "EMPTY"}, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE",
                             path_mode="COPY", embed_textures=True, bake_space_transform=False,
                             use_triangles=True)
    for o, base in renamed: o.name = base + "_x"


def export_all():
    for b in S.BOARDS: export_board(b["Id"])
    _only(None)
    for b in S.BOARDS:
        c = bpy.data.collections.get("Board_" + b["Id"])
        lc = bpy.context.view_layer.layer_collection.children.get("Board_" + b["Id"])
        if lc: lc.exclude = False
        if c: c.hide_render = c.hide_viewport = False


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "boards.blend"))


# ------------------------------------------------------------------ render
def setup_render():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = 1000
    sc.eevee.taa_render_samples = 48
    try: sc.view_settings.view_transform = "Standard"
    except Exception: pass
    w = sc.world or bpy.data.worlds.new("World"); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = hexrgb("#EEF3F9"); bg.inputs[1].default_value = 1.0
    for o in list(bpy.data.objects):
        if o.type in ("LIGHT", "CAMERA") and not o.get("sb_rig"): bpy.data.objects.remove(o, do_unlink=True)
    rig = bpy.data.collections.get("RenderRig") or bpy.data.collections.new("RenderRig")
    if rig.name not in sc.collection.children: sc.collection.children.link(rig)

    def light(name, kind, energy, rot, size=1.0):
        o = bpy.data.objects.get(name)
        if not o:
            d = bpy.data.lights.new(name, kind); o = bpy.data.objects.new(name, d); rig.objects.link(o); o["sb_rig"] = 1
        o.data.energy = energy; o.rotation_euler = [math.radians(a) for a in rot]
        if kind == "SUN": o.data.angle = math.radians(size)
        return o
    light("Key", "SUN", 3.2, (40, 0, 140), 8)
    light("Fill", "SUN", 1.0, (60, 0, -40), 20)
    light("Under", "SUN", 1.3, (180 - 35, 0, 30), 20)
    cam = bpy.data.objects.get("Cam")
    if not cam:
        cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); rig.objects.link(cam); cam["sb_rig"] = 1
    cam.data.lens = 58
    sc.camera = cam
    # neon glow: compositor glare
    try:
        ng = bpy.data.node_groups.get("SB_Comp")
        if not ng:
            ng = bpy.data.node_groups.new("SB_Comp", "CompositorNodeTree")
            rl = ng.nodes.new("CompositorNodeRLayers"); gl = ng.nodes.new("CompositorNodeGlare")
            ng.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
            go = ng.nodes.new("NodeGroupOutput")
            ng.links.new(rl.outputs["Image"], gl.inputs["Image"]); ng.links.new(gl.outputs["Image"], go.inputs[0])
            gl.inputs["Type"].default_value = "Bloom"; gl.inputs["Threshold"].default_value = 3.0
            gl.inputs["Strength"].default_value = 0.5; gl.inputs["Size"].default_value = 0.35
        sc.compositing_node_group = ng
    except Exception as e: print("glare", e)


def _aim(cam, loc, tgt):
    cam.location = loc; d = Vector(tgt) - Vector(loc)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def render_board(bid):
    _only(bid)
    sc = bpy.context.scene; cam = bpy.data.objects["Cam"]; root = bpy.data.objects[bid]
    os.makedirs(SHOTS, exist_ok=True)
    # 1) 3/4 from above, nose to upper-right
    root.rotation_euler = (0, 0, math.radians(-38)); root.location = (0, 0, 0)
    _aim(cam, (5.6, -6.2, 6.0), (0, 0, 0.22))
    sc.render.filepath = os.path.join(SHOTS, "_" + bid + "_top.png"); bpy.ops.render.render(write_still=True)
    # 2) base graphic: flipped board, seen from above
    root.rotation_euler = (0, math.radians(180), math.radians(-38)); root.location = (0, 0, 0.0)
    _aim(cam, (2.6, -3.0, 8.4), (0, 0, -0.15))
    sc.render.filepath = os.path.join(SHOTS, "_" + bid + "_base.png"); bpy.ops.render.render(write_still=True)
    root.rotation_euler = (0, 0, 0); root.location = (0, 0, 0)
    return True
