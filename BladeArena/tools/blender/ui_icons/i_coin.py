import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
KNIFE=[(0,0.62),(0.12,0.36),(0.12,-0.02),(0.24,-0.02),(0.24,-0.12),(0.085,-0.12),(0.085,-0.44),(0.13,-0.5),(0.13,-0.58),(-0.13,-0.58),(-0.13,-0.5),(-0.085,-0.44),(-0.085,-0.12),(-0.24,-0.12),(-0.24,-0.02),(-0.12,-0.02),(-0.12,0.36)]
def build(root):
    rim=ramp_mat('rim',[(0,'#C24E00'),(0.5,'#EE7A06'),(1,'#FFA41C')],rough=0.3,coat=0.6)
    face=ramp_mat('face',[(0,'#FF9A0E'),(0.55,'#FFB81E'),(1,'#FFD84A')],rough=0.32,coat=0.6)
    emb=ramp_mat('emb',[(0,'#E86A00'),(1,'#FF9A12')],rough=0.25,coat=0.7)
    body=prim('cyl',root,rim,rot=(90,0,22.5),vertices=8,radius=1,depth=0.32)
    bevel(body,0.09,5)
    cut=prim('cyl',root,None,loc=(0,-0.2,0),rot=(90,0,22.5),vertices=8,radius=0.76,depth=0.16)
    boolean(body,cut)
    pl=prim('cyl',root,face,loc=(0,-0.05,0),rot=(90,0,22.5),vertices=8,radius=0.78,depth=0.16)
    bevel(pl,0.03,3)
    shape(root,emb,KNIFE,depth=0.035,bev=0.025,loc=(0,-0.17,0),scale=1.15,name='knife')
    return root
if __name__=='__main__':
    root=reset(); build(root); lights()
    
    frame_and_render(root,'/tmp/ic/out/coin_raw.png',rot=(12,0,-38))
