# Dragon (M v5) concepts v4: pommel head zone -0.127..-0.060, grip -0.058..0.052, guard 0.055..0.072, long narrow blade 0.072..0.232 (half-width ~0.013). "*#hex" = glow.
import math

def dgrip(col, wrapc, n=7, u0=-0.062, u1=0.054, r=0.0095):
    cyl_u(u0, u1, r, r, col); wraps(u0 + 0.006, u1 - 0.006, r + 0.0008, wrapc, n, 0.004)

def dblade(col, d=0.009, w=0.014, u0=0.068, u1=0.234, p=0.75, z=0.0):
    return bl(u0, u1, w, w, col, d, pt=p, pb=p, z=z)

def flower(cu, cv, R, col, centre, d=0.008, z=0.0, n=5, rot=90):
    for k in range(n):
        a = math.radians(rot + 360 * k / n); pu, pv = cu + R * 0.55 * math.cos(a), cv + R * 0.55 * math.sin(a)
        sphere(pu, pv, R * 0.5, col, z=z, s=(1, 1, 0.35))
        disc(pu + R * 0.3 * math.cos(a), pv + R * 0.3 * math.sin(a), R * 0.08, "#FFFFFF", 0.002, z=z + R * 0.2)
    sphere(cu, cv, R * 0.28, centre, z=z + 0.002)

def d1_sakura():
    WOOD, WOOD2, P1, P2, P3, CEN = "#5A3A2A", "#3A2418", "#FFA8D0", "#FF7AB8", "#FFE4F0", "*#FFE24A"
    # flower-bud pommel cluster
    for u, v, r in ((-0.078, 0.0, 0.012), (-0.092, 0.010, 0.009), (-0.092, -0.010, 0.009), (-0.104, 0.0, 0.008)): flower(u, v, r * 1.4, P1 if r > 0.009 else P2, CEN, z=0.0)
    # branch grip with buds
    cyl_u(-0.066, 0.054, 0.0095, 0.0105, WOOD)
    for u, s in ((-0.040, 1), (-0.012, -1), (0.020, 1)):
        tube([(u, s * 0.008, 0), (u + 0.010, s * 0.018, 0)], 0.0022, WOOD2); sphere(u + 0.011, s * 0.020, 0.0045, P2)
    # big sakura flower guard (glowing heart)
    flower(0.058, 0.0, 0.034, P1, CEN, z=0.0)
    for k in range(5):
        a = math.radians(90 + 72 * k); tube([(0.058, 0.0, 0.010), (0.058 + 0.010 * math.cos(a), 0.010 * math.sin(a), 0.010)], 0.0010, "*#FF3A8A")
    # pink→white blade with glowing petal veins + floating petals
    grad(dblade("*#FF8AC8", 0.008, 0.017), [(0, "#FF5AA8"), (1, "#FFD8EC")], "u")
    grad(dblade(P3, 0.011, 0.012), [(0, "#FF9AC8"), (1, "#FFF4FA")], "u", glow=False)
    for u in (0.100, 0.140, 0.180): poly([(u, 0.0), (u + 0.008, 0.004), (u + 0.016, 0.0), (u + 0.008, -0.004)], "*#FF6AB0", 0.004, z=0.007)
    for u, v, a in ((0.110, 0.030, 20), (0.150, -0.028, -30), (0.195, 0.022, 60), (0.090, -0.036, 0)):
        r = math.radians(a); poly([(u - 0.005 * math.cos(r), v - 0.005 * math.sin(r)), (u + 0.003 * math.cos(r + 1.2), v + 0.003 * math.sin(r + 1.2)), (u + 0.005 * math.cos(r), v + 0.005 * math.sin(r)), (u + 0.003 * math.cos(r - 1.2), v + 0.003 * math.sin(r - 1.2))], P2, 0.003)
    return dict(name="Sakura", ru="Сакура", img="весенняя сакура: гарда — огромный розовый цветок сакуры со светящейся серединкой; рукоять — ветка с почками; клинок — розовый → белый с сияющей кромкой и светящимися прожилками-лепестками; навершие — букетик цветов; вокруг летят лепестки", move="лепестки слетают с клинка и кружат, цветок-гарда раскрывается/закрывается, середина светится", col="розовый + белый + коричневая ветка + золотая серединка", ref="MM2 Sakura/Blossom/Flora (Godly, «цветочная» серия), Rivals Sakura Scythe; для девочек")

