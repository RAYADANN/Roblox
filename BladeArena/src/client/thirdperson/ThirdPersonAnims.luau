--!strict
-- Анимации 3-го лица: как этот клиент видит ДРУГИХ игроков и ботов. Кунаи в руках (HeldKnives) +
-- анимации тела из данных (BodyAnimator / shared/anims/BodyAnims):
--   «ножи наготове» — всегда поверх стандартной ходьбы/бега; бросок R/L — по CombatClient.RemoteThrown
--   (KnifeThrown, в тот же кадр, что вылет снаряда); перезарядка — атрибут Reloading (Player / модель бота);
--   слайд / бег по стене / перелаз / подъём — атрибут персонажа MoveState (сервер); смерть — рэгдолл сервера.
-- Свой персонаж не трогаем (у себя — вьюмодель). Ничего не реплицирует.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BodyAnims = require(ReplicatedStorage.shared.anims.BodyAnims)
local CombatConfig = require(ReplicatedStorage.shared.config.CombatConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)
local CombatClient = require(script.Parent.Parent.combat.CombatClient)
local BodyAnimator = require(script.Parent.BodyAnimator)
local HeldKnives = require(script.Parent.HeldKnives)

type Entry = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	holder: Instance, -- Player (атрибуты Knives/Reloading) или сама модель бота
	anim: BodyAnimator.Animator,
	knives: HeldKnives.Knives,
	dead: boolean,
	wallSide: number,
	wallCheckAt: number,
	connections: { RBXScriptConnection },
}

local ThirdPersonAnims = {}

local entries: { [Model]: Entry } = {}
local folder: Folder? = nil
local stats = { tracked = 0, throws = 0, reloads = 0, states = {} :: { [string]: number }, lastThrow = "" }
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true

local function knivesFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "HeldKnives3P"
	f.Parent = workspace
	folder = f
	return f
end

local function remove(model: Model)
	local e = entries[model]
	if not e then
		return
	end
	entries[model] = nil
	for _, c in e.connections do
		c:Disconnect()
	end
	e.anim:destroy()
	e.knives:destroy()
	stats.tracked -= 1
end

-- Сторона стены: у ботов атрибут WallSide реплицируется; у игроков его нет — два коротких луча.
local function wallSide(e: Entry): number
	local attr = e.model:GetAttribute("WallSide")
	if type(attr) == "number" and attr ~= 0 then
		return attr
	end
	local now = os.clock()
	if now < e.wallCheckAt then
		return e.wallSide
	end
	e.wallCheckAt = now + 0.1
	wallParams.FilterDescendantsInstances = { e.model, knivesFolder() }
	local cf = e.root.CFrame
	local right = workspace:Raycast(cf.Position, cf.RightVector * 3.5, wallParams)
	local left = workspace:Raycast(cf.Position, -cf.RightVector * 3.5, wallParams)
	if right and (not left or right.Distance <= left.Distance) then
		e.wallSide = 1
	elseif left then
		e.wallSide = -1
	end
	return e.wallSide
end

local function applyMoveState(e: Entry)
	local state = e.model:GetAttribute("MoveState")
	if type(state) ~= "string" then
		state = "Run"
	end
	stats.states[state :: string] = (stats.states[state :: string] or 0) + 1
	if state == "Slide" then
		e.anim:setLoop("slide")
	elseif state == "WallRun" then
		e.anim:setLoop("wallrun", wallSide(e) < 0)
	else
		e.anim:setLoop(nil)
	end
	if state == "Vault" then
		e.anim:play("vault")
	else
		e.anim:stop("vault")
	end
	if state == "Climb" then
		e.anim:play("climb")
	else
		e.anim:stop("climb")
	end
end

local function applyReload(e: Entry)
	if e.holder:GetAttribute("Reloading") == true then
		local clip = BodyAnims.Clips.reload
		e.anim:play("reload", { speed = clip.duration / math.max(CombatConfig.ReloadTime, 0.1) })
		stats.reloads += 1
	else
		e.anim:stop("reload")
	end
end

local function track(model: Model)
	if entries[model] or model == Players.LocalPlayer.Character then
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return
	end
	local player = Players:GetPlayerFromCharacter(model)
	local e: Entry = {
		model = model,
		humanoid = humanoid,
		root = root,
		holder = player or model,
		anim = BodyAnimator.new(model),
		knives = HeldKnives.new(model, knivesFolder()),
		dead = false,
		wallSide = 1,
		wallCheckAt = 0,
		connections = {},
	}
	entries[model] = e
	stats.tracked += 1
	local c = e.connections
	table.insert(c, model:GetAttributeChangedSignal("MoveState"):Connect(function()
		applyMoveState(e)
	end))
	table.insert(c, e.holder:GetAttributeChangedSignal("Reloading"):Connect(function()
		applyReload(e)
	end))
	table.insert(c, model:GetAttributeChangedSignal("KnifeId"):Connect(function()
		e.knives:rebuild()
	end))
	table.insert(c, model:GetAttributeChangedSignal("KnifeFx"):Connect(function()
		e.knives:rebuild()
	end))
	table.insert(c, model:GetAttributeChangedSignal("KnifeSkin"):Connect(function()
		e.knives:rebuild() -- модельный скин (skins_system_v1)
	end))
	-- Внешность может пересобрать части тела после спавна — суставы ищем заново.
	table.insert(c, model.DescendantAdded:Connect(function(d)
		if d:IsA("Motor6D") or d:IsA("AnimationConstraint") then
			e.anim.scanAt = os.clock() + 0.1
		end
	end))
	table.insert(c, humanoid.Died:Connect(function()
		e.dead = true
		e.anim:destroy() -- рэгдолл сервера; ножи остаются в кистях и падают с телом
	end))
	table.insert(c, model.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			remove(model)
		end
	end))
	applyMoveState(e)
	applyReload(e)
