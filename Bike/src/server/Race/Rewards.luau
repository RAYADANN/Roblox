--!strict
-- Race/Rewards (coder-systems race, 14.11): награда человека за гонку (GDD «Награды»; числа — RaceConfig).
--   Cash = (место × множитель пада + бонус за трюки) × x2 Cash × VIP; XP = (место × пад + трюки XP) × x2 XP.
--   Статистика Data.Race (Races / Wins / Podiums / BestTime), опыт — ProgressionService, задания — QuestService
--   (метрики Races, RaceWin, RaceTop3). place = nil → DNF (утешительная награда, без трюков).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RaceConfig = require(Shared:WaitForChild("RaceConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local server = script.Parent.Parent
local Services = server:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local ProgressionService = require(Services:WaitForChild("ProgressionService"))

local Rewards = {}

export type Paid = { cash: number, xp: number, trickBonus: number, bestTime: number, newBest: boolean }

local questService: any = nil
local function quests(): any
	if questService == nil then
		local ok, mod = pcall(function()
			return require(server:WaitForChild("Progression"):WaitForChild("QuestService") :: ModuleScript)
		end)
		questService = if ok then mod else false
		if not ok then
			warn("[Race] QuestService unavailable:", mod)
		end
	end
	return questService
end

function Rewards.Pay(player: Player, place: number?, padMul: number, trickStyle: number, finished: boolean, time: number): Paid
	local paid: Paid = { cash = 0, xp = 0, trickBonus = 0, bestTime = 0, newBest = false }
	local d = DataService.Get(player)
	if not d then
		return paid
	end
	local base = RaceConfig.Reward(place)
	local style = if place then math.max(0, trickStyle) else 0
	local trickCash = math.min(math.floor(style * RaceConfig.TrickCashPerStyle), RaceConfig.TrickCashMax)
	local trickXp = math.min(math.floor(style * RaceConfig.TrickXpPerStyle), RaceConfig.TrickXpMax)
	local mul = if place then padMul else 1
	local mult = (if d.CashX2 then EconomyConfig.CashX2Multiplier else 1) * (if d.Vip then EconomyConfig.VipMultiplier else 1)
	local cash = math.floor((math.floor(base.Cash * mul) + trickCash) * mult + 0.5)
	local xp = math.floor((math.floor(base.Xp * mul) + trickXp) * (if (d :: any).XpX2 then EconomyConfig.XpX2Multiplier else 1))
	paid.cash, paid.xp = cash, xp
	paid.trickBonus = math.floor(trickCash * mult + 0.5)
	DataService.Mutate(player, function(data)
		data.Cash += cash
		data.Stats.CashEarned += cash
		local r = (data :: any).Race
		if type(r) ~= "table" then
			r = { Races = 0, Wins = 0, Podiums = 0, BestTime = 0 }
			;(data :: any).Race = r
		end
		r.Races += 1
		if place == 1 then
			r.Wins += 1
		end
		if place and place <= 3 then
			r.Podiums += 1
		end
		if finished and time > 0 and (r.BestTime <= 0 or time < r.BestTime) then
			r.BestTime = math.floor(time * 100) / 100
			paid.newBest = true
		end
		paid.bestTime = r.BestTime
	end)
	print(("[Race] %s place %s: +%d Cash (tricks %d), +%d XP%s"):format(player.Name, tostring(place or "DNF"), cash,
		paid.trickBonus, xp, if paid.newBest then " NEW BEST" else ""))
	ProgressionService.Grant(player, xp)
	local q = quests()
	if q then
		task.spawn(function()
			local ok, err = pcall(q.ApplyMetrics, player, {
				Races = 1,
				RaceWin = if place == 1 then 1 else 0,
				RaceTop3 = if place and place <= 3 then 1 else 0,
			})
			if not ok then
				warn("[Race] quests:", err)
			end
		end)
	end
	return paid
end

return Rewards
