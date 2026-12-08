--!strict
-- GroupReward (coder group-reward, 11.11): клиентская часть награды за группу — для ui (Bridge.Group) и стойки FREE.
--   Configured() — GROUP_ID задан · Claimed() — доска уже получена (Store.Data.groupReward)
--   Claim() — запрос серверу (ответ: Store.ShopReply{action = "Group"}) · CanPrompt() — есть GroupService:PromptJoinAsync
--   PromptJoin() → "Joined" | "Pending" | "Already" | "None" | "Unavailable" (YIELDS — звать в task.spawn)
--   IsMember() → boolean? (YIELDS; клиентский кэш Roblox сбрасывается после PromptJoinAsync) — только для галочки шага 1,
--   решает всё равно сервер. Name() / Link() / Id() — тексты окна.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GroupConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GroupConfig"))
local RunClient = require(script.Parent:WaitForChild("RunClient")) :: any

local GroupReward = {}
GroupReward.Config = GroupConfig

function GroupReward.Configured(): boolean
	return GroupConfig.Configured()
end

function GroupReward.Claimed(): boolean
	local d = RunClient.Store.Data
	return d ~= nil and d.groupReward == true
end

function GroupReward.Claim()
	RunClient.ClaimGroupReward()
end

function GroupReward.Id(): number
	return GroupConfig.GROUP_ID
end

function GroupReward.Name(): string
	return if GroupConfig.GROUP_NAME ~= "" then GroupConfig.GROUP_NAME else "our group"
end

function GroupReward.Link(): string
	return GroupConfig.Link()
end

function GroupReward.CanPrompt(): boolean
	if not GroupConfig.Configured() then
		return false
	end
	local ok, fn = pcall(function()
		return (GroupService :: any).PromptJoinAsync
	end)
	return ok and type(fn) == "function"
end

function GroupReward.PromptJoin(): string
	if not GroupReward.CanPrompt() then
		return "Unavailable"
	end
	local ok, status = pcall(function()
		return (GroupService :: any):PromptJoinAsync(GroupConfig.GROUP_ID)
	end)
	if not ok then
		warn("[GroupReward] PromptJoinAsync failed: " .. tostring(status))
		return "Unavailable"
	end
	local name = if typeof(status) == "EnumItem" then (status :: EnumItem).Name else tostring(status)
	if name == "Joined" then
		return "Joined"
	elseif name == "JoinRequestPending" then
		return "Pending"
	elseif name == "AlreadyMember" then
		return "Already"
	end
	return "None"
end

function GroupReward.IsMember(): boolean?
	if not GroupConfig.Configured() then
		return nil
	end
	local lp = Players.LocalPlayer :: any
	local ok, res = pcall(function()
		if lp.IsInGroupAsync then
			return lp:IsInGroupAsync(GroupConfig.GROUP_ID)
		end
		return lp:IsInGroup(GroupConfig.GROUP_ID)
	end)
	return if ok then res == true else nil
end

-- Studio dev hook for agents' Play checks (MCP code has its own module cache): LocalPlayer attribute
-- "DevGroupClaim" = true → Claim() (same call as the CLAIM button). Studio + Play only.
do
	local RunService = game:GetService("RunService")
	local lp = Players.LocalPlayer
	if RunService:IsStudio() and RunService:IsRunning() and lp then
		lp:GetAttributeChangedSignal("DevGroupClaim"):Connect(function()
			if lp:GetAttribute("DevGroupClaim") == true then
				lp:SetAttribute("DevGroupClaim", nil)
				print("[GroupReward] dev claim")
				GroupReward.Claim()
			end
		end)
	end
end

return GroupReward
