"""BladeArena VFX v3.1 — handpaint-скины куная в стиле самих ножей v3.
Основа — оригинальный атлас T_Knife_A_v3_COLOR (рисованные градиенты, фаски, линии стыков, мазки):
каждая группа деталей перекрашивается градиент-картой по яркости (форма мазков сохраняется 1:1),
поверх на клинке рисуется узор в той же манере: плоская заливка с градиентом, светлая фаска по краю, тёмная линия."""
import numpy as np, sys
from PIL import Image
from scipy import ndimage
R=1024
im=np.load('orig.npy'); M=np.load('maps.npz'); cov=M['cov']; pos=M['pos']; nrm=M['nrm']
G=np.load('grp.npy'); isl=np.load('isl.npy')
L=im@np.array([0.3,0.55,0.15],np.float32)
X=pos[...,0]; Y=pos[...,1]; Z=pos[...,2]
iy=ndimage.mean(Y,isl,np.arange(isl.max()+1))
BLADE=cov&(iy[isl]>0.095)&((G==2)|(G==4)|(G==5)|(G==8))
EDGE=cov&(G==3)
HANDLE=cov&(iy[isl]<0.02)
PCT={1:(0.01,0.1),2:(0.07,1.0),3:(0.07,1.0),4:(0.04,0.82),5:(0.04,0.27),6:(0.06,0.94),7:(0.29,0.85),8:(0.06,0.99)}
def hx(h): h=h.lstrip('#'); return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)/255
def ramp(t,stops):
    t=np.clip(t,0,1); out=np.zeros(t.shape+(3,),np.float32)
    ts=[s[0] for s in stops]; cs=[hx(s[1]) for s in stops]
    for i in range(len(stops)-1):
        a,b=ts[i],ts[i+1]; m=(t>=a)&(t<=b)
        k=((t[m]-a)/(b-a))[:,None]; out[m]=cs[i]*(1-k)+cs[i+1]*k
    return out
def gmap(ramps,default):
    out=np.zeros((R,R,3),np.float32)
    for g in range(1,9):
        m=cov&(G==g)
        lo,hi=PCT[g]; t=(L[m]-lo)/(hi-lo)
        st=ramps.get(g,default)
        out[m]=ramp(t,st)
    return out
def tnorm(mask):  # 0..1 brightness of original inside mask (keeps painted strokes)
    out=np.zeros((R,R),np.float32)
    for g in range(1,9):
        m=mask&(G==g); lo,hi=PCT[g]; out[m]=np.clip((L[m]-lo)/(hi-lo),0,1)
    return out
def sm(e0,e1,x):
    t=np.clip((x-e0)/(e1-e0),0,1); return t*t*(3-2*t)
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
INK=(L<0.12)&cov
def paint_shape(out,shape,fill,line=hx('#140C22'),bevel=None,bevel_w=2.0,line_w=1.3):
    """shape: bool mask; fill: (R,R,3) colors. Рисует заливку, фаску по внутреннему краю и тёмную линию снаружи."""
    shape=shape&cov
    din=ndimage.distance_transform_edt(shape)
    dout=ndimage.distance_transform_edt(~shape)
    a=np.clip(din,0,1)  # AA
    res=mix(out,fill,a*shape)
    if bevel is not None:
        bv=sm(bevel_w,0.5,din)*shape
        res=mix(res,np.broadcast_to(bevel,res.shape),bv*0.85)
    ln=(sm(line_w+0.8,line_w,dout))*(~shape)&cov if False else (np.clip(line_w+0.8-dout,0,1)*(~shape)*cov)
    res=mix(res,np.broadcast_to(line,res.shape),ln)
    return res
def save(name,col):
    out=np.clip(col,0,1).copy(); out[~cov]=0
    img=(out*255).astype(np.uint8)
    idx=ndimage.distance_transform_edt(~cov,return_distances=False,return_indices=True)
    img=img[idx[0],idx[1]]
    Image.fromarray(img).save(f'out/{name}.png'); return img
# blade plane coords (m): bx width, by length; face sign
BX=X; BY=Y
rng=np.random.default_rng(4)

GOLD=[(0,'#1A0E06'),(0.12,'#6A300A'),(0.42,'#D9821A'),(0.72,'#F6C23E'),(1,'#FFF4AC')]
SILVER=[(0,'#14101E'),(0.15,'#4A4466'),(0.5,'#A8A6C8'),(0.8,'#E6E8F8'),(1,'#FFFFFF')]
def chrome(c_dark,c_mid,c_light): return [(0,'#14101E'),(0.15,c_dark),(0.5,c_mid),(0.82,c_light),(1,'#FFFFFF')]

