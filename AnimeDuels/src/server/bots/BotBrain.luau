--!strict
-- Мозг бота: восприятие (луч + дальность, без знания сквозь стены), реакция, ошибка прицела,
-- решения несколько раз в секунду. Действия идут как input-структуры CombatInput/TechniqueInput
-- через ctx.send → CombatServer.handleBot (решает сервер, как для игроков).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CombatConfig = require(ReplicatedStorage.shared.combat.CombatConfig)
local CombatLogic = require(ReplicatedStorage.shared.combat.CombatLogic)
local TechniqueConfig = require(ReplicatedStorage.shared.combat.TechniqueConfig)
local BotConfig = require(script.Parent.BotConfig)

export type Ctx = {
	model: Model,
	team: string,
	profile: BotConfig.BotProfile,
	match: any, -- Match coder-systems: { id, arena, enemyModels(team) }
	send: ({ [string]: any }) -> (),
}

local BotBrain = {}
local HEARING = 30 -- studs
local rng = Random.new()

local function rootOf(m: Model?): BasePart?
	local r = m and m:FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

local function alive(m: Model?): boolean
	local h = m and m:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

local function enemies(ctx: Ctx): { Model }
	local out: { Model } = {}
	local m = ctx.match
	if m and typeof(m.enemyModels) == "function" then
		local ok, list = pcall(m.enemyModels, m, ctx.team)
		if ok and typeof(list) == "table" then
			for _, e in list do
				if typeof(e) == "Instance" and e:IsA("Model") and e ~= ctx.model and alive(e) then
					table.insert(out, e)
				end
			end
			return out
		end
	end
	-- запасной путь (полигон/тест без Match): все игроки чужой команды
	for _, p in Players:GetPlayers() do
		local c = p.Character
		if c and alive(c) and p:GetAttribute("Team") ~= ctx.team then
			table.insert(out, c)
		end
	end
	return out
end

local function canSee(ctx: Ctx, from: Vector3, target: Model): boolean
	local tr = rootOf(target)
	if tr == nil then
		return false
	end
	local delta = tr.Position - from
	if delta.Magnitude > ctx.profile.viewDistance then
		return false
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { ctx.model, target }
	return workspace:Raycast(from, delta, params) == nil
end

local function nodes(ctx: Ctx): { BasePart }
	local out: { BasePart } = {}
	local arena = ctx.match and ctx.match.arena
	local f = arena and arena:FindFirstChild("BotNodes", true)
	if f then
		for _, n in f:GetChildren() do
			if n:IsA("BasePart") then
				table.insert(out, n)
			end
		end
	end
	return out
end

