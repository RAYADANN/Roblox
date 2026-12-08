# shapes v5 collage: 10 blockout silhouettes + approved A, B (v3), H (v4) in ONE scale (px per metre).
# usage: python sv5_collage.py <BladeArena root>
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R = sys.argv[1]; SV = os.path.join(R, "docs/references/weapons/shapes_v5")
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F1, F2, F3 = font(52), font(38), font(26)
INK = (18, 14, 38)
PPM = 2500.0; SRC_PPM = 2000 / 0.46
NAMES = ["Hunter", "Fang", "Feather", "Tanto", "Twin Fang", "Crescent Kunai", "Wing Blade", "Shard", "Leaf Heavy", "Dragon"]
def inked(path):
    im = Image.open(path).convert("RGBA"); a = np.asarray(im).astype(np.int32)
    d = np.zeros(a.shape[:2], bool)
    for ax in (0, 1):
        df = np.abs(np.diff(a, axis=ax)).sum(-1) > 60
        if ax == 0: d[1:] |= df; d[:-1] |= df
        else: d[:, 1:] |= df; d[:, :-1] |= df
    line = Image.fromarray((d * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))
    sil = im.split()[3].point(lambda v: 255 if v > 20 else 0).filter(ImageFilter.MaxFilter(13))
    out = Image.new("RGBA", im.size, (0, 0, 0, 0)); out.paste(Image.new("RGBA", im.size, INK + (255,)), (0, 0), sil)
    out.alpha_composite(im); out.paste(Image.new("RGBA", im.size, INK + (255,)), (0, 0), line)
    out = out.crop(out.getbbox()); s = PPM / SRC_PPM
    return out.resize((round(out.width * s), round(out.height * s)), Image.LANCZOS)
def keyed(path, length):   # approved renders: remove the vertical-gradient background, scale to real length
    im = Image.open(path).convert("RGB"); a = np.asarray(im).astype(np.int32)
    bg = a[:, :3].mean(1, keepdims=True); m = (np.abs(a - bg).sum(-1) > 40).astype(np.uint8) * 255
    mk = Image.fromarray(m).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    rgba = im.convert("RGBA"); rgba.putalpha(mk); rgba = rgba.crop(mk.getbbox())
    s = PPM * length / rgba.width
    return rgba.resize((round(rgba.width * s), round(rgba.height * s)), Image.LANCZOS)
W = 3000; top = 120; refh = 640; rowh = 600
H = top + refh + 30 + rowh * 5 + 40
cv = Image.new("RGB", (W, H)); d = ImageDraw.Draw(cv)
for y in range(H):
    k = y / H; d.line([(0, y), (W, y)], fill=(int(40 - 26 * k), int(56 - 38 * k), int(120 - 76 * k)))
d.text((40, 32), "BladeArena — новые формы ножей v5: 10 силуэтов-кандидатов (блок-аут, единый масштаб)", font=F1, fill=(245, 240, 255))
# reference band
d.rounded_rectangle((20, top, W - 20, top + refh), 24, fill=(22, 30, 72), outline=(255, 214, 90), width=3)
d.text((44, top + 14), "Утверждены (для масштаба):", font=F3, fill=(255, 214, 90))
REF = [("knife_v3/A_kunai_side.png", 0.341, "A  Kunai v3"), ("knife_v3/B_tactical_side.png", 0.289, "B  Tactical v3"),
       ("knives_7/H_royal_stiletto_side.png", 0.358, "H  Royal Stiletto v4")]
cw = (W - 40) // 3
for i, (p, L, lbl) in enumerate(REF):
    im = keyed(os.path.join(R, "docs/references/weapons", p), L)
    x0 = 20 + i * cw; cx = x0 + cw // 2; cy = top + 60 + (refh - 60) // 2
    cv.paste(im, (cx - im.width // 2, cy - im.height // 2), im)
    d.text((x0 + 30, top + 60), lbl, font=F2, fill=(255, 214, 90))
# candidates 5 x 2
y0 = top + refh + 30; cw2 = W // 2
for k in range(10):
    im = inked(os.path.join(SV, "side", f"S{k + 1:02d}.png"))
    col, row = k % 2, k // 2; x0 = col * cw2; yy = y0 + row * rowh
    d.rounded_rectangle((x0 + 20, yy + 10, x0 + cw2 - 20, yy + rowh - 10), 24, fill=(30, 42, 98))
    cx = x0 + cw2 // 2; cy = yy + 70 + (rowh - 80) // 2
    cv.paste(im, (cx - im.width // 2, cy - im.height // 2), im)
    d.text((x0 + 44, yy + 24), f"{k + 1}  {NAMES[k]}", font=F2, fill=(120, 230, 255))
    d.text((x0 + cw2 - 210, yy + 30), f"{im.width / PPM:.2f} м", font=F3, fill=(180, 190, 230))
d.text((40, H - 34), "Остриё вправо (летит остриём вперёд). Плоская заливка базовой палитры; детальная модель/текстура — после выбора 4 из 10.", font=F3, fill=(170, 180, 220))
cv.save(os.path.join(SV, "candidates.png")); print("saved", cv.size)
