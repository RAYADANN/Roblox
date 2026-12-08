--!strict
-- Список вражеских целей для аим-ассиста и предсказаний: персонажи игроков чужой команды,
-- боты (workspace.Bots, атрибут Team) и манекены (тег Dummy).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Targets = {}

local function teamOf(inst: Instance?): any
	if inst == nil then
		return nil
	end
	return inst:GetAttribute("Team")
end

local function aliveModel(model: Model?): Model?
	if model == nil or model.Parent == nil then
		return nil
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum == nil or hum.Health <= 0 then
		return nil
	end
	return model
end

-- Враг ли: у обоих есть Team и они разные; если Team нет у кого-то — считаем врагом (лобби/полигон).
local function isEnemy(myTeam: any, otherTeam: any): boolean
	if myTeam == nil or otherTeam == nil then
		return true
	end
	return myTeam ~= otherTeam
end

function Targets.enemies(): { Model }
	local me = Players.LocalPlayer
	local myTeam = teamOf(me)
	local out: { Model } = {}
	for _, p in Players:GetPlayers() do
		if p ~= me and isEnemy(myTeam, teamOf(p)) then
			local m = aliveModel(p.Character)
			if m then
				table.insert(out, m)
			end
		end
	end
	local bots = workspace:FindFirstChild("Bots")
	if bots then
		for _, b in bots:GetChildren() do
			if b:IsA("Model") and isEnemy(myTeam, teamOf(b)) then
				local m = aliveModel(b)
				if m then
					table.insert(out, m)
				end
			end
		end
	end
	for _, d in CollectionService:GetTagged("Dummy") do
		if d:IsA("Model") then
			local m = aliveModel(d)
			if m then
				table.insert(out, m)
			end
		end
	end
	return out
end

function Targets.rootPos(model: Model): Vector3?
	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

-- Найти модель бота по имени (для CombatEvent без Player: data victim=<name>).
function Targets.findBot(name: string?): Model?
	if name == nil then
		return nil
	end
	local bots = workspace:FindFirstChild("Bots")
	local m = bots and bots:FindFirstChild(name)
	if m and m:IsA("Model") then
		return m
	end
	return nil
end

return Targets
