import math, sys, json
from PIL import Image, ImageDraw, ImageFont
from m5lib import *
import numpy as np
EYE=4.5
def blockers(M):
    """rects (x0,x1,z0,z1,y0,y1,blocksEye) in plan"""
    out=[]
    for p in M.parts:
        if p['kind'] in ('floor','bg','paint','skirt'): continue
        if not p['col'] and p['sight'] is not True: continue
        r=(p['x0'],p['x1'],p['z0'],p['z1'],p['y0'],p['y1'])
        out.append(r+(p,))
    for p in M.props:
        if p['col']=='none' and p['sight'] is not True: continue
        r=prop_rect(p)
        out.append(r+(p,))
    return out
def sight_grid(M, res=2):
    """2D occupancy at eye height for floor level 0: True = blocked"""
    hx,hz=M.hx,M.hz
    nx,nz=int(2*hx/res),int(2*hz/res)
    g=np.zeros((nz,nx),bool); walk=np.ones((nz,nx),bool)
    for r in blockers(M):
        x0,x1,z0,z1,y0,y1,p=r
        if p.get('sight') is False: 
            # still may block walking
            pass
        i0=max(0,int((x0+hx)/res)); i1=min(nx,int(math.ceil((x1+hx)/res)))
        j0=max(0,int((z0+hz)/res)); j1=min(nz,int(math.ceil((z1+hz)/res)))
        if i1<=i0 or j1<=j0: continue
        eyeblock = y0<=EYE<y1 or (y0<=1.0 and y1>EYE)
        if p.get('t')=='wedge': eyeblock=False
        if p.get('sight') is False: eyeblock=False
        if p.get('sight') is True: eyeblock=True
        if eyeblock: g[j0:j1,i0:i1]=True
        if y0<2.5 and y1>1.4 and p.get('t')!='wedge': walk[j0:j1,i0:i1]=False
    return g,walk,res
def metrics(M):
    g,walk,res=sight_grid(M)
    nz,nx=g.shape
    dirs=[(math.cos(a),math.sin(a)) for a in np.linspace(0,2*math.pi,48,endpoint=False)]
    vals=[];longs=[];cover=[]
    free=np.argwhere(walk & ~g)
    for (j,i) in free[::7]:
        for dx,dz in dirs:
            d=0
            while True:
                d+=res
                x=i+dx*d/res; z=j+dz*d/res
                ii,jj=int(x),int(z)
                if ii<0 or jj<0 or ii>=nx or jj>=nz or g[jj,ii]: break
            vals.append(d)
    vals=np.array(vals)
    # distance to nearest blocking cell (cover)
    from scipy import ndimage
    dist=ndimage.distance_transform_edt(~g)*res
    cv=dist[walk & ~g]
    return dict(mean_view=round(float(vals.mean()),1), p64=round(float((vals>64).mean()*100),1), p100=round(float((vals>100).mean()*100),1),
                max_view=round(float(vals.max()),0), block_pct=round(float(g.mean()*100),1), cover_med=round(float(np.median(cv)),1), cover_max=round(float(cv.max()),1))
def spawn_vis(M):
    g,walk,res=sight_grid(M)
    hx,hz=M.hx,M.hz
    def los(a,b):
        if a[2]!=b[2] and (a[2]>0 or b[2]>0):
            pass
        n=int(math.dist((a[0],a[1]),(b[0],b[1]))/1)+1
        for k in range(1,n):
            t=k/n; x=a[0]+(b[0]-a[0])*t; z=a[1]+(b[1]-a[1])*t
            i=int((x+hx)/res); j=int((z+hz)/res)
            if 0<=j<g.shape[0] and 0<=i<g.shape[1] and g[j,i]: return False
        return True
    pairs=[]
    S=M.spawns
    for i in range(len(S)):
        for j in range(i+1,len(S)):
            if los(S[i],S[j]) and math.dist(S[i][:2],S[j][:2])<120: pairs.append((i+1,j+1,round(math.dist(S[i][:2],S[j][:2]))))
    return pairs
