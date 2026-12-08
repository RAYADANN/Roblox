import bpy, bmesh, math, os, sys
from mathutils import Vector
OUT = sys.argv[-1]
TEX = os.path.join(OUT, "textures"); MESH = os.path.join(OUT, "meshes"); PRE = os.path.join(OUT, "preview")
os.makedirs(MESH, exist_ok=True); os.makedirs(PRE, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def surf(name, rings, seg, radius_fn, twist, height, urep=1.0):
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    rows = []
    for j in range(rings + 1):
        h = j / rings
        row = []
        for i in range(seg + 1):
            a = 2 * math.pi * i / seg + twist * h
            r = radius_fn(h)
            row.append(bm.verts.new((math.cos(a) * r, math.sin(a) * r, h * height)))
        rows.append(row)
    for j in range(rings):
        for i in range(seg):
            f = bm.faces.new((rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]))
            for l, (ii, jj) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                l[uv].uv = (ii / seg * urep, jj / rings)
    bm.normal_update(); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob)
    return ob


# --- meshes (unit size; scale in Studio). Vortex: tip r=0.12 at z=0, mouth r=1 at z=1, 1.25 turns twist.
vortex = surf("SH_Vortex", 12, 40, lambda h: 0.12 + 0.88 * h ** 1.8, 2 * math.pi * 1.25, 1.0)
# Pillar: open cylinder r=0.5, h=4, flared foot, UV u x2 around, v along height.
pillar = surf("SH_Pillar", 6, 24, lambda h: 0.5 * (1 + 0.6 * (1 - h) ** 6), 0.0, 4.0, urep=2.0)
info = {}
for ob in (vortex, pillar):
    for o in sc.objects: o.select_set(False)
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    bpy.ops.wm.obj_export(filepath=os.path.join(MESH, ob.name + ".obj"), export_selected_objects=True,
                          export_materials=False, forward_axis='NEGATIVE_Z', up_axis='Y')
    bpy.ops.export_scene.fbx(filepath=os.path.join(MESH, ob.name + ".fbx"), use_selection=True,
                             axis_forward='-Z', axis_up='Y', bake_space_transform=True, mesh_smooth_type='FACE')
    info[ob.name] = (len(ob.data.vertices), len(ob.data.polygons))
print("MESHINFO", info)


# --- materials
def img(name):
    im = bpy.data.images.load(os.path.join(TEX, name)); im.alpha_mode = 'STRAIGHT'; return im


def add_mat(name, tex, color, strength, uv_off=(0, 0), uv_scale=(1, 1)):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = img(tex) if isinstance(tex, str) else tex
    mp = nt.nodes.new("ShaderNodeMapping"); tc = nt.nodes.new("ShaderNodeTexCoord")
    mp.inputs["Location"].default_value = (uv_off[0], uv_off[1], 0); mp.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1)
    nt.links.new(tc.outputs["UV"], mp.inputs["Vector"]); nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
    mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs["Factor"].default_value = 1
    nt.links.new(t.outputs["Color"], mul.inputs[6]); mul.inputs[7].default_value = (*color, 1)
    e = nt.nodes.new("ShaderNodeEmission"); e.inputs["Strength"].default_value = strength
    am = nt.nodes.new("ShaderNodeMath"); am.operation = 'MULTIPLY'
    nt.links.new(t.outputs["Alpha"], am.inputs[0]); am.inputs[1].default_value = strength
    nt.links.new(mul.outputs[2], e.inputs["Color"]); nt.links.new(am.outputs[0], e.inputs["Strength"])
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    ad = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(e.outputs[0], ad.inputs[0]); nt.links.new(tr.outputs[0], ad.inputs[1])
    nt.links.new(ad.outputs[0], o.inputs["Surface"])
    m.use_backface_culling = False
    return m


