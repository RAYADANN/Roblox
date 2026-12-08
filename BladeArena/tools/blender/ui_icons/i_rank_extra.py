import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
def ticket_ranked(root):
    red=ramp_mat('r',[(0,'#B0102A'),(0.5,'#F0304A'),(1,'#FF7A88')],rough=0.25,coat=0.7,axis='Y')
    blue=ramp_mat('b',[(0,'#1A4AC0'),(0.5,'#3A8AFF'),(1,'#9AD0FF')],rough=0.25,coat=0.7,axis='Y')
    wh=ramp_mat('w',[(0,'#D6DAE6'),(1,'#FFFFFF')],rough=0.25,coat=0.6,axis='Y')
    W,H=1.0,0.6
    o=rbox(root,red,(2*W*0.62,0.22,2*H),loc=(W*0.38,0,0),r=0.12)
    o2=rbox(root,blue,(2*W*0.40,0.22,2*H),loc=(-W*0.6,0,0),r=0.12)
    for sx,ob in ((1,o),(-1,o2)):
        c=prim('cyl',root,None,loc=(sx*W,0,0),rot=(90,0,0),radius=0.2,depth=1,vertices=32); boolean(ob,c)
    pts=[]
    for i in range(10):
        a=math.pi/2+i*math.pi/5; r=1 if i%2==0 else 0.45
        pts.append((r*math.cos(a),r*math.sin(a)))
    shape(root,wh,pts,depth=0.04,bev=0.03,loc=(0.25,-0.14,0),scale=0.42,name='star')
    return (14,-22,-20)
def play(root):
    g=ramp_mat('g',[(0,'#2BA00E'),(0.5,'#5AD420'),(1,'#A8F870')],rough=0.25,coat=0.7,axis='Y')
    pts=[(-0.7,0.95),(0.95,0.0),(-0.7,-0.95)]
    shape(root,g,pts,depth=0.26,bev=0.16,name='pl')
    return (8,0,-16)
F={'ticket_ranked':ticket_ranked,'play':play}
if __name__=='__main__':
    n=sys.argv[1]; root=reset(); rot=F[n](root); lights()
    frame_and_render(root,f'/tmp/ic/out/{n}_raw.png',rot=rot)
