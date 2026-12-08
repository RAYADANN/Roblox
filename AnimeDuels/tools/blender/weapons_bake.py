"""Запекание PBR-атласа одного оружия. В Blender: ns={}; exec(open(...).read(), ns); ns['bake_one']('BladeBase', 1024)"""
import bpy, time
exec(open("C:/Projects/Roblox/AnimeDuels/tools/blender/weapons_common.py").read())

def bake_one(prefix, size=1024, samples=16):
    t = time.time()
    o = bpy.data.objects[prefix + "_Handle"]
    loc = tuple(o.location); o.location = (0, 0, 0)
    atlas_uv(o, margin=0.006)
    bake_all(o, prefix, size=size, samples=samples)
    o.location = loc
    return {"sec": round(time.time() - t, 1), "tris": tri_count(o)}


def ao_combine(prefix):
    import numpy as np, shutil
    T = TEX + "/"
    shutil.copyfile(T + prefix + "_Color.png", T + prefix + "_ColorRaw.png")
    c = bpy.data.images.load(T + prefix + "_ColorRaw.png", check_existing=False)
    a = bpy.data.images.load(T + prefix + "_AO.png", check_existing=False); a.colorspace_settings.name = 'Non-Color'
    n = c.size[0] * c.size[1] * 4
    cp = np.empty(n, np.float32); c.pixels.foreach_get(cp)
    ap = np.empty(n, np.float32); a.pixels.foreach_get(ap)
    cp = cp.reshape(-1, 4); ao = ap.reshape(-1, 4)[:, 0:1]
    cp[:, :3] = cp[:, :3] * (0.42 + 0.58 * ao)
    img = bpy.data.images.new(prefix + "_ColorAO", c.size[0], c.size[1], alpha=False)
    img.pixels.foreach_set(cp.ravel())
    img.filepath_raw = T + prefix + "_Color.png"; img.file_format = 'PNG'; img.save()
    for i in (c, a, img): bpy.data.images.remove(i)

def finalize(prefix):
    o = bpy.data.objects[prefix + "_Handle"]
    m = baked_material(prefix)
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index = 0
    finalize_mesh(o)
    g = bpy.data.objects[prefix + "_Glow"]
    if "Param" in g.data.uv_layers: g.data.uv_layers.remove(g.data.uv_layers["Param"])
    finalize_mesh(g)
    return tri_count(o), tri_count(g)

def rebuild_gun():
    for n in ("GunBase_Handle", "GunBase_Glow"):
        ob = bpy.data.objects.get(n)
        if ob: bpy.data.objects.remove(ob, do_unlink=True)
    ng = {}; exec(open(ROOT + "/tools/blender/gun_build.py").read(), ng)
    r = ng['build_gun']()
    bpy.data.objects["Handle"].name = "GunBase_Handle"; bpy.data.objects["Glow"].name = "GunBase_Glow"
    return r
