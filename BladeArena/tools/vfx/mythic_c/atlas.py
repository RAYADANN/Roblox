# vfx-mythicC: тематические атласы 2x2 (bpy 5.1). blender -b -P atlas.py -- OUT
import bpy, math, bmesh, sys
from mathutils import Vector
OUT = sys.argv[-1]
def reset(): bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name, col, emit=0.0, ecol=None, rough=0.4):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*(ecol or col), 1); b.inputs["Emission Strength"].default_value = emit * 0.22
    return m
def outline(o, th=0.05, col=(0.12, 0.05, 0.12)):
    m = mat("OL"+o.name, col); m.use_backface_culling = True
    o.data.materials.append(m)
    s = o.modifiers.new("ol", "SOLIDIFY"); s.thickness = th; s.offset = 1; s.use_flip_normals = True; s.material_offset = len(o.data.materials) - 1
def setup():
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = 256; sc.render.film_transparent = True; sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.55, 0.6, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.5; cam.location = (0, -10, 0); cam.rotation_euler = (math.pi/2, 0, 0); sc.camera = cam
    for loc, e in (((-3, -5, 4), 4.0), ((4, -3, -1), 1.5)):
        l = bpy.data.objects.new("L", bpy.data.lights.new("L", "SUN")); l.data.energy = e; sc.collection.objects.link(l)
        l.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
def slab(pts, m, depth=0.25, bev=0.1, ol=0.05, loc=(0, 0, 0), olcol=(0.12, 0.05, 0.12)):
    me = bpy.data.meshes.new("s"); bm = bmesh.new()
    vs = [bm.verts.new((x, 0, y)) for x, y in pts]; f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in r["geom"]:
        if isinstance(v, bmesh.types.BMVert): v.co.y += depth
    for v in bm.verts: v.co.y -= depth / 2
    bm.normal_update(); bm.to_mesh(me)
    o = bpy.data.objects.new("s", me); bpy.context.scene.collection.objects.link(o); o.location = loc
    me.materials.append(m)
    b = o.modifiers.new("b", "BEVEL"); b.width = bev; b.segments = 4; b.limit_method = "NONE"
    bpy.context.view_layer.objects.active = o; o.select_set(True); bpy.ops.object.shade_smooth()
    if ol: outline(o, ol, olcol)
    return o
def sphere(r, loc, m, ol=0.04, sx=1, sy=1, sz=1, olcol=(0.12, 0.05, 0.12)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=r, location=loc)
    o = bpy.context.object; o.scale = (sx, sy, sz); bpy.ops.object.shade_smooth(); o.data.materials.append(m)
    if ol: outline(o, ol, olcol)
    return o
def heart_pts(s=1, n=64):
    p = []
    for i in range(n):
        t = i / n * 2 * math.pi
        x = 16 * math.sin(t) ** 3; y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        p.append((x / 17 * s, y / 17 * s + 0.1 * s))
    return p
def circle(r, n=40, cx=0, cy=0): return [(cx + r * math.cos(i / n * 2 * math.pi), cy + r * math.sin(i / n * 2 * math.pi)) for i in range(n)]
def star_pts(R, r, k=5, rot=math.pi / 2):
    return [((R if i % 2 == 0 else r) * math.cos(rot + i * math.pi / k), (R if i % 2 == 0 else r) * math.sin(rot + i * math.pi / k)) for i in range(2 * k)]
