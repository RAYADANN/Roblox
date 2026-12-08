local ID = "Rooftops"
local DISPLAY = "Rooftops (blockout)"
local HX, HZ = 88, 88
local BOXES = {
{"Bld_NW","Buildings",-88,-36,-88,-36,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_CW","Buildings",-88,-36,-24,24,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_SW","Buildings",-88,-36,36,88,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_NC","Buildings",-24,24,-88,-36,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_CC","Buildings",-24,24,-24,24,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_SC","Buildings",-24,24,36,88,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_NE","Buildings",36,88,-88,-36,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_CE","Buildings",36,88,-24,24,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Bld_SE","Buildings",36,88,36,88,0,8,"roof",{"Climbable","WallRunnable"},nil,163,162,165},
{"Hut","RoofCover",-80,-68,-80,-70,8,15,"mid",{"Climbable"},nil,140,140,145},
{"Hut_E","RoofCover",70,80,-80,-68,8,15,"mid",{"Climbable"},nil,140,140,145},
{"Hut_S","RoofCover",68,80,70,80,8,15,"mid",{"Climbable"},nil,140,140,145},
{"Hut_W","RoofCover",-80,-70,68,80,8,15,"mid",{"Climbable"},nil,140,140,145},
{"AC","RoofCover",-60,-54,-76,-72,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC_E","RoofCover",72,76,-60,-54,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC_S","RoofCover",54,60,72,76,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC_W","RoofCover",-76,-72,54,60,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC2","RoofCover",-50,-46,-54,-48,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC2_E","RoofCover",48,54,-50,-46,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC2_S","RoofCover",46,50,48,54,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC2_W","RoofCover",-54,-48,46,50,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"CrateN","RoofCover",-14,-6,-64,-58,8,15,"mid",{"Climbable"},nil,140,140,145},
{"CrateN_E","RoofCover",58,64,-14,-6,8,15,"mid",{"Climbable"},nil,140,140,145},
{"CrateN_S","RoofCover",6,14,58,64,8,15,"mid",{"Climbable"},nil,140,140,145},
{"CrateN_W","RoofCover",-64,-58,6,14,8,15,"mid",{"Climbable"},nil,140,140,145},
{"CrateN_low","RoofCover",-5,1,-58,-54,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"CrateN_low_E","RoofCover",54,58,-5,1,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"CrateN_low_S","RoofCover",-1,5,54,58,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"CrateN_low_W","RoofCover",-58,-54,-1,5,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"ShieldN","RoofCover",-4,4,-80,-76,8,15,"mid",{"Climbable"},nil,140,140,145},
{"ShieldN_E","RoofCover",76,80,-4,4,8,15,"mid",{"Climbable"},nil,140,140,145},
{"ShieldN_S","RoofCover",-4,4,76,80,8,15,"mid",{"Climbable"},nil,140,140,145},
{"ShieldN_W","RoofCover",-80,-76,-4,4,8,15,"mid",{"Climbable"},nil,140,140,145},
{"VentN","RoofCover",10,16,-48,-42,8,15,"mid",{"Climbable"},nil,140,140,145},
{"VentN_E","RoofCover",42,48,10,16,8,15,"mid",{"Climbable"},nil,140,140,145},
{"VentN_S","RoofCover",-16,-10,42,48,8,15,"mid",{"Climbable"},nil,140,140,145},
{"VentN_W","RoofCover",-48,-42,-16,-10,8,15,"mid",{"Climbable"},nil,140,140,145},
{"Billboard","RoofCover",-66,-54,-59,-57,8,20,"high",{"NoClimb"},nil,90,90,96},
{"Billboard_E","RoofCover",57,59,-66,-54,8,20,"high",{"NoClimb"},nil,90,90,96},
{"Billboard_S","RoofCover",54,66,57,59,8,20,"high",{"NoClimb"},nil,90,90,96},
{"Billboard_W","RoofCover",-59,-57,54,66,8,20,"high",{"NoClimb"},nil,90,90,96},
{"Plank","Bridges",8,12,-36,-24,6.5,8,"plank",{"NoWallRun"},nil,175,165,150},
{"Plank_E","Bridges",24,36,8,12,6.5,8,"plank",{"NoWallRun"},nil,175,165,150},
{"Plank_S","Bridges",-12,-8,24,36,6.5,8,"plank",{"NoWallRun"},nil,175,165,150},
{"Plank_W","Bridges",-36,-24,-12,-8,6.5,8,"plank",{"NoWallRun"},nil,175,165,150},
{"StreetCrate","StreetCover",-36,-30,-4,4,0,7,"mid",{"Climbable"},nil,140,140,145},
{"StreetCrate_E","StreetCover",-4,4,-36,-30,0,7,"mid",{"Climbable"},nil,140,140,145},
{"StreetCrate_S","StreetCover",30,36,-4,4,0,7,"mid",{"Climbable"},nil,140,140,145},
{"StreetCrate_W","StreetCover",-4,4,30,36,0,7,"mid",{"Climbable"},nil,140,140,145},
{"StreetShield","StreetCover",26,34,-76,-72,0,7,"mid",{"Climbable"},nil,140,140,145},
{"StreetShield_E","StreetCover",72,76,26,34,0,7,"mid",{"Climbable"},nil,140,140,145},
{"StreetShield_S","StreetCover",-34,-26,72,76,0,7,"mid",{"Climbable"},nil,140,140,145},
{"StreetShield_W","StreetCover",-76,-72,-34,-26,0,7,"mid",{"Climbable"},nil,140,140,145},
{"Jersey","StreetCover",-33,-27,-64,-56,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"Jersey_E","StreetCover",56,64,-33,-27,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"Jersey_S","StreetCover",27,33,56,64,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"Jersey_W","StreetCover",-64,-56,27,33,0,3.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"WaterTower","Landmark",-5,5,-5,5,8,24,"high",{"NoClimb","NoWallRun"},nil,90,90,96},
{"AC_C1","RoofCover",12,18,-18,-14,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"AC_C2","RoofCover",-18,-12,14,18,8,11.5,"low",{"Vaultable","NoWallRun"},nil,200,200,196},
{"WallN","Walls",-92,92,-92,-88,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallS","Walls",-92,92,88,92,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallW","Walls",-92,-88,-88,88,0,24,"perim",{"WallRunnable"},nil,70,70,76},
{"WallE","Walls",88,92,-88,88,0,24,"perim",{"WallRunnable"},nil,70,70,76}
}
local SPAWNS = {{-84,-84,1,1,8},{84,-84,-1,1,8},{84,84,-1,-1,8},{-84,84,1,-1,8},{0,-84,0,1,8},{84,0,-1,0,8},{0,84,0,-1,8},{-84,0,1,0,8},{30,-84,0,1,0},{84,30,-1,0,0},{-30,84,0,-1,0},{-84,-30,1,0,0}}
local BOTS = {{-60,-60,8},{-60,0,8},{-60,60,8},{0,-60,8},{0,60,8},{60,-60,8},{60,0,8},{60,60,8},{0,14,8},{-30,-30,0},{-30,30,0},{30,-30,0},{30,30,0},{30,-60,0},{60,30,0},{-30,60,0},{-60,-30,0}}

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
