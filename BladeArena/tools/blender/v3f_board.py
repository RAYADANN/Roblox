# v3 final boards (PIL), same look as hv2_board (same bloom on every knife).
#   python3 v3f_board.py cmp <name> <ver> <title>  -> _wip/cmp_<name>_<ver>.jpg : skin hero + 3/4 low next to Unicorn/Grave/Galaxy/Dragon v2/Hunter v2
#   python3 v3f_board.py all | motion | joints | evo <name> <v1,v2,final> <title>
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
WD = "/home/claude/V3FIN/docs/references/weapons"; HV = os.path.join(WD, "v3_final"); RF = os.path.join(WD, "refs")
def font(sz):
    p = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
    return ImageFont.truetype(p, sz) if os.path.exists(p) else ImageFont.load_default()
F, f2, f3 = font(44), font(30), font(24)
LEN = {"unicorn": 0.361, "1_grave": 0.3458, "5_galaxy": 0.3344, "dfrost": 0.3351, "vampire": 0.3514, "rcA": 0.3692}
REFS = [("unicorn", "Unicorn (эталон)"), ("1_grave", "Grave (эталон)"), ("5_galaxy", "Galaxy (эталон)"),
        ("dfrost", "Dragon v2 Frost Demon"), ("vampire", "Hunter v2 Vampire")]
SK = [("1_fireice", "1  Twin Fang «Огонь и Лёд» / Fire & Ice"), ("2_phoenix", "2  Royal Stiletto «Перо феникса» / Phoenix Feather"),
      ("3_gargoyle", "3  Royal Stiletto «Горгулья» / Gargoyle")]
def alpha_of(im):
    col = im.crop((0, 0, 1, im.height)).resize((im.width, im.height))
    return ImageChops.difference(im, col).convert("L").point(lambda v: max(0, min(255, (v - 6) * 10)))
def cut(im, pad=0.02):
    a = alpha_of(im); rgba = im.convert("RGBA"); rgba.putalpha(a)
    bb = a.point(lambda v: 255 if v > 120 else 0).getbbox()
    p = int(pad * max(im.size)); return rgba.crop((max(0, bb[0] - p), max(0, bb[1] - p), min(im.width, bb[2] + p), min(im.height, bb[3] + p)))
def bg(w, h, top=(40, 56, 120), bot=(12, 16, 42)):
    t = Image.new("RGB", (w, h)); d = ImageDraw.Draw(t)
    for yy in range(h):
        k = yy / max(1, h - 1); d.line([(0, yy), (w, yy)], fill=tuple(int(top[i] + (bot[i] - top[i]) * k) for i in range(3)))
    return t
def bloom(im, amt=0.55):
    rgb = im.convert("RGB"); hi = rgb.point(lambda v: max(0, v - 170) * 3)
    gl = hi.filter(ImageFilter.GaussianBlur(14)); out = ImageChops.add(rgb, gl.point(lambda v: int(v * amt)))
    if im.mode == "RGBA": out = out.convert("RGBA"); out.putalpha(im.split()[3])
    return out
