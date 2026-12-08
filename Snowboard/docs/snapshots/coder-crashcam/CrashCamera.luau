--!strict
-- CrashCamera (coder-crash v2 → coder-ride v6 «кино сбоку», Daniil 14:45): камера падения поверх камеры Ride
-- (RenderStep после "SnowboardCamera").
-- Фазы:
--   Swing — в момент краха камера плавно (SwingTime, ease in-out) уходит из-за спины вбок-вверх: на точку сбоку от
--           траектории и чуть впереди по ходу (оператор сбоку / вертолёт). Сторона — где свободнее (лучи в обе
--           стороны), при равенстве — та, где камера уже была. Пока идёт уход, точка едет вместе с телом.
--   Track — «вертолёт»: держит ту же сторону и высоту, догоняет тело с задержкой (PosRate) — тело проплывает по
--           кадру панорамой; взгляд ведёт тело мягко (LookRate); длинный объектив (Fov) — кадр «киношный»;
--           медленное «дыхание» (Breathe*); на сильных ударах — лёгкий наезд FOV (Zoom*) + небольшая тряска.
--   Out   — Stop(): плавный возврат к камере игры за BlendOut и отвязка.
-- Коллизия: луч тело→камера (склон/скала между ними — камера подтягивается ближе), камера всегда выше снега
-- (луч вниз, MinAboveGround), то же после сглаживания — никогда не проходит сквозь склон.
-- API (как в v2): Begin(focus: BasePart, char: Model, dir: Vector3) / Hit(power) / AddTrauma(x) / Stop() / IsActive().
local RunService = game:GetService("RunService")
local CrashConfig = require(script.Parent:WaitForChild("CrashConfig"))

local C = CrashConfig.Cam -- живая таблица: F8-ползунки (Ride/DevTune) меняют её на лету
local BIND = "SnowboardCrashCamera"
local UP = Vector3.yAxis

local CrashCamera = {}

type State = {
	Focus: BasePart,
	Phase: "Swing" | "Track" | "Out",
	T: number,
	Pos: Vector3,
	Look: Vector3,
	Fov: number,
	Side: Vector3, -- горизонтально, в сторону камеры от траектории
	Fwd: Vector3, -- сглаженный горизонтальный ход тела
	StartOff: Vector3, -- смещение камеры от тела в момент краха
	Trauma: number,
	Zoom: number, -- текущий наезд, ° FOV
	ZoomWant: number,
	Seed: number,
	StartFov: number,
	OutT: number,
	LastCf: CFrame,
	LastFov: number,
	Params: RaycastParams,
}
local st: State? = nil
local bound = false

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

-- Камера не за склоном и не в снегу.
local function safe(s: State, focus: Vector3, want: Vector3): Vector3
	local to = want - focus
	local hit = if to.Magnitude > 1e-3 then workspace:Raycast(focus, to, s.Params) else nil
	local p = if hit then hit.Position - to.Unit * C.WallPad else want
	local down = workspace:Raycast(p + UP * 40, Vector3.new(0, -80, 0), s.Params)
	if down and p.Y < down.Position.Y + C.MinAboveGround then
		p = Vector3.new(p.X, down.Position.Y + C.MinAboveGround, p.Z)
	end
	return p
end

-- Желаемая точка съёмки: сбоку + вверх + чуть вперёд по ходу (тело влетает в кадр), с «дыханием».
local function shotPoint(s: State, focus: Vector3, speed: number, t: number): Vector3
	local lead = math.clamp(speed * C.LeadTime, 0, C.LeadMax)
	local b = C.BreatheAmp
	local w = 2 * math.pi * C.BreatheHz * t
	local breathe = UP * math.sin(w + s.Seed) * b + s.Side * math.sin(w * 0.63 + s.Seed * 2) * b * 0.6
	return focus + s.Side * C.SideDistance + UP * C.SideHeight + s.Fwd * lead + breathe
end

-- Сторона, где свободнее (лучи от тела). prefer = где камера уже стоит.
local function pickSide(params: RaycastParams, focus: Vector3, fwd: Vector3, prefer: Vector3): Vector3
	local right = fwd:Cross(UP).Unit
	local function room(side: Vector3): number
		local to = side * C.SideDistance + UP * C.SideHeight
		local hit = workspace:Raycast(focus, to, params)
		return if hit then (hit.Position - focus).Magnitude / to.Magnitude else 1
	end
	local r, l = room(right), room(-right)
	if math.abs(r - l) < 0.15 then
		return if prefer:Dot(right) >= 0 then right else -right
	end
	return if r > l then right else -right
end

