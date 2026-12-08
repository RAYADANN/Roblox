# Final pass for the 5 Twin Fang v1 skins: build -> bake 2048 + FBX -> hero/side renders -> motion frames -> anim_parts.json,
# _len.json, _stats.json; progress is written to docs/references/weapons/twinfang_skins_v1/_wip/final_log.txt.
# exec() in Blender (optionally set ONLY = [...] first).
import bpy, json, traceback, time
from mathutils import Vector
D = r"C:\Projects\Roblox\BladeArena\tools\blender"
exec(open(D + r"\tw1_run.py", encoding="utf-8").read())
LOG = OUT_IMG + r"\_wip\final_log.txt"
def log(msg):
    with open(LOG, "a", encoding="utf-8") as f: f.write(time.strftime("%H:%M:%S ") + msg + "\n")
TAGS = globals().get("ONLY") or list(BUILDERS)
def world_len(tag):
    bpy.context.view_layer.update(); body = bpy.data.objects[f"{tag}_Body"]
    pts = [o.matrix_world @ Vector(c) for o in all_meshes(body) for c in o.bound_box]
    return round(max(p.y for p in pts) - min(p.y for p in pts), 4), round(max(p.x for p in pts) - min(p.x for p in pts), 4)
def anchors(tag):
    return {n: [round(v, 4) for v in bpy.data.objects[f"{tag}_{n}"].location] for n in ("Grip", "Tip", "TrailA", "TrailB")}
def anim_json(tag):
    out = {}
    for o in bpy.data.objects:
        if o.name.startswith(tag + "_Anim_") and "Anim" in o.keys():
            d = {k_: o[k_] for k_ in ("Anim", "Axis", "Speed", "Amp", "Freq", "Note") if k_ in o.keys()}
            d["pivot_rel_body"] = [round(v, 5) for v in o.location]; d["children"] = sorted(c.name for c in o.children)
            out[o.name] = d
    return out
try:
    log(f"build {TAGS}"); build(TAGS)
    stats_all = {}; lens = {}; anims = {}
    for t in TAGS:
        st = stats(t)
        bake_export(t); log(f"{t}: baked + fbx")
        render_final(t); log(f"{t}: hero/side")
        motion_frames(t); log(f"{t}: motion")
        L, W = world_len(t); st["len"], st["wid"] = L, W; st["anchors"] = anchors(t); stats_all[t] = st
        lens[NAMES[t]] = L; anims.update(anim_json(t))
    for fn, data in ((OUT_IMG + r"\_len.json", lens), (MOD + r"\anim_parts.json", anims), (OUT_IMG + r"\_wip\_stats.json", stats_all)):
        old = {}
        try: old = json.load(open(fn, encoding="utf-8"))
        except Exception: pass
        old.update(data); json.dump(old, open(fn, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    bpy.ops.wm.save_mainfile()
    log("DONE")
except Exception:
    log("ERROR " + traceback.format_exc())
