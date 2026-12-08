# BladeArena maps v5 prop kit. 1 unit = 1 stud. Blender Z up; origin = base centre of each prop.
import bpy, bmesh, math
from mathutils import Vector, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
def obj(name, bm):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def box(bm,c,s,bev=0.0):
    r=bmesh.ops.create_cube(bm,size=1)
    vs=r['verts']
    bmesh.ops.scale(bm,vec=Vector(s),verts=vs); bmesh.ops.translate(bm,vec=Vector(c),verts=vs)
    if bev>0:
        es=list({e for v in vs for e in v.link_edges})
        bmesh.ops.bevel(bm,geom=es,offset=bev,segments=1,affect='EDGES',profile=0.5)
    return vs
def cyl(bm,c,r,h,seg=16,axis='Z',bev=0):
    res=bmesh.ops.create_cone(bm,cap_ends=True,cap_tris=False,segments=seg,radius1=r,radius2=r,depth=h)
    vs=res['verts']
    if axis=='X': bmesh.ops.rotate(bm,verts=vs,cent=(0,0,0),matrix=Matrix.Rotation(math.pi/2,3,'Y'))
    if axis=='Y': bmesh.ops.rotate(bm,verts=vs,cent=(0,0,0),matrix=Matrix.Rotation(math.pi/2,3,'X'))
    bmesh.ops.translate(bm,vec=Vector(c),verts=vs)
    if bev>0:
        es=list({e for v in vs for e in v.link_edges if len(e.link_faces)==2 and e.calc_face_angle(0)>0.9})
        bmesh.ops.bevel(bm,geom=es,offset=bev,segments=1,affect='EDGES')
    return vs
def beam(bm,a,b,t):
    a=Vector(a);b=Vector(b);d=b-a;L=d.length
    res=bmesh.ops.create_cube(bm,size=1); vs=res['verts']
    bmesh.ops.scale(bm,vec=Vector((t,t,L)),verts=vs)
    q=Vector((0,0,1)).rotation_difference(d.normalized())
    bmesh.ops.rotate(bm,verts=vs,cent=(0,0,0),matrix=q.to_matrix())
    bmesh.ops.translate(bm,vec=(a+b)/2,verts=vs)

# --- Container 8 x 24 x 8.5 (X width, Y length, Z height), corrugated long sides
bm=bmesh.new()
W,L,H=8,24,8.5
box(bm,(0,0,H/2),(W-0.5,L-0.6,H-0.6),0.0)
# frame rails
for sx in (-1,1):
    for sz in (0.35,H-0.35):
        box(bm,(sx*(W/2-0.35),0,sz),(0.7,L,0.7),0.08)
    for sy in (-1,1):
        box(bm,(sx*(W/2-0.35),sy*(L/2-0.35),H/2),(0.7,0.7,H),0.08)
for sy in (-1,1):
    for sz in (0.35,H-0.35):
        box(bm,(0,sy*(L/2-0.35),sz),(W,0.7,0.7),0.08)
# corrugation ribs
n=int((L-1.4)/1.0)
for i in range(n):
    y=-L/2+1.2+i*1.0
    for sx in (-1,1):
        box(bm,(sx*(W/2-0.2),y,H/2),(0.3,0.5,H-1.4),0)
# door end: vertical lock bars
for x in (-2.6,-1.2,1.2,2.6):
    box(bm,(x,L/2-0.1,H/2),(0.18,0.25,H-1.4),0)
box(bm,(0,L/2-0.12,H/2),(0.1,0.2,H-1.4),0)
# roof ribs
for i in range(0,n,2):
    box(bm,(0,-L/2+1.2+i,H-0.25),(W-1.4,0.45,0.2),0)
obj('Container',bm)

