import math, json, sys
# obstacle: (x0,x1,z0,z1,h, kind)  h=top height above floor 0 ; kind in wall/tall/mid/low/ledge/ramp
def load(name):
    return json.load(open(f"/home/claude/zaprun/{name}.json"))
def build(m):
    W=m["hx"]; H=m["hz"]
    obs=m["obs"]
    return W,H,obs
def height_at(obs,x,z):
    h=0
    for o in obs:
        x0,x1,z0,z1,top=o[0],o[1],o[2],o[3],o[4]
        if x0<=x<x1 and z0<=z<z1:
            if o[5]=="ramp":
                # ramp: o[6]= axis 'x' or 'z', o[7]= high end coordinate
                ax,hi=o[6],o[7]
                if ax=="x": t=1-abs(x-hi)/abs(x1-x0)
                else: t=1-abs(z-hi)/abs(z1-z0)
                h=max(h,top*t)
            else: h=max(h,top)
    return h
def analyze(m, step=4, ndir=48):
    W,H,obs=build(m)
    # floor points at T0 not inside obstacles
    pts=[]; 
    x=-W+2
    while x<W:
        z=-H+2
        while z<H:
            if height_at(obs,x,z)==0: pts.append((x,z))
            z+=step
        x+=step
    tot=0;n=0;far=0;longest=0
    for (px,pz) in pts:
        for k in range(ndir):
            a=2*math.pi*k/ndir; dx=math.cos(a); dz=math.sin(a)
            d=0
            while True:
                d+=1
                qx=px+dx*d; qz=pz+dz*d
                if abs(qx)>=W or abs(qz)>=H: break
                hgt=height_at(obs,qx,qz)
                # line from eye 4.5 to torso 2.5 at distance; conservative: blocked if terrain > 4.0
                if hgt>4.0: break
            tot+=d;n+=1
            if d>64: far+=1
            longest=max(longest,d)
    area=4*W*H
    fp=sum((o[1]-o[0])*(o[3]-o[2]) for o in obs if o[5] not in("ramp",))
    blk=sum((o[1]-o[0])*(o[3]-o[2]) for o in obs if o[5] not in("ramp","low") and o[4]>4)
    return dict(avg=round(tot/n,1), far64=round(100*far/n,1), longest=longest, open_floor=round(100*(1-fp/area),1), blocking=round(100*blk/area,1))
def ascii(m):
    W,H,obs=build(m); lines=[]
    z=-H
    while z<H:
        row=""
        x=-W
        while x<W:
            ch="."
            pr={".":0,"/":1,":":2,"r":3,"+":3,"c":4,"C":4,"W":5,"T":5,"=":5,"#":6}
            for o in obs:
                if o[0]<x+4 and x<o[1] and o[2]<z+8 and z<o[3]:
                    c=o[8]
                    if pr.get(c,4)>=pr.get(ch,0): ch=c
            row+=ch; x+=4
        lines.append(f"{z:5d} "+row); z+=8
    return "\n".join(lines)
if __name__=="__main__":
    m=load(sys.argv[1]); print(ascii(m)); print(analyze(m))
