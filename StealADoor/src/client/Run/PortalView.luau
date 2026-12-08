--!strict
-- PortalView (coder-core, клиент): живой вид сквозь проём (GDD §21). Невидимая плоскость в проёме + SurfaceGui с
-- ViewportFrame; в нём — клон окрестностей проёма-назначения (статичные части, ближние первыми, по кадрам).
-- Камера вида = перенос пары проёмов × камера игрока, смотрит перпендикулярно плоскости; ViewportFrame на
-- поверхности стоит по центру проекции глаза, FOV — по дальнему краю проёма (внеосевая проекция без искажений).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local PortalMath = require(Shared:WaitForChild("PortalMath"))

type Anchor = PortalMath.Anchor

export type View = {
	part: Part,
	gui: SurfaceGui,
	vf: ViewportFrame,
	cam: Camera,
	size: Vector2,
	transform: CFrame,
	shown: boolean,
	alive: boolean,
	idleSince: number,
}

local P = WorldConfig.Portal
local FLIP = CFrame.Angles(0, math.pi, 0)
local KEEP: { [string]: boolean } = {
	SpecialMesh = true,
	BlockMesh = true,
	CylinderMesh = true,
	Decal = true,
	Texture = true,
	SurfaceAppearance = true,
}

local PortalView = {}

local function holder(): Instance
	local cam = workspace.CurrentCamera
	local f = cam:FindFirstChild("SAD_PortalViews")
	if not f then
		f = Instance.new("Folder")
		f.Name = "SAD_PortalViews"
		f.Parent = cam
	end
	return f :: Instance
end

-- anchor — проём, в котором рисуется вид; transform — перенос из его пространства в пространство назначения.
function PortalView.new(anchor: Anchor, transform: CFrame, sky: Color3, ambient: Color3): View
	local w, h = anchor.HalfWidth * 2, anchor.Height
	local part = Instance.new("Part")
	part.Name = "PortalView"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(w, h, 0.02)
	part.CFrame = anchor.CFrame * CFrame.new(0, h / 2, -(anchor.Depth / 2 + 0.03)) -- чуть перед проёмом (поверх вихря)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = P.PixelsPerStud
	gui.LightInfluence = 0
	gui.ClipsDescendants = true
	gui.Enabled = false
	gui.Adornee = part
	gui.Parent = part
	local vf = Instance.new("ViewportFrame")
	vf.BackgroundColor3 = sky
	vf.BackgroundTransparency = 0
	vf.BorderSizePixel = 0
	vf.Ambient = ambient
	vf.LightColor = P.LightColor
	vf.LightDirection = P.LightDirection
	vf.Parent = gui
	local cam = Instance.new("Camera")
	cam.Parent = vf
	vf.CurrentCamera = cam
	part.Parent = holder()
	return { part = part, gui = gui, vf = vf, cam = cam, size = Vector2.new(w, h), transform = transform, shown = false, alive = true, idleSince = os.clock() }
end

-- Клон окрестностей: части из roots ближе radius к center, keep(part) — фильтр. Сборка по кадрам.
function PortalView.Build(v: View, roots: { Instance }, center: Vector3, keep: (BasePart) -> boolean)
	task.spawn(function()
		local list: { { part: BasePart, d: number } } = {}
		local function consider(d: Instance)
			if d:IsA("BasePart") and d.Transparency < 0.98 and d.Archivable then
				local dist = (d.Position - center).Magnitude - d.Size.Magnitude / 2
				if dist <= P.CloneRadius and keep(d) then
					table.insert(list, { part = d, d = dist })
				end
			end
		end
		for _, root in roots do
			consider(root)
			for _, d in root:GetDescendants() do
				consider(d)
			end
		end
		table.sort(list, function(a, b)
			return a.d < b.d
		end)
		for i, item in list do
			if i > P.CloneMax or not v.alive then
				break
			end
			local src = item.part
			if src.Parent then
				local c = src:Clone()
				for _, ch in c:GetChildren() do
					if not KEEP[ch.ClassName] then
						ch:Destroy()
					end
				end
				c.Anchored = true
				c.Parent = v.vf
			end
			if i % P.ClonePerFrame == 0 then
				RunService.Heartbeat:Wait()
			end
		end
	end)
