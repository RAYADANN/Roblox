import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
# ui-freeskin 01.12: иконки окна FREE EPIC SKIN (лайк, звезда избранного). Группа — уже есть ic_friends.
def thumbsup(root):
    b=ramp_mat('b',[(0,'#1E5AD0'),(0.6,'#3E8CF8'),(1,'#7EC0FF')],rough=0.26,coat=0.7)
    cuff=ramp_mat('c',[(0,'#123E9A'),(1,'#2A6AD8')],rough=0.3,coat=0.6)
    rbox(root,b,(0.95,0.55,1.05),loc=(0.12,0,-0.22),r=0.24)
    for i,z in enumerate([0.16,-0.12,-0.40,-0.66]):
        w=0.62 if i<3 else 0.52
        rbox(root,b,(w,0.5,0.3),loc=(0.42+(0.02 if i==0 else 0),-0.03,z),r=0.14)
    t=rbox(root,b,(0.36,0.5,0.9),loc=(-0.12,0,0.62),rot=(0,-12,0),r=0.17)
    rbox(root,cuff,(0.42,0.66,1.25),loc=(-0.66,0,-0.24),r=0.12)
    return (6,0,-14)
def star(root):
    w=ramp_mat('w',[(0,'#D6DAE6'),(1,'#FFFFFF')],rough=0.3,coat=0.6)
    pts=[]
    for i in range(10):
        a=math.pi/2+i*math.pi/5; r=1 if i%2==0 else 0.47
        pts.append((r*math.cos(a),r*math.sin(a)))
    shape(root,w,pts,depth=0.16,bev=0.09,name='st')
    return (5,0,-6)
F={'thumbsup':thumbsup,'star':star}
if __name__=='__main__':
    n=sys.argv[-1]; root=reset(); rot=F[n](root); lights()
    frame_and_render(root,f'/tmp/ic/out/{n}_raw.png',rot=rot)
