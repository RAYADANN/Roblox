# usage in Blender: VAR="lc_var1_crown_comet"; exec(open(DIR+"lc_run.py").read())
import bpy
DIR = r"C:\Projects\Roblox\Kart\tools\blender\\"
g = {"__name__": "lc"}
for f in ("lc_lib.py", VAR + ".py", "lc_join.py"):
    exec(compile(open(DIR + f).read(), f, "exec"), g)
result = g["result"]
