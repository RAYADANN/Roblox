# Compose docs/reports/shots/gear/gear_sheet.png from per-item renders.  python3 tools/blender/gear_sheet.py [out] [cell]
import sys, os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gear_spec as G
ROOT = os.path.dirname(os.path.dirname(HERE)); SH = os.path.join(ROOT, "docs", "reports", "shots", "gear")
RC = {"Common": "#8A94A6", "Uncommon": "#2DB84D", "Rare": "#2E8CFF", "Epic": "#A23CFF", "Legendary": "#FF9A1F"}
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
for f in ("/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf", FB):
    if os.path.exists(f): FB = f; break
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(SH, "gear_sheet.png"); C = int(sys.argv[2]) if len(sys.argv) > 2 else 360
rows = [[i for i in G.ITEMS if i["Cat"] == c] for c in ("Helmets", "Goggles", "Backpacks", "Gloves", "Neck")]
extra = [os.path.join(SH, f) for f in ("BoardParts_bindings.png", "BoardParts_graphics.png") if os.path.exists(os.path.join(SH, f))]
W = C * 6; H = C * len(rows) + 40 * len(rows)
img = Image.new("RGB", (W, H), (238, 243, 249)); d = ImageDraw.Draw(img)
f1 = ImageFont.truetype(FB, int(C * 0.065)); f2 = ImageFont.truetype(FB, int(C * 0.045))
y = 0
for row in rows:
    for k, it in enumerate(row):
        p = os.path.join(SH, it["Id"] + ".png")
        if os.path.exists(p): im = Image.open(p).convert("RGB").resize((C, C)); img.paste(im, (k * C, y + 40))
        d.text((k * C + 10, y + 8), it["Name"], fill=(30, 42, 68), font=f1)
        tw = d.textlength(it["Name"], font=f1); r = it["Rarity"]
        bx = k * C + 18 + tw; d.rounded_rectangle([bx, y + 12, bx + d.textlength(r.upper(), font=f2) + 12, y + 12 + int(C * 0.06)], 5, fill=RC[r])
        d.text((bx + 6, y + 13), r.upper(), fill=(255, 255, 255), font=f2)
    y += C + 40
for e in extra:
    im = Image.open(e).convert("RGB"); im = im.resize((W, int(im.height * W / im.width)))
    big = Image.new("RGB", (W, img.height + im.height), (238, 243, 249)); big.paste(img, (0, 0)); big.paste(im, (0, img.height)); img = big
img.save(out); print(out, img.size)
