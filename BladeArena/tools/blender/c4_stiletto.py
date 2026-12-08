# Royal Stiletto (H v4) concepts v4: pommel u~-0.100, grip -0.065..0.035, guard 0.040..0.080, slender blade 0.080..0.252 (half-width ~0.012). "*#hex" = glow.
import math

def sgrip(col, wrapc, n=6, u0=-0.068, u1=0.040, r=0.0095):
    cyl_u(u0, u1, r, r, col); wraps(u0 + 0.006, u1 - 0.006, r + 0.0008, wrapc, n, 0.004)

def stil(col, d=0.009, w=0.013, u0=0.078, u1=0.254, p=0.9, z=0.0):
    return bl(u0, u1, w, w, col, d, pt=p, pb=p, z=z)

def snowflake(cu, cv, R, col, d=0.006, z=0.0, w=0.0028):
    for k in range(6):
        a = math.pi * k / 3 + math.pi / 2; ca, sa = math.cos(a), math.sin(a)
        poly([(cu - w * sa, cv + w * ca), (cu + R * ca - w * 0.4 * sa, cv + R * sa + w * 0.4 * ca), (cu + R * 1.08 * ca, cv + R * 1.08 * sa), (cu + R * ca + w * 0.4 * sa, cv + R * sa - w * 0.4 * ca), (cu + w * sa, cv - w * ca)], col, d, z)
        for t in (0.45, 0.72):
            bu, bv = cu + R * t * ca, cv + R * t * sa
            for s in (1, -1):
                b = a + s * 0.8; L = R * (0.38 if t < 0.6 else 0.26)
                tube([(bu, bv, z), (bu + L * math.cos(b), bv + L * math.sin(b), z)], w * 0.45, col)

def s1_icequeen():
    ICE, ICE2, SNOW, PINK, SILV, NAVY = "*#8AE0FF", "#CFF2FF", "*#E8FAFF", "*#FF7AD0", "#E2EAF6", "#2A4A9A"
    snowflake(-0.084, 0.0, 0.016, ICE, 0.006); sphere(-0.074, 0.0, 0.006, SILV)
    sgrip(SILV, "#4A8AE0", 6)
    # snowflake tiara guard: big glowing snowflake + crown points
    snowflake(0.060, 0.0, 0.034, ICE, 0.008, w=0.0034)
    for k in range(5):
        a = math.radians(50 + 20 * k); poly([(0.060 + 0.012 * math.cos(a) - 0.003, 0.012 * math.sin(a)), (0.060 + 0.030 * math.cos(a), 0.030 * math.sin(a) + 0.006), (0.060 + 0.012 * math.cos(a) + 0.003, 0.012 * math.sin(a))], SILV, 0.010, z=-0.004)
    sphere(0.060, 0.0, 0.010, "#E8F6FF"); poly([(0.060, 0.008), (0.066, 0.0), (0.060, -0.008), (0.054, 0.0)], PINK, 0.004, z=0.010)
    # long faceted icicle blade: glowing edge, pale core, side icicles
    grad(stil(ICE, 0.008, 0.016), [(0, "#5AB8FF"), (1, "#E8FAFF")], "u")
    grad(stil(ICE2, 0.011, 0.011), [(0, "#9AD8FF"), (1, "#FFFFFF")], "v", glow=False)
    tube([(0.082, 0.0, 0.007), (0.240, 0.0, 0.007)], 0.0010, SNOW)
    for u, L, s in ((0.090, 0.022, 1), (0.096, 0.016, -1), (0.112, 0.012, 1), (0.120, 0.010, -1)): poly([(u, s * 0.008), (u + 0.010, s * (0.008 + L)), (u + 0.008, s * 0.007)], ICE, 0.006)
    for u, v in ((0.150, 0.026), (0.190, -0.022), (0.215, 0.018)): snowflake(u, v, 0.006, SNOW, 0.003, w=0.0012)
    return dict(name="Ice Queen", ru="Снежная королева", img="ледяная принцесса: гарда — огромная светящаяся снежинка-тиара с серебряной короной и розовым камнем; клинок — длинная гранёная сосулька (голубое сияние по кромке, белое ядро) с ледяными шипами у основания; вокруг кружат снежинки, навершие — снежинка", move="снежинка-гарда медленно вращается, снежинки кружат, по клинку пробегает морозный блик", col="ледяной голубой + белый + серебро + розовый акцент", ref="MM2 Snow Dagger/Snowstorm (Chroma, Christmas 2025), Blade Ball Winter's Touch (топ-4), сезон")

