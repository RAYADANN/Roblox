# Boards v4 (Secret Case + Robux) in Blender 5.x. Reuses v3/v1 builders; adds Neon2 and Anim parts.
#   ROOT=r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT+r"\tools\blender\boards4_build.py").read()); build_all(); export_all(); save_blend()
# Textures first (VM): python3 tools/blender/boards4_textures.py assets/models/boards4
import bpy, bmesh, math, os, sys, importlib
from mathutils import Vector

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
OUT4 = os.path.join(ROOT, "assets", "models", "boards4")
SHOTS4 = os.path.join(ROOT, "docs", "reports", "shots", "boards4")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import boards3_spec, boards4_spec as S4; importlib.reload(S4)
B3 = {"ROOT": ROOT, "__name__": "b3x"}
exec(open(os.path.join(TOOLS, "boards3_build.py")).read(), B3)
BB = B3["BB"]; BB["S"] = S4; BB["OUT"] = OUT4; BB["SHOTS"] = SHOTS4; B3["S3"] = S4
MB, TOPZ, sweep, plate, prism = BB["MB"], BB["TOPZ"], B3["sweep"], B3["plate"], B3["prism"]
mat_neon_hex = B3["mat_neon_hex"]; _clean = B3["_clean"]


def uv(sw): return S4.swatch_uv(S4.SW[sw])


def sphere(mb, c, r, sw, n=10, sq=1.0):
    c = Vector(c); m = 6
    path = [c + Vector((0, 0, -r * sq * math.cos(math.pi * i / m))) for i in range(m + 1)]
    sweep(mb, path, [r * math.sin(math.pi * i / m) for i in range(m + 1)], n, sw, cap0=False, cap1=False)


def ring(mb, c, R, rt, sw, n=32, k=8):
    c = Vector(c); path = [c + Vector((R * math.cos(2 * math.pi * i / n), R * math.sin(2 * math.pi * i / n), 0)) for i in range(n + 1)]
    sweep(mb, path, [rt] * (n + 1), k, sw, cap0=False, cap1=False)


def feather(mb, root, d, L, w, sw, t=0.035, shape=1.0):
    d = Vector(d).normalized(); wa = Vector((0, 0, 1)).cross(d).normalized(); nn = d.cross(wa).normalized()
    poly = [(0, -w * 0.6), (L * 0.55, -w * 1.1 * shape), (L, 0), (L * 0.55, w * 1.1 * shape), (0, w * 0.6)]
    plate(mb, poly, lambda u, v, dd: tuple(Vector(root) + d * u + wa * v + nn * dd), t, sw)


def octa(mb, c, r, h, sws):
    c = Vector(c); top = mb.vert(c + Vector((0, 0, h))); bot = mb.vert(c - Vector((0, 0, h)))
    eq = [mb.vert(c + Vector((r * math.cos(math.pi * k / 2 + math.pi / 4), r * math.sin(math.pi * k / 2 + math.pi / 4), 0))) for k in range(4)]
    for k in range(4):
        a, b = eq[k], eq[(k + 1) % 4]
        mb.face([a, b, top], [uv(sws[k])] * 3); mb.face([b, a, bot], [uv(sws[k + 4])] * 3)


