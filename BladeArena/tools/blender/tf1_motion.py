# Motion hint sheet for the animated parts of the 5 Twin Fang skins: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python fs1_motion.py <tanto_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_gambit", "1 Gambit", "KnightF / KnightR — Sway ±8° (ось Z) у основания, 0,8 Гц: шахматные кони встают на дыбы (зеркально)"),
     ("2_koi", "2 Koi", "Pond — Spin 45°/с (ось Z): инь-ян из двух карпов;  FinF1/F2, FinR1/R2 — Sway ±9°, 1,1 Гц: грудные плавники гребут"),
     ("3_obsidian", "3 Obsidian", "PlumeF / PlumeR — Sway ±8° (ось Z) у корня, 0,7 Гц: веера перьев кетцаля на шлемах орлов"),
     ("4_shinobi", "4 Shinobi", "Star — Spin 220°/с (ось Z): сюрикен в центре;  Scarf — Sway ±8°, 1,1 Гц: шарф на задней гарде"),
     ("5_outrun", "5 Outrun", "ReelA / ReelB — Spin 180°/с (ось Z): катушки кассеты в центре")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части скинов Twin Fang: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
