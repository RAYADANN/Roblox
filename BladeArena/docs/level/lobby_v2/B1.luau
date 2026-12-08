local O = CFrame.new(4400, 1500, 0)
local old = workspace:FindFirstChild("NightDojo"); if old then old:Destroy() end
local B = F(workspace, "NightDojo"); B:SetAttribute("Concept", "B Night Dojo"); B.WorldPivot = O
local hall = F(B, "Hall")
local floor = P(hall, "Floor", Vector3.new(96, 2, 84), O * CFrame.new(0, -1, -22), "#3B2622", Enum.Material.WoodPlanks); floor.CanCollide = true
-- stone path
local path = P(hall, "Path", Vector3.new(11, 0.2, 40), O * CFrame.new(0, 0.1, -22), "#4E4766", Enum.Material.Slate)
local tx = Instance.new("Texture"); tx.Texture = IMG.tile; tx.Face = Enum.NormalId.Top; tx.StudsPerTileU = 3.6; tx.StudsPerTileV = 3.6; tx.Parent = path
P(hall, "PathEdgeL", Vector3.new(0.3, 0.25, 40), O * CFrame.new(-5.6, 0.12, -22), "#FF3FA4", Enum.Material.Neon)
P(hall, "PathEdgeR", Vector3.new(0.3, 0.25, 40), O * CFrame.new(5.6, 0.12, -22), "#FF3FA4", Enum.Material.Neon)
-- engawa edge at back + step
P(hall, "Engawa", Vector3.new(96, 1.2, 4), O * CFrame.new(0, -0.4, -64), "#2A1A1C", Enum.Material.Wood)
-- side shoji walls x = +-40
for _, sx in { -1, 1 } do
	for i = 0, 7 do
		local z = 8 - i * 9.5
		local base = O * CFrame.new(sx * 40, 0, z)
		P(hall, "Post", Vector3.new(1.6, 26, 1.6), base * CFrame.new(0, 13, 4.75), "#24161A", Enum.Material.Wood)
		local paper = P(hall, "Shoji", Vector3.new(0.3, 16, 7.9), base * CFrame.new(0, 9.6, 0), "#C9874A", Enum.Material.Neon)
		for k = 1, 3 do P(hall, "LatV", Vector3.new(0.6, 16, 0.25), base * CFrame.new(-sx * 0.3, 9.6, -3.95 + k * 1.975), "#2A1A1E", Enum.Material.Wood) end
		for k = 0, 4 do P(hall, "LatH", Vector3.new(0.6, 0.25, 7.9), base * CFrame.new(-sx * 0.3, 1.6 + k * 4, 0), "#2A1A1E", Enum.Material.Wood) end
		P(hall, "Kamoi", Vector3.new(1.4, 1.4, 9.5), base * CFrame.new(0, 18.3, 0), "#24161A", Enum.Material.Wood)
		P(hall, "Ranma", Vector3.new(0.6, 6.5, 9.5), base * CFrame.new(0, 22.2, 0), "#2E1E22", Enum.Material.Wood)
		P(hall, "RanmaNeon", Vector3.new(0.3, 0.3, 9.5), base * CFrame.new(-sx * 0.4, 19.2, 0), "#FF3FA4", Enum.Material.Neon)
	end
	-- roof beam
	P(hall, "Beam", Vector3.new(3, 2, 82), O * CFrame.new(sx * 40, 26, -26), "#1C1014", Enum.Material.Wood)
end
-- roof: dark slanted overhang only at front half, open toward sky at back
for k = 0, 5 do
	P(hall, "Rafter", Vector3.new(82, 1.2, 1.4), O * CFrame.new(0, 26.5, 6 - k * 6), "#1C1014", Enum.Material.Wood)
