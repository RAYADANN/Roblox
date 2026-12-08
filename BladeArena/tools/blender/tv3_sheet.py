# quick WIP contact sheet of tiles (VM python, PIL)
import sys, glob, os
from PIL import Image
d = sys.argv[1]; fs = sorted(glob.glob(os.path.join(d, "tile_*.png")))
ims = []
for f in fs:
    im = Image.open(f).convert("RGBA"); bg = Image.new("RGBA", im.size, (32, 44, 96, 255)); bg.alpha_composite(im); ims.append(bg.convert("RGB"))
w, h = 600, 280; cols = 2; rows = (len(ims) + 1) // 2
S = Image.new("RGB", (w * cols, h * rows), (20, 20, 40))
for i, im in enumerate(ims): S.paste(im.resize((w, h)), ((i % 2) * w, (i // 2) * h))
S.save(os.path.join(d, "_sheet.jpg"), quality=85)
