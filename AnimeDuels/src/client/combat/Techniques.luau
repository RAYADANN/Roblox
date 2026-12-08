--!strict
-- Клиентская часть техник: предсказание движения своего персонажа (у клиента сетевое
-- владение своим телом, сервер проверяет скорость/телепорт — GDD §5) + Fx-вызов каста.
-- Эффект на других (Ink Veil: затемнение) решает сервер и присылает CombatEvent.Technique.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local Fx = require(ReplicatedStorage.shared.vfx.Fx)

local Techniques = {}

-- origin техник — «грудь» персонажа, как у сервера (World.chest: корень + 1.2 по Y).
local CHEST_OFFSET = Vector3.new(0, 1.2, 0)

export type CastResult = {
	ok: boolean,
	origin: Vector3,
	dir: Vector3,
	undo: () -> (),
}

local function parts(character: Model): (Humanoid?, BasePart?)
	local hum = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return hum, root
	end
	return hum, nil
end

-- Shadow Step: мгновенный рывок на dashDistance по направлению движения (или взгляда),
-- упирается в стены (рейкаст), не проходит сквозь них.
local function shadowStep(character: Model, aimDir: Vector3): CastResult?
	local def = TechniqueConfig.ShadowStep
	local hum, root = parts(character)
	if hum == nil or root == nil then
		return nil
	end
	local move = hum.MoveDirection
	local flatAim = Vector3.new(aimDir.X, 0, aimDir.Z)
	local dir = if move.Magnitude > 0.1
		then move.Unit
		elseif flatAim.Magnitude > 1e-3 then flatAim.Unit
		else root.CFrame.LookVector
	local dist = def.dashDistance or 14
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(root.Position, dir * dist, params)
	local travel = if hit then math.max(0, hit.Distance - 1.5) else dist
	local start = root.CFrame
	Fx.Technique("ShadowStep", "Cast", character, { from = start.Position })
	root.CFrame = start + dir * travel
	Fx.Technique("ShadowStep", "End", character, { to = root.Position })
	return {
		ok = true,
		origin = start.Position + CHEST_OFFSET,
		-- только единичное направление: сервер (InputGate) отклоняет |dir| > 1.5 как "vector"
		dir = dir,
		undo = function()
			-- откат при Rejected: сервер всё равно вернёт позицию, тут — чтобы не было рывка туда-обратно
			if root.Parent then
				root.CFrame = start
			end
		end,
	}
end

-- Wind Leap: прыжок ×jumpMultiplier высоты, затем медленное падение slowFallTime.
local function windLeap(character: Model, _aimDir: Vector3): CastResult?
	local def = TechniqueConfig.WindLeap
	local hum, root = parts(character)
	if hum == nil or root == nil then
		return nil
	end
	local g = workspace.Gravity
	local baseHeight = if hum.UseJumpPower then (hum.JumpPower * hum.JumpPower) / (2 * g) else hum.JumpHeight
	local vy = CombatLogic.jumpVelocity(baseHeight * (def.jumpMultiplier or 2.5), g)
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	Fx.Technique("WindLeap", "Cast", character, nil)

	-- медленное падение: после вершины гасим часть гравитации силой вверх
	local att = Instance.new("Attachment")
	att.Parent = root
	local force = Instance.new("VectorForce")
	force.Attachment0 = att
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.zero
	force.Parent = root
	local fallLeft = def.slowFallTime or 1
	local scale = def.slowFallGravityScale or 0.3
	local conn: RBXScriptConnection? = nil
	local cleaned = false
	local function cleanup()
		if cleaned then
			return
		end
		cleaned = true
		if conn then
			conn:Disconnect()
		end
		att:Destroy()
		force:Destroy()
		Fx.Technique("WindLeap", "End", character, nil)
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		if root.Parent == nil or hum.Health <= 0 then
			cleanup()
			return
		end
		if root.AssemblyLinearVelocity.Y < 0 then
			fallLeft -= dt
			force.Force = Vector3.new(0, root.AssemblyMass * g * (1 - scale), 0)
			if fallLeft <= 0 or hum.FloorMaterial ~= Enum.Material.Air then
				cleanup()
			end
		end
	end)
	task.delay(4, cleanup)
	return {
		ok = true,
		origin = root.Position + CHEST_OFFSET,
		dir = Vector3.yAxis,
		undo = cleanup,
	}
end

-- Ink Veil: бросок сгустка — летит и решается на сервере. Клиент: только каст-эффект.
local function inkVeil(character: Model, aimDir: Vector3): CastResult?
	local _, root = parts(character)
	if root == nil then
		return nil
	end
	Fx.Technique("InkVeil", "Cast", character, { dir = aimDir })
	return { ok = true, origin = root.Position + CHEST_OFFSET, dir = aimDir, undo = function() end }
end

local HANDLERS: { [string]: (Model, Vector3) -> CastResult? } = {
	ShadowStep = shadowStep,
	WindLeap = windLeap,
	InkVeil = inkVeil,
}

function Techniques.cast(id: string, character: Model, aimDir: Vector3): CastResult?
	local h = HANDLERS[id]
	if h == nil then
		return nil
	end
	return h(character, aimDir)
end

function Techniques.supported(id: string): boolean
	return HANDLERS[id] ~= nil
end

return Techniques
