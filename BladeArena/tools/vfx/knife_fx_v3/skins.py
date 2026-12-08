"""BladeArena VFX v3 — рисованные текстуры поверхности скинов куная (атлас Knife_A_v3, 1024²).
Берёт освещение/обводку из оригинального атласа (яркость относительно медианы острова) и
перекрашивает острова материалом скина. Паттерны — в 3D-координатах меша (без швов) или в UV."""
import numpy as np, sys
from PIL import Image, ImageFilter
from scipy import ndimage
from scipy.spatial import cKDTree
R=1024
im=np.load('orig.npy'); M=np.load('maps.npz'); cov=M['cov']; pos=M['pos']; nrm=M['nrm']
G=np.load('grp.npy'); isl=np.load('isl.npy')
lum=im@np.array([0.3,0.55,0.15],np.float32)
# shading relative to island median (painted light, AO, ink)
med=np.ones(isl.max()+1,np.float32)
for i,sl in enumerate(ndimage.find_objects(isl),1):
    if sl is None: continue
    v=lum[sl][isl[sl]==i]; v=v[v>0.12]
    med[i]=np.median(v) if len(v) else 0.3
S=lum/np.maximum(med[isl],0.05); S[~cov]=0
S=np.clip(S,0,2.2)
ink=np.clip((0.16-lum)/0.12,0,1)  # 1 = black outline line
Y=pos[...,1]; X=pos[...,0]; Z=pos[...,2]
# island mean y -> blade mask
iy=ndimage.mean(Y,isl,np.arange(isl.max()+1))
BLADE=cov&(iy[isl]>0.095)&((G==2)|(G==4)|(G==5)|(G==8))
EDGE=cov&(G==3)
HANDLE=cov&(iy[isl]<0.02)
WRAP=cov&(G==4)&(iy[isl]<0.06)
rng=np.random.default_rng(3)

def hash3(ix,iy,iz,seed):
    h=(ix*73856093)^(iy*19349663)^(iz*83492791)^(seed*2654435761)
    h=(h^(h>>13))*1274126177
    return ((h^(h>>16))&0xffffff)/float(0xffffff)
def vnoise(p,seed=0):
    f=np.floor(p).astype(np.int64); t=p-f; t=t*t*(3-2*t)
    out=0
    for dx in (0,1):
        for dy in (0,1):
            for dz in (0,1):
                w=(t[...,0] if dx else 1-t[...,0])*(t[...,1] if dy else 1-t[...,1])*(t[...,2] if dz else 1-t[...,2])
                out=out+w*hash3(f[...,0]+dx,f[...,1]+dy,f[...,2]+dz,seed)
    return out
def fbm(p,oct=5,seed=0):
    a,s,tot=0.5,0,0
    for o in range(oct):
        s=s+a*vnoise(p*(2**o),seed+o); tot+=a; a*=0.5
    return s/tot
P=pos.copy()
def sm(e0,e1,x):
    t=np.clip((x-e0)/(e1-e0),0,1); return t*t*(3-2*t)
def C(*c): return np.array(c,np.float32)/255
def mix(a,b,t): return a+(b-a)*t[...,None]
def blur(a,r):
    return ndimage.gaussian_filter(a,r)

def shade(base,k=1.0,spec=0.0):
    s=S[...,None]
    sh=np.where(s<1,s**k,1+(s-1)*0.6)
    out=base*sh
    hl=np.clip((S-1.25)/0.8,0,1)[...,None]*spec
    out=out+hl
    out=out*(1-ink[...,None])+C(14,10,30)*ink[...,None]
    return out
def stars(density,seed,big=0.0):
    # crisp stars in UV space
    a=np.zeros((R,R),np.float32); r=np.random.default_rng(seed)
    n=int(R*R*density)
    ys=r.integers(0,R,n); xs=r.integers(0,R,n); b=r.random(n)**3
    a[ys,xs]=np.maximum(a[ys,xs],0.25+0.75*b)
    a=np.maximum(a,blur(a,0.7)*2.2)
    if big>0:
        nb=int(R*R*big)
        for k in range(nb):
            y,x=r.integers(10,R-10),r.integers(10,R-10); L=r.integers(4,8)
            for d in range(-L,L+1):
                v=(1-abs(d)/(L+1))**2
                a[y,x+d]=max(a[y,x+d],v); a[y+d,x]=max(a[y+d,x],v)
    return np.clip(a,0,1)
