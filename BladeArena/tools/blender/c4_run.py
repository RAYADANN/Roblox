# BladeArena concepts v4 runner. python3 c4_run.py KNIFE=F,W,S,K,D [ONLY=1,2] OUT=<dir> BASES=<dir with fbx> [BLEND=<out.blend>]
import bpy, sys, os, json, traceback
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
exec(open(os.path.join(HERE, "c4_lib.py"), encoding="utf-8").read())
for f in ("c4_fang.py", "c4_twin.py", "c4_stiletto.py", "c4_kunai.py", "c4_dragon.py"):
    p = os.path.join(HERE, f)
    if os.path.exists(p): exec(open(p, encoding="utf-8").read())
A = dict(a.split("=", 1) for a in sys.argv if "=" in a and a.split("=", 1)[0] in ("KNIFE", "ONLY", "OUT", "BASES", "BLEND"))
ONLY = [int(x) for x in A["ONLY"].split(",")] if "ONLY" in A else None
CFG = {"F": ("FANG", "Knife_J_v5.fbx", "BASE_Fang", "F4", "fang", 0.080),
       "W": ("TWIN", "Knife_L_v5.fbx", "BASE_TwinFang", "W4", "twinfang", 0.020),
       "S": ("STILETTO", "Knife_H_v4.fbx", "BASE_Stiletto", "S4", "stiletto", 0.072),
       "K": ("KUNAI", "Knife_A_v3.fbx", "BASE_Kunai", "K4", "kunai", 0.050),
       "D": ("DRAGON", "Knife_M_v5.fbx", "BASE_Dragon", "D4", "dragon", 0.052)}
def run(k):
    fl, fbx, base, pre, d, cu = CFG[k]; fns = globals().get(fl, []); out = os.path.join(A["OUT"], d); os.makedirs(out, exist_ok=True)
    setup_render(cam_u=cu, ortho=0.46)
    import_base(os.path.join(A["BASES"], fbx), base); render_base(base, os.path.join(out, "tile_00_base.png"))
    lp = os.path.join(out, "_log.json")
    old = json.load(open(lp, encoding="utf-8")) if (ONLY and os.path.exists(lp)) else dict(log={}, info={})
    for i, fn in enumerate(fns, 1):
        if ONLY and i not in ONLY: continue
        cn = f"{pre}_{i:02d}"
        try:
            newcol(cn); dd = fn(); finalize(COL)
            ys = [(o.matrix_world @ v.co).y for o in COL.objects if o.type == "MESH" for v in o.data.vertices]
            dd["len"] = round(max(ys) - min(ys), 3); dd["u"] = (round(min(ys), 3), round(max(ys), 3))
            dd["tris"] = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in COL.objects if o.type == "MESH")
            old["info"][str(i)] = dd; render2(cn, os.path.join(out, f"tile_{i:02d}.png")); old["log"][cn] = "ok"
        except Exception: old["log"][cn] = traceback.format_exc()[-2000:]
    json.dump(old, open(lp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return old["log"]
bpy.ops.wm.read_factory_settings(use_empty=True)
for k in A.get("KNIFE", "F,W,S,K,D").split(","): print("RESULT", k, run(k))
if "BLEND" in A: bpy.ops.wm.save_as_mainfile(filepath=A["BLEND"])
