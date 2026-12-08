--!strict
-- Race/Gates (coder-systems race, 14.11): ворота гонки на сервере — данные (RaceTrack.Gates + высота земли лучом) и
-- простые арки в workspace.RaceTrack (визуал-заглушка; builder/3d заменит модели, сохранив тег RaceGate, атрибуты
-- Index / Finish / Radius и PrimaryPart «Base» = центр на земле, LookVector = направление гонки).
-- Если в workspace уже есть модели с тегом RaceGate (от builder) — берём их позиции, свои арки не строим.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceTrack = require(Shared:WaitForChild("RaceTrack"))
local Ground = require(script.Parent:WaitForChild("Ground"))

local Gates = {}

export type Gate = { Index: number, S: number, P: Vector3, D: Vector3, R: number, Finish: boolean, GroundY: number }

local ARCH_H = 26 -- studs: высота перекладины
local POST = 2.4 -- studs: толщина столба
local COLOR = Color3.fromRGB(255, 170, 40)
local FINISH_COLOR = Color3.fromRGB(245, 245, 245)

local list: { Gate } = {}

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function label(p: BasePart, face: Enum.NormalId, text: string)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 0
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.GothamBlack
	t.TextColor3 = Color3.fromRGB(25, 25, 30)
	t.Parent = g
end

-- Арка: Base (невидимый центр на земле), два столба до земли, перекладина с надписью с обеих сторон.
local function build(folder: Instance, g: Gate)
	local m = Instance.new("Model")
	m.Name = "Gate_" .. g.Index
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local look = CFrame.lookAt(Vector3.new(g.P.X, g.GroundY, g.P.Z), Vector3.new(g.P.X, g.GroundY, g.P.Z) + g.D)
	local base = part(m, "Base", Vector3.new(1, 1, 1), look, COLOR, Enum.Material.SmoothPlastic)
	base.Transparency = 1
	m.PrimaryPart = base
	local color = if g.Finish then FINISH_COLOR else COLOR
	local topY = g.GroundY + ARCH_H
	for _, side in { -1, 1 } do
		local at = (look * CFrame.new(side * g.R, 0, 0)).Position
		local gy = Ground.Deep(at) or g.GroundY
		local h = math.max(topY - gy, 6)
		part(m, "Post", Vector3.new(POST, h, POST), CFrame.new(at.X, gy + h / 2, at.Z) * look.Rotation, color, Enum.Material.Neon)
	end
	local bar = part(m, "Banner", Vector3.new(g.R * 2 + POST, 5, 0.8), look.Rotation + Vector3.new(g.P.X, topY, g.P.Z), color, Enum.Material.SmoothPlastic)
	local text = if g.Finish then "FINISH" else ("CHECKPOINT %d"):format(g.Index)
	label(bar, Enum.NormalId.Front, text)
	label(bar, Enum.NormalId.Back, text)
	if g.Finish then -- шахматка под надписью
		local n = 16
		for i = 0, n - 1 do
			local w = (g.R * 2) / n
			local x = -g.R + w * (i + 0.5)
			part(m, "Check", Vector3.new(w, 1.6, 0.9), look * CFrame.new(x, ARCH_H - 3.3, 0),
				if i % 2 == 0 then Color3.new(0.08, 0.08, 0.08) else Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
		end
	end
	m:SetAttribute("Index", g.Index)
	m:SetAttribute("Finish", g.Finish)
	m:SetAttribute("Radius", g.R)
	m.Parent = folder
	CollectionService:AddTag(m, "RaceGate")
end

-- Модели ворот от builder (тег RaceGate) → данные; иначе — RaceTrack + луч. Вызывать один раз при старте сервера.
function Gates.Init(): { Gate }
	local folder = workspace:FindFirstChild("RaceTrack")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "RaceTrack"
		folder.Parent = workspace
	end
	Ground.Ignore(folder :: Instance)
	local tagged: { [number]: Model } = {}
	for _, inst in CollectionService:GetTagged("RaceGate") do
		local idx = inst:GetAttribute("Index")
		if inst:IsA("Model") and inst:IsDescendantOf(workspace) and type(idx) == "number" then
			tagged[idx] = inst
		end
	end
	list = {}
	for _, src in RaceTrack.Gates do
		local m = tagged[src.Index]
		local g: Gate
		if m and m.PrimaryPart then
			local cf = m.PrimaryPart.CFrame
			local d = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
			local r = m:GetAttribute("Radius")
			g = { Index = src.Index, S = src.S, P = cf.Position, D = if d.Magnitude > 0.1 then d.Unit else src.D,
				R = if type(r) == "number" then r else src.R, Finish = src.Finish, GroundY = cf.Position.Y }
		else
			local gy = Ground.Deep(src.P)
			if not gy then
				warn(("[Race] gate %d: no ground under %s — schema height"):format(src.Index, tostring(src.P)))
			end
			local y = gy or src.P.Y
			g = { Index = src.Index, S = src.S, P = Vector3.new(src.P.X, y, src.P.Z), D = src.D, R = src.R, Finish = src.Finish, GroundY = y }
			build(folder :: Instance, g)
		end
		list[g.Index] = g
	end
	print(("[Race] %d gates ready (%s)"):format(#list, if next(tagged) then "builder models" else "code arches"))
	return list
end

function Gates.List(): { Gate }
	return list
end

-- Для net RaceStart.gates
function Gates.Net(): { any }
	local out = {}
	for i, g in list do
		out[i] = {
			pos = vector.create(g.P.X, g.P.Y, g.P.Z),
			dir = vector.create(g.D.X, 0, g.D.Z),
			radius = g.R,
			finish = g.Finish,
		}
	end
	return out
end

return Gates
