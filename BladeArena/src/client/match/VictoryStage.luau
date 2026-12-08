--!strict
-- Подиум конца матча (ui-victory 27.11). Настоящая 3D-сцена (не ViewportFrame: свет, тени, частицы и анимации
-- как в игре, а перф тот же — 3 персонажа и ~20 частей, только на 8 с итогов). Сцена строится на клиенте далеко от карт
-- (Origin), камера — своя (RenderStep после FirstPersonCamera / камеры лобби). Топ-3 — клоны моделей бойцов из матча
-- (Workspace.Participants по ParticipantKey), поэтому новая внешность ботов/игроков попадает сюда сама.
-- Анимации — официальные Roblox (R15 Animate: dance / cheer / wave …, владелец Roblox — грузятся в любой игре).
--
-- Точки подключения:
--   VictoryStage.setModelProvider(fn(entry) -> Model?) — своя модель участника (агент внешности ботов). Возвращённую
--     модель сцена КЛОНИРУЕТ (оригинал не трогает). nil — штатный поиск.
--   Workspace.VictoryStage или ReplicatedStorage.Assets.VictoryStage (Model, необязательно, — для строителя):
--     части Spot1 / Spot2 / Spot3 (верх = где стоят ноги, LookVector = куда смотрит боец) и Cam (CFrame камеры).
--     Нет — строится сцена-заглушка из кода.
--     podium v2 (builder 27.11): клон ставится WorldPivot → Origin (pivot модели = центр под 1-м местом, камера на +Z);
--     Cam задаёт дистанцию/высоту/точку взгляда, а адаптация под аспект и сдвиг под панель итогов (focusX) сохраняются.
--     Папка `Lighting` внутри модели (необязательно): атрибуты ClockTime / Brightness / Ambient / OutdoorAmbient /
--     ExposureCompensation и дети (Atmosphere, Sky, *Effect) — на время подиума подменяют свет места, в hide() всё возвращается.
-- UI (ui/ra/hud/MatchEnd) берёт экранные точки над головами: VictoryStage.anchor(place).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VictoryStage = {}

VictoryStage.Origin = CFrame.new(0, 2600, 2600) -- центр площадки; сцена смотрит на +Z (там камера)
VictoryStage.Fov = 30
VictoryStage.CamDistance = 36
VictoryStage.CamHeight = 6.5
VictoryStage.LookHeight = 5.2
VictoryStage.SceneOverride = nil :: string? -- coder-ra 27.11: имя сцены в Assets вместо VictoryStage (дебаг F6/F7)
VictoryStage.DefaultScene = "VictoryStage_A" -- podium-light 27.11: сцена по умолчанию (выбор Daniil); нет — Assets.VictoryStage

-- Официальные анимации Roblox (R15 Animate, владелец Roblox). Первая загрузившаяся из списка — в работе.
VictoryStage.Anims = {
	[1] = { 507771019, 507776043, 507777268 }, -- /e dance, dance2, dance3
	[2] = { 507770677, 507770818 }, -- /e cheer, laugh
	[3] = { 507770239, 507770453 }, -- /e wave, point
}

-- Пьедесталы: смещение по X (вправо от камеры), высота верха, цвет кромки (золото / серебро / бронза)
local PODS = {
	[1] = { x = 0, h = 3.0, color = Color3.fromHex("#C98A12"), text = Color3.fromHex("#FFD84A") },
	[2] = { x = -6.6, h = 2.0, color = Color3.fromHex("#7E8898"), text = Color3.fromHex("#E4EAF2") },
	[3] = { x = 6.6, h = 1.3, color = Color3.fromHex("#A2531F"), text = Color3.fromHex("#F09A5A") },
}

export type Entry = { key: string, name: string, userId: number, isBot: boolean, place: number }

local provider: ((Entry) -> Model?)? = nil
local player = Players.LocalPlayer