local function shake(s: State, cf: CFrame, t: number): CFrame
	local k = s.Trauma * s.Trauma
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
	s.T += dt
	s.Trauma = math.max(0, s.Trauma - C.TraumaDecay * dt)
	local focus = s.Focus.Position
	local vel = s.Focus.AssemblyLinearVelocity
	local h = flat(vel)
	if h.Magnitude > 6 then
		s.Fwd = (s.Fwd:Lerp(h.Unit, rate(C.DirRate, dt))).Unit
	end
	local want = shotPoint(s, focus, h.Magnitude, clock)
	if s.Phase == "Swing" then
		-- из-за спины на точку сбоку: смещение от тела смешивается (точка едет вместе с телом — без отставания)
		local a = easeInOut(s.T / C.SwingTime)
		local off = s.StartOff:Lerp(want - focus, a)
		-- дуга: в середине пути чуть выше, чтобы не пройти сквозь тело / склон
		s.Pos = safe(s, focus, focus + off + UP * math.sin(a * math.pi) * C.SwingArc)
		s.Look = s.Look:Lerp(focus, rate(C.LookRate * 2, dt))
		s.Fov = s.StartFov + (C.Fov - s.StartFov) * a
		if s.T >= C.SwingTime then
			s.Phase, s.T = "Track", 0
		end
	else
		-- вертолёт: догоняет точку с задержкой — тело проплывает по кадру
		s.Pos = s.Pos:Lerp(safe(s, focus, want), rate(C.PosRate, dt))
		-- a fast body must not leave the camera far behind (the shot stays «сбоку», not a chase from behind)
		local along = (s.Pos - focus):Dot(s.Fwd)
		if along < -C.MaxBehind then
			s.Pos += s.Fwd * (-C.MaxBehind - along) * rate(C.CatchUpRate, dt)
		end
		s.Pos = safe(s, focus, s.Pos)
		s.Look = s.Look:Lerp(focus, rate(C.LookRate, dt))
		s.Zoom += (s.ZoomWant - s.Zoom) * rate(C.ZoomIn, dt)
		s.ZoomWant = math.max(0, s.ZoomWant - C.ZoomDecay * dt)
		s.Fov += (C.Fov - s.Zoom - s.Fov) * rate(C.FovRate, dt)
	end
	local w = 2 * math.pi * C.BreatheHz * clock
	local cf = CFrame.lookAt(s.Pos, s.Look) * CFrame.Angles(0, 0, math.rad(C.BreatheRollDeg) * math.sin(w * 0.8 + s.Seed))
	cf = shake(s, cf, clock)
	cam.CFrame = cf
	cam.FieldOfView = s.Fov
	s.LastCf, s.LastFov = cf, s.Fov
end

-- focus — торс; char — исключение лучей; dir — ход тела.
function CrashCamera.Begin(focus: BasePart, char: Model, dir: Vector3)
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	params.RespectCanCollide = true
	params.CollisionGroup = "Rider"
	local h = flat(dir)
	local fwd = if h.Magnitude > 1e-3 then h.Unit else flat(cam.CFrame.LookVector).Unit
	local p0 = focus.Position
	local startCf = cam.CFrame
	if (startCf.Position - p0).Magnitude > C.SideDistance * 3 then
		-- камера игры далеко (Play 10.11: было 649 studs) — начинаем сзади-сверху от тела
		startCf = CFrame.lookAt(p0 - fwd * 14 + UP * 6, p0)
	end
	local side = pickSide(params, p0, fwd, startCf.Position - p0)
	st = {
		Focus = focus,
		Phase = "Swing",
		T = 0,
		Pos = startCf.Position,
		Look = p0 + startCf.LookVector * 10,
		Fov = cam.FieldOfView,
		Side = side,
		Fwd = fwd,
		StartOff = startCf.Position - p0,
		Trauma = C.CatchTrauma,
		Zoom = 0,
		ZoomWant = 0,
		Seed = math.random() * 100,
		StartFov = cam.FieldOfView,
		OutT = 0,
		LastCf = cam.CFrame,
		LastFov = cam.FieldOfView,
		Params = params,
	}
	if not bound then
		bound = true
		RunService:BindToRenderStep(BIND, Enum.RenderPriority.Camera.Value + 2, update)
	end
end

function CrashCamera.AddTrauma(x: number)
	local s = st
	if s and s.Phase ~= "Out" then
		s.Trauma = math.min(1, s.Trauma + x)
	end
end

-- power: studs/s удара. Сильный удар — лёгкий наезд (FOV уже) + немного тряски.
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
		return
	end
	s.Phase, s.OutT = "Out", 0
end

function CrashCamera.IsActive(): boolean
	return st ~= nil and st.Phase ~= "Out"
end

return CrashCamera
