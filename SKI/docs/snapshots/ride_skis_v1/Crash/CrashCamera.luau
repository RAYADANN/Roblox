--!strict
-- CrashCamera (coder-crashcam, отзыв Daniil 18:15 «сбоку — ужасно, подобрать другой ракурс»): камера падения поверх
-- камеры Ride (RenderStep после "SnowboardCamera"). Три стиля, переключаются на лету, даже посреди падения:
--   workspace-атрибут CrashCamStyle = 1/2/3 (нет атрибута — CrashConfig.Cam.Style); F8 «Crash cam: style».
--   1 Chase  — сзади-сверху, продолжение камеры езды; в момент зацепа короткий «удар» (наезд + сужение FOV),
--              тряска на ударах.
--   2 Impact — в момент удара резкий наезд к телу и медленный облёт (тело «замирает» в кадре на ImpactHold с),
--              затем отлёт назад-вверх и сопровождение кувырков по склону.
--   3 Drone  — уходит вверх и смотрит вниз под DronePitch (~60°), мягко следует; рядом улетевшая доска — в кадре.
-- Общее:
--   * переход из камеры езды: смещение от тела смешивается за BlendIn стиля (ease in-out, дуга вверх) — без рывка;
--     смена стиля посреди падения — такой же переход от текущей точки;
--   * позиция идёт за телом с упреждением по сглаженной скорости (на 150+ studs/s не отстаёт) и мягко доводится;
--   * взгляд не отстаёт от тела дальше LookMaxLag — тело всегда в кадре;
--   * коллизия: луч тело→камера (склон/скала между ними — камера ближе) + не ниже MinAboveGround над снегом,
--     до и после сглаживания — не проходит сквозь Terrain/Parts;
--   * конец — Stop(): плавный возврат к камере игры за BlendOut.
-- API: Begin(focus, char, dir) / SetBoard(part?) / Hit(power) / AddTrauma(x) / Stop() / IsActive() / Style().
local RunService = game:GetService("RunService")
local CrashConfig = require(script.Parent:WaitForChild("CrashConfig"))
local Shots = require(script.Parent:WaitForChild("CrashCamShots"))

local C = CrashConfig.Cam -- живая таблица: F8 (Ride/DevTune) меняет её на лету
local BIND = "SnowboardCrashCamera"
local UP = Vector3.yAxis
local ATTR = "CrashCamStyle"

local CrashCamera = {}

type State = {
	Focus: BasePart,
	Phase: "In" | "Run" | "Out",
	Style: number,
	T: number, -- с от начала стиля (краха или переключения)
	Pos: Vector3,
	Look: Vector3,
	Fov: number,
	Fwd: Vector3, -- сглаженный горизонтальный ход тела
	Vel: Vector3, -- сглаженная скорость тела (упреждение камеры)
	Side: number, -- ±1: сторона облёта / смещения (где свободнее)
	StartOff: Vector3, -- смещение камеры от тела в начале перехода
	StartLook: Vector3, -- смещение точки взгляда от тела в начале перехода
	StartFov: number,
	Blend: number, -- с: длительность текущего перехода
	Trauma: number,
	Zoom: number, -- текущий наезд, ° FOV
	ZoomWant: number,
	Seed: number,
	OutT: number,
	LastCf: CFrame,
	LastFov: number,
	Params: RaycastParams,
}
local st: State? = nil
local bound = false
local board: BasePart? = nil

local function rate(r: number, dt: number): number
	return 1 - math.exp(-r * dt)
end

local function easeInOut(x: number): number
	local t = math.clamp(x, 0, 1)
	return if t < 0.5 then 4 * t * t * t else 1 - (-2 * t + 2) ^ 3 / 2
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function currentStyle(): number
	local a = workspace:GetAttribute(ATTR)
	local v = if type(a) == "number" then a else C.Style
	return math.clamp(math.floor(v + 0.5), 1, 3)
end

local function blendIn(style: number): number
	return if style == 1 then C.ChaseBlendIn elseif style == 2 then C.ImpactPushTime else C.DroneBlendIn
end

-- Камера не за склоном и не в снегу.
local function safe(s: State, focus: Vector3, want: Vector3, minAbove: number): Vector3
	local to = want - focus
	local hit = if to.Magnitude > 1e-3 then workspace:Raycast(focus, to, s.Params) else nil
	local p = if hit then hit.Position - to.Unit * C.WallPad else want
	local down = workspace:Raycast(p + UP * 60, Vector3.new(0, -120, 0), s.Params)
	if down and p.Y < down.Position.Y + minAbove then
		p = Vector3.new(p.X, down.Position.Y + minAbove, p.Z)
	end
	return p
