import json,sys,math
from vis import height_at
m=json.load(open(sys.argv[1]+'.json')); W,H,obs=m['hx'],m['hz'],m['obs']
sp=json.loads(sys.argv[2])
def los(a,b,y0=0,y1=0):
    L=math.hypot(b[0]-a[0],b[1]-a[1]); 
    if L<1: return True
    dx=(b[0]-a[0])/L; dz=(b[1]-a[1])/L; d=1
    while d<L-1:
        y=(y0+4.5)+((y1+2.5)-(y0+4.5))*d/L
        if height_at(obs,a[0]+dx*d,a[1]+dz*d)>y: return False
        d+=0.5
    return True
pts=[(x,z) for x in range(-W+2,W,4) for z in range(-H+2,H,4) if height_at(obs,x,z)==0]
for i,s in enumerate(sp):
    vis=[j+1 for j,t in enumerate(sp) if j!=i and los(s[:2],t[:2],s[2],t[2])]
    exp=sum(1 for p in pts if los(p,s[:2],0,s[2]))/len(pts)
    near=min(math.hypot(s[0]-t[0],s[1]-t[1]) for j,t in enumerate(sp) if j!=i)
    print(i+1,s,"sees",vis,"exposed %.0f%%"%(100*exp),"nearest %.0f"%near)
