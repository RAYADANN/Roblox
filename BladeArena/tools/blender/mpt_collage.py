# Tanto v3 masterpiece boards (PIL). usage:
#   python3 mpt_collage.py <root> cmp <mimic|tree> <ver>     -> <s>/_wip/cmp_<ver>.jpg (hero next to Grave/Galaxy/Unicorn, sides to scale, low view)
#   python3 mpt_collage.py <root> final <mimic|tree> <evo vers comma>  -> <s>_final.png, <s>_motion.png, <s>_evolution.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
R = sys.argv[1]; MODE = sys.argv[2]; S = sys.argv[3]; ARG = sys.argv[4] if len(sys.argv) > 4 else ""
W_ = os.path.join(R, "docs/references/weapons"); O = os.path.join(W_, "masterpiece", S)
NM = {"mimic": ("Mimic", "Сундук-мимик"), "tree": ("Yolka", "Ёлка")}[S]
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
GOLD, CY = (255, 214, 90), (120, 230, 255)
REF_H = [(os.path.join(W_, "kunai_skins/1_grave_hero.png"), "эталон  Grave"), (os.path.join(W_, "kunai_skins_v2/5_galaxy_hero.png"), "эталон  Galaxy"),
         (os.path.join(W_, "masterpiece/unicorn/unicorn_hero.png"), "шедевр  Unicorn")]
REF_S = [(os.path.join(W_, "kunai_skins/1_grave_side.png"), "grave", "Grave"), (os.path.join(W_, "kunai_skins_v2/5_galaxy_side.png"), "galaxy", "Galaxy"),
         (os.path.join(W_, "masterpiece/unicorn/unicorn_side.png"), "unicorn", "Unicorn")]
LEN = {"grave": json.load(open(os.path.join(W_, "kunai_skins/_len.json")))["1_grave"], "galaxy": json.load(open(os.path.join(W_, "kunai_skins_v2/_len.json")))["5_galaxy"],
       "unicorn": json.load(open(os.path.join(W_, "masterpiece/unicorn/_wip/_stats.json")))["len"]}
