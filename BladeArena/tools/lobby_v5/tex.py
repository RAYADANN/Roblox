import numpy as np, math, random
from PIL import Image, ImageFilter, ImageDraw
OUT='/home/claude/lv5/out/'
rng=np.random.default_rng(7)
def hexc(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16) for i in (0,2,4)],float)
def vgrad(w,h,top,bot):
    t=np.linspace(0,1,h)[:,None,None]; return (hexc(top)*(1-t)+hexc(bot)*t)*np.ones((h,w,3))
def noise(w,h,scale,amp):
    n=rng.normal(0,1,(h//scale+2,w//scale+2))
    im=Image.fromarray(((n-n.min())/(n.max()-n.min())*255).astype(np.uint8)).resize((w,h),Image.BICUBIC)
    return (np.asarray(im,float)/255-0.5)*2*amp
def frame(arr,inset,width,light,dark):
    h,w,_=arr.shape
    for i in range(width):
        t=i/max(1,width-1); # bevel: outer light -> inner dark
        k=0.5+0.5*math.cos(t*math.pi)
        c=hexc(light)*k+hexc(dark)*(1-k)
        x0,y0,x1,y1=inset+i,inset+i,w-1-inset-i,h-1-inset-i
        arr[y0,x0:x1+1]=c*1.08; arr[y1,x0:x1+1]=c*0.78
        arr[y0:y1+1,x0]=c*1.0; arr[y0:y1+1,x1]=c*0.85
    return arr
def save(arr,name,alpha=None):
    a=np.clip(arr,0,255).astype(np.uint8)
    im=Image.fromarray(a)
    if alpha is not None: im.putalpha(Image.fromarray(np.clip(alpha,0,255).astype(np.uint8)))
    im.save(OUT+name); print(name,im.size)
GOLD_L,GOLD_D='#ffe08a','#a8701a'
# A. leaderboard panel 640x880
W,H=640,880
a=vgrad(W,H,'#17214a','#0c1128')
a+=noise(W,H,6,5)[:,:,None]
yy,xx=np.mgrid[0:H,0:W]; d=np.sqrt(((xx-W/2)/(W/2))**2+((yy-H*0.45)/(H/2))**2)
a*=(1-0.35*np.clip(d-0.5,0,1))[:,:,None]
# faint diagonal sheen
a+=(np.clip(1-abs((xx+yy*0.6)-W*0.9)/90,0,1)*10)[:,:,None]
a=frame(a,0,14,GOLD_L,GOLD_D)
a[14:20,14:W-14]*=0.5; a[H-20:H-14,14:W-14]*=0.5; a[14:H-14,14:20]*=0.5; a[14:H-14,W-20:W-14]*=0.5
a=frame(a,26,3,'#e9b94a','#8a5a14')
save(a,'lb_panel.png')
# B. header plate 640x160 crimson
W,H=640,160
a=vgrad(W,H,'#c42236','#6c0c18'); a+=noise(W,H,5,5)[:,:,None]
yy,xx=np.mgrid[0:H,0:W]; a+=(np.clip(1-yy/26,0,1)*28)[:,:,None]
a=frame(a,0,10,GOLD_L,GOLD_D)
save(a,'lb_header.png')
# E. stand plate 512x300 dark w/ gold
W,H=512,300
a=vgrad(W,H,'#1a2550','#0d1330'); a+=noise(W,H,5,4)[:,:,None]
a=frame(a,0,10,GOLD_L,GOLD_D); a=frame(a,18,2,'#e9b94a','#8a5a14')
save(a,'stand_plate.png')
# D. banner 256x768 navy cloth, swallowtail
W,H=256,768
a=vgrad(W,H,'#1d2a5e','#111a3c')
yy,xx=np.mgrid[0:H,0:W]
a+=(np.sin(xx*0.9)*2.5+np.sin(yy*1.3)*2.0)[:,:,None]+noise(W,H,4,4)[:,:,None]
fold=np.sin(xx/W*math.pi*3)*14; a+=fold[:,:,None]
for x0 in (14,W-30):
    a[:,x0:x0+16]=vgrad(16,H,'#f0c45a','#b07a20')+noise(16,H,4,6)[:,:,None]
a[0:40]=vgrad(W,40,'#f0c45a','#9a6818')
al=np.full((H,W),255.0); tip=H-110
for y in range(tip,H):
    k=(y-tip)/(H-tip); half=W/2*k
    al[y,int(W/2-half):int(W/2+half)]=0
save(a,'banner.png',al)
# C. skyline 2048x512 (tileable-ish horizontally)
W,H=2048,512
a=vgrad(W,H,'#060a1c','#2a2d5e')
yy,xx=np.mgrid[0:H,0:W]
a+=(np.clip((yy-H*0.55)/(H*0.45),0,1)**1.5*np.array([60,30,40]))[...,]*1.0 if False else 0
hor=np.clip((yy-H*0.45)/(H*0.55),0,1)**1.6; a=a*(1-hor[:,:,None])+(hexc('#4a3a6e')*hor[:,:,None])*1+a*0
# stars
for _ in range(500):
    x=rng.integers(0,W); y=rng.integers(0,int(H*0.55)); b=rng.uniform(80,230)
    a[y,x]=np.maximum(a[y,x],[b,b,b*1.05])
    if rng.random()<0.12: a[max(0,y-1):y+2,max(0,x-1):x+2]=np.maximum(a[max(0,y-1):y+2,max(0,x-1):x+2],b*0.6)
# moon
cx,cy,r=1460,120,46
dm=np.sqrt((xx-cx)**2+(yy-cy)**2)
glow=np.clip(1-dm/220,0,1)**2*70; a+=glow[:,:,None]*np.array([0.9,0.85,0.7])
a[dm<r]=hexc('#fff1c8')*(0.92+0.08*noise(W,H,8,1)[dm<r][:,None])
def ridge(base,amp,freqs,seed):
    r_=np.random.default_rng(seed); y=np.full(W,base,float)
    for f in freqs:
        ph=r_.uniform(0,2*math.pi); y+=amp/f*np.sin(np.arange(W)/W*2*math.pi*f+ph)
    return y
layers=[(300,110,[1,2,3,5,9],'#30305a',1),(345,80,[2,3,5,8,13],'#22244a',2),(395,55,[3,4,7,11,17],'#15183a',3),(440,30,[4,9,15,23],'#0c0f28',4)]
for base,amp,fr,col,s in layers:
    ry=ridge(base,amp,fr,s)
    m=yy>ry[None,:]
    a[m]=hexc(col)
    # haze above ridge
    hz=np.clip(1-(ry[None,:]-yy)/40,0,1)*(yy<=ry[None,:])*0.25
    a=a*(1-hz[:,:,None])+hexc(col)*hz[:,:,None]
# pagoda silhouettes on 3rd ridge
img=Image.fromarray(np.clip(a,0,255).astype(np.uint8)); dr=ImageDraw.Draw(img)
def pagoda(x,yb,s,col):
    w=40*s
    for i in range(4):
        y=yb-i*22*s; ww=w*(1-i*0.17)
        dr.rectangle([x-ww*0.38,y-16*s,x+ww*0.38,y],fill=col)
        dr.polygon([(x-ww*0.7,y-14*s),(x+ww*0.7,y-14*s),(x+ww*0.45,y-22*s),(x-ww*0.45,y-22*s)],fill=col)
    dr.rectangle([x-1.5*s,yb-4*22*s-26*s,x+1.5*s,yb-4*22*s],fill=col)
ry3=ridge(395,55,[3,4,7,11,17],3)
for x,s in ((330,1.1),(1010,0.8),(1720,1.0)):
    pagoda(x,int(ry3[x])+6,s,(21,24,58))
# few warm window lights on last ridge
ry4=ridge(440,30,[4,9,15,23],4)
for _ in range(40):
    x=int(rng.integers(0,W)); y=int(ry4[x]+rng.integers(6,40))
    dr.rectangle([x,y,x+2,y+2],fill=(255,190,90))
img=img.filter(ImageFilter.GaussianBlur(0.6))
img.save(OUT+'skyline.png'); print('skyline')
