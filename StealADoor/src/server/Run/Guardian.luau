--!strict
-- Guardian (coder-core): хранитель мира — серверный NPC (GDD §4–§5, §11). Прямой маршрут: Humanoid:MoveTo к цели
-- каждый тик (PathfindingService не нужен). Сетевой владелец — сервер. Игнорирует всех, кроме несущего лутбокс.
-- Модель: ReplicatedStorage.Assets.Guardians.<World> (Model + HumanoidRootPart + Humanoid или AnimationController) или заглушка.
-- Анимации (если есть): Assets.Anims.<World>Sleep|Idle|Wake|Run|Hit (сервер, реплицируются; фолбэки — ANIM);
-- <World>Cutscene играет клиент в кат-сцене. Состояния (атрибут модели State + GuardianState): Idle → Wake → Chase →
-- Hit / Stop → Return → Idle. Скорость погони = WalkSpeedFromStat(рек. скорость двери) × (1 ± SpeedSpread мира).
-- Run подстраивает темп под WalkSpeed (RunAnimSpeed = базовая скорость клипа). Удар Hit засчитывается на маркере
-- Impact клипа (onImpact), до него хранитель тянется к цели; нет клипа/маркера — сразу / через HitImpactMax.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldConfig = require(Shared:WaitForChild("WorldConfig"))
local DoorConfig = require(Shared:WaitForChild("DoorConfig"))
local Types = require(script.Parent.Parent:WaitForChild("Doors"):WaitForChild("Types"))

type Door = Types.Door

local G = WorldConfig.Guardian
local rng = Random.new()

local Guardian = {}
Guardian.__index = Guardian

export type State = "Idle" | "Wake" | "Chase" | "Hit" | "Return" | "Stop"

export type Guardian = typeof(setmetatable(
	{} :: {
		Model: Model,
		Hum: Humanoid,
		Root: BasePart,
		Spawn: CFrame,
		World: string,
		BaseSpeed: number, -- WalkSpeed от рекомендуемого стата двери
		Spread: number,
		State: State,
		Target: BasePart?,
		Until: number, -- для Wake/Hit/Stop: когда перейти дальше
		Lunge: BasePart?, -- Hit до маркера Impact: тянемся к пойманному
		StuckAt: number, -- os.clock() следующей проверки «застрял»
		StuckPos: Vector3,
		Tracks: { [string]: AnimationTrack },
		Animator: Animator,
		OnState: (State) -> (),
	},
	Guardian
))

function Guardian.Setup()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(G.CollisionGroup)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(G.CollisionGroup, "Ragdoll", false)
	end)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(G.PassGroup)
	end)
	pcall(function()
		PhysicsService:CollisionGroupSetCollidable(G.CollisionGroup, G.PassGroup, false)
	end)
end

-- Пьедестал стоит между спавном хранителя и игроком: прямой MoveTo упирался в него (баг tester_fullrun: хранитель
-- «стоит» в 10 studs). Пьедестал (Part или Model «Pedestal» целиком) — в PassGroup: хранитель сквозь, игроки — нет.
local function passPedestal(top: BasePart)
	local parent = top.Parent
	local root: Instance = if parent and parent:IsA("Model") and parent.Name == "Pedestal" then parent else top
	local list: { Instance } = root:GetDescendants()
	table.insert(list, root)
	for _, d in list do
		if d:IsA("BasePart") then
			d.CollisionGroup = G.PassGroup
		end
	end
end

local function stub(worldId: string): Model
	local info = WorldConfig.ById[worldId] or WorldConfig.List[1]
	local m = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = G.StubSize
	root.Color = info.Color:Lerp(Color3.new(0, 0, 0), 0.3)
	root.Parent = m
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 0.1
	hum.Parent = m
	m.PrimaryPart = root
	return m
end

-- 3d-модель: Model с Humanoid ИЛИ AnimationController и частью HumanoidRootPart (иначе PrimaryPart с этим именем).
-- Без Humanoid — добавляем Humanoid для ходьбы (MoveTo); анимации тогда идут через Animator AnimationController.
local function rootOf(m: Model): BasePart?
	local r = m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function fromAsset(src: Model): Model?
	local hasHum = src:FindFirstChildOfClass("Humanoid") ~= nil
	local hasCtrl = src:FindFirstChildOfClass("AnimationController") ~= nil
	if not rootOf(src) or not (hasHum or hasCtrl) then
		warn(("[Guardian] Assets.Guardians.%s: need HumanoidRootPart + Humanoid/AnimationController — using stub"):format(src.Name))
		return nil
	end
	local m = src:Clone()
	local root = rootOf(m) :: BasePart
	m.PrimaryPart = root
	if not hasHum then
		local cf, size = m:GetBoundingBox()
		local hum = Instance.new("Humanoid")
		hum.RigType = Enum.HumanoidRigType.R15
		-- R15: низ root над землёй = HipHeight → ноги на земле
		hum.HipHeight = math.max(0, (root.Position.Y - root.Size.Y / 2) - (cf.Position.Y - size.Y / 2))
		hum.Parent = m
	end
	return m