def d2_firework():
    RED, BLUE, GOLD, FUSE, SPK = "#E8203A", "#2A4AD8", "#F2C030", "#3A2A1A", ["*#FF3A5A", "*#FFD23A", "*#3AE8FF", "*#7CFF5A", "*#C05AFF", "*#FF8A2A"]
    # firecracker grip: red tube with gold bands and blue stars, fuse at the pommel with a spark
    cyl_u(-0.080, 0.054, 0.0115, 0.0115, RED)
    for u in (-0.078, -0.040, 0.000, 0.040): cyl_u(u, u + 0.006, 0.0122, 0.0122, GOLD)
    for u in (-0.060, -0.020, 0.020): star(u, 0.0, 0.0050, 0.0020, 5, BLUE, 0.004, z=0.011)
    tube([(-0.080, 0.0, 0), (-0.092, 0.004, 0), (-0.100, -0.002, 0), (-0.108, 0.004, 0)], 0.0016, FUSE)
    star(-0.110, 0.004, 0.010, 0.003, 8, "*#FFE24A", 0.004); sphere(-0.110, 0.004, 0.0035, "*#FFFFFF")
    # firework burst guard: rays in many colours with spark dots
    for k in range(16):
        a = 2 * math.pi * k / 16 + 0.1; L = 0.036 if k % 2 else 0.028
        c = SPK[k % 6]; tube([(0.060 + 0.006 * math.cos(a), 0.006 * math.sin(a), -0.002), (0.060 + L * math.cos(a) * 0.55, L * math.sin(a), -0.002)], [0.0026, 0.0012], c)
        sphere(0.060 + L * 1.08 * math.cos(a) * 0.55, L * 1.08 * math.sin(a), 0.0026, c, z=-0.002)
    sphere(0.060, 0.0, 0.006, "*#FFF4C8"); sphere(0.060, 0.0, 0.009, "#F2C030", z=-0.003)
    # gold sparkler blade with a hot spark trail
    grad(dblade(GOLD, 0.010, 0.014), [(0, "#C88A1A"), (1, "#FFE68A")], "u", glow=False)
    tube([(0.074, 0.0, 0.007), (0.226, 0.0, 0.007)], 0.0016, "*#FFD23A")
    for k in range(9):
        u = 0.090 + k * 0.016; v = (0.010 + 0.004 * (k % 3)) * (1 if k % 2 else -1)
        star(u, v, 0.0045, 0.0012, 4, SPK[k % 6], 0.003, z=0.006)
    return dict(name="Firework", ru="Салют", img="новогодний салют: гарда — взрыв фейерверка (16 разноцветных светящихся лучей с искрами); клинок — золотой бенгальский огонь со светящейся жилой и разлетающимися искрами; рукоять — красная петарда с золотыми кольцами и синими звёздами, на конце — горящий фитиль", move="фитиль искрит, лучи салюта вспыхивают волнами, искры сыплются с клинка; на убийстве — залп", col="золото + красный + радуга искр", ref="MM2 Chroma-серия (переливы радуги — самые дорогие), RA Retro (яркие блоки), Новый год — сезон")

