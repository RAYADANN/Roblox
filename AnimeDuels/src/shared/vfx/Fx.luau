--!strict
-- Fx-API (contracts §5). Владелец — vfx.
-- Fx ТОЛЬКО проигрывает шаблоны, собранные руками в Studio: ReplicatedStorage.Assets.Vfx.<EffectId>.
-- Код боя зовёт эти функции и никогда не создаёт эффекты сам (GDD §10).
--
-- Формат шаблона (правится в Studio, без кода):
--   Model <EffectId>, PrimaryPart = Root (невидимый якорь). Вперёд эффекта = LookVector (-Z) Root.
--   Атрибуты модели: Lifetime (с), Priority ("Low"|"Medium"|"High"|"Critical").
--   ParticleEmitter (Enabled=false): EmitCount, EmitDelay?, MinTier?, Loop? (true = включается на время LoopTime).
--   PointLight (Enabled=false): LightTime, LightDelay?  — вспышка, гаснет по кривой.
--   Beam (Enabled=false): Delay?, Hold?, Fade  — появляется и растворяется; WidthEnd? — множитель ширины к концу.
--   Part с атрибутом Shape=true (формы: сферы, диски, полосы): StartTransparency, StartScale?, EndScale?,
--     Time, Delay?, Spin? (град/с вокруг своей оси Y), Travel? (летит от Root к Attachment "B" со скоростью TravelSpeed).
--   Trail (Enabled=false): включается на TrailTime (или пока жив носитель).
--   Highlight (Enabled=false): на цель (Kill), FillTransparency тянется к 1 за HighlightTime.
--   Attachment "B" — конечная точка (трассер, рикошет, рывок): Fx ставит её в мировую точку.
-- Бюджеты — QualityLogic (Low/Medium/High/Ultra), пул клонов на каждый эффект, один Heartbeat на все анимации.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local QualityLogic = require(script.Parent.QualityLogic)
local Types = require(script.Parent.Types)

type Budget = QualityLogic.QualityBudget
type Opts = {
	to: Vector3?, -- мировая точка для Attachment "B"
	scale: number?, -- множитель количества частиц
	loopTime: number?, -- для Loop-эмиттеров
	lifetime: number?,
	follow: BasePart?, -- эффект едет за частью (ауры, вихрь под ногами)
	followOffset: CFrame?,
	force: boolean?, -- игнорировать дистанцию/лимит (свои эффекты)
}

local Fx = {}

local IS_RUNNING = RunService:IsRunning()
local IS_SERVER = IS_RUNNING and RunService:IsServer()

-- ───────────────────────── бюджет ─────────────────────────
local fpsEma = 60
local fpsConn: RBXScriptConnection? = nil
local cachedBudget: Budget? = nil
local budgetAt = -math.huge
local tierOverride: Types.QualityTier? = nil

local function startFpsProbe()
	if fpsConn or not IS_RUNNING then
		return
	end
	local acc, frames = 0, 0
	fpsConn = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		frames += 1
		if acc >= 0.5 then
			fpsEma = fpsEma * 0.7 + (frames / acc) * 0.3
			acc, frames = 0, 0
		end
	end)
end

local function savedQuality(): number
	local ok, v = pcall(function()
		return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value
	end)
	return if ok and typeof(v) == "number" then v else 0
end

local function budget(): Budget
	local now = os.clock()
	if cachedBudget and now - budgetAt < 2 then
		return cachedBudget
	end
	startFpsProbe()
	local b: Budget
	if tierOverride then
		b = QualityLogic.applyThermal(QualityLogic.budgetFor(tierOverride), fpsEma)
	elseif not IS_RUNNING then
		b = QualityLogic.budgetFor("High") -- стенд в режиме редактирования
	else
		b = QualityLogic.resolveBudget({
			touchEnabled = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,
			savedQualityLevel = savedQuality(),
			averageFps = fpsEma,
			reduceMotion = false,
		})
	end
	cachedBudget = b
	budgetAt = now
	return b
end

--- Принудительный тир (настройки графики / стенд). nil = авто.
function Fx.SetTier(tier: Types.QualityTier?)
	tierOverride = tier
	cachedBudget = nil
end

function Fx.GetBudget(): Budget
	return budget()
end

-- ───────────────────────── шаблоны и пул ─────────────────────────
local warned: { [string]: boolean } = {}

local function templates(): Instance?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	return assets and assets:FindFirstChild("Vfx")
end

local function template(id: string): Model?
	local folder = templates()
	local t = folder and folder:FindFirstChild(id)
	if t and t:IsA("Model") then
		return t
	end
	if not warned[id] then
		warned[id] = true
		warn(`[Fx] нет шаблона ReplicatedStorage.Assets.Vfx.{id}`)
	end
	return nil
end

