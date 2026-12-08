# Contact sheet for a bike batch: <Id>.png (1400x900 renders) -> <Id>.jpg + sheet.jpg (5 x 2 tiles 700x450 + label bar).
# Usage: python3 bike_sheet.py <shots_dir> Id1 Id2 ...   (names/rarity from assets/models/bikes/bikes_meta.json)
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
RC = {"Common": "#B9C2CF", "Uncommon": "#5BE37A", "Rare": "#4FA6FF", "Epic": "#B26BFF", "Legendary": "#FFC233", "Mythic": "#FF4F7E", "Secret": "#FFFFFF"}
d = sys.argv[1]; ids = sys.argv[2:]
meta = json.load(open(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "bikes", "bikes_meta.json"), encoding="utf-8"))
TW, TH, LB = 700, 450, 46; cols = 5; rows = (len(ids) + cols - 1) // cols
sheet = Image.new("RGB", (TW * cols, (TH + LB) * rows), "#14161B"); dr = ImageDraw.Draw(sheet)
def font(sz):
    for f in ("/usr/share/fonts/truetype/liberation2/LiberationSans-Regular.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
        if os.path.exists(f): return ImageFont.truetype(f, sz)
    return ImageFont.load_default()
F1, F2 = font(24), font(18)
for i, b in enumerate(ids):
    im = Image.open(os.path.join(d, b + ".png")).convert("RGB"); im.save(os.path.join(d, b + ".jpg"), quality=90)
    x, y = (i % cols) * TW, (i // cols) * (TH + LB); sheet.paste(im.resize((TW, TH), Image.LANCZOS), (x, y))
    m = meta[b]; c = RC[m["rarity"]]
    dr.rectangle([x, y + TH, x + TW - 1, y + TH + LB - 1], fill="#1A1C22"); dr.rectangle([x, y + TH, x + 5, y + TH + LB - 1], fill=c)
    dr.text((x + 16, y + TH + LB / 2), m["name"], font=F1, fill="#FFFFFF", anchor="lm")
    dr.text((x + TW - 14, y + TH + LB / 2), f'{m["base"]} · {m["rarity"]}', font=F2, fill=c, anchor="rm")
sheet.save(os.path.join(d, "sheet.jpg"), quality=88); print("ok", sheet.size)
