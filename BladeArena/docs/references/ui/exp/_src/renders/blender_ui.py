"""BladeArena UI experiment, path 2: 3D UI elements rendered in Blender (Cycles), PNG with alpha.
Run: python3 blender_ui.py  (bpy module, background). Saves own .blend + renders."""
import bpy, bmesh, math, os, sys

SRC = "/mnt/user-data/uploads/Roblox/BladeArena/assets/models/knives_v5/BladeArena_knives_v5.blend"
TEX = "/mnt/user-data/uploads/Roblox/BladeArena/assets/models/knife_v3/T_Knife_A_v3_COLOR.png"
FONTS = "/mnt/user-data/outputs/fonts"
OUT = "/home/claude/ui_exp/p2"
os.makedirs(OUT, exist_ok=True)
ONLY = sys.argv[1:]  # optional list of element names

bpy.ops.wm.open_mainfile(filepath=SRC)
keep = {'Knife_A_Body', 'Knife_A_Gem', 'Knife_A_Glow', 'Knife_A_Outline'}
for o in list(bpy.data.objects):
    if o.name not in keep:
        bpy.data.objects.remove(o, do_unlink=True)
for im in bpy.data.images:
    if im.name.startswith("T_Knife_A_v3"):
        im.filepath = TEX
sc = bpy.context.scene
for c in list(bpy.data.collections):
    bpy.data.collections.remove(c)


def coll(name):
    c = bpy.data.collections.new(name)
    sc.collection.children.link(c)
    return c


ck = coll("E_kunai")
for n in keep:
    o = bpy.data.objects[n]
    for c in list(o.users_collection):
        c.objects.unlink(o)
    ck.objects.link(o)


def lin(h):
    h = h.lstrip('#')
    r, g, b = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (f(r), f(g), f(b), 1.0)


