# BladeArena lobby v3 kit (RA-style hub). 1 unit = 1 stud. Blender z-up; -Y = front (toward viewer).
import bpy, bmesh, math, json, sys
from mathutils import Vector, Matrix
OUT='/root/work/lobby_v3/out/'
import os; os.makedirs(OUT,exist_ok=True)
FONT='/root/.fonts/LuckiestGuy-Regular.ttf'
bpy.ops.wm.read_factory_settings(use_empty=True)
info={}
def sel(o):
    for x in bpy.context.selected_objects: x.select_set(False)
    bpy.context.view_layer.objects.active=o; o.select_set(True)
def apply_all(o):
    sel(o)
    if o.type!='MESH':
        bpy.ops.object.convert(target='MESH')
        o=bpy.context.view_layer.objects.active
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
    return o
def bevel(o,w,seg=3,ang=40):
    m=o.modifiers.new('b','BEVEL'); m.width=w; m.segments=seg; m.limit_method='ANGLE'; m.angle_limit=math.radians(ang)
def smooth(o,ang=35):
    sel(o)
    try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(ang))
    except Exception:
        bpy.ops.object.shade_smooth(); 
    return o
def fin(o,name,ang=35):
    o=apply_all(o); o.name=name; smooth(o,ang)
    sel(o); bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
    d=o.dimensions; info[name]={'size_xyz':[round(d.x,3),round(d.y,3),round(d.z,3)],'tris':sum(len(p.vertices)-2 for p in o.data.polygons)}
    return o
def cyl(name,r,h,z=0,verts=64,bw=0.12,r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r,radius2=r2 if r2 else r,depth=h,location=(0,0,z+h/2))
    o=bpy.context.active_object; bevel(o,bw,3); return o
def box(sx,sy,sz,loc=(0,0,0),bw=0.1,seg=3):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc); o=bpy.context.active_object; o.scale=(sx,sy,sz)
    sel(o); bpy.ops.object.transform_apply(scale=True)
    if bw>0: bevel(o,bw,seg)
    return o
def join(objs):
    for o in objs: apply_all(o)
    sel(objs[0])
    for o in objs[1:]: o.select_set(True)
    bpy.ops.object.join(); return bpy.context.active_object
def text(body,size,extrude,offset=0.0,shear=0.16,bev=0.06):
    cu=bpy.data.curves.new('t','FONT'); cu.body=body; cu.font=bpy.data.fonts.load(FONT)
    cu.size=size; cu.extrude=extrude; cu.offset=offset; cu.shear=shear; cu.bevel_depth=bev; cu.bevel_resolution=2
    cu.align_x='CENTER'; cu.align_y='CENTER'; cu.resolution_u=6
    o=bpy.data.objects.new('t',cu); bpy.context.scene.collection.objects.link(o)
    o.rotation_euler=(math.radians(90),0,0)  # face -Y
    return o
X=0
def place(o):
    global X
    o.location=(X,0,0); X+=40
# --- PLAY sign: face / inner outline / outer outline
f=text('PLAY',9.0,0.55,0.0); f=fin(f,'Sign_Face')
o1=text('PLAY',9.0,0.75,0.42,bev=0.05); o1.location.y=0.35; o1=fin(o1,'Sign_Blue')
o2=text('PLAY',9.0,0.9,0.95,bev=0.08); o2.location.y=0.8; o2=fin(o2,'Sign_Red')
# remember relative y offsets (front faces): store manually
info['Sign_Face']['dy']=0; info['Sign_Blue']['dy']=0.35; info['Sign_Red']['dy']=0.8
for o in (f,o1,o2): o.location=(X,o.location.y,0)
X+=40
# --- Portal frame: rounded rect ring 22 x 18, bar 2.2, depth 2.4
def rrect(w,h,r,seg=10):
    pts=[]
    for cx,cy,a0 in ((w/2-r,h/2-r,0),(-w/2+r,h/2-r,90),(-w/2+r,-h/2+r,180),(w/2-r,-h/2+r,270)):
        for i in range(seg+1):
            a=math.radians(a0+90*i/seg); pts.append((cx+r*math.cos(a),cy+r*math.sin(a)))
    return pts
