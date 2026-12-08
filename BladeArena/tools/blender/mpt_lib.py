# BladeArena — Tanto v3 masterpiece finals (Mimic, Tree): shared helpers. exec() after tk2_run.py (Tanto v2 pipeline: KitTK2,
# hand-painted bake 2048, inverted-hull outline, ink seams, Neon glow/gem meshes, anim groups -> <Tag>_Anim_<Name>).
# Anchors = Knife_K v5 (pre-shift): Grip (0,-0.052) -> (0,0,0); Trail y -0.125 -> TrailA/B (+-0.007,-0.073); Tip = point of the new blade.
import bpy, math, json
from mathutils import Vector, Matrix
GYK = 0.052                      # pre-shift -> object Y offset
GRIP_MT, TRAIL_MT = (0.0, -0.052), -0.125
SHORT = {"Mimic": "mimic", "Tree": "tree"}

def mt_paths(tag):
    g = globals(); s = SHORT[tag]
    g["OUT_IMG"] = ROOT + rf"\docs\references\weapons\masterpiece\{s}"
    g["MOD"] = ROOT + rf"\assets\models\masterpiece\{s}"; g["OUT_TEX"] = g["MOD"]

def bez(p0, p1, p2, p3, n):
    return [tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * d for a, b, c, d in zip(p0, p1, p2, p3))
            for t in [i / (n - 1) for i in range(n)]]

def arc(cx, cy, r, a0, a1, n, rx=None):
    rx = r if rx is None else rx
    return [(cx + rx * math.cos(a0 + (a1 - a0) * i / (n - 1)), cy + r * math.sin(a0 + (a1 - a0) * i / (n - 1))) for i in range(n)]

def rrect(x0, y0, x1, y1, r, n=3):
    """rounded rectangle, CCW."""
    pts = []
    for (cx, cy, a0) in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        pts += arc(cx, cy, r, math.radians(a0), math.radians(a0 + 90), n + 1)
    return ccw(pts)

def mt_ramp(skin, slot, y0, y1, stops, scr=None):
    """painted slot x colour ramp along object Y (pre-shift y0 -> y1)."""
    m = bpy.data.materials[f"KS1_{skin}_{slot}"]; nt = m.node_tree; N = nt.nodes; L = nt.links.new
    em = [n for n in N if n.type == 'EMISSION'][0]; src = em.inputs['Color'].links[0].from_socket
    tc = [n for n in N if n.type == 'TEX_COORD'][0]
    sp = N.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Object'], sp.inputs[0])
    mr = N.new('ShaderNodeMapRange'); mr.inputs['From Min'].default_value = y0 + GYK; mr.inputs['From Max'].default_value = y1 + GYK
    L(sp.outputs['Y'], mr.inputs['Value'])
    rp = N.new('ShaderNodeValToRGB'); cr = rp.color_ramp; cr.interpolation = 'EASE'
    cr.elements[0].position = stops[0][0]; cr.elements[0].color = (*srgb(stops[0][1]), 1)
    cr.elements[1].position = stops[-1][0]; cr.elements[1].color = (*srgb(stops[-1][1]), 1)
    for p_, c_ in stops[1:-1]:
        e = cr.elements.new(p_); e.color = (*srgb(c_), 1)
    L(mr.outputs['Result'], rp.inputs['Fac'])
    mul = N.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs[0].default_value = 1.0
    L(src, mul.inputs[6]); L(rp.outputs['Color'], mul.inputs[7]); out = mul.outputs[2]
    if scr:
        col, amt, ff = scr
        tm = N.new('ShaderNodeMapRange'); tm.inputs['From Min'].default_value = ff; tm.inputs['From Max'].default_value = 1.0
        tm.inputs['To Max'].default_value = amt; L(mr.outputs['Result'], tm.inputs['Value'])
        s_ = N.new('ShaderNodeMix'); s_.data_type = 'RGBA'; s_.blend_type = 'SCREEN'
        L(tm.outputs['Result'], s_.inputs[0]); L(out, s_.inputs[6]); s_.inputs[7].default_value = (*srgb(col), 1); out = s_.outputs[2]
    L(out, em.inputs['Color'])

def mt_build(tag, **kw):
    mt_paths(tag)
    globals()["MP"].update(kw)
    c = bpy.data.collections.get(f"TK2_{tag}")
    if c:
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    for c in bpy.context.scene.collection.children:          # hide the old Tanto v2 skins in this copy
        if c.name.startswith("TK2_Tanto_"): c.hide_render = True; c.hide_viewport = True
    return build([tag])[tag]

