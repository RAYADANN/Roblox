import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
CHECK=[(-0.62,0.08),(-0.3,0.36),(-0.12,0.12),(0.42,0.72),(0.72,0.44),(-0.12,-0.48)]
def calendar(root):
    white=ramp_mat('w',[(0,'#C9CCD8'),(1,'#FFFFFF')],rough=0.35,coat=0.4)
    red=ramp_mat('r',[(0,'#D8283A'),(1,'#FF5A64')],rough=0.3,coat=0.6)
    grey=mat('g','#9AA0B0',rough=0.3,metal=0.6)
    green=ramp_mat('gr',[(0,'#2BA00E'),(1,'#7CF03A')],rough=0.25,coat=0.7)
    gridc=mat('gc','#D9DCE6',rough=0.4)
    rbox(root,white,(2.0,0.5,1.9),loc=(0,0,-0.1),r=0.2)
    rbox(root,red,(2.04,0.54,0.55),loc=(0,0,0.68),r=0.18)
    for x in (-0.5,0.5):
        prim('cyl',root,grey,loc=(x,-0.05,0.95),rot=(0,0,0),radius=0.1,depth=0.5,vertices=24)
        bevel(bpy.context.active_object,0.04,3)
    for i in range(3):
        for j in range(4):
            rbox(root,gridc,(0.3,0.05,0.22),loc=(-0.6+j*0.4 if j<4 else 0,-0.26,0.15-i*0.33),r=0.04)
    shape(root,green,CHECK,depth=0.12,bev=0.07,loc=(0.12,-0.5,-0.25),scale=1.05,name='chk')
    return (12,0,-18)
def clock(root):
    blue=ramp_mat('b',[(0,'#1E64D8'),(1,'#5AB0FF')],rough=0.28,coat=0.7)
    face=mat('f','#FFFFFF',rough=0.35,coat=0.3)
    dark=mat('d','#1C2030',rough=0.4)
    red=mat('r','#F03A4A',rough=0.3,coat=0.5)
    gold=mat('gold','#FFC83A',rough=0.25,metal=0.5,coat=0.5)
    b=prim('cyl',root,blue,rot=(90,0,0),radius=1,depth=0.55,vertices=64); bevel(b,0.14,5)
    f=prim('cyl',root,face,loc=(0,-0.25,0),rot=(90,0,0),radius=0.8,depth=0.1,vertices=64); bevel(f,0.03,3)
    for a in range(12):
        ang=math.radians(a*30)
        rbox(root,dark,(0.06,0.04,0.14 if a%3==0 else 0.08),loc=(0.66*math.sin(ang),-0.32,0.66*math.cos(ang)),rot=(0,math.degrees(ang),0),r=0.02)
    rbox(root,dark,(0.09,0.05,0.5),loc=(0.0,-0.36,0.2),r=0.04)
    rbox(root,red,(0.08,0.05,0.42),loc=(0.17,-0.38,-0.08),rot=(0,-130,0),r=0.035)
    prim('cyl',root,dark,loc=(0,-0.4,0),rot=(90,0,0),radius=0.09,depth=0.05,vertices=24)
    for sx in (-1,1):
        s=prim('sphere',root,gold,loc=(sx*0.62,0,0.92),segments=32,ring_count=16,radius=0.36); s.scale=(1,0.8,0.6); s.rotation_euler=(0,math.radians(sx*35),0)
        cut=prim('cube',root,None,loc=(sx*0.62-sx*0.18,0,0.92-0.32),rot=(0,sx*35,0),size=0.8); boolean(s,cut)
        l=prim('cyl',root,dark,loc=(sx*0.5,0,-1.0),rot=(0,sx*-30,0),radius=0.08,depth=0.35,vertices=16)
    rbox(root,gold,(0.2,0.2,0.28),loc=(0,0,1.08),r=0.06)
    return (8,0,-16)
BOLT=[(0.18,1.0),(-0.55,-0.05),(-0.05,-0.05),(-0.3,-1.0),(0.6,0.2),(0.08,0.2),(0.42,1.0)]
def lightning(root):
    y=ramp_mat('y',[(0,'#FF9A0A'),(0.5,'#FFC81E'),(1,'#FFE85A')],rough=0.25,coat=0.7)
    shape(root,y,BOLT,depth=0.16,bev=0.07,scale=1.0,name='bolt')
    return (0,22,-25)
