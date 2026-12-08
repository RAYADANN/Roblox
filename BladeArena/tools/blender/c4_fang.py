# Fang (J v5) concepts v4. pommel u~-0.084, grip -0.065..0.035, guard 0.040..0.070, fang blade 0.065..0.250 (spine straight, belly curved). "*#hex" = glow.
import math

FB = dict(u0=0.066, u1=0.252, wt=0.013, wb=0.024, pt=1.1, pb=0.75, curve=0.004, tipv=0.004)
def fang_f(sc=1.0, inset=0.0):
    u0, u1 = FB["u0"] + inset, FB["u1"] - inset * 2
    def f(u):
        t = min(1.0, max(0.0, (u - u0) / (u1 - u0))); c = FB["curve"] * t * t + FB["tipv"] * t
        return c + FB["wt"] * sc * (1 - t) ** FB["pt"], c - FB["wb"] * sc * (1 - t) ** FB["pb"]
    return f, u0, u1
def fblade(col, d=0.009, sc=1.0, inset=0.0, z=0.0):
    f, u0, u1 = fang_f(sc, inset); return poly(outline_from(f, u0, u1, 60), col, d, z)
def stripes(cols, n, w, slant, d=0.011, sc=1.0, u_from=0.070, u_to=0.236, z=0.0):
    """diagonal candy stripes clipped to the blade outline"""
    f, _, _ = fang_f(sc)
    for k in range(n):
        u = u_from + (u_to - u_from) * k / n; pts_top = []; pts_bot = []
        for j in range(9):
            uu = u + w * j / 8; a, b = f(uu + slant); pts_top.append((uu + slant, a))
        for j in range(9):
            uu = u + w * (8 - j) / 8; a, b = f(uu - slant); pts_bot.append((uu - slant, b))
        poly(pts_top + pts_bot, cols[k % len(cols)], d, z)
def fgrip(col, wrapc, n=5, u0=-0.068, u1=0.040, r=0.0105):
    cyl_u(u0, u1, r, r, col); wraps(u0 + 0.006, u1 - 0.006, r + 0.0008, wrapc, n, 0.004)

def f1_candycane():
    WHT, RED, MINT, HOLLY, BERRY, GOLD = "#FFFFFF", "#E8203A", "*#5AFFC0", "#1F9A4A", "*#FF2A4A", "*#FFD54A"
    # cane hook pommel
    pts = [(-0.060, 0.0)] + [(-0.084 - 0.016 * math.sin(math.radians(a)), 0.016 - 0.016 * math.cos(math.radians(a))) for a in range(0, 200, 20)]
    tube([(u, v, 0) for u, v in pts], 0.0085, WHT)
    for k in range(0, len(pts) - 1, 2): tube([(pts[k][0], pts[k][1], 0.0), (pts[k + 1][0], pts[k + 1][1], 0.0)], 0.0090, RED)
    cyl_u(-0.064, 0.040, 0.0100, 0.0100, WHT)
    for k in range(7): helix(-0.062 + k * 0.015, -0.054 + k * 0.015, 0.0103, 0.0103, 0.5, 0.0030, RED, n=14)
    # holly + bow + bell guard
    for s in (1, -1):
        for a in (35, 75):
            aa = math.radians(a) * s; cu, cv = 0.050 + 0.020 * math.cos(aa), 0.022 * math.sin(aa)
            poly([(0.050, 0.0), (cu - 0.006, cv * 0.6), (cu, cv), (cu + 0.006, cv * 0.6)], HOLLY, 0.008)
    for u, v in ((0.046, 0.008), (0.052, 0.012), (0.049, 0.002)): sphere(u, v, 0.0042, BERRY, z=0.006)
    poly([(0.052, 0.0), (0.040, 0.016), (0.036, 0.006)], RED, 0.012, z=0.008); poly([(0.052, 0.0), (0.040, -0.016), (0.036, -0.006)], RED, 0.012, z=0.008)
    sphere(0.060, -0.018, 0.0075, GOLD); box(0.054, 0.070, -0.010, 0.010, RED, 0.016)
    # peppermint blade: white with red + mint diagonal stripes, mint glowing edge
    grad(fblade(MINT, 0.008, 1.12), [(0, "#5AFFC0"), (1, "#C8FFF0")], "u")
    fblade(WHT, 0.010)
    stripes([RED, RED, "*#5AFFC0"], 9, 0.009, 0.010, 0.012)
    return dict(name="Candy Cane", ru="Леденцовая трость", img="рождественская мятная трость: клинок-клык — белый леденец в красные и мятные косые полосы с мятным сияющим кантом; навершие — изогнутый крючок трости; гарда — остролист с ягодами, красный бант и золотой бубенчик", move="полосы «бегут» по клинку как вращение леденца, бубенчик качается, мятный кант мерцает", col="белый + красный + мятный неон", ref="Rivals Candy Cane (Legendary нож), MM2 Gingerscythe (полосатая трость), сезон")

