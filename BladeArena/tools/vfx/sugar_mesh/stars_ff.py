# ForceField R-mask "stars in material": stars & sugar grains with random reveal order (R), background R ~0.02
import numpy as np
from PIL import Image
rng = np.random.default_rng(5)
H = W = 512
R = np.full((H, W), 0.02)
yy, xx = np.mgrid[0:H, 0:W]
def star(cx, cy, s, val):
    dx = np.abs(xx - cx); dy = np.abs(yy - cy)
    dx = np.minimum(dx, W - dx); dy = np.minimum(dy, H - dy)
    m = (dx * dy < s * 1.2) & (dx + dy < s * 2.2) | (dx**2 + dy**2 < (s * 0.45)**2)
    R[m] = val
for i in range(28):
    star(rng.integers(0, W), rng.integers(0, H), rng.uniform(24, 40), rng.uniform(0.08, 0.97))
for i in range(110):  # sugar grains
    cx, cy = rng.integers(0, W), rng.integers(0, H); r = rng.uniform(5, 9)
    R[((xx - cx)**2 + (yy - cy)**2) < r * r] = rng.uniform(0.08, 0.97)
img = np.stack([R, R * 0.2, R * 0.2, np.ones_like(R)], -1)
Image.fromarray((img * 255).astype(np.uint8), 'RGBA').save('out/sr_stars_ff.png')
print('ok')
