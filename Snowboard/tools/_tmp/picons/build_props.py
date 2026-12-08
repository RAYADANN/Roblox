# Builds stylised low-poly props for product icons (VIP crown, Revive heart + arrow, trail ribbons). Not saved.
import bpy, bmesh, math, random
from mathutils import Vector, Matrix
for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
sc=bpy.context.scene
def mat(name,col,metal=0.0,rough=0.4,em=None,ems=0.0,attr=None):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Metallic'].default_value=metal; b.inputs['Roughness'].default_value=rough
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=ems
    if attr:
        vc=m.node_tree.nodes.new('ShaderNodeVertexColor'); vc.layer_name=attr
        m.node_tree.links.new(vc.outputs['Color'],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=ems
        if col!=(1,1,1):
            b.inputs['Base Color'].default_value=(*col,1); b.inputs['Specular IOR Level'].default_value=0.0; b.inputs['Roughness'].default_value=1.0
        else: m.node_tree.links.new(vc.outputs['Color'],b.inputs['Base Color'])
    return m
def obj_from_bm(name,bm,m,mods=()):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); me.materials.append(m)
    for p in me.polygons: p.use_smooth=True
    for kind,kw in mods:
        md=o.modifiers.new(kind,kind)
        for k,v in kw.items(): setattr(md,k,v)
    return o
def bake(o):
    dg=bpy.context.evaluated_depsgraph_get(); e=o.evaluated_get(dg)
    me=bpy.data.meshes.new_from_object(e,preserve_all_data_layers=True,depsgraph=dg)
    n=o.name; mats=list(o.data.materials) if hasattr(o.data,'materials') else []
    bpy.data.objects.remove(o,do_unlink=True)
    no=bpy.data.objects.new(n,me); sc.collection.objects.link(no)
    if not me.materials:
        for m in mats: me.materials.append(m)
    return no
def ico(name,r,loc,m,sub=1,scale=(1,1,1),smooth=False):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r)
    bmesh.ops.scale(bm,vec=scale,verts=bm.verts); bmesh.ops.translate(bm,vec=Vector(loc),verts=bm.verts)
    o=obj_from_bm(name,bm,m)
    for p in o.data.polygons: p.use_smooth=smooth
    return o
# ---------- CROWN ----------
GOLD=mat('Gold',(1.0,0.66,0.12),metal=0.75,rough=0.26)
GOLD2=mat('GoldDark',(0.9,0.5,0.06),metal=0.8,rough=0.32)
VEL=mat('Velvet',(0.32,0.01,0.05),rough=0.85)
GEMS=[mat('GemR',(1,0.08,0.2),rough=0.1,em=(1,0.1,0.25),ems=0.6),mat('GemB',(0.1,0.5,1),rough=0.1,em=(0.1,0.5,1),ems=0.6),mat('GemG',(0.1,0.95,0.4),rough=0.1,em=(0.1,0.9,0.4),ems=0.6)]
K=5; SEG=40; R0=1.0; H=0.55; SP=0.8
bm=bmesh.new(); bot=[]; top=[]
for i in range(SEG):
    a=2*math.pi*i/SEG; t=(i/SEG*K)%1.0; tri=1-abs(t-0.5)*2   # 0 at valleys, 1 at peaks
    z=H+SP*(tri**1.4)
    bot.append(bm.verts.new((R0*math.cos(a),R0*math.sin(a),0))); top.append(bm.verts.new((R0*1.06*math.cos(a),R0*1.06*math.sin(a),z)))
for i in range(SEG):
    j=(i+1)%SEG; bm.faces.new((bot[i],bot[j],top[j],top[i]))