def f2_medusa():
    SKIN, SKIN2, SNK, SNK2, GOLD, EYE, STONE, STONE2, CRACK = "#6AC86A", "#3E8E4E", "#3AA05A", "#1E6A3A", "#F2C030", "*#E8FF4A", "#8A8C9A", "#5E6070", "*#3AFF8A"
    # serpent-head pommel
    poly([(-0.068, 0.010), (-0.088, 0.012), (-0.100, 0.004), (-0.100, -0.004), (-0.088, -0.012), (-0.068, -0.010)], GOLD, 0.018)
    disc(-0.088, 0.005, 0.0022, EYE, 0.004, z=0.010); poly([(-0.100, 0.001), (-0.108, 0.004), (-0.106, 0.0), (-0.108, -0.004), (-0.100, -0.001)], "#E8203A", 0.003)
    cyl_u(-0.068, 0.036, 0.0105, 0.0105, SNK2); helix(-0.066, 0.034, 0.011, 0.011, 4, 0.0042, SNK, n=80)
    # gorgon head guard: face + crown + snake hair radiating up and down
    for s in (1, -1):
        for k, (du, L, bend, hd) in enumerate(((-0.016, 0.034, 0.012, -1), (0.000, 0.044, -0.012, 1), (0.016, 0.036, 0.012, 1))):
            p0 = (0.050 + du, s * 0.016); p1 = (0.050 + du + bend, s * (0.016 + L * 0.5)); p2 = (0.050 + du - bend * 0.3, s * (0.016 + L))
            tube([(*p0, 0), (*p1, 0), (*p2, 0)], [0.0058, 0.0048, 0.0040], "#4AC84A")
            hu = p2[0] + hd * 0.006; sphere(hu, p2[1], 0.0068, SNK2, s=(1.5, 1, 0.8)); disc(hu + hd * 0.003, p2[1] + s * 0.002, 0.0018, EYE, 0.003, z=0.006)
            poly([(hu + hd * 0.009, p2[1]), (hu + hd * 0.015, p2[1] + 0.002), (hu + hd * 0.013, p2[1]), (hu + hd * 0.015, p2[1] - 0.002)], "#E8203A", 0.002)
    sphere(0.052, 0.0, 0.023, SKIN, s=(0.9, 1, 0.6))
    ring(0.052, 0.0, 0.024, 0.004, GOLD, 0.008, z=0.006, a0=40, a1=320, segs=20)
    for v in (0.006, -0.006): poly([(0.054, v * 1.2), (0.062, v * 1.4), (0.060, v * 0.6)], EYE, 0.004, z=0.012)
    poly([(0.044, -0.003), (0.046, 0.003), (0.040, 0.0)], "#9A1A3A", 0.004, z=0.012)
    disc(0.040, 0.0, 0.0035, "#3AFFD0", 0.004, z=0.013)
    # petrified blade: stone, cracks glowing emerald; tip turned to gold
    grad(fblade(STONE, 0.010), [(0, "#9A9CAA"), (0.75, "#6E7080"), (0.85, "#F2C030"), (1, "#FFE88A")], "u")
    for pts in ([(0.075, -0.004), (0.100, 0.002), (0.120, -0.006), (0.150, 0.0), (0.180, -0.004), (0.205, 0.0)], [(0.100, 0.002), (0.108, -0.014)], [(0.150, 0.0), (0.158, -0.012)]):
        tube([(u, v, 0.006) for u, v in pts], 0.0014, CRACK)
    for u, v in ((0.090, 0.006), (0.135, -0.014), (0.170, 0.004)): disc(u, v, 0.003, STONE2, 0.003, z=0.006)
    return dict(name="Medusa", ru="Медуза Горгона", img="голова Горгоны: гарда — зелёное лицо с золотой диадемой и светящимися жёлтыми глазами, вверх и вниз извиваются 8 змей-волос; клинок — окаменевший (серый камень с изумрудными трещинами), остриё уже превратилось в золото; рукоять обвита змеёй, навершие — золотая змеиная голова", move="змеи шевелятся и шипят, глаза вспыхивают (на броске — «окаменяющая» вспышка), трещины пульсируют", col="зелёный + камень + золото + жёлто-зелёный неон", ref="наши Gargoyle/Kraken/Mummy (монстры одобрены), RA Abyssal (существо-миф)")

