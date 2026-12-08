local O = CFrame.new(4400, 1500, 0)
local B = workspace.NightDojo
local hero = F(B, "HeroTorii")
local T = O * CFrame.new(0, 0, -44)
-- Blender kasagi: long axis X, height Y, depth Z (verify)
for _, sx in { -1, 1 } do
	M(hero, "ToriiPillar", Vector3.new(2.9, 22, 2.9), T * CFrame.new(sx * 13, 11, 0), "#D7263D", Enum.Material.SmoothPlastic, "Pillar")
	P(hero, "Base", Vector3.new(3.6, 2.4, 3.6), T * CFrame.new(sx * 13, 1.2, 0), "#1A1020", Enum.Material.Metal)
end
M(hero, "KasagiRed", Vector3.new(37, 3.467, 2.2), T * CFrame.new(0, 23.2, 0), "#D7263D", Enum.Material.SmoothPlastic, "KasagiRed")
M(hero, "KasagiTop", Vector3.new(40, 3.416, 3.0), T * CFrame.new(0, 24.6, 0), "#1A1020", Enum.Material.Metal, "KasagiTop")
P(hero, "Nuki", Vector3.new(32, 1.6, 1.4), T * CFrame.new(0, 17.5, 0), "#D7263D", Enum.Material.SmoothPlastic)
P(hero, "KasagiNeon", Vector3.new(36, 0.25, 0.3), T * CFrame.new(0, 22.2, 1.15), "#FF3FA4", Enum.Material.Neon)
-- PLAY plaque (gaku)
local gaku = P(hero, "Gaku", Vector3.new(8.5, 4.6, 0.6), T * CFrame.new(0, 20.0, 1.0), "#1A1020", Enum.Material.Metal)
P(hero, "GakuRim", Vector3.new(9.1, 5.2, 0.4), T * CFrame.new(0, 20.0, 0.8), "#FFC21A", Enum.Material.Foil)
local gg = sgui(gaku, Enum.NormalId.Back, 40); gg.Brightness = 2.4
label(gg, "PLAY", UDim2.fromScale(0.04, 0.08), UDim2.fromScale(0.92, 0.86), "#FFFFFF", Enum.Font.LuckiestGuy, 6, "#FF3FA4")
-- portal inside torii
local portal = P(hero, "PlayPortal", Vector3.new(23, 16.4, 0.3), T * CFrame.new(0, 8.4, -0.3), "#000000")
portal.Transparency = 1
local pg = sgui(portal, Enum.NormalId.Back, 20); pg.Brightness = 2.2
local pf = frame(pg, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "#FFFFFF", 0.25)
local pgr = Instance.new("UIGradient"); pgr.Rotation = 90
pgr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#FF4FB0")), ColorSequenceKeypoint.new(0.5, Color3.fromHex("#7A3CFF")), ColorSequenceKeypoint.new(1, Color3.fromHex("#3AD5FF")) })
pgr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 0) })
pgr.Parent = pf
for i = 1, 7 do frame(pg, UDim2.fromScale(0, i / 8), UDim2.new(1, 0, 0, 2), "#FFFFFF", 0.7) end
P(hero, "PortalEdgeL", Vector3.new(0.4, 16.4, 0.4), T * CFrame.new(-11.6, 8.4, 0), "#3AD5FF", Enum.Material.Neon)
P(hero, "PortalEdgeR", Vector3.new(0.4, 16.4, 0.4), T * CFrame.new(11.6, 8.4, 0), "#3AD5FF", Enum.Material.Neon)
local pl = P(hero, "PortalLight", Vector3.new(1, 1, 1), T * CFrame.new(0, 6, 4), "#FFFFFF"); pl.Transparency = 1
light(pl, "PointLight", "#B25CFF", 24, 2.5)
-- giant crossed blades behind torii, against the moon
knife(hero, "Dragon", 15, T * CFrame.new(-2, 14, -18) * CFrame.Angles(0, 0, math.rad(-35)) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.rad(90), 0), "Giant_Dragon")
knife(hero, "Tanto", 15, T * CFrame.new(2, 14, -19) * CFrame.Angles(0, 0, math.rad(35)) * CFrame.Angles(math.rad(-90), 0, 0) * CFrame.Angles(0, math.rad(90), 0), "Giant_Tanto")
-- sakura trees
local trees = F(B, "Sakura")
local tdef = { { -25, -34, 1.25, 20 }, { 25, -36, 1.15, -160 }, { -34, -12, 0.85, 70 }, { 34, -14, 0.9, -110 } }
for i, t in tdef do
	local s = t[3]
	local b = O * CFrame.new(t[1], 0, t[2]) * CFrame.Angles(0, math.rad(t[4]), 0)
	M(trees, "SakuraTrunk", Vector3.new(7.585, 11.131, 4.495) * s, b * CFrame.new(0, 11.131 * s / 2, 0), "#3A2230", Enum.Material.Wood, "Trunk")
	M(trees, "SakuraCanopy", Vector3.new(10.754, 5.831, 8.587) * s * 1.35, b * CFrame.new(0.8 * s, 12.5 * s, 0.3), "#FF8FC0", Enum.Material.SmoothPlastic, "Canopy")
	M(trees, "SakuraCanopy", Vector3.new(10.754, 5.831, 8.587) * s * 0.9, b * CFrame.new(3.6 * s, 10.4 * s, 1.2) * CFrame.Angles(0, 2, 0), "#FFB3D6", Enum.Material.SmoothPlastic, "Canopy")
	M(trees, "SakuraCanopy", Vector3.new(10.754, 5.831, 8.587) * s * 0.8, b * CFrame.new(-3 * s, 10.8 * s, -1) * CFrame.Angles(0, 4, 0), "#F672B0", Enum.Material.SmoothPlastic, "Canopy")
	local lp = P(trees, "Glow", Vector3.new(1, 1, 1), b * CFrame.new(0, 8 * s, 0), "#FFFFFF"); lp.Transparency = 1
	light(lp, "PointLight", "#FF6FB8", 16, 1.4)
	local em = Instance.new("ParticleEmitter"); em.Texture = IMG.glow; em.Color = ColorSequence.new(Color3.fromHex("#FFC0DD"))
	em.Size = NumberSequence.new(0.35); em.Rate = 6; em.Lifetime = NumberRange.new(5, 8); em.Speed = NumberRange.new(1, 2)
	em.SpreadAngle = Vector2.new(60, 60); em.Acceleration = Vector3.new(0.6, -1.2, 0); em.LightEmission = 0.6; em.Rotation = NumberRange.new(0, 360); em.RotSpeed = NumberRange.new(-90, 90)
	local ep = P(trees, "Petals", Vector3.new(8, 1, 8), b * CFrame.new(0, 12 * s, 0), "#FFFFFF"); ep.Transparency = 1; em.Parent = ep
