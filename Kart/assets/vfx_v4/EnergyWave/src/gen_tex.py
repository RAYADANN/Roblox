import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import os
OUT = "/mnt/user-data/outputs/vfx_v4/EnergyWave/textures"
rng = np.random.default_rng(7)

# palette (EnergyWave card: white core -> cyan -> deep blue; violet accent from v4_02)
WHITE = np.array([1.0, 1.0, 1.0])
CORE = np.array([230, 252, 255]) / 255
CYAN = np.array([70, 205, 255]) / 255
DEEP = np.array([25, 80, 210]) / 255
VIOL = np.array([175, 95, 255]) / 255

def save_rgba(rgb, a, name):
    a = np.clip(a, 0, 1)
    rgb = np.clip(rgb, 0, 1)
    img = np.dstack([rgb, a[..., None]]) if rgb.ndim == 3 else np.dstack([rgb, rgb, rgb, a])
    Image.fromarray((img * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(OUT, name))

def save_white(a, name):
    a = np.clip(a, 0, 1)
    save_rgba(np.ones(a.shape + (3,)), a, name)

class Comp:
    """accumulate coloured layers -> straight-alpha RGBA"""
    def __init__(s, shape):
        s.c = np.zeros(shape + (3,)); s.a = np.zeros(shape)
    def add(s, a, col):
        a = np.clip(a, 0, 1)
        s.c += a[..., None] * col
        s.a += a
    def out(s):
        a = np.clip(s.a, 0, 1)
        rgb = s.c / np.maximum(s.a, 1e-6)[..., None]
        # over-bright regions go white (hot core)
        hot = np.clip(s.a - 1, 0, 1)[..., None]
        rgb = rgb * (1 - hot) + WHITE * hot
        return rgb, a

def periodic_noise(h, w, scale, seed, aniso=(1, 1)):
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.standard_normal((h, w)))
    fy = np.fft.fftfreq(h)[:, None] * h / aniso[0]
    fx = np.fft.fftfreq(w)[None, :] * w / aniso[1]
    k = np.sqrt(fx ** 2 + fy ** 2)
    f *= np.exp(-(k / scale) ** 2)
    n = np.real(np.fft.ifft2(f))
    n = (n - n.min()) / (n.max() - n.min())
    return n

def polar(n):
    y, x = np.mgrid[0:n, 0:n] + 0.5
    x = (x - n / 2) / (n / 2); y = (y - n / 2) / (n / 2)
    return x, y, np.sqrt(x * x + y * y), np.arctan2(y, x)

def ring(r, r0, w, glow=6, gk=0.35):
    return np.exp(-((r - r0) / w) ** 2) + gk * np.exp(-((r - r0) / (w * glow)) ** 2)

def edge_fade(r, lim=0.99, soft=0.04):
    return np.clip((lim - r) / soft, 0, 1)

# ---------------------------------------------------------------- 1. magic circle / compass (v4_02)
N = 1024
x, y, r, th = polar(N)
C = Comp((N, N))
C.add(ring(r, 0.935, 0.006, 5, 0.5), CORE)                 # outer crisp ring
C.add(0.6 * ring(r, 0.935, 0.02, 4, 0.4), CYAN)
C.add(ring(r, 0.875, 0.004, 6, 0.4), VIOL)                 # violet thin ring
# ticks ring 0.76..0.83
k = 72
ang = (th / (2 * np.pi) * k) % 1
long_ = ((np.floor(th / (2 * np.pi) * k) % 6) == 0)
tick_w = 0.10
tick = (np.abs(ang - 0.5) < tick_w).astype(float)
inner = np.where(long_, 0.755, 0.79)
band = ((r > inner) & (r < 0.83)).astype(float)
C.add(0.9 * tick * band, CYAN)
C.add(ring(r, 0.835, 0.003, 4, 0.3), CYAN)
# rune dashes ring at 0.71
segs = 40
sid = np.floor((th + np.pi) / (2 * np.pi) * segs).astype(int)
on = rng.random(segs) > 0.35
lens = rng.uniform(0.35, 0.9, segs)
local = ((th + np.pi) / (2 * np.pi) * segs) % 1
dash = (on[sid % segs] & (local < lens[sid % segs])).astype(float)
C.add(0.95 * dash * np.exp(-((r - 0.71) / 0.012) ** 4), WHITE)
C.add(0.35 * dash * np.exp(-((r - 0.71) / 0.04) ** 2), VIOL)
# bright cyan main ring (inner, like v4_02) with white core
C.add(ring(r, 0.615, 0.016, 5, 0.75), CYAN)
C.add(0.35 * np.exp(-((r - 0.9) / 0.07) ** 2), VIOL)
C.add(0.25 * np.exp(-((r - 0.6) / 0.09) ** 2), CYAN)
C.add(ring(r, 0.615, 0.005, 3, 0.2), WHITE)
C.add(ring(r, 0.50, 0.004, 6, 0.3), VIOL)
# compass star: 4 main points + 4 diagonals, two-tone (anime split shading)
def star_points(th0, L, w):
    a = np.zeros_like(r); lit = np.zeros_like(r)
    for kk in range(4):
        t0 = th0 + kk * np.pi / 2
        along = x * np.cos(t0) + y * np.sin(t0)
        perp = -x * np.sin(t0) + y * np.cos(t0)
        lim = w * np.clip(1 - along / L, 0, 1) * (along > -0.02)
        inside = np.clip((lim - np.abs(perp)) / 0.004, 0, 1)
        a = np.maximum(a, inside)
        lit = np.maximum(lit, inside * (perp > 0))
        # bright edge line
        a = np.maximum(a, 0)
    return a, lit
