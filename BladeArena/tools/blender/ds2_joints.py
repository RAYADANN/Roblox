# Joint check renders (ЦЕЛЬНОСТЬ): full knife side / top / bottom at high res, ortho, pre-bake paint materials.
# exec after ds2_run.py; joints(tag, label) -> _wip/joints/<NAMES>_<label>_<view>.png
import bpy, math, os
from mathutils import Matrix
def joints(tag, label, res=(2400, 640), samples=20):
    d = OUT_IMG + "/_wip/joints"; os.makedirs(d, exist_ok=True)
    cam = setup(res, samples=samples); show_only(tag)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{tag}_Body"]; keep = body.matrix_world.copy()
    for view, M in (("side", Matrix.Rotation(-math.pi / 2, 4, 'Z')),
                    ("top", Matrix.Rotation(-math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'Y')),
                    ("bottom", Matrix.Rotation(-math.pi / 2, 4, 'Z') @ Matrix.Rotation(-math.pi / 2, 4, 'Y'))):
        body.matrix_world = M; body.location = (0, 0, 0); frame(cam, body, margin=1.04)
        bpy.context.scene.render.filepath = f"{d}/{NAMES[tag]}_{label}_{view}.png"
        bpy.ops.render.render(write_still=True)
    body.matrix_world = keep
