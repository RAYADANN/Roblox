# Showcase renders for SKI batch 1 (run after skis1_build.py in the same G dict):
#   exec(open(G["ROOT"] + r"\tools\blender\skis1_render.py").read(), G); G["render_all"]()
# Output -> docs/reports/shots/skis1/: sheet_top.png, hero_<Id>.png, mannequin.png (transparent film + shadow catcher)
# Then compose on VM: python3 tools/blender/skis1_sheet.py
import bpy, math, os
from mathutils import Vector, Matrix

SHOTS = os.path.join(ROOT, "docs", "reports", "shots", "skis1")
REF_COLL = "REF_R15_20261115"


def _coll(name):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in [x.name for x in bpy.context.scene.collection.children]: bpy.context.scene.collection.children.link(c)
    return c


def _clear(coll):
    for o in list(coll.objects): bpy.data.objects.remove(o, do_unlink=True)


def _inst(src, coll, name):
    o = bpy.data.objects.new(name, bpy.data.objects[src].data); coll.objects.link(o); return o


def _layer(name, on):
    def walk(lc):
        if lc.name == name: lc.exclude = not on; return True
        return any(walk(c) for c in lc.children)
    walk(bpy.context.view_layer.layer_collection)


def setup():
    sc = bpy.context.scene; sc.render.engine = "CYCLES"
    try:
        prefs = bpy.context.preferences.addons["cycles"].preferences
        for t in ("OPTIX", "CUDA", "HIP", "ONEAPI", "METAL"):
            try:
                prefs.compute_device_type = t; prefs.get_devices()
                if any(d.type == t for d in prefs.devices):
                    for d in prefs.devices: d.use = True
                    sc.cycles.device = "GPU"; break
            except Exception: pass
    except Exception as e: print("gpu", e)
    sc.cycles.samples = 48; sc.cycles.use_denoising = True; sc.render.film_transparent = True
    try: sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Punchy"
    except Exception:
        try: sc.view_settings.look = "Punchy"
        except Exception: pass
    w = sc.world or bpy.data.worlds.new("World"); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get("Background"); bg.inputs[0].default_value = (0.05, 0.065, 0.12, 1); bg.inputs[1].default_value = 0.9
    R = _coll("SK1_RIG"); _clear(R)
    def area(name, loc, energy, col, size):
        d = bpy.data.lights.new(name, "AREA"); d.energy = energy; d.color = col; d.size = size
        o = bpy.data.objects.new(name, d); R.objects.link(o); o.location = loc
        o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler(); return o
    area("SK1_Key", (-5, -6, 9), 1400, (1.0, 0.93, 0.85), 7)
    area("SK1_Rim", (5, 9, 5), 900, (0.6, 0.75, 1.0), 5)
    area("SK1_Fill", (8, -4, 3), 250, (0.85, 0.9, 1.0), 6)
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0)); pl = bpy.context.active_object; pl.name = "SK1_Catcher"
    for c in pl.users_collection: c.objects.unlink(pl)
    R.objects.link(pl); pl.is_shadow_catcher = True
    cd = bpy.data.cameras.new("SK1_Cam"); cam = bpy.data.objects.new("SK1_Cam", cd); R.objects.link(cam); sc.camera = cam
    return cam, pl


def aim(cam, loc, tgt):
    cam.location = loc; cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()


def _render(path, rx, ry):
    sc = bpy.context.scene; sc.render.resolution_x = rx; sc.render.resolution_y = ry; sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = path; bpy.ops.render.render(write_still=True)


def _place_pair(pid, coll, cx, cy=0.0, yaw=0.0):
    rot = Matrix.Rotation(math.radians(-90 + yaw), 4, "Z")
    for side, dx in (("L", 0.10), ("R", -0.10)):
        o = _inst(pid + "_Ski" + side, coll, "I_" + pid + "_Ski" + side)
        o.matrix_world = Matrix.Translation((cx, cy, 0)) @ rot @ Matrix.Translation((0, dx, 0))
    for side, sx, zl in (("L", -1.0, -0.43), ("R", 1.0, 0.77)):
        o = _inst(pid + "_Pole" + side, coll, "I_" + pid + "_Pole" + side)
        o.matrix_world = Matrix.Translation((cx + sx, cy - 2.8, zl)) @ Matrix.Rotation(math.radians(-90), 4, "X")


