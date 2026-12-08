"""SKI level-v4: лист docs/level/v4/sheet_V4.jpg — вид сверху, 3D с лобби и цирк (золотой час), профиль, таблица PEAK / V1 / V4"""
import os, json
from PIL import Image, ImageDraw, ImageFont
H = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(H, 'out')
DST = os.path.join(H, '..', '..', 'docs', 'level', 'v4')
import matplotlib
d_ = os.path.join(os.path.dirname(matplotlib.__file__), 'mpl-data', 'fonts', 'ttf')
F, FB = os.path.join(d_, 'DejaVuSans.ttf'), os.path.join(d_, 'DejaVuSans-Bold.ttf')
font = lambda s, b=False: ImageFont.truetype(FB if b else F, s)
BG, INK, ACC = (250, 244, 236), (34, 26, 20), (170, 80, 10)
fit = lambda im, w=None, h=None: im.resize((w, int(im.height * w / im.width)) if w else (int(im.width * h / im.height), h), Image.LANCZOS)

J = json.load(open(os.path.join(OUT, 'V4_stats.json'))); S = J['S']
M = json.load(open(os.path.join(OUT, 'peak_metrics.json')))
V1 = json.load(open(os.path.join(H, '..', 'level_v1', 'out', 'V1_stats.json')))['S']
LE = S['lines_ev']
ev_min = min(v['every'] for v in LE.values()); ev_max = max(v['every'] for v in LE.values())
rp_min = min(v['ramp_every'] for v in LE.values()); rp_max = max(v['ramp_every'] for v in LE.values())
P, A, B = M['PEAK'], M['V1'], M['V4']
rows = [
    ('Главная: длина / перепад, st', '13 509 / 4 591', f"{V1['length']:.0f} / {V1['drop']:.0f}", f"{S['length']:.0f} / {S['drop']:.0f}"),
    ('Время спуска при 175 st/s', '≈ 84 с', f"{V1['time175']:.0f} с", f"{S['time175']:.0f} с"),
    ('Рамп всего (кикеры+гиганты+столы+дропы)', '25 (из них 7 гигантов)', f"{V1['kickers'] + V1['tables'] + V1['woods']} (4 стола)", f"{S['ramps_total']} (12 XL на 4 обрывах, 2 стола, 6 дропов)"),
    ('Рампа на линии — каждые', 'главная ≈ 9 с', '6.3–11.8 с', f"{rp_min:.1f}–{rp_max:.1f} с"),
    ('Любое событие на линии — каждые', '≈ 6 с (оценка)', 'главная 5.9 с', f"{ev_min:.1f}–{ev_max:.1f} с (все 7 линий)"),
    ('Горки в катаемой зоне: σ рельефа / p95, st', f"{P['relief_std']:.0f} / {P['relief_p95']:.0f}", f"{A['relief_std']:.0f} / {A['relief_p95']:.0f}", f"{B['relief_std']:.0f} / {B['relief_p95']:.0f}"),
    ('Гребней поперёк склона (≥15 st) на ряд', f"{P['ridges_per_row']:.1f}", f"{A['ridges_per_row']:.1f}", f"{B['ridges_per_row']:.1f}"),
    ('Стенки 30–70° в катаемой зоне', f"{P['walls_pct']:.0f} %", f"{A['walls_pct']:.0f} %", f"{B['walls_pct']:.0f} %"),
    ('Стенок-трамплинов (спайн/борт/остров)', 'борта-квотерпайпы у 6 линий + жёлоб 1700', f"{V1['walls']}", f"{S['walls']} ({S['wall_len'] / 1000:.0f} тыс. st)"),
    ('Вылет с рельефа на прямой (без рамп), на км', f"{P['airs_per_km']:.2f}", f"{A['airs_per_km']:.2f}", f"{B['airs_per_km']:.2f}"),
    ('Макс. полёт (175)', '6.0 с (J4)', f"{V1['maxflight']:.1f} с", f"{S['maxflight']:.1f} с ({S['maxflight_id']})"),
    ('Пики над лобби: бок / впереди', f"+{P['peaks_side']:.0f} / ниже", f"+{A['peaks_side']:.0f} / ниже", f"до +{B['peaks_side']:.0f} / стена +{S['mount'][1]:.0f} над финишем"),
    ('Гладкость (кривизна/изломы/подъёмы)', '0.2 / — / 0', f"{V1['curv']:.2f} / {V1['kinks']} / {V1['ups']}", f"{S['curv']:.2f} / {S['kinks']} / {S['ups']}"),
]
top = fit(Image.open(os.path.join(OUT, 'V4_top.png')).convert('RGB'), h=2500)
a = fit(Image.open(os.path.join(OUT, 'V4_3d_a.png')).convert('RGB'), w=1500)
b = fit(Image.open(os.path.join(OUT, 'V4_3d_b.png')).convert('RGB'), w=1500)
pr = fit(Image.open(os.path.join(OUT, 'V4_profile.png')).convert('RGB'), w=1500)
W = 30 + top.width + 30 + 1500 + 30
colH = a.height + b.height + pr.height + 40
rh = 44; tabH = rh * (len(rows) + 1) + 30
Hh = 170 + max(top.height, colH) + 30 + tabH + 330
img = Image.new('RGB', (W, Hh), BG); d = ImageDraw.Draw(img)
d.text((30, 20), J['title'], font=font(40, True), fill=INK)
cc = J['concept']; d.text((30, 70), '   •   '.join(cc[:3]), font=font(21), fill=ACC); d.text((30, 98), '   •   '.join(cc[3:]), font=font(21), fill=ACC)
d.text((30, 128), 'Золотой час (солнце 12°, тёплый туман, фиолетовые тени). Физика: AirGravity 60, Ramp pop 14+Size, проверка 150/175/200 st/s, '
       'посадка ≤28°, уклон линий ≥2.3°.', font=font(19), fill=(90, 70, 50))
