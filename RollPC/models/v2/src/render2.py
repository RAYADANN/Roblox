import sys, math, bpy
from mathutils import Vector
argv = sys.argv[sys.argv.index('--') + 1:]
out, mode = argv[0], argv[1]
view = argv[2] if len(argv) > 2 else 'front'
samples = int(argv[3]) if len(argv) > 3 else 40
bpy.ops.wm.open_mainfile(filepath='/tmp/r2/src.blend')
sc = bpy.context.scene
def mat(name, col, em=0, rough=0.38, metal=0.0, coat=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*col, 1); b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    if coat: b.inputs['Coat Weight'].default_value = coat
    if em:
        b.inputs['Emission Color'].default_value = (*col, 1); b.inputs['Emission Strength'].default_value = em
    return m
BODY = mat('body', (0.56, 0.58, 0.61), rough=0.36, coat=0.25)
DARK = mat('dark', (0.040, 0.043, 0.050), rough=0.42, metal=0.5)
ACC = {'A': mat('accA', (0.04, 0.22, 0.80), rough=0.3, coat=0.3), 'B': mat('accB', (0.95, 0.30, 0.02), rough=0.3, coat=0.3)}
GLW = {'A': mat('glA', (0.15, 0.80, 1.0), em=4.5), 'B': mat('glB', (1.0, 0.42, 0.05), em=4.5)}
slots = ['legs', 'torso', 'head', 'arms', 'shoulders', 'reactor', 'wings', 'core']
MIX1 = dict(legs='A', torso='B', head='A', arms='B', shoulders='A', reactor='B', wings='A', core='B')
MIX2 = dict(legs='B', torso='A', head='B', arms='A', shoulders='B', reactor='A', wings='B', core='A')
ALLA = {s: 'A' for s in slots}; ALLB = {s: 'B' for s in slots}
if mode == 'lineup': combos = [ALLA, ALLB, MIX1, MIX2]
elif mode in ('A', 'B'): combos = [ALLA if mode == 'A' else ALLB]
elif mode == 'mix1': combos = [MIX1]
elif mode == 'mix2': combos = [MIX2]
elif mode.startswith('part:'):
    s = mode.split(':')[1]; combos = [{s: 'A'}, {s: 'B'}]
for o in list(bpy.data.objects): o.hide_render = True
SP = 4.6 if mode != 'lineup' else 4.4
if mode.startswith('part:'): SP = 2.6 if s not in ('wings', 'shoulders', 'arms') else 4.0
mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
for i, combo in enumerate(combos):
    off = Vector((i * SP, 0, 0))
    for s_, st in combo.items():
        for o in bpy.data.collections[f'robot_{s_}_{st}'].objects:
            d = o.copy(); d.data = o.data.copy(); sc.collection.objects.link(d); d.hide_render = False
            d.location = off
            k = o['kind']
            m = {'Body': BODY, 'Dark': DARK, 'Accent': ACC[st], 'Glow': GLW[st], 'Eyes': GLW[st]}[k]
            d.data.materials.clear(); d.data.materials.append(m)
            for v in d.data.vertices:
                w = v.co + off
                mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
cen = (mn + mx) / 2; size = mx - mn
bpy.ops.mesh.primitive_plane_add(size=80, location=(cen.x, 0, 0))
g = bpy.context.active_object; g.data.materials.append(mat('ground', (0.045, 0.05, 0.062), rough=0.35))
cam = bpy.data.cameras.new('cam'); co = bpy.data.objects.new('cam', cam); sc.collection.objects.link(co); sc.camera = co
back = (view == 'back')
yaw = math.radians(-32 if not back else 180 - 35)
pitch = math.radians(12 if not mode.startswith('part:') else 18)
n = len(combos)
if mode.startswith('part:'):
    cam.lens = 85; h = max(size.z, size.x / 1.5) ; dist = h * 3.9 + 1.5
    tgt = cen
    resx, resy = 1600, 1000
elif n > 1:
    cam.lens = 50; dist = 22; tgt = Vector((cen.x, 0, 2.35)); resx, resy = 2200, 1000
    yaw = math.radians(-14 if not back else 180 - 14)
else:
    cam.lens = 70; dist = 11.5; tgt = Vector((cen.x, 0, 2.45)); resx, resy = 1100, 1300
dirv = Vector((math.sin(yaw) * math.cos(pitch), -math.cos(yaw) * math.cos(pitch), math.sin(pitch)))
co.location = tgt + dirv * dist
co.rotation_euler = (tgt - co.location).to_track_quat('-Z', 'Y').to_euler()
def light(name, loc, energy, col, size=4):
    l = bpy.data.lights.new(name, 'AREA'); l.energy = energy; l.color = col; l.size = size
    o = bpy.data.objects.new(name, l); sc.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector((cen.x, 0, 2.3)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
sgn = -1 if back else 1
light('key', (cen.x - 7, -8 * sgn, 9), 3200, (1.0, 0.92, 0.82), 5)
light('fill', (cen.x + 9, -6 * sgn, 3), 700, (0.55, 0.68, 1.0), 8)
light('rim1', (cen.x + 5, 8 * sgn, 6), 3500, (0.55, 0.78, 1.0), 4)
light('rim2', (cen.x - 6, 7 * sgn, 4), 2000, (1.0, 0.7, 0.5), 4)
light('top', (cen.x, 0, 12), 900, (1, 1, 1), 6)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.022, 0.026, 0.038, 1)
sc.render.engine = 'CYCLES'; sc.cycles.samples = samples; sc.cycles.use_denoising = True; sc.cycles.device = 'CPU'
sc.cycles.max_bounces = 4
sc.render.resolution_x, sc.render.resolution_y = resx, resy
sc.view_settings.view_transform = 'AgX'
try: sc.view_settings.look = 'AgX - Punchy'
except Exception: pass
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
