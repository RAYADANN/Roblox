# VFX v7 — тематические частицы-объекты для 8 ножей BladeArena. Рендер в bpy (Cycles CPU), мультяшный стиль:
# насыщенная заливка, мягкий свет, тёмная ink-обводка (inverted hull, как у ножей: #120E26). PNG с альфой.
import bpy, bmesh, math, random, sys, os
from mathutils import Vector, Matrix

OUT = "/home/claude/vfx7/render"
RES = 512
ONLY = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
INK = (0.018, 0.012, 0.045, 1)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x = sc.render.resolution_y = RES
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    w = bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.75, 0.78, 0.9, 1)
    bg.inputs[1].default_value = 0.55
    sc.world = w
    return sc


def light(sc):
    for name, rot, e, col in (("Key", (math.radians(50), math.radians(-25), math.radians(-35)), 4.0, (1, 0.97, 0.9)),
                              ("Rim", (math.radians(-60), math.radians(30), math.radians(160)), 2.2, (0.85, 0.9, 1))):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = e
        ld.color = col
        ld.angle = math.radians(8)
        o = bpy.data.objects.new(name, ld)
        o.rotation_euler = rot
        sc.collection.objects.link(o)


def mat(name, col, rough=0.4, metal=0.0, emit=None, estr=0.0, coat=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*col, 1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if coat:
        p.inputs["Coat Weight"].default_value = coat
    if emit:
        p.inputs["Emission Color"].default_value = (*emit, 1)
        p.inputs["Emission Strength"].default_value = estr
    if alpha < 1:
        p.inputs["Alpha"].default_value = alpha
    return m


def stripe_mat(name, c1, c2, scale=4.0, kind="BANDS", direction="DIAGONAL", rough=0.3, coat=0.6):
    m = mat(name, c1, rough=rough, coat=coat)
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    wv = nt.nodes.new("ShaderNodeTexWave")
    wv.wave_type = kind
    if kind == "BANDS":
        wv.bands_direction = direction
    else:
        wv.rings_direction = "Z"
    wv.inputs["Scale"].default_value = scale
    wv.inputs["Distortion"].default_value = 0.0
    tc = nt.nodes.new("ShaderNodeTexCoord")
    nt.links.new(tc.outputs["Object"], wv.inputs["Vector"])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "CONSTANT"
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (*c1, 1)
    ramp.color_ramp.elements[1].position = 0.5
    ramp.color_ramp.elements[1].color = (*c2, 1)
    nt.links.new(wv.outputs["Fac"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], p.inputs["Base Color"])
    return m


def ink_mat(col=None):
    key = "Ink" if col is None else "Ink_%.2f_%.2f_%.2f" % col
    m = bpy.data.materials.get(key)
    if m:
        return m
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs[0].default_value = INK if col is None else (*col, 1)
    if col is not None: em.inputs[1].default_value = 3.0
    lp = nt.nodes.new("ShaderNodeLightPath")
    inv = nt.nodes.new("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1
    nt.links.new(geo.outputs["Backfacing"], inv.inputs[1])
    mul = nt.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"
    nt.links.new(inv.outputs[0], mul.inputs[0]); nt.links.new(lp.outputs["Is Camera Ray"], mul.inputs[1])
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(mul.outputs[0], mix.inputs[0])
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    return m


def outline(o, t=0.035, col=None):
    if o.type not in ("MESH", "CURVE", "FONT", "META"):
        return
    if o.type == "META":
        return
    im = ink_mat(col)
    o.data.materials.append(im)
    s = o.modifiers.new("Ink", "SOLIDIFY")
    s.thickness = t
    s.offset = 1
    s.use_flip_normals = True
    s.use_rim = False
    s.material_offset = len(o.data.materials) - 1


def assign(o, m):
    o.data.materials.clear()
    o.data.materials.append(m)


def smooth(o):
    for p in o.data.polygons:
        p.use_smooth = True


def sel_only(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def apply_mods(o):
    sel_only(o)
    for m in list(o.modifiers):
        if m.name != "Ink":
            bpy.ops.object.modifier_apply(modifier=m.name)


def meta_to_mesh(mb_obj):
    sel_only(mb_obj)
    bpy.ops.object.convert(target="MESH")
    o = bpy.context.view_layer.objects.active
    return o


def frame_and_render(sc, name, view=(0, -1, 0), pad=1.12, tilt=None):
    objs = [o for o in sc.objects if o.type in ("MESH", "CURVE", "FONT")]
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in objs:
        ev = o.evaluated_get(dg)
        for c in ev.bound_box:
            pts.append(o.matrix_world @ Vector(c))
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    ctr = (mn + mx) / 2
    camd = bpy.data.cameras.new("Cam")
    camd.type = "ORTHO"
    cam = bpy.data.objects.new("Cam", camd)
    sc.collection.objects.link(cam)
    d = Vector(view).normalized()
    cam.location = ctr + d * 20
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    # размер кадра по проекции
    rot = cam.rotation_euler.to_matrix()
    right, up = rot @ Vector((1, 0, 0)), rot @ Vector((0, 1, 0))
    ext = 0
    for p in pts:
        v = p - ctr
        ext = max(ext, abs(v.dot(right)), abs(v.dot(up)))
    camd.ortho_scale = ext * 2 * pad
    camd.clip_end = 100
    sc.camera = cam
    sc.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("RENDERED", name)


# ---------------------------------------------------------------- объекты
def teardrop(r=1.0, h=1.6, name="Drop", seg=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=32, radius=r)
    o = bpy.context.active_object
    o.name = name
    for v in o.data.vertices:
        z = v.co.z / r
        if z > 0:
            k = (1 - z) ** 1.4
            v.co.x *= k * (1 + 0.0) + 0.0
            v.co.y *= k
            v.co.z = z * h
    smooth(o)
    return o


def candy_wrapped(c1, c2, wrap):
    sc = reset(); light(sc)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, radius=1)
    body = bpy.context.active_object
    body.scale = (1.0, 0.72, 0.72)
    smooth(body)
    assign(body, stripe_mat("Candy", c1, c2, scale=1.1))
    outline(body, 0.05)
    wm = mat("Wrap", wrap, rough=0.25, coat=0.8)
    for s in (-1, 1):
        bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=0.62, radius2=0.1, depth=0.75)
        c = bpy.context.active_object
        c.rotation_euler = (0, math.radians(-90 * s), 0)
        c.location = (s * 1.18, 0, 0)
        # гофра обёртки
        sub = c.modifiers.new("Sub", "SUBSURF"); sub.levels = 2
        apply_mods(c)
        for v in c.data.vertices:
            ang = math.atan2(v.co.y, v.co.x)
            rr = math.hypot(v.co.x, v.co.y)
            f = 1 + 0.18 * math.sin(ang * 9)
            v.co.x *= f; v.co.y *= f
        smooth(c)
        assign(c, wm)
        outline(c, 0.045)
    return sc


def lollipop():
    sc = reset(); light(sc)
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=1, depth=0.32)
    d = bpy.context.active_object
    d.rotation_euler = (math.radians(90), 0, 0)
    bev = d.modifiers.new("Bev", "BEVEL"); bev.width = 0.12; bev.segments = 6
    apply_mods(d)
    smooth(d)
    # спираль: полярные полосы (бандовая волна по углу + радиусу)
    m = mat("Swirl", (1, 0.25, 0.6), rough=0.25, coat=0.8)
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Object"], sep.inputs[0])
    at = nt.nodes.new("ShaderNodeMath"); at.operation = "ARCTAN2"
    nt.links.new(sep.outputs[1], at.inputs[0]); nt.links.new(sep.outputs[0], at.inputs[1])
    ln = nt.nodes.new("ShaderNodeVectorMath"); ln.operation = "LENGTH"
    cmb = nt.nodes.new("ShaderNodeCombineXYZ")
    nt.links.new(sep.outputs[0], cmb.inputs[0]); nt.links.new(sep.outputs[1], cmb.inputs[1])
    nt.links.new(cmb.outputs[0], ln.inputs[0])
    m1 = nt.nodes.new("ShaderNodeMath"); m1.operation = "MULTIPLY"; m1.inputs[1].default_value = 1 / (2 * math.pi)
    nt.links.new(at.outputs[0], m1.inputs[0])
    m2 = nt.nodes.new("ShaderNodeMath"); m2.operation = "MULTIPLY"; m2.inputs[1].default_value = 2.2
    nt.links.new(ln.outputs["Value"], m2.inputs[0])
    ad = nt.nodes.new("ShaderNodeMath"); ad.operation = "ADD"
    nt.links.new(m1.outputs[0], ad.inputs[0]); nt.links.new(m2.outputs[0], ad.inputs[1])
    fr = nt.nodes.new("ShaderNodeMath"); fr.operation = "FRACT"
    m3 = nt.nodes.new("ShaderNodeMath"); m3.operation = "MULTIPLY"; m3.inputs[1].default_value = 3
    nt.links.new(ad.outputs[0], m3.inputs[0]); nt.links.new(m3.outputs[0], fr.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB"); ramp.color_ramp.interpolation = "CONSTANT"
    e = ramp.color_ramp.elements
    e[0].position = 0; e[0].color = (1, 0.22, 0.58, 1)
    e[1].position = 0.34; e[1].color = (1, 0.97, 0.95, 1)
    e3 = e.new(0.67); e3.color = (0.2, 0.95, 0.78, 1)
    nt.links.new(fr.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], p.inputs["Base Color"])
    assign(d, m)
    outline(d, 0.05)
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.1, depth=1.5, location=(0, 0.05, -1.6))
    s = bpy.context.active_object
    smooth(s)
    assign(s, mat("Stick", (0.98, 0.96, 0.92), rough=0.5))
    outline(s, 0.04)
    return sc


