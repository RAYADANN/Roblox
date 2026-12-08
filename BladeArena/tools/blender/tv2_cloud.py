# Tactical v2 masterpiece finals (Mummy, RoboClaw, Kraken) — cloud runner (bpy 5.1.2):
#   python3 tv2_cloud.py "<cmd1>;<cmd2>" <logname>
# opens assets/models/tactical_v2/BladeArena_tactical_v2.blend (copy of the Ripper file), execs the Ripper pipeline + tv2_skins.py.
import bpy, sys, json, time, traceback, os
R = os.environ.get("TV2_ROOT", "/home/claude/TACT"); D = R + "/tools/blender"
cmds = [c for c in sys.argv[1].split(";") if c.strip()]; logn = sys.argv[2]
bpy.ops.wm.open_mainfile(filepath=f"{R}/assets/models/tactical_v2/BladeArena_tactical_v2.blend")
for f in ("kn2_run.py", "mp1_concepts.py", "mp2_concepts.py", "mpr_ripper.py", "tv2_skins.py"):
    exec(open(f"{D}/{f}", encoding="utf-8").read())
log = {}; t0 = time.time()
for c in cmds:
    try: log[c] = eval(c); print("CMD", c, json.dumps(log[c], default=str)[:1500], round(time.time() - t0, 1), flush=True)
    except Exception: log[c] = "ERR " + traceback.format_exc()[-3000:]; print(log[c], flush=True); break
log["_sec"] = round(time.time() - t0, 1)
bpy.ops.wm.save_mainfile()
open(f"{R}/docs/references/weapons/tactical_v2/_wip/_log_{logn}.json", "w").write(json.dumps(log, indent=1, default=str))
