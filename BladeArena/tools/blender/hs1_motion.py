# Motion hint sheet for the animated parts of the 5 Hunter skins: frame A | frame B (side view, 0.5 s apart)
# + caption with part / animation. usage: python hs1_motion.py <hunter_skins_dir>  -> <dir>/motion.png
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]
def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "C:/Windows/Fonts/arialbd.ttf"):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default()
F, f2, f3 = font(40), font(28), font(22)
R = [("1_outlaw", "1 Outlaw", "Cylinder — Spin вокруг оси рукояти (Y) 180°/с: барабан револьвера крутится"),
     ("2_corsair", "2 Corsair", "Needle — Spin (ось Z) 120°/с: стрелка компаса;  Doubloons — Sway ±14° (ось Z), 1.3 Гц"),
     ("3_mammoth", "3 Mammoth", "Charm — Sway ±16° (ось Z), 1.2 Гц: оберег на ремешке"),
     ("4_antler", "4 Antler", "Fireflies — Orbit вокруг клинка (ось Y) 75°/с: 3 светлячка"),
     ("5_honeyhunter", "5 Honeyhunter", "Bees — Orbit вокруг улья (ось Y) 110°/с;  Drop — Pulse 1.00↔1.12, 0.7 Гц: капля мёда")]
w, h = 1400, 875; s = 0.62; tw, th = int(w * s), int(h * s)
cv = Image.new("RGB", (tw * 2 + 60, 90 + len(R) * (th + 70)), (16, 20, 52)); dr = ImageDraw.Draw(cv)
dr.text((30, 22), "Подвижные части Hunter: кадр A → кадр B (+0,5 с)", font=F, fill=(245, 240, 255))
y = 90
for n, lbl, cap in R:
    for i in range(2):
        im = Image.open(os.path.join(d, "_wip", f"{n}_motion{i}.png")).convert("RGB").resize((tw, th), Image.LANCZOS)
        cv.paste(im, (20 + i * (tw + 20), y))
        dr.text((30 + i * (tw + 20), y + 8), f"{lbl} — {'A' if i == 0 else 'B'}", font=f2, fill=(255, 214, 90))
    dr.text((30, y + th + 12), cap, font=f3, fill=(150, 235, 255))
    y += th + 70
cv.save(os.path.join(d, "motion.png")); print("saved", cv.size)
