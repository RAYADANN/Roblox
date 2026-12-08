# vfx-mythicA: тематические атласы 2x2 (512px, ячейка 256) + маски ForceField. PIL+numpy. python gen_mythic_a_tex.py <out_dir>
import sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]
S = 1024  # суперсэмпл ячейки
OL = (18, 14, 38, 255)
JP = "/usr/share/fonts/opentype/noto/NotoSerifCJK-Bold.ttc"

def glyph_cell(draw_fn, glow=True, outline=False):
    """белая форма + мягкий ореол (для additive, цвет задаёт Color частицы)"""
    m = Image.new("L", (S, S), 0); d = ImageDraw.Draw(m); draw_fn(d, m)
    a = np.asarray(m).astype(float) / 255
    out = np.zeros((S, S, 4))
    if glow:
        g = np.asarray(m.filter(ImageFilter.GaussianBlur(S * 0.035))).astype(float) / 255
        g2 = np.asarray(m.filter(ImageFilter.GaussianBlur(S * 0.09))).astype(float) / 255
        halo = np.clip(g * 0.9 + g2 * 0.6, 0, 1)
    else:
        halo = np.zeros_like(a)
    alpha = np.clip(np.maximum(a, halo * 0.75), 0, 1)
    out[..., 0:3] = 255; out[..., 3] = alpha * 255
    return Image.fromarray(out.astype(np.uint8), "RGBA").resize((256, 256), Image.LANCZOS)

def color_cell(draw_fn):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im); draw_fn(d, im)
    return im.resize((256, 256), Image.LANCZOS)

