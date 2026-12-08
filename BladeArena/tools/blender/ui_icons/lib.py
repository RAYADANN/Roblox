import bpy, bmesh, math
from mathutils import Vector, Matrix, Euler

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.render.engine='CYCLES'; s.cycles.samples=48; s.cycles.use_denoising=True
    s.cycles.max_bounces=6
    s.render.resolution_x=s.render.resolution_y=512; s.render.film_transparent=True
    s.view_settings.view_transform='Standard'; s.view_settings.look='None'
    s.view_settings.exposure=0.0
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True
    bg=w.node_tree.nodes['Background']; bg.inputs[0].default_value=(0.55,0.6,0.72,1); bg.inputs[1].default_value=0.45
    root=bpy.data.objects.new('ROOT',None); s.collection.objects.link(root)
    return root

def hexc(h,a=1.0):
    h=h.lstrip('#'); r,g,b=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    f=lambda c: c/12.92 if c<=0.04045 else ((c+0.055)/1.055)**2.4
    return (f(r),f(g),f(b),a)

_mats={}
def mat(name,col,rough=0.35,metal=0.0,coat=0.4,emit=0.0,film=0.0,spec=0.5):
    m=bpy.data.materials.new(name); m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=hexc(col) if isinstance(col,str) else col
    p.inputs['Roughness'].default_value=rough; p.inputs['Metallic'].default_value=metal
    p.inputs['Coat Weight'].default_value=coat; p.inputs['Coat Roughness'].default_value=0.12
    if emit>0:
        p.inputs['Emission Color'].default_value=hexc(col) if isinstance(col,str) else col
        p.inputs['Emission Strength'].default_value=emit
    if film>0:
        p.inputs['Thin Film Thickness'].default_value=film
    return m

