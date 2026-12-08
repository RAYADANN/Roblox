"""SKI level-v1: python run.py var_v1 — сборка варианта, кит, проверки, картинки и данные в out/"""
import sys, os, time, importlib, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
os.makedirs(OUT, exist_ok=True)


def build(modname, kit_lines=None):
    t0 = time.time()
    V, forest = importlib.import_module(modname).build()
    rep = [V.title, '']
    rep += kit.tables_check(V)
    rep += kit.giants_check(V)
    rep += kit.woods_check(V)
    for r in V.rail_specs:
        kit.rail(V, *r)
    rep += kit.place_kit(V, lines=[l for l in V.lines if l['name'] in kit_lines] if kit_lines else None)
    rep.append(kit.decor(V, forest))
    rep += kit.checks(V)
    print('build', round(time.time() - t0, 1))
    return V, rep


def resolve_woods(V):
    for (id_, name, x0, y0, y1) in getattr(V, 'wood_req', []):
        b = kit.wood_fit(V, x0, y0, y1)
        if b:
            V.wood(id_, b[1], b[2], 0.0, 1.0, name=name)


def three_d(V, R):
    from PIL import Image
    a = os.path.join(OUT, f'{V.name}_3d_a.png'); b = os.path.join(OUT, f'{V.name}_3d_b.png')
    R.golden(V, a, title=f'{V.name}: обзор с лобби, золотой час', cam=(0, -3800, None), head=(0, 1), up=5200, pitch=-38, fov=58, W=1200, H=675)
    hx, hy, hd, nm = V.hero
    R.golden(V, b, title=f'{V.name}: {nm}', cam=(hx + 1100 * hd, hy - 1100, None), head=(-0.75 * hd, 1), up=900, pitch=-24, fov=70, W=1200, H=675)
    c = Image.new('RGB', (1200, 1350)); c.paste(Image.open(a).convert('RGB'), (0, 0)); c.paste(Image.open(b).convert('RGB'), (0, 675))
    c.save(os.path.join(OUT, f'{V.name}_3d.png'))


def full(modname, kit_lines=None, cam=None, render=True):
    import render as R
    t0 = time.time()
    V, forest = importlib.import_module(modname).build()
    rep = [V.title, ''] + kit.enforce_downhill(V) + kit.enforce_downhill(V, min_deg=2.3)
    resolve_woods(V)
    rep += kit.tables_check(V) + kit.giants_check(V) + kit.woods_check(V)
    bad = [w['id'] for w in V.woods if not w['ok']]
    V.woods = [w for w in V.woods if w['ok']]
    if bad:
        rep.append('убраны деревянные дропы с плохой посадкой: ' + ', '.join(bad))
    for r in V.rail_specs:
        kit.rail(V, *r)
    rep += kit.place_kit(V, lines=[l for l in V.lines if l['name'] in kit_lines] if kit_lines else None)
    rep.append(kit.decor(V, forest))
    rep += kit.checks(V)
    S = R.stats(V)
    rep += [''] + V.statlines
    open(os.path.join(OUT, f'{V.name}_report.txt'), 'w').write('\n'.join(rep) + '\n')
    json.dump(dict(S=S, concept=V.concept, title=V.title), open(os.path.join(OUT, f'{V.name}_stats.json'), 'w'), ensure_ascii=False, indent=1)
    np.save(os.path.join(OUT, f'{V.name}_Z.npy'), V.Z.astype(np.float32))
    print('\n'.join(l for l in rep if not l.startswith('  кикер')))
    if render:
        R.top(V, os.path.join(OUT, f'{V.name}_top.png'))
        three_d(V, R)
        R.profile(V, os.path.join(OUT, f'{V.name}_profile.png'))
    print('time', round(time.time() - t0, 1))
    return V


if __name__ == '__main__':
    full(sys.argv[1], render='norender' not in sys.argv)