def f3_sunset():
    IND, PUR, CLOUD, CLOUD2, SUN, RAY, GOLD = "#2A1E6A", "#6A2A9A", "#B05AC8", "#E07AB8", "*#FFD23A", "*#FF8A2A", "#F2C030"
    for u, v, r in ((-0.084, 0.0, 0.012), (-0.092, 0.008, 0.008), (-0.092, -0.008, 0.008), (-0.076, 0.009, 0.007)): sphere(u, v, r, CLOUD, s=(1, 1, 0.7))
    fgrip(IND, GOLD, 5)
    # half-sun guard with rays + purple clouds in front
    for k in range(11):
        a = math.radians(-100 + 200 * k / 10); L = 0.040 if k % 2 == 0 else 0.030
        poly([(0.052 + 0.006 * math.sin(a), -0.006 * math.cos(a)), (0.052 + L * math.cos(a) * 0.45, L * math.sin(a)), (0.052 - 0.006 * math.sin(a), 0.006 * math.cos(a))], RAY, 0.006, z=-0.004)
    grad(disc(0.052, 0.0, 0.020, SUN, 0.014), [(0, "#FFF2A0"), (0.5, "#FFC83A"), (1, "#FF7A2A")], "r")
    for u, v, r, c in ((0.044, -0.016, 0.009, CLOUD), (0.054, -0.020, 0.008, CLOUD2), (0.064, -0.016, 0.009, CLOUD), (0.040, 0.020, 0.007, CLOUD2), (0.050, 0.024, 0.006, CLOUD)):
        sphere(u, v, r, c, z=0.008, s=(1.3, 1, 0.6))
    # sky-gradient fang blade, glowing warm edge
    grad(fblade("*#FF9A3A", 0.008, 1.12), [(0, "#FF5AA0"), (0.6, "#FF9A3A"), (1, "#FFE65A")], "u")
    grad(fblade(IND, 0.011), [(0, "#2A1E6A"), (0.35, "#8A2AA0"), (0.65, "#FF4A7A"), (1, "#FFB03A")], "u")
    for u, v in ((0.090, 0.004), (0.110, -0.006), (0.100, -0.012), (0.125, 0.002)): star(u, v, 0.0028, 0.001, 4, "*#FFFFFF", 0.004, z=0.008)
    tube([(0.140, -0.010, 0.008), (0.180, -0.006, 0.008), (0.210, -0.002, 0.008)], 0.0018, "*#FFE65A")
    return dict(name="Sunset", ru="Закат", img="закатное небо: клинок-клык — градиент ночь→пурпур→розовый→золотой со звёздами у основания и солнечной полосой у острия; гарда — сияющее солнце с лучами, наполовину закрытое сиреневыми облаками; навершие — облако", move="лучи солнца вращаются, градиент клинка медленно «перетекает» (день↔ночь), звёзды мерцают", col="индиго + пурпур + розовый + золото", ref="MM2 Sunrise/Sunset (Chroma — топ-15 по цене 2026), Blade Ball Sunburst Axe")