def extras(bid, mb, nb, nb2, anim, f):
    z = lambda y: f(y) + TOPZ
    if bid == "NeonViper":
        for sd in (-1, 1):
            sweep(mb, [(sd * 0.16, 2.26, z(2.26) - 0.01), (sd * 0.38, 2.40, z(2.40) + 0.06), (sd * 0.60, 2.44, z(2.44) + 0.02)], [0.04, 0.06, 0.02], 6, "x3")
        for y, r in ((-2.50, 0.10), (-2.66, 0.085), (-2.80, 0.065)):
            sweep(mb, [(0, y + 0.05, z(y) + 0.04), (0, y - 0.05, z(y) + 0.04)], [r * 0.7, r * 0.7], 10, "x2", squash=0.7)
            sweep(mb, [(0, y + 0.08, z(y) + 0.04), (0, y + 0.05, z(y) + 0.04)], [r * 0.4, r * 0.7], 10, "x2", squash=0.7, cap1=False)
        tz = z(2.95) - 0.01
        tongue = [(-0.03, 2.86), (0.03, 2.86), (0.03, 3.10), (0.10, 3.26), (0.06, 3.28), (0.0, 3.16), (-0.06, 3.28), (-0.10, 3.26), (-0.03, 3.10)]
        plate(nb2, tongue, lambda u, v, d: (u, v, tz + d), 0.02, "x4")
        for x, y, r in S4.dots(bid, "Neon2"): sphere(nb2, (x, y, z(y) + 0.02), r, "x4", 10, 0.6)
    elif bid == "Kraken":
        for sd in (-1, 1):
            Cy = -2.05; r0 = 0.40; Cz = z(Cy) + r0; pts = []; rad = []
            for i in range(18):
                th = 1.75 * math.pi * i / 17; r = r0 * (1 - 0.55 * i / 17)
                pts.append((sd * (0.60 + 0.10 * i / 17), Cy - r * math.sin(th), Cz - r * math.cos(th)))
                rad.append(0.14 * (1 - 0.82 * i / 17))
            pts[0] = (pts[0][0], pts[0][1], pts[0][2] - 0.03)
            sweep(mb, pts, rad, 8, "x1")
            for i in range(2, 15, 3):  # suckers on the inner side
                p = Vector(pts[i]); sphere(mb, (p.x - sd * rad[i] * 0.8, p.y, p.z), rad[i] * 0.35, "x4", 6)
        for x, y, r in S4.dots(bid, "Neon2"): sphere(nb2, (x, y, z(y) + 0.03), r, "x6", 10, 0.6)
    elif bid == "Mecha":
        box = BB["box"]; I = lambda p: p
        for sd in (-1, 1):
            box(mb, sd * 0.66, 0, z(0) - 0.01, 0.14, 0.86, 0.10, "x1", I, bev=0.03)
            path = [(sd * 0.50, y, z(y) + 0.10) for y in (-1.92, -2.30, -2.66)]
            sweep(mb, path, [0.09, 0.11, 0.12], 10, "x1", cap1=False)
            q = Vector(path[-1]) + Vector((0, -0.02, 0.02 * 0))
            sweep(nb2, [path[-1], (q.x, q.y - 0.03, q.z)], [0.085, 0.085], 10, "x6")
        box(mb, 0, 1.55, z(1.55) - 0.01, 0.60, 0.30, 0.07, "x1", I, bev=0.05)
        box(mb, 0, -1.55, z(-1.55) - 0.01, 0.60, 0.30, 0.07, "x1", I, bev=0.05)
        c = Vector((0, 0, z(0) + 0.05))
        ring(mb, c + Vector((0, 0, -0.03)), 0.50, 0.03, "x1", 32, 6)
        ring(anim["Anim1"], c, 0.42, 0.028, "x4", 32, 6)
        sweep(anim["Anim1"], [c - Vector((0, 0, 0.035)), c + Vector((0, 0, 0.035))], [0.12, 0.10], 12, "x5")
        for k in range(6):
            a = 2 * math.pi * k / 6; d = Vector((math.cos(a), math.sin(a), 0)); w = Vector((-math.sin(a), math.cos(a), 0))
            blade = [(0.08, -0.05), (0.40, -0.09), (0.41, 0.07), (0.08, 0.04)]
            plate(anim["Anim1"], blade, lambda u, v, dd, d=d, w=w: tuple(c + d * u + w * v + Vector((0, 0, dd + v * 0.25))), 0.02, "x2")
    elif bid == "GalaxyWhale":
        y0 = 1.96; z0 = z(y0)
        sweep(nb2, [(0, y0, z0 - 0.01), (0, y0, z0 + 0.25), (0, y0 + 0.02, z0 + 0.50)], [0.06, 0.045, 0.02], 8, "x4")
        for sd in (-1, 1):
            for spread, rise in ((0.34, 0.10), (0.20, 0.20)):
                pts = [(sd * spread * t, y0 + 0.02 + 0.10 * t, z0 + 0.48 + rise * t - (0.45 + rise) * t * t) for t in [i / 8 for i in range(9)]]
                sweep(nb2, pts, [0.03 - 0.02 * i / 8 for i in range(9)], 6, "x4")
        for sd in (-1, 1):  # 3D pectoral fin ridge
            sweep(mb, [(sd * 0.70, 0.30, z(0) + 0.01), (sd * 0.95, -0.15, z(0) + 0.05), (sd * 1.08, -0.38, z(0) + 0.03)], [0.05, 0.035, 0.0], 6, "x2")
        for x, y, r in S4.dots(bid, "Neon"): BB["disc"](nb, x, y, r, f, 10, 0.02)
    elif bid == "VoidReaper":
        yc = -2.42; z0 = z(yc) - 0.02
        sweep(mb, [(0, yc, z0 + h) for h in (0.0, 0.10, 0.20, 0.30, 0.38, 0.43)], [0.29, 0.33, 0.32, 0.27, 0.17, 0.0], 14, "x1", cap0=True)
        BB["box"](mb, 0, yc + 0.22, z0, 0.30, 0.16, 0.10, "x1", lambda p: p, bev=0.04)
        for sd in (-1, 1):
            sphere(nb2, (sd * 0.12, yc + 0.27, z0 + 0.22), 0.07, "x6", 8)
            sweep(mb, [(sd * 0.20, yc + 0.02, z0 + 0.30), (sd * 0.42, yc + 0.02, z0 + 0.48), (sd * 0.48, yc + 0.14, z0 + 0.64)], [0.06, 0.04, 0.0], 6, "x4")
        for y in (-1.40, -0.70, 0.0, 0.70, 1.40):
            prism(mb, (0.60, y, z(y) - 0.02), (0.6, -0.3, 0.8), 0.06, 0.24, 4, "x4", tip=0.85)
    elif bid == "Phantom":
        for x0, y0 in ((0.14, -2.62), (0.44, -2.52), (0.66, -2.36)):
            for sd in (-1, 1):
                pts = []; zb = z(y0)
                for i in range(10):
                    t = i / 9; pts.append((sd * (x0 + 0.08 * math.sin(t * 5 + x0 * 7)), y0 - 0.55 * t, zb - 0.02 + 0.75 * t ** 0.8))
                sweep(nb2, pts, [0.075 * (1 - t) ** 0.8 + 0.002 for t in [i / 9 for i in range(10)]], 7, "x4")
        hood = [p for p in S4.inset_outline(S4.outline(S4.BY_ID["Phantom"]), 0.08) if p[1] > 1.35]
        hood.sort(key=lambda p: math.atan2(p[1] - 1.35, p[0]))
        sweep(mb, [(x, y, z(y) + 0.02) for x, y in hood[::3]], [0.06] * len(hood[::3]), 6, "x1")
        for x, y, r in S4.dots(bid, "Neon"): sphere(nb, (x, y, z(y) + 0.01), r, "x5", 10, 0.5)
    elif bid == "Celestial":
        c = Vector((0, 2.08, z(2.08) + 0.32))
        sphere(nb, c, 0.15, "x1", 12)
        sweep(mb, [(0, 2.08, z(2.08) - 0.01), c - Vector((0, 0, 0.12))], [0.04, 0.03], 6, "x1")
        A = anim["Anim1"]; ring(A, c, 0.52, 0.018, "x2", 36, 6)
        for k, sw in enumerate(("x3", "x4", "x5", "x6")):
            a = math.pi / 2 * k + 0.4; sphere(A, c + Vector((0.52 * math.cos(a), 0.52 * math.sin(a), 0)), 0.075 if k % 2 else 0.06, sw, 10)
        cres = [(0.52 * math.cos(a), -2.05 + 0.52 * math.sin(a)) for a in [math.radians(110 + i * 14) for i in range(11)]]
        cres += [(0.20 + 0.44 * math.cos(a), -1.92 + 0.44 * math.sin(a)) for a in [math.radians(240 - i * 13) for i in range(9)]][::-1][::-1]
        cres = cres[:11] + [(0.20 + 0.44 * math.cos(a), -1.92 + 0.44 * math.sin(a)) for a in [math.radians(232 - i * 12) for i in range(10)]]
        plate(mb, cres, lambda u, v, d: (u, v, z(v) + 0.02 + d), 0.04, "x2")
        for x, y, r in S4.dots(bid, "Neon2"): BB["disc"](nb2, x, y, r, f, 8, 0.02)
    elif bid == "Seraph":
        for sd in (-1, 1):
            for i in range(5):
                yr = 1.95 - i * 0.22; root = Vector((sd * 0.48, yr, z(yr) + 0.02))
                az = math.radians(22 + i * 13); el = math.radians(24 - i * 3); L = 1.00 - i * 0.10
                d = Vector((sd * math.cos(el) * math.cos(az), -math.cos(el) * math.sin(az), math.sin(el)))
                feather(mb, root - Vector((0, 0, 0.02)), d, L * 1.06, 0.14, "x2", 0.03)
                feather(mb, root, d, L, 0.12, "x1" if i % 2 == 0 else "x5", 0.04)
                feather(nb, root + Vector((0, 0, 0.03)) + d * (L * 0.12), d, L * 0.72, 0.022, "x5", 0.02, 0.6)
            for i in range(3):
                yr = -1.75 - i * 0.18; root = Vector((sd * 0.46, yr, z(yr) + 0.02))
                az = math.radians(55 + i * 14); el = math.radians(16); L = 0.62 - i * 0.07
                d = Vector((sd * math.cos(el) * math.cos(az), -math.cos(el) * math.sin(az), math.sin(el)))
                feather(mb, root - Vector((0, 0, 0.02)), d, L * 1.06, 0.11, "x2", 0.03)
                feather(mb, root, d, L, 0.09, "x1", 0.04)
                feather(nb, root + Vector((0, 0, 0.03)) + d * (L * 0.12), d, L * 0.70, 0.018, "x5", 0.02, 0.6)
        ring(anim["Anim1"], (0, 2.35, z(2.35) + 0.48), 0.30, 0.035, "x5", 32, 8)
        octa(anim["Anim2"], (0, -2.42, z(-2.42) + 0.50), 0.21, 0.32, ["x3", "x4", "x5", "x6", "x4", "x5", "x6", "x3"])
        for x, y, r in S4.dots(bid, "Neon2"): sphere(nb2, (x, y, z(y) + 0.01), r, "x4", 8, 0.6)


