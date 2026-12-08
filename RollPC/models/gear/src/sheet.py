# python sheet.py <outdir> <png> : compose tiles/<objet>.png into a labelled contact sheet
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
out, png = sys.argv[1], sys.argv[2]
meta = json.load(open(os.path.join(out, 'gear_parts.json')))['objets']
RAR = {'common': '#B8B8B8', 'uncommon': '#4BE37A', 'rare': '#3AA8FF', 'epic': '#B05CFF', 'legendary': '#FFB21C',
       'mythic': '#FF3C5A', 'secret': '#FF5CF0'}
cols, T, lab = 5, 400, 70
rows = (len(meta) + cols - 1) // cols
W, H = cols * T, rows * (T + lab) + 60
img = Image.new('RGB', (W, H), (26, 28, 38))
d = ImageDraw.Draw(img)
def font(sz):
    for f in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', '/usr/share/fonts/dejavu/DejaVuSans-Bold.ttf'):
        if os.path.exists(f): return ImageFont.truetype(f, sz)
    return ImageFont.load_default()
F1, F2, F0 = font(26), font(17), font(30)
d.text((20, 14), 'Make a Robot - tower gear (19), brick + studs', fill=(235, 238, 245), font=F0)
for i, (ob, m) in enumerate(meta.items()):
    x, y = (i % cols) * T, 60 + (i // cols) * (T + lab)
    rc = RAR[m['rarity']]
    d.rounded_rectangle((x + 8, y + 8, x + T - 8, y + T + lab - 8), 16, fill=(38, 41, 56), outline=rc, width=3)
    t = Image.open(os.path.join(out, 'tiles', ob + '.png')).convert('RGBA').resize((T - 30, T - 30))
    img.paste(t, (x + 15, y + 12), t)
    d.text((x + T / 2, y + T + 2), m['label'], fill=rc, font=F1, anchor='mt')
    d.text((x + T / 2, y + T + 34), m['rarity'].upper() + '  ·  ' + ob, fill=(170, 175, 190), font=F2, anchor='mt')
img.save(png)
