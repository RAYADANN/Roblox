# Generate the Studio Luau that turns an inserted theme FBX (ServerStorage.<IMPORT>.theme_<name>) into final templates
#   ServerStorage.<DEST>/<category>/<itemId>   (structure of docs/robot_mapping_plan.md)
# usage: python studio_lua.py <theme> [DEST] [IMPORT] [MODEL_VERSION] > assemble_<theme>.lua
import sys, os, json
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)

SOCKET = {'legs': (0, 1.8, 0), 'torso': (0, 1.8, 0), 'core': (0, 2.9, 0.35), 'head': (0, 3.7, 0), 'arms': (0, 3.45, 0),
          'shoulders': (0, 3.6, 0), 'reactor': (0, 2.7, -0.65), 'wings': (0, 3.5, -0.7)}
PIVOT = {'legs': (0.4, 1.8, 0), 'arms': (0.95, 3.45, 0), 'shoulders': (1.0, 3.62, 0), 'wings': (0.18, 3.5, -0.86)}
SIDE = {'legs': 'Leg', 'arms': 'Arm', 'shoulders': 'Pad', 'wings': 'Wing'}

LUA = r'''
local SS = game:GetService("ServerStorage")
local DATA = %(data)s
local DEST, IMPORT, VERSION = "%(dest)s", "%(imp)s", %(ver)d
local SOCKET, PIVOT, SIDE = %(socket)s, %(pivot)s, %(side)s
local studSA = game.ReplicatedStorage.RobotModels.gpu.robot_legs_A.robot_legs_A_LegL_Body.SurfaceAppearance
local imp = SS[IMPORT]["theme_" .. DATA.theme]
local src = {}
for _, d in imp:GetDescendants() do if d:IsA("MeshPart") then src[d.Name] = d end end
local function V(t) return Vector3.new(t[1], t[2], t[3]) end
for k, r in DATA.parts do DATA.parts[k] = { n = r[2] .. "_" .. r[1], i = r[2], k = r[3], c = { r[4], r[5], r[6] }, s = { r[7], r[8], r[9] }, col = { r[10], r[11], r[12] } } end
-- reference pair: first part + the one farthest from it (in source coords)
local a = DATA.parts[1]; local b, best = nil, 0
for _, p in DATA.parts do local d = (V(p.c) - V(a.c)).Magnitude if d > best and src[p.n] then b, best = p, d end end
local pa, pb = src[a.n], src[b.n]
local di = pb.Position - pa.Position; local ds = V(b.c) - V(a.c)
local sc = di.Magnitude / ds.Magnitude
local function yaw(v) return math.atan2(v.X, v.Z) end
local phi = yaw(Vector3.new(di.X, 0, di.Z)) - yaw(Vector3.new(ds.X, 0, ds.Z))
local R = CFrame.Angles(0, -phi, 0)
local root = SS:FindFirstChild(DEST) or Instance.new("Folder"); root.Name = DEST; root.Parent = SS
local models, maxerr, maxserr, missing = {}, 0, 0, {}
for id, it in DATA.items do
	local cat = root:FindFirstChild(it.cat) or Instance.new("Folder"); cat.Name = it.cat; cat.Parent = root
	local old = cat:FindFirstChild(id) if old then old:Destroy() end
	local m = Instance.new("Model"); m.Name = id
	m:SetAttribute("ItemId", id); m:SetAttribute("Slot", it.cat); m:SetAttribute("RobotSlot", it.slot)
	m:SetAttribute("Theme", DATA.theme); m:SetAttribute("RobotPart", true); m:SetAttribute("ModelVersion", VERSION)
	models[id] = { m = m, cat = cat, slot = it.slot }
end
for _, p in DATA.parts do
	local s = src[p.n]
	if not s then table.insert(missing, p.n) continue end
	local rel = (s.Position - pa.Position) / sc
	local pred = V(a.c) + R:VectorToWorldSpace(rel)
	maxerr = math.max(maxerr, (pred - V(p.c)).Magnitude)
	local q = s:Clone()
	for _, c in q:GetChildren() do c:Destroy() end
	q.Size = s.Size / sc
	q.CFrame = CFrame.new(V(p.c)) * (R * s.CFrame.Rotation)
	local box = q.CFrame:VectorToWorldSpace(q.Size)
	box = Vector3.new(math.abs(box.X), math.abs(box.Y), math.abs(box.Z))
	maxserr = math.max(maxserr, (box - V(p.s)).Magnitude)
	q.Anchored = true; q.CanCollide = false; q.CanTouch = false; q.CanQuery = false; q.Massless = true
	q.Color = Color3.new(p.col[1], p.col[2], p.col[3])
	local glow = p.k == "Glow" or p.k == "Eyes"
	q.Material = glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	q.CastShadow = (not glow) and math.max(q.Size.X, q.Size.Y, q.Size.Z) > 0.5
	if not glow then studSA:Clone().Parent = q end
	q.Parent = models[p.i].m
end
local report = {}
for id, e in models do
	local m, slot = e.m, e.slot
	local sock = SOCKET[slot]
	local prim
	if SIDE[slot] then
		prim = Instance.new("Part"); prim.Name = id .. "_Body"; prim.Size = Vector3.new(0.2, 0.2, 0.2)
		prim.Transparency = 1; prim.Anchored = true; prim.CanCollide = false; prim.CanTouch = false; prim.CanQuery = false
		prim.CastShadow = false; prim.Massless = true; prim.CFrame = CFrame.new(V(sock)); prim.Parent = m
		local pv = PIVOT[slot]
		for _, sd in { "L", "R" } do
			local host = m:FindFirstChild(id .. "_" .. SIDE[slot] .. sd .. "_Body")
			local at = Instance.new("Attachment"); at.Name = "Pivot" .. sd; at.Parent = host
			at.WorldPosition = Vector3.new(sd == "L" and pv[1] or -pv[1], pv[2], pv[3])
		end
	else
		prim = m:FindFirstChild(id .. "_Body")
	end
	local at = Instance.new("Attachment"); at.Name = "Socket"; at.Parent = prim
	at.WorldPosition = V(sock)
	m.PrimaryPart = prim
	m.Parent = e.cat
	local n = 0 for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
	local cf, size = m:GetBoundingBox()
	table.insert(report, string.format("%%s parts=%%d box=%%.2f,%%.2f,%%.2f", id, n, size.X, size.Y, size.Z))
end
game:GetService("ChangeHistoryService"):SetWaypoint("wave1 assemble " .. DATA.theme)
table.sort(report)
return string.format("%%s sc=%%.2f phi=%%.1f maxPosErr=%%.4f maxSizeErr=%%.4f missing=%%d\n%%s", DATA.theme, sc, math.deg(phi), maxerr, maxserr, #missing, table.concat(report, "\n"))
'''


