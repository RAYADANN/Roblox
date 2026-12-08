--!strict
-- Crash (coder-crash v2, GDD §4-bis «Падение v2»; contracts «Крах и кости»): по Ride.Crashed — зрелищный рэгдолл
-- R15 на клиенте владельца.
--   * Ragdoll.Enable (суставы с лимитами, коллайдеры) → Body.Prepare (скользкие упругие коллайдеры, ничего не
--     Anchored) → Launch: вылет по типу (сальто назад на зацепе заднего канта и т. д.), скорость и вращение
--     ставятся КАЖДОЙ части тела (после разрыва суставов у каждой своя сборка) и ещё раз через кадр.
--   * Body.Step каждый кадр: лёгкая гравитация, докрутка в кувырки вниз, защита от пролёта сквозь склон, удары
--     (тряска CrashCamera + Fx.Land / Fx.Crash).
--   * Доска: рвём HRP.BoardWeld; у себя прячем оригинал и запускаем крутящуюся копию (зацеп канта — доска
--     «встаёт»); остальным доску отрывает сервер по RunCrashed (BoardService.Detach).
--   * SKI v1 (coder-ride 15.11, GDD §5): лыжи и палки (Ride/Skis, сварки HRP.SkiWeldL/R, PoleWeldL/R) отстёгиваются
--     по отдельности: каждая с шансом по скорости (CrashConfig.SkiRelease*) улетает физической частью с импульсом и
--     вертушкой, не отстёгнутая остаётся на ботинке / в руке (приварена к стопе / кисти). Улетели все четыре →
--     бонус YARD SALE (TrickConfig.YardSalePoints → Stunt «YardSale», totals.yardSale). Снежная доска сервера
--     в SKI скрыта: её копию не запускаем, только рвём сварку.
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
local TrickConfig = require(Shared:WaitForChild("TrickConfig")) :: any
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Signal = require(Packages:WaitForChild("Signal"))
local Trove = require(Packages:WaitForChild("Trove"))
local Ragdoll = require(Shared:WaitForChild("Ragdoll"))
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

-- Локальная летящая копия доски; оригинал скрыт у себя (сервер оторвёт его для остальных).
local function launchBoard(char: Model, velocity: Vector3, edgeCatch: boolean, trove: any)
	local root = char:FindFirstChild("HumanoidRootPart")
	local weld = root and root:FindFirstChild("BoardWeld")
	if weld then
		weld:Destroy()
	end
	local board = char:FindFirstChild("Board")
	if not (board and board:IsA("Model")) then
		return
	end
	if char:FindFirstChild("Skis") then
		return -- SKI: the server snowboard is hidden here; the skis fly instead (launchSkis)
	end
	local copy = board:Clone()
	for _, d in board:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	local props = PhysicalProperties.new(0.7, CrashConfig.BoardFriction, CrashConfig.BoardElasticity, 20, 5)
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = false
			d.CanCollide = true
			d.CollisionGroup = "Rider" -- не бьёт своё тело (иначе ложные переломы), но падает на снег
			d.CustomPhysicalProperties = props
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Weld") and d.Name == "BoardWeld" then
			d:Destroy()
		end
	end
	copy.Name = "CrashBoard"
	copy.Parent = workspace
	local primary = copy.PrimaryPart
	CrashCamera.SetBoard(primary) -- coder-crashcam: дрон держит доску в кадре, лучи камеры её не видят
	if primary then
		local rng = Random.new()
		local keep = if edgeCatch then CrashConfig.BoardKeepEdge else CrashConfig.BoardKeep
		local kick = Vector3.new(rng:NextNumber(-0.6, 0.6), 1, rng:NextNumber(-0.6, 0.6)) * CrashConfig.BoardKick
		primary.AssemblyLinearVelocity = velocity * keep + kick
		-- вертушка вокруг длинной оси доски (X) + кувырок
		local long = primary.CFrame.RightVector
		primary.AssemblyAngularVelocity = long * CrashConfig.BoardSpin * (if rng:NextNumber() < 0.5 then -1 else 1)
			+ rng:NextUnitVector() * (CrashConfig.BoardSpin * 0.4)
	end
	Debris:AddItem(copy, CrashConfig.MaxSeconds + 2)
	trove:Add(function()
		if copy.Parent then
			copy:Destroy()
		end
	end)
