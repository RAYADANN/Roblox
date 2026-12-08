import os,sys
from PIL import Image, ImageDraw, ImageFont
H=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(os.path.join(H,'..','..','..'))
OUT=os.path.join(ROOT,'assets','icons','products')
keys=['Board.Comet','Board.NeonViper','Board.Phantom','Board.Celestial','Weekly.WeeklyAurora','Weekly.WeeklyTiger',
'Offer.NeonViper','Bundle.IceRider','Bundle.Viper','Bundle.Comet','Bundle.Phantom','Bundle.Celestial',
'Starter','Cash.1','Cash.2','Cash.3','Cash.4','Pass.CashX2',
'Pass.XpX2','Case.Secret.1','Case.Secret.3','Case.Secret.10','Case.Gear.1','Case.Gear.3',
'Case.Gear.10','Case.Style.1','Case.Style.3','Case.Style.10','Weekly.FinSnowman','Item.FinExplosion',
'Pass.VIP','Revive','Weekly.TrailNeon','Weekly.TrailVoid']
circle='--circle' in sys.argv
T=300; P=16; LH=34; cols=6; rows=(len(keys)+cols-1)//cols
sh=Image.new('RGB',(cols*(T+P)+P,rows*(T+P+LH)+P+50),(24,22,36))
d=ImageDraw.Draw(sh); f=ImageFont.truetype(os.path.join(H,'fonts_Fredoka700.ttf'),20); ft=ImageFont.truetype(os.path.join(H,'fonts_Fredoka700.ttf'),28)
d.text((P,12),'Snowboard Universe — product icons (%d) · 512×512 · %s'%(len(keys),'circle crop preview' if circle else 'square'),font=ft,fill=(240,240,255))
for i,k in enumerate(keys):
    im=Image.open(os.path.join(OUT,k.replace('.','_')+'.png')).convert('RGB').resize((T,T),Image.LANCZOS)
    if circle:
        m=Image.new('L',(T,T),0); ImageDraw.Draw(m).ellipse([0,0,T-1,T-1],fill=255)
        bg=Image.new('RGB',(T,T),(24,22,36)); bg.paste(im,(0,0),m); im=bg
    x=P+(i%cols)*(T+P); y=50+P+(i//cols)*(T+P+LH)
    sh.paste(im,(x,y)); d.text((x+T/2,y+T+6),k,font=f,fill=(220,220,235),anchor='ma')
name=sys.argv[1]
sh.save(name,quality=90)
print(sh.size)
