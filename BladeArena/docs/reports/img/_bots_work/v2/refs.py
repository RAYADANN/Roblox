from PIL import Image, ImageDraw, ImageFont
import glob
d='docs/references/ui/ra_full/video/'
F={f.split('/')[-1][:3]:f for f in glob.glob(d+'k*.jpg')}
def op(k): return Image.open(F[k]) if k in F else Image.open(d+k)
def head(k,i):
  x=[703,800,897,995,1091][i]; return op(k).crop((x-46,128,x+46,222))
try: font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22); fs=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',16)
except: font=fs=None
C=[
 ('1 Zay246978', head('k01',4), [('k20',(620,450,820,710)),('k19',(660,370,960,760))]),
 ('2 Avery', head('k01',3), [('k22',(280,320,460,560)),('k14',(860,350,960,470))]),
 ('3 Joaquin', op('k23').crop((660,730,800,870)), [('k05',(900,440,1060,640))]),
 ('4 theEnzoTTV', head('k01',2), [('k11',(1260,160,1460,400)),('k17',(1270,430,1470,560))]),
 ('5 CyberCrazy48406', head('k01',0), [('k15',(60,400,240,560)),('k20',(1240,460,1360,620))]),
 ('6 MasonDavi25', op('k10').crop((660,730,800,870)), [('k08',(890,370,1030,570)),('k16',(720,170,880,380))]),
 ('7 SharkOutlaw', Image.open(d+'detail_scoreboard.png').crop((68,448,110,492)), [('k10',(880,400,1000,560))]),
 ('8 LegendGal4xy9 *', head('k17',4), [('k13',(880,270,980,400))]),
]
W=330; H=720
sh=Image.new('RGB',(W*len(C),H),(24,24,30))
dr=ImageDraw.Draw(sh)
for i,(n,h,bs) in enumerate(C):
  x0=i*W; dr.text((x0+10,8),n,fill='white',font=font)
  hh=h.resize((200,int(200*h.height/h.width)),Image.LANCZOS); sh.paste(hh,(x0+65,40))
  y=40+hh.height+10
  for k,b in bs:
    im=op(k).crop(b); s=min((W-20)/im.width,(H-y-30)/len(bs)/im.height*1.0); s=min(s,(H-y-30)/im.height)
    im=im.resize((int(im.width*s),int(im.height*s)),Image.LANCZOS)
    if y+im.height>H-25: break
    sh.paste(im,(x0+(W-im.width)//2,y)); dr.text((x0+10,y+2),k,fill='yellow',font=fs); y+=im.height+8
sh.save('docs/reports/img/ra_chars_refs.jpg',quality=88)
print(sh.size)