def ramp_mat(name, stops, rough=0.3, coat=0.5, axis='Z', scale=1.0, emit=0.0):
    """vertical gradient by object-space coordinate"""
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree
    p=nt.nodes['Principled BSDF']; p.inputs['Roughness'].default_value=rough
    p.inputs['Coat Weight'].default_value=coat; p.inputs['Coat Roughness'].default_value=0.12
    tc=nt.nodes.new('ShaderNodeTexCoord'); sep=nt.nodes.new('ShaderNodeSeparateXYZ')
    mp=nt.nodes.new('ShaderNodeMapRange'); mp.inputs[1].default_value=-scale; mp.inputs[2].default_value=scale
    cr=nt.nodes.new('ShaderNodeValToRGB')
    el=cr.color_ramp.elements
    el[0].position=stops[0][0]; el[0].color=hexc(stops[0][1])
    el[1].position=stops[-1][0]; el[1].color=hexc(stops[-1][1])
    for pos,c in stops[1:-1]:
        e=el.new(pos); e.color=hexc(c)
    nt.links.new(tc.outputs['Object'],sep.inputs[0]); nt.links.new(sep.outputs[axis],mp.inputs[0])
    nt.links.new(mp.outputs[0],cr.inputs[0]); nt.links.new(cr.outputs[0],p.inputs['Base Color'])
    if emit>0:
        nt.links.new(cr.outputs[0],p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value=emit
    return m

def link(o,root,m=None):
    if o.name not in bpy.context.scene.collection.objects:
        try: bpy.context.scene.collection.objects.link(o)
        except RuntimeError: pass
    o.parent=root
    if m is not None:
        o.data.materials.clear(); o.data.materials.append(m)
    return o

def smooth(o, angle=40):
    for p in o.data.polygons: p.use_smooth=True
    try:
        mod=o.modifiers.new('as','SMOOTH_BY_ANGLE') 
    except Exception: pass
    return o

def bevel(o,w=0.05,seg=4,limit='ANGLE'):
    b=o.modifiers.new('bv','BEVEL'); b.width=w; b.segments=seg; b.limit_method=limit
    b.harden_normals=False
    for p in o.data.polygons: p.use_smooth=True
    return o

def subsurf(o,l=2):
    s=o.modifiers.new('ss','SUBSURF'); s.levels=l; s.render_levels=l
    for p in o.data.polygons: p.use_smooth=True
    return o

def prim(kind,root,m=None,loc=(0,0,0),rot=(0,0,0),scale=(1,1,1),**kw):
    fn={'cube':bpy.ops.mesh.primitive_cube_add,'cyl':bpy.ops.mesh.primitive_cylinder_add,
        'sphere':bpy.ops.mesh.primitive_uv_sphere_add,'torus':bpy.ops.mesh.primitive_torus_add,
        'cone':bpy.ops.mesh.primitive_cone_add,'ico':bpy.ops.mesh.primitive_ico_sphere_add}[kind]
    fn(**kw); o=bpy.context.active_object
    o.location=loc; o.rotation_euler=[math.radians(a) for a in rot]; o.scale=scale
    if kind in ('sphere','torus'):
        for p in o.data.polygons: p.use_smooth=True
    return link(o,root,m)

def rbox(root,m,size,loc=(0,0,0),rot=(0,0,0),r=0.1,seg=5):
    o=prim('cube',root,m,loc=loc,rot=rot,size=1)
    o.scale=size
    bpy.context.view_layer.objects.active=o; o.select_set(True)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel(o,r,seg)
    return o

def shape(root,m,pts,depth=0.2,bev=0.04,loc=(0,0,0),rot=(90,0,0),smooth_pts=None,res=12,name='shape',scale=1.0):
    """2D poly in XY plane (x right, y up) -> extruded; default rot faces -Y camera."""
    cu=bpy.data.curves.new(name,'CURVE'); cu.dimensions='2D'; cu.fill_mode='BOTH'
    cu.extrude=depth; cu.bevel_depth=bev; cu.bevel_resolution=4; cu.resolution_u=res
    sp=cu.splines.new('BEZIER'); sp.bezier_points.add(len(pts)-1); sp.use_cyclic_u=True
    for i,p in enumerate(pts):
        bp=sp.bezier_points[i]; bp.co=(p[0]*scale,p[1]*scale,0)
        sm = smooth_pts[i] if smooth_pts else False
        t='AUTO' if sm else 'VECTOR'
        bp.handle_left_type=t; bp.handle_right_type=t
    o=bpy.data.objects.new(name,cu)
    o.location=loc; o.rotation_euler=[math.radians(a) for a in rot]
    bpy.context.scene.collection.objects.link(o); o.parent=root
    cu.materials.append(m)
    return o

def lathe(root,m,prof,loc=(0,0,0),rot=(0,0,0),steps=64,name='lathe'):
    """profile list of (r,z) -> revolve around Z"""
    me=bpy.data.meshes.new(name); bm=bmesh.new()
    vs=[bm.verts.new((r,0,z)) for r,z in prof]
    for a,b in zip(vs,vs[1:]): bm.edges.new((a,b))
    bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o.parent=root
    sc=o.modifiers.new('sc','SCREW'); sc.steps=steps; sc.render_steps=steps; sc.use_merge_vertices=True; sc.use_smooth_shade=True
    o.location=loc; o.rotation_euler=[math.radians(a) for a in rot]
    me.materials.append(m)
    return o

def boolean(o,cutter,op='DIFFERENCE'):
    b=o.modifiers.new('bo','BOOLEAN'); b.operation=op; b.object=cutter; b.solver='EXACT'
    cutter.hide_render=True; cutter.hide_viewport=True
    return o

def star4(root,size=0.25,loc=(0,0,0),name='spark'):
    m=mat('sparkw','#FFFFFF',emit=3.0,coat=0)
    k=0.18
    pts=[(0,1),(k,k),(1,0),(k,-k),(0,-1),(-k,-k),(-1,0),(-k,k)]
    return shape(root,m,pts,depth=0.01,bev=0.0,loc=loc,scale=size,name=name)

def lights(key=1300, rim=1100, fill=120, warm=True):
    s=bpy.context.scene
    def area(name,loc,energy,size,col=(1,1,1)):
        L=bpy.data.lights.new(name,'AREA'); L.energy=energy; L.size=size; L.color=col
        o=bpy.data.objects.new(name,L); s.collection.objects.link(o); o.location=loc
        d=Vector((0,0,0))-Vector(loc); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    area('key',(-4,-6,6),key,4,(1,0.97,0.92) if warm else (1,1,1))
    area('rim',(5,5,4),rim,3,(0.85,0.92,1))
    area('fill',(3,-7,-1),fill,6,(0.9,0.95,1))
    area('top',(0,0,8),180,6)

def frame_and_render(root,path,rot=(10,0,-20),fill=0.80):
    s=bpy.context.scene
    root.rotation_euler=[math.radians(a) for a in rot]
    bpy.context.view_layer.update()
    dg=bpy.context.evaluated_depsgraph_get()
    xs=[];zs=[];ys=[]
    for o in s.objects:
        if o.type not in ('MESH','CURVE','META') or o.hide_render: continue
        oe=o.evaluated_get(dg)
        try: me=oe.to_mesh()
        except Exception: continue
        mw=oe.matrix_world
        for v in me.vertices:
            w=mw@v.co; xs.append(w.x); zs.append(w.z); ys.append(w.y)
        oe.to_mesh_clear()
    cx=(min(xs)+max(xs))/2; cz=(min(zs)+max(zs))/2
    ext=max(max(xs)-min(xs),max(zs)-min(zs))
    cam=bpy.data.objects.new('cam',bpy.data.cameras.new('cam')); s.collection.objects.link(cam)
    cam.data.type='ORTHO'; cam.data.ortho_scale=ext/fill
    cam.location=(cx,min(ys)-10,cz); cam.rotation_euler=(math.radians(90),0,0); s.camera=cam
    cam.data.clip_end=100
    s.render.filepath=path
    bpy.ops.render.render(write_still=True)