def sparkle_mask(cx,cy,size):
    yy,xx=np.ogrid[0:R,0:R]
    dx=np.abs(xx-cx); dy=np.abs(yy-cy)
    return (dx/size)**0.55+(dy/size)**0.55<1.0

# ---------- 1. NEBULA NIGHT (космос) ----------
def nebula():
    blade=[(0,'#0C0A24'),(0.2,'#1A1850'),(0.5,'#2E2C86'),(0.8,'#4A48B8'),(1,'#8E8CF0')]
    navy=[(0,'#0A0820'),(0.2,'#161645'),(0.55,'#2A2A78'),(0.85,'#4646B0'),(1,'#9A9AF0')]
    out=gmap({2:chrome('#5A4C9A','#B9A8F0','#EDE6FF'),6:chrome('#3A2E70','#7E68C8','#C8B8FF'),
              3:chrome('#5A4C9A','#C8BCF4','#F4F0FF'),4:navy,5:navy,8:navy,7:[(0,'#3A0A30'),(0.5,'#FF4FB8'),(1,'#FFD0F0')]},navy)
    t=tnorm(BLADE)
    bl=ramp(t,blade)
    # мягкие «туманности» мазками: гладкие поля из пары блобов, 3 тона с мягкой границей
    f=np.zeros((R,R),np.float32)
    for (cx,cy,s,w) in [(0.012,0.13,0.022,1.0),(-0.014,0.165,0.02,0.9),(0.006,0.195,0.016,0.8),(-0.004,0.115,0.015,0.6)]:
        f+=w*np.exp(-(((BX-cx)**2)+((BY-cy)*0.8)**2)/(s*s))
    f+=0.25*np.sin(BY*180+BX*90)*0.5
    lv1=sm(0.30,0.36,f); lv2=sm(0.55,0.62,f); lv3=sm(0.85,0.92,f)
    tone=0.75+0.4*t
    bl=mix(bl,hx('#6A3AC8')*tone[...,None],lv1*0.9)
    bl=mix(bl,hx('#D04AC8')*tone[...,None],lv2*0.9)
    bl=mix(bl,hx('#FF9AD8')*tone[...,None],lv3*0.85)
    out=np.where(BLADE[...,None],bl,out)
    # звёзды: искры-«ромбики» и точки, только на клинке и рукояти (не на фасках)
    starzone=(BLADE|(G==5)|(G==4)|((G==8)&HANDLE))&cov
    zz=np.argwhere(ndimage.binary_erosion(starzone,iterations=4))
    sel=zz[rng.choice(len(zz),150,replace=False)]
    for i,(y,x) in enumerate(sel):
        if i<40:
            m=sparkle_mask(x,y,rng.uniform(5,10)); col=hx('#FFF6C8') if i%3 else hx('#FFB8F0')
            out=mix(out,np.broadcast_to(col,out.shape),m*starzone*1.0)
        else:
            r=rng.uniform(1.0,2.0); yy,xx=np.ogrid[0:R,0:R]
            m=np.clip(r+0.5-np.sqrt((xx-x)**2+(yy-y)**2),0,1)
            out=mix(out,np.broadcast_to(hx('#FFFFFF'),out.shape),m*starzone*0.9)
    out[INK]=out[INK]*0.4+hx('#0E0A22')*0.6
    return save('T_Skin_Nebula_hp',out)

