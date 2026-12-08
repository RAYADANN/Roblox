import bpy, math, sys
from mathutils import Vector, Euler, Matrix
K='/root/work/lobby_v3/out/lobby_v3_kit.blend'; PV='/root/work/lobby_v3/prev/'
bpy.ops.wm.read_factory_settings(use_empty=True)
with bpy.data.libraries.load(K) as (src,dst): dst.objects=src.objects
kitobj={o.name:o for o in dst.objects}
sc=bpy.context.scene
mats={}
def mat(hexc,neon=False,tr=0.0,img=None,strength=3.0,rough=0.45):
    key=(hexc,neon,tr,img,strength)
    if key in mats: return mats[key]
    m=bpy.data.materials.new(str(key)); m.use_nodes=True
    nt=m.node_tree; b=nt.nodes['Principled BSDF']
    c=tuple(int(hexc[i:i+2],16)/255 for i in (0,2,4))
    lin=tuple((x/12.92 if x<=0.04045 else ((x+0.055)/1.055)**2.4) for x in c)+(1,)
    b.inputs['Base Color'].default_value=lin; b.inputs['Roughness'].default_value=rough
    if neon:
        b.inputs['Emission Color'].default_value=lin; b.inputs['Emission Strength'].default_value=strength
    if img:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(PV+img)
        nt.links.new(t.outputs['Color'],b.inputs['Base Color']); nt.links.new(t.outputs['Color'],b.inputs['Emission Color'])
        b.inputs['Emission Strength'].default_value=1.2
        nt.links.new(t.outputs['Alpha'],b.inputs['Alpha'])
    if tr>0: b.inputs['Alpha'].default_value=1-tr
    mats[key]=m; return m
def R2B(p): return Vector((p[0],-p[2],p[1]))
def place(o,pos,yaw=0,rx=0):
    o.location=R2B(pos)
    o.rotation_euler=Euler((math.radians(rx),0,math.radians(yaw)),'ZXY') if rx else Euler((0,0,math.radians(yaw)))
def box(size,pos,yaw,hexc,neon=False,tr=0,rx=0,shadow=True,img=None):
    bpy.ops.mesh.primitive_cube_add(size=1); o=bpy.context.active_object
    o.scale=(size[0],size[2],size[1]); place(o,pos,yaw,rx); o.data.materials.append(mat(hexc,neon,tr,img)); o.visible_shadow=shadow; return o
def cyl(d,h,pos,hexc,neon=False,img=None,shadow=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=64,radius=d/2,depth=h); o=bpy.context.active_object
    o.location=R2B(pos); o.data.materials.append(mat(hexc,neon,0,img)); o.visible_shadow=shadow; return o
def kit(name,size,pos,yaw,hexc,neon=False,rx=0,shadow=True,strength=3):
    src=kitobj[name]; o=bpy.data.objects.new(name,src.data.copy()); sc.collection.objects.link(o)
    d=src.dimensions; o.scale=(size[0]/d.x,size[2]/d.y,size[1]/d.z); place(o,pos,yaw,rx)
    o.data.materials.clear(); o.data.materials.append(mat(hexc,neon,0,None,strength)); o.visible_shadow=shadow; return o
def plane(w,h,pos,yaw,img,rx=0):
    bpy.ops.mesh.primitive_plane_add(size=1); o=bpy.context.active_object
    o.scale=(w,h,1); o.rotation_euler=(math.radians(90+rx),0,math.radians(yaw)); o.location=R2B(pos)
    # plane normal +Y after rx: faces -Y(blender)=+Z roblox when yaw 0 -> rotate 180
    o.rotation_euler.z+=math.pi
    m=mat('ffffff',False,0,img); m.blend_method='BLEND' if hasattr(m,'blend_method') else None
    o.data.materials.append(m); o.visible_shadow=False; return o
def look_yaw(frm,to):  # roblox yaw so that -Z faces target
    d=(to[0]-frm[0],to[2]-frm[2]); return math.degrees(math.atan2(-d[0],-d[1]))
