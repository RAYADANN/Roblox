# Twin Fang (L v5) concepts v4: grip u -0.045..0.045 (centre u=0), front blade 0.05..0.20 (Tip 0.199), rear blade -0.05..-0.16. "*#hex" = glow.
import math

def tgrip(col, wrapc, n=6, r=0.0105):
    cyl_u(-0.046, 0.046, r, r, col); wraps(-0.040, 0.040, r + 0.0008, wrapc, n, 0.004)

def sblade(u0, u1, w, col, d=0.010, curve=0.0, pt=0.8, z=0.0, asym=1.0):
    """symmetric-ish blade from u0 to u1 (u1 may be < u0), centre line bends by curve*t^2"""
    def f(t):
        c = curve * t * t; h = w * (1 - t) ** pt; return c + h, c - h * asym
    top, bot = [], []
    for k in range(41):
        t = k / 40; u = u0 + (u1 - u0) * t; a, b = f(t); top.append((u, a)); bot.append((u, b))
    pts = top + list(reversed(bot[:-1])); return poly(pts, col, d, z)

def w1_sunmoon():
    GOLD, GOLD2, SUN, SILV, MOON, NAVY, STAR = "#F2C030", "#C88A1A", "*#FFB43A", "#D8E2F2", "*#9AD8FF", "#1A2050", "*#FFFFFF"
    tgrip(NAVY, GOLD, 6)
    # sun guard (front) + moon guard (rear)
    for k in range(12):
        a = 2 * math.pi * k / 12; L = 0.026 if k % 2 == 0 else 0.020
        poly([(0.058 + 0.007 * math.cos(a + 1.3), 0.007 * math.sin(a + 1.3)), (0.058 + L * math.cos(a), L * math.sin(a)), (0.058 + 0.007 * math.cos(a - 1.3), 0.007 * math.sin(a - 1.3))], SUN, 0.008, z=-0.002)
    grad(disc(0.058, 0.0, 0.015, GOLD, 0.016), [(0, "#FFF0A0"), (1, "#F2A01A")], "r")
    for v in (0.004, -0.004): disc(0.061, v, 0.0018, "#8A4A0A", 0.003, z=0.009)
    crescent((-0.058, 0.0), 0.022, 60, 300, 0.000, 0.000, SILV, 0.014) if False else None
    disc(-0.058, 0.0, 0.020, SILV, 0.016); disc(-0.052, 0.004, 0.017, NAVY, 0.018)
    for u, v in ((-0.050, 0.008), (-0.054, -0.006), (-0.046, -0.002)): star(u, v, 0.003, 0.001, 4, STAR, 0.003, z=0.010)
    # front: golden sun blade with flame edge
    def fs(u):
        t = (u - 0.066) / 0.134; h = 0.022 * (1 - t) ** 0.8; fl = 0.005 * max(0.0, math.sin(t * math.pi * 6)) * (1 - t)
        return h + fl, -h - fl
    grad(poly(outline_from(fs, 0.066, 0.200, 80), SUN, 0.009), [(0, "#FF6A1A"), (0.5, "#FFB43A"), (1, "#FFF2A0")], "u")
    grad(sblade(0.070, 0.180, 0.013, GOLD, 0.012), [(0, "#C88A1A"), (1, "#FFE68A")], "u", glow=False)
    # rear: silver crescent-moon blade bending down, pale blue glow edge, stars
    grad(sblade(-0.066, -0.162, 0.022, MOON, 0.009, curve=-0.030, pt=0.9), [(0, "#5A9AFF"), (1, "#E8F8FF")], "u")
    grad(sblade(-0.070, -0.150, 0.014, SILV, 0.012, curve=-0.026, pt=0.9), [(0, "#9AA8C8"), (1, "#F2F6FF")], "u", glow=False)
    for u, v in ((-0.090, -0.004), (-0.112, -0.008), (-0.130, -0.014)): star(u, v, 0.003, 0.001, 4, "*#3A6AFF", 0.003, z=0.008)
    return dict(name="Sun & Moon", ru="Солнце и Луна", img="день и ночь в одном ноже: спереди — золотой клинок-солнце с языками протуберанцев, на гарде солнце с лучами и лицом; сзади — серебряный клинок-полумесяц с голубым сиянием и звёздами, на гарде — луна-серп на ночном диске", move="лучи солнца вращаются, звёзды у луны мерцают; на броске клинки вспыхивают по очереди", col="золото + оранжевый огонь / серебро + ночной синий + голубое сияние", ref="наш Fire & Ice (одобрен — две стихии), MM2 Sunrise/Celestial/Constellation (небесные темы)")

