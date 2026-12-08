import sys,glob,os
from PIL import Image
mode=sys.argv[1]; out=sys.argv[2]; files=sorted(glob.glob(f"*_{mode}.png"))
ims=[Image.open(f).convert("RGB") for f in files]
w=900; h=int(ims[0].height*w/ims[0].width)
cv=Image.new("RGB",(w*2,h*((len(ims)+1)//2)))
for i,im in enumerate(ims): cv.paste(im.resize((w,h)),((i%2)*w,(i//2)*h))
cv.save(out,quality=88); print(files)
