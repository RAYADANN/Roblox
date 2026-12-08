# Compose SKI batch 1 showcase sheet (dark gradient + bloom). python3 tools/blender/skis1_sheet.py  (cwd = SKI root)
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skis1_spec as S

SH = "docs/reports/shots/skis1"; OUT = "docs/reports/shots"
FB = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"; FR = "/usr/share/fonts/truetype/google-fonts/Poppins-Medium.ttf"
FC = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; FCR = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"  # Cyrillic
RC = {"Common": "#C3CCD6", "Uncommon": "#5BE37D", "Rare": "#4AA8FF", "Epic": "#B45CFF", "Legendary": "#FFB020", "Mythic": "#FF4F6D", "Secret": "#FFFFFF"}


def grad(w, h, top=(10, 14, 28), bot=(26, 33, 64)):
    a = np.linspace(0, 1, h)[:, None, None]; t = np.array(top)[None, None, :]; b = np.array(bot)[None, None, :]
    arr = (t + (b - t) * a).repeat(w, 1)
    yy, xx = np.mgrid[0:h, 0:w]; r = np.sqrt(((xx - w / 2) / (w * 0.6)) ** 2 + ((yy - h * 0.45) / (h * 0.6)) ** 2)
    arr = arr + (np.clip(1 - r, 0, 1) ** 2 * 26)[:, :, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")


def bloom(im, thr=0.78, rad=16, k=0.55):
    rgb = np.asarray(im.convert("RGB")).astype(np.float32) / 255; a = np.asarray(im.split()[-1]).astype(np.float32)[:, :, None] / 255
    lum = rgb.max(2, keepdims=True); m = np.clip((lum - thr) / (1 - thr), 0, 1) * rgb * a
    g = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(rad))
    return g, k


def put(canvas, im, xy, size=None, kk=None):
    if size: im = im.resize(size, Image.LANCZOS)
    g, k = bloom(im)
    k = kk if kk is not None else k
    canvas.alpha_composite(im, xy)
    glow = Image.new("RGB", canvas.size, (0, 0, 0)); glow.paste(g, xy)
    base = canvas.convert("RGB"); out = ImageChops.add(base, Image.eval(glow, lambda v: int(v * k)))
    canvas.paste(out.convert("RGBA"), (0, 0))


def label(d, cx, y, name, rar, f1, f2):
    d.text((cx, y), name, font=f1, fill="#FFFFFF", anchor="mt")
    d.text((cx, y + f1.size + 6), rar.upper(), font=f2, fill=RC[rar], anchor="mt")


def main():
    W = 2400; ids = [p["Id"] for p in S.PAIRS]; H = 140 + 840 + 110 + 2 * (450 + 100) + 30
    cv = grad(W, H); d = ImageDraw.Draw(cv)
    d.text((40, 34), "SKI — лыжи, партия 1 (Order 1–8) + палки в комплекте", font=ImageFont.truetype(FC, 42), fill="#FFFFFF")
    d.text((42, 92), "Сверху: топшиты (левая | правая лыжа) и палки. Ниже: витрина 3/4. Подпись: имя / редкость / Id.", font=ImageFont.truetype(FCR, 22), fill="#9FB0D0")
    top = Image.open(os.path.join(SH, "sheet_top.png")).convert("RGBA"); put(cv, top, (0, 140))
    d = ImageDraw.Draw(cv); f1 = ImageFont.truetype(FB, 30); f2 = ImageFont.truetype(FB, 20); f3 = ImageFont.truetype(FR, 18)
    for i, pid in enumerate(ids):
        P = S.BY_ID[pid]; cx = W / 2 + (i - 3.5) * 2.15 * (W / 17.6)
        label(d, cx, 140 + 840 + 12, P["Name"], P["Rarity"], f1, f2); d.text((cx, 140 + 840 + 80), pid, font=f3, fill="#6F7FA0", anchor="mt")
    y0 = 140 + 840 + 110
    for i, pid in enumerate(ids):
        P = S.BY_ID[pid]; c, r = i % 4, i // 4; x = c * 600; y = y0 + r * 550
        d.rounded_rectangle([x + 10, y + 4, x + 590, y + 540], 18, outline=RC[P["Rarity"]] + "55", width=2)
        put(cv, Image.open(os.path.join(SH, "hero_" + pid + ".png")).convert("RGBA"), (x, y), (600, 450))
        d = ImageDraw.Draw(cv); label(d, x + 300, y + 452, P["Name"], P["Rarity"], f1, f2)
    cv.convert("RGB").save(os.path.join(OUT, "skis_batch1_sheet.jpg"), quality=90)
    # mannequin
    a = Image.open(os.path.join(SH, "mannequin.png")).convert("RGBA"); b = Image.open(os.path.join(SH, "mannequin_back.png")).convert("RGBA")
    mv = grad(1900, 1080); dm = ImageDraw.Draw(mv)
    dm.text((30, 20), "Масштаб: First Tracks на эталонном R15 (REF_R15_20261115)", font=ImageFont.truetype(FC, 34), fill="#FFFFFF")
    put(mv, a, (0, 80), (900, 1000), 0.15); put(mv, b, (950, 230), (900, 700), 0.15)
    dm = ImageDraw.Draw(mv); dm.text((960, 940), "Вид сзади-сверху (как игровая камера)", font=ImageFont.truetype(FCR, 22), fill="#9FB0D0")
    mv.convert("RGB").save(os.path.join(OUT, "skis_batch1_mannequin.jpg"), quality=90)
    print("ok")


if __name__ == "__main__": main()
