import sys, os, json, numpy as np, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tgen4, tgen
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'level_v3'))
import render
from tgen import route, fit_landing, find_lip
mod = importlib.import_module(sys.argv[1])
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'docs', 'level', 'v4') + os.sep
os.makedirs(out, exist_ok=True)
for pas in (1, 2):
    V, main, J, parts, rl = mod.build()
    newair = {}
    for j in J:
        j['y'] = find_lip(V, j['L'], j['y'])
        f = fit_landing(V, j['L'], j['y'], j['lip'], j['T'], **j.get('kw', {}))
        newair.setdefault(j['L']['name'], []).append(f['air'])
        if pas == 2: print(j['id'], 'uphill', round(f['uphill'], 2))
    if pas == 1:
        tgen.AIR.clear(); tgen.AIR.update(newair)
# главная прописывается последней (чужие посадки не ложатся на неё буграми)
sub = dict(main); sub['ice'] = []
V._apply(sub)
for j in J:
    r = V.jump(j['L'], j['y'], j['lip'], lip_h=j['kw'].get('lip_h', 1.5)); j['r'] = r
    print(j['id'], 't', round(r['t'], 2), 'dist', round(r['dist']), 'h', round(r['hmax']), 'rel', round(r['rel']), 'lipslope', round(r['slope_lip']))
risk = route(parts, rl)
for L in [main, risk]:
    s, t = V.times(L)
    print(L['name'][:40], 'len', round(s[-1]), 'time', round(t[-1], 1), 'drop', round(L['z'][0] - L['z'][-1]))
if 'norender' not in sys.argv:
    render.top(V, out + 'M2_top.png', J)
    MJ = [dict(id=j['id'], r=V.jump(main, j['y'], j['lip'])) for j in J if j['L'] is main]
    RJ = [dict(id=j['id'], r=V.jump(risk, j['y'], j['lip'], lip_h=12)) for j in J]
    render.profile(V, out + 'M2_profile.png', [(main, MJ), (risk, RJ)])
    if '3d' in sys.argv:
        render.persp(V, out + 'M2_3d.png', title=V.title + ' — вид с вершины')
np.save('M2_Z.npy', V.Z.astype(np.float32))
