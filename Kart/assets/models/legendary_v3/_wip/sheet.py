from PIL import Image, ImageDraw, ImageFont
F='/usr/share/fonts/truetype/dejavu/'
fb=ImageFont.truetype(F+'DejaVuSans-Bold.ttf',40); fs=ImageFont.truetype(F+'DejaVuSans.ttf',24); fx=ImageFont.truetype(F+'DejaVuSans.ttf',20)
V=[("1. NEON PHANTOM","Кибер-неон спорткар",["#121319","#3B4150","#19F0FF","#FF2BD6"],"14.5k"),
   ("2. ROCK TITAN","Монстр-трак",["#FF5E14","#24262B","#A7B0BA","#FFD43B"],"14.8k"),
   ("3. STARLINER 62","Ретро-футуризм 60-х",["#7FDCC8","#F3EBD8","#E4EAF0","#FF5E57"],"13.6k"),
   ("4. WARHOUND","Военный / техно",["#5D6B38","#2B3035","#CDB57F","#FF4A1C"],"12.9k"),
   ("5. INFERNO DRAKE","Лава-дракон",["#9E1E19","#1D1718","#EADCC0","#FF7A14"],"12.3k")]
W,H=720,450; head=130; pad=16
S=Image.new('RGB',(5*W+6*pad, head+2*H+3*pad+50),'#1B1C22')
d=ImageDraw.Draw(S)
for i,(n,sub,pal,tri) in enumerate(V):
    x=pad+i*(W+pad)
    d.text((x,18),n,font=fb,fill='#FFFFFF')
    d.text((x,70),sub+"  ·  "+tri+" tris",font=fs,fill='#B9BCC8')
    for k,c in enumerate(pal): d.rectangle([x+W-4*44+k*44,72,x+W-4*44+k*44+36,102],fill=c,outline='#55586A')
    for j,nm in enumerate(('front','game')):
        im=Image.open(f'var{i+1}/{nm}.png').convert('RGB').resize((W,H),Image.LANCZOS)
        S.paste(im,(x,head+j*(H+pad)))
d.text((pad,head+2*H+2*pad+8),"Сверху: 3/4 спереди · снизу: сзади-сверху (игровая камера) · Blender Eevee · колёса отдельными объектами · длина ~12.5–13 studs",font=fx,fill='#8E91A0')
S.save('sheet.png')
print(S.size)
