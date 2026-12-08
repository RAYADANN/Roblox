--!strict
-- Реальная 3D-модель ножа/скина в ViewportFrame (Daniil 22.11: карточки показывают настоящий нож, не картинку).
-- KnifeModel.clone(key) → модель разворачивается клинком по диагонали (остриё вверх-вправо) плашмя к камере,
-- камера медленно покачивается влево-вправо вокруг ножа.
-- Ленивое создание: модель клонируется, только когда рамка видна на экране; одновременно живых вьюпортов —
-- не больше MAX_ACTIVE (остальные показывают запасную 3D-иконку ножа, пока не освободится место).
-- Одна общая RenderStepped-подписка на все вьюпорты.
-- perf_ui_v1 24.11: ViewportFrame перерисовывается каждый кадр, если внутри что-то меняется (камера, детали).
-- Раньше камеры ВСЕХ вьюпортов двигались каждый кадр (Loadout: 15 перерисовок/кадр, рулетка ×3 — до 50).
-- Теперь два режима: «герой» (передан sway, drag или live = true — витрины, превью, reveal, HUD-слот) качается всегда;
-- «плитка» (карточки сеток и ленты) стоит статичным кадром и качается только под курсором (плавный вход/выход
-- огибающей), анимация деталей скина (KnifeSkinAnim) у неё тоже на паузе, пока плитка стоит.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local React = require(ReplicatedStorage:WaitForChild("Packages").React)

local Tokens = require(script.Parent.Tokens)
local ViewportHold = require(script.Parent.ViewportHold)
local Probe = require(script.Parent.PerfProbe)
local e = React.createElement

local MAX_ACTIVE = 36 -- этап 3: сетка Loadout (до 16 видимых) + категории + превью; этап 5: магазин, рулетка ×3 (до 27 плиток)
local FOV = 30
local TILT_DEG = 35 -- наклон клинка на экране (остриё вверх-вправо)
local VIS_CHECK = 0.25
-- ui-fix3 23.11 (плавность): клон + подбор ракурса (12×PivotTo + GetBoundingBox) дорогие. Раньше при открытии окна
-- все 16+ моделей создавались в одном кадре (рывок), а при прокрутке за край модель уничтожалась и при возврате
-- создавалась заново. Теперь: не больше ACTIVATE_PER_FRAME новых моделей за кадр, ушедшая за край модель паркуется
-- в кэш (Parent = nil) и при возврате берётся оттуда без пересчёта.
local ACTIVATE_PER_FRAME = 2
local CACHE_MAX = 48
-- perf v2 24.11 (лента рулетки): плитки с пропом pin получают модель сразу после монтирования, пока кейс трясётся
-- (1,2 с), в порядке pin (сначала те, что въедут первыми), с бюджетом времени на кадр; за край ленты модель
-- не отдают. Модель берётся клоном «эталона» — уже развёрнутой и кадрированной копии (frameModel один раз на скин).
local PIN_BUDGET = 0.0025 -- с на кадр на прогрев плиток
local TRASH_PER_FRAME = 12 -- уничтожение моделей закрытой ленты — порциями, без рывка на закрытии

export type Props = {
	knife: string, -- ключ KnifeModel: "Kunai" или "Kunai@Grave"
	size: UDim2?,
	position: UDim2?,
	anchorPoint: Vector2?,
	zIndex: number?,
	sway: number?, -- амплитуда покачивания, град (по умолчанию 22)
	speed: number?, -- период покачивания, с (по умолчанию 4,5)
	tilt: number?, -- наклон клинка, град
	zoom: number?, -- >1 — крупнее
	fit: boolean?, -- кадр по bounding box с учётом пропорций рамки (нож на всю ширину широкой рамки), UI v4 fix
	transparency: any?, -- число или binding (ImageTransparency вьюпорта)
	fallback: string?, -- картинка, пока модели нет
	layoutOrder: number?,
	-- этап 3 (Loadout): поворот мышью/пальцем — изменяемая таблица { yaw = град }, прибавляется к покачиванию
	drag: { yaw: number, inspectT0: number? }?,
	live: boolean?, -- perf_ui_v1: качать всегда (герой), даже без sway/drag
	noHover: boolean?, -- perf_ui_v1: плитка не качается и под курсором (лента рулетки)
	pin: number?, -- perf v2: прогрев (порядок — по возрастанию) и модель не отдаётся за краем (лента рулетки)
}

