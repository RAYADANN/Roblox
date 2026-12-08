# Builds REF_R15_20261115 mannequin from assets/ref_rig/r15_ref.json (3d-rig, SKI, 15.11.2026)
# Space: 1 BU = 1 stud, Z up, character FRONT = +Y, HumanoidRootPart at origin.
# Blender <- Roblox: B(x,y,z) = (x, -z, y);  Roblox <- Blender: R(x,y,z) = (x, z, -y)
# FBX export: axis_forward="Z", axis_up="Y", apply_scale_options="FBX_SCALE_UNITS" (see README_axes.md)
import bpy, bmesh, json, math, os
from mathutils import Vector, Matrix, kdtree, bvhtree
ROOT = globals().get("ROOT", r"C:\Projects\Roblox\SKI")
D = json.load(open(os.path.join(ROOT, r"assets\ref_rig\r15_ref.json")))
TAG = "REF_R15_20261115"
C = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))

def bv(p): return Vector((p[0], -p[2], p[1]))
def bcf(c):
    p = bv(c[:3]); R = Matrix(((c[3], c[4], c[5]), (c[6], c[7], c[8]), (c[9], c[10], c[11])))
    M = (C @ R @ C.transposed()).to_4x4(); M.translation = p; return M

def mat(name, rgb, a=1.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = 0.6
    if a < 1: b.inputs["Alpha"].default_value = a
    return m

def coll(n):
    c = bpy.data.collections.get(n) or bpy.data.collections.new(n)
    if c.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(c)
    return c

def mesh_obj(name, verts, faces, col, m, M=None, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    if smooth: me.shade_smooth()
    o = bpy.data.objects.new(name, me); col.objects.link(o); me.materials.append(m)
    if M is not None: o.matrix_world = M
    return o

def build():
    bpy.ops.wm.read_homefile(use_empty=True)
    sc = bpy.context.scene; sc.unit_settings.system = 'METRIC'; sc.unit_settings.scale_length = 1.0
    root = coll(TAG); cb = coll(TAG + "_body"); ca = coll(TAG + "_attachments"); cp = coll(TAG + "_clouds")
    for c in (cb, ca, cp):
        if c.name in sc.collection.children: sc.collection.children.unlink(c)
        if c.name not in root.children: root.children.link(c)
    mb = mat("REF_body", (0.55, 0.6, 0.68)); mh = mat("REF_head", (0.78, 0.8, 0.84))
    parts = {p["name"]: p for p in D["parts"]}
    stats = {}
    for n, p in parts.items():
        if n == "HumanoidRootPart":
            s = p["size"]; bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
            for v in bm.verts: v.co = Vector((v.co.x * s[0], v.co.y * s[2], v.co.z * s[1]))
            me = bpy.data.meshes.new("HumanoidRootPart"); bm.to_mesh(me); bm.free()
            o = bpy.data.objects.new("HumanoidRootPart", me); cb.objects.link(o); o.display_type = 'WIRE'; o.hide_render = True
            o.matrix_world = bcf(p["cframe"]); continue
        m = D["meshes"]["parts"].get(n)
        if not m: continue
        vs = [bv(v) for v in m["v"]]
        mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
        mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
        ctr = (mn + mx) / 2; stats[n] = [round(x, 4) for x in ctr]
        o = mesh_obj(n, [v - ctr for v in vs], m["f"], cb, mb, bcf(p["cframe"]))
        mod = o.modifiers.new("ws", 'WELD'); mod.merge_threshold = 1e-4
    # head from point cloud: radial fit of a sphere around the head part centre
    hp = parts["Head"]; hc = bv(hp["cframe"][:3])
    pts = [bv(q) for q in D["pointClouds"]["head"]]
    kd = kdtree.KDTree(len(pts))
    for i, q in enumerate(pts): kd.insert((q - hc).normalized(), i)
    kd.balance()
    bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=96, v_segments=64, radius=1.0)
    for v in bm.verts:
        d = v.co.normalized(); acc = 0; wsum = 0
        for (co, i, dist) in kd.find_n(d, 10):
            r = (pts[i] - hc).length; ang = max(dist, 1e-4); w = 1.0 / (ang * ang)
            acc += r * w; wsum += w
        v.co = d * (acc / wsum)
    me = bpy.data.meshes.new("Head"); bm.to_mesh(me); bm.free(); me.shade_smooth()
    o = bpy.data.objects.new("Head", me); cb.objects.link(o); me.materials.append(mh)
    o.matrix_world = Matrix.Translation(hc)
    # attachments
    names = [a["name"] for a in D["attachments"]]
    for a in D["attachments"]:
        nm = a["name"] if names.count(a["name"]) == 1 else a["name"] + "@" + a["parent"]
        e = bpy.data.objects.new(nm, None); e.empty_display_type = 'ARROWS'; e.empty_display_size = 0.15
        e.matrix_world = bcf(a["world"]); e["roblox_name"] = a["name"]; e["roblox_parent"] = a["parent"]
        e["roblox_world_hrp"] = a["world"][:3]; ca.objects.link(e)
    # point clouds (hidden helpers)
    for key in ("head", "upperTorso", "neck"):
        P = [bv(q[:3]) for q in D["pointClouds"][key]]
        o = mesh_obj("CLOUD_" + key, P, [], cp, mb); o.hide_render = True
    cp.hide_viewport = False
    return stats

def deviation(obj_name, cloud_key, sel=None):
    o = bpy.data.objects[obj_name]; dg = bpy.context.evaluated_depsgraph_get()
    oe = o.evaluated_get(dg); me = oe.to_mesh()
    bm = bmesh.new(); bm.from_mesh(me); bm.transform(o.matrix_world); bvh = bvhtree.BVHTree.FromBMesh(bm)
    ds = []
    for q in D["pointClouds"][cloud_key]:
        if sel and not sel(q): continue
        p = bv(q[:3]); r = bvh.find_nearest(p)
        if r[0] is not None: ds.append(r[3])
    bm.free(); oe.to_mesh_clear(); ds.sort()
    n = len(ds)
    return dict(n=n, mean=round(sum(ds) / n, 4), p50=round(ds[n // 2], 4), p95=round(ds[int(n * 0.95)], 4), p99=round(ds[int(n * 0.99)], 4), max=round(ds[-1], 4))