# ---- TEDDY
def t_heart(): slab(heart_pts(1.0), mat("h", (1, 0.38, 0.62), 0.5, (1, 0.4, 0.7)), 0.35, 0.16)
def t_bear():
    br = mat("br", (0.55, 0.33, 0.18)); mz = mat("mz", (0.93, 0.78, 0.6)); pk = mat("pk", (1, 0.45, 0.65), 0.3)
    sphere(0.75, (0, 0, -0.1), br, 0.05, 1, 0.55, 0.92)
    for sx in (-1, 1):
        sphere(0.27, (0.6 * sx, 0.05, 0.55), br, 0.05, 1, 0.5, 1); sphere(0.15, (0.6 * sx, -0.08, 0.55), pk, 0, 1, 0.5, 1)
    sphere(0.3, (0, -0.3, -0.33), mz, 0.03, 1.15, 0.6, 0.85)
    blk = mat("bk", (0.05, 0.03, 0.04))
    sphere(0.1, (0, -0.5, -0.22), blk, 0, 1.3, 0.6, 0.9)
    for sx in (-1, 1):
        sphere(0.085, (0.3 * sx, -0.4, 0.08), blk, 0); sphere(0.03, (0.3 * sx + 0.03, -0.47, 0.12), mat("w", (1, 1, 1), 1), 0)
        sphere(0.1, (0.5 * sx, -0.4, -0.2), pk, 0, 1, 0.4, 0.7)
def t_paw():
    pk = mat("pk", (1, 0.55, 0.75), 0.4, (1, 0.5, 0.75))
    slab(circle(0.5, 40, 0, -0.3), pk, 0.25, 0.1)
    for a in (-55, -20, 20, 55):
        x = 0.68 * math.sin(math.radians(a)); y = 0.2 + 0.55 * math.cos(math.radians(a))
        slab(circle(0.2, 32, x, y), pk, 0.25, 0.07)
def t_bow():
    pk = mat("bw", (1, 0.3, 0.55), 0.3)
    slab([(0, 0), (0.95, 0.55), (1.0, -0.5)], pk, 0.25, 0.14); slab([(0, 0), (-0.95, 0.55), (-1.0, -0.5)], pk, 0.25, 0.14)
    sphere(0.25, (0, 0, 0), mat("kn", (1, 0.5, 0.7), 0.3), 0.05, 1, 0.8, 1)
# ---- TOXIC
def x_bubble():
    g = mat("g", (0.45, 1, 0.1), 1.5, (0.4, 1, 0.1), 0.15); sphere(0.85, (0, 0, 0), g, 0.05, olcol=(0.05, 0.15, 0.02))
    sphere(0.2, (-0.35, -0.75, 0.38), mat("hl", (1, 1, 1), 3), 0, 1, 0.4, 0.7)
    sphere(0.09, (0.3, -0.8, -0.35), mat("hl2", (1, 1, 1), 2), 0)
def x_trefoil():
    y = mat("y", (1, 0.85, 0.05), 0.8); k = mat("k", (0.05, 0.05, 0.03))
    slab(circle(1.0, 64), y, 0.18, 0.06, 0.05)
    for i in range(3):
        a0 = math.radians(90 + 120 * i - 30); a1 = math.radians(90 + 120 * i + 30)
        pts = [(0.25 * math.cos(a0 + (a1 - a0) * j / 10), 0.25 * math.sin(a0 + (a1 - a0) * j / 10)) for j in range(11)]
        pts += [(0.85 * math.cos(a1 - (a1 - a0) * j / 10), 0.85 * math.sin(a1 - (a1 - a0) * j / 10)) for j in range(11)]
        slab(pts, k, 0.1, 0.02, 0, (0, -0.12, 0))
    slab(circle(0.16, 32), k, 0.1, 0.02, 0, (0, -0.12, 0))
def x_drip():
    pts = []
    for i in range(48):
        t = i / 48 * 2 * math.pi; x = 0.6 * math.sin(t) * (1 - 0.0); y = -0.3 - 0.6 * math.cos(t)
        if y > -0.3: x *= max(0, 1 - (y + 0.3) / 1.4) ** 1.2; y = -0.3 + (y + 0.3) * 2.2
        pts.append((x, y - 0.05))
    slab(pts, mat("d", (0.4, 1, 0.15), 1.6, (0.35, 1, 0.1), 0.15), 0.5, 0.22, 0.05, olcol=(0.05, 0.15, 0.02))
    sphere(0.13, (-0.22, -0.4, -0.45), mat("hl", (1, 1, 1), 3), 0, 0.7, 0.4, 1.2)