def atlas(cells, name):
    A = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    for i, c in enumerate(cells):
        A.paste(c, ((i % 2) * 256, (i // 2) * 256), c)
    A.save(f"{OUT}/{name}.png")
    bg = Image.new("RGBA", A.size, (30, 20, 40, 255)); bg.alpha_composite(A); bg.convert("RGB").save(f"{OUT}/{name}_preview.jpg")

C = S / 2
def poly(d, pts, fill=255, **kw): d.polygon([(C + x * C, C - y * C) for x, y in pts], fill=fill, **kw)
def ell(d, cx, cy, rx, ry, fill=255, **kw): d.ellipse([C + (cx - rx) * C, C - (cy + ry) * C, C + (cx + rx) * C, C - (cy - ry) * C], fill=fill, **kw)

# ---------- ONI: 鬼 · мицудомоэ · огонь-хитодама · лепесток сакуры
def kanji(ch):
    def f(d, m):
        font = ImageFont.truetype(JP, int(S * 0.62), index=0)
        d.text((C, C), ch, font=font, fill=255, anchor="mm")
    return f
def tomoe(d, m):
    ell(d, 0, 0, 0.5, 0.5)
    ell(d, 0, 0, 0.42, 0.42, fill=0)
    for k in range(3):
        a0 = k * 2 * math.pi / 3
        hx, hy = 0.14 * math.cos(a0), 0.14 * math.sin(a0)
        ell(d, hx, hy, 0.13, 0.13)
        L, R = [], []
        for t in np.linspace(0, 1, 30):
            a = a0 - t * 2.1; r = 0.14 + 0.2 * t; w = 0.13 * (1 - t) ** 0.8
            cx, cy = r * math.cos(a), r * math.sin(a)
            L.append((cx + w * math.cos(a), cy + w * math.sin(a))); R.append((cx - w * math.cos(a), cy - w * math.sin(a)))
        poly(d, L + list(reversed(R)))
def hitodama(d, m):
    # пламя-капля с хвостом вверх
    pts = []
    for t in np.linspace(0, 2 * math.pi, 80):
        r = 0.3
        x = r * math.sin(t); y = -0.25 + r * math.cos(t) * 0.95
        if math.cos(t) > 0:
            k = math.cos(t)
            y += k ** 2 * 0.62; x *= (1 - k ** 3 * 0.85); x += 0.12 * k ** 3 * math.sin(k * 3)
        pts.append((x, y))
    poly(d, pts)
    ell(d, -0.02, -0.28, 0.12, 0.12, fill=0)
    ell(d, -0.02, -0.28, 0.07, 0.07)
def petal(d, m):
    pts = []
    for t in np.linspace(0, math.pi, 60):
        x = 0.32 * math.sin(t) * (1 - 0.25 * math.cos(t)); y = -0.42 + 0.84 * (1 - math.cos(t)) / 2
        pts.append((x, y))
    pts += [(-x, y) for x, y in reversed(pts)]
    # вырез на конце
    pts = [(x, y - (0.12 * max(0, 1 - abs(x) / 0.1) if y > 0.3 else 0)) for x, y in pts]
    poly(d, pts)
atlas([glyph_cell(kanji("鬼")), glyph_cell(tomoe), glyph_cell(kanji("魔")), glyph_cell(kanji("炎"))], "oni_seal")
def petal_v(sx, sy, rot):
    def f(d, m):
        pts = []
        for t in np.linspace(0, math.pi, 60):
            x = 0.32 * sx * math.sin(t) * (1 - 0.25 * math.cos(t)); y = (-0.42 + 0.84 * (1 - math.cos(t)) / 2) * sy
            pts.append((x, y))
        pts += [(-x, y) for x, y in reversed(pts)]
        pts = [(x, y - (0.12 * sy * max(0, 1 - abs(x) / 0.1) if y > 0.3 * sy else 0)) for x, y in pts]
        c, s_ = math.cos(rot), math.sin(rot)
        poly(d, [(x * c - y * s_, x * s_ + y * c) for x, y in pts])
        poly(d, [(x * 0.08 * c - y * 0.55 * s_, x * 0.08 * s_ + y * 0.55 * c) for x, y in pts], fill=200)  # жилка
    return f
atlas([glyph_cell(petal_v(1, 1, 0)), glyph_cell(petal_v(0.8, 1.05, 0.7)), glyph_cell(petal_v(1.1, 0.85, -0.9)), glyph_cell(petal_v(0.6, 1.0, 2.2))], "oni_petal")
def single(cell, name):
    cell.save(f"{OUT}/{name}.png")

# ---------- VOID: осколок · осколок-2 · вихрь-спираль · «глаз пустоты» (кольцо с зрачком)
def shard(pts):
    def f(d, m):
        poly(d, pts)
        poly(d, [(x * 0.55 + 0.03, y * 0.55 + 0.03) for x, y in pts], fill=150)  # грань темнее
    return f
def spiral(d, m):
    for arm in range(3):
        pts = []
        for t in np.linspace(0.05, 1, 60):
            a = arm * 2 * math.pi / 3 + t * 4.2; r = 0.46 * t
            w = 0.07 * t
            pts.append((r * math.cos(a), r * math.sin(a), w))
        left = [(x + w * math.cos(math.atan2(y, x) + 1.57), y + w * math.sin(math.atan2(y, x) + 1.57)) for x, y, w in pts]
        right = [(x - w * math.cos(math.atan2(y, x) + 1.57), y - w * math.sin(math.atan2(y, x) + 1.57)) for x, y, w in pts]
        poly(d, left + list(reversed(right)))
    ell(d, 0, 0, 0.08, 0.08)
def rift(d, m):
    # щель-разлом: ромб с рваными краями
    pts = []
    for t in np.linspace(0, 2 * math.pi, 40, endpoint=False):
        r = 0.46 if abs(math.sin(t)) > 0.97 else 0.12 + 0.05 * ((int(t * 10) % 3) - 1)
        pts.append((0.12 * math.cos(t) * (1.4 if abs(math.sin(t)) < 0.5 else 1), r * math.sin(t) if abs(math.sin(t)) > 0.3 else 0.12 * math.sin(t)))
    poly(d, [(0, 0.48), (0.07, 0.15), (0.16, 0.05), (0.06, -0.08), (0.1, -0.3), (0, -0.48), (-0.06, -0.2), (-0.15, -0.05), (-0.06, 0.06), (-0.1, 0.28)])
atlas([glyph_cell(shard([(0, 0.48), (0.16, 0.05), (0.06, -0.45), (-0.12, -0.1)])),
       glyph_cell(shard([(-0.05, 0.42), (0.2, 0.2), (0.12, -0.4), (-0.18, -0.3), (-0.2, 0.1)])),
       glyph_cell(rift), glyph_cell(shard([(0.02, 0.46), (0.12, 0.0), (0.03, -0.46), (-0.1, 0.05)]))], "void_atlas")
single(glyph_cell(spiral), "void_spiral")

# ---------- MUMMY: скарабей · анкх · око Гора · бинт (серый-тон, тонируется)
def scarab(d, m):
    ell(d, 0, -0.08, 0.22, 0.28)            # тело
    ell(d, 0, 0.26, 0.13, 0.09)             # голова
    poly(d, [(0, -0.36), (0.02, 0.18), (-0.02, 0.18)], fill=0)  # шов надкрылий
    for s in (-1, 1):
        for k, (y, a) in enumerate(((0.12, 0.5), (-0.05, 0.0), (-0.22, -0.5))):
            poly(d, [(s * 0.18, y + 0.02), (s * 0.4, y + 0.02 + a * 0.18), (s * 0.42, y - 0.02 + a * 0.18), (s * 0.18, y - 0.02)])
        poly(d, [(s * 0.04, 0.33), (s * 0.18, 0.46), (s * 0.15, 0.48), (s * 0.02, 0.35)])
    # крылья-солнце
    for s in (-1, 1):
        poly(d, [(s * 0.2, 0.05), (s * 0.48, 0.18), (s * 0.46, 0.08), (s * 0.48, 0.02), (s * 0.44, -0.06), (s * 0.22, -0.08)], fill=200)
def ankh(d, m):
    ell(d, 0, 0.24, 0.17, 0.22); ell(d, 0, 0.25, 0.09, 0.14, fill=0)
    poly(d, [(-0.34, 0.03), (0.34, 0.03), (0.34, -0.06), (-0.34, -0.06)])
    poly(d, [(-0.07, 0.04), (0.07, 0.04), (0.11, -0.48), (-0.11, -0.48)])
def horus(d, m):
    w = 0.045
    def line(pts):
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            dx, dy = x2 - x1, y2 - y1; L = math.hypot(dx, dy); nx, ny = -dy / L * w, dx / L * w
            poly(d, [(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)])
            ell(d, x2, y2, w, w)
    line([(-0.42, 0.28), (-0.1, 0.36), (0.25, 0.32), (0.45, 0.26)])     # бровь
    eye = [(-0.38, 0.08), (-0.15, 0.2), (0.12, 0.2), (0.35, 0.08), (0.12, -0.02), (-0.15, -0.02), (-0.38, 0.08)]
    line(eye); ell(d, -0.02, 0.09, 0.1, 0.1)
    line([(-0.05, -0.02), (-0.05, -0.4)])                                 # слеза
    line([(0.1, -0.02), (0.2, -0.28), (0.35, -0.35), (0.42, -0.25)])     # завиток
def bandage(d, m):
    # волнистая полоса бинта с тоном (серые складки) и рваным концом
    pts_t, pts_b = [], []
    for t in np.linspace(-0.46, 0.46, 50):
        y = 0.09 * math.sin(t * 7)
        pts_t.append((t, y + 0.09)); pts_b.append((t, y - 0.09))
    poly(d, pts_t + list(reversed(pts_b)), fill=235)
    for t in np.linspace(-0.4, 0.4, 7):
        y = 0.09 * math.sin(t * 7)
        poly(d, [(t - 0.01, y + 0.09), (t + 0.03, y + 0.09), (t - 0.01, y - 0.09), (t - 0.05, y - 0.09)], fill=170)
    poly(d, [(0.44, 0.1), (0.5, 0.05), (0.46, 0.0), (0.52, -0.05), (0.44, -0.1)], fill=0)
def glyph_soft(fn):  # бинт без сильного ореола (alpha-смешивание, тень складок)
    return glyph_cell(fn, glow=False)
atlas([glyph_cell(scarab), glyph_cell(ankh), glyph_cell(horus), glyph_cell(ankh)], "mummy_atlas")
single(glyph_soft(bandage), "mummy_bandage")

# ---------- XMAS: цветные предметы с обводкой (как хэллоуин-атлас): шар · леденец · подарок · остролист
def ol_poly(d, pts, col, w=0.035):
    d.polygon([(C + x * C, C - y * C) for x, y in pts], fill=col, outline=OL, width=int(w * C))
def ol_ell(d, cx, cy, rx, ry, col, w=0.035):
    d.ellipse([C + (cx - rx) * C, C - (cy + ry) * C, C + (cx + rx) * C, C - (cy - ry) * C], fill=col, outline=OL, width=int(w * C))
def bauble(d, im):
    ol_poly(d, [(-0.09, 0.33), (0.09, 0.33), (0.09, 0.42), (-0.09, 0.42)], (230, 190, 80, 255))
    ol_ell(d, 0, 0.47, 0.06, 0.05, (0, 0, 0, 0), 0.025)
    ol_ell(d, 0, -0.04, 0.38, 0.38, (225, 30, 55, 255))
    ell(d, 0, -0.04, 0.3, 0.07, fill=(250, 210, 90, 255))
    ell(d, -0.13, 0.12, 0.08, 0.1, fill=(255, 190, 200, 255)); ell(d, -0.16, 0.16, 0.035, 0.045, fill=(255, 255, 255, 255))
def cane(d, im):
    path = [(0.18, -0.46), (0.18, 0.2)] + [(0.0 + 0.18 * math.cos(t), 0.2 + 0.18 * math.sin(t)) for t in np.linspace(0, math.pi, 24)][1:] + [(-0.18, 0.12)]
    def thick(dd, col, ww):
        for (x1, y1), (x2, y2) in zip(path, path[1:]):
            dx, dy = x2 - x1, y2 - y1; L = math.hypot(dx, dy) or 1; nx, ny = -dy / L * ww, dx / L * ww
            poly(dd, [(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)], fill=col)
            ell(dd, x2, y2, ww, ww, fill=col)
        ell(dd, path[0][0], path[0][1], ww, ww, fill=col)
    w = 0.08
    thick(d, OL, w + 0.035); thick(d, (250, 245, 240, 255), w)
    mk = Image.new("L", (S, S), 0); thick(ImageDraw.Draw(mk), 255, w)
    st = Image.new("RGBA", (S, S), (0, 0, 0, 0)); sd = ImageDraw.Draw(st)
    for k in np.arange(-1.6, 1.6, 0.16):
        poly(sd, [(-1, k - 0.5), (1, k + 0.5), (1, k + 0.57), (-1, k - 0.43)], fill=(220, 30, 50, 255))
    im.paste(st, (0, 0), Image.fromarray((np.asarray(mk) * (np.asarray(st)[..., 3] > 0)).astype(np.uint8)))
def gift(d, im):
    ol_poly(d, [(-0.33, 0.12), (0.33, 0.12), (0.33, -0.4), (-0.33, -0.4)], (40, 170, 90, 255))
    ol_poly(d, [(-0.38, 0.12), (0.38, 0.12), (0.38, 0.24), (-0.38, 0.24)], (55, 195, 105, 255))
    poly(d, [(-0.06, 0.24), (0.06, 0.24), (0.06, -0.4), (-0.06, -0.4)], fill=(250, 200, 70, 255))
    for s in (-1, 1):
        ol_poly(d, [(0, 0.25), (s * 0.24, 0.42), (s * 0.28, 0.3), (s * 0.1, 0.25)], (250, 200, 70, 255), 0.03)
    ol_ell(d, 0, 0.27, 0.06, 0.05, (255, 215, 90, 255), 0.025)
def holly(d, im):
    for s, rot in ((-1, 0.5), (1, -0.5)):
        pts = []
        for t in np.linspace(0, 1, 40):
            x = t * 0.42; y = 0.12 * math.sin(t * math.pi) * (1 + 0.35 * math.sin(t * math.pi * 6))
            pts.append((x, y))
        pts += [(x, -y) for x, y in reversed(pts)]
        c, s_ = math.cos(rot), math.sin(rot)
        pts = [(s * (x * c - y * s_) , (x * s_ + y * c) * 1 - 0.05) for x, y in pts]
        ol_poly(d, pts, (35, 150, 70, 255), 0.03)
    for cx, cy in ((-0.06, 0.05), (0.07, 0.07), (0.0, 0.16)):
        ol_ell(d, cx, cy, 0.075, 0.075, (225, 25, 45, 255), 0.03)
        ell(d, cx - 0.025, cy + 0.025, 0.02, 0.02, fill=(255, 200, 200, 255))
atlas([color_cell(bauble), color_cell(cane), color_cell(gift), color_cell(holly)], "xmas_atlas")

# ---------- маски ForceField 256 (R — порядок проявления; как ff_frost/ff_ghost)
N = 256; yy, xx = np.mgrid[0:N, 0:N] / N
def noise(sc, seed):
    r = np.random.default_rng(seed); g = r.random((sc + 1, sc + 1)); g[-1] = g[0]; g[:, -1] = g[:, 0]
    x = xx * sc; y = yy * sc; x0 = x.astype(int); y0 = y.astype(int); fx = x - x0; fy = y - y0
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    a = g[y0, x0]; b = g[y0, x0 + 1]; c = g[y0 + 1, x0]; dd = g[y0 + 1, x0 + 1]
    return a * (1 - fx) * (1 - fy) + b * fx * (1 - fy) + c * (1 - fx) * fy + dd * fx * fy
def save_mask(v, name):
    v = np.clip(v, 0, 1); Image.fromarray((np.stack([v, v * 0.8, v * 0.8], -1) * 255).astype(np.uint8)).save(f"{OUT}/{name}.png")
# Oni: языки пламени (вертикальные волнистые полосы, тянутся вверх)
fl = np.sin((xx * 6 + 0.35 * noise(6, 11) + 0.15 * np.sin(yy * 2 * np.pi * 3)) * 2 * np.pi) * 0.5 + 0.5
save_mask(0.08 + 0.75 * fl ** 3 * (0.5 + 0.5 * noise(8, 12)) + 0.2 * noise(16, 13), "ff_oni")
# Void: туманность-завихрения + звёздные точки
ang = np.arctan2(yy - 0.5, xx - 0.5); rr = np.hypot(xx - 0.5, yy - 0.5)
sw = np.sin(ang * 3 + rr * 18 + 2 * noise(5, 21)) * 0.5 + 0.5
stars = (np.random.default_rng(22).random((N, N)) > 0.992).astype(float)
stars = np.asarray(Image.fromarray((stars * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))).astype(float) / 255
save_mask(0.06 + 0.55 * sw ** 2 * noise(8, 23) * 1.6 + stars, "ff_void")
# Mummy: косые полосы бинтов + шум (рваные края)
bd = (np.sin((yy * 7 + xx * 2.5 + 0.1 * noise(10, 31)) * 2 * np.pi) * 0.5 + 0.5)
save_mask(0.1 + 0.6 * (bd > 0.55) * (0.6 + 0.4 * noise(24, 32)) + 0.15 * noise(8, 33), "ff_mummy")
# Tree: снег-иней + мерцающие огоньки
dots = (np.random.default_rng(41).random((N, N)) > 0.995).astype(float)
dots = np.asarray(Image.fromarray((dots * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.2))).astype(float) / 255
save_mask(0.1 + 0.35 * noise(10, 42) ** 2 + 1.3 * dots, "ff_xmas")
print("ok")
