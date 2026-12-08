local ID = "Lab"
local DISPLAY = "Lab (blockout v4)"
local HX, HZ = 64, 64
local BOXES = {
{"RoomW_a","Rooms",21,23,-64,-50,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomW_a_E","Rooms",50,64,21,23,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomW_a_S","Rooms",-23,-21,50,64,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomW_a_W","Rooms",-64,-50,-23,-21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomW_b","Rooms",21,23,-40,-22,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomW_b_E","Rooms",22,40,21,23,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomW_b_S","Rooms",-23,-21,22,40,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomW_b_W","Rooms",-40,-22,-23,-21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_a","Rooms",22,26,-23,-21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_a_E","Rooms",21,23,22,26,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_a_S","Rooms",-26,-22,21,23,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_a_W","Rooms",-23,-21,-26,-22,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_win","Rooms",26,34,-23,-21,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoomS_win_E","Rooms",21,23,26,34,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoomS_win_S","Rooms",-34,-26,21,23,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoomS_win_W","Rooms",-23,-21,-34,-26,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoomS_b","Rooms",34,40,-23,-21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_b_E","Rooms",21,23,34,40,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_b_S","Rooms",-40,-34,21,23,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_b_W","Rooms",-23,-21,-40,-34,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_c","Rooms",50,64,-23,-21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_c_E","Rooms",21,23,50,64,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_c_S","Rooms",-64,-50,21,23,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomS_c_W","Rooms",-23,-21,-64,-50,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"RoomCrate","Rooms",36,42,-52,-46,0,6,"mid",{"Climbable"},nil,170,170,172},
{"RoomCrate_E","Rooms",46,52,36,42,0,6,"mid",{"Climbable"},nil,170,170,172},
{"RoomCrate_S","Rooms",-42,-36,46,52,0,6,"mid",{"Climbable"},nil,170,170,172},
{"RoomCrate_W","Rooms",-52,-46,-42,-36,0,6,"mid",{"Climbable"},nil,170,170,172},
{"RoomTank","Rooms",48,56,-40,-32,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"RoomTank_E","Rooms",32,40,48,56,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"RoomTank_S","Rooms",-56,-48,32,40,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"RoomTank_W","Rooms",-40,-32,-56,-48,0,8.5,"cont",{"Climbable","WallRunnable"},nil,150,150,155},
{"RoomLow","Rooms",30,38,-34,-31,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoomLow_E","Rooms",31,34,30,38,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoomLow_S","Rooms",-38,-30,31,34,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"RoomLow_W","Rooms",-34,-31,-38,-30,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"AtriumN_a","Atrium",-22,-8,-23,-21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"AtriumN_a_E","Atrium",21,23,-22,-8,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"AtriumN_a_S","Atrium",8,22,21,23,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"AtriumN_a_W","Atrium",-23,-21,8,22,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"AtriumN_b","Atrium",8,21,-23,-21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"AtriumN_b_E","Atrium",21,23,8,21,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"AtriumN_b_S","Atrium",-21,-8,21,23,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"AtriumN_b_W","Atrium",-23,-21,-21,-8,0,16,"wall",{"WallRunnable","NoClimb"},nil,120,124,132},
{"Planter","Atrium",-15,-9,-15,-9,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"Planter_E","Atrium",9,15,-15,-9,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"Planter_S","Atrium",9,15,9,15,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"Planter_W","Atrium",-15,-9,9,15,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"Platform","Halls",-14,14,-64,-54,0,9,"ledge",{"Climbable","WallRunnable"},nil,163,162,165},
{"Platform_E","Halls",54,64,-14,14,0,9,"ledge",{"Climbable","WallRunnable"},nil,163,162,165},
{"Platform_S","Halls",-14,14,54,64,0,9,"ledge",{"Climbable","WallRunnable"},nil,163,162,165},
{"Platform_W","Halls",-64,-54,-14,14,0,9,"ledge",{"Climbable","WallRunnable"},nil,163,162,165},
{"PlatformRamp","Halls",-21,-14,-64,-54,0,9,"ramp",{},"+x",180,178,185},
{"PlatformRamp_E","Halls",54,64,-21,-14,0,9,"ramp",{},"+z",180,178,185},
{"PlatformRamp_S","Halls",14,21,54,64,0,9,"ramp",{},"-x",180,178,185},
{"PlatformRamp_W","Halls",-64,-54,14,21,0,9,"ramp",{},"-z",180,178,185},
{"HallCrate","Halls",-4,4,-40,-34,0,6,"mid",{"Climbable"},nil,170,170,172},
{"HallCrate_E","Halls",34,40,-4,4,0,6,"mid",{"Climbable"},nil,170,170,172},
{"HallCrate_S","Halls",-4,4,34,40,0,6,"mid",{"Climbable"},nil,170,170,172},
{"HallCrate_W","Halls",-40,-34,-4,4,0,6,"mid",{"Climbable"},nil,170,170,172},
{"HallLow","Halls",8,16,-30,-27,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"HallLow_E","Halls",27,30,8,16,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"HallLow_S","Halls",-16,-8,27,30,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"HallLow_W","Halls",-30,-27,-16,-8,0,3.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"PlatformRail","Halls",-6,6,-54,-53,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"PlatformRail_E","Halls",53,54,-6,6,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"PlatformRail_S","Halls",-6,6,53,54,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"PlatformRail_W","Halls",-54,-53,-6,6,9,12.5,"low",{"Vaultable","NoWallRun"},nil,205,205,200},
{"Pillar","Atrium",-3,3,-3,3,0,28,"high",{"NoClimb","NoWallRun"},nil,85,85,92},
{"WallN","Walls",-68,68,-68,-64,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallS","Walls",-68,68,64,68,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallW","Walls",-68,-64,-64,64,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76},
{"WallE","Walls",64,68,-64,64,0,24,"perim",{"WallRunnable","NoClimb"},nil,70,70,76}
}
local SPAWNS = {{56,-56,-1,1,0},{56,56,-1,-1,0},{-56,56,1,-1,0},{-56,-56,1,1,0},{0,-59,0,1,9},{59,0,-1,0,9},{0,59,0,-1,9},{-59,0,1,0,9}}
local BOTS = {{0,-14,0},{14,0,0},{0,14,0},{-14,0,0},{0,-44,0},{44,0,0},{0,44,0},{-44,0,0},{40,-40,0},{40,40,0},{-40,40,0},{-40,-40,0},{54,-28,0},{28,54,0},{-54,28,0},{-28,-54,0},{0,-58,9},{58,0,9},{0,58,9},{-58,0,9},{-34,-40,0},{40,-34,0},{34,40,0},{-40,34,0}}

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
