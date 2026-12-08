# concepts board for masterpiece step 1 (PIL). Run: python3 tools/blender/mp1_collage.py
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import colorsys, os
R = os.path.join(os.path.dirname(__file__), '..', '..', 'docs', 'references', 'weapons')
W = os.path.join(R, 'masterpiece', '_wip')
F = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'; FR = F.replace('-Bold', '')
def bloom(im, thr=200, rad=18, k=0.85):
    im = im.convert('RGB'); hsv = im.convert('HSV'); h, s, v = hsv.split()
    m = ImageChops.multiply(v.point(lambda x: 255 if x > thr else 0), s.point(lambda x: 255 if x > 90 else 0))
    g = Image.composite(im, Image.new('RGB', im.size), m).filter(ImageFilter.GaussianBlur(rad))
    g2 = Image.composite(im, Image.new('RGB', im.size), m).filter(ImageFilter.GaussianBlur(rad * 3))
    out = ImageChops.screen(im, g.point(lambda x: int(x * k)))
    return ImageChops.screen(out, g2.point(lambda x: int(x * k * 0.6)))
C = [
 ('A', 'vortex', 'ВИХРЬ (Vortex)', (34, 255, 200),
  'Идея: кунай ниндзя-бога ветра — гарда стала огромным фума-сюрикеном.',
  ['Вау: сюрикен ~13 см (шире всего ножа) + клинок «двойной наконечник»,',
   'обвитый двумя бирюзовыми вихрями; алый шарф тянется за кольцом.',
   'Движется: сюрикен крутится 420°/с (x2 в полёте), вихри бегут',
   'к острию, шарф трепещет ±9°.',
   'Палитра: сталь, бирюзовый ветер, алый, золото.']),
 ('B', 'reactor', 'РЕАКТОР (Reactor)', (255, 140, 40),
  'Идея: стального клинка нет — это сгусток плазмы в магнитной ловушке.',
  ['Вау: весь клинок светится (раскалённое белое ядро), его держат',
   'вилка-рельсы и 3 парящих кольца; в гарде — ячейка реактора.',
   'Движется: кольца вращаются вокруг клинка, кромка плазмы дрожит,',
   'ячейка пульсирует, в полёте — сноп искр.',
   'Палитра: графит, белая броня, оранжевая плазма, бело-жёлтое ядро.']),
 ('C', 'seal', 'ПЕЧАТЬ (Cursed Seal)', (190, 90, 255),
  'Идея: проклятый клинок запечатан офуда — в печати открыт глаз демона.',
  ['Вау: лаковая печать ~7,5 см с горящим глазом, фиолетовые трещины',
   'проклятья на чёрном клинке, бумажные ленты-печати, золотая цепь петлёй.',
   'Движется: зрачок расширяется (на броске глаз распахивается),',
   'офуда трепещут ±12°, цепь качается ±6°, трещины пульсируют.',
   'Палитра: чёрный лак, бумага, киноварь, золото, фиолет, малиновый глаз.']),
]
HW, HH = 760, 475; SW, SH = 900, 562; TW = 780; PAD = 14; ROWH = SH + 64
B = Image.new('RGB', (HW + SW + TW + PAD * 4, 150 + 3 * (ROWH + PAD)), (12, 14, 30)); d = ImageDraw.Draw(B)
ft = ImageFont.truetype(F, 40); fn = ImageFont.truetype(F, 34); fi = ImageFont.truetype(F, 23); fb = ImageFont.truetype(FR, 22); fs = ImageFont.truetype(FR, 20)
d.text((PAD, 18), 'BladeArena — легендарный скин для Kunai A v3: 3 концепта (одна сильная идея каждый)', font=ft, fill=(240, 240, 255))
d.text((PAD, 74), 'Быстрые концепт-рендеры в Blender (силуэт, цвета, свечение, ключевая деталь; свечение = bloom как в игре). Не финальные модели. Выберите 1 — его доводим.', font=fs, fill=(170, 180, 220))
base = Image.open(os.path.join(R, 'knife_v3', 'A_kunai_hero.png')).convert('RGB'); base.thumbnail((200, 125))
B.paste(base, (B.width - 214, 14)); d.text((B.width - 214, 118), 'база A v3', font=fs, fill=(255, 214, 90))
for i, (L, nm, title, col, idea, lines) in enumerate(C):
    y = 150 + i * (ROWH + PAD)
    d.rectangle([PAD, y, B.width - PAD, y + ROWH], fill=(24, 28, 54))
    hero = bloom(Image.open(os.path.join(W, f'{L}_{nm}_hero.png'))); side = bloom(Image.open(os.path.join(W, f'{L}_{nm}_side.png')))
    hero = hero.resize((HW, HH)); side = side.resize((SW, SH))
    B.paste(hero, (PAD, y + (ROWH - HH) // 2)); B.paste(side, (PAD * 2 + HW, y + 32))
    x = PAD * 3 + HW + SW + 10
    d.text((x, y + 18), f'{L}  {title}', font=fn, fill=col)
    yy = y + 70
    words = idea.split(' '); line = ''
    for w_ in words:
        if d.textlength(line + w_ + ' ', font=fi) > TW - 30: d.text((x, yy), line, font=fi, fill=(255, 255, 255)); yy += 31; line = ''
        line += w_ + ' '
    d.text((x, yy), line, font=fi, fill=(255, 255, 255)); yy += 46
    for ln in [' '.join(lines[0:2]), ' '.join(lines[2:4]), lines[4]]:
        line = ''
        for w_ in ln.split(' '):
            if d.textlength(line + w_ + ' ', font=fb) > TW - 40: d.text((x, yy), line, font=fb, fill=(205, 215, 245)); yy += 31; line = ''
            line += w_ + ' '
        d.text((x, yy), line, font=fb, fill=(205, 215, 245)); yy += 46
B.save(os.path.join(R, 'masterpiece', 'concepts.png')); print(B.size)