type Entry = {
	vp: ViewportFrame,
	cam: Camera,
	center: Vector3,
	dist: number,
	amp: number,
	period: number,
	phase: number,
	model: Model?,
	key: string,
	tilt: number,
	zoom: number,
	fit: boolean,
	halfX: number,
	halfY: number,
	depth: number,
	setReady: (boolean) -> (),
	drag: { yaw: number, inspectT0: number? }?,
	live: boolean, -- perf_ui_v1: герой — качается всегда
	noHover: boolean,
	env: number, -- огибающая покачивания плитки 0..1 (наведение)
	envT0: number, -- начало покачивания плитки (фаза с нуля — вход без скачка)
	atRest: boolean, -- камера плитки уже стоит в покое (кадр не трогаем)
	restSize: Vector2, -- размер рамки, под который поставлен кадр покоя
	pin: number?,
}

local entries: { [Entry]: boolean } = {}
local activeCount = 0
local stepConn: RBXScriptConnection? = nil
local checkAcc = 0
type Cached = { model: Model, center: Vector3, halfX: number, halfY: number, depth: number, dist: number }
local cache: { [string]: { Cached } } = {}
local cacheCount = 0
local pending: { [Entry]: boolean } = {}
type Proto = { model: Model, center: Vector3, halfX: number, halfY: number, depth: number, dist: number }
local protos: { [string]: Proto } = {}
local pinQueue: { Entry } = {}
local pinDirty = false
local trash: { Model } = {}

-- Studio-замер «до/после» v2: workspace.BA_PerfLegacy = true (до v1) или "v2" (после v1, без правок v2)
local function legacyV2(): boolean
	if not RunService:IsStudio() then
		return false
	end
	local v = Workspace:GetAttribute("BA_PerfLegacy")
	return v == true or v == "v2"
end

local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local STILL_ATTR = "BA_Still" -- KnifeSkinAnim: деталь скина в стоящей плитке не анимируется
local ENV_RATE = 7 -- скорость огибающей наведения, 1/с (~0,15 с на вход/выход)

-- Курсор над рамкой. GetMouseLocation — от верха экрана, AbsolutePosition — от низа полосы Roblox при любом
-- IgnoreGuiInset (у такой ScreenGui верх экрана = −inset), поэтому inset вычитаем всегда (bugfix_v1 24.11).
local function hovered(vp: ViewportFrame, mouse: Vector2, inset: Vector2): boolean
	local m = mouse - inset
	local p, s = vp.AbsolutePosition, vp.AbsoluteSize
	return m.X >= p.X and m.Y >= p.Y and m.X <= p.X + s.X and m.Y <= p.Y + s.Y
end

-- perf v4 28.11: плитки сеток (не live) берут упрощённую модель (KnifeModel LOD ~2,5k tris вместо 5–9k), герои
-- (большое превью, reveal, HUD) — полную. Studio-замер «до»: workspace.BA_PerfLegacy = true — полная везде.
local function useLod(entry: Entry): boolean
	if entry.live then
		return false
	end
	return not (RunService:IsStudio() and Workspace:GetAttribute("BA_PerfLegacy") == true)
end

local function cacheKey(entry: Entry): string
	return entry.key .. "|" .. entry.tilt .. "|" .. entry.zoom .. (if useLod(entry) then "|L" else "")
end