def draw(M, path, scale=5, title=None, metr=None):
    hx,hz=M.hx,M.hz; pad=40
    W=int(2*hx*scale+2*pad); H=int(2*hz*scale+2*pad+70)
    im=Image.new('RGB',(W,H),(30,32,40)); d=ImageDraw.Draw(im,'RGBA')
    F=ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',22)
    f2=ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',13)
    def P(x,z): return (pad+(x+hx)*scale, pad+70+(z+hz)*scale)
    items=[]
    for p in M.parts:
        if p['kind'] in ('bg',): continue
        items.append((p['y1'],'part',p))
    for p in M.props: items.append((prop_rect(p)[5],'prop',p))
    items.sort(key=lambda t:t[0])
    for h,typ,p in items:
        if typ=='part':
            x0,x1,z0,z1=p['x0'],p['x1'],p['z0'],p['z1']
            c=p['c']
            if p['kind'] in ('lintel','roof','truss'): 
                d.rectangle([*P(x0,z0),*P(x1,z1)],outline=(*c,200),width=1); continue
            a=255 if p['kind']!='paint' else 160
            d.rectangle([*P(x0,z0),*P(x1,z1)],fill=(*c,a),outline=(0,0,0,90))
            if p['t']=='wedge':
                cx,cz=(x0+x1)/2,(z0+z1)/2
                v={'+x':(1,0),'-x':(-1,0),'+z':(0,1),'-z':(0,-1)}[p['up']]
                L=min(x1-x0,z1-z0)*0.35+4
                d.line([*P(cx-v[0]*L,cz-v[1]*L),*P(cx+v[0]*L,cz+v[1]*L)],fill=(255,255,255),width=3)
                d.text(P(cx+v[0]*L,cz+v[1]*L),'▲',font=f2,fill=(255,255,255))
            if p['kind'] in ('wall','deck','cont','perim') and (x1-x0)*(z1-z0)>40:
                t=str(int(p['y1'])) if p['kind']!='deck' else f"↑{int(p['y1'])}"
                if p['kind']!='perim': d.text(P((x0+x1)/2-2,(z0+z1)/2-2),t,font=f2,fill=(0,0,0))
        else:
            x0,x1,z0,z1,y0,y1=prop_rect(p)
            c=p['c']
            if p['k'] in ('CraneGirder','CraneHook','TankBody','Awning','PalmLeaves','TreeCrown'):
                d.rectangle([*P(x0,z0),*P(x1,z1)],outline=(*c,255),width=2); continue
            d.rectangle([*P(x0,z0),*P(x1,z1)],fill=(*c,255),outline=(0,0,0,140))
    # spawns
    for i,(x,z,y,fx,fz) in enumerate(M.spawns):
        L=math.hypot(fx,fz) or 1
        a=P(x,z); b=P(x+fx/L*7,z+fz/L*7)
        d.ellipse([a[0]-7,a[1]-7,a[0]+7,a[1]+7],fill=(40,220,90),outline=(0,0,0))
        d.line([*a,*b],fill=(40,220,90),width=3)
        d.text((a[0]+8,a[1]-8),str(i+1)+('↑' if y>0 else ''),font=f2,fill=(255,255,255))
    for (x,z,y) in M.bots:
        a=P(x,z); d.ellipse([a[0]-3,a[1]-3,a[0]+3,a[1]+3],fill=(255,255,255,180))
    # scale bar
    a=P(-hx,hz); d.line([a[0],a[1]+18,a[0]+40*scale,a[1]+18],fill=(255,255,255),width=3); d.text((a[0]+40*scale+6,a[1]+9),'40 studs (1.8 s run)',font=f2,fill=(255,255,255))
    d.text((pad,14),title or f'{M.display}  {2*hx}x{2*hz}',font=F,fill=(255,255,255))
    if metr: d.text((pad,42),'  '.join(f'{k}={v}' for k,v in metr.items()),font=f2,fill=(200,210,230))
    im.save(path); return im
if __name__=='__main__':
    import importlib
    for mod in sys.argv[1:]:
        M=importlib.import_module(mod).build()
        m=metrics(M); print(mod,m); print('spawn LOS pairs <120:',spawn_vis(M))
        draw(M,f'/home/claude/m5/plan_{M.id}.png',metr=m)
