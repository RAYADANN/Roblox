# Contact sheet: python3 tools/blender/gear3_sheet.py <out.png> <cell> <Id...>   (renders in docs/reports/shots/gear3)
import sys, os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gear_spec as G, gear3_spec as G3
ROOT = os.path.dirname(os.path.dirname(HERE)); SH = os.path.join(ROOT, "docs", "reports", "shots", "gear3")
RC = {"Common": "#8A94A6", "Uncommon": "#2DB84D", "Rare": "#2E8CFF", "Epic": "#A23CFF", "Legendary": "#FF9A1F", "Mythic": "#FF3B5C"}
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
for f in ("/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf", FB):
    if os.path.exists(f): FB = f; break
out, C = sys.argv[1], int(sys.argv[2]); ids = sys.argv[3:]
info = {i["Id"]: i for i in G.ITEMS + G3.ITEMS3}
cols = 6; rows = (len(ids) + cols - 1) // cols
img = Image.new("RGB", (C * cols, rows * (C + 40)), (238, 243, 249)); d = ImageDraw.Draw(img)
f1 = ImageFont.truetype(FB, int(C * 0.065)); f2 = ImageFont.truetype(FB, int(C * 0.045))
for k, iid in enumerate(ids):
    r, c = divmod(k, cols); x, y = c * C, r * (C + 40); it = info[iid]
    p = os.path.join(SH, iid + ".png")
    if os.path.exists(p): img.paste(Image.open(p).convert("RGB").resize((C, C)), (x, y + 40))
    d.text((x + 8, y + 8), it["Name"], fill=(30, 42, 68), font=f1)
    tw = d.textlength(it["Name"], font=f1); rr = it["Rarity"]; bx = x + 16 + tw
    d.rounded_rectangle([bx, y + 12, bx + d.textlength(rr.upper(), font=f2) + 12, y + 12 + int(C * 0.06)], 5, fill=RC[rr])
    d.text((bx + 6, y + 13), rr.upper(), fill=(255, 255, 255), font=f2)
img.save(out); print(out, img.size)
