# exec() inside execute_blender_code_for_cli: starts detached background Blender jobs (mpt_job.py). JOBS = [(Tag, cmds, logname, kw_json)]
import subprocess, bpy
_R = r"C:\Projects\Roblox\BladeArena"; _S = {"Mimic": "mimic", "Tree": "tree"}
result = {}
for (tag, cmds, logn, kw) in JOBS:
    s = _S[tag]; out = open(_R + rf"\docs\references\weapons\masterpiece\{s}\_wip\_stdout_{logn}.txt", "w")
    p = subprocess.Popen([bpy.app.binary_path, "--background", _R + rf"\assets\models\masterpiece\{s}\BladeArena_{s}.blend", "--python",
                          _R + r"\tools\blender\mpt_job.py", "--", tag, cmds, "1", logn, kw], stdout=out, stderr=subprocess.STDOUT,
                         creationflags=0x00000008 | 0x00000200)
    result[f"{tag}_{logn}"] = p.pid
