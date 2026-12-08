# v4 concept boards with glow. python3 c4_board.py <wipdir> <K> <out_png> [sil_png]
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
D, K, OUT = sys.argv[1], sys.argv[2], sys.argv[3]; SIL = sys.argv[4] if len(sys.argv) > 4 else None
info = json.load(open(os.path.join(D, "_log.json"), encoding="utf-8"))["info"]
FD = "/usr/share/fonts/truetype/dejavu/"
f1, f2, f3, f4 = ImageFont.truetype(FD + "DejaVuSans-Bold.ttf", 34), ImageFont.truetype(FD + "DejaVuSans-Bold.ttf", 30), ImageFont.truetype(FD + "DejaVuSans.ttf", 21), ImageFont.truetype(FD + "DejaVuSans.ttf", 17)
KN = {"F": "Fang (база J v5)", "W": "Twin Fang (база L v5)", "S": "Royal Stiletto (база H v4)", "K": "Kunai (база A v3)", "D": "Dragon (база M v5)"}[K]
ids = sorted(int(k) for k in info)
tiles = {0: Image.open(os.path.join(D, "tile_00_base.png")).convert("RGBA")}
glows = {}
for i in ids:
    tiles[i] = Image.open(os.path.join(D, f"tile_{i:02d}.png")).convert("RGBA")
    glows[i] = Image.open(os.path.join(D, f"tile_{i:02d}_glow.png")).convert("RGBA")
bb = None
for im in tiles.values():
    b = im.getchannel("A").getbbox(); bb = b if bb is None else (min(bb[0], b[0]), min(bb[1], b[1]), max(bb[2], b[2]), max(bb[3], b[3]))
m = 40; bb = (max(0, bb[0] - m), max(0, bb[1] - m), bb[2] + m, bb[3] + m); tw, th = bb[2] - bb[0], bb[3] - bb[1]

def lit(i, bg):
    """tile i composited on bg colour with emissive + bloom"""
    im = tiles[i].crop(bb); a = im.getchannel("A")
    out = Image.new("RGB", im.size, bg)
    ol = a.point(lambda p: 255 if p > 20 else 0).filter(ImageFilter.MaxFilter(7))
    out.paste((8, 8, 18), (0, 0), ol)
    if i in glows:
        g = glows[i].crop(bb); ga = g.getchannel("A"); grgb = Image.new("RGB", g.size, (0, 0, 0)); grgb.paste(g.convert("RGB"), (0, 0), ga)
        mask = grgb.convert("L").point(lambda p: 255 if p > 6 else 0)
        rgb = im.convert("RGB")
        hot = ImageChops.screen(Image.blend(rgb, grgb, 0.55), Image.eval(grgb, lambda p: int(p * 0.35)))
        rgb.paste(hot, (0, 0), mask)
        out.paste(rgb, (0, 0), a)
        bl1 = grgb.filter(ImageFilter.GaussianBlur(7)); bl2 = grgb.filter(ImageFilter.GaussianBlur(20)); bl3 = grgb.filter(ImageFilter.GaussianBlur(45))
        bloom = ImageChops.add(ImageChops.add(Image.eval(bl1, lambda p: int(p * 0.9)), Image.eval(bl2, lambda p: int(p * 0.8))), Image.eval(bl3, lambda p: int(p * 0.5)))
        out = ImageChops.screen(out, bloom)
    else:
        out.paste(im.convert("RGB"), (0, 0), a)
    return out

N = len(ids); cols = 3 if N + 1 > 4 else 2
if N + 1 == 6: cols = 3
lab = 86; cw, ch = tw + 20, th + lab + 12; top = 76
rows = (N + 1 + cols - 1) // cols
W, H = cols * cw + 20, top + rows * ch + 10
S = Image.new("RGB", (W, H), (14, 16, 38)); d = ImageDraw.Draw(S)
d.text((20, 18), f"BladeArena — {KN}: концепты v4 «что продаётся» (блокауты с цветом и свечением, один масштаб)", font=f1, fill=(255, 236, 170))
for n, i in enumerate([0] + ids):
    x = 10 + (n % cols) * cw; y = top + (n // cols) * ch
    bg = (40, 34, 62) if i == 0 else (22, 26, 58)
    d.rounded_rectangle((x, y, x + cw - 10, y + ch - 8), 14, fill=bg)
    S.paste(lit(i, bg), (x + 0, y + lab))
    if i == 0: t1, t2, t3 = "БАЗА", KN, "хват и масштаб"
    else: v = info[str(i)]; t1, t2, t3 = f"{i}  {v['name']}", v["ru"], "реф.: " + v.get("ref", "")
    d.text((x + 16, y + 10), t1, font=f2, fill=(255, 210, 90) if i == 0 else (130, 220, 255))
    d.text((x + 24 + d.textlength(t1, font=f2), y + 17), t2, font=f3, fill=(235, 235, 250))
    d.text((x + 16, y + 52), t3[:110], font=f4, fill=(150, 160, 200))
S.save(OUT, optimize=True)
if SIL:
    S2 = Image.new("RGB", (W, H), (255, 255, 255)); d2 = ImageDraw.Draw(S2)
    d2.text((20, 18), f"BladeArena — {KN}: концепты v4 — СИЛУЭТЫ", font=f1, fill=(0, 0, 0))
    for n, i in enumerate([0] + ids):
        x = 10 + (n % cols) * cw; y = top + (n // cols) * ch
        d2.rounded_rectangle((x, y, x + cw - 10, y + ch - 8), 14, fill=(235, 235, 235))
        a = tiles[i].crop(bb).getchannel("A").point(lambda p: 255 if p > 40 else 0)
        S2.paste((0, 0, 0), (x, y + lab), a)
        d2.text((x + 16, y + 10), "БАЗА" if i == 0 else f"{i}  {info[str(i)]['name']}", font=f2, fill=(0, 0, 0))
    S2.save(SIL, optimize=True)
print("ok", W, H)
