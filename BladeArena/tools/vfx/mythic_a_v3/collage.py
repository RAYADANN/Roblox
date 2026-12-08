# коллаж Mythic A v3: сетка 2×2 (пара вариантов на нож), подписи в 2 строки
import sys
from PIL import Image, ImageDraw, ImageFont
rows = [
    (sys.argv[1], "Kunai · Oni — маска оживает", "O1 Ярость Они: языки пламени из рогов · O2 Круг печатей: 鬼炎魔封 → в маску → взрыв"),
    (sys.argv[2], "Kunai · Void — всё затягивается в ядро", "V1 Чёрная дыра: горизонт, диск, линза · V2 Коллапс: вдох → выдох, волна"),
    (sys.argv[3], "Tactical · Mummy — бинты (ткань EditableMesh)", "M1 Бинты на ветру: ткань полощется · M2 Пеленание: обматывает → разматывает"),
    (sys.argv[4], "Tanto · Christmas Tree — огни ёлки", "T1 Бегущая гирлянда: лампочки, звезда · T2 Зажжение ёлки: волна огней → салют"),
]
F1 = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc", 24, index=0)
F2 = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc", 17, index=0)
FT = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc", 24, index=0)
X0, PW, PH, CY, HD = 265, 760, 360, 140, 64
out = Image.new("RGB", (2 * PW + 10, 44 + 2 * (PH + HD) + 10), (14, 12, 28))
d = ImageDraw.Draw(out)
d.text((12, 8), "Mythic A v3 · 25.11 · Edit, VFX_Showcase.MythicA_v3 · зелёные шарики — гизмо Studio", font=FT, fill=(235, 235, 255))
for i, (f, t1, t2) in enumerate(rows):
    x = (i % 2) * (PW + 10); y = 44 + (i // 2) * (PH + HD)
    fn, x0, cy = (f.split(":") + [X0, CY])[:3]; x0 = int(x0); cy = int(cy)
    im = Image.open(fn).convert("RGB").crop((x0, cy, x0 + PW, cy + PH))
    d.text((x + 10, y + 4), t1, font=F1, fill=(255, 210, 120))
    d.text((x + 10, y + 36), t2, font=F2, fill=(220, 220, 240))
    out.paste(im, (x, y + HD))
out.save(sys.argv[5], quality=90)
print(out.size)
