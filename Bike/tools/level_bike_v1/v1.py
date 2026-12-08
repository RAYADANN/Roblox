"""V1 «ЗИГЗАГ» — серпантин на крутом склоне + прямой «падающий» шорткат."""
import numpy as np
from common import Map, smoothstep, noise

def build():
    M = Map('V1', 'V1 «ЗИГЗАГ» — серпантин из гигантских берм на крутом склоне + прямой шорткат-«жёлоб»',
            -1600, 1600, -500, 5700)
    X, Y = M.X, M.Y
    tg = np.tan(np.radians(26))
    z = 2700 - np.maximum(Y, 0) * tg
    z = np.where(Y < 0, 2700 + 25 * smoothstep(-Y / 200), z)          # вершина с лобби
    z += 0.00004 * X ** 2
    z += np.maximum(np.abs(X) - 1300, 0) * 1.3                          # бортовые хребты
    M.canyon = smoothstep((Y - 2650) / 300)
    z += noise(z.shape, 4, 1, 10) * (1 - M.canyon) + noise(z.shape, 9, 2, 14)
    # каньон: ступени песчаника (уступы ~40 st)
    H = 40.0
    t = z / H; f = t - np.floor(t)
    zt = H * (np.floor(t) + f ** 5)
    z = z * (1 - 0.75 * M.canyon) + zt * 0.75 * M.canyon
    # река и арена внизу
    rv = np.exp(-((Y - 5300) / 40) ** 2)
    z -= 70 * rv * (np.abs(X) < 1300)
    M.water = (rv > 0.45) & (np.abs(X) < 1300)
    arena = smoothstep((Y - 5380) / 120)
    z = z * (1 - arena) + (z.min() * 0 + (2700 - 5420 * tg) - 70) * arena + 0.00004 * X ** 2 * arena
    M.Z = z

    # линии
    blueL = M.line('Синяя «Лесенка» L', 'blue', [(-120, -40), (-850, 520), (-250, 1050), (-900, 1600), (-280, 2150),
                                                 (-900, 2700), (-260, 3250), (-880, 3800), (-300, 4350), (-700, 4900), (-250, 5480)])
    blueR = M.line('Синяя «Лесенка» R', 'blue', [(120, -40), (300, 400), (880, 900), (260, 1450), (900, 2000),
                                                 (280, 2550), (880, 3100), (300, 3650), (860, 4200), (300, 4750), (250, 5480)])
    M.carve(blueL, half=16, blend=30, smooth_s=40)
    M.carve(blueR, half=16, blend=30, smooth_s=40)
    main = M.line('Главная «Зигзаг»', 'green',
                  [(0, -40), (500, 180), (1000, 430), (1170, 560), (1060, 700), (0, 1250), (-1000, 1780), (-1170, 1910),
                   (-1060, 2050), (0, 2600), (1000, 3130), (1170, 3260), (1060, 3400), (0, 3950), (-1000, 4480),
                   (-1170, 4610), (-1060, 4750), (-350, 5080), (0, 5200), (0, 5480)], main=True)
    M.carve(main, half=55, blend=45, smooth_s=90, lip=18)
    chute = M.line('Красная «Жёлоб» (по линии падения)', 'red',
                   [(0, -40), (40, 900), (-40, 1900), (40, 2900), (-30, 3900), (20, 4700), (0, 5200), (0, 5480)])
    M.lobby = (0, -300, 520, 300)
    M.dropin = [[(-260, -150), (0, -148), (260, -150)]]

    # события главной
    for fr, kind in [(0.05, 'kick'), (0.065, 'kick'), (0.08, 'kick')]:
        M.mark(kind, *M.at(main, fr))
    berms = [(1170, 560), (-1170, 1910), (1170, 3260), (-1170, 4610)]
    for b in berms:
        M.mark('berm', b[0] + np.sign(b[0]) * 40, b[1], 'берма-стена 24')
    legs = [(0.12, 0.27), (0.31, 0.47), (0.52, 0.68), (0.72, 0.88)]
    for i, (a, b) in enumerate(legs):
        for d in (0.02, 0.032, 0.044, 0.056):
            M.mark('kick', *M.at(main, a + d))
        M.mark('kickL', *M.at(main, a + 0.40 * (b - a)), 'RampL' if i == 0 else '')
        if i in (0, 1):
            M.mark('rail', *M.at(main, a + 0.62 * (b - a)))
        else:
            M.mark('drop', *M.at(main, a + 0.62 * (b - a)))
        M.mark('quarter', *M.at(main, a + 0.82 * (b - a)))
    M.mark('giant', *M.at(main, 0.955), 'финальный гэп через реку')
    # шорткаты через шпильки (гэп с конца ноги на следующую ногу)
    M.mark('gapline', 0, 0, pts=[(930, 470), (930, 760)])
    M.mark('gapline', 0, 0, pts=[(-930, 1820), (-930, 2120)])
    M.mark('gapline', 0, 0, pts=[(930, 3170), (930, 3470)])
    M.mark('gapline', 0, 0, pts=[(-930, 4520), (-930, 4820)])
    # жёлоб: пересечения с ногами = дроп с внутренней стенки + вылет с кромки
    for fr in (0.11, 0.33, 0.55, 0.77):
        M.mark('drop', *M.at(chute, fr))
        M.mark('giant', *M.at(chute, fr + 0.035))
    # north-shore: мост над главной в лесу
    M.mark('shore', 0, 0, pts=[(-700, 600), (-520, 900), (-330, 1060)])
    M.mark('shore', 0, 0, pts=[(620, 1500), (760, 1780), (880, 1990)])
    M.mark('step', *M.at(blueR, 0.5)); M.mark('step', *M.at(blueL, 0.62))
    for L in (blueL, blueR):
        for fr in np.arange(0.08, 0.95, 0.11):
            M.mark('kick', *M.at(L, fr))
    # «вау»
    M.wowp(1, 0, 120, 'DropIn: весь зигзаг виден внизу')
    M.wowp(2, 1050, 620, 'гэп через шпильку')
    M.wowp(3, 0, 1270, 'жёлоб: перелёт над главной')
    M.wowp(4, 0, 2650, 'ворота в каньон')
    M.wowp(5, 0, 5300, 'финал: гэп через реку')

    # прыжки для профиля
    for fr, lab, ang in [(0.42 * (0.27 - 0.12) + 0.12, 'RampL', 28), (0.52 + 0.4 * 0.16, 'RampL', 28), (0.955, 'гэп через реку', 26)]:
        _, k = M.s_of(main, *M.at(main, fr)); M.jumps.append(dict(line=main, k=k, ang=ang, label=lab, lip=8))
    for fr in (0.145, 0.365, 0.585, 0.805):
        _, k = M.s_of(chute, *M.at(chute, fr)); M.jumps.append(dict(line=chute, k=k, ang=12, label='вылет с кромки', lip=10))
    M.cam = dict(elev=24, azim=-90)
    return M
