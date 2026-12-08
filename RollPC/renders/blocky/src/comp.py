import sys
from PIL import Image, ImageDraw, ImageFont
rob, cor, out, title = sys.argv[1:5]
a = Image.open(rob).convert('RGB'); b = Image.open(cor).convert('RGB')
W = a.width + b.width; H = a.height
im = Image.new('RGB', (W, H), (20, 22, 26)); im.paste(a, (0, 0)); im.paste(b, (a.width, 0))
d = ImageDraw.Draw(im)
try:
    f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 30); f2 = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 22)
except Exception:
    f = f2 = ImageFont.load_default()
d.line([(a.width, 0), (a.width, H)], fill=(10, 10, 12), width=4)
d.text((30, 24), title, font=f, fill=(240, 240, 240))
d.text((330, H - 50), 'COMMON', font=f2, fill=(90, 160, 255))
d.text((930, H - 50), 'LEGENDARY', font=f2, fill=(255, 130, 50))
d.text((a.width + 24, 24), 'LEGENDARY CORE', font=f2, fill=(255, 130, 50))
im.save(out)
