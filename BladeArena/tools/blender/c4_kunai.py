# Kunai (A v3) concepts v4. Ring centre u=-0.087 (R~0.019), grip -0.065..0.050, guard 0.052..0.080, blade 0.080..0.221 (half-width ~0.030). "*#hex" = glow.
import math

def kring(R, w, col, d=0.010, z=0.0, cu=-0.087):
    return ring(cu, 0.0, R, w, col, d, z)

def kgrip(col, wrapc, n=6, u0=-0.066, u1=0.052, r=0.0105):
    cyl_u(u0, u1, r, r, col); wraps(u0 + 0.006, u1 - 0.006, r + 0.0008, wrapc, n, 0.004)

def leaf(u0, u1, w, col, d=0.010, z=0.0, p=0.75, bulge=0.35):
    """kunai leaf: widens quickly to w at bulge, tapers to tip"""
    def f(u):
        t = min(1.0, max(0.0, (u - u0) / (u1 - u0)))
        h = w * (t / bulge) ** 0.6 if t < bulge else w * ((1 - t) / (1 - bulge)) ** p
        h = max(h, 0.004 * (1 - t)) if t < 0.02 else h
        return h, -h
    return poly(outline_from(f, u0, u1, 60), col, d, z)

def k1_gingerbread():
    GB, GB2, ICE, RED, GRN, WHT, PINK, CHOC = "#C8783A", "#8A4A22", "*#FFF6E8", "*#FF3B5C", "*#3BE67A", "#FFFFFF", "*#FF8FC8", "#4A2414"
    # cookie ring pommel with pink icing + sprinkles
    kring(0.021, 0.010, GB, 0.012); kring(0.019, 0.006, PINK, 0.004, z=0.007)
    for k in range(8):
        a = 2 * math.pi * k / 8; box(-0.087 + 0.016 * math.cos(a) - 0.002, -0.087 + 0.016 * math.cos(a) + 0.002, 0.016 * math.sin(a) - 0.001, 0.016 * math.sin(a) + 0.001, ["#FFE14A", "#4AD8FF", "#FFFFFF"][k % 3], 0.003, z=0.010)
    # candy-cane striped grip
    cyl_u(-0.066, 0.050, 0.0105, 0.0105, WHT.lstrip("*"))
    for k in range(7): helix(-0.064 + k * 0.016, -0.056 + k * 0.016, 0.0108, 0.0108, 0.5, 0.0028, "#E8203A", n=16)
    # gingerbread man = cross-guard (head up, legs down, arms along the knife)
    sphere(0.062, 0.0, 0.016, GB, s=(1, 1, 0.55))
    disc(0.062, 0.030, 0.011, GB, 0.014)                                    # head
    poly([(0.054, -0.012), (0.050, -0.040), (0.058, -0.042), (0.062, -0.018), (0.066, -0.042), (0.074, -0.040), (0.070, -0.012)], GB, 0.014)  # legs
    poly([(0.046, 0.008), (0.034, 0.016), (0.032, 0.008), (0.046, -0.002)], GB, 0.012); poly([(0.078, 0.008), (0.090, 0.016), (0.092, 0.008), (0.078, -0.002)], GB, 0.012)
    for u in (0.058, 0.066): disc(u, 0.032, 0.0022, CHOC, 0.003, z=0.008)
    ring(0.062, 0.030, 0.006, 0.0016, ICE, 0.003, z=0.008, a0=200, a1=340, segs=12)
    for v, c in ((0.004, RED), (-0.004, GRN)): disc(0.062, v, 0.0028, c, 0.004, z=0.009)
    for (a, b) in (((0.036, 0.014), (0.040, 0.008)), ((0.088, 0.014), (0.084, 0.008)), ((0.052, -0.036), (0.058, -0.036)), ((0.066, -0.036), (0.072, -0.036))):
        tube([(a[0], a[1], 0.008), (b[0], b[1], 0.008)], 0.0012, ICE)
    # gingerbread blade with icing edge (scalloped) + gumdrops
    leaf(0.080, 0.222, 0.031, ICE, 0.009)
    leaf(0.083, 0.214, 0.026, GB, 0.012)
    for k in range(7):
        u = 0.090 + k * 0.016; tube([(u, 0.010, 0.007), (u + 0.008, -0.010, 0.007)] if k % 2 else [(u, -0.010, 0.007), (u + 0.008, 0.010, 0.007)], 0.0014, ICE)
    for u, v, c in ((0.110, 0.012, RED), (0.140, -0.010, GRN), (0.170, 0.006, RED), (0.122, -0.014, "*#FFD23A")):
        sphere(u, v, 0.0048, c, z=0.006, s=(1, 1, 0.8))
    return dict(name="Gingerbread", ru="Пряничный", img="рождественский пряник: гарда — пряничный человечек (голова вверх, ножки вниз, ручки вдоль ножа) с глазурью и пуговицами-мармеладками; клинок — пряник с белой глазурью-кантом, зигзагом и светящимися мармеладками; рукоять — леденцовая трость; кольцо — пончик с розовой глазурью и посыпкой", move="человечек машет ручкой, мармеладки мерцают как гирлянда", col="имбирный коричневый + белая глазурь + красный/зелёный неон", ref="MM2 Gingerscope/Gingerscythe (Ancient, Christmas), сезон")

