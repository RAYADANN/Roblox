"""level-v5: общий лист вариантов docs/level/v5/variants_sheet.png"""
import sys, os
from PIL import Image, ImageDraw, ImageFont
OUT = sys.argv[1]
F = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
if not os.path.exists(F):
    import matplotlib; d = os.path.join(os.path.dirname(matplotlib.__file__), 'mpl-data', 'fonts', 'ttf')
    F, FB = os.path.join(d, 'DejaVuSans.ttf'), os.path.join(d, 'DejaVuSans-Bold.ttf')
V = [('V1', '«FREERIDE» — открытый склон', ['5 полос, низкие спайны h 16–22 между ними', 'борта-квотерпайпы h 18–24 по краям', '2 уступа 28/45 + 4 обрыва-гиганта', 'волны-роллеры 5–6 st']),
     ('V2', '«BERMS & PIPES» — поток', ['2 мини-пайпа: стенки 20–22, дно 70–80', 'змейки берм h 18 (S-повороты 2.5 с)', '3 уступа 26–38 + 3 гиганта', 'длиннее всех (~79 с)']),
     ('V3', '«PLATEAUS & CLIFFS» — лестница плато', ['5 плато 14–15°, обрывы 35–60 на всю ширину', 'side-hits h 16–18 и гребни на полках', '3 гиганта, финал 4.4 с', 'объезд каждого обрыва по пандусу'])]
W = 760
rows = []
for name, title, bullets in V:
    a = Image.open(os.path.join(OUT, f'{name}_3d.png')).convert('RGB')
    a = a.resize((W, int(a.height * W / a.width)))
    t = Image.open(os.path.join(OUT, f'{name}_top.png')).convert('RGB')
    # обрезать поля: карта занимает центр
    tw, th = t.size
    t = t.crop((int(tw * 0.0), int(th * 0.035), tw, int(th * 0.985)))
    t = t.resize((int(t.width * 1500 / t.height), 1500))
    rep = open(os.path.join(OUT, f'{name}_report.txt')).read().splitlines()
    jl = [l for l in rep if l.startswith('J')]
    ml = [l for l in rep if l.startswith('главная')]
    rows.append((name, title, bullets, a, t, jl, ml))
colw = max(W, max(r[4].width for r in rows)) + 40
H = 90 + 60 + rows[0][3].height + 20 + 1500 + 20 + 330
img = Image.new('RGB', (colw * 3 + 40, H), (246, 248, 252))
d = ImageDraw.Draw(img)
fT = ImageFont.truetype(FB, 40); fH = ImageFont.truetype(FB, 30); f = ImageFont.truetype(F, 21); fs = ImageFont.truetype(F, 18)
d.text((30, 22), 'Snowboard — карта v5: 3 версии (низкие стенки 16–24, резкие спады, перелёты между линиями)', font=fT, fill=(20, 28, 48))
for i, (name, title, bullets, a, t, jl, ml) in enumerate(rows):
    x0 = 20 + i * colw
    y = 95
    d.text((x0 + 10, y), f'{name} {title}', font=fH, fill=(150, 50, 0) if name != 'V2' else (40, 80, 160)); y += 50
    img.paste(a, (x0 + (colw - a.width) // 2, y)); y += a.height + 20
    img.paste(t, (x0 + (colw - t.width) // 2, y)); y += 1500 + 20
    for b in bullets:
        d.text((x0 + 10, y), '• ' + b, font=f, fill=(20, 28, 48)); y += 29
    for l in ml:
        d.text((x0 + 10, y), l.replace('главная: ', 'Главная: '), font=fs, fill=(30, 110, 60)); y += 26
    for l in jl:
        l = l.split(', дальность')[0].replace(' (150/175/200)', '').replace(' с', ' с (150/175/200 st/s)')
        d.text((x0 + 10, y), l, font=fs, fill=(150, 60, 0)); y += 24
img.save(os.path.join(OUT, 'variants_sheet.png'))
print(img.size)
