import bpy, math
from mathutils import Vector, Matrix, Euler
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_render.py").read())

GRIP = {  # bone: (x, y, z) degrees, local axes; curl is about local X
    "Index1": (-78, 0, 4), "Index2": (-98, 0, 0), "Index3": (-55, 0, 0),
    "Middle1": (-82, 0, 0), "Middle2": (-100, 0, 0), "Middle3": (-55, 0, 0),
    "Ring1": (-84, 0, -3), "Ring2": (-100, 0, 0), "Ring3": (-52, 0, 0),
    "Pinky1": (-84, 0, -6), "Pinky2": (-95, 0, 0), "Pinky3": (-50, 0, 0),
    "Thumb1": (-20, 0, 20), "Thumb2": (-35, 0, 0), "Thumb3": (-30, 0, 0),
    "Hand": (0, 0, 0),
}

def pose_grip(arm, side, overrides=None, sign=1):
    g = dict(GRIP); g.update(overrides or {})
    for k, (x, y, z) in g.items():
        pb = arm.pose.bones.get(f"{side}_{k}")
        if not pb: continue
        pb.rotation_mode = 'XYZ'
        pb.rotation_euler = (math.radians(x) * sign, math.radians(y), math.radians(z))

def attach_knife(arm, side, body):
    sock = arm.pose.bones[f"{side}_KnifeSocket"]
    body.parent = arm; body.parent_type = 'BONE'; body.parent_bone = sock.name
    bpy.context.view_layer.update()
    body.matrix_world = arm.matrix_world @ sock.matrix

def fp_camera(fov=70, res=(1920, 1080)):
    cam = setup_studio(res)
    cam.location = (0, 0, 0); cam.rotation_euler = (math.radians(90), 0, 0)
    cam.data.type = 'PERSP'; cam.data.sensor_fit = 'VERTICAL'; cam.data.angle = math.radians(fov)
    cam.data.clip_start = 0.01
    return cam