local runtimeFolder: Folder? = nil
local function runtime(): Folder
	local f = runtimeFolder
	if f and f.Parent then
		return f
	end
	local existing = Workspace:FindFirstChild("FxRuntime")
	if existing and existing:IsA("Folder") then
		runtimeFolder = existing
		return existing
	end
	local nf = Instance.new("Folder")
	nf.Name = "FxRuntime"
	nf.Archivable = false
	nf.Parent = Workspace
	runtimeFolder = nf
	return nf
end

-- Пул: InstancePool из starter (клиент), иначе — простой список.
type Pool = { take: (Pool) -> Instance, give: (Pool, Instance) -> () }
local pools: { [string]: Pool } = {}
local InstancePoolMod: any = nil
local triedPoolMod = false

local function loadInstancePool(): any
	if triedPoolMod then
		return InstancePoolMod
	end
	triedPoolMod = true
	local lp = Players.LocalPlayer
	local ps = lp and lp:FindFirstChild("PlayerScripts")
	local client = ps and ps:FindFirstChild("client")
	local vfx = client and client:FindFirstChild("vfx")
	local mod = vfx and vfx:FindFirstChild("InstancePool")
	if mod and mod:IsA("ModuleScript") then
		local ok, res = pcall(require, mod)
		if ok then
			InstancePoolMod = res
		end
	end
	return InstancePoolMod
end

local function poolFor(id: string, tpl: Model): Pool
	local p = pools[id]
	if p then
		return p
	end
	local IP = loadInstancePool()
	if IP then
		p = IP.new({ name = id, factory = function()
			return tpl:Clone()
		end, maxSize = 8 }) :: any
	else
		local free: { Instance } = {}
		p = {
			take = function(_self: Pool): Instance
				local n = #free
				if n > 0 then
					local i = free[n]
					free[n] = nil
					return i
				end
				local c = tpl:Clone()
				c.Name = id
				return c
			end,
			give = function(_self: Pool, inst: Instance)
				inst.Parent = nil
				if #free < 8 then
					table.insert(free, inst)
				else
					inst:Destroy()
				end
			end,
		} :: any
	end
	pools[id] = p :: any
	return p :: any
end

-- ───────────────────────── аниматор (один Heartbeat) ─────────────────────────
type Anim = { t0: number, delay: number, dur: number, step: (number) -> (), done: (() -> ())? }
local anims: { Anim } = {}
local animConn: RBXScriptConnection? = nil

local function outQuint(a: number): number
	return 1 - (1 - a) ^ 5
end
local function outCubic(a: number): number
	return 1 - (1 - a) ^ 3
end

local paused = false
local lastTick = os.clock()