def trophy(root):
    g=ramp_mat('g',[(0,'#D8860A'),(0.5,'#FFC22A'),(1,'#FFE27A')],rough=0.22,coat=0.7)
    gm=g; g.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=0.35
    base=mat('base','#8A4A1A',rough=0.35,coat=0.5)
    lathe(root,g,[(0,0.1),(0.55,0.15),(0.82,0.55),(0.92,1.15),(0.98,1.3),(0.9,1.3),(0.82,1.15),(0.6,0.6),(0.0,0.5)],loc=(0,0,0))
    lathe(root,g,[(0,-0.2),(0.12,-0.2),(0.14,0.15),(0,0.15)])
    lathe(root,base,[(0,-0.75),(0.7,-0.75),(0.72,-0.6),(0.55,-0.55),(0.5,-0.35),(0.3,-0.25),(0.0,-0.25)])
    for sx in (-1,1):
        t=prim('torus',root,g,loc=(sx*0.92,0,0.85),rot=(90,0,0),major_radius=0.32,minor_radius=0.08,major_segments=40,minor_segments=12)
        cut=prim('cube',root,None,loc=(-sx*0.5+sx*0.92,0,0.85),size=1.0); boolean(t,cut)
    star=mat('st','#FFF4C0',rough=0.2,coat=0.8)
    pts=[]
    for i in range(10):
        a=math.pi/2+i*math.pi/5; r=1 if i%2==0 else 0.45
        pts.append((r*math.cos(a),r*math.sin(a)))
    shape(root,star,pts,depth=0.03,bev=0.03,loc=(0,-0.83,0.85),scale=0.28,name='star')
    return (6,0,-15)
def skull(root):
    bone=ramp_mat('bone',[(0,'#C9BBA0'),(1,'#FFF8E8')],rough=0.4,coat=0.3)
    dark=mat('d','#24161C',rough=0.6,coat=0)
    c=prim('sphere',root,bone,loc=(0,0,0.2),segments=48,ring_count=24,radius=1.0); c.scale=(1,0.95,0.92); smooth(c)
    j=rbox(root,bone,(1.1,0.9,0.7),loc=(0,-0.15,-0.6),r=0.3)
    cs=[]
    for sx in (-1,1):
        e=prim('sphere',root,None,loc=(sx*0.38,-0.95,0.02),segments=32,ring_count=16,radius=0.3); e.scale=(1,1,1.1); cs.append(e)
    n=prim('cone',root,None,loc=(0,-0.98,-0.32),rot=(0,0,0),vertices=3,radius1=0.13,depth=0.3); n.rotation_euler=(math.radians(-90),0,0); cs.append(n)
    for k in cs: boolean(c,k); boolean(j,k) if False else None
    for sx in (-1,1):
        s=prim('sphere',root,dark,loc=(sx*0.38,-0.62,0.02),segments=24,ring_count=12,radius=0.28)
    for i in range(4):
        rbox(root,dark,(0.035,0.2,0.26),loc=(-0.3+i*0.2,-0.58,-0.72),r=0.012)
    return (6,0,-18)
def target(root):
    red=ramp_mat('r',[(0,'#D41A3A'),(1,'#FF4A6A')],rough=0.3,coat=0.6)
    wh=mat('w','#FFFFFF',rough=0.35,coat=0.5)
    pink=mat('p','#FF7A92',rough=0.3,coat=0.5)
    for i,(r,m) in enumerate([(1.0,red),(0.78,wh),(0.58,red),(0.38,wh),(0.2,red)]):
        o=prim('cyl',root,m,loc=(0,-i*0.06,0),rot=(90,0,0),radius=r,depth=0.3,vertices=64); bevel(o,0.05,4)
    return (8,0,-22)
