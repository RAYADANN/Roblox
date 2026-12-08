-- flow 07.11 (coder): Edit-mode stubs for the match flow — run once via MCP execute_luau (Edit). Idempotent: an
-- existing LobbyIsland / PodiumStage / Maps stub is left as is. Builder replaces the VISUAL only (contract in
-- docs/reports/flow_0711.md); names, folders and attributes below are read by the code.
local ServerStorage = game:GetService("ServerStorage")
local arena = workspace:FindFirstChild("Arena")
local acf, asize = arena:GetBoundingBox()
local top = acf.Position.Y + asize.Y * 0.5
local center = acf.Position

local function part(props, parent)
	local p = Instance.new(props.Class or "Part")
	p.Anchored = true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		if k ~= "Class" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

local out = {}
-- workspace.Arena: map id + name for the vote
arena:SetAttribute("MapId", arena:GetAttribute("MapId") or "Arena")
arena:SetAttribute("DisplayName", arena:GetAttribute("DisplayName") or "Kart Arena")
arena:SetAttribute("Preview", arena:GetAttribute("Preview") or "")

-- LobbyIsland: over the arena's +Z edge, 90 studs above its top (look down at the fight)
if not workspace:FindFirstChild("LobbyIsland") then
	local m = Instance.new("Model")
	m.Name = "LobbyIsland"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local base = CFrame.new(center.X, top + 90, center.Z + asize.Z * 0.5)
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = m
	part({ Name = "Ground", Size = Vector3.new(140, 6, 100), CFrame = base, Color = Color3.fromRGB(120, 200, 90), Material = Enum.Material.Grass }, visual)
	part({ Name = "Rock", Size = Vector3.new(120, 30, 84), CFrame = base * CFrame.new(0, -18, 0), Color = Color3.fromRGB(120, 105, 90), Material = Enum.Material.Rock }, visual)
	-- view deck toward the arena centre (-Z side of the island)
	part({ Name = "ViewDeck", Size = Vector3.new(60, 2, 16), CFrame = base * CFrame.new(0, 2, -58), Color = Color3.fromRGB(170, 120, 70), Material = Enum.Material.WoodPlanks }, visual)
	local bounds = Instance.new("Folder")
	bounds.Name = "Bounds" -- invisible walls (builder: replace by a real rail, keep players on the island)
	bounds.Parent = m
	for _, w in { { Vector3.new(142, 12, 1), CFrame.new(0, 8, 50.5) }, { Vector3.new(1, 12, 100), CFrame.new(70.5, 8, 0) },
		{ Vector3.new(1, 12, 100), CFrame.new(-70.5, 8, 0) }, { Vector3.new(40, 12, 1), CFrame.new(-50, 8, -50.5) },
		{ Vector3.new(40, 12, 1), CFrame.new(50, 8, -50.5) }, { Vector3.new(62, 4, 1), CFrame.new(0, 5, -66.5) },
		{ Vector3.new(1, 4, 16), CFrame.new(-30.5, 5, -58) }, { Vector3.new(1, 4, 16), CFrame.new(30.5, 5, -58) } } do
		part({ Name = "Wall", Size = w[1], CFrame = base * w[2], Transparency = 1, CanQuery = false }, bounds)
	end
	local spawns = Instance.new("Folder")
	spawns.Name = "Spawns"
	spawns.Parent = m
	for i, x in { -24, -8, 8, 24 } do
		part({ Class = "SpawnLocation", Name = "LobbySpawn" .. i, Size = Vector3.new(8, 1, 8), CFrame = base * CFrame.new(x, 3.5, 20),
			Neutral = true, Duration = 0, Transparency = 0.6, Color = Color3.fromRGB(255, 255, 255), CanCollide = false }, spawns)
	end
	local boards = Instance.new("Folder")
	boards.Name = "Boards" -- anchors for the leaderboard boards (ui/builder put SurfaceGuis here; data: Shared.LeaderboardData)
	boards.Parent = m
	for i, id in { "Kills", "Wins", "Played", "BucksSpent" } do
		local b = part({ Name = "Board_" .. id, Size = Vector3.new(16, 20, 1),
			CFrame = base * CFrame.new(-51 + (i - 1) * 34, 13, 44) * CFrame.Angles(0, math.pi, 0),
			Color = Color3.fromRGB(40, 50, 90), Material = Enum.Material.SmoothPlastic }, boards)
		b:SetAttribute("Board", id)
	end
	m:SetAttribute("FallY", top + 90 - 40)
	m.PrimaryPart = visual.Ground
	m.Parent = workspace
	table.insert(out, "LobbyIsland")
end

-- PodiumStage: off the arena (+X side), the camera orbits Focus
if not workspace:FindFirstChild("PodiumStage") then
	local m = Instance.new("Model")
	m.Name = "PodiumStage"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local base = CFrame.new(center.X + asize.X * 0.5 + 160, top + 30, center.Z) * CFrame.Angles(0, math.rad(90), 0)
	local visual = Instance.new("Folder")
	visual.Name = "Visual"
	visual.Parent = m
	part({ Name = "Floor", Size = Vector3.new(80, 2, 60), CFrame = base, Color = Color3.fromRGB(60, 50, 110), Material = Enum.Material.SmoothPlastic }, visual)
	local steps = { { 1, 0, 7, Color3.fromRGB(255, 210, 60) }, { 2, -18, 4.5, Color3.fromRGB(200, 210, 230) }, { 3, 18, 2.5, Color3.fromRGB(220, 140, 80) } }
	for _, s in steps do
		part({ Name = "Step" .. s[1], Size = Vector3.new(16, s[3], 16), CFrame = base * CFrame.new(s[2], 1 + s[3] * 0.5, 0),
			Color = s[4], Material = Enum.Material.SmoothPlastic }, m)
	end
	local focus = part({ Name = "Focus", Size = Vector3.new(2, 2, 2), CFrame = base * CFrame.new(0, 6, 0), Transparency = 1,
		CanCollide = false, CanQuery = false, CanTouch = false }, m)
	focus:SetAttribute("CamRadius", 42)
	focus:SetAttribute("CamHeight", 12)
	local w = Instance.new("Folder")
	w.Name = "Winners"
	w.Parent = m
	m.PrimaryPart = visual.Floor
	m.Parent = workspace
	table.insert(out, "PodiumStage")
end

-- ServerStorage.Maps: 2 stubs = clones of the current arena until builder makes the real maps
local maps = ServerStorage:FindFirstChild("Maps") or Instance.new("Folder")
maps.Name = "Maps"
maps.Parent = ServerStorage
for _, s in { { "Arena_B", "Sky Ring" }, { "Arena_C", "Lava Docks" } } do
	if not maps:FindFirstChild(s[1]) then
		local stub = Instance.new("Model")
		stub.Name = s[1]
		stub:SetAttribute("CloneOf", "Arena")
		stub:SetAttribute("DisplayName", s[2] .. " (stub)")
		stub:SetAttribute("Preview", "")
		stub.Parent = maps
		table.insert(out, "Maps." .. s[1])
	end
end
-- the old root SpawnLocation would drop avatars on the arena: off (lobby spawns are in LobbyIsland.Spawns)
local sl = workspace:FindFirstChild("SpawnLocation")
if sl and sl:IsA("SpawnLocation") then
	sl.Enabled = false
	table.insert(out, "root SpawnLocation disabled")
end
return table.concat(out, ", ")