end

local function make(worldId: string): Model
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Guardians")
	local src = folder and folder:FindFirstChild(worldId)
	local m = if src and src:IsA("Model") then fromAsset(src) else nil
	return m or stub(worldId)
end

local function anim(name: string): Animation?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = assets and assets:FindFirstChild("Anims")
	local a = folder and folder:FindFirstChild(name)
	return if a and a:IsA("Animation") then a else nil
end

-- Animator: у AnimationController (3d-риг) — его, иначе у Humanoid. Создаётся, если нет.
local function animatorOf(model: Model, hum: Humanoid): Animator
	local owner: Instance = model:FindFirstChildOfClass("AnimationController") or hum
	local a = owner:FindFirstChildOfClass("Animator")
	if a then
		return a
	end
	local n = Instance.new("Animator")
	n.Parent = owner
	return n
end

function Guardian.new(door: Door, onState: (State) -> ()): Guardian
	local model = make(door.World)
	model.Name = "Guardian"
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CollisionGroup = G.CollisionGroup
		end
	end
	-- низ bounding box — на SpawnLift над центром GuardianSpawn (pivot 3d-модели может быть где угодно)
	local spawnCF = door.Parts.GuardianSpawn.CFrame
	model:PivotTo(spawnCF)
	local bb, size = model:GetBoundingBox()
	local start = spawnCF + Vector3.new(0, spawnCF.Position.Y + G.SpawnLift - (bb.Position.Y - size.Y / 2), 0)
	model:PivotTo(start)
	model:SetAttribute("World", door.World)
	model:SetAttribute("Base", door.Base)
	model.Parent = door.Copy
	passPedestal(door.Parts.Pedestal)
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	local self = setmetatable({
		Model = model,
		Hum = hum,
		Root = root,
		Spawn = start,
		World = door.World,
		BaseSpeed = DoorConfig.WalkSpeedFromStat(door.RecSpeed),
		Spread = (WorldConfig.ById[door.World] or WorldConfig.List[1]).SpeedSpread,
		State = "Idle" :: State,
		Target = nil :: BasePart?,
		Until = 0,
		Lunge = nil :: BasePart?,
		StuckAt = 0,
		StuckPos = start.Position,
		Tracks = {},
		Animator = animatorOf(model, hum),
		OnState = onState,
	}, Guardian)
	hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		self:_runRate()
	end)
	self:_set("Idle")
	return self
end

-- Темп бега = WalkSpeed / базовая скорость клипа Run (иначе лапы «буксуют» или скользят).
function Guardian._runRate(self: Guardian)
	local t = self.Tracks.Run
	if t and t.IsPlaying then
		t:AdjustSpeed(self.Hum.WalkSpeed / G.RunAnimSpeed)
	end
end

-- Играет первую найденную анимацию <World><key> из списка ключей (фолбэк Sleep→Idle и т.п.). Нет ни одной — стоп.
function Guardian._play(self: Guardian, keys: { string }): AnimationTrack?
	local key: string? = nil
	for _, k in keys do
		if self.Tracks[k] or anim(self.World .. k) then
			key = k
			break
		end
	end
	for k, t in self.Tracks do
		if k ~= key then
			t:Stop(0.2)
		end
	end
	if not key then
		return nil
	end
	local track = self.Tracks[key]
	if not track then
		local t = self.Animator:LoadAnimation(anim(self.World .. key) :: Animation)
		self.Tracks[key] = t
		track = t
	end
	if not track.IsPlaying then
		track:Play(0.2)
	end
	if key == "Run" then
		self:_runRate()
	end
	return if key == keys[1] then track else nil -- фолбэк-клип (Idle вместо Hit) маркеров не имеет
end

-- Idle у пьедестала = сон (Sleep); Wake — пробуждение (~WakeDelay), потом Run. Stop (сейф-зона) — бодрый Idle.
local ANIM: { [State]: { string } } = {
	Idle = { "Sleep", "Idle" },
	Wake = { "Wake", "Idle" },
	Chase = { "Run" },
	Hit = { "Hit", "Idle" },
	Return = { "Run" },
	Stop = { "Idle" },
}

