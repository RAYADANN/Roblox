# Ripper boards (PIL). usage: python mpr_collage.py <BladeArena root> cmp <ver> [len]   -> ripper/_wip/cmp_<ver>.jpg
#                              python mpr_collage.py <BladeArena root> final               -> ripper_final.png, ripper_motion.png, ripper_evolution.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
R = sys.argv[1]; MODE = sys.argv[2]; W_ = os.path.join(R, "docs/references/weapons"); O = os.path.join(W_, "masterpiece/ripper")
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(46), font(30), font(23)
def bg(w, h, top=(40, 56, 120), bot=(12, 16, 42)):
    t = Image.new("RGB", (w, h)); d = ImageDraw.Draw(t)
    for yy in range(h):
        k = yy / max(1, h - 1); d.line([(0, yy), (w, yy)], fill=tuple(int(top[i] + (bot[i] - top[i]) * k) for i in range(3)))
    return t
def bloom(im, thr=200, rad=14, amt=0.55):
    l = im.convert("L").point(lambda v: 255 if v > thr else 0)
    m = Image.composite(im, Image.new("RGB", im.size), l).filter(ImageFilter.GaussianBlur(rad))
    return ImageChops.add(im, Image.eval(m, lambda v: int(v * amt)))
def cut(im, pad=0.02):
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    a = ImageChops.difference(im, col).convert("L").point(lambda v: max(0, min(255, (v - 6) * 10)))
    rgba = im.convert("RGBA"); rgba.putalpha(a)
    bb = a.point(lambda v: 255 if v > 120 else 0).getbbox(); p = int(pad * max(im.size))
    return rgba.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def tile(path, w, h, lbl, col=(120, 230, 255), glow=True):
    im = Image.open(path).convert("RGB")
    if glow: im = bloom(im)
    im = cut(im); r = min((w - 30) / im.width, (h - 70) / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t = bg(w, h); t.paste(im, ((w - im.width) // 2, 50 + (h - 50 - im.height) // 2), im)
    ImageDraw.Draw(t).text((20, 12), lbl, font=f2, fill=col); return t
GOLD, CY = (255, 170, 60), (120, 230, 255)
def ztile(path, w, h, lbl, col=(120, 230, 255)):
    im = bloom(Image.open(path).convert("RGB")); r = min(w / im.width, (h - 50) / im.height)
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t = bg(w, h); t.paste(im, ((w - im.width) // 2, 50 + (h - 50 - im.height) // 2))
    ImageDraw.Draw(t).text((20, 12), lbl, font=f2, fill=col); return t
REFH = [(os.path.join(W_, "kunai_skins/1_grave_hero.png"), "эталон  Grave"), (os.path.join(W_, "kunai_skins_v2/5_galaxy_hero.png"), "эталон  Galaxy"),
        (os.path.join(W_, "masterpiece/whirlwind/whirlwind_hero.png"), "шедевр  Вихрь"), (os.path.join(W_, "fang_skins_v2/4_rift_hero.png"), "эталон  Rift")]
LEN = {"grave": json.load(open(os.path.join(W_, "kunai_skins/_len.json")))["1_grave"], "galaxy": json.load(open(os.path.join(W_, "kunai_skins_v2/_len.json")))["5_galaxy"],
       "whirlwind": json.load(open(os.path.join(W_, "masterpiece/whirlwind/_wip/_stats.json")))["len"]}
REFS = [(os.path.join(W_, "kunai_skins/1_grave_side.png"), "grave", "Grave"), (os.path.join(W_, "kunai_skins_v2/5_galaxy_side.png"), "galaxy", "Galaxy"),
        (os.path.join(W_, "masterpiece/whirlwind/whirlwind_side.png"), "whirlwind", "Вихрь")]
def sides(cv, d, S, y, WW):
    crops = {k: cut(bloom(Image.open(p).convert("RGB")), 0.0) for p, k, _ in S}
    PPM = min((WW - 520) / max(LEN[k] for _, k, _ in S), min(280 / (c.height / c.width * LEN[k]) for k, c in crops.items()))
    for p, k, l in S:
        im = crops[k]; r = PPM * LEN[k] / im.width; im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
        row = bg(WW - 20, 300, (34, 48, 104), (18, 24, 60)); row.paste(im, (480 + (WW - 500 - im.width) // 2, (300 - im.height) // 2), im)
        cv.paste(row, (10, y)); d.text((40, y + 110), l, font=f2, fill=GOLD if k == "ripper" else CY)
        d.text((40, y + 155), f"{LEN[k]:.3f} м", font=f3, fill=(170, 190, 230)); y += 308
    return y
if MODE == "cmp":
    ver = sys.argv[3]; LEN["ripper"] = float(sys.argv[4]) if len(sys.argv) > 4 else 0.366
    WW = 3000; cv = bg(WW, 3200, (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 20), f"Ripper {ver} — рядом с Grave / Galaxy / Вихрь / Rift (одинаковый bloom)", font=F, fill=(245, 240, 255))
    tw = WW // 5; cv.paste(tile(os.path.join(O, f"_wip/{ver}_hero.png"), tw - 10, 620, f"Ripper {ver}", GOLD), (5, 90))
    for i, (p, l) in enumerate(REFH): cv.paste(tile(p, tw - 10, 620, l), ((i + 1) * tw + 5, 90))
    y = sides(cv, d, [(os.path.join(O, f"_wip/{ver}_side.png"), "ripper", f"Ripper {ver}")] + REFS, 730, WW)
    lowp = os.path.join(O, f"_wip/{ver}_low.png")
    if os.path.exists(lowp): cv.paste(tile(lowp, 1000, 620, "3/4 снизу (FP)", GOLD), (10, y + 10)); y += 640
    cv = cv.crop((0, 0, WW, y + 10)).convert("RGB"); cv.save(os.path.join(O, f"_wip/cmp_{ver}.jpg"), quality=88); print("cmp", cv.size)
else:
    st = json.load(open(os.path.join(O, "_wip/_stats.json"))); LEN["ripper"] = st["len"]
    WW = 3000; cv = bg(WW, 3000, (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 24), "BladeArena — скин-шедевр Tactical «Ripper / Риппер» (финал) рядом с эталонами", font=F, fill=(245, 240, 255))
    d.text((40, 84), "одинаковый рендер и bloom; ниже — вид сбоку в одном масштабе, 3/4 снизу (как в руке) и движение цепи", font=f3, fill=(170, 190, 230))
    tw = WW // 4
    cv.paste(tile(os.path.join(O, "ripper_hero.png"), tw - 12, 760, "ФИНАЛ  Ripper", GOLD), (6, 130))
    for i, (p, l) in enumerate(REFH[:3]): cv.paste(tile(p, tw - 12, 760, l), ((i + 1) * tw + 6, 130))
    y = sides(cv, d, [(os.path.join(O, "ripper_side.png"), "ripper", "Ripper")] + REFS, 910, WW)
    lw = 1100; cv.paste(tile(os.path.join(O, "ripper_low.png"), lw, 700, "3/4 снизу — как в руке от 1-го лица", GOLD), (10, y + 10))
    mw = (WW - lw - 40) // 2
    for i in range(2):
        cv.paste(ztile(os.path.join(O, f"_wip/motion_zoom{i}.png"), mw, 700, f"цепь — кадр {'A' if i == 0 else 'B (+½ звена)'}", (150, 235, 255)), (lw + 20 + i * (mw + 10), y + 10))
    cv = cv.crop((0, 0, WW, y + 720)); cv.save(os.path.join(O, "ripper_final.png")); print("final", cv.size)
    # motion sheet: side A/B + zoom A/B
    w, h = 1400, 875; s = 0.62; tw2, th2 = int(w * s), int(h * s)
    mv = bg(tw2 * 2 + 60, 100 + 2 * (th2 + 20) + 260, (22, 28, 64), (8, 10, 26)); dm = ImageDraw.Draw(mv)
    dm.text((30, 22), "Ripper — подвижные части: кадр A → кадр B (+½ звена цепи)", font=F, fill=(245, 240, 255))
    for j, nm in enumerate(("motion", "motion_zoom")):
        for i in range(2):
            im = Image.open(os.path.join(O, f"_wip/{nm}{i}.png")).convert("RGB"); im = bloom(im).resize((tw2, th2), Image.LANCZOS)
            mv.paste(im, (20 + i * (tw2 + 20), 100 + j * (th2 + 20))); dm.text((30 + i * (tw2 + 20), 108 + j * (th2 + 20)), "A" if i == 0 else "B", font=f2, fill=GOLD)
    caps = ["Ripper_Anim_Chain — Scroll +Y (к острию) 0,06 м/с, шаг 8 мм, пила-зуб «зацикливается» без шва; в полёте ×3",
            "Ripper_Anim_ChainB — Scroll −Y (обратная ветвь цепи), те же параметры",
            "Ripper_Anim_Drive — Spin по часовой (Z), синхронно с цепью; Ripper_Anim_Nose — Spin носовой звёздочки",
            "Концы ветвей цепи прячутся под корпус мотора и под стальной наконечник — шов не виден"]
    for j, c in enumerate(caps): dm.text((30, 100 + 2 * (th2 + 20) + 10 + j * 50), c, font=f3, fill=(150, 235, 255))
    mv.save(os.path.join(O, "ripper_motion.png")); print("motion", mv.size)
    E = [(os.path.join(W_, "masterpiece/_wip2/T1_ripper_side.png"), "концепт T1")] + [(os.path.join(O, f"_wip/{v}_side.png"), v) for v in sys.argv[3].split(",")] + \
        [(os.path.join(O, "ripper_side.png"), "ФИНАЛ (запечка 2048)")]
    ev = bg(2400, 110 + 300 * len(E), (22, 28, 64), (8, 10, 26)); de = ImageDraw.Draw(ev)
    de.text((30, 24), "Ripper — эволюция: концепт → итерации → финал (вид сбоку)", font=F, fill=(245, 240, 255))
    for i, (p, l) in enumerate(E):
        im = cut(bloom(Image.open(p).convert("RGB")), 0.0); r = min(1900 / im.width, 280 / im.height)
        im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
        ev.paste(im, (460 + (1900 - im.width) // 2, 110 + i * 300 + (290 - im.height) // 2), im)
        de.text((30, 110 + i * 300 + 120), l, font=f2, fill=GOLD if i in (0, len(E) - 1) else CY)
    ev.save(os.path.join(O, "ripper_evolution.png")); print("evo", ev.size)
