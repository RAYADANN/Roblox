# v3 concept boards: concepts.png (colour) + silhouettes.png (black). PIL. Usage: python3 v3_board.py <dir> <F|W|S>
import sys, os, json
from PIL import Image, ImageDraw, ImageFont, ImageFilter
D, K = sys.argv[1], sys.argv[2]; WIP = os.path.join(D, "_wip")
info = json.load(open(os.path.join(WIP, "_log_concepts.json"), encoding="utf-8"))["info"]
FD = "/usr/share/fonts/truetype/dejavu/"
F, FR = FD + "DejaVuSans-Bold.ttf", FD + "DejaVuSans.ttf"
f1, f2, f3 = ImageFont.truetype(F, 34), ImageFont.truetype(F, 28), ImageFont.truetype(FR, 19)
KN = {"F": ("Fang", "J Fang v5 (хват и масштаб)"), "W": ("Twin Fang", "L Twin Fang v5 (хват и масштаб)"), "S": ("Royal Stiletto", "H Royal Stiletto v4 (хват и масштаб)")}[K]
N = 8
tiles = {0: Image.open(os.path.join(WIP, "tile_00_base.png")).convert("RGBA")}
for i in range(1, N + 1): tiles[i] = Image.open(os.path.join(WIP, f"tile_{i:02d}.png")).convert("RGBA")
bb = None
for im in tiles.values():
    b = im.getchannel("A").getbbox()
    bb = b if bb is None else (min(bb[0], b[0]), min(bb[1], b[1]), max(bb[2], b[2]), max(bb[3], b[3]))
m = 22; bb = (max(0, bb[0] - m), max(0, bb[1] - m), bb[2] + m, bb[3] + m)
tw, th = bb[2] - bb[0], bb[3] - bb[1]
names = {0: ("БАЗА", KN[1])}
for k, v in info.items(): names[int(k)] = (f"{int(k)}  {v['name']}", v["ru"])
cols, lab = 3, 48; cw, ch = tw + 20, th + lab + 14; top = 70
def board(sil):
    rows = (N + 1 + cols - 1) // cols
    W, H = cols * cw + 20, top + rows * ch + 10
    bg = (255, 255, 255) if sil else (22, 30, 70)
    S = Image.new("RGB", (W, H), bg); d = ImageDraw.Draw(S)
    d.text((20, 16), f"BladeArena — {KN[0]}: 8 концептов «предмет → нож» v3" + (" — СИЛУЭТЫ" if sil else " (блокауты, плоский цвет, один масштаб)"), font=f1 if not sil else f2, fill=(0, 0, 0) if sil else (255, 236, 170))
    for n, i in enumerate(range(0, N + 1)):
        x = 10 + (n % cols) * cw; y = top + (n // cols) * ch
        cell = (235, 235, 235) if sil else ((34, 46, 100) if i else (48, 40, 70))
        d.rounded_rectangle((x, y, x + cw - 10, y + ch - 8), 14, fill=cell)
        im = tiles[i].crop(bb); a = im.getchannel("A")
        if sil:
            blk = Image.new("RGBA", im.size, (0, 0, 0, 255)); blk.putalpha(a.point(lambda p: 255 if p > 40 else 0)); S.paste(blk, (x + 5, y + lab), blk)
        else:
            ol = a.point(lambda p: 255 if p > 20 else 0).filter(ImageFilter.MaxFilter(7))
            ink = Image.new("RGBA", im.size, (8, 8, 18, 255)); ink.putalpha(ol)
            S.paste(ink, (x + 5, y + lab), ink); S.paste(im, (x + 5, y + lab), im)
        t1, t2 = names[i]
        d.text((x + 16, y + 10), t1, font=f2, fill=(0, 0, 0) if sil else ((255, 210, 90) if i == 0 else (130, 220, 255)))
        d.text((x + 16 + d.textlength(t1, font=f2) + 14, y + 17), t2, font=f3, fill=(60, 60, 60) if sil else (230, 230, 245))
    return S
board(False).save(os.path.join(D, "concepts.png"), optimize=True)
board(True).save(os.path.join(D, "silhouettes.png"), optimize=True)
print("ok", tw, th)
