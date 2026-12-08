# Product icon template (Snowboard Universe) — 512x512, one style for all products.
import math, random, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
S=512; SS=2; N=S*SS            # supersample
C=N/2
FONT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'fonts_Fredoka700.ttf')
INK=(22,16,44)                  # outline / stroke colour (dark navy-violet)
# background palettes: (centre, edge, glow)
PAL={
 'Common':((214,224,240),(84,96,120),(255,255,255)),
 'Uncommon':((140,240,120),(18,110,40),(220,255,200)),
 'Rare':((110,200,255),(14,70,170),(210,240,255)),
 'Epic':((206,130,255),(70,20,150),(240,210,255)),
 'Legendary':((255,214,90),(196,80,0),(255,245,190)),
 'Mythic':((255,96,160),(130,8,80),(255,210,230)),
 'Secret':((70,46,104),(8,6,16),(255,255,255)),
 'Cash':((150,245,110),(14,112,44),(230,255,190)),
 'XP':((120,225,255),(10,90,190),(220,250,255)),
 'CaseGear':((110,215,240),(16,80,130),(215,248,255)),
 'CaseStyle':((240,110,240),(96,16,140),(255,215,255)),
 'Mint':((185,255,220),(28,170,118),(235,255,245)),
}
RAINBOW=[(255,70,90),(255,210,70),(90,230,140),(70,170,255),(200,90,255)]
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
def background(kind):
    cen,edge,glow=PAL[kind]
    # radial gradient (small then upscale = smooth)
    g=Image.new('RGB',(256,256))
    px=g.load()
    for y in range(256):
        for x in range(256):
            d=math.hypot(x-128,y-118)/181
            t=min(1,d)**1.15
            px[x,y]=lerp(cen,edge,t)
    bg=g.resize((N,N),Image.BICUBIC).convert('RGBA')
    # rays
    rays=Image.new('L',(N,N),0); d=ImageDraw.Draw(rays)
    n=14; R=N
    for i in range(n):
        a0=(i/n)*2*math.pi+0.12; w=math.pi/n*0.55
        d.polygon([(C,C*0.94),(C+R*math.cos(a0-w),C*0.94+R*math.sin(a0-w)),(C+R*math.cos(a0+w),C*0.94+R*math.sin(a0+w))],fill=255)
    rays=rays.filter(ImageFilter.GaussianBlur(6*SS))
    fade=Image.new('L',(N,N),0); fd=ImageDraw.Draw(fade)
    for r in range(int(N*0.7),0,-8):
        v=int(255*max(0,1-r/(N*0.7))**0.8)
        fd.ellipse([C-r,C*0.94-r,C+r,C*0.94+r],fill=v)
    rays=ImageChops.multiply(rays,fade)
    if kind=='Secret':
        # rainbow rays on black
        col=Image.new('RGBA',(N,N))
        cd=ImageDraw.Draw(col)
        for i in range(n):
            a0=(i/n)*2*math.pi+0.12; w=math.pi/n*0.55
            c=RAINBOW[i%len(RAINBOW)]
            cd.polygon([(C,C*0.94),(C+R*math.cos(a0-w),C*0.94+R*math.sin(a0-w)),(C+R*math.cos(a0+w),C*0.94+R*math.sin(a0+w))],fill=c+(255,))
        col.putalpha(rays.point(lambda v:int(v*0.55)))
        bg=Image.alpha_composite(bg,col)
    else:
        layer=Image.new('RGBA',(N,N),glow+(0,)); layer.putalpha(rays.point(lambda v:int(v*0.22)))
        bg=Image.alpha_composite(bg,layer)
    # central glow
    gl=Image.new('L',(N,N),0); gd=ImageDraw.Draw(gl)
    gd.ellipse([C-N*0.27,C*0.96-N*0.27,C+N*0.27,C*0.96+N*0.27],fill=255)
    gl=gl.filter(ImageFilter.GaussianBlur(50*SS))
    layer=Image.new('RGBA',(N,N),glow+(0,)); layer.putalpha(gl.point(lambda v:int(v*(0.55 if kind!='Secret' else 0.35))))
    bg=Image.alpha_composite(bg,layer)
    # sparkles + snow dots (fixed seed -> same layout on every icon)
    rnd=random.Random(7)
    sp=Image.new('RGBA',(N,N),(0,0,0,0)); sd=ImageDraw.Draw(sp)
    placed=0
    while placed<22:
        a=rnd.uniform(0,2*math.pi); r=rnd.uniform(0.30,0.44)*N
        x=C+r*math.cos(a); y=C+r*math.sin(a)
        placed+=1
        if placed%3==0:
            s=rnd.uniform(7,13)*SS
            col=(255,255,255,235) if kind!='Secret' else RAINBOW[placed%5]+(235,)
            sd.polygon([(x,y-s),(x+s*0.22,y-s*0.22),(x+s,y),(x+s*0.22,y+s*0.22),(x,y+s),(x-s*0.22,y+s*0.22),(x-s,y),(x-s*0.22,y-s*0.22)],fill=col)
        else:
            s=rnd.uniform(2.2,4.5)*SS
            sd.ellipse([x-s,y-s,x+s,y+s],fill=(255,255,255,rnd.randint(110,200)))
    spg=sp.filter(ImageFilter.GaussianBlur(3*SS))
    bg=Image.alpha_composite(bg,spg); bg=Image.alpha_composite(bg,sp)
    # soft vignette
    vg=Image.new('L',(N,N),0); vd=ImageDraw.Draw(vg)
    vd.ellipse([N*0.06,N*0.06,N*0.94,N*0.94],fill=255)
    vg=vg.filter(ImageFilter.GaussianBlur(40*SS))
    dark=Image.new('RGBA',(N,N),(0,0,0,0)); dark.putalpha(ImageChops.invert(vg).point(lambda v:int(v*0.35)))
    return Image.alpha_composite(bg,dark)