def build_board(bid):
    b = S4.BY_ID[bid]
    coll = bpy.data.collections.get("Board_" + bid) or bpy.data.collections.new("Board_" + bid)
    if coll.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(coll)
    root = bpy.data.objects.new(bid, None); root.empty_display_size = 0.3; coll.objects.link(root); root["sb_board"] = 1
    mb, nb, nb2 = MB(), MB(), MB()
    anim = {k: MB() for k in S4.ANIM.get(bid, {})}
    f = BB["build_deck"](mb, b)
    zb = lambda y: f(y) + TOPZ - 0.004
    BB["binding"](mb, S4.FOOT_Y, zb(S4.FOOT_Y), S4.STANCE[0], True)
    BB["binding"](mb, -S4.FOOT_Y, zb(-S4.FOOT_Y), S4.STANCE[1], True)
    extras(bid, mb, nb, nb2, anim, f)
    for layer, tgt in (("Neon", nb), ("Neon2", nb2)):
        for pts, w, closed in S4.strokes(bid, layer): BB["ribbon"](tgt, pts, [w] * len(pts), closed, f)
        if not (bid in ("NeonViper", "Kraken", "GalaxyWhale", "Phantom", "Celestial", "Seraph", "VoidReaper")):
            for x, y, r in S4.dots(bid, layer): BB["disc"](tgt, x, y, r, f, 10, 0.02)
        elif bid == "Kraken" and layer == "Neon":
            for x, y, r in S4.dots(bid, layer): BB["disc"](tgt, x, y, r, f, 10, 0.02)
    atlas = BB["mat_atlas"](bid)
    objs = [mb.to_object(bid + "_Board", atlas, coll)]
    if nb.f: objs.append(nb.to_object(bid + "_Neon", mat_neon_hex("M_" + bid + "_Neon", S4.NEON[bid]), coll))
    if nb2.f: objs.append(nb2.to_object(bid + "_Neon2", mat_neon_hex("M_" + bid + "_Neon2", S4.NEON2[bid]), coll))
    for k, m in anim.items():
        kind, hx, spd, note = S4.ANIM[bid][k]
        mat = mat_neon_hex("M_" + bid + "_" + k, hx) if kind == "neon" else atlas
        objs.append(m.to_object(bid + "_" + k, mat, coll))
    for o in objs: o.parent = root; o["sb_board"] = 1; _clean(o)
    per = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs}
    centers = {}
    for o in objs:
        vs = [v.co for v in o.data.vertices]
        mn = [min(v[i] for v in vs) for i in range(3)]; mx = [max(v[i] for v in vs) for i in range(3)]
        centers[o.name] = [round((mn[i] + mx[i]) / 2, 3) for i in range(3)]
    allv = [v.co for o in objs for v in o.data.vertices]
    tail = min(p[1] for p in S4.outline(b))
    return dict(Id=bid, per=per, tris=sum(per.values()), zb=[round(zb(S4.FOOT_Y), 3), round(zb(-S4.FOOT_Y), 3)],
                minz=round(min(v.z for v in allv), 3), maxz=round(max(v.z for v in allv), 3),
                ext=[round(min(v.x for v in allv), 2), round(max(v.x for v in allv), 2), round(min(v.y for v in allv), 2), round(max(v.y for v in allv), 2)],
                tail=[round(tail, 3), round(f(tail + 0.06), 3)], centers=centers)