-- F-inspect (Loadout): полный оборот за 1,1 с, считается здесь же в кадре отрисовки (раньше task.wait-цикл → рывки)
local TweenService = game:GetService("TweenService")
local function dragYaw(d: { yaw: number, inspectT0: number? }): number
	local y = d.yaw
	local t0 = d.inspectT0
	if t0 then
		local a = (os.clock() - t0) / 1.1
		if a >= 1 then
			d.inspectT0 = nil
		else
			y += 360 * TweenService:GetValue(math.max(a, 0), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		end
	end
	return y
end

local KnifeModel: any = nil
local function knifeModel(): any
	if KnifeModel == nil then
		local ok, mod = pcall(function()
			return require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("combat"):WaitForChild("KnifeModel")) :: any
		end)
		KnifeModel = if ok then mod else false
	end
	return if KnifeModel then KnifeModel else nil
end

local function onScreen(vp: ViewportFrame): boolean
	if not vp.Parent or vp.AbsoluteSize.X < 4 or vp.AbsoluteSize.Y < 4 then
		return false
	end
	local gui = vp:FindFirstAncestorWhichIsA("LayerCollector")
	if not gui or (gui:IsA("ScreenGui") and not gui.Enabled) then
		return false
	end
	-- видимость по цепочке предков
	local p, s = vp.AbsolutePosition, vp.AbsoluteSize
	local node: Instance? = vp
	while node and node ~= gui do
		if node:IsA("GuiObject") then
			if not node.Visible then
				return false
			end
			-- этап 5: вне области прокрутки/обрезки (ScrollingFrame магазина, лента рулетки) — не создаём модель
			if node ~= vp and node.ClipsDescendants then
				local cp, cs = node.AbsolutePosition, node.AbsoluteSize
				-- review 22.11: запас по X — треть ширины обрезки (лента рулетки едет ~3000 px/с, при запасе 40 px
				-- плитки въезжали пустыми), по Y — 60 px
				local mx = math.max(40, cs.X * 0.33)
				if p.X + s.X < cp.X - mx or p.X > cp.X + cs.X + mx or p.Y + s.Y < cp.Y - 60 or p.Y > cp.Y + cs.Y + 60 then
					return false
				end
			end
		end
		node = node.Parent
	end
	local cam = Workspace.CurrentCamera
	local vs = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
	return p.X + s.X > 0 and p.Y + s.Y > -60 and p.X < vs.X and p.Y < vs.Y + 60
end

-- Разворот модели: клинок (Grip→Tip) по диагонали в плоскости экрана, крен — максимальная площадь проекции.
local function frameModel(entry: Entry, model: Model)
	local grip = model:FindFirstChild("Grip", true)
	local tip = model:FindFirstChild("Tip", true)
	local dir: Vector3
	if grip and tip and grip:IsA("Attachment") and tip:IsA("Attachment") and (tip.WorldPosition - grip.WorldPosition).Magnitude > 1e-3 then
		dir = (tip.WorldPosition - grip.WorldPosition).Unit
	else
		dir = model:GetPivot().LookVector
	end
	local a = math.rad(entry.tilt)
	local target = Vector3.new(math.cos(a), math.sin(a), 0)
	local base = CFrame.fromRotationBetweenVectors(dir, target)
	local pivot0 = model:GetPivot()
	local bestArea, bestCf, bestMin, bestMax = -1, nil :: CFrame?, Vector2.zero, Vector2.zero
	for i = 0, 11 do
		local roll = CFrame.fromAxisAngle(target, math.rad(i * 15))
		local rot = roll * base * (pivot0 - pivot0.Position)
		model:PivotTo(rot)
		local bcf, bsize = model:GetBoundingBox()
		local minV, maxV = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
		for _, sx in { -0.5, 0.5 } do
			for _, sy in { -0.5, 0.5 } do
				for _, sz in { -0.5, 0.5 } do
					local w = bcf:PointToWorldSpace(bsize * Vector3.new(sx, sy, sz))
					minV = Vector2.new(math.min(minV.X, w.X), math.min(minV.Y, w.Y))
					maxV = Vector2.new(math.max(maxV.X, w.X), math.max(maxV.Y, w.Y))
				end
			end
		end
		local area = (maxV.X - minV.X) * (maxV.Y - minV.Y)
		if area > bestArea then
			bestArea, bestCf, bestMin, bestMax = area, rot, minV, maxV
		end
	end
	model:PivotTo(bestCf :: CFrame)
	local c2 = (bestMin + bestMax) / 2
	local _, bsize = model:GetBoundingBox()
	entry.center = Vector3.new(c2.X, c2.Y, 0)
	entry.halfX = (bestMax.X - bestMin.X) / 2
	entry.halfY = (bestMax.Y - bestMin.Y) / 2
	entry.depth = bsize.Magnitude
	local half = math.max(bestMax.X - bestMin.X, bestMax.Y - bestMin.Y) / 2
	entry.dist = half / math.tan(math.rad(FOV / 2)) * 1.08 / entry.zoom + bsize.Magnitude * 0.25
