-- B: зал — пол, стены (24 сегмента, R=58), пилоны, карниз, верхний пояс с окнами, потолок с кольцевым светильником
assert(hub, "no hub")
local hall = grp(hub, "Hall")
local R = 58
local floor = cyl(hall, "Floor", 2 * R + 6, 2, Vector3.new(0, -1, 0), PAL.floor, Enum.Material.SmoothPlastic, { collide = true })
tex(floor, IMG.tile, Enum.NormalId.Right, 8, 8, C("#AEB9D0"), 0.35) -- цилиндр: верх = Right
local inner = cyl(hall, "FloorInner", 56, 0.1, Vector3.new(0, 0.03, 0), PAL.floorIn)
tex(inner, IMG.tile, Enum.NormalId.Right, 8, 8, C("#C8D1E3"), 0.3)
local ring = cyl(hall, "FloorRingNeon", 56.8, 0.06, Vector3.new(0, 0.02, 0), PAL.cyan, Enum.Material.Neon)
local N = 24
for i = 0, N - 1 do
	local a = (i + 0.5) / N * math.pi * 2
	local dir = Vector3.new(math.sin(a), 0, math.cos(a))
	local cfw = CFrame.lookAt(dir * R, Vector3.zero) -- смотрит в центр
	local seg = grp(hall, "Wall_" .. i)
	-- основа стены (сплошная, коллизия)
	P(seg, "Back", Vector3.new(15.4, 30, 1.2), cfw * CFrame.new(0, 15, 1.2), PAL.wallDark, nil, { collide = true })
	local wp = kit(seg, "WallPanel", Vector3.new(12.4, 16, 1.4), cfw * CFrame.new(0, 9.2, 0.2) , PAL.wall)
	-- (ориентация меша проверяется на кадре; при необходимости поворот 180)
	local inset = P(seg, "Inset", Vector3.new(9.8, 13.0, 0.2), cfw * CFrame.new(0, 9.5, 0.55), C("#C3CCDA"))
	tex(inset, IMG.wall, Enum.NormalId.Front, 9.8, 13, C("#FFFFFF"), 0.55)
	P(seg, "Dado", Vector3.new(15.4, 1.2, 1.0), cfw * CFrame.new(0, 0.6, -0.3), PAL.navy)
	P(seg, "DadoNeon", Vector3.new(15.4, 0.25, 0.2), cfw * CFrame.new(0, 1.3, -0.65), PAL.cyan, Enum.Material.Neon, { shadow = false })
	-- пилон между сегментами
	local a2 = (i + 1) / N * math.pi * 2
	local d2 = Vector3.new(math.sin(a2), 0, math.cos(a2))
	local cfp = CFrame.lookAt(d2 * (R - 0.6), Vector3.zero)
	kit(seg, "Pillar", Vector3.new(2.6, 18, 2.2), cfp * CFrame.new(0, 9, 0), PAL.pillar, nil, { collide = true })
	P(seg, "PillarNeon", Vector3.new(0.35, 13, 0.2), cfp * CFrame.new(0, 9.5, -1.15), PAL.cyan, Enum.Material.Neon, { shadow = false })
	-- карниз и верхний пояс с окнами-светом
	kit(seg, "TrimBeam", Vector3.new(15.4, 1.4, 2.4), cfw * CFrame.new(0, 18.6, -0.2), PAL.trim)
	P(seg, "Upper", Vector3.new(15.4, 9, 0.8), cfw * CFrame.new(0, 23.8, 0.6), C("#8C99B5"), nil, { shadow = false })
	local win = P(seg, "Window", Vector3.new(10.5, 5.5, 0.2), cfw * CFrame.new(0, 23.8, 0.15), C("#BFE9FF"), Enum.Material.Neon, { shadow = false })
	win.Transparency = 0.05
	P(seg, "Mullion", Vector3.new(0.5, 5.5, 0.25), cfw * CFrame.new(0, 23.8, 0.05), C("#5F6E8E"), nil, { shadow = false })
	if i % 6 == 0 then task.wait() end
end
-- потолок: купол из диска + кольца светильника
local ceil = cyl(hall, "Ceiling", 2 * R + 4, 1, Vector3.new(0, 29, 0), PAL.ceil, nil, { shadow = false })
local cring = kit(hall, "PodiumRing", Vector3.new(44, 1.2, 44), CFrame.new(0, 28.2, 0), C("#DDF6FF"), Enum.Material.Neon, { shadow = false, name = "CeilRing" })
local cring2 = kit(hall, "PodiumRing", Vector3.new(80, 1.2, 80), CFrame.new(0, 28.3, 0), C("#DDF6FF"), Enum.Material.Neon, { shadow = false, name = "CeilRing2" })
light(ceil, "SurfaceLight", C("#F4F8FF"), 1.4, 60, { Face = Enum.NormalId.Left, Angle = 90 })
-- балки потолка (радиальные)
for i = 0, 11 do
	local a = i / 12 * math.pi * 2
	local d = Vector3.new(math.sin(a), 0, math.cos(a))
	P(hall, "CeilBeam_" .. i, Vector3.new(1.6, 1.4, 36), CFrame.lookAt(d * 38 + Vector3.new(0, 27.9, 0), Vector3.new(0, 27.9, 0)), PAL.trim, nil, { shadow = false })
end
return "hall ok"