def plane(name, size, loc, mat, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_plane_add(size=size, location=loc, rotation=rot)
    ob = bpy.context.active_object; ob.name = name; ob.data.materials.append(mat); return ob


GOLD = (1.0, 0.72, 0.22); GOLD_HI = (1.0, 0.9, 0.6); RED = (1.0, 0.2, 0.15); WHITE = (1, 1, 1)


def world(col=(0.01, 0.012, 0.025)):
    w = bpy.data.worlds.new("W"); w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (*col, 1); sc.world = w


def setup_render(path, rx, ry, samples=48):
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = samples
    sc.cycles.use_denoising = False; sc.cycles.transparent_max_bounces = 32; sc.cycles.max_bounces = 4
    sc.render.resolution_x = rx; sc.render.resolution_y = ry; sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = 'Standard'; sc.render.filepath = path
    sc.render.image_settings.file_format = 'PNG'


def cam(loc, target, lens=None, fov=None):
    c = bpy.data.cameras.new("C"); co = bpy.data.objects.new("Cam", c); sc.collection.objects.link(co)
    co.location = loc
    d = Vector(target) - Vector(loc); co.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    if fov: c.sensor_fit = 'VERTICAL'; c.angle_y = math.radians(fov)
    if lens: c.lens = lens
    sc.camera = co


# ================= render 1: mesh preview (vortex + pillar, textured)
world()
vortex.data.materials.append(add_mat("mVortex", "wind_swirl.png", GOLD, 6, uv_scale=(2, 1)))
pillar.data.materials.append(add_mat("mPillar", "pillar_streaks.png", GOLD_HI, 6, uv_scale=(1, 2)))
vortex.scale = (1.6, 1.6, 1.6); vortex.location = (-1.4, 0, 0.6)
pillar.scale = (0.8, 0.8, 0.8); pillar.location = (1.8, 0, 0)
cam((0, -7.5, 2.4), (0.2, 0, 1.4), lens=40)
setup_render(os.path.join(PRE, "meshes_render.png"), 960, 640, 48)
bpy.ops.render.render(write_still=True)

# wireframe-ish shaded version for shape readability (solid emission grey, no texture)
for o in list(sc.objects):
    if o.type == 'CAMERA': bpy.data.objects.remove(o)

# ================= render 2: impact mockup from the game camera
for o in list(sc.objects): bpy.data.objects.remove(o)
world((0.02, 0.025, 0.045))
# ground: dark track asphalt
bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, 0)); g = bpy.context.active_object
gm = bpy.data.materials.new("ground"); gm.use_nodes = True
b = gm.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (0.05, 0.055, 0.07, 1); b.inputs["Roughness"].default_value = 0.8
g.data.materials.append(gm)
sun = bpy.data.lights.new("sun", 'SUN'); sun.energy = 1.2; so = bpy.data.objects.new("sun", sun); sc.collection.objects.link(so); so.rotation_euler = (math.radians(50), 0, math.radians(30))
# gold point light at impact (= PointLight flash)
pl = bpy.data.lights.new("flash", 'POINT'); pl.energy = 9000; pl.color = GOLD_HI; pl.shadow_soft_size = 2
po = bpy.data.objects.new("flash", pl); sc.collection.objects.link(po); po.location = (0, 0, 2)
# magic circle radius 9 -> 18 studs, slightly faded (impact moment: circle bursting)
plane("circle", 18, (0, 0, 0.05), add_mat("mCircle", "magic_circle_gold.png", WHITE, 2.2))
# shock ring expanding (r ~ 11)
plane("ring", 24, (0, 0, 0.1), add_mat("mRing", "ring_thin.png", GOLD_HI, 6.0))
# shockwave flipbook frame 5 (row 1, col 1) on ground
shock = add_mat("mShock", "shockwave_flipbook_4x4.png", (1, 0.85, 0.55), 2.5, uv_off=(0.25, 0.5), uv_scale=(0.25, 0.25))
plane("shock", 20, (0, 0, 0.12), shock)
# pillar of light: radius 2.4, height 40
pm = add_mat("mPillar2", "pillar_streaks.png", GOLD_HI, 6, uv_scale=(1, 3))
bpy.ops.object.select_all(action='DESELECT')
p2 = surf("Pillar", 6, 24, lambda h: 0.5 * (1 + 0.6 * (1 - h) ** 6), 0.0, 4.0, urep=2.0)
p2.data.materials.append(pm); p2.scale = (4.6, 4.6, 10)
# inner white core pillar
# camera-facing beams (= Roblox Beam, FaceCamera) with the soft beam textures
b1 = plane("beamGold", 1, (0, 0, 20), add_mat("mBeamG", "beam_gold.png", WHITE, 4), rot=(math.radians(90), 0, 0)); b1.scale = (6.5, 40, 1)
b2 = plane("beamCore", 1, (0, -0.2, 20), add_mat("mBeamW", "beam_soft.png", WHITE, 6), rot=(math.radians(90), 0, 0)); b2.scale = (2.4, 40, 1)
# vortex in the sky: mouth up, tip pointing down to the pillar top area
v2 = surf("Vortex", 12, 40, lambda h: 0.12 + 0.88 * h ** 1.8, 2 * math.pi * 1.25, 1.0)
v2.data.materials.append(add_mat("mVortex2", "wind_swirl.png", GOLD, 5, uv_scale=(3, 1))); v2.scale = (15, 15, 6); v2.location = (0, 0, 11.5)
v3 = surf("Vortex2", 12, 40, lambda h: 0.12 + 0.88 * h ** 1.8, -2 * math.pi * 1.0, 1.0)
v3.data.materials.append(add_mat("mVortex3", "wind_swirl.png", (1, 0.95, 0.8), 3, uv_off=(0.37, 0), uv_scale=(2, 1))); v3.scale = (9, 9, 4.5); v3.location = (0, 0, 12.5)
# victim kart (dark block, 6.5 long) in the middle
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0.9)); k = bpy.context.active_object; k.scale = (3.2, 6.5, 1.4)
km = bpy.data.materials.new("kart"); km.use_nodes = True; km.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.5, 0.08, 0.06, 1); k.data.materials.append(km)
# player's kart in front of camera (9.5 back, 4 up from it) -- camera sits behind own kart
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, -22, 0.9)); k2 = bpy.context.active_object; k2.scale = (3.2, 6.5, 1.4)
km2 = bpy.data.materials.new("kart2"); km2.use_nodes = True; km2.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.08, 0.25, 0.6, 1); k2.data.materials.append(km2)
# dust puffs (camera-facing billboards around the base, alpha-blended look via low emission grey)
dm = add_mat("mDust", "dust_flipbook_8x8.png", (0.62, 0.55, 0.46), 0.9, uv_off=(0.375, 0.5), uv_scale=(0.125, 0.125))
import random; random.seed(3)
for i in range(9):
    a = i / 9 * 2 * math.pi + random.uniform(-0.2, 0.2); rr = random.uniform(8, 10.5)
    plane(f"dust{i}", random.uniform(4.5, 6.5), (math.cos(a) * rr, math.sin(a) * rr, 1.6), dm, rot=(math.radians(90), 0, 0))
cam((0, -31.5, 4.6), (0, 0, 4.2), fov=70)
setup_render(os.path.join(PRE, "mockup_raw.png"), 1280, 720, 64)
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(MESH, "skyhammer_vfx.blend"))
print("DONE")