def blob_union(parts, name, voxel=0.04):
    objs = []
    for (x, z, sx, sy, sz) in parts:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=1, location=(x, 0, z))
        o = bpy.context.active_object; o.scale = (sx, sy, sz); objs.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.object.join()
    o = bpy.context.active_object; o.name = name
    r = o.modifiers.new("R", "REMESH"); r.mode = "VOXEL"; r.voxel_size = voxel
    sm = o.modifiers.new("S", "SMOOTH"); sm.iterations = 12; sm.factor = 0.8
    apply_mods(o); smooth(o)
    return o


def gummy(col):
    sc = reset(); light(sc)
    o = blob_union([(0, -0.3, 0.78, 0.55, 0.9), (0, 0.85, 0.68, 0.52, 0.6), (-0.5, 1.32, 0.26, 0.22, 0.26), (0.5, 1.32, 0.26, 0.22, 0.26),
                    (-0.72, 0.05, 0.36, 0.3, 0.26), (0.72, 0.05, 0.36, 0.3, 0.26), (-0.42, -1.12, 0.33, 0.3, 0.3), (0.42, -1.12, 0.33, 0.3, 0.3)], "Gummy")
    m = mat("Gummy", col, rough=0.12, coat=1.0, emit=col, estr=0.25)
    m.node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = 0.3
    assign(o, m)
    outline(o, 0.05)
    for x in (-0.22, 0.22):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.07, location=(x, -0.5, 0.92))
        e = bpy.context.active_object; assign(e, mat("Eye", (0.08, 0.02, 0.05), rough=0.3)); smooth(e)
    return sc