local function tick()
	local now = os.clock()
	local dt = now - lastTick
	lastTick = now
	if paused then
		for _, a in anims do
			a.t0 += dt
		end
		return
	end
	local i = 1
	while i <= #anims do
		local a = anims[i]
		local t = now - a.t0 - a.delay
		if t >= 0 then
			local alpha = if a.dur <= 0 then 1 else math.clamp(t / a.dur, 0, 1)
			a.step(alpha)
			if alpha >= 1 then
				if a.done then
					a.done()
				end
				anims[i] = anims[#anims]
				anims[#anims] = nil
				continue
			end
		end
		i += 1
	end
	if #anims == 0 and animConn then
		animConn:Disconnect()
		animConn = nil
	end
end

local function animate(delay: number, dur: number, step: (number) -> (), done: (() -> ())?)
	table.insert(anims, { t0 = os.clock(), delay = delay, dur = dur, step = step, done = done })
	if animConn == nil then
		lastTick = os.clock()
		animConn = RunService.Heartbeat:Connect(tick)
	end
end

-- ───────────────────────── план клона ─────────────────────────
type ShapeBase = { size: Vector3, cf: CFrame, transparency: number }
type Plan = {
	emitters: { ParticleEmitter },
	lights: { [PointLight]: number },
	beams: { [Beam]: { t: NumberSequence, w0: number, w1: number } },
	shapes: { [BasePart]: ShapeBase },
	trails: { Trail },
	highlights: { Highlight },
	b: Attachment?,
}
local plans: { [Instance]: Plan } = setmetatable({}, { __mode = "k" }) :: any

local function planOf(inst: Model): Plan
	local p = plans[inst]
	if p then
		return p
	end
	local root = inst.PrimaryPart
	local plan: Plan = { emitters = {}, lights = {}, beams = {}, shapes = {}, trails = {}, highlights = {}, b = nil }
	for _, d in inst:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			table.insert(plan.emitters, d)
		elseif d:IsA("PointLight") then
			plan.lights[d] = d.Brightness
		elseif d:IsA("Beam") then
			plan.beams[d] = { t = d.Transparency, w0 = d.Width0, w1 = d.Width1 }
		elseif d:IsA("BasePart") and d:GetAttribute("Shape") then
			local rel = if root then root.CFrame:ToObjectSpace(d.CFrame) else CFrame.identity
			plan.shapes[d] = {
				size = d.Size,
				cf = rel,
				transparency = (d:GetAttribute("StartTransparency") :: number?) or 0,
			}
			d.Transparency = 1
		elseif d:IsA("Trail") then
			table.insert(plan.trails, d)
		elseif d:IsA("Highlight") then
			table.insert(plan.highlights, d)
		elseif d:IsA("Attachment") and d.Name == "B" and plan.b == nil then
			plan.b = d
		end
	end
	plans[inst] = plan
	return plan
end

local function fadeSeq(base: NumberSequence, a: number): NumberSequence
	local kps = {}
	for _, k in base.Keypoints do
		table.insert(kps, NumberSequenceKeypoint.new(k.Time, k.Value + (1 - k.Value) * a, k.Envelope))
	end
	return NumberSequence.new(kps)
end

local function tierAllows(minTier: any, b: Budget): boolean
	if typeof(minTier) ~= "string" then
		return true
	end
	return QualityLogic.allowsMinTier(minTier :: any, b)
end

-- ───────────────────────── ядро: проиграть шаблон ─────────────────────────
local active = 0

local function camDistance(pos: Vector3): number
	local cam = Workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - pos).Magnitude else 0
end

--- Проиграть любой шаблон по id в cframe. Возвращает клон (или nil, если бюджет не пустил).
function Fx.Play(id: string, cf: CFrame, opts: Opts?): Model?
	if IS_SERVER then
		return nil -- VFX только на клиенте
	end
	local o: Opts = opts or {}
	local tpl = template(id)
	if tpl == nil then
		return nil
	end
	local b = budget()
	local priority = (tpl:GetAttribute("Priority") :: any) or "Medium"
	local rank = Types.PRIORITY_RANK[priority :: Types.FxPriority] or 2
	local dist = camDistance(cf.Position)
	if not o.force then
		if rank < 4 and dist > b.maxDistance then
			return nil
		end
		if not QualityLogic.allowsPriority(priority, b) then
			return nil
		end
		if active >= b.maxConcurrent and rank < 3 then
			return nil
		end
	end
	local distScale = if o.force then 1 else QualityLogic.distanceScale(dist, b.maxDistance)
	local scale = (o.scale or 1) * distScale

	local pool = poolFor(id, tpl)
	local inst = pool:take() :: Model
	local plan = planOf(inst)
	local root = inst.PrimaryPart :: BasePart
	inst:PivotTo(cf)
	if plan.b and o.to then
		plan.b.WorldPosition = o.to
	end
	inst.Parent = runtime()
	active += 1

	local lifetime = o.lifetime or (tpl:GetAttribute("Lifetime") :: number?) or 1
	local alive = true

	-- следование за частью (вихрь под ногами, аура)
	if o.follow then
		local target = o.follow
		local off = o.followOffset or CFrame.identity
		animate(0, lifetime, function()
			if alive and target.Parent then
				inst:PivotTo(CFrame.new((target.CFrame * off).Position) * cf.Rotation)
			end
		end)
	end

	-- частицы
	for _, e in plan.emitters do
		if not tierAllows(e:GetAttribute("MinTier"), b) then
			continue
		end
		local delay = (e:GetAttribute("EmitDelay") :: number?) or 0
		if e:GetAttribute("Loop") then
			if not b.enableLoops then
				continue
			end
			local loopTime = o.loopTime or (e:GetAttribute("LoopTime") :: number?) or lifetime
			task.delay(delay, function()
				if alive then
					e.Enabled = true
				end
			end)
			task.delay(delay + loopTime, function()
				e.Enabled = false
			end)
		else
			local n = (e:GetAttribute("EmitCount") :: number?) or 0
			local count = QualityLogic.scaleEmit(n, b, scale)
			if n > 0 and count < 1 and (e:GetAttribute("Essential") :: boolean?) then
				count = 1
			end
			if count > 0 then
				if delay <= 0 then
					e:Emit(count)
				else
					task.delay(delay, function()
						if alive then
							e:Emit(count)
						end
					end)
				end
			end
		end
	end

	-- свет
	if b.enableLights then
		for l, base in plan.lights do
			local delay = (l:GetAttribute("LightDelay") :: number?) or 0
			local t = (l:GetAttribute("LightTime") :: number?) or 0.2
			local peak = base * b.lightBrightnessScale
			animate(delay, t, function(a)
				l.Enabled = a < 1
				l.Brightness = peak * (1 - outCubic(a))
			end)
		end
	end

	-- лучи
	for beam, base in plan.beams do
		if not b.enableBeams and not beam:GetAttribute("Essential") then
			continue
		end
		local delay = (beam:GetAttribute("Delay") :: number?) or 0
		local hold = (beam:GetAttribute("Hold") :: number?) or 0
		local fade = (beam:GetAttribute("Fade") :: number?) or 0.2
		local wEnd = (beam:GetAttribute("WidthEnd") :: number?) or 1
		beam.Transparency = base.t
		beam.Width0, beam.Width1 = base.w0, base.w1
		animate(delay, hold + fade, function(a)
			local t = (a * (hold + fade) - hold) / fade
			beam.Enabled = a < 1
			if t > 0 then
				local e = outCubic(math.clamp(t, 0, 1))
				beam.Transparency = fadeSeq(base.t, e)
				local w = 1 + (wEnd - 1) * e
				beam.Width0, beam.Width1 = base.w0 * w, base.w1 * w
			end
		end)
	end

	-- формы (сферы, диски, полосы)
	for part, base in plan.shapes do
		if not b.enableShockwave and part:GetAttribute("Shockwave") then
			continue
		end
		if not tierAllows(part:GetAttribute("MinTier"), b) then
			continue
		end
		local delay = (part:GetAttribute("Delay") :: number?) or 0
		local t = (part:GetAttribute("Time") :: number?) or 0.25
		local s0 = (part:GetAttribute("StartScale") :: number?) or 1
		local s1 = (part:GetAttribute("EndScale") :: number?) or 1
		local spin = math.rad((part:GetAttribute("Spin") :: number?) or 0)
		local travel = part:GetAttribute("Travel") and plan.b
		local speed = (part:GetAttribute("TravelSpeed") :: number?) or 600
		local fromCf = root.CFrame * base.cf
		local dur = t
		local toPos: Vector3? = nil
		if travel and plan.b then
			toPos = plan.b.WorldPosition
			dur = math.max(0.03, ((toPos :: Vector3) - fromCf.Position).Magnitude / speed)
		end
		part.Size = base.size * s0
		part.CFrame = fromCf
		part.Transparency = 1
		animate(delay, dur, function(a)
			local e = outQuint(a)
			part.Size = base.size * (s0 + (s1 - s0) * e)
			if toPos then
				part.CFrame = CFrame.new(fromCf.Position:Lerp(toPos, a)) * fromCf.Rotation
				part.Transparency = if a >= 1 then 1 else base.transparency
			else
				part.CFrame = fromCf * CFrame.Angles(0, spin * a * dur, 0)
				part.Transparency = base.transparency + (1 - base.transparency) * outCubic(a)
			end
		end)
	end

	-- следы
	if b.enableTrails then
		for _, tr in plan.trails do
			local t = (tr:GetAttribute("TrailTime") :: number?) or lifetime * 0.5
			tr.Enabled = true
			task.delay(t, function()
				tr.Enabled = false
			end)
		end
	end

	animate(lifetime, 0, function() end, function()
		alive = false
		for _, e in plan.emitters do
			e.Enabled = false
		end
		for l in plan.lights do
			l.Enabled = false
		end
		for beam in plan.beams do
			beam.Enabled = false
		end
		for part in plan.shapes do
			part.Transparency = 1
		end
		for _, tr in plan.trails do
			tr.Enabled = false
		end
		active -= 1
		pool:give(inst)
	end)
	return inst
end

-- ───────────────────────── экран (только свой игрок) ─────────────────────────
local screenGui: ScreenGui? = nil
local vignette: { Frame } = {}
local tint: Frame? = nil
local cc: ColorCorrectionEffect? = nil
local screenToken = 0

local function ensureScreen(): boolean
	if not IS_RUNNING or IS_SERVER then
		return false
	end
	local lp = Players.LocalPlayer
	local pg = lp and lp:FindFirstChild("PlayerGui")
	if pg == nil then
		return false
	end
	if screenGui and screenGui.Parent then
		return true
	end
	local g = Instance.new("ScreenGui")
	g.Name = "FxScreen"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.DisplayOrder = 5 -- под HUD
	g.Parent = pg
	screenGui = g
	-- виньетка из 4 краёв с градиентом (без текстур)
	local edges: { { any } } = {
		{ UDim2.new(1, 0, 0.32, 0), UDim2.new(0, 0, 0, 0), 90 },
		{ UDim2.new(1, 0, 0.32, 0), UDim2.new(0, 0, 0.68, 0), -90 },
		{ UDim2.new(0.24, 0, 1, 0), UDim2.new(0, 0, 0, 0), 0 },
		{ UDim2.new(0.24, 0, 1, 0), UDim2.new(0.76, 0, 0, 0), 180 },
	}
	vignette = {}
	for _, e in edges do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.Size = e[1]
		f.Position = e[2]
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BackgroundTransparency = 1
		local gr = Instance.new("UIGradient")
		gr.Rotation = e[3]
		gr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.55, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		gr.Parent = f
		f.Parent = g
		table.insert(vignette, f)
	end
	local t = Instance.new("Frame")
	t.Name = "Tint"
	t.BorderSizePixel = 0
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Parent = g
	tint = t
	local c = Instance.new("ColorCorrectionEffect")
	c.Name = "FxScreenCC"
	c.Enabled = false
	c.Parent = Lighting
	cc = c
	return true
end

--- Экранный эффект: tint (цвет, пик прозрачности 0..1), vignette (цвет, сила), cc (Brightness/Contrast/Saturation).
type ScreenSpec = {
	time: number,
	hold: number?,
	tintColor: Color3?,
	tintPeak: number?, -- 0 = непрозрачно
	vigColor: Color3?,
	vigPeak: number?, -- 0..1 сила
	brightness: number?,
	contrast: number?,
	saturation: number?,
}

local function screen(spec: ScreenSpec)
	if not budget().enableScreenFX or not ensureScreen() then
		return
	end
	screenToken += 1
	local token = screenToken
	local hold = spec.hold or 0
	local total = hold + spec.time
	local tf = tint :: Frame
	local c = cc :: ColorCorrectionEffect
	if spec.tintColor then
		tf.BackgroundColor3 = spec.tintColor
	end
	for _, f in vignette do
		f.BackgroundColor3 = spec.vigColor or Color3.new(0, 0, 0)
	end
	c.Enabled = spec.brightness ~= nil or spec.contrast ~= nil or spec.saturation ~= nil
	animate(0, total, function(a)
		if token ~= screenToken then
			return
		end
		local t = math.clamp((a * total - hold) / spec.time, 0, 1)
		local k = 1 - outCubic(t) -- 1 → 0
		if spec.tintColor then
			local peak = spec.tintPeak or 0.5
			tf.BackgroundTransparency = 1 - (1 - peak) * k
		else
			tf.BackgroundTransparency = 1
		end
		local v = (spec.vigPeak or 0) * k
		for _, f in vignette do
			f.BackgroundTransparency = 1 - v
		end
		c.Brightness = (spec.brightness or 0) * k
		c.Contrast = (spec.contrast or 0) * k
		c.Saturation = (spec.saturation or 0) * k
		if a >= 1 then
			c.Enabled = false
		end
	end)
end
Fx._screen = screen

local function localRoot(): BasePart?
	local lp = Players.LocalPlayer
	local ch = lp and lp.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function rootOf(model: Instance?): BasePart?
	if model == nil then
		return nil
	end
	local r = model:FindFirstChild("HumanoidRootPart")
	if r and r:IsA("BasePart") then
		return r
	end
	if model:IsA("Model") then
		return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function characterOf(inst: Instance): Model?
	local cur: Instance? = inst.Parent
	while cur and cur ~= Workspace do
		if cur:IsA("Model") and cur:FindFirstChildOfClass("Humanoid") then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.zAxis
end

-- ───────────────────────── оружие ─────────────────────────
function Fx.Muzzle(gun: Model, _skin: string)
	local m = gun:FindFirstChild("Muzzle", true)
	local cf: CFrame
	if m and m:IsA("Attachment") then
		cf = m.WorldCFrame
	else
		cf = gun:GetPivot()
	end
	-- случайный поворот вокруг ствола — вспышка каждый раз разная
	Fx.Play("GunMuzzle", cf * CFrame.Angles(0, 0, math.random() * math.pi * 2), { force = true })
end

function Fx.Tracer(from: Vector3, to: Vector3, _skin: string)
	if (to - from).Magnitude < 0.5 then
		return
	end
	Fx.Play("GunTracer", CFrame.lookAt(from, to), { to = to, force = true })
end

function Fx.Impact(pos: Vector3, normal: Vector3, surface: string)
	local n = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local cf = CFrame.lookAlong(pos, n) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
	if surface == "Blade" then
		Fx.Play("BladeStick", cf)
	else
		Fx.Play("GunImpact", cf)
	end
end

local slashSide = 1
function Fx.Slash(blade: Model, _skin: string)
	-- 1) след по самому клинку (TrailA → TrailB)
	local a0 = blade:FindFirstChild("TrailA", true)
	local a1 = blade:FindFirstChild("TrailB", true)
	local tpl = template("BladeSlash")
	if tpl and a0 and a1 and a0:IsA("Attachment") and a1:IsA("Attachment") and budget().enableTrails then
		local src = tpl:FindFirstChild("BladeTrail", true)
		if src and src:IsA("Trail") then
			local tr = src:Clone()
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Enabled = true
			tr.Parent = a0.Parent
			local on = (tr:GetAttribute("TrailTime") :: number?) or 0.2
			task.delay(on, function()
				tr.Enabled = false
			end)
			task.delay(on + tr.Lifetime + 0.05, function()
				tr:Destroy()
			end)
		end
	end
	-- 2) дуга-смаз перед персонажем (чередуем сторону взмаха)
	local ch = characterOf(blade)
	local r = rootOf(ch)
	local base = if r then r.CFrame else blade:GetPivot()
	slashSide = -slashSide
	local roll = math.rad(25 + math.random() * 20) * slashSide
	local cf = base * CFrame.new(0, 0.4, -1.2) * CFrame.Angles(0, 0, roll)
	Fx.Play("BladeSlash", cf, { force = true })
