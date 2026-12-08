# meta pass (no bake): stats, anchors, anim_parts, FP check -> json (used for the kunai after the cloud restart)
import json
exec(open(D + '/f4a_fp.py').read())
TAGS = globals().get("ONLY") or list(BUILDERS)
build(TAGS); fp = fp_check(TAGS); st_all = {}; anims = {}; lens = {}
for t in TAGS:
    st = stats(t); split_anim(t); bpy.context.view_layer.update()
    st["anchors"] = anchors(t); st["tip_pre"] = list(TIPS.get(t, ())); st["fp_max_r"] = fp[t][0]; st_all[t] = st
    anims.update(anim_json(t)); lens[NAMES[t]] = st["len"]
W_ = OUT_IMG + "/_wip"
for fn, data in ((OUT_IMG + "/_len.json", lens), (MOD + "/anim_parts.json", anims), (W_ + "/_stats.json", st_all), (W_ + "/_fp.json", fp)):
    old = {}
    try: old = json.load(open(fn, encoding="utf-8"))
    except Exception: pass
    old.update(data); json.dump(old, open(fn, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print("META OK", list(st_all))
