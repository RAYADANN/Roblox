# blender --background _rc_work.blend --python tw1_rc_job.py -- "<cmd1>;<cmd2>" <save 0/1> <logname>
import bpy, sys, json, traceback, time
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
argv = sys.argv[sys.argv.index("--") + 1:]
cmds = [c for c in argv[0].split(";") if c.strip()]; save = argv[1] == "1"; logn = argv[2] if len(argv) > 2 else "job"
exec(open(D + r"\tw1_run.py", encoding="utf-8").read())
exec(open(D + r"\tw1_rc.py", encoding="utf-8").read())
import os; os.makedirs(RC_OUT, exist_ok=True)
log = {"cmds": cmds}; t0 = time.time()
def flush():
    log["_sec"] = round(time.time() - t0, 1)
    open(RC_OUT + rf"\_log_{logn}.json", "w").write(json.dumps(log, indent=1, default=str))
for c in cmds:
    try: log[c] = eval(c)
    except Exception: log[c] = "ERR " + traceback.format_exc()[-3000:]; flush(); break
    flush()
if save:
    try: bpy.ops.wm.save_mainfile()
    except Exception: log["save"] = traceback.format_exc()[-800:]
log["DONE"] = True; flush()