end

-- perf_case 30.11: фоновый прогрев «эталонов» (protos) — клон + подбор ракурса заранее, порциями по WARM_BUDGET
-- на кадр (Heartbeat). Плитки ленты и reveal потом только клонируют готовый эталон. front = вперёд очереди
-- (выигрыш открытого кейса — нужен через ~6 с на reveal).
local WARM_BUDGET = 0.002
type Warm = { key: string, live: boolean, zoom: number, tilt: number }
local warmQ: { Warm } = {}
local warmConn: RBXScriptConnection? = nil

local function warmOne(w: Warm)
	local fake: any = { key = w.key, tilt = w.tilt, zoom = w.zoom, live = w.live }
	local k = cacheKey(fake)
	if protos[k] then
		return
	end
	local KM = knifeModel()
	if not KM then
		return
	end
	local t0 = os.clock()
	local ok, m = pcall(KM.clone, w.key, nil, useLod(fake))
	if not ok or not m then
		return
	end
	frameModel(fake, m)
	protos[k] = { model = m, center = fake.center, halfX = fake.halfX, halfY = fake.halfY, depth = fake.depth, dist = fake.dist }
	Probe.add("warm.proto", os.clock() - t0)
end

local function prewarm(keys: { string }, opts: { live: boolean?, zoom: number?, tilt: number?, front: boolean? }?)
	if legacyV2() or (RunService:IsStudio() and Workspace:GetAttribute("BA_PerfLegacy") == "case") then
		return
	end
	local o = opts or {}
	for _, key in keys do
		local w: Warm = { key = key, live = o.live == true, zoom = o.zoom or 1, tilt = o.tilt or TILT_DEG }
		if o.front then
			table.insert(warmQ, w) -- берётся с конца — первым
		else
			table.insert(warmQ, 1, w)
		end
	end
	if not warmConn and #warmQ > 0 then
		warmConn = RunService.Heartbeat:Connect(function()
			local t0 = os.clock()
			repeat
				local w = table.remove(warmQ)
				if w then
					warmOne(w)
				end
			until #warmQ == 0 or os.clock() - t0 >= WARM_BUDGET
			if #warmQ == 0 and warmConn then
				warmConn:Disconnect()
				warmConn = nil
			end
		end)
	end
end
ViewportHold.prewarm = prewarm