crown=obj_from_bm('Crown',bm,GOLD,[('SOLIDIFY',dict(thickness=0.13,offset=0)),('BEVEL',dict(width=0.035,segments=2,limit_method='ANGLE'))])
crown=bake(crown)
for nm,z,r in [('CrownRingB',0.02,1.0),('CrownRingT',H-0.02,1.03)]:
    bm=bmesh.new(); 
    o=bpy.data.meshes.new(nm); bpy.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=0.075,major_segments=40,minor_segments=8,location=(0,0,z))
    t=bpy.context.active_object; t.name=nm; t.data.materials.append(GOLD2)
    for p in t.data.polygons: p.use_smooth=True
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.92,segments=20,ring_count=10,location=(0,0,0.25)); cu=bpy.context.active_object; cu.name='CrownVelvet'; cu.scale=(1,1,0.75); cu.data.materials.append(VEL)
for p in cu.data.polygons: p.use_smooth=True
for k in range(K):
    a=2*math.pi*(k+0.5)/K; c,s=math.cos(a),math.sin(a)
    zt=H+SP+0.05
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.12,segments=12,ring_count=8,location=(1.06*c,1.06*s,zt)); b=bpy.context.active_object; b.name=f'CrownBall{k}'; b.data.materials.append(GOLD)
    for p in b.data.polygons: p.use_smooth=True
    g=ico(f'CrownGem{k}',0.15,(0,0,0),GEMS[k%3],sub=1,scale=(1,1,1.25))
    g.location=(1.12*c,1.12*s,H*0.5); g.rotation_euler=(0,0,a)
    # flatten gem along radial direction
    g.scale=(0.45,1,1)
    g2=ico(f'CrownGemS{k}',0.07,(1.1*c,1.1*s,H+0.32),GEMS[(k+1)%3],sub=1)
# top cross-orb
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.16,segments=14,ring_count=8,location=(0,0,1.15)); t=bpy.context.active_object; t.name='CrownOrb'; t.data.materials.append(GOLD)
ico('CrownTopGem',0.13,(0,0,1.36),GEMS[0],sub=1,scale=(1,1,1.3))
# ---------- HEART ----------
RED=mat('HeartRed',(0.62,0.012,0.05),rough=0.28)
bm=bmesh.new(); vs=[]
N=72
for i in range(N):
    t=2*math.pi*i/N
    x=16*math.sin(t)**3; y=13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t)
    vs.append(bm.verts.new((x/16,0,y/16)))
f=bm.faces.new(vs)
ext=bmesh.ops.extrude_face_region(bm,geom=[f]); 
nv=[e for e in ext['geom'] if isinstance(e,bmesh.types.BMVert)]
bmesh.ops.translate(bm,vec=(0,0.55,0),verts=nv)
bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4])
heart=obj_from_bm('Heart',bm,RED,[('BEVEL',dict(width=0.26,segments=8,limit_method='ANGLE',angle_limit=math.radians(50)))])
heart=bake(heart)
for p in heart.data.polygons: p.use_smooth=True
# ---------- CIRCULAR ARROW ----------
WM=mat('ArrowWhite',(0.92,1.0,0.95),rough=0.35,em=(0.7,1,0.85),ems=0.15)
cd=bpy.data.curves.new('ArrowRingC','CURVE'); cd.dimensions='3D'; cd.bevel_depth=0.14; cd.bevel_resolution=4; cd.use_fill_caps=True
sp=cd.splines.new('POLY'); A0=math.radians(115); A1=A0+math.radians(285); n=60
sp.points.add(n-1)
for i in range(n):
    a=A0+(A1-A0)*i/(n-1); sp.points[i].co=(math.cos(a),0,math.sin(a),1)
co=bpy.data.objects.new('ArrowRing',cd); sc.collection.objects.link(co); cd.materials.append(WM)
co.scale=(1,0.55,1)
ar=bake(co)
# arrow head: flattened cone at A1 pointing along tangent (increasing angle = CCW in XZ)
end=Vector((math.cos(A1),0,math.sin(A1))); tan=Vector((-math.sin(A1),0,math.cos(A1)))
bm=bmesh.new(); bmesh.ops.create_cone(bm,cap_ends=True,segments=4,radius1=0.4,radius2=0.0,depth=0.55)
# cone axis = Z; rotate so axis -> tan, keep flat in XZ plane
bmesh.ops.scale(bm,vec=(1,0.45,1),verts=bm.verts)
q=Vector((0,0,1)).rotation_difference(tan)
bmesh.ops.rotate(bm,cent=(0,0,0),matrix=q.to_matrix(),verts=bm.verts)
bmesh.ops.translate(bm,vec=end+tan*0.22,verts=bm.verts)
hd=obj_from_bm('ArrowHead',bm,WM,[('BEVEL',dict(width=0.05,segments=3,limit_method='ANGLE'))])
for p in hd.data.polygons: p.use_smooth=False
hd.scale=(1,1,1)
# ---------- TRAIL RIBBONS ----------
def ribbon(name,L=4.0,wmax=0.9,waves=1.3,amp=0.35,twist=0.9,cols=None,m=None,seed=0,edge=None):
    bm=bmesh.new(); n=90; rows=[]
    col_layer=bm.verts.layers.float_color.new('Col')
    for i in range(n):
        t=i/(n-1)                     # 0 = tail (left), 1 = head (board)
        x=-L+L*t; z=amp*math.sin(2*math.pi*waves*t+0.6)*(1-t*0.6)
        w=wmax*(t**0.55)*(1-0.12*math.sin(9*t))
        ph=twist*math.sin(2*math.pi*0.9*t+1.0)
        d=Vector((0,math.sin(ph),math.cos(ph)))*w/2
        p=Vector((x,0,z)); a=bm.verts.new(p+d); b=bm.verts.new(p-d)
        if cols:
            c=cols(t); a[col_layer]=(*c,1); b[col_layer]=(*c,1)
        rows.append((a,b,p,d))
    for i in range(n-1):
        a,b,_,_=rows[i]; c,d,_,_=rows[i+1]; bm.faces.new((a,c,d,b))
    o=obj_from_bm(name,bm,m)
    return o,rows
