import sys,subprocess,os
from PIL import Image,ImageDraw
vid,step,start,end=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),int(sys.argv[4])
d=f"fr_{vid}"; os.makedirs(d,exist_ok=True)
ts=list(range(start,end,step))
ims=[]
for t in ts:
    p=f"{d}/{t:05d}.jpg"
    if not os.path.exists(p):
        subprocess.run(["ffmpeg","-v","error","-ss",str(t),"-i",f"vid/{vid}.mp4","-frames:v","1","-q:v","3",p])
    if os.path.exists(p): ims.append((t,Image.open(p).convert("RGB")))
w=int(os.environ.get("W","320"));cols=int(os.environ.get("COLS","4"))
tiles=[]
for t,im in ims:
    h=int(im.height*w/im.width); im=im.resize((w,h)); ImageDraw.Draw(im).text((4,4),f"t={t}",fill=(255,255,0)); tiles.append(im)
h=max(i.height for i in tiles); rows=(len(tiles)+cols-1)//cols
S=Image.new("RGB",(cols*w,rows*h))
for i,im in enumerate(tiles): S.paste(im,((i%cols)*w,(i//cols)*h))
S.save(f"ov_{vid}_{start}.jpg",quality=80)
