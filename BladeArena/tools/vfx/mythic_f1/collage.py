import sys, glob
from PIL import Image, ImageDraw, ImageFont
D = "/tmp/claude-tool-results/"
f = sorted(glob.glob(D + "*/mcp-remote-devices-blob-17956872*.jpg"))
q1, q2, q3 = [x for x in f if "1795687262845" in x or "1795687271400" in x or "1795687278427" in x]
I = {k: Image.open(v).convert("RGB") for k, v in (("q1", q1), ("q2", q2), ("q3", q3))}
tiles = [
 ("q1", 150, "ЭТАЛОН · Frost Demon F1", "одобрен (Sugar Rush 4n)"),
 ("q1", 478, "Oni A · Пепел Они", "F1-слои + A2 огни-кицунэ + T1 пульс"),
 ("q1", 790, "Oni B · Печати и лисий огонь", "F1-слои + B2 печати + пламя"),
 ("q2", 150, "Void A · Туманность-воронка", "F1-слои + S2 вихрь к ядру + T1"),
 ("q2", 475, "Void B · Звёздная бездна", "F1-слои + A2 звёзды + B2 осколки"),
 ("q2", 800, "Mummy A · Песчаная буря", "F1-слои + S2 вихрь песка + B2 скарабеи"),
 ("q2", 1093, "Mummy B · Проклятие гробницы", "F1-слои + X2 капли + T1 + пламя"),
 ("q3", 150, "Honey A · Пыльца и мёд", "F1-слои + X2 мёд + V2/A2 пчёлы"),
 ("q3", 450, "Honey B · Медовое сияние", "F1-слои + T1 соты + B2 пчёлы/соты"),
 ("q3", 790, "Gargoyle A · Тлеющий камень", "F1-слои + T1 лава + X2 капли лавы"),
 ("q3", 1093, "Gargoyle B · Каменные стражи", "F1-слои + V2 мыши + B2 камни"),
]
B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; R = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
F1, F2, FT, FS = ImageFont.truetype(B, 19), ImageFont.truetype(R, 14), ImageFont.truetype(B, 24), ImageFont.truetype(R, 16)
W, H, SC = 300, 200, 1.6
TW, TH = int(W * SC), int(H * SC)
cols = 4
rows = (len(tiles) + cols - 1) // cols
out = Image.new("RGB", (cols * (TW + 8) + 8, 80 + rows * (TH + 58 + 8)), (14, 12, 28))
d = ImageDraw.Draw(out)
d.text((12, 10), "Mythic F1 v1 · 26.11 · в системе Frost Demon F1 / Boo B2 (весь нож окутан) + одобренные блоки B2/X2/T1/S2/V2/A2", font=FT, fill=(235, 235, 255))
d.text((12, 46), "Edit, VFX_Showcase.Mythic_F1_v1 · первый — эталон F1 (тот же код) · ~50–60 частиц на нож", font=FS, fill=(200, 200, 225))
for i, (q, cx, t1, t2) in enumerate(tiles):
    x = 8 + (i % cols) * (TW + 8); y = 80 + (i // cols) * (TH + 58 + 8)
    im = I[q].crop((cx - W // 2, 195, cx + W // 2, 195 + H)).resize((TW, TH), Image.LANCZOS)
    out.paste(im, (x, y + 58))
    col = (120, 220, 255) if i == 0 else (255, 210, 120)
    d.text((x + 6, y + 4), t1, font=F1, fill=col)
    d.text((x + 6, y + 32), t2, font=F2, fill=(220, 220, 240))
    if i == 0: d.rectangle((x, y + 58, x + TW - 1, y + 58 + TH - 1), outline=(120, 220, 255), width=3)
out.save("/tmp/mf/mythic_f1_v1.jpg", quality=90)
print(out.size)