def frame(name,w,h,bar,depth,r=2.5,bw=0.25):
    bm=bmesh.new()
    outer=rrect(w,h,r); inner=rrect(w-2*bar,h-2*bar,max(r-bar*0.6,0.4))
    n=len(outer)
    vo=[bm.verts.new((x,0,y)) for x,y in outer]; vi=[bm.verts.new((x,0,y)) for x,y in inner]
    for i in range(n):
        j=(i+1)%n; bm.faces.new((vo[i],vo[j],vi[j],vi[i]))
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    s=o.modifiers.new('s','SOLIDIFY'); s.thickness=depth; s.offset=0
    bevel(o,bw,3,50)
    return o
p=frame('PortalFrame',22,18,2.2,2.4); p=fin(p,'PortalFrame',50); place(p)
sf=frame('ScreenFrame',17,11,0.9,1.0,r=1.2,bw=0.15); sf=fin(sf,'ScreenFrame',50); place(sf)
# --- Podium (stepped): base, mid, top-rim
b1=cyl('b1',11.5,0.9,0,bw=0.25); b1=fin(b1,'PodiumBase'); place(b1)
b2=cyl('b2',9.2,0.9,0,bw=0.22); b2=fin(b2,'PodiumMid'); place(b2)
# ring rim (torus-like lip) for neon
bpy.ops.mesh.primitive_torus_add(major_radius=9.3,minor_radius=0.28,major_segments=96,minor_segments=12)
t=bpy.context.active_object; t=fin(t,'PodiumRing',60); place(t)
# --- showcase pad
pd=cyl('pd',4.2,0.7,0,bw=0.2); pd=fin(pd,'Pad'); place(pd)
pd2=cyl('pd2',3.3,1.6,0,bw=0.25,r2=2.9); pd2=fin(pd2,'PadPillar'); place(pd2)
# --- gift box: body, lid, ribbon x2, bow loops
gb=box(5,5,4.2,bw=0.35); gb=fin(gb,'GiftBody'); place(gb)
gl=box(5.6,5.6,1.3,bw=0.35); gl=fin(gl,'GiftLid'); place(gl)
r1=box(1.1,5.75,5.6,bw=0.12); r2=box(5.75,1.1,5.6,bw=0.12); rr=join([r1,r2]); rr=fin(rr,'GiftRibbon'); place(rr)
bpy.ops.mesh.primitive_torus_add(major_radius=1.1,minor_radius=0.38,major_segments=32,minor_segments=10,rotation=(math.radians(90),0,math.radians(35)),location=(1.0,0,0.9))
l1=bpy.context.active_object
bpy.ops.mesh.primitive_torus_add(major_radius=1.1,minor_radius=0.38,major_segments=32,minor_segments=10,rotation=(math.radians(90),0,math.radians(-35)),location=(-1.0,0,0.9))
l2=bpy.context.active_object
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.6,location=(0,0,0.35)); k=bpy.context.active_object
bw_=join([l1,l2,k]); bw_=fin(bw_,'GiftBow',60); place(bw_)
# --- wall panel module 12w x 16h x 1.4 with inset
wp=box(12,1.4,16,bw=0.35); ins=box(9.6,1.0,13.2,loc=(0,-0.55,0.3),bw=0.3)
m=wp.modifiers.new('bo','BOOLEAN'); m.object=ins; m.operation='DIFFERENCE'
wp=apply_all(wp); bpy.data.objects.remove(ins); wp=fin(wp,'WallPanel',40); place(wp)
col=box(2.6,2.2,18,bw=0.4); col=fin(col,'Pillar'); place(col)
# trim beam for top of walls
tb=box(12.2,2.4,1.4,bw=0.35); tb=fin(tb,'TrimBeam'); place(tb)
json.dump(info,open(OUT+'kit_info.json','w'),indent=1)
bpy.ops.export_scene.fbx(filepath=OUT+'Lobby_v3_Kit.fbx',use_selection=False,apply_unit_scale=True,global_scale=1.0,axis_forward='-Z',axis_up='Y',mesh_smooth_type='FACE',object_types={'MESH'})
bpy.ops.wm.save_as_mainfile(filepath=OUT+'lobby_v3_kit.blend')
print(json.dumps(info))
