# resume after the server restart: reuse finished bakes/FBX (rebuild + same UV unwrap + load the saved texture), finish the rest,
# then anim_parts.json, _len.json, _stats.json and one .blend with all 8 (textures packed). Log -> _wip/final_log.txt
import bpy, json, traceback, time, os
from mathutils import Matrix
LOG = OUT_IMG + "/_wip/final_log.txt"
def log(msg):
    with open(LOG, "a", encoding="utf-8") as f: f.write(time.strftime("%H:%M:%S ") + "[resume] " + msg + "\n")
TAGS = list(BUILDERS)
def reuse(tag):
    body = bpy.data.objects[f"{tag}_Body"]; body.matrix_world = Matrix(); show_only(tag)
    uv_unwrap(body)
    im = bpy.data.images.load(MOD + f"/T_{tag}_COLOR.png"); im.name = f"T_{tag}_COLOR"; im.pack()
    body.data.materials.clear(); body.data.materials.append(final_mat(f"M_{tag}", im))
    for p in body.data.polygons: p.material_index = 0
    split_anim(tag)
try:
    log("build all 8"); build(TAGS)
    stats_all, lens, anims = {}, {}, {}
    for t in TAGS:
        st = stats(t)
        if os.path.exists(MOD + f"/{t}.fbx"):
            reuse(t); log(f"{t}: reused bake + fbx")
        else:
            bake_export(t, samples=12); log(f"{t}: baked + fbx")
        if not os.path.exists(OUT_IMG + f"/{NAMES[t]}_low.png"):
            render_final(t, samples=16); log(f"{t}: renders + motion")
        if not os.path.exists(OUT_IMG + f"/_wip/joints/{NAMES[t]}_final_bottom.png"):
            set_preview(t, True); joints(t, "final", samples=6); set_preview(t, False); log(f"{t}: joints")
        bpy.context.view_layer.update()
        st["anchors"] = anchors(t); st["tip_pre"] = list(TIPS.get(t, ())); stats_all[t] = st; lens[NAMES[t]] = st["len"]; anims.update(anim_json(t))
    for fn, data in ((OUT_IMG + "/_len.json", lens), (MOD + "/anim_parts.json", anims), (OUT_IMG + "/_wip/_stats.json", stats_all)):
        json.dump(data, open(fn, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    try: bpy.ops.file.pack_all()
    except Exception as e: log("pack fail " + str(e))
    bpy.ops.wm.save_as_mainfile(filepath=MOD + "/BladeArena_v4_final_c.blend")
    log("DONE")
except Exception:
    log("ERROR " + traceback.format_exc())