local function activate(entry: Entry)
	-- bugfix_v1 24.11: вьюпорт уже снесён (окно магазина закрылось раньше, чем дошла очередь) — некуда ставить модель
	if not entry.vp or entry.vp.Parent == nil then
		return
	end
	local list = cache[cacheKey(entry)]
	-- bugfix_v1 24.11: модель из кэша могла быть уничтожена (вьюпорт снесён вместе с ней) — «Parent property locked».
	-- Такие записи выбрасываем и берём следующую / строим заново.
	while list and #list > 0 do
		local c = table.remove(list) :: Cached
		cacheCount -= 1
		if not pcall(function()
			c.model.Parent = entry.vp
		end) then
			continue
		end
		entry.center, entry.halfX, entry.halfY, entry.depth, entry.dist = c.center, c.halfX, c.halfY, c.depth, c.dist
		entry.model = c.model
		entry.atRest = false
		c.model:SetAttribute(STILL_ATTR, not entry.live)
		if not entry.pin then
			activeCount += 1
		end
		entry.setReady(true)
		return
	end
	local useProto = not legacyV2()
	local pr = if useProto then protos[cacheKey(entry)] else nil
	local model: Model
	local ta = os.clock()
	if pr then
		model = pr.model:Clone()
		entry.center, entry.halfX, entry.halfY, entry.depth, entry.dist = pr.center, pr.halfX, pr.halfY, pr.depth, pr.dist
	else
		local KM = knifeModel()
		if not KM then
			return
		end
		local ok, m = pcall(KM.clone, entry.key, nil, useLod(entry))
		if not ok or not m then
			return
		end
		model = m
		frameModel(entry, model)
		if useProto then
			protos[cacheKey(entry)] = { model = model:Clone(), center = entry.center, halfX = entry.halfX, halfY = entry.halfY, depth = entry.depth, dist = entry.dist }
		end
	end
	Probe.add(if pr then "vp.protoClone" else "vp.cloneFrame", os.clock() - ta)
	model:SetAttribute(STILL_ATTR, not entry.live)
	local tp = os.clock()
	model.Parent = entry.vp
	Probe.add("vp.parent", os.clock() - tp)
	entry.model = model
	entry.atRest = false
	if not entry.pin then
		activeCount += 1
	end
	entry.setReady(true)
end

local function deactivate(entry: Entry)
	pending[entry] = nil
	if entry.model then
		local m = entry.model
		entry.model = nil
		if not entry.pin then
			activeCount -= 1
		end
		entry.setReady(false)
		if entry.pin and not entries[entry] then
			-- закрытая лента: модели уходят из вьюпортов вместе с ней, уничтожаем порциями в следующих кадрах
			m.Parent = nil
			table.insert(trash, m)
		elseif cacheCount < CACHE_MAX and not (RunService:IsStudio() and Workspace:GetAttribute("BA_VPLegacy") == true)
			and pcall(function()
				m.Parent = nil -- bugfix_v1: уже уничтоженную модель (Parent locked) в кэш не кладём
			end)
		then
			local k = cacheKey(entry)
			cache[k] = cache[k] or {}
			table.insert(cache[k], { model = m, center = entry.center, halfX = entry.halfX, halfY = entry.halfY, depth = entry.depth, dist = entry.dist })
			cacheCount += 1
		else
			m:Destroy()
		end
	end
end

local stepInner: (number) -> ()
local function step(dt: number)
	local t0 = os.clock()
	stepInner(dt)
	Probe.add("vp.step", os.clock() - t0)
