import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT='/mnt/user-data/outputs/m5/tex/'
rng=np.random.default_rng(7)
N=1024
def noise(scale, amp, seed):
    r=np.random.default_rng(seed)
    small=r.random((N//scale+1,N//scale+1))
    im=Image.fromarray((small*255).astype(np.uint8)).resize((N,N),Image.BICUBIC)
    a=np.asarray(im,dtype=np.float32)/255-0.5
    return a*amp
def tileable_noise(scale,amp,seed):
    # make tileable by wrapping small grid
    r=np.random.default_rng(seed)
    k=N//scale
    small=r.random((k,k))
    small=np.pad(small,((0,1),(0,1)),mode='wrap')
    im=Image.fromarray((small*255).astype(np.uint8)).resize((N+scale,N+scale),Image.BICUBIC)
    a=np.asarray(im,dtype=np.float32)[:N,:N]/255-0.5
    return a*amp
def save(a,name):
    a=np.clip(a,0,1)
    Image.fromarray((a*255).astype(np.uint8)).convert('RGB').save(OUT+name)
def plus(d,cx,cy,arm,th,val):
    d.rectangle([cx-arm,cy-th,cx+arm,cy+th],fill=val)
    d.rectangle([cx-th,cy-arm,cx+th,cy+arm],fill=val)
def wrapdraw(fn):
    # draw on 3x canvas to wrap features crossing edges
    big=Image.new('L',(N*3,N*3),0); d=ImageDraw.Draw(big)
    for ox in (0,N,2*N):
        for oy in (0,N,2*N):
            fn(d,ox,oy)
    return np.asarray(big.crop((N,N,2*N,2*N)),dtype=np.float32)/255

# ---------- 1. ProtoPanel: 4x4 panels per tile (tile = 16 studs, panel = 4 studs = 256 px), RA wall look
P=256
base=np.full((N,N),0.86,np.float32)
# per-panel value variation
for i in range(4):
    for j in range(4):
        base[j*P:(j+1)*P,i*P:(i+1)*P]+=rng.uniform(-0.025,0.025)
base+=tileable_noise(64,0.03,1)+tileable_noise(8,0.02,2)
# bevel: light top/left edge, dark bottom/right edge of each panel
bev=np.zeros((N,N),np.float32)
for k in range(4):
    s=k*P
    bev[s+3:s+9,:]+=0.05; bev[:,s+3:s+9]+=0.04
    bev[s+P-9:s+P-3,:]-=0.06; bev[:,s+P-9:s+P-3]-=0.05
base+=bev
# grout lines
grout=wrapdraw(lambda d,ox,oy:[d.rectangle([ox+k*P-3,oy,ox+k*P+3,oy+N],fill=255) or d.rectangle([ox,oy+k*P-3,ox+N,oy+k*P+3],fill=255) for k in range(5)])
grout=np.asarray(Image.fromarray((grout*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)),np.float32)/255
base=base*(1-0.28*grout)
# plus markers at intersections (darker), with tiny square bolts
pl=wrapdraw(lambda d,ox,oy:[plus(d,ox+i*P,oy+j*P,34,7,255) for i in range(5) for j in range(5)])
pl=np.asarray(Image.fromarray((pl*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.0)),np.float32)/255
base=base*(1-0.30*pl)
bolt=wrapdraw(lambda d,ox,oy:[d.rectangle([ox+i*P-11,oy+j*P-11,ox+i*P+11,oy+j*P+11],fill=255) for i in range(5) for j in range(5)])
base=base*(1-0.12*bolt)
save(base,'ProtoPanel.png')

# ---------- 2. ProtoFloor: tile=16 studs, 8-stud slabs (512 px), faint seams, small crosses, speckle (RA asphalt)
S=512
f=np.full((N,N),0.80,np.float32)
f+=tileable_noise(128,0.05,3)+tileable_noise(16,0.03,4)
f+=(np.random.default_rng(5).random((N,N)).astype(np.float32)-0.5)*0.05
sp=np.random.default_rng(6).random((N,N))
f[sp>0.9985]-=0.25  # dark speckles
for i in range(2):
    for j in range(2):
        f[j*S:(j+1)*S,i*S:(i+1)*S]+=rng.uniform(-0.02,0.02)
g=wrapdraw(lambda d,ox,oy:[d.rectangle([ox+k*S-2,oy,ox+k*S+2,oy+N],fill=255) or d.rectangle([ox,oy+k*S-2,ox+N,oy+k*S+2],fill=255) for k in range(3)])
f=f*(1-0.18*g)
pl=wrapdraw(lambda d,ox,oy:[plus(d,ox+i*S,oy+j*S,26,5,255) for i in range(3) for j in range(3)])
f=f*(1-0.22*pl)
# small 2-stud ticks along seams (ruler marks)
tk=wrapdraw(lambda d,ox,oy:[d.rectangle([ox+i*S+t*64-2,oy+j*S-10,ox+i*S+t*64+2,oy+j*S+10],fill=255) or d.rectangle([ox+i*S-10,oy+j*S+t*64-2,ox+i*S+10,oy+j*S+t*64+2],fill=255) for i in range(3) for j in range(3) for t in range(1,8)])
f=f*(1-0.12*tk)
f=np.asarray(Image.fromarray((np.clip(f,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)),np.float32)/255
save(f,'ProtoFloor.png')

# ---------- 3. ProtoGrid (Unity-prototype): tile = 8 studs; minor 1 stud (128px), major 4 studs (512px), crosses at major
M=128
q=np.full((N,N),0.90,np.float32)+tileable_noise(64,0.025,8)
# checker of 4x4-stud squares, very subtle
for i in range(2):
    for j in range(2):
        if (i+j)%2==0: q[j*512:(j+1)*512,i*512:(i+1)*512]-=0.035
mn=wrapdraw(lambda d,ox,oy:[d.rectangle([ox+k*M-1,oy,ox+k*M+1,oy+N],fill=255) or d.rectangle([ox,oy+k*M-1,ox+N,oy+k*M+1],fill=255) for k in range(9)])
q=q*(1-0.13*mn)
mj=wrapdraw(lambda d,ox,oy:[d.rectangle([ox+k*512-4,oy,ox+k*512+4,oy+N],fill=255) or d.rectangle([ox,oy+k*512-4,ox+N,oy+k*512+4],fill=255) for k in range(3)])
q=q*(1-0.30*mj)
pl=wrapdraw(lambda d,ox,oy:[plus(d,ox+i*512,oy+j*512,40,9,255) for i in range(3) for j in range(3)])
q=q*(1-0.25*pl)
q=np.asarray(Image.fromarray((np.clip(q,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)),np.float32)/255
save(q,'ProtoGrid.png')

# ---------- 4. Hazard stripes (baked colour, not tinted) 1024 = 8 studs
im=Image.new('RGB',(N,N),(245,190,30)); d=ImageDraw.Draw(im)
w=128
for k in range(-N//w*2,N//w*2+2):
    x=k*w*2
    d.polygon([(x,0),(x+w,0),(x+w+N,N),(x+N,N)],fill=(40,40,46))
a=np.asarray(im,np.float32)/255
a*= (1+tileable_noise(32,0.06,9))[...,None]
save(a,'Hazard.png')
print('ok')
