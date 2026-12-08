# ui-vote 30.11: превью карт для голосования (RA-кадр сверху 3/4). Основа — tools/maps_v5/src/render_maps.py
# (те же данные карт depot.py / proto.py / harbor.py и кит MapKit_v5.fbx). Запуск: Blender --background, exec() с MID/OUT.
import bpy, sys, math, importlib, json
from mathutils import Vector, Euler
ROOT='C:/Projects/Roblox/BladeArena'
sys.path.insert(0, ROOT+'/tools/maps_v5/src')
M=importlib.import_module(MID).build()
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=ROOT+'/assets/models/maps_v5/MapKit_v5.fbx')
KIT={o.name:o for o in bpy.data.objects if o.type=='MESH'}
for o in KIT.values(): o.hide_render=True; o.hide_viewport=True; o.location=(0,0,0); o.rotation_euler=(0,0,0)
sc=bpy.context.scene
TEX=ROOT+'/assets/textures/maps_v5/'
imgs={k:bpy.data.images.load(TEX+f) for k,f in [('panel','ProtoPanel.png'),('floor','ProtoFloor.png'),('grid','ProtoGrid.png'),('hazard','Hazard.png'),('wood','ProtoPanel.png')]}
SPT={'panel':16,'floor':16,'grid':8,'hazard':8,'wood':16}
mats={}
def srgb(c): 
    def f(u):
        u=u/255; return u/12.92 if u<=0.04045 else ((u+0.055)/1.055)**2.4
    return (f(c[0]),f(c[1]),f(c[2]),1)
def material(m,c,tr=0):
    key=(m,tuple(c),tr)
    if key in mats: return mats[key]
    mt=bpy.data.materials.new(str(key)); mt.use_nodes=True
    nt=mt.node_tree; b=nt.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value=0.6
    if m in imgs:
        tc=nt.nodes.new('ShaderNodeNewGeometry')
        mp=nt.nodes.new('ShaderNodeVectorMath'); mp.operation='SCALE'; mp.inputs['Scale'].default_value=1/SPT[m]
        nt.links.new(tc.outputs['Position'],mp.inputs[0])
        it=nt.nodes.new('ShaderNodeTexImage'); it.image=imgs[m]; it.projection='BOX'; it.projection_blend=0.05
        nt.links.new(mp.outputs[0],it.inputs['Vector'])
        mix=nt.nodes.new('ShaderNodeMix'); mix.data_type='RGBA'; mix.blend_type='MULTIPLY'; mix.inputs['Factor'].default_value=1
        nt.links.new(it.outputs['Color'],mix.inputs[6]); mix.inputs[7].default_value=srgb(c) if m!='hazard' else (1,1,1,1)
        nt.links.new(mix.outputs[2],b.inputs['Base Color'])
    else:
        b.inputs['Base Color'].default_value=srgb(c)
        if m=='neon': b.inputs['Emission Color'].default_value=srgb(c); b.inputs['Emission Strength'].default_value=4
        if m=='water': b.inputs['Roughness'].default_value=0.1; tr=max(tr,0.4)
        if m=='metal': b.inputs['Roughness'].default_value=0.45
    if tr>0:
        b.inputs['Alpha'].default_value=1-tr
    mats[key]=mt; return mt