# ---------- 2. QUARTZ WHITE ----------
def quartz():
    pearl=[(0,'#1E1838'),(0.18,'#7A78B0'),(0.5,'#C8CFF0'),(0.8,'#F2F5FF'),(1,'#FFFFFF')]
    lilac=[(0,'#1A1430'),(0.2,'#6A5EA8'),(0.55,'#B0A6E0'),(0.85,'#E4DEFF'),(1,'#FFFFFF')]
    out=gmap({2:GOLD,6:GOLD,3:chrome('#8A7A50','#F0D890','#FFF6D0'),4:lilac,5:[(0,'#141028'),(0.3,'#3A3070'),(1,'#8C80D0')],8:pearl,
              7:[(0,'#0A2A40'),(0.5,'#7AE8FF'),(1,'#F0FFFF')]},pearl)
    t=tnorm(BLADE)
    bl=ramp(t,pearl)
    # грани кристалла: линии от центрального ребра к кромке, грани чередуют тон и холодный/розовый отлив
    k=(BY-np.abs(BX)*1.6)*95
    fi=np.floor(k); fr=k-fi
    f3=(fi%3)[...,None]; tint=np.where(f3==0,hx('#DCEBFF'),np.where(f3==1,hx('#FFFFFF'),hx('#FFE6F4')))
    shade=np.where((fi%2)==0,0.92,1.04)
    bl=bl*shade[...,None]*0.5+bl*tint*0.5
    edge=(np.minimum(fr,1-fr)<0.06)&BLADE
    bl=mix(bl,np.broadcast_to(hx('#FFFFFF'),bl.shape),edge*0.8)
    # центральное ребро — светлая линия
    ridge=(np.abs(BX)<0.0012)&BLADE
    bl=mix(bl,np.broadcast_to(hx('#FFFFFF'),bl.shape),ridge*0.7)
    out=np.where(BLADE[...,None],bl,out)
    # тонкие золотые прожилки-трещинки (рисованные линии)
    vein=np.zeros((R,R),bool)
    for j in range(5):
        y0=0.11+j*0.022; p=np.abs(BY-(y0+0.012*np.sin(BX*260+j)) - BX*0.4)
        vein|=(p<0.0006)&BLADE&(np.abs(BX)>0.004)
    out=paint_shape(out,vein,np.broadcast_to(hx('#F6C23E'),out.shape),line=hx('#8A5A10'),line_w=0.6)
    out[INK]=out[INK]*0.4+hx('#1A1430')*0.6
    return save('T_Skin_Quartz_hp',out)

# ---------- 3. WRAITH FLAME (розовый) ----------
def wraith():
    lav=[(0,'#1E1238'),(0.2,'#6E58B8'),(0.5,'#B9A6F0'),(0.8,'#EEE6FF'),(1,'#FFFFFF')]
    out=gmap({2:lav,6:chrome('#5A3E9A','#B49AF0','#F0E6FF'),3:chrome('#6A5AB0','#D8D0FF','#FFFFFF'),
              4:[(0,'#1A0E36'),(0.2,'#4A2C9A'),(0.55,'#8A5AE0'),(0.85,'#C8A8FF'),(1,'#FFFFFF')],5:[(0,'#140A2A'),(0.3,'#3A2470'),(1,'#9070E0')],
              8:lav,7:[(0,'#40104A'),(0.5,'#FF6AE0'),(1,'#FFE0FA')]},lav)
    # бинты на рукояти: диагональные полосы с фаской и линией
    u=(Y*60+np.arctan2(Z,X)/(2*np.pi)*1.0)
    band=(u%1)<0.78
    wrapm=HANDLE&~EDGE&((G==8)|(G==2)|(G==4))
    tt=tnorm(wrapm)
    bfill=ramp(0.35+0.6*((u%1)/0.78)*0.6+tt*0.3,[(0,'#5A4890'),(0.5,'#D8CCF8'),(1,'#FFFFFF')])
    out=np.where(wrapm[...,None],paint_shape(out,wrapm&band,bfill,line=hx('#2A1850'),bevel=hx('#FFFFFF'),bevel_w=1.6,line_w=1.0),out)
    # руны по центру клинка: штрихи-глифы, светящиеся розовым (рисованный glow)
    rn=np.zeros((R,R),np.float32)
    rr=np.random.default_rng(9)
    for j in range(7):
        cy=0.112+j*0.0145; s=0.0055
        cx=(0.009 if j%2 else -0.009)*(1-(cy-0.1)/0.13)
        segs=[((cx+rr.integers(-1,2)*s,cy+rr.integers(-1,2)*s),(cx+rr.integers(-1,2)*s,cy+rr.integers(-1,2)*s)) for _ in range(4)]
        for (x0,y0),(x1,y1) in segs:
            if (x0,y0)==(x1,y1): continue
            dx,dy=x1-x0,y1-y0; l2=dx*dx+dy*dy
            tpar=np.clip(((BX-x0)*dx+(BY-y0)*dy)/l2,0,1)
            d=np.hypot(BX-(x0+tpar*dx),BY-(y0+tpar*dy))
            rn=np.maximum(rn,sm(0.0011,0.0006,d))
    rn=rn*BLADE
    glow=ndimage.gaussian_filter(rn,3.0)*2.2
    out=mix(out,np.broadcast_to(hx('#FF4AD0'),out.shape),np.clip(glow,0,1)*0.85*BLADE)
    out=mix(out,np.broadcast_to(hx('#FF9AEC'),out.shape),rn)
    out=mix(out,np.broadcast_to(hx('#FFF0FC'),out.shape),np.clip(rn*1.5-0.8,0,1))
    out[INK]=out[INK]*0.4+hx('#1E1238')*0.6
    return save('T_Skin_Wraith_hp',out)

