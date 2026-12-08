import sys, os, importlib, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common
OUT = '/mnt/user-data/outputs/level_bike_v1'
os.makedirs(OUT, exist_ok=True)
for v in sys.argv[1:]:
    t0 = time.time()
    M = importlib.import_module(v).build()
    rep = [M.title]
    for L in M.lines:
        z = M.sample(L['x'], L['y'])
        dz = z[0] - z[-1]; s = M.length(L)
        up = int((common.np.diff(z) > 2).sum())
        rep.append(f"{L['name']}: {s:.0f} st, перепад {dz:.0f}, {s/100:.0f} с @100 ({s/120:.0f}@120, {s/80:.0f}@80), подъёмных шагов {up}")
    pr = common.profile(M, f'{OUT}/{M.name}_profile.png')
    for name, s, dz, notes in pr:
        rep += [f'  {name}: ' + n for n in notes]
    common.top(M, f'{OUT}/{M.name}_top.png', figsize=getattr(M, 'figsize', (13.5, 13)))
    common.view3d(M, f'{OUT}/{M.name}_3d.png', **getattr(M, 'cam', {}))
    rep.append(f'marks: ' + ', '.join(f"{k}={sum(1 for m in M.marks if m['kind']==k)}" for k in sorted(set(m['kind'] for m in M.marks))))
    open(f'{OUT}/{M.name}_report.txt', 'w').write('\n'.join(rep) + '\n')
    print('\n'.join(rep)); print('time', round(time.time() - t0, 1))
