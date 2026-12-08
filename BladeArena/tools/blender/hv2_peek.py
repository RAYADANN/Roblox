# quick look: python3 hv2_peek.py <name> <ver> -> /home/claude/HUNT/peek.jpg (hero | side | low)
import sys
from PIL import Image
d="/home/claude/HUNT/docs/references/weapons/hunter_v2/_wip/"
ims=[Image.open(f"{d}{sys.argv[1]}_{sys.argv[2]}_{m}.png").convert("RGB") for m in ("hero","side","low")]
w=sum(i.width for i in ims)//2; cv=Image.new("RGB",(w, ims[0].height//2))
x=0
for i in ims:
    j=i.resize((i.width//2,i.height//2)); cv.paste(j,(x,0)); x+=j.width
cv.save("/home/claude/HUNT/peek.jpg",quality=85)
