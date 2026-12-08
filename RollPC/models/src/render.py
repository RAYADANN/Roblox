import sys, math
import bpy
from mathutils import Vector
out = sys.argv[sys.argv.index('--')+1]
mode = sys.argv[sys.argv.index('--')+2] if len(sys.argv) > sys.argv.index('--')+2 else 'lineup'
bpy.ops.wm.open_mainfile(filepath='/tmp/robot/robots_src.blend')
sc = bpy.context.scene
def mat(name, col, em=0, rough=0.38):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rough
    if em:
        b.inputs['Emission Color'].default_value = (*col, 1); b.inputs['Emission Strength'].default_value = em
    return m
BODY = mat('body', (0.80, 0.82, 0.85)); DARK = mat('dark', (0.035, 0.038, 0.045), rough=0.5)
ACC = {'A': mat('accA', (0.05, 0.32, 0.95)), 'B': mat('accB', (0.95, 0.30, 0.02))}
GLW = {'A': mat('glA', (0.2, 0.85, 1.0), em=6), 'B': mat('glB', (1.0, 0.45, 0.05), em=6)}
EYE = mat('eye', (0.3, 1.0, 0.9), em=8)
slots = ['legs','torso','head','arms','shoulders','reactor','wings','core']
combos = {
 'lineup': [{s:'A' for s in slots}, {s:'B' for s in slots},
   dict(legs='A',torso='B',head='A',arms='B',shoulders='A',reactor='B',wings='A',core='B'),
   dict(legs='B',torso='A',head='B',arms='A',shoulders='B',reactor='A',wings='B',core='A')],
 'A': [{s:'A' for s in slots}], 'B': [{s:'B' for s in slots}],
}[mode]
SP = 5.2
src = [o for o in bpy.data.objects]
for o in src: o.hide_render = True
for i, combo in enumerate(combos):
    off = Vector((i * SP, 0, 0))
    for s, st in combo.items():
        for o in bpy.data.collections[f'robot_{s}_{st}'].objects:
            d = o.copy(); sc.collection.objects.link(d); d.hide_render = False
            d.location = off
            k = o['kind']
            m = {'Body':BODY,'Dark':DARK,'Accent':ACC[st],'Glow':GLW[st],'Eyes':EYE}[k]
            d.data = o.data.copy(); d.data.materials.clear(); d.data.materials.append(m)
n = len(combos); cx = (n-1)*SP/2
# ground
bpy.ops.mesh.primitive_plane_add(size=60, location=(cx, 0, 0))
g = bpy.context.active_object; g.data.materials.append(mat('ground', (0.06, 0.065, 0.08), rough=0.6))
# camera 3/4 front (robot faces -Y)
cam = bpy.data.cameras.new('cam'); cam.lens = 50
co = bpy.data.objects.new('cam', cam); sc.collection.objects.link(co); sc.camera = co
if n > 1:
    co.location = (cx - 10.5, -19.5, 5.5); cam.lens = 40
else:
    co.location = (cx - 5.2, -7.6, 4.0)
tgt = Vector((cx, 0, 2.35)); d = tgt - co.location
co.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
def light(name, typ, loc, energy, col, size=1):
    l = bpy.data.lights.new(name, typ); l.energy = energy; l.color = col
    if typ == 'AREA': l.size = size
    o = bpy.data.objects.new(name, l); sc.collection.objects.link(o); o.location = loc
    dd = Vector((cx, 0, 2.3)) - Vector(loc); o.rotation_euler = dd.to_track_quat('-Z','Y').to_euler()
light('key', 'AREA', (cx - 8, -9, 10), 3500, (1.0, 0.93, 0.85), 6)
light('fill', 'AREA', (cx + 10, -8, 4), 900, (0.6, 0.7, 1.0), 8)
light('rim', 'AREA', (cx + 3, 9, 7), 3000, (0.6, 0.8, 1.0), 6)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.03, 0.035, 0.05, 1)
sc.render.engine = 'CYCLES'; sc.cycles.samples = 48; sc.cycles.use_denoising = True
sc.cycles.device = 'CPU'
sc.render.resolution_x = 2000 if n > 1 else 900; sc.render.resolution_y = 900 if n > 1 else 1100
sc.view_settings.view_transform = 'AgX'
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
