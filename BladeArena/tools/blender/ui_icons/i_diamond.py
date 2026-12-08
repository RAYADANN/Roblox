import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
# Ромб-веха мини-карты сезона (Battle Pass, этап 7): белый гранёный ромб — красится ImageColor3 по редкости.
def build(root):
    me=bpy.data.meshes.new('dia'); bm=bmesh.new()
    t=bm.verts.new((0,0,1.0)); b=bm.verts.new((0,0,-1.0))
    l=bm.verts.new((-0.78,0,0)); r=bm.verts.new((0.78,0,0))
    f=bm.verts.new((0,-0.42,0)); k=bm.verts.new((0,0.42,0))
    ring=[l,f,r,k]
    for i in range(4):
        a=ring[i]; c=ring[(i+1)%4]
        bm.faces.new((t,a,c)); bm.faces.new((b,c,a))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new('dia',me); link(o,root,mat('white','#DCDFE6',rough=0.3,coat=0.6))
    bv=o.modifiers.new('bv','BEVEL'); bv.width=0.035; bv.segments=3
    return root
if __name__=='__main__':
    root=reset(); build(root); lights(key=700,rim=700,fill=160,warm=False)
    frame_and_render(root,'/tmp/ic/out/diamond_raw.png',rot=(0,0,-45),fill=0.78)
