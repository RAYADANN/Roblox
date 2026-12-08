# Иконки магазина/кейсов (ui-shop, этап 5): gift, gem_pile, gem_chest, check, petal, crystal. Стиль = i_misc.
import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
import i_gem
def gem_at(root,loc,rot,s):
    i_gem.build(root)
    o=[x for x in bpy.context.scene.objects if x.name.startswith('gem')][-1]
    o.name='g%d'%len(bpy.context.scene.objects)
    o.location=loc; o.rotation_euler=[math.radians(a) for a in rot]; o.scale=(s,s,s)
    return o
def gift(root):
    box=ramp_mat('b',[(0,'#1F6FE0'),(1,'#5AB4FF')],rough=0.3,coat=0.6)
    rib=ramp_mat('r',[(0,'#E8E8F0'),(1,'#FFFFFF')],rough=0.25,coat=0.6)
    rbox(root,box,(1.7,1.5,1.3),loc=(0,0,-0.35),r=0.12)
    rbox(root,box,(1.95,1.7,0.42),loc=(0,0,0.45),r=0.1)
    rbox(root,rib,(0.36,1.74,1.75),loc=(0,0,0.0),r=0.06)
    rbox(root,rib,(1.99,0.36,0.46),loc=(0,0,0.45),r=0.06)
    for sx in (-1,1):
        t=prim('torus',root,rib,loc=(sx*0.42,0,0.92),rot=(90,sx*-28,0),major_radius=0.36,minor_radius=0.12,major_segments=40,minor_segments=14)
        t.scale=(1,0.7,1)
    prim('sphere',root,rib,loc=(0,0,0.8),segments=24,ring_count=12,radius=0.18)
    return (14,0,-20)
def gem_pile(root):
    for loc,rot,s in [((0,0,0.25),(10,0,0),0.75),((-0.85,0.2,-0.2),(15,25,10),0.62),((0.85,0.2,-0.2),(15,-25,-10),0.62),
                      ((-0.4,-0.5,-0.5),(25,10,5),0.55),((0.45,-0.5,-0.5),(25,-10,-5),0.55),((0,0.5,-0.35),(5,0,0),0.6)]:
        gem_at(root,loc,rot,s)
    return (16,0,-10)
def gem_chest(root):
    g=ramp_mat('g',[(0,'#C26A08'),(1,'#FFC22A')],rough=0.25,coat=0.7)
    w=ramp_mat('w',[(0,'#6A3A1A'),(1,'#A86A3A')],rough=0.45,coat=0.3)
    rbox(root,w,(2.2,1.4,1.1),loc=(0,0,-0.4),r=0.12)
    for sx in (-1,0,1):
        rbox(root,g,(0.26,1.46,1.16),loc=(sx*0.85,0,-0.4),r=0.06)
    rbox(root,g,(2.26,1.46,0.22),loc=(0,0,0.1),r=0.06)
    # открытая крышка сзади
    lid=rbox(root,w,(2.2,0.35,1.0),loc=(0,0.85,0.6),rot=(-20,0,0),r=0.12)
    rbox(root,g,(2.26,0.4,0.2),loc=(0,0.95,1.05),rot=(-20,0,0),r=0.05)
    rbox(root,g,(0.4,0.12,0.45),loc=(0,-0.74,-0.25),r=0.06)
    for loc,rot,s in [((0,-0.1,0.45),(20,0,0),0.5),((-0.6,0,0.35),(20,30,0),0.42),((0.6,0,0.35),(20,-30,0),0.42),
                      ((-0.3,-0.35,0.3),(35,0,10),0.38),((0.32,-0.35,0.3),(35,0,-10),0.38)]:
        gem_at(root,loc,rot,s)
    return (16,0,-24)
def check(root):
    m=ramp_mat('c',[(0,'#2FA80E'),(1,'#8EF04A')],rough=0.25,coat=0.7)
    pts=[(-1.0,0.1),(-0.62,0.48),(-0.25,0.12),(0.62,1.0),(1.0,0.62),(-0.25,-0.62)]
    shape(root,m,pts,depth=0.16,bev=0.12,name='ck')
    return (8,0,-10)
def petal(root):
    m=ramp_mat('p',[(0,'#FF6AB0'),(0.6,'#FFB8DA'),(1,'#FFE4F0')],rough=0.35,coat=0.4,axis='Y',emit=0.3)
    pts=[(0,-1),(0.55,-0.3),(0.5,0.5),(0.12,1),(0,0.8),(-0.12,1),(-0.5,0.5),(-0.55,-0.3)]
    shape(root,m,pts,depth=0.03,bev=0.03,smooth_pts=[False,True,True,False,False,False,True,True],name='pt')
    return (10,20,-15)
def crystal(root):
    m=ramp_mat('cr',[(0,'#3A9AFF'),(0.5,'#8ADCFF'),(1,'#E8FAFF')],rough=0.1,coat=1.0,axis='Y',emit=0.5)
    pts=[(0,1.6),(0.42,0.6),(0.34,-1.0),(0,-1.5),(-0.34,-1.0),(-0.42,0.6)]
    shape(root,m,pts,depth=0.18,bev=0.08,name='cy')
    return (10,25,-20)
F={'gift':gift,'gem_pile':gem_pile,'gem_chest':gem_chest,'check':check,'petal':petal,'crystal':crystal}
if __name__=='__main__':
    n=sys.argv[-1]; root=reset(); rot=F[n](root); lights()
    frame_and_render(root,f'/tmp/ic/out/{n}_raw.png',rot=rot)