end

function Fx.ThrowTrail(projectile: BasePart, _skin: string): () -> ()
	local tpl = template("BladeThrowTrail")
	if tpl == nil or IS_SERVER then
		return function() end
	end
	local holder = Instance.new("Folder")
	holder.Name = "FxThrowTrail"
	local b = budget()
	local made: { Instance } = {}
	-- клонируем содержимое Root шаблона (Attachments + Trail + Loop-эмиттеры) на снаряд
	local root = tpl.PrimaryPart
	if root then
		local map: { [Instance]: Instance } = {}
		for _, d in root:GetChildren() do
			if d:IsA("Attachment") then
				local c = d:Clone()
				map[d] = c
				c.Parent = projectile
				table.insert(made, c)
			end
		end
		for _, d in root:GetChildren() do
			if d:IsA("Trail") then
				if not b.enableTrails then
					continue
				end
				local c = d:Clone()
				c.Attachment0 = map[d.Attachment0 :: any] :: any
				c.Attachment1 = map[d.Attachment1 :: any] :: any
				c.Enabled = true
				c.Parent = projectile
				table.insert(made, c)
			end
		end
		for _, a in made do
			if a:IsA("Attachment") then
				for _, e in a:GetChildren() do
					if e:IsA("ParticleEmitter") then
						if e:GetAttribute("Loop") and b.enableLoops then
							e.Rate *= b.particleScale
							e.Enabled = true
						end
					end
				end
			end
		end
	end
	holder:Destroy()
	local stopped = false
	return function()
		if stopped then
			return
		end
		stopped = true
		local maxLife = 0
		for _, i in made do
			if i:IsA("Trail") then
				i.Enabled = false
				maxLife = math.max(maxLife, i.Lifetime)
			end
			for _, e in i:GetChildren() do
				if e:IsA("ParticleEmitter") then
					e.Enabled = false
					maxLife = math.max(maxLife, e.Lifetime.Max)
				end
			end
		end
		task.delay(maxLife + 0.05, function()
			for _, i in made do
				i:Destroy()
			end
		end)
	end