SP = 2.6  # pair spacing on the top sheet (wider skis, 21:03)


def render_all(ids=None, shots=None, sheet=True, hero=True, mann=None):
    """mann = list of pair ids for the mannequin check (rendered as mannequin_<Id>.png / mannequin_back_<Id>.png)."""
    global SHOTS
    SHOTS = shots or SHOTS; os.makedirs(SHOTS, exist_ok=True)
    ids = ids or [p["Id"] for p in S.PAIRS]
    cam, pl = setup(); _layer(REF_COLL, False); _layer("SKIS1", False); _layer("SKIS2", False); _layer("TEST_helmet", False)
    T = _coll("SK1_SHEET"); _clear(T); _layer("SK1_SHEET", True)
    # 1) top view of all pairs (ortho)
    if sheet:
        for i, pid in enumerate(ids): _place_pair(pid, T, (i - (len(ids) - 1) / 2) * SP)
        osc = len(ids) * SP + 0.4; rx = 3000; ry = int(rx * 7.6 / osc) // 2 * 2
        cam.data.type = "ORTHO"; cam.data.ortho_scale = osc; aim(cam, (0, 0, 20), (0, 0, 0)); cam.rotation_euler = (0, 0, 0)
        _render(os.path.join(SHOTS, "sheet_top.png"), rx, ry)
    # 2) hero 3/4 per pair
    cam.data.type = "PERSP"; cam.data.lens = 50
    for pid in (ids if hero else []):
        _clear(T)
        rot = Matrix.Rotation(math.radians(-90 + 28), 4, "Z")
        for side, dy in (("L", 0.12), ("R", -0.12)):
            o = _inst(pid + "_Ski" + side, T, "H_" + side); o.matrix_world = rot @ Matrix.Translation((0, (0.5 - 0.27) * (1 if side == "L" else -1), 0))
        for side, sx in (("L", -0.98), ("R", 0.98)):
            o = _inst(pid + "_Pole" + side, T, "H_P" + side)
            y0 = -0.6 if side == "L" else 0.6
            o.matrix_world = Matrix.Rotation(math.radians(28), 4, "Z") @ Matrix.Translation((sx, -0.6, 0.168)) @ Matrix.Rotation(math.radians(-90), 4, "X") @ Matrix.Translation((0, -y0, -1.7))
        cam.data.lens = 58; aim(cam, (5.2, -6.4, 5.0), (0.0, -0.1, 0.15))
        _render(os.path.join(SHOTS, "hero_" + pid + ".png"), 800, 600)
    # 3) mannequin scale check (first pair): rider faces +Y, feet bottom z = -3.006
    for pid in (mann or []): _mannequin(pid, T, cam, pl)
    _layer(REF_COLL, True); _layer("SKIS1", True); _layer("SK1_SHEET", False)
    return "ok"


def _mannequin(pid, T, cam, pl):
    _clear(T); _layer(REF_COLL, True)
    _layer(REF_COLL + "_clouds", False)
    zp = S.thick(S.BOOT_X) + S.PLATE_H; ground = -3.006 - zp
    for side in ("L", "R"):
        o = _inst(pid + "_Ski" + side, T, "M_Ski" + side)
        o.matrix_world = Matrix.Translation((0, S.BOOT_X, ground)) @ Matrix.Rotation(math.radians(-90), 4, "Z")
    for side, hx in (("L", -1.5), ("R", 1.5)):
        o = _inst(pid + "_Pole" + side, T, "M_Pole" + side); y0 = -0.6 if side == "L" else 0.6
        drop = -1.0078 - ground; a = -math.acos(min(1, drop / 3.16))
        o.matrix_world = Matrix.Translation((hx, 0, -1.0078)) @ Matrix.Rotation(a, 4, "X") @ Matrix.Translation((0, -y0, -3.16))
    pl.location.z = ground
    aim(cam, (9.5, 5.0, 1.2), (0, 0.6, -1.2)); cam.data.lens = 45
    _render(os.path.join(SHOTS, "mannequin_" + pid + ".png"), 900, 1000)
    aim(cam, (0.0, -9.0, 3.2), (0, 0.8, -2.2)); cam.data.lens = 45
    _render(os.path.join(SHOTS, "mannequin_back_" + pid + ".png"), 900, 700)
    pl.location.z = 0