def x_orange():
    o = mat("o", (1, 0.5, 0.05), 1.3, (1, 0.45, 0.02), 0.15); sphere(0.7, (0, 0, 0), o, 0.05, olcol=(0.2, 0.08, 0.02))
    sphere(0.17, (-0.28, -0.62, 0.3), mat("hl", (1, 1, 1), 3), 0, 1, 0.4, 0.7)
# ---- SAKURA
def petal_pts(s=1):
    p = []
    for i in range(41):
        t = i / 40 * math.pi; x = 0.55 * math.sin(t) * s; y = (-1 + 2 * (1 - math.cos(t)) / 2) * s
        p.append((x, y))
    p = [(x, y) for x, y in p]
    right = p; left = [(-x, y) for x, y in reversed(p)]
    pts = right + left
    # вырез на кончике
    out = []
    for x, y in pts:
        if y > 0.75 * s and abs(x) < 0.18 * s: y -= (0.18 * s - abs(x)) * 1.2
        out.append((x, y))
    return out
def s_petal(): slab(petal_pts(1.05), mat("p", (1, 0.68, 0.82), 0.45, (1, 0.6, 0.8)), 0.12, 0.08, 0.05, olcol=(0.45, 0.15, 0.3))
def s_blossom():
    m = mat("p", (1, 0.7, 0.84), 0.4, (1, 0.6, 0.8))
    for i in range(5):
        o = slab([(x * 0.85, y * 0.48 + 0.52) for x, y in petal_pts(1)], m, 0.1, 0.06, 0.04, olcol=(0.45, 0.15, 0.3))
        o.rotation_euler = (0, math.radians(72 * i), 0)
    sphere(0.2, (0, -0.1, 0), mat("c", (1, 0.9, 0.3), 1.2), 0.03, 1, 0.6, 1)
def s_petal2():
    o = slab(petal_pts(0.95), mat("p2", (1, 0.85, 0.92), 0.4, (1, 0.75, 0.88)), 0.12, 0.08, 0.05, olcol=(0.45, 0.15, 0.3))
    o.rotation_euler = (math.radians(35), math.radians(40), 0)
def s_bud():
    m = mat("p3", (1, 0.45, 0.7), 0.4)
    for i in range(5):
        o = slab([(x * 0.55, y * 0.3 + 0.32) for x, y in petal_pts(1)], m, 0.08, 0.05, 0.035, olcol=(0.45, 0.15, 0.3))
        o.rotation_euler = (0, math.radians(72 * i + 36), 0)
    sphere(0.12, (0, -0.1, 0), mat("c", (1, 0.85, 0.3), 1.2), 0.02, 1, 0.6, 1)
    o = slab([(x * 0.4 + 0.7, y * 0.25 - 0.7) for x, y in petal_pts(1)], mat("lf", (0.35, 0.75, 0.3)), 0.06, 0.04, 0.03, olcol=(0.1, 0.25, 0.08))
# ---- JINGLE
def j_bell():
    g = mat("g", (1, 0.72, 0.15), 0.4, rough=0.25)
    sphere(0.78, (0, 0, -0.05), g, 0.05, olcol=(0.3, 0.15, 0.02))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.62, minor_radius=0.06, location=(0, 0, -0.05)); t = bpy.context.object; t.rotation_euler = (math.pi / 2, 0, 0); t.location.y = -0.55
    t.data.materials.append(mat("rb", (0.5, 0.3, 0.05))); t.scale = (1, 1, 0.15)
    slab([(-0.08, -0.05), (0.08, -0.05), (0.08, -0.5), (-0.08, -0.5)], mat("sl", (0.15, 0.08, 0.02)), 0.1, 0.03, 0, (0, -0.8, -0.1))
    sphere(0.13, (0, -0.75, -0.6), mat("sl2", (0.15, 0.08, 0.02)), 0, 1, 0.4, 1)
    sphere(0.14, (0, 0, 0.82), g, 0.04, 1, 0.6, 1)
    sphere(0.16, (-0.32, -0.65, 0.3), mat("hl", (1, 1, 0.9), 3), 0, 1, 0.4, 0.7)
