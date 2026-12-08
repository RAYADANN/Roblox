# cloud runner (PC Blender CLI hung): python3 mpt_cloud.py <Tag> "<cmd1>;<cmd2>" <logname>   (bpy 5.1.2, /home/claude/MPT)
import bpy, sys, json, time, traceback
a = sys.argv[1:]; TAGJ, cmds, logn = a[0], [c for c in a[1].split(";") if c.strip()], a[2]
s = {"Mimic": "mimic", "Tree": "tree"}[TAGJ]; R = "/home/claude/MPT"
bpy.ops.wm.open_mainfile(filepath=f"{R}/assets/models/masterpiece/{s}/BladeArena_{s}.blend")
D = R + "/tools/blender"
exec(open(D + "/tk2_run.py", encoding="utf-8").read()); exec(open(D + "/mpt_lib.py", encoding="utf-8").read())
exec(open(D + f"/mpt_{TAGJ.lower()}.py", encoding="utf-8").read())
log = {}; t0 = time.time()
for c in cmds:
    try: log[c] = eval(c); print("CMD", c, json.dumps(log[c], default=str)[:800], round(time.time() - t0, 1), flush=True)
    except Exception: log[c] = "ERR " + traceback.format_exc()[-3000:]; print(log[c], flush=True); break
log["_sec"] = round(time.time() - t0, 1)
bpy.ops.wm.save_mainfile()
open(f"{R}/docs/references/weapons/masterpiece/{s}/_wip/_log_{logn}.json", "w").write(json.dumps(log, indent=1, default=str))
