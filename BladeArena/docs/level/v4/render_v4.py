import json, math
from PIL import Image, ImageDraw, ImageFont
from layouts_v4 import ALL
F = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'; FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(s, b=False): return ImageFont.truetype(FB if b else F, s)
S = 4
COL = {'perim': (55, 55, 66), 'wall': (70, 110, 190), 'cont': (238, 138, 60), 'cont2': (170, 80, 30), 'mid': (200, 160, 90),
       'low': (240, 215, 110), 'deck': (140, 120, 210), 'ledge': (150, 176, 212), 'ramp': (185, 165, 225), 'high': (230, 60, 60),
       'pillar': (60, 60, 70), 'roof': (120, 120, 130), 'truck': (215, 75, 75)}
ORDER = ['roof', 'ledge', 'ramp', 'low', 'mid', 'cont', 'truck', 'cont2', 'pillar', 'deck', 'wall', 'high', 'perim']
LEG = [('perim', 'периметр 24 — wallrun, не перелезть'), ('wall', 'стена-перегородка 16 — режет обзор, wallrun'),
       ('cont2', 'контейнеры в 2 яруса 17 — как стена'), ('cont', 'контейнер / бак 8,5 — укрытие, climb на верх'),
       ('truck', 'фура 10 — climb (тег), wallrun'), ('mid', 'ящик 6 — укрытие в рост, climb'),
       ('low', 'низкое 3,5 — vault, обзор не режет'), ('deck', 'галерея / перекрытие, верх 9 (под ним проход)'),
       ('ledge', 'платформа сплошная, верх 9 (climb)'), ('ramp', 'скат (светлее = выше)'), ('pillar', 'колонна'),
       ('high', 'ориентир (кран / колонна) 28–44'), ('roof', 'крыша цеха 16 (штрих)')]