sa, sl = star_points(-np.pi / 2, 0.99, 0.085)
da, dl = star_points(-np.pi / 4, 0.58, 0.045)
C.add(0.55 * sa * (1 - sl), DEEP)
C.add(0.85 * sl, CYAN)
C.add(0.45 * da * (1 - dl), VIOL)
C.add(0.8 * dl, VIOL * 0.6 + WHITE * 0.4)
# hot tips: glow at main point tips
for kk in range(4):
    t0 = -np.pi / 2 + kk * np.pi / 2
    tx, ty = 0.93 * np.cos(t0), 0.93 * np.sin(t0)
    d = np.sqrt((x - tx) ** 2 + (y - ty) ** 2)
    C.add(0.8 * np.exp(-(d / 0.04) ** 2), WHITE)
    C.add(0.5 * np.exp(-(d / 0.11) ** 2), CYAN)
# centre stays dark (transparent) — beam fires through it
rgb, a = C.out()
a *= edge_fade(r)
a *= 1 - 0.85 * np.exp(-(r / 0.30) ** 4) * (1 - sa)
save_rgba(rgb, a, "T_MagicCircle_Compass.png")
# white mask variant for tinting
lum = np.clip(C.a, 0, 1) * edge_fade(r)
save_white(lum * a.clip(0, 1) ** 0.2, "T_MagicCircle_Compass_Mask.png")

# ---------------------------------------------------------------- 2. thin ring + broken arcs ring
N = 512
x, y, r, th = polar(N)
save_white((ring(r, 0.86, 0.012, 5, 0.45)) * edge_fade(r), "T_Ring_Thin.png")
# broken arcs (outer sweeping arcs of v4_02): 3 arcs tapering at the ends
arcs = np.zeros_like(r)
for s, ln in [(0.0, 0.26), (0.36, 0.22), (0.66, 0.24)]:
    u = ((th / (2 * np.pi)) % 1 - s) % 1
    t = np.clip(u / ln, 0, 1) * (u < ln)
    taper = np.sin(np.pi * t) ** 0.7
    w = 0.004 + 0.022 * taper
    arcs = np.maximum(arcs, (u < ln) * np.clip((w - np.abs(r - 0.88 + 0.03 * t)) / 0.006, 0, 1) * (0.4 + 0.6 * t))