def k2_kitsune():
    WHT, RED, GOLD, NAVY, FIRE, FIRE2, BLK, TAIL = "#F6F2EA", "#E0283A", "#F2C030", "#14183A", "*#3AB8FF", "*#9AF0FF", "#1A1220", "#FFFFFF"
    # nine tails fanning out from the ring pommel
    kring(0.018, 0.006, RED, 0.010)
    for k in range(9):
        a = math.radians(120 + 120 * k / 8); L = 0.050
        pts = [(-0.096, 0.0), (-0.096 + 0.020 * math.cos(a) + 0.010 * math.sin(a), 0.020 * math.sin(a) - 0.010 * math.cos(a)), (-0.096 + L * math.cos(a), L * math.sin(a))]
        tube(pts, [0.0035, 0.0075, 0.0025], TAIL)
        sphere(-0.096 + L * math.cos(a), L * math.sin(a), 0.0040, FIRE, z=0.0)
    kgrip("#B81E2E", "#FFFFFF", 6)
    # fox mask guard (muzzle points to the tip, ears up/down)
    poly([(0.046, 0.020), (0.064, 0.028), (0.084, 0.014), (0.096, 0.0), (0.084, -0.014), (0.064, -0.028), (0.046, -0.020)], WHT, 0.026)
    for s in (1, -1):
        poly([(0.048, s * 0.018), (0.044, s * 0.046), (0.064, s * 0.026)], WHT, 0.022); poly([(0.050, s * 0.022), (0.048, s * 0.038), (0.058, s * 0.026)], RED, 0.004, z=0.012)
        poly([(0.062, s * 0.010), (0.074, s * 0.006), (0.070, s * 0.013)], BLK, 0.004, z=0.014)            # eye slits
        tube([(0.058, s * 0.016, 0.013), (0.072, s * 0.020, 0.013), (0.084, s * 0.010, 0.013)], 0.0016, RED)   # red markings
    disc(0.093, 0.0, 0.0035, RED, 0.004, z=0.012); disc(0.056, 0.0, 0.0045, GOLD, 0.004, z=0.014)
    # foxfire blade: navy steel body, blue flame edge licking towards the tip
    def f(u):
        t = (u - 0.090) / 0.132; base = 0.030 * (min(1, t / 0.3) ** 0.6 if t < 0.3 else ((1 - t) / 0.7) ** 0.8)
        fl = 0.006 * max(0.0, math.sin(t * math.pi * 5)) * (1 - t)
        return base + fl, -(base + fl * 0.6)
    grad(poly(outline_from(f, 0.090, 0.222, 80), FIRE, 0.009), [(0, "#2A6BFF"), (0.6, "#3AB8FF"), (1, "#C8FAFF")], "u")
    leaf(0.094, 0.208, 0.020, NAVY, 0.012)
    tube([(0.098, 0.0, 0.007), (0.190, 0.0, 0.007)], 0.0018, FIRE2)
    for u, v in ((0.130, 0.040), (0.175, -0.032), (0.105, -0.042)):
        sphere(u, v, 0.0050, FIRE2, s=(1.5, 1, 1)); poly([(u - 0.004, v), (u - 0.014, v + 0.003), (u - 0.006, v - 0.003)], FIRE, 0.004)
    return dict(name="Kitsune", ru="Кицунэ", img="маска лисы-духа: гарда — белая маска кицунэ с красными узорами (морда к острию, уши вверх-вниз); клинок — тёмная сталь в голубом лисьем огне; из кольца-навершия веером растут 9 белых хвостов с огоньками на концах", move="хвосты покачиваются веером, огоньки кицунэ-би кружат вокруг клинка, глаза маски вспыхивают", col="белый + красный лак + голубой огонь", ref="RA Mecha/наш Oni (маски/аниме), MD Seraphim; аниме-Япония для куная")

