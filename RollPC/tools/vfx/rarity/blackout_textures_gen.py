import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
rng = np.random.default_rng(7)
N = 512
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32)
cx = cy = (N - 1) / 2
dx, dy = xx - cx, yy - cy
R = np.sqrt(dx * dx + dy * dy) / (N / 2)  # 0 centre, 1 edge
TH = np.arctan2(dy, dx)

def save(name, rgb, a):
    a = np.clip(a, 0, 1)
    if rgb is None:
        rgb = np.ones((N, N, 3), np.float32)
    rgb = np.clip(rgb, 0, 1)
    img = np.dstack([rgb, a[..., None]]) * 255
    Image.fromarray(img.astype(np.uint8), 'RGBA').save(name)

def angnoise(n, octaves=(8, 16, 32, 64), seed=0):
    r = np.random.default_rng(seed)
    out = np.zeros(n)
    for k in octaves:
        v = r.random(k)
        x = np.linspace(0, k, n, endpoint=False)
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        out += (v[i % k] * (1 - f) + v[(i + 1) % k] * f) / (k ** 0.35)
    out -= out.min(); out /= out.max()
    return out

# 1. corona: bright thin limb at r=0.42 + uneven streamers outward to edge
A = 2048
an = angnoise(A, (6, 12, 24, 48, 96), 1)
an2 = angnoise(A, (40, 80, 160), 2)
idx = ((TH + np.pi) / (2 * np.pi) * A).astype(int) % A
streamer = an[idx] ** 2.2 * 0.9 + an2[idx] ** 4 * 0.6
r0 = 0.40
limb = np.exp(-((R - r0) / 0.018) ** 2)
glow_in = np.exp(-np.clip(R - r0, 0, None) / (0.05 + 0.33 * streamer)) * (R > r0 - 0.01)
inner = np.exp(-np.clip(r0 - R, 0, None) / 0.012) * (R <= r0)
a = limb * 1.0 + glow_in * 0.85 + inner * 0.6
a *= np.clip((1 - R) / 0.08, 0, 1)
save('bo_corona.png', None, gaussian_filter(a, 0.7))

# 2. rays: thin god-rays from a ring outward (additive white)
an3 = angnoise(A, (180, 360), 3)
rays = (an3[idx] > 0.62) * (an3[idx] - 0.62) / 0.38
rays = gaussian_filter(rays, 1.2)
a = rays * np.exp(-np.clip(R - 0.38, 0, None) / 0.22) * np.clip((R - 0.34) / 0.05, 0, 1)
a *= np.clip((1 - R) / 0.1, 0, 1)
save('bo_rays.png', None, a * 1.6)

# 3. disk: black core + thin violet-white limb (alpha-blended; colour = tint)
a = np.clip((0.86 - R) / 0.02, 0, 1)
rgb = np.zeros((N, N, 3), np.float32)
limb = np.exp(-((R - 0.84) / 0.03) ** 2)
for c in range(3):
    rgb[..., c] = limb
# faint inner gradient so it is not flat black: deep indigo
rgb[..., 0] += 0.05 * (R / 0.86) ** 3
rgb[..., 2] += 0.12 * (R / 0.86) ** 3
save('bo_disk.png', rgb, a)

# 4. void crack atlas 2x2 (alpha blend): nebula + stars inside, hot white rim
def crack_mask(seed, h=256):
    r = np.random.default_rng(seed)
    from PIL import ImageDraw
    img = Image.new('L', (h * 2, h * 2), 0); d = ImageDraw.Draw(img)
    def branch(x, y, base, length, width, depth):
        travelled = 0
        while travelled < length:
            seg = r.uniform(10, 22)
            ang = base + r.normal(0, 0.5)
            nx, ny = x + np.cos(ang) * seg * 2, y + np.sin(ang) * seg * 2
            w = max(2, width * (1 - travelled / length) * 2)
            d.line([(x, y), (nx, ny)], fill=255, width=int(w))
            d.ellipse([nx - w / 2, ny - w / 2, nx + w / 2, ny + w / 2], fill=255)
            if depth > 0 and r.random() < 0.35:
                branch(nx, ny, base + r.choice([-1, 1]) * r.uniform(0.5, 1.0), (length - travelled) * 0.5, w / 2 * 0.6, depth - 1)
            x, y = nx, ny; travelled += seg
    base = r.uniform(0, 2 * np.pi)
    branch(h, h, base, 120, 13, 2)
    branch(h, h, base + np.pi + r.normal(0, 0.25), 112, 13, 2)
    img = img.resize((h, h), Image.LANCZOS)
    return np.asarray(img, np.float32) / 255