def d3_zombie():
    SKIN, SKIN2, CUFF, RUST, RUST2, SLIME, BONE = "#7AB85A", "#4A8A3A", "#5A4A8A", "#8A6A5A", "#5A4038", "*#9AFF3A", "#EDE6D2"
    # bandaged bone pommel
    sphere(-0.084, 0.006, 0.008, BONE); sphere(-0.084, -0.006, 0.008, BONE); cyl_u(-0.080, -0.060, 0.006, 0.007, BONE)
    dgrip("#3A2A4A", "#EDE6D2", 6)
    # torn purple sleeve cuff + green hand gripping the blade root
    poly([(0.030, 0.022), (0.046, 0.026), (0.042, 0.016), (0.048, 0.008), (0.042, 0.0), (0.048, -0.010), (0.042, -0.018), (0.046, -0.028), (0.030, -0.024)], CUFF, 0.026)
    sphere(0.058, -0.008, 0.017, SKIN, s=(1.1, 1, 0.8))
    for k, du in enumerate((0.0, 0.008, 0.016, 0.024)):
        tube([(0.052 + du, -0.014, 0.010), (0.056 + du, -0.024 + 0.0, 0.016), (0.062 + du, 0.000, 0.018), (0.064 + du, 0.016, 0.014), (0.060 + du, 0.020, 0.008)], [0.0050, 0.0048, 0.0044, 0.0040, 0.0034], SKIN if k % 2 == 0 else "#86C866")
        poly([(0.058 + du, 0.020), (0.062 + du, 0.024), (0.064 + du, 0.019)], "#C8B87A", 0.003, z=0.012)
    tube([(0.046, 0.004, 0.010), (0.052, 0.016, 0.014), (0.060, 0.022, 0.012)], [0.0052, 0.0046, 0.0038], SKIN2)
    for u, v in ((0.060, -0.012), (0.050, -0.020)): poly([(u, v), (u + 0.004, v + 0.002), (u + 0.003, v - 0.002)], "#2A4A1A", 0.003, z=0.016)
    # rusty blade with glowing slime + drips
    grad(dblade(SLIME, 0.008, 0.017), [(0, "#9AFF3A"), (1, "#D8FF8A")], "u")
    grad(dblade(RUST, 0.011, 0.012), [(0, "#5A4038"), (0.6, "#8A6A5A"), (1, "#C8B8A8")], "u", glow=False)
    for u, v, r in ((0.110, 0.004, 0.004), (0.150, -0.002, 0.003), (0.130, -0.006, 0.0025)): disc(u, v, r, RUST2, 0.003, z=0.007)
    for u, L in ((0.100, 0.012), (0.135, 0.008), (0.170, 0.006)):
        f = 0.014 * (1 - (u - 0.068) / 0.166) ** 0.75; tube([(u, -f, 0.0), (u + 0.001, -f - L, 0.0)], [0.0016, 0.0028], SLIME)
    return dict(name="Zombie Hand", ru="Рука зомби", img="зомби-апокалипсис: из рваного фиолетового рукава на гарде вырывается зелёная рука зомби и сжимает основание клинка; клинок — ржавая сталь, облитая светящейся зелёной слизью, с кромки стекают капли; рукоять в бинтах, навершие — кость", move="пальцы сжимаются/разжимаются, слизь стекает и капает, на броске рука «отпускает» нож", col="зомби-зелёный + ржавчина + фиолетовый рукав + кислотный неон", ref="наши Mummy/Grave/Toxic (одобрены — хоррор-милота), RA Tombstone (кладбище + слизь), Хэллоуин")

def d4_jelly():
    BELL, BELL2, TEN, TEN2, DEEP, DOT = "*#FF5AD8", "*#C88AFF", "*#5AE8FF", "*#FF8AE8", "#2A1A6A", "*#7AF8FF"
    # glowing bell dome on the guard, tentacles trailing back along the grip
    dgrip("#1A1440", "#5A3AA8", 6)
    for k, (v, c) in enumerate(((0.010, TEN), (0.004, TEN2), (-0.004, TEN), (-0.010, TEN2), (0.016, TEN2), (-0.016, TEN))):
        pts = [(0.044 - t * 0.120, v + 0.006 * math.sin(t * 9 + k), 0.004 if k < 4 else -0.004) for t in [j / 12 for j in range(13)]]
        tube(pts, [0.0020 * (1 - j / 14) + 0.0006 for j in range(13)], c)
    bell = []
    for k in range(25):
        a = math.radians(-90 + 180 * k / 24); bell.append((0.056 + 0.026 * math.cos(a), 0.028 * math.sin(a)))
    grad(poly(bell, "#C83AB8", 0.022), [(0, "#FF9AE8"), (1, "#8A1A8A")], "r", glow=False)
    ring(0.056, 0.0, 0.0285, 0.003, BELL, 0.024, a0=-90, a1=90, segs=20)
    for v in (-0.024, -0.014, -0.004, 0.006, 0.016, 0.026): sphere(0.055, v * 0.95, 0.0036, BELL2, s=(1, 1, 0.6))
    for k in range(5): a = math.radians(-60 + 30 * k); sphere(0.060 + 0.012 * math.cos(a), 0.014 * math.sin(a), 0.0030, "*#FFFFFF", z=0.010)
    # deep-sea blade with bioluminescent dots
    grad(dblade(BELL2, 0.008, 0.016), [(0, "#C88AFF"), (1, "#5AE8FF")], "u")
    grad(dblade(DEEP, 0.011, 0.012), [(0, "#3A1A8A"), (1, "#0E0A3A")], "u", glow=False)
    for k in range(9): u = 0.090 + k * 0.016; disc(u, 0.0, 0.0024 * (1 - k / 12), DOT if k % 2 == 0 else "*#FF8AE8", 0.003, z=0.007)
    return dict(name="Neon Jellyfish", ru="Неоновая медуза", img="светящаяся медуза из глубин: гарда — полупрозрачный розово-фиолетовый купол медузы с огоньками, из-под него назад вдоль рукояти тянутся 6 неоновых щупалец (голубые и розовые); клинок — глубоководный тёмно-синий с неоновым кантом циан→сирень и цепочкой биолюминесцентных точек", move="купол пульсирует (сжимается/расширяется), щупальца плавно колышутся, точки бегут к острию", col="неон маджента + циан + тёмно-синий", ref="наши Abyss/Kraken (море одобрено), RA Abyssal (Mythic — светящееся существо); РИСК: «животное» — но фэнтези-светящееся")