ZONES = {
 'Depot': [((20, -58), 'ЦЕХ (крыша 16), линия ≈100'), ((-53, -58), 'двор NW'), ((-61, -4), 'коридор W'), ((-58, 66), 'офис'),
           ((0, -22), 'кран-ориентир'), ((8, 20), 'контейнерный двор'), ((67, -4), 'галерея 9'), ((10, 70), 'проезд с фурой')],
 'Lab': [((43, -58), 'комната NE'), ((0, -46), 'зал N'), ((0, 12), 'атриум'), ((0, -59), 'платформа 9'),
         ((-43, 58), 'комната SW'), ((-46, 0), 'зал W')],
 'Site': [((0, -13), 'перекрытие 9 (дыра 12×12)'), ((0, 15), 'низ каркаса: 3 зала'), ((-20, -61), 'леса 9'),
          ((-62, -14), 'западный двор'), ((-44, 54), 'склад SW'), ((60, 20), 'восточный двор')],
}
NOTES = {
 'Depot': ['Как играется:', '• цех — длинная крытая дуэльная линия, 4 входа', '• двор — улицы меж стопок 17, бои 15–40', '• офис SW (крыша) — 2 двери, спавн-карман',
           '• галерея 9 сверху на двор, но открыта', '• западный коридор — фланг за стеной 17', '• фура / контейнеры — climb-перчи 8,5–10',
           'Паркур: wallrun по стене цеха, контейнерам,', 'периметру; скат галереи — слайд вниз'],
 'Lab': ['Как играется:', '• 9 зон 42×42: 4 комнаты, 4 зала, атриум', '• у каждой зоны 3 выхода (дверь 10 / проём 16 / окно)',
         '• двери стоят в линию — сквозные дуэли ≈110', '• платформы 9 у периметра — высота над залом',
         'Паркур: стены 16 по всем коридорам — wallrun,', 'окна 3,5 — vault, платформа — climb/скат'],
 'Site': ['Как играется:', '• каркас 80×52: верх 9 — «король холма»,', '  дыра 12×12 — спрыгнуть в центральный зал',
          '• низ каркаса — 3 зала (8 высотой), 4 двери + 2 проёма', '• леса 9 вдоль N/S стен — полка над двором', '• заборы 16 и стопки 17 делят двор на карманы',
          'Паркур: скаты на перекрытие, climb с любого', 'края, wallrun по заборам и контейнерам'],
}
def render(m, mt, path):
    hx, hz = m['hx'], m['hz']; pad = 30; mw, mh = (2 * hx + 8) * S, (2 * hz + 8) * S; panel = 380
    W, H = mw + 2 * pad + panel, max(mh + 2 * pad + 50, 820)
    img = Image.new('RGB', (W, H), (245, 245, 247)); d = ImageDraw.Draw(img)
    ox, oz = pad + (hx + 4) * S, pad + 44 + (hz + 4) * S; P = lambda x, z: (ox + x * S, oz + z * S)
    d.text((pad, 8), m['title'] + f"  —  {2*hx}×{2*hz} studs", font=font(22, True), fill=(20, 20, 30))
    d.rectangle([P(-hx, -hz), P(hx, hz)], fill=(222, 222, 226))
    for g in range(-hx, hx + 1, 16): d.line([P(g, -hz), P(g, hz)], fill=(205, 205, 210))
    for g in range(-hz, hz + 1, 16): d.line([P(-hx, g), P(hx, g)], fill=(205, 205, 210))
    ov = Image.new('RGBA', (W, H), (0, 0, 0, 0)); do = ImageDraw.Draw(ov)
    for b in sorted(m['boxes'], key=lambda b: (ORDER.index(b['k']), b['y1'])):
        c = COL[b['k']]; r = [P(b['x0'], b['z0']), P(b['x1'], b['z1'])]
        if b['k'] == 'roof':
            for t in range(int(r[0][0]) - int(r[1][1] - r[0][1]), int(r[1][0]), 14):
                do.line([(max(t, r[0][0]), r[1][1] - (max(t, r[0][0]) - t)), (min(t + (r[1][1] - r[0][1]), r[1][0]), r[0][1] + (r[1][1] - r[0][1]) - (min(t + (r[1][1] - r[0][1]), r[1][0]) - t))], fill=(90, 90, 100, 90), width=2)
            do.rectangle(r, outline=(90, 90, 100, 200), width=2); continue
        if b['k'] == 'deck':
            do.rectangle(r, fill=c + (150,), outline=(90, 70, 170, 255), width=2); continue
        if b['wedge']:
            x0, z0 = r[0]; x1, z1 = r[1]; n = 12
            for k in range(n):
                t = k / (n - 1)
                if b['wedge'] in ('+x', '-x'):
                    tt = t if b['wedge'] == '+x' else 1 - t
                    d.rectangle([x0 + (x1 - x0) * k / n, z0, x0 + (x1 - x0) * (k + 1) / n, z1], fill=tuple(int(v * (0.75 + 0.25 * tt)) for v in c))
                else:
                    tt = t if b['wedge'] == '+z' else 1 - t
                    d.rectangle([x0, z0 + (z1 - z0) * k / n, x1, z0 + (z1 - z0) * (k + 1) / n], fill=tuple(int(v * (0.75 + 0.25 * tt)) for v in c))
            d.rectangle(r, outline=(110, 90, 160)); continue
        d.rectangle(r, fill=c, outline=tuple(int(v * 0.7) for v in c))
        if b['k'] in ('cont', 'cont2', 'mid', 'truck', 'ledge', 'high') and (b['x1'] - b['x0']) * S > 20 and (b['z1'] - b['z0']) * S > 14:
            cx, cz = P((b['x0'] + b['x1']) / 2, (b['z0'] + b['z1']) / 2)
            t = f"{b['y1']:g}" if b['y0'] == 0 else f"+{b['y1']-b['y0']:g}"
            d.text((cx, cz), t, font=font(11, True), fill=(255, 255, 255) if b['k'] in ('cont2', 'high', 'truck') else (30, 30, 40), anchor='mm')
    img = Image.alpha_composite(img.convert('RGBA'), ov).convert('RGB'); d = ImageDraw.Draw(img)
    for i, (x, z, fx, fz, y) in enumerate(m['spawns']):
        cx, cz = P(x, z); col = (40, 170, 70) if y == 0 else (20, 120, 160)
        d.ellipse([cx - 8, cz - 8, cx + 8, cz + 8], fill=col, outline=(255, 255, 255), width=2)
        L = math.hypot(fx, fz) or 1; d.line([cx, cz, cx + fx / L * 16, cz + fz / L * 16], fill=(20, 90, 40), width=3)
        d.text((cx, cz), str(i + 1), font=font(10, True), fill=(255, 255, 255), anchor='mm')
    for x, z, y in m['bots']:
        cx, cz = P(x, z); d.rectangle([cx - 3, cz - 3, cx + 3, cz + 3], fill=(255, 255, 255), outline=(60, 60, 70))
    for p, t in ZONES[m['id']]:
        cx, cz = P(*p); tw = d.textlength(t, font=font(12, True))
        d.rectangle([cx - tw / 2 - 4, cz - 9, cx + tw / 2 + 4, cz + 9], fill=(255, 255, 255, 230)); d.text((cx, cz), t, font=font(12, True), fill=(20, 20, 30), anchor='mm')
    sx, sz = P(-hx, hz + 6); d.rectangle([sx, sz, sx + 26 * S, sz + 5], fill=(20, 20, 30))
    d.text((sx + 26 * S + 6, sz - 4), '26 studs = 1 с бега (RunSpeed 26)', font=font(12), fill=(20, 20, 30))
    d.text(P(-hx, -hz - 8), 'N ↑', font=font(13, True), fill=(20, 20, 30))
    lx, ly = pad + mw + 20, 50; present = {b['k'] for b in m['boxes']}
    for k, t in LEG:
        if k not in present: continue
        if k == 'roof':
            d.rectangle([lx, ly, lx + 18, ly + 14], outline=(90, 90, 100), width=2); d.line([lx, ly + 14, lx + 14, ly], fill=(90, 90, 100), width=2)
        else: d.rectangle([lx, ly, lx + 18, ly + 14], fill=COL[k], outline=(80, 80, 90))
        d.text((lx + 26, ly), t, font=font(12), fill=(20, 20, 30)); ly += 20
    d.ellipse([lx + 2, ly + 1, lx + 16, ly + 15], fill=(40, 170, 70)); d.text((lx + 26, ly), 'спавн на полу (синий — на высоте 9)', font=font(12), fill=(20, 20, 30)); ly += 20
    d.rectangle([lx + 6, ly + 4, lx + 12, ly + 10], fill=(255, 255, 255), outline=(60, 60, 70)); d.text((lx + 26, ly), 'BotPoint (патруль ботов)', font=font(12), fill=(20, 20, 30)); ly += 30
    d.text((lx, ly), 'Метрики (расчёт по схеме, лучи 48 направлений)', font=font(13, True), fill=(20, 20, 30)); ly += 22
    lines = [f"пересечь {mt['cross_s']} с, диагональ {mt['diag_s']} с"]
    for L in [k for k in mt if k not in ('size', 'cross_s', 'diag_s', 'counts')]:
        r = mt[L]
        lines += [f"ярус {L}: ходимо {r['walk_pct']}% площади", f"  обзор ср. {r['avg']}, >64: {r['far64']}%, ≥100: {r['ge100']}%",
                  f"  до укрытия мед/макс {r['cover_med']}/{r['cover_max']}"]
    lines += [f"режут обзор (выше 4,5) на полу: {mt['0']['block_pct']}%", ''] + NOTES[m['id']]
    for t in lines: d.text((lx, ly), t, font=font(12), fill=(30, 30, 40)); ly += 18
    img.save(path); return img
if __name__ == '__main__':
    met = json.load(open('metrics.json'))
    for f in ALL:
        m = f(); render(m, met[m['id']], f"plan_{m['id']}.png"); print('ok', m['id'])