def save(name,col):
    out=np.clip(col,0,1); out[~cov]=0
    # dilate colors into background to avoid mip bleeding
    img=(out*255).astype(np.uint8)
    idx=ndimage.distance_transform_edt(~cov,return_distances=False,return_indices=True)
    img=img[idx[0],idx[1]]
    Image.fromarray(img).save(f'out/{name}.png')
    return img

skins={}
# ---------- 1. COSMIC (галактика) ----------
def cosmic():
    q=P*11
    w=np.stack([fbm(q,4,11),fbm(q+5.2,4,12),fbm(q+9.1,4,13)],-1)
    n1=fbm(q*1.3+w*2.2,5,21); n2=fbm(q*2.1+w*1.5,5,31); n3=fbm(q*0.8-w,4,41)
    base=C(18,22,70)[None,None]*np.ones((R,R,1))
    base=mix(base,C(50,95,255),sm(0.42,0.72,n1))
    base=mix(base,C(160,60,255),sm(0.47,0.75,n2)*0.9)
    base=mix(base,C(255,80,190),sm(0.58,0.82,n2*0.6+n3*0.6)*0.9)
    base=mix(base,C(255,190,140),sm(0.68,0.88,n3)*0.6)
    dust=sm(0.5,0.8,fbm(q*4,4,51)); base=base*(0.8+0.45*dust[...,None])
    st=stars(0.008,1,0.00012)
    big=np.maximum(st, ndimage.grey_dilation(stars(0.0012,5,0),size=(2,2)))
    base=base+big[...,None]*np.array([1,0.97,1.0])
    out=shade(base,0.3,0.25)*1.12
    e=C(235,225,255)[None,None]*np.ones((R,R,1))
    eo=shade(e,1.1,0.4)
    out=np.where(EDGE[...,None],eo,out)
    br=shade(C(90,80,140)[None,None]*np.ones((R,R,1)),1.0,0.5)
    out=np.where((G==6)[...,None],br,out)
    cy=shade(C(255,90,200)[None,None]*np.ones((R,R,1)),0.5,0.3)
    out=np.where((G==7)[...,None],cy,out)
    return save('T_Skin_Cosmic',out)
