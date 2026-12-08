# Boards v3 (fantasy shapes) in Blender 5.x. Reuses boards_build.py geometry with boards3_spec, adds 3D extras.
#   ROOT=r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT+r"\tools\blender\boards3_build.py").read()); build_all(); export_all(); save_blend()
# Textures first (VM): python3 tools/blender/boards3_textures.py assets/models/boards3
import bpy, bmesh, math, os, sys, importlib
from mathutils import Vector

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
OUT3 = os.path.join(ROOT, "assets", "models", "boards3")
SHOTS3 = os.path.join(ROOT, "docs", "reports", "shots", "boards3")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import boards3_spec as S3; importlib.reload(S3)
BB = {"ROOT": ROOT, "__name__": "bb3"}
exec(open(os.path.join(TOOLS, "boards_build.py")).read(), BB)
BB["S"] = S3; BB["OUT"] = OUT3; BB["SHOTS"] = SHOTS3
MB, TOPZ = BB["MB"], BB["TOPZ"]


def cap_face_robust(mb, ring2d, ring_idx, uvfun, flip):
    """tessellate_polygon handles concave/near-degenerate outlines (ear clipping left holes on spiky shapes)"""
    from mathutils.geometry import tessellate_polygon
    tris = tessellate_polygon([[Vector((x, y, 0)) for x, y in ring2d]])
    for (a, b, c) in tris:
        pa, pb, pc = ring2d[a], ring2d[b], ring2d[c]
        cr = (pb[0] - pa[0]) * (pc[1] - pa[1]) - (pb[1] - pa[1]) * (pc[0] - pa[0])
        tri = (a, b, c) if cr > 0 else (a, c, b)
        if flip: tri = (tri[0], tri[2], tri[1])
        mb.face([ring_idx[t] for t in tri], [uvfun(*ring2d[t]) for t in tri])


BB["cap_face"] = cap_face_robust


# ------------------------------------------------------------------ extra geometry
def _frame(d):
    d = d.normalized(); up = Vector((0, 0, 1)) if abs(d.z) < 0.9 else Vector((1, 0, 0))
    a = d.cross(up).normalized(); b = a.cross(d).normalized(); return a, b


def sweep(mb, path, radii, n, sw, cap0=True, cap1=True, squash=1.0):
    path = [Vector(p) for p in path]; rings = []
    for i, p in enumerate(path):
        d = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]
        a, b = _frame(d); r = radii[i]
        if r <= 1e-5: rings.append([mb.vert(p)]); continue
        rings.append([mb.vert(p + a * (r * math.cos(2 * math.pi * k / n)) + b * (r * squash * math.sin(2 * math.pi * k / n))) for k in range(n)])
    u = S3.swatch_uv(S3.SW[sw])
    for j in range(len(rings) - 1):
        A, B = rings[j], rings[j + 1]
        if len(B) == 1:
            for k in range(n): mb.face([A[k], A[(k + 1) % n], B[0]], [u] * 3)
        elif len(A) == 1:
            for k in range(n): mb.face([A[0], B[(k + 1) % n], B[k]], [u] * 3)
        else:
            for k in range(n): mb.face([A[k], A[(k + 1) % n], B[(k + 1) % n], B[k]], [u] * 4)
    if cap0 and len(rings[0]) > 1: mb.face(list(reversed(rings[0])), [u] * n)
    if cap1 and len(rings[-1]) > 1: mb.face(rings[-1], [u] * n)


def _earclip(pts):
    n = len(pts); idx = list(range(n))
    ar = sum(pts[i][0] * pts[(i + 1) % n][1] - pts[(i + 1) % n][0] * pts[i][1] for i in range(n))
    if ar < 0: idx.reverse()
    area = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    tris = []; g = 0
    while len(idx) > 3 and g < 5000:
        g += 1; m = len(idx); ok = False
        for k in range(m):
            i0, i1, i2 = idx[k - 1], idx[k], idx[(k + 1) % m]; a, b, c = pts[i0], pts[i1], pts[i2]
            if area(a, b, c) <= 1e-10: continue
            if any(area(a, b, pts[q]) >= 0 and area(b, c, pts[q]) >= 0 and area(c, a, pts[q]) >= 0 for q in idx if q not in (i0, i1, i2)): continue
            tris.append((i0, i1, i2)); idx.pop(k); ok = True; break
        if not ok: break
    if len(idx) == 3: tris.append(tuple(idx))
    return tris