end

-- ───────────────────────── отбивание / столкновение ─────────────────────────
--- pos — точка отбивания, dir — куда летит рикошет (к стрелку).
function Fx.Deflect(pos: Vector3, dir: Vector3)
	local d = if dir.Magnitude > 1e-3 then dir.Unit else Vector3.zAxis
	local cf = CFrame.lookAlong(pos, d) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
	Fx.Play("Deflect", cf, { to = pos + d * 40, force = true })
	local r = localRoot()
	if r and (r.Position - pos).Magnitude < 8 then
		-- отбивший: белая вспышка + синяя slow-mo-виньетка 0.25 с
		screen({
			time = 0.35,
			hold = 0.05,
			tintColor = Color3.fromRGB(235, 248, 255),
			tintPeak = 0.55,
			vigColor = Color3.fromRGB(10, 30, 70),
			vigPeak = 0.75,
			brightness = 0.15,
			contrast = 0.25,
			saturation = -0.35,
		})
	end
end

function Fx.Clash(pos: Vector3)
	local cam = Workspace.CurrentCamera
	local look = if cam then (cam.CFrame.Position - pos) else Vector3.zAxis
	Fx.Play("Clash", CFrame.lookAlong(pos, if look.Magnitude > 1e-3 then look.Unit else Vector3.zAxis), { force = true })
