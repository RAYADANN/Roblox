import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
# Иконки окна Settings (UI v4 этап 4, ui-settings 22.11). Тот же стиль, что i_misc.py.

def W(n='w'):
    return ramp_mat(n,[(0,'#BFC4D2'),(1,'#FFFFFF')],rough=0.3,coat=0.5)

def hud(root):
    frame=ramp_mat('fr',[(0,'#2A2E3A'),(1,'#4A5064')],rough=0.3,coat=0.6)
    scr=ramp_mat('sc',[(0,'#1E64D8'),(1,'#5AC8FF')],rough=0.2,coat=0.8,emit=0.15)
    grn=mat('g','#7CF03A',rough=0.25,coat=0.6,emit=0.3)
    red=mat('r','#FF3A5A',rough=0.25,coat=0.6,emit=0.3)
    yel=mat('y','#FFD03A',rough=0.25,coat=0.6,emit=0.3)
    wh=mat('wh','#FFFFFF',rough=0.3,emit=0.4)
    rbox(root,frame,(2.2,0.3,1.5),loc=(0,0,0.15),r=0.16)
    rbox(root,scr,(1.95,0.1,1.25),loc=(0,-0.15,0.15),r=0.08)
    rbox(root,frame,(0.3,0.25,0.5),loc=(0,0.05,-0.75),r=0.06)
    rbox(root,frame,(1.0,0.4,0.12),loc=(0,0.05,-1.0),r=0.05)
    rbox(root,grn,(0.7,0.05,0.12),loc=(-0.45,-0.22,-0.28),r=0.04)
    rbox(root,red,(0.28,0.05,0.16),loc=(0.62,-0.22,0.55),r=0.04)
    rbox(root,yel,(0.22,0.05,0.22),loc=(0.68,-0.22,-0.28),r=0.05)
    for x,z,sx,sz in [(0,0.38,0.05,0.16),(0,0.02,0.05,0.16),(-0.18,0.2,0.16,0.05),(0.18,0.2,0.16,0.05)]:
        rbox(root,wh,(sx,0.05,sz),loc=(x,-0.22,z),r=0.02)
    return (6,0,-16)

ARROW=[(0,-1.0),(0.85,0.0),(0.36,0.0),(0.36,1.0),(-0.36,1.0),(-0.36,0.0),(-0.85,0.0)]
def arrow(root):
    y=ramp_mat('y',[(0,'#FF9A0A'),(0.5,'#FFC81E'),(1,'#FFE85A')],rough=0.25,coat=0.7)
    shape(root,y,ARROW,depth=0.2,bev=0.09,name='ar')
    return (8,0,-15)

def music(root):
    p=ramp_mat('p',[(0,'#7A3ADA'),(1,'#C08AFF')],rough=0.25,coat=0.7)
    for x,z in [(-0.55,-0.55),(0.55,-0.35)]:
        h=prim('sphere',root,p,loc=(x,0,z),segments=32,ring_count=16,radius=0.36); h.scale=(1.25,0.8,0.9); h.rotation_euler=(0,math.radians(-20),0)
        rbox(root,p,(0.16,0.16,1.35),loc=(x+0.34,0,z+0.62),r=0.06)
    shape(root,p,[(-0.21,0.88),(0.89,1.08),(0.89,0.78),(-0.21,0.58)],depth=0.08,bev=0.06,loc=(0,0.08,0),name='beam')
    return (6,0,-14)

def mouse(root):
    wh=W()
    dk=mat('d','#2A2E3A',rough=0.4)
    bl=mat('b','#3AA8FF',rough=0.25,coat=0.6,emit=0.3)
    b=prim('sphere',root,wh,segments=48,ring_count=24,radius=1.0); b.scale=(0.68,0.5,1.0)
    rbox(root,dk,(0.04,0.2,0.75),loc=(0,-0.42,0.55),r=0.015)
    w=prim('cyl',root,bl,loc=(0,-0.42,0.52),rot=(0,90,0),radius=0.13,depth=0.12,vertices=32); bevel(w,0.03,3)
    return (12,0,-18)

def eye(root):
    wh=W()
    iris=ramp_mat('i',[(0,'#1E64D8'),(1,'#5AC8FF')],rough=0.2,coat=0.8)
    pup=mat('p','#14161C',rough=0.3,coat=0.8)
    pts=[(-1,0),(0,0.62),(1,0),(0,-0.62)]
    shape(root,wh,pts,depth=0.15,bev=0.08,smooth_pts=[False,True,False,True],name='e')
    prim('cyl',root,iris,loc=(0,-0.28,0),rot=(90,0,0),radius=0.42,depth=0.08,vertices=48)
    prim('cyl',root,pup,loc=(0,-0.34,0),rot=(90,0,0),radius=0.2,depth=0.06,vertices=32)
    prim('sphere',root,mat('h','#FFFFFF',emit=1.5),loc=(0.13,-0.4,0.14),segments=16,ring_count=8,radius=0.07)
    return (4,0,-10)

def globe(root):
    sea=ramp_mat('s',[(0,'#1E64D8'),(1,'#5AC8FF')],rough=0.25,coat=0.7)
    land=ramp_mat('l',[(0,'#2BA00E'),(1,'#7CF03A')],rough=0.3,coat=0.6)
    prim('sphere',root,sea,segments=48,ring_count=24,radius=1.0)
    for loc,sc in [((-0.35,-0.75,0.35),(0.45,0.25,0.38)),((0.42,-0.7,-0.25),(0.35,0.3,0.5)),((-0.1,-0.85,-0.55),(0.3,0.2,0.18))]:
        l=prim('sphere',root,land,loc=loc,segments=24,ring_count=12,radius=1.0); l.scale=sc
    t=prim('torus',root,mat('ring','#FFC83A',rough=0.25,metal=0.5,coat=0.5),rot=(90,0,25),major_radius=1.18,minor_radius=0.07,major_segments=64,minor_segments=12)
    return (10,0,-15)