end

-- Сторона, где свободнее (лучи от тела вбок). prefer = где камера уже стоит.
local function pickSide(params: RaycastParams, focus: Vector3, fwd: Vector3, prefer: Vector3): number
	local right = fwd:Cross(UP).Unit
	local function room(side: Vector3): number
		local to = side * 10 + UP * 3
		local hit = workspace:Raycast(focus, to, params)
		return if hit then (hit.Position - focus).Magnitude / to.Magnitude else 1
	end
	local r, l = room(right), room(-right)
	if math.abs(r - l) < 0.15 then
		return if prefer:Dot(right) >= 0 then 1 else -1
	end
	return if r > l then 1 else -1
end

local shotFor = Shots.For

local function shake(s: State, cf: CFrame, t: number): CFrame
	local mul = if s.Style == 1 then C.ChaseShake elseif s.Style == 2 then C.ImpactShake else C.DroneShake
	local k = s.Trauma * s.Trauma * mul
	if k <= 1e-4 then
		return cf
	end
	local f = C.ShakeFreq * t
	local n = function(o: number): number
		return math.noise(f, s.Seed + o, 0.5)
	end
	local off = Vector3.new(n(1), n(2), n(3)) * (C.ShakePos * k)
	local r = math.rad(C.ShakeRotDeg) * k
	return cf * CFrame.new(off) * CFrame.Angles(n(4) * r, n(5) * r, n(6) * r)
end

-- новый стиль (или начало краха): плавный переход от того, где камера сейчас
local function restyle(s: State, style: number, focus: Vector3, switching: boolean)
	s.Style = style
	-- переключение посреди падения — не рывком (наезд Impact 0.14 с с 30 studs дрона был бы прыжком)
	s.Blend = if switching then math.max(blendIn(style), C.SwitchBlend) else blendIn(style)
	s.Phase, s.T = "In", 0
	s.StartOff = s.Pos - focus
	s.StartLook = s.Look - focus
	s.StartFov = s.Fov
end

local clock = 0
local function update(dt: number)
	local s = st
	if not s then
		return
	end
	clock += dt
	local cam = workspace.CurrentCamera
	if s.Phase == "Out" then
		-- камера игры уже записала свой кадр (её RenderStep раньше) — смешиваем от нашего последнего
		s.OutT += dt
		local a = easeInOut(s.OutT / C.BlendOut)
		cam.CFrame = s.LastCf:Lerp(cam.CFrame, a)
		cam.FieldOfView = s.LastFov + (cam.FieldOfView - s.LastFov) * a
		if a >= 1 then
			st = nil
			board = nil
			if bound then
				bound = false
				RunService:UnbindFromRenderStep(BIND)
			end
		end
		return
	end
	if not s.Focus.Parent then
		CrashCamera.Stop()
		return
	end
	local focus = s.Focus.Position
	local style = currentStyle()
	if style ~= s.Style then
		restyle(s, style, focus, true)
	end
	s.T += dt
	s.Trauma = math.max(0, s.Trauma - C.TraumaDecay * dt)
	s.Vel = s.Vel:Lerp(s.Focus.AssemblyLinearVelocity, rate(C.VelRate, dt))
	local h = flat(s.Vel)
	if h.Magnitude > 6 then
		s.Fwd = (s.Fwd:Lerp(h.Unit, rate(C.DirRate, dt))).Unit
	end
	local shot = shotFor(s, focus, board)
	local want = safe(s, focus, shot.Pos, shot.MinAbove)
	if s.Phase == "In" then
		local a = easeInOut(s.T / s.Blend)
		-- смещение от тела смешивается — точка едет вместе с телом, дуга вверх: не через тело / склон
		local off = s.StartOff:Lerp(want - focus, a) + UP * (math.sin(a * math.pi) * C.BlendArc)
		s.Pos = safe(s, focus, focus + off, shot.MinAbove)
		s.Look = focus + s.StartLook:Lerp(shot.Look - focus, a)
		s.Fov = s.StartFov + (shot.Fov - s.StartFov) * a
		if a >= 1 then
			s.Phase = "Run"
		end
	else
		-- упреждение: камера едет вместе с телом, затем мягко доводится до точки съёмки
		s.Pos += s.Vel * dt
		s.Pos = s.Pos:Lerp(want, rate(shot.Follow, dt))
		s.Pos = safe(s, focus, s.Pos, shot.MinAbove)
		s.Look += s.Vel * dt
		s.Look = s.Look:Lerp(shot.Look, rate(C.LookRate, dt))
		local lag = s.Look - shot.Look
		if lag.Magnitude > C.LookMaxLag then
			s.Look = shot.Look + lag.Unit * C.LookMaxLag -- тело всегда в кадре
		end
		s.Fov += (shot.Fov - s.Fov) * rate(C.FovRate, dt)
	end
	s.Zoom += (s.ZoomWant - s.Zoom) * rate(C.ZoomIn, dt)
	s.ZoomWant = math.max(0, s.ZoomWant - C.ZoomDecay * dt)
	if (s.Look - s.Pos).Magnitude < 0.5 then
		s.Look = s.Pos + flat(s.Fwd) + UP * -0.5 -- вырожденный случай: не смотреть «в себя»
	end
	local cf = shake(s, CFrame.lookAt(s.Pos, s.Look), clock)
	local fov = math.clamp(s.Fov - s.Zoom, 20, 110)
	cam.CFrame = cf
	cam.FieldOfView = fov
	s.LastCf, s.LastFov = cf, fov