def f4_spider():
    BLK, BLK2, PUR, RED, WEB, VEN, EYE = "#16121E", "#2E2240", "#4A2A6A", "*#FF2A3A", "*#B8FF4A", "*#7CFF3A", "*#FF3A4A"
    # web-disc pommel
    disc(-0.086, 0.0, 0.016, BLK2, 0.008)
    for k in range(6): a = math.pi * k / 3; tube([(-0.086, 0.0, 0.005), (-0.086 + 0.015 * math.cos(a), 0.015 * math.sin(a), 0.005)], 0.0008, WEB)
    for r in (0.006, 0.011): ring(-0.086, 0.0, r, 0.0012, WEB, 0.003, z=0.005)
    fgrip(BLK, PUR, 6)
    # spider body on the guard, 8 legs arching up/down along the knife
    for s in (1, -1):
        for k, (u0, du) in enumerate(((0.040, -0.030), (0.048, -0.012), (0.056, 0.010), (0.064, 0.030))):
            tube([(u0, s * 0.008, 0.0), (u0 + du * 0.4, s * 0.036, 0.0), (u0 + du, s * 0.034, 0.0), (u0 + du * 1.15, s * 0.018, 0.0)], [0.0030, 0.0028, 0.0022, 0.0012], BLK2)
    sphere(0.040, 0.0, 0.017, BLK, s=(1.2, 1, 0.8)); sphere(0.062, 0.0, 0.010, BLK2)
    poly([(0.034, 0.008), (0.046, 0.0), (0.034, -0.008), (0.040, 0.0)], RED, 0.004, z=0.014); poly([(0.046, 0.008), (0.034, 0.0), (0.046, -0.008), (0.040, 0.0)], RED, 0.004, z=0.014)
    for u, v in ((0.068, 0.004), (0.068, -0.004), (0.071, 0.0018), (0.071, -0.0018)): disc(u, v, 0.0016, EYE, 0.003, z=0.010)
    # dark purple blade with glowing web + venom edge drips
    grad(fblade(VEN, 0.008, 1.10), [(0, "#7CFF3A"), (1, "#D8FF6A")], "u")
    grad(fblade(BLK2, 0.011), [(0, "#4A2A6A"), (1, "#1A1028")], "u")
    hub = (0.100, 0.0)
    for a in (-150, -110, -60, -20, 20, 60):
        r = math.radians(a); tube([(hub[0], hub[1], 0.007), (hub[0] + 0.12 * math.cos(r) * 0.7, 0.02 * math.sin(r) * 1.0, 0.007)], 0.0007, WEB)
    for k in range(4):
        u = 0.115 + k * 0.025; f, _, _ = fang_f(); a, b = f(u); tube([(u, a * 0.7, 0.007), (u + 0.006, 0.0, 0.007), (u, b * 0.7, 0.007)], 0.0007, WEB)
    for u, L in ((0.120, 0.010), (0.160, 0.008), (0.195, 0.006)):
        f, _, _ = fang_f(); a, b = f(u); tube([(u, b, 0.0), (u - 0.001, b - L, 0.0)], [0.0018, 0.0026], VEN)
    return dict(name="Spider Queen", ru="Королева пауков", img="хэллоуинская паучиха: на гарде сидит чёрная паучиха с красными «песочными часами» и 8 лапами, обхватившими нож; клинок — тёмно-фиолетовый с паутиной из светящихся нитей и ядовитым кислотным кантом, с кромки свисают капли яда; навершие — диск-паутина", move="лапы перебирают, капли яда растут и срываются, паутина мерцает", col="чёрный + фиолет + кислотно-лаймовый + красный", ref="Blade Ball Venomweaver (топ-10 мечей), RA Coven (ведьмовство, Legendary); РИСК: «животное» — экспериментальный")

