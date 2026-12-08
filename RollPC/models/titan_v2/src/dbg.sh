#!/bin/bash
# dbg.sh VAR -> 3 flat-lit views montage
cd /home/claude/tv2
for v in hero side test; do [ -n "$3" ] && v=$v;  DEBUG=1 HAZE=0 /tmp/bv/bin/python render.py $1 $v out/$1_d_$v.png 8 480x400 >/dev/null 2>&1 & done; wait
/tmp/bv/bin/python -c "
from PIL import Image;import sys
ims=[Image.open('out/$1_d_%s.png'%v) for v in ('hero','side','test')]
W=sum(i.size[0] for i in ims);m=Image.new('RGB',(W,400));x=0
for i in ims: m.paste(i,(x,0));x+=i.size[0]
m.save('out/$1_dbg_$2.png')"
