# Preview renders for knives v5 (same camera/light rig as v2/v3/v4). exec() after kv5_lib.py
import bpy, math
from mathutils import Vector, Matrix
exec(open(_D + r"\kv2_render.py", encoding="utf-8").read())
OUT_IMG = ROOT + r"\docs\references\weapons\knives_8"
HERO = {}

def show_only(tag):
    for c in bpy.context.scene.collection.children:
        on = c.name == f"KV5_{tag}"
        c.hide_render = not on; c.hide_viewport = not on

def pose(body, mode):
    if mode == "side":
        body.matrix_world = Matrix.Rotation(-math.pi / 2, 4, 'Z')
    else:
        az, tl, rl = HERO.get(body.name[:-5], (-50, -26, 10))
        body.matrix_world = Matrix.Rotation(math.radians(az), 4, 'Z') @ Matrix.Rotation(math.radians(tl), 4, 'Y') @ Matrix.Rotation(math.radians(rl), 4, 'X')
    body.location = (0, 0, 0)

def render(tag, mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(tag)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{tag}_Body"]
    keep = body.matrix_world.copy()
    pose(body, mode); frame_cam(cam, body, mode, margin=1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep
