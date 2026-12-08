# render base knives (L v5, H v4) hero/side/low in the same setup -> refs/L_twinfang_*, refs/H_stiletto_*
import bpy, math
from mathutils import Matrix
RF = ROOT + "/docs/references/weapons/refs"
for fbx, nm in (("Knife_L_v5", "L_twinfang"), ("Knife_H_v4", "H_stiletto")):
    for o in list(bpy.data.objects):
        if o.name.startswith("BASE_"): bpy.data.objects.remove(o, do_unlink=True)
    c = coll(f"F4C_{nm}")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=ROOT + f"/base/{fbx}.fbx")
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        for cc in list(o.users_collection): cc.objects.unlink(o)
        c.objects.link(o)
    meshes = [o for o in new if o.type == 'MESH']
    print("imported", [(o.name, o.type, o.parent.name if o.parent else None) for o in new][:12])
    body = [o for o in meshes if o.name.endswith("_Body")][0]
    im = bpy.data.images.load(ROOT + f"/base/T_{fbx}_COLOR.png")
    print("meshes", [o.name for o in meshes])
    for o in meshes:
        if o.name.endswith("_Outline"): mm = outline_mat()
        elif o.name.endswith("_Glow"): mm = glow_mat3(f"G_{nm}", "cyan")
        elif o.name.endswith("_Gem"): mm = glow_mat3(f"M_{nm}", "magenta")
        else: mm = preview_mat(f"P_{nm}", im)
        o.data.materials.clear(); o.data.materials.append(mm)
    root = body
    while root.parent: root = root.parent
    root.name = f"{nm}_Body" if root is not body else root.name
    NAMES[nm] = nm
    tagb = root.name[:-5]
    for m in ("hero", "side", "low"):
        cam = setup((1600, 1000), samples=24); show_only(tagb if False else nm)
        bpy.data.objects["KV2_Key"].data.energy = 26
        keep = root.matrix_world.copy(); pose(root, m); frame(cam, root, 1.10 if m == "low" else 1.08)
        bpy.context.scene.render.filepath = RF + f"/{nm}_{m}.png"; bpy.ops.render.render(write_still=True)
        root.matrix_world = keep
