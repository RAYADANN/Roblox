local ID = "Overpass"
local DISPLAY = "Overpass (blockout)"
local HX, HZ = 96, 80
local BOXES = {
{"DeckW","Overpass",-44,-36,-44,44,8,10,"deck",{"Climbable","NoWallRun"},nil,150,150,156},
{"DeckW_r","Overpass",36,44,-44,44,8,10,"deck",{"Climbable","NoWallRun"},nil,150,150,156},
{"RampWN","Overpass",-44,-36,-76,-44,0,10,"ramp",{},"+z",175,175,178},
{"RampWN_r","Overpass",36,44,44,76,0,10,"ramp",{},"-z",175,175,178},
{"PillarW1","Overpass",-42,-38,-38,-34,0,8,"pillar",{"NoParkour"},nil,100,100,105},
{"PillarW1_r","Overpass",38,42,34,38,0,8,"pillar",{"NoParkour"},nil,100,100,105},
{"PillarW2","Overpass",-42,-38,-14,-10,0,8,"pillar",{"NoParkour"},nil,100,100,105},
{"PillarW2_r","Overpass",38,42,10,14,0,8,"pillar",{"NoParkour"},nil,100,100,105},
{"PillarX1","Overpass",-18,-14,-2,2,0,8,"pillar",{"NoParkour"},nil,100,100,105},
{"PillarX1_r","Overpass",14,18,-2,2,0,8,"pillar",{"NoParkour"},nil,100,100,105},
{"DeckLow","Overpass",-42,-38,-26,-20,10,13.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"DeckLow_r","Overpass",38,42,20,26,10,13.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"RunWallW","Field",-88,-86,-20,20,0,16,"wallrun",{"WallRunnable","NoClimb"},nil,185,190,196},
{"RunWallW_r","Field",86,88,-20,20,0,16,"wallrun",{"WallRunnable","NoClimb"},nil,185,190,196},
{"TowerNW","Field",-84,-72,-70,-58,0,14,"high",{"NoClimb"},nil,90,90,96},
{"TowerNW_r","Field",72,84,58,70,0,14,"high",{"NoClimb"},nil,90,90,96},
{"TowerSW","Field",-84,-72,58,70,0,14,"high",{"NoClimb"},nil,90,90,96},
{"TowerSW_r","Field",72,84,-70,-58,0,14,"high",{"NoClimb"},nil,90,90,96},
{"CrateA","Field",-21,-15,-33,-27,0,7,"mid",{"Climbable"},nil,140,140,145},
{"CrateA_r","Field",15,21,27,33,0,7,"mid",{"Climbable"},nil,140,140,145},
{"CrateB","Field",11,17,-57,-51,0,7,"mid",{"Climbable"},nil,140,140,145},
{"CrateB_r","Field",-17,-11,51,57,0,7,"mid",{"Climbable"},nil,140,140,145},
{"ShieldN","Field",-32,-24,-68,-64,0,7,"mid",{"Climbable"},nil,140,140,145},
{"ShieldN_r","Field",24,32,64,68,0,7,"mid",{"Climbable"},nil,140,140,145},
{"LowN","Field",-3,3,-72,-69,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"LowN_r","Field",-3,3,69,72,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"CrateC","Field",-67,-61,-31,-25,0,7,"mid",{"Climbable"},nil,140,140,145},
{"CrateC_r","Field",61,67,25,31,0,7,"mid",{"Climbable"},nil,140,140,145},
{"CrateD","Field",-73,-67,21,27,0,7,"mid",{"Climbable"},nil,140,140,145},
{"CrateD_r","Field",67,73,-27,-21,0,7,"mid",{"Climbable"},nil,140,140,145},
{"LowW","Field",-64,-56,48,51,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"LowW_r","Field",56,64,-51,-48,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"ShieldSW","Field",-63,-57,56,62,0,7,"mid",{"Climbable"},nil,140,140,145},
{"ShieldSW_r","Field",57,63,-62,-56,0,7,"mid",{"Climbable"},nil,140,140,145},
{"RampWS","Overpass",-44,-36,44,76,0,10,"ramp",{},"-z",175,175,178},
{"RampEN","Overpass",36,44,-76,-44,0,10,"ramp",{},"+z",175,175,178},
{"DeckX","Overpass",-36,36,-4,4,8,10,"deck",{"Climbable","NoWallRun"},nil,150,150,156},
{"DeckSign","Landmark",-3,3,-3,3,10,17,"mid",{"NoClimb"},nil,140,140,145},
{"WallN","Walls",-100,100,-84,-80,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallS","Walls",-100,100,80,84,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallW","Walls",-100,-96,-80,80,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallE","Walls",96,100,-80,80,0,24,"perim",{"WallRunnable"},nil,70,70,76}
}
local SPAWNS = {{-88,-74,1,1,0},{88,74,-1,-1,0},{-88,74,1,-1,0},{88,-74,-1,1,0},{-92,0,0,1,0},{92,0,0,-1,0},{-28,-74,0,1,0},{28,74,0,-1,0},{-60,68,1,-1,0},{60,-68,-1,1,0},{-80,-40,1,0,0},{80,40,-1,0,0}}
local BOTS = {{0,0,10},{-40,0,10},{40,0,10},{-40,-30,10},{40,30,10},{0,-40,0},{0,40,0},{-60,0,0},{60,0,0},{-60,-50,0},{60,50,0},{-60,40,0},{60,-40,0},{-20,-60,0},{20,60,0},{-80,0,0},{80,0,0}}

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