def k3_void():
    OBS, OBS2, VIO, MAG, CORE, DARK = "#1A1028", "#2E1C48", "*#B04CFF", "*#FF3CC8", "*#F2D8FF", "#0C0814"
    # shattered ring pommel with floating pieces
    for a0 in (10, 110, 220): ring(-0.087, 0.0, 0.020, 0.007, OBS2, 0.010, a0=a0, a1=a0 + 80, segs=10)
    ring(-0.087, 0.0, 0.015, 0.002, VIO, 0.004, z=0.006)
    for a in (95, 200, 310): u = -0.087 + 0.026 * math.cos(math.radians(a)); v = 0.026 * math.sin(math.radians(a)); poly([(u, v + 0.004), (u + 0.003, v), (u, v - 0.004), (u - 0.003, v)], VIO, 0.004)
    kgrip(DARK, "#3A2458", 6)
    tube([(-0.060, 0.0, 0.011), (0.048, 0.0, 0.011)], 0.0015, VIO)
    # spiky obsidian crown guard with glowing core
    for ad, L in ((55, 0.030), (80, 0.044), (105, 0.034), (130, 0.024), (-55, 0.030), (-80, 0.044), (-105, 0.034), (-130, 0.024)):
        a = math.radians(ad); pu, pv = -math.sin(a), math.cos(a); cu0 = 0.064
        poly([(cu0 + 0.007 * pu, 0.007 * pv), (cu0 + L * math.cos(a), L * math.sin(a)), (cu0 - 0.007 * pu, -0.007 * pv)], OBS2 if abs(ad) in (80, 130) else OBS, 0.016)
        tube([(cu0 + 0.010 * math.cos(a), 0.010 * math.sin(a), 0.009), (cu0 + L * 0.8 * math.cos(a), L * 0.8 * math.sin(a), 0.009)], 0.0012, VIO)
    sphere(0.064, 0.0, 0.010, CORE, s=(1, 1, 0.9)); ring(0.064, 0.0, 0.014, 0.003, MAG, 0.006, z=0.006)
    # blade broken into 3 shards with glowing seams, floating apart slightly
    segs = [(0.080, 0.122), (0.126, 0.170), (0.174, 0.226)]
    def edge(u):
        t = (u - 0.080) / 0.146; return 0.031 * (min(1, t / 0.3) ** 0.6 if t < 0.3 else ((1 - t) / 0.7) ** 0.8)
    for i, (a, b) in enumerate(segs):
        shift = 0.002 * i
        p = poly(outline_from(lambda u: (edge(u), -edge(u)), a + shift, b - 0.001, 30), OBS, 0.011); grad(p, [(0, "#2E1C48"), (1, "#120A1E")], "u")
        leaf_c = poly(outline_from(lambda u: (edge(u) * 0.35, -edge(u) * 0.35), a + shift + 0.003, b - 0.004, 20), VIO, 0.013)
        grad(leaf_c, [(0, "#FF3CC8"), (1, "#B04CFF")], "u")
    for u in (0.124, 0.172): grad(poly(outline_from(lambda uu: (edge(uu) + 0.003, -edge(uu) - 0.003), u - 0.002, u + 0.004, 4), MAG, 0.006), [(0, "#FF3CC8"), (1, "#FFFFFF")], "v")
    for u, v, s in ((0.110, 0.042, 0.006), (0.150, -0.040, 0.005), (0.196, 0.030, 0.004), (0.090, -0.044, 0.004)):
        poly([(u, v + s), (u + s * 0.7, v), (u, v - s), (u - s * 0.7, v)], OBS2, 0.006); poly([(u, v + s * 0.5), (u + s * 0.35, v), (u, v - s * 0.5), (u - s * 0.35, v)], VIO, 0.007)
    return dict(name="Void", ru="Пустота", img="расколотый клинок из бездны: обсидиановый лист разбит на 3 осколка, между ними светятся маджента-разломы, по центру — фиолетовая жила; гарда — корона из чёрных шипов с белым ядром; кольцо-навершие расколото на куски, вокруг парят осколки", move="осколки клинка чуть «дышат» (разъезжаются и сходятся), парящие осколки кружат, ядро пульсирует", col="чёрный обсидиан + фиолет/маджента неон", ref="Rivals Void Set (S-tier), Blade Ball Nightfall / Void Hammer")