def gamepad(root):
    body=ramp_mat('b',[(0,'#2A2E3E'),(1,'#5A6078')],rough=0.3,coat=0.6)
    dark=mat('d','#14161E',rough=0.4)
    mb=bpy.data.metaballs.new('mb'); mb.resolution=0.05; mb.render_resolution=0.03
    o=bpy.data.objects.new('pad',mb); bpy.context.scene.collection.objects.link(o); o.parent=root
    for x,z,r in [(-0.75,-0.1,0.62),(0.75,-0.1,0.62),(-0.3,0.15,0.6),(0.3,0.15,0.6),(-0.95,-0.55,0.5),(0.95,-0.55,0.5),(0,0.1,0.6)]:
        e=mb.elements.new(); e.co=(x,0,z); e.radius=r; e.type='BALL'
        e.stiffness=2.2
    mb.materials.append(body)
    o.scale=(1,0.55,0.85)
    # dpad
    w=mat('w','#E6E8F0',rough=0.35)
    rbox(root,w,(0.42,0.12,0.13),loc=(-0.62,-0.45,0.05),r=0.04); rbox(root,w,(0.13,0.12,0.42),loc=(-0.62,-0.45,0.05),r=0.04)
    for (x,z,c) in [(0.62,0.25,'#3AD06A'),(0.62,-0.15,'#FF4A5A'),(0.42,0.05,'#3A8AFF'),(0.82,0.05,'#FFD03A')]:
        s=prim('sphere',root,mat('b'+c,c,rough=0.2,coat=0.8),loc=(x,-0.43,z),segments=24,ring_count=12,radius=0.1); s.scale=(1,0.6,1)
    for x in (-0.25,0.25):
        c=prim('cyl',root,dark,loc=(x,-0.4,-0.32),rot=(90,0,0),radius=0.16,depth=0.12,vertices=32); bevel(c,0.04,3)
    return (14,0,-12)
def ticket(root):
    g=ramp_mat('g',[(0,'#F08A0A'),(0.5,'#FFC020'),(1,'#FFE070')],rough=0.25,coat=0.7,axis='Y')
    st=mat('st','#E46A06',rough=0.3,coat=0.6)
    W,H=1.0,0.6
    o=rbox(root,g,(2*W,0.22,2*H),r=0.12)
    for sx in (-1,1):
        c=prim('cyl',root,None,loc=(sx*W,0,0),rot=(90,0,0),radius=0.2,depth=1,vertices=32); boolean(o,c)
    pts=[]
    for i in range(10):
        a=math.pi/2+i*math.pi/5; r=1 if i%2==0 else 0.45
        pts.append((r*math.cos(a),r*math.sin(a)))
    shape(root,st,pts,depth=0.03,bev=0.025,loc=(0.15,-0.13,0),scale=0.36,name='star')
    for z in (-0.32,0.32):
        pass
    for i in range(5):
        rbox(root,st,(0.045,0.04,0.11),loc=(-0.48,-0.12,-0.36+i*0.18),r=0.015)
    return (14,-22,-20)
def shield(root):
    br=ramp_mat('b',[(0,'#A0501A'),(0.5,'#E08040'),(1,'#FFB27A')],rough=0.3,coat=0.6,axis='Y')
    br2=ramp_mat('b2',[(0,'#C86428'),(1,'#F59A58')],rough=0.25,coat=0.7,axis='Y')
    pts=[(0,1.0),(0.55,0.82),(0.92,0.9),(0.92,0.1),(0.6,-0.55),(0,-1.0),(-0.6,-0.55),(-0.92,0.1),(-0.92,0.9),(-0.55,0.82)]
    shape(root,br,pts,depth=0.18,bev=0.1,name='sh')
    shape(root,br2,[(0,0.45),(0.35,0),(0,-0.45),(-0.35,0)],depth=0.06,bev=0.05,loc=(0,-0.26,0),name='dm')
    return (8,0,-20)
def shop(root):
    wall=ramp_mat('w',[(0,'#B9C6DA'),(1,'#F4F8FF')],rough=0.35,coat=0.4)
    blue=mat('b','#3AA0F0',rough=0.2,coat=0.8)
    red=mat('r','#F0384A',rough=0.3,coat=0.5); wh=mat('wh','#FFFFFF',rough=0.35,coat=0.4)
    door=mat('d','#F0A040',rough=0.3,coat=0.5)
    yel=mat('y','#FFC83A',rough=0.3,coat=0.5)
    rbox(root,wall,(2.0,1.2,1.3),loc=(0,0,-0.4),r=0.1)
    rbox(root,blue,(0.75,0.1,0.55),loc=(-0.45,-0.6,-0.25),r=0.05)
    rbox(root,door,(0.55,0.1,0.85),loc=(0.48,-0.6,-0.6),r=0.05)
    n=7; w=2.3/n
    for i in range(n):
        m=red if i%2==0 else wh
        x=-1.15+w*(i+0.5)
        rbox(root,m,(w+0.01,1.2,0.45),loc=(x,-0.2,0.48),rot=(-22,0,0),r=0.05)
        s=prim('cyl',root,m,loc=(x,-0.82,0.22),rot=(0,90,0),radius=w/2,depth=0.1,vertices=24)
        s.rotation_euler=(math.radians(90),0,0)
        cut=prim('cube',root,None,loc=(x,-0.82,0.22+0.5),size=1.0); boolean(s,cut)
    rbox(root,yel,(0.8,0.2,0.3),loc=(0,0,0.95),r=0.08)
    return (10,0,-20)