end

-- SKI v1: skis and poles come off one by one. Returns true when all four flew (YARD SALE) and the first flying piece.
local SKI_UNITS = {
	{ Name = "SkiL", Weld = "SkiWeldL", Body = "LeftFoot", Pole = false },
	{ Name = "SkiR", Weld = "SkiWeldR", Body = "RightFoot", Pole = false },
	{ Name = "PoleL", Weld = "PoleWeldL", Body = "LeftHand", Pole = true },
	{ Name = "PoleR", Weld = "PoleWeldR", Body = "RightHand", Pole = true },
}
local function launchSkis(char: Model, velocity: Vector3, kind: string, trove: any): (boolean, BasePart?)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return false, nil
	end
	local rng = Random.new()
	local speed = velocity.Magnitude
	local base = math.clamp((speed - CrashConfig.SkiReleaseSpeedLo) / (CrashConfig.SkiReleaseSpeedHi - CrashConfig.SkiReleaseSpeedLo), 0, 1)
	local violent = kind == "EdgeCatch" or kind == "EdgeCatchHeel" or kind == "EdgeCatchToe" or kind == "OverNose" or kind == "Impact"
	local flying: Model? = nil
	local flown, total, first = 0, 0, nil :: BasePart?
	local props = PhysicalProperties.new(0.5, CrashConfig.SkiFriction, CrashConfig.SkiElasticity, 20, 5)
	for _, u in SKI_UNITS do
		local weld = root:FindFirstChild(u.Weld)
		local part = weld and weld:IsA("Weld") and weld.Part1
		if not part then
			continue
		end
		total += 1
		local chance = math.max(base, if u.Pole then CrashConfig.PoleReleaseMin else CrashConfig.SkiReleaseMin)
			+ (if violent then CrashConfig.SkiReleaseEdgeBonus else 0)
		local cf = part.CFrame
		weld:Destroy()
		if rng:NextNumber() >= chance then
			-- stays on: welded to the boot / the hand, rides the ragdoll (massless, no collisions)
			local body = char:FindFirstChild(u.Body)
			if body and body:IsA("BasePart") then
				part.CFrame = cf
				local w = Instance.new("WeldConstraint")
				w.Name = "SkiStay"
				w.Part0, w.Part1 = body, part
				w.Parent = part
			end
			continue
		end
		flown += 1
		if not flying then
			flying = Instance.new("Model")
			flying.Name = "CrashSkis"
			flying.Parent = workspace
			local f = flying
			trove:Add(function()
				if f.Parent then
					f:Destroy()
				end
			end)
			Debris:AddItem(f, CrashConfig.MaxSeconds + 2)
		end
		-- the unit: the part itself (placeholder) or its own Model (an asset unit); decoration goes along
		local holder = part.Parent
		local unit: Instance = if holder and holder:IsA("Model") and holder.Name == u.Name then holder else part
		unit.Parent = flying
		local list = unit:GetDescendants()
		table.insert(list, unit)
		for _, p in list do
			if p:IsA("BasePart") then
				p.Massless = p ~= part
				p.CanCollide = p == part
				p.CollisionGroup = "Rider" -- never hits its own body (false bones), lands on the snow
			end
		end
		part.CustomPhysicalProperties = props
		local kick = if u.Pole then CrashConfig.PoleKick else CrashConfig.SkiKick
		local spin = if u.Pole then CrashConfig.PoleSpin else CrashConfig.SkiSpin
		part.AssemblyLinearVelocity = velocity * CrashConfig.SkiKeep
			+ Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.6, 1.2), rng:NextNumber(-1, 1)) * kick
		part.AssemblyAngularVelocity = rng:NextUnitVector() * spin
		first = first or part
	end
	return total == 4 and flown == 4, first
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
	launchBoard(char, velocity, kind == "EdgeCatchHeel" or kind == "EdgeCatchToe", trove)
	local yardSale, flyingSki = launchSkis(char, velocity, kind, trove)
	if flyingSki then
		CrashCamera.SetBoard(flyingSki) -- the drone keeps a flying ski in frame (like the board)
	end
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
		if yardSale then
			s.Stunts:YardSalePaid(TrickConfig.YardSalePoints or 0)
		end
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
