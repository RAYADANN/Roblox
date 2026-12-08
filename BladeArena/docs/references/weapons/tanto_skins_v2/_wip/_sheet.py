import sys, glob
from PIL import Image
out = sys.argv[1]
fs = ["kunai_skins/1_grave", "kunai_skins_v2/5_galaxy"] + [f[:-9] for f in sorted(glob.glob("tanto_skins_v2/_wip/[1-5]_*_hero.png"))]
W, H = 560, 350
cv = Image.new("RGB", (W * 2, H * len(fs)))
for i, f in enumerate(fs):
    cv.paste(Image.open(f + "_hero.png").convert("RGB").resize((W, H)), (0, i * H)); cv.paste(Image.open(f + "_side.png").convert("RGB").resize((W, H)), (W, i * H))
cv.save(out, quality=85)
