# Bakes a 1-stud tile (rounded-square stud) in Blender: tangent normal map + AO, from a high-poly stud onto a low plane.
import bpy, bmesh, numpy as np, math
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 64
R = 256
# low: unit plane with UV 0..1
bpy.ops.mesh.primitive_plane_add(size=1); low = bpy.context.active_object; low.name = 'low'
# high: base slab + rounded-square stud, bevelled
bpy.ops.mesh.primitive_cube_add(size=1); base = bpy.context.active_object
base.scale = (3, 3, 0.2); base.location = (0, 0, -0.1)
bpy.ops.mesh.primitive_cube_add(size=1); stud = bpy.context.active_object
stud.scale = (0.56, 0.56, 0.09); stud.location = (0, 0, 0.0)
bpy.ops.object.transform_apply(scale=True)
bv = stud.modifiers.new('b', 'BEVEL'); bv.width = 0.035; bv.segments = 5; bv.limit_method = 'ANGLE'
sub = stud.modifiers.new('s', 'SUBSURF'); sub.levels = 2; sub.render_levels = 2
for o in (stud,):
    for p in o.data.polygons: p.use_smooth = True
# corner radius look: bevel vertical edges more by a second cube trick -> use bevel all edges (ok)
img = bpy.data.images.new('t', R, R, float_buffer=True)
m = bpy.data.materials.new('m'); m.use_nodes = True
ti = m.node_tree.nodes.new('ShaderNodeTexImage'); ti.image = img; m.node_tree.nodes.active = ti
low.data.materials.append(m)
for o in (base, stud):
    o.data.materials.append(bpy.data.materials.new('h'))
bpy.ops.object.select_all(action='DESELECT')
base.select_set(True); stud.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
bk = sc.render.bake; bk.use_selected_to_active = True; bk.cage_extrusion = 0.2; bk.margin = 0
out = {}
bpy.ops.object.bake(type='NORMAL', normal_space='TANGENT')
a = np.empty(R * R * 4, np.float32); img.pixels.foreach_get(a); out['n'] = a.reshape(R, R, 4).copy()
sc.render.bake.use_selected_to_active = True
w = bpy.data.worlds.new('w'); sc.world = w
bpy.ops.object.bake(type='AO')
a = np.empty(R * R * 4, np.float32); img.pixels.foreach_get(a); out['ao'] = a.reshape(R, R, 4).copy()
np.savez('/home/claude/crf/out5/studtile.npz', **out)
print('ok')
