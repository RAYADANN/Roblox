import json
from layouts import ALL

GREY = {
    'roof': (163, 162, 165), 'ledge': (163, 162, 165), 'low': (200, 200, 196), 'mid': (140, 140, 145),
    'high': (90, 90, 96), 'perim': (70, 70, 76), 'wallrun': (185, 190, 196), 'ramp': (175, 175, 178),
    'deck': (150, 150, 156), 'pillar': (100, 100, 105), 'plank': (175, 165, 150),
}

def lua_box(b):
    t = '{' + ','.join(f'"{x}"' for x in b['tags']) + '}'
    w = f'"{b["wedge"]}"' if b['wedge'] else 'nil'
    c = GREY[b['k']]
    return (f'{{"{b["n"]}","{b["f"]}",{b["x0"]},{b["x1"]},{b["z0"]},{b["z1"]},{b["y0"]},{b["y1"]},"{b["k"]}",{t},{w},'
            f'{c[0]},{c[1]},{c[2]}}}')

HEAD = r'''
local CS = game:GetService("CollectionService")
local SS = game:GetService("ServerStorage")
local root = SS:FindFirstChild("Maps_Blockout")
if not root then root = Instance.new("Folder"); root.Name = "Maps_Blockout"; root.Parent = SS end
if root:FindFirstChild(ID) then return "exists: " .. ID end
local model = Instance.new("Model"); model.Name = ID
model:SetAttribute("DisplayName", DISPLAY); model:SetAttribute("Blockout", true); model:SetAttribute("LayoutVersion", "v3")
local folders = {}
local function F(name) local f = folders[name]; if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = model; folders[name] = f end; return f end
local function mk(cls, name, parent, size, cf, rgb, tags)
    local p = Instance.new(cls); p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf
    p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    for _, t in ipairs(tags or {}) do CS:AddTag(p, t) end
    p.Parent = parent; return p
end
-- floor: 16-stud checker in two greys (scale reads in screenshots)
local ff = F("Floor")
local nx, nz = math.floor(2 * HX / 16), math.floor(2 * HZ / 16)
for i = 0, nx - 1 do for j = 0, nz - 1 do
    local x = -HX + 8 + i * 16; local z = -HZ + 8 + j * 16
    local c = ((i + j) % 2 == 0) and {205, 205, 208} or {188, 188, 192}
    mk("Part", "Tile", ff, Vector3.new(16, 2, 16), CFrame.new(x, -1, z), c, {})
end end
local DIRV = { ["+x"] = Vector3.new(1,0,0), ["-x"] = Vector3.new(-1,0,0), ["+z"] = Vector3.new(0,0,1), ["-z"] = Vector3.new(0,0,-1) }
for _, b in ipairs(BOXES) do
    local name, fold, x0, x1, z0, z1, y0, y1, kind, tags, wedge = b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11]
    local rgb = { b[12], b[13], b[14] }
    local cx, cy, cz = (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2
    local p
    if wedge then
        local d = DIRV[wedge]
        local len = (math.abs(d.X) > 0) and (x1 - x0) or (z1 - z0)
        local wid = (math.abs(d.X) > 0) and (z1 - z0) or (x1 - x0)
        local pos = Vector3.new(cx, cy, cz)
        -- WedgePart: high end is local +Z, so LookVector (-Z) must point to the low end
        p = mk("WedgePart", name, F(fold), Vector3.new(wid, y1 - y0, len), CFrame.lookAt(pos, pos - d), rgb, tags)
    else
        p = mk("Part", name, F(fold), Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame.new(cx, cy, cz), rgb, tags)
    end
    p:SetAttribute("Kind", kind)
end
local sp = F("Spawns")
for i, s in ipairs(SPAWNS) do
    local pos = Vector3.new(s[1], s[5] - 0.5, s[2])
    local p = mk("Part", string.format("Spawn%02d", i), sp, Vector3.new(4, 1, 4), CFrame.lookAt(pos, pos + Vector3.new(s[3], 0, s[4])), {60, 200, 90}, {})
    p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Transparency = 0.35
end
local bp = F("BotPoints")
for i, s in ipairs(BOTS) do
    local p = mk("Part", string.format("BP%02d", i), bp, Vector3.new(2, 1, 2), CFrame.new(s[1], s[3] - 0.5, s[2]), {255, 255, 255}, {})
    p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Transparency = 1
end
model.Parent = root
local n = 0 for _, d in ipairs(model:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
return "built " .. ID .. " parts=" .. n
'''

def gen(m):
    boxes = ',\n'.join(lua_box(b) for b in m['boxes'])
    sp = ','.join(f'{{{x},{z},{fx},{fz},{y}}}' for x, z, fx, fz, y in m['spawns'])
    bots = ','.join(f'{{{x},{z},{y}}}' for x, z, y in m['bots'])
    disp = {'Rooftops': 'Rooftops (blockout)', 'Lanes': 'Lanes (blockout)', 'Overpass': 'Overpass (blockout)'}[m['id']]
    pre = (f'local ID = "{m["id"]}"\nlocal DISPLAY = "{disp}"\nlocal HX, HZ = {m["hx"]}, {m["hz"]}\n'
           f'local BOXES = {{\n{boxes}\n}}\nlocal SPAWNS = {{{sp}}}\nlocal BOTS = {{{bots}}}\n')
    return pre + HEAD

if __name__ == '__main__':
    for f in ALL:
        m = f()
        open(f'build_{m["id"]}.luau', 'w').write(gen(m))
        print(m['id'], len(m['boxes']), 'boxes', len(gen(m)), 'chars')
