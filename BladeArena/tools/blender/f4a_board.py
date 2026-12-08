# v4 final A boards (PIL) — adapted from hv2_board.py.
#   python3 hv2_board.py cmp <name> <ver> <title>   -> _wip/cmp_<name>_<ver>.jpg : skin hero/low next to Grave, Galaxy, Unicorn heroes + side views in one scale
#   python3 hv2_board.py all                       -> all.png (base + Grave/Galaxy/Unicorn + 5 skins: hero, then side in one scale) + silhouettes.png
#   python3 hv2_board.py motion                    -> motion.png ;  joints -> joints.png ;  evo <name> -> _wip/evo_<name>.jpg
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
WD = "/home/claude/F4A/docs/references/weapons"; HV = os.path.join(WD, "v4_final_a"); RF = os.path.join(WD, "refs")
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(44), font(30), font(24)
LEN = {"I_hunter": 0.3265, "1_grave": 0.3458, "5_galaxy": 0.3344, "unicorn": 0.361, "A_kunai": 0.3449, "M_dragon": 0.3588}
SK = [("k1_gingerbread", "K1  Gingerbread / Пряничный"), ("k2_kitsune", "K2  Kitsune / Кицунэ"), ("k3_void", "K3  Void / Пустота"),
      ("k4_cotton", "K4  Cotton Candy / Сахарная вата"), ("k5_lights", "K5  Holiday Lights / Гирлянда"),
      ("d1_sakura", "D1  Sakura / Сакура"), ("d2_firework", "D2  Firework / Салют"), ("d3_zombie", "D3  Zombie Hand / Рука зомби")]
REFS = [("A_kunai", "БАЗА  A Kunai v3"), ("1_grave", "Grave (эталон)"), ("5_galaxy", "Galaxy (эталон)"), ("unicorn", "Unicorn (эталон)")]
REFS_M = [("M_dragon", "БАЗА  M Dragon v5"), ("1_grave", "Grave (эталон)"), ("5_galaxy", "Galaxy (эталон)"), ("unicorn", "Unicorn (эталон)")]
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
    """same soft bloom for every knife on a board (post effect, as on the approved boards)."""
    rgb = im.convert("RGB"); hi = rgb.point(lambda v: max(0, v - 170) * 3)
    gl = hi.filter(ImageFilter.GaussianBlur(14)); out = ImageChops.add(rgb, gl.point(lambda v: int(v * amt)))
    if im.mode == "RGBA": out = out.convert("RGBA"); out.putalpha(im.split()[3])
    return out
