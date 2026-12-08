--!strict
-- ИИ одного бота — конечный автомат: Idle (матч не идёт) / Patrol / Chase / Engage.
-- think() — восприятие и решения ThinkHz раз в секунду; update() — каждый кадр: путь, разворот, броски.
-- Бросает и перезаряжается только через CombatServer (те же темп и обойма, что у игрока).
-- Состояние видно наружу атрибутом BotState (VFX/звук могут показать «заметил»).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BotConfig = require(ReplicatedStorage.shared.config.BotConfig)
local Participants = require(ReplicatedStorage.shared.combat.Participants)
local CombatServer = require(script.Parent.Parent.Parent.combat.CombatServer)
local MapService = require(script.Parent.Parent.MapService)
local BotAim = require(script.Parent.BotAim)
local BotNavigator = require(script.Parent.BotNavigator)
local BotPerception = require(script.Parent.BotPerception)

export type State = "Idle" | "Patrol" | "Chase" | "Engage"

export type Brain = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	head: BasePart,
	nav: BotNavigator.Navigator,
	perception: BotPerception.Perception,
	preset: BotConfig.Preset,
	rng: Random,
	align: AlignOrientation,
	state: State,
	active: boolean,
	target: Model?,
	targetPart: BasePart?,
	visible: boolean,
	seenAt: number,
	lastSeenPos: Vector3?,
	chaseGoal: Vector3?, -- куда идёт после потери цели (последняя точка ± ChaseNoise)
	reactAt: number,
	focusStart: number,
	burstLeft: number,
	nextBurstAt: number,
	nextStrafeAt: number,
	nextThinkAt: number,
}

local BotBrain = {}

-- Кто кого атакует: не больше MaxAttackersPerTarget ботов на одну цель (игрок не «зажат» толпой).
local engaged: { [any]: Model } = setmetatable({}, { __mode = "k" }) :: any

local function crowded(self: any, model: Model): boolean
	local n = 0
	for brain, target in engaged do
		if brain ~= self and target == model then
			n += 1
		end
	end
	return n >= BotConfig.MaxAttackersPerTarget
end

local function setTarget(b: any, target: Model?)
	b.target = target
	engaged[b] = target
end

local function setState(b: Brain, state: State)
	if b.state == state then
		return
	end
	b.state = state
	b.model:SetAttribute("BotState", state)
	local facing = state == "Engage"
	b.align.Enabled = facing
	b.humanoid.AutoRotate = not facing
end

local function newBurst(b: Brain)
	b.burstLeft = b.rng:NextInteger(b.preset.BurstMin, b.preset.BurstMax)
end

function BotBrain.new(model: Model, humanoid: Humanoid, root: BasePart, head: BasePart, seed: number): Brain
	local attachment = Instance.new("Attachment")
	attachment.Name = "BotFacing"
	attachment.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.Responsiveness = BotConfig.TurnResponsiveness
	align.MaxTorque = math.huge
	align.PrimaryAxisOnly = false -- цель — CFrame только с рысканием: бот не заваливается
	align.Enabled = false
	align.Parent = root

	local b: Brain = {
		model = model,
		humanoid = humanoid,
		root = root,
		head = head,
		nav = BotNavigator.new(model, humanoid, root),
		perception = BotPerception.new(model),
		preset = BotConfig.preset(),
		rng = Random.new(seed),
		align = align,
		state = "Idle",
		active = false,
		target = nil,
		targetPart = nil,
		visible = false,
		seenAt = -math.huge,
		lastSeenPos = nil,
		chaseGoal = nil,
		reactAt = 0,
		focusStart = 0,
		burstLeft = 0,
		nextBurstAt = 0,
		nextStrafeAt = 0,
		nextThinkAt = 0,
	}
	newBurst(b)
	model:SetAttribute("BotState", "Idle")
	return b
end

function BotBrain.setActive(b: Brain, active: boolean)
	b.active = active
	if not active then
		setTarget(b, nil)
		b.visible = false
		BotNavigator.stop(b.nav)
		setState(b, "Idle")
	end
end

-- Шум (бросок рядом): без цели — идём проверить.
function BotBrain.hear(b: Brain, position: Vector3, now: number)
	if not b.active or b.state == "Engage" then
		return
	end
	if (position - b.root.Position).Magnitude <= b.preset.HearRadius then
		b.lastSeenPos = position
		b.chaseGoal = nil
		b.seenAt = now
		setState(b, "Chase")
	end
end

