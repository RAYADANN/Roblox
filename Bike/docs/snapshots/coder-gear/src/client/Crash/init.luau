--!strict
-- Crash (coder-crash v2, GDD §4-bis «Падение v2»; contracts «Крах и кости»): по Ride.Crashed — зрелищный рэгдолл
-- R15 на клиенте владельца.
--   * Ragdoll.Enable (суставы с лимитами, коллайдеры) → Body.Prepare (скользкие упругие коллайдеры, ничего не
--     Anchored) → Launch: вылет по типу (сальто назад на зацепе заднего канта и т. д.), скорость и вращение
--     ставятся КАЖДОЙ части тела (после разрыва суставов у каждой своя сборка) и ещё раз через кадр.
--   * Body.Step каждый кадр: лёгкая гравитация, докрутка в кувырки вниз, защита от пролёта сквозь склон, удары
--     (тряска CrashCamera + Fx.Land / Fx.Crash).
--   * Велосипед (Bike v1, GDD §5): рвём HRP.BikeWeld; у себя прячем оригинал и запускаем физическую копию (OverNose —
--     тело через руль вперёд сальто, велосипед «эндо»; OnBack — тело на спину, велосипед уезжает); исчезает через 6 с.
--     Остальным велосипед отрывает сервер по RunCrashed (BikeService.Detach).
--   * Кости (Bones), трюки (Stunts: TUMBLE / AIRTIME / FLIPS), камера (CrashCamera).
--   * Конец: тело почти остановилось (CrashConfig.RestSpeed RestHold с подряд, не раньше MinSeconds) или MaxSeconds.
-- API: Crash.Begin(char, info) / Crash.FinishNow() / Crash.Stop() / Crash.IsActive().
-- Сигналы: BoneBroken(info, part); Stunt({kind, value, cash}) — всплывашка трюка; Ended(bones, totals)
--   totals = { tumble (м), airtime (с), flips } → RunEnd.stunts.
-- Studio: атрибут игрока DevForceCrash = "EdgeCatchHeel" | "EdgeCatchToe" | … → Ride.ForceCrash("dev") с этим типом.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Signal = require(Packages:WaitForChild("Signal"))
local Trove = require(Packages:WaitForChild("Trove"))
local Ragdoll = require(Shared:WaitForChild("Ragdoll"))
local BikeRig = require(Shared:WaitForChild("BikeRig"))
local Fx = require(Shared:WaitForChild("Fx")) :: any
local Bones = require(script:WaitForChild("Bones"))
local CrashConfig = require(script:WaitForChild("CrashConfig"))
local Launch = require(script:WaitForChild("Launch"))
local Body = require(script:WaitForChild("Body"))
local Stunts = require(script:WaitForChild("Stunts"))
local CrashCamera = require(script:WaitForChild("CrashCamera"))

local Crash = {}
Crash.BoneBroken = Signal.new() -- (info: Bones.Broken, part: BasePart)
Crash.Stunt = Signal.new() -- (ev: Stunts.Event)
Crash.Ended = Signal.new() -- (bones: { Bones.Broken }, totals: Stunts.Totals)

type Session = {
	Trove: any,
	Bones: Bones.Bones,
	Body: Body.Body?,
	Stunts: Stunts.Stunts?,
	T: number,
	Rest: number,
	Done: boolean,
	Kick: Launch.Kick,
	Parts: { BasePart },
	Kicked: boolean,
	LastSpeed: number,
}
local session: Session? = nil
local devType: string? = nil

local function fx(name: string, ...: any)
	local f = Fx[name]
	if type(f) == "function" then
		local ok, err = pcall(f, ...)
		if not ok then
			warn("[Crash] Fx." .. name, err)
		end
	end
end

