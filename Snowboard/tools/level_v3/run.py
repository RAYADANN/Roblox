import sys, json, numpy as np, importlib
import render
from tgen import route, fit_landing, find_lip
name = sys.argv[1]
mod = importlib.import_module('var' + name)
import os
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'docs', 'level', 'v3') + os.sep
import tgen
for pas in (1, 2):
    V, main, J, parts, rlabel = mod.build()
    newair = {}
    for j in J:
        j['y'] = find_lip(V, j['L'], j['y'])
        f = fit_landing(V, j['L'], j['y'], j['lip'], j['T'], **j.get('kw', {}))
        newair.setdefault(j['L']['name'], []).append(f['air'])
        if f['uphill'] > 0 and pas == 2:
            print('WARN uphill after landing', j['id'], round(f['uphill'], 2))
    if pas == 1:
        tgen.AIR.clear(); tgen.AIR.update(newair)
res = {}
for j in J:
    r = V.jump(j['L'], j['y'], j['lip'], lip_h=j.get('kw', {}).get('lip_h', 1.5)); j['r'] = r
    res[j['id']] = dict(name=j['name'], t=round(float(r['t']), 2), dist=round(float(r['dist'])), hmax=round(float(r['hmax'])),
                        rel=round(float(r['rel'])), lipslope=round(float(r['slope_lip'])))
    print(j['id'], res[j['id']])
risk = route(parts, rlabel)
RJ = []
for j in J:
    if any(p[0] is j['L'] and p[1] <= j['y'] < p[2] for p in parts):
        RJ.append(dict(id=j['id'], r=V.jump(risk, j['y'], j['lip'], lip_h=j.get('kw', {}).get('lip_h', 1.5))))
MJ = [dict(id=j['id'], r=V.jump(main, j['y'], j['lip'], lip_h=j.get('kw', {}).get('lip_h', 1.5))) for j in J if j['L'] is main]
info = {}
for L in [main, risk]:
    s, t = V.times(L)
    info[L['name']] = dict(len=round(float(s[-1])), time=round(float(t[-1]), 1), drop=round(float(L['z'][0] - L['z'][-1])))
    print(L['name'], info[L['name']])
for L in V.lines:
    if L['tunnel']:
        m = L['mode'] == 2
        cover = V.sample(L['x'][m], L['y'][m]) - L['z'][m]
        info['cave ' + L['name']] = dict(cover_min=round(float(cover.min())), len=int(m.sum() * 6))
        print('cave', L['name'], info['cave ' + L['name']])
if 'notop' not in sys.argv:
    render.top(V, out + f'{name}_top.png', J)
    render.profile(V, out + f'{name}_profile.png', [(main, MJ), (risk, RJ)])
if 'no3d' not in sys.argv:
    render.persp(V, out + f'{name}_3d.png', title=V.title + ' — вид с вершины')
np.save(f'{name}_Z.npy', V.Z.astype(np.float32))
json.dump(dict(jumps=res, lines=info), open(f'{name}_stats.json', 'w'), ensure_ascii=False, indent=1)