local active = false
local folder: Folder? = nil
local spots: { [number]: CFrame } = {}
local camCf: CFrame? = nil
local heads: { [number]: BasePart } = {}
local labelY: { [number]: number } = {}
local tracks: { AnimationTrack } = {}
local focusX = 0.5 -- где по ширине экрана стоит центр подиума (0..1): справа панель итогов
local saved: { type: Enum.CameraType, fov: number }? = nil
-- podium v2: параметры камеры сцены строителя (в пространстве Origin) и подмена света на время подиума
local camParams: { dist: number, height: number, look: number, x: number, fov: number }? = nil
local litSaved: { props: { [string]: any }, moved: { [Instance]: Instance }, disabled: { Instance }, added: { Instance } }? = nil
local LIT_PROPS = { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale" }

local function applyLighting(src: Instance?)
	if litSaved or not src then
		return
	end
	local Lighting = game:GetService("Lighting")
	local st = { props = {}, moved = {}, disabled = {}, added = {} }
	for _, k in LIT_PROPS do
		local v = src:GetAttribute(k)
		if v ~= nil then
			st.props[k] = (Lighting :: any)[k]
			pcall(function()
				(Lighting :: any)[k] = v
			end)
		end
	end
	for _, c in src:GetChildren() do
		for _, e in Lighting:GetChildren() do
			if e.ClassName == c.ClassName then
				if e:IsA("PostEffect") then
					if e.Enabled then
						e.Enabled = false
						table.insert(st.disabled, e)
					end
				elseif e:IsA("Atmosphere") or e:IsA("Sky") or e:IsA("Clouds") then
					st.moved[e] = Lighting
					e.Parent = nil
				end
			end
		end
		local n = c:Clone()
		n.Name = "BA_Victory_" .. c.Name
		n.Parent = Lighting
		table.insert(st.added, n)
	end
	-- солнечные лучи места на ночной сцене не к месту
	for _, e in Lighting:GetChildren() do
		if e:IsA("SunRaysEffect") and e.Enabled and not table.find(st.added, e) then
			e.Enabled = false
			table.insert(st.disabled, e)
		end
	end
	litSaved = st
end

local function restoreLighting()
	local st = litSaved
	if not st then
		return
	end
	litSaved = nil
	local Lighting = game:GetService("Lighting")
	for _, n in st.added do
		n:Destroy()
	end
	for e, parent in st.moved do
		e.Parent = parent
	end
	for _, e in st.disabled do
		(e :: any).Enabled = true
	end
	for k, v in st.props do
		pcall(function()
			(Lighting :: any)[k] = v
		end)
	end
end
local token = 0
local RENDER = "BA_VictoryCam"

function VictoryStage.setModelProvider(fn: ((Entry) -> Model?)?)
	provider = fn
end

function VictoryStage.isActive(): boolean
	return active
end

function VictoryStage.setFocusX(x: number)
	focusX = math.clamp(x, 0.2, 0.8)
end

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local SPARK = "rbxassetid://116547284796062" -- Tokens.Tex.spark (наш fx_tex)

-- Сцена-заглушка: тёмная площадка, три пьедестала с кромкой цвета места, задник, свет. Всё — части в Origin.
local function buildDefault(parent: Instance)
	local o = VictoryStage.Origin
	part({
		Name = "Floor",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 46, 46),
		CFrame = o * CFrame.new(0, -0.3, -2) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromHex("#1C1F26"),
		Parent = parent,
	})
	part({
		Name = "Backdrop",
		Size = Vector3.new(70, 34, 1),
		CFrame = o * CFrame.new(0, 12, -14),
		Color = Color3.fromHex("#14161B"),
		Parent = parent,
	})
	for place, pod in PODS do
		local base = o * CFrame.new(pod.x, 0, 0)
		part({
			Name = "Pod" .. place,
			Size = Vector3.new(5.6, pod.h, 5.6),
			CFrame = base * CFrame.new(0, pod.h / 2, 0),
			Color = Color3.fromHex("#22252D"),
			Parent = parent,
		})
		local rim = part({
			Name = "Rim" .. place,
			Size = Vector3.new(5.8, 0.22, 5.8),
			CFrame = base * CFrame.new(0, pod.h - 0.05, 0),
			Color = pod.color,
			Material = Enum.Material.Neon,
			Parent = parent,
		})
		rim.CastShadow = false
		-- номер места на лицевой грани (текст шрифтом кита, цвет места)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Back -- грань к камере (+Z сцены)
		sg.LightInfluence = 0.2
		sg.PixelsPerStud = 60
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		local num = Instance.new("TextLabel")
		num.BackgroundTransparency = 1
		num.Size = UDim2.fromScale(1, 1)
		num.Text = tostring(place)
		num.TextScaled = true
		num.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
		num.TextColor3 = pod.text
		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0.12, 0)
		pad.PaddingBottom = UDim.new(0.12, 0)
		pad.Parent = num
		num.Parent = sg
		local podPart = parent:FindFirstChild("Pod" .. place)
		if podPart then
			sg.Parent = podPart
		end
		local glow = Instance.new("PointLight")
		glow.Color = pod.color
		glow.Brightness = if place == 1 then 2.2 else 1.4
		glow.Range = 9
		glow.Parent = rim
		spots[place] = base * CFrame.new(0, pod.h, 0) * CFrame.Angles(0, math.pi, 0) -- LookVector → камера (+Z)
	end
	-- ключевой свет сверху-спереди
	local key = part({
		Name = "KeyLight",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.lookAt((o * CFrame.new(0, 16, 12)).Position, (o * CFrame.new(0, 3, 0)).Position),
		Transparency = 1,
		Parent = parent,
	})
	key.CastShadow = false
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 75
	spot.Range = 40
	spot.Brightness = 4
	spot.Shadows = true
	spot.Color = Color3.fromHex("#FFF3DE")
	spot.Parent = key
	-- искры над победителем (наша текстура fx_tex)
	local sparkSrc = part({
		Name = "Sparks",
		Size = Vector3.new(6, 0.2, 3),
		CFrame = o * CFrame.new(0, 11, 0),
		Transparency = 1,
		Parent = parent,
	})
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARK
	pe.Color = ColorSequence.new(Color3.fromHex("#FFE08A"), Color3.fromHex("#FFC23A"))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.6, 2.4)
	pe.Rate = 14
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(30, 30)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-90, 90)
	pe.Acceleration = Vector3.new(0, -2, 0)
	pe.Parent = sparkSrc
	camCf = nil -- камера считается от Origin (с учётом аспекта)
