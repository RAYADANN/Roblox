import numpy as np
from PIL import Image, ImageFilter
OUT="/mnt/user-data/outputs/ma2"
N=256; yy,xx=np.mgrid[0:N,0:N]/(N-1)
def save(a,name,col=None):
    a=np.clip(a,0,1)
    rgb=np.ones((N,N,3)) if col is None else col
    Image.fromarray((np.dstack([rgb,a])*255).astype(np.uint8),"RGBA").save(f"{OUT}/{name}.png")
rng=np.random.default_rng(5)
# 1 accretion disk: ring, spiral arms, brighter inner edge, empty center (event horizon)
x=xx-0.5;y=yy-0.5;r=np.hypot(x,y)*2;ang=np.arctan2(y,x)
arms=0.5+0.5*np.sin(ang*3+np.log(r+1e-3)*9)
fine=0.5+0.5*np.sin(ang*11+np.log(r+1e-3)*22)
ring=np.clip((r-0.26)/0.06,0,1)*np.clip((0.98-r)/0.5,0,1)
inner=np.exp(-((r-0.32)/0.05)**2)
a=ring*(0.25+0.55*arms**2+0.2*fine)+inner*1.0
a=a*(r<1)
# color: white inner -> light (tint applied via color in roblox) keep greyscale but inner whiter
lum=np.clip(0.55+0.45*np.exp(-((r-0.32)/0.12)**2),0,1)
save(a,"disk",np.dstack([lum,lum,lum]))
# 2 star rays: 8 rays, 4 long 4 short, thin
rays=np.zeros((N,N))
for k in range(8):
    th=k*np.pi/4; L=1.0 if k%2==0 else 0.6
    d=np.abs(-np.sin(th)*x*2+np.cos(th)*y*2); along=np.cos(th)*x*2+np.sin(th)*y*2
    w=0.035*(1-np.clip(along/L,0,1))+0.004
    rays=np.maximum(rays,np.exp(-(d/w)**2)*(along>0)*np.clip(1-along/L,0,1)**1.2)
core=np.exp(-(r/0.12)**2)
save(np.clip(rays+core,0,1),"rays")
# 3 streak: horizontal, bright head on right, tapering tail
s=np.exp(-((yy-0.5)/(0.03+0.07*xx))**2)*np.clip(xx,0,1)**1.5*np.clip((1-xx)/0.04,0,1)
s=np.maximum(s,np.exp(-(((xx-0.9)/0.07)**2+((yy-0.5)/0.12)**2)))
save(s,"streak")
# 4 soft band for trails/beams: soft vertical gradient across width (u along length), core bright
b=np.exp(-((yy-0.5)/0.22)**2)**1.5
b=b*(0.92+0.08*np.sin(xx*2*np.pi*2))
save(b,"band")
# 5 flame tongue for beams: along length (x) a licking flame: wide at base (x=0) narrowing to tip
w=0.30*(1-xx)**1.1+0.015
wav=0.06*np.sin(xx*9+1)*xx
f=np.clip(1-np.abs(yy-0.5-wav)/w,0,1)**1.1*np.clip((1-xx)/0.5,0,1)**0.7*np.clip(xx/0.08,0,1)
hole=np.clip(1-np.abs(yy-0.5-wav)/(w*0.45),0,1)*(xx>0.15)*0.0
save(f,"tongue")
print("ok")