def plate(mb, poly, xf, t, sw):
    """2D polygon (u,v) extruded by thickness t; xf(u,v,d)->xyz"""
    lo = [mb.vert(xf(u, v, -t / 2)) for u, v in poly]; hi = [mb.vert(xf(u, v, t / 2)) for u, v in poly]
    uv = S3.swatch_uv(S3.SW[sw]); n = len(poly)
    for i in range(n): k = (i + 1) % n; mb.face([lo[i], lo[k], hi[k], hi[i]], [uv] * 4)
    for a, b, c in _earclip(poly): mb.face([hi[a], hi[b], hi[c]], [uv] * 3); mb.face([lo[c], lo[b], lo[a]], [uv] * 3)


def prism(mb, base, axis, r, h, n, sw, tip=0.45):
    base = Vector(base); axis = Vector(axis).normalized()
    sweep(mb, [base - axis * 0.05, base + axis * h * (1 - tip), base + axis * h], [r, r, 0.0], n, sw)


def extras(bid, mb, nb, nb2, f):
    z = lambda y: f(y) + TOPZ
    if bid == "Guitar":
        for y in (2.10, 2.35, 2.60):
            for sd in (-1, 1):
                x0 = 0.55 if y < 2.5 else 0.45
                sweep(mb, [(sd * x0, y, z(y) * 0.5 + 0.03), (sd * (x0 + 0.30), y, z(y) * 0.5 + 0.03)], [0.035, 0.035], 6, "x1")
                sweep(mb, [(sd * (x0 + 0.26), y, z(y) * 0.5 + 0.03), (sd * (x0 + 0.34), y, z(y) * 0.5 + 0.03)], [0.07, 0.07], 8, "x2")
        for x, y in ((0.55, -2.05), (0.62, -2.35)):
            sweep(mb, [(x, y, z(y) - 0.01), (x, y, z(y) + 0.06)], [0.07, 0.06], 10, "x2")
    elif bid == "Shark":
        fin = [(0.34, 0.0), (0.08, 0.14), (-0.26, 0.44), (-0.56, 0.60), (-0.42, 0.34), (-0.46, 0.0)]
        plate(mb, fin, lambda u, v, d: (d, u, z(u) + v - 0.02), 0.07, "x1")
    elif bid == "Rocket":
        y0 = -2.60; zc = z(y0) * 0.5 + 0.11
        sweep(mb, [(0, y0 + 0.05, zc), (0, y0 - 0.10, zc), (0, y0 - 0.28, zc)], [0.18, 0.20, 0.28], 12, "x3", cap1=False)
        sweep(mb, [(0, y0 - 0.27, zc), (0, y0 - 0.05, zc)], [0.25, 0.10], 12, "x5", cap1=True, cap0=False)
        sweep(nb, [(0, y0 - 0.20, zc), (0, y0 - 0.24, zc)], [0.16, 0.16], 12, "x4")
        fin = [(-1.62, 0.0), (-2.00, 0.30), (-2.48, 0.40), (-2.45, 0.0)]
        plate(mb, fin, lambda u, v, d: (d, u, z(u) + v - 0.02), 0.06, "x1")
        ring = [(0.27 * math.cos(a), 0.27 * math.sin(a), z(0) + 0.012) for a in [2 * math.pi * k / 16 for k in range(17)]]
        sweep(mb, ring, [0.03] * 17, 6, "x3", cap0=False, cap1=False)
        if nb2 is not None:
            for sd in (-1, 1): sweep(nb2, [(sd * 0.82, -2.70, z(-2.7) * 0.4 + 0.02), (sd * 0.82, -2.70, z(-2.7) * 0.4 + 0.05)], [0.05, 0.05], 8, "x4")
    elif bid == "Crystal":
        for (x, y, ax, r, h) in ((0, 2.60, (0, 0.6, 1), 0.10, 0.45), (0.14, 2.42, (0.5, 0.3, 1), 0.07, 0.30), (-0.14, 2.42, (-0.5, 0.3, 1), 0.07, 0.30),
                                 (0, -2.55, (0, -0.6, 1), 0.08, 0.32), (0.13, -2.40, (0.5, -0.3, 1), 0.06, 0.22), (-0.13, -2.40, (-0.5, -0.3, 1), 0.06, 0.22)):
            prism(mb, (x, y, z(y) - 0.02), ax, r, h, 6, "x1" if h > 0.3 else "x3")
    elif bid == "Katana":
        oval = [(0.82 * math.cos(a), 0.30 * math.sin(a) + 0.02) for a in [math.pi * k / 16 for k in range(17)]]
        plate(mb, oval, lambda u, v, d: (u, -1.58 + d, max(0.0, v) + 0.02), 0.10, "x1")
        sweep(mb, [(0, -2.70, z(-2.7) * 0.5 + 0.04), (0, -2.86, z(-2.7) * 0.5 + 0.04)], [0.20, 0.14], 10, "x1", squash=0.45)
    elif bid == "IceBlade":
        for (x, y, ax, r, h) in ((0.0, 2.35, (0, 0.7, 1), 0.08, 0.38), (0.0, -2.35, (0, -0.7, 1), 0.07, 0.30)):
            prism(mb, (x, y, z(y) - 0.02), ax, r, h, 5, "x1")
        for k, y in enumerate((-1.25, 0.05, 1.20)):
            for sd in (-1, 1): prism(mb, (sd * 0.66, y, z(y) - 0.04), (sd * 0.7, 0.4, 0.35), 0.05, 0.22, 4, "x3")
    elif bid == "Hover":
        for y in (1.85, -1.85):
            zb = f(y)
            sweep(mb, [(0, y, zb + 0.01), (0, y, zb - 0.035)], [0.40, 0.36], 16, "x2", cap0=False)
            sweep(nb2, [(0, y, zb - 0.034), (0, y, zb - 0.040)], [0.30, 0.30], 16, "x4")
        for sd in (-1, 1):
            y0 = -2.55; zc = f(y0) + 0.06
            sweep(mb, [(sd * 0.40, y0 + 0.1, zc), (sd * 0.40, y0 - 0.32, zc)], [0.09, 0.11], 10, "x2", cap1=False)
            sweep(nb2, [(sd * 0.40, y0 - 0.26, zc), (sd * 0.40, y0 - 0.30, zc)], [0.085, 0.085], 10, "x4")
    elif bid == "LavaWing":
        for sd in (-1, 1):
            for (x, y, h) in ((1.30, -1.40, 0.25), (0.95, -1.95, 0.20), (1.20, -0.90, 0.18)):
                prism(mb, (sd * x, y, z(y) - 0.03), (sd * 0.5, -0.8, 0.6), 0.06, h, 5, "x2")
    elif bid == "Dragon":
        for sd in (-1, 1):
            p0 = Vector((sd * 0.30, 2.20, z(2.2) - 0.02))
            path = [p0, p0 + Vector((sd * 0.06, -0.10, 0.18)), p0 + Vector((sd * 0.14, -0.30, 0.34)), p0 + Vector((sd * 0.20, -0.58, 0.42)), p0 + Vector((sd * 0.22, -0.82, 0.40))]
            sweep(mb, path, [0.10, 0.085, 0.06, 0.035, 0.0], 8, "x1")
            sweep(mb, [(sd * 0.48, 1.90, z(1.9) - 0.01), (sd * 0.62, 1.70, z(1.9) + 0.12), (sd * 0.68, 1.55, z(1.9) + 0.14)], [0.05, 0.03, 0.0], 6, "x2")
        for y in (-0.35, 0.0, 0.35, -1.65, -2.05):
            prism(mb, (0, y, z(y) - 0.02), (0, -0.5, 1), 0.07, 0.16, 4, "x1", tip=0.9)


