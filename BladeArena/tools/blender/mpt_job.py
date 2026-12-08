# Background job for the Tanto v3 masterpieces (Mimic / Tree):
#   blender --background assets/models/masterpiece/<s>/BladeArena_<s>.blend --python mpt_job.py -- <Tag> "<cmd1>;<cmd2>" <save 0/1> <logname> [json MP-overrides]
import bpy, sys, json, traceback, time
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
argv = sys.argv[sys.argv.index("--") + 1:]
TAGJ = argv[0]; cmds = [c for c in argv[1].split(";") if c.strip()]; save = argv[2] == "1"; logn = argv[3] if len(argv) > 3 else "job"
KW = json.loads(argv[4]) if len(argv) > 4 else {}
LOGD = r"C:\Projects\Roblox\BladeArena\docs\references\weapons\masterpiece" + "\\" + {"Mimic": "mimic", "Tree": "tree"}[TAGJ] + r"\_wip"
open(LOGD + rf"\_started_{logn}.txt", "w").write(time.ctime())
log = {"cmds": cmds, "kw": KW}; t0 = time.time()
try:
    exec(open(D + r"\tk2_run.py", encoding="utf-8").read())
    exec(open(D + r"\mpt_lib.py", encoding="utf-8").read())
    exec(open(D + r"\mpt_" + TAGJ.lower() + ".py", encoding="utf-8").read())
    MP.update(KW)
    for c in cmds:
        try: log[c] = eval(c)
        except Exception: log[c] = "ERR " + traceback.format_exc()[-3000:]; break
except Exception:
    log["err"] = traceback.format_exc()[-3000:]
log["_sec"] = round(time.time() - t0, 1)
if save:
    try: bpy.ops.wm.save_mainfile()
    except Exception: log["save"] = traceback.format_exc()[-800:]
open(LOGD + rf"\_log_{logn}.json", "w").write(json.dumps(log, indent=1, default=str))