# --- Crate 6x6x6: frame + inset panels + diagonal braces
bm=bmesh.new(); S=6; f=0.6
box(bm,(0,0,S/2),(S-0.6,S-0.6,S-0.6))
for a in (-1,1):
    for b in (-1,1):
        box(bm,(a*(S/2-f/2),b*(S/2-f/2),S/2),(f,f,S),0.06)
        box(bm,(a*(S/2-f/2),0,b*(S/2-f/2)+S/2),(f,S,f),0.06)
        box(bm,(0,a*(S/2-f/2),b*(S/2-f/2)+S/2),(S,f,f),0.06)
# braces on 4 sides
for ang in range(4):
    th=ang*math.pi/2
    c=Vector((math.cos(th),math.sin(th),0))*(S/2-0.15)
    t=Vector((-math.sin(th),math.cos(th),0))
    a=c+t*(S/2-f)+Vector((0,0,f)); b=c-t*(S/2-f)+Vector((0,0,S-f))
    beam(bm,a,b,0.5)
obj('Crate',bm)

# --- Pallet 6 x 6 x 0.8
bm=bmesh.new()
for i in range(5): box(bm,(-2.4+i*1.2,0,0.7),(0.9,6,0.2),0.03)
for y in (-2.6,0,2.6): box(bm,(0,y,0.3),(6,0.7,0.6),0.04)
obj('Pallet',bm)

# --- Jersey barrier 8 long (Y) x 2.4 base x 3.5 high, profile extrude
bm=bmesh.new()
prof=[(-1.2,0),(1.2,0),(1.2,0.3),(0.55,1.0),(0.38,3.5),(-0.38,3.5),(-0.55,1.0),(-1.2,0.3)]
vs0=[bm.verts.new((x,-4,z)) for x,z in prof]; vs1=[bm.verts.new((x,4,z)) for x,z in prof]
bm.faces.new(vs0[::-1]); bm.faces.new(vs1)
for i in range(len(prof)):
    j=(i+1)%len(prof); bm.faces.new((vs0[i],vs0[j],vs1[j],vs1[i]))
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
# end bevel + lift slots
obj('Jersey',bm)

# --- Cone 1.8 x 2.6
bm=bmesh.new()
box(bm,(0,0,0.1),(1.9,1.9,0.2),0.05)
r=bmesh.ops.create_cone(bm,cap_ends=True,segments=14,radius1=0.75,radius2=0.12,depth=2.4)
bmesh.ops.translate(bm,vec=(0,0,1.4),verts=r['verts'])
obj('Cone',bm)

# --- Barrel d2.4 h3.6 with rims
bm=bmesh.new()
cyl(bm,(0,0,1.8),1.15,3.6,18)
for z in (0.15,1.2,2.4,3.45): cyl(bm,(0,0,z),1.22,0.22,18)
obj('Barrel',bm)

# --- Tank body: capsule along Y, dia 8, length 22 (origin at body centre bottom = z 0)
bm=bmesh.new()
cyl(bm,(0,0,4),4,16,20,'Y')
for sy in (-1,1):
    r=bmesh.ops.create_uvsphere(bm,u_segments=20,v_segments=10,radius=4)
    vs=[v for v in r['verts']]
    bmesh.ops.scale(bm,vec=(1,0.55,1),verts=vs)
    bmesh.ops.translate(bm,vec=(0,sy*8,4),verts=vs)
for y in (-5,0,5): cyl(bm,(0,y,4),4.15,0.5,20,'Y')
box(bm,(0,0,8.2),(1.6,1.6,0.8),0.1)
obj('TankBody',bm)
# Tank stand (2 saddles + legs), body bottom sits at z=6
bm=bmesh.new()
for y in (-6,6):
    for sx in (-1,1):
        beam(bm,(sx*3.2,y,0),(sx*2.2,y,6.3),0.7)
    box(bm,(0,y,6.0),(6.4,1.0,0.7),0.05)
    box(bm,(0,y,0.2),(7.6,1.6,0.4),0.05)
