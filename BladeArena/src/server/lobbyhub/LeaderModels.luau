--!strict
-- Шаблоны аватаров игроков №1 (ReplicatedStorage.BA_LeaderModels.<MetricId>): сервер строит модель настоящего
-- аватара (Players:CreateHumanoidModelFromUserId) один раз на смену лидера, вычищает скрипты/звуки/инструменты.
-- Клиент клонирует шаблон локально на Spot1 и сам играет эмоцию (client/lobby/LeaderboardBoards).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeaderboardConfig = require(ReplicatedStorage.shared.config.LeaderboardConfig)
local Logger = require(ReplicatedStorage.shared.util.Logger)

local LeaderModels = {}

local folder: Folder? = nil
local current: { [string]: number } = {} -- metricId → userId шаблона
local building: { [string]: number } = {}

local function getFolder(): Folder
	local f = folder
	if f and f.Parent then
		return f
	end
	local name = LeaderboardConfig.Leader.ModelsFolder
	local found = ReplicatedStorage:FindFirstChild(name)
	if found and found:IsA("Folder") then
		folder = found
		return found
	end
	local nf = Instance.new("Folder")
	nf.Name = name
	nf.Parent = ReplicatedStorage
	folder = nf
	return nf
end

local function strip(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("Tool") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
	end
	local root = m:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
		m.PrimaryPart = root
	end
end

local function build(userId: number): Model?
	local ok, m = pcall(function()
		if userId > 0 then
			return Players:CreateHumanoidModelFromUserId(userId)
		end
		return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok or not m then
		Logger.warn("Leaderboard", `avatar {userId}: {tostring(m)}`)
		if userId > 0 then
			return build(0) -- запасной: стандартный аватар
		end
		return nil
	end
	return m :: Model
end

-- Поставить лидера таблицы metricId (userId 0/nil — убрать статую).
function LeaderModels.set(metricId: string, userId: number?, name: string?)
	local id = userId or 0
	if current[metricId] == id or building[metricId] == id then
		return
	end
	if id == 0 then
		current[metricId] = 0
		local old = getFolder():FindFirstChild(metricId)
		if old then
			old:Destroy()
		end
		return
	end
	building[metricId] = id
	task.spawn(function()
		local m = build(id)
		if building[metricId] ~= id then
			if m then
				m:Destroy()
			end
			return -- пока строили, лидер сменился
		end
		building[metricId] = nil
		if not m then
			return
		end
		strip(m)
		m.Name = metricId
		m:SetAttribute("UserId", id)
		m:SetAttribute("DisplayName", name or "")
		m:SetAttribute("Metric", metricId)
		local f = getFolder()
		local old = f:FindFirstChild(metricId)
		if old then
			old:Destroy()
		end
		m.Parent = f
		current[metricId] = id
		Logger.info("Leaderboard", `leader {metricId} → {name or id}`)
	end)
end

return LeaderModels
