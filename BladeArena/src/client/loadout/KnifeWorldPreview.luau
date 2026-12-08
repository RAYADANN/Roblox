--!strict
-- Большое превью ножа/скина в Loadout v4 — НАСТОЯЩАЯ модель в мире перед камерой (loadfix 22.11, как в RA 02:
-- револьвер Verdant стоит в сцене за UI, светится и пускает частицы). ViewportFrame частицы не рисует, поэтому
-- эффект скина (KnifeFxV5) виден только так. Модель стоит в экранном прямоугольнике превью (setRect), заполняет
-- его по габаритам с запасом под покачивание; поворот = покачивание + drag.yaw (мышь/палец, F — inspect).
-- Эффект скина — KnifeFxBind в полном режиме (атрибут FxMine: настройка Skin effects «Mine» его тоже показывает).
-- Фон размывает DepthOfField (нож в фокусе), BlurEffect страницы в это время выключен (LoadoutPage blur=false).
-- Только локально: модель в Workspace.LoadoutPreview, CanQuery/CanCollide = false (KnifeModel.clone).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local KnifeModel = require(ReplicatedStorage.shared.combat.KnifeModel)
local KnifeFxBind = require(ReplicatedStorage.shared.vfx.KnifeFxBind)

local M = {}

local STEP = "BA_LoadoutKnifeWorld"
local TILT = 20 -- наклон клинка на экране, град (как прежний KnifeViewport превью)
local SWAY = 20 -- покачивание, град
local PERIOD = 6 -- с
local FILL = 0.92 -- доля прямоугольника по большей стороне
local MARGIN = 1.1 -- запас под покачивание (кончик ближе к камере — крупнее)

local active = false
local key: string? = nil
local model: Model? = nil
local fx: KnifeFxBind.Handle? = nil
local drag: { yaw: number }? = nil
local rectPos = Vector2.zero
local rectSize = Vector2.zero
local dof: DepthOfFieldEffect? = nil
local light: PointLight? = nil
local lightPart: Part? = nil
-- кадр модели в «нейтральном» пространстве камеры (смотрит в −Z): поворот, центр габаритов, полуразмеры проекции
local baseRot = CFrame.identity
local center = Vector3.zero
local halfX, halfY, depth = 1, 1, 1
local t0 = 0

local function folder(): Folder
	local f = Workspace:FindFirstChild("LoadoutPreview")
	if not f then
		f = Instance.new("Folder")
		f.Name = "LoadoutPreview"
		f.Parent = Workspace
	end
	return f :: Folder
end

-- Клинок (Grip→Tip) по диагонали в плоскости экрана; крен — максимум площади проекции (как KnifeViewport.frameModel).
local function frame(m: Model)
	local grip = m:FindFirstChild("Grip", true)
	local tip = m:FindFirstChild("Tip", true)
	local dir: Vector3
	if grip and tip and grip:IsA("Attachment") and tip:IsA("Attachment") and (tip.WorldPosition - grip.WorldPosition).Magnitude > 1e-3 then
		dir = (tip.WorldPosition - grip.WorldPosition).Unit
	else
		dir = m:GetPivot().LookVector
	end
	local a = math.rad(TILT)
	local target = Vector3.new(math.cos(a), math.sin(a), 0)
	local base = CFrame.fromRotationBetweenVectors(dir, target)
	local p0 = m:GetPivot()
	local r0 = p0 - p0.Position
	local bestArea, bestRot, bestMin, bestMax, bestZ = -1, CFrame.identity, Vector2.zero, Vector2.zero, 0
	for i = 0, 11 do
		local rot = CFrame.fromAxisAngle(target, math.rad(i * 15)) * base * r0
		m:PivotTo(rot)
		local bcf, bsize = m:GetBoundingBox()
		local mn, mx = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
		for _, sx in { -0.5, 0.5 } do
			for _, sy in { -0.5, 0.5 } do
				for _, sz in { -0.5, 0.5 } do
					local w = bcf:PointToWorldSpace(bsize * Vector3.new(sx, sy, sz))
					mn = Vector2.new(math.min(mn.X, w.X), math.min(mn.Y, w.Y))
					mx = Vector2.new(math.max(mx.X, w.X), math.max(mx.Y, w.Y))
				end
			end
		end
		local area = (mx.X - mn.X) * (mx.Y - mn.Y)
		if area > bestArea then
			bestArea, bestRot, bestMin, bestMax, bestZ = area, rot, mn, mx, bcf.Position.Z
		end
	end
	m:PivotTo(bestRot)
	local _, bsize = m:GetBoundingBox()
	baseRot = bestRot
	local c2 = (bestMin + bestMax) / 2
	center = Vector3.new(c2.X, c2.Y, bestZ)
	halfX = math.max((bestMax.X - bestMin.X) / 2, 0.05)
	halfY = math.max((bestMax.Y - bestMin.Y) / 2, 0.05)
	depth = bsize.Magnitude
