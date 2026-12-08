# vfx-mythicB2: текстуры Honeyhunter (пустая сота, медовая сота, пчела-страж: тело + крыло, сотовый тайл)
# и Gargoyle (атлас рун 4x4, атлас каменных чешуек 2x2). Toon-стиль как gen_atlases.py. Запуск: python gen_tex.py <out_dir>
import sys, math, random, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
S = 1024
def C(x, y): return (x * S, y * S)
def blank(): return Image.new("L", (S, S), 0)
def poly(pts, img=None):
    img = img or blank(); ImageDraw.Draw(img).polygon([C(*p) for p in pts], fill=255); return img
def ell(cx, cy, rx, ry, img=None):
    img = img or blank(); ImageDraw.Draw(img).ellipse([C(cx - rx, cy - ry), C(cx + rx, cy + ry)], fill=255); return img
def line(pts, w, img=None):
    img = img or blank(); d = ImageDraw.Draw(img); d.line([C(*p) for p in pts], fill=255, width=int(w * S), joint="curve")
    for p in pts: d.ellipse([C(p[0] - w / 2, p[1] - w / 2), C(p[0] + w / 2, p[1] + w / 2)], fill=255)
    return img
def U(*ms):
    o = ms[0]
    for m in ms[1:]: o = ImageChops.lighter(o, m)
    return o
def SUB(a, b): return ImageChops.subtract(a, b)
def AND(a, b): return ImageChops.multiply(a, b)
def shift(m, dx, dy): return ImageChops.offset(m, int(dx * S), int(dy * S))
def dil(m, px): return m.filter(ImageFilter.BoxBlur(px)).point(lambda v: 255 if v > 8 else int(v * 30)) if px > 0 else m
def ero(m, px): return ImageChops.invert(dil(ImageChops.invert(m), px))
def layer(base, mask, col, a=1.0):
    c = Image.new("RGBA", (S, S), col + (0,)); c.putalpha(mask.point(lambda v: int(v * a)))
    return Image.alpha_composite(base, c)
def hexa(cx, cy, r, rot=0): return poly([(cx + r * math.cos(rot + k * math.pi / 3), cy + r * math.sin(rot + k * math.pi / 3)) for k in range(6)])
def save(im, name, size=256): im.resize((size, size), Image.LANCZOS).save(f"{OUT}/{name}.png")
OL = (40, 20, 10)
# 1. пустая сота: тёмный янтарь полупрозрачный, золотой контур
m = hexa(.5, .5, .46, math.pi / 6); inner = hexa(.5, .5, .37, math.pi / 6)
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
im = layer(im, m, OL); im = layer(im, hexa(.5, .5, .42, math.pi / 6), (255, 200, 70))
im = layer(im, inner, (0, 0, 0), 1.0)
im2 = Image.new("RGBA", (S, S), (0, 0, 0, 0)); im2 = layer(im2, inner, (70, 32, 8), 0.55)
im.paste((0, 0, 0, 0), (0, 0), inner); im = Image.alpha_composite(im, im2)
save(im, "hh_cell_empty")
# 2. медовая сота: заливка мёдом, градиент + блик
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
im = layer(im, dil(m, 30).filter(ImageFilter.GaussianBlur(40)), (255, 190, 40), 0.5)
im = layer(im, m, OL); im = layer(im, hexa(.5, .5, .42, math.pi / 6), (255, 215, 90))
g = Image.new("L", (S, S)); gp = g.load()
for y in range(S):
    v = int(255 * (y / S))
    for x in range(0, S, 1): pass
