# usage: python3 -I hv2_job.py "<python statements>"   e.g.  "build(['Hunter_Vampire']); wip('Hunter_Vampire','v1')"
import sys, time, json, traceback
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
G = {"__name__": "hv2"}
exec(open("/home/claude/HUNT/tools/blender/hv2_run.py", encoding="utf-8").read(), G)
t0 = time.time()
try:
    exec(sys.argv[-1], G)
    print("JOB OK %.1fs" % (time.time() - t0))
except Exception:
    traceback.print_exc(); print("JOB FAIL")