def ref(n, v): return Image.open(os.path.join(RF, f"{n}_{v}.png")).convert("RGB")
def tile(im, tw, th, lbl, col, top=50):
    t = bg(tw, th); r = min((tw - 30) / im.width, (th - top - 20) / im.height); j = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t.paste(j, ((tw - j.width) // 2, top + (th - top - j.height) // 2), j); d = ImageDraw.Draw(t); d.text((18, 10), lbl, font=f3, fill=col); return t
def side_rows(items, W, rowh=230, lab_w=470):
    PPM = min(min((W - lab_w - 40) / L, (rowh - 20) / (c.height / c.width * L)) for c, L, _, _ in items)
    rows = []
    for c, L, lbl, col in items:
        r = PPM * L / c.width; j = c.resize((max(1, int(c.width * r)), max(1, int(c.height * r))), Image.LANCZOS)
        row = bg(W, rowh, (34, 48, 104), (18, 24, 60)); row.paste(j, (lab_w + (W - lab_w - 20 - j.width) // 2, (rowh - j.height) // 2), j)
        ImageDraw.Draw(row).text((24, rowh // 2 - 16), lbl, font=f3, fill=col); rows.append(row)
    return rows
Y, C = (255, 214, 90), (120, 230, 255)

def cmp(name, ver, title):
    w = os.path.join(HV, "_wip"); st = json.load(open(os.path.join(w, f"{name}_{ver}_stats.json")))
    W = 3000; RH = 420; SH = 640; refs_side = [r for r in REFS] + ([("rcA", "Twin Fang Rainbow Crystal (одобрен)")] if "fireice" in name else [])
    cv = bg(W, 100 + RH + 10 + SH + 20 + (len(refs_side) + 1) * 200 + 30); d = ImageDraw.Draw(cv)
    d.text((40, 26), f"{title} — {ver}: рядом с эталонами (одинаковый bloom)   {st['TOTAL']} тр., длина {st['len']:.3f} м, ширина {st['wid']:.3f} м", font=f3, fill=(245, 240, 255))
    tw = (W - 20) // len(REFS)
    for i, (n, lbl) in enumerate(REFS):
        cv.paste(tile(bloom(cut(ref(n, "hero"))), tw - 8, RH, lbl, Y), (10 + i * tw, 100))
    y = 100 + RH + 10
    cv.paste(tile(bloom(cut(Image.open(os.path.join(w, f"{name}_{ver}_hero.png")).convert("RGB"))), 1490, SH, f"{ver}: hero", C), (10, y))
    cv.paste(tile(bloom(cut(Image.open(os.path.join(w, f"{name}_{ver}_low.png")).convert("RGB"))), W - 20 - 1500, SH, "3/4 снизу (как в руке)", C), (1510, y))
    items = [(cut(ref(n, "side"), 0.0), LEN[n], lbl, Y) for n, lbl in refs_side]
    items.append((cut(Image.open(os.path.join(w, f"{name}_{ver}_side.png")).convert("RGB"), 0.0), st["len"], f"{title.split('/')[0]} {ver}", C))
    y += SH + 20
    for r in side_rows([(bloom(c), L, l, col) for c, L, l, col in items], W - 20, 200): cv.paste(r, (10, y)); y += 200
    cv.save(os.path.join(w, f"cmp_{name}_{ver}.jpg"), quality=86); print("saved cmp", name, ver)

def all_board():
    lens = json.load(open(os.path.join(HV, "_len.json")))
    K = [(ref(n, "hero"), ref(n, "side"), LEN[n], lbl, Y) for n, lbl in REFS]
    K += [(Image.open(os.path.join(HV, f"{n}_hero.png")).convert("RGB"), Image.open(os.path.join(HV, f"{n}_side.png")).convert("RGB"), lens[n], lbl, C) for n, lbl in SK]
    W = 3000; cols = 5; tw = W // cols; th = 440
    cv = bg(W, 100 + th + 20 + 760 + 30 + 220 * len(K) + 20); d = ImageDraw.Draw(cv)
    d.text((40, 26), "BladeArena — v3 финал: Огонь и Лёд, Перо феникса, Горгулья рядом с эталонами (hero, 3/4 снизу, вид сбоку в одном масштабе)", font=f3, fill=(245, 240, 255))
    for i, (h, s, L, lbl, col) in enumerate(K[:5]):
        cv.paste(tile(bloom(cut(h)), tw - 12, th - 12, lbl, col), (i * tw + 6, 100 + 6))
    y = 100 + th + 20; sw = W // 3
    for i, (n, lbl) in enumerate(SK):
        hero = bloom(cut(Image.open(os.path.join(HV, f"{n}_hero.png")).convert("RGB")))
        low = bloom(cut(Image.open(os.path.join(HV, f"{n}_low.png")).convert("RGB")))
        cv.paste(tile(hero, sw - 12, 440, lbl, C), (i * sw + 6, y)); cv.paste(tile(low, sw - 12, 310, "3/4 снизу (как в руке)", C, top=40), (i * sw + 6, y + 446))
    y += 760 + 30
    for r in side_rows([(bloom(cut(s, 0.0)), L, lbl, col) for h, s, L, lbl, col in K], W - 20, 220): cv.paste(r, (10, y)); y += 220
    cv.save(os.path.join(HV, "all.png")); print("saved all", cv.size)

def motion(caps):
    w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
    cv = Image.new("RGB", (tw * 2 + 60, 90 + len(SK) * (th + 110)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
    dr.text((30, 22), "Подвижные части v3 финала: кадр A → кадр B (0,5 с)", font=F, fill=(245, 240, 255)); y = 90
    for n, lbl in SK:
        for i in range(2):
            im = bloom(Image.open(os.path.join(HV, "_wip", f"{n}_motion{i}.png")).convert("RGB")).resize((tw, th), Image.LANCZOS)
            cv.paste(im, (20 + i * (tw + 20), y)); dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f3, fill=Y)
        for j, line in enumerate(caps.get(n, "").split("\n")): dr.text((30, y + th + 10 + j * 32), line, font=f3, fill=(150, 235, 255))
        y += th + 110
    cv.save(os.path.join(HV, "motion.png")); print("saved motion")

def joints():
    J = os.path.join(HV, "_wip", "joints"); CW = 2800; RH = 300
    cv = Image.new("RGB", (CW + 120, 120 + len(SK) * (RH * 3 + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
    dr.text((30, 20), "v3 финал — ЦЕЛЬНОСТЬ: крупные стыки сбоку, сверху, снизу", font=f2, fill=(245, 240, 255)); y = 90
    for n, lbl in SK:
        dr.text((30, y), lbl, font=f2, fill=Y); y += 44
        for v in ("side", "top", "bottom"):
            p = os.path.join(J, f"{n}_final_{v}.png")
            if not os.path.exists(p): continue
            im = Image.open(p).convert("RGB")
            r = min(CW / im.width, RH / im.height); im = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
            cv.paste(im, (100 + (CW - im.width) // 2, y)); dr.text((24, y + RH // 2 - 14), {"side": "бок", "top": "верх", "bottom": "низ"}[v], font=f3, fill=C); y += RH
        y += 26
    cv.save(os.path.join(HV, "joints.png")); print("saved joints", cv.size)

def evo(name, vers, title):
    w = os.path.join(HV, "_wip"); ims = []
    for v in vers:
        p = os.path.join(w, f"{name}_{v}_side.png") if v != "final" else os.path.join(HV, f"{name}_side.png")
        ims.append((v, bloom(cut(Image.open(p).convert("RGB")))))
    tw = 900; th = 520; cv = bg(tw * len(ims) + 20, th + 90); d = ImageDraw.Draw(cv); d.text((30, 20), f"{title}: эволюция", font=f2, fill=(245, 240, 255))
    for i, (v, im) in enumerate(ims): cv.paste(tile(im, tw - 10, th, v, C), (10 + i * tw, 80))
    cv.save(os.path.join(w, f"evo_{name}.jpg"), quality=86)

def silhouettes():
    lens = json.load(open(os.path.join(HV, "_len.json"))); SW = 2400; rowh = 300
    S = [(n, lbl, lens[n]) for n, lbl in SK]
    sv = Image.new("RGB", (SW, 100 + rowh * len(S)), (236, 236, 240)); ds = ImageDraw.Draw(sv)
    ds.text((30, 24), "Силуэт-тест v3 финала: залиты чёрным, вид сбоку, один масштаб", font=f2, fill=(20, 20, 30))
    cuts = [cut(Image.open(os.path.join(HV, f"{n}_side.png")).convert("RGB"), 0.0) for n, _, _ in S]
    PPM = min(min((SW - 480) / L, 260 / (c.height / c.width * L)) for c, (n, l, L) in zip(cuts, S))
    for i, (c, (n, lbl, L)) in enumerate(zip(cuts, S)):
        a = c.split()[3].point(lambda v: 255 if v > 90 else 0); blk = Image.new("RGBA", c.size, (0, 0, 0, 255)); blk.putalpha(a)
        r = PPM * L / c.width; blk = blk.resize((int(c.width * r), int(c.height * r)), Image.LANCZOS)
        sv.paste(blk, (440 + (SW - 460 - blk.width) // 2, 100 + i * rowh + (rowh - blk.height) // 2), blk)
        ds.text((30, 100 + i * rowh + rowh // 2 - 18), lbl[:34], font=f3, fill=(20, 20, 30))
    sv.save(os.path.join(HV, "silhouettes.png")); print("saved silhouettes")

if __name__ == "__main__":
    a = sys.argv[1]
    if a == "cmp": cmp(sys.argv[2], sys.argv[3], sys.argv[4])
    elif a == "all": all_board(); silhouettes()
    elif a == "motion": motion(json.load(open(os.path.join(HV, "_wip", "motion_caps.json"), encoding="utf-8")))
    elif a == "joints": joints()
    elif a == "evo": evo(sys.argv[2], sys.argv[3].split(","), sys.argv[4])
