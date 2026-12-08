# v3 final: build / wip / bake / export / render. exec() in bpy (via v3f_job.py)
import bpy, math, json, os
from mathutils import Matrix, Vector
D = r"/home/claude/V3FIN/tools/blender"
exec(open(D + r"/v3f_lib.py", encoding="utf-8").read())
exec(open(D + r"/kv2_render.py", encoding="utf-8").read())
OUT_IMG = ROOT + r"/docs/references/weapons/v3_final"
BUILDERS = {}; NAMES = {}
exec(open(D + r"/v3f_skins.py", encoding="utf-8").read())

def show_only(tag):
    for c in bpy.context.scene.collection.children:
        on = c.name == f"V3F_{tag}"
        c.hide_render = not on; c.hide_viewport = not on

def pose(body, mode):
    if mode == "side": body.matrix_world = Matrix.Rotation(-math.pi / 2, 4, 'Z')
    elif mode == "low":
        body.matrix_world = Matrix.Rotation(math.radians(-38), 4, 'Z') @ Matrix.Rotation(math.radians(-58), 4, 'X') @ Matrix.Rotation(math.radians(-35), 4, 'Y')
    else: body.matrix_world = Matrix.Rotation(math.radians(-50), 4, 'Z') @ Matrix.Rotation(math.radians(-28), 4, 'Y') @ Matrix.Rotation(math.radians(10), 4, 'X')
    body.location = (0, 0, 0)

def all_meshes(o):
    out = [o] if o.type == 'MESH' else []
    for ch in o.children: out += all_meshes(ch)
    return out

def frame(cam, body, margin=1.08):
    bpy.context.view_layer.update(); pts = []
    for o in all_meshes(body): pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts))); mx = Vector((max(p.x for p in pts), max(p.y for p in pts)))
    ctr = (mn + mx) / 2; sc = bpy.context.scene; asp = sc.render.resolution_x / sc.render.resolution_y
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(mx.x - mn.x, (mx.y - mn.y) * asp) * margin
    cam.location = (ctr.x, ctr.y, 1.0); cam.rotation_euler = (0, 0, 0); cam.data.clip_start = 0.01; cam.data.clip_end = 5