def s2_cupid():
    RED, PINK, WHT, GOLD, HEART, FEA = "#E8203A", "#FF8AC0", "#FFFFFF", "#F2C030", "*#FF2A6A", "#FFD0E8"
    # fletching pommel (pink feathers)
    for s in (1, -1):
        poly([(-0.068, s * 0.003), (-0.074, s * 0.016), (-0.104, s * 0.018), (-0.100, s * 0.004)], FEA, 0.004)
        for k in range(4): u = -0.072 - k * 0.008; tube([(u, s * 0.004, 0.003), (u - 0.004, s * 0.016, 0.003)], 0.0007, PINK)
    sgrip(WHT, GOLD, 6)
    # winged heart guard
    for s in (1, -1):
        for k, L in enumerate((0.052, 0.046, 0.039, 0.031, 0.024)):
            a = math.radians(100 + k * 13) * s
            tip = (0.056 + L * math.cos(a), L * math.sin(a))
            poly([(0.054, s * 0.008), (tip[0] - 0.006, tip[1]), tip, (0.062, s * 0.008)], WHT if k % 2 == 0 else "#F2F0FF", 0.008, z=-0.002 - k * 0.001)
    hp = []
    for k in range(40):
        t = 2 * math.pi * k / 40; x = 16 * math.sin(t) ** 3; y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        hp.append((0.060 - y * 0.0011, x * 0.0011))
    grad(poly(hp, HEART, 0.016), [(0, "#FF8AB0"), (1, "#E8104A")], "r")
    ring(0.058, 0.0, 0.010, 0.002, GOLD, 0.004, z=0.010)
    # golden arrow-shaft blade ending in a pointed heart arrowhead
    grad(stil(GOLD, 0.008, 0.008, u1=0.205), [(0, "#F2C030"), (1, "#FFE88A")], "u", glow=False)
    tube([(0.082, 0.0, 0.006), (0.200, 0.0, 0.006)], 0.0018, "*#FF8AC0")
    hh = [(0.200 + 0.0016 * (13 - (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) * 1.0, 0.0016 * 16 * math.sin(t) ** 3) for t in [2 * math.pi * k / 40 for k in range(40)]]
    grad(poly(hh, HEART, 0.012), [(0, "#FF2A6A"), (1, "#FFB0D0")], "u")
    for u, v in ((0.120, 0.016), (0.160, -0.014)): poly([(u, v), (u - 0.003, v + 0.003), (u - 0.005, v + 0.001), (u, v - 0.004), (u + 0.005, v + 0.001), (u + 0.003, v + 0.003)], "*#FF8AC0", 0.003)
    return dict(name="Cupid", ru="Стрела Купидона", img="стрела Купидона: гарда — светящееся красное сердце с белыми крыльями вверх-вниз и золотым кольцом; клинок — золотое древко стрелы с розовой светящейся жилой, остриё — заточенный наконечник-сердце; навершие — розовое оперение стрелы", move="крылья машут, сердце бьётся (пульс), вокруг вылетают сердечки", col="красный + розовый + белые крылья + золото", ref="MM2 Heartblade (крылатое сердце + наконечник-стрела), Heartwand (Chroma), Valentine 2026")

def s3_wishstar():
    ROY, ROY2, GOLD, STAR, TRAIL, TRAIL2 = "#1E3AA8", "#0E1A5A", "#F2C030", "*#FFD54A", "*#7AC8FF", "*#FF9AE8"
    star(-0.082, 0.0, 0.017, 0.007, 5, STAR, 0.010)
    sgrip(ROY2, GOLD, 6)
    # comet ribbons trailing back from the star along the grip
    for v, c in ((0.014, TRAIL), (-0.014, TRAIL2)):
        tube([(0.050, v * 0.6, -0.004), (0.020, v * 1.4, -0.004), (-0.020, v * 1.8, -0.004), (-0.050, v * 1.2, -0.004)], [0.0030, 0.0025, 0.0018, 0.0008], c)
    # big golden 5-point star guard with gem
    grad(star(0.058, 0.0, 0.034, 0.015, 5, GOLD, 0.014, rot=90), [(0, "#FFF2A0"), (1, "#F29A1A")], "r")
    star(0.058, 0.0, 0.026, 0.011, 5, STAR, 0.006, z=0.008, rot=90)
    sphere(0.058, 0.0, 0.007, "#3A6AFF")
    # royal-blue blade with gold edge + constellation
    stil(GOLD, 0.008, 0.015)
    grad(stil(ROY, 0.011, 0.011), [(0, "#2A4AD8"), (1, "#0E1A5A")], "u", glow=False)
    pts = [(0.095, 0.003), (0.120, -0.004), (0.145, 0.004), (0.170, -0.002), (0.200, 0.002), (0.225, 0.0)]
    tube([(u, v, 0.007) for u, v in pts], 0.0007, "*#9AD8FF")
    for u, v in pts: star(u, v, 0.0040, 0.0014, 4, "*#FFFFFF", 0.004, z=0.008)
    return dict(name="Wishing Star", ru="Звезда желаний", img="падающая звезда: гарда — большая золотая сияющая звезда с синим камнем, назад вдоль рукояти тянутся голубой и розовый хвосты-ленты; клинок — королевский синий с золотой кромкой и созвездием из светящихся звёзд; навершие — маленькая звёздочка", move="звезда-гарда медленно вращается и мерцает, созвездие загорается по точкам к острию, ленты-хвосты развеваются", col="королевский синий + золото + белые звёзды", ref="MM2 Constellation (синий + золотые звёзды, Chroma — топ-7), Celestial (Ancient), Rivals Stellar Katana")

def s4_poisonapple():
    PUR, PUR2, BLK, APL, APL2, GRN, LEAF = "#3A1A5A", "#5A2A8A", "#16101E", "#D81A3A", "#6A0A3A", "*#7CFF3A", "#2A8A3A"
    poly([(-0.068, 0.006), (-0.080, 0.010), (-0.104, 0.0), (-0.080, -0.010), (-0.068, -0.006)], PUR2, 0.012); disc(-0.086, 0.0, 0.004, GRN, 0.004, z=0.007)
    sgrip(BLK, PUR2, 6)
    helix(-0.064, 0.034, 0.0105, 0.0105, 3, 0.0018, "#2A5A2A", n=60)
    # poison apple guard: red→purple, glowing green skull highlight + bite
    grad(sphere(0.056, 0.0, 0.024, APL, s=(0.95, 1, 0.75)), [(0, "#FF3A5A"), (1, "#5A0A4A")], "v")
    for v in (0.006, -0.006): disc(0.052, v, 0.0038, GRN, 0.004, z=0.018)
    poly([(0.060, -0.002), (0.064, 0.0), (0.060, 0.002)], GRN, 0.004, z=0.018)
    for k in range(4): box(0.062 + k * 0.0, 0.066, -0.006 + k * 0.004, -0.004 + k * 0.004, GRN, 0.004, z=0.017)
    disc(0.060, 0.026, 0.008, "#0E1430", 0.020)   # bite mark (dark notch)
    tube([(0.052, 0.020, 0), (0.050, 0.030, 0), (0.054, 0.036, 0)], 0.0022, "#5A3A1A"); poly([(0.054, 0.032), (0.066, 0.040), (0.060, 0.030)], LEAF, 0.004)
    # dark purple blade, glowing poison drips + tip
    stil(GRN, 0.008, 0.015)
    grad(stil(PUR, 0.011, 0.011), [(0, "#5A2A8A"), (0.85, "#2A0E3A"), (1, "#7CFF3A")], "u", glow=False)
    for u, L in ((0.110, 0.010), (0.140, 0.014), (0.172, 0.008), (0.200, 0.006)):
        f = 0.013 * (1 - (u - 0.078) / 0.176) ** 0.9
        tube([(u, -f, 0.0), (u + 0.001, -f - L, 0.0)], [0.0016, 0.0026], GRN)
    tube([(0.090, 0.0, 0.007), (0.230, 0.0, 0.007)], 0.0010, GRN)
    return dict(name="Poison Apple", ru="Отравленное яблоко", img="яблоко злой королевы: гарда — глянцевое красно-фиолетовое яблоко с укусом, листиком и светящимся зелёным черепом-бликом; клинок — тёмно-фиолетовый с ядовито-зелёной кромкой и жилой, с кромки капает светящийся яд, остриё горит зелёным; рукоять обвита колючей лозой", move="череп на яблоке «проявляется» и гаснет, капли яда растут и срываются, жила пульсирует", col="красный→фиолет + ядовито-зелёный + чёрный", ref="RA Coven (ведьма, Legendary), MM2 Vampire's/Darksword (Хэллоуин), наш Toxic (одобрен)")

STILETTO = [s1_icequeen, s2_cupid, s3_wishstar, s4_poisonapple]