def mt_pose(body, mode):
    if mode == "low":
        body.matrix_world = Matrix.Rotation(math.radians(-38), 4, 'Z') @ Matrix.Rotation(math.radians(-58), 4, 'X') @ Matrix.Rotation(math.radians(-35), 4, 'Y')
        body.location = (0, 0, 0)
    else: pose(body, mode)

def mt_render(tag, mode, path, res=(1600, 1000), samples=48):
    cam = setup(res, samples=samples); show_only(tag)
    bpy.data.objects["KV2_Key"].data.energy = 26
    body = bpy.data.objects[f"{tag}_Body"]; keep = body.matrix_world.copy()
    mt_pose(body, mode); frame(cam, body, 1.10 if mode == "low" else 1.08)
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    body.matrix_world = keep

def mt_wip(tag, ver, samples=20, modes=("hero", "side", "low"), anim_ph=None):
    mt_paths(tag); st = stats(tag); st["probe"] = globals().get("PROBE", {})
    keep = anim_pose(tag, anim_ph) if anim_ph is not None else []
    for m in modes: mt_render(tag, m, OUT_IMG + rf"\_wip\{ver}_{m}.png", res=(1200, 750), samples=samples)
    for o, m in keep: o.matrix_basis = m
    json.dump(st, open(OUT_IMG + rf"\_wip\{ver}_stats.json", "w"), indent=1)
    return st

def mt_final(tag, samples=64):
    mt_paths(tag); s = SHORT[tag]
    st = stats(tag); st["probe"] = globals().get("PROBE", {})
    bake_export(tag)
    set_preview(tag, True)
    for m in ("hero", "side", "low"): mt_render(tag, m, OUT_IMG + rf"\{s}_{m}.png", samples=samples)
    for i, ph in enumerate((0.0, 1.0)):
        keep = anim_pose(tag, ph)
        mt_render(tag, "side", OUT_IMG + rf"\_wip\motion{i}.png", res=(1400, 875), samples=32)
        mt_render(tag, "hero", OUT_IMG + rf"\_wip\motion_hero{i}.png", res=(1200, 750), samples=32)
        for o, m in keep: o.matrix_basis = m
    set_preview(tag, False)
    bpy.context.view_layer.update(); body = bpy.data.objects[f"{tag}_Body"]
    pts = [o.matrix_world @ Vector(c) for o in all_meshes(body) for c in o.bound_box]
    st["len"] = round(max(p.y for p in pts) - min(p.y for p in pts), 4); st["wid"] = round(max(p.x for p in pts) - min(p.x for p in pts), 4)
    st["anchors"] = {n: [round(v, 4) for v in bpy.data.objects[f"{tag}_{n}"].location] for n in ("Grip", "Tip", "TrailA", "TrailB")}
    anims = {}
    for o in bpy.data.objects:
        if o.name.startswith(tag + "_Anim_") and "Anim" in o.keys():
            d = {k_: o[k_] for k_ in ("Anim", "Axis", "Speed", "Amp", "Freq", "Note") if k_ in o.keys()}
            d["pivot_rel_body"] = [round(v, 5) for v in o.location]; d["children"] = sorted(c.name for c in o.children); anims[o.name] = d
    json.dump(anims, open(MOD + r"\anim_parts.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    json.dump(st, open(OUT_IMG + r"\_wip\_stats.json", "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    return st

def decal(k, poly, z, mat, both=True, glow=False):
    """paint-only decal: a single flat face at +z (and -z) — no side walls (cheap snow / inner layers)."""
    out = []
    for s in ((1, -1) if both else (1,)):
        verts = [(x, y, s * z) for (x, y) in poly]
        f = tuple(range(len(poly))) if s > 0 else tuple(reversed(range(len(poly))))
        out.append(k._mk(verts, [f], [mat], False, glow))
    return out

def decal_y(k, pts_xz, y, mat, face=-1, glow=False):
    """paint-only decal in the plane Y=y (pts in (x, z)), facing -Y (face=-1) or +Y."""
    verts = [(x, y, z) for (x, z) in pts_xz]
    f = tuple(range(len(pts_xz)))
    return k._mk(verts, [f], [mat], False, glow)
