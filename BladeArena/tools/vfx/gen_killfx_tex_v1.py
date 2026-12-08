"""BladeArena Kill FX v1 — свои текстуры (handpaint: чистые формы, нарисованные градиенты, обводка).
Запуск: python3 gen_killfx_tex_v1.py <out_dir>
Цветные (Coin, Crystal, VoidOrb) — красить в Roblox белым. Остальные — белые (форма), цвет задаёт эмиттер."""
import sys, os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
SS = 4


def grid(n):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    return (x + .5) / n, (y + .5) / n


def poly(n, pts):
    S = n * SS
    im = Image.new("L", (S, S), 0)
    ImageDraw.Draw(im).polygon([(x * S, y * S) for x, y in pts], fill=255)
    return np.asarray(im.resize((n, n), Image.LANCZOS)).astype(np.float32) / 255


def ellipse(n, cx, cy, rx, ry):
    S = n * SS
    im = Image.new("L", (S, S), 0)
    ImageDraw.Draw(im).ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=255)
    return np.asarray(im.resize((n, n), Image.LANCZOS)).astype(np.float32) / 255


def shrink(pts, k, c=(.5, .5)):
    return [(c[0] + (x - c[0]) * k, c[1] + (y - c[1]) * k) for x, y in pts]


def rgba(rgb, a):
    rgb = np.clip(rgb, 0, 1)
    return np.dstack([(rgb * 255).astype(np.uint8), (np.clip(a, 0, 1) * 255).astype(np.uint8)])


def save(name, arr):
    Image.fromarray(arr, "RGBA").save(os.path.join(OUT, name + ".png"))


def white(a, lum=None):
    l = np.ones_like(a) if lum is None else lum
    return rgba(np.dstack([l, l, l]), a)


def col(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)


def paint(mask_list, n):
    """mask_list: [(mask, color)] сверху вниз по порядку (позже — поверх)."""
    rgb = np.zeros((n, n, 3), np.float32)
    for m, c in mask_list:
        rgb = rgb * (1 - m[..., None]) + (c if isinstance(c, np.ndarray) and c.ndim == 3 else np.broadcast_to(c, (n, n, 3))) * m[..., None]
    return rgb


# ---------- 1. Монета: flipbook 2x2 (анфас / 3/4 / ребро / 3/4 с другой стороны)
def coin_frame(n, sx):
    x, y = grid(n)
    rx = max(.42 * sx, .06)
    out = ellipse(n, .5, .5, rx, .42)  # тёмная обводка
    rim = ellipse(n, .5, .5, rx - .03, .39)
    face = ellipse(n, .5, .5, max(rx - .085 * max(sx, .3), .02), .33)
    inner = ellipse(n, .5, .5, max(rx - .11 * max(sx, .3), .01), .30)
    # градиенты, нарисованные «руками»: сверху светлее
    t = np.clip((y - .1) / .8, 0, 1)[..., None]
    rimc = col("#ffe27a") * (1 - t) + col("#e8902a") * t
    facec = col("#ffd23d") * (1 - t) + col("#f2a12a") * t
    innerc = col("#fff1a8") * (1 - t) + col("#ffbf2f") * t
    # звезда-тиснение
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        r = .17 if i % 2 == 0 else .075
        pts.append((.5 + r * math.cos(a) * sx, .5 + r * math.sin(a)))
    star = poly(n, pts) * (sx > .25)
    starsh = poly(n, [(px + .012, py + .018) for px, py in pts]) * (sx > .25)
    hl = poly(n, [(.5 - rx * .55, .2), (.5 - rx * .25, .16), (.5 + rx * .55, .78), (.5 + rx * .3, .82)]) * rim * .55
    rgb = paint([(out, col("#7a3a0c")), (rim, rimc), (face, facec), (inner, innerc),
                 (starsh, col("#d9821f")), (star, col("#fff7d0")), (hl, col("#ffffff"))], n)
    return rgba(rgb, out)