def lerpc(a,b,t): return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
NEON=mat('NeonTrail',(0,0,0),rough=0.5,attr='Col',ems=0.85)
def neoncol(t):
    # magenta tail -> cyan near board
    return lerpc((1.0,0.05,0.85),(0.0,0.95,1.0),t**0.9)
o,_=ribbon('TrailNeon',cols=neoncol,m=NEON,wmax=1.25,twist=0.6)
# thinner bright core
CORE=mat('NeonCore',(0,0,0),rough=0.5,attr='Col',ems=1.0)
def corecol(t): return lerpc((1,0.35,0.95),(0.35,1,1),t)
o2,_=ribbon('TrailNeonCore',wmax=0.16,cols=corecol,m=CORE); o2.location.y=-0.02
# ---- VOID ----
VOID=mat('VoidRibbon',(0.03,0.005,0.07),rough=0.6,attr='Col',ems=1.0)
def voidcol(t): return lerpc((0.03,0.0,0.06),(0.2,0.03,0.42),t**0.8)
ov,rows=ribbon('TrailVoid',cols=voidcol,m=VOID,wmax=1.0,amp=0.3,waves=1.1,twist=0.7)
PINK=mat('VoidPink',(0,0,0),rough=0.3,em=(1,0.2,0.62),ems=1.3)
# pink edge glints: thin strips along one edge, broken into dashes
bm=bmesh.new()
for side in (0,1):
    for i in range(10,len(rows)-2):
        if (i//6)%2==side: continue
        a0,b0,p0,d0=rows[i]; a1,b1,p1,d1=rows[i+1]
        s=1 if side==0 else -1
        e0=p0+d0*s*1.0; e1=p1+d1*s*1.0; i0=p0+d0*s*0.82; i1=p1+d1*s*0.82
        v=[bm.verts.new(x) for x in (e0,e1,i1,i0)]; bm.faces.new(v)
pk=obj_from_bm('TrailVoidPink',bm,PINK); pk.location.y=-0.02
INK=mat('VoidInk',(0.03,0.008,0.06),rough=0.95,em=(0.1,0.02,0.18),ems=0.25)
rnd=random.Random(5); smoke=[]
ov,rows=ov,rows
for k in range(16):
    t=rnd.uniform(0.02,0.8); i=int(t*(len(rows)-1)); a,b,p,d=rows[i]
    side=rnd.choice((-1,1)); off=d*side*rnd.uniform(0.6,1.4)+Vector((0,rnd.uniform(-0.2,0.2),0))
    r=0.12+0.42*(1-t)*rnd.uniform(0.6,1.0)
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=r)
    for v in bm.verts:
        nrm=v.co.normalized(); v.co+=nrm*r*0.28*math.sin(nrm.x*7+k)*math.cos(nrm.z*5+k*2)
    bmesh.ops.translate(bm,vec=p+off,verts=bm.verts)
    so=obj_from_bm(f'TVS_{k}',bm,INK); smoke.append(so.name)
# pink sparkle bits
for k in range(7):
    t=rnd.uniform(0.15,0.95); i=int(t*(len(rows)-1)); a,b,p,d=rows[i]
    ico(f'TVP_{k}',0.06+0.05*rnd.random(),p+d*rnd.choice((-1,1))*rnd.uniform(1.1,1.6)+Vector((0,-0.3,0)),PINK,sub=0)
bpy.context.view_layer.update()
print('PROPS', [o.name for o in bpy.data.objects])