end

-- podium-light 27.11: источник сцены — override (F7) → Workspace.VictoryStage → Assets.DefaultScene → Assets.VictoryStage
local function sourceScene(): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local src: Instance? = nil
	local override = VictoryStage.SceneOverride -- дебаг-превью (Studio): ReplicatedStorage.Assets.<имя>
	if override then
		src = assets and assets:FindFirstChild(override)
	end
	src = src or Workspace:FindFirstChild("VictoryStage")
	src = src or (assets and assets:FindFirstChild(VictoryStage.DefaultScene))
	src = src or (assets and assets:FindFirstChild("VictoryStage"))
	return if src and src:IsA("Model") then src else nil
end

-- perf v4 28.11: бюджет света подиума. В сцене A было 19 источников; 8 базовых горят всегда (Key с тенью, Fill,
-- RimL/R, Pod2Key/Pod3Key, MoonPaper, A_Pod1_Ring — одна подсветка пьедесталов вместо шести Ring/Num).
-- Атрибут PerfAccent (фонари chochin ×4, торо ×2) — включаются только на ПК с высокой графикой (не тач, качество
-- «Авто» или ≥ 7): на телефоне 8 источников, на ПК до 14. PerfOff — выключены насовсем (слиты).
-- Studio-замер «до»: workspace.BA_PerfLegacy = true — горят все 19.
local function highEndLights(): boolean
	local UIS = game:GetService("UserInputService")
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		return false
	end
	local ok, q = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok then
		return true
	end
	return q == Enum.SavedQualitySetting.Automatic or q.Value >= 7
end

local function applyLightBudget(m: Instance)
	local legacy = RunService:IsStudio() and Workspace:GetAttribute("BA_PerfLegacy") == true
	local accents = legacy or highEndLights()
	for _, d in m:GetDescendants() do
		if d:IsA("Light") then
			if d:GetAttribute("PerfAccent") == true then
				d.Enabled = accents
			elseif d:GetAttribute("PerfOff") == true then
				d.Enabled = legacy
			end
		end
	end
end

-- Предзагрузка (podium-light 27.11): меши/текстуры сцены и анимации качаются заранее (ContentProvider), а готовый клон
-- сцены (уже в Origin) лежит вне мира — show() только переносит его в Workspace. Запускается сама через 3 с после
-- старта клиента; повторно — после каждого hide() (следующий клон). Можно звать и снаружи: VictoryStage.prepare().
local readyClone: { [Model]: Model } = {}
local warmed = false
local lastLightMs = 0 -- Studio-замер: подмена света места в последнем show()
local preloaded: { [Instance]: boolean } = {}