def d5_jingle():
    GOLD, GOLD2, RED, RED2, HOLLY, BERRY = "#F2C030", "#B8860B", "#E8203A", "#A80A2A", "#1F9A4A", "*#FF2A4A"
    # small bell pommel
    lathe([(-0.096, 0.0), (-0.094, 0.010), (-0.080, 0.008), (-0.070, 0.004), (-0.066, 0.0)], GOLD, 20); sphere(-0.098, 0.0, 0.003, GOLD2)
    cyl_u(-0.066, 0.054, 0.0095, 0.0095, RED)
    for k in range(6): helix(-0.064 + k * 0.020, -0.050 + k * 0.020, 0.0100, 0.0100, 0.5, 0.0026, "#FFFFFF", n=14)
    # two big golden jingle bells (up/down) + red bow + holly
    for s in (1, -1):
        cu, cv = 0.058, s * 0.022
        grad(sphere(cu, cv, 0.014, GOLD), [(0, "#FFF2A0"), (1, "#C88A1A")], "r")
        box(cu - 0.010, cu + 0.010, cv - 0.0012, cv + 0.0012, GOLD2, 0.004, z=0.012); disc(cu, cv - s * 0.006, 0.0025, "#3A2A0A", 0.004, z=0.012)
    for s in (1, -1): poly([(0.058, 0.0), (0.042, s * 0.012), (0.040, s * 0.002)], RED, 0.012, z=0.012); poly([(0.058, 0.0), (0.074, s * 0.012), (0.076, s * 0.002)], RED, 0.012, z=0.012)
    sphere(0.058, 0.0, 0.006, RED2, z=0.014)
    for a in (150, 210):
        r = math.radians(a); poly([(0.050, 0.0), (0.050 + 0.020 * math.cos(r) - 0.004, 0.020 * math.sin(r) * 0.6), (0.050 + 0.020 * math.cos(r), 0.020 * math.sin(r)), (0.050 + 0.020 * math.cos(r) + 0.004, 0.020 * math.sin(r) * 0.6)], HOLLY, 0.008, z=0.006)
    for v in (0.004, -0.004, 0.0): sphere(0.046, v, 0.0030, BERRY, z=0.016)
    # gold blade with a glowing red ribbon spiral and twinkles
    grad(dblade(GOLD, 0.010, 0.014), [(0, "#D8A020"), (1, "#FFE88A")], "u", glow=False)
    pts = [(0.074 + 0.150 * t, 0.010 * (1 - t) * math.sin(t * math.pi * 5), 0.007) for t in [k / 40 for k in range(41)]]
    tube(pts, [0.0026 * (1 - k / 50) for k in range(41)], "*#FF2A4A")
    for u, v in ((0.100, 0.020), (0.150, -0.018), (0.200, 0.012)): star(u, v, 0.005, 0.0014, 4, "*#FFF2A0", 0.003)
    return dict(name="Jingle Bells", ru="Бубенцы", img="рождественские бубенцы: гарда — два больших золотых бубенца (вверх и вниз) с красным бантом и остролистом; клинок — золотой, вокруг него вьётся светящаяся красная лента; рукоять — красно-белая витая, навершие — маленький бубенчик", move="бубенцы качаются и звенят при каждом движении, лента бежит по клинку, искры-блёстки мигают", col="золото + красный + зелёный остролист", ref="MM2 Ornament/Bauble/Evergreen (Christmas — топ цен), наш Surprise/Ёлка (одобрены), сезон")

DRAGON = [d1_sakura, d2_firework, d3_zombie, d4_jelly, d5_jingle]
