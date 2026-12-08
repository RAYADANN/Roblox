import json, numpy as np
from PIL import Image
R=1024
tris=json.load(open('/mnt/user-data/uploads/Roblox/BladeArena/assets/vfx/knife_fx_v3/_uvdata_A.json'))
pos=np.zeros((R,R,3),np.float32); nrm=np.zeros((R,R,3),np.float32); cov=np.zeros((R,R),bool)
for t in tris:
    uv=np.array(t[0:3]); P=np.array(t[3:6]); N=np.array(t[6])
    px=uv[:,0]*R-0.5; py=(1-uv[:,1])*R-0.5
    x0,x1=int(np.floor(px.min()))-1,int(np.ceil(px.max()))+1
    y0,y1=int(np.floor(py.min()))-1,int(np.ceil(py.max()))+1
    x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,R-1),min(y1,R-1)
    if x1<x0 or y1<y0: continue
    xs,ys=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1))
    d=(py[1]-py[2])*(px[0]-px[2])+(px[2]-px[1])*(py[0]-py[2])
    if abs(d)<1e-12: continue
    a=((py[1]-py[2])*(xs-px[2])+(px[2]-px[1])*(ys-py[2]))/d
    b=((py[2]-py[0])*(xs-px[2])+(px[0]-px[2])*(ys-py[2]))/d
    c=1-a-b
    e=-0.6/ max(1,abs(d))**0.5  # slight dilation
    m=(a>=e)&(b>=e)&(c>=e)
    if not m.any(): continue
    p=(a[...,None]*P[0]+b[...,None]*P[1]+c[...,None]*P[2])
    yy,xx=ys[m],xs[m]
    pos[yy,xx]=p[m]; nrm[yy,xx]=N; cov[yy,xx]=True
np.savez_compressed('maps.npz',pos=pos,nrm=nrm,cov=cov)
# debug: color by length y
y=pos[...,1]; img=np.zeros((R,R,3),np.uint8)
t=np.clip((y+0.12)/(0.341),0,1)
img[...,0]=(t*255).astype(np.uint8); img[...,2]=((1-t)*255).astype(np.uint8); img[...,1]=(np.abs(nrm[...,2])*120).astype(np.uint8)
img[~cov]=0
Image.fromarray(img).save('/tmp/dbg_y.png')
print(cov.mean(), pos[...,1][cov].min(), pos[...,1][cov].max())
