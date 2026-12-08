import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from studio_lua import lua_val, hexrgb
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def call(slot, dest='RobotStd1v2_stage', imp='RobotImport_std1v2', ver=2):
    meta = json.load(open(os.path.join(ROOT, 'out', f'std1v2_{slot}', 'parts.json')))
    P = meta['parts']
    a, b = max(((p, q) for i, p in enumerate(P) for q in P[i + 1:]), key=lambda pq: (pq[0]['c'][0] - pq[1]['c'][0]) ** 2 + (pq[0]['c'][2] - pq[1]['c'][2]) ** 2 + 0.01 * (pq[0]['c'][1] - pq[1]['c'][1]) ** 2)
    r3 = lambda v: [round(x, 4) for x in v]
    acc = {i: r3(hexrgb(v['tint'])) for i, v in meta['items'].items()}
    data = {'theme': 'generic', 'ref': [[a['name']] + r3(a['c']), [b['name']] + r3(b['c'])],
            'colors': {k: r3(v) for k, v in meta['colors'].items()}, 'accent': acc, 'glow': r3(meta['glow']),
            'items': {k: {'cat': v['cat'], 'slot': v['slot']} for k, v in meta['items'].items()}}
    fmt = {k: v['format'] for k, v in meta['items'].items()}
    return ('local DATA = ' + lua_val(data) + '\nlocal FMT = ' + lua_val(fmt) + '\n'
            f'local res = require(game.ServerStorage.RobotWave1Tools.Assemble:Clone())(DATA, "{dest}", "{imp}", {ver})\n')
POST = r'''
-- post-pass: rarity body paint, attributes, sane pivot, anchoring
local SOCK = {legs = Vector3.new(0, 1.8, 0), torso = Vector3.new(0, 1.8, 0), head = Vector3.new(0, 3.7, 0), arms = Vector3.new(0, 3.45, 0)}
local stage = game.ServerStorage[DEST_]
local out = {}
for id, it in DATA.items do
	local m = stage[it.cat][id]
	local tint = Color3.new(DATA.accent[id][1], DATA.accent[id][2], DATA.accent[id][3])
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			local n = d.Name
			if n:sub(-5) == "_Body" and not n:find("_Paint%d_Body$") and d:IsA("MeshPart") then d.Color = tint end
		elseif d:IsA("LuaSourceContainer") then d:Destroy() end
	end
	m:SetAttribute("Format", FMT[id]); m:SetAttribute("Line", "standard"); m:SetAttribute("Theme", "generic")
	local pp = m.PrimaryPart
	pp.PivotOffset = pp.CFrame:ToObjectSpace(CFrame.new(SOCK[it.slot]))
	table.insert(out, id)
end
return res .. "\npost ok " .. #out
'''
for s in sys.argv[1:]:
    open(f'/tmp/call_{s}.lua', 'w').write(call(s) + 'local DEST_ = "RobotStd1v2_stage"\n' + POST)
    print(s, len(open(f'/tmp/call_{s}.lua').read()))
