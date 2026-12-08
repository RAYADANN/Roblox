# v4 final A final pass (cloud bpy): build -> joints renders (pre-bake) -> bake 2048 + FBX -> hero/side/low + motion frames ->
# anim_parts.json, _len.json, _stats.json -> one .blend with all 5 (textures packed). Log: v4_final_a/_wip/final_log.txt
# usage: python3 -I f4a_job.py "exec(open('/home/claude/F4A/tools/blender/hv2_final.py').read())"   (ONLY=[...] optional)
import bpy, json, traceback, time
from mathutils import Vector
LOG = OUT_IMG + "/_wip/final_log.txt"
def log(msg):
    with open(LOG, "a", encoding="utf-8") as f: f.write(time.strftime("%H:%M:%S ") + msg + "\n")
TAGS = globals().get("ONLY") or list(BUILDERS)
try:
    log(f"build {TAGS}"); build(TAGS)
    stats_all, lens, anims = {}, {}, {}
    for t in TAGS:
        st = stats(t)
        bake_export(t, samples=globals().get('BAKE_S', 24)); log(f"{t}: baked + fbx")
        render_final(t, samples=globals().get('REN_S', 32)); log(f"{t}: renders + motion")
        set_preview(t, True); joints(t, "final", samples=12); set_preview(t, False); log(f"{t}: joints")
        bpy.context.view_layer.update()
        st["anchors"] = anchors(t); st["tip_pre"] = list(TIPS.get(t, ())); stats_all[t] = st; lens[NAMES[t]] = st["len"]; anims.update(anim_json(t))
    for fn, data in ((OUT_IMG + "/_len.json", lens), (MOD + "/anim_parts.json", anims), (OUT_IMG + "/_wip/_stats.json", stats_all)):
        old = {}
        try: old = json.load(open(fn, encoding="utf-8"))
        except Exception: pass
        old.update(data); json.dump(old, open(fn, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    try: bpy.ops.file.pack_all()
    except Exception as e: log("pack fail " + str(e))
    bpy.ops.wm.save_as_mainfile(filepath=MOD + "/BladeArena_v4_final_a.blend" if not globals().get("ONLY") else MOD + f"/_part_{'_'.join(TAGS)}.blend")
    log("DONE")
except Exception:
    log("ERROR " + traceback.format_exc())