y0 = 168
img.paste(top, (30, y0)); x = 30 + top.width + 30
img.paste(a, (x, y0)); img.paste(b, (x, y0 + a.height + 20)); img.paste(pr, (x, y0 + a.height + b.height + 40))
y = y0 + max(top.height, colH) + 30
cw = [760, 560, 520, W - 60 - 760 - 560 - 520]
heads = ['Показатель', 'PEAK (Snowboard, карта 1)', 'SKI V1 Slopestyle Valley', 'SKI V4 «PEAK»']
d.rectangle([30, y, W - 30, y + rh], fill=(60, 40, 28))
xx = 30
for c, h in zip(cw, heads):
    d.text((xx + 10, y + 9), h, font=font(22, True), fill='white'); xx += c
for r, row in enumerate(rows):
    yy = y + rh * (r + 1)
    if r % 2 == 0:
        d.rectangle([30, yy, W - 30, yy + rh], fill=(240, 228, 212))
    xx = 30
    for j, (c, t) in enumerate(zip(cw, row)):
        d.text((xx + 10, yy + 10), t, font=font(20, j == 3), fill=INK if j < 3 else (20, 90, 40)); xx += c
y = y + rh * (len(rows) + 1) + 24
txt = ['Что делало PEAK интересной (числа — tools/level_v4/peak_analysis.py, рельеф мельче 250 st в зоне |x| ≤ 900):',
       f"1) Горки прямо в катаемой зоне: σ {P['relief_std']:.0f} st (V1 {A['relief_std']:.0f}), {P['ridges_per_row']:.1f} гребня поперёк склона на каждый ряд (V1 {A['ridges_per_row']:.1f}) — куда ни свернёшь, упрёшься в стенку и вылетишь.",
       f"2) Вылет с самого рельефа: {P['airs_per_km']:.2f} полёта на км прямой (V1 {A['airs_per_km']:.2f}, в 3 раза меньше), средний полёт {P['air_mean_t']:.1f} с — карнизы, обрывы, кромки жёлоба.",
       '3) Линии — борта-квотерпайпы (R 24–26, 66°) + хафпайп-жёлоб 1700 + 7 гигантов 3.4–6.0 с с посадкой по касательной (+5…+9°).',
       f"4) Драма: пики +{P['peaks_side']:.0f} над лобби по бокам, смена миров (пик → лес → ледник/пещера → кулуары → «Край мира»). Кикеров всего 25 — интерес давал рельеф, а не кит.",
       f"V4: рамп {S['ramps_total']} (PEAK 25, V1 {V1['kickers'] + V1['tables'] + V1['woods']}); событие на любой из 7 линий каждые {ev_min:.1f}–{ev_max:.1f} с; гребни/горки {B['ridges_per_row']:.1f} на ряд, стенок {B['walls_pct']:.0f} %; "
       f"перепад {S['drop']:.0f} (PEAK 4591).", "   Слабее PEAK: σ горок {B['relief_std']:.0f} против {P['relief_std']:.0f} и вылетов с голого рельефа {B['airs_per_km']:.2f}/км против {P['airs_per_km']:.2f}."]
for i, t in enumerate(txt):
    d.text((30, y + i * 40), t, font=font(21, i == 0), fill=INK if i else ACC)
os.makedirs(DST, exist_ok=True)
img.save(os.path.join(DST, 'sheet_V4.jpg'), quality=86)
print(img.size)
