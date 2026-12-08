# Run a list of commands inside an execute_blender_code_for_cli call (no subprocess: the CLI process hangs on Popen here).
# Each call opens a fresh temp copy of knives_v5 (assets/models/dragon_skins_v2/_tmp/ds2_tNN.blend): one CLI call per blend file.
# usage (in the CLI code): CMDS = [...]; LOGN = "w1"; exec(open(D + r"\ds2_do.py").read())
import json, time, traceback
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(D + r"\ds2_run.py", encoding="utf-8").read())
_log = {"cmds": CMDS}; _t0 = time.time()
def _w():
    open(OUT_IMG + rf"\_wip\_log_{LOGN}.json", "w").write(json.dumps(_log, indent=1, default=str))
for _c in CMDS:
    try: _log[_c] = eval(_c)
    except Exception: _log[_c] = "ERR " + traceback.format_exc()[-3000:]; _w(); break
    _log["_sec"] = round(time.time() - _t0, 1); _w()
_log["DONE"] = True; _w()
