# Dragon v2 cloud runner (the PC Blender CLI hung): bpy 5.1.2 in a Linux container, scripts converted to / paths under /home/claude/BA.
# usage: python3 ds2_cloud_run.py "build(list(BUILDERS))" "wip('Dragon_Gift')" ...
import bpy, sys, json, time, traceback
cmds = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
bpy.ops.wm.open_mainfile(filepath="/home/claude/BA/assets/models/knives_v5/BladeArena_knives_v5.blend")
D = "/home/claude/BA/tools/blender"
exec(open(D + "/ds2_run.py", encoding="utf-8").read())
t0 = time.time()
for c in cmds:
    try: r = eval(c); print("CMD", c, "->", json.dumps(r, default=str)[:1500], round(time.time() - t0, 1), flush=True)
    except Exception: print("ERR", c, traceback.format_exc()[-3000:], flush=True); break