-- Узел для патруля: один из 3 ближайших к врагу (или случайный).
local function pickNode(list: { BasePart }, toward: Vector3?): BasePart?
	if #list == 0 then
		return nil
	end
	if toward == nil then
		return list[rng:NextInteger(1, #list)]
	end
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		return (a.Position - toward).Magnitude < (b.Position - toward).Magnitude
	end)
	return sorted[rng:NextInteger(1, math.min(3, #sorted))]
end

function BotBrain.run(ctx: Ctx): () -> ()
	local running = true
	local model = ctx.model
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local p = ctx.profile
	local seq = 0
	local seenSince: { [Model]: number } = {}
	local lastShot, lastSlash, lastTech = -math.huge, -math.huge, -math.huge
	local bladeBackAt = 0
	local weapon = "Gun"
	local swapReadyAt = 0
	local navNodes = nodes(ctx)
	local lastKnown: Vector3? = nil

	local function input(action: string, origin: Vector3, dir: Vector3, charge: number)
		seq = (seq + 1) % 65536
		ctx.send({ seq = seq, action = action, origin = origin, dir = dir, charge = charge, t = workspace:GetServerTimeNow() })
	end

	local function swap(to: string, origin: Vector3, now: number)
		if weapon ~= to then
			weapon = to
			swapReadyAt = now + CombatConfig.SwapTime
			model:SetAttribute("Weapon", to)
			input("Swap", origin, Vector3.zero, if to == "Blade" then 1 else 0)
		end
	end

	local function aimDir(from: Vector3, to: Vector3): Vector3
		return CombatLogic.spread(to - from, p.aimErrorDeg, rng:NextNumber(), rng:NextNumber())
	end

	local function fight(target: Model, root: BasePart, head: Vector3, now: number)
		local tr = rootOf(target) :: BasePart
		local dist = (tr.Position - root.Position).Magnitude
		-- смотрим на цель, стрейфимся
		local flat = Vector3.new(tr.Position.X - root.Position.X, 0, tr.Position.Z - root.Position.Z)
		if flat.Magnitude > 0.1 then
			root.CFrame = CFrame.lookAlong(root.Position, flat.Unit)
		end
		if rng:NextNumber() < p.strafe then
			local side = root.CFrame.RightVector * (if rng:NextNumber() < 0.5 then -1 else 1)
			hum:MoveTo(root.Position + side * 6 + flat.Unit * (if dist > 25 then 4 else -2))
		end
		if hum.WalkSpeed <= 0 then
			return -- матч заморозил (отсчёт) — не дёргаемся
		end
		if now - (seenSince[target] or now) < p.reaction or now < swapReadyAt then
			return
		end
		local hasBlade = now >= bladeBackAt
		-- уворот техникой (Shadow Step), если есть
		local tech = TechniqueConfig.ShadowStep
		if rng:NextNumber() < p.techniqueChance and CombatLogic.ready(now, lastTech, tech.cooldown) then
			lastTech = now
			local dir = root.CFrame.RightVector * (if rng:NextNumber() < 0.5 then -1 else 1)
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { model }
			local hit = workspace:Raycast(root.Position, dir * (tech.dashDistance or 14), params)
			local travel = if hit then math.max(0, hit.Distance - 1.5) else (tech.dashDistance or 14)
			local origin = root.Position
			root.CFrame += dir * travel
			seq = (seq + 1) % 65536
			ctx.send({ seq = seq, id = tech.id, origin = origin, dir = dir * travel, t = workspace:GetServerTimeNow() })
			return
		end
		if dist <= CombatConfig.Blade.slashRange and hasBlade then
			swap("Blade", head, now)
			if now >= swapReadyAt and CombatLogic.ready(now, lastSlash, CombatConfig.Blade.slashCooldown) then
				lastSlash = now
				input("Slash", head, (tr.Position - head).Unit, 0)
			end
			return
		end
		-- «отбивание»: враг смотрит на бота — взмах наудачу (у Hard чаще)
		local look = target:GetPivot().LookVector
		local facing = CombatLogic.angleDeg(look, root.Position - tr.Position) < 15
		if facing and hasBlade and rng:NextNumber() < p.deflectChance and dist < 60 then
			swap("Blade", head, now)
			if now >= swapReadyAt and CombatLogic.ready(now, lastSlash, CombatConfig.Blade.slashCooldown) then
				lastSlash = now
				input("Slash", head, (tr.Position - head).Unit, 0)
				return
			end
		end
		if hasBlade and dist < 80 and rng:NextNumber() < p.throwChance then
			swap("Blade", head, now)
			if now >= swapReadyAt then
				bladeBackAt = now + CombatConfig.Blade.returnTime
				input("Throw", head, aimDir(head, tr.Position), 1)
				task.delay(CombatConfig.Blade.returnTime, function()
					if running and weapon == "Blade" then
						model:SetAttribute("Weapon", "Blade")
					end
				end)
			end
			return
		end
		if CombatLogic.ready(now, lastShot, CombatConfig.Gun.cooldown) then
			swap("Gun", head, now)
			if now >= swapReadyAt then
				lastShot = now
				input("Shoot", head, aimDir(head, tr.Position), 0)
			end
		end
	end

	task.spawn(function()
		while running and model.Parent and hum.Health > 0 do
			local now = os.clock()
			local root = rootOf(model)
			local headPart = model:FindFirstChild("Head")
			if root and headPart and headPart:IsA("BasePart") then
				local head = headPart.Position
				local best: Model? = nil
				local bestDist = math.huge
				for _, e in enemies(ctx) do
					local er = rootOf(e) :: BasePart
					if canSee(ctx, head, e) then
						seenSince[e] = seenSince[e] or now
						local d = (er.Position - root.Position).Magnitude
						if d < bestDist then
							best, bestDist = e, d
						end
					else
						seenSince[e] = nil
						-- «слух»: близкого врага за стеной бот слышит (шаги), но не стреляет
						if (er.Position - root.Position).Magnitude < HEARING then
							lastKnown = er.Position
						end
					end
				end
				if best then
					lastKnown = (rootOf(best) :: BasePart).Position
					fight(best, root, head, now)
				elseif hum.WalkSpeed > 0 and ((hum.MoveDirection.Magnitude < 0.1) or rng:NextNumber() < 0.1) then
					if #navNodes == 0 then
						navNodes = nodes(ctx)
					end
					local node = pickNode(navNodes, lastKnown)
					hum:MoveTo(if node then node.Position else (lastKnown or root.Position))
				end
			end
			task.wait(1 / p.decisionHz)
		end
		running = false
	end)

	return function()
		running = false
	end
end

return BotBrain