end

-- ───────────────────────── убийство ─────────────────────────
function Fx.Kill(victim: Model, killer: Player?, _finisherId: string?)
	local r = rootOf(victim)
	if r == nil then
		return
	end
	local away = Vector3.zAxis
	local kr = killer and rootOf(killer.Character)
	if kr then
		away = flat(r.Position - kr.Position)
	end
	local cf = CFrame.lookAlong(r.Position, away)
	Fx.Play("Kill", cf, { force = true })
	-- белая вспышка-силуэт жертвы (Highlight из шаблона)
	local tpl = template("Kill")
	local hl = tpl and tpl:FindFirstChildWhichIsA("Highlight", true)
	if hl then
		local h = hl:Clone()
		h.Adornee = victim
		h.Enabled = true
		h.Parent = victim
		local t = (h:GetAttribute("HighlightTime") :: number?) or 0.35
		local f0, o0 = h.FillTransparency, h.OutlineTransparency
		animate(0.04, t, function(a)
			local e = outCubic(a)
			h.FillTransparency = f0 + (1 - f0) * e
			h.OutlineTransparency = o0 + (1 - o0) * e
		end, function()
			h:Destroy()
		end)
	end
	if kr and kr == localRoot() then
		screen({ time = 0.18, tintColor = Color3.new(1, 1, 1), tintPeak = 0.8, contrast = 0.2 })
	end
end