end
P(hall, "Roof", Vector3.new(84, 1, 34), O * CFrame.new(0, 27.6, -9), "#150C12", Enum.Material.Wood)
-- night sky backdrop
local sky = F(B, "Sky")
local back = P(sky, "Backdrop", Vector3.new(260, 140, 1), O * CFrame.new(0, 40, -120), "#140F2E")
local g = sgui(back, Enum.NormalId.Front, 2); g.Brightness = 1
local bg = frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "#FFFFFF", 0)
local gr = Instance.new("UIGradient"); gr.Rotation = 90
gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#0B0A24")), ColorSequenceKeypoint.new(0.55, Color3.fromHex("#3A1E5E")), ColorSequenceKeypoint.new(0.8, Color3.fromHex("#8A3A7A")), ColorSequenceKeypoint.new(1, Color3.fromHex("#E2708A")) })
gr.Parent = bg
local rng = Random.new(5)
for i = 1, 90 do
	local s = rng:NextNumber(0.4, 1.1)
	local st = P(sky, "Star", Vector3.new(s, s, 0.2), O * CFrame.new(rng:NextNumber(-120, 120), rng:NextNumber(38, 105), -118), "#FFFFFF", Enum.Material.Neon)
	st.Transparency = rng:NextNumber(0, 0.5)
end
local moon = disc(sky, "Moon", 34, 0.5, O * CFrame.new(0, 44, -112) * CFrame.Angles(math.rad(90), 0, 0), "#FFE6E0", Enum.Material.Neon)
local halo = P(sky, "MoonHalo", Vector3.new(80, 80, 0.2), O * CFrame.new(0, 44, -113), "#000000"); halo.Transparency = 1
decal(halo, Enum.NormalId.Front, IMG.glow, "#FF9AC8", 0.15)
-- mountains silhouettes (3 layers)
local layers = { { -100, "#2A1C4A", 0 }, { -88, "#22173E", 0 }, { -76, "#1A1232", 0 } }
for li, L in layers do
	for j = -3, 3 do
		local h = rng:NextNumber(22, 40) - li * 4
		local w = rng:NextNumber(30, 46)
		local x = j * 34 + rng:NextNumber(-8, 8)
		local sz = h * 1.2
		P(sky, "Mtn", Vector3.new(sz, sz, 2), O * CFrame.new(x, h - sz * 0.707 - 4, L[1]) * CFrame.Angles(0, 0, math.rad(45 + rng:NextNumber(-8, 8))), L[2], Enum.Material.SmoothPlastic)
	end
	local mist = P(sky, "Mist", Vector3.new(260, 10, 0.2), O * CFrame.new(0, 2, L[1] + 3), "#C48AC8", Enum.Material.SmoothPlastic); mist.Transparency = 0.82
end
-- podium
local pod = F(B, "Podium")
M(pod, "PodiumStone", Vector3.new(17.65, 1.1, 17.65), O * CFrame.new(0, 0.55, 0), "#8A84A6", Enum.Material.Slate, "Stone")
local glow = disc(pod, "GlowDisc", 11.4, 0.2, O * CFrame.new(0, 0.95, 0), "#2A0F3A", Enum.Material.SmoothPlastic)
decal(glow, Enum.NormalId.Right, IMG.padring, "#FF6FD0", 0)
disc(pod, "InnerNeon", 11.6, 0.1, O * CFrame.new(0, 0.86, 0), "#3AD5FF", Enum.Material.Neon)
disc(pod, "StepNeon", 14.8, 0.12, O * CFrame.new(0, 0.6, 0), "#FF3FA4", Enum.Material.Neon)
local hl = P(pod, "Halo", Vector3.new(26, 0.05, 26), O * CFrame.new(0, 0.06, 0), "#000000"); hl.Transparency = 1
decal(hl, Enum.NormalId.Top, IMG.glow, "#FF4FB0", 0.4)
local sp = P(pod, "LobbySpawn", Vector3.new(4, 1, 4), CFrame.lookAt((O * CFrame.new(0, 0.6, 0)).Position, (O * CFrame.new(0, 0.6, 10)).Position), "#FFFFFF"); sp.Transparency = 1; sp.CanCollide = false
local top = P(pod, "TopLight", Vector3.new(1, 1, 1), O * CFrame.new(0, 22, 5), "#FFFFFF"); top.Transparency = 1
light(top, "SpotLight", "#FFD9EC", 30, 1.8, { Face = Enum.NormalId.Bottom, Angle = 45 })
return #B:GetDescendants()
