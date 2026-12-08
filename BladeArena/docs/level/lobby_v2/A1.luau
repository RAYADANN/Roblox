-- Concept A «Тир» : hall, floor, podium
local O = CFrame.new(4000, 1500, 0)
local A = root:FindFirstChild("ArenaTarget") or workspace:FindFirstChild("ArenaTarget")
if A then A:Destroy() end
A = F(workspace, "ArenaTarget")
A:SetAttribute("Concept", "A Tir"); A.WorldPivot = O
local hall = F(A, "Hall")
-- floor
local floor = P(hall, "Floor", Vector3.new(110, 2, 110), O * CFrame.new(0, -1, -20), "#2B3145", Enum.Material.SmoothPlastic)
floor.CanCollide = true
local tx = Instance.new("Texture"); tx.Texture = IMG.tile; tx.Face = Enum.NormalId.Top; tx.StudsPerTileU = 5; tx.StudsPerTileV = 5; tx.Transparency = 0.05; tx.Parent = floor
-- inner lighter circle floor
local f2 = disc(hall, "FloorCircle", 46, 0.1, O * CFrame.new(0, 0.05, -14), "#343C55", Enum.Material.SmoothPlastic)
local t2 = tx:Clone(); t2.Face = Enum.NormalId.Right; t2.Parent = f2
disc(hall, "FloorRingNeon", 47, 0.08, O * CFrame.new(0, 0.02, -14), "#2FA8FF", Enum.Material.Neon)
-- walls: ring of panels R=46 centred at (0,-20)
local C = O * CFrame.new(0, 0, -20)
local R, N = 47, 28
for i = 0, N - 1 do
	local a = (i + 0.5) / N * math.pi * 2
	local pos = C * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -R)
	local lower = M(hall, "WallPanel", Vector3.new(10.6, 14, 1.2), pos * CFrame.new(0, 7.5, 0), "#7D89A3", Enum.Material.Concrete, "Panel")
	local upper = M(hall, "WallPanel", Vector3.new(10.6, 14, 1.2), pos * CFrame.new(0, 22.2, 0), "#6A7590", Enum.Material.Concrete, "Panel")
	-- neon seam between panels
	P(hall, "Seam", Vector3.new(0.35, 29, 0.35), C * CFrame.Angles(0, i / N * math.pi * 2, 0) * CFrame.new(0, 14.8, -R + 0.5), "#3AD5FF", Enum.Material.Neon)
end
-- skirting + bands (ring of segments)
for i = 0, N - 1 do
	local a = (i + 0.5) / N * math.pi * 2
	local base = C * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -R + 1.2)
	P(hall, "Skirt", Vector3.new(10.8, 1.0, 1.2), base * CFrame.new(0, 0.5, 0), "#1B2033", Enum.Material.Metal)
	P(hall, "SkirtNeon", Vector3.new(10.8, 0.25, 0.3), base * CFrame.new(0, 1.15, -0.4), "#3AD5FF", Enum.Material.Neon)
	P(hall, "Band", Vector3.new(10.8, 0.5, 0.5), base * CFrame.new(0, 14.9, -0.9), "#FF2E4D", Enum.Material.Neon)
	P(hall, "Cornice", Vector3.new(11, 1.6, 2.4), base * CFrame.new(0, 30.0, -0.5), "#1B2033", Enum.Material.Metal)
end
-- ceiling
local ceil = disc(hall, "Ceiling", 100, 1, C * CFrame.new(0, 31.5, 0), "#141A2C", Enum.Material.Metal)
local ring = M(hall, "TargetRim", Vector3.new(34, 34, 2.6), C * CFrame.new(0, 30.6, 6) * CFrame.Angles(math.rad(90), 0, 0), "#BFEFFF", Enum.Material.Neon, "CeilingRing")
local ring2 = M(hall, "TargetInner", Vector3.new(16, 16, 2.2), C * CFrame.new(0, 30.6, 6) * CFrame.Angles(math.rad(90), 0, 0), "#3AD5FF", Enum.Material.Neon, "CeilingRing2")
-- podium
local pod = F(A, "Podium")
M(pod, "PodiumStone", Vector3.new(17.65, 1.1, 17.65), O * CFrame.new(0, 0.55, 0), "#5A6478", Enum.Material.Slate, "Stone")
local glow = disc(pod, "GlowDisc", 11.4, 0.2, O * CFrame.new(0, 0.95, 0), "#1A2A66", Enum.Material.SmoothPlastic)
decal(glow, Enum.NormalId.Right, IMG.padring, "#59E3FF", 0)
disc(pod, "InnerNeon", 11.6, 0.1, O * CFrame.new(0, 0.86, 0), "#FF2E78", Enum.Material.Neon)
disc(pod, "StepNeon", 14.8, 0.12, O * CFrame.new(0, 0.6, 0), "#3AD5FF", Enum.Material.Neon)
disc(pod, "FloorNeon", 19.2, 0.08, O * CFrame.new(0, 0.03, 0), "#FF2E4D", Enum.Material.Neon)
local halo = P(pod, "Halo", Vector3.new(26, 0.05, 26), O * CFrame.new(0, 0.06, 0), "#000000", Enum.Material.SmoothPlastic)
halo.Transparency = 1; decal(halo, Enum.NormalId.Top, IMG.glow, "#3A9BFF", 0.35)
local sp = P(pod, "LobbySpawn", Vector3.new(4, 1, 4), CFrame.lookAt((O * CFrame.new(0, 0.6, 0)).Position, (O * CFrame.new(0, 0.6, 10)).Position), "#FFFFFF")
sp.Transparency = 1; sp.CanCollide = false
local top = P(pod, "TopLight", Vector3.new(1, 1, 1), O * CFrame.new(0, 24, 4), "#FFFFFF"); top.Transparency = 1
light(top, "SpotLight", "#CFE6FF", 30, 2.2, { Face = Enum.NormalId.Bottom, Angle = 50 })
-- runways
for _, x in { -3.6, 3.6 } do
	P(pod, "Runway", Vector3.new(2.2, 0.1, 30), O * CFrame.new(x, 0.05, -24), "#C8102E", Enum.Material.SmoothPlastic)
	P(pod, "RunwayNeon", Vector3.new(0.3, 0.12, 30), O * CFrame.new(x + (x > 0 and 1.25 or -1.25), 0.06, -24), "#FF2E4D", Enum.Material.Neon)
end
for k = 0, 5 do
	local z = -12 - k * 4.6
	local ch = P(pod, "Chevron", Vector3.new(3.4, 0.11, 0.55), O * CFrame.new(-1.0, 0.06, z) * CFrame.Angles(0, math.rad(35), 0), "#FFFFFF", Enum.Material.Neon); ch.Transparency = 0.15 + k * 0.1
	local ch2 = P(pod, "Chevron", Vector3.new(3.4, 0.11, 0.55), O * CFrame.new(1.0, 0.06, z) * CFrame.Angles(0, math.rad(-35), 0), "#FFFFFF", Enum.Material.Neon); ch2.Transparency = 0.15 + k * 0.1
end
return #A:GetDescendants()
