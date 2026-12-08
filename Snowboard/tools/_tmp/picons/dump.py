import bpy, json, sys
out=sys.argv[sys.argv.index('--')+1]
r={"file":bpy.data.filepath,"objs":{},"mats":{}}
for o in bpy.data.objects:
    d={"type":o.type,"dim":[round(v,3) for v in o.dimensions],"loc":[round(v,3) for v in o.location],"rot":[round(v,3) for v in o.rotation_euler],"coll":[c.name for c in o.users_collection],"parent":o.parent.name if o.parent else None}
    if o.type=='MESH':
        d["mats"]=[m.name if m else None for m in o.data.materials]; d["polys"]=len(o.data.polygons); d["attrs"]=[a.name for a in o.data.color_attributes]; d["uv"]=[u.name for u in o.data.uv_layers]
    r["objs"][o.name]=d
for m in bpy.data.materials:
    if m.node_tree:
        r["mats"][m.name]=[(n.type,n.name,(n.image.filepath if getattr(n,'image',None) else None)) for n in m.node_tree.nodes]
json.dump(r,open(out,'w'),indent=1)