local function preloadContent(list: { Instance })
	local todo = {}
	for _, i in list do
		if not preloaded[i] then
			preloaded[i] = true
			table.insert(todo, i)
		end
	end
	if #todo > 0 then
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(todo)
			end)
		end)
	end
end

function VictoryStage.prepare()
	local list: { Instance } = {}
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local src = sourceScene()
	if src then
		table.insert(list, src)
		if not readyClone[src] then
			local m = src:Clone()
			m:PivotTo(VictoryStage.Origin)
			readyClone[src] = m
			-- perf v4: первый показ сцены стоил ~60 мс (холодная вставка мешей/текстур/частиц), повторные — 3–5 мс.
			-- Один раз на старте клиента ставим готовый клон в мир на кадр (в Origin, далеко от карт; свет места
			-- не подменяется) — к итогам матча вставка уже «тёплая».
			if not warmed and not (RunService:IsStudio() and Workspace:GetAttribute("BA_PerfLegacy") == true) then
				warmed = true
				applyLightBudget(m)
				m.Parent = Workspace
				task.wait()
				if readyClone[src] == m then
					m.Parent = nil
				end
			end
		end
	end
	if RunService:IsStudio() and assets then -- дебаг F7: обе сцены
		for _, n in { "VictoryStage_A", "VictoryStage_B" } do
			local s = assets:FindFirstChild(n)
			if s then
				table.insert(list, s)
			end
		end
	end
	for _, ids in VictoryStage.Anims do
		for _, id in ids do
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. tostring(id)
			table.insert(list, a)
		end
	end
	local outfits = ReplicatedStorage:FindFirstChild("BA_Outfits")
	if outfits then
		table.insert(list, outfits)
	end
	preloadContent(list)
end

-- Сцена строителя (если есть): Spot1..3 + Cam.
local function buildCustom(parent: Instance): boolean
	local src = sourceScene()
	if not src then
		return false
	end
	local m = readyClone[src]
	readyClone[src] = nil
	if m then
		m:PivotTo(VictoryStage.Origin)
	else
		m = src:Clone()
		m:PivotTo(VictoryStage.Origin) -- podium v2: сцену ставим в Origin (Focus камеры и дымка считаются от него)
	end
	assert(m)
	local found = 0
	for i = 1, 3 do
		local s = m:FindFirstChild("Spot" .. i, true)
		if s and s:IsA("BasePart") then
			spots[i] = s.CFrame * CFrame.new(0, s.Size.Y / 2, 0)
			found += 1
		end
	end
	local cam = m:FindFirstChild("Cam", true)
	camCf = nil
	camParams = nil
	if cam and cam:IsA("BasePart") then
		-- Cam → дистанция/высота/взгляд в пространстве Origin; кадр дальше адаптируется (аспект, панель справа)
		local l = VictoryStage.Origin:ToObjectSpace(cam.CFrame)
		local dir = l.LookVector
		local t = if math.abs(dir.Z) > 1e-3 then -l.Position.Z / dir.Z else 0
		local fov = m:GetAttribute("Fov")
		camParams = {
			dist = l.Position.Z,
			height = l.Position.Y,
			look = l.Position.Y + dir.Y * t,
			x = l.Position.X,
			fov = if typeof(fov) == "number" then fov else VictoryStage.Fov,
		}
		cam.Transparency = 1
	end
	if found < 3 then
		m:Destroy()
		return false
	end
	for i = 1, 3 do
		local s = m:FindFirstChild("Spot" .. i, true)
		if s and s:IsA("BasePart") then
			s.Transparency = 1
		end
	end
	local tL = os.clock()
	applyLighting(m:FindFirstChild("Lighting"))
	lastLightMs = (os.clock() - tL) * 1000
	applyLightBudget(m)
	m.Parent = parent
	-- залпы конфетти сцены: ParticleEmitter с атрибутами EmitOnShow (кол-во) / EmitDelay (с)
	for _, e in m:GetDescendants() do
		local n = e:GetAttribute("EmitOnShow")
		if e:IsA("ParticleEmitter") and typeof(n) == "number" then
			local d = e:GetAttribute("EmitDelay")
			task.delay(if typeof(d) == "number" then d else 0, function()
				if e.Parent then
					e:Emit(n)
				end
			end)
		end
	end
	return true
end

