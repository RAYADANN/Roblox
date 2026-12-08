# 4 extra product icons (same template as make_icons.py): Pass.VIP, Revive, Weekly.TrailNeon, Weekly.TrailVoid
import os, sys, math, random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from compose import *
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageChops
H=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(os.path.join(H,'..','..','..'))
OUT=os.path.join(ROOT,'assets','icons','products')
def R(n,rot=0):
    im=Image.open(os.path.join(H,'renders',n+'.png')).convert('RGBA')
    a=im.getchannel('A'); rgb=im.convert('RGB')
    rgb=ImageEnhance.Brightness(rgb).enhance(1.18); rgb=ImageEnhance.Color(rgb).enhance(1.15); rgb=ImageEnhance.Contrast(rgb).enhance(1.05)
    rgb.putalpha(a)
    if rot: rgb=rgb.rotate(rot,resample=Image.BICUBIC,expand=True)
    return rgb
def glow(canvas,img,cx,cy,box,rad=18,k=1.6,tint=None):
    o=fit(img,box*SS); pad=int(rad*3*SS)
    L=Image.new('RGBA',(o.width+pad*2,o.height+pad*2),(0,0,0,0)); L.paste(o,(pad,pad))
    if tint: 
        t=Image.new('RGBA',L.size,tint+(0,)); t.putalpha(L.getchannel('A')); L=t
    g=L.filter(ImageFilter.GaussianBlur(rad*SS)); g.putalpha(g.getchannel('A').point(lambda v:min(255,int(v*k))))
    canvas.alpha_composite(g,(int(cx*SS-g.width/2),int(cy*SS-g.height/2)))
def speedlines(canvas,ang,lines,col=(255,255,255),alpha=200):
    # lines: list of (cx,cy,length,width) in final px; drawn along angle ang (deg, screen, CCW)
    L=Image.new('RGBA',canvas.size,(0,0,0,0)); d=ImageDraw.Draw(L)
    ca,sa=math.cos(math.radians(ang)),-math.sin(math.radians(ang))
    for cx,cy,ln,w in lines:
        cx*=SS; cy*=SS; ln*=SS; w*=SS
        hx,hy=cx+ca*ln/2,cy+sa*ln/2; tx,ty=cx-ca*ln/2,cy-sa*ln/2
        nx,ny=-sa,ca
        d.polygon([(tx,ty),(hx+nx*w/2,hy+ny*w/2),(hx+ca*w*0.6,hy+sa*w*0.6),(hx-nx*w/2,hy-ny*w/2)],fill=col+(alpha,))
    canvas.alpha_composite(L.filter(ImageFilter.GaussianBlur(0.8*SS)))
def make(key,kind,draw,text=None,tsize=96):
    cv=background(kind); draw(cv)
    if text: badge(cv,text,size=tsize)
    finish(cv,os.path.join(OUT,key.replace('.','_')+'.png')); print('ok',key)
# 1) VIP
def vip(cv):
    place(cv,R('Aurora'),266,292,284)
    glow(cv,R('Crown'),214,154,176,rad=22,k=0.9,tint=(255,240,170))
    place(cv,R('Crown',8),214,154,168)
make('Pass.VIP','Legendary',vip,'VIP',104)
# 2) Revive
def revive(cv):
    place(cv,R('ArrowRing'),256,250,344)
    place(cv,R('Helmet_Rookie'),250,252,210)
    glow(cv,R('Heart',-8),340,330,140,rad=18,k=0.7,tint=(255,120,150))
    place(cv,R('Heart',-8),340,330,140)
make('Revive','Mint',revive)
# 3/4) trails
def trail(cv,ribbon,board,tint,brot,rrot,lines_col,void=False):
    ang=22
    speedlines(cv,ang,[(150,140,150,7),(110,214,110,5),(300,404,130,6),(392,330,90,5),(200,420,90,4),(360,112,100,5)],col=lines_col,alpha=170)
    if not void: glow(cv,R(ribbon,rrot),200,308,344,rad=22,k=1.2)
    else: glow(cv,R(ribbon,rrot),200,308,344,rad=20,k=0.8,tint=(255,90,200))
    place(cv,R(ribbon,rrot),200,308,344)
    place(cv,R(board,brot),318,214,246)
# v1 trails replaced by make_trails2.py (v2)
# make('Weekly.TrailNeon','Epic',lambda cv:trail(cv,'TrailNeon','NeonViper',None,-26,20,(255,255,255)))
# make('Weekly.TrailVoid','Legendary',lambda cv:trail(cv,'TrailVoid','Rookie',None,-26,20,(255,250,225),void=True))
