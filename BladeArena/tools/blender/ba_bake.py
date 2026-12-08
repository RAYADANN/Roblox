import bpy, math
exec(open(r"C:\Projects\Roblox\BladeArena\tools\blender\ba_lib.py").read())

def uv_unwrap(ob, margin=0.02):
    for o in bpy.context.view_layer.objects: o.select_set(False)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=margin, scale_to_bounds=True)
    bpy.ops.object.mode_set(mode='OBJECT')

def bake_knife(n, size=1024, samples=24):
    ob = bpy.data.objects[f"Knife_{n}_Body"]
    keep = ob.matrix_world.copy(); ob.matrix_world = Matrix()
    hid = []
    for o in bpy.data.objects:
        if o is ob or o.parent is ob or o.hide_render: continue
        o.hide_render = True; hid.append(o)
    uv_unwrap(ob)
    imgs = bake_set(ob, f"T_Knife_{n}", size=size, samples=samples)
    fin = pbr_mat(f"M_Knife_{n}", imgs)
    ob["paint_mats"] = ",".join(m.name for m in ob.data.materials if m)
    ob.data.materials.clear(); ob.data.materials.append(fin)
    for p in ob.data.polygons: p.material_index = 0
    ob.matrix_world = keep
    for o in hid: o.hide_render = False
    return ob
