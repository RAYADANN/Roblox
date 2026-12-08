# BladeArena: 3D-модели кейсов для окна Cases (ui-shop, этап 5). Та же геометрия, что у 3D-иконок (i_case.py),
# запекается в одну текстуру (цвета материалов -> Emission bake), делится по шву на Base и Lid (крышка открывается),
# + обводка inverted hull (как у ножей). Выход: /tmp/cm/<v>.fbx, /tmp/cm/<v>_tex.png
import sys; sys.path.insert(0,'/tmp/ic')
import bpy, bmesh, math
from mathutils import Vector
from lib import *
import i_case

v=sys.argv[-1]
root=reset(); i_case.build(root,v)
s=bpy.context.scene
c=i_case.V[v]; H=c['h']; D=0.95; seam=H*0.22+0.0
# 1) всё в меши
for o in list(s.objects):
    if o.type=='CURVE':
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        bpy.ops.object.convert(target='MESH')
for o in list(s.objects):
    if o.type=='MESH' and o.hide_render:
        bpy.data.objects.remove(o)
meshes=[o for o in s.objects if o.type=='MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active=meshes[0]
bpy.ops.object.convert(target='MESH')  # применить модификаторы
# снять родителя с сохранением трансформа
for o in meshes:
    mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
bpy.ops.object.join()
J=bpy.context.active_object; J.name='Case'
# материал крышки-изнанки (видна при открытии): светлый цвет редкости
glow={'daily':'#9FC8FF','royal':'#FFE27A','holo':'#E6D2FF','shogun':'#FFB8E0'}[v]
gm=mat('inside',glow,emit=1.0); J.data.materials.append(gm); gi=len(J.data.materials)-1
# 2) делим по шву
def half(keep_top):
    o=J.copy(); o.data=J.data.copy(); s.collection.objects.link(o)
    bm=bmesh.new(); bm.from_mesh(o.data)
    geom=bm.verts[:]+bm.edges[:]+bm.faces[:]
    r=bmesh.ops.bisect_plane(bm,geom=geom,plane_co=(0,0,seam),plane_no=(0,0,1),clear_inner=keep_top,clear_outer=not keep_top)
    cut=[e for e in r['geom_cut'] if isinstance(e,bmesh.types.BMEdge)]
    try:
        f=bmesh.ops.holes_fill(bm,edges=cut,sides=0)
        for fa in f['faces']: fa.material_index=gi
    except Exception as ex: print('fill',ex)
    bm.to_mesh(o.data); bm.free()
    return o
lid=half(True); lid.name='Lid'
base=half(False); base.name='Base'
bpy.data.objects.remove(J)
# 3) упрощение (лимит Roblox), UV, bake
for o in (lid,base):
    n=len(o.data.polygons)
    print(o.name,'faces',n)
    if n>7000:
        d=o.modifiers.new('dec','DECIMATE'); d.ratio=7000/n
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
        bpy.ops.object.modifier_apply(modifier='dec')
    print(o.name,'faces after',len(o.data.polygons))
bpy.ops.object.select_all(action='DESELECT')
for o in (lid,base): o.select_set(True)
bpy.context.view_layer.objects.active=base
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=0.004)
bpy.ops.object.mode_set(mode='OBJECT')
img=bpy.data.images.new('tex',1024,1024,alpha=False)
# каждый материал: цвет Base Color -> Emission, + текстура-цель
for m in bpy.data.materials:
    if not m.use_nodes: continue
    nt=m.node_tree; p=nt.nodes.get('Principled BSDF')
    if not p: continue
    out=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]
    em=nt.nodes.new('ShaderNodeEmission'); em.inputs[1].default_value=1.0
    bc=p.inputs['Base Color']
    if bc.links: nt.links.new(bc.links[0].from_socket,em.inputs[0])
    else: em.inputs[0].default_value=bc.default_value
    # металлику чуть затемняем блеском — нет: Roblox сам даст свет, берём чистый цвет
    nt.links.new(em.outputs[0],out.inputs[0])
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=img
    for n in nt.nodes: n.select=False
    t.select=True; nt.nodes.active=t
s.render.engine='CYCLES'; s.cycles.samples=4; s.cycles.use_denoising=False
s.render.bake.margin=6
bpy.ops.object.bake(type='EMIT')
img.filepath_raw=f'/tmp/cm/{v}_tex.png'; img.file_format='PNG'; img.save()
# один материал на меш (одна TextureID в Roblox)
tm=bpy.data.materials.new('CaseTex')
for o in (base,lid):
    for pg in o.data.polygons: pg.material_index=0
    o.data.materials.clear(); o.data.materials.append(tm)
# 4) обводка inverted hull
def hull(o,t):
    h=o.copy(); h.data=o.data.copy(); s.collection.objects.link(h); h.name=o.name+'_Outline'
    bm=bmesh.new(); bm.from_mesh(h.data)
    bm.normal_update()
    for vv in bm.verts: vv.co+=vv.normal*t
    bmesh.ops.reverse_faces(bm,faces=bm.faces[:])
    bm.to_mesh(h.data); bm.free()
    h.data.materials.clear(); h.data.materials.append(mat('ol','#14161C'))
    return h
ols=[hull(o,0.035) for o in (base,lid)]
# 5) экспорт
for o in s.objects: o.select_set(False)
for o in [base,lid]+ols: o.select_set(True)
bpy.ops.export_scene.fbx(filepath=f'/tmp/cm/{v}.fbx',use_selection=True,object_types={'MESH'},apply_unit_scale=True,
    mesh_smooth_type='FACE',path_mode='STRIP',embed_textures=False)
for o in [base,lid]+ols: print(o.name,len(o.data.polygons),[round(x,3) for x in o.dimensions])
