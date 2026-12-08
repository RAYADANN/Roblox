# Сборка атласов 2x2 (1024) и одиночных (512) из рендеров; мягкий край альфы (1.2 px), центрирование по альфе.
import os, colorsys
from PIL import Image, ImageFilter
R = "/home/claude/vfx7/render"
O = "/home/claude/vfx7/out"
os.makedirs(O, exist_ok=True)


def load(name, pad=0.06):
    im = Image.open(os.path.join(R, name + ".png")).convert("RGBA")
    bb = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
    im = im.crop(bb)
    w, h = im.size
    s = int(max(w, h) * (1 + 2 * pad))
    c = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    c.paste(im, ((s - w) // 2, (s - h) // 2))
    return c


def soften(im):
    a = im.getchannel("A").filter(ImageFilter.GaussianBlur(1.2))
    im.putalpha(a)
    return im


def hue(im, shift):
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if s > 0.25:
                h = (h + shift) % 1
            r, g, b = colorsys.hsv_to_rgb(h, s, v)
            px[x, y] = (int(r * 255), int(g * 255), int(b * 255), a)
    return im


def single(name, out, size=512):
    soften(load(name).resize((size, size), Image.LANCZOS)).save(os.path.join(O, out + ".png"))


def grid(names, out, cell=512):
    c = Image.new("RGBA", (cell * 2, cell * 2), (0, 0, 0, 0))
    for i, n in enumerate(names):
        im = n if isinstance(n, Image.Image) else load(n)
        im = soften(im.resize((cell, cell), Image.LANCZOS))
        c.paste(im, ((i % 2) * cell, (i // 2) * cell))
    c.save(os.path.join(O, out + ".png"))


grid(["candy_pink", "candy_mint", "candy_lemon", "lollipop"], "fx7_sweets")
g = load("gummy_red")
grid(["gummy_red", "gummy_green", hue(load("gummy_red"), 0.1), hue(load("gummy_red"), 0.78)], "fx7_gummy")
grid(["sprinkle_0", "sprinkle_1", "sprinkle_2", "sprinkle_3"], "fx7_sprinkles")
grid(["shaving_0", "shaving_1", "chip_0", "chip_1"], "fx7_wood")
grid(["helmet_0", "helmet_1", "shield_0", "shield_1"], "fx7_relics")
grid(["banner_0", "banner_1", "banner_2", "banner_3"], "fx7_banner")
grid(["crystal_0", "crystal_1", "crystal_2", "crystal_3"], "fx7_crystal")
grid(["rift_0", "rift_1", "rift_2", "rift_3"], "fx7_rift")
grid(["ghost_0", "ghost_1", "ghost_2", "ghost_3"], "fx7_ghosts")
single("oil_drop", "fx7_oil", 256)
single("wax_drop", "fx7_wax", 256)
single("laurel_gold", "fx7_laurel")
single("boo", "fx7_boo")
single("ecto", "fx7_ecto", 256)
im = Image.open(os.path.join(R, "rainbow.png")).convert("RGBA")
im.resize((512, 512), Image.LANCZOS).save(os.path.join(O, "fx7_rainbow.png"))
print(sorted(os.listdir(O)))
