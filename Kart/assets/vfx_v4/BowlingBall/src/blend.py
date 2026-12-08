import bpy, bmesh, math, random, os, sys
from mathutils import Vector, Matrix, Euler

TEX = sys.argv[sys.argv.index("--") + 1]
OUT = sys.argv[sys.argv.index("--") + 2]
os.makedirs(os.path.join(OUT, "meshes"), exist_ok=True)
os.makedirs(os.path.join(OUT, "preview"), exist_ok=True)
random.seed(4)

bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene
VIOLET = (135 / 255, 70 / 255, 255 / 255)
LILAC = (0.80, 0.68, 1.0)
GOLD = (1.0, 0.80, 0.25)


def lin(c):
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


# ---------------------------------------------------------------- meshes
def make_spiral(name="BB_SpiralTrail", turns=2.5, length=10.0, r0=1.35, r1=0.4, w0=1.7, w1=0.25, seg=96, strands=2):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    for s in range(strands):
        ph = s * 2 * math.pi / strands
        rows = []
        for i in range(seg + 1):
            t = i / seg
            ang = ph + t * turns * 2 * math.pi
            r = r0 + (r1 - r0) * t ** 0.8
            w = w0 + (w1 - w0) * t
            x = -t * length  # trails behind ball along -X (ball travels +X)
            c = Vector((x, math.cos(ang) * r, math.sin(ang) * r))
            # ribbon width along the tangent of helix projected on axis -> tilt ribbon along X
            tang = Vector((-length, -math.sin(ang) * r * turns * 2 * math.pi, math.cos(ang) * r * turns * 2 * math.pi)).normalized()
            radial = Vector((0, math.cos(ang), math.sin(ang)))
            side = tang.cross(radial).normalized()
            a = bm.verts.new(c + side * w * 0.5)
            b = bm.verts.new(c - side * w * 0.5)
            rows.append((a, b, t))
        for i in range(seg):
            a0, b0, t0 = rows[i]
            a1, b1, t1 = rows[i + 1]
            f = bm.faces.new((a0, a1, b1, b0))
            for lp, uv in zip(f.loops, ((t0, 1), (t1, 1), (t1, 0), (t0, 0))):
                lp[uvl].uv = (uv[0] * 2.0, uv[1])  # U repeats twice along length for scrolling
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    scn.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    return ob


def make_dome(name="BB_ShockDome", seg=48, rings=8, height=0.7):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new("UVMap")
    grid = []
    for j in range(rings + 1):
        v = j / rings
        phi = v * math.pi / 2
        row = []
        for i in range(seg + 1):
            th = i / seg * 2 * math.pi
            if j == rings:
                p = Vector((0, 0, height))
            else:
                p = Vector((math.cos(th) * math.cos(phi), math.sin(th) * math.cos(phi), math.sin(phi) * height))
            row.append(bm.verts.new(p) if (i < seg or j == rings) else row[0])
        grid.append(row)
    top = grid[rings][0]
    for j in range(rings):
        for i in range(seg):
            v0, v1 = j / rings, (j + 1) / rings
            u0, u1 = i / seg, (i + 1) / seg
            if j == rings - 1:
                f = bm.faces.new((grid[j][i], grid[j][i + 1], top))
                uvs = ((u0, v0), (u1, v0), ((u0 + u1) / 2, 1))
            else:
                f = bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
                uvs = ((u0, v0), (u1, v0), (u1, v1), (u0, v1))
            for lp, uv in zip(f.loops, uvs):
                lp[uvl].uv = uv
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    scn.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    return ob


spiral = make_spiral()
dome = make_dome()


