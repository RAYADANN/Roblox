from PIL import Image, ImageDraw, ImageFont
O = "/mnt/user-data/outputs/vfx7/img/"
F = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
f1 = ImageFont.truetype(F, 30); f2 = ImageFont.truetype(F, 22)
BOX = (240, 100, 1000, 660)
TW, TH = 600, 442
def tile(fn, title, sub):
    im = Image.open(O + fn).convert("RGB").crop(BOX).resize((TW, TH), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, TW, 44), fill=(10, 12, 20))
    d.text((12, 7), title, font=f1, fill=(255, 255, 255))
    d.text((12, TH - 32), sub, font=f2, fill=(200, 205, 225))
    return im
refs = [("vfx_v7_ref_Grave.jpg", "ЭТАЛОН v5 · Grave", "черепа и кресты"), ("vfx_v7_ref_Galaxy.jpg", "ЭТАЛОН v5 · Galaxy", "звёзды и туманность")]
v7 = [("vfx_v7_7_SugarRush.jpg", "Sugar Rush", "конфеты, мишки, посыпка, сердечки"),
      ("vfx_v7_1_Ripper.jpg", "Ripper", "щепки вперёд, искры, выхлоп, масло"),
      ("vfx_v7_2_Chandelier.jpg", "Chandelier", "свечи, капли воска, призмы, радуга"),
      ("vfx_v7_3_Rift.jpg", "Rift", "осколки реальности в разлом, руны"),
      ("vfx_v7_4_Legion.jpg", "Legion", "шлем/щит-призраки, знамя, лавр, угли"),
      ("vfx_v7_5_Prism_RoseOpal.jpg", "Rainbow Crystal (Rose Opal)", "осколки в цвет, преломления"),
      ("vfx_v7_6_FrostDemon.jpg", "Frost Demon", "снежинки, ледяные осколки, руны"),
      ("vfx_v7_8_Boo.jpg", "Boo", "призрачки, BOO!, эктоплазма, огоньки")]
W = TW * 4 + 50; H = 70 + TH + 30 + TH * 2 + 20 + 20
c = Image.new("RGB", (W, H), (22, 24, 34))
d = ImageDraw.Draw(c)
d.text((14, 16), "BladeArena · VFX v7 — тематические частицы-объекты (Play, качество 21). Сверху — эталоны v5.", font=f1, fill=(255, 220, 120))
x0 = (W - TW * 2 - 10) // 2
for i, r in enumerate(refs):
    c.paste(tile(*r), (x0 + i * (TW + 10), 70))
y = 70 + TH + 30
for i, r in enumerate(v7):
    c.paste(tile(*r), (10 + (i % 4) * (TW + 10), y + (i // 4) * (TH + 10)))
c.save(O + "vfx_v7_all.jpg", quality=88)
print(c.size)
