import sys
from PIL import Image, ImageFilter
def outline(src,dst,col=(40,22,20),r=12,spark=None):
    im=Image.open(src).convert('RGBA'); a=im.split()[3]
    hard=a.point(lambda v:255 if v>40 else 0)
    d=hard.filter(ImageFilter.MaxFilter(2*r+1)).filter(ImageFilter.GaussianBlur(0.8))
    ol=Image.new('RGBA',im.size,tuple(col)+(255,)); ol.putalpha(d)
    out=Image.alpha_composite(ol,im)
    if spark:
        sx,sy,ss=spark
        sp=Image.open('/tmp/ic/out/spark.png').convert('RGBA').resize((ss,ss),Image.LANCZOS)
        layer=Image.new('RGBA',im.size,(0,0,0,0)); layer.paste(sp,(sx-ss//2,sy-ss//2)); out=Image.alpha_composite(out,layer)
    out.save(dst)
if __name__=='__main__':
    import json
    col=tuple(json.loads(sys.argv[3])) if len(sys.argv)>3 else (40,22,20)
    sp=tuple(json.loads(sys.argv[4])) if len(sys.argv)>4 else None
    outline(sys.argv[1],sys.argv[2],col,spark=sp)
