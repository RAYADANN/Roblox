"""V3 «МЕСЫ» — короткий лес наверху, ниже открытая красная долина с цепочкой плато-островов (гэпы с плато на плато) и ножевыми гребнями."""
import numpy as np
from common import Map, smoothstep, noise, densify


def build():
    M = Map('V3', 'V3 «МЕСЫ» — лесной гребень сверху, ниже открытая красная долина с цепочкой плато-островов и гэпами',
            -2200, 2200, -600, 6500)
    X, Y = M.X, M.Y
    t1 = np.tan(np.radians(22)); t2 = np.tan(np.radians(14))
    yr = 1250.0
    zf = 2400 - np.maximum(Y, 0) * t1
    zf = np.where(Y < 0, 2400 + 20 * smoothstep(-Y / 200), zf)
    zc = 2400 - yr * t1 - 60 - (Y - yr) * t2                              # долина ниже кромки (дроп 60)
    rim = smoothstep((Y - yr) / 25)
    base = zf * (1 - rim) + zc * rim
    base += 0.00002 * X ** 2
    base += np.maximum(np.abs(X) - 1900, 0) * 1.6 * rim + np.maximum(np.abs(X) - 1500, 0) * 0.9 * (1 - rim)
    M.canyon = rim
    base += noise(base.shape, 4, 21, 9) * (1 - rim) + noise(base.shape, 14, 22, 10) * rim
    # река и арена
    rv = np.exp(-((Y - 5900) / 45) ** 2)
    base -= 80 * rv
    M.water = rv > 0.55
    ar = smoothstep((Y - 6050) / 120)
    zb = 2400 - yr * t1 - 60 - (6100 - yr) * t2 - 30
    base = base * (1 - ar) + (zb + 0.00005 * X ** 2) * ar
    z = base.copy()

    # плато-острова: (cx, cy, направление°, полудлина a, полуширина b, высота H, сторона пандуса)
    chain = [(-100, 1700, 0, 235, 150, 60, -1), (150, 2250, 0, 235, 150, 64, -1), (400, 2820, 0, 235, 150, 68, -1),
             (450, 3400, 0, 235, 150, 70, -1), (300, 3960, 0, 235, 150, 72, -1), (150, 4500, 0, 235, 150, 72, -1),
             (0, 5050, 0, 235, 160, 74, -1), (-150, 5560, 0, 235, 170, 76, -1)]
    cxy = [(c[0], c[1]) for c in chain]
    pts_ = [(-250, 1250)] + cxy + [(-250, 6000)]
    chain = [(c[0], c[1], np.degrees(np.arctan2(pts_[i + 2][0] - pts_[i][0], pts_[i + 2][1] - pts_[i][1])), *c[3:]) for i, c in enumerate(chain)]
    M.mesas = chain
    rock = np.zeros_like(X)
    for (cx, cy, ang, a, b, H, side) in chain:
        th = np.radians(ang)
        u = (X - cx) * np.sin(th) + (Y - cy) * np.cos(th)       # вдоль (вниз)
        v = (X - cx) * np.cos(th) - (Y - cy) * np.sin(th)       # поперёк
        d = ((np.abs(u) / a) ** 4 + (np.abs(v) / b) ** 4) ** 0.25
        bz = 2400 - yr * t1 - 60 - (cy - yr) * t2 + 0.00002 * cx ** 2
        top = bz + H - u * np.tan(np.radians(9))                   # верх наклонён вперёд 9°
        m = 1 - smoothstep((d - 1) / 0.07)
        zt = np.maximum(z, base * (1 - m) + top * m)
        rock = np.maximum(rock, m)
        # пандус-слик-рок сбоку (заезд из долины на плато)
        ramp_len = (H + 10) / np.tan(np.radians(20))
        rv_ = (np.abs(v) - b * 0.95) * (v * side > 0)
        rm = (np.abs(u) < a * 0.55) & (v * side > 0)
        zr = top - np.clip(rv_, 0, None) / ramp_len * (top - base)
        zt = np.where(rm & (rv_ > 0) & (rv_ < ramp_len), np.maximum(zt, zr), zt)
        z = zt
    # ножевые гребни справа (ridge line)
    rx, ry = densify([(1250, 1450), (1350, 2200), (1150, 2900), (1300, 3600), (1100, 4300), (900, 4900)], 10)
    from scipy.spatial import cKDTree
    tr = cKDTree(np.c_[rx, ry])
    dd, ii = tr.query(np.c_[X.ravel(), Y.ravel()], distance_upper_bound=200)
    ok = np.isfinite(dd)
    s = ii / len(rx)
    hr = 55 * np.clip(np.sin(np.pi * s * 3.0) ** 2 * 0.6 + 0.4, 0, 1)   # гребень рвётся на 3 сегмента
    hr = np.where((np.abs(((s * 3) % 1) - 0.0) < 0.06) | (np.abs(((s * 3) % 1) - 1.0) < 0.06), 0, hr)
    prof = np.clip(1 - (np.maximum(dd - 14, 0) / (hr / np.tan(np.radians(40)) + 1e-6)), 0, 1)
    add = np.zeros(X.size); add[ok] = (hr * prof)[ok]
    z = z + add.reshape(X.shape)
    M.Z = z
    rock = np.maximum(rock, (add.reshape(X.shape) > 8).astype(float))
    M.rock = rock

    # линии
    redM = M.line('Красная «Месы» — с плато на плато', 'red',
                  [(0, -40), (-60, 600), (-120, 1150), (-200, 1450)] + [(c[0], c[1]) for c in chain] + [(-180, 5900), (-150, 6250)])
    mp = [(0, -40), (-250, 500), (-450, 1000), (-550, 1300)]
    for i, (cx, cy, ang, a_, b_, H, side) in enumerate(chain):
        mp.append((cx - 520, cy))
        if i + 1 < len(chain):
            nx, ny = chain[i + 1][:2]
            mp.append(((cx + nx) / 2 - 330, (cy + ny) / 2))
    mp += [(-450, 5900), (-350, 6250)]
    main = M.line('Главная «Долина» — бермы вокруг плато', 'green', mp, main=True)
    blueR = M.line('Синяя «Гребни» (ножевые гребни)', 'blue',
                   [(120, -40), (600, 500), (1100, 1150), (1250, 1450), (1350, 2200), (1150, 2900), (1300, 3600),
                    (1100, 4300), (900, 4900), (500, 5500), (300, 5900), (250, 6250)])
    blueL = M.line('Синяя «Лес → стенки»', 'blue',
                   [(-120, -40), (-700, 500), (-1000, 1150), (-1100, 1700), (-950, 2500), (-750, 3300), (-950, 4000),
                    (-1150, 4700), (-1050, 5400), (-750, 5900), (-650, 6250)])
    M.Z0 = M.Z.copy()
    for L in (main, blueL):
        M.carve(L, half=24 if L is main else 18, blend=30, smooth_s=50)
    M.lobby = (0, -300, 520, 300)
    M.dropin = [[(-260, -150), (0, -145), (260, -150)]]

    # лес: старт-вышка, дёрт-джампы, north-shore
    M.mark('kickL', 0, -60, 'старт-вышка (дерево)')
    for fr in np.arange(0.04, 0.16, 0.025):
        M.mark('kick', *M.at(main, fr))
    M.mark('shore', 0, 0, pts=[(-500, 400), (-700, 700), (-860, 1050)])
    M.mark('drop', -880, 1110, 'деревянный дроп')
    M.mark('rail', *M.at(redM, 0.08))
    M.mark('ledge', 0, 0, pts=[(-1500, yr), (0, yr), (1500, yr)])
    M.mark('drop', 200, yr, 'кромка каньона: дроп 60')
    # плато-гэпы
    for k in range(len(chain) - 1):
        (x0, y0, a0, aa, *_), (x1, y1, *_) = chain[k], chain[k + 1]
        M.mark('kickL', x0 + aa * np.sin(np.radians(a0)) * 0.93, y0 + aa * np.cos(np.radians(a0)) * 0.93)
        M.mark('gapline', 0, 0, pts=[(x0 + 0.5 * (x1 - x0) * 0.55, y0 + 0.5 * (y1 - y0) * 0.55),
                                     (x0 + 0.5 * (x1 - x0) * 1.45, y0 + 0.5 * (y1 - y0) * 1.45)])
    M.mark('giant', chain[-1][0] - 30, chain[-1][1] + 225, 'Rampage-дроп 110 через реку')
    for (cx, cy, ang, a, b, H, side) in chain:
        th = np.radians(ang)
        M.mark('step', cx + side * (b + 90) * np.cos(th), cy - side * (b + 90) * np.sin(th))
    # долина: бермы, кикеры, квотеры у подножия плато
    for fr in (0.2, 0.3, 0.42, 0.52, 0.63, 0.74):
        M.mark('berm', *M.at(main, fr))
    for fr in np.arange(0.24, 0.9, 0.05):
        M.mark('kick', *M.at(main, fr))
    for fr in (0.27, 0.47, 0.69):
        M.mark('quarter', *M.at(main, fr))
    M.mark('shore', 0, 0, pts=[(-470, 5820), (-450, 5900), (-430, 5990)])
    for fr in (0.3, 0.5, 0.7):
        M.mark('drop', *M.at(blueR, fr))
    for fr in np.arange(0.2, 0.9, 0.09):
        M.mark('quarter' if int(fr * 100) % 2 else 'kick', *M.at(blueL, fr))
    M.wowp(1, 0, 60, '')
    M.wowp(2, 200, yr + 90, '')
    M.wowp(3, 280, 2530, '')
    M.wowp(4, 1340, 2200, '')
    M.wowp(5, -150, 5830, '')

    for fr, lab, ang in [(0.08, 'кикер', 24), (0.5, 'кикер', 24), (0.8, 'кикер', 24)]:
        _, k = M.s_of(main, *M.at(main, fr)); M.jumps.append(dict(line=main, k=k, ang=ang, label=lab, lip=6))
    for k_ in range(len(chain) - 1):
        cx, cy, ang, a, *_ = chain[k_]
        _, k = M.s_of(redM, cx + a * 0.93 * np.sin(np.radians(ang)), cy + a * 0.93 * np.cos(np.radians(ang)))
        M.jumps.append(dict(line=redM, k=k, ang=26, label=f'гэп {k_+1}→{k_+2}', lip=8))
    _, k = M.s_of(redM, -190, 1245)
    M.jumps.append(dict(line=redM, k=k, ang=18, label='гэп с кромки на плато 1', lip=6))
    cx, cy, ang, a, *_ = chain[-1]
    _, k = M.s_of(redM, cx + a * 0.9 * np.sin(np.radians(ang)), cy + a * 0.9 * np.cos(np.radians(ang)))
    M.jumps.append(dict(line=redM, k=k, ang=16, label='Rampage-дроп', lip=14))
    M.cam = dict(elev=26, azim=-90)
    return M
