# Weekly.TrailNeon / Weekly.TrailVoid v2: board = hero on the diagonal, trail grows out of the board tail.
import os, sys, math, random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from compose import *
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageChops
H=os.path.dirname(os.path.abspath(__file__)); ROOT=os.path.abspath(os.path.join(H,'..','..','..'))
OUT=os.path.join(ROOT,'assets','icons','products')
if len(sys.argv)>1: OUT=sys.argv[1]
def R(n):
    im=Image.open(os.path.join(H,'renders',n+'.png')).convert('RGBA')
    a=im.getchannel('A'); rgb=im.convert('RGB')
    v=n.startswith('VoidReaper')
    rgb=ImageEnhance.Brightness(rgb).enhance(1.0 if v else (1.08 if n.startswith('T2') else 1.18)); rgb=ImageEnhance.Color(rgb).enhance(1.35 if v else 1.15); rgb=ImageEnhance.Contrast(rgb).enhance(1.18 if v else 1.05)
    rgb.putalpha(a); return rgb
def axis(img):
    """principal axis of alpha: returns (angle_deg screen CCW, endpoints low-left & up-right in img px)"""
    a=img.getchannel('A').resize((128,128)); px=a.load(); pts=[(x,y) for y in range(128) for x in range(128) if px[x,y]>100]
    mx=sum(p[0] for p in pts)/len(pts); my=sum(p[1] for p in pts)/len(pts)
    sxx=sum((p[0]-mx)**2 for p in pts); syy=sum((p[1]-my)**2 for p in pts); sxy=sum((p[0]-mx)*(p[1]-my) for p in pts)
    th=0.5*math.atan2(2*sxy,sxx-syy); ux,uy=math.cos(th),math.sin(th)
    if ux<0: ux,uy=-ux,-uy
    pr=[(p[0]-mx)*ux+(p[1]-my)*uy for p in pts]; lo,hi=min(pr),max(pr)
    k=img.width/128
    tail=((mx+ux*lo)*k,(my+uy*lo)*k); head=((mx+ux*hi)*k,(my+uy*hi)*k)
    if tail[1]<head[1]: tail,head=head,tail
    ang=math.degrees(math.atan2(-(head[1]-tail[1]),head[0]-tail[0]))
    return ang,tail,head
def trail_head(img):
    a=img.getchannel('A'); bb=a.getbbox(); x=bb[2]-6
    col=[y for y in range(img.height) if a.getpixel((x,y))>100]
    return (x+4,(min(col)+max(col))/2)
def sc_alpha(L,k):
    L=L.copy(); L.putalpha(L.getchannel('A').point(lambda v:min(255,int(v*k)))); return L