grad = Image.linear_gradient("L").resize((S, S))
fill = Image.new("RGBA", (S, S), (255, 190, 30, 255)); dark = Image.new("RGBA", (S, S), (225, 110, 0, 255))
fillg = Image.composite(dark, fill, grad); fillg.putalpha(inner)
im = Image.alpha_composite(im, fillg)
im = layer(im, AND(ell(.38, .34, .12, .07), inner), (255, 250, 220), 0.9)
im = layer(im, AND(ell(.6, .3, .04, .03), inner), (255, 255, 255), 0.8)
save(im, "hh_cell_full")
# 3. пчела-страж (вид сбоку, смотрит вправо), без крыльев
body = ell(.52, .56, .27, .2); head = ell(.79, .52, .12, .12); sting = poly([(.24, .55), (.12, .6), (.25, .64)])
B = U(body, head, sting)
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
im = layer(im, dil(B, 30).filter(ImageFilter.GaussianBlur(36)), (255, 210, 80), 0.45)
im = layer(im, dil(B, 16), (28, 14, 6))
im = layer(im, U(body, sting), (255, 196, 30))
for sx in (.40, .52, .64):
    im = layer(im, AND(poly([(sx - .035, .3), (sx + .035, .3), (sx + .05, .82), (sx - .02, .82)]), body), (35, 22, 12))
im = layer(im, SUB(body, shift(body, -.03, -.035)), (215, 120, 0), 0.9)
im = layer(im, head, (40, 26, 18)); im = layer(im, AND(ell(.82, .47, .045, .045), head), (255, 255, 255))
im = layer(im, AND(ell(.83, .465, .022, .022), head), (20, 10, 10))
im = layer(im, line([(.8, .42), (.84, .26), (.9, .22)], .018), (28, 14, 6))
im = layer(im, line([(.75, .42), (.74, .25), (.79, .19)], .018), (28, 14, 6))
im = layer(im, AND(ell(.47, .43, .1, .045), body), (255, 245, 200), 0.85)
im = layer(im, line([(.52, .74), (.5, .86)], .02), (28, 14, 6)); im = layer(im, line([(.62, .73), (.63, .85)], .02), (28, 14, 6))
save(im, "hh_bee_body")
# 4. крыло (низ-центр = основание, тянется вверх)
w = ell(.5, .38, .2, .34)
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
im = layer(im, dil(w, 10), (60, 70, 110), 0.8); im = layer(im, w, (215, 240, 255), 0.6)
im = layer(im, line([(.5, .7), (.47, .3), (.42, .14)], .012), (120, 150, 200), 0.8)
im = layer(im, line([(.5, .65), (.6, .3)], .01), (120, 150, 200), 0.6)
im = layer(im, AND(ell(.42, .28, .06, .12), w), (255, 255, 255), 0.7)
save(im, "hh_bee_wing")
# 5. сотовый тайл (бесшовный, белые линии): гексы с шагом по сетке 1 x sqrt3
im = Image.new("L", (S, S), 0); d = ImageDraw.Draw(im)
r = 0.25; h = math.sqrt(3) / 2 * r
# плотная укладка «pointy-top» в квадрате 1x1: используем r так, чтобы период был 1: столбцы шаг sqrt3*r, ряды 1.5r -> берём 2 столбца, 2 ряда пары
rx = 1 / 2 / math.sqrt(3) * 2 / 1  # подгон
r = 1 / (2 * math.sqrt(3)) * 1.0 * 2 / 2
cw = math.sqrt(3) * r  # = 0.5
rh = 1.5 * r
# период по Y = 3r ≈ 0.866 -> растягиваем по y, чтобы был ровно 1
for row in range(-1, 4):
    for col in range(-1, 4):
        cx = col * cw + (cw / 2 if row % 2 else 0); cy = row * rh
        pts = [(cx + r * math.cos(math.pi / 6 + k * math.pi / 3), (cy + r * math.sin(math.pi / 6 + k * math.pi / 3)) / (3 * r)) for k in range(7)]
        d.line([C(*p) for p in pts], fill=255, width=26)