def build_all():
    for o in list(bpy.data.objects):
        if o.get("sb_board"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Board_"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    return [build_board(b["Id"]) for b in S4.BOARDS]


def export_board(bid):
    root = bpy.data.objects[bid]; objs = [o for o in root.children if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    p = os.path.join(OUT4, bid + ".fbx")
    bpy.ops.export_scene.fbx(filepath=p, use_selection=True, object_types={"MESH"}, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", mesh_smooth_type="FACE", path_mode="COPY", embed_textures=True,
                             bake_space_transform=False, use_triangles=True)
    return os.path.getsize(p)


def export_all():
    return {b["Id"]: export_board(b["Id"]) for b in S4.BOARDS}


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT4, "boards4.blend"))


# ------------------------------------------------------------------ showcase renders (dark studio, bloom)
def setup_showcase():
    BB["setup_render"]()
    sc = bpy.context.scene; sc.render.resolution_x = 1200; sc.render.resolution_y = 900
    try: sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Punchy"
    except Exception:
        try: sc.view_settings.view_transform = "Filmic"
        except Exception: pass
    w = sc.world; bg = w.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = BB["hexrgb"]("#1A2036"); bg.inputs[1].default_value = 1.0
    sc.render.film_transparent = True
    L = {o.name: o for o in bpy.data.objects if o.type == "LIGHT"}
    if "Key" in L: L["Key"].data.energy = 3.6; L["Key"].data.color = (1.0, 0.95, 0.88)
    if "Fill" in L: L["Fill"].data.energy = 0.9; L["Fill"].data.color = (0.75, 0.82, 1.0)
    if "Under" in L: L["Under"].data.energy = 1.0
    rim = bpy.data.objects.get("Rim")
    if not rim:
        d = bpy.data.lights.new("Rim", "SUN"); rim = bpy.data.objects.new("Rim", d); rim["sb_rig"] = 1
        bpy.data.collections["RenderRig"].objects.link(rim)
    rim.data.energy = 2.6; rim.data.color = (0.55, 0.75, 1.0); rim.rotation_euler = (math.radians(70), 0, math.radians(-150))
    try:
        ng = bpy.data.node_groups.get("SB_Comp"); gl = [n for n in ng.nodes if n.type == "GLARE"][0]
        gl.inputs["Threshold"].default_value = 1.2; gl.inputs["Strength"].default_value = 0.8; gl.inputs["Size"].default_value = 0.5
    except Exception as e: print("glare", e)


