import sys; sys.path.insert(0,'/tmp/ic')
from lib import *
def holo_mat(name):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; p=nt.nodes['Principled BSDF']
    lw=nt.nodes.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value=0.5
    tc=nt.nodes.new('ShaderNodeTexCoord'); sep=nt.nodes.new('ShaderNodeSeparateXYZ')
    add=nt.nodes.new('ShaderNodeMath'); add.operation='ADD'
    mul=nt.nodes.new('ShaderNodeMath'); mul.operation='MULTIPLY'; mul.inputs[1].default_value=0.6
    nt.links.new(tc.outputs['Object'],sep.inputs[0]); nt.links.new(sep.outputs['X'],mul.inputs[0])
    nt.links.new(lw.outputs['Facing'],add.inputs[0]); nt.links.new(mul.outputs[0],add.inputs[1])
    fr=nt.nodes.new('ShaderNodeMath'); fr.operation='FRACT'; nt.links.new(add.outputs[0],fr.inputs[0])
    cr=nt.nodes.new('ShaderNodeValToRGB'); el=cr.color_ramp.elements
    cols=['#FFB8E8','#B8D8FF','#B8FFE8','#FFF6B0','#FFC8B8','#D8B8FF','#FFB8E8']
    el[0].position=0; el[0].color=hexc(cols[0]); el[1].position=1; el[1].color=hexc(cols[-1])
    for i,c in enumerate(cols[1:-1]):
        e=el.new((i+1)/(len(cols)-1)); e.color=hexc(c)
    nt.links.new(fr.outputs[0],cr.inputs[0]); nt.links.new(cr.outputs[0],p.inputs['Base Color'])
    p.inputs['Roughness'].default_value=0.15; p.inputs['Metallic'].default_value=0.35
    p.inputs['Coat Weight'].default_value=0.8; p.inputs['Thin Film Thickness'].default_value=500
    nt.links.new(cr.outputs[0],p.inputs['Emission Color']); p.inputs['Emission Strength'].default_value=0.25
    return m

V={
 'daily':dict(body=('#2C3244','#4A5370'),trim=('#8E95A8','#E4E8F0'),tmetal=0.7,emb='#D8DEEA',w=2.2,h=1.45),
 'royal':dict(body=('#C07A08','#FFC93A'),trim=('#E9A916','#FFF0A0'),tmetal=0.55,emb='#FFF6CC',w=2.2,h=1.45),
 'holo':dict(body=None,trim=('#D49A1A','#FFE88A'),tmetal=0.5,emb='#9A6CFF',w=2.2,h=1.45),
 'shogun':dict(body=('#C83A86','#FF9AD0'),trim=('#D89A20','#FFE27A'),tmetal=0.5,emb='#FFFFFF',w=3.3,h=0.82),
}
def build(root,v):
    c=V[v]; W=c['w']; H=c['h']; D=0.95
    body=holo_mat('holo') if c['body'] is None else ramp_mat('body',[(0,c['body'][0]),(1,c['body'][1])],rough=0.32,coat=0.6)
    trim=ramp_mat('trim',[(0,c['trim'][0]),(1,c['trim'][1])],rough=0.25,coat=0.6)
    trim.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=c['tmetal']
    dark=mat('dark','#151820',rough=0.5,coat=0.2)
    rbox(root,body,(W,D,H),r=0.16)
    # lid seam band
    rbox(root,trim,(W+0.05,D+0.05,0.09),loc=(0,0,H*0.22),r=0.04)
    # front recessed panel
    rbox(root,body,(W*0.62,0.08,H*0.42),loc=(0,-D/2-0.02,-H*0.12),r=0.05)
    # corner guards
    g=0.34 if v!='shogun' else 0.28
    for sx in (-1,1):
        for sz in (-1,1):
            rbox(root,trim,(g,D+0.08,g),loc=(sx*(W/2-g/2+0.03),0,sz*(H/2-g/2+0.03)),r=0.08)
    # latches
    for sx in (-1,1):
        rbox(root,trim,(0.2,0.1,0.26),loc=(sx*W*0.24,-D/2-0.03,H*0.22),r=0.04)
        rbox(root,dark,(0.08,0.06,0.08),loc=(sx*W*0.24,-D/2-0.08,H*0.18),r=0.02)
    # handle
    hw=0.5 if v!='shogun' else 0.6
    t=prim('torus',root,trim,loc=(0,0,H/2),rot=(90,0,0),major_radius=hw,minor_radius=0.1,major_segments=48,minor_segments=16)
    t.scale=(1,0.62,1)
    cut=prim('cube',root,None,loc=(0,0,H/2-0.5),size=1.0); cut.scale=(3,3,1)
    boolean(t,cut)
    for sx in (-1,1):
        rbox(root,trim,(0.26,0.34,0.14),loc=(sx*hw,0,H/2+0.03),r=0.05)
    # emblem: rhombus with chevron wings
    em=mat('emb',c['emb'],rough=0.25,coat=0.7,metal=0.3,emit=0.15 if v=='holo' else 0)
    s=0.3 if v!='shogun' else 0.22
    shape(root,em,[(0,1.0),(0.55,0),(0,-1.0),(-0.55,0)],depth=0.04,bev=0.035,loc=(0,-D/2-0.08,-H*0.1),scale=s,name='emb')
    inner=mat('inner',{'daily':'#5A6380','royal':'#D88A0A','holo':'#5AD0FF','shogun':'#C83A86'}[v],rough=0.2,coat=0.8,emit=0.2)
    shape(root,inner,[(0,0.55),(0.3,0),(0,-0.55),(-0.3,0)],depth=0.04,bev=0.02,loc=(0,-D/2-0.15,-H*0.1),scale=s,name='embi')
    shape(root,em,[(0.62,0.0),(1.25,0.32),(1.25,0.05),(0.66,-0.3)],depth=0.025,bev=0.025,loc=(0,-D/2-0.07,-H*0.1),scale=s,name='wr')
    shape(root,em,[(-0.62,0.0),(-1.25,0.32),(-1.25,0.05),(-0.66,-0.3)],depth=0.025,bev=0.025,loc=(0,-D/2-0.07,-H*0.1),scale=s,name='wl')
    return root
if __name__=='__main__':
    v=sys.argv[1]
    root=reset(); build(root,v); lights()
    rot=(14,0,-28) if v!='shogun' else (12,0,-24)
    if v=='shogun': rot=(12,18,-26)
    frame_and_render(root,f'/tmp/ic/out/case_{v}_raw.png',rot=rot)
