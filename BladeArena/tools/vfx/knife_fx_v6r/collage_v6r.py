import sys, os
from PIL import Image, ImageDraw, ImageFont
d = sys.argv[1]; out = sys.argv[2]
top = ["Grave","Galaxy","Whirlwind","Unicorn"]
bot = ["Ripper","Chandelier","Rift","Legion","Prism_AmethystFrost","FrostDemon","SugarRush","Boo"]
W,H = 620,400
def tile(name, tag):
    im = Image.open(os.path.join(d, f"{tag}_{name}.jpg")).convert("RGB")
    w,h = im.size; cx,cy = w//2, h//2
    im = im.crop((cx-W//2*1.4, cy-H//2*1.4, cx+W//2*1.4, cy+H//2*1.4)).resize((W,H))
    dr = ImageDraw.Draw(im)
    try: f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)
    except: f = ImageFont.load_default()
    dr.text((12,8), f"{tag} {name}", fill=(235,235,245), font=f)
    return im
rows = [[tile(n,"v5") for n in top], [tile(n,"v6r") for n in bot[:4]], [tile(n,"v6r") for n in bot[4:]]]
C = Image.new("RGB", (W*4, H*3+12), (20,20,28))
for r,row in enumerate(rows):
    for c,im in enumerate(row): C.paste(im, (c*W, r*H + (12 if r else 0)))
dr = ImageDraw.Draw(C); dr.rectangle((0,H,W*4,H+12), fill=(200,170,60))
C.save(out, quality=88)
print(C.size)
