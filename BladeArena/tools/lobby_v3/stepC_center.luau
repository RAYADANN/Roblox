-- C: подиум спавна, дорожки к порталу, портал PLAY + 3D-вывеска, зона входа
assert(hub, "no hub")
local pod = grp(hub, "Podium")
kit(pod, "PodiumBase", Vector3.new(23, 0.9, 23), CFrame.new(0, 0.45, 0), C("#9AA6BE"), nil, { collide = true })
kit(pod, "PodiumMid", Vector3.new(18.4, 0.9, 18.4), CFrame.new(0, 1.3, 0), C("#C9D1DF"), nil, { collide = true })
local top = cyl(pod, "Top", 17.2, 0.12, Vector3.new(0, 1.78, 0), C("#1F3E8C"), Enum.Material.SmoothPlastic)
local em = cyl(pod, "Emblem", 15.5, 0.06, Vector3.new(0, 1.86, 0), C("#1F3E8C"))
em.Transparency = 1
decal(em, IMG.emblem, Enum.NormalId.Right)
decal(top, IMG.padring, Enum.NormalId.Right, C("#3AD5FF"), 0.35)
kit(pod, "PodiumRing", Vector3.new(19.0, 0.56, 19.0), CFrame.new(0, 1.78, 0), PAL.cyan, Enum.Material.Neon, { shadow = false, name = "RimNeon" })
kit(pod, "PodiumRing", Vector3.new(26.5, 0.4, 26.5), CFrame.new(0, 0.1, 0), PAL.red, Enum.Material.Neon, { shadow = false, name = "OuterNeon" })
local glow = P(pod, "Glow", Vector3.new(0.2, 1, 1), CFrame.new(0, 2.4, 0), PAL.cyan, nil, { tr = 1, shadow = false })
light(glow, "PointLight", C("#7FE3FF"), 1.2, 16)
local sp = P(pod, "LobbySpawn", Vector3.new(4, 1, 4), CFrame.lookAt(Vector3.new(0, 1.85, 0), Vector3.new(0, 1.85, -10)), PAL.white, nil, { tr = 1, shadow = false })
-- дорожки (ведущие линии): красные полосы + центр с шевронами
local run = grp(hub, "Runway")
local z0, z1 = -12.5, -49
local len = z0 - z1
local zc = (z0 + z1) / 2
for _, x in { -4.2, 4.2 } do
	P(run, "Red", Vector3.new(2.2, 0.12, len), CFrame.new(x, 0.08, zc), PAL.red, nil)
	P(run, "Edge", Vector3.new(0.3, 0.13, len), CFrame.new(x + (x > 0 and 1.25 or -1.25), 0.08, zc), PAL.white, nil)
end
local mid = P(run, "Center", Vector3.new(6.2, 0.1, len), CFrame.new(0, 0.07, zc), C("#2A3556"))
tex(mid, IMG.chevron, Enum.NormalId.Top, 6.2, 7, C("#9FE8FF"), 0.15)
-- портал PLAY
local portal = grp(hub, "Portal")
local PZ = -52
P(portal, "Alcove", Vector3.new(30, 22, 3), CFrame.new(0, 11, PZ - 3.2), PAL.wallDark, nil, { collide = true })
P(portal, "Step", Vector3.new(26, 0.6, 7), CFrame.new(0, 0.3, PZ + 0.5), C("#9AA6BE"), nil, { collide = true })
local fr = kit(portal, "PortalFrame", Vector3.new(22, 18, 2.4), CFrame.new(0, 9.6, PZ), C("#EEF2F8"), nil, { collide = true })
kit(portal, "ScreenFrame", Vector3.new(18.2, 14.2, 0.9), CFrame.new(0, 9.6, PZ + 0.9), PAL.cyan, Enum.Material.Neon, { shadow = false, name = "FrameNeon" })
local scr = P(portal, "Screen", Vector3.new(17.8, 13.8, 0.3), CFrame.new(0, 9.6, PZ - 0.2), C("#1683FF"), Enum.Material.Neon, { shadow = false })
scr.Transparency = 0.12
tex(scr, IMG.grid, Enum.NormalId.Front, 4.45, 4.6, C("#CFF6FF"), 0.1)
tex(scr, IMG.grid, Enum.NormalId.Back, 4.45, 4.6, C("#CFF6FF"), 0.1)
light(scr, "SurfaceLight", C("#4FB8FF"), 2.2, 26, { Face = Enum.NormalId.Back, Angle = 80 })
local zone = P(portal, "PlayPortalZone", Vector3.new(16, 14, 5), CFrame.new(0, 7.5, PZ + 1.5), PAL.white, nil, { tr = 1, shadow = false })
-- 3D-вывеска PLAY (меш Blender): наклон к игроку
local sign = grp(portal, "PlaySign")
local scf = CFrame.new(0, 24, PZ + 1.5) * CFrame.Angles(math.rad(12), 0, 0)
local FLIP = CFrame.Angles(0, math.pi, 0) -- импорт Open Cloud = поворот 180° вокруг вертикали
kit(sign, "Sign_Red", Vector3.new(17.75, 6.6, 0.8), scf * CFrame.new(0, 0, -0.8) * FLIP, PAL.red, nil, { shadow = false })
kit(sign, "Sign_Blue", Vector3.new(16.96, 5.79, 0.7), scf * CFrame.new(0, 0, -0.35) * FLIP, PAL.blue, nil, { shadow = false })
kit(sign, "Sign_Face", Vector3.new(16.04, 4.91, 0.6), scf * FLIP, PAL.white, nil, { shadow = false })
local sl = P(sign, "SignLight", Vector3.new(1, 1, 1), CFrame.lookAt(Vector3.new(0, 16, PZ + 12), Vector3.new(0, 24, PZ)), PAL.white, nil, { tr = 1, shadow = false })
light(sl, "SpotLight", C("#FFF4E0"), 2.5, 24, { Face = Enum.NormalId.Front, Angle = 60 })
return "center ok"