tile = Image.new("RGBA", (S, S), (255, 255, 255, 0)); tile.putalpha(im.filter(ImageFilter.GaussianBlur(3)))
save(tile, "hh_hextile")
# 6. атлас рун 4x4 (1024, ячейка 256): угловатые глифы, белые с ореолом
random.seed(7)
glyphs = [
    [(.5, .12, .5, .88), (.5, .3, .78, .14), (.5, .52, .78, .36)],            # ᚠ
    [(.3, .12, .3, .88), (.3, .12, .7, .5), (.7, .5, .3, .88)],
    [(.5, .12, .5, .88), (.22, .3, .78, .7)],
    [(.3, .12, .3, .88), (.7, .12, .7, .88), (.3, .4, .7, .6)],                # ᚺ
    [(.5, .12, .5, .88), (.5, .5, .22, .2), (.5, .5, .78, .2)],               # ᛉ
    [(.25, .15, .75, .85), (.75, .15, .25, .85), (.25, .15, .25, .85)],
    [(.5, .1, .25, .5), (.25, .5, .5, .9), (.5, .9, .75, .5), (.75, .5, .5, .1)],  # ᛜ
    [(.3, .12, .3, .88), (.3, .12, .72, .34), (.72, .34, .3, .56), (.3, .56, .72, .88)],
    [(.5, .12, .5, .88), (.28, .28, .5, .12), (.72, .28, .5, .12)],           # ᛏ
    [(.3, .88, .3, .12), (.3, .5, .72, .12), (.3, .5, .72, .88)],             # ᚲ
    [(.25, .12, .75, .88), (.75, .12, .25, .88)],                             # ᚷ
    [(.3, .12, .3, .88), (.3, .12, .7, .4), (.7, .4, .7, .88)],
    [(.5, .12, .5, .88), (.25, .32, .75, .32), (.25, .68, .75, .68)],
    [(.28, .12, .72, .5), (.72, .5, .28, .88), (.72, .12, .28, .5), (.28, .5, .72, .88)],  # ᛞ-подобный
    [(.5, .1, .5, .9), (.5, .35, .25, .6), (.5, .35, .75, .6)],
    [(.25, .2, .5, .5), (.5, .5, .75, .2), (.5, .5, .5, .88), (.3, .88, .7, .88)],
]
A = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
for i, gl in enumerate(glyphs):
    m = blank()
    for (x0, y0, x1, y1) in gl: line([(x0, y0), (x1, y1)], .075, m)
    cell = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cell = layer(cell, dil(m, 22).filter(ImageFilter.GaussianBlur(34)), (255, 255, 255), 0.55)
    cell = layer(cell, m, (255, 255, 255))
    A.alpha_composite(cell.resize((256, 256), Image.LANCZOS), ((i % 4) * 256, (i // 4) * 256))
A.save(f"{OUT}/ga_runes.png")
# 7. атлас каменных чешуек 2x2 (512): неровные плиты с трещинкой, серо-голубой камень ножа
A = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
for i in range(4):
    random.seed(30 + i); n = 9
    pts = []
    for k in range(n):
        a = k / n * 2 * math.pi + random.uniform(-.2, .2); rr = random.uniform(.33, .45)
        pts.append((.5 + rr * math.cos(a), .5 + rr * math.sin(a)))
    m = poly(pts)
    cell = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    cell = layer(cell, dil(m, 12), (30, 30, 45))
    cell = layer(cell, m, (138, 144, 165))
    cell = layer(cell, SUB(m, shift(m, .04, .05)), (190, 198, 220), 0.9)
    cell = layer(cell, SUB(m, shift(m, -.05, -.05)), (85, 90, 112), 0.9)
    cx = [(.5 + random.uniform(-.1, .1), .2), (.5, .5), (.35 + random.uniform(-.05, .05), .75)]
    cell = layer(cell, AND(line(cx, .02), ero(m, 10)), (45, 45, 62), 0.9)
    for _ in range(5):
        x, y = random.uniform(.3, .7), random.uniform(.3, .7)
        cell = layer(cell, AND(ell(x, y, .02, .015), m), (110, 115, 135), 0.8)
    A.alpha_composite(cell.resize((256, 256), Image.LANCZOS), ((i % 2) * 256, (i // 2) * 256))
A.save(f"{OUT}/ga_chips.png")
# превью
fs = ["hh_cell_empty", "hh_cell_full", "hh_bee_body", "hh_bee_wing", "hh_hextile", "ga_chips", "ga_runes"]
P = Image.new("RGBA", (256 * len(fs), 256), (60, 60, 80, 255))
for i, f in enumerate(fs): P.alpha_composite(Image.open(f"{OUT}/{f}.png").convert("RGBA").resize((256, 256)), (256 * i, 0))
P.convert("RGB").save(f"{OUT}/preview.jpg")
