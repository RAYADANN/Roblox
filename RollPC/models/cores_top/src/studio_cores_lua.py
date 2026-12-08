# Luau calls of ServerStorage.RobotWave1Tools.Assemble for each core of a batch (one call per core, same import model)
#   python studio_cores_lua.py <batch> [DEST] [IMPORT] [VER]  -> prints one Luau chunk per core separated by '-----'
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
sys.path.insert(0, os.environ.get('THEMES_SRC', os.path.join(ROOT, '..', 'themes', 'src')))
from studio_lua import lua_val

def calls(batch, dest='RobotModels_cores', imp='RobotImport_coresTop', ver=1):
    meta = json.load(open(os.path.join(ROOT, 'out', batch, 'parts.json')))
    r3 = lambda v: [round(x, 4) for x in v]
    out = []
    for iid, it in meta['items'].items():
        P = [p for p in meta['parts'] if p['item'] == iid]
        # reference pair: Body of the first and of the last core of the batch (SPREAD apart along X -> scale + yaw)
        bodies = [p for p in meta['parts'] if p['kind'] == 'Body']
        a, b = bodies[0], bodies[-1]
        ox = round(it['offsetX'] / 1.6, 4)
        glow = next((r3(p['color']) for p in P if p['kind'] in ('Glow', 'Eyes')), [1, 1, 1])
        acc = {iid: next((r3(p['color']) for p in P if p['kind'] == 'Accent'), [1, 1, 1])}
        data = {'theme': f'cores_{batch}_v{meta["version"]}', 'ref': [[a['name']] + r3(a['c']), [b['name']] + r3(b['c'])],
                'colors': {k: r3(v) for k, v in it['colors'].items()}, 'accent': acc, 'glow': glow,
                'items': {iid: {'cat': 'case', 'slot': 'core'}}}
        out.append('local DATA = ' + lua_val(data) + '\n'
                   f'local r = require(game.ServerStorage.RobotWave1Tools.Assemble:Clone())(DATA, "{dest}", "{imp}", {ver})\n'
                   f'local m = game.ServerStorage["{dest}"].case["{iid}"]\n'
                   f'm:SetAttribute("Theme", "{it["theme"]}"); m:SetAttribute("CoreFit", {it["fit"]}); m:SetAttribute("CoreDisplaySize", {max(it["display"])})\n'
                   f'm:SetAttribute("RarityKey", "{it.get("rarityKey", "")}")\n'
                   f'local off = Vector3.new({ox}, 0, 0)\n'
                   'for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CFrame -= off end end\n'
                   'local s = m.PrimaryPart:FindFirstChild("Socket"); s.WorldPosition = Vector3.new(0, 2.9, 0.35)\n'
                   'return r')
    return out

if __name__ == '__main__':
    a = sys.argv[1:]
    print('\n-----\n'.join(calls(a[0], *a[1:3], *(int(x) for x in a[3:4]))))