def B(x,y,z): return Vector((x,-z,y))
def add_box(p):
    sx,sy,sz=p['x1']-p['x0'],p['y1']-p['y0'],p['z1']-p['z0']
    cx,cy,cz=(p['x0']+p['x1'])/2,(p['y0']+p['y1'])/2,(p['z0']+p['z1'])/2
    if p['t']=='cyl':
        bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=sx/2,depth=sy,location=B(cx,cy,cz))
    elif p['t']=='wedge':
        x0,x1,z0,z1,y0,y1=p['x0'],p['x1'],p['z0'],p['z1'],p['y0'],p['y1']
        up=p['up']
        def H(x,z):
            if up=='+x': return x==x1
            if up=='-x': return x==x0
            if up=='+z': return z==z1
            return z==z0
        cs=[(x0,z0),(x1,z0),(x1,z1),(x0,z1)]
        bot=[B(x,y0,z) for x,z in cs]; top=[B(x,y1 if H(x,z) else y0+0.001,z) for x,z in cs]
        import bmesh
        bm=bmesh.new(); vb=[bm.verts.new(v) for v in bot]; vt=[bm.verts.new(v) for v in top]
        bm.faces.new(vb[::-1]); bm.faces.new(vt)
        for i in range(4):
            j=(i+1)%4
            try: bm.faces.new((vb[i],vb[j],vt[j],vt[i]))
            except: pass
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
        me=bpy.data.meshes.new(p['n']); bm.to_mesh(me); bm.free()
        o=bpy.data.objects.new(p['n'],me); sc.collection.objects.link(o)
        o.data.materials.append(material(p['m'],p['c'],p.get('tr',0))); return
    else:
        bpy.ops.mesh.primitive_cube_add(size=1,location=B(cx,cy,cz))
    o=bpy.context.object
    if p['t']!='cyl': o.scale=(sx,sz,sy)
    o.data.materials.append(material(p['m'],p['c'],p.get('tr',0)))
for p in M.parts: add_box(p)
for p in M.props:
    src=KIT.get(p['k'])
    if not src: continue
    o=src.copy(); o.data=src.data; sc.collection.objects.link(o); o.hide_render=False; o.hide_viewport=False
    o.location=B(p['x'],p['y'],p['z']); o.rotation_euler=(0,0,math.radians(-p['r'])); o.scale=(p['sc'],)*3
    o.data=src.data.copy(); o.data.materials.clear(); o.data.materials.append(material(p['m'] if p['m'] in ('metal','neon','fabric') else 'plain',p['c']))
    if p['k']=='Lamp':
        g=KIT['LampGlow'].copy(); g.data=KIT['LampGlow'].data.copy(); sc.collection.objects.link(g); g.hide_render=False
        g.location=o.location; g.rotation_euler=o.rotation_euler; g.data.materials.clear(); g.data.materials.append(material('neon',(255,236,190)))
# spawn markers for plan check (not rendered)
# world + sun
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes['Background']
sky=w.node_tree.nodes.new('ShaderNodeTexSky')
try: sky.sky_type='NISHITA'
except: pass
at=M.attrs; ct=at.get('ClockTime',14)
elev=math.radians(max(8,70-abs(ct-12.5)*12))
try:
    sky.sun_elevation=elev; sky.sun_rotation=math.radians(35); sky.air_density=1.0; sky.dust_density=1.5
except: pass
w.node_tree.links.new(sky.outputs[0],bg.inputs[0]); bg.inputs[1].default_value=0.22
sun=bpy.data.lights.new('sun','SUN'); sun.energy=2.0; sun.angle=math.radians(1.5)
warm=(1.0,0.93,0.82) if ct<16 else (1.0,0.82,0.66)
sun.color=warm
so=bpy.data.objects.new('sun',sun); sc.collection.objects.link(so)
so.rotation_euler=Euler((math.pi/2-elev,0,math.radians(35)),'XYZ')
sc.render.engine='CYCLES'; sc.cycles.samples=48; sc.cycles.use_denoising=True; sc.cycles.device='CPU'
sc.view_settings.view_transform='Standard'; sc.view_settings.exposure=-0.35
sc.render.resolution_x=1280; sc.render.resolution_y=720
sc.render.engine='CYCLES'; sc.cycles.samples=SAMPLES; sc.cycles.use_denoising=True; sc.cycles.device='CPU'
sc.view_settings.view_transform='Standard'; sc.view_settings.exposure=-0.2
sc.render.resolution_x=RES[0]; sc.render.resolution_y=RES[1]
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('cam',cam); sc.collection.objects.link(co); sc.camera=co
pos,look,lens=SHOT
co.location=B(*pos); d=(B(*look)-B(*pos))
co.rotation_euler=d.to_track_quat('-Z','Y').to_euler(); cam.lens=lens
sc.render.filepath=OUT
bpy.ops.render.render(write_still=True)
result={'ok':True,'kit':sorted(KIT.keys())[:40],'parts':len(M.parts),'props':len(M.props)}