def w2_batwings():
    BLK, BLK2, MEM, MEM2, EYE, FANG, PUR = "#1A1220", "#2E2238", "*#E0203A", "*#FF5A7A", "*#FFE24A", "#FFFFFF", "#5A2A7A"
    tgrip(BLK, PUR, 6)
    def wing(sign, u0):
        L = 0.146 if sign > 0 else 0.110
        P = lambda t, v: (u0 + sign * L * t, sign * v)
        root, B, C, tip = P(0, 0.010), P(0.30, 0.034), P(0.62, 0.028), P(1.0, 0.0)
        F2, F3 = P(0.72, -0.016), P(0.40, -0.018)
        out = [root, P(0.15, 0.026), B, C, tip, P(0.85, -0.002), F2, P(0.56, -0.005), F3, P(0.20, -0.004), P(0.02, -0.010)]
        if sign < 0: out = list(reversed(out))
        grad(poly(out, MEM, 0.008), [(0, "#9A0A2A"), (1, "#FF5A7A")], "u")
        tube([(root[0], root[1], 0.006), (B[0], B[1], 0.006), (C[0], C[1], 0.006), (tip[0], tip[1], 0.006)], [0.0032, 0.0028, 0.0022, 0.0012], BLK2)
        for F in (F2, F3): tube([(B[0], B[1], 0.006), (F[0], F[1], 0.006)], [0.0022, 0.0012], BLK2)
        poly([(B[0], B[1]), (B[0] + sign * 0.004, B[1] + sign * 0.008), (B[0] + sign * 0.006, B[1])], BLK2, 0.006)
    wing(1, 0.058); wing(-1, -0.058)
    # bat head on the front guard (ears up/down), body on the rear guard
    sphere(0.058, 0.0, 0.015, BLK, s=(1, 1, 0.8))
    for s in (1, -1): poly([(0.052, s * 0.010), (0.050, s * 0.030), (0.062, s * 0.012)], BLK, 0.012)
    for v in (0.005, -0.005): disc(0.064, v, 0.0030, EYE, 0.004, z=0.012)
    for v in (0.003, -0.003): poly([(0.070, v), (0.076, v * 0.6), (0.070, v * 0.2)], FANG, 0.003, z=0.010)
    sphere(-0.058, 0.0, 0.013, BLK2, s=(1.2, 1, 0.8)); disc(-0.058, 0.0, 0.004, MEM2, 0.004, z=0.011)
    return dict(name="Bat Wings", ru="Крылья летучей мыши", img="хэллоуинская летучая мышь: оба клинка — перепончатые крылья с чёрными косточками и светящейся алой перепонкой (переднее вверх-вперёд, заднее вниз-назад); на передней гарде — голова мыши с ушами, жёлтыми глазами и клыками, на задней — тельце с рубином", move="крылья взмахивают (перепонка «дышит»), глаза моргают, на броске — взмах и писк", col="чёрный + алая светящаяся перепонка + жёлтые глаза", ref="MM2 Batwing (Ancient — классика Хэллоуина), наш Vampire (одобрен)")