-- Bike v1 (GDD §5): локальная летящая копия велосипеда — своя физика (Unanchored, масса, коллизия), исчезает через
-- CrashConfig.BikeLifetime; оригинал у себя скрыт (остальным его отрывает сервер по RunCrashed, BikeService.Detach).
-- Вращение по типу краха (CrashConfig.BikeBy): OverNose — «эндо» через переднее колесо, OnBack — уезжает из-под
-- райдера с задранным передом, Washout — на бок юзом; прочие — случайный кувырок.
local function launchBike(char: Model, velocity: Vector3, kind: string, trove: any)
	local root = char:FindFirstChild("HumanoidRootPart")
	local weld = root and root:FindFirstChild("BikeWeld")
	if weld then
		weld:Destroy()
	end
	local bike = char:FindFirstChild("Bike")
	if not (bike and bike:IsA("Model")) then
		return
	end
	local copy = bike:Clone()
	for _, d in bike:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	local props = PhysicalProperties.new(CrashConfig.BikeDensity, CrashConfig.BikeFriction, CrashConfig.BikeElasticity, 20, 5)
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = false
			d.CanCollide = true
			d.CanQuery = false -- лучи камеры/езды не цепляются
			d.CollisionGroup = "Rider" -- не бьёт своё тело (ложные переломы, тело перелетает руль), но падает на землю
			d.CustomPhysicalProperties = props
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Weld") and d.Name == "BikeWeld" then
			d:Destroy()
		elseif d:IsA("Attachment") and d:GetAttribute("FxBike") then
			d:Destroy() -- петли VFX остаются на скрытом оригинале
		elseif (d:IsA("Trail") or d:IsA("BasePart")) and d:GetAttribute("FxBike") then
			d:Destroy()
		end
	end
	copy.Name = "CrashBike"
	-- тег BikeAura копируется вместе с моделью: аура велосипеда летит с ним (клиент ставит её заново на копию)
	copy.Parent = workspace
	local primary = copy.PrimaryPart
	CrashCamera.SetBike(primary) -- дрон держит велосипед в кадре, лучи камеры его не видят
	if primary then
		local rng = Random.new()
		local F = BikeRig.FrameOf(copy)
		local fwd = if F then F.LookVector else primary.CFrame.LookVector
		local right = if F then F.RightVector else primary.CFrame.RightVector
		local by = CrashConfig.BikeBy[kind]
		if by then
			local yaw = rng:NextNumber(-1, 1) * by.Yaw
			local roll = by.Roll * (if rng:NextNumber() < 0.5 then -1 else 1)
			-- ω = −right·Flip: при Flip > 0 верх уходит вперёд (зад через переднее колесо)
			primary.AssemblyLinearVelocity = velocity * by.Keep + Vector3.yAxis * by.Up
			primary.AssemblyAngularVelocity = -right * by.Flip + fwd * roll + Vector3.yAxis * yaw
		else
			local kick = Vector3.new(rng:NextNumber(-0.6, 0.6), 1, rng:NextNumber(-0.6, 0.6)) * CrashConfig.BikeKick
			primary.AssemblyLinearVelocity = velocity * CrashConfig.BikeKeep + kick
			primary.AssemblyAngularVelocity = right * CrashConfig.BikeSpin * (if rng:NextNumber() < 0.5 then -1 else 1)
				+ rng:NextUnitVector() * (CrashConfig.BikeSpin * 0.4)
		end
	end
	Debris:AddItem(copy, CrashConfig.BikeLifetime)
	trove:Add(function()
		task.delay(math.max(0, CrashConfig.BikeLifetime - 0.1), function()
			if copy.Parent then
				copy:Destroy()
			end
		end)
	end)
end

local function finish(s: Session, why: string?)
	if s.Done then
		return
	end
	s.Done = true
	print(("[Crash] session end: %.2f s, torso %.0f studs/s, reason %s"):format(s.T, s.LastSpeed, why or "?"))
	local list = s.Bones.List
	local totals = if s.Stunts then s.Stunts:Totals() else { tumble = 0, airtime = 0, flips = 0 }
	Crash.Stop()
	Crash.Ended:Fire(list, totals)
end

local function onHit(char: Model, hit: Body.Hit)
	CrashCamera.Hit(hit.Power)
	if hit.Power >= CrashConfig.BigHitSpeed then
		fx("Crash", char, hit.Power)
	else
		fx("Land", char, hit.Power)
	end
end

