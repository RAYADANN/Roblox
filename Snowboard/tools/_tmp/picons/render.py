import bpy, json, sys, math, os
from mathutils import Vector, Matrix, Euler
from bpy_extras.object_utils import world_to_camera_view
args=sys.argv[sys.argv.index('--')+1:]
cfg=json.load(open(args[0]))
outdir=cfg['out']; os.makedirs(outdir,exist_ok=True)
sc=bpy.context.scene
# remove existing lights/cams from render
for o in bpy.data.objects:
    if o.type in('LIGHT','CAMERA'): o.hide_render=True
sc.render.engine='BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
sc.render.film_transparent=True
R=cfg.get('res',1024)
sc.render.resolution_x=R; sc.render.resolution_y=R; sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
try:
    sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'
except Exception as e: print(e)
sc.view_settings.exposure=cfg.get('exposure',0.0)
try: sc.eevee.taa_render_samples=64
except: pass
w=bpy.data.worlds.new('IconWorld'); w.use_nodes=True
bg=w.node_tree.nodes.get('Background'); bg.inputs[0].default_value=(0.55,0.6,0.7,1); bg.inputs[1].default_value=cfg.get('world',0.6)
sc.world=w
cam_data=bpy.data.cameras.new('IconCam'); cam_data.lens=cfg.get('lens',70)
cam=bpy.data.objects.new('IconCam',cam_data); sc.collection.objects.link(cam); sc.camera=cam
def mklight(name,typ,energy,color,size):
    d=bpy.data.lights.new(name,typ); d.energy=energy; d.color=color
    if typ=='AREA': d.size=size
    o=bpy.data.objects.new(name,d); sc.collection.objects.link(o); return o
key=mklight('IKey','AREA',1,(1,0.97,0.92),4)
rim=mklight('IRim','AREA',1,(1,1,1),3)
fill=mklight('IFill','AREA',1,(0.8,0.88,1),6)
def aim(o,target):
    d=(target-o.location); o.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
allobjs=list(bpy.data.objects)
for job in cfg['jobs']:
    names=set(job['objs'])
    sel=[o for o in allobjs if o.name in names]
    # include children
    for o in list(sel):
        for c in o.children_recursive:
            if c.type=='MESH' and c not in sel and not job.get('nochildren'): sel.append(c)
    excl=set(job.get('exclude',[]))
    sel=[o for o in sel if o.name not in excl]
    meshes=[o for o in sel if o.type=='MESH']
    for o in allobjs:
        if o.type=='MESH': o.hide_render = o not in meshes
    def walk(lc):
        yield lc
        for c in lc.children: yield from walk(c)
    need=set(c.name for o in meshes for c in o.users_collection)
    for lc in walk(bpy.context.view_layer.layer_collection):
        if lc.name in need:
            lc.exclude=False; lc.hide_viewport=False; lc.collection.hide_render=False
    for o in meshes: o.hide_set(False); o.hide_viewport=False
    bpy.context.view_layer.update()
    # bbox center world
    pts=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]
    mn=Vector((min(p.x for p in pts),min(p.y for p in pts),min(p.z for p in pts))); mx=Vector((max(p.x for p in pts),max(p.y for p in pts),max(p.z for p in pts)))
    ctr=(mn+mx)/2
    # rotation matrix from ops
    M=Matrix.Identity(3)
    for ax,deg in job.get('ops',[]):
        M=Matrix.Rotation(math.radians(deg),3,ax)@M
    M4=Matrix.Translation(ctr)@M.to_4x4()@Matrix.Translation(-ctr)
    saved={o.name:o.matrix_world.copy() for o in meshes}
    roots=[o for o in meshes if o.parent not in meshes]
    for o in roots: o.matrix_world=M4@o.matrix_world
    bpy.context.view_layer.update()
    pts=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]
    # camera along -Y looking +Y
    rad=max((p-ctr).length for p in pts)
    dist=rad*4
    cam.location=ctr+Vector((0,-dist,0)); aim(cam,ctr)
    bpy.context.view_layer.update()
    # fit: compute projected extents, then scale distance
    for it in range(4):
        bpy.context.view_layer.update()
        co=[world_to_camera_view(sc,cam,p) for p in pts]
        ext=max(max(abs(c.x-0.5),abs(c.y-0.5)) for c in co)*2
        target=job.get('fill',0.9)
        # shift camera to center the projection
        cxp=(min(c.x for c in co)+max(c.x for c in co))/2-0.5; cyp=(min(c.y for c in co)+max(c.y for c in co))/2-0.5
        dist*=ext/target
        cam.location=ctr+Vector((0,-dist,0))
        bpy.context.view_layer.update()
        co=[world_to_camera_view(sc,cam,p) for p in pts]
        cxp=(min(c.x for c in co)+max(c.x for c in co))/2-0.5; cyp=(min(c.y for c in co)+max(c.y for c in co))/2-0.5
        cam_data.shift_x=cxp; cam_data.shift_y=cyp
    s=rad
    key.location=ctr+Vector((-2.2*s,-2.5*s,2.8*s)); aim(key,ctr); key.data.energy=job.get('key',900)*s*s/9; key.data.size=2.5*s
    rim.location=ctr+Vector((2.4*s,2.6*s,1.6*s)); aim(rim,ctr); rim.data.energy=job.get('rimE',1400)*s*s/9; rim.data.color=job.get('rim',(0.6,0.8,1)); rim.data.size=2*s
    fill.location=ctr+Vector((2.5*s,-2.5*s,-0.8*s)); aim(fill,ctr); fill.data.energy=job.get('fillE',250)*s*s/9; fill.data.size=3*s
    sc.render.filepath=os.path.join(outdir,job['name']+'.png')
    bpy.ops.render.render(write_still=True)
    for o in roots: o.matrix_world=saved[o.name]
    cam_data.shift_x=0; cam_data.shift_y=0
    print('DONE',job['name'])
print('ALLDONE')
