"""coder-systems race (14.11): src/shared/RaceTrack.luau из геометрии V2 (tools/terrain_data/V2_layout.luau).
Главная линия «Флоу» (lines[2]) → сглаженная ломаная с шагом STEP studs, ворота (равномерно по длине, в стороне от
рамп/рельс/ступеней и реки), финиш на арене, стартовая решётка на настиле лобби A (docs/reports/builder_lobby.md).
Запуск: python3 tools/race/gen_race_track.py tools/terrain_data/V2_layout.luau src/shared/RaceTrack.luau
Высоты Y — из схемы (для уклона ботов); точную высоту земли сервер берёт лучом в рантайме."""
import json, math, sys

STEP = 24.0          # studs между точками пути
GATES = 12           # контрольных ворот (без финиша)
GATE_RADIUS = 45.0   # studs: полуширина ворот (арка 90)
AVOID = 70.0         # studs: ворота не ближе к рампе/рельсу/ступени
RIVER = (2830.0, 3070.0)  # z мира: гэп через реку — ворот нет
FINISH_BACK = 40.0   # studs до конца линии — финиш
START_SKIP = 260.0   # studs: первые ворота не раньше


def catmull(p0, p1, p2, p3, t):
    t2, t3 = t * t, t * t * t
    return tuple(0.5 * ((2 * p1[i]) + (-p0[i] + p2[i]) * t + (2 * p0[i] - 5 * p1[i] + 4 * p2[i] - p3[i]) * t2
                        + (-p0[i] + 3 * p1[i] - 3 * p2[i] + p3[i]) * t3) for i in range(3))


