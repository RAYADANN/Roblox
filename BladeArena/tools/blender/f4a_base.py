# import base FBX (Kunai A v3 / Dragon M v5) into F4A_<tag> under an empty <tag>_Body, so render()/wip() work on the base too.
def import_base(tag, fbx):
    c = coll(f"F4A_{tag}")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=fbx)
    new = [o for o in bpy.data.objects if o not in before]
    e = bpy.data.objects.new(f"{tag}_Body", None); c.objects.link(e)
    for o in new:
        for cc in list(o.users_collection): cc.objects.unlink(o)
        c.objects.link(o)
        if o.parent is None: o.parent = e
    NAMES[tag] = tag
    return new
