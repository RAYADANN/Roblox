import json, math
from PIL import Image, ImageDraw, ImageFont
from layouts import ALL

F = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
FB = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(s, b=False): return ImageFont.truetype(FB if b else F, s)

S = 4  # px per stud
COL = {
    'roof': (150, 176, 212), 'ledge': (150, 176, 212), 'low': (240, 205, 95), 'mid': (238, 138, 60),
    'high': (80, 82, 96), 'perim': (55, 55, 66), 'wallrun': (30, 175, 200), 'ramp': (185, 165, 225),
    'deck': (140, 120, 210), 'pillar': (60, 60, 70), 'plank': (190, 150, 105),
}
ORDER = ['roof', 'ledge', 'ramp', 'pillar', 'low', 'mid', 'plank', 'wallrun', 'deck', 'high', 'perim']

ROUTES = {
    'Rooftops': dict(
        main=[[(-62, -62), (0, -62), (62, -62), (62, 0), (62, 62), (0, 62), (-62, 62), (-62, 0), (-62, -62)],
              [(0, -62), (0, -16)], [(0, 16), (0, 62)], [(-62, 0), (-16, 0)], [(16, 0), (62, 0)]],
        flank=[[(30, -86), (30, 86)], [(-30, -86), (-30, 86)], [(-86, 30), (86, 30)], [(-86, -30), (86, -30)]],
        park=[[(-50, -44), (-50, -16)], [(44, -50), (16, -50)], [(50, 44), (50, 16)], [(-44, 50), (-16, 50)],
              [(-26, -80), (-26, -44)], [(80, -26), (44, -26)]],
        zones=[((0, 14), 'ЦЕНТР: водонапорная башня'), ((-62, -40), 'угловая крыша'), ((0, -40), 'крыша-ребро'),
               ((30, 74), 'улица (нижний ярус)')],
    ),
    'Lanes': dict(
        main=[[(-86, 0), (-12, 0)], [(12, 0), (86, 0)], [(-30, -40), (-30, 0)], [(30, 40), (30, 0)], [(0, -34), (0, -8)], [(0, 34), (0, 8)]],
        flank=[[(-88, -40), (88, -40)], [(-88, 40), (88, 40)], [(-88, -40), (-88, 40)], [(88, -40), (88, 40)]],
        park=[[(-78, -27), (-46, -27)], [(46, -17), (78, -17)], [(78, 27), (46, 27)], [(-46, 17), (-78, 17)],
              [(66, -60), (38, -60)], [(-66, 60), (-38, 60)]],
        zones=[((0, 14), 'ХАБ'), ((-88, -54), 'база W'), ((70, 54), 'база E'), ((0, -52), 'балкон N (8)'),
               ((0, 52), 'балкон S (8)'), ((-30, -32), 'северная линия'), ((30, 32), 'южная линия'), ((-50, 10), 'центральная линия')],
    ),
    'Overpass': dict(
        main=[[(-60, -40), (-60, 40)], [(60, -40), (60, 40)], [(-20, -60), (20, -60)], [(-20, 60), (20, 60)],
              [(-60, -40), (-20, -60)], [(60, 40), (20, 60)], [(-60, 40), (-20, 60)], [(60, -40), (20, -60)]],
        deck=[[(-40, -74), (-40, 74)], [(40, -74), (40, 74)], [(-40, 0), (40, 0)]],
        park=[[(-90, -18), (-90, 18)], [(90, 18), (90, -18)], [(-40, -50), (-40, -74)], [(40, 50), (40, 74)],
              [(-24, 2), (-24, 20)], [(24, -2), (24, -20)]],
        zones=[((0, -16), 'ХАБ на эстакаде (10)'), ((-66, -10), 'западное поле'), ((66, 10), 'восточное поле'),
               ((0, -40), 'северный двор'), ((0, 40), 'южный двор')],
    ),
}

NOTES = {
 'Rooftops': ['Паркур:', '• улица 12 — прыжок с разбега (≈14 studs)', '• промах — авто-climb за край крыши (8)', '• фасады 8 — wallrun вдоль улиц',
              '• с улицы на крышу — climb в любом месте', '• 4 мостика — безопасный переход', '• периметр 24 — wallrun над крышами'],
 'Lanes': ['Паркур:', '• хребты 16×36 — wallrun с обеих сторон', '  (1,25 с ≈ 32 studs)', '• проёмы 28/16 — переходы между линиями',
           '• центр: стенки 3,5 — vault, хаб видно', '  со всех 3 линий', '• балкон 8: скат 14° или climb с пола'],
 'Overpass': ['Паркур:', '• под эстакадой проход 8 — обзор', '  с земли не режется (кроме опор)', '• край эстакады 10 — climb (тег, ≤12)',
              '• скаты 17° — слайд вниз разгоняет', '• «дымоход»: стена 16 + периметр,', '  зазор 9 — прыжки стена-стена'],
}