def mat_grad(name, top, bot, rough=0.35, coat=0.5, noise=0.12, h=1.0, emit=0.0):
    """Vertical gradient (top light -> bottom dark) + low-contrast noise = light hand-paint texture."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]
    tc = N.new("ShaderNodeTexCoord"); sep = N.new("ShaderNodeSeparateXYZ")
    mr = N.new("ShaderNodeMapRange"); mr.inputs[1].default_value = -h / 2; mr.inputs[2].default_value = h / 2
    cr = N.new("ShaderNodeValToRGB")
    cr.color_ramp.elements[0].color = lin(bot); cr.color_ramp.elements[1].color = lin(top)
    cr.color_ramp.elements[0].position = 0.05; cr.color_ramp.elements[1].position = 0.92
    nz = N.new("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.0
    nz.inputs["Detail"].default_value = 8.0; nz.inputs["Roughness"].default_value = 0.65
    mix = N.new("ShaderNodeMix"); mix.data_type = 'RGBA'; mix.blend_type = 'OVERLAY'
    mix.inputs[0].default_value = noise
    L.new(tc.outputs["Object"], sep.inputs[0]); L.new(sep.outputs[1], mr.inputs[0]); L.new(mr.outputs[0], cr.inputs[0])
    L.new(cr.outputs[0], mix.inputs[6]); L.new(nz.outputs["Color"], mix.inputs[7])
    L.new(tc.outputs["Object"], nz.inputs["Vector"])
    L.new(mix.outputs[2], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = coat; b.inputs["Coat Roughness"].default_value = 0.12
    if emit:
        L.new(mix.outputs[2], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = emit
    return m


def mat_flat(name, col, rough=0.6):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(col); b.inputs["Roughness"].default_value = rough
    return m


def slab(name, c, w, h, d, shear=12, bevel=0.1, mat=None, loc=(0, 0, 0), seg=6):
    me = bpy.data.meshes.new(name); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    t = math.tan(math.radians(shear))
    for v in bm.verts:
        v.co.x *= w; v.co.y *= h; v.co.z *= d; v.co.x += v.co.y * t
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); c.objects.link(o); o.location = loc
    bv = o.modifiers.new("bev", "BEVEL"); bv.width = bevel; bv.segments = seg; bv.limit_method = 'NONE'
    bv.harden_normals = False
    for p in me.polygons:
        p.use_smooth = True
    if mat:
        me.materials.append(mat)
    return o


def text(name, c, s, fnt, size, mat, loc, extrude=0.05, offset=0.0, shear=0.15):
    cu = bpy.data.curves.new(name, 'FONT'); cu.body = s; cu.font = fnt; cu.size = size
    cu.extrude = extrude; cu.bevel_depth = 0.014; cu.bevel_resolution = 3; cu.offset = offset; cu.shear = shear
    cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
    o = bpy.data.objects.new(name, cu); c.objects.link(o); o.location = loc; o.data.materials.append(mat)
    return o


fLG = bpy.data.fonts.load(FONTS + "/LuckiestGuy.ttf")
INK = "#151327"
m_out = mat_flat("UI_Outline", INK, rough=0.55)
# inverted-hull outline material for Cycles: dark on back faces, transparent on front faces
m_hull = bpy.data.materials.new("UI_HullOutline"); m_hull.use_nodes = True
_N, _L = m_hull.node_tree.nodes, m_hull.node_tree.links
_N.remove(_N["Principled BSDF"])
_geo = _N.new("ShaderNodeNewGeometry"); _tr = _N.new("ShaderNodeBsdfTransparent")
_em = _N.new("ShaderNodeEmission"); _em.inputs[0].default_value = lin(INK); _em.inputs[1].default_value = 1.0
_mx = _N.new("ShaderNodeMixShader")
_L.new(_geo.outputs["Backfacing"], _mx.inputs[0]); _L.new(_em.outputs[0], _mx.inputs[1]); _L.new(_tr.outputs[0], _mx.inputs[2])
_L.new(_mx.outputs[0], _N["Material Output"].inputs[0])
m_white = mat_grad("UI_TextWhite", "#FFFFFF", "#E8EEF8", rough=0.3, coat=0.4, noise=0.0, h=0.7, emit=0.35)

# PLAY
c = coll("E_play")
m_g = mat_grad("UI_Green", "#A6F25A", "#3DBB2C", h=0.95)
m_gd = mat_grad("UI_GreenDark", "#2C8A22", "#1B5E16", h=1.0, coat=0.2)
slab("play_outline", c, 3.42, 1.22, 0.30, bevel=0.22, mat=m_out, loc=(0, -0.07, -0.12))
slab("play_thick", c, 3.20, 1.00, 0.30, bevel=0.17, mat=m_gd, loc=(-0.03, -0.12, 0.0))
slab("play_face", c, 3.20, 0.92, 0.30, bevel=0.17, mat=m_g, loc=(0, 0.02, 0.10))
text("play_txt_o", c, "PLAY", fLG, 0.80, m_out, (0.02, -0.06, 0.27), offset=0.06)
text("play_txt", c, "PLAY", fLG, 0.80, m_white, (0, 0.0, 0.31))

# Panel (square-ish, for 9-slice)
c = coll("E_panel")
m_nv = mat_grad("UI_Navy", "#323A58", "#1D2135", h=2.2, noise=0.14, coat=0.25)
m_nvi = mat_grad("UI_NavyIn", "#161A29", "#202538", h=1.8, noise=0.10, coat=0.05, rough=0.7)
slab("pan_outline", c, 3.06, 2.26, 0.24, shear=0, bevel=0.26, mat=m_out, loc=(0, 0, -0.08))
slab("pan_body", c, 2.92, 2.12, 0.24, shear=0, bevel=0.22, mat=m_nv, loc=(0, 0, 0.02))
slab("pan_inner", c, 2.56, 1.76, 0.10, shear=0, bevel=0.14, mat=m_nvi, loc=(0, -0.02, 0.12))

# Orange tab
c = coll("E_tab")
m_or = mat_grad("UI_Orange", "#FFB743", "#EE6A16", h=0.55)
slab("tab_o", c, 2.62, 0.66, 0.22, shear=14, bevel=0.13, mat=m_out, loc=(0, -0.02, -0.06))
slab("tab", c, 2.50, 0.54, 0.22, shear=14, bevel=0.11, mat=m_or, loc=(0, 0.0, 0.04))

# Dark plate (killfeed / counter)
c = coll("E_plate")
m_dk = mat_grad("UI_Dark", "#2D3448", "#191D29", h=0.7, noise=0.12, coat=0.3)
slab("pl_o", c, 3.12, 0.80, 0.2, shear=14, bevel=0.14, mat=m_out, loc=(0, 0, -0.06))
slab("pl", c, 3.00, 0.68, 0.2, shear=14, bevel=0.12, mat=m_dk, loc=(0, 0, 0.03))

# Yellow plate ("you")
c = coll("E_plate_you")
m_yl = mat_grad("UI_Yellow", "#FFE36E", "#F0AE1C", h=0.7)
slab("py_o", c, 3.12, 0.80, 0.2, shear=14, bevel=0.14, mat=m_out, loc=(0, 0, -0.06))
slab("py", c, 3.00, 0.68, 0.2, shear=14, bevel=0.12, mat=m_yl, loc=(0, 0, 0.03))

# HP track + segments
c = coll("E_hp_track")
slab("hpt_o", c, 3.12, 0.66, 0.16, shear=16, bevel=0.11, mat=m_out, loc=(0, 0, -0.05))
slab("hpt", c, 3.00, 0.54, 0.16, shear=16, bevel=0.09, mat=mat_grad("UI_HPTrack", "#2A2232", "#150F1C", h=0.5, noise=0.08), loc=(0, 0, 0.02))
c = coll("E_hp_seg")
slab("hps", c, 1.00, 0.42, 0.16, shear=16, bevel=0.08, mat=mat_grad("UI_HP", "#FF95A0", "#E22C3E", h=0.42), loc=(0, 0, 0.05))
c = coll("E_hp_empty")
slab("hpe", c, 1.00, 0.42, 0.10, shear=16, bevel=0.06, mat=mat_grad("UI_HPE", "#4A2A38", "#33202A", h=0.42, coat=0.1), loc=(0, 0, 0.02))

# Gem: faceted crown + pavilion
c = coll("E_gem")
me = bpy.data.meshes.new("gem"); bm = bmesh.new(); n = 8; top = []; mid = []
for i in range(n):
    a = 2 * math.pi * i / n + math.pi / n
    top.append(bm.verts.new((0.55 * math.cos(a), 0.55 * math.sin(a), 0.42)))
    mid.append(bm.verts.new((1.0 * math.cos(a), 1.0 * math.sin(a), 0.12)))
tip = bm.verts.new((0, 0, -1.05)); ctop = bm.verts.new((0, 0, 0.46))
for i in range(n):
    j = (i + 1) % n
    bm.faces.new((ctop, top[i], top[j])); bm.faces.new((top[i], mid[i], mid[j], top[j])); bm.faces.new((mid[j], mid[i], tip))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
g = bpy.data.objects.new("gem", me); c.objects.link(g)
g.rotation_euler = (math.radians(-58), math.radians(10), math.radians(6))
mg = bpy.data.materials.new("UI_Gem"); mg.use_nodes = True
b = mg.node_tree.nodes["Principled BSDF"]
b.inputs["Base Color"].default_value = lin("#8E2BF0"); b.inputs["Roughness"].default_value = 0.06
b.inputs["Coat Weight"].default_value = 1.0
b.inputs["Emission Color"].default_value = lin("#5A12B8"); b.inputs["Emission Strength"].default_value = 0.5
me.materials.append(mg)
go = bpy.data.objects.new("gem_outline", me.copy()); c.objects.link(go); go.rotation_euler = g.rotation_euler
go.data.materials.clear(); go.data.materials.append(m_out); go.scale = (1.09, 1.09, 1.09); go.location = (0.0, -0.02, -0.6)
m_out.use_backface_culling = True

# Kunai pose: lay it horizontal, tip to the left, tilted slightly
kb = bpy.data.objects['Knife_A_Body']

# Lights, world, catcher, camera
for name, loc, rot, en, col, size in [
        ("L_key", (-3, 4, 7), (math.radians(-32), math.radians(-24), 0), 1100, "#FFF0DA", 2.0),
        ("L_fill", (5, -3, 5), (math.radians(30), math.radians(42), 0), 300, "#BCD2FF", 6.0),
        ("L_rim", (0, 6, 1.2), (math.radians(-80), 0, 0), 450, "#FFFFFF", 4.0)]:
    ld = bpy.data.lights.new(name, 'AREA'); ld.energy = en; ld.color = lin(col)[:3]; ld.size = size
    lo = bpy.data.objects.new(name, ld); sc.collection.objects.link(lo); lo.location = loc; lo.rotation_euler = rot
    if name != "L_key":
        ld.use_shadow = False
w = bpy.data.worlds.new("W"); w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = lin("#66738F")
w.node_tree.nodes["Background"].inputs[1].default_value = 0.55
sc.world = w
pm = bpy.data.meshes.new("catcher"); bm = bmesh.new(); bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=30); bm.to_mesh(pm); bm.free()
pl = bpy.data.objects.new("ShadowCatcher", pm); sc.collection.objects.link(pl); pl.location = (0, 0, -0.5)
pl.is_shadow_catcher = True
pl.hide_render = True  # drop shadow is added at compositing from alpha
cam = bpy.data.cameras.new("UICam"); cam.type = 'ORTHO'
co = bpy.data.objects.new("UICam", cam); sc.collection.objects.link(co); co.location = (0, 0, 20); sc.camera = co
sc.render.engine = 'CYCLES'; sc.cycles.samples = 96; sc.cycles.use_denoising = True; sc.cycles.device = 'CPU'
sc.render.film_transparent = True
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
sc.render.resolution_percentage = 100

from mathutils import Vector


def bounds(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    xs, ys = [], []
    for o in objs:
        if o.type not in ('MESH', 'FONT'):
            continue
        oe = o.evaluated_get(dg)
        for v in oe.bound_box:
            p = oe.matrix_world @ Vector(v); xs.append(p.x); ys.append(p.y)
    return min(xs), max(xs), min(ys), max(ys)


SHOTS = {  # collection: (pixels on long side, padding)
    "E_play": 1200, "E_panel": 900, "E_tab": 900, "E_plate": 1200, "E_plate_you": 1200,
    "E_hp_track": 1000, "E_hp_seg": 500, "E_hp_empty": 500, "E_gem": 700, "E_kunai": 1400,
}

# kunai: lay flat in XY, tip left
kb.rotation_euler = (0, 0, 0)
bpy.context.view_layer.update()


def render(cname, px):
    for cc in sc.collection.children:
        cc.hide_render = (cc.name != cname)
    objs = [o for o in bpy.data.collections[cname].all_objects]
    pl.location = (0, 0, -0.35)
    if cname == "E_kunai":
        kb.location = (0, 0, 0)
        kb.rotation_euler = (0, 0, math.radians(90 + 18))
        pass
        bpy.context.view_layer.update()
    x0, x1, y0, y1 = bounds(objs)
    pad = 0.12 * max(x1 - x0, y1 - y0)
    x0 -= pad; x1 += pad; y0 -= pad * 1.4; y1 += pad * 0.6
    wv, hv = x1 - x0, y1 - y0
    if wv >= hv:
        sc.render.resolution_x = px; sc.render.resolution_y = int(px * hv / wv)
    else:
        sc.render.resolution_y = px; sc.render.resolution_x = int(px * wv / hv)
    cam.ortho_scale = max(wv, hv)
    co.location = ((x0 + x1) / 2, (y0 + y1) / 2, 20)
    sc.render.filepath = os.path.join(OUT, cname[2:] + ".png")
    bpy.ops.render.render(write_still=True)
    print("rendered", cname, sc.render.resolution_x, sc.render.resolution_y, flush=True)


bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "ui_exp_renders.blend"))
for cname, px in SHOTS.items():
    if ONLY and cname[2:] not in ONLY:
        continue
    render(cname, px)
