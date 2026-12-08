import bpy, math, os
import numpy as np
V2 = "C:\\Projects\\Roblox\\Kart\\assets\\cases\\v2\\"
R = V2 + "renders\\"
os.makedirs(R, exist_ok=True)
NAMES = globals().get('ONLY') or ('SkillCase', 'EffectCase', 'CarCase', 'DemonicCase')
TEX = 1024
res = {}

def sel(objs):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]

def bake_case(n, a):
    objs = [a['Base'], a['Lid']]
    # shared UV atlas
    for o in objs:
        while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name='UVMap')
    sel(objs)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004, scale_to_bounds=False)
    bpy.ops.uv.pack_islands(margin=0.004, rotate=True)
    bpy.ops.object.mode_set(mode='OBJECT')
    col = bpy.data.images.new(n + '_color', TEX, TEX); ao = bpy.data.images.new(n + '_ao', TEX, TEX)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
    sc.render.bake.margin = 12
    mats = {m for o in objs for m in o.data.materials}
    def target(img):
        for m in mats:
            nt = m.node_tree; t = nt.nodes.get('BAKE') or nt.nodes.new('ShaderNodeTexImage'); t.name = 'BAKE'
            t.image = img; nt.nodes.active = t
    sel(objs)
    target(col); sc.cycles.samples = 4
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, use_clear=True)
    target(ao); sc.cycles.samples = 48
    bpy.ops.object.bake(type='AO', use_clear=True)
    c = np.empty(TEX * TEX * 4, np.float32); col.pixels.foreach_get(c); c = c.reshape(-1, 4)
    o_ = np.empty(TEX * TEX * 4, np.float32); ao.pixels.foreach_get(o_); o_ = o_.reshape(-1, 4)[:, :1]
    c[:, :3] *= (0.72 + 0.28 * np.clip(o_, 0, 1))
    c[:, 3] = 1
    col.pixels.foreach_set(c.ravel()); col.update()
    col.filepath_raw = V2 + n + '_color.png'; col.file_format = 'PNG'; col.save()
    # single baked material for Base + Lid
    bm = bpy.data.materials.new(n + '_Baked'); bm.use_nodes = True
    nt = bm.node_tree; b = nt.nodes.get('Principled BSDF'); t = nt.nodes.new('ShaderNodeTexImage'); t.image = col
    nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = 0.35; b.inputs['Coat Weight'].default_value = 0.35; b.inputs['Coat Roughness'].default_value = 0.1
    for o in objs:
        o.data.materials.clear(); o.data.materials.append(bm)
    # glow meshes: one flat material each
    for k in ('BaseGlow', 'LidGlow'):
        g = a.get(k)
        if g and len(g.data.materials) > 1:
            m0 = g.data.materials[0]; g.data.materials.clear(); g.data.materials.append(m0)
            for p in g.data.polygons: p.material_index = 0
    bpy.data.images.remove(ao)

def export_case(n, a):
    objs = [a[k] for k in ('Base', 'BaseGlow', 'Lid', 'LidGlow') if k in a]
    sel(objs)
    bpy.ops.export_scene.fbx(filepath=V2 + n + '.fbx', use_selection=True, object_types={'MESH'},
                             axis_forward='-Z', axis_up='Y', bake_space_transform=True, apply_scale_options='FBX_SCALE_UNITS',
                             mesh_smooth_type='OFF', use_triangles=True, use_mesh_modifiers=True,
                             path_mode='COPY', embed_textures=True, add_leaf_bones=False)
    bpy.ops.wm.obj_export(filepath=V2 + n + '.obj', export_selected_objects=True, forward_axis='NEGATIVE_Z', up_axis='Y',
                          export_materials=True, path_mode='COPY', export_triangulated_mesh=True)

for n in NAMES:
    clear_scene(); MATS.clear()
    for im in list(bpy.data.images): bpy.data.images.remove(im)
    a = finalize(n, chest_A(n)); a.pop('tris')
    res[n] = {k: tris(o) for k, o in a.items()}
    bake_case(n, a)
    export_case(n, a)
    bpy.ops.wm.save_as_mainfile(filepath=V2 + n + '.blend', copy=True)
    setup_render((1000, 1000))
    camera(target=(0, 0, 1.9), dist=12.5); render(R + n + '.png')
    a['Lid'].rotation_euler.x = math.radians(-105); render(R + n + '_open.png')
    a['Lid'].rotation_euler.x = 0
    bpy.data.objects.remove(bpy.context.scene.camera)
    camera(target=(0, 0, 1.9), dist=12.5, yaw=145, pitch=20); render(R + n + '_back.png')
result = res
