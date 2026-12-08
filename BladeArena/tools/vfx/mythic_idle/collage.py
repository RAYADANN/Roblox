# коллаж Mythic Idle v1: 5 пар (по ножу), сетка 2×3, подписи. python3 collage.py oni.jpg void.jpg mummy.jpg honey.jpg garg.jpg out.jpg
import sys
from PIL import Image, ImageDraw, ImageFont
rows = [
    (sys.argv[1], 230, "Kunai · Oni", "O3 Дыхание Они: пламя лижет рога, угольки · O4 Тлеющая маска: дым из рогов, угли по маске"),
    (sys.argv[2], 230, "Kunai · Void", "V5 Звёздный сток: звёзды со всего ножа летят в ядро · V6 Спираль распада"),
    (sys.argv[3], 175, "Tactical · Mummy", "M3 Ветхие бинты + струйки песка + огоньки · M4 Ленты по ветру + пламя душ"),
    (sys.argv[4], 175, "Hunter · Honeyhunter", "H5 Медовые подтёки (3D) + 2 пчелы · H6 Мёд сочится из сот, ячейки, 3 пчелы"),
    (sys.argv[5], 230, "RoyalStiletto · Gargoyle", "G5 Тлеющие трещины: лава пятнами, искры, пыль · G6 Лава течёт по жиле, камешки"),
]
B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; R = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
F1, F2, FT = ImageFont.truetype(B, 22), ImageFont.truetype(R, 15), ImageFont.truetype(B, 22)
PW, PH, HD, CY = 800, 300, 58, 170
out = Image.new("RGB", (2 * PW + 10, 44 + 3 * (PH + HD) + 10), (14, 12, 28))
d = ImageDraw.Draw(out)
d.text((12, 10), "Mythic Idle v1 · 26.11 · «живое состояние» без цикла · Edit, VFX_Showcase.Mythic_Idle_v1", font=FT, fill=(235, 235, 255))
for i, (f, x0, t1, t2) in enumerate(rows):
    x = (i % 2) * (PW + 10); y = 44 + (i // 2) * (PH + HD)
    im = Image.open(f).convert("RGB").crop((x0, CY, x0 + PW, CY + PH))
    d.text((x + 10, y + 4), t1, font=F1, fill=(255, 210, 120))
    d.text((x + 10, y + 34), t2, font=F2, fill=(220, 220, 240))
    out.paste(im, (x, y + HD))
out.save(sys.argv[6], quality=90)
print(out.size)
