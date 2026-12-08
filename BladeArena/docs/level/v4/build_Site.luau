local ID = "Site"
local DISPLAY = "Site (blockout v4)"
local HX, HZ = 80, 64
local BOXES = {
{"ShellN_a","Frame",-40,-30,-26,-24,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellN_a_r","Frame",30,40,24,26,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellN_b","Frame",-22,20,-26,-24,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellN_b_r","Frame",-20,22,24,26,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellN_c","Frame",28,40,-26,-24,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellN_c_r","Frame",-40,-28,24,26,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellW_a","Frame",-40,-38,-24,-6,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellW_a_r","Frame",38,40,6,24,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellW_b","Frame",-40,-38,12,26,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"ShellW_b_r","Frame",38,40,-26,-12,0,8,"wall",{"Climbable","WallRunnable"},nil,120,124,132},
{"InnerW_a","Frame",-13,-11,-24,-8,0,8,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"InnerW_a_r","Frame",11,13,8,24,0,8,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"SlabN","Frame",-40,40,-26,-6,8,9,"deck",{"Climbable"},nil,160,158,175},
{"SlabN_r","Frame",-40,40,6,26,8,9,"deck",{"Climbable"},nil,160,158,175},
{"SlabW","Frame",-40,-6,-6,6,8,9,"deck",{"Climbable"},nil,160,158,175},
{"SlabW_r","Frame",6,40,-6,6,8,9,"deck",{"Climbable"},nil,160,158,175},
{"RampN","Frame",0,20,-34,-26,0,9,"ramp",{},"+x",180,178,185},
{"RampN_r","Frame",-20,0,26,34,0,9,"ramp",{},"-x",180,178,185},
{"RoofWall","Frame",-12,-10,-22,-4,9,17,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoofWall_r","Frame",10,12,4,22,9,17,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoofRail","Frame",-36,-20,-26,-25,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoofRail_r","Frame",20,36,25,26,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoofCrate","Frame",22,28,-20,-14,9,15,"mid",{"Climbable"},nil,170,170,172},
{"RoofCrate_r","Frame",-28,-22,14,20,9,15,"mid",{"Climbable"},nil,170,170,172},
{"HallCrate","Frame",-30,-24,-16,-10,0,6,"mid",{"Climbable"},nil,170,170,172},
{"HallCrate_r","Frame",24,30,10,16,0,6,"mid",{"Climbable"},nil,170,170,172},
{"Scaffold","Scaffold",-56,40,-64,-58,8,9,"deck",{"Climbable"},nil,160,158,175},
{"Scaffold_r","Scaffold",-40,56,58,64,8,9,"deck",{"Climbable"},nil,160,158,175},
{"ScaffoldRamp","Scaffold",40,56,-64,-58,0,9,"ramp",{},"-x",180,178,185},
{"ScaffoldRamp_r","Scaffold",-56,-40,58,64,0,9,"ramp",{},"+x",180,178,185},
{"HoardNW","Yard",-60,-58,-64,-42,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HoardNW_r","Yard",58,60,42,64,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HoardW","Yard",-80,-62,0,2,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"HoardW_r","Yard",62,80,-2,0,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"ContN","Yard",46,54,-54,-34,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"ContN_r","Yard",-54,-46,34,54,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"Mixer","Yard",-32,-26,-46,-40,0,6,"mid",{"Climbable"},nil,170,170,172},
{"Mixer_r","Yard",26,32,40,46,0,6,"mid",{"Climbable"},nil,170,170,172},
{"Pipes","Yard",-12,2,-48,-44,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"Pipes_r","Yard",-2,12,44,48,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"StackW","Yard",-72,-64,20,40,0,17,"cont2",{"WallRunnable","NoClimb"},nil,100,100,106},
{"StackW_r","Yard",64,72,-40,-20,0,17,"cont2",{"WallRunnable","NoClimb"},nil,100,100,106},
{"SandBagsW","Yard",-56,-52,-20,-10,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"SandBagsW_r","Yard",52,56,10,20,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"CrateW","Yard",-66,-60,-26,-20,0,6,"mid",{"Climbable"},nil,170,170,172},
{"CrateW_r","Yard",60,66,20,26,0,6,"mid",{"Climbable"},nil,170,170,172},
{"CraneMast","Landmark",62,66,-56,-52,0,44,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"CraneMast_r","Landmark",-66,-62,52,56,0,44,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"WallN","Walls",-84,84,-68,-64,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallS","Walls",-84,84,64,68,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallW","Walls",-84,-80,-64,64,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallE","Walls",80,84,-64,64,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76}
}
local SPAWNS = {{-72,-56,1,1,0},{72,56,-1,-1,0},{-72,54,1,-1,0},{72,-54,-1,1,0},{-30,-61,1,0,9},{30,61,-1,0,9},{-70,-8,1,0,0},{70,8,-1,0,0}}
local BOTS = {{-50,-30,0},{50,30,0},{-70,-50,0},{70,50,0},{-20,-38,0},{20,38,0},{-25,-15,9},{25,15,9},{0,-12,0},{0,12,0},{-20,-18,0},{20,18,0},{-56,12,0},{56,-12,0},{-60,50,0},{60,-50,0},{10,-52,0},{-10,52,0},{-10,-61,9},{10,61,9},{0,-14,9},{0,14,9}}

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