end

-- focus — торс; char — исключение лучей; dir — ход тела.
function CrashCamera.Begin(focus: BasePart, char: Model, dir: Vector3)
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { char }
	if board and board.Parent then
		table.insert(ignore, board.Parent :: Instance) -- доска улетает отдельно (SetBoard до Begin)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	params.CollisionGroup = "Rider"
	local hdir = flat(dir)
	local fwd = if hdir.Magnitude > 1e-3 then hdir.Unit else flat(cam.CFrame.LookVector).Unit
	local p0 = focus.Position
	local startCf = cam.CFrame
	if (startCf.Position - p0).Magnitude > 60 then
		-- камера игры далеко (Play 10.11: было 649 studs) — начинаем сзади-сверху от тела
		startCf = CFrame.lookAt(p0 - fwd * 10 + UP * 5, p0)
	end
	local startLook = startCf.Position + startCf.LookVector * (p0 - startCf.Position).Magnitude
	local style = currentStyle()
	local s: State = {
		Focus = focus,
		Phase = "In",
		Style = style,
		T = 0,
		Pos = startCf.Position,
		Look = startLook,
		Fov = cam.FieldOfView,
		Fwd = fwd,
		Vel = dir,
		Side = pickSide(params, p0, fwd, startCf.Position - p0),
		StartOff = Vector3.zero,
		StartLook = Vector3.zero,
		StartFov = cam.FieldOfView,
		Blend = 0,
		Trauma = if style == 1 then C.ChaseCatchTrauma elseif style == 2 then C.ImpactCatchTrauma else C.DroneCatchTrauma,
		Zoom = 0,
		ZoomWant = 0,
		Seed = math.random() * 100,
		OutT = 0,
		LastCf = cam.CFrame,
		LastFov = cam.FieldOfView,
		Params = params,
	}
	restyle(s, style, p0, false)
	st = s
	if not bound then
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 2, update)
	end
end

-- Летящая копия доски (Crash/init): дрон держит её в кадре, лучи камеры её не видят.
function CrashCamera.SetBoard(part: BasePart?)
	board = part
	local s = st
	if s and part then
		local list = s.Params.FilterDescendantsInstances
		table.insert(list, part.Parent or part)
		s.Params.FilterDescendantsInstances = list
	end
end

function CrashCamera.AddTrauma(x: number)
	local s = st
	if s and s.Phase ~= "Out" then
		s.Trauma = math.min(1, s.Trauma + x)
	end
end

-- power: studs/s удара. Сильный удар — лёгкий наезд (FOV уже) + тряска.
function CrashCamera.Hit(power: number)
	CrashCamera.AddTrauma(power * C.HitTrauma)
	local s = st
	if s and power >= C.ZoomHitMin then
		s.ZoomWant = math.min(C.ZoomMax, s.ZoomWant + (power - C.ZoomHitMin) * C.ZoomPerSpeed + C.ZoomBase)
	end
end

function CrashCamera.Stop()
	local s = st
	if not s or s.Phase == "Out" then
		board = nil
		return
	end
	s.Phase, s.OutT = "Out", 0
end

function CrashCamera.IsActive(): boolean
	return st ~= nil and st.Phase ~= "Out"
end

function CrashCamera.Style(): number
	return currentStyle()
end

return CrashCamera