n = 256
frames = [coin_frame(n, s) for s in (1.0, .62, .14, .62)]
frames[3] = frames[3][:, ::-1]
sheet = np.zeros((n * 2, n * 2, 4), np.uint8)
for i, f in enumerate(frames):
    sheet[(i // 2) * n:(i // 2 + 1) * n, (i % 2) * n:(i % 2 + 1) * n] = f
save("T_KFX_Coin2x2", sheet)

# ---------- 2. Кристалл льда: вытянутый шестигранник, 3 тона граней, тёмно-синяя обводка, белый блик
n = 256
pts = [(.5, .03), (.70, .25), (.66, .80), (.5, .97), (.33, .78), (.30, .24)]
out = poly(n, pts)
body = poly(n, shrink(pts, .88, (.5, .5)))
left = poly(n, [(.5, .08), (.5, .92), (.36, .76), (.34, .26)]) * body
right = poly(n, [(.5, .08), (.66, .27), (.62, .78), (.5, .92)]) * body
mid = poly(n, [(.5, .08), (.555, .3), (.545, .78), (.5, .92), (.45, .78), (.445, .3)]) * body
hl = poly(n, [(.40, .27), (.445, .2), (.43, .55), (.39, .6)]) * body
rgb = paint([(out, col("#1b3f8f")), (body, col("#7fd8ff")), (right, col("#3fa2f0")), (left, col("#b8ecff")),
             (mid, col("#e6f9ff")), (hl, col("#ffffff"))], n)
save("T_KFX_Crystal", rgba(rgb, out))

# ---------- 3. Конфетти: flipbook 2x2 (кувыркающаяся полоска), белая с тенью сгиба — красится эмиттером
n = 256
frames = []
for w, sk in ((.13, .0), (.08, .06), (.03, .1), (.08, -.06)):
    pts = [(.5 - w + sk, .18), (.5 + w + sk, .2), (.5 + w - sk, .82), (.5 - w - sk, .8)]
    a = poly(n, pts)
    x, y = grid(n)
    lum = np.where(y < .5, 1.0, .74)
    frames.append(white(a, lum))
sheet = np.zeros((n * 2, n * 2, 4), np.uint8)
for i, f in enumerate(frames):
    sheet[(i // 2) * n:(i // 2 + 1) * n, (i % 2) * n:(i % 2 + 1) * n] = f
save("T_KFX_Confetti2x2", sheet)

# ---------- 4. Солнечные лучи (санбёрст как у Hypershot): клинья разной длины, мягкий край, яркий центр
n = 256
x, y = grid(n)
dx, dy = x - .5, y - .5
r = np.hypot(dx, dy) * 2
th = np.arctan2(dy, dx)
rays = np.zeros_like(x)
K = 12
for i in range(K):
    t0 = -math.pi + i * 2 * math.pi / K + rng.uniform(-.08, .08)
    w = rng.uniform(.11, .2) * (1.0 if i % 2 == 0 else .65)
    L = rng.uniform(.8, .98) if i % 2 == 0 else rng.uniform(.5, .7)
    d = np.abs((th - t0 + math.pi) % (2 * math.pi) - math.pi)
    rays = np.maximum(rays, np.clip(1 - d / (w * (1 - r / L * .6)), 0, 1) ** .6 * np.clip(1 - r / L, 0, 1) ** .8)
core = np.clip(1 - r / .35, 0, 1) ** 1.5
save("T_KFX_Rays", white(np.clip(rays * .9 + core, 0, 1)))

# ---------- 5. Звезда 4-лучевая с ореолом (как жёлтые звёзды Hypershot): чёткое ядро + мягкий bloom
n = 256
x, y = grid(n)
dx, dy = np.abs(x - .5), np.abs(y - .5)
star = np.clip(1 - (np.sqrt(dx) + np.sqrt(dy)) / np.sqrt(.46), 0, 1)
star = np.clip(star * 3.0, 0, 1)
diag = np.clip(1 - (np.sqrt(np.abs(dx - dy) / 1.41 + 1e-6) + np.sqrt((dx + dy) / 1.41)) / np.sqrt(.22), 0, 1)
rr = np.hypot(x - .5, y - .5)
bloom = np.clip(1 - rr / .3, 0, 1) ** 2 * .55
a = np.clip(np.maximum(star, diag * 1.6 * .5) + bloom, 0, 1)
lum = np.clip(.75 + star * .25 + np.clip(1 - rr / .06, 0, 1), 0, 1)
save("T_KFX_StarHP", white(a, lum))

# ---------- 6. Кольцо-импульс: толстая полоса, яркая внутренняя кромка, мягкий наружный край
n = 256
x, y = grid(n)
r = np.hypot(x - .5, y - .5) * 2
band = np.clip((r - .62) / .06, 0, 1) * np.clip((.97 - r) / .3, 0, 1) ** .7
edge = np.clip(1 - np.abs(r - .66) / .035, 0, 1)
save("T_KFX_Ring", white(np.clip(band * .75 + edge, 0, 1), np.clip(.7 + edge * .3, 0, 1)))

# ---------- 7. Сфера пустоты: тёмное ядро + яркая фиолетовая кромка с обводкой (alpha, читается на светлом небе)
n = 256
x, y = grid(n)
r = np.hypot(x - .5, y - .5) * 2
out = ellipse(n, .5, .5, .46, .46)
rim = ellipse(n, .5, .5, .42, .42)
inner = ellipse(n, .5, .5, .34, .34)
t = np.clip((y - .1) / .8, 0, 1)[..., None]
innerc = col("#2a0b52") * (1 - t) + col("#12052a") * t
rimc = col("#e7a0ff") * (1 - t) + col("#9b3cff") * t
crescent = ellipse(n, .43, .4, .2, .2) * (1 - ellipse(n, .47, .44, .2, .2)) * inner
rgb = paint([(out, col("#2b0a4a")), (rim, rimc), (inner, innerc), (crescent, col("#7a3ad0"))], n)
save("T_KFX_VoidOrb", rgba(rgb, out))

# ---------- 8. Вихрь: 3 закручивающихся рукава (затягивание в точку), белый
n = 256
x, y = grid(n)
dx, dy = x - .5, y - .5
r = np.hypot(dx, dy) * 2
th = np.arctan2(dy, dx)
arms = np.zeros_like(x)
for k in range(3):
    ph = (th + r * 4.2 + k * 2 * math.pi / 3) % (2 * math.pi)
    arms = np.maximum(arms, np.clip(1 - np.abs(ph - math.pi) / (.55 * (1.1 - r * .5)), 0, 1))
a = arms * np.clip((r - .08) / .1, 0, 1) * np.clip((1 - r) / .35, 0, 1)
save("T_KFX_Vortex", white(np.clip(a * 1.2, 0, 1)))

# ---------- превью на светлом и тёмном
names = ["T_KFX_Coin2x2", "T_KFX_Crystal", "T_KFX_Confetti2x2", "T_KFX_Rays", "T_KFX_StarHP", "T_KFX_Ring", "T_KFX_VoidOrb", "T_KFX_Vortex"]
sheet = Image.new("RGB", (170 * len(names), 340), (30, 28, 44))
ImageDraw.Draw(sheet).rectangle([0, 170, 170 * len(names), 340], fill=(168, 210, 245))
for i, nm in enumerate(names):
    im = Image.open(os.path.join(OUT, nm + ".png")).resize((160, 160))
    for yy in (5, 175):
        sheet.paste(im, (i * 170 + 5, yy), im)
sheet.save(os.path.join(OUT, "_preview_sheet.jpg"), quality=90)
print("ok")