def sprinkle(col):
    sc = reset(); light(sc)
    o = blob_union([(-0.8, 0, 0.42, 0.42, 0.42), (0.8, 0, 0.42, 0.42, 0.42), (0, 0, 0.9, 0.4, 0.4), (-0.4, 0, 0.6, 0.41, 0.41), (0.4, 0, 0.6, 0.41, 0.41)], "Spr", 0.03)
    assign(o, mat("Spr", col, rough=0.3, coat=0.8, emit=col, estr=0.15)); outline(o, 0.05)
    o.rotation_euler = (0, math.radians(35), 0)
    return sc


def wood_mat():
    m = stripe_mat("Wood", (0.93, 0.72, 0.42), (0.78, 0.5, 0.25), scale=9, kind="BANDS", direction="X", rough=0.7, coat=0)
    return m


def shaving(seed, turns=1.6, length=3.0):
    sc = reset(); light(sc)
    random.seed(seed)
    cu = bpy.data.curves.new("Sh", "CURVE"); cu.dimensions = "3D"
    sp = cu.splines.new("POLY")
    N = 80
    sp.points.add(N - 1)
    for i in range(N):
        t = i / (N - 1)
        a = t * turns * 2 * math.pi
        r = 0.9 * (1 - 0.55 * t)
        sp.points[i].co = (math.cos(a) * r, t * length * 0.35, math.sin(a) * r, 1)
        sp.points[i].tilt = 0.4 * math.sin(t * 9)
    cu.extrude = 0.42
    cu.twist_mode = "MINIMUM"
    o = bpy.data.objects.new("Sh", cu); sc.collection.objects.link(o)
    sel_only(o); bpy.ops.object.convert(target="MESH"); o = bpy.context.active_object
    sol = o.modifiers.new("Sol", "SOLIDIFY"); sol.thickness = 0.05
    apply_mods(o); smooth(o)
    assign(o, wood_mat()); outline(o, 0.03)
    o.rotation_euler = (math.radians(random.uniform(-30, 10)), math.radians(random.uniform(-30, 30)), math.radians(random.uniform(-50, -20)))
    return sc


def chip(seed):
    sc = reset(); light(sc)
    random.seed(seed)
    bm = bmesh.new()
    pts = []
    for i in range(11):
        a = i / 11 * 2 * math.pi
        r = random.uniform(0.55, 1.0) * (1.6 if i in (0, 5) else 1)
        pts.append(bm.verts.new((math.cos(a) * r * 1.4, math.sin(a) * r * 0.6, random.uniform(-0.05, 0.05))))
    bm.faces.new(pts)
    me = bpy.data.meshes.new("Chip"); bm.to_mesh(me)
    o = bpy.data.objects.new("Chip", me); sc.collection.objects.link(o)
    sel_only(o)
    sol = o.modifiers.new("Sol", "SOLIDIFY"); sol.thickness = 0.18
    bev = o.modifiers.new("Bev", "BEVEL"); bev.width = 0.03; bev.segments = 2
    apply_mods(o)
    assign(o, wood_mat()); outline(o, 0.035)
    o.rotation_euler = (math.radians(70), math.radians(random.uniform(-20, 20)), math.radians(random.uniform(-30, 30)))
    return sc


