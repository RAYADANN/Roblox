import numpy as np
from PIL import Image
R=1024
im=np.asarray(Image.open('/mnt/user-data/uploads/Roblox/BladeArena/assets/models/knife_v3/T_Knife_A_v3_COLOR.png').convert('RGB').resize((R,R),Image.LANCZOS)).astype(np.float32)/255
m=np.load('maps.npz'); cov=m['cov']
import colorsys
mx=im.max(-1); mn=im.min(-1); v=mx; s=np.where(mx>1e-4,(mx-mn)/np.maximum(mx,1e-4),0)
r,g,b=im[...,0],im[...,1],im[...,2]
h=np.zeros_like(v)
d=np.maximum(mx-mn,1e-5)
h=np.where(mx==r,((g-b)/d)%6,np.where(mx==g,(b-r)/d+2,(r-g)/d+4))/6
lab=np.zeros((R,R),np.uint8)  # 0 bg
# 1 ink, 2 gold/yellow, 3 silver/white, 4 blue, 5 navy, 6 brass/brown, 7 cyan-light, 8 cream
lab[cov]=8
lab[cov&(s<0.25)&(v>0.55)&(b>=r-0.02)]=3
lab[cov&(s<0.35)&(v>0.55)&(r>b+0.02)]=8
lab[cov&(h>0.10)&(h<0.18)&(s>=0.35)&(v>0.5)]=2
lab[cov&(h>=0.0)&(h<=0.10)&(s>=0.35)]=6
lab[cov&(h>0.52)&(h<0.72)&(s>=0.35)&(v>0.45)]=4
lab[cov&(h>0.45)&(h<=0.55)&(s>=0.2)&(v>0.45)]=7
lab[cov&(v<=0.45)&(b>r)]=5
lab[cov&(v<0.13)]=1
np.save('lab.npy',lab); np.save('orig.npy',im)
pal=np.array([[0,0,0],[255,0,255],[255,220,0],[255,255,255],[40,90,255],[10,20,80],[150,80,20],[0,255,255],[255,200,170]],np.uint8)
Image.fromarray(pal[lab]).save('/tmp/lab.png')
for i in range(9): print(i,(lab==i).mean())