local function pickPatrolGoal(b: Brain): Vector3?
	if b.rng:NextNumber() < b.preset.HuntChance then
		local enemies = Participants.listAlive()
		local candidates: { Model } = {}
		for _, m in enemies do
			if m ~= b.model and m:GetAttribute("InLobby") ~= true then -- игрок в лобби — не цель (ui-lobby 22.11)
				table.insert(candidates, m)
			end
		end
		if #candidates > 0 then
			local enemy = candidates[b.rng:NextInteger(1, #candidates)]
			local pivot = enemy:GetPivot().Position
			local angle = b.rng:NextNumber() * math.pi * 2
			local r = b.rng:NextNumber() * BotConfig.HuntNoise
			return pivot + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		end
	end
	local points = MapService.botPoints()
	if #points == 0 then
		return nil
	end
	return points[b.rng:NextInteger(1, #points)]
end

local function engageMove(b: Brain, part: BasePart, now: number)
	local toTarget = part.Position - b.root.Position
	local flat = Vector3.new(toTarget.X, 0, toTarget.Z)
	local dist = flat.Magnitude
	if dist > BotConfig.PreferredRangeMax then
		BotNavigator.moveTo(b.nav, part.Position, now)
		return
	end
	if now < b.nextStrafeAt and not BotNavigator.isIdle(b.nav) then
		return
	end
	local interval = BotConfig.StrafeInterval
	b.nextStrafeAt = now + b.rng:NextNumber(interval[1], interval[2])
	local forward = if dist > 1e-3 then flat / dist else b.root.CFrame.LookVector
	local right = forward:Cross(Vector3.yAxis)
	local side = if b.rng:NextNumber() < 0.5 then -1 else 1
	local step = right * side * BotConfig.StrafeStep
	if dist < BotConfig.PreferredRangeMin then
		step -= forward * BotConfig.StrafeStep
	end
	BotNavigator.moveDirect(b.nav, b.root.Position + step)
	if b.rng:NextNumber() < BotConfig.JumpChancePerSec / BotConfig.ThinkHz then
		b.humanoid.Jump = true
	end
end

local function maybeReload(b: Brain)
	local knives, reloading = CombatServer.getKnives(b.model)
	if not reloading and knives < BotConfig.ReloadBelow then
		CombatServer.Reload(b.model)
	end
end

-- Решения: ThinkHz раз в секунду (вызывает BotManager по расписанию nextThinkAt).
function BotBrain.think(b: Brain, now: number)
	b.nextThinkAt = now + 1 / BotConfig.ThinkHz
	if not b.active then
		return
	end
	local look = b.root.CFrame.LookVector
	local target, part = BotPerception.findTarget(b.perception, b.head.Position, look, b.preset, b.target, function(m)
		return crowded(b, m)
	end)
	b.visible = target ~= nil
	if target and part then
		if target ~= b.target then
			b.reactAt = now + BotAim.reactionDelay(b.preset, b.rng, look, b.head.Position, target, part, now)
			b.focusStart = now
			newBurst(b)
		end
		setTarget(b, target)
		b.targetPart = part
		b.seenAt = now
		b.lastSeenPos = part.Position
		b.chaseGoal = nil
		setState(b, "Engage")
		engageMove(b, part, now)
		return
	end
	setTarget(b, nil)
	b.targetPart = nil
	maybeReload(b)
	if b.lastSeenPos and now - b.seenAt < BotConfig.MemoryTime then
		setState(b, "Chase")
		if not b.chaseGoal then
			-- Человек помнит место неточно: иногда идёт «не туда».
			local angle = b.rng:NextNumber() * math.pi * 2
			local r = b.rng:NextNumber() * b.preset.ChaseNoise
			b.chaseGoal = (b.lastSeenPos :: Vector3) + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
		end
		BotNavigator.moveTo(b.nav, b.chaseGoal :: Vector3, now)
		return
	end
	b.lastSeenPos = nil
	b.chaseGoal = nil
	setState(b, "Patrol")
	if BotNavigator.isIdle(b.nav) then
		local goal = pickPatrolGoal(b)
		if goal then
			BotNavigator.moveTo(b.nav, goal, now)
		end
	end
end

local function tryThrow(b: Brain, part: BasePart, now: number)
	if now < b.reactAt or now < b.nextBurstAt or not CombatServer.canThrow(b.model) then
		return
	end
	-- Бросает, только когда корпус развёрнут к цели (как игрок: сначала навестись, потом бросок).
	local look = b.root.CFrame.LookVector
	local flat = Vector3.new(part.Position.X - b.root.Position.X, 0, part.Position.Z - b.root.Position.Z)
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 1e-3 and flatLook.Magnitude > 1e-3 then
		if flatLook.Unit:Dot(flat.Unit) < math.cos(math.rad(b.preset.FireConeDeg)) then
			return
		end
	end
	local origin = b.head.Position
	local focus = (now - b.focusStart) / math.max(b.preset.FocusTime, 1e-3)
	local direction = BotAim.direction(origin, part, b.preset, focus, b.rng)
	local ok = CombatServer.Throw(b.model, origin, direction)
	if not ok then
		return
	end
	b.burstLeft -= 1
	-- Внутри серии — пауза ShotGap (человек целится между бросками, а не «очередью» с темпом обоймы).
	b.nextBurstAt = now + b.preset.ShotGap * b.rng:NextNumber(0.85, 1.2)
	if b.burstLeft <= 0 then
		b.nextBurstAt = now + b.preset.BurstPause * b.rng:NextNumber(0.8, 1.25)
		newBurst(b)
		if b.rng:NextNumber() < b.preset.ForgetChance then
			-- «Забыл» цель: следующий think найдёт её заново (если видна) — с новой реакцией.
			setTarget(b, nil)
			b.visible = false
		end
	end
end

-- Каждый кадр: путь, разворот к цели, броски.
function BotBrain.update(b: Brain, now: number)
	BotNavigator.update(b.nav, now)
	if b.state ~= "Engage" then
		return
	end
	local part = b.targetPart
	if not part or not part.Parent or not b.visible then
		return
	end
	local pos = b.root.Position
	local aim = Vector3.new(part.Position.X, pos.Y, part.Position.Z)
	if (aim - pos).Magnitude > 1e-3 then
		b.align.CFrame = CFrame.lookAt(pos, aim).Rotation
	end
	tryThrow(b, part, now)
end

function BotBrain.destroy(b: Brain)
	b.active = false
	setTarget(b, nil)
	BotNavigator.stop(b.nav)
	b.align:Destroy()
end

return BotBrain
