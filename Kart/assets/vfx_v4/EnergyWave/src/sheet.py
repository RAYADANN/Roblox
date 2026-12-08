import numpy as np, os
from PIL import Image, ImageDraw, ImageFont
T="/mnt/user-data/outputs/vfx_v4/EnergyWave/textures"; R="r"
F=lambda s,b=False: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf"%("-Bold" if b else ""),s)
BG=(10,12,22); W=2400
tiles=[("T_MagicCircle_Compass.png","Magic circle / compass (baked colour) 1024",None),
("T_MagicCircle_Compass_Mask.png","Compass mask (white, tintable) 1024",(150,230,255)),
("T_Ring_Thin.png","Thin ring - shock/pulse 512",(150,230,255)),
("T_Ring_ArcSweep.png","Arc sweep ring - spins opposite 512",(200,160,255)),
("T_StarFlare.png","Star flare 512",(230,250,255)),
("T_Spark_Streak.png","Spark streak (VelocityParallel) 256",(200,240,255)),
("T_Beam_Body.png","Beam body, U scroll, seamless 1024x256",None),
("T_Beam_Streaks.png","Beam streak overlay, fast scroll 1024x256",(220,250,255)),
("T_Ribbon_Swirl.png","Ribbon swirl (spiral mesh) 1024x128",(150,230,255)),
("T_MuzzleCone.png","Muzzle cone (U around, V along) 512x256",(150,230,255)),
("T_EnergyBurst_4x4.png","Flipbook 4x4: energy burst + dissolve",(150,230,255)),
("T_Crackle_4x4.png","Flipbook 4x4: crackle arcs (loop)",(170,220,255))]
def show(fn,tint,size):
    im=Image.open(os.path.join(T,fn)).convert("RGBA"); w,h=im.size; s=min(size/w,size/h)
    im=im.resize((max(1,int(w*s)),max(1,int(h*s))),Image.LANCZOS)
    a=np.array(im).astype(float)/255; rgb=a[...,:3]*(np.array(tint)/255 if tint else 1)
    out=np.clip(np.array(BG)/255+rgb*a[...,3:]*1.15,0,1)
    return Image.fromarray((out*255).astype(np.uint8))
TS=370; GAP=26
H=120+2*(TS+60)+60+430+60+470+40+330
sh=Image.new("RGB",(W,H),BG); d=ImageDraw.Draw(sh)
d.text((40,30),"EnergyWave (legendary) - vfx v4 phase 1: own textures + meshes",fill=(235,245,255),font=F(40,True))
d.text((40,82),"Palette: white core -> card cyan (70,205,255) -> deep blue (25,80,210); violet accent (175,95,255) from v4_02.  Nothing uploaded to Roblox.",fill=(150,170,200),font=F(22))
y=130
for i,(fn,lab,tint) in enumerate(tiles):
    r_,c=divmod(i,6); x=40+c*(TS+GAP); yy=y+r_*(TS+60)
    d.rectangle([x-1,yy-1,x+TS,yy+TS],outline=(40,46,70))
    im=show(fn,tint,TS); sh.paste(im,(x+(TS-im.size[0])//2,yy+(TS-im.size[1])//2))
    d.text((x,yy+TS+8),lab,fill=(190,205,230),font=F(17))
y+=2*(TS+60)+20
d.text((40,y),"Meshes (OBJ, studs, forward = -Z)",fill=(235,245,255),font=F(28,True)); y+=44
for i,(fn,lab) in enumerate([("mesh_spiral.png","SM_SpiralRibbon - 318 tris, 40 studs, 4 turns, R 1.4->3.6 (2 copies x180 deg)"),("mesh_cone.png","SM_MuzzleCone - 320 tris, bell 0.45->3.2 r, 6 studs")]):
    im=Image.open(os.path.join(R,fn)); sh.paste(im,(40+i*700,y)); d.text((40+i*700,y+405),lab,fill=(190,205,230),font=F(17))
x0=1450
notes=["Phase plan (0.6 s charge / 0.8 s beam / 0.5 s tail):",
"CHARGE  compass circle opens in front of bumper (scale 0.3->1, spin),",
"        arc-sweep ring spins opposite, sparks + crackle pulled in,",
"        energy orb grows in the dark centre; floor lane telegraph.",
"FIRE    1-frame white flash + star flare, muzzle cone, circle pops x1.2,",
"        beam = 3 crossed Beams (body + streaks) + 2 spiral meshes,",
"        pulse rings race forward, sparks stream along the rim.",
"TAIL    beam thins to a thread, ribbons unwind & fade, burst",
"        flipbook dissolves at the muzzle, last star sparkles."]
for i,t in enumerate(notes): d.text((x0,y+i*34),t,fill=(200,215,240) if i else (235,245,255),font=F(20,i==0))
y+=470
d.text((40,y),"Mock-up frames (offline render with these exact textures/meshes; kart is a placeholder box)",fill=(235,245,255),font=F(28,True)); y+=44
mw=(W-80-2*30)//3; mh=int(mw*720/1280)
for i,(fn,lab) in enumerate([("mock_charge.png","CHARGE ~0.45 s - kart camera (dist 9.5, h 4)"),("mock_beam.png","BEAM ~0.15 s after fire - kart camera"),("mock_beam_side.png","BEAM - side view (what other players see)")]):
    im=Image.open(os.path.join(R,fn)).resize((mw,mh),Image.LANCZOS); sh.paste(im,(40+i*(mw+30),y)); d.text((40+i*(mw+30),y+mh+8),lab,fill=(190,205,230),font=F(18))
y+=mh+50
sh=sh.crop((0,0,W,y)); sh.save("/mnt/user-data/outputs/vfx_v4/EnergyWave/preview/sheet.png"); print(sh.size)
for f in os.listdir(R):
    if f.startswith(("mock","mesh")): Image.open(os.path.join(R,f)).save("/mnt/user-data/outputs/vfx_v4/EnergyWave/preview/"+f)
