import numpy as np
from PIL import Image
from scipy import ndimage
exec(open('cards.py').read().split('# 1. Butterfly')[0])
W=H=512
x,y=np.mgrid[0:H,0:W].astype(np.float32)[::-1]
y,x=np.mgrid[0:H,0:W].astype(np.float32)
def ell(cx,cy,rx,ry,rot):
    c,s=np.cos(rot),np.sin(rot); dx,dy=x-cx,y-cy
    u=(dx*c+dy*s)/rx; v=(-dx*s+dy*c)/ry; return u*u+v*v
# root at (30,256). upper lobe big, swept up-right; lower lobe smaller down-right
up=ell(250,140,235,105,-0.42); lo=ell(200,350,150,80,0.55)
m=np.maximum(sm(1.02,0.96,up),sm(1.02,0.96,lo))
# notch scallops on outer edge
ang=np.arctan2(y-256,x-30); r=np.hypot(x-30,y-256)
sc=0.035*np.abs(np.sin(ang*7))
m=m*sm(1.0,0.97,np.minimum(up,lo)+sc*(r/350))
m=np.maximum(m,0)*(x>18)
m=ndimage.gaussian_filter(m,0.8)
inside=m>0.5
d=ndimage.distance_transform_edt(inside)
# cells: veins radiate from root, plus a concentric vein
t=np.clip(r/430,0,1)
vein_r=sm(0.05,0.0,np.abs(np.sin(ang*5.5+0.3)))*sm(40,90,r)
vein_c=sm(5,0,np.abs(r-200))+sm(4,0,np.abs(r-320))*0.8
vein=np.clip(vein_r+vein_c,0,1)
c1=np.array([0.0,0.92,1.0]);c2=np.array([0.3,1,0.45]);c3=np.array([1.0,0.3,0.95])
tt=np.clip(t*1.15+0.15*np.sin(ang*5.5+0.3),0,1)
col=np.where((tt<0.5)[...,None],c1+(c2-c1)*np.clip(tt/0.5,0,1)[...,None],c2+(c3-c2)*np.clip((tt-0.5)/0.5,0,1)[...,None])
# inner glow per cell: brighter in cell center
cellb=0.75+0.35*(1-np.abs(np.sin(ang*5.5+0.3)))
col=col*cellb[...,None]
col=col*(1-0.8*vein[...,None])+np.array([0.05,0.03,0.15])*0.8*vein[...,None]
col=col*(0.5+0.5*sm(20,120,r))[...,None]
rim=sm(10,3,d)*inside
dark=sm(16,11,d)*(1-sm(11,9,d))*inside
col=col*(1-0.7*dark[...,None])
col=col*(1-rim[...,None])+np.array([0.8,0.75,1.0])*rim[...,None]
save('T_Card_Wing',np.clip(col,0,1),m)
# butterfly particle: two copies of wing silhouette mirrored, tiny
from PIL import Image as I
w=I.open('out/T_Card_Wing.png').convert('RGBA').resize((64,64))
a=np.asarray(w)[...,3]
b=np.zeros((128,128),np.uint8); b[32:96,64:128]=a; b[32:96,0:64]=a[:,::-1]
save('T_FX_Butterfly',np.ones((128,128,3)),b/255)
