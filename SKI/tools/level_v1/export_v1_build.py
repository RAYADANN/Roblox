"""level-V1-build: экспорт V1 «Slopestyle Valley» в Luau-чанки для Studio (tools/level_v1/build/).
python3 export_v1_build.py → build/V1_hm_XX.luau (карта высот, zstd+base64) + build/V1_layout.luau (Parts).
Мир: X = x + XOFF (0), Y = z + YOFF, Z = Z0 − y (Z0 = −2600: вниз по склону = −Z, карта Z −1702…−14698, TestSlope не задет).
Повтор пайплайна run.full без картинок; проверка, что рельеф совпадает с out/V1_Z.npy."""
import os, sys, base64
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kit, run
from gen import XMIN, YMIN, NC, NR, KICK
from scipy.ndimage import minimum_filter
import zstandard

PREFIX, XOFF, Z0, ZONE = 'V1', 0, -2600, 1
OUTD = os.path.join(HERE, 'build')
LINES = {-790: ('LeftBank', 'red'), -450: ('Left', 'blue'), -150: ('Center', 'green'), 150: ('Center', 'green'), 450: ('Right', 'blue'), 790: ('RightBank', 'red')}

import importlib
mod = importlib.import_module('var_v1')
V, forest = mod.build()
kit.enforce_downhill(V); kit.enforce_downhill(V, min_deg=2.3)
run.resolve_woods(V)
kit.tables_check(V); kit.giants_check(V); kit.woods_check(V)
V.woods = [w for w in V.woods if w['ok']]
for r in V.rail_specs:
    kit.rail(V, *r)
kit.place_kit(V)
ref = np.load(os.path.join(HERE, 'out', 'V1_Z.npy'))
dz = float(np.abs(V.Z.astype(np.float32) - ref).max())
print('Z vs out/V1_Z.npy max diff', dz)
assert dz < 0.01

os.makedirs(OUTD, exist_ok=True)
Z = V.Z
YOFF = int(np.ceil(40 - Z.min()))
surf = kit.surf_mats(V)
side = np.full(Z.shape, kit.MAT['Rock'], np.uint8)
mn = minimum_filter(Z, size=5, mode='nearest')
depth = np.clip(np.ceil((Z - (np.minimum(Z, mn) - 40)) / 4), 10, 255).astype(np.uint8)
top = np.clip(np.round((Z + YOFF) * 8), 0, 65535).astype(np.uint16)
assert (Z + YOFF).max() * 8 < 65535
cctx = zstandard.ZstdCompressor(level=19)
RPM = 256
for m0 in range(0, NR, RPM):
    m1 = min(NR, m0 + RPM)
    raw = top[m0:m1].astype('<u2').tobytes() + (surf[m0:m1] | (side[m0:m1] << 4)).tobytes() + depth[m0:m1].tobytes()
    b64 = base64.b64encode(cctx.compress(raw)).decode()
    with open(os.path.join(OUTD, f'{PREFIX}_hm_{m0 // RPM:02d}.luau'), 'w') as f:
        f.write(f'-- level-V1-build: карта высот V1, ряды {m0}..{m1 - 1} (tools/level_v1/export_v1_build.py, не править руками)\n')
        f.write(f'return {{ r0 = {m0}, nr = {m1 - m0}, nc = {NC}, rawLen = {len(raw)}, d = "{b64}" }}\n')

S = lambda x, y: float(V.sample(x, y)[0])
W = lambda x, y, z: [round(float(x) + XOFF, 2), round(float(z) + YOFF, 2), round(float(Z0 - y), 2)]
D = lambda ux, uy: [round(float(ux), 4), round(float(-uy), 4)]
MEAN = mod.MEAN
lay = dict(meta=dict(YOFF=YOFF, Z0=Z0, XOFF=XOFF, ZONE=ZONE, XMIN_W=XMIN + XOFF, YMIN=YMIN, NC=NC, NR=NR, PREFIX=PREFIX, TITLE='V1 Slopestyle Valley'),
           kickers=[], woods=[], rails=[], dropins=[], nodes=[], tables=[])