glow = np.array(Image.fromarray((arcs * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(10))) / 255
save_white((arcs + 0.6 * glow) * edge_fade(r), "T_Ring_ArcSweep.png")

# ---------------------------------------------------------------- 3. beam body (U = length, seamless) & streak overlay
H, W = 256, 1024
v = (np.mgrid[0:H, 0:W][0] + 0.5) / H * 2 - 1
n1 = periodic_noise(H, W, 6, 11, aniso=(1, 1))
n2 = periodic_noise(H, W, 30, 12, aniso=(0.25, 1))
edge = 0.80 + 0.12 * (n1 - 0.5) * 2
av = np.abs(v)
B = Comp((H, W))
B.add(np.exp(-(av / 0.20) ** 4) * 1.2, WHITE)                       # white-hot core
B.add(np.exp(-(av / 0.42) ** 3) * (0.85 + 0.3 * (n2 - 0.5)), CYAN)  # cyan body, flowing
B.add(np.clip((edge - av) / 0.03, 0, 1) * 0.55, DEEP)              # deep-blue jagged rim
B.add(np.clip((edge - av) / 0.02, 0, 1) * np.exp(-((av - edge + 0.05) / 0.04) ** 2) * 0.9, CYAN * 0.5 + WHITE * 0.5)  # crisp edge line
rgb, a = B.out()
a *= np.clip((0.99 - av) / 0.05, 0, 1)
save_rgba(rgb, a, "T_Beam_Body.png")
# streak overlay: long dashes, scroll faster than body
S = np.zeros((H, W))
for i in range(46):
    vv = rng.normal(0, 0.33)
    if abs(vv) > 0.85: continue
    x0 = rng.uniform(0, W); L = rng.uniform(80, 420); th_ = rng.uniform(1.2, 3.5)
    xs = (np.arange(W) - x0) % W
    prof = np.clip(xs / L, 0, 1) * (xs < L)
    prof = np.sin(np.pi * prof) ** 0.6 * (xs < L)
    rows = np.arange(H)
    vrow = (rows + 0.5) / H * 2 - 1
    S += np.exp(-((vrow[:, None] - vv) * H / 2 / th_) ** 2) * prof[None, :] * rng.uniform(0.5, 1)
S = np.clip(S, 0, 1)
save_white(S * np.clip((0.95 - av) / 0.1, 0, 1), "T_Beam_Streaks.png")

# ---------------------------------------------------------------- 4. ribbon texture for spiral mesh (U seamless)
H, W = 128, 1024
v = (np.mgrid[0:H, 0:W][0] + 0.5) / H
nn = periodic_noise(H, W, 14, 21, aniso=(0.5, 1))
strokes = np.zeros((H, W))
for i in range(9):
    x0 = rng.uniform(0, W); L = rng.uniform(200, 600); c = rng.uniform(0.3, 0.7); wd = rng.uniform(0.08, 0.2)
    xs = (np.arange(W) - x0) % W
    t = np.clip(xs / L, 0, 1)
    tap = (np.sin(np.pi * t) ** 0.8) * (xs < L)
    hw = wd * tap
    cc = c + 0.12 * np.sin(t * np.pi * 2)
    strokes = np.maximum(strokes, np.clip((hw[None, :] - np.abs(v - cc[None, :])) / 0.02, 0, 1) * (0.55 + 0.45 * t[None, :]))
base = np.clip((0.5 - np.abs(v - 0.5)) / 0.12, 0, 1) * (0.25 + 0.35 * nn)
core = np.exp(-((v - 0.5) / 0.06) ** 2) * 0.9
save_white(np.clip(np.maximum(base, strokes) + core * 0.6, 0, 1), "T_Ribbon_Swirl.png")

# ---------------------------------------------------------------- 5. star flare (v4_03 / v4_04)
N = 512
x, y, r, th = polar(N)
def ray(ax, ay, w, L):
    along = np.abs(x * ax + y * ay); perp = np.abs(-x * ay + y * ax)
    return np.exp(-perp / (w * (1 - np.clip(along / L, 0, 1)) + 1e-4)) * np.clip(1 - along / L, 0, 1) ** 1.5
f = ray(1, 0, 0.018, 1.0) + ray(0, 1, 0.018, 0.85) + 0.5 * ray(0.7071, 0.7071, 0.012, 0.42) + 0.5 * ray(0.7071, -0.7071, 0.012, 0.42)
f += np.exp(-(r / 0.05) ** 2) + 0.35 * np.exp(-(r / 0.22) ** 2)
save_white(np.clip(f, 0, 1) * edge_fade(r, 1.0, 0.05), "T_StarFlare.png")

# ---------------------------------------------------------------- 6. spark streak (vertical, head at top -> VelocityParallel)
N = 256
yy, xx = np.mgrid[0:N, 0:N] + 0.5
u = (xx - N / 2) / (N / 2); t = yy / N  # t=0 top
w = 0.10 * np.clip(1 - (t - 0.08) / 0.9, 0, 1) ** 1.3
s = np.clip((w - np.abs(u)) / 0.04, 0, 1) * (t > 0.04)
s += 0.8 * np.exp(-((u / 0.12) ** 2 + ((t - 0.1) / 0.06) ** 2))
save_white(np.clip(s, 0, 1), "T_Spark_Streak.png")

# ---------------------------------------------------------------- 7. flipbook: energy burst / dissolve 4x4 (1024, 256 cells)
cell = 256
fb = np.zeros((1024, 1024))
x, y, r, th = polar(cell)
nz = periodic_noise(cell, cell, 10, 31)
nz2 = periodic_noise(cell, cell, 22, 32)
for i in range(16):
    t = i / 15
    R = 0.12 + 0.72 * (1 - (1 - t) ** 2.2)
    # swirl: rotate noise lookup by angle
    rot = (th + 2.2 * t + 1.6 * r) % (2 * np.pi)
    ii = ((rot / (2 * np.pi)) * cell).astype(int) % cell
    jj = (r * cell * 0.5).astype(int) % cell
    sw = nz2[jj, ii]
    shell = np.exp(-((r - R) / (0.10 + 0.18 * t)) ** 2)
    fill = 0.6 * np.exp(-(r / (R * 0.7)) ** 2) * (1 - t) ** 2.5
    dens = np.clip(0.9 * shell + fill, 0, 1.5) * (0.55 + 0.75 * sw)
    thr = 0.15 + 0.75 * t ** 1.4         # alpha erosion threshold
    a = np.clip((dens * (0.6 + 0.6 * nz) - thr) / 0.08, 0, 1)
    a *= edge_fade(r, 0.98, 0.06)
    a = 0.55 * a + 0.45 * np.clip((dens - thr - 0.35) / 0.05, 0, 1) * a  # two-tone (anime)
    gy, gx = divmod(i, 4)
    fb[gy * cell:(gy + 1) * cell, gx * cell:(gx + 1) * cell] = a
save_white(fb, "T_EnergyBurst_4x4.png")

# ---------------------------------------------------------------- 8. flipbook: crackle arcs 4x4 (charge lightning, loop)
img = Image.new("L", (1024, 1024), 0)
d = ImageDraw.Draw(img)
def bolt(p0, p1, depth, disp):
    if depth == 0: return [p0, p1]
    mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    o = rng.normal(0, disp)
    m = (mx - dy * o, my + dx * o)
    return bolt(p0, m, depth - 1, disp * 0.6)[:-1] + bolt(m, p1, depth - 1, disp * 0.6)
for i in range(16):
    gy, gx = divmod(i, 4)
    ox, oy = gx * 256 + 128, gy * 256 + 128
    for b in range(rng.integers(2, 4)):
        a0 = rng.uniform(0, 2 * np.pi); a1 = a0 + rng.uniform(1.2, 2.6)
        r0, r1 = rng.uniform(70, 115), rng.uniform(10, 40)
        p0 = (ox + r0 * np.cos(a0), oy + r0 * np.sin(a0)); p1 = (ox + r1 * np.cos(a1), oy + r1 * np.sin(a1))
        pts = bolt(p0, p1, 5, 0.22)
        d.line(pts, fill=255, width=3)
        if rng.random() < 0.7:
            k = rng.integers(2, len(pts) - 2)
            q = pts[k]; aa = rng.uniform(0, 2 * np.pi)
            d.line(bolt(q, (q[0] + 35 * np.cos(aa), q[1] + 35 * np.sin(aa)), 3, 0.3), fill=200, width=2)
core = np.array(img) / 255
glow = np.array(img.filter(ImageFilter.GaussianBlur(6))) / 255
cr = np.clip(core + 1.6 * glow, 0, 1)
# keep cells clean at borders
m = np.ones((1024, 1024))
for k in range(5):
    m[max(k * 256 - 4, 0):k * 256 + 4, :] = 0; m[:, max(k * 256 - 4, 0):k * 256 + 4] = 0
save_white(cr * m, "T_Crackle_4x4.png")

# ---------------------------------------------------------------- 9. muzzle cone texture (U around seamless, V = along: 0 muzzle -> 1 rim)
H, W = 256, 512
vv = (np.mgrid[0:H, 0:W][0] + 0.5) / H
nn = periodic_noise(H, W, 60, 41, aniso=(0.03, 1))
rays_ = np.clip((nn - 0.5) / 0.08, 0, 1)
prof = (1 - vv) ** 1.2 * np.clip(vv / 0.05, 0, 1)
cone = np.clip(prof * (0.35 + 0.9 * rays_) + 0.8 * np.exp(-((vv - 0.03) / 0.05) ** 2), 0, 1)
save_white(cone, "T_MuzzleCone.png")
print("ok", os.listdir(OUT))
