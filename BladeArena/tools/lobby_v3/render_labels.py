from PIL import Image, ImageDraw, ImageFont
O='/root/work/lobby_v3/prev/'
LG='/root/.fonts/LuckiestGuy-Regular.ttf'
import glob
B=[f for f in glob.glob('/usr/share/fonts/**/*.ttf',recursive=True) if 'Inter' in f and 'Bold' in f] or [f for f in glob.glob('/usr/share/fonts/**/*Bold*.ttf',recursive=True)]
B=B[0]
def stroke_text(txt,w,h,fill,stroke,sw,font=LG,name=None,grad=False):
    im=Image.new('RGBA',(w,h),(0,0,0,0)); d=ImageDraw.Draw(im)
    size=h
    while True:
        f=ImageFont.truetype(font,size); bb=d.textbbox((0,0),txt,font=f,stroke_width=sw)
        if bb[2]-bb[0]<=w*0.96 and bb[3]-bb[1]<=h*0.9: break
        size-=2
    x=(w-(bb[2]-bb[0]))/2-bb[0]; y=(h-(bb[3]-bb[1]))/2-bb[1]
    d.text((x,y),txt,font=f,fill=fill,stroke_width=sw,stroke_fill=stroke)
    im.save(O+name+'.png')
stroke_text('FREE SKIN',900,300,(255,216,74),(122,58,0),14,name='l_free')
stroke_text('BATTLE PASS',1200,300,(255,216,74),(107,44,0),16,name='l_bp')
stroke_text('BLADE ARENA',1500,330,(255,255,255),(26,61,156),16,name='l_logo')
stroke_text('DAILY CASES',1200,300,(127,227,255),(13,59,122),16,name='l_cases')
cols={'TOXIC':(120,255,90),'GALAXY':(190,120,255),'PHOENIX':(255,150,60),'VAMPIRE':(255,70,90)}
for k,c in cols.items():
    im=Image.new('RGBA',(800,300),(0,0,0,0)); d=ImageDraw.Draw(im)
    f=ImageFont.truetype(LG,150); d.text((400,120),k,font=f,fill=c,stroke_width=10,stroke_fill=(20,20,40),anchor='mm')
    f2=ImageFont.truetype(LG,70); d.text((400,240),'SKIN',font=f2,fill=(255,255,255),stroke_width=7,stroke_fill=(20,20,40),anchor='mm')
    im.save(O+'l_'+k.lower()+'.png')
def board(title,head,rows,name):
    W,H=612,372; im=Image.new('RGB',(W,H),(21,26,40)); d=ImageDraw.Draw(im)
    d.rectangle([0,0,W,int(H*0.2)],fill=head)
    f=ImageFont.truetype(LG,52); d.text((W/2,H*0.1+2),title,font=f,fill='white',stroke_width=4,stroke_fill=(11,15,26),anchor='mm')
    fb=ImageFont.truetype(B,24)
    y=H*0.25
    for i,(a,b,bar) in enumerate(rows):
        h=int(H*0.72*(0.17 if not bar else 0.25)); d.rounded_rectangle([30,y,W-30,y+h],radius=10,fill=(29,34,50))
        d.text((50,y+h*0.32),a,font=fb,fill='white',anchor='lm'); d.text((W-50,y+h*0.32 if bar else y+h/2),b,font=fb,fill=(255,194,26),anchor='rm')
        if bar:
            d.rectangle([50,y+h*0.72,50+(W-100)*0.7,y+h*0.84],fill=(57,59,66)); d.rectangle([50,y+h*0.72,50+(W-100)*0.7*bar,y+h*0.84],fill=(58,213,255))
        y+=h+H*0.72*0.03
    im.save(O+name+'.png')
board('TOP PLAYERS',(47,124,255),[('1. MuraMitchiRAYA','LV 1',0),('','',0),('','',0),('','',0),('','',0)],'b_top')
board('DAILY QUESTS',(63,191,42),[('Eliminate 35 In One Match','+100',0.2),('Top 3 In 4 Matches','+100',0.32),('Get A 3 Kill Streak','+60',0.44)],'b_dq')
print('ok')
