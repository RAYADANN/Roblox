# Builds docs/references/3d_previews_v3/00_overview.jpg from the v3 previews (python3 + Pillow).
from PIL import Image, ImageDraw, ImageFont
import glob, os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "docs", "references", "3d_previews_v3"))
fp = [f for f in glob.glob('/usr/share/fonts/**/*.ttf', recursive=True) if 'Bold' in f and ('DejaVuSans' in f or 'Liberation' in f)]
F = ImageFont.truetype(fp[0], 30) if fp else ImageFont.load_default()


def tile(n, w, h, label):
    im = Image.open(n + '.png').convert('RGB'); im = im.resize((w, int(im.height * w / im.width)), Image.LANCZOS)
    if im.height > h: im = im.crop((0, (im.height - h) // 2, w, (im.height - h) // 2 + h))
    d = ImageDraw.Draw(im); tw = d.textlength(label, font=F)
    d.rounded_rectangle((10, 10, 24 + tw, 52), 8, fill=(255, 255, 255)); d.text((17, 13), label, font=F, fill=(30, 30, 40))
    return im


rows = [[('door_common_A', 'Common A - Stone Gate'), ('door_common_B', 'Common B - Tree Gate'),
         ('door_mythic_A', 'Mythic A - Void Rift'), ('door_mythic_B', 'Mythic B - Celestial Crown')],
        [('door_rarity_lineup', 'Doors: Common A / Rare / Epic / Legendary / Mythic A (closed, Portal off)')],
        [('door_rarity_lineup_alt', 'Doors: Common B / Rare / Epic / Legendary / Mythic B')],
        [('door_mythic_A_night', 'Mythic A at night (neon)'), ('door_mythic_B_night', 'Mythic B at night (neon)'),
         ('lootbox_A', 'Lootbox A - rarity colours'), ('lootbox_B', 'Lootbox B - Forest green')],
        [('lootbox_A_rarity_lineup', 'Lootbox A: Common / Rare / Epic / Legendary / Mythic')],
        [('lootbox_B_rarity_lineup', 'Lootbox B: Common / Rare / Epic / Legendary / Mythic')]]
W = 2000; ims = []
for r in rows:
    w = W // len(r); h = w if len(r) > 1 else 10 ** 4
    ts = [tile(n, w, h, l) for n, l in r]
    row = Image.new('RGB', (W, max(t.height for t in ts)), 'white')
    for i, t in enumerate(ts): row.paste(t, (i * w, 0))
    ims.append(row)
S = Image.new('RGB', (W, sum(i.height for i in ims)), 'white'); y = 0
for i in ims: S.paste(i, (0, y)); y += i.height
S.save('00_overview.jpg', quality=88); print(S.size)