local function step(s: Session, char: Model, dt: number)
	if s.Done then
		return
	end
	s.T += dt
	if not s.Kicked then
		-- второй толчок: к этому кадру суставы точно разорваны и у каждой части своя сборка
		s.Kicked = true
		Launch.Apply(s.Parts, s.Kick)
		if s.Body then
			for p in s.Body.Prev do
				s.Body.Prev[p] = p.AssemblyLinearVelocity
			end
		end
	end
	s.Bones:Step()
	local body = s.Body
	local speed = 0
	if body then
		for _, hit in body:Step(dt) do
			onHit(char, hit)
		end
		speed = body.Torso.AssemblyLinearVelocity.Magnitude
		if s.Stunts then
			s.Stunts:Step(dt, body:Ground(CrashConfig.GroundProbe) ~= nil)
		end
	end
	s.LastSpeed = speed
	s.Rest = if speed < CrashConfig.RestSpeed then s.Rest + dt else 0
	if s.T >= CrashConfig.MaxSeconds then
		finish(s, "max")
	elseif s.T >= CrashConfig.MinSeconds and s.Rest >= CrashConfig.RestHold then
		finish(s, "rest")
	end
end

function Crash.Begin(char: Model, info: { speed: number, velocity: Vector3, angularVelocity: Vector3?, crashType: string? })
	Crash.Stop()
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local trove = Trove.new()
	local velocity = info.velocity or (if root then root.AssemblyLinearVelocity else Vector3.zero)
	local rootCf = if root then root.CFrame else CFrame.identity
	local kind = Launch.Resolve(devType or info.crashType, velocity, rootCf.LookVector, info.angularVelocity)
	devType = nil

	char:SetAttribute("Ragdolled", true)
	char:SetAttribute("CrashType", kind)
	Ragdoll.Enable(char)
	if hum then
		hum.PlatformStand = true
		hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end
	local colliders = Ragdoll.Colliders(char)
	if #colliders > 0 then
		for _, d in char:GetChildren() do
			if d:IsA("BasePart") then
				d.CanCollide = false -- столкновения ведут коллайдеры рига
			end
		end
	end
	if root then
		root.CanCollide = false
	end
	Body.Prepare(char, colliders)
	local parts = Launch.BodyParts(char)
	local kick = Launch.Compute(kind, velocity, rootCf, info.angularVelocity, Random.new())
	Launch.Apply(parts, kick)
	launchBike(char, velocity, kind, trove)
	fx("Crash", char, info.speed)

	local s: Session = {
		Trove = trove,
		Bones = nil :: any,
		Body = Body.new(char, parts),
		Stunts = nil,
		T = 0,
		Rest = 0,
		Done = false,
		Kick = kick,
		Parts = parts,
		Kicked = false,
		LastSpeed = 0,
	}
	local torso = s.Body and s.Body.Torso
	if torso then
		s.Stunts = Stunts.new(char, torso, function(ev)
			Crash.Stunt:Fire(ev)
		end)
		CrashCamera.Begin(torso, char, velocity)
	end
	s.Bones = Bones.new(char, colliders, function(b, part)
		fx("BoneBreak", part, b.name, b.cash)
		Crash.BoneBroken:Fire(b, part)
	end)
	trove:Add(function()
		s.Bones:Destroy()
	end)
	session = s
	trove:Connect(RunService.Heartbeat, function(dt: number)
		step(s, char, dt)
	end)
	trove:Connect(char.AncestryChanged, function()
		if not char.Parent then
			finish(s, "char removed") -- персонаж удалён (респаун) — заканчиваем с тем, что сломали
		end
	end)
end

-- Досрочный конец (рестарт R во время краха): отдаёт сломанные кости и трюки.
function Crash.FinishNow()
	local s = session
	if s then
		finish(s, "FinishNow")
	end
end

function Crash.Stop()
	local s = session
	if not s then
		return
	end
	session = nil
	CrashCamera.Stop()
	s.Trove:Destroy()
end

function Crash.IsActive(): boolean
	return session ~= nil
end

-- Studio: принудительный крах заданного типа обычным путём игры (Ride.ForceCrash → Ride.Crashed → Crash.Begin).
if RunService:IsStudio() then
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("DevForceCrash"):Connect(function()
		local t = player:GetAttribute("DevForceCrash")
		if type(t) ~= "string" or t == "" then
			return
		end
		player:SetAttribute("DevForceCrash", nil)
		local rideModule = script.Parent:FindFirstChild("Ride")
		local ok, Ride = pcall(require, rideModule :: any)
		if ok and Ride and type(Ride.ForceCrash) == "function" then
			devType = t
			Ride.ForceCrash("dev")
			task.delay(1, function()
				devType = nil -- заезд не шёл — сброс
			end)
		else
			warn("[Crash] DevForceCrash: Ride.ForceCrash недоступен")
		end
	end)
end

return Crash