def oil_drop():
    sc = reset(); light(sc)
    o = teardrop(1, 1.7)
    assign(o, mat("Oil", (0.06, 0.05, 0.05), rough=0.06, coat=1.0))
    outline(o, 0.05)
    o.rotation_euler = (0, math.radians(-15), 0)
    return sc


def wax_drop():
    sc = reset(); light(sc)
    o = teardrop(1, 1.5)
    m = mat("Wax", (1, 0.95, 0.84), rough=0.35, coat=0.4)
    m.node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = 0.6
    assign(o, m); outline(o, 0.05)
    return sc


def gold(name="Gold"):
    return mat(name, (1.0, 0.72, 0.22), rough=0.28, metal=1.0)


def helmet(yaw):
    sc = reset(); light(sc)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=32, radius=1)
    h = bpy.context.active_object
    h.scale = (0.85, 1.0, 1.15)
    bpy.ops.object.transform_apply(scale=True)
    # нижняя часть удлинена — нащёчники
    for v in h.data.vertices:
        if v.co.z < 0:
            v.co.z *= 1.35
    sol = h.modifiers.new("Sol", "SOLIDIFY"); sol.thickness = 0.08
    # T-прорезь
    cuts = []
    for loc, sc_ in (((0, -0.9, -0.15), (0.13, 0.6, 0.9)), ((0, -0.9, 0.05), (0.62, 0.6, 0.13))):
        bpy.ops.mesh.primitive_cube_add(location=loc)
        c = bpy.context.active_object; c.scale = sc_; cuts.append(c)
    # открытый низ
    bpy.ops.mesh.primitive_cube_add(location=(0, 0, -1.9))
    cb = bpy.context.active_object; cb.scale = (2, 2, 0.5); cuts.append(cb)
    for c in cuts:
        b = h.modifiers.new("B", "BOOLEAN"); b.object = c; b.operation = "DIFFERENCE"; b.solver = "EXACT"
    apply_mods(h)
    for c in cuts:
        bpy.data.objects.remove(c)
    smooth(h)
    assign(h, gold()); outline(h, 0.045)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.78, location=(0, 0.05, -0.1))
    hd = bpy.context.active_object; hd.scale = (0.95, 1, 1.25); assign(hd, mat("Dark", (0.03, 0.02, 0.04), rough=0.9))
    # гребень
    bpy.ops.mesh.primitive_torus_add(major_radius=1.12, minor_radius=0.22, major_segments=48, minor_segments=16)
    cr = bpy.context.active_object
    cr.rotation_euler = (0, math.radians(90), 0)
    cr.scale = (1, 1, 0.5)
    bpy.ops.object.transform_apply(rotation=True, scale=True)
    bpy.ops.mesh.primitive_cube_add(location=(0, 0, -1.2)); cut = bpy.context.active_object; cut.scale = (3, 3, 1.4)
    b = cr.modifiers.new("B", "BOOLEAN"); b.object = cut; b.operation = "DIFFERENCE"
    apply_mods(cr); bpy.data.objects.remove(cut)
    cr.location = (0, 0.1, 0.18)
    smooth(cr)
    assign(cr, stripe_mat("Crest", (0.85, 0.06, 0.12), (0.6, 0.02, 0.08), scale=14, direction="Y", rough=0.8, coat=0))
    outline(cr, 0.04)
    for o in (h, cr, hd):
        o.matrix_world = Matrix.Rotation(math.radians(yaw), 4, "Z") @ o.matrix_world
    return sc


def shield(tilt):
    sc = reset(); light(sc)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=1)
    s = bpy.context.active_object
    s.scale = (1, 0.28, 1)
    bpy.ops.object.transform_apply(scale=True)
    smooth(s)
    assign(s, mat("Bronze", (0.5, 0.02, 0.05), rough=0.4, coat=0.5)); outline(s, 0.045)
    bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.09, major_segments=64, minor_segments=12)
    r = bpy.context.active_object; r.rotation_euler = (math.radians(90), 0, 0); smooth(r)
    assign(r, gold("Rim")); outline(r, 0.03)
    t = bpy.data.curves.new("L", "FONT"); t.body = "Λ"; t.extrude = 0.08; t.bevel_depth = 0.02; t.size = 1.3
    t.align_x = "CENTER"; t.align_y = "CENTER"
    to = bpy.data.objects.new("L", t); sc.collection.objects.link(to)
    to.rotation_euler = (math.radians(90), 0, 0); to.location = (0, -0.3, 0)
    to.data.materials.append(gold("Lam"))
    sel_only(to); bpy.ops.object.convert(target="MESH"); to = bpy.context.active_object; outline(to, 0.02)
    for o in (s, r, to):
        o.matrix_world = Matrix.Rotation(math.radians(tilt), 4, "Z") @ o.matrix_world
    return sc