beam(bm,(0,-6,1.5),(0,6,1.5),0.5)
obj('TankStand',bm)

# --- Railing 8 long (Y), 3.5 high: posts + 2 rails
bm=bmesh.new()
for y in (-3.7,0,3.7): box(bm,(0,y,1.75),(0.35,0.35,3.5),0.05)
box(bm,(0,0,3.4),(0.45,8,0.3),0.05); box(bm,(0,0,1.9),(0.25,8,0.22),0.03)
obj('Railing',bm)

# --- Lamp post 14 high with arm and head
bm=bmesh.new()
cyl(bm,(0,0,7),0.35,14,10); cyl(bm,(0,0,0.4),0.8,0.8,10)
box(bm,(0,1.6,13.6),(0.4,3.6,0.4),0.05); box(bm,(0,3.2,13.2),(1.4,2.2,0.6),0.1)
obj('Lamp',bm)
bm=bmesh.new(); box(bm,(0,3.2,12.85),(1.1,1.8,0.12)); obj('LampGlow',bm)

# --- Crane parts: leg (lattice column 3x3, 28 high) and girder (lattice beam 3x3 along Y length 40)
def lattice(bm,L,w,axis):
    pts=[(-w/2,-w/2),(w/2,-w/2),(w/2,w/2),(-w/2,w/2)]
    def P(u,a,b):
        return (a,b,u) if axis=='Z' else (a,u,b)
    for a,b in pts: beam(bm,P(0,a,b),P(L,a,b),0.4)
    k=int(L/3)
    for i in range(k):
        u0=i*L/k;u1=(i+1)*L/k
        for j in range(4):
            a0,b0=pts[j];a1,b1=pts[(j+1)%4]
            beam(bm,P(u0,a0,b0),P(u1,a1,b1),0.22)
bm=bmesh.new(); lattice(bm,28,3,'Z'); box(bm,(0,0,0.3),(4.5,4.5,0.6),0.05); obj('CraneLeg',bm)
bm=bmesh.new(); lattice(bm,40,3,'Y')
for o in bm.verts: o.co.y-=20
obj('CraneGirder',bm)
# hook block
bm=bmesh.new(); box(bm,(0,0,0),(2.6,2.6,1.6),0.15); cyl(bm,(0,0,-6),0.08,12,6)
r=bmesh.ops.create_cone(bm,cap_ends=True,segments=10,radius1=0.9,radius2=0.9,depth=0.5); bmesh.ops.translate(bm,vec=(0,0,-12.2),verts=r['verts'])
obj('CraneHook',bm)

# --- Tree (stylised): trunk + crown
bm=bmesh.new(); r=bmesh.ops.create_cone(bm,cap_ends=True,segments=8,radius1=0.7,radius2=0.45,depth=9); bmesh.ops.translate(bm,vec=(0,0,4.5),verts=r['verts']); obj('TreeTrunk',bm)
bm=bmesh.new()
for c,rad in [((0,0,11),4.2),((2.2,1,9.6),2.8),((-2,-1.2,10),3),((0.5,-2,12.6),2.6)]:
    r=bmesh.ops.create_icosphere(bm,subdivisions=2,radius=rad); bmesh.ops.translate(bm,vec=c,verts=r['verts'])
obj('TreeCrown',bm)
# --- Palm (for harbor): curved trunk + leaves
bm=bmesh.new()
for i in range(8):
    z0=i*1.6; x0=0.06*i*i
    r=bmesh.ops.create_cone(bm,cap_ends=True,segments=8,radius1=0.62-0.03*i,radius2=0.55-0.03*i,depth=1.9)
    bmesh.ops.translate(bm,vec=(x0,0,z0+0.75),verts=r['verts'])
