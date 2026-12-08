# Background job for the Twin Fang v1 skins batch v1:
#   blender --background assets/models/twinfang_skins_v1/BladeArena_twinfang_skins_v1.blend --python tw1_job.py -- "<cmd1>;<cmd2>" <save 0/1> <logname>
import bpy, sys, json, traceback, time
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
argv = sys.argv[sys.argv.index("--") + 1:]
cmds = [c for c in argv[0].split(";") if c.strip()]; save = argv[1] == "1"; logn = argv[2] if len(argv) > 2 else "job"
exec(open(D + r"\tw1_run.py", encoding="utf-8").read())
log = {"cmds": cmds}; t0 = time.time()
for c in cmds:
    try: log[c] = eval(c)
    except Exception: log[c] = "ERR " + traceback.format_exc()[-3000:]; break
log["_sec"] = round(time.time() - t0, 1)
if save:
    try: bpy.ops.wm.save_mainfile()
    except Exception: log["save"] = traceback.format_exc()[-800:]
open(OUT_IMG + rf"\_wip\_log_{logn}.json", "w").write(json.dumps(log, indent=1, default=str))