def build(cv,board,ribbon,neon):
    b=R(board); bang,btail,bhead=axis(b)
    # --- board placement (final px) ---
    BOX=212; BC=(314,192)
    bb=b.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox(); bc=b.crop(bb)
    s=BOX/max(bc.width,bc.height)
    tailF=(BC[0]+(btail[0]-bb[0]-bc.width/2)*s, BC[1]+(btail[1]-bb[1]-bc.height/2)*s)
    tailF=(tailF[0]+5,tailF[1]-5)   # tuck the trail start under the tail
    dirx,diry=math.cos(math.radians(bang)),-math.sin(math.radians(bang))
    # --- trail: rotate render so its head points along the board, head pinned at tail ---
    t=R(ribbon); hx,hy=trail_head(t)
    tang=bang-8          # sweeps slightly lower than the board line -> motion arc
    TW=int(N*1.6); big=Image.new('RGBA',(TW,TW),(0,0,0,0))
    tl=255/ (t.getchannel('A').getbbox()[2]-t.getchannel('A').getbbox()[0])   # trail visible length ~200 final px
    ts=tl*SS; tr=t.resize((int(t.width*ts),int(t.height*ts)),Image.LANCZOS)
    big.alpha_composite(tr,(int(TW/2-hx*ts),int(TW/2-hy*ts)))
    big=big.rotate(tang,resample=Image.BICUBIC,center=(TW/2,TW/2))
    ox=int(tailF[0]*SS-TW/2); oy=int(tailF[1]*SS-TW/2)
    lay=Image.new('RGBA',(N,N),(0,0,0,0)); lay.alpha_composite(big,(0,0),(-ox if ox<0 else 0,-oy if oy<0 else 0)) if False else None
    full=Image.new('RGBA',(N+TW*2,N+TW*2),(0,0,0,0)); full.alpha_composite(big,(ox+TW,oy+TW)); lay=full.crop((TW,TW,TW+N,TW+N))
    # fade mask: along trail distance + circle safety
    fm=Image.new('L',(N//4,N//4)); fp=fm.load(); rnd=random.Random(3)
    for y in range(N//4):
        for x in range(N//4):
            X=x*4/SS; Y=y*4/SS
            d=(tailF[0]-X)*dirx+(tailF[1]-Y)*diry          # distance behind tail
            f=(0.0 if d<-9 else min(1.0,(d+9)/7)) if d<0 else (1.0 if d<95 else max(0.0,1-((d-95)/145)**1.4))
            rr=math.hypot(X-256,Y-256); f*=max(0.0,min(1.0,(248-rr)/30))
            fp[x,y]=int(255*f)
    fm=fm.resize((N,N),Image.BICUBIC).filter(ImageFilter.GaussianBlur(4*SS))
    lay_a=ImageChops.multiply(lay.getchannel('A'),fm)
    # outline from unfaded silhouette, faded the same way
    sil=lay.getchannel('A').point(lambda v:255 if v>40 else 0)
    ol=ImageChops.multiply(sil.filter(ImageFilter.MaxFilter(6*SS*2+1)).filter(ImageFilter.GaussianBlur(1.2*SS)),fm.point(lambda v:int(255*(v/255)**1.6)))
    out=Image.new('RGBA',(N,N),INK+(0,)); out.putalpha(ol)
    sh=Image.new('RGBA',(N,N),(10,6,30,0)); sh.putalpha(ol.filter(ImageFilter.GaussianBlur(8*SS)).point(lambda v:int(v*0.5)))
    tf=lay.copy(); tf.putalpha(lay_a)
    # glow under trail
    gcol=(120,240,255) if neon else (230,80,200)
    g=Image.new('RGBA',(N,N),gcol+(0,)); g.putalpha(lay_a.filter(ImageFilter.GaussianBlur(18*SS)).point(lambda v:int(v*(1.1 if neon else 0.75))))
    cv.alpha_composite(g); cv.alpha_composite(sh,(0,10*SS)); cv.alpha_composite(out); cv.alpha_composite(tf)
    # dissolving bits at the far end
    rnd=random.Random(21); P=Image.new('RGBA',(N,N),(0,0,0,0)); pd=ImageDraw.Draw(P)
    for i in range(16):
        d=rnd.uniform(170,250); off=rnd.uniform(-70,70)
        X=tailF[0]-dirx*d+(-diry)*off*0.9; Y=tailF[1]-diry*d+dirx*off*0.9
        if math.hypot(X-256,Y-256)>228: continue
        r=rnd.uniform(2,5.5)*(1.6-d/300)
        c=(rnd.choice([(255,90,220),(120,240,255)]) if neon else rnd.choice([(70,20,110),(255,110,200),(40,10,70)]))
        a=int(255*max(0.3,1-(d-170)/110))
        pd.ellipse([X*SS-r*SS,Y*SS-r*SS,X*SS+r*SS,Y*SS+r*SS],fill=c+(a,))
    cv.alpha_composite(P.filter(ImageFilter.GaussianBlur(1.6*SS)).point(lambda v:v) if False else P.filter(ImageFilter.GaussianBlur(1.2*SS)))
    # snow dust at the joint (under board)
    D=Image.new('RGBA',(N,N),(0,0,0,0)); dd=ImageDraw.Draw(D); rnd=random.Random(8)
    for i in range(14):
        d=rnd.uniform(-6,46); off=rnd.uniform(-26,26)
        X=tailF[0]-dirx*d+(-diry)*off; Y=tailF[1]-diry*d+dirx*off
        r=rnd.uniform(7,16)*(0.7+d/90)
        dd.ellipse([(X-r)*SS,(Y-r)*SS,(X+r)*SS,(Y+r)*SS],fill=(255,255,255,rnd.randint(60,120)))
    cv.alpha_composite(D.filter(ImageFilter.GaussianBlur(5*SS)))
    # board (hero) with glow + outline
    glow_c=(150,255,170) if neon else (200,120,255)
    gl=Image.new('RGBA',(N,N),(0,0,0,0)); place(gl,b,BC[0],BC[1],BOX,outline=False)
    ga=gl.getchannel('A').filter(ImageFilter.GaussianBlur(14*SS)).point(lambda v:min(255,int(v*0.8)))
    G=Image.new('RGBA',(N,N),glow_c+(0,)); G.putalpha(ga); cv.alpha_composite(G)
    place(cv,b,BC[0],BC[1],BOX)
    # sparks flying back from the tail (over everything)
    S_=Image.new('RGBA',(N,N),(0,0,0,0)); sd=ImageDraw.Draw(S_); rnd=random.Random(4)
    pal=[(140,250,255),(255,120,235),(255,255,255)] if neon else [(255,140,220),(220,150,255),(255,230,250)]
    for i in range(11):
        d=rnd.uniform(8,70); off=rnd.uniform(-34,34); ln=rnd.uniform(8,20); w=rnd.uniform(2,3.6)
        X=tailF[0]-dirx*d+(-diry)*off; Y=tailF[1]-diry*d+dirx*off
        a=math.radians(bang+180+rnd.uniform(-25,25)); cx,cy=math.cos(a),-math.sin(a)
        c=rnd.choice(pal)
        sd.line([(X*SS,Y*SS),((X+cx*ln)*SS,(Y+cy*ln)*SS)],fill=c+(255,),width=int(w*SS))
        sd.ellipse([(X-w)*SS,(Y-w)*SS,(X+w)*SS,(Y+w)*SS],fill=(255,255,255,255))
    for k in range(3):  # little 4-point stars
        d=rnd.uniform(10,50); off=rnd.uniform(-30,30); X=tailF[0]-dirx*d+(-diry)*off; Y=tailF[1]-diry*d+dirx*off; s=rnd.uniform(6,10)*SS; X*=SS; Y*=SS
        sd.polygon([(X,Y-s),(X+s*0.22,Y-s*0.22),(X+s,Y),(X+s*0.22,Y+s*0.22),(X,Y+s),(X-s*0.22,Y+s*0.22),(X-s,Y),(X-s*0.22,Y-s*0.22)],fill=(255,255,255,255))
    sg=S_.filter(ImageFilter.GaussianBlur(4*SS)); sg.putalpha(sg.getchannel('A').point(lambda v:min(255,int(v*1.6))))
    tint=Image.new('RGBA',(N,N),((120,240,255) if neon else (255,100,210))+(0,)); tint.putalpha(sg.getchannel('A'))
    cv.alpha_composite(tint); cv.alpha_composite(S_)
    return bang

def speed(cv,ang,col):
    L=Image.new('RGBA',cv.size,(0,0,0,0)); d=ImageDraw.Draw(L)
    ca,sa=math.cos(math.radians(ang)),-math.sin(math.radians(ang))
    for cx,cy,ln,w in [(150,130,120,6),(108,206,90,5),(410,300,120,6),(372,380,90,5),(230,90,80,4),(440,210,70,4)]:
        cx*=SS; cy*=SS; ln*=SS; w*=SS; hx,hy=cx+ca*ln/2,cy+sa*ln/2; tx,ty=cx-ca*ln/2,cy-sa*ln/2; nx,ny=-sa,ca
        d.polygon([(tx,ty),(hx+nx*w/2,hy+ny*w/2),(hx+ca*w*0.6,hy+sa*w*0.6),(hx-nx*w/2,hy-ny*w/2)],fill=col+(150,))
    cv.alpha_composite(L.filter(ImageFilter.GaussianBlur(0.8*SS)))
def make(key,kind,board,ribbon,neon,lc):
    cv=background(kind)
    b=R(board); ang=axis(b)[0]
    speed(cv,ang,lc)
    build(cv,board,ribbon,neon)
    finish(cv,os.path.join(OUT,key.replace('.','_')+'.png')); print('ok',key,round(ang,1))
make('Weekly.TrailNeon','Epic','NeonViper_T','T2Neon',True,(255,255,255))
make('Weekly.TrailVoid','Legendary','VoidReaper_T','T2Void',False,(255,250,225))
