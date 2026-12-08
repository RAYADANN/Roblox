--!strict
-- Crash (coder-systems, contracts «Крах и кости»): по Ride.Crashed — рэгдолл R15 на клиенте владельца.
--   * Ragdoll.Enable: Motor6D → BallSocket/Hinge с лимитами и трением (риг строит сервер, CharacterService),
--     коллайдеры конечностей; Humanoid → Physics (не встаёт, не борется с физикой). Импульс сохраняет Ride
--     (HRP уже несёт скорость, подскок и кувырок) + доп. кувырок RunConfig.CrashTumble.
--   * Доска: рвём HRP.BoardWeld; у себя прячем оригинал и запускаем локальную копию (без задержки сети);
--     для остальных доску отрывает сервер по RunCrashed (BoardService.Detach).
--   * Кости (Bones): Fx.BoneBreak(part, name, cash) + сигнал BoneBroken.
--   * Конец: тело почти остановилось (CrashRestSpeed CrashRestHold с подряд, не раньше CrashMinSeconds)
--     или CrashMaxSeconds → сигнал Ended(bones).
-- API: Crash.Begin(char, info) / Crash.Stop() / Crash.IsActive(); сигналы Crash.BoneBroken(info, part),
--   Crash.Ended(list). Список костей: { bone, name, part, speed, cash }.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Packages = ReplicatedStorage:WaitForChild("Packages")
local Signal = require(Packages:WaitForChild("Signal"))
local Trove = require(Packages:WaitForChild("Trove"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local Ragdoll = require(Shared:WaitForChild("Ragdoll"))
local Fx = require(Shared:WaitForChild("Fx")) :: any
local Bones = require(script:WaitForChild("Bones"))

local Crash = {}
Crash.BoneBroken = Signal.new() -- (info: Bones.Broken, part: BasePart)
Crash.Ended = Signal.new() -- (bones: { Bones.Broken })

type Session = { Trove: any, Bones: Bones.Bones, T: number, Rest: number, Done: boolean }
local session: Session? = nil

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
local function launchBoard(char: Model, velocity: Vector3, trove: any)
	local root = char:FindFirstChild("HumanoidRootPart")
	local weld = root and root:FindFirstChild("BoardWeld")
	if weld then
		weld:Destroy()
	end
	local board = char:FindFirstChild("Board")
	if not (board and board:IsA("Model")) then
		return
	end
	local copy = board:Clone()
	for _, d in board:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
		end
	end
	local rng = Random.new()
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Massless = false
			d.CanCollide = true
			d.CollisionGroup = "Rider" -- не бьёт своё тело (иначе ложные переломы), но падает на снег
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Weld") and d.Name == "BoardWeld" then
			d:Destroy()
		end
	end
	copy.Name = "CrashBoard"
	copy.Parent = workspace
	local primary = copy.PrimaryPart
	if primary then
		local kick = Vector3.new(rng:NextNumber(-1, 1), 1, rng:NextNumber(-1, 1)) * RunConfig.BoardKick
		primary.AssemblyLinearVelocity = velocity * 0.9 + kick
		primary.AssemblyAngularVelocity = rng:NextUnitVector() * 12
	end
	Debris:AddItem(copy, RunConfig.BoardLifetime)
	trove:Add(function()
		if copy.Parent then
			copy:Destroy()
		end
	end)
end

local function finish(s: Session)
	if s.Done then
		return
	end
	s.Done = true
	local list = s.Bones.List
	Crash.Stop()
	Crash.Ended:Fire(list)
end

function Crash.Begin(char: Model, info: { speed: number, velocity: Vector3, angularVelocity: Vector3?, crashType: string? })
	Crash.Stop()
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local trove = Trove.new()
	local velocity = if root then root.AssemblyLinearVelocity else info.velocity

	char:SetAttribute("Ragdolled", true)
	char:SetAttribute("CrashType", info.crashType or "Generic")
	Ragdoll.Enable(char)
	if hum then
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
		local rng = Random.new()
		local av = info.angularVelocity
		if av then
			-- направление кувырка задаёт Ride (crashType); случайность максимум ±15 %
			root.AssemblyAngularVelocity = av * (1 + rng:NextNumber(-0.15, 0.15))
		else
			root.AssemblyAngularVelocity += rng:NextUnitVector() * (RunConfig.CrashTumble * 0.25)
		end
	end
	launchBoard(char, velocity, trove)
	fx("Crash", char, info.speed)

	local s: Session = {
		Trove = trove,
		Bones = nil :: any,
		T = 0,
		Rest = 0,
		Done = false,
	}
	s.Bones = Bones.new(char, colliders, function(b, part)
		fx("BoneBreak", part, b.name, b.cash)
		Crash.BoneBroken:Fire(b, part)
	end)
	trove:Add(function()
		s.Bones:Destroy()
	end)
	session = s
	local torso = (char:FindFirstChild("UpperTorso") or root) :: BasePart?
	trove:Connect(RunService.Heartbeat, function(dt: number)
		if s.Done then
			return
		end
		s.T += dt
		s.Bones:Step()
		local speed = if torso then torso.AssemblyLinearVelocity.Magnitude else 0
		s.Rest = if speed < RunConfig.CrashRestSpeed then s.Rest + dt else 0
		if s.T >= RunConfig.CrashMaxSeconds or (s.T >= RunConfig.CrashMinSeconds and s.Rest >= RunConfig.CrashRestHold) then
			finish(s)
		end
	end)
	trove:Connect(char.AncestryChanged, function()
		if not char.Parent then
			finish(s) -- персонаж удалён (респаун) — заканчиваем с тем, что сломали
		end
	end)
end

-- Досрочный конец (рестарт R во время краха): отдаёт сломанные кости.
function Crash.FinishNow()
	local s = session
	if s then
		finish(s)
	end
end

function Crash.Stop()
	local s = session
	if not s then
		return
	end
	session = nil
	s.Trove:Destroy()
end

function Crash.IsActive(): boolean
	return session ~= nil
end

local _ = Players
return Crash
