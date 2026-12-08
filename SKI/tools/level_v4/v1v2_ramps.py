"""SKI level-v4 шаг 3: сколько рамп можно добавить в V1/V2 (без стройки). Собирает V1/V2 кодом level_v1 (как run.full, без картинок),
считает рампы по линиям, затем пробует догрузить кит плотнее (каждые 2.6–3.6 с, те же проверки посадки ≤28° на 130/175/200).
python3 v1v2_ramps.py → out/v1v2_ramps.json"""
import sys, os, json, importlib
import numpy as np
H = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(H, '..', 'level_v1'))
import kit, run as R1   # модули level_v1
from gen import VREF


def per_line(V):
    out = {}
    for L in V.lines:
        s, t = V.times(L); m = L['y'] <= V.finish_y; xs, ys, t = L['x'][m], L['y'][m], t[m]
        n = 0
        for k in V.kickers + V.tables + V.woods:
            x, y = k.get('lx', k.get('x')), k.get('ly', k.get('y'))
            d = np.hypot(xs - x, ys - y)
            if d.min() < max(70, k.get('hw', 0) if k in V.tables else 70):
                n += 1
        out[L['name']] = dict(T=float(t[-1]), ramps=n, every=float(t[-1] / max(n, 1)))
    return out


res = {}
for nm in sys.argv[1:] or ['var_v1', 'var_v2']:
    V, forest = importlib.import_module(nm).build()
    kit.enforce_downhill(V); kit.enforce_downhill(V, min_deg=2.3)
    R1.resolve_woods(V)
    kit.tables_check(V); kit.giants_check(V); kit.woods_check(V)
    V.woods = [w for w in V.woods if w['ok']]
    for r in V.rail_specs:
        kit.rail(V, *r)
    kit.place_kit(V)
    before = per_line(V); nk0 = sum(1 for k in V.kickers if not k['giant'])
    kit.place_kit(V, every=(2.6, 3.6), seed=11)         # догрузка поверх существующих (placed учитывает старые, мин. 200 st)
    after = per_line(V); nk1 = sum(1 for k in V.kickers if not k['giant'])
    sizes = {s_: sum(1 for k in V.kickers[-(nk1 - nk0):] if k['size'] == s_) for s_ in 'SML'} if nk1 > nk0 else {}
    res[V.name] = dict(kick_before=nk0, kick_after=nk1, sizes_added=sizes, before=before, after=after,
                       added=[(k['size'], round(float(k['lx'])), round(float(k['ly'])), round(float(k['t']), 1), round(float(k['land']))) for k in V.kickers[-(nk1 - nk0):]] if nk1 > nk0 else [])
    print(V.name, nk0, '->', nk1, sizes)
    for L in before:
        print(f"  {L}: {before[L]['ramps']} ({before[L]['every']:.1f} с) -> {after[L]['ramps']} ({after[L]['every']:.1f} с)")
json.dump(res, open(os.path.join(H, 'out', 'v1v2_ramps.json'), 'w'), ensure_ascii=False, indent=1)
