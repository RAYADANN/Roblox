import sys
from PIL import Image, ImageDraw, ImageFont
# usage: out.jpg cols cellW cellH title  img|label ...
out, cols, cw, ch, title = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]
items = [a.split('|',1) for a in sys.argv[6:]]
rows = (len(items)+cols-1)//cols
pad, lab, top = 10, 46, 44
W = cols*cw+(cols+1)*pad; H = top+rows*(ch+lab+pad)+pad
im = Image.new('RGB',(W,H),(18,20,26)); d = ImageDraw.Draw(im)
def font(s):
    for p in ['C:/Windows/Fonts/arialbd.ttf','/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf']:
        try: return ImageFont.truetype(p,s)
        except: pass
    return ImageFont.load_default()
f1, f2 = font(24), font(13)
d.text((pad,10),title,fill=(255,216,74),font=f1)
for i,(p,l) in enumerate(items):
    r,c = divmod(i,cols); x = pad+c*(cw+pad); y = top+r*(ch+lab+pad)
    src = Image.open(p).convert('RGB'); sw,sh = src.size; s = max(cw/sw, ch/sh)
    src = src.resize((int(sw*s)+1,int(sh*s)+1)); ox=(src.size[0]-cw)//2; oy=(src.size[1]-ch)//2
    im.paste(src.crop((ox,oy,ox+cw,oy+ch)),(x,y))
    lines = l.split('\\n')
    for k,ln in enumerate(lines[:2]): d.text((x+2,y+ch+4+k*20),ln,fill=(230,234,242) if k==0 else (160,170,185),font=f2)
im.save(out,quality=88); print(out, im.size)