end

local function show(v: View, on: boolean)
	if v.shown ~= on then
		v.shown = on
		v.gui.Enabled = on
	end
end

function PortalView.Hide(v: View)
	show(v, false)
end

-- Раз в кадр (после камеры): камера вида и положение ViewportFrame на плоскости.
function PortalView.Update(v: View, eye: CFrame)
	local plane = v.part.CFrame
	local e = plane:PointToObjectSpace(eye.Position)
	local d = -e.Z -- сторона просмотра: локальный Z < 0
	if d < P.MinEyeDistance then
		return show(v, false)
	end
	show(v, true)
	local w, h = v.size.X / 2, v.size.Y / 2
	local hx = math.max(math.abs(w - e.X), math.abs(w + e.X))
	local hy = math.max(math.abs(h - e.Y), math.abs(h + e.Y))
	local fov = 2 * math.deg(math.atan(hy / d))
	if fov > P.MaxFov then -- предел FieldOfView: кадр меньше проёма (только вплотную к нему)
		local k = d * math.tan(math.rad(P.MaxFov / 2)) / hy
		hx, hy, fov = hx * k, hy * k, P.MaxFov
	end
	v.cam.FieldOfView = fov
	v.cam.CFrame = v.transform * plane * CFrame.new(e) * FLIP
	-- GUI лицевой грани: X вправо = локальный −X, Y вниз = локальный −Y
	local pps = P.PixelsPerStud
	local gx, gy = (w - e.X) * pps, (h - e.Y) * pps
	v.vf.Position = UDim2.fromOffset(gx - hx * pps, gy - hy * pps)
	v.vf.Size = UDim2.fromOffset(2 * hx * pps, 2 * hy * pps)
end

local function skyOf(attrs: { [string]: any }?, fallback: Color3): (Color3, Color3)
	local sky = attrs and attrs.Atmo_Color
	local amb = attrs and attrs.OutdoorAmbient
	return if typeof(sky) == "Color3" then sky:Lerp(Color3.new(1, 1, 1), 0.25) else fallback,
		if typeof(amb) == "Color3" then amb:Lerp(P.Ambient, 0.5) else P.Ambient
end

-- Вид мира в проёме двери: клон копии со стороны мира от Exit (без хранителя/лутбокса/персонажей).
function PortalView.ForWorld(doorA: Anchor, exitA: Anchor, toWorld: CFrame, copy: Model, attrs: { [string]: any }?): View
	local info = WorldConfig.ById[tostring(copy:GetAttribute("World"))]
	local sky, amb = skyOf(attrs, if info then info.Color:Lerp(Color3.new(1, 1, 1), 0.6) else P.LobbySky)
	local v = PortalView.new(doorA, toWorld, sky, amb)
	PortalView.Build(v, { copy }, exitA.CFrame.Position, function(p)
		local m = p:FindFirstAncestorWhichIsA("Model")
		if m and m ~= copy and (m.Name == "Guardian" or m.Name == "Lootbox" or m:FindFirstChildOfClass("Humanoid")) then
			return false
		end
		return p.Name ~= "Exit" and PortalMath.Local(exitA, p.Position).Z <= 0.25 -- только сторона мира
	end)
	return v
end

-- Вид лобби в проёме Exit: лобби и чужие двери перед своей дверью (своя дверь — вокруг глаза, не клонируем).
function PortalView.ForLobby(exitA: Anchor, doorA: Anchor, toLobby: CFrame, door: Model, attrs: { [string]: any }?): View
	local sky, amb = skyOf(attrs, P.LobbySky)
	local v = PortalView.new(exitA, toLobby, sky, amb)
	local roots: { Instance } = {}
	for _, name in { "Lobby", "Doors", "Baseplate" } do
		local r = workspace:FindFirstChild(name)
		if r then
			table.insert(roots, r)
		end
	end
	PortalView.Build(v, roots, doorA.CFrame.Position, function(p)
		return not p:IsDescendantOf(door) and PortalMath.Local(doorA, p.Position).Z <= 0.25
	end)
	return v
end

function PortalView.Destroy(v: View)
	v.alive = false
	v.part:Destroy()
end

return PortalView
