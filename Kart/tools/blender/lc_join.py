# ---------- join by material ----------
names = {"gold": "Body_Gold", "violet": "Trim_Violet", "glow": "Glow_Neon", "head": "Headlights_Neon", "glass": "Canopy_Glass", "dark": "Chassis_Dark"}
bpy.context.view_layer.update()
for k, lst in parts.items():
    if not lst: continue
    for o in lst:   # apply transforms into mesh
        o.data.transform(o.matrix_basis); o.matrix_basis = Matrix.Identity(4)
    bm = bmesh.new()
    for o in lst:
        bm.from_mesh(o.data)
    tgt = lst[0]
    bm.to_mesh(tgt.data); bm.free()
    for o in lst[1:]:
        bpy.data.objects.remove(o, do_unlink=True)
    tgt.name = names[k]; tgt.data.name = names[k]
    finish(tgt, M[k], 0)   # keep sharp flags from pieces (smooth only re-set)

root = bpy.data.objects.new(ROOTNAME, None); col.objects.link(root)
for o in bpy.data.objects:
    if o is not root and o.parent is None and o.type in ('MESH', 'EMPTY'):
        o.parent = root
tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons)
result = {"tris": tris, "objects": [o.name for o in bpy.data.objects]}