def outlined(obj,width=6):
    """obj RGBA at final scale (supersampled); returns shadow+outline+obj layer same size"""
    w=width*SS
    a=obj.getchannel('A').point(lambda v:255 if v>40 else 0)
    ol=a.filter(ImageFilter.MaxFilter(w*2+1)).filter(ImageFilter.GaussianBlur(1.2*SS))
    out=Image.new('RGBA',obj.size,INK+(0,)); out.putalpha(ol)
    sh=Image.new('RGBA',obj.size,(10,6,30,0)); sh.putalpha(ol.filter(ImageFilter.GaussianBlur(8*SS)).point(lambda v:int(v*0.5)))
    base=Image.new('RGBA',obj.size,(0,0,0,0))
    base.alpha_composite(sh,(0,10*SS)); base.alpha_composite(out); base.alpha_composite(obj)
    return base

def fit(img,box):
    img=img.crop(img.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox())
    s=min(box/img.width,box/img.height)
    return img.resize((max(1,int(img.width*s)),max(1,int(img.height*s))),Image.LANCZOS)

def place(canvas,img,cx,cy,box,outline=True):
    """img any RGBA; box = max side in final px; (cx,cy) centre in final px"""
    o=fit(img,box*SS)
    pad=24*SS
    L=Image.new('RGBA',(o.width+pad*2,o.height+pad*2),(0,0,0,0)); L.paste(o,(pad,pad))
    if outline: L=outlined(L)
    canvas.alpha_composite(L,(int(cx*SS-L.width/2),int(cy*SS-L.height/2)))

def badge(canvas,text,size=86,anchor=(402,410),rot=-8):
    f=ImageFont.truetype(FONT,size*SS)
    st=10*SS
    tmp=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(tmp)
    d.text((N/2,N/2),text,font=f,fill=(255,255,255,255),stroke_width=st,stroke_fill=INK+(255,),anchor='mm')
    # drop shadow
    bb=tmp.getbbox(); tmp=tmp.crop(bb)
    sh=Image.new('RGBA',tmp.size,(10,6,30,0)); sh.putalpha(tmp.getchannel('A').filter(ImageFilter.GaussianBlur(4*SS)).point(lambda v:int(v*0.6)))
    T=Image.new('RGBA',(tmp.width+40*SS,tmp.height+40*SS),(0,0,0,0)); T.alpha_composite(sh,(20*SS,26*SS)); T.alpha_composite(tmp,(20*SS,20*SS))
    T=T.rotate(-rot*-1,resample=Image.BICUBIC,expand=True)
    # anchor = bottom-right of text box (final px)
    x=int(anchor[0]*SS-T.width+20*SS); y=int(anchor[1]*SS-T.height+20*SS)
    canvas.alpha_composite(T,(x,y))
    return (x/SS,y/SS,(x+T.width)/SS,(y+T.height)/SS)

def finish(canvas,path):
    canvas.resize((S,S),Image.LANCZOS).convert('RGB').save(path,optimize=True)
