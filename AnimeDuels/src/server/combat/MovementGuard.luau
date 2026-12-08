--!strict
-- Серверная проверка перемещения игроков (GDD §5): скорость, телепорт, высота, полёт → откат позиции.
-- Повторы считает Ctx.violation → кик. Боты не проверяются (их двигает сервер).

local Players = game:GetService("Players")
local AntiCheatConfig = require(script.Parent.AntiCheatConfig)
local Combatants = require(script.Parent.Combatants)
local Ctx = require(script.Parent.Ctx)

type Rec = Combatants.Rec
type State = {
	model: Model?,
	lastPos: Vector3?,
	lastT: number,
	groundPos: Vector3?,
	airSince: number?,
	allowDist: number,
	allowRise: number,
	allowUntil: number,
	graceUntil: number,
}

local MovementGuard = {}

local states: { [Rec]: State } = {}
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true

local function stateOf(rec: Rec): State
	local s = states[rec]
	if s == nil then
		s = { model = nil, lastPos = nil, lastT = 0, groundPos = nil, airSince = nil, allowDist = 0, allowRise = 0, allowUntil = 0, graceUntil = 0 }
		states[rec] = s
	end
	return s
end

-- Разрешить лишнее перемещение (техники). Суммируется, если активно.
function MovementGuard.allow(rec: Rec, extraDistance: number, extraRise: number, seconds: number)
	local s = stateOf(rec)
	local now = os.clock()
	if now > s.allowUntil then
		s.allowDist, s.allowRise = 0, 0
	end
	s.allowDist += extraDistance
	s.allowRise = math.max(s.allowRise, extraRise)
	s.allowUntil = math.max(s.allowUntil, now + seconds)
end

-- Сервер сам переместил персонажа (телепорт на арену/в лобби): забыть прошлую позицию.
function MovementGuard.grace(rec: Rec, seconds: number)
	local s = stateOf(rec)
	s.graceUntil = os.clock() + seconds
	s.lastPos, s.groundPos, s.airSince = nil, nil, nil
end

function MovementGuard.forget(rec: Rec)
	states[rec] = nil
end

local function jumpHeight(hum: Humanoid): number
	if hum.UseJumpPower then
		return hum.JumpPower ^ 2 / (2 * workspace.Gravity)
	end
	return hum.JumpHeight
end

local function rollback(root: BasePart, to: Vector3)
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.new(to) * root.CFrame.Rotation
end

local function check(rec: Rec, now: number)
	local root = Combatants.root(rec)
	local hum = Combatants.humanoid(rec)
	if root == nil or hum == nil or hum.Health <= 0 or root.Anchored then
		return
	end
	local s = stateOf(rec)
	if s.model ~= rec.model then
		s.model = rec.model
		s.lastPos, s.groundPos, s.airSince = nil, nil, nil
	end
	local pos = root.Position
	if now < s.graceUntil or s.lastPos == nil then
		s.lastPos, s.lastT, s.groundPos = pos, now, pos
		return
	end
	local lastPos = s.lastPos :: Vector3
	local allowed = now <= s.allowUntil
	local dt = math.max(now - s.lastT, 1 / 60)
	local delta = pos - lastPos
	local horiz = Vector3.new(delta.X, 0, delta.Z).Magnitude
	local extra = if allowed then s.allowDist else 0
	local maxH = hum.WalkSpeed * AntiCheatConfig.SpeedMultiplier * dt + AntiCheatConfig.SpeedSlack + extra
	if horiz > maxH then
		local reason = if horiz > AntiCheatConfig.TeleportDistance + extra then "teleport" else "speed"
		rollback(root, lastPos)
		Ctx.violation(rec, "move", reason)
		s.lastT = now
		return
	end
	groundParams.FilterDescendantsInstances = Combatants.models()
	-- сфера, а не луч: стоя на краю детали, игрок не должен считаться «в воздухе»
	local grounded = workspace:Spherecast(pos, 1.2, Vector3.new(0, -4.2, 0), groundParams) ~= nil
	if grounded then
		s.groundPos, s.airSince = pos, nil
	else
		s.airSince = s.airSince or now
		local ground = s.groundPos or pos
		local maxRise = jumpHeight(hum) + AntiCheatConfig.RiseSlack + (if allowed then s.allowRise else 0)
		local hover = now - (s.airSince :: number) > AntiCheatConfig.MaxAirTime + (if allowed then 1.5 else 0) and delta.Y >= -0.2
		if pos.Y - ground.Y > maxRise or hover then
			rollback(root, ground)
			Ctx.violation(rec, "move", if hover then "fly" else "height")
			s.lastPos, s.lastT, s.airSince = ground, now, nil
			return
		end
	end
	s.lastPos, s.lastT = pos, now
end

function MovementGuard.start()
	Players.PlayerRemoving:Connect(function(player)
		local rec = Combatants.get(player)
		if rec then
			states[rec] = nil
		end
	end)
	task.spawn(function()
		local period = 1 / AntiCheatConfig.MoveCheckHz
		while true do
			task.wait(period)
			local now = os.clock()
			for _, rec in Combatants.all() do
				if rec.kind == "Player" and rec.alive then
					check(rec, now)
				end
			end
		end
	end)
end

return MovementGuard
