# Daily-reward board "Golden Week" (DailyLegend) in Blender 5.x. Reuses the v4 builder with boardsD_spec.
#   ROOT=r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT+r"\tools\blender\boardsD_build.py").read()); build_all(); export_all(); save_blend()
# Textures first (VM): python3 tools/blender/boardsD_textures.py assets/models/boardsD
import bpy, math, os, sys, importlib
from mathutils import Vector

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import boardsD_spec as SD; importlib.reload(SD)
G4 = {"ROOT": ROOT, "__name__": "b4x"}
exec(open(os.path.join(TOOLS, "boards4_build.py")).read(), G4)
OUTD = os.path.join(ROOT, "assets", "models", "boardsD")
SHOTSD = os.path.join(ROOT, "docs", "reports", "shots", "boardsD")
BB, B3 = G4["BB"], G4["B3"]
BB["S"] = SD; BB["OUT"] = OUTD; BB["SHOTS"] = SHOTSD; B3["S3"] = SD
G4["S4"] = SD; G4["OUT4"] = OUTD; G4["SHOTS4"] = SHOTSD
MB, TOPZ, sweep, plate, sphere, feather = BB["MB"], BB["TOPZ"], B3["sweep"], B3["plate"], G4["sphere"], G4["feather"]


def _star3d(mb, x, y, zb, R, big=False):
    """two-tone raised star: gold body + light-gold top facet (reads as a bevel)"""
    t = 0.07 if big else 0.05
    plate(mb, SD.star_pts(0, 0, R, R * 0.48), lambda u, v, d: (x + u, y + v, zb + t / 2 + d), t, "x1")
    plate(mb, SD.star_pts(0, 0, R * 0.62, R * 0.30), lambda u, v, d: (x + u, y + v, zb + t + 0.008 + d), 0.016, "x2")


def extras(bid, mb, nb, nb2, anim, f):
    z = lambda y: f(y) + TOPZ
    if bid != "DailyLegend": return
    # ---- nose: spinning sun disc (Anim1, neon) inside a static gold ring on a post
    cx, cy = SD.SUN_C; hz = z(cy) + 0.56
    A = anim["Anim1"]
    plate(A, SD.sun_pts(0.34, 0.21, 12), lambda u, v, d: (cx + u, cy + d, hz + v), 0.045, "x1")
    sweep(A, [(cx, cy - 0.045, hz), (cx, cy - 0.025, hz), (cx, cy + 0.025, hz), (cx, cy + 0.045, hz)], [0.10, 0.155, 0.155, 0.10], 16, "x1")
    ring = [(cx + 0.43 * math.cos(2 * math.pi * k / 28), cy, hz + 0.43 * math.sin(2 * math.pi * k / 28)) for k in range(29)]
    sweep(mb, ring, [0.032] * 29, 6, "x3", cap0=False, cap1=False)
    for k in range(4):  # little gold beads on the ring (diagonals)
        a = 2 * math.pi * k / 4 + math.pi / 4; sphere(mb, (cx + 0.43 * math.cos(a), cy, hz + 0.43 * math.sin(a)), 0.05, "x2", 6)
    sweep(mb, [(cx, cy, z(cy) - 0.01), (cx, cy, z(cy) + 0.06), (cx, cy, hz - 0.43)], [0.09, 0.05, 0.035], 10, "x3")
    sweep(mb, [(cx, cy, z(cy) - 0.01), (cx, cy, z(cy) + 0.03)], [0.13, 0.11], 12, "x4")
    # ---- 7 stars: days 1..6 along the rails + the big 7th on the tail
    for x, y, r in SD.STARS: _star3d(mb, x, y, z(y) + 0.005, r)
    sx, sy, sr = SD.STAR7; zs = z(sy)
    sweep(mb, [(sx, sy, zs - 0.01), (sx, sy, zs + 0.045)], [sr * 1.30, sr * 1.24], 16, "x4")          # purple plinth
    sweep(mb, [(sx, sy, zs + 0.045), (sx, sy, zs + 0.06)], [sr * 1.30, sr * 1.20], 16, "x3", cap0=False)  # gold lip
    _star3d(mb, sx, sy, zs + 0.06, sr, True)
    sphere(nb2, (sx, sy, zs + 0.06 + 0.07 + 0.03), 0.045, "x5", 10, 0.6)                            # gem in the centre
    # ---- wing rays: five gold rays fan out from the 7th star over the tail points
    el = math.radians(13)
    for tx, ty in SD.RAYS:
        dx, dy = tx - sx, ty - sy; L0 = math.hypot(dx, dy); d = Vector((dx / L0 * math.cos(el), dy / L0 * math.cos(el), math.sin(el)))
        root = Vector((sx + dx / L0 * sr * 1.15, sy + dy / L0 * sr * 1.15, zs + 0.05)); L = L0 - sr * 1.15 + 0.10
        w = 0.10 if abs(tx) < 0.1 else 0.085
        feather(mb, root - Vector((0, 0, 0.015)), d, L * 1.08, w * 1.25, "x3", 0.03)
        feather(mb, root, d, L, w, "x1", 0.04)
        feather(nb, root + Vector((0, 0, 0.026)) + d * (L * 0.10), d, L * 0.72, 0.02, "x5", 0.02, 0.6)


G4["extras"] = extras


def build_all():
    for o in list(bpy.data.objects):
        if o.get("sb_board"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Board_"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    return [G4["build_board"](b["Id"]) for b in SD.BOARDS]


def export_all():
    os.makedirs(OUTD, exist_ok=True)
    return {b["Id"]: G4["export_board"](b["Id"]) for b in SD.BOARDS}


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTD, "boardsD.blend"))


setup_showcase = G4["setup_showcase"]; render_v4 = G4["render_v4"]


def render_close(bid="DailyLegend"):
    """close-up from behind (game camera side): tail rays + 7th star in front, sun disc beyond"""
    G4["_only"](bid); os.makedirs(SHOTSD, exist_ok=True)
    sc = bpy.context.scene; cam = bpy.data.objects["Cam"]; root = bpy.data.objects[bid]
    sc.render.resolution_x = 1200; sc.render.resolution_y = 900
    root.rotation_euler = (0, 0, math.radians(-20)); root.location = (0, 0, 0)
    BB["_aim"](cam, (1.6, -6.2, 2.4), (0, 0.4, 0.35)); cam.data.lens = 50
    sc.render.filepath = os.path.join(SHOTSD, bid + "_close.png"); bpy.ops.render.render(write_still=True)
    root.rotation_euler = (0, 0, 0)
    return True