R=58
cyl(122,2,(0,-1,0),'3e4963'); cyl(56,0.1,(0,0.03,0),'4a5675'); cyl(56.8,0.06,(0,0.02,0),'3ad5ff',True)
for i in range(24):
    a=(i+0.5)/24*math.tau; d=(math.sin(a),0,math.cos(a)); yaw=look_yaw((d[0]*R,0,d[2]*R),(0,0,0))
    def at(off):  # local offset (x,y,z) in wall frame looking at center
        ca,sa=math.cos(math.radians(yaw)),math.sin(math.radians(yaw))
        x=d[0]*R+off[0]*ca+off[2]*sa; z=d[2]*R-off[0]*sa+off[2]*ca
        return (x,off[1],z)
    box((15.4,30,1.2),at((0,15,1.2)),yaw,'2b3350',shadow=False)
    kit('WallPanel',(12.4,16,1.4),at((0,9.2,0.2)),yaw,'d5dce7')
    box((9.8,13,0.2),at((0,9.5,0.55)),yaw,'b9ccEB'.lower() if i%2 else 'c3ccda')
    box((15.4,0.22,0.2),at((0,17.8,-1.45)),yaw,'e0283a',True,shadow=False)
    box((15.4,1.2,1.0),at((0,0.6,-0.3)),yaw,'1c2540'); box((15.4,0.25,0.2),at((0,1.3,-0.65)),yaw,'3ad5ff',True)
    a2=(i+1)/24*math.tau; d2=(math.sin(a2)*(R-0.6),0,math.cos(a2)*(R-0.6)); y2=look_yaw(d2,(0,0,0))
    kit('Pillar',(2.6,18,2.2),(d2[0],9,d2[2]),y2,'eef2f8')
    kit('TrimBeam',(15.4,1.4,2.4),at((0,18.6,-0.2)),yaw,'5f6e8e')
    box((15.4,9,0.8),at((0,23.8,0.6)),yaw,'8c99b5',shadow=False)
    box((10.5,5.5,0.2),at((0,23.8,0.15)),yaw,'bfe9ff',True,shadow=False)
c=cyl(120,1,(0,29,0),'e3e8f0',shadow=False)
kit('PodiumRing',(44,1.2,44),(0,28.2,0),0,'ddf6ff',True,shadow=False,strength=6); kit('PodiumRing',(80,1.2,80),(0,28.3,0),0,'ddf6ff',True,shadow=False,strength=6)
kit('PodiumBase',(23,0.9,23),(0,0.45,0),0,'9aa6be'); kit('PodiumMid',(18.4,0.9,18.4),(0,1.3,0),0,'c9d1df')
cyl(17.2,0.12,(0,1.78,0),'1f3e8c')
kit('PodiumRing',(19,0.56,19),(0,1.78,0),0,'3ad5ff',True); kit('PodiumRing',(26.5,0.4,26.5),(0,0.1,0),0,'e0283a',True)
for x in (-4.2,4.2):
    box((2.2,0.12,36.5),(x,0.08,-30.75),0,'e0283a'); box((0.3,0.13,36.5),(x+(1.25 if x>0 else -1.25),0.08,-30.75),0,'ffffff')
box((6.2,0.1,36.5),(0,0.07,-30.75),0,'2a3556')
box((30,22,3),(0,11,-55.2),0,'2b3350'); box((26,0.6,7),(0,0.3,-51.5),0,'9aa6be')
kit('PortalFrame',(22,18,2.4),(0,9.6,-52),0,'eef2f8'); kit('ScreenFrame',(18.2,14.2,0.9),(0,9.6,-51.1),0,'3ad5ff',True)
box((17.8,13.8,0.3),(0,9.6,-52.2),0,'1683ff',True)
for n,dz,col in (('Sign_Red',-0.8,'e0283a'),('Sign_Blue',-0.35,'2f7cff'),('Sign_Face',0,'ffffff')):
    s={'Sign_Red':(17.75*1.4,6.6*1.4,0.8),'Sign_Blue':(16.96*1.4,5.79*1.4,0.7),'Sign_Face':(16.04*1.4,4.91*1.4,0.6)}[n]
    tz=-50.5+dz*math.cos(math.radians(12)); ty=25+dz*math.sin(math.radians(-12))*-1
    kit(n,s,(0,ty,tz),0,col,rx=-12)
# showcases
for pos,ring,logo in (((-25,0,-21),'18f08a','toxic'),((-14,0,-33),'a050ff','galaxy'),((14,0,-33),'ff8a1c','phoenix'),((25,0,-21),'ff3a55','vampire')):
    yaw=look_yaw(pos,(0,0,10))+180
    kit('PadPillar',(5.9,2.05,5.9),(pos[0],1.03,pos[2]),0,'232b45'); cyl(5.6,0.1,(pos[0],2.1,pos[2]),'0c1020')
    cyl(6.4,0.25,(pos[0],0.32,pos[2]),ring,True); cyl(8.5,0.04,(pos[0],0.05,pos[2]),ring,True)
    # stand-in blade (in game: real skin model)
    bpy.ops.mesh.primitive_cone_add(vertices=4,radius1=0.9,radius2=0,depth=7,location=R2B((pos[0],7.5,pos[2]))); b=bpy.context.active_object
    b.scale=(1,0.25,1); b.rotation_euler=(0,math.radians(18),math.radians(yaw)); b.data.materials.append(mat(ring,True,strength=2))
    bpy.ops.mesh.primitive_cube_add(size=1,location=R2B((pos[0],3.6,pos[2]))); h=bpy.context.active_object; h.scale=(0.5,0.5,1.8); h.data.materials.append(mat('2a2a33'))
    plane(8,3,(pos[0],12,pos[2]),yaw-180,'l_'+logo+'.png')
