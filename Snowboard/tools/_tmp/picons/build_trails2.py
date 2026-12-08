# Trail ribbons v2: head (x=0, narrow, attaches to board tail) -> tail (x=-L, wide, dissolving). Not saved.
import bpy, bmesh, math, random
from mathutils import Vector
for o in list(bpy.data.objects): bpy.data.objects.remove(o,do_unlink=True)
sc=bpy.context.scene
def mat(name,col,rough=0.4,em=None,ems=0.0,attr=None):
    m=bpy.data.materials.new(name); m.use_nodes=True
    b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough
    if em: b.inputs['Emission Color'].default_value=(*em,1); b.inputs['Emission Strength'].default_value=ems
    if attr:
        vc=m.node_tree.nodes.new('ShaderNodeVertexColor'); vc.layer_name=attr
        m.node_tree.links.new(vc.outputs['Color'],b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value=ems
        b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Roughness'].default_value=0.6; b.inputs['Specular IOR Level'].default_value=0.2
    return m
def obj_from_bm(name,bm,m):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); me.materials.append(m)
    for p in me.polygons: p.use_smooth=True
    return o
def lerpc(a,b,t): return tuple(a[i]+(b[i]-a[i])*t for i in range(3))
L=4.2
def ribbon(name,cols,m,w0=0.5,w1=2.1,amp=0.32,waves=0.9,twist=0.75,scale=1.0):
    bm=bmesh.new(); n=110; rows=[]
    cl=bm.verts.layers.float_color.new('Col')
    for i in range(n):
        u=i/(n-1)              # 0 = head (board tail), 1 = far end
        x=-L*u
        z=amp*math.sin(2*math.pi*waves*u)*u**0.8
        w=(w0+(w1-w0)*u**1.1)*scale*(1-0.08*math.sin(8*u))
        ph=twist*math.sin(2*math.pi*0.8*u+0.9)*min(1,u*3)
        d=Vector((0,math.sin(ph),math.cos(ph)))*w/2
        p=Vector((x,0,z)); a=bm.verts.new(p+d); b=bm.verts.new(p-d)
        c=cols(u); a[cl]=(*c,1); b[cl]=(*c,1)
        rows.append((a,b,p,d))
    for i in range(n-1):
        a,b,_,_=rows[i]; c,d,_,_=rows[i+1]; bm.faces.new((a,c,d,b))
    return obj_from_bm(name,bm,m),rows
# ---- NEON: cyan at board -> magenta far ----
NEON=mat('N2',(0,0,0),attr='Col',ems=1.0)
ribbon('T2Neon',lambda u:lerpc((0.0,0.9,1.0),(1.0,0.03,0.8),max(0,min(1,(u-0.18)/0.6))),NEON,w0=0.34)
CORE=mat('N2c',(0,0,0),attr='Col',ems=1.0)
o,_=ribbon('T2NeonCore',lambda u:lerpc((0.75,1,1),(1,0.55,0.95),u),CORE,w0=0.08,w1=0.3); o.location.y=-0.03
# ---- VOID: saturated violet at board -> ink ----
VOID=mat('V2',(0,0,0),attr='Col',ems=1.0)
vo,rows=ribbon('T2Void',lambda u:lerpc((0.36,0.02,0.9),(0.035,0.0,0.07),min(1,u**0.7)),VOID,w1=1.9)
PINK=mat('V2p',(0,0,0),rough=0.3,em=(1,0.25,0.65),ems=1.4)
bm=bmesh.new()
for side in (1,-1):
    for i in range(2,len(rows)-12):
        if ((i//7)+(side>0))%2: continue
        a0,b0,p0,d0=rows[i]; a1,b1,p1,d1=rows[i+1]
        v=[bm.verts.new(x) for x in (p0+d0*side,p1+d1*side,p1+d1*side*0.84,p0+d0*side*0.84)]; bm.faces.new(v)
pk=obj_from_bm('T2VoidPink',bm,PINK); pk.location.y=-0.03
INK=mat('V2ink',(0.03,0.008,0.06),rough=0.95,em=(0.12,0.02,0.22),ems=0.3)
rnd=random.Random(11)
for k in range(18):
    u=rnd.uniform(0.25,0.98); i=int(u*(len(rows)-1)); a,b,p,d=rows[i]
    off=d*rnd.choice((-1,1))*rnd.uniform(0.3,1.1)+Vector((0,rnd.uniform(0.05,0.3),0))
    r=0.1+0.5*u*rnd.uniform(0.6,1.0)
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=2,radius=r)
    for v in bm.verts:
        nr=v.co.normalized(); v.co+=nr*r*0.28*math.sin(nr.x*7+k)*math.cos(nr.z*5+k*2)
    bmesh.ops.translate(bm,vec=p+off,verts=bm.verts)
    obj_from_bm(f'T2VS_{k}',bm,INK)
bpy.context.view_layer.update()
print('PROPS2',[o.name for o in bpy.data.objects])
