import math, matplotlib
matplotlib.use('Agg'); import matplotlib.pyplot as plt
def cp(t,f):
    if f<=t[0][0]: return t[0][1]
    for i in range(len(t)-1):
        a,b=t[i],t[i+1]
        if f<=b[0]:
            u=(f-a[0])/(b[0]-a[0]); u=u*u*(3-2*u); return a[1]+(b[1]-a[1])*u
    return t[-1][1]
SLOPE=[(0,1),(0.025,2),(0.05,8),(0.15,9),(0.2,13),(0.38,15),(0.45,17),(0.66,17),(0.72,19),(0.8,22),(0.86,22),(0.9,18),(0.92,15),(0.935,15),(0.945,24),(0.97,24),(1.0,4),(1.02,0),(2,0)]
HEAD=[(0,0),(0.05,0),(0.1,18),(0.15,8),(0.22,-12),(0.3,-22),(0.36,-5),(0.42,0),(0.48,8),(0.62,8),(0.7,0),(0.76,-20),(0.82,5),(0.88,22),(0.92,8),(0.95,8),(1.0,0),(2,0)]
HALF=[(0,60),(0.03,60),(0.13,58),(0.17,52),(0.40,50),(0.42,46),(0.69,46),(0.72,48),(0.95,46),(0.985,60),(1.1,64)]
OFF=[(0,0),(0.42,0),(0.47,94),(0.64,94),(0.69,0),(2,0)]
LEN,N=4500,4620
raw={0:(0,0,0)};x=y=z=0
for s in range(1,N+1):
    f=(s-0.5)/LEN;h=math.radians(cp(HEAD,f));a=math.radians(cp(SLOPE,f))
    x+=math.sin(h);z+=math.cos(h);y-=math.tan(a);raw[s]=(x,y,z)
for s in range(1,221): raw[-s]=(0,0,-s)
e=raw[N]
P={s:(r[0]-e[0], r[1]-e[1]+1, -(r[2]-e[2])+120) for s,r in raw.items()}
def frame(s):
    a=P[max(-220,s-2)];b=P[min(N,s+2)]
    dx,dz=b[0]-a[0],b[2]-a[2];l=math.hypot(dx,dz);dx/=l;dz/=l
    # r = d x Y = (-dz? ) : d=(dx,dy,dz); d×(0,1,0) = (-dz, 0, dx)
    return (-dz,dx)
def at(s,xo):
    s=int(round(s));r=frame(s);p=P[s];return p[0]+r[0]*xo,p[2]+r[1]*xo
lw=lambda s:cp(HALF,s/LEN); off=lambda s:cp(OFF,s/LEN); rw=lambda s:max(lw(s),off(s)+20)
fig,ax=plt.subplots(figsize=(9,16))
ss=list(range(-220,N,5))
L1=[at(s,-lw(s)) for s in ss]; R1=[at(s,rw(s)) for s in ss]
poly=L1+R1[::-1]
ax.fill([p[0] for p in poly],[p[1] for p in poly],color='#eef4fb',ec='#9fb7d0',lw=1)
isl=[s for s in ss if off(s)-20-lw(s)>13]
if isl:
    A=[at(s,lw(s)) for s in isl]; B=[at(s,off(s)-20) for s in isl]
    q=A+B[::-1]; ax.fill([p[0] for p in q],[p[1] for p in q],color='#cfe0c9',ec='#6c8f66')
ice=[s for s in ss if 0.535*LEN<s<0.575*LEN]
q=[at(s,off(s)-18) for s in ice]+[at(s,off(s)+18) for s in ice][::-1]; ax.fill([p[0] for p in q],[p[1] for p in q],color='#a8ddf5')
C=[at(s,0) for s in ss]; ax.plot([p[0] for p in C],[p[1] for p in C],'--',color='#8090a0',lw=0.8)
R=[at(s,off(s)) for s in ss if off(s)>1]; ax.plot([p[0] for p in R],[p[1] for p in R],':',color='#ff8c1a',lw=1.2)
# sections
for fr,lab in [(0,'0%'),(0.15,'15%'),(0.40,'40%'),(0.70,'70%'),(1.0,'100%')]:
    s=fr*LEN; a=at(s,-lw(s)-10); b=at(s,rw(s)+10); ax.plot([a[0],b[0]],[a[1],b[1]],color='#c04040',lw=1)
    ax.text(b[0]+8,b[1],f"{lab}  y={P[int(s)][1]:.0f}",fontsize=8,va='center',color='#c04040')
