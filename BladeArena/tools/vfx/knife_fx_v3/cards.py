"""BladeArena VFX v3 — навесные карточки скинов и текстуры витрины SkinReveal (RGBA)."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
rng=np.random.default_rng(11)
def sm(e0,e1,x):
    t=np.clip((x-e0)/(e1-e0),0,1); return t*t*(3-2*t)
def grid(w,h):
    y,x=np.mgrid[0:h,0:w].astype(np.float32); return (x+.5)/w,(y+.5)/h
def save(name,rgb,a):
    a=np.clip(a,0,1); rgb=np.clip(rgb,0,1)
    Image.fromarray(np.dstack([(rgb*255).astype(np.uint8),(a*255).astype(np.uint8)]),'RGBA').save(f'out/{name}.png')
def poly_mask(W,H,pts,blur=0):
    im=Image.new('L',(W,H),0); ImageDraw.Draw(im).polygon(pts,fill=255)
    if blur: im=im.filter(ImageFilter.GaussianBlur(blur))
    return np.asarray(im).astype(np.float32)/255
# 1. Butterfly wing (upper+lower lobe), root at left-center, colored cyan->green->magenta
W=H=512
def wing():
    up=[(20,250),(120,120),(260,40),(420,20),(490,60),(470,150),(380,230),(250,262)]
    lo=[(20,262),(230,275),(340,330),(380,420),(330,480),(230,470),(130,400)]
    m=np.maximum(poly_mask(W,H,up),poly_mask(W,H,lo))
    m=ndimage.gaussian_filter(m,1.2)
    m=sm(0.3,0.6,m)
    d=ndimage.distance_transform_edt(m>0.5)
    x,y=grid(W,H)
    ang=np.arctan2(y-0.5,x-0.04); r=np.hypot(x-0.04,y-0.5)
    t=np.clip(r/0.9,0,1)
    c1=np.array([0,0.9,1.0]);c2=np.array([0.25,1,0.5]);c3=np.array([0.95,0.25,1.0])
    t3=(np.sin(ang*3.0)*0.5+0.5)*0.6+t*0.6
    col=np.where((t3<0.55)[...,None],c1+(c2-c1)*np.clip(t3/0.55,0,1)[...,None],c2+(c3-c2)*np.clip((t3-0.55)/0.45,0,1)[...,None])
    # veins: dark radial lines
    vein=sm(0.06,0.0,np.abs(np.sin(ang*9)))*sm(0.08,0.2,r)
    col=col*(1-0.75*vein[...,None])
    # inner dark cells near root
    col=col*(0.55+0.45*sm(0.05,0.35,r))[...,None]
    # bright light rim
    rim=sm(9,2,d)*(m>0.5)
    col=col*(1-rim[...,None])+np.array([0.85,0.8,1.0])*rim[...,None]
    darkrim=sm(13,9,d)*(1-sm(9,7,d))
    col=col*(1-0.6*darkrim[...,None])
    save('T_Card_Wing',col,m*0.97)
wing()
# 2. Ice crystal spike (vertical, root bottom)
def spike(name,c_lo,c_hi,rimc):
    W,H=256,512
    pts=[(128,8),(196,300),(170,505),(86,505),(60,300)]
    m=poly_mask(W,H,pts); m=ndimage.gaussian_filter(m,1.0); m=sm(0.3,0.6,m)
    x,y=grid(W,H)
    facet=np.where(x<0.5+0.15*(y-0.6),0.75,1.0)  # two faces
    t=1-y
    col=(np.array(c_lo)+(np.array(c_hi)-np.array(c_lo))*t[...,None])*facet[...,None]
    d=ndimage.distance_transform_edt(m>0.5); rim=sm(6,1.5,d)*(m>0.5)
    line=sm(0.012,0.0,np.abs(x-(0.5+0.15*(y-0.6))))*sm(0.05,0.2,y)
    col=col+line[...,None]*0.5
    col=col*(1-rim[...,None])+np.array(rimc)*rim[...,None]
    save(name,col,m*(0.75+0.25*t))
spike('T_Card_IceSpike',(0.45,0.55,0.95),(0.85,0.97,1.0),(1,1,1))
spike('T_Card_Quartz',(1.0,0.82,0.9),(1.0,1.0,1.0),(1.0,0.85,0.45))
spike('T_Card_Obsidian',(0.25,0.06,0.02),(0.06,0.04,0.05),(1.0,0.55,0.1))
# 3. Petal particle
def petal():
    W=H=128; x,y=grid(W,H)
    u=(x-0.5)*2; v=(y-0.5)*2
    shape=(u/0.55)**2+((v+0.1*u*u)/0.95)**2
    m=sm(1.0,0.8,shape)
    vein=sm(0.04,0,np.abs(u))*0.3
    col=np.ones((H,W,3))*(0.75+0.25*(1-np.clip(shape,0,1)))[...,None]-vein[...,None]
    save('T_FX_Petal',col,m)
petal()
# 4. Butterfly particle (tiny, white)
def bfly():
    W=H=128
    m=np.maximum(poly_mask(W,H,[(64,64),(30,20),(8,40),(20,64)]),poly_mask(W,H,[(64,64),(98,20),(120,40),(108,64)]))
    m=np.maximum(m,poly_mask(W,H,[(64,64),(26,90),(40,108),(60,80)])); m=np.maximum(m,poly_mask(W,H,[(64,64),(102,90),(88,108),(68,80)]))
    m=ndimage.gaussian_filter(m,0.8)
    col=np.ones((H,W,3)); save('T_FX_Butterfly',col,m)
bfly()
# 5. Reveal rays: one long tapered ray (beam texture, length along X), soft
def ray():
    W,H=512,128; x,y=grid(W,H)
    d=np.abs(y-0.5)*2
    prof=np.exp(-(d/0.35)**2)*0.7+np.exp(-(d/0.1)**2)*0.5
    a=prof*sm(0.0,0.15,x)*sm(1.0,0.35,x)
    save('T_FX_Ray',np.ones((H,W,3)),a)
ray()
# 6. Streak (speed line)
def streak():
    W,H=256,32; x,y=grid(W,H); d=np.abs(y-0.5)*2
    a=np.exp(-(d/0.25)**2)*sm(0,0.7,x)*sm(1,0.9,x)
    save('T_FX_Streak',np.ones((H,W,3)),a)
streak()
# 7. Twinkle star (4 rays, sharp)
def star():
    W=H=256; x,y=grid(W,H); u=np.abs(x-.5)*2; v=np.abs(y-.5)*2
    rays=np.exp(-u/0.035)*sm(1,0,v)**1.5+np.exp(-v/0.035)*sm(1,0,u)**1.5
    core=np.exp(-((u*u+v*v)/0.02))
    halo=np.exp(-((u*u+v*v)/0.12))*0.35
    a=np.clip(rays+core+halo,0,1)
    save('T_FX_Twinkle',np.ones((H,W,3))*np.clip(0.7+core[...,None],0,1),a)
star()
# 8. Flame tongue (single, licking up), white -> colored in Roblox
def flame():
    W,H=128,256; x,y=grid(W,H)
    u=(x-0.5)*2; t=1-y
    width=0.55*np.sin(np.clip(t,0,1)*np.pi)**0.6*(1-t*0.35)
    off=0.18*np.sin(t*5.5)*t
    m=sm(1.0,0.6,np.abs(u-off)/np.maximum(width,1e-3))*sm(0,0.08,t)
    core=sm(1.0,0.3,np.abs(u-off)/np.maximum(width*0.45,1e-3))*sm(0.75,0.2,t)
    lumv=0.55+0.45*core
    save('T_FX_FlameTongue',np.dstack([lumv]*3),np.clip(m*(0.65+0.35*core),0,1))
flame()
# 9. Bandage ribbon (for wrap beams): white strip with edges + stitch (tile along X)
def ribbon():
    W,H=256,64; x,y=grid(W,H); d=np.abs(y-0.5)*2
    a=sm(1,0.85,d)
    l=0.85+0.15*np.cos(d*3.1)-0.25*(np.abs(d-0.7)<0.05)
    save('T_FX_Ribbon',np.dstack([l]*3),a)
ribbon()
# 10. Energy swirl ribbon (pink energy wrap, tapered both ends)
def swirl():
    W,H=512,64; x,y=grid(W,H); d=np.abs(y-0.5)*2
    a=(np.exp(-(d/0.18)**2)+np.exp(-(d/0.5)**2)*0.4)*sm(0,0.2,x)*sm(1,0.6,x)
    save('T_FX_Swirl',np.ones((H,W,3))*np.clip(0.75+0.25*np.exp(-(d/0.15)**2),0,1)[...,None],a)
swirl()
# 11. Radial glow (bloom behind item)
def glow():
    W=H=256; x,y=grid(W,H); r=np.hypot(x-.5,y-.5)*2
    a=np.exp(-(r/0.45)**2)*0.8+np.exp(-(r/0.15)**2)*0.4; a*=sm(1,0.9,r)
    save('T_FX_SoftGlow',np.ones((H,W,3)),a)
glow()
print('cards ok')