end
stepInner = function(dt: number)
	local t = os.clock()
	checkAcc += dt
	local doCheck = checkAcc >= VIS_CHECK
	if doCheck then
		checkAcc = 0
		-- review 22.11: счётчик пересчитывается по факту (живые модели), чтобы утечка не блокировала новые вьюпорты
		local n = 0
		for en in entries do
			if en.model then
				if en.model.Parent == nil then
					en.model = nil
					en.setReady(false)
				elseif not en.pin then
					n += 1
				end
			end
		end
		activeCount = n
		if RunService:IsStudio() then
			Workspace:SetAttribute("BA_KnifeVP", string.format("%d/%d", n, (function()
				local c = 0
				for _ in entries do
					c += 1
				end
				return c
			end)()))
		end
	end
	-- perf v2: прогрев плиток ленты по порядку, с бюджетом времени
	if #pinQueue > 0 then
		if pinDirty then
			pinDirty = false
			table.sort(pinQueue, function(a: Entry, b: Entry): boolean
				return (a.pin :: number) > (b.pin :: number) -- с конца берём наименьший pin
			end)
		end
		local t0 = os.clock()
		local made = 0
		while #pinQueue > 0 and (made == 0 or os.clock() - t0 < PIN_BUDGET) do
			local en = table.remove(pinQueue) :: Entry
			if entries[en] and not en.model then
				activate(en)
				made += 1
			end
		end
	end
	if #trash > 0 then
		for _ = 1, math.min(TRASH_PER_FRAME, #trash) do
			local m = table.remove(trash) :: Model
			m:Destroy()
		end
	end
	-- новые модели — не больше ACTIVATE_PER_FRAME за кадр (сначала из кэша — они бесплатные)
	local budget = ACTIVATE_PER_FRAME
	-- Studio-замер «до/после»: workspace.BA_VPLegacy = true — старое поведение (всё в одном кадре, без кэша)
	local legacy = RunService:IsStudio() and Workspace:GetAttribute("BA_VPLegacy") == true
	if legacy then
		budget = math.huge
	end
	for entry in pending do
		if activeCount >= MAX_ACTIVE then
			break
		end
		pending[entry] = nil
		if not entry.model and entries[entry] then
			local fromCache = cache[cacheKey(entry)] ~= nil and #cache[cacheKey(entry)] > 0
			if fromCache or budget > 0 then
				activate(entry)
				if not fromCache then
					budget -= 1
				end
			else
				pending[entry] = true
				break
			end
		end
	end
	local mouse: Vector2? = nil
	local inset: Vector2? = nil
	-- Studio-замер «до/после»: workspace.BA_VPAllLive = true — все плитки качаются всегда (старое поведение)
	local legacyAll = RunService:IsStudio()
		and (Workspace:GetAttribute("BA_VPAllLive") == true or Workspace:GetAttribute("BA_PerfLegacy") == true)
	for entry in entries do
		if doCheck and not entry.pin then
			local vis = onScreen(entry.vp)
			if vis and not entry.model then
				pending[entry] = true
			elseif not vis then
				-- perf v2: окно спрятано под затемнением открытия кейса — модель держим (вернётся без запасной иконки)
				if entry.model and not ViewportHold.hold then
					deactivate(entry)
				end
				pending[entry] = nil
			end
		end
		local model = entry.model
		if model then
			local ang: number
			if entry.live then
				ang = math.rad(entry.amp) * math.sin((t / entry.period + entry.phase) * math.pi * 2)
				if entry.drag then
					ang += math.rad(dragYaw(entry.drag :: any))
				end
			else
				-- плитка: покой, пока курсор не над ней; огибающая плавно вводит/выводит покачивание
				if mouse == nil then
					mouse = UserInputService:GetMouseLocation()
					inset = GuiService:GetGuiInset()
				end
				local target = if not legacyAll and not entry.noHover and hovered(entry.vp, mouse :: Vector2, inset :: Vector2)
					then 1
					else 0
				if legacyAll then
					target = 1
				end
				local env = entry.env
				if env == 0 and target == 1 then
					entry.envT0 = t
					model:SetAttribute(STILL_ATTR, false)
				end
				env += (target - env) * math.min(1, dt * ENV_RATE)
				if target == 0 and env < 0.01 then
					env = 0
				end
				entry.env = env
				if env == 0 then
					local sz = entry.vp.AbsoluteSize
					if entry.atRest and sz == entry.restSize then
						continue -- кадр не меняется — вьюпорт не перерисовывается
					end
					if not entry.atRest then
						model:SetAttribute(STILL_ATTR, true)
					end
					entry.atRest = true
					entry.restSize = sz
				else
					entry.atRest = false
				end
				local ph = if legacyAll then entry.phase else 0
				ang = env * math.rad(entry.amp) * math.sin(((t - entry.envT0) / entry.period + ph) * math.pi * 2)
			end
			local c = entry.center
			if entry.fit then
				-- вписать по ширине И высоте рамки: FOV вертикальный, по горизонтали он шире в aspect раз
				local sz = entry.vp.AbsoluteSize
				local aspect = if sz.Y > 1 then sz.X / sz.Y else 1
				local t = math.tan(math.rad(FOV / 2))
				local half = math.max(entry.halfY, entry.halfX / aspect)
				-- loadfix 22.11: запас 1,08 + глубина ×0,1 — нож крупнее, но при покачивании ±22° кончик не выходит за кадр
				entry.dist = half / t * 1.08 / entry.zoom + entry.depth * 0.1
			end
			entry.cam.CFrame = CFrame.new(c) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, entry.dist)
		end
	end
