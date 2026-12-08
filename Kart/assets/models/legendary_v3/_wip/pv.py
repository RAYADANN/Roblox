import sys
from PIL import Image
n=sys.argv[1]
a=Image.open(f'var{n}/front.png');b=Image.open(f'var{n}/game.png')
c=Image.new('RGB',(a.width+b.width,a.height));c.paste(a,(0,0));c.paste(b,(a.width,0));c.save(f'_wip/v{n}.png')
