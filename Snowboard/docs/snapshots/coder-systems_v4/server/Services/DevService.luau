--!strict
-- DevService (coder-systems): Studio-only отладка через Zap DevAction (вне Studio — игнор).
-- Ключи: Cash.Add (+10000), Daily.Reset, Data.Reset, Zones.All, Boards.All,
--        Robux.X2 / Robux.VIP / Robux.Comet / Robux.Pack1..3 (только пока ID товара = 0).
--        v3: Xp.Add (+1000 XP), Items.All, Case.<Id>.<1|3|10> (Robux-кейс бесплатно), Revive.Token (+1 жетон).
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(script.Parent.Parent:WaitForChild("net"):WaitForChild("NetServer"))
local BoardConfig = require(Shared:WaitForChild("BoardConfig"))
local EconomyConfig = require(Shared:WaitForChild("EconomyConfig"))
local RunConfig = require(Shared:WaitForChild("RunConfig"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))
local CosmeticConfig = require(Shared:WaitForChild("CosmeticConfig"))
local ProgressionService = require(script.Parent:WaitForChild("ProgressionService"))
local CaseService = require(script.Parent:WaitForChild("CaseService"))

local DevService = {}

local function onAction(player: Player, v: { key: string })
	local key = v.key
	if not RunService:IsStudio() then
		return
	end
	local R = EconomyConfig.Robux
	print("[Dev]", player.Name, key)
	if key == "Cash.Add" then
		DataService.AddCash(player, 10000)
	elseif key == "Daily.Reset" then
		EconomyService.DevResetDaily(player)
	elseif key == "Data.Reset" then
		DataService.DevReset(player)
	elseif key == "Zones.All" then
		DataService.Mutate(player, function(d)
			d.UnlockedZones = RunConfig.ZoneCount
		end)
	elseif key == "Boards.All" then
		DataService.Mutate(player, function(d)
			for _, b in BoardConfig.List do
				d.OwnedBoards[b.Id] = true
			end
		end)
	elseif key == "Xp.Add" then
		ProgressionService.Grant(player, 1000)
	elseif key == "Items.All" then
		DataService.Mutate(player, function(d)
			for _, it in CosmeticConfig.List do
				d.Cosmetics.Owned[it.Id] = true
			end
		end)
	elseif key == "Revive.Token" then
		DataService.Mutate(player, function(d)
			d.ReviveTokens = math.min(d.ReviveTokens + 1, 255)
		end)
	elseif string.match(key, "^Case%.") then
		local id, n = string.match(key, "^Case%.(%w+)%.(%d+)$")
		if id and n then
			CaseService.GrantRobuxCase(player, id, tonumber(n) :: number)
		end
	elseif key == "Robux.X2" and R.Passes.CashX2.Id == 0 then
		MonetizationService.GrantPass(player, "CashX2")
	elseif key == "Robux.VIP" and R.Passes.VIP.Id == 0 then
		MonetizationService.GrantPass(player, "VIP")
	elseif key == "Robux.Comet" and R.Passes.ExclusiveBoard.Id == 0 then
		MonetizationService.GrantPass(player, "ExclusiveBoard")
	else
		local i = tonumber(string.match(key, "^Robux%.Pack(%d)$"))
		if i and R.CashPacks[i] and R.CashPacks[i].Id == 0 then
			MonetizationService.GrantPack(player, i)
		else
			warn("[Dev] unknown key or product id is set:", key)
		end
	end
end

function DevService.Start()
	if RunService:IsStudio() then
		Net.DevAction.On(onAction)
	end
end

return DevService
