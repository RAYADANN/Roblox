local O = CFrame.new(4000, 1500, 0)
local A = workspace.ArenaTarget
local hero = F(A, "HeroTarget")
local TC = O * CFrame.new(0, 17, -45)   -- target centre, faces +Z
local face = TC * CFrame.Angles(0, 0, 0)
-- backing plate + rings (mesh discs are modelled flat, rotate to face +Z)
local function ringM(n, d, depth, z, col, mat) return M(hero, n, Vector3.new(d, d, depth), TC * CFrame.new(0, 0, z), col, mat) end
local back = P(hero, "Back", Vector3.new(1.2, 31, 31), TC * CFrame.new(0, 0, -1.4) * CFrame.Angles(0, math.rad(90), 0), "#10162A", Enum.Material.Metal, Enum.PartType.Cylinder)
ringM("TargetRim", 30, 2.6, 0.1, "#20283F", Enum.Material.Metal)
ringM("TargetRed", 25.5, 1.9, -0.2, "#E0283A", Enum.Material.SmoothPlastic)
ringM("TargetWhite", 20.7, 1.6, -0.3, "#EEF2FA", Enum.Material.SmoothPlastic)
ringM("TargetInner", 11.1, 2.2, 0.1, "#3AD5FF", Enum.Material.Neon)
-- rim neon edge
local rimN = M(hero, "TargetInner", Vector3.new(30.6, 30.6, 0.6), TC * CFrame.new(0, 0, -0.9), "#3AD5FF", Enum.Material.Neon, "RimNeon")
-- bullseye portal: dark glass + grid + glow
local portal = P(hero, "PlayPortal", Vector3.new(0.4, 10.2, 10.2), TC * CFrame.new(0, 0, -0.6) * CFrame.Angles(0, math.rad(90), 0), "#0C3C8C", Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
local g = sgui(portal, Enum.NormalId.Left, 30); g.Brightness = 3
local bg = frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), "#0A55D6", 0)
local grad = Instance.new("UIGradient"); grad.Color = ColorSequence.new(Color3.fromHex("#62F0FF"), Color3.fromHex("#1440C8")); grad.Rotation = 90; grad.Parent = bg
for i = 1, 9 do frame(g, UDim2.fromScale(i / 10, 0), UDim2.new(0, 3, 1, 0), "#BFF6FF", 0.35) frame(g, UDim2.fromScale(0, i / 10), UDim2.new(1, 0, 0, 3), "#BFF6FF", 0.35) end
local ph = P(hero, "PortalLight", Vector3.new(1, 1, 1), TC * CFrame.new(0, 0, 3), "#FFFFFF"); ph.Transparency = 1
light(ph, "PointLight", "#3AD5FF", 26, 3)
-- PLAY sign above target, tilted toward camera
local sign = P(hero, "PlaySign", Vector3.new(22, 7, 0.6), TC * CFrame.new(0, 17.5, 3) * CFrame.Angles(math.rad(12), 0, math.rad(4)), "#000000"); sign.Transparency = 1
local sg = sgui(sign, Enum.NormalId.Front, 30); sg.Brightness = 2.2
label(sg, "PLAY", UDim2.fromScale(0.035, 0.08), UDim2.fromScale(0.95, 0.92), "#E0283A", Enum.Font.LuckiestGuy, 14, "#1A0A2A")
label(sg, "PLAY", UDim2.fromScale(0.015, 0.0), UDim2.fromScale(0.95, 0.92), "#FFFFFF", Enum.Font.LuckiestGuy, 7, "#2F7CFF")
local sl = P(hero, "SignLight", Vector3.new(1, 1, 1), TC * CFrame.new(0, 17, 8), "#FFFFFF"); sl.Transparency = 1
light(sl, "PointLight", "#FFFFFF", 14, 1.2)
-- giant knives stuck in the target
local ks = {
	{ "Dragon", CFrame.new(-8.5, 7.0, 7) * CFrame.Angles(math.rad(-20), math.rad(-25), math.rad(30)) },
	{ "TwinFang", CFrame.new(9.5, 5.0, 7) * CFrame.Angles(math.rad(-15), math.rad(30), math.rad(-25)) },
	{ "Fang", CFrame.new(3.5, -8.0, 7) * CFrame.Angles(math.rad(20), math.rad(15), math.rad(-10)) },
}
for _, k in ks do
	-- knife blade is along -Z from grip: point blade into target (-Z)
	knife(hero, k[1], 11, TC * k[2], "Giant_" .. k[1])
end
return #A:GetDescendants()
