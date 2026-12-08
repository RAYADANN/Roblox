# HUD-спрайты этапа 2 UI v4 (ui-hud 22.11): песочные часы, нож-патрон, белый глиф ножа (киллфид),
# лезвие хитмаркера, косые полосы «///». Запуск: python i_hud.py <name> (bpy 5.1).
import sys; sys.path.insert(0,'/tmp/ic')
from lib import *

def flat(name, col='#FFFFFF'):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree
    for n in list(nt.nodes): nt.nodes.remove(n)
    em=nt.nodes.new('ShaderNodeEmission'); em.inputs[0].default_value=hexc(col); em.inputs[1].default_value=1.0
    out=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(em.outputs[0],out.inputs[0])
    return m

def hourglass(root):
    wh=ramp_mat('w',[(0,'#CFD3DE'),(1,'#FFFFFF')],rough=0.3,coat=0.5)
    sand=ramp_mat('s',[(0,'#E8A21A'),(1,'#FFD84A')],rough=0.35,coat=0.4)
    for z in (1.05,-1.05):
        rbox(root,wh,(1.5,1.5,0.26),loc=(0,0,z),r=0.1)
    for sx in (-1,1):
        prim('cyl',root,wh,loc=(sx*0.62,-0.0,0),radius=0.09,depth=2.0,vertices=24)
    lathe(root,wh,[(0.0,0.92),(0.52,0.92),(0.5,0.6),(0.3,0.25),(0.1,0.04),(0.1,-0.04),(0.3,-0.25),(0.5,-0.6),(0.52,-0.92),(0.0,-0.92)])
    lathe(root,sand,[(0.0,-0.9),(0.47,-0.9),(0.44,-0.6),(0.2,-0.42),(0.0,-0.38)],loc=(0,-0.02,0))
    return (8,0,-14)

def ammo(root):
    g=ramp_mat('g',[(0,'#E08A0A'),(0.55,'#FFB82E'),(1,'#FFE27A')],rough=0.25,coat=0.7)
    g.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=0.3
    h=mat('h','#7A4A12',rough=0.4,coat=0.4)
    # клинок куная: ромб остриём вверх
    shape(root,g,[(0,1.55),(0.34,0.35),(0.12,-0.05),(-0.12,-0.05),(-0.34,0.35)],depth=0.06,bev=0.05,name='bl')
    rbox(root,h,(0.2,0.2,0.85),loc=(0,0,-0.5),r=0.08)
    for z in (-0.25,-0.5,-0.75):
        rbox(root,g,(0.24,0.24,0.06),loc=(0,0,z),r=0.025)
    t=prim('torus',root,g,loc=(0,0,-1.18),rot=(90,0,0),major_radius=0.24,minor_radius=0.07,major_segments=40,minor_segments=12)
    return (0,0,0)

def glyph(root):
    w=flat('w')
    shape(root,w,[(-0.15,0.16),(1.25,0.2),(2.0,0.0),(1.25,-0.2),(-0.15,-0.16)],depth=0.0,bev=0.0,rot=(90,0,0),name='bl')
    shape(root,w,[(-0.3,0.34),(-0.12,0.34),(-0.12,-0.34),(-0.3,-0.34)],depth=0.0,bev=0.0,rot=(90,0,0),name='gd')
    shape(root,w,[(-1.15,0.13),(-0.3,0.13),(-0.3,-0.13),(-1.15,-0.13)],depth=0.0,bev=0.0,rot=(90,0,0),name='hd')
    t=prim('torus',root,w,loc=(-1.42,0,0),rot=(90,0,0),major_radius=0.22,minor_radius=0.065,major_segments=40,minor_segments=8)
    t.scale=(1,1,0.01)
    return (0,0,0)

def blade(root):
    w=flat('w')
    shape(root,w,[(0,1.0),(0.16,0.05),(0,-0.35),(-0.16,0.05)],depth=0.0,bev=0.0,name='bd')
    return (0,0,0)

def slashes(root):
    w=flat('w')
    for i in range(3):
        x=i*0.55
        shape(root,w,[(x-0.42,-0.8),(x-0.12,-0.8),(x+0.42,0.8),(x+0.12,0.8)],depth=0.0,bev=0.0,name=f's{i}')
    return (0,0,0)

F={'hourglass':hourglass,'ammo':ammo,'glyph':glyph,'blade':blade,'slashes':slashes}
if __name__=='__main__':
    n=sys.argv[1]; root=reset(); rot=F[n](root); lights()
    fill=0.92 if n in ('blade','glyph','slashes') else 0.8
    frame_and_render(root,f'/tmp/ic/out/{n}_raw.png',rot=rot,fill=fill)

def exit_(root):
    wh=ramp_mat('w',[(0,'#C9CCD8'),(1,'#FFFFFF')],rough=0.3,coat=0.5)
    red=ramp_mat('r',[(0,'#D41A3A'),(1,'#FF5A6A')],rough=0.28,coat=0.7)
    # скоба-дверь слева
    shape(root,wh,[(-1.0,1.0),(0.1,1.0),(0.1,0.62),(-0.62,0.62),(-0.62,-0.62),(0.1,-0.62),(0.1,-1.0),(-1.0,-1.0)],depth=0.12,bev=0.06,name='br')
    # стрелка вправо
    shape(root,red,[(-0.3,0.2),(0.45,0.2),(0.45,0.58),(1.1,0.0),(0.45,-0.58),(0.45,-0.2),(-0.3,-0.2)],depth=0.14,bev=0.06,loc=(0,-0.25,0),name='ar')
    return (6,0,-12)
F['exit']=exit_
if __name__=='__main__' and sys.argv[1]=='exit':
    pass
