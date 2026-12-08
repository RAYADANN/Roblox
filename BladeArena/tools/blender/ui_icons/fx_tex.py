# Мягкие текстуры UI-эффектов (ui-fix3): sunburst и spark с радиальным уходом в прозрачность к краям.
import bpy, math, sys
out = sys.argv[sys.argv.index('--')+1]
def scene(res):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.device='CPU'
    sc.render.resolution_x = sc.render.resolution_y = res
    sc.render.film_transparent = True
    sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
    sc.view_settings.view_transform='Standard'
    cam = bpy.data.cameras.new('c'); cam.type='ORTHO'; cam.ortho_scale=2
    co = bpy.data.objects.new('c', cam); co.location=(0,0,5); sc.collection.objects.link(co); sc.camera=co
    bpy.ops.mesh.primitive_plane_add(size=2)
    return sc, bpy.context.active_object
def node_mat(ob, build):
    m = bpy.data.materials.new('m'); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear()
    o = nt.nodes.new('ShaderNodeOutputMaterial')
    tc = nt.nodes.new('ShaderNodeTexCoord')
    alpha = build(nt, tc.outputs['Object'])
    em = nt.nodes.new('ShaderNodeEmission'); em.inputs['Color'].default_value=(1,1,1,1)
    tr = nt.nodes.new('ShaderNodeBsdfTransparent')
    mix = nt.nodes.new('ShaderNodeMixShader')
    nt.links.new(alpha, mix.inputs[0]); nt.links.new(tr.outputs[0], mix.inputs[1]); nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], o.inputs['Surface'])
    ob.data.materials.append(m)
def M(nt, op, a, b=None, c=None, clamp=False):
    n = nt.nodes.new('ShaderNodeMath'); n.operation=op; n.use_clamp=clamp
    for i,v in enumerate((a,b,c)):
        if v is None: continue
        if isinstance(v,(int,float)): n.inputs[i].default_value=v
        else: nt.links.new(v, n.inputs[i])
    return n.outputs[0]
def polar(nt, co):
    sep = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(co, sep.inputs[0])
    x,y = sep.outputs[0], sep.outputs[1]
    r = M(nt,'SQRT', M(nt,'ADD', M(nt,'MULTIPLY',x,x), M(nt,'MULTIPLY',y,y)))
    ang = M(nt,'ARCTAN2', y, x)
    return r, ang
def smooth_fall(nt, r, r0, r1):
    # 1 при r<=r0, 0 при r>=r1, smoothstep
    n = nt.nodes.new('ShaderNodeMapRange'); n.interpolation_type='SMOOTHERSTEP'
    nt.links.new(r, n.inputs['Value']); n.inputs['From Min'].default_value=r0; n.inputs['From Max'].default_value=r1
    n.inputs['To Min'].default_value=1; n.inputs['To Max'].default_value=0
    return n.outputs[0]
# --- sunburst: 32 луча, яркость к центру, полностью прозрачен с r=0.94 (квадрат 2×2 → край = 1)
sc, ob = scene(512)
def sun(nt, co):
    r, ang = polar(nt, co)
    s = M(nt,'SINE', M(nt,'MULTIPLY', ang, 16))           # 32 луча
    ray = M(nt,'SMOOTH_MIN', M(nt,'MULTIPLY', M(nt,'ADD', s, 0.05), 6), 1, 0.3)  # мягкая кромка луча
    ray = M(nt,'MAXIMUM', ray, 0)
    core = smooth_fall(nt, r, 0.0, 0.35)                   # ядро у центра
    fall = smooth_fall(nt, r, 0.12, 0.94)                  # уход в ноль до края
    a = M(nt,'MULTIPLY', M(nt,'ADD', M(nt,'MULTIPLY', ray, 0.85), M(nt,'MULTIPLY', core, 0.35)), fall, clamp=True)
    return a
node_mat(ob, sun); sc.render.filepath = out+'/sunburst_soft.png'; bpy.ops.render.render(write_still=True)
# --- spark: 4-лучевая звезда, лучи короче края, мягкое гало, ноль на краях
sc, ob = scene(256)
def spark(nt, co):
    sep = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(co, sep.inputs[0])
    ax = M(nt,'ABSOLUTE', sep.outputs[0]); ay = M(nt,'ABSOLUTE', sep.outputs[1])
    r, _ = polar(nt, co)
    # ромбовидный луч: ширина сужается к концу (длина 0.9)
    def beam(a, b):  # вдоль a, поперёк b
        w = M(nt,'MULTIPLY', M(nt,'MAXIMUM', M(nt,'SUBTRACT', 1, M(nt,'DIVIDE', a, 0.9)), 0), 0.16)
        return smooth_fall(nt, M(nt,'SUBTRACT', b, w), -0.015, 0.03)
    star = M(nt,'MAXIMUM', beam(ax, ay), beam(ay, ax))
    halo = M(nt,'MULTIPLY', smooth_fall(nt, r, 0.0, 0.55), 0.55)
    a = M(nt,'MULTIPLY', M(nt,'MAXIMUM', star, halo), smooth_fall(nt, r, 0.6, 0.97), clamp=True)
    return a
node_mat(ob, spark); sc.render.filepath = out+'/spark_soft.png'; bpy.ops.render.render(write_still=True)
