import json,sys,math
from vis import height_at
m=json.load(open(sys.argv[1]+'.json')); W,H,obs=m['hx'],m['hz'],m['obs']
def ray(px,pz,tx,tz):
    L=math.hypot(tx-px,tz-pz); dx=(tx-px)/L; dz=(tz-pz)/L; d=0
    while d<L:
        d+=0.5
        h=height_at(obs,px+dx*d,pz+dz*d)
        if h>4: return round(d)
    return round(L)
best=[]
for px in range(-W+2,W,4):
  for pz in range(-H+2,H,4):
    if height_at(obs,px,pz)!=0: continue
    for k in range(72):
        a=2*math.pi*k/72; dx=math.cos(a); dz=math.sin(a); d=0
        while True:
            d+=1; qx=px+dx*d; qz=pz+dz*d
            if abs(qx)>=W or abs(qz)>=H or height_at(obs,qx,qz)>4: break
        best.append((d,px,pz,k*5))
best.sort(reverse=True); print(best[:8])
for spec in sys.argv[2:]:
    a,b,c,d=map(float,spec.split(',')); print(spec, ray(a,b,c,d), round(math.hypot(c-a,d-b)))
