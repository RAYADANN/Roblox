from PIL import Image, ImageDraw, ImageFilter
import random, math
O='/root/work/lobby_v3/out/'
random.seed(3)
# 1) floor tile 512: 2x2 tiles with soft bevel seams, neutral light (tinted by Texture.Color3)
S=512; im=Image.new('L',(S,S),235); d=ImageDraw.Draw(im)
for t in range(0,S,256):
    d.rectangle([t,0,t+5,S],fill=150); d.rectangle([0,t,S,t+5],fill=150)
    d.rectangle([t+6,0,t+9,S],fill=250); d.rectangle([0,t+6,S,t+9],fill=250)
n=Image.effect_noise((S,S),10).filter(ImageFilter.GaussianBlur(1.2))
im=Image.blend(im,n.point(lambda v: 235+(v-128)//6),0.35)
im.convert('RGB').save(O+'T_Lobby3_Tile.png')
# 2) wall panel grain: very soft vertical gradient (bottom darker) + faint speckles
im=Image.new('L',(S,S)); px=im.load()
for y in range(S):
    v=int(255-40*(y/S)**1.6)
    for x in range(S): px[x,y]=v
n=Image.effect_noise((S,S),14).filter(ImageFilter.GaussianBlur(0.8)).point(lambda v: 255-abs(v-128)//5)
im=Image.composite(im,Image.new('L',(S,S),0),n.point(lambda v: v))
im.convert('RGB').save(O+'T_Lobby3_Wall.png')
# 3) floor emblem (RGBA): crossed blades + ring, white with red, for podium top
S=1024; im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
c=S/2
def blade(ang,col):
    a=math.radians(ang); ca,sa=math.cos(a),math.sin(a)
    pts=[(-380,0),(-300,-38),(260,-58),(400,0),(260,58),(-300,38)]
    d.polygon([(c+x*ca-y*sa,c+x*sa+y*ca) for x,y in pts],fill=col)
blade(-35,(255,255,255,255)); blade(35,(224,40,58,255))
d.ellipse([c-90,c-90,c+90,c+90],fill=(20,28,48,255)); d.ellipse([c-60,c-60,c+60,c+60],fill=(58,213,255,255))
im.save(O+'T_Lobby3_Emblem.png')
# 4) chevron strip for runway (RGBA white chevrons)
W,H=256,512; im=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(im)
for k in range(2):
    y0=60+k*256
    d.polygon([(40,y0+110),(128,y0+20),(216,y0+110),(216,y0+160),(128,y0+70),(40,y0+160)],fill=(255,255,255,255))
im.save(O+'T_Lobby3_Chevron.png')
# 5) portal grid (RGBA): cyan grid lines w/ glow on transparent
S=512; im=Image.new('RGBA',(S,S),(0,0,0,0)); d=ImageDraw.Draw(im)
for t in range(0,S+1,64):
    d.line([(t,0),(t,S)],fill=(255,255,255,255),width=5); d.line([(0,t),(S,t)],fill=(255,255,255,255),width=5)
g=im.filter(ImageFilter.GaussianBlur(6)); im=Image.alpha_composite(g,im)
im.save(O+'T_Lobby3_Grid.png')
