# Background job for the Chandelier masterpiece:
#   blender --background assets/models/masterpiece/chandelier/BladeArena_chandelier.blend --python mpc_job.py -- <wip|final|build> <ver> [json P-overrides]
import bpy, sys, json, traceback, time
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
argv = sys.argv[sys.argv.index("--") + 1:]
cmd = argv[0]; ver = argv[1] if len(argv) > 1 else "x"; kw = json.loads(argv[2]) if len(argv) > 2 else {}
LOGD = r"C:\Projects\Roblox\BladeArena\docs\references\weapons\masterpiece\chandelier\_wip"
open(LOGD + rf"\_started_{cmd}_{ver}.txt", "w").write(time.ctime())
out = {"cmd": cmd, "ver": ver}; t0 = time.time()
try:
    exec(open(D + r"\kn2_run.py", encoding="utf-8").read())
    exec(open(D + r"\mpc_chandelier.py", encoding="utf-8").read())
    out["stats"] = c_build(**kw)
    if cmd == "wip": c_wip(ver)
    elif cmd == "final": out["final"] = c_final()
    bpy.ops.wm.save_mainfile()
except Exception:
    out["err"] = traceback.format_exc()[-3000:]
out["_sec"] = round(time.time() - t0, 1)
open(LOGD + rf"\_log_{cmd}_{ver}.json", "w", encoding="utf-8").write(json.dumps(out, indent=1, default=str))