CHECK=[(-0.62,0.08),(-0.3,0.36),(-0.12,0.12),(0.42,0.72),(0.72,0.44),(-0.12,-0.48)]
def check(root):
    wh=mat('w','#FFFFFF',rough=0.3,coat=0.5)
    shape(root,wh,CHECK,depth=0.12,bev=0.07,scale=1.15,name='chk')
    return (0,0,-8)

def sun(root):
    y=ramp_mat('y',[(0,'#FF9A0A'),(0.5,'#FFC81E'),(1,'#FFE85A')],rough=0.25,coat=0.7,emit=0.2)
    c=prim('cyl',root,y,rot=(90,0,0),radius=0.55,depth=0.3,vertices=48); bevel(c,0.12,4)
    for i in range(8):
        a=math.radians(i*45)
        rbox(root,y,(0.16,0.2,0.36),loc=(0.85*math.sin(a),0,0.85*math.cos(a)),rot=(0,i*45,0),r=0.07)
    return (6,0,-12)

def moon(root):
    m=ramp_mat('m',[(0,'#7A8AF0'),(1,'#E4E8FF')],rough=0.3,coat=0.6)
    s=prim('sphere',root,m,segments=48,ring_count=24,radius=1.0); s.scale=(1,0.45,1)
    cut=prim('sphere',root,None,loc=(0.55,0,0.3),segments=32,ring_count=16,radius=0.85); boolean(s,cut)
    st=mat('st','#FFF4C0',rough=0.2,coat=0.8,emit=1.0)
    star4(root,0.22,loc=(0.55,-0.4,0.55),name='s1')
    return (0,0,-10)

def sparkle(root):
    cols=['#FFE85A','#5AC8FF','#FF7AD0']
    for i,(x,z,s) in enumerate([(-0.2,-0.1,1.0),(0.7,0.65,0.5),(0.65,-0.7,0.38)]):
        m=ramp_mat('sp%d'%i,[(0,cols[i]),(1,'#FFFFFF')],rough=0.2,coat=0.8,emit=0.3)
        k=0.24
        pts=[(0,1),(k,k),(1,0),(k,-k),(0,-1),(-k,-k),(-1,0),(-k,k)]
        shape(root,m,pts,depth=0.12,bev=0.06,loc=(x,0,z),scale=s,name='sp%d'%i)
    return (6,0,-12)

def comet(root):
    c=ramp_mat('c',[(0,'#1E9AD8'),(1,'#8AF0FF')],rough=0.2,coat=0.8,emit=0.3)
    tail=ramp_mat('t',[(0,'#5AC8FF'),(1,'#FFFFFF')],rough=0.2,coat=0.6,emit=0.6,axis='X')
    prim('sphere',root,c,loc=(0.6,0,0.6),segments=32,ring_count=16,radius=0.42)
    shape(root,tail,[(0.6,1.0),(-1.0,-0.45),(-0.85,-0.6),(1.02,0.62),(0.62,0.2)],depth=0.1,bev=0.05,smooth_pts=[True,False,False,True,True],loc=(0,0.1,0),name='tl')
    return (6,0,-12)

def invert(root):
    b=ramp_mat('b',[(0,'#1E64D8'),(1,'#5AC8FF')],rough=0.25,coat=0.7)
    g=ramp_mat('g',[(0,'#2BA00E'),(1,'#7CF03A')],rough=0.25,coat=0.7)
    up=[(0,1.0),(0.6,0.35),(0.22,0.35),(0.22,-0.4),(-0.22,-0.4),(-0.22,0.35),(-0.6,0.35)]
    shape(root,b,up,depth=0.18,bev=0.07,loc=(-0.42,0,0.1),scale=0.95,name='u')
    dn=[(x,-y) for x,y in up]
    shape(root,g,dn,depth=0.18,bev=0.07,loc=(0.42,0,-0.1),scale=0.95,name='d')
    return (6,0,-12)

def phone(root):
    body=ramp_mat('b',[(0,'#2A2E3A'),(1,'#4A5064')],rough=0.3,coat=0.6)
    scr=ramp_mat('s',[(0,'#1E64D8'),(1,'#5AC8FF')],rough=0.2,coat=0.8,emit=0.15)
    rbox(root,body,(1.05,0.22,1.9),r=0.18)
    rbox(root,scr,(0.88,0.08,1.6),loc=(0,-0.1,0),r=0.08)
    t=prim('sphere',root,mat('w','#FFFFFF',rough=0.3,emit=0.6),loc=(0.1,-0.18,-0.15),segments=24,ring_count=12,radius=0.16); t.scale=(1,0.4,1)
    r=prim('torus',root,mat('w2','#FFFFFF',rough=0.3,emit=0.6),loc=(0.1,-0.17,-0.15),rot=(90,0,0),major_radius=0.32,minor_radius=0.035,major_segments=48,minor_segments=8)
    return (6,-12,-16)

F={k:v for k,v in globals().items() if callable(v) and k in 'hud arrow music mouse eye globe check sun moon sparkle comet invert phone'.split()}
if __name__=='__main__':
    n=sys.argv[1]; root=reset(); rot=F[n](root); lights()
    frame_and_render(root,f'/tmp/ic/out/{n}_raw.png',rot=rot)
