import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
# ui-fix4: иконка бейджа «+VFX» — гранёная объёмная 4-лучевая искра + малая золотая искра (стиль иконок кита:
# объём, глянец, тёмная обводка из post.py).
def facet_star(root,m,s=1.0,k=0.26,h=0.34,loc=(0,0,0),name='star'):
    me=bpy.data.meshes.new(name); bm=bmesh.new()
    pts=[(0,1),(k,k),(1,0),(k,-k),(0,-1),(-k,-k),(-1,0),(-k,k)]
    ring=[bm.verts.new((x*s,0,z*s)) for x,z in pts]
    f=bm.verts.new((0,-h*s,0)); b=bm.verts.new((0,h*0.4*s,0))
    n=len(ring)
    for i in range(n):
        a=ring[i]; c=ring[(i+1)%n]
        bm.faces.new((f,a,c)); bm.faces.new((b,c,a))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); o.location=loc; link(o,root,m)
    bv=o.modifiers.new('bv','BEVEL'); bv.width=0.02*s; bv.segments=2
    return o
def build(root):
    big=ramp_mat('vfxA',[(0.0,'#6B2BFF'),(0.35,'#3FA8FF'),(0.7,'#9FF3FF'),(1.0,'#FFFFFF')],rough=0.15,coat=1.0,axis='Z',scale=1.0,emit=0.15)
    small=ramp_mat('vfxB',[(0.0,'#FF8A1E'),(0.55,'#FFD448'),(1.0,'#FFF8D8')],rough=0.15,coat=1.0,axis='Z',scale=1.0,emit=0.15)
    facet_star(root,big,s=0.95,loc=(-0.14,0,-0.1),name='big')
    facet_star(root,small,s=0.36,loc=(0.78,-0.2,0.7),name='small')
    return root
if __name__=='__main__':
    root=reset(); build(root); lights(key=1100,rim=1000,fill=160,warm=False)
    bpy.context.scene.cycles.samples=64
    frame_and_render(root,'/tmp/ic/out/vfx_raw.png',rot=(0,0,0),fill=0.86)
