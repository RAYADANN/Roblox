# concept boards for masterpiece step 2 (PIL). Run: python3 tools/blender/mp2_collage.py
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'docs', 'references', 'weapons')
W = os.path.join(R, 'masterpiece', '_wip2')
F = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'; FR = F.replace('-Bold', '')
def bloom(im, thr=200, rad=18, k=0.85):
    im = im.convert('RGB'); hsv = im.convert('HSV'); h, s, v = hsv.split()
    m = ImageChops.multiply(v.point(lambda x: 255 if x > thr else 0), s.point(lambda x: 255 if x > 90 else 0))
    g = Image.composite(im, Image.new('RGB', im.size), m).filter(ImageFilter.GaussianBlur(rad))
    g2 = Image.composite(im, Image.new('RGB', im.size), m).filter(ImageFilter.GaussianBlur(rad * 3))
    out = ImageChops.screen(im, g.point(lambda x: int(x * k)))
    return ImageChops.screen(out, g2.point(lambda x: int(x * k * 0.6)))
BOARDS = {
 'tactical': ('Tactical (B v3)', ('knife_v3', 'B_tactical_hero.png'), [
  ('T1', 'ripper', 'РИППЕР (Ripper)', (255, 140, 40), 'Клинок — шина бензопилы: по ней бежит раскалённая цепь с зубьями.',
   ['Центр: оранжевый корпус мотора-гарда с окном топлива, выхлопом и стартёром.', 'Движется: цепь бежит по шине (x3 в полёте), шнур стартёра качается.',
    'Палитра: оранжевый «hazard», чёрный, хром, раскалённо-оранжевый.']),
  ('T2', 'trap', 'КАПКАН (Bear Trap)', (255, 70, 50), 'Гарда — раскрытый медвежий капкан, клинок — его челюсть с клыками.',
   ['Центр: 2 зубастые дуги ~8 см вокруг корня клинка, красная тарелка-спуск.', 'Движется: дуги «дышат», на попадании захлопываются; цепь с колом качается.',
    'Палитра: ржавое железо, сталь зубьев, чёрный, раскалённо-красный.']),
  ('T3', 'deadeye', 'СНАЙПЕР (Deadeye)', (255, 60, 80), 'Клинок пролетает сквозь прицел: гарда — сетка снайперского прицела.',
   ['Центр: кольцо-прицел ~8 см с крестом и mil-точками, красная точка и линза.', 'Движется: кольцо вращается, при захвате цели щёлкает на 90°; лазер по кромке.',
    'Палитра: матовый чёрный, олива, латунь патронов, лазерный красный, циан.']),
 ]),
 'stiletto': ('Royal Stiletto (H v4)', ('knives_7', 'H_royal_stiletto_hero.png'), [
  ('S1', 'hummingbird', 'КОЛИБРИ (Hummingbird)', (255, 80, 190), 'Стилет — это клюв колибри-самоцвета: птица и есть нож.',
   ['Центр: голова с горящим горлом и крылья-веер у гарды, хвост-вилка = навершие.', 'Движется: крылья машут ±35° (14 Гц в полёте = размытие), горло мерцает.',
    'Палитра: изумруд, малиновый неон, золото, чёрный клюв.']),
  ('S2', 'chandelier', 'ЛЮСТРА (Chandelier)', (255, 190, 80), 'Гарда — дворцовая хрустальная люстра со свечами, клинок — хрусталь.',
   ['Центр: золотые рожки с 4 свечами, подвески-призмы, нитки бус; навершие-капля.', 'Движется: призмы качаются и звенят, пламя свечей колышется.',
    'Палитра: золото, хрусталь, бордовый бархат, тёплое пламя.']),
  ('S3', 'unicorn', 'ЕДИНОРОГ (Unicorn)', (200, 150, 255), 'Стилет — это витой рог единорога, голова — гарда.',
   ['Центр: белая голова в золотой узде, рог-клинок с золотой спиралью и искрами.', 'Движется: радужная грива струится назад, искры бегут по спирали рога.',
    'Палитра: перламутр, золото, радуга (розовый, голубой, фиолет).']),
 ]),
 'dragon': ('Dragon (M v5)', ('knives_8', 'M_dragon_hero.png'), [
  ('D1', 'breath', 'ДЫХАНИЕ (Dragon Breath)', (190, 90, 255), 'Голова дракона переехала в гарду и выдыхает клинок — струю пламени.',
   ['Центр: голова с раскрытой пастью, клинок-игла в фиолетовых языках огня.', 'Движется: пламя трепещет, пасть «дышит»; на броске — рёв и вспышка.',
    'Палитра: обсидиан, фиолетовое пламя, раскалённо-розовое ядро, золото.']),
  ('D2', 'ouroboros', 'УРОБОРОС (Ouroboros)', (60, 240, 180), 'Золотой дракон свернулся в кольцо вокруг клинка и кусает свой хвост.',
   ['Центр: кольцо-дракон ~9 см с плавниками, клинок с золотой чешуёй, жемчуг в когтях.', 'Движется: кольцо вращается (вечная погоня, x4 в полёте), жемчуг пульсирует.',
    'Палитра: золото, глубокий бирюзовый, красные плавники, бирюзовый неон.']),
  ('D3', 'hydra', 'ГИДРА (Hydra)', (160, 255, 60), 'Три головы гидры вырываются из гарды, клинок — волнистый крис с кислотой.',
   ['Центр: 3 головы веером (средняя держит клинок), волнистый клинок-змея.', 'Движется: боковые головы качаются каждая в своём ритме, кислота капает.',
    'Палитра: болотно-зелёный, кислотный неон, кость, фиолет, янтарные глаза.']),
 ]),
}
HW, HH = 760, 475; SW, SH = 900, 562; TW = 780; PAD = 14; ROWH = SH + 64
for key, (kname, base_p, rows) in BOARDS.items():
    B = Image.new('RGB', (HW + SW + TW + PAD * 4, 150 + 3 * (ROWH + PAD)), (12, 14, 30)); d = ImageDraw.Draw(B)
    ft = ImageFont.truetype(F, 40); fn = ImageFont.truetype(F, 34); fi = ImageFont.truetype(F, 23); fb = ImageFont.truetype(FR, 22); fs = ImageFont.truetype(FR, 20)
    d.text((PAD, 18), f'BladeArena — легендарный скин для {kname}: 3 концепта, одна идея в каждом', font=ft, fill=(240, 240, 255))
    d.text((PAD, 74), 'Быстрые концепт-рендеры в Blender (силуэт, цвета, свечение, ключевая деталь; свечение = bloom как в игре). Не финальные модели. Длина ≤ 0,38 м. Выберите 1.', font=fs, fill=(170, 180, 220))
    base = Image.open(os.path.join(R, *base_p)).convert('RGB'); base.thumbnail((200, 125))
    B.paste(base, (B.width - 214, 14)); d.text((B.width - 214, 118), 'база', font=fs, fill=(255, 214, 90))
    for i, (L, nm, title, col, idea, lines) in enumerate(rows):
        y = 150 + i * (ROWH + PAD)
        d.rectangle([PAD, y, B.width - PAD, y + ROWH], fill=(24, 28, 54))
        hero = bloom(Image.open(os.path.join(W, f'{L}_{nm}_hero.png'))).resize((HW, HH))
        side = bloom(Image.open(os.path.join(W, f'{L}_{nm}_side.png'))).resize((SW, SH))
        B.paste(hero, (PAD, y + (ROWH - HH) // 2)); B.paste(side, (PAD * 2 + HW, y + 32))
        x = PAD * 3 + HW + SW + 10
        d.text((x, y + 18), f'{L}  {title}', font=fn, fill=col)
        yy = y + 70
        for txt, font, fill, gap in [(idea, fi, (255, 255, 255), 46)] + [(ln, fb, (205, 215, 245), 40) for ln in lines]:
            line = ''
            for w_ in txt.split(' '):
                if d.textlength(line + w_ + ' ', font=font) > TW - 40: d.text((x, yy), line, font=font, fill=fill); yy += 31; line = ''
                line += w_ + ' '
            d.text((x, yy), line, font=font, fill=fill); yy += gap
    B.save(os.path.join(R, 'masterpiece', f'concepts_{key}.png')); print(key, B.size)
