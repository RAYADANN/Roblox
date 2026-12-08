BAKE_S = globals().get('BAKE_S', 16); REN_S = globals().get('REN_S', 24)
# v4 final B final pass (cloud bpy): build -> joints renders (pre-bake) -> bake 2048 + FBX -> hero/side/low + motion frames ->
# anim_parts.json, _len.json, _stats.json -> one .blend with all 8 (textures packed). Log: v4_final_b/_wip/final_log.txt
# usage: python3 -I hv2_job.py "exec(open('/home/claude/F4B/tools/blender/f4b_final.py').read())"   (ONLY=[...] optional)
import bpy, json, traceback, time
from mathutils import Vector
LOG = OUT_IMG + "/_wip/final_log.txt"
def log(msg):
    with open(LOG, "a", encoding="utf-8") as f: f.write(time.strftime("%H:%M:%S ") + msg + "\n")
TAGS = globals().get("ONLY") or list(BUILDERS)
try:
    if globals().get("REUSE"):
        bpy.ops.wm.open_mainfile(filepath=MOD + "/BladeArena_v4_final_b.blend")
        for t in TAGS:
            for nm in (f"T_{t}_COLOR",):
                if bpy.data.images.get(nm): bpy.data.images.remove(bpy.data.images[nm])
            for m in [m for m in bpy.data.materials if m.name.startswith((f"M_{t}",))]: bpy.data.materials.remove(m)
            for o in [o for o in bpy.data.objects if o.name.startswith(t + "_")]: bpy.data.objects.remove(o, do_unlink=True)
    log(f"build {TAGS}"); build(TAGS)
    stats_all, lens, anims = {}, {}, {}
    for t in TAGS:
        st = stats(t)
        bake_export(t, samples=BAKE_S); log(f"{t}: baked + fbx")
        render_final(t, samples=REN_S); log(f"{t}: renders + motion")
        set_preview(t, True); joints(t, "final", samples=8); set_preview(t, False); log(f"{t}: joints")
        bpy.context.view_layer.update()
        st["anchors"] = anchors(t); st["tip_pre"] = list(TIPS.get(t, ())); stats_all[t] = st; lens[NAMES[t]] = st["len"]; anims.update(anim_json(t))
        for fn, data in ((OUT_IMG + "/_len.json", {NAMES[t]: st["len"]}), (MOD + "/anim_parts.json", anim_json(t)), (OUT_IMG + "/_wip/_stats.json", {t: st})):
            old = {}
            try: old = json.load(open(fn, encoding="utf-8"))
            except Exception: pass
            old.update(data); json.dump(old, open(fn, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
        try:
            bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=MOD + "/BladeArena_v4_final_b.blend"); log(f"{t}: blend saved")
        except Exception as e: log("save fail " + str(e))
    for fn, data in ((OUT_IMG + "/_len.json", lens), (MOD + "/anim_parts.json", anims), (OUT_IMG + "/_wip/_stats.json", stats_all)):
        old = {}
        try: old = json.load(open(fn, encoding="utf-8"))
        except Exception: pass
        old.update(data); json.dump(old, open(fn, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    try: bpy.ops.file.pack_all()
    except Exception as e: log("pack fail " + str(e))
    bpy.ops.wm.save_as_mainfile(filepath=MOD + "/BladeArena_v4_final_b.blend")
    log("DONE")
except Exception:
    log("ERROR " + traceback.format_exc())