-- ───────────────────────── техники ─────────────────────────
local lastStep: { [Model]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
local inkOrbs: { [Model]: { stop: (Vector3?, boolean?) -> () } } = setmetatable({}, { __mode = "k" }) :: any

local function feet(r: BasePart): CFrame
	return CFrame.new(r.Position - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
end

local function shadowStep(phase: string, caster: Model, data: { [string]: any })
	local r = rootOf(caster)
	if r == nil then
		return
	end
	local from: Vector3? = data.from
	local to: Vector3? = data.to
	if phase == "Cast" then
		local p = from or r.Position
		lastStep[caster] = p
		Fx.Play("ShadowStep_Cast", feet(r) + (p - r.Position), { force = true })
		if to then
			Fx.Play("ShadowStep_Active", CFrame.lookAt(p, to), { to = to, force = true })
			Fx.Play("ShadowStep_End", CFrame.new(to - Vector3.new(0, 2.9, 0)), { force = true })
		end
	elseif phase == "Active" then
		Fx.Play("ShadowStep_Active", CFrame.lookAt(from or r.Position, to or r.Position + r.CFrame.LookVector * 14), {
			to = to or (r.Position + r.CFrame.LookVector * 14),
			force = true,
		})
	elseif phase == "End" then
		local p = to or r.Position
		local start = from or lastStep[caster]
		lastStep[caster] = nil
		if start and (p - start).Magnitude > 1 then
			Fx.Play("ShadowStep_Active", CFrame.lookAt(start, p), { to = p, force = true })
		end
		Fx.Play("ShadowStep_End", feet(r) + (p - r.Position), { force = true })
	end
end

local function inkVeil(phase: string, caster: Model, data: { [string]: any })
	local r = rootOf(caster)
	if phase == "Cast" then
		if r == nil then
			return
		end
		local dir: Vector3 = data.dir or (if data.to and data.from then (data.to - data.from) else r.CFrame.LookVector)
		dir = if dir.Magnitude > 1e-3 then dir.Unit else r.CFrame.LookVector
		local start = (data.from or r.Position) + dir * 2 + Vector3.new(0, 0.6, 0)
		Fx.Play("InkVeil_Cast", CFrame.lookAlong(start, dir), { force = true })
		-- сгусток летит по прямой (сквозь стены) со скоростью/дальностью из TechniqueConfig
		local speed, range = 70, 120
		local okCfg, cfg = pcall(function()
			return require(ReplicatedStorage.shared.combat.TechniqueConfig).InkVeil
		end)
		if okCfg and cfg then
			speed = cfg.projectileSpeed or speed
			range = cfg.projectileRange or range
		end
		local old = inkOrbs[caster]
		if old then
			old.stop(nil)
		end
		local lifetime = range / speed
		local orb = Fx.Play("InkVeil_Orb", CFrame.lookAlong(start, dir), { lifetime = lifetime + 0.6, loopTime = lifetime, force = true })
		if orb == nil then
			return
		end
		local stopped = false
		local t0 = os.clock()
		local function stop(at: Vector3?, silent: boolean?)
			if stopped then
				return
			end
			stopped = true
			local p = at or orb:GetPivot().Position
			for _, e in orb:GetDescendants() do
				if e:IsA("ParticleEmitter") then
					e.Enabled = false
				end
			end
			orb:PivotTo(CFrame.lookAlong(p, dir))
			if not silent then
				Fx.Play("InkVeil_Hit", CFrame.lookAlong(p, -dir), { scale = 0.6 })
			end
		end
		inkOrbs[caster] = { stop = stop :: any }
		animate(0, lifetime, function(a)
			if stopped then
				return
			end
			orb:PivotTo(CFrame.lookAlong(start + dir * speed * (os.clock() - t0), dir))
			if a >= 1 then
				stop(nil)
			end
		end)
	elseif phase == "Active" then
		-- попадание: caster здесь = задетый игрок (цель). Брызги теней на цели + затемнение у неё на экране.
		local pos: Vector3 = data.to or (r and r.Position) or Vector3.zero
		local orbEntry = data.owner and inkOrbs[data.owner]
		if orbEntry then
			orbEntry.stop(pos, true)
		end
		Fx.Play("InkVeil_Hit", CFrame.new(pos), { force = true })
		if r and r == localRoot() then
			local blind = data.blindTime or 2.5
			screen({
				time = 0.7,
				hold = math.max(0, blind - 0.7),
				tintColor = Color3.fromRGB(10, 3, 18),
				tintPeak = 0.12,
				vigColor = Color3.fromRGB(60, 20, 110),
				vigPeak = 1,
				saturation = -0.6,
				contrast = 0.2,
			})
		end
	elseif phase == "End" then
		local e = inkOrbs[caster]
		if e then
			e.stop(data.to)
			inkOrbs[caster] = nil
		end
	end
end

local function windLeap(phase: string, caster: Model, data: { [string]: any })
	local r = rootOf(caster)
	if r == nil then
		return
	end
	if phase == "Cast" then
		Fx.Play("WindLeap_Cast", feet(r), { force = true })
		-- вихрь-след за персонажем на время подъёма и медленного падения
		Fx.Play("WindLeap_Active", CFrame.new(r.Position), {
			follow = r,
			loopTime = data.time or 1.6,
			lifetime = (data.time or 1.6) + 0.6,
			force = true,
		})
	elseif phase == "Active" then
		Fx.Play("WindLeap_Active", CFrame.new(r.Position), { follow = r, loopTime = 1, lifetime = 1.6, force = true })
	elseif phase == "End" then
		Fx.Play("WindLeap_End", feet(r), { force = true })
	end
end

local TECH: { [string]: (string, Model, { [string]: any }) -> () } = {
	ShadowStep = shadowStep,
	InkVeil = inkVeil,
	WindLeap = windLeap,
}

function Fx.Technique(id: string, phase: "Cast" | "Active" | "End", caster: Model, data: { [string]: any }?)
	local h = TECH[id]
	if h then
		h(phase, caster, data or {})
	end
end

-- ───────────────────────── матч ─────────────────────────
function Fx.RoundStart()
	local r = localRoot()
	if r then
		Fx.Play("RoundStart", feet(r), { force = true })
	end
	screen({ time = 0.45, tintColor = Color3.fromRGB(200, 235, 255), tintPeak = 0.6, contrast = 0.15 })
end

function Fx.RoundEnd(winnerTeam: string)
	local lp = Players.LocalPlayer
	local mine = lp and lp:GetAttribute("Team")
	local won = mine ~= nil and mine == winnerTeam
	local r = localRoot()
	if won then
		if r then
			Fx.Play("RoundEnd", feet(r), { force = true })
		end
		screen({ time = 0.8, hold = 0.1, tintColor = Color3.fromRGB(190, 230, 255), tintPeak = 0.7, brightness = 0.1 })
	else
		screen({ time = 1.2, hold = 0.4, vigColor = Color3.new(0, 0, 0), vigPeak = 0.8, saturation = -0.8 })
	end
end

function Fx.CaseOpen(_rarity: string)
	-- v0.1: кейсы — UI-эффект (FxKit), не world VFX. Шаблон — следующая итерация.
end

-- ───────────────────────── прогрев и стенд ─────────────────────────
--- Прогрев шейдеров: один раз проиграть все шаблоны далеко под картой (на экране загрузки).
function Fx.Prewarm()
	local folder = templates()
	if folder == nil or IS_SERVER then
		return
	end
	local far = CFrame.new(0, -4000, 0)
	for _, t in folder:GetChildren() do
		if t:IsA("Model") then
			Fx.Play(t.Name, far, { force = true, scale = 0.1, lifetime = 0.3 })
		end
	end
end

--- Сбросить пулы (после правки шаблонов на стенде VfxLab в Play).
function Fx.Reload()
	table.clear(pools)
	table.clear(warned)
	InstancePoolMod = nil
	triedPoolMod = false
end

--- Отладка/скриншоты: заморозить все живые эффекты (частицы TimeScale=0, анимации на паузе).
function Fx.DebugFreeze(on: boolean)
	paused = on
	for _, d in runtime():GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.TimeScale = if on then 0 else 1
		end
	end
end

--- Стенд VfxLab: проиграть эффект по id «как в бою» в точке cf (вперёд = LookVector).
function Fx.Demo(id: string, cf: CFrame, dummy: Model?)
	local p = cf.Position
	local f = cf.LookVector
	if id == "GunTracer" then
		Fx.Tracer(p, p + f * 30, "GunBase")
	elseif id == "Deflect" then
		Fx.Deflect(p, f)
	elseif id == "Clash" then
		Fx.Clash(p)
	elseif id == "Kill" and dummy then
		Fx.Kill(dummy, nil, nil)
	elseif id == "BladeStick" then
		Fx.Impact(p, -f, "Blade")
	elseif id == "GunImpact" then
		Fx.Impact(p, -f, "Stone")
	elseif id == "ShadowStep" and dummy then
		local r = rootOf(dummy)
		if r then
			Fx.Technique("ShadowStep", "Cast", dummy, { from = r.Position, to = r.Position + f * 14 })
		end
	elseif (id == "InkVeil" or id == "WindLeap") and dummy then
		Fx.Technique(id, "Cast", dummy, { dir = f })
		if id == "InkVeil" then
			task.delay(0.45, function()
				Fx.Technique("InkVeil", "Active", dummy, { to = p + f * 30 + Vector3.new(0, 0.6, 0), owner = dummy, blindTime = 0 })
			end)
		else
			task.delay(1.4, function()
				Fx.Technique("WindLeap", "End", dummy, nil)
			end)
		end
	else
		Fx.Play(id, cf, { force = true, to = p + f * 30 })
	end
end

return Fx
