import bpy, sys, os
args = sys.argv[sys.argv.index('--')+1:]
dst = args[0]; files = args[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
for f in files:
    bpy.ops.import_scene.fbx(filepath=f)
# только меши (FX/Grip-пустышки не нужны), иерархия мешей сохраняется
for o in list(bpy.data.objects):
    if o.type != 'MESH':
        for c in o.children:
            mw = c.matrix_world.copy(); c.parent = None; c.matrix_world = mw
        bpy.data.objects.remove(o)
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.fbx(filepath=dst, use_selection=True, object_types={'MESH'},
    apply_unit_scale=True, apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE',
    use_mesh_modifiers=True, path_mode='COPY', embed_textures=False, bake_anim=False,
    use_custom_props=True, axis_forward='-Z', axis_up='Y')
print('COMBINED', dst, len([o for o in bpy.data.objects if o.type=='MESH']), [o.name for o in bpy.data.objects if o.parent is None][:50])
