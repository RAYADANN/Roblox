# vfx-frostboo: маски ForceField (R = порядок проявления). numpy+PIL. Запуск: python gen_ff_masks.py <out_dir>
import sys, numpy as np
from PIL import Image
out = sys.argv[1] if len(sys.argv) > 1 else "."
rng=np.random.default_rng(3); N=256
yy,xx=np.mgrid[0:N,0:N]/N
def noise(sc,seed):
    r=np.random.default_rng(seed); g=r.random((sc+1,sc+1)); g[-1]=g[0]; g[:,-1]=g[:,0]
    x=xx*sc; y=yy*sc; x0=x.astype(int); y0=y.astype(int); fx=x-x0; fy=y-y0
    fx=fx*fx*(3-2*fx); fy=fy*fy*(3-2*fy)
    a=g[y0,x0]; b=g[y0,x0+1]; c=g[y0+1,x0]; d=g[y0+1,x0+1]
    return a*(1-fx)*(1-fy)+b*fx*(1-fy)+c*(1-fx)*fy+d*fx*fy
pts=rng.random((40,2)); d1=np.full((N,N),9.); d2=np.full((N,N),9.)
for px,py in pts:
  for ox in (-1,0,1):
    for oy in (-1,0,1):
      d=np.hypot(xx-px-ox,yy-py-oy); m=d<d1; d2=np.where(m,d1,np.minimum(d2,d)); d1=np.where(m,d,d1)
edge=np.clip(1-(d2-d1)/0.035,0,1)
n=noise(8,1)*0.6+noise(16,2)*0.4
frost=np.clip(0.15+0.25*n+0.75*edge**1.5,0,1)
Image.fromarray((np.stack([frost,frost*0.8,frost*0.8],-1)*255).astype(np.uint8)).save(out+"/ff_frost.png")
w=np.sin((yy*3+0.12*np.sin(xx*2*np.pi*2)+0.35*noise(4,5))*2*np.pi)*0.5+0.5
g=np.clip(0.1+0.7*w**2+0.3*noise(12,6),0,1)
Image.fromarray((np.stack([g,g*0.8,g*0.8],-1)*255).astype(np.uint8)).save(out+"/ff_ghost.png")
