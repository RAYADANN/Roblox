# BladeArena — concepts v3: 8 "object -> knife" blockouts each for Fang (J v5), Twin Fang (L v5), Royal Stiletto (H v4). Flat colour, Workbench.
# Args: KNIFE=F,W,S  ONLY=1,2  OUT=<docs/references/weapons>  FBXF= FBXW= FBXS=  BLEND=
import bpy, sys, os, json, traceback
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
exec(open(os.path.join(HERE, "hc_lib.py"), encoding="utf-8").read())
for f in ("v3_fang.py", "v3_twin.py", "v3_stiletto.py"):
    p = os.path.join(HERE, f)
    if os.path.exists(p): exec(open(p, encoding="utf-8").read())
import hc_render as RR
A = dict(a.split("=", 1) for a in sys.argv if "=" in a and a.split("=", 1)[0] in ("KNIFE", "ONLY", "OUT", "FBXF", "FBXW", "FBXS", "BLEND"))
ONLY = [int(x) for x in A["ONLY"].split(",")] if "ONLY" in A else None
CFG = {"F": ("FANG", "FBXF", "BASE_Fang", "FC", "fang_concepts", 0.080),
       "W": ("TWIN", "FBXW", "BASE_TwinFang", "WC", "twinfang_concepts", 0.020),
       "S": ("STILETTO", "FBXS", "BASE_Stiletto", "SC", "stiletto_concepts", 0.072)}
def run(k):
    fl, fx, base, pre, d, cu = CFG[k]; fns = globals()[fl]; out = os.path.join(A["OUT"], d, "_wip"); os.makedirs(out, exist_ok=True)
    RR.setup_render(cam_u=cu, ortho=0.46)
    RR.import_base(A[fx], base); RR.render_only(base, os.path.join(out, "tile_00_base.png"))
    lp = os.path.join(out, "_log_concepts.json")
    old = json.load(open(lp, encoding="utf-8")) if (ONLY and os.path.exists(lp)) else dict(log={}, info={})
    for i, fn in enumerate(fns, 1):
        if ONLY and i not in ONLY: continue
        cn = f"{pre}_{i:02d}"
        try:
            newcol(cn); dd = fn()
            ys = [(o.matrix_world @ v.co).y for o in COL.objects if o.type == "MESH" for v in o.data.vertices]
            dd["len"] = round(max(ys) - min(ys), 3); dd["u"] = (round(min(ys), 3), round(max(ys), 3))
            dd["tris"] = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in COL.objects if o.type == "MESH")
            old["info"][str(i)] = dd; RR.render_only(cn, os.path.join(out, f"tile_{i:02d}.png")); old["log"][cn] = "ok"
        except Exception: old["log"][cn] = traceback.format_exc()[-2000:]
    json.dump(old, open(lp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return old["log"]
bpy.ops.wm.read_factory_settings(use_empty=True)
for k in A.get("KNIFE", "F,W,S").split(","): print(k, run(k))
if "BLEND" in A: bpy.ops.wm.save_as_mainfile(filepath=A["BLEND"])
