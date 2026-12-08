import sys
from PIL import Image
names=sys.argv[2:]; cols=4; S=256
rows=(len(names)+cols-1)//cols
c=Image.new('RGBA',(cols*S,rows*S),(36,38,46,255))
for i,n in enumerate(names):
    im=Image.open(f'/tmp/ic/out/{n}.png').convert('RGBA').resize((S,S),Image.LANCZOS)
    c.alpha_composite(im,((i%cols)*S,(i//cols)*S))
c.save(sys.argv[1])
