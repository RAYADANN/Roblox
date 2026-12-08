# quick WIP sheet: hero | side for given names -> _wip/_sheet_<tag>.jpg   usage: python3 ds2_sheet.py <dir> <out> name1 name2 ...
import sys, os
from PIL import Image
d, out, names = sys.argv[1], sys.argv[2], sys.argv[3:]
w, h = 720, 450
cv = Image.new("RGB", (w * 2, h * len(names)))
for i, n in enumerate(names):
    for j, v in enumerate(("hero", "side")):
        p = os.path.join(d, f"{n}_{v}.png")
        if os.path.exists(p): cv.paste(Image.open(p).convert("RGB").resize((w, h), Image.LANCZOS), (j * w, i * h))
cv.save(out, quality=86); print("ok")