def mark(fr,xo,txt,col,m='o',ms=6):
    s=fr*LEN;p=at(s,xo);ax.plot(p[0],p[1],m,color=col,ms=ms);ax.annotate(txt,p,xytext=(p[0]-150 if xo<=0 else p[0]+25,p[1]),fontsize=7,va='center',arrowprops=dict(arrowstyle='-',color='#999',lw=0.5))
mark(30/LEN,0,'StartGate (s=30)','#2f8cff','s',8)
mark(4455/LEN,0,'Finish (s=4455)','#2f8cff','s',8)
for g in (0.19,0.27,0.345,0.50): mark(g,0,'Bump x4-5','#7a8aa0','^')
for g,xo in ((0.30,0),(0.49,94),(0.60,94),(0.925,0)): mark(g,xo,'Booster','#ff8c1a','>')
for g,xo,t in ((0.585,-8,'Ramp1 main (h5)'),(0.625,94,'Ramp2 risky (h5)'),(0.937,0,'Ramp3 FINAL (h8)')): mark(g,xo,t,'#1a5fd0','D',7)
mark(0.555,94,'Ice','#4fb0e0','h')
mark(0.55,94,'Pickups x~40','#5fd3ff','*')
mark(0.81,0,'Obstacles x20 + Soft','#2f6b3a','x',8)
mark(0.27,0,'trees at edges','#2f6b3a','x')
# lobby
ax.add_patch(plt.Rectangle((-120,-112),240,232,fc='#f4f0e6',ec='#a09080'))
for name,(cx,cz),c in [('Lift1',(-62,78),'#ff8c1a'),('Lift2 (lock)',(-92,30),'#999'),('Lift3 (lock)',(-92,-14),'#999'),('BoardShop',(66,62),'#2f8cff'),('RobuxShop',(90,10),'#ff8c1a'),('LeaderBoard',(60,-40),'#2f8cff'),('Daily',(-50,-70),'#2f8cff'),('Spawn',(0,-55),'#2f8cff')]:
    ax.plot(cx,cz,'s',color=c,ms=5); ax.text(cx+5,cz+5,name,fontsize=6)
ax.text(-115,-140,'LOBBY',fontsize=10,weight='bold')
ax.text(-200,4950,'вверх: место под Zone2/Zone3',fontsize=8,color='#666')
ax.set_aspect('equal'); ax.set_title('Snowboard — Zone1 «Bunny Slope», вид сверху (X — восток, Z — вверх по склону)',fontsize=9)
ax.set_xlabel('X, studs'); ax.set_ylabel('Z, studs'); ax.grid(alpha=0.2)
plt.tight_layout(); plt.savefig('zone1_topdown.png',dpi=110)
# profile
fig,ax=plt.subplots(figsize=(10,3.2))
sp=list(range(-220,N,10)); ax.plot(sp,[P[s][1] for s in sp],color='#2f6b8a')
for fr in (0.15,0.4,0.7,1.0): ax.axvline(fr*LEN,color='#c04040',lw=0.6)
ax2=ax.twinx(); ax2.plot(sp,[cp(SLOPE,s/LEN) for s in sp],color='#ff8c1a',lw=0.8); ax2.set_ylabel('уклон, °',color='#ff8c1a')
ax.set_xlabel('s, studs по центру'); ax.set_ylabel('высота Y'); ax.set_title('Профиль и уклон Zone1'); plt.tight_layout(); plt.savefig('zone1_profile.png',dpi=100)
print(P[30][1],P[4455][1], P[30], P[4455])
