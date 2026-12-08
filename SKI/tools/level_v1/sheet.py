"""SKI level-v1: листы sheet_V1..V3.jpg и compare.jpg из out/"""
import os, json
from PIL import Image, ImageDraw, ImageFont
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
F = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
if not os.path.exists(F):
    import matplotlib; d = os.path.join(os.path.dirname(matplotlib.__file__), 'mpl-data', 'fonts', 'ttf')
    F, FB = os.path.join(d, 'DejaVuSans.ttf'), os.path.join(d, 'DejaVuSans-Bold.ttf')
font = lambda s, b=False: ImageFont.truetype(FB if b else F, s)
BG, INK, ACC = (250, 244, 236), (34, 26, 20), (170, 80, 10)


def fit(im, w=None, h=None):
    if w:
        return im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    return im.resize((int(im.width * h / im.height), h), Image.LANCZOS)


def sheet(n):
    J = json.load(open(os.path.join(OUT, f'{n}_stats.json')))
    top = fit(Image.open(os.path.join(OUT, f'{n}_top.png')).convert('RGB'), h=2330)
    d3 = fit(Image.open(os.path.join(OUT, f'{n}_3d.png')).convert('RGB'), w=1320)
    pr = fit(Image.open(os.path.join(OUT, f'{n}_profile.png')).convert('RGB'), w=1320)
    W = top.width + 1320 + 60; H = 150 + max(top.height, d3.height + pr.height + 20) + 20
    img = Image.new('RGB', (W, H), BG); d = ImageDraw.Draw(img)
    d.text((24, 18), f"SKI — карта v1, вариант {J['title']}", font=font(40, True), fill=INK)
    d.text((24, 76), '   •   '.join(J['concept']), font=font(23), fill=ACC)
    d.text((24, 112), 'Настроение: золотой час, тёплая охра (sheet_C, 06/07/12). Физика: AirGravity 60, Ramp pop 14+Size, расчёт 150/175/200 st/s.',
           font=font(19), fill=(90, 70, 50))
    img.paste(top, (20, 150)); x = top.width + 40
    img.paste(d3, (x, 150)); img.paste(pr, (x, 150 + d3.height + 20))
    img.save(os.path.join(OUT, f'sheet_{n}.jpg'), quality=86)
    return J


def compare(Js):
    cw = 900; tops = []; d3s = []
    for J in Js:
        n = J['S']['name']
        d3s.append(fit(Image.open(os.path.join(OUT, f'{n}_3d_a.png')).convert('RGB'), w=cw))
        tops.append(fit(Image.open(os.path.join(OUT, f'{n}_top.png')).convert('RGB'), h=1500))
    rows = [('Длина главной, st (по склону)', lambda S: f"{S['length']:.0f} ({S['length3']:.0f})"),
            ('Перепад высоты, st', lambda S: f"{S['drop']:.0f}"),
            ('Время спуска 175 / 150 st/s', lambda S: f"{S['time175']:.0f} с / {S['time150']:.0f} с"),
            ('Столы / обрывы XL / дерев. дропы', lambda S: f"{S['tables']} / {S['giants']} / {S['woods']}"),
            ('Кикеры S/M/L (все линии)', lambda S: f"{S['kickers']}"),
            ('Перила и боксы', lambda S: f"{S['rails']}"),
            ('Стенки: спайн/борт/пайп/чаша', lambda S: f"{S['walls']} ({S['wall_len'] / 1000:.1f} тыс. st)"),
            ('Могулы, st', lambda S: f"{S['moguls']:.0f}" if S['moguls'] else '—'),
            ('Макс. полёт (175)', lambda S: f"{S['maxflight']:.1f} с / {S['maxdist']:.0f} st ({S['maxflight_id']})"),
            ('Событие на главной каждые', lambda S: f"{S['every']:.1f} с (пауза ≤ {S['maxgap']:.0f} с)"),
            ('Линий (drop-in)', lambda S: f"{S['lines']} (6)"),
            ('Гладкость: кривизна / изломы / подъёмы', lambda S: f"{S['curv']:.2f} / {S['kinks']} / {S['ups']}")]
    H = 120 + d3s[0].height + 20 + 1500 + 40 + 46 * (len(rows) + 1) + 30
    W = 30 + 3 * (cw + 30)
    img = Image.new('RGB', (W, H), BG); d = ImageDraw.Draw(img)
    d.text((30, 24), 'SKI — карта v1: сравнение 3 вариантов (золотой час)', font=font(44, True), fill=INK)
    d.text((30, 80), 'Одна физика (как Snowboard RideConfig), одна ширина ~1800 катаемого рельефа, лобби наверху с 6 drop-in. Выбор — за Daniil.', font=font(22), fill=(90, 70, 50))
    y0 = 120
    for i, J in enumerate(Js):
        x = 30 + i * (cw + 30)
        img.paste(d3s[i], (x, y0))
        img.paste(tops[i], (x + (cw - tops[i].width) // 2, y0 + d3s[i].height + 20))
    y = y0 + d3s[0].height + 20 + 1500 + 30
    lw = 640; colw = (W - 30 - lw - 30) // 3
    d.rectangle([30, y, W - 30, y + 46], fill=(60, 40, 28))
    d.text((40, y + 10), 'Показатель', font=font(22, True), fill='white')
    for i, J in enumerate(Js):
        d.text((30 + lw + i * colw + 10, y + 10), J['title'].split('—')[0].strip(), font=font(22, True), fill='white')
    for r, (lab, fn) in enumerate(rows):
        yy = y + 46 * (r + 1)
        if r % 2 == 0:
            d.rectangle([30, yy, W - 30, yy + 46], fill=(240, 228, 212))
        d.text((40, yy + 10), lab, font=font(21), fill=INK)
        for i, J in enumerate(Js):
            d.text((30 + lw + i * colw + 10, yy + 10), fn(J['S']), font=font(21), fill=INK)
    img.save(os.path.join(OUT, 'compare.jpg'), quality=86)


if __name__ == '__main__':
    compare([sheet(n) for n in ('V1', 'V2', 'V3')])
    print('ok')
