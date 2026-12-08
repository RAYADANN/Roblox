import sys, os, math
sys.path.insert(0, os.path.dirname(__file__))
import importlib, lib, design
importlib.reload(lib); importlib.reload(design)
import bpy
from lib import *
from design import robot, core

argv = sys.argv[sys.argv.index('--') + 1:]
style, what, out = argv[0], argv[1], argv[2]
samples = int(argv[3]) if len(argv) > 3 else 40
VOX = 0.1

def thicken(prims, v):
    for p in prims:
        p.size = Vector([max(d, 1.2 * v) for d in p.size])
    return prims

def place(prims, dx):
    for p in prims: p.c = p.c + Vector((dx, 0, 0))
    return prims

def build(prims, name):
    if style == 'voxel':
        j = {lib._mats['body']: mat('body_j', tuple(c * 0.9 for c in PAL['body']), 0.42, coat=0.3)}
        return voxelize(thicken(prims, VOX), VOX, jitter_mats=j, gap=0.97, bev=0.1)
    if style == 'toy':
        return build_mesh(prims, name, default_bevel=0.09, segs=4)
    return build_mesh(prims, name, default_bevel=0.035, segs=1, flat=True)

reset()
if what == 'robots':
    for rar, dx, turn in (('common', -1.95, 0), ('legend', 1.95, 0)):
        pal = palette(rar)
        prims = robot(rar, pal, style) + core(rar, pal, style)
        build(place(prims, dx), rar)
    for rar, dx in (('common', -1.95), ('legend', 1.95)):
        pl = bpy.data.lights.new('cl', 'POINT'); pl.energy = 6 if rar == 'common' else 14
        pl.color = ACC[rar]; pl.shadow_soft_size = 0.1
        po = bpy.data.objects.new('cl', pl); bpy.context.scene.collection.objects.link(po); po.location = (dx, -0.95, 3.0)
    stage(res=(1500, 1000), samples=samples, cam_loc=(4.6, -13.2, 4.0), target=(0.1, 0, 2.55), lens=42)
else:  # core close-up: display piece
    pal = palette('legend')
    pal['E'].node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 2.6
    pal['EW'].node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 6.0
    prims = core('legend', pal, style, c=(0, 0, 1.75), s=1.9, display=True)
    prims.append(P((0, 0, 0.12), (1.5, 1.5, 0.24), pal['G'], taper=(0.8, 0.8)))
    prims.append(P((0, 0, 0.26), (1.0, 1.0, 0.05), pal['E']))
    prims.append(P((0, 0, 0.3), (0.86, 0.86, 0.06), pal['G2']))
    prims.append(P((0.62, -0.62, 0.2), (0.2, 0.2, 0.2), pal['A']))
    prims.append(P((-0.62, -0.62, 0.2), (0.2, 0.2, 0.2), pal['A']))
    if style == 'voxel':
        VOX = 0.07
    build(prims, 'core')
    stage(res=(700, 1000), samples=samples, cam_loc=(3.0, -8.6, 3.2), target=(0, 0, 1.5), lens=50)
    for o in bpy.data.objects:
        if o.type == 'LIGHT': o.data.energy *= 0.55
    pl = bpy.data.lights.new('heart', 'POINT'); pl.energy = 120; pl.color = (1.0, 0.35, 0.08); pl.shadow_soft_size = 0.2
    po = bpy.data.objects.new('heart', pl); bpy.context.scene.collection.objects.link(po); po.location = (0, -0.45, 1.75)
render(out)