def render(tag, mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(tag)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{tag}_Body"]; keep = body.matrix_world.copy()
    pose(body, mode); frame(cam, body, 1.10 if mode == "low" else 1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def build(tags):
    for c in list(bpy.data.collections):
        if c.name.startswith("V3F_") and c.name[4:] in tags:
            for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0: bpy.data.meshes.remove(m)
    st = {}
    for t in tags:
        BUILDERS[t](); st[t] = stats(t)
    return st

def stats(tag):
    body = bpy.data.objects[f"{tag}_Body"]; d = {}
    for o in all_meshes(body): d[o.name.replace(tag + "_", "")] = tris(o)
    d["TOTAL"] = sum(v for v in d.values())
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ Vector(c) for o in all_meshes(body) for c in o.bound_box]
    d["len"] = round(max(p.y for p in pts) - min(p.y for p in pts), 4); d["wid"] = round(max(p.x for p in pts) - min(p.x for p in pts), 4)
    d["ymin"] = round(min(p.y for p in pts), 4); d["ymax"] = round(max(p.y for p in pts), 4)
    return d

def wip(tag, ver, samples=14, modes=("hero", "side", "low")):
    os.makedirs(OUT_IMG + "/_wip", exist_ok=True)
    st = stats(tag)
    for m in modes: render(tag, m, OUT_IMG + f"/_wip/{NAMES[tag]}_{ver}_{m}.png", res=(1200, 750), samples=samples)
    json.dump(st, open(OUT_IMG + f"/_wip/{NAMES[tag]}_{ver}_stats.json", "w"), indent=1)
    return st

def bake_export(tag, samples=32):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix(); show_only(tag)
    for o in all_meshes(body)[1:]: o.hide_render = True
    uv_unwrap(body)
    im = bake_color(body, f"T_{tag}_COLOR", 2048, samples)
    body.data.materials.clear(); body.data.materials.append(final_mat(f"M_{tag}", im))
    for p in body.data.polygons: p.material_index = 0
    for o in all_meshes(body)[1:]: o.hide_render = False
    names = split_anim(tag)
    objs = [body] + [o for o in bpy.data.objects if o.name.startswith(tag + "_") and o is not body]
    for o in bpy.context.view_layer.objects: o.select_set(False)
    for o in objs: o.hide_set(False); o.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.export_scene.fbx(filepath=MOD + rf"/{tag}.fbx", use_selection=True, object_types={'MESH', 'EMPTY'},
                             apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
                             use_mesh_modifiers=True, path_mode='COPY', embed_textures=True, bake_anim=False,
                             use_custom_props=True, axis_forward='-Z', axis_up='Y')
    return names

def set_preview(tag, on):
    body = bpy.data.objects[f"{tag}_Body"]; im = bpy.data.images[f"T_{tag}_COLOR"]
    m = preview_mat(f"M_{tag}_preview", im) if on else final_mat(f"M_{tag}", im)
    body.data.materials[0] = m
    for o in body.children:
        if o.name.startswith(tag + "_Anim_") and o.type == 'MESH' and "grp" in o.data.attributes:
            o.data.materials[0] = m

DT = 0.5
def anim_pose(tag, ph):
    keep = []
    for o in bpy.data.objects:
        if not (o.name.startswith(tag + "_Anim_") and "Anim" in o.keys()): continue
        keep.append((o, o.matrix_basis.copy())); a = o["Anim"]; ax = o.get("Axis", "Z")
        R = Matrix()
        if "Spin" in a or a == "Orbit":
            R = Matrix.Rotation(math.radians(float(o.get("Speed", 90)) * DT * ph), 4, ax)
        if a == "Sway":
            R = Matrix.Rotation(math.radians(float(o.get("Amp", 10))) * (1 if ph > 0.5 else -1) * (1 if ph else 0), 4, ax)
        T = Matrix()
        if "Float" in a:
            v = {"X": Vector((1, 0, 0)), "Y": Vector((0, 1, 0)), "Z": Vector((0, 0, 1))}[ax]
            T = Matrix.Translation(v * (float(o.get("Amp", 0.0015)) * (1 if ph > 0.5 else -1) * (1 if ph else 0)))
        S = Matrix()
        if a == "Pulse": S = Matrix.Scale(1.0 + float(o.get("Amp", 0.05)) * ph, 4)
        o.matrix_basis = Matrix.Translation(o.matrix_basis.to_translation()) @ T @ R @ S
    return keep

def render_final(tag, samples=64):
    set_preview(tag, True)
    for m in ("hero", "side", "low"): render(tag, m, OUT_IMG + f"/{NAMES[tag]}_{m}.png", samples=samples)
    for i, ph in enumerate((0.0, 1.0)):
        keep = anim_pose(tag, ph)
        render(tag, "side", OUT_IMG + f"/_wip/{NAMES[tag]}_motion{i}.png", res=(1400, 875), samples=32)
        for o, m in keep: o.matrix_basis = m
    set_preview(tag, False)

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

def anim_json(tag):
    out = {}
    for o in bpy.data.objects:
        if o.name.startswith(tag + "_Anim_") and "Anim" in o.keys():
            d = {k_: o[k_] for k_ in ("Anim", "Axis", "Speed", "Amp", "Freq", "Note") if k_ in o.keys()}
            d["pivot_rel_body"] = [round(v, 5) for v in o.location]; d["children"] = sorted(c.name for c in o.children)
            out[o.name] = d
    return out
def anchors(tag):
    return {n: [round(v, 4) for v in bpy.data.objects[f"{tag}_{n}"].location] for n in ("Grip", "Tip", "TrailA", "TrailB")}

def strip_neon(tag, thr=0.15):
    """flat Neon inlays: drop the (invisible, 0.4-0.7 mm) vertical side walls -> fewer tris; faceted gems keep their slopes."""
    import bmesh
    body = bpy.data.objects[f"{tag}_Body"]
    for o in all_meshes(body):
        if o.name.endswith("_Glow") or o.name.endswith("_Gem"):
            bm = bmesh.new(); bm.from_mesh(o.data); bm.normal_update()
            bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.normal.z) < thr], context='FACES')
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
            bm.to_mesh(o.data); bm.free()