def f5_teddy():
    PINK, PINK2, CREAM, BROWN, HEART, SPR = "#FF9ACB", "#FF6AAE", "#FFF2E4", "#C88A6A", "*#FF3A8A", ["#4AD8FF", "#FFE14A", "#7CFF7A", "#FFFFFF", "#B07AFF"]
    # heart pommel
    poly([(-0.072, 0.0), (-0.082, 0.012), (-0.094, 0.010), (-0.098, 0.0), (-0.094, -0.010), (-0.082, -0.012)], HEART, 0.014)
    cyl_u(-0.068, 0.040, 0.0105, 0.0105, CREAM)
    for k in range(6): helix(-0.066 + k * 0.018, -0.054 + k * 0.018, 0.0108, 0.0108, 0.5, 0.0030, PINK2, n=14)
    # teddy-bear head guard with ears up/down, heart nose
    for s in (1, -1): disc(0.052, s * 0.022, 0.009, BROWN, 0.012, z=-0.002); disc(0.052, s * 0.022, 0.005, PINK, 0.004, z=0.005)
    disc(0.054, 0.0, 0.020, BROWN, 0.018); disc(0.060, 0.0, 0.009, "#F2D2B8", 0.006, z=0.009)
    for v in (0.008, -0.008): disc(0.050, v, 0.0028, "#1A1020", 0.004, z=0.010)
    poly([(0.064, 0.0), (0.060, 0.004), (0.058, 0.0), (0.060, -0.004)], HEART, 0.004, z=0.013)
    # frosted pink blade: icing drip along the spine, sprinkles, glowing pink edge
    fblade("*#FF6AB8", 0.008, 1.10)
    grad(fblade(PINK, 0.011), [(0, "#FFB8DC"), (1, "#FF7AC0")], "v")
    f, u0, u1 = fang_f()
    top = [(u, f(u)[0]) for u in [u0 + (u1 - u0) * k / 40 for k in range(41)]]
    drip = [(u, v - (0.006 if k % 6 in (2, 3) else 0.002) * (1 - k / 40)) for k, (u, v) in enumerate(top)]
    poly(top + list(reversed(drip)), CREAM, 0.013)
    for k in range(14):
        u = 0.078 + k * 0.011; a, b = f(u); v = b * 0.5 + (0.003 if k % 2 else -0.004)
        box(u, u + 0.004, v, v + 0.0014, SPR[k % 5], 0.003, z=0.007)
    for u, v in ((0.105, -0.008), (0.160, -0.006)): poly([(u, v), (u - 0.004, v + 0.004), (u - 0.007, v + 0.002), (u - 0.007, v - 0.001), (u, v - 0.006), (u + 0.007, v - 0.001), (u + 0.007, v + 0.002), (u + 0.004, v + 0.004)], HEART, 0.003, z=0.008)
    return dict(name="Sweet Teddy", ru="Сладкий мишка", img="десерт-мишка: гарда — плюшевая голова мишки с ушками вверх-вниз и носом-сердечком; клинок — в розовой глазури, по обуху стекает белый крем, сверху цветная посыпка и сердечки, кромка светится розовым; рукоять — крем-спираль, навершие — сияющее сердце", move="мишка кивает головой, сердечки пульсируют, посыпка искрится", col="розовый + крем + коричневый мишка + цветная посыпка", ref="MM2 Sweet/Treat (Godly, Valentine 2026 — мишка + глазурь), Heartblade")

