import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
# Звезда уровня (зубчатая, как RA) и значки устройства. Запуск: i_level.py star_<white|green|blue|purple|orange> | dev_pc | dev_phone
PAL={'white':('#8E98B0','#D8DEEC','#F2F5FC'),'green':('#12780A','#3CC21E','#6EE038'),
     'blue':('#0E3FB8','#2A82F0','#4AA6FF'),'purple':('#40109A','#7C3CE0','#9A5CFF'),
     'orange':('#C04A00','#FF8A0E','#FFB020')}
def star(root,name):
    lo,hi,top=PAL[name]
    m=ramp_mat('s',[(0,lo),(0.6,hi),(1,top)],rough=0.28,coat=0.7,scale=1.0)
    n=12; pts=[]
    for i in range(n*2):
        a=math.pi/2+i*math.pi/n; r=1.0 if i%2==0 else 0.76
        pts.append((r*math.cos(a),r*math.sin(a)))
    shape(root,m,pts,depth=0.22,bev=0.09,scale=1.0,name='star')
    # внутренний диск-выпуклость
    d=prim('cyl',root,ramp_mat('d',[(0,lo),(1,hi)],rough=0.3,coat=0.6),loc=(0,-0.2,0),rot=(90,0,0),radius=0.58,depth=0.1,vertices=48)
    bevel(d,0.05,3)
    return (0,0,0)
def dev_pc(root):
    body=ramp_mat('b',[(0,'#7C8499'),(1,'#E8ECF6')],rough=0.3,coat=0.6)
    scr=mat('s','#2AA8FF',rough=0.2,coat=0.8,emit=1.2)
    dark=mat('d','#262A38',rough=0.4)
    rbox(root,body,(2.0,0.28,1.4),loc=(0,0,0.25),r=0.12)
    rbox(root,scr,(1.7,0.05,1.1),loc=(0,-0.15,0.27),r=0.05)
    rbox(root,body,(0.3,0.2,0.5),loc=(0,0.02,-0.65),r=0.06)
    rbox(root,body,(1.0,0.5,0.14),loc=(0,0,-0.95),r=0.06)
    return (6,0,-14)
def dev_phone(root):
    body=ramp_mat('b',[(0,'#3A4056'),(1,'#7C8499')],rough=0.3,coat=0.6)
    scr=mat('s','#3AE08A',rough=0.2,coat=0.8,emit=1.2)
    dark=mat('d','#12141C',rough=0.4)
    rbox(root,body,(1.0,0.2,1.9),loc=(0,0,0),r=0.17)
    rbox(root,scr,(0.8,0.04,1.5),loc=(0,-0.11,0.04),r=0.05)
    rbox(root,dark,(0.28,0.05,0.07),loc=(0,-0.13,0.82),r=0.03)
    prim('cyl',root,dark,loc=(0,-0.12,-0.83),rot=(90,0,0),radius=0.07,depth=0.04,vertices=24)
    return (6,0,-16)
if __name__=='__main__':
    n=sys.argv[1]; root=reset()
    rot=star(root,n.split('_')[1]) if n.startswith('star') else {'dev_pc':dev_pc,'dev_phone':dev_phone}[n](root)
    lights(); frame_and_render(root,f'/tmp/ic/out/{n}_raw.png',rot=rot)