def lua_val(v):
    if isinstance(v, dict):
        return '{' + ','.join(f'["{k}"]={lua_val(x)}' for k, x in v.items()) + '}'
    if isinstance(v, (list, tuple)):
        return '{' + ','.join(lua_val(x) for x in v) + '}'
    if isinstance(v, str):
        return '"' + v + '"'
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, float):
        return ('%.3f' % v).rstrip('0').rstrip('.')
    return str(v)


def make(theme, dest='RobotModels_wave1', imp='RobotImport_w1', ver=1):
    meta = json.load(open(os.path.join(ROOT, 'out', theme, 'parts.json')))
    parts = [[p['name'][len(p['item']) + 1:], p['item'], p['kind']] + [round(x, 3) for x in p['c'] + p['s']] + [round(c, 3) for c in p['color']]
             for p in meta['parts']]
    items = {k: {'cat': v['cat'], 'slot': v['slot']} for k, v in meta['items'].items()}
    data = {'theme': theme, 'parts': parts, 'items': items}
    return LUA % {'data': lua_val(data), 'dest': dest, 'imp': imp, 'ver': ver, 'socket': lua_val(SOCKET),
                  'pivot': lua_val(PIVOT), 'side': lua_val(SIDE)}


if __name__ == '__main__':
    a = sys.argv[1:]
    print(make(a[0], *(a[1:3]), *(int(x) for x in a[3:4])))


def call(theme, dest='RobotModels_wave1', imp='RobotImport_w1', ver=1):
    """compact call of the installed ModuleScript ServerStorage.RobotWave1Tools.Assemble (see studio/AssembleModule.lua)"""
    meta = json.load(open(os.path.join(ROOT, 'out', theme, 'parts.json')))
    P = meta['parts']
    a = P[0]
    b = max(P, key=lambda p: sum((x - y) ** 2 for x, y in zip(p['c'], a['c'])))
    r3 = lambda v: [round(x, 4) for x in v]
    acc = {p['item']: r3(p['color']) for p in P if p['kind'] == 'Accent'}
    for i in meta['items']:
        acc.setdefault(i, r3(hexrgb(meta['items'][i]['tint'])))
    glow = next((r3(p['color']) for p in P if p['kind'] in ('Glow', 'Eyes')), [1, 1, 1])
    cols = {k: r3(v) for k, v in meta['colors'].items()}
    items = {k: {'cat': v['cat'], 'slot': v['slot']} for k, v in meta['items'].items()}
    data = {'theme': theme, 'ref': [[a['name']] + r3(a['c']), [b['name']] + r3(b['c'])], 'colors': cols, 'accent': acc,
            'glow': glow, 'items': items}
    return ('local DATA = ' + lua_val(data) + '\n'
            f'return require(game.ServerStorage.RobotWave1Tools.Assemble:Clone())(DATA, "{dest}", "{imp}", {ver})\n')


def hexrgb(h):
    h = h.lstrip('#'); return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
