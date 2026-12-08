import bpy, math, bmesh, sys
from mathutils import Vector
OUT = sys.argv[-1]
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(name, col, emit=0.0, ecol=None):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = 0.45
    if emit:
        b.inputs["Emission Color"].default_value = (*(ecol or col), 1); b.inputs["Emission Strength"].default_value = emit
    return m
def outline(o, th=0.06):
    m = bpy.data.materials.get("OL") or mat("OL", (0.07, 0.055, 0.15))
    m.use_backface_culling = True
    o.data.materials.append(m)
    s = o.modifiers.new("ol", "SOLIDIFY"); s.thickness = th; s.offset = 1; s.use_flip_normals = True; s.material_offset = len(o.data.materials) - 1
def scene_setup():
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = sc.render.resolution_y = 256
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.5, 0.6, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam)
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 2.5; cam.location = (0, -10, 0); cam.rotation_euler = (math.pi/2, 0, 0); sc.camera = cam
    for loc, e in (((-3, -5, 4), 4.0), ((4, -3, -1), 1.5)):
        l = bpy.data.objects.new("L", bpy.data.lights.new("L", "SUN")); l.data.energy = e; sc.collection.objects.link(l)
        l.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
def pumpkin():
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=0.85)
    o = bpy.context.object
    for v in o.data.vertices:
        p = v.co; ang = math.atan2(p.y, p.x); r = 1 + 0.07 * math.cos(ang * 8)
        v.co = Vector((p.x * r * 1.12, p.y * r * 1.12, p.z * 0.85))
    bpy.ops.object.shade_smooth()
    o.data.materials.append(mat("Pump", (0.9, 0.22, 0.01)))
    outline(o, 0.05)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.11, depth=0.45, location=(0.05, 0, 0.82), rotation=(0, 0.3, 0))
    s = bpy.context.object; s.data.materials.append(mat("Stem", (0.2, 0.35, 0.08))); outline(s, 0.04)
    # лицо: светящиеся глаза-треугольники и рот
    face = mat("Face", (1, 0.6, 0.05), 2.2, (1, 0.55, 0.05))
    def tri(pts, z=-0.98):
        me = bpy.data.meshes.new("t"); bm = bmesh.new()
        vs = [bm.verts.new((x, z, y)) for x, y in pts]; bm.faces.new(vs); bm.to_mesh(me)
        ob = bpy.data.objects.new("t", me); bpy.context.scene.collection.objects.link(ob); me.materials.append(face)
    tri([(-0.5, 0.1), (-0.15, 0.1), (-0.32, 0.42)])
    tri([(0.15, 0.1), (0.5, 0.1), (0.32, 0.42)])
    mouth = [(-0.55, -0.15), (-0.35, -0.3), (-0.2, -0.2), (0, -0.35), (0.2, -0.2), (0.35, -0.3), (0.55, -0.15), (0.3, -0.5), (0, -0.55), (-0.3, -0.5)]
    tri(mouth)
def bat(up):
    pts = [(0, 0.28), (0.12, 0.42), (0.16, 0.22), (0.35, 0.3 if up else 0.12), (0.7, 0.62 if up else 0.2), (1.1, 0.7 if up else 0.05),
           (0.95, 0.35 if up else -0.2), (0.82, 0.38 if up else -0.12), (0.7, 0.15 if up else -0.38), (0.5, 0.22 if up else -0.25), (0.35, 0.0 if up else -0.42),
           (0.18, -0.12), (0.1, -0.4), (0, -0.48)]
    full = pts + [(-x, y) for x, y in reversed(pts[1:-1])]
    me = bpy.data.meshes.new("bat"); bm = bmesh.new()
    vs = [bm.verts.new((x * 1.05, 0, y * 1.05)) for x, y in full]; f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f]); 
    for v in r["geom"]:
        if isinstance(v, bmesh.types.BMVert): v.co.y += 0.12
    bm.normal_update(); bm.to_mesh(me)
    o = bpy.data.objects.new("bat", me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat("Bat", (0.09, 0.03, 0.16), 0.25, (0.35, 0.1, 0.6)))
    outline(o, 0.05)
    eye = mat("Eye", (1, 0.7, 0.1), 2.5, (1, 0.65, 0.05))
    for sx in (-1, 1):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.05, location=(0.07 * sx, -0.08, 0.05)); bpy.context.object.data.materials.append(eye)
    o.rotation_euler = (0, 0, 0)
def candy():
    bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=0.55, radius2=0.12, depth=1.5, location=(0, 0, 0))
    o = bpy.context.object; bpy.ops.object.shade_smooth()
    m = bpy.data.materials.new("CC"); m.use_nodes = True; nt = m.node_tree
    b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.35
    tc = nt.nodes.new("ShaderNodeTexCoord"); sep = nt.nodes.new("ShaderNodeSeparateXYZ"); ramp = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Object"], sep.inputs[0]); 
    mp = nt.nodes.new("ShaderNodeMapRange"); mp.inputs[1].default_value = -0.75; mp.inputs[2].default_value = 0.75
    nt.links.new(sep.outputs[2], mp.inputs[0]); nt.links.new(mp.outputs[0], ramp.inputs[0])
    e = ramp.color_ramp; e.interpolation = "CONSTANT"
    e.elements[0].color = (1, 0.75, 0.05, 1); e.elements[1].position = 0.38; e.elements[1].color = (1, 0.35, 0.02, 1)
    el = e.elements.new(0.72); el.color = (1, 0.97, 0.9, 1)
    nt.links.new(ramp.outputs[0], b.inputs["Base Color"])
    o.data.materials.append(m); outline(o, 0.05)
    o.rotation_euler = (0, 0, 0)
frames = [("pumpkin", pumpkin), ("bat_up", lambda: bat(True)), ("candy", candy), ("bat_dn", lambda: bat(False))]
for name, fn in frames:
    reset(); scene_setup(); fn()
    bpy.context.scene.render.filepath = f"{OUT}/{name}.png"
    bpy.ops.render.render(write_still=True)
