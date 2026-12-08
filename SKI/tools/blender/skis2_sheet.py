# Compose sheets after the 21:03 widening (3d-skis2): python3 tools/blender/skis2_sheet.py  (cwd = SKI root)
#   batch 2 sheet  -> docs/reports/shots/skis_batch2_sheet.jpg  (renders in docs/reports/shots/skis2/)
#   batch 1 mannequin (wide) -> docs/reports/shots/skis_batch1_wide_mannequin.jpg (renders in docs/reports/shots/skis1/)
import os, sys
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skis1_spec as S
from skis1_sheet import grad, put, label, FB, FR, FC, FCR, RC, OUT

SP = 2.6


def sheet(ids, sh, title, sub, out):
    top = Image.open(os.path.join(sh, "sheet_top.png")).convert("RGBA")
    W = 3000; th = top.height; cols = 4 if len(ids) <= 8 else 6; rows = (len(ids) + cols - 1) // cols; cw = W // cols; chh = int(cw * 0.75)
    H = 140 + th + 110 + rows * (chh + 100) + 30
    cv = grad(W, H); d = ImageDraw.Draw(cv)
    d.text((40, 34), title, font=ImageFont.truetype(FC, 46), fill="#FFFFFF")
    d.text((42, 96), sub, font=ImageFont.truetype(FCR, 24), fill="#9FB0D0")
    put(cv, top, (0, 140)); d = ImageDraw.Draw(cv); f1 = ImageFont.truetype(FB, 30); f2 = ImageFont.truetype(FB, 20); f3 = ImageFont.truetype(FR, 18)
    osc = len(ids) * SP + 0.4
    for i, pid in enumerate(ids):
        P = S.BY_ID[pid]; cx = W / 2 + (i - (len(ids) - 1) / 2) * SP * (W / osc)
        label(d, cx, 140 + th + 12, P["Name"], P["Rarity"], ImageFont.truetype(FB, 24), f2); d.text((cx, 140 + th + 76), pid, font=f3, fill="#6F7FA0", anchor="mt")
    y0 = 140 + th + 110
    for i, pid in enumerate(ids):
        P = S.BY_ID[pid]; c, r = i % cols, i // cols; x = c * cw; y = y0 + r * (chh + 100)
        d.rounded_rectangle([x + 10, y + 4, x + cw - 10, y + chh + 90], 18, outline=RC[P["Rarity"]] + "55", width=2)
        put(cv, Image.open(os.path.join(sh, "hero_" + pid + ".png")).convert("RGBA"), (x, y), (cw, chh))
        d = ImageDraw.Draw(cv); label(d, x + cw // 2, y + chh + 2, P["Name"], P["Rarity"], f1, f2)
    cv.convert("RGB").save(os.path.join(OUT, out), quality=88); print(out, cv.size)


def mannequin(pids, sh, out):
    mv = grad(1900, 1100 * len(pids)); dm = ImageDraw.Draw(mv)
    for k, pid in enumerate(pids):
        y = k * 1100; P = S.BY_ID[pid]
        a = Image.open(os.path.join(sh, "mannequin_" + pid + ".png")).convert("RGBA"); b = Image.open(os.path.join(sh, "mannequin_back_" + pid + ".png")).convert("RGBA")
        dm.text((30, y + 20), "Ширина x%.1f (талия %.2f, нос %.2f stud): %s на эталонном R15" % (S.W_SCALE, 2 * S.half_width(0, P), 2 * S.half_width(-2.15, P), P["Name"]), font=ImageFont.truetype(FC, 34), fill="#FFFFFF")
        put(mv, a, (0, y + 80), (900, 1000), 0.15); put(mv, b, (950, y + 230), (900, 700), 0.15)
        dm = ImageDraw.Draw(mv); dm.text((960, y + 940), "Вид сзади-сверху (как игровая камера)", font=ImageFont.truetype(FCR, 22), fill="#9FB0D0")
    mv.convert("RGB").save(os.path.join(OUT, out), quality=88); print(out)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "b2"):
        sheet([p["Id"] for p in S.PAIRS2], "docs/reports/shots/skis2", "SKI — лыжи, партия 2 (Order 9–19) + палки, ширина ≈0.6",
              "Сверху: топшиты (левая | правая) и палки. Ниже: витрина 3/4. Legendary/Mythic — фантазийные формы, крепление то же.", "skis_batch2_sheet.jpg")
    if what in ("all", "m1"):
        mannequin(["Ski01", "Ski07"], "docs/reports/shots/skis1", "skis_batch1_wide_mannequin.jpg")
    if what == "b1":
        sheet([p["Id"] for p in S.PAIRS], "docs/reports/shots/skis1", "SKI — лыжи, партия 1 (Order 1–8), ширина ≈0.6", "Топшиты и витрина 3/4 после расширения.", "skis_batch1_sheet_wide.jpg")