function Guardian._set(self: Guardian, state: State): AnimationTrack?
	self.State = state
	self.Lunge = nil
	self.StuckAt = os.clock() + G.StuckCheck
	self.StuckPos = self.Root.Position
	self.Model:SetAttribute("State", state)
	local track = self:_play(ANIM[state])
	self.OnState(state)
	return track
end

-- Взял лутбокс → проснулся, через WakeDelay погоня.
function Guardian.Wake(self: Guardian, target: BasePart)
	self.Target = target
	self.Hum.WalkSpeed = self.BaseSpeed * (1 + rng:NextNumber(-self.Spread, self.Spread))
	self.Until = os.clock() + G.WakeDelay
	self:_set("Wake")
	self.Hum:MoveTo(self.Root.Position) -- стоит, рычит
end

-- Сейф-зона: остановиться, затем вернуться.
function Guardian.Stop(self: Guardian)
	self.Target = nil
	self.Until = os.clock() + G.ReturnDelay
	self.Hum:MoveTo(self.Root.Position)
	self:_set("Stop")
end

-- Поймал: удар (onImpact — на маркере Impact клипа Hit, ровно один раз), затем возврат.
function Guardian.Hit(self: Guardian, onImpact: (() -> ())?)
	local victim = self.Target
	self.Target = nil
	self.Until = os.clock() + G.ReturnDelay
	self.Hum:MoveTo(self.Root.Position)
	local track = self:_set("Hit")
	if not onImpact then
		return
	end
	local fired = false
	local conn: RBXScriptConnection? = nil
	local function impact()
		if fired then
			return
		end
		fired = true
		if conn then
			conn:Disconnect()
		end
		if self.State == "Hit" then
			self.Lunge = nil
			self.Hum:MoveTo(self.Root.Position)
		end
		onImpact()
	end
	if not track then
		impact()
		return
	end
	self.Lunge = victim
	conn = track:GetMarkerReachedSignal("Impact"):Connect(impact)
	task.delay(G.HitImpactMax, impact)
end

-- Может ли поймать игрока в точке pos (только в погоне).
function Guardian.CanCatch(self: Guardian, pos: Vector3): boolean
	if self.State ~= "Chase" then
		return false
	end
	local d = pos - self.Root.Position
	return Vector3.new(d.X, 0, d.Z).Magnitude <= G.CatchRange
end

-- Погоня/возврат: за StuckCheck сдвинулся меньше StuckMove (уткнулся в декор/ступеньку) — прыжок.
function Guardian._unstick(self: Guardian, goal: Vector3)
	local t = os.clock()
	if t < self.StuckAt then
		return
	end
	local pos = self.Root.Position
	local moved = Vector3.new(pos.X - self.StuckPos.X, 0, pos.Z - self.StuckPos.Z).Magnitude
	local left = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z).Magnitude
	if moved < G.StuckMove and left > G.CatchRange then
		self.Hum.Jump = true
	end
	self.StuckAt, self.StuckPos = t + G.StuckCheck, pos
end

function Guardian.Update(self: Guardian)
	local root, t = self.Root, os.clock()
	if root.Position.Y < self.Spawn.Position.Y - G.FallReset then
		self.Model:PivotTo(self.Spawn)
	end
	local s = self.State
	if s == "Wake" and t >= self.Until then
		self:_set("Chase")
	elseif s == "Chase" then
		local target = self.Target
		if target and target.Parent then
			self.Hum:MoveTo(target.Position)
			self:_unstick(target.Position)
		else
			self:Stop()
		end
	elseif s == "Hit" and self.Lunge then
		local v = self.Lunge :: BasePart
		self.Hum:MoveTo(if v.Parent then v.Position else root.Position)
		if t >= self.Until then
			self:_set("Return")
		end
	elseif (s == "Hit" or s == "Stop") and t >= self.Until then
		self:_set("Return")
	elseif s == "Return" then
		local d = self.Spawn.Position - root.Position
		if Vector3.new(d.X, 0, d.Z).Magnitude <= G.ArriveRange then
			self.Hum:MoveTo(root.Position)
			self.Model:PivotTo(self.Spawn)
			self:_set("Idle")
		else
			self.Hum:MoveTo(self.Spawn.Position)
			self:_unstick(self.Spawn.Position)
		end
	end
end

function Guardian.Destroy(self: Guardian)
	self.Model:Destroy()
end

return Guardian
