--!strict
-- CrashCamera (coder-crash v2): камера падения поверх камеры Ride (RenderStep после "SnowboardCamera").
-- Фазы: Punch — резкий наезд к телу + рывок FOV вниз (PunchIn), удержание крупно (Hold) = «slow-mo через камеру»;
-- Follow — отъезд на Distance/Height и следование за телом с задержкой (экспоненциальное сглаживание),
-- тряска «травмой» (сила = trauma², шум math.noise) на каждом ударе; Out — Stop(): плавный возврат к камере
-- игры за BlendOut и отвязка. Камера не уходит в склон: луч тело→камера (стены) + луч вниз (MinAboveGround).
-- API: Begin(focus: BasePart, char: Model, dir: Vector3) / Hit(power) / AddTrauma(x) / Stop() / IsActive().
local RunService = game:GetService("RunService")
local CrashConfig = require(script.Parent:WaitForChild("CrashConfig"))

local C = CrashConfig.Cam
local BIND = "SnowboardCrashCamera"

local CrashCamera = {}

type State = {
	Focus: BasePart,
	Phase: "Punch" | "Follow" | "Out",
	T: number,
	Pos: Vector3,
	Look: Vector3,
	Fov: number,
	Dir: Vector3, -- горизонтальное «назад» камеры (против хода)
	Trauma: number,
	Seed: number,
	StartCf: CFrame,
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

local function ease(x: number): number -- easeOutCubic
	local t = math.clamp(x, 0, 1)
	return 1 - (1 - t) ^ 3
end

local function safe(s: State, focus: Vector3, want: Vector3): Vector3
	local to = want - focus
	local hit = if to.Magnitude > 1e-3 then workspace:Raycast(focus, to, s.Params) else nil
	local p = if hit then hit.Position - to.Unit * C.WallPad else want
	local down = workspace:Raycast(p + Vector3.yAxis * 30, Vector3.new(0, -60, 0), s.Params)
	if down and p.Y < down.Position.Y + C.MinAboveGround then
		p = Vector3.new(p.X, down.Position.Y + C.MinAboveGround, p.Z)
	end
	return p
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
		local a = ease(s.OutT / C.BlendOut)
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
	local h = Vector3.new(vel.X, 0, vel.Z)
	if h.Magnitude > 6 then
		s.Dir = s.Dir:Lerp(-h.Unit, rate(1.5, dt)).Unit
	end
	local cf: CFrame
	if s.Phase == "Punch" then
		local a = ease(s.T / C.PunchIn)
		local near = safe(s, focus, focus + (s.StartCf.Position - focus).Unit * C.PunchDistance + Vector3.yAxis * 1.5)
		s.Pos = s.StartCf.Position:Lerp(near, a)
		s.Look = focus
		s.Fov = s.StartFov + (C.PunchFov - s.StartFov) * a
		cf = CFrame.lookAt(s.Pos, s.Look)
		if s.T >= C.PunchIn + C.Hold then
			s.Phase, s.T = "Follow", 0
		end
	else
		local pull = ease(s.T / C.PullOut)
		local dist = C.PunchDistance + (C.Distance - C.PunchDistance) * pull
		local want = safe(s, focus, focus + s.Dir * dist + Vector3.yAxis * (C.Height * pull + 1.5))
		s.Pos = s.Pos:Lerp(want, rate(C.PosRate + (1 - pull) * 6, dt))
		s.Pos = safe(s, focus, s.Pos)
		s.Look = s.Look:Lerp(focus, rate(C.LookRate, dt))
		s.Fov += (C.Fov - s.Fov) * rate(C.FovRate, dt)
		cf = CFrame.lookAt(s.Pos, s.Look)
	end
	cf = shake(s, cf, clock)
	cam.CFrame = cf
	cam.FieldOfView = s.Fov
	s.LastCf, s.LastFov = cf, s.Fov
end

-- focus — торс; char — исключение лучей; dir — ход тела (камера встанет сзади-сверху).
function CrashCamera.Begin(focus: BasePart, char: Model, dir: Vector3)
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	params.RespectCanCollide = true
	params.CollisionGroup = "Rider"
	local h = Vector3.new(dir.X, 0, dir.Z)
	local back = if h.Magnitude > 1e-3 then -h.Unit else -cam.CFrame.LookVector
	-- камера игры далеко/не за телом (Play 10.11: было 649 studs) — наезд начинаем сзади-сверху от тела
	local startCf = cam.CFrame
	if (startCf.Position - focus.Position).Magnitude > C.Distance * 2.5 then
		local p = focus.Position + back * C.Distance + Vector3.yAxis * C.Height
		startCf = CFrame.lookAt(p, focus.Position)
	end
	st = {
		Focus = focus,
		Phase = "Punch",
		T = 0,
		Pos = startCf.Position,
		Look = focus.Position,
		Fov = cam.FieldOfView,
		Dir = back,
		Trauma = C.CatchTrauma,
		Seed = math.random() * 100,
		StartCf = startCf,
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

-- power: studs/s удара
function CrashCamera.Hit(power: number)
	CrashCamera.AddTrauma(power * C.HitTrauma)
	local s = st
	if s and s.Phase == "Follow" then
		s.Fov -= math.clamp(power / 12, 0, 6) -- короткий рывок FOV, вернётся по FovRate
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
