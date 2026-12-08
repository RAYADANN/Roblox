import json,sys,math
from vis import height_at
m=json.load(open(sys.argv[1]+'.json')); W,H,obs=m['hx'],m['hz'],m['obs']
cov=[o for o in obs if o[4]>4 and o[5]!='ramp']
def dist(x,z,o):
    dx=max(o[0]-x,0,x-o[1]); dz=max(o[2]-z,0,z-o[3]); return math.hypot(dx,dz)
ds=[]
for x in range(-W+2,W,4):
  for z in range(-H+2,H,4):
    if height_at(obs,x,z)==0:
      d=min([dist(x,z,o) for o in cov]+[W-abs(x),H-abs(z)])  # perimeter wall counts as cover
      ds.append(d)
ds.sort(); n=len(ds)
print("cover-dist median %.0f p90 %.0f max %.0f"%(ds[n//2],ds[int(n*.9)],ds[-1]))
print("count mid/tall pieces",len([o for o in obs if o[5]=='mid']),len([o for o in obs if o[5]=='tall']),"low",len([o for o in obs if o[5]=='low']))
