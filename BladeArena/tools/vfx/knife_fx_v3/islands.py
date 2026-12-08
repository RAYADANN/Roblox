import numpy as np
from scipy import ndimage
from PIL import Image
im=np.load('orig.npy'); m=np.load('maps.npz'); cov=m['cov']; pos=m['pos']
lbl,n=ndimage.label(cov)
print('islands',n)
R=1024
mx=im.max(-1); mn=im.min(-1)
grp=np.zeros(n+1,np.uint8)
info=[]
for i,sl in enumerate(ndimage.find_objects(lbl),1):
    mk=lbl[sl]==i
    px=im[sl][mk]
    if len(px)<4: grp[i]=0; continue
    # ignore very dark ink
    v=px.max(1); good=px[v>0.18]
    if len(good)<3: grp[i]=1; continue
    c=np.median(good,0); r,g,b=c; M=c.max(); s=(M-c.min())/max(M,1e-4)
    d=max(M-c.min(),1e-5)
    h=(((g-b)/d)%6 if M==r else ((b-r)/d+2 if M==g else (r-g)/d+4))/6
    if s<0.22 and M>0.6: k=3 if b>=r else 8
    elif M<0.35: k=5
    elif 0.52<h<0.75: k=4
    elif 0.42<h<=0.52: k=7
    elif 0.09<h<0.2: k=2
    elif h<=0.09 or h>0.9: k=6
    else: k=8
    grp[i]=k
G=grp[lbl]; G[~cov]=0
np.save('grp.npy',G); np.save('isl.npy',lbl)
pal=np.array([[0,0,0],[255,0,255],[255,220,0],[255,255,255],[40,90,255],[10,20,80],[150,80,20],[0,255,255],[255,200,170]],np.uint8)
Image.fromarray(pal[G]).save('/tmp/grp.png')
