local ID = "Lanes"
local DISPLAY = "Lanes (blockout)"
local HX, HZ = 96, 64
local BOXES = {
{"SpineN_W","Spines",-80,-44,-24,-20,0,16,"wallrun",{"WallRunnable","NoClimb"},nil,185,190,196},
{"SpineN_W_r","Spines",44,80,20,24,0,16,"wallrun",{"WallRunnable","NoClimb"},nil,185,190,196},
{"SpineN_E","Spines",44,80,-24,-20,0,16,"wallrun",{"WallRunnable","NoClimb"},nil,185,190,196},
{"SpineN_E_r","Spines",-80,-44,20,24,0,16,"wallrun",{"WallRunnable","NoClimb"},nil,185,190,196},
{"SpineN_Low","Spines",-14,14,-23,-21,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"SpineN_Low_r","Spines",-14,14,21,23,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"BalconyN","Balconies",-36,36,-64,-56,0,8,"ledge",{"Climbable","WallRunnable"},nil,163,162,165},
{"BalconyN_r","Balconies",-36,36,56,64,0,8,"ledge",{"Climbable","WallRunnable"},nil,163,162,165},
{"RampN","Ramps",36,68,-64,-56,0,8,"ramp",{},"-x",175,175,178},
{"RampN_r","Ramps",-68,-36,56,64,0,8,"ramp",{},"+x",175,175,178},
{"MidCrate","Cover",-36,-28,-12,-4,0,7,"mid",{"Climbable"},nil,140,140,145},
{"MidCrate_r","Cover",28,36,4,12,0,7,"mid",{"Climbable"},nil,140,140,145},
{"MidLow","Cover",-60,-52,4,7,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"MidLow_r","Cover",52,60,-7,-4,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"EndTank","Cover",-78,-68,-5,5,0,12,"high",{"NoClimb"},nil,90,90,96},
{"EndTank_r","Cover",68,78,-5,5,0,12,"high",{"NoClimb"},nil,90,90,96},
{"LaneCrateA","Cover",-67,-61,-46,-40,0,7,"mid",{"Climbable"},nil,140,140,145},
{"LaneCrateA_r","Cover",61,67,40,46,0,7,"mid",{"Climbable"},nil,140,140,145},
{"LaneLow","Cover",-4,4,-42,-39,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"LaneLow_r","Cover",-4,4,39,42,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"LaneCrateB","Cover",49,55,-42,-36,0,7,"mid",{"Climbable"},nil,140,140,145},
{"LaneCrateB_r","Cover",-55,-49,36,42,0,7,"mid",{"Climbable"},nil,140,140,145},
{"YardCrate","Cover",-90,-84,-36,-30,0,7,"mid",{"Climbable"},nil,140,140,145},
{"YardCrate_r","Cover",84,90,30,36,0,7,"mid",{"Climbable"},nil,140,140,145},
{"HubBlock","Landmark",-4,4,-4,4,0,12,"high",{"NoClimb"},nil,90,90,96},
{"WallN","Walls",-100,100,-68,-64,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallS","Walls",-100,100,64,68,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallW","Walls",-100,-96,-64,64,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallE","Walls",96,100,-64,64,0,24,"perim",{"WallRunnable"},nil,70,70,76}
}
local SPAWNS = {{-92,-46,1,0,0},{92,46,-1,0,0},{-92,2,1,0,0},{92,-2,-1,0,0},{-92,46,1,0,0},{92,-46,-1,0,0},{-62,-15,1,0,0},{62,15,-1,0,0},{-62,15,1,0,0},{62,-15,-1,0,0},{-30,-60,0,1,8},{30,60,0,-1,8}}
local BOTS = {{0,0,0},{-40,0,0},{40,0,0},{-84,0,0},{84,0,0},{-30,-40,0},{30,-40,0},{-80,-44,0},{80,-44,0},{-30,40,0},{30,40,0},{-80,44,0},{80,44,0},{0,-60,8},{0,60,8},{-30,-22,0},{30,22,0}}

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