obj('PalmTrunk',bm)
bm=bmesh.new()
for k in range(7):
    th=k*2*math.pi/7
    d=Vector((math.cos(th),math.sin(th),0))
    base=Vector((3.9,0,12.8))
    pts=[base,base+d*2.5+Vector((0,0,0.8)),base+d*5+Vector((0,0,0.2)),base+d*6.8+Vector((0,0,-1.6))]
    side=Vector((-d.y,d.x,0))
    for a,b,w in zip(pts[:-1],pts[1:],(1.0,1.1,0.6)):
        v=[bm.verts.new(a+side*w),bm.verts.new(b+side*w*0.9),bm.verts.new(b-side*w*0.9),bm.verts.new(a-side*w)]
        bm.faces.new(v)
r=bmesh.ops.create_icosphere(bm,subdivisions=1,radius=0.9); bmesh.ops.translate(bm,vec=(3.9,0,12.6),verts=r['verts'])
o=obj('PalmLeaves',bm)
# --- Market stall: counter + posts + awning (two meshes: Stall (wood) and Awning (cloth))
bm=bmesh.new()
box(bm,(0,0,1.75),(10,3,3.5),0.08)
for x in (-4.8,4.8):
    for y in (-1.3,3.6): box(bm,(x,y,4.2),(0.4,0.4,8.4),0.05)
obj('Stall',bm)
bm=bmesh.new()
# awning slanted with scallops
v=[bm.verts.new(p) for p in [(-5.4,-2.2,7.0),(5.4,-2.2,7.0),(5.4,4.4,8.8),(-5.4,4.4,8.8)]]
bm.faces.new(v)
for i in range(9):
    x=-5.4+i*1.2
    t=[bm.verts.new((x,-2.2,7.0)),bm.verts.new((x+1.2,-2.2,7.0)),bm.verts.new((x+0.6,-2.25,6.3))]
    bm.faces.new(t)
obj('Awning',bm)
# --- Boat (harbor canal): hull 6 x 16
bm=bmesh.new()
pts=[(-3,-7),(3,-7),(3,4),(1.2,7.5),(-1.2,7.5),(-3,4)]
bot=[bm.verts.new((x*0.8,y*0.95,0)) for x,y in pts]; top=[bm.verts.new((x,y,2.0 if y<6 else 2.6)) for x,y in pts]
bm.faces.new(bot[::-1]); bm.faces.new(top)
for i in range(len(pts)):
    j=(i+1)%len(pts); bm.faces.new((bot[i],bot[j],top[j],top[i]))
box(bm,(0,-4,2.0),(5,0.4,0.6)); box(bm,(0,1,2.0),(5,0.4,0.6))
obj('BoatHull',bm)
# --- Bollard
bm=bmesh.new(); cyl(bm,(0,0,0.9),0.55,1.8,10); cyl(bm,(0,0,1.8),0.75,0.35,10); obj('Bollard',bm)
# --- Vent unit (rooftop / wall AC) 4x3x3
bm=bmesh.new(); box(bm,(0,0,1.5),(4,3,3),0.12); cyl(bm,(0.6,0,3.05),1.0,0.2,14)
for i in range(5): box(bm,(-1.2,-1.55,0.6+i*0.45),(1.2,0.1,0.15))
obj('Vent',bm)

for o in bpy.data.objects:
    o.select_set(True)
    bpy.context.view_layer.objects.active=o
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
# flat shading
for o in bpy.data.objects:
    for p in o.data.polygons: p.use_smooth=False
import json
info={o.name:[round(x,2) for x in o.dimensions] for o in bpy.data.objects}
tris={o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in bpy.data.objects}
print(json.dumps(info)); print(json.dumps(tris))
bpy.ops.export_scene.fbx(filepath='/mnt/user-data/outputs/m5/MapKit_v5.fbx', use_selection=False, object_types={'MESH'}, apply_unit_scale=True, mesh_smooth_type='FACE', bake_anim=False, axis_forward='-Z', axis_up='Y')
bpy.ops.wm.save_as_mainfile(filepath='/home/claude/m5/bl/MapKit_v5.blend')
