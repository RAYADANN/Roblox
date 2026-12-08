import os, sys, math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from compose import *
from PIL import Image, ImageFont
H=os.path.dirname(os.path.abspath(__file__))
ROOT=os.path.abspath(os.path.join(H,'..','..','..'))
OUT=os.path.join(ROOT,'assets','icons','products'); os.makedirs(OUT,exist_ok=True)
FX=os.path.join(ROOT,'assets','icons','fx_final')
from PIL import ImageEnhance
def R(n):
    im=Image.open(os.path.join(H,'renders',n+'.png')).convert('RGBA')
    a=im.getchannel('A'); rgb=im.convert('RGB')
    rgb=ImageEnhance.Brightness(rgb).enhance(1.18); rgb=ImageEnhance.Color(rgb).enhance(1.15); rgb=ImageEnhance.Contrast(rgb).enhance(1.05)
    rgb.putalpha(a); return rgb
def SRC(n): return Image.open(os.path.join(H,'src',n+'.png')).convert('RGBA')
def FXI(n): return Image.open(os.path.join(FX,n+'.png')).convert('RGBA')
MINUS='-'
try:
    f=ImageFont.truetype(FONT,40)
    if f.getmask('−').getbbox(): MINUS='−'
except Exception: pass
report=[]
def make(key,kind,items,text=None,tsize=96):
    cv=background(kind)
    for it in items:
        img,cx,cy,box=it
        place(cv,img,cx,cy,box)
    if text:
        bb=badge(cv,text,size=tsize)
        # farthest badge corner from centre (approx, the rotated box)
        dmax=max(math.hypot(x-256,y-256) for x in (bb[0]+14,bb[2]-14) for y in (bb[1]+14,bb[3]-14))
        report.append((key,text,round(dmax)))
    finish(cv,os.path.join(OUT,key.replace('.','_')+'.png'))
    print('ok',key)
BOARD=318
# 1) boards
for key,n,k in [('Board.Comet','Comet','Legendary'),('Board.NeonViper','NeonViper','Epic'),('Board.Phantom','Phantom','Mythic'),('Board.Celestial','Celestial','Mythic'),('Weekly.WeeklyAurora','WeeklyAurora','Epic'),('Weekly.WeeklyTiger','WeeklyTiger','Legendary')]:
    make(key,k,[(R(n),256,252,BOARD)])
# 2) offer
make('Offer.NeonViper','Epic',[(R('NeonViper'),244,240,300)],MINUS+'50%',84)
# 3) bundles: board + gear (+cash)
cash=SRC('CashStack')
make('Bundle.IceRider','Epic',[(R('IceBlade'),236,236,296),(cash,160,350,130),(R('Helmet_Glacier'),352,328,142)])
make('Bundle.Viper','Epic',[(R('NeonViper'),236,236,300),(R('Goggles_Phoenix'),350,332,160)])
make('Bundle.Comet','Legendary',[(R('Comet'),232,236,296),(R('Goggles_Comet'),166,168,118),(R('Helmet_Comet'),350,332,142)])
make('Bundle.Phantom','Mythic',[(R('Wings_Ice'),256,226,330),(R('Phantom'),238,246,290),(R('Helmet_Horns'),352,330,140)])
make('Bundle.Celestial','Mythic',[(R('Celestial'),232,240,296),(R('Halo_Gold'),168,162,104),(cash,158,352,128),(R('Jetpack'),352,326,138)])
# 4) starter: Epic board + gift + cash
make('Starter','Epic',[(R('Phoenix'),236,232,296),(cash,160,350,130),(SRC('Gift'),350,330,150)])
# 5) cash packs (growing pile)
make('Cash.1','Cash',[(cash,248,236,220)],'40K',84)
make('Cash.2','Cash',[(cash,198,226,210),(cash,300,262,215)],'185K',80)
make('Cash.3','Cash',[(cash,248,170,200),(cash,166,282,210),(cash,322,286,215)],'520K',80)
make('Cash.4','Cash',[(cash,200,150,190),(cash,306,166,195),(cash,150,282,205),(cash,252,300,225),(cash,350,286,200)],'1.2M',80)
# 6) passes
make('Pass.CashX2','Cash',[(cash,246,240,290)],'x2',110)
make('Pass.XpX2','XP',[(SRC('Star'),246,240,290)],'x2',110)
# 7) cases
for case,kind in [('Secret','Secret'),('Gear','CaseGear'),('Style','CaseStyle')]:
    img=FXI('Case'+case)
    make(f'Case.{case}.1',kind,[(img,256,252,340)])
    make(f'Case.{case}.3',kind,[(img,244,240,312)],'x3',104)
    make(f'Case.{case}.10',kind,[(img,244,240,312)],'x10',88)
# 8) finishers
make('Weekly.FinSnowman','Legendary',[(FXI('FinSnowman'),256,252,340)])
make('Item.FinExplosion','Epic',[(FXI('FinExplosion'),256,252,340)])
print('BADGES',report)
