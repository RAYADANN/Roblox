# Unicorn boards (PIL): unicorn_final.png (hero next to Grave + Galaxy + Whirlwind, side views to scale, FP 3/4-below view, motion),
# unicorn_motion.png, unicorn_evolution.png.  usage: python mpw_collage.py <BladeArena root>
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
R = sys.argv[1]; W_ = os.path.join(R, "docs/references/weapons"); O = os.path.join(W_, "masterpiece/unicorn")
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
# ---------- final board
WW = 3000; cv = bg(WW, 3000, (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
d.text((40, 24), "BladeArena — скин-шедевр Royal Stiletto «Unicorn / Единорог» (финал) рядом с Grave, Galaxy и «Вихрем»", font=F, fill=(245, 240, 255))
d.text((40, 84), "одинаковый рендер и bloom у всех; ниже — вид сбоку в одном масштабе, 3/4 снизу (как в руке) и движение", font=f3, fill=(170, 190, 230))
H = [(os.path.join(O, "unicorn_hero.png"), "ФИНАЛ  Unicorn", (255, 214, 90)), (os.path.join(W_, "kunai_skins/1_grave_hero.png"), "эталон  Grave", (120, 230, 255)),
     (os.path.join(W_, "kunai_skins_v2/5_galaxy_hero.png"), "эталон  Galaxy", (120, 230, 255)),
     (os.path.join(W_, "masterpiece/whirlwind/whirlwind_hero.png"), "шедевр  Вихрь", (120, 230, 255))]
tw = WW // 4
for i, (p, l, c) in enumerate(H): cv.paste(tile(p, tw - 12, 760, l, c), (i * tw + 6, 130))
LEN = {"unicorn": json.load(open(os.path.join(O, "_wip/_stats.json")))["len"], "whirlwind": json.load(open(os.path.join(W_, "masterpiece/whirlwind/_wip/_stats.json")))["len"]}
LEN["grave"] = json.load(open(os.path.join(W_, "kunai_skins/_len.json")))["1_grave"]; LEN["galaxy"] = json.load(open(os.path.join(W_, "kunai_skins_v2/_len.json")))["5_galaxy"]
S = [(os.path.join(O, "unicorn_side.png"), "unicorn", "Unicorn"), (os.path.join(W_, "kunai_skins/1_grave_side.png"), "grave", "Grave"),
     (os.path.join(W_, "kunai_skins_v2/5_galaxy_side.png"), "galaxy", "Galaxy"), (os.path.join(W_, "masterpiece/whirlwind/whirlwind_side.png"), "whirlwind", "Вихрь")]
crops = {k: cut(bloom(Image.open(p).convert("RGB")), 0.0) for p, k, _ in S}
PPM = min((WW - 520) / max(LEN.values()), min(300 / (c.height / c.width * LEN[k]) for k, c in crops.items()))
y = 910
for p, k, l in S:
    im = crops[k]; r = PPM * LEN[k] / im.width; im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    row = bg(WW - 20, 322, (34, 48, 104), (18, 24, 60)); row.paste(im, (480 + (WW - 500 - im.width) // 2, (322 - im.height) // 2), im)
    cv.paste(row, (10, y)); d.text((40, y + 120), l, font=f2, fill=(255, 214, 90) if k == "unicorn" else (120, 230, 255))
    d.text((40, y + 165), f"{LEN[k]:.3f} м", font=f3, fill=(170, 190, 230)); y += 330
lw = 1100; cv.paste(tile(os.path.join(O, "unicorn_low.png"), lw, 700, "3/4 снизу — как в руке от 1-го лица", (255, 214, 90)), (10, y + 10))
mw = (WW - lw - 40) // 2
for i in range(2):
    cv.paste(tile(os.path.join(O, f"_wip/motion_hero{i}.png"), mw, 700, f"движение — кадр {'A' if i == 0 else 'B (+0,5 с)'}", (150, 235, 255)), (lw + 20 + i * (mw + 10), y + 10))
cv = cv.crop((0, 0, WW, y + 720)); cv.save(os.path.join(O, "unicorn_final.png")); print("final", cv.size)
# ---------- motion sheet
w, h = 1400, 875; s = 0.62; tw2, th2 = int(w * s), int(h * s)
mv = bg(tw2 * 2 + 60, 120 + th2 + 200, (22, 28, 64), (8, 10, 26)); dm = ImageDraw.Draw(mv)
dm.text((30, 22), "Unicorn — подвижные части: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
for i in range(2):
    im = Image.open(os.path.join(O, f"_wip/motion{i}.png")).convert("RGB").resize((tw2, th2), Image.LANCZOS)
    mv.paste(im, (20 + i * (tw2 + 20), 100)); dm.text((30 + i * (tw2 + 20), 108), "A" if i == 0 else "B", font=f2, fill=(255, 214, 90))
for j, cap in enumerate(["Unicorn_Anim_Mane — Sway ±7° вокруг гребня (Z), 1,2 Гц: радужная грива струится",
                         "Unicorn_Anim_Sparkles — Orbit 110°/с вокруг оси рога (Y), в полёте ×2,5: искры бегут по спирали",
                         "Unicorn_Anim_Crystal — Pulse ×1,14, 1,6 Гц: камень-корона у основания рога вспыхивает"]):
    dm.text((30, 120 + th2 + 20 + j * 50), cap, font=f3, fill=(150, 235, 255))
mv.save(os.path.join(O, "unicorn_motion.png")); print("motion", mv.size)
# ---------- evolution
E = [(os.path.join(W_, "masterpiece/_wip2/S3_unicorn_side.png"), "концепт S3"), (os.path.join(O, "_wip/v1_side.png"), "v1"),
     (os.path.join(O, "_wip/v2_side.png"), "v2"), (os.path.join(O, "_wip/v3_side.png"), "v3"), (os.path.join(O, "_wip/v4_side.png"), "v4"),
     (os.path.join(O, "unicorn_side.png"), "ФИНАЛ (v4 + запечка 2048)")]
ev = bg(2400, 110 + 300 * len(E), (22, 28, 64), (8, 10, 26)); de = ImageDraw.Draw(ev)
de.text((30, 24), "Unicorn — эволюция: концепт → v1 → v2 → v3 → v4 → финал (вид сбоку)", font=F, fill=(245, 240, 255))
for i, (p, l) in enumerate(E):
    im = cut(Image.open(p).convert("RGB"), 0.0); r = min(1900 / im.width, 280 / im.height)
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    ev.paste(im, (460 + (1900 - im.width) // 2, 110 + i * 300 + (290 - im.height) // 2), im)
    de.text((30, 110 + i * 300 + 120), l, font=f2, fill=(255, 214, 90) if i in (0, len(E) - 1) else (120, 230, 255))
ev.save(os.path.join(O, "unicorn_evolution.png")); print("evo", ev.size)