def leaf_mesh(L=1.0, W=0.32):
    bm = bmesh.new()
    N = 20
    vs = []
    for i in range(N):
        t = i / N * 2 * math.pi
        x = (math.cos(t) * 0.5 + 0.5) * L
        y = math.sin(t) * W * math.sin(math.pi * (x / L)) ** 0.8
        vs.append(bm.verts.new((x, y, 0)))
    f = bm.faces.new(vs)
    bmesh.ops.poke(bm, faces=[f])
    for v in bm.verts:
        v.co.z = 0.35 * abs(v.co.y) - 0.08 * math.sin(math.pi * v.co.x / L)
    me = bpy.data.meshes.new("Leaf"); bm.to_mesh(me)
    return me


def laurel(colr):
    sc = reset(); light(sc)
    m = mat("Leaf", colr, rough=0.3, metal=0.9 if colr[2] < 0.3 else 0.0)
    parts = []
    # стебель
    cu = bpy.data.curves.new("St", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = 0.035
    sp = cu.splines.new("POLY"); sp.points.add(9)
    for i in range(10):
        t = i / 9
        sp.points[i].co = (t * 2.2, 0.25 * math.sin(t * 2.6), 0, 1)
    st = bpy.data.objects.new("St", cu); sc.collection.objects.link(st)
    sel_only(st); bpy.ops.object.convert(target="MESH"); st = bpy.context.active_object
    assign(st, m); outline(st, 0.02)
    for k, (t, side, ang, L) in enumerate([(0.15, 1, 50, 0.85), (0.3, -1, -50, 0.9), (0.5, 1, 45, 0.85), (0.65, -1, -45, 0.8), (0.82, 1, 40, 0.7), (0.9, -1, -35, 0.6), (1.0, 0, 5, 0.6)]):
        o = bpy.data.objects.new("L%d" % k, leaf_mesh(L, 0.17 * L / 0.8)); sc.collection.objects.link(o)
        o.location = (t * 2.2, 0.25 * math.sin(t * 2.6), 0)
        o.rotation_euler = (0, 0, math.radians(ang))
        sel_only(o)
        sub = o.modifiers.new("Sub", "SUBSURF"); sub.levels = 2
        sol = o.modifiers.new("Sol", "SOLIDIFY"); sol.thickness = 0.03
        apply_mods(o); smooth(o)
        assign(o, m); outline(o, 0.025)
        parts.append(o)
    for o in [st] + parts:
        o.matrix_world = Matrix.Rotation(math.radians(90), 4, "X") @ Matrix.Rotation(math.radians(-30), 4, "Z") @ o.matrix_world
    return sc


def banner(seed):
    sc = reset(); light(sc)
    random.seed(seed)
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=40, y_subdivisions=30, size=2)
    o = bpy.context.active_object
    o.scale = (1.0, 0.75, 1)
    bpy.ops.object.transform_apply(scale=True)
    # рваный край: удалить вершины за зубчатой границей
    bm = bmesh.new(); bm.from_mesh(o.data)
    kill = []
    ph = [random.uniform(0, 6) for _ in range(3)]
    for v in bm.verts:
        edge = 0.55 + 0.18 * math.sin(v.co.y * 9 + ph[0]) + 0.12 * math.sin(v.co.y * 23 + ph[1]) + random.uniform(0, 0.08)
        if v.co.x > edge:
            kill.append(v)
    bmesh.ops.delete(bm, geom=kill, context="VERTS")
    bm.to_mesh(o.data)
    for v in o.data.vertices:
        v.co.z = 0.16 * math.sin(v.co.x * 3.5 + ph[2]) + 0.08 * math.sin(v.co.y * 5)
    sol = o.modifiers.new("Sol", "SOLIDIFY"); sol.thickness = 0.03
    apply_mods(o); smooth(o)
    m = mat("Cloth", (0.82, 0.05, 0.12), rough=0.75)
    nt = m.node_tree; p = nt.nodes["Principled BSDF"]
    tc = nt.nodes.new("ShaderNodeTexCoord"); sp = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Object"], sp.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB"); ramp.color_ramp.interpolation = "CONSTANT"
    e = ramp.color_ramp.elements
    e[0].position = 0; e[0].color = (1, 0.72, 0.2, 1)
    e[1].position = 0.08; e[1].color = (0.85, 0.05, 0.12, 1)
    e3 = e.new(0.62); e3.color = (0.6, 0.02, 0.08, 1)
    mr = nt.nodes.new("ShaderNodeMapRange"); mr.inputs[1].default_value = -1; mr.inputs[2].default_value = 0.6
    nt.links.new(sp.outputs[0], mr.inputs[0]); nt.links.new(mr.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], p.inputs["Base Color"])
    assign(o, m); outline(o, 0.025)
    o.rotation_euler = (math.radians(75), math.radians(random.uniform(-25, 25)), math.radians(random.uniform(-40, 40)))
    return sc


