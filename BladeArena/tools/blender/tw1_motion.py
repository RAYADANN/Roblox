# Motion hint sheet for the animated parts of the 5 Twin Fang skins v1: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python tw1_motion.py <twinfang_skins_v1_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_broom", "1 Witch Broom", "Lantern — Sway ±8° (ось Z) у верха верёвки, 0,8 Гц: тыква-фонарь качается под метлой"),
     ("2_photon", "2 Photon", "Rotor — Spin 160°/с (ось Z): ротор реактора в центре"),
     ("3_angeldemon", "3 Angel & Demon", "Halo — Float ±1,8 мм (ось X), 0,8 Гц: нимб парит;  Tail — Sway ±10° (ось Z), 1 Гц: хвост демона качается"),
     ("4_crystal", "4 Rainbow Crystal", "Shards — Spin 90°/с (ось Y = ось рукояти): 3 осколка кристалла летают вокруг рукояти"),
     ("5_pirate", "5 Pirate", "Sash — Sway ±9° (ось Z) у узла, 1,2 Гц: хвосты красного кушака развеваются")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части скинов Twin Fang v1: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