def _only(bid):
    for b in S4.BOARDS:
        lc = bpy.context.view_layer.layer_collection.children.get("Board_" + b["Id"])
        if lc: lc.exclude = (bid is not None and b["Id"] != bid)
    for c in bpy.data.collections:
        if c.name.startswith("Board_") and c.name[6:] not in S4.BY_ID:
            lc = bpy.context.view_layer.layer_collection.children.get(c.name)
            if lc: lc.exclude = True


def render_v4(bid):
    _only(bid); os.makedirs(SHOTS4, exist_ok=True)
    sc = bpy.context.scene; cam = bpy.data.objects["Cam"]; root = bpy.data.objects[bid]; aim = BB["_aim"]
    sc.render.resolution_x = 1200; sc.render.resolution_y = 900
    root.rotation_euler = (0, 0, math.radians(-40)); root.location = (0, 0, 0)
    aim(cam, (4.9, -5.6, 4.4), (0, 0, 0.30)); cam.data.lens = 52
    sc.render.filepath = os.path.join(SHOTS4, bid + "_hero.png"); bpy.ops.render.render(write_still=True)
    sc.render.resolution_x = 500; sc.render.resolution_y = 1100
    root.rotation_euler = (0, 0, 0)
    aim(cam, (0, -0.001, 13.0), (0, 0, 0)); cam.data.lens = 72
    sc.render.filepath = os.path.join(SHOTS4, bid + "_top.png"); bpy.ops.render.render(write_still=True)
    root.rotation_euler = (0, math.radians(180), 0)
    sc.render.filepath = os.path.join(SHOTS4, bid + "_base.png"); bpy.ops.render.render(write_still=True)
    root.rotation_euler = (0, 0, 0)
    return True