def shard(seed, mat_fn, flat=0.35, elong=2.2, ocol=None, wide=0.7):
    sc = reset(); light(sc)
    random.seed(seed)
    bm = bmesh.new()
    for i in range(14):
        bm.verts.new((random.uniform(-wide, wide), random.uniform(-0.5, 0.5) * flat, random.uniform(-1, 1) * elong / 2))
    bm.verts.new((0, 0, elong * 0.72)); bm.verts.new((random.uniform(-0.2, 0.2), 0, -elong * 0.6))
    bmesh.ops.convex_hull(bm, input=bm.verts)
    me = bpy.data.meshes.new("Sh"); bm.to_mesh(me)
    o = bpy.data.objects.new("Sh", me); sc.collection.objects.link(o)
    sel_only(o)
    assign(o, mat_fn()); outline(o, 0.04, ocol)
    o.rotation_euler = (math.radians(random.uniform(-15, 15)), math.radians(random.uniform(-35, 35)), math.radians(random.uniform(-30, 30)))
    return sc


def crystal_mat():
    m = mat("Crystal", (0.92, 0.95, 1.0), rough=0.05, coat=1.0, emit=(0.9, 0.95, 1), estr=0.25)
    m.node_tree.nodes["Principled BSDF"].inputs["Specular IOR Level"].default_value = 1.0
    return m


def rift_mat():
    m = bpy.data.materials.new("Rift"); m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (0.06, 0.02, 0.16, 1)
    p.inputs["Roughness"].default_value = 0.08
    p.inputs["Coat Weight"].default_value = 1
    lw = nt.nodes.new("ShaderNodeLayerWeight"); lw.inputs[0].default_value = 0.25
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position = 0.25; e[0].color = (0.05, 0.0, 0.2, 1)
    e[1].position = 0.9; e[1].color = (0.15, 1.0, 0.85, 1)
    nt.links.new(lw.outputs["Fresnel"], ramp.inputs[0])
    vor = nt.nodes.new("ShaderNodeTexVoronoi"); vor.inputs["Scale"].default_value = 14
    vr = nt.nodes.new("ShaderNodeValToRGB")
    vr.color_ramp.elements[0].position = 0.0; vr.color_ramp.elements[0].color = (1, 1, 1, 1)
    vr.color_ramp.elements[1].position = 0.06; vr.color_ramp.elements[1].color = (0, 0, 0, 1)
    nt.links.new(vor.outputs["Distance"], vr.inputs[0])
    add = nt.nodes.new("ShaderNodeMix"); add.data_type = "RGBA"; add.blend_type = "ADD"; add.inputs[0].default_value = 1
    nt.links.new(ramp.outputs[0], add.inputs[6]); nt.links.new(vr.outputs[0], add.inputs[7])
    nt.links.new(add.outputs[2], p.inputs["Emission Color"])
    p.inputs["Emission Strength"].default_value = 1.6
    return m


def ghost(variant):
    sc = reset(); light(sc)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=40, radius=1)
    g = bpy.context.active_object
    for v in g.data.vertices:
        z = v.co.z
        if z < 0.2:
            t = (0.2 - z) / 1.2
            ang = math.atan2(v.co.y, v.co.x)
            fl = 1 + 0.35 * t
            v.co.x *= fl; v.co.y *= fl
            v.co.z = 0.2 - t * 1.9 + 0.22 * t * math.sin(ang * 5 + variant)
    sub = g.modifiers.new("Sub", "SUBSURF"); sub.levels = 1
    apply_mods(g); smooth(g)
    m = mat("Ghost", (0.97, 0.96, 1.0), rough=0.5, emit=(0.93, 0.92, 1), estr=0.35)
    m.node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = 0.4
    assign(g, m); outline(g, 0.05)
    ink = mat("Face", (0.07, 0.03, 0.12), rough=0.3)
    eyes = [(-0.33, 0.28), (0.33, 0.28)]
    for x, z in eyes:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.15, location=(x, -0.93, z))
        e = bpy.context.active_object; e.scale = (0.85, 0.4, 1.25 if variant != 2 else 0.5); smooth(e); assign(e, ink)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.05, location=(x + 0.04, -1.0, z + 0.07))
        hl = bpy.context.active_object; assign(hl, mat("HL", (1, 1, 1), emit=(1, 1, 1), estr=2))
    # рот: «о» (boo) / улыбка / язык
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.16, location=(0, -0.92, -0.08))
    mo = bpy.context.active_object
    mo.scale = (0.8, 0.4, 1.0) if variant in (0, 3) else (1.3, 0.4, 0.5)
    smooth(mo); assign(mo, ink)
    if variant == 1:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.1, location=(0.04, -0.95, -0.17))
        tg = bpy.context.active_object; tg.scale = (1, 0.5, 1.3); assign(tg, mat("Tongue", (1, 0.4, 0.6))); smooth(tg)
    for x in (-0.6, 0.6):  # румянец
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.1, location=(x, -0.8, 0.02))
        b = bpy.context.active_object; b.scale = (1.3, 0.3, 0.7); assign(b, mat("Blush", (1, 0.55, 0.75), emit=(1, 0.5, 0.7), estr=0.4))
    # ручки
    for s in (-1, 1):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.3, location=(s * 1.05, -0.1, -0.15 + (0.35 if variant == 3 and s > 0 else 0)))
        a = bpy.context.active_object; a.scale = (0.55, 0.45, 0.9); a.rotation_euler = (0, math.radians(-s * 35), 0)
        smooth(a); assign(a, m); outline(a, 0.04)
    for o in sc.objects:
        if o.type == "MESH":
            o.matrix_world = Matrix.Rotation(math.radians([8, -10, 14, -6][variant]), 4, "Y") @ o.matrix_world
    return sc


