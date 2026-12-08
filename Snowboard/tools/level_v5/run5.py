"""level-v5: python run5.py var_v1 [norender] — сборка варианта, кит, проверки, картинки docs/level/v5/<V>_*.png"""
import sys, os, time, importlib, pickle
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit5, render5
OUT = sys.argv[3] if len(sys.argv) > 3 else os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
os.makedirs(OUT, exist_ok=True)
t0 = time.time()
mod = importlib.import_module(sys.argv[1])
V, forest = mod.build()
rep = [V.title, '']
rep += kit5.giants_check(V)
rep += kit5.place_kit(V)
for r in getattr(V, 'rail_specs', []):
    kit5.rail(V, *r)
rep.append(kit5.decor(V, forest))
rep += kit5.checks(V)
L = [l for l in V.lines if l['main']][0]
s, t = V.times(L)
z = V.sample(L['x'], L['y'])
rep.append(f"главная: {s[-1]:.0f} st гориз., перепад {z[0]-z[-1]:.0f}, ≈{t[-1]:.0f} с при 175 (≈{t[-1]*175/150:.0f} с при 150)")
for LL in V.lines:
    s2, t2 = V.times(LL)
    rep.append(f"  {LL['name']}: {s2[-1]:.0f} st, ≈{t2[-1]:.0f} с")
print('\n'.join(rep)); print('time', round(time.time() - t0, 1))
open(os.path.join(OUT, f'{V.name}_report.txt'), 'w').write('\n'.join(rep) + '\n')
np.save(os.path.join(OUT, f'{V.name}_Z.npy'), V.Z.astype(np.float32))
if False:
    pickle.dump(V, f)
if 'norender' not in sys.argv:
    render5.top(V, os.path.join(OUT, f'{V.name}_top.png'), rep)
    render5.persp(V, os.path.join(OUT, f'{V.name}_3d.png'), title=V.title + ' — вид с вершины')
    extra = [l for l in V.lines if l['diff'] == 'red']
    render5.profile(V, os.path.join(OUT, f'{V.name}_profile.png'), extra[0] if extra else None)
    print('render', round(time.time() - t0, 1))
