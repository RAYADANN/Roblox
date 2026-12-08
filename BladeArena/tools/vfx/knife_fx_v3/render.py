import json, numpy as np, sys
from PIL import Image
tris=json.load(open('/mnt/user-data/uploads/Roblox/BladeArena/assets/vfx/knife_fx_v3/_uvdata_A.json'))
parts=json.load(open('/mnt/user-data/uploads/Roblox/BladeArena/assets/vfx/knife_fx_v3/_parts_A.json'))
def rotm(ax,ay,az):
    cx,sx,cy,sy,cz,sz=np.cos(ax),np.sin(ax),np.cos(ay),np.sin(ay),np.cos(az),np.sin(az)
    Rx=np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]]);Ry=np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]]);Rz=np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
    return Rz@Rx@Ry
def render(tex,W=900,H=500,ang=(0.35,0.5,-1.1),glow=(48,226,255),gem=(255,56,210),bg=None,scale=2300,flip=False):
    T=np.asarray(tex).astype(np.float32)/255; TR=T.shape[0]
    img=np.zeros((H,W,3),np.float32) if bg is None else bg.copy()
    zb=np.full((H,W),-1e9,np.float32); M=rotm(*ang)
    L=np.array([-0.4,0.6,0.7]); L/=np.linalg.norm(L)
    def proj(P):
        Q=(M@np.array(P).T).T
        Q=Q-np.array([0,0.05,0])@M.T
        return np.stack([W/2+Q[:,0]*scale,H/2-Q[:,1]*scale,Q[:,2]],1)
    def raster(P2,shade_fn):
        px,py=P2[:,0],P2[:,1]
        x0,x1=max(int(px.min()),0),min(int(px.max())+1,W-1); y0,y1=max(int(py.min()),0),min(int(py.max())+1,H-1)
        if x1<x0 or y1<y0: return
        d=(py[1]-py[2])*(px[0]-px[2])+(px[2]-px[1])*(py[0]-py[2])
        if abs(d)<1e-9: return
        xs,ys=np.meshgrid(np.arange(x0,x1+1)+0.5,np.arange(y0,y1+1)+0.5)
        a=((py[1]-py[2])*(xs-px[2])+(px[2]-px[1])*(ys-py[2]))/d
        b=((py[2]-py[0])*(xs-px[2])+(px[0]-px[2])*(ys-py[2]))/d
        c=1-a-b; m=(a>=0)&(b>=0)&(c>=0)
        z=a*P2[0,2]+b*P2[1,2]+c*P2[2,2]
        sl=(slice(y0,y1+1),slice(x0,x1+1))
        m=m&(z>zb[sl])
        if not m.any(): return
        zb[sl][m]=z[m]
        img[sl][m]=shade_fn(a[m],b[m],c[m])
    for n,col in (("Knife_A_Outline",None),):
        for t in parts[n]:
            P2=proj(t)
            nz=np.cross(P2[1]-P2[0],P2[2]-P2[0])[2]
            if (nz>0)!=flip: continue
            raster(P2,lambda a,b,c:np.array([18,14,38])/255)
    for t in tris:
        uv=np.array(t[0:3]);P=np.array(t[3:6]);N=M@np.array(t[6])
        P2=proj(P)
        lam=0.72+0.38*max(np.dot(N,L),0)
        def sf(a,b,c,uv=uv,lam=lam):
            u=a*uv[0,0]+b*uv[1,0]+c*uv[2,0]; v=a*uv[0,1]+b*uv[1,1]+c*uv[2,1]
            return T[np.clip(((1-v)*TR).astype(int),0,TR-1),np.clip((u*TR).astype(int),0,TR-1)]*lam
        raster(P2,sf)
    for n,col in (("Knife_A_Glow",glow),("Knife_A_Gem",gem)):
        for t in parts[n]:
            raster(proj(t),lambda a,b,c,col=col:np.minimum(np.array(col)/255*1.15+0.1,1))
    return np.clip(img,0,1)
if __name__=='__main__':
    name=sys.argv[1]
    out=render(Image.open(f'out/{name}.png'))
    Image.fromarray((out*255).astype(np.uint8)).save(f'/tmp/r_{name}.png')