end
-- lanterns along path
local lan = F(B, "Lanterns")
for _, sx in { -1, 1 } do
	for k = 0, 3 do
		local b = O * CFrame.new(sx * 8, 0, -11 - k * 8)
		P(lan, "Post", Vector3.new(1.4, 4.2, 1.4), b * CFrame.new(0, 2.1, 0), "#5B5470", Enum.Material.Slate)
		P(lan, "PostCap", Vector3.new(2.2, 0.5, 2.2), b * CFrame.new(0, 4.4, 0), "#3E3852", Enum.Material.Slate)
		M(lan, "LanternPaper", Vector3.new(3.045, 3.2, 3.045) * 0.8, b * CFrame.new(0, 6.0, 0), "#FF8A3A", Enum.Material.Neon, "Paper")
		M(lan, "LanternCap", Vector3.new(1.5, 0.45, 1.5) * 1.1, b * CFrame.new(0, 7.45, 0), "#1A1020", Enum.Material.Metal, "Cap")
		M(lan, "LanternCap", Vector3.new(1.5, 0.45, 1.5) * 1.1, b * CFrame.new(0, 4.75, 0), "#1A1020", Enum.Material.Metal, "Cap")
		local lp = P(lan, "Light", Vector3.new(1, 1, 1), b * CFrame.new(0, 6, 0), "#FFFFFF"); lp.Transparency = 1
		light(lp, "PointLight", "#FF9A3C", 12, 1.6)
	end
end
-- hanging lanterns in roof
for _, x in { -18, -6, 6, 18 } do
	local b = O * CFrame.new(x, 19.5, -4)
	P(lan, "Rope", Vector3.new(0.15, 6.5, 0.15), b * CFrame.new(0, 3.6, 0), "#1A1020")
	M(lan, "LanternPaper", Vector3.new(3.045, 3.2, 3.045) * 1.1, b, "#E8453C", Enum.Material.Neon, "Paper")
	M(lan, "LanternCap", Vector3.new(1.5, 0.45, 1.5) * 1.4, b * CFrame.new(0, 1.9, 0), "#1A1020", Enum.Material.Metal, "Cap")
end
return #B:GetDescendants()
