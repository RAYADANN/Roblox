import bpy, bmesh, math, random, json
from mathutils import Vector, Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(7)
OUT="/mnt/user-data/outputs/lobby_v2"
def mkobj(name, bm):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    ob=bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob
def lathe(name, prof, seg, closed=True, rot=0.0):
    """prof: list of (r,z) going around; revolve around Z"""
    bm=bmesh.new(); rings=[]
    for i in range(seg):
        a=2*math.pi*i/seg+rot; ring=[]
        for r,z in prof:
            ring.append(bm.verts.new((r*math.cos(a), r*math.sin(a), z)))
        rings.append(ring)
    n=len(prof)
    for i in range(seg):
        A=rings[i]; B=rings[(i+1)%seg]
        for j in range(n-1 if not closed else n):
            k=(j+1)%n
            bm.faces.new((A[j],B[j],B[k],A[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mkobj(name,bm)
def bevel_obj(ob, w, segs=1, angle=40):
    m=ob.modifiers.new("b","BEVEL"); m.width=w; m.segments=segs; m.limit_method='ANGLE'; m.angle_limit=math.radians(angle)
    m.harden_normals=False
def box_bm(bm, c, s):
    r=bmesh.ops.create_cube(bm, size=1.0)
    for v in r['verts']:
        v.co=Vector((c[0]+v.co.x*s[0], c[1]+v.co.y*s[1], c[2]+v.co.z*s[2]))
    return r['verts']
info={}
# 1 Podium stone (ring), origin bottom center
prof=[(5.6,0.0),(9.0,0.0),(9.0,0.35),(8.7,0.5),(7.25,0.55),(7.25,0.95),(7.0,1.1),(5.9,1.1),(5.6,0.95)]
p=lathe("PodiumStone",prof,16,rot=math.pi/16); bevel_obj(p,0.08)
# 2 Showcase pedestal hex
prof=[(0.01,0),(3.2,0),(3.2,0.3),(2.9,0.45),(2.6,0.45),(2.4,1.6),(2.9,1.75),(2.9,2.05),(0.01,2.05)]
lathe("Pedestal",prof,8,rot=math.pi/8)
bevel_obj(bpy.data.objects["Pedestal"],0.06)
# 3 Wall panel 10w x 14h x 1.2d (front face -Y)
bm=bmesh.new(); box_bm(bm,(0,0,7),(10,1.2,14))
bm.faces.ensure_lookup_table()
front=[f for f in bm.faces if f.normal.y< -0.9][0]
r=bmesh.ops.inset_region(bm, faces=[front], thickness=0.7, depth=0)
inner=front
r2=bmesh.ops.inset_region(bm, faces=[inner], thickness=0.25, depth=-0.3)
# split inner into upper big and lower slot: simple — add second box slot later in roblox
p=mkobj("WallPanel",bm); bevel_obj(p,0.1,2)
# 4 Screen frame 16 x 10 x 1 hollow (opening 14.4 x 8.4), front -Y
bm=bmesh.new(); box_bm(bm,(0,0,5),(16,1.0,10))
bm.faces.ensure_lookup_table()
fr=[f for f in bm.faces if f.normal.y< -0.9][0]
bmesh.ops.inset_region(bm, faces=[fr], thickness=0.8, depth=0)
bmesh.ops.inset_region(bm, faces=[fr], thickness=0.15, depth=-0.6)
p=mkobj("ScreenFrame",bm); bevel_obj(p,0.08,2)
# 5 Target rings (A): front faces -Y => build lathe around Z then rotate X 90
def ringprof(r0,r1,h,b=0.25):
    return [(r0,0),(r1,0),(r1,h-b),(r1-b,h),(r0+b,h),(r0,h-b)]
T={"TargetRim":ringprof(13.0,15.0,2.6,0.4),"TargetRed":None,"TargetWhite":None,"TargetBack":[(0.01,0),(15.2,0),(15.2,0.8),(0.01,0.8)]}
def multi(name, pairs, h):
    bm=bmesh.new()
    for r0,r1 in pairs:
        seg=48
        prof=ringprof(r0,r1,h,0.18); rings=[]
        for i in range(seg):
            a=2*math.pi*i/seg; rings.append([bm.verts.new((rr*math.cos(a),rr*math.sin(a),z)) for rr,z in prof])
        n=len(prof)
        for i in range(seg):
            A=rings[i];B=rings[(i+1)%seg]
            for j in range(n): k=(j+1)%n; bm.faces.new((A[j],B[j],B[k],A[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return mkobj(name,bm)
lathe("TargetRim",ringprof(12.9,15.0,2.6,0.45),48)
multi("TargetRed",[(10.4,12.75),(5.6,7.9)],1.9)
multi("TargetWhite",[(7.95,10.35)],1.6)
multi("TargetInner",[(5.0,5.55)],2.2)
for n in ("TargetRim","TargetRed","TargetWhite","TargetInner"):
    o=bpy.data.objects[n]; o.rotation_euler=(math.radians(90),0,0)
# 6 Torii (B)
bm=bmesh.new(); L=38; nx=24
for part,(y0,y1,z0,z1) in {"top":(-1.4,1.4,1.3,2.2),"red":(-1.1,1.1,0,1.3)}.items():
    pass
def kasagi(name,y0,y1,z0,z1,L,lift):
    bm=bmesh.new(); nx=24; cols=[]
    for i in range(nx+1):
        t=i/nx; x=(t-0.5)*L; dz=lift*((2*t-1)**4)
        ext = 0.35*((2*t-1)**6)
        cols.append([bm.verts.new((x,y,z+dz+(ext if z==z1 else 0))) for y,z in ((y0,z0),(y1,z0),(y1,z1),(y0,z1))])
    for i in range(nx):
        A=cols[i];B=cols[i+1]
        for j in range(4): k=(j+1)%4; bm.faces.new((A[j],B[j],B[k],A[k]))
    bm.faces.new(cols[0][::-1]); bm.faces.new(cols[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o=mkobj(name,bm); bevel_obj(o,0.08); return o
kasagi("KasagiTop",-1.5,1.5,1.2,2.1,40,2.2)
kasagi("KasagiRed",-1.1,1.1,0.0,1.25,37,1.9)
prof=[(0.01,0),(1.45,0),(1.45,1.8),(1.3,1.9),(1.2,22),(0.01,22)]
lathe("ToriiPillar",prof,16); bevel_obj(bpy.data.objects["ToriiPillar"],0.05)
# 7 Lantern paper (ribbed) + cap
prof=[]
for i in range(13):
    t=i/12; z=t*3.2; r=0.4+1.05*math.sin(math.pi*t)**0.8
    prof.append((r,z))
prof=[(0.01,0)]+prof[1:-1]+[(0.01,3.2)]
o=lathe("LanternPaper",prof,16,closed=False)
# rib: scale alternate verts slightly
me=o.data
for v in me.vertices:
    a=math.atan2(v.co.y,v.co.x); k=1.0+0.05*math.cos(16*a)
    v.co.x*=k; v.co.y*=k
prof=[(0.01,0),(0.75,0),(0.75,0.35),(0.55,0.45),(0.01,0.45)]
lathe("LanternCap",prof,12); bevel_obj(bpy.data.objects["LanternCap"],0.04)
# 8 Sakura trunk via skin modifier
bm=bmesh.new()
def chain(pts):
    vs=[bm.verts.new(p) for p in pts]
    for a,b in zip(vs,vs[1:]): bm.edges.new((a,b))
    return vs
base=chain([(0,0,0),(0.4,0,2.5),(0.2,0.2,5),(0.9,0.1,7.5)])
b1=[bm.verts.new(p) for p in [(2.6,0.4,9.3),(4.6,1.0,10.3)]]; bm.edges.new((base[-1],b1[0])); bm.edges.new((b1[0],b1[1]))
b2=[bm.verts.new(p) for p in [(-1.2,-0.5,9.6),(-3.0,-1.2,10.6)]]; bm.edges.new((base[-1],b2[0])); bm.edges.new((b2[0],b2[1]))
b3=[bm.verts.new(p) for p in [(0.8,1.6,10.0),(0.5,3.2,11.2)]]; bm.edges.new((base[2],b3[0])); bm.edges.new((b3[0],b3[1]))
o=mkobj("SakuraTrunk",bm)
sk=o.modifiers.new("s","SKIN")
radii={0:1.0,1:0.75,2:0.62,3:0.5}
for i,v in enumerate(o.data.skin_vertices[0].data):
    r=[1.0,0.75,0.62,0.5,0.35,0.18,0.32,0.16,0.3,0.15][i] if i<10 else 0.2
    v.radius=(r,r)
o.data.skin_vertices[0].data[0].use_root=True
sub=o.modifiers.new("ss","SUBSURF"); sub.levels=1; sub.render_levels=1
# canopy blob
bm=bmesh.new()
for c,s in [((0,0,0),3.2),((3.0,0.6,0.4),2.5),((-2.8,-0.4,0.3),2.4),((0.6,2.4,0.8),2.2),((-0.8,-2.2,0.6),2.1),((1.6,-1.6,1.4),1.8),((-1.4,1.4,1.6),1.9),((0,0,2.0),2.0)]:
    r=bmesh.ops.create_icosphere(bm, subdivisions=2, radius=s)
    for v in r['verts']:
        n=v.co.normalized(); v.co=Vector(c)+v.co*(1+0.12*random.uniform(-1,1)); v.co.z*=0.8
o=mkobj("SakuraCanopy",bm)
# apply modifiers, set origin bottom center
dg=bpy.context.evaluated_depsgraph_get()
for ob in list(bpy.context.scene.objects):
    ev=ob.evaluated_get(dg); me=bpy.data.meshes.new_from_object(ev)
    ob.modifiers.clear(); old=ob.data; ob.data=me
    ob.data.transform(ob.matrix_basis); ob.matrix_basis=Matrix()
    mn=Vector((min(v.co.x for v in me.vertices),min(v.co.y for v in me.vertices),min(v.co.z for v in me.vertices)))
    mx=Vector((max(v.co.x for v in me.vertices),max(v.co.y for v in me.vertices),max(v.co.z for v in me.vertices)))
    c=Vector(((mn.x+mx.x)/2,(mn.y+mx.y)/2,(mn.z+mx.z)/2))
    me.transform(Matrix.Translation(-c))
    for p in me.polygons: p.use_smooth=False
    info[ob.name]={"size_xyz":[round(mx.x-mn.x,3),round(mx.y-mn.y,3),round(mx.z-mn.z,3)],"tris":sum(len(p.vertices)-2 for p in me.polygons)}
# smooth some
for n in ("LanternPaper","SakuraTrunk","TargetRim","TargetRed","TargetWhite","TargetInner"):
    for p in bpy.data.objects[n].data.polygons: p.use_smooth=True
bpy.ops.wm.save_as_mainfile(filepath=OUT+"/lobby_v2_kit.blend")
for o in bpy.context.scene.objects: o.select_set(True)
bpy.ops.export_scene.fbx(filepath=OUT+"/Lobby_v2_Kit.fbx", use_selection=True, object_types={'MESH'}, apply_unit_scale=True,
    apply_scale_options='FBX_SCALE_NONE', mesh_smooth_type='FACE', axis_forward='-Z', axis_up='Y')
json.dump(info,open(OUT+"/kit_info.json","w"),indent=1)
print(json.dumps(info))