# screens
for x,img in ((-27,'b_top.png'),(27,'b_dq.png')):
    yaw=look_yaw((x,13.5,-43),(0,11,6))
    kit('ScreenFrame',(17,11,1),(x,13.5,-43),yaw,'eef2f8')
    plane(15.3,9.3,(x*0.995+(0.3 if x<0 else -0.3)*0,13.5,-42.6),yaw,img)
    box((1.2,8,1.2),(x*1.02,4.0,-43.9),yaw,'5f6e8e')
# gift
kit('Pad',(10,0.8,10),(19,0.4,-2),0,'ffc21a'); cyl(9.2,0.05,(19,0.84,-2),'ffe27a',True)
kit('GiftBody',(5,4.2,5),(19,4.2,-2),25,'ff8a1f'); kit('GiftLid',(5.6,1.3,5.6),(19,6.75,-2),25,'ff9e3d')
kit('GiftRibbon',(5.75,5.6,5.75),(19,4.9,-2),25,'ffd84a'); kit('GiftBow',(4.56,2.96,1.99),(19,8.6,-2),25,'ffd84a')
plane(9,3,(19,10.2,-2),look_yaw((19,0,-2),(0,0,18)),'l_free.png')
for ang,w,h,img in ((-118,24,6,'l_bp.png'),(0,30,6.5,'l_logo.png'),(118,24,6,'l_cases.png')):
    a=math.radians(ang); p=(math.sin(a)*56.0,23.8,math.cos(a)*56.0); plane(w,h,p,look_yaw(p,(0,23.8,0)),img)
# avatar (stand-in Roblox blocky) on podium, facing -Z
def avatar(x,z,yaw,shirt):
    parts=[((2,2,1),(0,4.5,0),shirt),((1,2,1),(-1.5,4.5,0),'f2c9a0'),((1,2,1),(1.5,4.5,0),'f2c9a0'),((1,2,1),(-0.5,2.5,0),'2b3f73'),((1,2,1),(0.5,2.5,0),'2b3f73'),((1.2,1.2,1.2),(0,6.1,0),'f2c9a0')]
    for s,p,c in parts:
        ca,sa=math.cos(math.radians(yaw)),math.sin(math.radians(yaw))
        box(s,(x+p[0]*ca,p[1]+1.84-1.5,z-p[0]*sa),yaw,c)
avatar(0,0.5,0,'e8e8e8')
# lights
sun=bpy.data.lights.new('sun','SUN'); sun.energy=3.2; sun.color=(1,0.96,0.9); so=bpy.data.objects.new('sun',sun); sc.collection.objects.link(so)
so.rotation_euler=(math.radians(40),math.radians(15),math.radians(-30))
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.55,0.62,0.75,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.0
for p,c,e in (((0,3,0),(0.5,0.9,1),600),((0,9,-48),(0.3,0.6,1),2500),((19,3,-2),(1,0.78,0.45),800),((0,26,0),(0.95,0.97,1),9000)):
    L=bpy.data.lights.new('p','POINT'); L.energy=e; L.color=c; L.shadow_soft_size=2; o=bpy.data.objects.new('p',L); sc.collection.objects.link(o); o.location=R2B(p)
sc.render.engine='CYCLES'; sc.cycles.samples=int(sys.argv[-2]) if len(sys.argv)>2 else 40; sc.cycles.use_denoising=True
sc.render.resolution_x=1280; sc.render.resolution_y=720
sc.view_settings.view_transform='AgX' if 'AgX' in [v.identifier for v in bpy.types.ColorManagedViewSettings.bl_rna.properties['view_transform'].enum_items] else 'Filmic'
sc.view_settings.look='None'
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); sc.collection.objects.link(co); sc.camera=co
def shot(pos,target,fov,name):
    cam.sensor_fit='VERTICAL'; cam.angle=math.radians(fov)
    co.location=R2B(pos); d=R2B(target)-co.location
    co.rotation_euler=d.to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=PV+name; bpy.ops.render.render(write_still=True)
which=sys.argv[-1]
if which in('all','game'): shot((0,10.4,15.2),(0,7.2,0),70,'r_game.png')
if which in('all','wide'): shot((34,24,34),(-2,5,-24),62,'r_wide.png')
if which in('all','portal'): shot((-14,7,-8),(2,12,-50),60,'r_portal.png')
