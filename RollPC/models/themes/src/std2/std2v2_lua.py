# Luau for Studio import of std2v2 groups: one Assemble call per rarity (Body colours differ by rarity).
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from studio_lua import lua_val, hexrgb
def calls(grp, dest='RobotStd2v2_stage', imp='RobotImport_std2v2', ver=2):
    meta = json.load(open(os.path.join(HERE, 'out', f'std2v2_{grp}', 'parts.json')))
    P = meta['parts']
    a, b = max(((p, q) for i, p in enumerate(P) for q in P[i + 1:]), key=lambda pq: (pq[0]['c'][0] - pq[1]['c'][0]) ** 2 + (pq[0]['c'][2] - pq[1]['c'][2]) ** 2 + 0.01 * (pq[0]['c'][1] - pq[1]['c'][1]) ** 2)
    r3 = lambda v: [round(x, 4) for x in v]
    out = []
    ranks = sorted({v['rank'] for v in meta['items'].values()})
    for rk in ranks:
        its = {k: v for k, v in meta['items'].items() if v['rank'] == rk}
        cols = next(iter(its.values()))['colors']
        data = {'theme': f'std2v2_{grp}', 'ref': [[a['name']] + r3(a['c']), [b['name']] + r3(b['c'])],
                'colors': {k: r3(v) for k, v in cols.items()}, 'accent': {i: r3(hexrgb(v['tint'])) for i, v in its.items()},
                'glow': r3(meta['glow']), 'items': {k: {'cat': v['cat'], 'slot': v['slot']} for k, v in its.items()}}
        out.append('do local DATA = ' + lua_val(data) + '\n'
                   f'table.insert(OUT, require(game.ServerStorage.RobotWave1Tools.Assemble:Clone())(DATA, "{dest}", "{imp}", {ver})) end\n')
    return 'local OUT = {}\n' + ''.join(out) + 'return table.concat(OUT, "\\n")\n'
if __name__ == '__main__':
    for g in sys.argv[1:]:
        open(f'/home/claude/w/call_{g}.lua', 'w').write(calls(g))
        print(g, len(open(f'/home/claude/w/call_{g}.lua').read()))
