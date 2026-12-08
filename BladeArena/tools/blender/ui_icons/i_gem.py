import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
def build(root):
    me=bpy.data.meshes.new('gem'); bm=bmesh.new()
    n=8; R=1.0; rt=0.58; ht=0.36; hp=-1.05
    top=[bm.verts.new((rt*math.cos(2*math.pi*i/n+math.pi/n),rt*math.sin(2*math.pi*i/n+math.pi/n),ht)) for i in range(n)]
    gir=[bm.verts.new((R*math.cos(2*math.pi*i/n),R*math.sin(2*math.pi*i/n),0)) for i in range(n)]
    tip=bm.verts.new((0,0,hp))
    bm.faces.new(top)
    for i in range(n):
        j=(i+1)%n
        bm.faces.new((gir[i],gir[j],top[i]))
        bm.faces.new((top[i],gir[j],top[j])) if False else None
    # crown: quads/tris between girdle and table
    for i in range(n):
        j=(i+1)%n
        bm.faces.new((gir[j],top[j],top[i])) if False else None
    bm.to_mesh(me); bm.free()
    # rebuild cleanly
    me=bpy.data.meshes.new('gem2'); bm=bmesh.new()
    top=[bm.verts.new((rt*math.cos(2*math.pi*i/n),rt*math.sin(2*math.pi*i/n),ht)) for i in range(n)]
    gir=[bm.verts.new((R*math.cos(2*math.pi*(i+0.5)/n),R*math.sin(2*math.pi*(i+0.5)/n),0.02)) for i in range(n)]
    tip=bm.verts.new((0,0,hp))
    f=bm.faces.new(top); f.material_index=0
    for i in range(n):
        j=(i+1)%n
        f=bm.faces.new((top[i],gir[i],top[j])); f.material_index=1
        f=bm.faces.new((gir[i],gir[j],top[j])); f.material_index=2
        f=bm.faces.new((gir[j],gir[i],tip)); f.material_index=3+(i%2)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new('gem',me); link(o,root)
    m=bpy.data.materials.new('ruby'); m.use_nodes=True; nt=m.node_tree; p=nt.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=hexc('#E8102A'); p.inputs['Roughness'].default_value=0.12
    p.inputs['Coat Weight'].default_value=1.0; p.inputs['Coat Roughness'].default_value=0.03
    p.inputs['Emission Color'].default_value=hexc('#FF1030'); p.inputs['Emission Strength'].default_value=0.25
    # facet variation via geometry random per face
    for c in ['#FF4A66','#FF2444','#D8082A','#9A0016','#C4001C']:
        mm=bpy.data.materials.new('r'+c); mm.use_nodes=True; pp=mm.node_tree.nodes['Principled BSDF']
        pp.inputs['Base Color'].default_value=hexc(c); pp.inputs['Roughness'].default_value=0.18
        pp.inputs['Coat Weight'].default_value=0.25; pp.inputs['Coat Roughness'].default_value=0.05
        pp.inputs['Emission Color'].default_value=hexc(c); pp.inputs['Emission Strength'].default_value=0.35
        pp.inputs['Specular IOR Level'].default_value=0.12
        o.data.materials.append(mm)
    b=o.modifiers.new('bv','BEVEL'); b.width=0.02; b.segments=2
    o.rotation_euler=(math.radians(-90+0),0,0)  # table faces camera? no: keep upright, table up
    o.rotation_euler=(0,0,0)
    return root
if __name__=='__main__':
    root=reset(); build(root); lights()
    frame_and_render(root,'/tmp/ic/out/gem_raw.png',rot=(18,0,-12))
