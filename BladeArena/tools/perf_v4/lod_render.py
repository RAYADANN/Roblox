# Рендер ножа(ей) плашмя, как плитка: python lod_render.py -- a.fbx[,b.fbx] out.png px
import bpy, sys, mathutils, os
args = sys.argv[sys.argv.index('--')+1:]
files, out, px = args[0].split(','), args[1], int(args[2])
tex = args[3] if len(args) > 3 else None
def render_one(f, outp):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=f)
    if os.environ.get('NO_OL'):
        for o in list(bpy.data.objects):
            if 'Outline' in o.name: o.hide_render = True
    for m in bpy.data.materials:
        if m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type == 'TEX_IMAGE' and n.image:
                    key = os.path.basename(n.image.filepath or n.image.name)
                    if n.image.packed_file or n.image.has_data:
                        if key not in TEX:
                            tp = '/tmp/lodtex_' + key
                            if not tp.endswith('.png'): tp += '.png'
                            try:
                                n.image.filepath_raw = tp; n.image.file_format = 'PNG'; n.image.save(); TEX[key] = tp
                            except Exception as ex:
                                print('texsave fail', ex)
                    elif key in TEX:
                        n.image = bpy.data.images.load(TEX[key])
    for m in bpy.data.materials:
        if 'Outline' in m.name:
            m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
            o = nt.nodes.new('ShaderNodeOutputMaterial'); mix = nt.nodes.new('ShaderNodeMixShader')
            g = nt.nodes.new('ShaderNodeNewGeometry'); tr = nt.nodes.new('ShaderNodeBsdfTransparent'); em = nt.nodes.new('ShaderNodeEmission')
            em.inputs[0].default_value = (0.02, 0.015, 0.04, 1)
            nt.links.new(g.outputs['Backfacing'], mix.inputs[0]); nt.links.new(em.outputs[0], mix.inputs[1]); nt.links.new(tr.outputs[0], mix.inputs[2])
            nt.links.new(mix.outputs[0], o.inputs[0])
        elif 'Glow' in m.name or 'Gem' in m.name:
            col = tuple(m.diffuse_color)
            m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
            o = nt.nodes.new('ShaderNodeOutputMaterial'); em = nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value = col; em.inputs[1].default_value = 2
            nt.links.new(em.outputs[0], o.inputs[0])
    bpy.context.view_layer.update()
    mn = mathutils.Vector((1e9,)*3); mx = -mn
    for o in bpy.data.objects:
        if o.type == 'MESH':
            for c in o.bound_box:
                w = o.matrix_world @ mathutils.Vector(c); mn = mathutils.Vector(map(min, mn, w)); mx = mathutils.Vector(map(max, mx, w))
    ctr = (mn + mx) / 2; size = mx - mn
    thin = min(range(3), key=lambda k: size[k])
    ax = [k for k in range(3) if k != thin]
    long_ax = max(ax, key=lambda k: size[k]); short_ax = min(ax, key=lambda k: size[k])
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.scene.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    d = mathutils.Vector((0,0,0)); d[thin] = 1
    up = mathutils.Vector((0,0,0)); up[short_ax] = 1
    z = d; y = mathutils.Vector((0,0,0)); y[long_ax] = 1  # камера: вверх = длинная ось (вертикальный кадр)
    x = y.cross(z)
    cam.matrix_world = mathutils.Matrix((
        (x[0], y[0], z[0], ctr[0] + d[0]*2), (x[1], y[1], z[1], ctr[1] + d[1]*2), (x[2], y[2], z[2], ctr[2] + d[2]*2), (0,0,0,1)))
    cam.data.ortho_scale = size[long_ax] * 1.06
    s = bpy.context.scene; s.camera = cam
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sun.data.energy = 3; s.collection.objects.link(sun)
    sun.rotation_euler = (0.6, 0.4, 0.3)
    w = bpy.data.worlds.new('w'); w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.08,0.09,0.13,1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.2
    s.world = w
    s.render.engine = 'CYCLES'; s.cycles.samples = 24; s.cycles.device = 'CPU'
    s.render.resolution_y = px; s.render.resolution_x = max(8, int(px * size[short_ax] / size[long_ax] * 1.0 + 0.5) + 8)
    s.render.filepath = outp
    bpy.ops.render.render(write_still=True)
TEX = {}
outs = []
for i, f in enumerate(files):
    p = out.replace('.png', f'_{i}.png'); render_one(f, p); outs.append(p)
from PIL import Image
ims = [Image.open(p) for p in outs]
W = sum(i.width for i in ims) + 10 * (len(ims) - 1); H = max(i.height for i in ims)
c = Image.new('RGB', (W, H), (40, 40, 40)); x = 0
for i in ims:
    c.paste(i, (x, 0)); x += i.width + 10
c.save(out)