# ------------------------------------------------------------------ assemble
def mat_neon_hex(name, hx):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    o = nt.nodes.new("ShaderNodeOutputMaterial"); em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = BB["hexrgb"](hx); em.inputs["Strength"].default_value = 5.0
    nt.links.new(em.outputs[0], o.inputs[0]); return m


def _clean(o):
    me = o.data; bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = False


def build_board(bid):
    b = S3.BY_ID[bid]
    coll = bpy.data.collections.get("Board_" + bid) or bpy.data.collections.new("Board_" + bid)
    if coll.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(coll)
    root = bpy.data.objects.new(bid, None); root.empty_display_size = 0.3; coll.objects.link(root); root["sb_board"] = 1
    mb = MB(); nb = MB(); nb2 = MB() if bid in S3.NEON2 else None
    f = BB["build_deck"](mb, b)
    rich = S3.BOARDS.index(b) >= 5
    zb = lambda y: f(y) + TOPZ - 0.004
    BB["binding"](mb, S3.FOOT_Y, zb(S3.FOOT_Y), S3.STANCE[0], rich)
    BB["binding"](mb, -S3.FOOT_Y, zb(-S3.FOOT_Y), S3.STANCE[1], rich)
    extras(bid, mb, nb, nb2, f)
    if bid in S3.NEON:
        for pts, w, closed in S3.strokes(bid): BB["ribbon"](nb, pts, [w] * len(pts), closed, f)
    objs = [mb.to_object(bid + "_Board", BB["mat_atlas"](bid), coll)]
    if nb.f: objs.append(nb.to_object(bid + "_Neon", mat_neon_hex("M_" + bid + "_Neon", S3.NEON[bid]), coll))
    if nb2 is not None and nb2.f: objs.append(nb2.to_object(bid + "_Neon2", mat_neon_hex("M_" + bid + "_Neon2", S3.NEON2[bid]), coll))
    for o in objs: o.parent = root; o["sb_board"] = 1; _clean(o)
    for nm, p in (("FootFront", (0, S3.FOOT_Y, zb(S3.FOOT_Y) + 0.07)), ("FootBack", (0, -S3.FOOT_Y, zb(-S3.FOOT_Y) + 0.07))):
        e = bpy.data.objects.new(nm + "_" + bid, None); e.location = p; e.parent = root; coll.objects.link(e); e["sb_board"] = 1
    per = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
    vs = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    ymin = min(v.y for v in vs)
    return dict(Id=bid, per=per, tris=sum(per.values()), ymin=round(ymin, 3), zb_front=round(zb(S3.FOOT_Y), 3), zb_back=round(zb(-S3.FOOT_Y), 3),
                tail_y=round(min(p[1] for p in S3.outline(b)), 3), tail_z=round(f(min(p[1] for p in S3.outline(b)) + 0.06), 3))


def build_all():
    for o in list(bpy.data.objects):
        if o.get("sb_board"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Board_"): bpy.data.collections.remove(c)
    return [build_board(b["Id"]) for b in S3.BOARDS]


def export_board(bid):
    root = bpy.data.objects[bid]; objs = [o for o in root.children if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    p = os.path.join(OUT3, bid + ".fbx")
    bpy.ops.export_scene.fbx(filepath=p, use_selection=True, object_types={"MESH"}, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", path_mode="COPY", embed_textures=True,
                             bake_space_transform=False, use_triangles=True)
    return os.path.getsize(p)


def export_all():
    return {b["Id"]: export_board(b["Id"]) for b in S3.BOARDS}


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT3, "boards3.blend"))
