# BladeArena — Hunter + Tactical concepts stage: 10 "object -> knife" blockouts each (flat colour, Workbench).
# Runs in any bpy (container python bpy module or `blender --background --python`). Args: KNIFE=H|T  ONLY=1,2  OUT=<dir>  FBXH=  FBXT=  BLEND=
import bpy, sys, os, json, time, traceback
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
exec(open(os.path.join(HERE, "hc_lib.py"), encoding="utf-8").read())
exec(open(os.path.join(HERE, "hc_hunter.py"), encoding="utf-8").read())
exec(open(os.path.join(HERE, "hc_tactical.py"), encoding="utf-8").read())
import hc_render as RR
A = dict(a.split("=", 1) for a in sys.argv if "=" in a and a.split("=", 1)[0] in ("KNIFE", "ONLY", "OUT", "FBXH", "FBXT", "BLEND"))
ONLY = [int(x) for x in A["ONLY"].split(",")] if "ONLY" in A else None
def run(knife, out):
    os.makedirs(out, exist_ok=True)
    fns, fbx, base, pre = (HUNTER, A.get("FBXH"), "BASE_Hunter", "HC") if knife == "H" else (TACTICAL, A.get("FBXT"), "BASE_Tactical", "TC")
    RR.setup_render(cam_u=0.080 if knife == "H" else 0.065, ortho=0.46)
    RR.import_base(fbx, base); RR.render_only(base, os.path.join(out, "tile_00_base.png"))
    info, log = {}, {}
    for i, fn in enumerate(fns, 1):
        if ONLY and i not in ONLY: continue
        cn = f"{pre}_{i:02d}"
        try:
            newcol(cn); d = fn()
            ys = [(o.matrix_world @ v.co).y for o in COL.objects if o.type == "MESH" for v in o.data.vertices]
            d["len"] = round(max(ys) - min(ys), 3); d["u"] = (round(min(ys), 3), round(max(ys), 3))
            d["tris"] = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in COL.objects if o.type == "MESH")
            info[i] = d; RR.render_only(cn, os.path.join(out, f"tile_{i:02d}.png")); log[cn] = "ok"
        except Exception: log[cn] = traceback.format_exc()[-2000:]
    json.dump(dict(log=log, info=info), open(os.path.join(out, "_log_concepts.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return log
bpy.ops.wm.read_factory_settings(use_empty=True)
for k in A.get("KNIFE", "H,T").split(","):
    print(k, run(k, os.path.join(A["OUT"], "hunter_concepts" if k == "H" else "tactical_concepts", "_wip")))
if "BLEND" in A: bpy.ops.wm.save_as_mainfile(filepath=A["BLEND"])
