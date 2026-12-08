import bpy, json, mathutils
W = r"C:\Projects\Roblox\BladeArena\docs\references\weapons\tanto_v3_concepts\_wip"
r=[]
for o in bpy.data.objects:
    bb=None
    if o.type=='MESH':
        P=[o.matrix_world @ mathutils.Vector(c) for c in o.bound_box]
        bb=[[round(min(p[i] for p in P),4) for i in range(3)],[round(max(p[i] for p in P),4) for i in range(3)]]
    r.append(dict(n=o.name,t=o.type,p=o.parent.name if o.parent else None,loc=[round(v,4) for v in o.matrix_world.translation],bb=bb,
       mats=[m.name for m in o.data.materials if m] if o.type=='MESH' else None, tris=sum(len(pp.vertices)-2 for pp in o.data.polygons) if o.type=='MESH' else 0, hide=o.hide_render,
       coll=[c.name for c in o.users_collection]))
json.dump(dict(objs=r,bin=bpy.app.binary_path,ver=bpy.app.version_string,scenes=[s.name for s in bpy.data.scenes],eng=bpy.context.scene.render.engine),open(W+r"\_probe.json","w"),indent=0)