-- Модель-источник участника: провайдер → живая модель в Participants → персонаж игрока.
local function findSource(entry: Entry): Model?
	if provider then
		local ok, m = pcall(provider, entry)
		if ok and m then
			return m
		end
	end
	local f = Workspace:FindFirstChild("Participants")
	if f then
		for _, m in f:GetChildren() do
			if m:IsA("Model") and m:GetAttribute("ParticipantKey") == entry.key then
				local hum = m:FindFirstChildOfClass("Humanoid")
				-- perf v4: без HumanoidRootPart (боец выгружен стримингом) клон не встанет на пьедестал — берём наряд
				if hum and hum.Health > 0 and m:FindFirstChild("HumanoidRootPart") then
					return m
				end
			end
		end
	end
	if not entry.isBot and entry.userId ~= 0 then
		local p = Players:GetPlayerByUserId(entry.userId)
		local c = p and p.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if c and hum and hum.Health > 0 then
			return c
		end
	end
	return nil
end

local STRIP = {
	Script = true,
	LocalScript = true,
	ModuleScript = true,
	Tool = true,
	Highlight = true,
	BillboardGui = true,
	SurfaceGui = false,
	ForceField = true,
	Sound = true,
	ProximityPrompt = true,
	BodyMover = true,
	AlignPosition = true,
	AlignOrientation = true,
	LinearVelocity = true,
	AngularVelocity = true,
	VectorForce = true,
	BallSocketConstraint = true,
	HingeConstraint = true,
	NoCollisionConstraint = true,
}

local function sanitize(m: Model)
	for _, d in m:GetDescendants() do
		if STRIP[d.ClassName] or d:IsA("BodyMover") then
			d:Destroy()
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Motor6D") then
			d.Enabled = true
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
		pcall(function()
			hum.EvaluateStateMachine = false -- стоит на месте, только анимации
		end)
		if not hum:FindFirstChildOfClass("Animator") then
			Instance.new("Animator").Parent = hum
		end
	end
end

local function cloneRig(src: Model): Model?
	local was = src.Archivable
	pcall(function()
		src.Archivable = true
	end)
	local ok, c = pcall(function()
		return src:Clone()
	end)
	pcall(function()
		src.Archivable = was
	end)
	if ok and c and c:IsA("Model") then
		sanitize(c)
		return c
	end
	return nil
end

-- Наряд RA участника (coder-ra 27.11): готовая модель в ReplicatedStorage.BA_Outfits (сервер OutfitService).
local function outfitRig(entry: Entry): Model?
	local f = ReplicatedStorage:FindFirstChild("BA_Outfits")
	local idx = f and f:GetAttribute((string.gsub(entry.key, "%-", "m")))
	local m = f and typeof(idx) == "number" and f:FindFirstChild("Outfit" .. idx)
	if m and m:IsA("Model") then
		return cloneRig(m)
	end
	return nil
end

