import sys, json, math
sys.path.insert(0, '/tmp/robot')
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
import importlib, lib, parts
from mathutils import Vector
objs = {}
report = {}
for slot, (fa, fb) in parts.ALL.items():
    for setn, f in (('A', fa), ('B', fb)):
        part = f()
        obs = lib.realize(part)
        objs[(slot, setn)] = obs
        for o in obs:
            report[o.name] = lib.tris(o)
# collections per part
for (slot, setn), obs in objs.items():
    col = bpy.data.collections.new(f'robot_{slot}_{setn}')
    bpy.context.scene.collection.children.link(col)
    for o in obs:
        for c in o.users_collection: c.objects.unlink(o)
        col.objects.link(o)
json.dump(report, open('/tmp/robot/tris.json', 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath='/tmp/robot/robots_src.blend')
tot = {}
for k, v in report.items():
    pn = '_'.join(k.split('_')[:3]); tot[pn] = tot.get(pn, 0) + v
print(json.dumps(tot, indent=0))