end

local function clearModel()
	if fx then
		KnifeFxBind.detach(fx)
		fx = nil
	end
	if model then
		model:Destroy()
		model = nil
	end
end

local function build()
	clearModel()
	local k = key
	if not k then
		return
	end
	local ok, m = pcall(KnifeModel.clone, k)
	if not ok or not m then
		warn("[KnifeWorldPreview] clone " .. k .. ": " .. tostring(m))
		return
	end
	frame(m)
	m.Name = "LoadoutKnife"
	m:SetAttribute("FxMine", true) -- свой нож: эффект виден и при настройке Skin effects = Mine
	m.Parent = folder()
	model = m
	local id, skin = KnifeModel.split(k)
	fx = KnifeFxBind.attach(m, id, skin, false)
	t0 = os.clock()
end

local function distance(cam: Camera): number
	local vy = cam.ViewportSize.Y
	local tanHalf = math.tan(math.rad(cam.FieldOfView) / 2)
	local w, h = math.max(rectSize.X, 40) * FILL, math.max(rectSize.Y, 40) * FILL
	-- полуразмер в studs → px: px = half * (vy/2) / (d * tanHalf)
	local dW = halfX * vy / (w * tanHalf)
	local dH = halfY * vy / (h * tanHalf)
	return math.max(dW, dH) * MARGIN + depth * 0.1
end

local function update()
	local cam = Workspace.CurrentCamera
	local m = model
	if not cam or not m or rectSize.X <= 0 then
		return
	end
	local c = rectPos + rectSize / 2
	local ray = cam:ViewportPointToRay(c.X, c.Y)
	local d = distance(cam)
	local camRot = cam.CFrame - cam.CFrame.Position
	local at = CFrame.new(ray.Origin + ray.Direction * d) * camRot
	local yaw = math.rad(SWAY) * math.sin((os.clock() - t0) / PERIOD * math.pi * 2)
	if drag then
		local y = drag.yaw
		-- ui-fix3 23.11: F-inspect (оборот 1,1 с Quad InOut) считается здесь, в кадре отрисовки
		local t0 = (drag :: any).inspectT0
		if t0 then
			local k = (os.clock() - t0) / 1.1
			if k >= 1 then
				(drag :: any).inspectT0 = nil
			else
				y += 360 * TweenService:GetValue(math.max(k, 0), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			end
		end
		yaw += math.rad(y)
	end
	m:PivotTo(at * CFrame.Angles(0, yaw, 0) * CFrame.new(-center) * baseRot)
	if lightPart then
		lightPart.CFrame = at * CFrame.new(-depth * 0.6, depth * 0.5, depth * 0.9) -- мягкий заполняющий свет спереди-сверху
	end
	if dof then
		dof.FocusDistance = d
		dof.InFocusRadius = math.max(depth * 0.6, 1)
	end
end

function M.setRect(pos: Vector2, size: Vector2)
	rectPos, rectSize = pos, size
end

-- key — ключ KnifeModel ("Kunai" / "Kunai@Grave"); dragRef — изменяемая { yaw } из UI (drag to turn, F inspect).
function M.show(newKey: string?, dragRef: { yaw: number }?)
	drag = dragRef
	if newKey ~= key or (newKey and not model) then
		key = newKey
		if active then
			build()
		end
	end
	if not active then
		active = true
		build()
		local f = Instance.new("DepthOfFieldEffect")
		f.Name = "RAKit_KnifeDOF" -- префикс RAKit_: настройка Screen effects его не выключает (часть меню)
		f.FarIntensity = 1
		f.NearIntensity = 0
		f.InFocusRadius = 1.5
		f.FocusDistance = 5
		f.Parent = Lighting
		dof = f
		local p = Instance.new("Part")
		p.Name = "LoadoutKnifeLight"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		local l = Instance.new("PointLight")
		l.Brightness = 1.2
		l.Range = 10
		l.Color = Color3.fromRGB(255, 246, 236)
		l.Shadows = false
		l.Parent = p
		p.Parent = folder()
		lightPart, light = p, l
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 3, update)
	end
end

function M.hide()
	if not active then
		return
	end
	active = false
	RunService:UnbindFromRenderStep(STEP)
	clearModel()
	key = nil
	drag = nil
	if dof then
		dof:Destroy()
		dof = nil
	end
	if lightPart then
		lightPart:Destroy()
		lightPart, light = nil, nil
	end
end

function M.isActive(): boolean
	return active
end

-- Проверка/отладка: текущая модель и ручка эффекта.
function M.debug(): (Model?, any)
	return model, fx
end

return M
