"""V2 «ВЕЕР-КОСА» — с купола веером расходятся 5 линий, сплетаются «косой» (развилки каждые ~6–7 с), внизу сходятся к общему гэпу через реку."""
import numpy as np
from scipy.spatial import cKDTree
from common import Map, smoothstep, noise, densify


def W(y):
    return 300 + 1500 * smoothstep((y + 200) / 2600) - 900 * smoothstep((y - 3700) / 1800)


def build():
    M = Map('V2', 'V2 «ВЕЕР-КОСА» — 5 линий веером с купола, сплетаются и снова сходятся к общему финалу',
            -2600, 2600, -600, 6400)
    X, Y = M.X, M.Y
    tg = np.tan(np.radians(21))
    r = np.hypot(X * 0.8, Y + 300)
    z = 2200 - np.maximum(r - 260, 0) * tg
    z += np.maximum(np.abs(X) - W(Y) - 250, 0) * 0.85                     # хребты по краям веера
    M.canyon = smoothstep((Y - 3150) / 300)
    z += noise(z.shape, 4, 11, 9) * (1 - M.canyon) + noise(z.shape, 10, 12, 12)
    H = 45.0
    t = z / H; f = t - np.floor(t)
    z = z * (1 - 0.7 * M.canyon) + H * (np.floor(t) + f ** 5) * 0.7 * M.canyon
    # река-расщелина и арена
    rv = np.exp(-((Y - 5850) / 55) ** 2)
    z -= 110 * rv
    M.water = rv > 0.6
    zb = 2200 - (6050 + 300 - 260) * tg - 40
    ar = smoothstep((Y - 5980) / 140)
    z = z * (1 - ar) + (zb + 0.00006 * X ** 2) * ar
    M.Z = z

    # линии-коса
    ys = np.arange(-120, 6220, 20.0)
    c0 = np.array([-1, -0.5, 0, 0.5, 1.0])
    c1 = np.array([-0.55, -0.55, 0, 0.55, 0.55])
    lines_xy = []
    for i in range(5):
        m = smoothstep((ys - 3900) / 1100)
        c = c0[i] * (1 - m) + c1[i] * m
        A = 230 * smoothstep((ys - 150) / 500) * (1 - smoothstep((ys - 4200) / 800))
        x = c * (W(ys) - 300) * 0.9 + (0 if i == 2 else 1) * A * np.sin(2 * np.pi * ys / 1300 + i * np.pi)
        if i == 2:
            x = 240 * np.sin(2 * np.pi * ys / 820) * smoothstep((ys - 100) / 300) * (1 - smoothstep((ys - 5000) / 500))
        x = x + np.where(ys < 0, 0, 0)
        lines_xy.append(np.c_[x, ys])
    names = [('Красная «Корни» — рок-гарден, гэпы между соснами', 'red'), ('Синяя «North-shore»', 'blue'),
             ('Главная «Флоу» — бермы и дёрт-джампы', 'green'), ('Синяя «Дёрт-джамп линия»', 'blue'),
             ('Красная «Слоупстайл» — RampL подряд', 'red')]
    Ls = []
    for (nm, df), xy in zip(names, lines_xy):
        L = M.line(nm, df, xy[::6], main=(df == 'green'))
        Ls.append(L)
    # спайны между соседями (низкие, рвутся на развилках)
    pts, hs = [], []
    for i in range(4):
        a, b = lines_xy[i], lines_xy[i + 1]
        mid = (a + b) / 2; gap = np.abs(b[:, 0] - a[:, 0])
        h = 20 * smoothstep((gap - 320) / 160) * smoothstep((mid[:, 1] - 250) / 200) * (1 - smoothstep((mid[:, 1] - 5600) / 100))
        mx, my = densify(mid[::4], 8)
        pts.append(np.c_[mx, my]); hs.append(np.interp(my, mid[:, 1], h))
    P = np.vstack(pts); Hh = np.concatenate(hs)
    tree = cKDTree(P)
    d, idx = tree.query(np.c_[X.ravel(), Y.ravel()], distance_upper_bound=60)
    ok = np.isfinite(d)
    bump = np.zeros(X.size)
    bump[ok] = Hh[idx[ok]] * np.clip(1 - (d[ok] / 34) ** 2, 0, 1) ** 0.6
    M.Z = M.Z + bump.reshape(X.shape)
    for L in Ls:
        M.carve(L, half=18 if not L['main'] else 30, blend=28, smooth_s=50)

    M.lobby = (0, -330, 560, 320)
    M.dropin = [[(-300, -230), (-260, -110), (0, -60), (260, -110), (300, -230)]]
    main = Ls[2]; red_r = Ls[4]; red_l = Ls[0]; bl = Ls[1]; br = Ls[3]
    # развилки (точки сближения соседей)
    for i in range(4):
        a, b = lines_xy[i], lines_xy[i + 1]
        gap = np.abs(b[:, 0] - a[:, 0])
        for k in range(1, len(gap) - 1):
            if gap[k] < gap[k - 1] and gap[k] <= gap[k + 1] and gap[k] < 330 and 300 < a[k, 1] < 4600:
                M.mark('quarter', (a[k, 0] + b[k, 0]) / 2, a[k, 1], '')
    for fr in np.arange(0.06, 0.9, 0.075):
        M.mark('kick', *M.at(main, fr))
    for fr in (0.2, 0.45, 0.7):
        M.mark('berm', *M.at(main, fr))
    for fr in np.arange(0.1, 0.8, 0.12):
        M.mark('kickL', *M.at(red_r, fr))
    for fr in np.arange(0.08, 0.85, 0.045):
        M.mark('kick', *M.at(br, fr))
    for fr in (0.15, 0.35, 0.55, 0.72):
        M.mark('drop', *M.at(red_l, fr))
    M.mark('rail', *M.at(red_l, 0.25)); M.mark('rail', *M.at(main, 0.58)); M.mark('rail', *M.at(br, 0.62))
    for a, b in ((0.1, 0.22), (0.3, 0.42), (0.5, 0.6)):
        M.mark('shore', 0, 0, pts=[M.at(bl, a), M.at(bl, (a + b) / 2), M.at(bl, b)])
        M.mark('drop', *M.at(bl, b))
    M.mark('step', *M.at(main, 0.78)); M.mark('step', *M.at(bl, 0.75))
    for L in (red_l, main, red_r):
        M.mark('giant', *M.at(L, 0.925 if L is not main else 0.93), 'гэп через реку' if L is main else '')
    M.wowp(1, 0, -10, 'DropIn по дуге 180°')
    M.wowp(2, *M.at(red_r, 0.34), '')
    M.wowp(3, *M.at(bl, 0.33), '')
    M.wowp(4, 0, 3250, '')
    M.wowp(5, 0, 5760, '')
    M.mark('ledge', 0, 0, pts=[(-800, 5790), (0, 5795), (800, 5790)])

    for fr, lab, ang in [(0.3, 'кикер', 24), (0.6, 'кикер', 24), (0.93, 'гэп через реку', 24)]:
        _, k = M.s_of(main, *M.at(main, fr)); M.jumps.append(dict(line=main, k=k, ang=ang, label=lab, lip=6))
    for fr in (0.1, 0.34, 0.58, 0.925):
        _, k = M.s_of(red_r, *M.at(red_r, fr)); M.jumps.append(dict(line=red_r, k=k, ang=30, label='RampL' if fr < 0.9 else 'гэп через реку', lip=14))
    M.cam = dict(elev=26, azim=-90)
    return M