for k in V.kickers:
    lay['kickers'].append(dict(id=k['id'], name=k.get('name', ''), size=k['size'], pos=W(k['lx'], k['ly'], k['z']), dir=D(k['ux'], k['uy']),
                               sl=round(float(k['sl']), 2), rho=k['rho'], h=k['h'], w=k['w'], giant=k['giant'], t=round(float(k['t']), 2), land=round(float(k['land']), 1)))
kw = KICK['WOOD']
for w in V.woods:
    lay['woods'].append(dict(id=w['id'], name=w['name'], pos=W(w['x'], w['y'], w['z']), dir=D(w['ux'], w['uy']), sl=round(float(w['sim']['sl'] if 'sl' in w['sim'] else 0), 2),
                             rho=kw['rho'], h=kw['h'], w=kw['w'], t=round(float(w['tt']), 2)))
for g in V.tables:
    ev = g['ev']; x = g['x']; y = ev['y'] - float(V.warp(np.array([x]))[0])
    lay['tables'].append(dict(id=g['id'], name=g['name'], lip=W(x, y, S(x, y)), hw=g['hw'], t=round(float(g['tt']), 2)))
for r in V.rails:
    za, zb = S(r['x0'], r['y0']), S(r['x1'], r['y1'])
    ss = np.linspace(0, 1, 30)
    gm = V.sample(r['x0'] + (r['x1'] - r['x0']) * ss, r['y0'] + (r['y1'] - r['y0']) * ss) - (za + (zb - za) * ss)
    hg = max(3.0 if r['kind'] == 'Rail' else 2.0, float(gm.max()) + 2.0)
    lay['rails'].append(dict(kind=r['kind'], a=W(r['x0'], r['y0'], za + hg), b=W(r['x1'], r['y1'], zb + hg), h=round(hg, 1), entry=True))
for m in V.marks:
    if m['kind'] == 'dropin':
        off = int(round(m['x'] - float(MEAN(30))))
        ln, diff = LINES[off]
        lay['dropins'].append(dict(line=ln, diff=diff, pos=W(m['x'], m['y'], S(m['x'], m['y'])), dir=D(0, 1)))
L = [l for l in V.lines if l['main']][0]
s, z = V.line_profile(L)
for q in np.arange(0, s[-1], 50.0):
    i = min(int(np.searchsorted(s, q)), len(s) - 1)
    if L['y'][i] > V.finish_y + 40:
        break
    lay['nodes'].append(W(L['x'][i], L['y'][i], z[i] + 3))
fx = float(MEAN(V.finish_y))
lay['finish'] = dict(pos=W(fx, V.finish_y, S(fx, V.finish_y)), dir=D(0, 1), width=1900)
lx, ly = float(MEAN(-480)), -480.0
lay['lobby'] = dict(pos=W(lx, ly, S(lx, ly)), dir=D(0, 1))
with open(os.path.join(OUTD, f'{PREFIX}_layout.luau'), 'w', encoding='utf-8') as f:
    f.write('-- level-V1-build: раскладка Parts V1 (tools/level_v1/export_v1_build.py, не править руками)\n')
    f.write('return ' + kit.lua(lay) + '\n')
print('YOFF', YOFF, 'kickers', len(lay['kickers']), 'woods', len(lay['woods']), 'rails', len(lay['rails']), 'dropins', len(lay['dropins']),
      'nodes', len(lay['nodes']), 'tables', len(lay['tables']), 'finish', lay['finish']['pos'], 'lobby', lay['lobby']['pos'])
print('lobby zone z', S(lx, ly), 'plateau min/max', float(V.sample(np.linspace(-300, 300, 7) + lx, np.full(7, ly)).min()), float(V.sample(np.linspace(-300, 300, 7) + lx, np.full(7, ly)).max()))