def draw_arrow(d, pts, col, w, dash=False):
    for a, b in zip(pts, pts[1:]):
        if dash:
            L = math.dist(a, b); n = max(1, int(L / 14))
            for k in range(n):
                if k % 2 == 0:
                    t0, t1 = k / n, min(1, (k + 1) / n)
                    d.line([(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], fill=col, width=w)
        else:
            d.line([a, b], fill=col, width=w)
    a, b = pts[-2], pts[-1]
    ang = math.atan2(b[1] - a[1], b[0] - a[0]); L = 7 + w
    p1 = (b[0] - L * math.cos(ang - 0.45), b[1] - L * math.sin(ang - 0.45))
    p2 = (b[0] - L * math.cos(ang + 0.45), b[1] - L * math.sin(ang + 0.45))
    d.polygon([b, p1, p2], fill=col)

def render(m, metrics, path):
    hx, hz = m['hx'], m['hz']
    pad = 30
    mw, mh = (2 * hx + 8) * S, (2 * hz + 8) * S
    panel = 360
    W, H = mw + 2 * pad + panel, max(mh + 2 * pad + 40, 760)
    img = Image.new('RGB', (W, H), (245, 245, 247))
    ov = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img); do = ImageDraw.Draw(ov)
    ox, oz = pad + (hx + 4) * S, pad + 40 + (hz + 4) * S
    P = lambda x, z: (ox + x * S, oz + z * S)
    d.text((pad, 8), m['title'] + f"  —  {2*hx}×{2*hz} studs", font=font(22, True), fill=(20, 20, 30))
    # floor + grid 16
    d.rectangle([P(-hx, -hz), P(hx, hz)], fill=(222, 222, 226))
    for g in range(-hx, hx + 1, 16):
        d.line([P(g, -hz), P(g, hz)], fill=(205, 205, 210), width=1)
    for g in range(-hz, hz + 1, 16):
        d.line([P(-hx, g), P(hx, g)], fill=(205, 205, 210), width=1)
    boxes = sorted(m['boxes'], key=lambda b: (ORDER.index(b['k']), b['y1']))
    for b in boxes:
        c = COL[b['k']]
        r = [P(b['x0'], b['z0']), P(b['x1'], b['z1'])]
        if b['k'] == 'deck':
            do.rectangle(r, fill=c + (150,), outline=(90, 70, 170, 255), width=2)
            continue
        if b['wedge']:
            # gradient ramp: dark = low, light = high
            x0, z0 = r[0]; x1, z1 = r[1]
            n = 12
            for k in range(n):
                t = k / (n - 1)
                cc = tuple(int(v * (0.75 + 0.25 * t)) for v in c)
                if b['wedge'] in ('+x', '-x'):
                    tt = t if b['wedge'] == '+x' else 1 - t
                    xa = x0 + (x1 - x0) * k / n; xb = x0 + (x1 - x0) * (k + 1) / n
                    cc = tuple(int(v * (0.75 + 0.25 * tt)) for v in c)
                    d.rectangle([xa, z0, xb, z1], fill=cc)
                else:
                    tt = t if b['wedge'] == '+z' else 1 - t
                    za = z0 + (z1 - z0) * k / n; zb = z0 + (z1 - z0) * (k + 1) / n
                    cc = tuple(int(v * (0.75 + 0.25 * tt)) for v in c)
                    d.rectangle([x0, za, x1, zb], fill=cc)
            d.rectangle(r, outline=(110, 90, 160), width=1)
            continue
        d.rectangle(r, fill=c, outline=tuple(int(v * 0.7) for v in c), width=1)
        if b['k'] in ('mid', 'high', 'roof', 'ledge', 'wallrun') and (b['x1'] - b['x0']) * S > 22 and (b['z1'] - b['z0']) * S > 12:
            cx, cz = P((b['x0'] + b['x1']) / 2, (b['z0'] + b['z1']) / 2)
            t = f"{b['y1']:g}" if b['y0'] == 0 or b['k'] in ('roof', 'ledge') else f"+{b['y1']-b['y0']:g}"
            d.text((cx, cz), t, font=font(11, True), fill=(255, 255, 255) if b['k'] in ('high', 'wallrun') else (30, 30, 40), anchor='mm')
    img.paste(Image.alpha_composite(img.convert('RGBA'), ov).convert('RGB'))
    ov = Image.new('RGBA', (W, H), (0, 0, 0, 0)); do = ImageDraw.Draw(ov)
    R = ROUTES[m['id']]
    for pl in R.get('flank', []):
        draw_arrow(do, [P(*p) for p in pl], (40, 90, 220, 170), 5)
    for pl in R.get('deck', []):
        draw_arrow(do, [P(*p) for p in pl], (120, 60, 200, 190), 6)
    for pl in R.get('main', []):
        draw_arrow(do, [P(*p) for p in pl], (225, 40, 40, 170), 7)
    for pl in R.get('park', []):
        draw_arrow(do, [P(*p) for p in pl], (0, 160, 170, 255), 4, dash=True)
    img = Image.alpha_composite(img.convert('RGBA'), ov).convert('RGB')
    d = ImageDraw.Draw(img)
    # spawns
    for i, (x, z, fx, fz, y) in enumerate(m['spawns']):
        cx, cz = P(x, z)
        d.ellipse([cx - 8, cz - 8, cx + 8, cz + 8], fill=(40, 170, 70), outline=(255, 255, 255), width=2)
        L = math.hypot(fx, fz) or 1
        d.line([cx, cz, cx + fx / L * 16, cz + fz / L * 16], fill=(20, 110, 40), width=3)
        d.text((cx, cz), str(i + 1), font=font(10, True), fill=(255, 255, 255), anchor='mm')
    for (p, t) in R['zones']:
        cx, cz = P(*p)
        tw = d.textlength(t, font=font(12, True))
        d.rectangle([cx - tw / 2 - 4, cz - 9, cx + tw / 2 + 4, cz + 9], fill=(255, 255, 255))
        d.text((cx, cz), t, font=font(12, True), fill=(20, 20, 30), anchor='mm')
    # scale bar
    sx, sz = P(-hx, hz + 6)
    d.rectangle([sx, sz, sx + 32 * S, sz + 5], fill=(20, 20, 30))
    d.text((sx + 32 * S + 6, sz - 4), '32 studs ≈ 1,2 с бега', font=font(12), fill=(20, 20, 30))
    d.text(P(-hx, -hz - 7), 'N ↑', font=font(13, True), fill=(20, 20, 30))
    # legend
    lx, ly = pad + mw + 20, 50
    items = [('roof', 'крыша / балкон, верх 8 (climb)'), ('deck', 'эстакада, верх 10 (под ней проход)'),
             ('ramp', 'скат (светлее = выше)'), ('low', 'низкое 3,5 — vault, обзор не режет'),
             ('mid', 'среднее 7 — укрытие в рост, climb'), ('high', 'высокое 12–16 — ориентир/щит'),
             ('wallrun', 'стена под wallrun 16'), ('plank', 'мостик через улицу'), ('perim', 'периметр 24 (wallrun)')]
    present = {b['k'] for b in m['boxes']} | {'perim'}
    for k, t in items:
        if k not in present and not (k == 'roof' and 'ledge' in present):
            continue
        d.rectangle([lx, ly, lx + 18, ly + 14], fill=COL[k], outline=(80, 80, 90))
        d.text((lx + 26, ly), t, font=font(12), fill=(20, 20, 30)); ly += 22
    ly += 6
    for col, t, dash in [((225, 40, 40), 'основные линии боя', False), ((40, 90, 220), 'фланг / обход', False),
                         ((120, 60, 200), 'маршрут по эстакаде', False), ((0, 160, 170), 'паркур (прыжок, wallrun, скат)', True)]:
        if t.startswith('маршрут по') and 'deck' not in R: continue
        if t.startswith('фланг') and 'flank' not in R: continue
        if dash:
            for k in range(3): d.line([lx + k * 7, ly + 7, lx + k * 7 + 4, ly + 7], fill=col, width=4)
        else:
            d.line([lx, ly + 7, lx + 18, ly + 7], fill=col, width=5)
        d.text((lx + 26, ly), t, font=font(12), fill=(20, 20, 30)); ly += 22
    d.ellipse([lx + 2, ly + 1, lx + 16, ly + 15], fill=(40, 170, 70)); d.text((lx + 26, ly), 'спавн (номер, взгляд)', font=font(12), fill=(20, 20, 30)); ly += 34
    # metrics
    mt = metrics
    lvls = [k for k in mt if k not in ('size', 'cross_s', 'diag_s', 'counts')]
    d.text((lx, ly), 'Метрики (расчёт по схеме)', font=font(14, True), fill=(20, 20, 30)); ly += 24
    lines = [f"размер {mt['size']}, пересечь {mt['cross_s']} с, диагональ {mt['diag_s']} с"]
    for L in lvls:
        r = mt[L]
        lines += [f"ярус {L}: ходимо {r['walk_pct']}% площади",
                  f"  обзор ср. {r['avg']}, >64: {r['far64']}%, ≥100: {r['ge100']}%",
                  f"  макс. линия {r['longest']}, до укрытия мед/макс {r['cover_med']}/{r['cover_max']}"]
    lines.append(f"режут обзор на T0: {mt['0']['block_pct']}% площади" if m['id']!='Rooftops' else "T0 (улицы) — коридоры 12, это обход")
    lines.append('')
    lines += NOTES[m['id']]
    for t in lines:
        d.text((lx, ly), t, font=font(12), fill=(30, 30, 40)); ly += 18
    img.save(path)
    return img

if __name__ == '__main__':
    met = json.load(open('metrics.json'))
    for f in ALL:
        m = f()
        render(m, met[m['id']], f"plan_{m['id']}.png")
        print('ok', m['id'])