def main(src, dst):
    s = open(src, encoding='utf8').read()
    j = json.loads(s[s.index('[==[') + 4:s.index(']==]')])
    pts = [tuple(p) for p in j['lines'][2]['pts']]  # (x, Y, z) мир
    dense = []
    for i in range(len(pts) - 1):
        p0 = pts[max(i - 1, 0)]; p1 = pts[i]; p2 = pts[i + 1]; p3 = pts[min(i + 2, len(pts) - 1)]
        for k in range(16):
            dense.append(catmull(p0, p1, p2, p3, k / 16))
    dense.append(pts[-1])
    out = [dense[0]]; acc = 0.0
    for a, b in zip(dense, dense[1:]):
        d = math.dist(a, b)
        acc += d
        if acc >= STEP:
            out.append(b); acc = 0.0
    if math.dist(out[-1], dense[-1]) > 4:
        out.append(dense[-1])
    S = [0.0]
    for a, b in zip(out, out[1:]):
        S.append(S[-1] + math.hypot(b[0] - a[0], b[2] - a[2]))
    L = S[-1]
    # препятствия главной линии (блокаут = места рамп)
    obst = [(o['x'], o['z']) for o in j['blockout'] if o['tag'] in ('Ramp', 'Rail', 'Step', 'Quarter')]

    def at(sv):
        for i in range(len(S) - 1):
            if S[i + 1] >= sv:
                t = (sv - S[i]) / max(S[i + 1] - S[i], 1e-6)
                a, b = out[i], out[i + 1]
                p = tuple(a[k] + (b[k] - a[k]) * t for k in range(3))
                dx, dz = b[0] - a[0], b[2] - a[2]; n = math.hypot(dx, dz)
                return p, (dx / n, dz / n)
        a, b = out[-2], out[-1]; dx, dz = b[0] - a[0], b[2] - a[2]; n = math.hypot(dx, dz)
        return out[-1], (dx / n, dz / n)

    def bad(sv):
        p, _ = at(sv)
        if RIVER[0] <= p[2] <= RIVER[1]:
            return True
        return any(math.hypot(p[0] - x, p[2] - z) < AVOID for x, z in obst)

    gates = []
    span = (L - FINISH_BACK - START_SKIP)
    for k in range(GATES):
        want = START_SKIP + span * k / GATES
        best = None
        for d in range(0, 400, 8):
            for sv in (want + d, want - d):
                if START_SKIP <= sv <= L - FINISH_BACK - 150 and not bad(sv):
                    best = sv; break
            if best is not None:
                break
        gates.append(best if best is not None else want)
    gates.append(L - FINISH_BACK)
    lines = []
    lines.append('--!strict')
    lines.append('-- RaceTrack (coder-systems race, 14.11): гоночная трасса V2 — главная линия «Флоу» (GDD «Режимы игры v1»).')
    lines.append('-- СГЕНЕРИРОВАНО tools/race/gen_race_track.py из tools/terrain_data/V2_layout.luau — руками не править, перезапустить.')
    lines.append('-- Мир: X = x схемы, Z = y схемы − 2900, Y = высота схемы + 300 (builder_v2.md). Y точек — схема (уклон для ботов);')
    lines.append('-- высоту земли сервер берёт лучом вниз в рантайме (рельеф собран с фичами 4 studs, рампы — Map_V2).')
    lines.append('--   Points — путь гонки с шагом %.0f studs (по нему боты, прогресс, места, отставание);' % STEP)
    lines.append('--   Gates  — ворота по порядку: S (studs вдоль пути), P (центр на линии), D (направление гонки XZ), R (полуширина);')
    lines.append('--            последние = финиш (Finish = true). Ворота не ближе %.0f studs к рампам/рельсам/ступеням, не над рекой.' % AVOID)
    lines.append('--   Grid   — стартовая решётка 2×5 на настиле лобби A (за линией START, лицом к спуску), 10 слотов.')
    lines.append('local RaceTrack = {}')
    lines.append('')
    lines.append('export type Gate = { Index: number, S: number, P: Vector3, D: Vector3, R: number, Finish: boolean }')
    lines.append('')
    lines.append('RaceTrack.Id = "V2"')
    lines.append('RaceTrack.Zone = 1 -- участок (карта) V2 = зона 1 (DropIn лобби A)')
    lines.append('RaceTrack.Length = %.1f -- studs по XZ' % L)
    lines.append('-- stylua: ignore')
    lines.append('RaceTrack.Points = {')
    row = []
    for p in out:
        row.append('V(%.1f, %.1f, %.1f)' % p)
        if len(row) == 4:
            lines.append('\t' + ', '.join(row) + ','); row = []
    if row:
        lines.append('\t' + ', '.join(row) + ',')
    lines.append('}')
    lines.append('')
    lines.append('RaceTrack.Gates = {')
    for i, sv in enumerate(gates):
        p, d = at(sv)
        lines.append('\t{ Index = %d, S = %.1f, P = V(%.1f, %.1f, %.1f), D = V(%.4f, 0, %.4f), R = %.0f, Finish = %s },' % (
            i + 1, sv, p[0], p[1], p[2], d[0], d[1], GATE_RADIUS, 'true' if i == len(gates) - 1 else 'false'))
    lines.append('} :: { Gate }')
    lines.append('')
    # решётка: настил лобби A, O = (0, 2522, -3080), линия START z_local 36.5; ряды 33 и 22, дорожки x −28..28
    lines.append('-- Слоты 1..10: передний ряд (1–5), задний (6–10). Y — пол настила; сервер уточняет лучом.')
    lines.append('RaceTrack.Grid = {')
    for zl in (33, 22):
        for x in (0, -14, 14, -28, 28):
            lines.append('\tV(%d, 2523.1, %.1f),' % (x, zl - 3080))
    lines.append('}')
    lines.append('RaceTrack.GridLook = V(0, 0, 1) -- вниз по склону (+Z)')
    lines.append('')
    lines.append('-- Пады-очереди по умолчанию (если в лобби нет Part с тегом RacePad): по бокам дорожки от спавна к старту.')
    lines.append('RaceTrack.PadSpots = { Quick = V(-30, 2522, -3104), Big = V(30, 2522, -3104) }')
    lines.append('')
    lines.append('return RaceTrack')
    txt = '\n'.join(lines) + '\n'
    txt = txt.replace('local RaceTrack = {}', 'local V = Vector3.new\nlocal RaceTrack = {}', 1)
    open(dst, 'w', encoding='utf8').write(txt)
    print('points', len(out), 'length', round(L), 'gates', [round(g) for g in gates])
    for i, sv in enumerate(gates):
        p, d = at(sv); print(i + 1, round(sv), [round(c) for c in p])


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