def j_holly():
    gm = mat("hl", (0.15, 0.6, 0.2), 0.2)
    def leaf(rot):
        pts = []
        for i in range(25):
            t = i / 24; x = 1.0 * t; w = 0.32 * math.sin(math.pi * t) + 0.06 * math.sin(math.pi * t * 6) ** 2 * (1 if t < 0.95 else 0)
            pts.append((x, w))
        pts += [(x, -y) for x, y in reversed(pts[1:-1])]
        o = slab(pts, gm, 0.1, 0.05, 0.045, olcol=(0.03, 0.15, 0.05)); o.rotation_euler = (0, math.radians(rot), 0)
    leaf(-150); leaf(-30)
    r = mat("bry", (0.95, 0.08, 0.1), 0.6, rough=0.2)
    for x, z in ((-0.17, -0.1), (0.17, -0.1), (0, 0.15)):
        sphere(0.22, (x, -0.25, z), r, 0.04, olcol=(0.3, 0.02, 0.03)); sphere(0.05, (x - 0.07, -0.45, z + 0.08), mat("w", (1, 1, 1), 2), 0)
def j_cane():
    pts = []
    path = [(0.15, -0.95 + i * 0.1) for i in range(13)]
    for i in range(1, 13):
        a = math.pi * i / 12; path.append((0.15 - 0.4 + 0.4 * math.cos(a), 0.25 + 0.4 * math.sin(a) + 0.0))
    path = [(x + 0.12, y + 0.08) for x, y in path]
    cur = bpy.data.curves.new("c", "CURVE"); cur.dimensions = "3D"; sp = cur.splines.new("POLY"); sp.points.add(len(path) - 1)
    for i, (x, y) in enumerate(path): sp.points[i].co = (x, 0, y, 1)
    cur.bevel_depth = 0.14; cur.bevel_resolution = 6
    o = bpy.data.objects.new("cane", cur); bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.new("cc"); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.25
    tc = nt.nodes.new("ShaderNodeTexCoord"); wv = nt.nodes.new("ShaderNodeTexWave"); wv.inputs["Scale"].default_value = 3.2; wv.wave_type = "BANDS"; wv.bands_direction = "DIAGONAL"
    nt.links.new(tc.outputs["Object"], wv.inputs["Vector"]); rp = nt.nodes.new("ShaderNodeValToRGB"); rp.color_ramp.interpolation = "CONSTANT"
    rp.color_ramp.elements[0].color = (0.95, 0.08, 0.12, 1); rp.color_ramp.elements[1].position = 0.5; rp.color_ramp.elements[1].color = (1, 0.97, 0.95, 1)
    nt.links.new(wv.outputs["Fac"], rp.inputs[0]); nt.links.new(rp.outputs[0], b.inputs["Base Color"])
    cur.materials.append(m)
def j_star():
    slab(star_pts(1.0, 0.45), mat("st", (1, 0.82, 0.25), 1.0, (1, 0.75, 0.2), 0.25), 0.25, 0.12, 0.05, olcol=(0.35, 0.18, 0.02))
SETS = {"teddy": [t_heart, t_bear, t_paw, t_bow], "toxic": [x_bubble, x_trefoil, x_drip, x_orange],
        "sakura": [s_petal, s_blossom, s_petal2, s_bud], "jingle": [j_bell, j_holly, j_cane, j_star]}
import os
for nm, fns in [(k, v) for k, v in SETS.items() if k in os.environ.get("SETS", "teddy,toxic,sakura,jingle")]:
    for i, fn in enumerate(fns):
        reset(); setup(); fn()
        bpy.context.scene.render.filepath = f"{OUT}/{nm}_{i}.png"; bpy.ops.render.render(write_still=True)