# ---------- 2. NEON BLOOM (тёмная основа + золотые рельефные цветы) ----------
def flowers_height():
    h=np.zeros((R,R),np.float32)
    r=np.random.default_rng(5)
    yy,xx=np.mgrid[0:R,0:R].astype(np.float32)
    cell=46
    for gy in range(-1,R//cell+2):
        for gx in range(-1,R//cell+2):
            cx=gx*cell+r.uniform(-14,14)+(gy%2)*cell/2; cy=gy*cell+r.uniform(-14,14)
            rad=r.uniform(15,24); rot=r.uniform(0,6.28); npet=r.choice([5,5,6])
            x0,x1=int(max(cx-rad-2,0)),int(min(cx+rad+2,R)); y0,y1=int(max(cy-rad-2,0)),int(min(cy+rad+2,R))
            if x1<=x0 or y1<=y0: continue
            dx=xx[y0:y1,x0:x1]-cx; dy=yy[y0:y1,x0:x1]-cy
            rr=np.hypot(dx,dy)/rad; th=np.arctan2(dy,dx)+rot
            petal=np.abs(np.cos(th*npet/2))**0.7
            f=sm(1.0,0.75,rr/(0.35+0.65*petal))*(0.55+0.45*petal)
            inner=sm(0.32,0.18,rr)
            f=np.maximum(f, inner*1.1)
            # leaves
            h[y0:y1,x0:x1]=np.maximum(h[y0:y1,x0:x1],f)
    # small leaves / vines
    vine=sm(0.47,0.5,fbm(np.dstack([xx/40,yy/40,np.zeros_like(xx)]),3,77))*sm(0.53,0.5,fbm(np.dstack([xx/40,yy/40,np.zeros_like(xx)]),3,77))
    h=np.maximum(h,vine*0.6)
    return blur(h,1.0)
def bloom():
    h=flowers_height()
    gy,gx=np.gradient(h)
    light=np.clip(0.55+(-gx*0.7-gy*0.7)*9,0,1.4)
    goldc=mix(C(120,70,20)[None,None]*np.ones((R,R,1)),C(255,205,110),np.clip(light-0.2,0,1))
    dark=C(24,20,30)[None,None]*np.ones((R,R,1))
    n=fbm(P*40,3,3)
    dark=dark*(0.8+0.4*n[...,None])
    m=sm(0.25,0.45,h)
    base=mix(dark,goldc,m)
    # drop shadow under emboss
    sh=blur(h,2.0); base=base*(1-0.35*np.clip(sh-h,0,1)[...,None]*3)
    out=shade(base,0.7,0.2)
    # wrap/bands: neon gradient cyan->green->magenta along length
    t=np.clip((Y+0.13)/0.25,0,1)
    t2=(Y*40+X*30)%1
    g=np.where((t2<0.5)[...,None],mix(C(0,230,255)[None,None]*np.ones((R,R,1)),C(60,255,140),np.clip(t2*2,0,1)),mix(C(60,255,140)[None,None]*np.ones((R,R,1)),C(230,60,255),np.clip(t2*2-1,0,1)))
    wo=shade(g,0.5,0.4)
    out=np.where(WRAP[...,None],wo,out)
    eo=shade(C(255,215,130)[None,None]*np.ones((R,R,1)),1.1,0.5)
    out=np.where(EDGE[...,None],eo,out)
    out=np.where((G==6)[...,None],shade(C(200,140,60)[None,None]*np.ones((R,R,1)),1,0.5),out)
    out=np.where((G==7)[...,None],shade(C(80,255,200)[None,None]*np.ones((R,R,1)),0.5,0.3),out)
    return save('T_Skin_Bloom',out)
# ---------- 3. WRAITH FLAME (бело-лавандовый + бинты + розовые руны) ----------
def runes():
    a=np.zeros((R,R),np.float32); r=np.random.default_rng(9)
    from PIL import ImageDraw
    img=Image.new('L',(R,R),0); d=ImageDraw.Draw(img)
    for k in range(170):
        cx,cy=r.integers(10,R-10),r.integers(10,R-10); s=r.integers(10,17)
        pts=[(cx+r.integers(-1,2)*s,cy+r.integers(-1,2)*s) for _ in range(r.integers(3,5))]
        d.line(pts,fill=255,width=3)
        if r.random()<0.4: d.ellipse([cx-3,cy-3,cx+3,cy+3],outline=255,width=1)
    return np.asarray(img).astype(np.float32)/255
def wraith():
    base=C(232,224,255)[None,None]*np.ones((R,R,1))
    # bandage wraps: diagonal bands around length
    u=Y*55+X*35+Z*20
    band=u%1
    edge=sm(0.0,0.12,band)*sm(1.0,0.85,band)
    stripe=(np.abs(band-0.5)<0.03).astype(np.float32)
    weave=fbm(P*np.array([300,40,300]),2,8)
    bcol=mix(C(150,130,215)[None,None]*np.ones((R,R,1)),C(250,246,255),edge)
    bcol=bcol*(0.92+0.12*weave[...,None]); bcol=mix(bcol,C(170,150,220),stripe*0.6)
    wrapmask=(HANDLE|((Y>0.03)&(Y<0.13)))&cov&~EDGE
    out=shade(np.where(wrapmask[...,None],bcol,base*(0.95+0.08*fbm(P*30,3,4))[...,None]),0.8,0.3)
    # blade: lavender with runes glowing pink
    rn=runes(); rn=rn*BLADE
    glow=blur(rn,3.5)*2.4
    out=mix(out,C(255,70,210),np.clip(glow,0,1)*0.9)
    out=mix(out,C(255,120,235),np.clip(rn*1.2,0,1))
    out=mix(out,C(255,235,252),np.clip(rn-0.5,0,1))
    eo=shade(C(200,235,255)[None,None]*np.ones((R,R,1)),1.1,0.6)
    out=np.where(EDGE[...,None],eo,out)
    out=np.where((G==6)[...,None],shade(C(150,120,210)[None,None]*np.ones((R,R,1)),1,0.4),out)
    out=np.where((G==5)[...,None],shade(C(110,80,190)[None,None]*np.ones((R,R,1)),1,0.4),out)
    out=np.where((G==7)[...,None],shade(C(255,120,230)[None,None]*np.ones((R,R,1)),0.5,0.3),out)
    return save('T_Skin_Wraith',out)
# ---------- 4. MAGMA (обсидиан + лавовые трещины) ----------
def magma():
    r=np.random.default_rng(2)
    pts=r.uniform([-0.06,-0.14,-0.03],[0.06,0.24,0.03],(1400,3))
    q=P+0.004*(np.stack([fbm(P*60,3,1),fbm(P*60,3,2),fbm(P*60,3,3)],-1)-0.5)
    tr=cKDTree(pts); d,_=tr.query(q.reshape(-1,3),k=2)
    e=(d[:,1]-d[:,0]).reshape(R,R)
    crack=sm(0.0021,0.0003,e)
    big=fbm(P*25,3,9)
    crack=crack*sm(0.3,0.5,big)
    heat=blur(crack,3)*1.8
    obs=C(16,12,16)[None,None]*np.ones((R,R,1))
    obs=obs*(0.8+0.5*fbm(P*70,3,5))[...,None]
    out=shade(obs,1.0,0.35)  # glossy obsidian highlights
    out=out+C(255,60,10)*np.clip(heat,0,1)[...,None]*0.75
    out=mix(out,C(255,150,30),crack)
    out=mix(out,C(255,240,160),sm(0.6,1,crack*blur(crack,0.7)*1.4))
    # edges: dark iron heating to orange toward tip
    tip=sm(0.12,0.22,Y)
    e1=mix(C(90,80,85)[None,None]*np.ones((R,R,1)),C(255,120,30),tip)
    out=np.where(EDGE[...,None],shade(e1,1.1,0.4),out)
    out=np.where((G==6)[...,None],shade(C(120,40,20)[None,None]*np.ones((R,R,1)),1,0.3),out)
    out=np.where((G==7)[...,None],shade(C(255,140,40)[None,None]*np.ones((R,R,1)),0.5,0.3),out)
    return save('T_Skin_Magma',out)
# ---------- 5. QUARTZ (белый кварц-мрамор + золотые прожилки) ----------
def quartz():
    q=P*18
    w=np.stack([fbm(q,4,61),fbm(q+3.3,4,62),fbm(q+7.7,4,63)],-1)
    v=fbm(q*1.2+w*2.5,5,71)
    vein=sm(0.045,0.01,np.abs(v-0.5))
    v2=fbm(q*2.7+w*1.7,5,81); vein2=sm(0.025,0.004,np.abs(v2-0.5))*0.8
    cloud=fbm(q*2+w,4,91)
    base=mix(C(246,244,252)[None,None]*np.ones((R,R,1)),C(215,212,235),sm(0.4,0.8,cloud))
    # pearl iridescence by normal
    ir=0.5+0.5*np.sin((nrm[...,0]*3+nrm[...,2]*2+Y*30))
    base=mix(base,mix(C(255,215,240)[None,None]*np.ones((R,R,1)),C(205,240,255),ir),0.25*np.ones((R,R)))
    out=shade(base,0.9,0.35)
    gold=shade(C(255,196,80)[None,None]*np.ones((R,R,1)),0.6,0.6)
    vm=np.clip(vein+vein2,0,1)*(~EDGE)
    out=mix(out,gold,vm)
    eo=shade(C(255,210,110)[None,None]*np.ones((R,R,1)),1.15,0.6)
    out=np.where(EDGE[...,None],eo,out)
    out=np.where((G==6)[...,None],shade(C(230,170,70)[None,None]*np.ones((R,R,1)),1,0.6),out)
    out=np.where((G==5)[...,None],shade(C(210,190,240)[None,None]*np.ones((R,R,1)),1,0.4),out)
    out=np.where((G==7)[...,None],shade(C(150,235,255)[None,None]*np.ones((R,R,1)),0.5,0.3),out)
    return save('T_Skin_Quartz',out)
which=sys.argv[1:] or ['cosmic','bloom','wraith','magma','quartz']
for w in which: globals()[w](); print('ok',w)
