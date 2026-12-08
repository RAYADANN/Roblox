# Tactical v2 boards (PIL).
#   python3 tv2_collage.py <root> cmp <skin> <ver>      -> tactical_v2/_wip/cmp_<skin>_<ver>.jpg  (hero + side to scale next to Ripper / Grave / Unicorn)
#   python3 tv2_collage.py <root> all                   -> tactical_v2/all.png     (3 finals: hero, side to scale, 3/4 below, + Ripper/Grave/Unicorn)
#   python3 tv2_collage.py <root> motion                -> tactical_v2/motion.png  (frame A / frame B of every moving part)
#   python3 tv2_collage.py <root> joints                -> tactical_v2/joints.png  (top / bottom / back close-ups of every final)
#   python3 tv2_collage.py <root> evo                   -> tactical_v2/_wip/evolution.jpg (concept -> iterations -> final per skin)
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
R = sys.argv[1]; MODE = sys.argv[2]; W_ = os.path.join(R, "docs/references/weapons"); O = os.path.join(W_, "tactical_v2"); WP = os.path.join(O, "_wip")
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(46), font(30), font(23)
GOLD, CY = (255, 200, 80), (120, 230, 255)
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
def tile(path, w, h, lbl, col=CY, glow=True):
    im = Image.open(path).convert("RGB")
    if glow: im = bloom(im)
    im = cut(im); r = min((w - 30) / im.width, (h - 70) / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t = bg(w, h); t.paste(im, ((w - im.width) // 2, 50 + (h - 50 - im.height) // 2), im)
    ImageDraw.Draw(t).text((20, 12), lbl, font=f2, fill=col); return t
def ztile(path, w, h, lbl, col=CY):
    im = bloom(Image.open(path).convert("RGB")); r = min(w / im.width, (h - 50) / im.height)
    im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t = bg(w, h); t.paste(im, ((w - im.width) // 2, 50 + (h - 50 - im.height) // 2))
    ImageDraw.Draw(t).text((20, 12), lbl, font=f2, fill=col); return t
REFH = [(os.path.join(W_, "masterpiece/ripper/ripper_hero.png"), "шедевр  Ripper"), (os.path.join(W_, "kunai_skins/1_grave_hero.png"), "эталон  Grave"),
        (os.path.join(W_, "masterpiece/unicorn/unicorn_hero.png"), "шедевр  Unicorn")]
LEN = {"ripper": 0.366, "grave": 0.3458, "unicorn": 0.3611}
REFS = [(os.path.join(W_, "masterpiece/ripper/ripper_side.png"), "ripper", "Ripper"), (os.path.join(W_, "kunai_skins/1_grave_side.png"), "grave", "Grave"),
        (os.path.join(W_, "masterpiece/unicorn/unicorn_side.png"), "unicorn", "Unicorn")]
RU = {"mummy": "Mummy / Мумия", "roboclaw": "Robo Claw / Робо-клешня", "kraken": "Kraken / Щупальце кракена"}
def sides(cv, d, S, y, WW, mine=()):
    crops = {k: cut(bloom(Image.open(p).convert("RGB")), 0.0) for p, k, _ in S}
    PPM = min((WW - 520) / max(LEN[k] for _, k, _ in S), min(280 / (c.height / c.width * LEN[k]) for k, c in crops.items()))
    for p, k, l in S:
        im = crops[k]; r = PPM * LEN[k] / im.width; im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
        row = bg(WW - 20, 300, (34, 48, 104), (18, 24, 60)); row.paste(im, (480 + (WW - 500 - im.width) // 2, (300 - im.height) // 2), im)
        cv.paste(row, (10, y)); d.text((40, y + 110), l, font=f2, fill=GOLD if k in mine else CY)
        d.text((40, y + 155), f"{LEN[k]:.3f} м", font=f3, fill=(170, 190, 230)); y += 308
    return y
def stat(skin, ver):
    p = os.path.join(WP, f"{skin}_{ver}_stats.json")
    return json.load(open(p)) if os.path.exists(p) else {}

if MODE == "cmp":
    skin, ver = sys.argv[3], sys.argv[4]; st = stat(skin, ver); LEN[skin] = st.get("len", 0.37)
    WW = 3000; cv = bg(WW, 3000, (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 20), f"{RU[skin]} {ver} — рядом с Ripper / Grave / Unicorn (одинаковый bloom)", font=F, fill=(245, 240, 255))
    d.text((40, 78), f"{st.get('TOTAL', '?')} тр., длина {st.get('len', 0):.3f} м, ширина {st.get('wid', 0):.3f} м", font=f3, fill=(190, 200, 240))
    tw = WW // 4; cv.paste(tile(os.path.join(WP, f"{skin}_{ver}_hero.png"), tw - 10, 640, f"{skin} {ver}", GOLD), (5, 120))
    for i, (p, l) in enumerate(REFH): cv.paste(tile(p, tw - 10, 640, l), (5 + tw * (i + 1), 120))
    y = sides(cv, d, [(os.path.join(WP, f"{skin}_{ver}_side.png"), skin, f"{skin} {ver}")] + REFS, 780, WW, mine=(skin,))
    lowp = os.path.join(WP, f"{skin}_{ver}_low.png")
    if os.path.exists(lowp): cv.paste(tile(lowp, 1100, 640, "3/4 снизу — как в руке от 1-го лица", GOLD), (10, y + 10)); y += 660
    cv = cv.crop((0, 0, WW, y + 10)); cv.save(os.path.join(WP, f"cmp_{skin}_{ver}.jpg"), quality=88); print("cmp", cv.size)

SK = ["mummy", "roboclaw", "kraken"]
if MODE == "all":
    for s in SK: LEN[s] = json.load(open(os.path.join(WP, f"{s}_final_stats.json")))["len"]
    WW = 3600; cv = bg(WW, 5200, (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 20), "BladeArena — Tactical v2: три скина-шедевра (финал, запечка 2048) рядом с эталонами", font=F, fill=(245, 240, 255))
    d.text((40, 80), "одинаковый рендер и bloom; ниже — вид сбоку в одном масштабе, 3/4 снизу (как в руке от 1-го лица)", font=f3, fill=(190, 200, 240))
    tw = WW // 3
    for i, s in enumerate(SK):
        st = json.load(open(os.path.join(WP, f"{s}_final_stats.json")))
        cv.paste(tile(os.path.join(O, f"{s}_hero.png"), tw - 12, 820, f"ФИНАЛ  {RU[s]}", GOLD), (6 + tw * i, 130))
        d.text((30 + tw * i, 905), f"{st['TOTAL']} тр. · {st['len']:.3f} м", font=f3, fill=(200, 210, 240))
    tw2 = WW // 3
    for i, (p, l) in enumerate(REFH): cv.paste(tile(p, tw2 - 12, 520, l), (6 + tw2 * i, 960))
    y = sides(cv, d, [(os.path.join(O, f"{s}_side.png"), s, RU[s].split(" / ")[0]) for s in SK] + REFS, 1500, WW, mine=SK)
    for i, s in enumerate(SK): cv.paste(tile(os.path.join(O, f"{s}_low.png"), tw - 12, 720, f"3/4 снизу (FP) — {RU[s].split(' / ')[1]}", GOLD), (6 + tw * i, y + 10))
    cv = cv.crop((0, 0, WW, y + 740)); cv.save(os.path.join(O, "all.png")); print("all", cv.size)

if MODE == "motion":
    WW = 3000; H = 760; cv = bg(WW, 150 + 3 * (H * 2 + 70), (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 20), "Tactical v2 — движение: кадр A (покой) и кадр B (+амплитуда / +0,5 с) для каждой Anim-части", font=F, fill=(245, 240, 255))
    y = 110
    for s in SK:
        parts = json.load(open(os.path.join(R, "assets/models/tactical_v2/anim_parts.json"), encoding="utf-8"))
        mine = {k: v for k, v in parts.items() if k.lower().startswith(s)}
        desc = "; ".join(f"{k.split('_Anim_')[1]}: {v['Anim']} " + (f"{v.get('Speed')}°/с" if v['Anim'] == 'Spin' else f"±{abs(v.get('Amp', 0))}{'°' if v['Anim'] == 'Sway' else ''} {v.get('Freq', '')} Гц") for k, v in mine.items())
        d.text((40, y), f"{RU[s]} — {desc}", font=f2, fill=GOLD); y += 50
        for i in range(2):
            cv.paste(ztile(os.path.join(WP, f"{s}_motion{i}.png"), WW // 2 - 15, H, f"сбоку — кадр {'A' if i == 0 else 'B'}"), (10 + i * (WW // 2), y))
        y += H + 10
        for i in range(2):
            cv.paste(ztile(os.path.join(WP, f"{s}_motion_hero{i}.png"), WW // 2 - 15, H, f"3/4 — кадр {'A' if i == 0 else 'B'}"), (10 + i * (WW // 2), y))
        y += H + 10
    cv = cv.crop((0, 0, WW, y)); cv.save(os.path.join(O, "motion.png")); print("motion", cv.size)

if MODE == "joints":
    WW = 3000; H = 560; cv = bg(WW, 150 + 3 * (H + 60), (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 20), "Tactical v2 — цельность: стыки сверху (обух), снизу (лезвие) и сзади (обратная сторона)", font=F, fill=(245, 240, 255))
    y = 100
    for s in SK:
        d.text((40, y), RU[s], font=f2, fill=GOLD); y += 46
        for i, v in enumerate(("top", "bottom", "back")):
            lbl = {"top": "сверху (обух)", "bottom": "снизу (лезвие)", "back": "обратная сторона"}[v]
            cv.paste(ztile(os.path.join(WP, f"{s}_joint_{v}.png"), WW // 3 - 14, H, lbl), (8 + i * (WW // 3), y))
        y += H + 14
    cv = cv.crop((0, 0, WW, y)); cv.save(os.path.join(O, "joints.png")); print("joints", cv.size)

if MODE == "evo":
    rows = json.loads(sys.argv[3])     # {"mummy": ["v1","v2",...], ...}
    WW = 3000; cv = bg(WW, 4000, (22, 28, 64), (8, 10, 26)); d = ImageDraw.Draw(cv)
    d.text((40, 20), "Tactical v2 — эволюция: концепт → итерации → финал", font=F, fill=(245, 240, 255)); y = 100
    for s, vers in rows.items():
        items = [(os.path.join(WP, f"concept_{s}.png"), "концепт")] + [(os.path.join(WP, f"{s}_{v}_side.png"), v) for v in vers] + [(os.path.join(O, f"{s}_side.png"), "ФИНАЛ")]
        items = [it for it in items if os.path.exists(it[0])]
        tw = WW // len(items)
        d.text((40, y), RU[s], font=f2, fill=GOLD); y += 44
        for i, (p, l) in enumerate(items): cv.paste(tile(p, tw - 10, 330, l, GOLD if l == "ФИНАЛ" else CY), (5 + i * tw, y))
        y += 345
    cv = cv.crop((0, 0, WW, y)); cv.save(os.path.join(WP, "evolution.jpg"), quality=88); print("evo", cv.size)
