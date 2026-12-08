from PIL import Image, ImageDraw
import glob,sys
d='docs/references/ui/ra_full/video/'
F={f.split('/')[-1][:3]:f for f in glob.glob(d+'k*.jpg')}
L=[('k05',930,520),('k05',400,340),('k06',200,270),('k06',860,380),('k07',1350,520),('k08',230,500),('k08',960,460),('k08',1360,580),
('k09',960,490),('k09',290,480),('k09',1360,480),('k10',970,500),('k10',550,520),('k11',1360,280),('k13',930,330),('k13',1540,500),
('k14',910,410),('k15',980,560),('k15',150,480),('k16',800,250),('k17',1370,510),('k17',880,330),('k18',800,260),('k20',1300,540),
('k20',720,580),('k22',370,440),('k10',730,810),('k23',730,810)]
W,H=200,240
for s in range(0,len(L),8):
  sheet=Image.new('RGB',(4*W*2,2*H*2+40),'white')
  for i,(k,x,y) in enumerate(L[s:s+8]):
    im=Image.open(F[k]).crop((x-W//2,y-H//2,x+W//2,y+H//2)).resize((W*2,H*2),Image.LANCZOS)
    px,py=(i%4)*W*2,(i//4)*(H*2+20)
    sheet.paste(im,(px,py))
    ImageDraw.Draw(sheet).text((px+5,py+5),'%d %s %d,%d'%(s+i,k,x,y),fill='yellow')
  sheet.save('docs/reports/img/_bots_work/v2/c%d.jpg'%(s//8),quality=88)
