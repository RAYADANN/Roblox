import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio_lua import lua_val, hexrgb
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def call(grp, dest='RobotStd2_stage', imp='RobotImport_std2', ver=1):
    meta = json.load(open(os.path.join(ROOT, 'out', f'std2_{grp}', 'parts.json')))
    P = meta['parts']
    a, b = max(((p, q) for i, p in enumerate(P) for q in P[i + 1:]), key=lambda pq: (pq[0]['c'][0] - pq[1]['c'][0]) ** 2 + (pq[0]['c'][2] - pq[1]['c'][2]) ** 2 + 0.01 * (pq[0]['c'][1] - pq[1]['c'][1]) ** 2)
    r3 = lambda v: [round(x, 4) for x in v]
    acc = {i: r3(hexrgb(v['tint'])) for i, v in meta['items'].items()}
    data = {'theme': 'generic', 'ref': [[a['name']] + r3(a['c']), [b['name']] + r3(b['c'])],
            'colors': {k: r3(v) for k, v in meta['colors'].items()}, 'accent': acc, 'glow': r3(meta['glow']),
            'items': {k: {'cat': v['cat'], 'slot': v['slot']} for k, v in meta['items'].items()}}
    return ('local DATA = ' + lua_val(data) + '\n'
            f'return require(game.ServerStorage.RobotWave1Tools.Assemble:Clone())(DATA, "{dest}", "{imp}", {ver})\n')
for g in sys.argv[1:]:
    open(f'/tmp/call_{g}.lua', 'w').write(call(g))