end

-- Персонаж/бот может появиться раньше Humanoid — ждём частей коротко.
local function trackSoon(model: Instance)
	if not model:IsA("Model") then
		return
	end
	task.spawn(function()
		local m = model :: Model
		local hum = m:WaitForChild("Humanoid", 5)
		local root = m:WaitForChild("HumanoidRootPart", 5)
		if hum and root and m.Parent then
			track(m)
		end
	end)
end

local function knivesInHand(e: Entry): (number, number)
	local n = e.holder:GetAttribute("Knives")
	if type(n) ~= "number" then
		return 1, 1
	end
	return if n >= 1 then 1 else 0, if n >= 2 then 1 else 0
end

local function onPreSimulation(dt: number)
	local cam = workspace.CurrentCamera
	local camPos = if cam then cam.CFrame.Position else Vector3.zero
	local maxD = BodyAnims.Tune.MaxDistance
	for _, e in entries do
		if e.dead then
			continue
		end
		if e.anim.scanAt > 0 and os.clock() >= e.anim.scanAt then
			e.anim.scanAt = 0
			e.anim:scan()
		end
		if (e.root.Position - camPos).Magnitude > maxD then
			continue
		end
		if e.anim.loopName == "wallrun" then
			e.anim:setLoop("wallrun", wallSide(e) < 0)
		end
		local v = e.root.AssemblyLinearVelocity
		e.anim:step(dt, Vector3.new(v.X, 0, v.Z).Magnitude)
	end
end

local function onPreRender()
	for _, e in entries do
		local r, l = knivesInHand(e)
		if e.anim:isPlaying("reload") then
			r, l = 1, 1 -- на перезарядке руки берут ножи по клипу
		end
		local sr, sl = e.anim:knifeShow("R"), e.anim:knifeShow("L")
		if sr then
			r = math.min(r, sr)
		end
		if sl then
			l = math.min(l, sl)
		end
		e.knives:update(r, l, e.anim:knifeOffset("R"), e.anim:knifeOffset("L"))
	end
end

local started = false
function ThirdPersonAnims.start()
	if started then
		return
	end
	started = true
	local function watchPlayer(p: Player)
		if p == Players.LocalPlayer then
			return
		end
		if p.Character then
			trackSoon(p.Character)
		end
		p.CharacterAdded:Connect(trackSoon)
	end
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	Players.PlayerAdded:Connect(watchPlayer)

	local function watchFolder(f: Instance)
		for _, child in f:GetChildren() do
			trackSoon(child)
		end
		f.ChildAdded:Connect(trackSoon)
	end
	local existing = workspace:FindFirstChild(CombatConfig.ParticipantsFolder)
	if existing then
		watchFolder(existing)
	else
		task.spawn(function()
			local f = workspace:WaitForChild(CombatConfig.ParticipantsFolder, 60)
			if f then
				watchFolder(f)
			end
		end)
	end

	CombatClient.RemoteThrown:Connect(function(shooter: Model, hand: string)
		local e = entries[shooter]
		if not e and shooter.Parent then
			track(shooter)
			e = entries[shooter]
		end
		if e and not e.dead then
			e.anim:play(if hand == "Left" then "throw_L" else "throw_R")
			stats.throws += 1
			stats.lastThrow = `{shooter.Name}:{hand}`
		end
	end)

	RunService.PreSimulation:Connect(onPreSimulation)
	RunService.PreRender:Connect(onPreRender)
	require(script.Parent.ShadowLod).start(CombatConfig.ParticipantsFolder) -- perf-match: тени дальних бойцов
	Logger.info("Anim3P", "third-person anims started")
end

-- Для проверки (execute_luau в Client): сколько участников ведётся, бросков/перезарядок проиграно.
function ThirdPersonAnims.debugStats(): any
	local knives, withJoints = 0, 0
	for _, e in entries do
		for _ in e.knives.hands do
			knives += 1
		end
		if e.anim:hasJoints() then
			withJoints += 1
		end
	end
	return { tracked = stats.tracked, withJoints = withJoints, knifeModels = knives, throws = stats.throws, reloads = stats.reloads, lastThrow = stats.lastThrow, states = stats.states }
end

function ThirdPersonAnims.entries(): { [Model]: any }
	return entries
end

return ThirdPersonAnims