def export(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    base = os.path.join(OUT, "meshes", ob.name)
    bpy.ops.wm.obj_export(filepath=base + ".obj", export_selected_objects=True, export_materials=False, forward_axis="NEGATIVE_Z", up_axis="Y")
    try:
        bpy.ops.export_scene.fbx(filepath=base + ".fbx", use_selection=True, apply_unit_scale=True, axis_forward="-Z", axis_up="Y", bake_space_transform=True, mesh_smooth_type="FACE")
    except Exception as e:
        print("FBX FAIL", e)
    me = ob.data
    print("MESH", ob.name, len(me.vertices), "verts", len(me.polygons), "faces", len(me.loop_triangles) if me.loop_triangles else "")


for o in (spiral, dome):
    o.data.calc_loop_triangles()
    export(o)
    print("TRIS", o.name, len(o.data.loop_triangles))

# ---------------------------------------------------------------- materials
IM = {}


def img(name):
    if name not in IM:
        IM[name] = bpy.data.images.load(os.path.join(TEX, name))
        IM[name].alpha_mode = "STRAIGHT"
    return IM[name]


def fx_mat(name, tex, color, strength=2.0, additive=True, cell=None, grid_n=1, extra_alpha=None, alpha_mul=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    texn = nt.nodes.new("ShaderNodeTexImage")
    texn.image = img(tex)
    texn.extension = "CLIP"
    uv = nt.nodes.new("ShaderNodeTexCoord")
    if cell is not None:
        mp = nt.nodes.new("ShaderNodeMapping")
        c, r = cell
        s = 1.0 / grid_n
        mp.inputs["Scale"].default_value = (s, s, 1)
        mp.inputs["Location"].default_value = (c * s, 1 - (r + 1) * s, 0)
        nt.links.new(uv.outputs["UV"], mp.inputs["Vector"])
        nt.links.new(mp.outputs["Vector"], texn.inputs["Vector"])
    else:
        nt.links.new(uv.outputs["UV"], texn.inputs["Vector"])
    if tex == "trail_swirl.png":
        texn.extension = "REPEAT"
    col = nt.nodes.new("ShaderNodeMix")
    col.data_type = "RGBA"
    col.blend_type = "MULTIPLY"
    col.inputs["Factor"].default_value = 1
    nt.links.new(texn.outputs["Color"], col.inputs["A"])
    col.inputs["B"].default_value = (*lin(color), 1)
    alpha = texn.outputs["Alpha"]
    am = nt.nodes.new("ShaderNodeMath")
    am.operation = "MULTIPLY"
    am.inputs[1].default_value = alpha_mul
    nt.links.new(alpha, am.inputs[0])
    alpha = am.outputs[0]
    if extra_alpha is not None:
        mm = nt.nodes.new("ShaderNodeMath")
        mm.operation = "MULTIPLY"
        nt.links.new(alpha, mm.inputs[0])
        nt.links.new(extra_alpha(nt), mm.inputs[1])
        alpha = mm.outputs[0]
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    if additive:
        em = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(col.outputs["Result"], em.inputs["Color"])
        sm = nt.nodes.new("ShaderNodeMath")
        sm.operation = "MULTIPLY"
        sm.inputs[1].default_value = strength
        nt.links.new(alpha, sm.inputs[0])
        nt.links.new(sm.outputs[0], em.inputs["Strength"])
        add = nt.nodes.new("ShaderNodeAddShader")
        nt.links.new(tr.outputs[0], add.inputs[0])
        nt.links.new(em.outputs[0], add.inputs[1])
        nt.links.new(add.outputs[0], out.inputs["Surface"])
    else:
        em = nt.nodes.new("ShaderNodeEmission")  # unlit (Roblox LightInfluence 0 style)
        nt.links.new(col.outputs["Result"], em.inputs["Color"])
        em.inputs["Strength"].default_value = strength
        mix = nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(alpha, mix.inputs["Fac"])
        nt.links.new(tr.outputs[0], mix.inputs[1])
        nt.links.new(em.outputs[0], mix.inputs[2])
        nt.links.new(mix.outputs[0], out.inputs["Surface"])
    return m


def dome_alpha(nt):
    # crisp rim: strong at base & silhouette, hollow centre, fades to top
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.25
    p = nt.nodes.new("ShaderNodeMath"); p.operation = "POWER"; p.inputs[1].default_value = 2.6
    nt.links.new(lw.outputs["Facing"], p.inputs[0])
    uv = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(uv.outputs["UV"], sep.inputs[0])
    inv = nt.nodes.new("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1.0
    nt.links.new(sep.outputs["Y"], inv.inputs[1])
    mul = nt.nodes.new("ShaderNodeMath"); mul.operation = "MULTIPLY"
    nt.links.new(p.outputs[0], mul.inputs[0]); nt.links.new(inv.outputs[0], mul.inputs[1])
    return mul.outputs[0]


def solid_mat(name, color, rough=0.35, emit=None, emit_s=0.0, metal=0.0, coat=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*lin(color), 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if coat:
        b.inputs["Coat Weight"].default_value = coat
    if emit:
        b.inputs["Emission Color"].default_value = (*lin(emit), 1)
        b.inputs["Emission Strength"].default_value = emit_s
    return m


def ground_mat():
    m = bpy.data.materials.new("Ground")
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    ch = nt.nodes.new("ShaderNodeTexChecker")
    ch.inputs["Scale"].default_value = 40
    ch.inputs["Color1"].default_value = (*lin((0.13, 0.12, 0.17)), 1)
    ch.inputs["Color2"].default_value = (*lin((0.09, 0.085, 0.12)), 1)
    nt.links.new(ch.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.45
    return m


def plane(name, size, mat, loc=(0, 0, 0), rot=(0, 0, 0), aspect=1.0):
    bpy.ops.mesh.primitive_plane_add(size=1, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = (size * aspect, size, 1)
    o.rotation_euler = rot
    o.data.materials.append(mat)
    return o


def billboard(o, cam_loc, roll=0.0):
    d = (Vector(cam_loc) - o.location).normalized()
    q = d.to_track_quat("Z", "Y")
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = q @ Matrix.Rotation(roll, 4, "Z").to_quaternion()


# ---------------------------------------------------------------- render setup
scn.render.engine = "CYCLES"
scn.cycles.device = "CPU"
scn.cycles.samples = 48
scn.cycles.use_denoising = True
scn.cycles.transparent_max_bounces = 64
scn.cycles.max_bounces = 4
scn.view_settings.view_transform = "Standard"
scn.view_settings.look = "None"
scn.render.film_transparent = False
world = bpy.data.worlds.new("W")
scn.world = world
world.use_nodes = True
world.node_tree.nodes["Background"].inputs["Color"].default_value = (*lin((0.035, 0.03, 0.06)), 1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0


def set_cam(loc, target, lens=35):
    cam = bpy.data.objects.get("Cam")
    if cam is None:
        cd = bpy.data.cameras.new("Cam")
        cam = bpy.data.objects.new("Cam", cd)
        scn.collection.objects.link(cam)
        scn.camera = cam
    cam.location = loc
    cam.data.lens = lens
    d = Vector(target) - Vector(loc)
    cam.rotation_mode = "QUATERNION"
    cam.rotation_quaternion = d.to_track_quat("-Z", "Y")
    return cam


def only(objs):
    for o in scn.objects:
        if o.type in ("MESH", "LIGHT"):
            o.hide_render = o not in objs


def render(path, w, h):
    scn.render.resolution_x, scn.render.resolution_y = w, h
    scn.render.filepath = path
    bpy.ops.render.render(write_still=True)


# ball
bpy.ops.mesh.primitive_uv_sphere_add(radius=2, segments=48, ring_count=24, location=(0, 0, 2))
ball = bpy.context.active_object
ball.name = "Ball"
bpy.ops.object.shade_smooth()
ball.data.materials.append(solid_mat("BallMat", (0.30, 0.12, 0.62), rough=0.15, emit=VIOLET, emit_s=0.6, coat=1.0))
# finger holes (dark discs)
for k, (a, b) in enumerate(((0.35, 0.15), (0.35, -0.15), (0.12, 0.0))):
    n = Vector((math.cos(a) * math.cos(b), math.sin(b), math.sin(a))).normalized()
    bpy.ops.mesh.primitive_cylinder_add(radius=0.26 if k < 2 else 0.3, depth=0.2, location=Vector((0, 0, 2)) + n * 1.96)
    h = bpy.context.active_object
    h.rotation_mode = "QUATERNION"
    h.rotation_quaternion = n.to_track_quat("Z", "Y")
    h.data.materials.append(solid_mat("Hole%d" % k, (0.02, 0.01, 0.04), rough=0.8))
    h.parent = ball
    h.matrix_parent_inverse = ball.matrix_world.inverted()
holes = [c for c in ball.children]

key = bpy.data.lights.new("Key", "AREA"); key.energy = 600; key.size = 6
keyo = bpy.data.objects.new("Key", key); scn.collection.objects.link(keyo)
keyo.location = (-4, -6, 8); keyo.rotation_euler = (math.radians(45), 0, math.radians(-30))
glow = bpy.data.lights.new("Glow", "POINT"); glow.energy = 900; glow.color = lin(LILAC); glow.shadow_soft_size = 1
glowo = bpy.data.objects.new("Glow", glow); scn.collection.objects.link(glowo); glowo.location = (0.5, 0, 2.5)

# ---------- render 1: spiral trail behind rolling ball
spiral.location = (0, 0, 2)
spiral.data.materials.append(fx_mat("SpiralMat", "trail_swirl.png", LILAC, strength=4.0))
spiral2 = spiral.copy(); spiral2.data = spiral.data.copy(); scn.collection.objects.link(spiral2)
spiral2.scale = (1.0, 0.75, 0.75); spiral2.rotation_euler = (math.radians(90), 0, 0)
spiral2.data.materials.clear(); spiral2.data.materials.append(fx_mat("SpiralMat2", "trail_swirl.png", VIOLET, strength=3.5))
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
gnd = bpy.context.active_object; gnd.name = "Ground"; gnd.data.materials.append(ground_mat())
streak = plane("Streak", 3.0, fx_mat("StreakMat", "trail_swirl.png", VIOLET, strength=2.5), loc=(-6, 0, 0.03), aspect=4.0)
only([spiral, spiral2, ball, gnd, streak, keyo, glowo] + holes)
set_cam((3, -9, 4.2), (-3.5, 0, 1.6), lens=30)
render(os.path.join(OUT, "preview", "render_spiral.png"), 900, 560)

# ---------- render 2: shock dome
dome.location = (0, 0, 0)
dome.scale = (6, 6, 6)
dome.data.materials.append(fx_mat("DomeMat", "shockwave_8x8.png", LILAC, strength=0, extra_alpha=None))
# dome uses its own procedural rim (texture ignored by alpha_mul=0 + extra) -> rebuild simple
dm = fx_mat("DomeRim", "ring_thin.png", LILAC, strength=3.0, extra_alpha=dome_alpha, alpha_mul=0.0)
# alpha_mul 0 kills tex alpha, so add rim alpha directly: rewire
nt = dm.node_tree
mults = [n for n in nt.nodes if n.type == "MATH" and n.operation == "MULTIPLY"]
dome.data.materials.clear()
# simpler dedicated dome material
m = bpy.data.materials.new("DomeFx"); m.use_nodes = True; nt = m.node_tree
for n in list(nt.nodes): nt.nodes.remove(n)
out = nt.nodes.new("ShaderNodeOutputMaterial")
a = dome_alpha(nt)
tr = nt.nodes.new("ShaderNodeBsdfTransparent")
em = nt.nodes.new("ShaderNodeEmission"); em.inputs["Color"].default_value = (*lin(LILAC), 1)
sm = nt.nodes.new("ShaderNodeMath"); sm.operation = "MULTIPLY"; sm.inputs[1].default_value = 3.0
nt.links.new(a, sm.inputs[0]); nt.links.new(sm.outputs[0], em.inputs["Strength"])
add = nt.nodes.new("ShaderNodeAddShader"); nt.links.new(tr.outputs[0], add.inputs[0]); nt.links.new(em.outputs[0], add.inputs[1])
nt.links.new(add.outputs[0], out.inputs["Surface"])
dome.data.materials.append(m)
groundring = plane("GRing", 13, fx_mat("GRingMat", "ring_thin.png", (1, 1, 1), strength=3.0), loc=(0, 0, 0.04))
only([dome, gnd, groundring, keyo])
set_cam((0, -16, 6.5), (0, 0, 2), lens=35)
render(os.path.join(OUT, "preview", "render_dome.png"), 900, 560)

# ---------- render 3: STRIKE impact mockup (frame ~0.08 s after hit, kart camera-ish)
CAM = Vector((0, -19, 6.5))
TGT = Vector((0, 0, 2.6))
objs = [gnd, keyo, glowo]
ball.location = (0, -1.5, 2); ball.rotation_euler = (0.6, 0.3, 0)
objs += [ball] + holes
dome.scale = (7.5, 7.5, 6.5); objs.append(dome)
# karts (victims) -- dark simple blocks
kmat = solid_mat("Kart", (0.85, 0.25, 0.25), rough=0.4)
kmat2 = solid_mat("Kart2", (0.2, 0.55, 0.95), rough=0.4)
for i, (x, y, yaw, mt) in enumerate(((-5.5, 2.5, 0.5, kmat), (5.8, 1.5, -0.7, kmat2), (0.8, 5.5, 0.15, kmat))):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, 1.0))
    k = bpy.context.active_object; k.scale = (2.6, 6.5, 1.3); k.rotation_euler = (0.1, 0.15, yaw)
    k.data.materials.append(mt); objs.append(k)
# pins
pin_m = solid_mat("Pin", (0.97, 0.96, 0.94), rough=0.5, emit=(1, 1, 1), emit_s=0.25)
for i in range(6):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.5, location=(random.uniform(-6, 6), random.uniform(0, 4), random.uniform(3, 8)))
    p = bpy.context.active_object; p.scale = (0.55, 0.55, 1.6)
    p.rotation_euler = (random.uniform(0, 3), random.uniform(0, 3), 0)
    bpy.ops.object.shade_smooth(); p.data.materials.append(pin_m); objs.append(p)
# ground decal + rings
objs.append(plane("Decal", 15, fx_mat("DecalMat", "impact_decal.png", VIOLET, strength=2.5), loc=(0, 0, 0.03)))
objs.append(plane("MagicRing", 12, fx_mat("MagicMat", "ring_magic.png", LILAC, strength=2.2), loc=(0, 0, 0.06), rot=(0, 0, 0.3)))
objs.append(plane("RingLow", 17, fx_mat("RingLowMat", "ring_thin.png", (1, 1, 1), strength=4.0), loc=(0, 0, 1.0)))
objs.append(plane("RingHigh", 10, fx_mat("RingHighMat", "ring_thin.png", (1, 1, 1), strength=4.0), loc=(0, 0.5, 8.5), rot=(0.12, 0, 0)))
objs.append(plane("RingTilt", 13, fx_mat("RingTiltMat", "ring_thin.png", LILAC, strength=3.0), loc=(0, 0, 3.5), rot=(1.25, 0.25, 0)))
# shockwave flipbook frame on ground
objs.append(plane("Shock", 22, fx_mat("ShockMat", "shockwave_8x8.png", LILAC, strength=3.0, cell=(5, 1), grid_n=8), loc=(0, 0, 0.08)))
# core flash (billboard)
c = plane("Core", 8, fx_mat("CoreMat", "core_flash.png", (1, 1, 1), strength=5.0), loc=(0, 0.3, 3.2)); billboard(c, CAM); objs.append(c)
c2 = plane("CoreTint", 13, fx_mat("CoreTintMat", "core_flash.png", VIOLET, strength=2.0, alpha_mul=0.6), loc=(0, 0.6, 3.2)); billboard(c2, CAM, 0.4); objs.append(c2)
# slash arcs
for i, (sz, roll, colr) in enumerate(((12, 0.4, LILAC), (10, 2.6, VIOLET), (8, 4.4, (1, 1, 1)))):
    s = plane("Slash%d" % i, sz, fx_mat("SlashMat%d" % i, "slash_arc.png", colr, strength=3.5), loc=(0, 0.2 + i * 0.1, 3.3)); billboard(s, CAM, roll); objs.append(s)
# star flares
for i, (pos, sz, colr) in enumerate((((3.8, 0, 6.2), 4.5, (1, 1, 1)), ((-4.2, 0.5, 4.8), 3.2, GOLD), ((1.2, -0.5, 7.8), 2.2, (1, 1, 1)), ((-1.8, -1, 1.6), 2.6, GOLD), ((5.5, 1, 2.4), 1.8, LILAC))):
    s = plane("Star%d" % i, sz, fx_mat("StarMat%d" % i, "star_flare.png", colr, strength=5.0), loc=pos); billboard(s, CAM, random.uniform(-0.2, 0.2)); objs.append(s)
# chromatic shards flying outward
for i in range(16):
    ang = random.uniform(0, 2 * math.pi)
    rad = random.uniform(3.0, 8.0)
    pos = Vector((math.cos(ang) * rad, math.sin(ang) * rad * 0.6, random.uniform(1.5, 7.5)))
    s = plane("Shard%d" % i, random.uniform(1.2, 2.6), fx_mat("ShardMat%d" % i, "shard_chromatic_2x2.png", (1, 1, 1), strength=2.2, cell=(i % 2, (i // 2) % 2), grid_n=2), loc=pos)
    outdir = (pos - Vector((0, 0, 2.5))).normalized()
    billboard(s, CAM, math.atan2(outdir.z, outdir.x) - math.pi / 2)
    objs.append(s)
# spark streaks (gold) radial
for i in range(18):
    ang = random.uniform(0, 2 * math.pi)
    rad = random.uniform(4, 10)
    pos = Vector((math.cos(ang) * rad, math.sin(ang) * rad * 0.5, 2.8 + math.sin(ang) * rad * 0.45))
    s = plane("Spark%d" % i, 0.5, fx_mat("SparkMat%d" % i, "spark_streak.png", GOLD, strength=6.0), loc=pos, aspect=4)
    s.scale = (random.uniform(1.4, 2.8), 0.4, 1)
    billboard(s, CAM, ang)
    objs.append(s)
# stylised smoke around base (alpha-blended, unlit lavender grey)
for i in range(7):
    ang = -math.pi + i / 6 * math.pi + random.uniform(-0.15, 0.15)
    pos = Vector((math.cos(ang) * 7.0, math.sin(ang) * 3.5 + 2.0, 1.4 + random.uniform(0, 0.8)))
    s = plane("Smoke%d" % i, random.uniform(4.5, 6.5), fx_mat("SmokeMat%d" % i, "smoke_stylised_4x4.png", (0.66, 0.62, 0.80), strength=1.0, additive=False, cell=(i % 4, 1 + (i % 2)), grid_n=4, alpha_mul=0.75), loc=pos)
    billboard(s, CAM, random.uniform(-0.4, 0.4)); objs.append(s)
only(objs)
glow.energy = 1500; glowo.location = (0, 0, 3)
set_cam(CAM, TGT, lens=30)
scn.cycles.samples = 64
render(os.path.join(OUT, "preview", "render_impact_raw.png"), 1280, 720)
print("DONE")