# ---------- 4. STORM GOLD (новый) ----------
def storm():
    enamel=[(0,'#08081A'),(0.22,'#161C3C'),(0.55,'#28366C'),(0.85,'#4A5EA8'),(1,'#A0B4F0')]
    out=gmap({2:GOLD,6:GOLD,3:chrome('#8A6A20','#FFD860','#FFF8D0'),4:enamel,5:enamel,8:GOLD,7:[(0,'#3A2A00'),(0.5,'#FFE040'),(1,'#FFFFF0')]},enamel)
    bl=ramp(tnorm(BLADE),enamel)
    out=np.where(BLADE[...,None],bl,out)
    # молнии: ломаная вдоль клинка + ветки; ядро светлое, ореол золотой (нарисован в текстуре)
    rr=np.random.default_rng(21)
    bolt=np.zeros((R,R),np.float32)
    def seg(x0,y0,x1,y1,w):
        nonlocal bolt
        dx,dy=x1-x0,y1-y0; l2=dx*dx+dy*dy+1e-12
        tp=np.clip(((BX-x0)*dx+(BY-y0)*dy)/l2,0,1)
        d=np.hypot(BX-(x0+tp*dx),BY-(y0+tp*dy))
        bolt=np.maximum(bolt,sm(w,w*0.4,d))
    for side in (-1,1):
        x,y=0.006*side,0.1
        while y<0.205:
            nx=np.clip(x+rr.uniform(-0.012,0.012),-0.022,0.022); ny=y+rr.uniform(0.008,0.015)
            seg(x,y,nx,ny,0.0011)
            if rr.random()<0.4:
                bx2=nx+rr.choice([-1,1])*rr.uniform(0.006,0.012); seg(nx,ny,bx2,ny+rr.uniform(0.004,0.01),0.0007)
            x,y=nx,ny
    bolt*=BLADE
    halo=ndimage.gaussian_filter(bolt,3.5)*2.5
    out=mix(out,np.broadcast_to(hx('#FFB020'),out.shape),np.clip(halo,0,1)*0.75*BLADE)
    out=mix(out,np.broadcast_to(hx('#FFE45A'),out.shape),bolt)
    out=mix(out,np.broadcast_to(hx('#FFFFF0'),out.shape),np.clip(bolt*1.6-0.9,0,1))
    out[INK]=out[INK]*0.4+hx('#0E0A06')*0.6
    return save('T_Skin_Storm_hp',out)

# ---------- 5. JADE DRAGON (новый) ----------
def jade():
    jd=[(0,'#04170F'),(0.22,'#0C4A34'),(0.55,'#23996A'),(0.85,'#7FE6B4'),(1,'#E6FFF2')]
    djd=[(0,'#03120C'),(0.25,'#0A3626'),(0.6,'#187A54'),(1,'#6AD8A6')]
    out=gmap({2:GOLD,6:GOLD,3:chrome('#8A6A20','#FFD860','#FFF8D0'),4:djd,5:djd,8:jd,7:[(0,'#0A3A1A'),(0.5,'#6AFF9A'),(1,'#F0FFF0')]},jd)
    t=tnorm(BLADE)
    base=ramp(t,jd)
    out=np.where(BLADE[...,None],base,out)
    # чешуя: ряды перекрывающихся полукругов (от острия к гарде), заливка тёмное→светлое, золотая фаска и тёмная линия
    dx,dy=0.014,0.011
    rows=int((0.23-0.085)/dy)+2
    for j in range(rows,-1,-1):
        cy=0.085+j*dy
        off=(j%2)*dx/2
        for i in range(-4,5):
            cx=i*dx+off
            r=dx*0.62
            d=np.hypot(BX-cx,(BY-cy))
            sc=(d<r)&(BY<cy+0.0005)&BLADE
            if not sc.any(): continue
            k=np.clip((cy-BY)/r,0,1)  # 0 у верхнего края чешуи -> 1 у нижнего
            fill=ramp(np.clip(0.85-k*0.6+0.25*t,0,1),jd)
            out=paint_shape(out,sc,fill,line=hx('#04170F'),bevel=hx('#FFD86A'),bevel_w=1.4,line_w=0.9)
    out[INK]=out[INK]*0.4+hx('#04170F')*0.6
    return save('T_Skin_Jade_hp',out)

which=sys.argv[1:] or ['nebula','quartz','wraith','storm','jade']
for w in which: globals()[w](); print('ok',w)
