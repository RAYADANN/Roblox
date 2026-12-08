# Background job for masterpiece step 2 concepts:
#   blender --background <concepts2/BladeArena_mp2_<knife>.blend> --python mp2_job.py -- <tags,comma> <modes,comma> <w>x<h> <samples> <save 0/1>
import bpy, sys, json, traceback, time
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
argv = sys.argv[sys.argv.index("--") + 1:]
tags = argv[0].split(","); modes = tuple(argv[1].split(",")); w, h = map(int, argv[2].split("x")); samples = int(argv[3]); save = argv[4] == "1"
exec(open(D + r"\kn2_run.py", encoding="utf-8").read())
exec(open(D + r"\mp1_concepts.py", encoding="utf-8").read())
exec(open(D + r"\mp2_concepts.py", encoding="utf-8").read())
out = {}; t0 = time.time()
for t in tags:
    try:
        out[t] = mp2_build([t])[t]
        mp2_render(t, samples=samples, res=(w, h), modes=modes)
    except Exception:
        out[t] = traceback.format_exc()[-2000:]
out["_sec"] = round(time.time() - t0, 1)
if save: bpy.ops.wm.save_mainfile()
open(OUT2 + rf"\_log_{tags[0]}.json", "w").write(json.dumps(out, indent=1, default=str))
