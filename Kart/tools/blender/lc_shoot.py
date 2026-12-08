# render setup + shots for the current variant. needs OUT (folder) and PCT (resolution %)
import bpy
exec(compile(open(DIR + "legendary_car_render.py").read(), "render", "exec"), globals())
sc = bpy.context.scene
sc.render.resolution_percentage = PCT
sc.eevee.taa_render_samples = 16 if PCT < 100 else 96
for c, fn in SHOTS:
    sc.camera = bpy.data.objects[c]; sc.render.filepath = OUT + fn; bpy.ops.render.render(write_still=True)
