import sys, json
sys.path.insert(0, '/tmp/r2')
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
import lib2, parts2
only = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
report = {}
for slot, (fa, fb) in parts2.ALL.items():
    if only and slot not in only: continue
    for setn, f in (('A', fa), ('B', fb)):
        obs = lib2.realize(f())
        col = bpy.data.collections.new(f'robot_{slot}_{setn}'); bpy.context.scene.collection.children.link(col)
        for o in obs:
            for c in o.users_collection: c.objects.unlink(o)
            col.objects.link(o); report[o.name] = lib2.tris(o)
json.dump(report, open('/tmp/r2/tris.json', 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath='/tmp/r2/src.blend')
tot = {}
for k, v in report.items():
    pn = '_'.join(k.split('_')[:3]); tot[pn] = tot.get(pn, 0) + v
print('TRIS', json.dumps(tot))
