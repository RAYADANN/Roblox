import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
# Ranked emblems (UI v4 stage 8). One emblem per tier; divisions I-III share the emblem (as RA).
# Complexity grows with tier: shield -> +side blades -> +top spike -> +star points -> +crown.
T={
 'bronze':   dict(c=('#8A3E12','#D8783A','#FFB27A'), inner=('#B85A22','#F59A58'), gem=('#FFD2A8','#E08040'), lvl=0),
 'silver':   dict(c=('#5A6478','#AEB8CC','#F2F6FF'), inner=('#7A849A','#D8E0EE'), gem=('#FFFFFF','#9AA6BE'), lvl=1),
 'gold':     dict(c=('#B06A04','#FFC22A','#FFE88A'), inner=('#D88A0A','#FFD650'), gem=('#FFF4C0','#FFB000'), lvl=2),
 'platinum': dict(c=('#1E7A7A','#4ED0C8','#C8FFF8'), inner=('#2A9A96','#8AEDE4'), gem=('#F0FFFC','#4ED0C8'), lvl=3),
 'diamond':  dict(c=('#1E4AC0','#4A98FF','#CFEFFF'), inner=('#2A62D8','#8AC4FF'), gem=('#E8F8FF','#5AC8FF'), lvl=4),
 'masters':  dict(c=('#2A1E9A','#5A4AF0','#B8B0FF'), inner=('#3A2EC0','#8A80FF'), gem=('#E8E4FF','#7A6AFF'), lvl=6),
 'legendary':dict(c=('#8A061A','#E8203A','#FF8A96'), inner=('#B00C24','#FF4A5E'), gem=('#FFE0E4','#FF2A44'), lvl=5),
 'pro':      dict(c=('#0A7030','#22CC60','#A8FFB8'), inner=('#0E8A3A','#5AEA8A'), gem=('#E8FFF0','#2ED86A'), lvl=7),
}
SHIELD=[(0,1.0),(0.55,0.82),(0.92,0.9),(0.92,0.1),(0.6,-0.55),(0,-1.0),(-0.6,-0.55),(-0.92,0.1),(-0.92,0.9),(-0.55,0.82)]
def scaled(pts,s): return [(x*s,y*s) for x,y in pts]
def gemmat(name,cols,emit=0.25):
    return ramp_mat(name,[(0,cols[1]),(1,cols[0])],rough=0.12,coat=1.0,axis='Y',emit=emit)
def facet_gem(root,cols,size,loc):
    # faceted 4-sided gem (octahedron-ish) facing the camera
    me=bpy.data.meshes.new('fg'); bm=bmesh.new()
    k=0.42
    tbl=[bm.verts.new((x*size*k,-0.32*size,z*size*k)) for x,z in [(0,1),(1,0),(0,-1),(-1,0)]]
    gir=[bm.verts.new((x*size,0,z*size)) for x,z in [(0,1),(1,0),(0,-1),(-1,0)]]
    back=bm.verts.new((0,0.35*size,0))
    bm.faces.new(tbl[::-1])
    for i in range(4):
        j=(i+1)%4
        bm.faces.new((tbl[i],gir[i],gir[j],tbl[j]))
        bm.faces.new((gir[j],gir[i],back))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new('fg',me); link(o,root)
    o.location=loc
    for c,e in [(cols[0],0.5),(cols[1],0.35)]:
        m=bpy.data.materials.new('g'+c); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']
        p.inputs['Base Color'].default_value=hexc(c); p.inputs['Roughness'].default_value=0.1
        p.inputs['Coat Weight'].default_value=1.0; p.inputs['Coat Roughness'].default_value=0.03
        p.inputs['Emission Color'].default_value=hexc(c); p.inputs['Emission Strength'].default_value=e
        o.data.materials.append(m)
    for i,f in enumerate(o.data.polygons):
        f.material_index=0 if i==0 or (i%2==1 and i<5) else 1
    b=o.modifiers.new('bv','BEVEL'); b.width=0.015; b.segments=2
    return o
def build(root,name):
    d=T[name]; lvl=d['lvl']; c=d['c']
    body=ramp_mat('body',[(0,c[0]),(0.55,c[1]),(1,c[2])],rough=0.28,coat=0.7,axis='Y')
    inner=ramp_mat('inner',[(0,d['inner'][0]),(1,d['inner'][1])],rough=0.25,coat=0.8,axis='Y')
    dark=ramp_mat('dark',[(0,c[0]),(1,c[1])],rough=0.3,coat=0.6,axis='Y')
    # star points behind (masters+)
    if lvl>=5:
        n=8; pts=[]
        for i in range(2*n):
            a=math.pi/2+math.pi*i/n; r=1.45 if i%2==0 else 0.95
            pts.append((r*math.cos(a),r*math.sin(a)-0.05))
        shape(root,dark,pts,depth=0.08,bev=0.05,loc=(0,0.22,0),name='star')
    # side blades (silver+)
    if lvl>=1:
        L=1.0+0.12*min(lvl,4)
        for s in (-1,1):
            pts=[(0.6*s,0.55),((0.6+L*0.9)*s,0.85+0.05*lvl),((0.62+L*0.55)*s,0.05),(0.62*s,-0.35)]
            if s<0: pts=pts[::-1]
            shape(root,dark,pts,depth=0.1,bev=0.05,loc=(0,0.12,0),name='blade')
            if lvl>=3:
                pts2=[(0.6*s,0.0),((0.55+L*0.75)*s,-0.2),((0.6+L*0.35)*s,-0.55),(0.5*s,-0.6)]
                if s<0: pts2=pts2[::-1]
                shape(root,inner,pts2,depth=0.09,bev=0.045,loc=(0,0.14,0),name='blade2')
    # top spike (gold+)
    if lvl>=2 and lvl<6:
        shape(root,dark,[(0,1.5),(0.32,0.7),(-0.32,0.7)],depth=0.1,bev=0.05,loc=(0,0.12,0),name='spike')
    # main shield
    shape(root,body,SHIELD,depth=0.2,bev=0.11,name='sh')
    shape(root,inner,scaled(SHIELD,0.68),depth=0.08,bev=0.06,loc=(0,-0.2,-0.04),name='in')
    # center gem
    if lvl>=4:
        facet_gem(root,d['gem'],0.5,(0,-0.4,-0.04))
    else:
        shape(root,gemmat('gm',d['gem']),[(0,0.46),(0.36,0),(0,-0.46),(-0.36,0)],depth=0.07,bev=0.06,loc=(0,-0.34,-0.04),name='dm')
    # crown (legendary, pro)
    if lvl>=6:
        g=ramp_mat('cr',[(0,'#E08A0A'),(0.5,'#FFC22A'),(1,'#FFE47A')],rough=0.22,coat=0.7,axis='Y')
        pts=[(-0.62,0.95),(0.62,0.95),(0.62,1.55),(0.3,1.25),(0,1.7),(-0.3,1.25),(-0.62,1.55)]
        shape(root,g,pts,depth=0.14,bev=0.06,loc=(0,-0.08,0),name='crown')
        for x,z in [(-0.62,1.6),(0,1.76),(0.62,1.6)]:
            prim('sphere',root,g,loc=(x,-0.08,z),segments=24,ring_count=12,radius=0.1)
    return (6,0,-14)
if __name__=='__main__':
    n=sys.argv[1]; root=reset(); rot=build(root,n); lights()
    root.rotation_euler=[math.radians(a) for a in rot]
    frame_and_render(root,f'/tmp/ic/out/rank_{n}_raw.png',rot=rot,fill=0.86)
