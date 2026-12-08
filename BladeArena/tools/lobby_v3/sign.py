import bpy, bmesh, math, json
from mathutils import geometry, Vector
from shapely.geometry import Polygon, MultiPolygon
from shapely.ops import unary_union
OUT='/root/work/lobby_v3/out/'
FONT='/root/.fonts/LuckiestGuy-Regular.ttf'
bpy.ops.wm.open_mainfile(filepath=OUT+'lobby_v3_kit.blend')
for n in ('Sign_Face','Sign_Blue','Sign_Red'):
    o=bpy.data.objects.get(n)
    if o: bpy.data.objects.remove(o)
info=json.load(open(OUT+'kit_info.json'))
def glyphs(body,size,shear):
    cu=bpy.data.curves.new('t','FONT'); cu.body=body; cu.font=bpy.data.fonts.load(FONT); cu.size=size; cu.shear=shear
    cu.align_x='CENTER'; cu.align_y='CENTER'; cu.resolution_u=5; cu.fill_mode='BOTH'
    o=bpy.data.objects.new('t',cu); bpy.context.scene.collection.objects.link(o)
    dg=bpy.context.evaluated_depsgraph_get(); me=o.evaluated_get(dg).to_mesh()
    tris=[Polygon([(me.vertices[i].co.x,me.vertices[i].co.y) for i in p.vertices]) for p in me.polygons]
    g=unary_union([t.buffer(0.001) for t in tris if t.area>1e-6])
    bpy.data.objects.remove(o); return g
def solid(name,geom,depth,y0,bev):
    polys=list(geom.geoms) if isinstance(geom,MultiPolygon) else [geom]
    bm=bmesh.new()
    for pg in polys:
        loops=[list(pg.exterior.coords)[:-1]]+[list(h.coords)[:-1] for h in pg.interiors]
        loops3=[[Vector((x,y,0)) for x,y in l] for l in loops]
        tri=geometry.tessellate_polygon(loops3)
        flat=[v for l in loops3 for v in l]
        top=[bm.verts.new((v.x,y0,v.y)) for v in flat]; bot=[bm.verts.new((v.x,y0+depth,v.y)) for v in flat]
        for a,b,c in tri:
            try: bm.faces.new((top[a],top[b],top[c]))
            except: pass
            try: bm.faces.new((bot[c],bot[b],bot[a]))
            except: pass
        k=0
        for l in loops3:
            n=len(l)
            for i in range(n):
                j=(i+1)%n
                try: bm.faces.new((top[k+j],top[k+i],bot[k+i],bot[k+j]))
                except: pass
            k+=n
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o)
    if bev>0:
        m=o.modifiers.new('b','BEVEL'); m.width=bev; m.segments=1; m.limit_method='ANGLE'; m.angle_limit=math.radians(50)
    return o
g=glyphs('PLAY',9.0,0.16).simplify(0.03)
layers=[('Sign_Face',g.buffer(0),0.0,0.6,0.08),('Sign_Blue',g.buffer(0.45,join_style=1).simplify(0.03),0.3,0.7,0.06),('Sign_Red',g.buffer(1.05,join_style=1).buffer(-0.2,join_style=1).simplify(0.03),0.7,0.8,0.1)]
for name,geo,y0,d,bv in layers:
    o=solid(name,geo,d,y0,bv)
    for x in bpy.context.selected_objects: x.select_set(False)
    bpy.context.view_layer.objects.active=o; o.select_set(True)
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(30))
    dd=o.dimensions; c=sum((Vector(v) for v in o.bound_box),Vector())/8
    info[name]={'size_xyz':[round(dd.x,3),round(dd.y,3),round(dd.z,3)],'center':[round(c.x,3),round(c.y,3),round(c.z,3)],'tris':sum(len(p.vertices)-2 for p in o.data.polygons)}
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
json.dump(info,open(OUT+'kit_info.json','w'),indent=1)
bpy.ops.export_scene.fbx(filepath=OUT+'Lobby_v3_Kit.fbx',use_selection=False,apply_unit_scale=True,axis_forward='-Z',axis_up='Y',mesh_smooth_type='FACE',object_types={'MESH'})
bpy.ops.wm.save_as_mainfile(filepath=OUT+'lobby_v3_kit.blend')
print({k:info[k] for k in ('Sign_Face','Sign_Blue','Sign_Red')})
