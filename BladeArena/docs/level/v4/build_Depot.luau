local ID = "Depot"
local DISPLAY = "Depot (blockout v4)"
local HX, HZ = 72, 72
local BOXES = {
{"HallRoof","Hall",-32,72,-72,-46,16,17,"roof",{"NoClimb"},nil,140,140,146},
{"HallWall_a","Hall",-32,-22,-46,-44,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HallWall_b","Hall",-12,14,-46,-44,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HallWall_c","Hall",24,48,-46,-44,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HallWall_d","Hall",58,72,-46,-44,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HallWestJamb","Hall",-34,-32,-72,-62,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HallCrateA","Hall",-2,4,-66,-60,0,6,"mid",{"Climbable"},nil,170,170,172},
{"HallCrateB","Hall",30,36,-56,-50,0,6,"mid",{"Climbable"},nil,170,170,172},
{"HallPallets","Hall",52,60,-68,-64,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"HallShelf","Hall",12,26,-72,-68,0,8.5,"cont",{"NoClimb"},nil,150,150,155},
{"ContNW","Containers",-62,-54,-68,-48,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"StackW","Containers",-52,-44,-34,6,0,17,"cont2",{"WallRunnable","NoClimb"},nil,100,100,106},
{"ContW","Containers",-52,-44,16,36,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"JerseyW","Cover",-66,-58,-14,-11,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"CraneLeg1","Crane",-14,-11,-14,-11,0,30,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"CraneLeg2","Crane",11,14,-14,-11,0,30,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"CraneLeg3","Crane",-14,-11,11,14,0,30,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"CraneLeg4","Crane",11,14,11,14,0,30,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"CraneBeamN","Crane",-14,14,-14,-11,27,30,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"CraneBeamS","Crane",-14,14,11,14,27,30,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"ContC","Containers",-10,10,-4,4,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"JerseyC1","Cover",-30,-22,-24,-21,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"JerseyC2","Cover",22,30,21,24,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"CrateC","Cover",-26,-20,14,20,0,6,"mid",{"Climbable"},nil,170,170,172},
{"ContE1","Containers",30,38,-32,-12,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"ContE2","Containers",22,42,30,38,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"StackE","Containers",44,52,-12,28,0,17,"cont2",{"WallRunnable","NoClimb"},nil,100,100,106},
{"StackC","Containers",-26,-10,22,30,0,17,"cont2",{"WallRunnable","NoClimb"},nil,100,100,106},
{"Gallery","Gallery",62,72,-40,44,8,9,"deck",{"Climbable"},nil,160,158,175},
{"GalleryRamp","Gallery",62,72,44,64,0,9,"ramp",{},"-z",180,178,185},
{"GalleryRail1","Gallery",62,63,-24,-8,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"GalleryRail2","Gallery",62,63,16,32,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"ContS1","Containers",-40,-20,40,48,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"ContS2","Containers",-4,16,40,48,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"Truck","Cover",-26,0,56,64,0,10,"truck",{"Climbable","WallRunnable"},nil,135,135,140},
{"JerseyS1","Cover",20,28,58,61,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"JerseyS3","Cover",36,44,50,53,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"OfficeRoof","Office",-72,-44,46,72,16,17,"roof",{"NoClimb"},nil,140,140,146},
{"OfficeN_a","Office",-72,-62,44,46,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"OfficeN_b","Office",-54,-44,44,46,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"OfficeE","Office",-46,-44,46,58,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"OfficeDesk","Office",-62,-54,56,60,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"WallN","Walls",-76,76,-76,-72,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallS","Walls",-76,76,72,76,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallW","Walls",-76,-72,-72,72,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallE","Walls",72,76,-72,72,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76}
}
local SPAWNS = {{-46,-62,1,0,0},{-62,-24,0,1,0},{-66,66,1,-1,0},{8,66,0,-1,0},{50,66,-1,-1,0},{67,-32,0,1,9},{64,-60,-1,0,0},{-24,-60,1,0,0},{-34,28,1,0,0},{56,6,-1,0,0}}
local BOTS = {{0,-58,0},{40,-60,0},{-60,-40,0},{-62,0,0},{-60,40,0},{-30,-10,0},{20,-20,0},{0,20,0},{-30,30,0},{30,0,0},{50,-30,0},{50,40,0},{10,54,0},{-58,52,0},{-34,64,0},{67,0,9},{67,30,9}}

local CS = game:GetService("CollectionService")
local SS = game:GetService("ServerStorage")
local root = SS:FindFirstChild("Maps_Blockout_v4")
if not root then root = Instance.new("Folder"); root.Name = "Maps_Blockout_v4"; root.Parent = SS end
if root:FindFirstChild(ID) then return "exists: " .. ID end
local model = Instance.new("Model"); model.Name = ID
model:SetAttribute("DisplayName", DISPLAY); model:SetAttribute("Blockout", true); model:SetAttribute("LayoutVersion", "v4")
local folders = {}
local function F(name) local f = folders[name]; if not f then f = Instance.new("Folder"); f.Name = name; f.Parent = model; folders[name] = f end; return f end
local function mk(cls, name, parent, size, cf, rgb, tags)
    local p = Instance.new(cls); p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf
    p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
    p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
    for _, t in ipairs(tags or {}) do CS:AddTag(p, t) end
    p.Parent = parent; return p
end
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
