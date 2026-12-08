# shared minion palette: Body/Glow transparent (part Color shows through, Overlay), others opaque; emissive mask
import bpy, numpy as np, sys
from PIL import Image
sys.path.insert(0, '.'); import rogue
W, Hh, C = 64, 32, 16
col = np.zeros((Hh, W, 4), np.uint8); em = np.zeros((Hh, W, 3), np.uint8)
cells = {'Body': (0, 0), 'Glow': (1, 0), 'Body2': (2, 0), 'Body3': (3, 0), 'Dark': (0, 1), 'Eyes': (1, 1), 'Glow2': (2, 1)}
for k, (cx, cy) in cells.items():
    sl = (slice(cy * C, cy * C + C), slice(cx * C, cx * C + C))
    if k in ('Body', 'Glow'): col[sl] = (255, 255, 255, 0)
    elif k == 'Glow2': col[sl] = (255, 255, 255, 255)
    else: col[sl] = (*[int(round(v * 255)) for v in rogue.COMMON[k]], 255)
    if k in ('Glow', 'Eyes', 'Glow2'): em[sl] = 255
col[16:32, 48:64] = (40, 40, 46, 255)
Image.fromarray(col, 'RGBA').save('out/rogue_palette.png'); Image.fromarray(em, 'RGB').save('out/rogue_emissive.png')
print('ok')
