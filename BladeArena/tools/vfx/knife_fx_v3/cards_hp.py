"""Навесные карточки v3.1 в handpaint-стиле ножей v3: заливка градиентом, светлая фаска по краю, тёмная обводка, мазки-блики."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
def sm(e0,e1,x):
    t=np.clip((x-e0)/(e1-e0),0,1); return t*t*(3-2*t)
def hx(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)/255
def poly(W,H,pts,ss=4):
    im=Image.new('L',(W*ss,H*ss),0); ImageDraw.Draw(im).polygon([(x*ss,y*ss) for x,y in pts],fill=255)
    return np.asarray(im.resize((W,H),Image.LANCZOS)).astype(np.float32)/255
def card(name,W,H,parts,line='#140C22',lw=4):
    """parts: list of (polygon, c_dark, c_light, grad_dir(dx,dy), bevel_color)"""
    rgb=np.zeros((H,W,3),np.float32); a=np.zeros((H,W),np.float32)
    y,x=np.mgrid[0:H,0:W].astype(np.float32)
    for pts,cd,cl,gd,bev in parts:
        m=poly(W,H,pts)
        inside=m>0.5
        din=ndimage.distance_transform_edt(inside)
        P=np.array(pts,np.float32); c=P.mean(0)
        g=((x-c[0])*gd[0]+(y-c[1])*gd[1]); g=(g-g[inside].min())/(np.ptp(g[inside])+1e-6) if inside.any() else g
        col=hx(cd)*(1-g[...,None])+hx(cl)*g[...,None]
        # мягкий мазок-блик
        stroke=sm(0.45,0.3,np.abs(g-0.72))*0.35*inside
        col=col+stroke[...,None]*(hx(cl)-col)*1.0
        bv=sm(lw+3,lw+0.5,din)*inside
        col=col*(1-bv[...,None]*0.8)+hx(bev)*bv[...,None]*0.8
        rgb=rgb*(1-m[...,None])+col*m[...,None]; a=np.maximum(a,m)
        dpo=ndimage.distance_transform_edt(~inside); rr=np.clip(lw*0.6+1-dpo,0,1)*(~inside)*(a>0.5)
        rgb=rgb*(1-rr[...,None])+hx(line)*rr[...,None]
    # тёмная обводка вокруг всего силуэта и между частями
    outside=a<0.5
    dout=ndimage.distance_transform_edt(outside)
    ring=np.clip(lw+1-dout,0,1)*outside
    rgb=rgb*(1-ring[...,None])+hx(line)*ring[...,None]
    a=np.maximum(a,ring)
    Image.fromarray(np.dstack([(np.clip(rgb,0,1)*255).astype(np.uint8),(a*255).astype(np.uint8)]),'RGBA').save(f'out/{name}.png')
# ледяной шип (корень внизу, остриё вверху): две грани
W,H=256,512
card('T_Card_IceSpike_hp',W,H,[
    ([(128,14),(128,500),(70,500),(58,300)],'#3A5AC8','#BFEFFF',(0.3,-1),'#FFFFFF'),
    ([(128,14),(198,300),(186,500),(128,500)],'#2A3A98','#8AD8FF',(-0.3,-1),'#E8FFFF')],line='#141838')
card('T_Card_Quartz_hp',W,H,[
    ([(128,14),(128,500),(70,500),(58,300)],'#B89AE0','#FFFFFF',(0.3,-1),'#FFFFFF'),
    ([(128,14),(198,300),(186,500),(128,500)],'#9A86D0','#FFE6F6',(-0.3,-1),'#FFF2D0')],line='#2A1A48')
# плавник дракона: золотые лучи-шипы + нефритовая перепонка (корень слева, вверх — к острию)
W,H=512,512
mem=[(30,320),(250,40),(320,125),(470,80),(375,195),(410,265),(315,285),(330,375),(225,350),(150,425),(70,375)]
spines=[]
for tip,base in [((250,40),(40,300)),((470,80),(60,310)),((400,260),(60,330)),((330,370),(50,350)),((150,420),(40,360))]:
    tx,ty=tip; bx,by=base; dx,dy=tx-bx,ty-by; L=(dx*dx+dy*dy)**0.5; nx,ny=-dy/L*14,dx/L*14
    spines.append(([(bx+nx,by+ny),(tx,ty),(bx-nx,by-ny)],'#B8600E','#FFE070',(dx/L,dy/L),'#FFF6C0'))
card('T_Card_Fin_hp',W,H,[(mem,'#0A4A34','#5AE0A0',(1,-0.6),'#B8FFD8')]+spines,line='#04170F')
print('ok')