def stadium(w,h,n=16):
    r=h/2; pts=[]
    for i in range(n+1):
        a=-math.pi/2+math.pi*i/n; pts.append((w/2-r+r*math.cos(a),r*math.sin(a)))
    for i in range(n+1):
        a=math.pi/2+math.pi*i/n; pts.append((-w/2+r+r*math.cos(a),r*math.sin(a)))
    return pts
def toggles(root):
    green=ramp_mat('g',[(0,'#36B014'),(1,'#7CF03A')],rough=0.25,coat=0.7)
    grey=ramp_mat('gr',[(0,'#5A6070'),(1,'#9AA2B4')],rough=0.3,coat=0.6)
    wh=ramp_mat('w',[(0,'#D6D9E2'),(1,'#FFFFFF')],rough=0.3,coat=0.5)
    for z,m,kx in [(0.5,green,0.5),(-0.55,grey,-0.5)]:
        shape(root,m,stadium(1.9,0.86),depth=0.14,bev=0.08,loc=(0,0,z),name='pill')
        s=prim('sphere',root,wh,loc=(kx,-0.25,z),segments=32,ring_count=16,radius=0.36); s.scale=(1,0.7,1)
    return (10,0,-22)
def gear(root):
    g=ramp_mat('g',[(0,'#6A7084'),(1,'#D4D8E4')],rough=0.25,coat=0.6)
    g.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=0.5
    b=prim('cyl',root,g,rot=(90,0,0),radius=0.78,depth=0.36,vertices=64)
    for i in range(8):
        a=i*45
        t=rbox(root,g,(0.36,0.36,0.4),loc=(0.85*math.sin(math.radians(a)),0,0.85*math.cos(math.radians(a))),rot=(0,a,0),r=0.06)
    h=prim('cyl',root,None,loc=(0,0,0),rot=(90,0,0),radius=0.32,depth=1,vertices=48); boolean(b,h)
    bevel(b,0.05,3)
    return (10,0,-22)
def friends(root):
    b=ramp_mat('b',[(0,'#2E6ADA'),(1,'#6AB0FF')],rough=0.28,coat=0.6)
    p=ramp_mat('p',[(0,'#7A3ADA'),(1,'#B88AFF')],rough=0.28,coat=0.6)
    for (x,y,m,s) in [(0.45,0.4,p,0.88),(-0.3,-0.2,b,1.0)]:
        h=prim('sphere',root,m,loc=(x,y,0.45*s),segments=32,ring_count=16,radius=0.42*s)
        bd=prim('sphere',root,m,loc=(x,y,-0.55*s),segments=32,ring_count=16,radius=0.7*s); bd.scale=(1,0.7,0.75)
        cut=prim('cube',root,None,loc=(x,y,-0.55*s-0.75),size=1.5); boolean(bd,cut)
    return (6,0,-10)
def speaker(root):
    wh=ramp_mat('w',[(0,'#BFC4D2'),(1,'#FFFFFF')],rough=0.3,coat=0.5)
    rbox(root,wh,(0.5,0.6,0.6),loc=(-0.6,0,0),r=0.08)
    c=prim('cone',root,wh,loc=(-0.15,0,0),rot=(0,90,0),vertices=48,radius1=0.75,radius2=0.25,depth=0.7); bevel(c,0.05,3)
    for i,r in enumerate([0.55,0.9]):
        t=prim('torus',root,wh,loc=(0.15,0,0),rot=(90,0,0),major_radius=r,minor_radius=0.08,major_segments=64,minor_segments=12)
        cut=prim('cube',root,None,loc=(0.15-1.0,0,0),size=2.0); boolean(t,cut)
        cut2=prim('cube',root,None,loc=(0.15+0.0,0,1.2+r*0.15),rot=(0,35,0),size=2.0); boolean(t,cut2)
        cut3=prim('cube',root,None,loc=(0.15+0.0,0,-1.2-r*0.15),rot=(0,-35,0),size=2.0); boolean(t,cut3)
    return (0,0,-25)