def w3_wave():
    TEAL, TEAL2, FOAM, GOLD, PEARL, DEEP = "#1AB8C8", "#0A6A9A", "*#E8FFFF", "#F2C030", "*#FFE8F8", "#0A2A5A"
    tgrip(DEEP, TEAL, 6)
    def wave(sign, u0, u1):
        P = lambda t, v: (u0 + (u1 - u0) * t, v)
        top = [P(t, 0.012 + 0.024 * (t / 0.55) ** 1.4) for t in [k / 20 * 0.55 for k in range(21)]]
        curl = [P(0.62, 0.038), P(0.70, 0.032), P(0.71, 0.022), P(0.66, 0.018), P(0.70, 0.014)]
        down = [P(t, 0.014 * ((1 - t) / 0.28) ** 1.0) for t in (0.76, 0.84, 0.92)] + [P(1.0, 0.0)]
        bot = [P(t, -0.014 * (1 - t) ** 0.8) for t in (0.9, 0.7, 0.5, 0.3, 0.1, 0.0)]
        o = poly(top + curl + down + bot, TEAL, 0.010); grad(o, [(0, "#0A3A8A"), (0.55, "#1AB8C8"), (1, "#9AF8F0")], "v")
        tube([(p[0], p[1], 0.007) for p in top[6::3]] + [(curl[0][0], curl[0][1], 0.007), (curl[1][0], curl[1][1], 0.007), (curl[2][0], curl[2][1], 0.007), (curl[3][0], curl[3][1], 0.007)], 0.0026, FOAM)
        for t, v in ((0.62, 0.046), (0.70, 0.044), (0.55, 0.048), (0.78, 0.036)): sphere(P(t, 0)[0], v, 0.0028, FOAM, z=0.007)
        tube([(P(t, 0)[0], -0.002 + 0.004 * math.sin(t * 20), 0.007) for t in (0.08, 0.25, 0.42, 0.6, 0.8)], 0.0012, "*#7AF0FF")
    wave(1, 0.056, 0.200); wave(-1, -0.056, -0.160)
    # golden shells with glowing pearls on both guards
    for c in (0.056, -0.056):
        sgn = 1 if c > 0 else -1
        grad(disc(c - sgn * 0.004, 0.0, 0.020, GOLD, 0.012, ry=1.1), [(0, "#FFF0A0"), (1, "#C88A1A")], "r")
        for k in range(7):
            a = math.radians(-70 + 140 * k / 6); tube([(c + sgn * 0.004, 0.0, 0.007), (c - sgn * 0.004 - sgn * 0.018 * math.cos(a) * 0.9, 0.021 * math.sin(a), 0.007)], 0.0011, "#B8860B")
        sphere(c, 0.0, 0.007, "#FFE8F8"); disc(c, 0.002, 0.0025, PEARL, 0.003, z=0.007)
    return dict(name="Ocean Wave", ru="Морская волна", img="двойная волна-цунами: оба клинка — закрученные волны (глубокий синий → бирюза → пена) с белым светящимся гребнем и брызгами, у острия волна заворачивается; на обеих гардах — золотые раковины со светящимися жемчужинами", move="гребень пены бежит к остриям, брызги-капли подпрыгивают, жемчужины переливаются", col="синий + бирюза + белая пена + золото", ref="MM2 Waves/Ocean (Godly), наши Abyss/Kraken (море одобрено)")

def w4_plasma():
    CHR, CHR2, BLK, CY, MG, CORE = "#C8D2E2", "#7A8698", "#1A1C24", "*#2AE8FF", "*#FF2AD0", "*#FFFFFF"
    # chrome double hilt with emitters and rings of lights
    cyl_u(-0.046, 0.046, 0.0105, 0.0105, BLK); wraps(-0.040, 0.040, 0.0115, CHR2, 5, 0.006)
    for s, G in ((1, CY), (-1, MG)):
        lathe([(s * 0.044, 0.012), (s * 0.050, 0.016), (s * 0.058, 0.016), (s * 0.060, 0.012), (s * 0.064, 0.012)], CHR, 24)
        cyl_u(s * 0.050, s * 0.052, 0.0168, 0.0168, G); box(s * 0.040 - 0.003, s * 0.040 + 0.003, -0.016, 0.016, CHR2, 0.008)
        for k in range(3): disc(s * (0.020 + k * 0.007), 0.0112, 0.0018, G, 0.003, z=0.004)
    # beams: wide glowing beam + white core, opposite colours
    grad(lathe([(0.064, 0.0), (0.066, 0.012), (0.180, 0.012), (0.198, 0.0)], CY, 20), [(0, "#2AE8FF"), (1, "#8AF8FF")], "u")
    lathe([(0.066, 0.0), (0.068, 0.006), (0.180, 0.006), (0.194, 0.0)], CORE, 16, z0=0.0)
    grad(lathe([(-0.064, 0.0), (-0.066, 0.012), (-0.142, 0.012), (-0.160, 0.0)], MG, 20), [(0, "#FF8AE8"), (1, "#FF2AD0")], "u")
    lathe([(-0.066, 0.0), (-0.068, 0.006), (-0.142, 0.006), (-0.156, 0.0)], CORE, 16)
    return dict(name="Plasma Staff", ru="Плазменный посох", img="двойной световой клинок: хромированная рукоять-посох с эмиттерами на обоих концах; спереди бьёт голубой плазменный луч, сзади — маджента-луч, у обоих белое ядро; на рукояти бегут огоньки", move="лучи гудят и дрожат, при доставании «выдвигаются» из эмиттеров, огоньки бегут по кругу", col="хром + чёрный + циан/маджента неон", ref="Murder Duels Energy Blade / Omega Energy Blade (Secret, 170k), Rivals Stellar/Arch; «энергетический клинок» из правил-экспериментов")

TWIN = [w1_sunmoon, w2_batwings, w3_wave, w4_plasma]