def ref(n, v): return Image.open(os.path.join(RF, f"{n}_{v}.png")).convert("RGB")
def tile(im, tw, th, lbl, col, top=50):
    t = bg(tw, th); r = min((tw - 30) / im.width, (th - top - 20) / im.height); j = im.resize((int(im.width * r), int(im.height * r)), Image.LANCZOS)
    t.paste(j, ((tw - j.width) // 2, top + (th - top - j.height) // 2), j); d = ImageDraw.Draw(t); d.text((18, 10), lbl, font=f2, fill=col); return t
def side_rows(items, W, rowh=260, lab_w=430):
    """items: [(rgba_cut, length_m, label, colour)] -> list of row images in one scale."""
    PPM = min(min((W - lab_w - 40) / L, (rowh - 20) / (c.height / c.width * L)) for c, L, _, _ in items)
    rows = []
    for c, L, lbl, col in items:
        r = PPM * L / c.width; j = c.resize((max(1, int(c.width * r)), max(1, int(c.height * r))), Image.LANCZOS)
        row = bg(W, rowh, (34, 48, 104), (18, 24, 60)); row.paste(j, (lab_w + (W - lab_w - 20 - j.width) // 2, (rowh - j.height) // 2), j)
        ImageDraw.Draw(row).text((24, rowh // 2 - 18), lbl, font=f2, fill=col); rows.append(row)
    return rows
Y, C = (255, 214, 90), (120, 230, 255)

def cmp(name, ver, title):
    w = os.path.join(HV, "_wip"); st = json.load(open(os.path.join(w, f"{name}_{ver}_stats.json")))
    W = 3000; cv = bg(W, 100 + 560 + 20 + 5 * 230 + 30); d = ImageDraw.Draw(cv)
    d.text((40, 26), f"{title} — {ver}: рядом с эталонами Grave / Galaxy / Unicorn (одинаковый bloom)   {st['TOTAL']} тр., длина {st['len']:.3f} м, ширина {st['wid']:.3f} м", font=f3 if len(title) > 30 else F, fill=(245, 240, 255))
    x = 0
    for n, lbl in REFS[1:]:
        cv.paste(tile(bloom(cut(ref(n, "hero"))), 560, 560, lbl, Y), (10 + x, 100)); x += 570
    cv.paste(tile(bloom(cut(Image.open(os.path.join(w, f"{name}_{ver}_hero.png")).convert("RGB"))), 640, 560, "hero", C), (10 + x, 100)); x += 650
    lp = os.path.join(w, f"{name}_{ver}_low.png"); lt = "3/4 снизу (как в руке)"
    if not os.path.exists(lp): lp = os.path.join(w, f"{name}_{ver}_side.png"); lt = "сбоку"
    cv.paste(tile(bloom(cut(Image.open(lp).convert("RGB"))), W - 20 - x, 560, lt, C), (10 + x, 100))
    items = [(cut(ref(n, "side"), 0.0), LEN[n], lbl, Y) for n, lbl in (REFS_M if name.startswith("d") else REFS)]
    items.append((cut(Image.open(os.path.join(w, f"{name}_{ver}_side.png")).convert("RGB"), 0.0), st["len"], f"{title.split('/')[0]} {ver}", C))
    y = 100 + 560 + 20
    for r in side_rows([(bloom(c), L, l, col) for c, L, l, col in items], W - 20, 230): cv.paste(r, (10, y)); y += 230
    cv.save(os.path.join(w, f"cmp_{name}_{ver}.jpg"), quality=86); print("saved cmp", name, ver)

def all_board():
    lens = json.load(open(os.path.join(HV, "_len.json")))
    K = [(ref(n, "hero"), ref(n, "side"), LEN[n], lbl, Y) for n, lbl in REFS + REFS_M[:1]]
    K += [(Image.open(os.path.join(HV, f"{n}_hero.png")).convert("RGB"), Image.open(os.path.join(HV, f"{n}_side.png")).convert("RGB"), lens[n], lbl, C) for n, lbl in SK]
    W = 3000; cols = 4; tw = W // cols; th = 560; nrow = (len(K) + cols - 1) // cols
    cv = bg(W, 100 + th * nrow + 40 + 250 * len(K) + 20); d = ImageDraw.Draw(cv)
    d.text((40, 26), "BladeArena — v4 final A: базы A Kunai / M Dragon, эталоны Grave / Galaxy / Unicorn и 8 финальных скинов (hero + вид сбоку в одном масштабе)", font=f2, fill=(245, 240, 255))
    for i, (h, s, L, lbl, col) in enumerate(K):
        cv.paste(tile(bloom(cut(h)), tw - 12, th - 12, lbl, col), ((i % cols) * tw + 6, 100 + (i // cols) * th + 6))
    y = 100 + th * nrow + 40
    for r in side_rows([(bloom(cut(s, 0.0)), L, lbl, col) for h, s, L, lbl, col in K], W - 20, 250): cv.paste(r, (10, y)); y += 250
    cv.save(os.path.join(HV, "all.png")); print("saved all", cv.size)
    # silhouettes
    S = [K[0]] + K[5:10] + [K[4]] + K[10:]; SW = 2400; rowh = 300
    sv = Image.new("RGB", (SW, 100 + rowh * len(S)), (236, 236, 240)); ds = ImageDraw.Draw(sv)
    ds.text((30, 24), "Силуэт-тест v4 final A: базы и 8 скинов, залиты чёрным, вид сбоку, один масштаб", font=f2, fill=(20, 20, 30))
    cuts = [cut(s, 0.0) for h, s, L, lbl, col in S]
    PPM = min(min((SW - 480) / L, 260 / (c.height / c.width * L)) for c, (h, s, L, lbl, col) in zip(cuts, S))
    for i, (c, (h, s, L, lbl, col)) in enumerate(zip(cuts, S)):
        a = c.split()[3].point(lambda v: 255 if v > 90 else 0); blk = Image.new("RGBA", c.size, (0, 0, 0, 255)); blk.putalpha(a)
        r = PPM * L / c.width; blk = blk.resize((int(c.width * r), int(c.height * r)), Image.LANCZOS)
        sv.paste(blk, (440 + (SW - 460 - blk.width) // 2, 100 + i * rowh + (rowh - blk.height) // 2), blk)
        ds.text((30, 100 + i * rowh + rowh // 2 - 18), lbl, font=f3, fill=(150, 90, 0) if lbl.startswith("БАЗА") else (20, 20, 30))
    sv.save(os.path.join(HV, "silhouettes.png")); print("saved silhouettes")

def motion(caps):
    w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
    cv = Image.new("RGB", (tw * 2 + 60, 90 + len(SK) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
    dr.text((30, 22), "Подвижные части v4 final A: кадр A → кадр B (0,5 с)", font=F, fill=(245, 240, 255)); y = 90
    for n, lbl in SK:
        for i in range(2):
            im = bloom(Image.open(os.path.join(HV, "_wip", f"{n}_motion{i}.png")).convert("RGB")).resize((tw, th), Image.LANCZOS)
            cv.paste(im, (20 + i * (tw + 20), y)); dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=Y)
        dr.text((30, y + th + 12), caps.get(n, ""), font=f3, fill=(150, 235, 255)); y += th + 70
    cv.save(os.path.join(HV, "motion.png")); print("saved motion")

def joints():
    J = os.path.join(HV, "_wip", "joints"); CW = 2800; RH = 300
    cv = Image.new("RGB", (CW + 120, 120 + len(SK) * (RH * 3 + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
    dr.text((30, 20), "v4 final A — ЦЕЛЬНОСТЬ: крупные стыки сбоку, сверху, снизу (навершие → рукоять → гарда → клинок)", font=f2, fill=(245, 240, 255)); y = 90
    for n, lbl in SK:
        dr.text((30, y), lbl, font=f2, fill=Y); y += 44
        for v in ("side", "top", "bottom"):
            p = os.path.join(J, f"{n}_final_{v}.png")
            if not os.path.exists(p): continue
            im = Image.open(p).convert("RGB")
            if v != "side": im = im.crop((0, 0, int(im.width * 0.62), im.height))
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

if __name__ == "__main__":
    a = sys.argv[1]
    if a == "cmp": cmp(sys.argv[2], sys.argv[3], sys.argv[4])
    elif a == "all": all_board()
    elif a == "motion": motion(json.load(open(os.path.join(HV, "_wip", "motion_caps.json"), encoding="utf-8")))
    elif a == "joints": joints()
    elif a == "evo": evo(sys.argv[2], sys.argv[3].split(","), sys.argv[4])