FL=[(0,1.0),(0.25,0.45),(0.48,0.62),(0.62,0.1),(0.55,-0.45),(0.25,-0.75),(0,-0.8),(-0.25,-0.75),(-0.55,-0.45),(-0.62,0.0),(-0.42,0.38),(-0.28,0.22)]
FLS=[False,True,False,True,True,True,True,True,True,True,False,True]
def fire(root):
    for i,(c,s,z,y) in enumerate([('#FF3A5A',1.0,0,0),('#FF8A1A',0.72,-0.16,-0.12),('#FFE04A',0.44,-0.32,-0.24)]):
        m=mat('f%d'%i,c,rough=0.3,coat=0.5,emit=0.35)
        shape(root,m,FL,depth=0.15,bev=0.08,loc=(0,y,z),scale=s,smooth_pts=FLS,name='fl%d'%i)
    return (5,0,-15)
def close_x(root):
    m=ramp_mat('x',[(0,'#E8204A'),(1,'#FF6A8A')],rough=0.28,coat=0.7)
    a=0.34; L=1.0
    pts=[(0,a),(L-a,L),(L,L-a),(a,0),(L,-(L-a)),(L-a,-L),(0,-a),(-(L-a),-L),(-L,-(L-a)),(-a,0),(-L,L-a),(-(L-a),L)]
    shape(root,m,pts,depth=0.16,bev=0.14,name='x')
    return (8,0,-15)
def lock(root):
    wh=ramp_mat('w',[(0,'#C8CCD8'),(1,'#FFFFFF')],rough=0.3,coat=0.5)
    rbox(root,wh,(1.3,0.5,1.0),loc=(0,0,-0.3),r=0.15)
    t=prim('torus',root,wh,loc=(0,0,0.25),rot=(90,0,0),major_radius=0.42,minor_radius=0.12,major_segments=48,minor_segments=16)
    cut=prim('cube',root,None,loc=(0,0,-0.6),size=1.6); boolean(t,cut)
    for sx in (-1,1): prim('cyl',root,wh,loc=(sx*0.42,0,0.15),radius=0.12,depth=0.3,vertices=24)
    d=mat('d','#22252F',rough=0.5)
    prim('cyl',root,d,loc=(0,-0.25,-0.22),rot=(90,0,0),radius=0.13,depth=0.05,vertices=24)
    rbox(root,d,(0.1,0.05,0.28),loc=(0,-0.26,-0.4),r=0.03)
    return (6,0,-12)
def crown(root):
    g=ramp_mat('g',[(0,'#E08A0A'),(0.5,'#FFC22A'),(1,'#FFE47A')],rough=0.22,coat=0.7)
    pts=[(-1,-0.6),(1,-0.6),(1,0.55),(0.5,0.05),(0,0.75),(-0.5,0.05),(-1,0.55)]
    shape(root,g,pts,depth=0.2,bev=0.08,name='cr')
    for x,z,c in [(0,-0.25,'#FF3A5A'),(-0.55,-0.25,'#3A8AFF'),(0.55,-0.25,'#3AD06A')]:
        s=prim('sphere',root,mat('j'+c,c,rough=0.15,coat=0.9),loc=(x,-0.3,z),segments=24,ring_count=12,radius=0.13)
    for x,z in [(-1,0.6),(0,0.8),(1,0.6)]:
        prim('sphere',root,g,loc=(x,0,z),segments=24,ring_count=12,radius=0.13)
    return (8,0,-12)
def knife(root):
    steel=ramp_mat('s',[(0,'#8A93A8'),(1,'#F0F4FA')],rough=0.2,coat=0.6,axis='Y')
    steel.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=0.6
    h=mat('h','#3A2A3A',rough=0.4,coat=0.3); gd=mat('gd','#FFC22A',rough=0.25,metal=0.5,coat=0.5)
    shape(root,steel,[(0,0.17),(1.3,0.22),(1.95,0.5),(1.6,-0.05),(1.2,-0.2),(0,-0.17)],depth=0.05,bev=0.035,smooth_pts=[False,True,False,True,True,False],name='bl')
    rbox(root,gd,(0.14,0.2,0.6),loc=(-0.05,0,0),r=0.05)
    rbox(root,h,(0.9,0.18,0.24),loc=(-0.55,0,0),r=0.1)
    prim('sphere',root,gd,loc=(-1.05,0,0),segments=24,ring_count=12,radius=0.15)
    return (5,-35,-15)
F={k:v for k,v in globals().items() if callable(v) and k in 'calendar clock lightning trophy skull target gamepad ticket shield shop toggles gear friends speaker fire close_x lock crown knife'.split()}
if __name__=='__main__':
    n=sys.argv[1]; root=reset(); rot=F[n](root); lights()
    frame_and_render(root,f'/tmp/ic/out/{n}_raw.png',rot=rot)