def k4_cottoncandy():
    P1, P2, B1, STICK, SPK, SPK2, STR = "#FF9AD5", "#FFC4E8", "#9AD8FF", "#FFFFFF", "*#FFFFFF", "*#FFE66A", "#FF6AB8"
    # cloud ring pommel
    for k in range(9):
        a = 2 * math.pi * k / 9; sphere(-0.087 + 0.017 * math.cos(a), 0.017 * math.sin(a), 0.0075, P1 if k % 2 else B1)
    # paper-cone stick grip
    cyl_u(-0.066, 0.050, 0.0095, 0.0110, STICK)
    for k in range(5): helix(-0.062 + k * 0.022, -0.050 + k * 0.022, 0.0108, 0.011, 0.5, 0.0024, STR, n=16)
    # fluffy cotton-candy cloud guard (pink+blue puffs)
    for u, v, r, c in ((0.058, 0.0, 0.020, P1), (0.054, 0.024, 0.014, B1), (0.054, -0.024, 0.014, B1), (0.066, 0.036, 0.010, P2), (0.066, -0.036, 0.010, P2), (0.074, 0.016, 0.012, P2), (0.074, -0.016, 0.012, P1), (0.046, 0.012, 0.011, P2), (0.046, -0.012, 0.011, P1)):
        sphere(u, v, r, c, s=(1, 1, 0.7))
    # mini rainbow arc on top of the cloud
    for i, c in enumerate(("*#FF5A7A", "*#FFC34A", "*#6AF07A", "*#5AB8FF")): ring(0.062, 0.030, 0.020 - i * 0.003, 0.003, c, 0.004, z=-0.004, a0=20, a1=160, segs=18)
    # pastel gradient blade with glowing sparkle stars
    grad(leaf(0.078, 0.224, 0.032, P1, 0.010), [(0, "#FF8FD0"), (0.5, "#D6A8FF"), (1, "#8ADCFF")], "u", glow=False)
    grad(leaf(0.086, 0.206, 0.016, "#FFFFFF", 0.012), [(0, "#FFE4F4"), (1, "#E4F8FF")], "u", glow=False)
    tube([(0.090, 0.0, 0.008), (0.200, 0.0, 0.008)], 0.0014, "*#FFB8E8")
    for u, v, s in ((0.110, 0.016, 0.006), (0.150, -0.012, 0.005), (0.185, 0.006, 0.004), (0.128, -0.022, 0.0035), (0.100, -0.040, 0.005), (0.170, 0.032, 0.0045), (0.205, -0.020, 0.0035)):
        star(u, v, s, s * 0.35, 4, SPK if s > 0.004 else SPK2, 0.004, z=0.008)
    return dict(name="Cotton Candy", ru="Сахарная вата", img="сахарная вата с ярмарки: гарда — пышное розово-голубое облако ваты с маленькой радугой; клинок — пастельный градиент розовый→сиреневый→голубой со светящейся сердцевиной и звёздочками-блёстками; рукоять — бумажная палочка в розовую спираль; кольцо — венок из облачков", move="облако слегка пульсирует, блёстки вспыхивают по очереди, радуга переливается", col="пастель: розовый, сиреневый, голубой + белые искры", ref="MM2 Sweet/Treat (2026), Icecream (2026), наш Sugar Rush")

