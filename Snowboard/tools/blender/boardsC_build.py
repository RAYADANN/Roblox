# Community board "Snow Crew" in Blender 5.x. Reuses the v4 builder with boardsC_spec.
#   ROOT=r"C:\Projects\Roblox\Snowboard"; exec(open(ROOT+r"\tools\blender\boardsC_build.py").read()); build_all(); export_all(); save_blend()
# Textures first (VM): python3 tools/blender/boardsC_textures.py assets/models/boardsC
import bpy, math, os, sys, importlib
from mathutils import Vector

ROOT = globals().get("ROOT", r"C:\Projects\Roblox\Snowboard")
TOOLS = os.path.join(ROOT, "tools", "blender")
if TOOLS not in sys.path: sys.path.insert(0, TOOLS)
import boardsC_spec as SC; importlib.reload(SC)
G4 = {"ROOT": ROOT, "__name__": "b4x"}
exec(open(os.path.join(TOOLS, "boards4_build.py")).read(), G4)
OUTC = os.path.join(ROOT, "assets", "models", "boardsC")
SHOTSC = os.path.join(ROOT, "docs", "reports", "shots", "boardsC")
BB, B3 = G4["BB"], G4["B3"]
BB["S"] = SC; BB["OUT"] = OUTC; BB["SHOTS"] = SHOTSC; B3["S3"] = SC
G4["S4"] = SC; G4["OUT4"] = OUTC; G4["SHOTS4"] = SHOTSC
MB, TOPZ, sweep, plate, prism, sphere = BB["MB"], BB["TOPZ"], B3["sweep"], B3["plate"], B3["prism"], G4["sphere"]


def extras(bid, mb, nb, nb2, anim, f):
    z = lambda y: f(y) + TOPZ
    if bid != "Community": return
    # floating ice heart above the nose (Anim1, spins about model Up); vertical plate in the XZ plane
    hx, hy = SC.HEART_C; hz = z(hy) + 0.50
    hp = SC.heart_pts(0, 0, 0.24, 40)
    plate(anim["Anim1"], hp, lambda u, v, d: (hx + u, hy + d, hz + v), 0.07, "x2")
    sweep(mb, [(hx, hy, z(hy) - 0.01), (hx, hy, z(hy) + 0.07)], [0.07, 0.05], 10, "x5")      # little pedestal
    sweep(mb, [(hx, hy, z(hy) + 0.07), (hx, hy, z(hy) + 0.10)], [0.05, 0.0], 10, "x6")
    # the crew: three snowball heads on the tail lobes, blue beanies with white pompoms, navy eyes, gold scarf on the middle one
    for i, (cx, cy, r) in enumerate(SC.CREW):
        zc = z(cy) + r * 0.80
        sphere(mb, (cx, cy, zc), r, "x1", 10, 0.92)
        cap = "x5" if i != 0 else "x2"
        sweep(mb, [(cx, cy, zc + r * 0.30), (cx, cy, zc + r * 0.62), (cx, cy, zc + r * 1.00)], [r * 0.98, r * 0.86, r * 0.30], 10, cap, cap0=False)
        sweep(mb, [(cx, cy, zc + r * 0.26), (cx, cy, zc + r * 0.40)], [r * 1.04, r * 1.04], 10, "x6", cap0=False, cap1=False)  # cuff
        sphere(mb, (cx, cy, zc + r * 1.12), r * 0.30, "x6", 6, 1.0)                                    # pompom
        for sd in (-1, 1):  # eyes on the outward (-Y) face, slightly up
            ex = cx + sd * r * 0.34; ey = cy - r * 0.88; ez = zc + r * 0.12
            sphere(mb, (ex, ey, ez), r * 0.13, "x4", 6, 1.0)
        sweep(mb, [(cx - r * 0.22, cy - r * 0.86, zc - r * 0.22), (cx, cy - r * 0.97, zc - r * 0.32), (cx + r * 0.22, cy - r * 0.86, zc - r * 0.22)],
              [0.010, 0.013, 0.010], 5, "x4")                                                           # smile
        sweep(mb, [(cx, cy - r * 0.95, zc - r * 0.02), (cx, cy - r * 1.22, zc - r * 0.04)], [r * 0.10, 0.0], 6, "x3")  # carrot nose
    # gold star badge: raised rim ring around the neon star
    sx, sy = SC.STAR_C
    ring_pts = [(sx + 0.31 * math.cos(2 * math.pi * k / 36), sy + 0.31 * math.sin(2 * math.pi * k / 36), z(sy) + 0.012) for k in range(37)]
    sweep(mb, ring_pts, [0.022] * 37, 6, "x3", cap0=False, cap1=False, squash=0.6)


G4["extras"] = extras


def build_all():
    for o in list(bpy.data.objects):
        if o.get("sb_board"): bpy.data.objects.remove(o, do_unlink=True)
    for c in list(bpy.data.collections):
        if c.name.startswith("Board_"): bpy.data.collections.remove(c)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    return [G4["build_board"](b["Id"]) for b in SC.BOARDS]


def export_all():
    os.makedirs(OUTC, exist_ok=True)
    return {b["Id"]: G4["export_board"](b["Id"]) for b in SC.BOARDS}


def save_blend():
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUTC, "boardsC.blend"))


setup_showcase = G4["setup_showcase"]; render_v4 = G4["render_v4"]
