--!strict
-- Ускоренный тест-хук заданий и уровней — ТОЛЬКО Studio (QuestConfig.StudioDev). BindableFunction
-- ServerScriptService.QuestDev. Из консоли сервера (Play), первый игрок или p = имя/Player:
--   QuestDev:Invoke("complete", "daily", 1)   — довести слот Daily №1 до цели (weekly/monthly: id квеста)
--   QuestDev:Invoke("stat", "kills", 5)       — +5 к статистике (как в бою)
--   QuestDev:Invoke("time", 600)              — +600 с времени в игре
--   QuestDev:Invoke("claim", "daily", "<id>") — забрать (как кнопка CLAIM)
--   QuestDev:Invoke("xp", 500)                — +500 XP (повышение → рулетка)
--   QuestDev:Invoke("state")                  — JSON состояния (как QuestSync)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local QuestConfig = require(ReplicatedStorage.shared.config.QuestConfig)

local QuestDev = {}

function QuestDev.start(quests: any, levels: any)
	if not RunService:IsStudio() or not QuestConfig.StudioDev then
		return
	end
	local fn = Instance.new("BindableFunction")
	fn.Name = "QuestDev"
	fn.OnInvoke = function(cmd: string, a: any, b: any, p: any): any
		local player = if typeof(p) == "Instance" then p elseif type(p) == "string" then Players:FindFirstChild(p) else Players:GetPlayers()[1]
		if not player then
			return "no player"
		end
		if cmd == "complete" then
			quests.with(player, function(q: any)
				if a == "daily" then
					local s = q.daily.slots[tonumber(b) or 1]
					local quest = s and QuestConfig.get(s.id)
					if quest then
						s.p = quest.goal
					end
				else
					local quest = QuestConfig.get(b)
					if quest then
						q[a].p[b] = quest.goal
					end
				end
			end)
			quests.sync(player)
		elseif cmd == "stat" then
			quests.record(player, a, tonumber(b) or 1)
			quests.sync(player)
		elseif cmd == "time" then
			quests.with(player, function(q: any)
				require(ReplicatedStorage.shared.quests.QuestLogic).addPlaytime(q, tonumber(a) or 60)
			end)
			quests.sync(player)
		elseif cmd == "claim" then
			return quests.claim(player, a, tostring(b))
		elseif cmd == "xp" then
			levels.addXp(player, tonumber(a) or 100, "dev")
		end
		return quests.payload(player)
	end
	fn.Parent = ServerScriptService
end

return QuestDev