-- Нет модели в матче (умер, вышел): наряд RA участника; нет наряда — внешность с сайта (игрок) / стандартный R15.
local function fallbackRig(entry: Entry): Model?
	local o = outfitRig(entry)
	if o then
		return o
	end
	local ok, m = pcall(function(): Model?
		if not entry.isBot and entry.userId > 0 then
			return Players:CreateHumanoidModelFromUserId(entry.userId)
		end
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if ok and m then
		sanitize(m)
		return m
	end
	warn("[VictoryStage] fallback rig failed: " .. tostring(m))
	return nil
end

local function playAnim(rig: Model, place: number, my: number)
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not hum or not animator or hum.RigType ~= Enum.HumanoidRigType.R15 then
		return
	end
	for _, id in VictoryStage.Anims[place] or {} do
		if token ~= my then
			return
		end
		local a = Instance.new("Animation")
		a.AnimationId = "rbxassetid://" .. tostring(id)
		local ok, tr = pcall(function()
			return animator:LoadAnimation(a)
		end)
		if ok and tr then
			tr.Looped = true
			tr.Priority = Enum.AnimationPriority.Action
			tr:Play(0.25)
			table.insert(tracks, tr)
			-- ждём загрузки: длина 0 через 2 с — анимация не загрузилась (права/модерация) → следующая в списке
			local t0 = os.clock()
			while tr.Length <= 0 and os.clock() - t0 < 2 and token == my do
				task.wait(0.1)
			end
			if tr.Length > 0 then
				return
			end
			warn(`[VictoryStage] animation {id} did not load (place {place})`)
			tr:Stop(0)
		end
	end
end

local function placeRig(rig: Model, place: number, my: number)
	local spot = spots[place]
	if not spot or token ~= my or not folder then
		rig:Destroy()
		return
	end
	local hum = rig:FindFirstChildOfClass("Humanoid")
	local root = rig:FindFirstChild("HumanoidRootPart")
	if not hum or not root or not root:IsA("BasePart") then
		rig:Destroy()
		return
	end
	local up = hum.HipHeight + root.Size.Y / 2
	if hum.RigType ~= Enum.HumanoidRigType.R15 then
		up = 3
	end
	-- лицом по LookVector точки (в заглушке — на камеру)
	local pos = (spot * CFrame.new(0, up, 0)).Position
	local face = (spot * CFrame.new(0, 0, -10)).Position
	rig:PivotTo(CFrame.lookAt(pos, Vector3.new(face.X, pos.Y, face.Z)))
	root.Anchored = true
	rig.Name = "Place" .. place
	rig.Parent = folder
	local head = rig:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		heads[place] = head
		-- высота карточки — по голове в покое (до анимации): карточка не прыгает вместе с танцем
		labelY[place] = head.Position.Y + head.Size.Y / 2 + 1.4
	end
	task.spawn(playAnim, rig, place, my)
end

local function camFrame(cam: Camera): CFrame
	if camCf then
		return camCf
	end
	local o = VictoryStage.Origin
	local vp = cam.ViewportSize
	local aspect = if vp.Y > 1 then vp.X / vp.Y else 16 / 9
	-- узкий экран (4:3) — камера дальше, чтобы три пьедестала и панель справа помещались
	local cp = camParams
	local baseDist = if cp then cp.dist else VictoryStage.CamDistance
	local dist = baseDist * math.max(1, (16 / 9) / aspect)
	local tanH = math.tan(math.rad(if cp then cp.fov else VictoryStage.Fov) / 2) * aspect
	-- сдвиг взгляда: подиум встаёт в долю focusX ширины экрана
	local shift = (0.5 - focusX) * 2 * tanH * dist
	local cx = if cp then cp.x else 0
	local h = if cp then cp.height else VictoryStage.CamHeight
	local look = if cp then cp.look else VictoryStage.LookHeight
	-- дальше на узком экране — высота растёт пропорционально, угол взгляда тот же
	local k = dist / baseDist
	local pos = (o * CFrame.new(cx, look + (h - look) * k, dist)).Position
	local target = (o * CFrame.new(cx + shift, look, 0)).Position
	local cf = CFrame.lookAt(pos, target)
	return cf
end

local function onRender()
	if not active then
		return
	end
	if player:GetAttribute("InLobby") == true then
		VictoryStage.hide()
		return
	end
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = if camParams then camParams.fov else VictoryStage.Fov
	local t = os.clock()
	-- лёгкое «дыхание» камеры: подиум живой, но без укачивания
	-- Focus — центр подиума: движок считает детализацию/дымку от Focus; без этого сцена вдали от персонажа «тонет» в белом
	cam.Focus = VictoryStage.Origin * CFrame.new(0, if camParams then camParams.look else VictoryStage.LookHeight, 0)
	cam.CFrame = camFrame(cam) * CFrame.Angles(math.rad(0.35 * math.sin(t * 0.7)), math.rad(0.6 * math.sin(t * 0.45)), 0)
end

local function setViewmodel(on: boolean)
	local client = script.Parent.Parent
	local vmFolder = client:FindFirstChild("viewmodel")
	local mod = vmFolder and vmFolder:FindFirstChild("Viewmodel")
	if mod and mod:IsA("ModuleScript") then
		local ok, vm = pcall(require, mod)
		if ok and vm and vm.setVisible then
			pcall(vm.setVisible, on)
		end
	end
end

-- perf v4 28.11: рывок открытия итогов. Клон бойца (Clone + sanitize, у живого персонажа — сотни частей и аксессуаров)
-- был в show() — три клона в одном кадре под шторками. prestage(entries) зовут, как только пришли итоги (до шторок):
-- клоны делаются по одному за кадр и ждут show(). Нет готового — show() клонирует сам, как раньше.
-- Studio-замер «до»: workspace.BA_PerfLegacy = true — prestage выключен.
local prestaged: { [string]: Model } = {}
local prestageToken = 0

local function preKey(entry: Entry): string
	return entry.key .. "#" .. tostring(entry.place)
end

local function takePrestaged(entry: Entry): Model?
	local k = preKey(entry)
	local m = prestaged[k]
	prestaged[k] = nil
	return m
end

function VictoryStage.prestage(entries: { Entry })
	if RunService:IsStudio() and Workspace:GetAttribute("BA_PerfLegacy") == true then
		return
	end
	prestageToken += 1
	local my = prestageToken
	for _, m in prestaged do
		m:Destroy()
	end
	table.clear(prestaged)
	task.spawn(function()
		for _, entry in entries do
			if prestageToken ~= my then
				return
			end
			if entry.place >= 1 and entry.place <= 3 then
				local src = findSource(entry)
				local rig = if src then cloneRig(src) else fallbackRig(entry)
				if rig and prestageToken == my then
					prestaged[preKey(entry)] = rig
				elseif rig then
					rig:Destroy()
				end
				task.wait() -- по одному бойцу за кадр
			end
		end
	end)
end

-- Показать подиум для итогов (entries — весь список, берутся места 1..3).
function VictoryStage.show(entries: { Entry })
	local tShow = os.clock()
	VictoryStage.hide()
	if player:GetAttribute("InLobby") == true then
		return
	end
	token += 1
	local my = token
	active = true
	local f = Instance.new("Folder")
	f.Name = "BA_VictoryStage"
	folder = f
	table.clear(spots)
	table.clear(heads)
	if not buildCustom(f) then
		buildDefault(f)
	end
	f.Parent = Workspace
	local cam = Workspace.CurrentCamera
	if cam then
		saved = { type = cam.CameraType, fov = cam.FieldOfView }
	end
	setViewmodel(false)
	RunService:BindToRenderStep(RENDER, Enum.RenderPriority.Camera.Value + 6, onRender)
	local tRigs = os.clock()
	for _, entry in entries do
		local place = entry.place
		if place >= 1 and place <= 3 then
			-- perf v4: боец уже склонирован в prestage() (пока закрывались шторки) — берём готового
			local rig = takePrestaged(entry)
			if not rig then
				local src = findSource(entry)
				rig = if src then cloneRig(src) else nil
			end
			if rig then
				placeRig(rig, place, my)
			else
				task.spawn(function()
					local r = fallbackRig(entry)
					if r then
						placeRig(r, place, my)
					end
				end)
			end
		end
	end
	for _, m in prestaged do
		m:Destroy() -- не пригодился (другой состав мест)
	end
	table.clear(prestaged)
	if RunService:IsStudio() then
		Workspace:SetAttribute("BA_PodiumShowMs", string.format("scene %.1f (light %.1f) / rigs %.1f / total %.1f", (tRigs - tShow) * 1000, lastLightMs, (os.clock() - tRigs) * 1000, (os.clock() - tShow) * 1000))
	end
end

function VictoryStage.hide()
	if not active and not folder then
		return
	end
	token += 1
	active = false
	RunService:UnbindFromRenderStep(RENDER)
	for _, tr in tracks do
		pcall(function()
			tr:Stop(0)
		end)
	end
	table.clear(tracks)
	table.clear(heads)
	table.clear(labelY)
	if folder then
		folder:Destroy()
		folder = nil
	end
	restoreLighting()
	camParams = nil
	task.delay(1, VictoryStage.prepare) -- следующий показ — снова из готового клона
	local cam = Workspace.CurrentCamera
	local s = saved
	if cam and s then
		cam.CameraType = s.type
		cam.FieldOfView = s.fov
	end
	saved = nil
	if player:GetAttribute("InLobby") ~= true then
		setViewmodel(true)
	end
end

-- Экранная точка (px вьюпорта, без отступа топбара) над бойцом места place: X/Z пьедестала, высота — над головой
-- в покое (пока боец грузится — типовая высота). nil — сцены нет / за кадром.
function VictoryStage.anchor(place: number): Vector2?
	local spot = spots[place]
	local cam = Workspace.CurrentCamera
	if not active or not spot or not cam then
		return nil
	end
	local y = labelY[place] or (spot.Position.Y + 6.4)
	local p, on = cam:WorldToViewportPoint(Vector3.new(spot.Position.X, y, spot.Position.Z))
	if not on then
		return nil
	end
	return Vector2.new(p.X, p.Y)
end

-- Боец на месте (модель загружена)
function VictoryStage.hasRig(place: number): boolean
	return heads[place] ~= nil
end

task.delay(3, VictoryStage.prepare)

return VictoryStage