def boo_text():
    sc = reset(); light(sc)
    t = bpy.data.curves.new("T", "FONT"); t.body = "BOO!"; t.extrude = 0.18; t.bevel_depth = 0.09; t.bevel_resolution = 4
    t.align_x = "CENTER"; t.align_y = "CENTER"; t.size = 1.2; t.space_character = 1.05
    to = bpy.data.objects.new("T", t); sc.collection.objects.link(to)
    to.rotation_euler = (math.radians(90), 0, math.radians(0))
    to.data.materials.append(mat("BooW", (1, 1, 1), rough=0.4, emit=(1, 1, 1), estr=0.3))
    sel_only(to); bpy.ops.object.convert(target="MESH"); to = bpy.context.active_object
    smooth(to); outline(to, 0.06)
    to.rotation_euler = (math.radians(90), math.radians(-8), 0)
    return sc


def ecto():
    sc = reset(); light(sc)
    o = blob_union([(0, 0.3, 0.95, 0.5, 0.8), (-0.6, 0.5, 0.5, 0.4, 0.45), (0.6, 0.45, 0.55, 0.4, 0.5), (-0.3, -0.45, 0.32, 0.3, 0.5),
                    (-0.32, -0.95, 0.2, 0.2, 0.22), (0.35, -0.3, 0.3, 0.3, 0.5), (0.38, -0.95, 0.18, 0.18, 0.35), (0.4, -1.4, 0.13, 0.13, 0.15)], "Ecto")
    m = mat("Ecto", (0.85, 1.0, 0.95), rough=0.08, coat=1, emit=(0.8, 1, 0.95), estr=0.6)
    m.node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = 0.5
    assign(o, m); outline(o, 0.045)
    return sc