end

local function register(entry: Entry)
	entries[entry] = true
	if entry.pin then
		table.insert(pinQueue, entry)
		pinDirty = true
	end
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(step)
	end
	checkAcc = VIS_CHECK -- проверить на ближайшем кадре
end

local function unregister(entry: Entry)
	entries[entry] = nil
	deactivate(entry)
	if next(entries) == nil and stepConn then
		stepConn:Disconnect()
		stepConn = nil
		for _, m in trash do
			m:Destroy()
		end
		table.clear(trash)
		table.clear(pinQueue)
	end
end

local function KnifeViewport(props: Props)
	local vpRef = React.useRef(nil :: ViewportFrame?)
	local camRef = React.useRef(nil :: Camera?)
	-- perf_ui_v1: запасная картинка прячется напрямую (раньше useState → ререндер на каждую активацию/парковку модели:
	-- при прокрутке ленты рулетки — десятки React-обновлений в секунду)
	local fbRef = React.useRef(nil :: ImageLabel?)
	local function setReady(on: boolean)
		local fb = fbRef.current
		if fb then
			fb.Visible = not on
		end
	end

	React.useEffect(function()
		local vp = vpRef.current
		if not vp then
			return nil
		end
		local cam = Instance.new("Camera")
		cam.FieldOfView = FOV
		cam.Parent = vp
		vp.CurrentCamera = cam
		camRef.current = cam
		local entry: Entry = {
			vp = vp,
			cam = cam,
			center = Vector3.zero,
			dist = 10,
			amp = props.sway or 22,
			period = props.speed or 4.5,
			phase = math.random(),
			model = nil,
			key = props.knife,
			tilt = props.tilt or TILT_DEG,
			zoom = props.zoom or 1,
			fit = props.fit == true,
			halfX = 1,
			halfY = 1,
			depth = 1,
			setReady = setReady,
			drag = props.drag,
			live = props.live == true or props.sway ~= nil or props.drag ~= nil,
			noHover = props.noHover == true,
			env = 0,
			envT0 = 0,
			atRest = false,
			restSize = Vector2.zero,
			pin = if legacyV2() then nil else props.pin,
		}
		register(entry)
		return function()
			unregister(entry)
			cam:Destroy()
		end
	end, { props.knife, props.tilt, props.zoom, props.fit, props.pin } :: { any })

	return e("Frame", {
		Name = "Knife3D",
		Size = props.size or UDim2.fromScale(1, 1),
		Position = props.position,
		AnchorPoint = props.anchorPoint,
		BackgroundTransparency = 1,
		ZIndex = props.zIndex,
		LayoutOrder = props.layoutOrder,
	}, {
		Fallback = e("ImageLabel", {
				ref = fbRef,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.8, 0.8),
				BackgroundTransparency = 1,
				Image = props.fallback or Tokens.Icon.knife,
				ImageTransparency = props.transparency or 0,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = props.zIndex,
			}),
		VP = e("ViewportFrame", {
			ref = vpRef,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(170, 170, 180),
			LightColor = Color3.fromRGB(255, 250, 240),
			LightDirection = Vector3.new(-0.6, -1, -0.8),
			ImageTransparency = props.transparency or 0,
			ZIndex = props.zIndex,
		}),
	})
end

return KnifeViewport