def board(hero, side, low, mylen, title, sub, lbl, extra=None):
    WW = 3000; cv = bg(WW, 3400, (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 24), title, font=F, fill=(245, 240, 255)); d.text((40, 84), sub, font=f3, fill=(170, 190, 230))
    tw = WW // 4
    H = [(hero, lbl, GOLD)] + [(p, l, CY) for p, l in REF_H]
    for i, (p, l, c) in enumerate(H): cv.paste(tile(p, tw - 12, 760, l, c), (i * tw + 6, 130))
    L = dict(LEN); L["me"] = mylen
    SS = [(side, "me", NM[0])] + REF_S
    crops = {k: cut(bloom(Image.open(p).convert("RGB")), 0.0) for p, k, _ in SS}
    PPM = min((WW - 520) / max(L.values()), min(300 / (c.height / c.width * L[k]) for k, c in crops.items()))
    y = 910
    for p, k, l in SS:
        im = crops[k]; r = PPM * L[k] / im.width; im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
        row = bg(WW - 20, 322, (34, 48, 104), (18, 24, 60)); row.paste(im, (480 + (WW - 500 - im.width) // 2, (322 - im.height) // 2), im)
        cv.paste(row, (10, y)); d.text((40, y + 120), l, font=f2, fill=GOLD if k == "me" else CY)
        d.text((40, y + 165), f"{L[k]:.3f} м", font=f3, fill=(170, 190, 230)); y += 330
    lw = 1100; cv.paste(tile(low, lw, 700, "3/4 снизу — как в руке от 1-го лица", GOLD), (10, y + 10))
    if extra:
        mw = (WW - lw - 40) // len(extra)
        for i, (p, l) in enumerate(extra): cv.paste(tile(p, mw, 700, l, (150, 235, 255)), (lw + 20 + i * (mw + 10), y + 10))
    return cv.crop((0, 0, WW, y + 720))
if MODE == "cmp":
    v = ARG; st = json.load(open(os.path.join(O, f"_wip/{v}_stats.json")))
    cv = board(os.path.join(O, f"_wip/{v}_hero.png"), os.path.join(O, f"_wip/{v}_side.png"), os.path.join(O, f"_wip/{v}_low.png"), st["len"],
               f"{NM[0]} / {NM[1]} — итерация {v} рядом с Grave, Galaxy, Unicorn", f"tris {st['TOTAL']}, длина {st['len']:.3f} м, ширина {st['wid']:.3f} м  (WIP: без запечки)", f"{v}  {NM[0]}")
    cv = cv.resize((cv.width // 2, cv.height // 2), Image.LANCZOS); cv.save(os.path.join(O, f"_wip/cmp_{v}.jpg"), quality=88); print("cmp", cv.size)
else:
    st = json.load(open(os.path.join(O, "_wip/_stats.json")))
    cv = board(os.path.join(O, f"{S}_hero.png"), os.path.join(O, f"{S}_side.png"), os.path.join(O, f"{S}_low.png"), st["len"],
               f"BladeArena — скин-шедевр Tanto «{NM[0]} / {NM[1]}» (финал) рядом с Grave, Galaxy и Unicorn",
               "одинаковый рендер и bloom у всех; ниже — вид сбоку в одном масштабе, 3/4 снизу (как в руке) и движение", f"ФИНАЛ  {NM[0]}",
               extra=[(os.path.join(O, "_wip/motion_hero0.png"), "движение — кадр A"), (os.path.join(O, "_wip/motion_hero1.png"), "движение — кадр B (+0,5 с)")])
    cv.save(os.path.join(O, f"{S}_final.png")); print("final", cv.size)
    w, h = 1400, 875; s = 0.62; tw2, th2 = int(w * s), int(h * s)
    caps = json.load(open(os.path.join(O, "_wip/_motion_caps.json"), encoding="utf-8"))
    mv = bg(tw2 * 2 + 60, 120 + th2 + 60 + 50 * len(caps), (22, 28, 64), (8, 10, 26)); dm = ImageDraw.Draw(mv)
    dm.text((30, 22), f"{NM[0]} — подвижные части: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
    for i in range(2):
        im = Image.open(os.path.join(O, f"_wip/motion{i}.png")).convert("RGB").resize((tw2, th2), Image.LANCZOS)
        mv.paste(im, (20 + i * (tw2 + 20), 100)); dm.text((30 + i * (tw2 + 20), 108), "A" if i == 0 else "B", font=f2, fill=GOLD)
    for j, cap in enumerate(caps): dm.text((30, 120 + th2 + 20 + j * 50), cap, font=f3, fill=(150, 235, 255))
    mv.save(os.path.join(O, f"{S}_motion.png")); print("motion", mv.size)
    vers = [v for v in ARG.split(",") if v]
    E = [(os.path.join(W_, "tanto_v3_concepts/_wip/tile_" + ("09" if S == "mimic" else "03") + ".png"), "концепт")] + \
        [(os.path.join(O, f"_wip/{v}_side.png"), v) for v in vers] + [(os.path.join(O, f"{S}_side.png"), "ФИНАЛ (запечка 2048)")]
    ev = bg(2400, 110 + 300 * len(E), (22, 28, 64), (8, 10, 26)); de = ImageDraw.Draw(ev)
    de.text((30, 24), f"{NM[0]} — эволюция: концепт → " + " → ".join(vers) + " → финал (вид сбоку)", font=F, fill=(245, 240, 255))
    for i, (p, l) in enumerate(E):
        im = cut(Image.open(p).convert("RGB"), 0.0); r = min(1900 / im.width, 280 / im.height)
        im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
        ev.paste(im, (460 + (1900 - im.width) // 2, 110 + i * 300 + (290 - im.height) // 2), im)
        de.text((30, 110 + i * 300 + 120), l, font=f2, fill=GOLD if i in (0, len(E) - 1) else CY)
    ev.save(os.path.join(O, f"{S}_evolution.png")); print("evo", ev.size)