def k5_lights():
    ICE, ICE2, GRN, GRN2, RED, WIRE, GOLD = "#BFEAFF", "#7FC8F0", "#1F8A4A", "#14653A", "#E8203A", "#1A3A22", "*#FFD54A"
    BULB = ["*#FF3B5C", "*#FFD23A", "*#3BE67A", "*#3AB8FF", "*#C05AFF"]
    # glowing star ring pommel
    star(-0.090, 0.0, 0.024, 0.011, 5, GOLD, 0.012); disc(-0.090, 0.0, 0.006, "#FFF6C8", 0.014)
    kgrip("#B81E2E", "#F2F2F2", 6)
    # pine wreath guard with red bow
    torus(0.062, 0.0, 0.026, 0.0075, GRN, segs=28, rs=8)
    for k in range(10):
        a = 2 * math.pi * k / 10; star(0.062 + 0.026 * math.cos(a), 0.026 * math.sin(a), 0.008, 0.003, 6, GRN2, 0.006, z=0.004)
        sphere(0.062 + 0.026 * math.cos(a + 0.3), 0.026 * math.sin(a + 0.3), 0.003, BULB[k % 5], z=0.008)
    poly([(0.062, -0.026), (0.050, -0.034), (0.050, -0.020)], RED, 0.008, z=0.009); poly([(0.062, -0.026), (0.074, -0.034), (0.074, -0.020)], RED, 0.008, z=0.009); disc(0.062, -0.026, 0.004, RED, 0.010, z=0.010)
    box(0.050, 0.080, -0.006, 0.006, GRN2, 0.014)
    # clear ice blade wrapped in a light garland
    grad(leaf(0.078, 0.224, 0.031, ICE, 0.010), [(0, "#E8F8FF"), (1, "#7FC8F0")], "v")
    leaf(0.084, 0.210, 0.012, "#F4FCFF", 0.012)
    pts = []
    for k in range(41):
        t = k / 40; u = 0.082 + 0.130 * t; v = 0.024 * (1 - t ** 1.3) * math.sin(t * math.pi * 4.0); pts.append((u, v, 0.008))
    tube(pts, 0.0013, WIRE)
    for k in range(0, 41, 4):
        u, v, z = pts[k]; sphere(u, v, 0.0055 * (1 - 0.4 * k / 40), BULB[(k // 4) % 5], z=0.010, s=(1.2, 1, 1))
    for k in range(8): u = -0.060 + k * 0.014; sphere(u, 0.0115 * (1 if k % 2 else -1), 0.0030, BULB[k % 5], z=0.004)
    return dict(name="Holiday Lights", ru="Гирлянда", img="новогодняя гирлянда: клинок — прозрачный ледяной лист, вокруг которого обвита гирлянда с разноцветными светящимися лампочками; гарда — хвойный венок с красным бантом и огоньками; навершие — золотая звезда с ёлки вместо кольца; на рукояти тоже лампочки", move="лампочки бегут огнями (чейзер) от рукояти к острию, звезда мерцает", col="лёд + хвоя + 5 неоновых цветов лампочек + золото", ref="MM2 Evergreen/Ornament/Bauble (Christmas), Rivals Festive; сезон")

KUNAI = [k1_gingerbread, k2_kitsune, k3_void, k4_cottoncandy, k5_lights]