H = 256
atlas_rgb = np.zeros((N, N, 3), np.float32); atlas_a = np.zeros((N, N), np.float32)
for i in range(4):
    m = crack_mask(10 + i)
    ms = gaussian_filter(m, 0.8)
    inside = gaussian_filter(m, 1.6)
    core = np.clip((inside - 0.6) / 0.25, 0, 1)  # deep interior
    rim = np.clip(ms * 1.0 - core * 0.85, 0, 1)
    halo = gaussian_filter(m, 6) * 0.9
    neb = gaussian_filter(rng.random((H, H)), 6); neb = (neb - neb.min()) / (neb.max() - neb.min())
    stars = (rng.random((H, H)) > 0.985).astype(np.float32); stars = gaussian_filter(stars, 0.6) * 3
    rgb = np.zeros((H, H, 3), np.float32)
    # interior: dark violet-blue nebula + stars
    rgb[..., 0] = core * (0.05 + 0.30 * neb) + stars * core
    rgb[..., 1] = core * (0.02 + 0.08 * neb) + stars * core
    rgb[..., 2] = core * (0.12 + 0.50 * neb) + stars * core
    for c, k in enumerate((0.92, 0.85, 1.0)):
        rgb[..., c] = rgb[..., c] * (1 - rim) + rim * k + halo * (1 - ms) * (0.55, 0.35, 1.0)[c]
    a = np.clip(ms + halo * 0.8, 0, 1)
    yo, xo = (i // 2) * H, (i % 2) * H
    atlas_rgb[yo:yo + H, xo:xo + H] = rgb
    atlas_a[yo:yo + H, xo:xo + H] = a
save('bo_voidcrack.png', atlas_rgb, atlas_a)

# 5. shock ring: crisp ring with soft glow, slightly broken
br = angnoise(A, (5, 9, 17), 5)
brk = np.clip((br[idx] - 0.18) / 0.15, 0, 1)
a = (np.exp(-((R - 0.80) / 0.025) ** 2) + 0.45 * np.exp(-((R - 0.78) / 0.09) ** 2)) * (0.35 + 0.65 * brk)
a *= np.clip((0.99 - R) / 0.03, 0, 1)
save('bo_shockring.png', None, a)

# 6. lens flare: hot core + anamorphic horizontal streak + 4 thin spikes
fl = np.exp(-(R / 0.05) ** 2) * 1.0 + np.exp(-(R / 0.18) ** 2) * 0.35
fl += np.exp(-(np.abs(dy) / (N / 2) / 0.012) ** 2) * np.exp(-np.abs(dx) / (N / 2) / 0.55) * 0.9
fl += np.exp(-(np.abs(dx) / (N / 2) / 0.008) ** 2) * np.exp(-np.abs(dy) / (N / 2) / 0.25) * 0.6
d1 = np.abs(dx - dy) / np.sqrt(2) / (N / 2); d2 = np.abs(dx + dy) / np.sqrt(2) / (N / 2)
fl += (np.exp(-(d1 / 0.006) ** 2) + np.exp(-(d2 / 0.006) ** 2)) * np.exp(-R / 0.18) * 0.35
fl *= np.clip((1 - R) / 0.05, 0, 1)
save('bo_flare.png', None, fl)

# preview sheet on dark-blue bg
sheet = Image.new('RGBA', (768, 512), (40, 46, 80, 255))
for k, n in enumerate(['bo_corona', 'bo_rays', 'bo_disk', 'bo_voidcrack', 'bo_shockring', 'bo_flare']):
    im = Image.open(n + '.png').resize((N // 2, N // 2))
    sheet.alpha_composite(im, ((k % 3) * 256, (k // 3) * 256))
sheet.save('sheet.png')