def rainbow_glint():
    sc = reset()
    bpy.ops.mesh.primitive_plane_add(size=2)
    o = bpy.context.active_object
    o.scale = (2.2, 0.32, 1); o.rotation_euler = (math.radians(90), 0, 0)
    m = bpy.data.materials.new("Spec"); m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes): nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    tc = nt.nodes.new("ShaderNodeTexCoord"); sp = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["UV"], sp.inputs[0])
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    cols = [(0, (1, 0.15, 0.3)), (0.2, (1, 0.6, 0.1)), (0.38, (1, 1, 0.3)), (0.55, (0.3, 1, 0.5)), (0.72, (0.2, 0.7, 1)), (0.9, (0.6, 0.3, 1))]
    e = ramp.color_ramp.elements
    e[0].position, e[0].color = cols[0][0], (*cols[0][1], 1)
    e[1].position, e[1].color = cols[-1][0], (*cols[-1][1], 1)
    for p, c in cols[1:-1]:
        n = e.new(p); n.color = (*c, 1)
    nt.links.new(sp.outputs[0], ramp.inputs[0])
    # альфа: гаусс по Y и затухание по краям X
    g1 = nt.nodes.new("ShaderNodeMath"); g1.operation = "SUBTRACT"; g1.inputs[1].default_value = 0.5
    nt.links.new(sp.outputs[1], g1.inputs[0])
    g2 = nt.nodes.new("ShaderNodeMath"); g2.operation = "MULTIPLY"; nt.links.new(g1.outputs[0], g2.inputs[0]); nt.links.new(g1.outputs[0], g2.inputs[1])
    g3 = nt.nodes.new("ShaderNodeMath"); g3.operation = "MULTIPLY"; g3.inputs[1].default_value = -40; nt.links.new(g2.outputs[0], g3.inputs[0])
    g4 = nt.nodes.new("ShaderNodeMath"); g4.operation = "EXPONENT"; nt.links.new(g3.outputs[0], g4.inputs[0])
    h1 = nt.nodes.new("ShaderNodeMath"); h1.operation = "SUBTRACT"; h1.inputs[1].default_value = 0.5; nt.links.new(sp.outputs[0], h1.inputs[0])
    h2 = nt.nodes.new("ShaderNodeMath"); h2.operation = "MULTIPLY"; nt.links.new(h1.outputs[0], h2.inputs[0]); nt.links.new(h1.outputs[0], h2.inputs[1])
    h3 = nt.nodes.new("ShaderNodeMath"); h3.operation = "MULTIPLY"; h3.inputs[1].default_value = -9; nt.links.new(h2.outputs[0], h3.inputs[0])
    h4 = nt.nodes.new("ShaderNodeMath"); h4.operation = "EXPONENT"; nt.links.new(h3.outputs[0], h4.inputs[0])
    a = nt.nodes.new("ShaderNodeMath"); a.operation = "MULTIPLY"; nt.links.new(g4.outputs[0], a.inputs[0]); nt.links.new(h4.outputs[0], a.inputs[1])
    em = nt.nodes.new("ShaderNodeEmission"); em.inputs[1].default_value = 1.0
    # белое ядро
    wm = nt.nodes.new("ShaderNodeMix"); wm.data_type = "RGBA"
    c2 = nt.nodes.new("ShaderNodeMath"); c2.operation = "POWER"; c2.inputs[1].default_value = 6; nt.links.new(a.outputs[0], c2.inputs[0])
    nt.links.new(c2.outputs[0], wm.inputs[0]); nt.links.new(ramp.outputs[0], wm.inputs[6]); wm.inputs[7].default_value = (1, 1, 1, 1)
    nt.links.new(wm.outputs[2], em.inputs[0])
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(a.outputs[0], mix.inputs[0]); nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    assign(o, m)
    return sc


JOBS = {}
JOBS["candy_pink"] = lambda: candy_wrapped((1, 0.25, 0.6), (1, 0.96, 0.95), (1, 0.55, 0.78))
JOBS["candy_mint"] = lambda: candy_wrapped((0.15, 0.9, 0.7), (1, 0.98, 0.95), (0.55, 1, 0.85))
JOBS["candy_lemon"] = lambda: candy_wrapped((1, 0.82, 0.15), (1, 0.98, 0.92), (1, 0.6, 0.2))
JOBS["lollipop"] = lollipop
JOBS["gummy_red"] = lambda: gummy((1, 0.12, 0.3))
JOBS["gummy_green"] = lambda: gummy((0.3, 1, 0.35))
for i, c in enumerate([(1, 0.3, 0.65), (0.2, 0.95, 0.75), (1, 0.9, 0.25), (0.65, 0.45, 1)]):
    JOBS[f"sprinkle_{i}"] = (lambda c=c: sprinkle(c))
JOBS["shaving_0"] = lambda: shaving(1, 1.7, 3.0)
JOBS["shaving_1"] = lambda: shaving(2, 1.2, 2.2)
JOBS["chip_0"] = lambda: chip(3)
JOBS["chip_1"] = lambda: chip(9)
JOBS["oil_drop"] = oil_drop
JOBS["wax_drop"] = wax_drop
JOBS["helmet_0"] = lambda: helmet(-35)
JOBS["helmet_1"] = lambda: helmet(-70)
JOBS["shield_0"] = lambda: shield(-25)
JOBS["shield_1"] = lambda: shield(20)
JOBS["laurel_gold"] = lambda: laurel((1.0, 0.75, 0.25))
JOBS["laurel_green"] = lambda: laurel((0.35, 0.62, 0.2))
for i in range(4):
    JOBS[f"banner_{i}"] = (lambda i=i: banner(11 + i))
    JOBS[f"crystal_{i}"] = (lambda i=i: shard(21 + i, crystal_mat, flat=0.55, elong=2.4 + 0.3 * i))
    JOBS[f"rift_{i}"] = (lambda i=i: shard(31 + i, rift_mat, flat=0.25, elong=1.8 + 0.4 * i, ocol=(0.3, 1.0, 0.9), wide=0.6))
    JOBS[f"ghost_{i}"] = (lambda i=i: ghost(i))
JOBS["boo"] = boo_text
JOBS["ecto"] = ecto
JOBS["rainbow"] = rainbow_glint

for name, fn in JOBS.items():
    if ONLY and not any(name.startswith(x) for x in ONLY):
        continue
    sc = fn()
    frame_and_render(sc, name)