def f6_pumpkinking():
    ORG, ORG2, PUR, PUR2, GOLD, FACE, VINE = "#FF8A1A", "#C85A0A", "#4A1E6A", "#7A3AA8", "#F2C030", "*#E8FF3A", "*#B05AFF"
    # stem + leaf pommel
    tube([(-0.066, 0.0, 0), (-0.082, 0.004, 0), (-0.092, 0.012, 0), (-0.098, 0.006, 0)], [0.008, 0.007, 0.005, 0.003], "#3A6A2A")
    poly([(-0.080, -0.002), (-0.092, -0.016), (-0.100, -0.008)], "#4A9A3A", 0.006)
    cyl_u(-0.066, 0.034, 0.0105, 0.0105, PUR); helix(-0.064, 0.032, 0.0115, 0.0115, 3, 0.0030, "#3A6A2A", n=60)
    # jack-o'-lantern (top = +v) with golden crown on top
    for du, r, c in ((-0.014, 0.020, ORG2), (0.014, 0.020, ORG2), (-0.007, 0.024, ORG), (0.007, 0.024, ORG), (0.0, 0.026, ORG)):
        sphere(0.050 + du, 0.0, r, c, s=(0.75, 0.9, 0.7))
    for u in (0.042, 0.058): poly([(u - 0.006, 0.004), (u + 0.006, 0.004), (u, 0.012)], FACE, 0.004, z=0.019)
    poly([(0.050, -0.001), (0.047, 0.003), (0.053, 0.003)], FACE, 0.004, z=0.019)
    poly([(0.036, -0.008), (0.040, -0.016), (0.044, -0.010), (0.048, -0.018), (0.052, -0.010), (0.056, -0.018), (0.060, -0.010), (0.064, -0.016), (0.064, -0.008), (0.050, -0.012)], FACE, 0.004, z=0.019)
    crown = [(0.034, 0.020), (0.066, 0.020), (0.068, 0.040), (0.060, 0.030), (0.055, 0.044), (0.050, 0.032), (0.045, 0.044), (0.040, 0.030), (0.032, 0.040)]
    poly(crown, GOLD, 0.014)
    for u, c in ((0.040, "*#FF2A6A"), (0.050, "*#3AE8FF"), (0.060, "*#FF2A6A")): disc(u, 0.025, 0.0028, c, 0.004, z=0.008)
    box(0.026, 0.034, -0.012, 0.012, GOLD, 0.016)
    # purple blade with glowing vine-runes, gold tip
    grad(fblade(VINE, 0.008, 1.10), [(0, "#B05AFF"), (1, "#FFD54A")], "u")
    grad(fblade(PUR, 0.011), [(0, "#4A1E6A"), (0.8, "#7A3AA8"), (0.9, "#F2C030"), (1, "#FFE88A")], "u")
    pts = [(0.075 + 0.12 * t, 0.010 * math.sin(t * math.pi * 3) - 0.004, 0.007) for t in [k / 24 for k in range(25)]]
    tube(pts, 0.0016, "*#E8FF3A")
    for k in (4, 10, 16, 22): u, v, z = pts[k]; poly([(u, v), (u + 0.006, v + 0.006 * (1 if k % 4 else -1)), (u + 0.010, v)], "*#E8FF3A", 0.004, z=0.008)
    return dict(name="Pumpkin King", ru="Король тыкв", img="король Хэллоуина: гарда — тыква-фонарь со светящимся лицом в золотой короне; клинок — пурпурный, по нему вьётся светящаяся лоза, остриё золотое; рукоять обвита лозой, навершие — хвостик тыквы с листом", move="лицо тыквы мерцает как свеча, лоза «прорастает» к острию, корона блестит", col="оранжевый + пурпур + золото + жёлто-зелёный огонь", ref="MM2 Emberscythe (Ancient 2026, тыква + пурпур + золото), Arsenal Horseman; отличие от отклонённой «Тыквы-факела» — корона и пурпур-золото")

FANG = [f1_candycane, f2_medusa, f3_sunset, f4_spider, f5_teddy, f6_pumpkinking]
