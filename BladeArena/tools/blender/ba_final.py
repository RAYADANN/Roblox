import bpy, math, os
from mathutils import Vector, Matrix
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_lib.py").read())
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_fp.py").read())
R = ROOT
SKIN_TINT = (0.78, 0.52, 0.38)      # sample avatar skin (code sets real one)
SLEEVE_TINT = (0.09, 0.22, 0.55)    # sample torso colour

def bake_arms():
    arm = bpy.data.objects["FP_Arms_Rig"]
    arm.data.pose_position = 'REST'
    hid = []
    for o in bpy.data.objects:
        if o.type == 'MESH' and not o.name.endswith(("_Arm_Skin", "_Arm_Sleeve")) and not o.hide_render:
            o.hide_render = True; hid.append(o)
    out = {}
    for side in "RL":
        for part, size in (("Skin", 1024), ("Sleeve", 512)):
            ob = bpy.data.objects[f"{side}_Arm_{part}"]
            ob.data.materials.clear(); ob.data.materials.append(bpy.data.materials[f"Paint_Arm_{part}"])
            for o2 in bpy.data.objects:
                if o2.type == 'MESH' and o2 is not ob and not o2.hide_render and o2.name.endswith(("_Arm_Skin", "_Arm_Sleeve")):
                    o2.hide_render = True; hid.append(o2)
            if not ob.data.uv_layers:
                for o3 in bpy.context.view_layer.objects: o3.select_set(False)
                bpy.context.view_layer.objects.active = ob; ob.select_set(True)
                bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
                bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.01, scale_to_bounds=True)
                bpy.ops.object.mode_set(mode='OBJECT')
            imgs = bake_set(ob, f"T_Arm_{side}_{part}", size=size, samples=16)
            out[ob.name] = imgs
            for o2 in list(hid):
                if o2.name.endswith(("_Arm_Skin", "_Arm_Sleeve")): o2.hide_render = False; hid.remove(o2)
    for o in hid: o.hide_render = False
    arm.data.pose_position = 'POSE'
    return out

def arm_final_mats(imgs):
    for side in "RL":
        for part, tint in (("Skin", SKIN_TINT), ("Sleeve", SLEEVE_TINT)):
            ob = bpy.data.objects[f"{side}_Arm_{part}"]
            m = pbr_mat(f"M_Arm_{side}_{part}", imgs[ob.name])
            nt = m.node_tree; p = nt.nodes["Principled BSDF"]
            col = [n for n in nt.nodes if n.type == 'TEX_IMAGE' and n.image.name.endswith("COLOR")][0]
            mul = nt.nodes.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.name = "TINT"
            mul.inputs['Factor'].default_value = 1.0; mul.inputs['B'].default_value = (*tint, 1)
            nt.links.new(col.outputs['Color'], mul.inputs['A']); nt.links.new(mul.outputs['Result'], p.inputs['Base Color'])
            # metal/rough maps: keep rough, metal 0
            for n in nt.nodes:
                if n.type == 'TEX_IMAGE' and n.image.name.endswith("METAL"):
                    for l in list(n.outputs['Color'].links): nt.links.remove(l)
            p.inputs['Metallic'].default_value = 0.0
            if part == "Skin":
                p.inputs['Subsurface Weight'].default_value = 0.12; p.inputs['Subsurface Radius'].default_value = (0.01, 0.004, 0.002)
            p.inputs['Specular IOR Level'].default_value = 0.35
            ob.data.materials.clear(); ob.data.materials.append(m)

HAND_OVR = {"R": {"Hand": (0, 0, -34)}, "L": {"Hand": (0, 0, -26)}}

def left_copy(v):
    b = bpy.data.objects[f"Knife_{v}_Body"]; c = bpy.data.collections[f"Knife_{v}"]
    l = bpy.data.objects.get(f"Knife_{v}_Body_L")
    if not l:
        l = b.copy(); l.name = f"Knife_{v}_Body_L"; c.objects.link(l)
        g = bpy.data.objects[f"Knife_{v}_Glow"].copy(); g.name = f"Knife_{v}_Glow_L"; c.objects.link(g)
        g.parent = l; g.matrix_parent_inverse = Matrix()
    return l

def fp_lights():
    light("L_key", (0.55, 0.05, 0.55), 13, 0.8, (1, 0.93, 0.82), (0, 0.28, -0.12))
    light("L_fill", (-0.7, 0.0, 0.15), 3.5, 1.5, (0.65, 0.78, 1.0), (0, 0.28, -0.12))
    light("L_rim", (0.0, 1.0, 0.45), 22, 0.8, (0.70, 0.86, 1.0), (0, 0.28, -0.12))
    w = bpy.data.worlds["BA_World"].node_tree.nodes; w["Background"].inputs["Strength"].default_value = 0.42
    sc = bpy.context.scene; sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.view_settings.exposure = 0.0

def fp_render(v, out, samples=48):
    arm = bpy.data.objects["FP_Arms_Rig"]
    for s in "RL": pose_grip(arm, s, HAND_OVR.get(s))
    kR = bpy.data.objects[f"Knife_{v}_Body"]; kL = left_copy(v)
    kR.hide_render = False; kL.hide_render = False
    attach_knife(arm, "R", kR); attach_knife(arm, "L", kL)
    only(["FP_Arms", f"Knife_{v}"])
    fp_camera(); fp_lights()
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = samples
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)

def product_lights():
    light("L_key", (0.45, -0.75, 0.75), 13, 1.6, (1, 0.94, 0.85), (0, 0, 0))
    light("L_fill", (-0.9, -0.2, 0.4), 9, 1.5, (0.70, 0.80, 1.0), (0, 0, 0))
    light("L_rim", (-0.2, 0.9, 0.5), 30, 0.6, (0.75, 0.88, 1.0), (0, 0, 0))
    bpy.data.worlds["BA_World"].node_tree.nodes["Background"].inputs["Strength"].default_value = 0.45
    sc = bpy.context.scene; sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'; sc.view_settings.exposure = 0.0

SHOTS = {
    "1_side": ((0, 0, -90), (0.0, -0.05, 1.0), 0.78),
    "2_hero": ((0, -12, -58), (0.10, -0.38, 0.92), 0.70),
    "3_tip34": ((0, 0, -90), (0.75, -0.45, 0.48), 0.62),
}

def product_shot(v, key, out, samples=48):
    b = bpy.data.objects[f"Knife_{v}_Body"]
    b.parent = None; b.matrix_world = Matrix()
    rot, cdir, dist = SHOTS[key]
    b.rotation_euler = tuple(math.radians(a) for a in rot); b.location = (0, 0, 0)
    bpy.context.view_layer.update()
    from mathutils import Euler
    Mw = Matrix.LocRotScale(Vector((0, 0, 0)), Euler(b.rotation_euler), Vector((1, 1, 1)))
    vs = [Mw @ v.co for v in b.data.vertices]
    lo = Vector([min(v[i] for v in vs) for i in range(3)]); hi = Vector([max(v[i] for v in vs) for i in range(3)])
    ctr = (lo + hi) / 2
    only([f"Knife_{v}"])
    l = bpy.data.objects.get(f"Knife_{v}_Body_L"); lg = bpy.data.objects.get(f"Knife_{v}_Glow_L")
    for x in (l, lg):
        if x: x.hide_render = True
    cam = setup_studio((1600, 1000)); product_lights()
    d = Vector(cdir).normalized()
    look(cam, ctr + d * dist, ctr, lens=100)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = samples
    sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
    for x in (l, lg):
        if x: x.hide_render = False
