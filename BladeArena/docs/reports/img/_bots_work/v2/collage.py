import sys; sys.argv=['x']
exec(open('docs/reports/img/_bots_work/v2/refs.py').read().split("W=330")[0])
from PIL import Image, ImageDraw, ImageFont
A=Image.open('docs/reports/img/bots_v2_close_1-4.jpg'); B=Image.open('docs/reports/img/bots_v2_close_5-8.jpg')
ours={0:(A,1085),1:(A,780),2:(A,462),3:(A,155),4:(B,1085),5:(B,780),6:(B,462),7:(B,155)}
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22)
fs=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',16)
W=330; H=760
sh=Image.new('RGB',(W*8,H),(24,24,30)); dr=ImageDraw.Draw(sh)
for i,(n,h,bs) in enumerate(C):
  x0=i*W; dr.text((x0+10,8),n.replace(' *',''),fill='white',font=font)
  dr.text((x0+10,40),'RA',fill='yellow',font=fs)
  hh=h.resize((140,int(140*h.height/h.width)),Image.LANCZOS); sh.paste(hh,(x0+10,62))
  k,b=bs[0]; im=op(k).crop(b); s=min(160/im.width,220/im.height); im=im.resize((int(im.width*s),int(im.height*s)),Image.LANCZOS)
  sh.paste(im,(x0+160,62))
  dr.text((x0+10,300),'наш (Bots_Showcase_v2)',fill='#7CFC9A',font=fs)
  src,cx=ours[i]; o=src.crop((cx-150,150,cx+150,475)).resize((300,325),Image.LANCZOS)
  sh.paste(o,(x0+15,325))
  dr.line([(x0+W-1,0),(x0+W-1,H)],fill=(60,60,70),width=2)
sh.save('docs/reports/img/bots_v2.jpg',quality=88); print(sh.size)
