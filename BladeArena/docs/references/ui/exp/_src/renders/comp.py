"""Raster compositing only: places ready-made PNG elements (pack textures / Blender renders),
9-slices them like Roblox ScaleType.Slice, tints like ImageColor3 (multiply), and sets text
with outline like TextLabel+UIStroke. Draws no shapes."""
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
import os

FONTS = "/mnt/user-data/outputs/fonts"


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def load(p):
    return Image.open(p).convert("RGBA")


def trim(im, pad=0):
    bb = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    if not bb:
        return im
    l, t, r, b = bb
    return im.crop((max(0, l - pad), max(0, t - pad), min(im.width, r + pad), min(im.height, b + pad)))


def tint(im, rgb):
    """ImageColor3: multiply RGB, keep alpha."""
    col = Image.new("RGBA", im.size, rgb + (255,))
    out = ImageChops.multiply(im, col)
    out.putalpha(im.getchannel("A"))
    return out


def nine(im, box, size, scale=1.0):
    """ScaleType.Slice. box=(l,t,r,b) slice centre in source px, size=(w,h) target, scale=SliceScale."""
    l, t, r, b = box
    W, H = im.size
    w, h = size
    L, T, R, B = [int(round(v * scale)) for v in (l, t, W - r, H - b)]
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    xs = [(0, l, 0, L), (l, r, L, w - R), (r, W, w - R, w)]
    ys = [(0, t, 0, T), (t, b, T, h - B), (b, H, h - B, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if dx1 <= dx0 or dy1 <= dy0:
                continue
            piece = im.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.LANCZOS)
            out.alpha_composite(piece, (dx0, dy0))
    return out


def fit(im, w=None, h=None):
    if w and h:
        s = min(w / im.width, h / im.height)
    elif w:
        s = w / im.width
    else:
        s = h / im.height
    return im.resize((max(1, int(im.width * s)), max(1, int(im.height * s))), Image.LANCZOS)


def paste(dst, im, xy, anchor="lt", alpha=1.0):
    x, y = xy
    if "c" in anchor[0]:
        x -= im.width // 2
    if anchor[0] == "r":
        x -= im.width
    if anchor[1] == "c":
        y -= im.height // 2
    if anchor[1] == "b":
        y -= im.height
    if alpha < 1:
        im = im.copy()
        im.putalpha(im.getchannel("A").point(lambda a: int(a * alpha)))
    dst.alpha_composite(im, (int(x), int(y)))


def text(dst, xy, s, fnt, fill=(255, 255, 255), stroke=3, stroke_fill=(20, 18, 38), anchor="lt",
         shadow=None, skew=0.0):
    """TextLabel + UIStroke (+ optional drop shadow like a 2nd TextLabel)."""
    pad = stroke + 8
    bb = fnt.getbbox(s, stroke_width=stroke)
    tw, th = bb[2] - bb[0] + pad * 2, bb[3] - bb[1] + pad * 2
    layer = Image.new("RGBA", (tw + 20, th + 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    ox, oy = pad - bb[0], pad - bb[1]
    if shadow:
        d.text((ox + shadow[0], oy + shadow[1]), s, font=fnt, fill=shadow[2], stroke_width=stroke,
               stroke_fill=shadow[2])
    d.text((ox, oy), s, font=fnt, fill=fill, stroke_width=stroke, stroke_fill=stroke_fill)
    layer = trim(layer, 1)
    if skew:
        layer = layer.transform((layer.width + int(layer.height * skew), layer.height), Image.AFFINE,
                                (1, skew, -layer.height * skew, 0, 1, 0), Image.BICUBIC)
    paste(dst, layer, xy, anchor)
    return layer.size


def soft_shadow(im, offset=(0, 6), blur=6, opacity=0.45):
    """Drop shadow from the element's own alpha (like a blurred shadow ImageLabel under it)."""
    a = im.getchannel("A").point(lambda v: int(v * opacity))
    sh = Image.new("RGBA", (im.width + blur * 4, im.height + blur * 4), (0, 0, 0, 0))
    blk = Image.new("RGBA", im.size, (10, 8, 20, 255))
    blk.putalpha(a)
    sh.alpha_composite(blk, (blur * 2, blur * 2))
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    out = Image.new("RGBA", sh.size, (0, 0, 0, 0))
    out.alpha_composite(sh, (offset[0], offset[1]) if offset[0] >= 0 and offset[1] >= 0 else (0, 0))
    out.alpha_composite(im, (blur * 2, blur * 2))
    return out, blur * 2


def hstretch(im, w, h, cap=0.28):
    """Horizontal-only slice (left/right caps keep their shape, middle stretches) - for slanted plates."""
    im = trim(im)
    s = h / im.height
    sc = im.resize((max(1, int(im.width * s)), h), Image.LANCZOS)
    c = int(sc.width * cap)
    if w <= 2 * c:
        return sc.resize((w, h), Image.LANCZOS)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.alpha_composite(sc.crop((0, 0, c, h)), (0, 0))
    out.alpha_composite(sc.crop((sc.width - c, 0, sc.width, h)), (w - c, 0))
    mid = sc.crop((c, 0, sc.width - c, h)).resize((w - 2 * c, h), Image.LANCZOS)
    out.alpha_composite(mid, (c, 0))
    return out


def drop(im, dy=4, blur=4, opacity=0.5):
    """Element + soft drop shadow built from its own alpha; returns same-size-plus-margin image
    with the element at (m, m)."""
    m = blur * 3
    a = im.getchannel("A").point(lambda v: int(v * opacity))
    sh = Image.new("RGBA", im.size, (8, 6, 18, 255)); sh.putalpha(a)
    out = Image.new("RGBA", (im.width + 2 * m, im.height + 2 * m + dy), (0, 0, 0, 0))
    out.alpha_composite(sh, (m, m + dy))
    out = out.filter(ImageFilter.GaussianBlur(blur))
    out.alpha_composite(im, (m, m))
    return out
