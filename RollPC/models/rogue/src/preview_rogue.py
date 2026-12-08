# python preview_rogue.py out.png yaw [fam ...]   (renders bosses + minions from out/rogue_bots.blend)
import sys, os, json, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import bpy
import numpy as np
from mathutils import Vector
import rogue
args = sys.argv[1:]
outp, yaw = args[0], float(args[1]); fams = args[2:] or rogue.ORDER
SC = 1 / 1.6
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.samples = 10; sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = (2600 if len(fams) > 2 else 1400), 1000
sc.view_settings.view_transform = 'AgX'
simg = bpy.data.images.load(os.path.join(HERE, 'data', 'stud_color.png'))
nimg = bpy.data.images.load(os.path.join(HERE, 'data', 'stud_normal.png')); nimg.colorspace_settings.name = 'Non-Color'
pal = bpy.data.images.load(os.path.join(HERE, 'out', 'rogue_palette.png'))
emi = bpy.data.images.load(os.path.join(HERE, 'out', 'rogue_emissive.png')); emi.colorspace_settings.name = 'Non-Color'
def lin(c): return (*[x ** 2.2 for x in c], 1)
def light(c, t): return tuple(x + (1 - x) * t for x in c)
cache = {}
def mat(col, glow=False):
    key = (tuple(round(c, 3) for c in col), glow)
    if key in cache: return cache[key]
    m = bpy.data.materials.new('x'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value = 0.5
    if glow:
        b.inputs['Base Color'].default_value = lin(col)
        b.inputs['Emission Color'].default_value = lin(col); b.inputs['Emission Strength'].default_value = 5
    else:
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = simg
        mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin(col)
        nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
        nt.links.new(mix.outputs[2], b.inputs['Base Color'])
        tn = nt.nodes.new('ShaderNodeTexImage'); tn.image = nimg
        nm = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(tn.outputs['Color'], nm.inputs['Color'])
        nt.links.new(nm.outputs['Normal'], b.inputs['Normal'])
    cache[key] = m; return m
def palmat(col):
    m = bpy.data.materials.new('p'); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
    t = nt.nodes.new('ShaderNodeTexImage'); t.image = pal; t.interpolation = 'Closest'
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.inputs[6].default_value = lin(col)
    nt.links.new(t.outputs['Alpha'], mix.inputs[0]); nt.links.new(t.outputs['Color'], mix.inputs[7])
    nt.links.new(mix.outputs[2], b.inputs['Base Color'])
    e = nt.nodes.new('ShaderNodeTexImage'); e.image = emi; e.interpolation = 'Closest'
    nt.links.new(mix.outputs[2], b.inputs['Emission Color'])
    mul = nt.nodes.new('ShaderNodeMath'); mul.operation = 'MULTIPLY'; mul.inputs[1].default_value = 4
    nt.links.new(e.outputs['Color'], mul.inputs[0]); nt.links.new(mul.outputs[0], b.inputs['Emission Strength'])
    b.inputs['Roughness'].default_value = 0.5
    return m
meta = json.load(open(os.path.join(HERE, 'out', 'parts.json')))
kinds = {p['name']: p for p in meta['parts']}
with bpy.data.libraries.load(os.path.join(HERE, 'out', 'rogue_bots.blend')) as (src, dst):
    dst.objects = src.objects
sel = [f for f in rogue.ORDER if f in fams]
for o in dst.objects:
    p = kinds[o.name]; fam = p['fam']
    if fam not in sel: continue
    sc.collection.objects.link(o)
    col = rogue.hexrgb(rogue.FAM[fam]); k = p['kind']
    if k == 'Palette': o.data.materials.clear(); o.data.materials.append(palmat(col))
    else:
        c = col if k == 'Body' else light(col, 0.1) if k == 'Glow' else (1, 1, 1) if k == 'Glow2' else rogue.COMMON[k]
        o.data.materials.clear(); o.data.materials.append(mat(c, k in ('Glow', 'Eyes', 'Glow2')))
    i = rogue.ORDER.index(fam); j = sel.index(fam)
    # re-layout: boss row, minion beside the boss (scaled x2 for readability is NOT applied; true scale)
    dx = (j - (len(sel) - 1) / 2) * meta['boss_sp'] - i * meta['boss_sp']
    o.location.x += dx * SC
    if p['model'] == 'minion':
        o.location.y += (meta['min_z'] - 14) * SC; o.location.z += -14 * SC; o.location.x += 12 * SC
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.5, 0.62, 0.85, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.2; L.color = (1, 0.93, 0.82); so = bpy.data.objects.new('sun', L); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(50), 0, math.radians(-30 + yaw))
bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, -18 * SC)); pl = bpy.context.active_object; pl.data.materials.append(mat((.32, .5, .36)))
cam = bpy.data.cameras.new('c'); cam.lens = 50; co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
n = len(sel); dist = (40 + 48 * n) * SC
a = math.radians(yaw); co.location = (dist * math.sin(a), -dist * math.cos(a), 6 * SC)
co.rotation_euler = (Vector((0, 0, -1 * SC)) - co.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = outp; bpy.ops.render.render(write_still=True)
